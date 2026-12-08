extends MainLoop
## 内容增量包验证工具（雷域）
##
## 用法（Godot 4.3，headless，cwd 必须在工程根目录）：
##   godot --headless --path <project> --script tools/content_pack_selftest.gd -- --stage=reset
##   ... --stage=baseline
##   ... --stage=install
##   ... --stage=verify
##   ... --stage=install_bad
##   ... --stage=verify_fallback
##
## 每个 stage 都是独立进程，验证「重启后仍能从 user://content 读到新包」。

const CP := preload("res://src/shared/content/ContentPacks.gd")

const PACK_ID := "leiyu.content.demo"
const GOOD_VER := "1.0.1"
const BAD_VER := "9.9.9"
const BOARD_PATH := "res://assets/shared/data/board.json"


func _initialize() -> void:
	var stage := "baseline"
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--stage="):
			stage = String(a).substr(8)
	match stage:
		"reset":
			_reset()
		"baseline":
			_report("baseline", {})
		"install":
			_install_good()
		"verify":
			_report("verify", {
				"pt01_x": "-1234.5", "item_boost": "加速·改",
				"skill_jianke": "青锋破阵·改", "ambient": 0.99,
				"tex_prefix": "4x4@ff00ff",
			})
		"install_bad":
			_install_bad()
		"verify_fallback":
			_verify_fallback()
		_:
			print("CONTENT_SELFTEST unknown_stage=", stage)


func _process(_delta: float) -> bool:
	return true


func _reset() -> void:
	_rmrf(ProjectSettings.globalize_path("user://content/packs/" + PACK_ID))
	_rmrf(ProjectSettings.globalize_path("user://_content_build"))
	if FileAccess.file_exists("user://content/state.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://content/state.json"))
	if FileAccess.file_exists("user://content/revoked.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://content/revoked.json"))
	CP.reset()
	CP.scan(true)
	print("CONTENT_SELFTEST reset_done")


func _report(label: String, expected: Dictionary) -> bool:
	CP.reset()
	var st: Dictionary = CP.scan(true)
	var board: Dictionary = CP.read_json_with_patch("data/board.json", BOARD_PATH, {})
	var items: Dictionary = CP.overlay_json("data/items.json", {})
	var skills: Array = CP.overlay_json("data/skills.json", [])
	var skill_name := ""
	for row in skills:
		if row is Dictionary and String(row.get("id", "")) == "jianke":
			skill_name = String(row.get("name", ""))
			break
	var th: Dictionary = CP.theme_def("dusk", {})
	var sky := String(th.get("sky", ""))
	var tex := CP.texture_info(sky)
	var pts = board.get("points", {})
	var pt01 := ""
	if pts is Dictionary and pts.get("PT01") is Array:
		pt01 = str((pts["PT01"] as Array)[0])
	var item_boost := String((items.get("names", {}) as Dictionary).get("boost", "")) if items.get("names") is Dictionary else ""
	print("CONTENT_REPORT stage=%s active=%s rejected=%d pt01_x=%s item_boost=%s skill_jianke=%s theme_ambient=%s theme_sky=%s theme_tex=%s" % [
		label, ",".join(CP.active_ids()), int((st.get("rejected", []) as Array).size()),
		pt01, item_boost, skill_name, str(th.get("ambient", "")), sky, tex,
	])
	var fails: Array = []
	if expected.has("pt01_x") and pt01 != String(expected["pt01_x"]):
		fails.append("pt01_x=%s 期望 %s" % [pt01, String(expected["pt01_x"])])
	if expected.has("item_boost") and item_boost != String(expected["item_boost"]):
		fails.append("item_boost=%s 期望 %s" % [item_boost, String(expected["item_boost"])])
	if expected.has("skill_jianke") and skill_name != String(expected["skill_jianke"]):
		fails.append("skill_jianke=%s 期望 %s" % [skill_name, String(expected["skill_jianke"])])
	if expected.has("ambient") and not is_equal_approx(float(th.get("ambient", -1.0)), float(expected["ambient"])):
		fails.append("ambient=%s 期望 %s" % [str(th.get("ambient", "")), String(expected["ambient"])])
	if expected.has("tex_prefix") and not tex.begins_with(String(expected["tex_prefix"])):
		fails.append("theme_tex=%s 期望前缀 %s" % [tex, String(expected["tex_prefix"])])
	if fails.is_empty():
		print("CONTENT_CHECK PASS stage=", label)
		return true
	for f in fails:
		print("CONTENT_CHECK FAIL ", f)
	return false


func _install_good() -> void:
	_clean_demo()
	var root := "user://_content_build/%s/%s" % [PACK_ID, GOOD_VER]
	_write_text(root.path_join("data/board.json"), JSON.stringify({
		"points": {"PT01": [-1234.5, 1.0, -112.23]},
	}, "  ", true))
	_write_text(root.path_join("data/items.json"), JSON.stringify({
		"names": {"boost": "加速·改"},
		"descriptions": {"boost": "本回合点数 +3（内容包）"},
		"weights": {"boost": 2.5},
	}, "  ", true))
	_write_text(root.path_join("data/skills.json"), JSON.stringify([
		{"id": "jianke", "name": "青锋破阵·改", "desc": "本回合移动 +3（内容包）"},
	], "  ", true))
	_write_text(root.path_join("themes/dusk/theme.json"), JSON.stringify({
		"ambient": 0.99, "sky": "sky.png", "sky_energy": 1.23,
	}, "  ", true))
	_write_png(root.path_join("themes/dusk/sky.png"), Color(1, 0, 1, 1))

	var manifest := {
		"format": 1, "game": "leiyu", "id": PACK_ID, "name": "雷域内容包验证",
		"type": "content", "version": GOOD_VER,
		"min_client": "1.1.1", "priority": 50, "depends_on": [],
		"files": _files_of(root),
	}
	manifest["signature"] = {
		"alg": "hmac-sha256", "key_id": "demo",
		"value": CP.sign_manifest(manifest),
	}
	_write_text(root.path_join("pack.json"), JSON.stringify(manifest, "  ", true))
	var r: Dictionary = CP.install_from_dir(root, true)
	if bool(r.get("ok", false)):
		print("CONTENT_SELFTEST install_ok id=%s v=%s path=%s" % [PACK_ID, GOOD_VER, String(r.get("path", ""))])
	else:
		print("CONTENT_SELFTEST install_fail ", JSON.stringify(r))


func _install_bad() -> void:
	var root := "user://content/packs/%s/%s" % [PACK_ID, BAD_VER]
	_write_text(root.path_join("data/board.json"), JSON.stringify({
		"points": {"PT01": [999.0, 1.0, 0.0]},
	}, "  ", true))
	var manifest := {
		"format": 1, "game": "leiyu", "id": PACK_ID, "name": "坏包",
		"type": "content", "version": BAD_VER,
		"min_client": "1.1.1", "priority": 100, "depends_on": [],
		"files": [{
			"path": "data/board.json", "size": 0,
			"sha256": "0000000000000000000000000000000000000000000000000000000000000000",
		}],
	}
	_write_text(root.path_join("pack.json"), JSON.stringify(manifest, "  ", true))
	print("CONTENT_SELFTEST bad_written v=", BAD_VER)


func _verify_fallback() -> void:
	var ok := _report("verify_fallback", {
		"pt01_x": "-1234.5", "item_boost": "加速·改",
		"skill_jianke": "青锋破阵·改", "ambient": 0.99,
		"tex_prefix": "4x4@ff00ff",
	})
	var active := ",".join(CP.active_ids())
	if active.contains(BAD_VER):
		print("CONTENT_CHECK FAIL 坏包不应被激活 active=", active)
	else:
		print("CONTENT_CHECK PASS bad_pack_rejected active=", active)


# ------------------------------------------------------------------ 工具

func _clean_demo() -> void:
	_rmrf(ProjectSettings.globalize_path("user://content/packs/" + PACK_ID))
	_rmrf(ProjectSettings.globalize_path("user://_content_build/" + PACK_ID))
	if FileAccess.file_exists("user://content/state.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://content/state.json"))


func _files_of(root: String) -> Array:
	var out: Array = []
	_collect_files(ProjectSettings.globalize_path(root), "", out)
	return out


func _collect_files(abs_dir: String, rel: String, out: Array) -> void:
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	d.list_dir_begin()
	var name := d.get_next()
	while name != "":
		if name.begins_with(".") or name == "pack.json":
			name = d.get_next()
			continue
		var abs_path := abs_dir.path_join(name)
		var rel_path := name if rel == "" else rel + "/" + name
		if d.current_is_dir():
			_collect_files(abs_path, rel_path, out)
		else:
			out.append({
				"path": rel_path,
				"size": _file_size(abs_path),
				"sha256": CP.sha256_file(abs_path),
			})
		name = d.get_next()
	d.list_dir_end()


func _write_text(path: String, text: String) -> void:
	var abs := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(abs.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _write_png(path: String, color: Color) -> void:
	var abs := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(abs.get_base_dir())
	var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.fill(color)
	img.save_png(abs)


func _file_size(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return 0
	var n := f.get_length()
	f.close()
	return n


func _rmrf(abs_path: String) -> void:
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
