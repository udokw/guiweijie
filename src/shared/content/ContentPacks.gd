extends RefCounted
## 内容增量包加载器（纯静态，无 autoload）
##
## 目标：把「数值配置 / 道具与技能定义 / 主题参数与贴图」从主包里剥离，
## 允许通过外置内容包增量替换，而不重新下载整包。
##
## 目录约定（root 可以是 exe 同级 content/、user://content 或 res://content）：
##   <root>/packs/<pack_id>/<version>/pack.json
##   <root>/packs/<pack_id>/<version>/data/game_config.json      # JSON merge patch
##   <root>/packs/<pack_id>/<version>/data/characters.json       # 覆盖/追加角色定义
##   <root>/packs/<pack_id>/<version>/themes/<theme_id>/theme.json
##   <root>/packs/<pack_id>/<version>/themes/<theme_id>/sky.png
##
## 规则：
##  - 只允许数据与原始资源；.gd/.pck/.dll/.so/.tscn/.tres/.gdshader 不进入内容包。
##  - JSON 一律按 merge patch 叠加到 res:// 基线，null 表示删除键；数组整体替换。
##  - 同一 pack id 只激活一个版本；priority 越大越后覆盖，同 priority 按 id/版本排序。
##  - 校验 SHA-256 与可选签名；不通过则整包拒绝，不会污染现有内容。

const FORMAT := 1
const PROJECT_ID := "guiweijie"
## 融合前两个模式各自发布过内容包：leiyu（骑士飞行棋）/ party（岔路决斗）。
## 统一加载器同时接受旧 game 标识，避免两边包互相拒绝。
const ACCEPTED_GAME_IDS := ["guiweijie", "leiyu", "party"]
## 演示用对称校验密钥。生产环境请换成服务端下发的非对称签名方案（见 docs/updates/）。
const SIGNING_KEY := "knight-chess-leiyu-content-demo-key-2026"
const PACK_FILE := "pack.json"
const STATE_REL := "state.json"

static var verify_hashes_on_scan := true
static var require_signature := false

static var _ready := false
static var _active: Dictionary = {}
static var _all: Array = []
static var _rejected: Array = []
static var _warnings: Array = []
static var _roots: Array = []
static var _files: Dictionary = {}
static var _texture_cache: Dictionary = {}


# ------------------------------------------------------------------ 公共入口

static func ensure_ready(verbose := true) -> void:
	if not _ready:
		scan(verbose)


static func reset() -> void:
	_ready = false
	_active.clear()
	_all.clear()
	_rejected.clear()
	_warnings.clear()
	_roots.clear()
	_files.clear()
	_texture_cache.clear()


static func client_version() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func scan(verbose := true) -> Dictionary:
	_ready = false
	_active.clear()
	_all.clear()
	_rejected.clear()
	_warnings.clear()
	_files.clear()
	_roots = _content_roots()

	var state: Dictionary = _read_json_abs(_state_path(), {})
	if not (state is Dictionary):
		state = {}
	var revoked: Array = _read_revoked()

	var candidates: Array = []
	for root in _roots:
		var packs_dir: String = String(root).path_join("packs")
		for id_dir in _subdirs(packs_dir):
			for ver_dir in _subdirs(String(id_dir)):
				var manifest_path: String = String(ver_dir).path_join(PACK_FILE)
				var m = _read_json_abs(manifest_path, null)
				if not (m is Dictionary):
					_rejected.append({"path": manifest_path, "errors": ["pack.json 无法解析"]})
					continue
				m["_dir"] = ver_dir
				m["_root"] = root
				var errs: Array = _validate_manifest(m, revoked)
				if errs.is_empty():
					candidates.append(m)
				else:
					_rejected.append({"path": manifest_path, "id": String(m.get("id", "")),
						"version": String(m.get("version", "")), "errors": errs})

	# 依赖校验：依赖的包必须存在且版本达标
	var valid: Array = []
	for m in candidates:
		var deps = m.get("depends_on", [])
		var dep_err: Array = []
		if deps is Array:
			for dep in deps:
				if not (dep is Dictionary):
					continue
				var did := String(dep.get("id", ""))
				var dmin := String(dep.get("min_version", "0.0.0"))
				var found = _find_candidate(candidates, did, dmin)
				if found.is_empty():
					dep_err.append("缺少依赖 %s >= %s" % [did, dmin])
		if dep_err.is_empty():
			valid.append(m)
		else:
			_rejected.append({"path": String(m.get("_dir", "")), "id": String(m.get("id", "")),
				"version": String(m.get("version", "")), "errors": dep_err})

	# 每个 id 只保留一个版本；state.json 的 active 可把版本钉在旧版，实现回滚
	var pins: Dictionary = state.get("active", {}) if state.get("active") is Dictionary else {}
	var by_id: Dictionary = {}
	for m in valid:
		var pid := String(m.get("id", ""))
		if not by_id.has(pid):
			by_id[pid] = []
		by_id[pid].append(m)
	for pid in by_id.keys():
		var arr: Array = by_id[pid]
		var winner: Dictionary = {}
		if pins.has(pid):
			for m in arr:
				if String(m.get("version", "")) == String(pins[pid]):
					winner = m
					break
			if winner.is_empty():
				_warnings.append("state 钉住的版本不存在：%s@%s，回退到最高有效版本" % [pid, pins[pid]])
		if winner.is_empty():
			for m in arr:
				if winner.is_empty() or version_gt(String(m.get("version", "")), String(winner.get("version", ""))):
					winner = m
		_active[pid] = winner
		_all.append_array(arr)

	# 文件覆盖顺序：priority 小 → 大；同 priority 按 id；同 id 按版本
	var ordered: Array = _active.values()
	ordered.sort_custom(func(a, b):
		var pa := int(a.get("priority", 0))
		var pb := int(b.get("priority", 0))
		if pa != pb:
			return pa < pb
		var ia := String(a.get("id", ""))
		var ib := String(b.get("id", ""))
		if ia != ib:
			return ia < ib
		return version_gt(String(b.get("version", "")), String(a.get("version", "")))
	)
	for m in ordered:
		var base_dir := String(m.get("_dir", ""))
		for f in m.get("files", []):
			if f is Dictionary:
				_files[String(f.get("path", ""))] = base_dir.path_join(String(f.get("path", "")))

	_ready = true
	if verbose:
		report()
	return status()


static func status() -> Dictionary:
	return {
		"project": PROJECT_ID,
		"client": client_version(),
		"roots": _roots.duplicate(),
		"active": _active_ids(),
		"active_count": _active.size(),
		"rejected": _rejected.duplicate(true),
		"warnings": _warnings.duplicate(),
	}


static func report() -> void:
	print("CONTENT project=%s client=%s roots=%d active=%d rejected=%d" % [
		PROJECT_ID, client_version(), _roots.size(), _active.size(), _rejected.size()])
	for pid in _active.keys():
		var m: Dictionary = _active[pid]
		print("CONTENT_ACTIVE id=%s v=%s priority=%d dir=%s" % [
			pid, String(m.get("version", "")), int(m.get("priority", 0)), String(m.get("_dir", ""))])
	for w in _warnings:
		print("CONTENT_WARN ", w)


static func active_ids() -> Array:
	return _active_ids()


static func active_pack(id: String) -> Dictionary:
	ensure_ready(false)
	return _active.get(id, {})


# ------------------------------------------------------------------ 读取 / 叠加

## 原始文本：优先内容包，其次 res:// 基线
static func read_text(rel: String, fallback_res_path := "", default := "") -> String:
	ensure_ready(false)
	var p := String(_files.get(rel, ""))
	if p != "":
		var f := FileAccess.open(p, FileAccess.READ)
		if f != null:
			return f.get_as_text()
	if fallback_res_path != "":
		return FileAccess.get_file_as_string(fallback_res_path)
	return default


## JSON：内容包内的同名 JSON 视为对 res:// 基线的 merge patch
static func read_json_with_patch(rel: String, fallback_res_path := "", default = null):
	ensure_ready(false)
	var base = default
	if fallback_res_path != "":
		var text := FileAccess.get_file_as_string(fallback_res_path)
		var parsed = JSON.parse_string(text) if text != "" else null
		if parsed != null:
			base = parsed
	for m in _ordered_active():
		var patch = _read_pack_json(m, rel)
		if patch != null:
			base = merge_patch_value(base, patch)
	return base


## 只从内容包读取并叠加（没有基线文件时用，例如 data/characters.json）
static func overlay_json(rel: String, default = null):
	ensure_ready(false)
	var out = default
	for m in _ordered_active():
		var patch = _read_pack_json(m, rel)
		if patch != null:
			out = merge_patch_value(out, patch)
	return out


## RFC 7386 风格：对象递归合并，null 删除，数组/标量整体替换
static func merge_patch_value(base, patch):
	if patch is Dictionary:
		var out: Dictionary = (base as Dictionary).duplicate(true) if base is Dictionary else {}
		for k in patch.keys():
			if patch[k] == null:
				out.erase(k)
			else:
				out[k] = merge_patch_value(out.get(k), patch[k])
		return out
	return patch


static func resolve(rel: String) -> String:
	ensure_ready(false)
	return String(_files.get(rel, ""))


static func path_readable(path: String) -> bool:
	if path == "":
		return false
	if path.begins_with("res://"):
		return ResourceLoader.exists(path)
	return FileAccess.file_exists(path)


## 加载主题资源：res:// 走 ResourceLoader，其余走原始 PNG/JPG/WEBP
static func load_texture_path(path: String):
	if path == "":
		return null
	if path.begins_with("res://"):
		return load(path)
	if _texture_cache.has(path):
		return _texture_cache[path]
	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("user://") else path
	var img := Image.load_from_file(abs_path)
	if img == null:
		return null
	var tex := ImageTexture.create_from_image(img)
	_texture_cache[path] = tex
	return tex


static func texture_info(path: String) -> String:
	if path == "" or not path_readable(path):
		return "missing"
	if path.begins_with("res://"):
		var tex = load(path)
		if tex is Texture2D:
			var img: Image = tex.get_image()
			if img != null:
				var c: Color = img.get_pixel(0, 0)
				return "%dx%d@%s" % [img.get_width(), img.get_height(), c.to_html(false)]
		return "unreadable"
	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("user://") else path
	var img2 := Image.load_from_file(abs_path)
	if img2 == null:
		return "unreadable"
	var c2: Color = img2.get_pixel(0, 0)
	return "%dx%d@%s" % [img2.get_width(), img2.get_height(), c2.to_html(false)]


## 主题：基线字典 + 内容包 themes/<id>/theme.json，并把相对资源解析到包内文件
static func theme_def(id: String, base = null) -> Dictionary:
	ensure_ready(false)
	var merged: Dictionary = (base as Dictionary).duplicate(true) if base is Dictionary else {}
	for m in _ordered_active():
		var patch = _read_pack_json(m, "themes/%s/theme.json" % id)
		if patch is Dictionary:
			merged = merge_patch_value(merged, patch)
	for k in merged.keys():
		var v = merged[k]
		if v is String:
			var p := resolve_theme_asset(id, String(v))
			if p != "":
				merged[k] = p
	return merged


## 主题字段若是包内相对资源（sky.png 等），解析成实际路径；否则原样返回
static func resolve_theme_asset(id: String, value: String) -> String:
	if value == "":
		return ""
	if value.begins_with("res://") or value.begins_with("user://"):
		return value
	if value.begins_with("/") or value.begins_with("\\"):
		return value
	if value.length() >= 2 and value[1] == ":":
		return value
	var ext := value.get_extension().to_lower()
	if ext not in ["png", "jpg", "jpeg", "webp", "ogg", "mp3", "wav", "glb"]:
		return value
	var p := resolve("themes/%s/%s" % [id, value])
	return p if p != "" else value


## 把内容包覆盖合并进 Arena.THEMES；只覆盖已有主题，不新增代码未实现的主题 ID
static func apply_theme_overrides(themes: Dictionary) -> void:
	ensure_ready(false)
	for id in themes.keys():
		var base = themes[id]
		if base is Dictionary:
			themes[id] = theme_def(String(id), base)


# ------------------------------------------------------------------ 安装 / 回滚

## 从已解包的目录安装到 user://content；校验通过后才写入激活状态
static func install_from_dir(src_dir: String, activate := true) -> Dictionary:
	var manifest_path := src_dir.path_join(PACK_FILE)
	var m = _read_json_abs(manifest_path, null)
	if not (m is Dictionary):
		return {"ok": false, "error": "源目录缺少 pack.json", "path": ""}
	m["_dir"] = src_dir
	m["_root"] = src_dir
	var errs: Array = _validate_manifest(m, [])
	if not errs.is_empty():
		return {"ok": false, "error": "manifest 校验失败", "errors": errs, "path": ""}
	var pid := String(m.get("id", ""))
	var ver := String(m.get("version", ""))
	var dest_rel := "user://content/packs/%s/%s" % [pid, ver]
	var dest_abs := ProjectSettings.globalize_path(dest_rel)
	if DirAccess.dir_exists_absolute(dest_abs):
		_rmrf(dest_abs)
	_mkdir(dest_abs)
	if not _copy_tree(src_dir, dest_abs):
		return {"ok": false, "error": "复制内容包失败", "path": dest_abs}
	# 复制后再校验一次，防止复制过程损坏
	var m2 = _read_json_abs(dest_rel.path_join(PACK_FILE), null)
	if m2 is Dictionary:
		m2["_dir"] = dest_rel
		m2["_root"] = "user://content"
	if not (m2 is Dictionary) or not _validate_manifest(m2, []).is_empty():
		return {"ok": false, "error": "复制后校验失败", "path": dest_abs}
	if activate:
		_set_active(pid, ver)
	reset()
	scan(true)
	return {"ok": true, "path": dest_abs, "id": pid, "version": ver}


static func available_versions(pack_id: String) -> Array:
	var out: Array = []
	for root in _content_roots():
		var dir: String = String(root).path_join("packs").path_join(pack_id)
		for ver_dir in _subdirs(dir):
			var name := String(ver_dir).get_file()
			if _is_version(name):
				out.append(name)
	out.sort_custom(func(a, b): return version_gt(String(a), String(b)))
	return out


## 回滚到当前版本以下最高版本；没有旧版则返回失败
static func rollback(pack_id: String) -> Dictionary:
	var versions := available_versions(pack_id)
	var state: Dictionary = _read_json_abs(_state_path(), {})
	var pins: Dictionary = state.get("active", {}) if state.get("active") is Dictionary else {}
	var cur := String(pins.get(pack_id, ""))
	var target := ""
	for v in versions:
		if cur == "" or version_gt(cur, String(v)):
			target = String(v)
			break
	if target == "":
		return {"ok": false, "error": "没有可回滚的旧版本"}
	pins[pack_id] = target
	state["active"] = pins
	_write_json_abs(_state_path(), state)
	reset()
	scan(true)
	return {"ok": true, "id": pack_id, "version": target}


# ------------------------------------------------------------------ 内部实现

static func _ordered_active() -> Array:
	var ordered: Array = _active.values()
	ordered.sort_custom(func(a, b):
		var pa := int(a.get("priority", 0))
		var pb := int(b.get("priority", 0))
		if pa != pb:
			return pa < pb
		var ia := String(a.get("id", ""))
		var ib := String(b.get("id", ""))
		if ia != ib:
			return ia < ib
		return version_gt(String(b.get("version", "")), String(a.get("version", "")))
	)
	return ordered


static func _active_ids() -> Array:
	var out: Array = []
	for pid in _active.keys():
		out.append("%s@%s" % [pid, String((_active[pid] as Dictionary).get("version", ""))])
	out.sort()
	return out


static func _content_roots() -> Array:
	var out: Array = []
	var exe_dir := OS.get_executable_path().get_base_dir()
	if exe_dir != "":
		out.append(exe_dir.path_join("content"))
	out.append("user://content")
	out.append("res://content")
	var seen: Dictionary = {}
	var dedup: Array = []
	for r in out:
		var key := ProjectSettings.globalize_path(String(r))
		if not seen.has(key):
			seen[key] = true
			dedup.append(String(r))
	return dedup


static func _state_path() -> String:
	return "user://content/" + STATE_REL


static func _read_revoked() -> Array:
	var out: Array = []
	for root in _content_roots():
		var p: String = String(root).path_join("revoked.json")
		var v = _read_json_abs(p, null)
		if v is Array:
			out.append_array(v)
		elif v is Dictionary and v.get("revoked") is Array:
			out.append_array(v["revoked"])
	return out


static func _validate_manifest(m: Dictionary, revoked: Array) -> Array:
	var errs: Array = []
	if int(m.get("format", 0)) != FORMAT:
		errs.append("format 必须为 %d" % FORMAT)
	if not ACCEPTED_GAME_IDS.has(String(m.get("game", ""))):
		errs.append("game 不匹配：%s（接受 %s）" % [String(m.get("game", "")), ", ".join(ACCEPTED_GAME_IDS)])
	var pid := String(m.get("id", ""))
	if pid == "" or not _safe_rel(pid):
		errs.append("pack id 非法")
	var ver := String(m.get("version", ""))
	if not _is_version(ver):
		errs.append("version 不是 x.y.z：%s" % ver)
	var min_client := String(m.get("min_client", "0.0.0"))
	if version_gt(min_client, client_version()):
		errs.append("需要客户端 >= %s（当前 %s）" % [min_client, client_version()])
	var max_client := String(m.get("max_client", ""))
	if max_client != "" and version_gt(client_version(), max_client):
		errs.append("内容包只支持客户端 <= %s" % max_client)
	for r in revoked:
		if r is Dictionary and String(r.get("id", "")) == pid:
			var rv := String(r.get("version", ""))
			if rv == "" or rv == ver:
				errs.append("该版本已被下架")
	var files = m.get("files", null)
	if not (files is Array) or files.is_empty():
		errs.append("files 为空")
	else:
		var seen: Dictionary = {}
		for f in files:
			if not (f is Dictionary):
				errs.append("files 项非法")
				continue
			var rel := String(f.get("path", ""))
			if not _safe_rel(rel):
				errs.append("文件路径非法：%s" % rel)
				continue
			if seen.has(rel):
				errs.append("重复文件：%s" % rel)
			seen[rel] = true
			var abs_path := String(m.get("_dir", "")).path_join(rel)
			if not FileAccess.file_exists(abs_path):
				errs.append("缺少文件：%s" % rel)
				continue
			var want_size := int(f.get("size", -1))
			if want_size >= 0 and _file_size(abs_path) != want_size:
				errs.append("文件大小不符：%s" % rel)
			if verify_hashes_on_scan:
				var want := String(f.get("sha256", ""))
				if want == "":
					errs.append("缺少 sha256：%s" % rel)
				elif sha256_file(abs_path) != want.to_lower():
					errs.append("sha256 不符：%s" % rel)
	var deps = m.get("depends_on", [])
	if not (deps is Array):
		errs.append("depends_on 必须是数组")
	var sig = m.get("signature", null)
	if sig is Dictionary and String(sig.get("value", "")) != "":
		if String(sig.get("value", "")).to_lower() != sign_manifest(m):
			errs.append("签名校验失败")
	elif require_signature:
		errs.append("缺少签名")
	return errs


static func _find_candidate(candidates: Array, id: String, min_version: String) -> Dictionary:
	for m in candidates:
		if String(m.get("id", "")) == id and not version_gt(min_version, String(m.get("version", ""))):
			return m
	return {}


static func _read_pack_json(m: Dictionary, rel: String):
	var abs_path := String(m.get("_dir", "")).path_join(rel)
	if not FileAccess.file_exists(abs_path):
		return null
	return _read_json_abs(abs_path, null)


static func _read_json_abs(path: String, default = null):
	if not FileAccess.file_exists(path):
		return default
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return default
	var text := f.get_as_text()
	var v = JSON.parse_string(text) if text.strip_edges() != "" else null
	return default if v == null else v


static func _write_json_abs(path: String, data) -> bool:
	var dir := path.get_base_dir()
	_mkdir(ProjectSettings.globalize_path(dir))
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "  ", true))
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_dst := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_dst):
		DirAccess.remove_absolute(abs_dst)
	return DirAccess.rename_absolute(abs_tmp, abs_dst) == OK


static func _set_active(pack_id: String, version: String) -> void:
	var state: Dictionary = _read_json_abs(_state_path(), {})
	if not (state is Dictionary):
		state = {}
	var pins: Dictionary = state.get("active", {}) if state.get("active") is Dictionary else {}
	pins[pack_id] = version
	state["active"] = pins
	_write_json_abs(_state_path(), state)


static func _subdirs(path: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(path)
	if d == null:
		return out
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if d.current_is_dir() and not name.begins_with("."):
			out.append(path.path_join(name))
		name = d.get_next()
	d.list_dir_end()
	out.sort()
	return out


static func _mkdir(abs_path: String) -> void:
	if abs_path != "" and not DirAccess.dir_exists_absolute(abs_path):
		DirAccess.make_dir_recursive_absolute(abs_path)


static func _copy_tree(src: String, dst_abs: String) -> bool:
	var d := DirAccess.open(src)
	if d == null:
		return false
	d.list_dir_begin()
	var name := d.get_next()
	var ok := true
	while name != "":
		if name.begins_with("."):
			name = d.get_next()
			continue
		var from := src.path_join(name)
		var to := dst_abs.path_join(name)
		if d.current_is_dir():
			_mkdir(to)
			if not _copy_tree(from, to):
				ok = false
		else:
			var bytes := FileAccess.get_file_as_bytes(from)
			var f := FileAccess.open(to, FileAccess.WRITE)
			if f == null:
				ok = false
			else:
				f.store_buffer(bytes)
				f.close()
		name = d.get_next()
	d.list_dir_end()
	return ok


static func _rmrf(abs_path: String) -> void:
	var d := DirAccess.open(abs_path)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name != "." and name != "..":
			var p := abs_path.path_join(name)
			if d.current_is_dir():
				_rmrf(p)
			else:
				DirAccess.remove_absolute(p)
		name = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(abs_path)


static func _safe_rel(rel: String) -> bool:
	if rel == "" or rel.begins_with("/") or rel.begins_with("\\") or rel.contains(":"):
		return false
	for part in rel.replace("\\", "/").split("/"):
		if part == ".." or part == ".":
			return false
	return true


static func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return -1
	var n := f.get_length()
	f.close()
	return n


static func sha256_file(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while not f.eof_reached():
		var buf := f.get_buffer(65536)
		if buf.size() > 0:
			ctx.update(buf)
	f.close()
	return ctx.finish().hex_encode()


static func sign_manifest(m: Dictionary) -> String:
	var copy: Dictionary = m.duplicate(true)
	copy.erase("_dir")
	copy.erase("_root")
	copy.erase("signature")
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(SIGNING_KEY.to_utf8_buffer())
	ctx.update(_canonical(copy).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func _canonical(v) -> String:
	if v is Dictionary:
		var keys: Array = v.keys()
		keys.sort()
		var parts := PackedStringArray()
		for k in keys:
			if v[k] == null:
				continue
			parts.append(JSON.stringify(str(k)) + ":" + _canonical(v[k]))
		return "{" + ",".join(parts) + "}"
	if v is Array:
		var arr := PackedStringArray()
		for item in v:
			arr.append(_canonical(item))
		return "[" + ",".join(arr) + "]"
	if v is bool:
		return "true" if v else "false"
	if v is String:
		return JSON.stringify(v)
	if v is float and is_equal_approx(v, round(v)):
		return str(int(v))
	if v is int:
		return str(v)
	return str(v)


static func _is_version(s: String) -> bool:
	var parts := s.split(".")
	if parts.size() < 2 or parts.size() > 4:
		return false
	for p in parts:
		if p == "" or not p.is_valid_int():
			return false
	return true


## a > b 返回 true
static func version_gt(a: String, b: String) -> bool:
	var pa := a.split(".")
	var pb := b.split(".")
	var n: int = maxi(pa.size(), pb.size())
	for i in n:
		var va: int = int(pa[i]) if i < pa.size() and String(pa[i]).is_valid_int() else 0
		var vb: int = int(pb[i]) if i < pb.size() and String(pb[i]).is_valid_int() else 0
		if va != vb:
			return va > vb
	return false
