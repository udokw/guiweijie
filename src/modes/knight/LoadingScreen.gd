extends CanvasLayer
## 启动加载画面：按当前主题自适应，支持多张插画轮换 + 角色信息展示。
##  - 背景：按固定顺序读取 res://assets/shared/loadscreen/<theme_id>_1..3.jpg；
##    后台线程加载、0.5s 交叉淡入淡出；缺失时回退到该主题的渐变底色。
##    单次加载时间短于轮换间隔时只显示第一张，不强行切换。
##  - 角色：读取 res://assets/shared/data/characters.json，在左侧信息区展示
##    棋子剪影 + 姓名 + 称号 + 箴言 + 两行简介；与背景轮换解耦，各自计时。
##    文件缺失或字段为空时整块隐藏，不显示空框。
##  - 配色：标题 / 阶段文字 / 进度条 / 描边全部来自下面的 THEME_STYLE 集中配置。
##  - 绘制：只有 2D 纯色带 / 折线 / 多边形 + Label，无 shader、无粒子。
##  - 进度只来自 Main 汇报的真实阶段完成度，不做任何假动画。

const BG_DIR := "res://assets/shared/loadscreen/"
const CHAR_DATA := "res://assets/shared/data/characters.json"
const BG_COUNT := 3
## 背景轮换间隔与交叉淡入淡出时长
const BG_INTERVAL := 3.2
const BG_FADE := 0.5
## 角色切换间隔与淡出/淡入时长
const CHAR_INTERVAL := 2.6
const CHAR_FADE_OUT := 0.24
const CHAR_FADE_IN := 0.34

## 每套主题一份加载画面配色。键与 Main.THEME_LABELS / Arena.THEMES 的主题 id 一致。
const THEME_STYLE := {
	"cozy": {
		"top": Color("a9d3e6"), "mid": Color("e9f3e4"), "bottom": Color("5c7f4e"),
		"accent": Color("f2c879"), "title": Color("fff8e8"), "sub": Color("6e7f62"),
		"stage": Color("ffe3a3"), "shadow": Color("bfa270"),
	},
	"dusk": {
		"top": Color("0e1026"), "mid": Color("2a1e44"), "bottom": Color("4a2e44"),
		"accent": Color("ffb46b"), "title": Color("ffe6c8"), "sub": Color("9b8bb4"),
		"stage": Color("ffc98a"), "shadow": Color("7a4a66"),
	},
	"frost": {
		"top": Color("0a1622"), "mid": Color("17384e"), "bottom": Color("2f5e70"),
		"accent": Color("aef0ff"), "title": Color("e8faff"), "sub": Color("8fb4c6"),
		"stage": Color("bff4ff"), "shadow": Color("3f8fb0"),
	},
	"ember": {
		"top": Color("170a08"), "mid": Color("3a1410"), "bottom": Color("5a2412"),
		"accent": Color("ffb84a"), "title": Color("ffe8c8"), "sub": Color("b98a6a"),
		"stage": Color("ffc66a"), "shadow": Color("8a3a18"),
	},
	"jade": {
		"top": Color("071410"), "mid": Color("123024"), "bottom": Color("1e4a36"),
		"accent": Color("a8ffd0"), "title": Color("e8fff2"), "sub": Color("7faf96"),
		"stage": Color("bfffe0"), "shadow": Color("2f7a56"),
	},
	"void": {
		"top": Color("08060f"), "mid": Color("1a1030"), "bottom": Color("2a1c4a"),
		"accent": Color("c8b8ff"), "title": Color("f0ecff"), "sub": Color("9a8fc0"),
		"stage": Color("d8ccff"), "shadow": Color("5a3fa0"),
	},
	"dune": {
		"top": Color("1a1208"), "mid": Color("3a2812"), "bottom": Color("5a3e1e"),
		"accent": Color("ffd166"), "title": Color("fff0d0"), "sub": Color("b99a6a"),
		"stage": Color("ffe08a"), "shadow": Color("8a5a20"),
	},
	"clock": {
		"top": Color("120e06"), "mid": Color("2e2414"), "bottom": Color("4a3a1e"),
		"accent": Color("ffbe66"), "title": Color("ffeed0"), "sub": Color("b49a6a"),
		"stage": Color("ffd08a"), "shadow": Color("8a5a1a"),
	},
	"suzhou": {
		"top": Color("0a1410"), "mid": Color("1a2a24"), "bottom": Color("2e3a32"),
		"accent": Color("9fe0b8"), "title": Color("f0fff4"), "sub": Color("8aa898"),
		"stage": Color("c0f0d0"), "shadow": Color("3a6a50"),
	},
	"taihe": {
		"top": Color("1a0806"), "mid": Color("3a1210"), "bottom": Color("5a1e16"),
		"accent": Color("ffd166"), "title": Color("fff0d8"), "sub": Color("c09a7a"),
		"stage": Color("ffe08a"), "shadow": Color("8a2a1a"),
	},
	"pingyao": {
		"top": Color("0a1014"), "mid": Color("1a2830"), "bottom": Color("2e3e46"),
		"accent": Color("ffb066"), "title": Color("ffe8d8"), "sub": Color("8a9aa4"),
		"stage": Color("ffc080"), "shadow": Color("4a5a64"),
	},
	"lujiazui": {
		"top": Color("050810"), "mid": Color("0a1a2e"), "bottom": Color("102a44"),
		"accent": Color("66e0ff"), "title": Color("e8fbff"), "sub": Color("7fa8c0"),
		"stage": Color("8ff0ff"), "shadow": Color("136a8a"),
	},
	"venice": {
		"top": Color("081418"), "mid": Color("14303a"), "bottom": Color("1e4a4a"),
		"accent": Color("7fd8d0"), "title": Color("e8fff8"), "sub": Color("8ab0aa"),
		"stage": Color("9ff0e0"), "shadow": Color("2a6a66"),
	},
	"iceland": {
		"top": Color("06090a"), "mid": Color("101a1a"), "bottom": Color("1a2a28"),
		"accent": Color("9fffd8"), "title": Color("e8fff4"), "sub": Color("7fa090"),
		"stage": Color("b0ffe0"), "shadow": Color("2a6a56"),
	},
	"camp": {
		"top": Color("060a08"), "mid": Color("101e16"), "bottom": Color("1a2e20"),
		"accent": Color("bff0a0"), "title": Color("efffe0"), "sub": Color("8aa080"),
		"stage": Color("d0ffb0"), "shadow": Color("3a6a2a"),
	},
	"leiyu": {
		"top": Color("05080e"), "mid": Color("081420"), "bottom": Color("0b1b28"),
		"accent": Color("7fd8ff"), "title": Color("e8fbff"), "sub": Color("6d94a8"),
		"stage": Color("8fd8ff"), "shadow": Color("3f8fc4"),
	},
}
const DEFAULT_STYLE := {
	"top": Color("05080e"), "mid": Color("081420"), "bottom": Color("0b1b28"),
	"accent": Color("7fd8ff"), "title": Color("e8fbff"), "sub": Color("6d94a8"),
	"stage": Color("8fd8ff"), "shadow": Color("3f8fc4"),
}

## 内嵌绘制节点：Control 才能接收 _draw
class Painter extends Control:
	var screen = null

	func _draw() -> void:
		if screen != null:
			screen.paint_canvas(self)


class CharPanel extends Control:
	var screen = null

	func _draw() -> void:
		if screen != null:
			screen.paint_char_panel(self)


var _root: Control
var _paint: Painter
var _tex_a: TextureRect
var _tex_b: TextureRect
var _char_panel: CharPanel
var _char_name: Label
var _char_title: Label
var _char_motto: Label
var _char_intro: Label
var _title: Label
var _sub: Label
var _stage_label: Label
var _pct: Label
var _bar_rect := Rect2(0, 0, 100, 4)
var _stage := ""
var _frac := 0.0
var _t := 0.0
var _redraw_acc := 0.0
var _finishing := false
var _theme_label := ""

## 主题配色与背景轮换状态
var _style: Dictionary = DEFAULT_STYLE
var _bg_files: Array = []
var _bg_cache: Dictionary = {}
var _bg_job_path := ""
var _bg_job_index := -1
var _bg_job_slot := 0
var _bg_front := 0
var _bg_cur := -1
var _bg_visible := false
var _bg_elapsed := 0.0

## 角色信息状态
var _chars: Array = []
var _char_index := 0
var _char_elapsed := 0.0
var _char_fading := false
var _compact := false
var _char_path := CHAR_DATA
## 模式过滤：非空时只展示这些角色 id；一个都匹配不上时回退完整名单（24 人）。
var _char_filter: Array = []


func _ready() -> void:
	layer = 128
	_root = Control.new()
	_root.name = "LoadingRoot"
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 背景插画层：A/B 两层用于交叉淡入淡出；缺失时保持透明，由 paint_canvas 画渐变兜底
	_tex_a = _make_tex("ArtA")
	_tex_b = _make_tex("ArtB")

	_paint = Painter.new()
	_paint.name = "Paint"
	_paint.screen = self
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_paint)
	_paint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 角色信息区：背景、剪影由 _draw 完成，文字用 Label
	_char_panel = CharPanel.new()
	_char_panel.name = "CharInfo"
	_char_panel.screen = self
	_char_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_char_panel.visible = false
	_root.add_child(_char_panel)
	_char_name = _make_label("", 26, Color.WHITE, _char_panel)
	_char_title = _make_label("", 14, Color.WHITE, _char_panel)
	_char_motto = _make_label("", 12, Color.WHITE, _char_panel)
	_char_intro = _make_label("", 11, Color.WHITE, _char_panel)
	_char_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_char_motto.max_lines_visible = 2
	_char_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_char_intro.max_lines_visible = 2

	_title = _make_label("", 46, Color.WHITE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub = _make_label("骑士飞行棋 · 正在唤醒棋盘", 16, Color.WHITE)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_label = _make_label("正在启动", 15, Color.WHITE)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pct = _make_label("0%", 16, Color.WHITE)
	_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_root.resized.connect(_layout)
	_layout.call_deferred()
	_apply_style()
	_load_characters(_char_path)


func _make_tex(node_name: String) -> TextureRect:
	var t := TextureRect.new()
	t.name = node_name
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate = Color(1, 1, 1, 0)
	_root.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return t


func _make_label(text: String, size: int, color: Color, parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ls := LabelSettings.new()
	ls.font_size = size
	ls.font_color = color
	ls.shadow_size = 5
	ls.shadow_color = Color(0, 0, 0, 0.35)
	l.label_settings = ls
	var p: Control = parent if parent != null else _root
	p.add_child(l)
	return l


## 主题切换：更新配色、标题、背景图列表与角色区尺寸。
func set_theme_id(theme_id: String, label := "") -> void:
	_style = THEME_STYLE.get(theme_id, DEFAULT_STYLE)
	_theme_label = label if label != "" else theme_id
	if _title != null:
		_title.text = _display_title(_theme_label)
	var n := _theme_label.length()
	var fs := 46
	if n >= 7:
		fs = 32
	elif n >= 5:
		fs = 38
	if _title != null:
		_title.label_settings.font_size = fs
	_apply_style()
	_setup_backgrounds(theme_id)


func set_characters_path(path: String) -> void:
	_char_path = path
	_load_characters(path)


## 按角色 id 过滤加载画面左侧名单；ids 为空表示不过滤。
func set_character_filter(ids: Array) -> void:
	_char_filter = ids.duplicate()
	_load_characters(_char_path)


func _display_title(label: String) -> String:
	if label.length() <= 2:
		var out := ""
		for ch in label:
			out += ch + "  "
		return out.strip_edges()
	return label


## 收集固定顺序的插画：<id>_1/2/3.(jpg|png)，另兼容单张 <id>.(jpg|png)。
func _setup_backgrounds(theme_id: String) -> void:
	_bg_files = []
	_bg_cache.clear()
	_bg_job_path = ""
	_bg_job_index = -1
	_bg_cur = -1
	_bg_front = 0
	_bg_visible = false
	_bg_elapsed = 0.0
	if _tex_a != null:
		_tex_a.texture = null
		_tex_a.modulate = Color(1, 1, 1, 0)
	if _tex_b != null:
		_tex_b.texture = null
		_tex_b.modulate = Color(1, 1, 1, 0)
	for i in BG_COUNT:
		for ext in [".jpg", ".png"]:
			var p: String = BG_DIR + theme_id + "_%d%s" % [i + 1, ext]
			if ResourceLoader.exists(p) and not _bg_files.has(p):
				_bg_files.append(p)
	for ext in [".jpg", ".png"]:
		var p2: String = BG_DIR + theme_id + ext
		if ResourceLoader.exists(p2) and not _bg_files.has(p2):
			_bg_files.append(p2)
	if _bg_files.is_empty():
		_paint.queue_redraw()
		return
	_request_bg(0, 0)


func _request_bg(index: int, slot: int) -> void:
	if index < 0 or index >= _bg_files.size() or _bg_job_path != "":
		return
	var path := String(_bg_files[index])
	_bg_job_index = index
	_bg_job_slot = slot
	if _bg_cache.has(path):
		_bg_job_path = ""
		_apply_bg(path, index, slot)
		return
	var err := ResourceLoader.load_threaded_request(path, "Texture2D")
	if err != OK:
		_bg_job_path = ""
		_bg_job_index = -1
		return
	_bg_job_path = path


func _poll_bg() -> void:
	if _bg_job_path == "":
		return
	var st := ResourceLoader.load_threaded_get_status(_bg_job_path)
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		var path := _bg_job_path
		var idx := _bg_job_index
		var slot := _bg_job_slot
		_bg_job_path = ""
		_bg_job_index = -1
		var tex := ResourceLoader.load_threaded_get(path) as Texture2D
		if tex != null:
			_bg_cache[path] = tex
			_apply_bg(path, idx, slot)
	elif st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_bg_job_path = ""
		_bg_job_index = -1


func _apply_bg(path: String, index: int, slot: int) -> void:
	var tex: Texture2D = _bg_cache.get(path)
	if tex == null or _tex_a == null:
		return
	var target := _tex_a if slot == 0 else _tex_b
	var other := _tex_b if slot == 0 else _tex_a
	target.texture = tex
	target.modulate = Color(1, 1, 1, 0)
	if _bg_cur < 0:
		# 第一张：0.35s 淡入
		var tw := create_tween()
		tw.tween_property(target, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
		_bg_visible = true
	else:
		# 轮换：两张交叉淡入淡出，不闪白、不跳变
		var tw2 := create_tween()
		tw2.parallel().tween_property(target, "modulate:a", 1.0, BG_FADE).set_trans(Tween.TRANS_SINE)
		tw2.parallel().tween_property(other, "modulate:a", 0.0, BG_FADE).set_trans(Tween.TRANS_SINE)
	_bg_front = slot
	_bg_cur = index
	_bg_elapsed = 0.0
	if _paint != null:
		_paint.queue_redraw()


## 角色数据：支持数组 / {"characters":[...]} / {id: {...}} 三种写法。
func _load_characters(path: String) -> void:
	_chars = []
	_char_index = 0
	_char_elapsed = 0.0
	if path == "" or not FileAccess.file_exists(path):
		_update_char_visibility()
		return
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_update_char_visibility()
		return
	var data = JSON.parse_string(f.get_as_text())
	var arr: Array = []
	if data is Array:
		arr = data
	elif data is Dictionary:
		if data.get("characters") is Array:
			arr = data["characters"]
		else:
			for k in data.keys():
				if data[k] is Dictionary:
					var item: Dictionary = data[k]
					if not item.has("id"):
						item["id"] = String(k)
					arr.append(item)
	# 模式过滤：匹配不到任何 id 时保留完整名单，避免别名缺失导致加载画面空白。
	if not _char_filter.is_empty():
		var filtered: Array = []
		for it0 in arr:
			if it0 is Dictionary and _char_filter.has(String(it0.get("id", ""))):
				filtered.append(it0)
		if not filtered.is_empty():
			arr = filtered
	for it in arr:
		if it is Dictionary and String(it.get("name", "")) != "":
			_chars.append(it)
	if _chars.is_empty():
		_update_char_visibility()
		return
	_apply_character(_chars[0])
	_char_panel.modulate = Color(1, 1, 1, 1)
	_update_char_visibility()


func _update_char_visibility() -> void:
	if _char_panel != null:
		_char_panel.visible = _chars.size() > 0 and not _finishing
	_layout()


func _s(c: Dictionary, key: String) -> String:
	var v = c.get(key, "")
	return String(v) if v != null else ""


func _apply_character(c: Dictionary) -> void:
	_char_name.text = _s(c, "name")
	var title := _s(c, "title")
	_char_title.text = title
	_char_title.visible = title != ""
	var motto := _s(c, "tagline")
	if motto == "":
		motto = _s(c, "motto")
	_char_motto.text = motto
	_char_motto.visible = motto != ""
	var intro := ""
	# 加载画面优先用 loadscreen_lines（两行短句），没有才退回 intro
	var lines = c.get("loadscreen_lines")
	if lines is Array:
		var parts: Array = []
		for line in lines:
			parts.append(String(line))
		intro = "\n".join(parts)
	elif lines is Dictionary:
		var body = lines.get("body")
		if body is Array:
			var parts2: Array = []
			for line in body:
				parts2.append(String(line))
			intro = "\n".join(parts2)
		elif lines.get("title") != null:
			intro = String(lines.get("title", ""))
	if intro == "":
		intro = _s(c, "intro")
	_char_intro.text = intro
	_char_intro.visible = intro != "" and not _compact
	_char_panel.queue_redraw()


func _cycle_character() -> void:
	if _finishing or _char_fading or _chars.size() <= 1:
		return
	_char_fading = true
	var tw := create_tween()
	tw.tween_property(_char_panel, "modulate:a", 0.0, CHAR_FADE_OUT).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if _finishing or not is_instance_valid(_char_panel):
		return
	_char_index = (_char_index + 1) % _chars.size()
	_apply_character(_chars[_char_index])
	var tw2 := create_tween()
	tw2.tween_property(_char_panel, "modulate:a", 1.0, CHAR_FADE_IN).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	_char_fading = false
	_char_elapsed = 0.0


## 验收用：立刻触发一次背景轮换 + 角色切换（不等待自然计时）。
func debug_cycle() -> void:
	if _bg_files.size() > 1 and _bg_job_path == "":
		var next := (_bg_cur + 1) % _bg_files.size()
		_request_bg(next, 1 - _bg_front)
	if _chars.size() > 1:
		_char_elapsed = CHAR_INTERVAL
	else:
		_char_elapsed = 0.0


func _apply_style() -> void:
	var title_c: Color = _style.get("title", Color.WHITE)
	var sub_c: Color = _style.get("sub", Color("8a9aaa"))
	var stage_c: Color = _style.get("stage", Color("8fd8ff"))
	var shadow_c: Color = _style.get("shadow", Color("3f8fc4"))
	var top_c: Color = _style.get("top", Color("05080e"))
	var light_theme := top_c.get_luminance() > 0.55
	if light_theme:
		# 浅色主题：标题改用该主题的深色（底部色压暗），阴影改为浅色柔光
		title_c = Color(_style.get("bottom", Color("5c7f4e"))).darkened(0.38)
		sub_c = sub_c.darkened(0.38)
		shadow_c = Color(1.0, 1.0, 1.0, 0.34)
	else:
		shadow_c = Color(shadow_c.r * 0.55, shadow_c.g * 0.55, shadow_c.b * 0.55, 0.66)
		# 深色主题：次级文字提亮，保证箴言 / 简介在暗底上可读
		sub_c = sub_c.lightened(0.28)
	for pair in [[_title, title_c, 8], [_sub, sub_c, 5], [_stage_label, stage_c, 5], [_pct, title_c, 5]]:
		var lb: Label = pair[0]
		if lb == null:
			continue
		lb.label_settings.font_color = pair[1]
		lb.label_settings.shadow_color = shadow_c
		lb.label_settings.shadow_size = int(pair[2])
	# 角色信息区：姓名用高光色，称号用强调色，箴言/简介用次级色
	var name_c := title_c
	var title_color: Color = _style.get("accent", Color("7fd8ff"))
	if _char_name != null:
		_char_name.label_settings.font_color = name_c
		_char_name.label_settings.shadow_color = shadow_c
		_char_name.label_settings.shadow_size = 6
	if _char_title != null:
		_char_title.label_settings.font_color = title_color
		_char_title.label_settings.shadow_color = shadow_c
	if _char_motto != null:
		_char_motto.label_settings.font_color = sub_c
		_char_motto.label_settings.shadow_color = shadow_c
	if _char_intro != null:
		_char_intro.label_settings.font_color = Color(sub_c.r, sub_c.g, sub_c.b, 0.92)
		_char_intro.label_settings.shadow_color = shadow_c
	if _paint != null:
		_paint.queue_redraw()
	if _char_panel != null:
		_char_panel.queue_redraw()


func _layout() -> void:
	var s := _root.size
	if s.x <= 1.0 or s.y <= 1.0:
		s = get_viewport().get_visible_rect().size
	# 窄屏（实际窗口宽度 < 1500px）收窄角色区，只留姓名 / 称号 / 箴言
	var win_w := get_window().size.x if get_window() != null else int(s.x)
	_compact = win_w < 1500
	var bw := minf(s.x * 0.54, 640.0)
	var bx := (s.x - bw) * 0.5
	var by := s.y * 0.84
	_bar_rect = Rect2(bx, by, bw, 4.0)
	_stage_label.position = Vector2(bx, by - 32.0)
	_stage_label.size = Vector2(bw - 90.0, 22.0)
	_pct.position = Vector2(bx + bw - 76.0, by - 36.0)
	_pct.size = Vector2(76.0, 26.0)
	_title.position = Vector2(0.0, s.y * 0.62)
	_title.size = Vector2(s.x, 64.0)
	_sub.position = Vector2(0.0, s.y * 0.62 + 62.0)
	_sub.size = Vector2(s.x, 28.0)
	_layout_char_panel(s)
	if _paint != null:
		_paint.queue_redraw()


## 角色区：宽屏约 300×300（对应 2560×1440 的 600×600 逻辑区），
## 锚在左侧中下段，底边留在进度条安全区之上；窄屏收窄到只放三行字。
func _layout_char_panel(s: Vector2) -> void:
	if _char_panel == null:
		return
	if _compact:
		var cw := minf(s.x * 0.36, 300.0)
		var ch := 118.0
		_char_panel.position = Vector2(18.0, s.y * 0.46)
		_char_panel.size = Vector2(cw, ch)
		_char_name.position = Vector2(14.0, 10.0)
		_char_name.size = Vector2(cw - 24.0, 26.0)
		_char_name.label_settings.font_size = 20
		_char_title.position = Vector2(14.0, 36.0)
		_char_title.size = Vector2(cw - 24.0, 20.0)
		_char_title.label_settings.font_size = 12
		_char_motto.position = Vector2(14.0, 58.0)
		_char_motto.size = Vector2(cw - 24.0, 40.0)
		_char_motto.label_settings.font_size = 11
		_char_motto.max_lines_visible = 2
		_char_intro.visible = false
	else:
		var cw2 := minf(s.x * 0.235, 300.0)
		var ch2 := minf(s.y * 0.40, 300.0)
		_char_panel.position = Vector2(s.x * 0.035, s.y * 0.30)
		_char_panel.size = Vector2(cw2, ch2)
		_char_name.position = Vector2(128.0, 24.0)
		_char_name.size = Vector2(cw2 - 142.0, 34.0)
		_char_name.label_settings.font_size = 26
		_char_title.position = Vector2(128.0, 56.0)
		_char_title.size = Vector2(cw2 - 142.0, 22.0)
		_char_title.label_settings.font_size = 14
		_char_motto.position = Vector2(128.0, 82.0)
		_char_motto.size = Vector2(cw2 - 142.0, 48.0)
		_char_motto.label_settings.font_size = 12
		_char_motto.max_lines_visible = 2
		_char_intro.position = Vector2(128.0, 132.0)
		_char_intro.size = Vector2(cw2 - 142.0, 90.0)
		_char_intro.label_settings.font_size = 11
		_char_intro.max_lines_visible = 2
		_char_intro.visible = _char_intro.text != ""
	if _char_panel.visible:
		_char_panel.queue_redraw()


## 由 Main 汇报真实阶段：stage = 阶段名，percent = 0..100 的累计完成度。
func set_progress(stage: String, percent: float) -> void:
	if _finishing:
		return
	_stage = stage
	_frac = clampf(percent, 0.0, 100.0) / 100.0
	if _stage_label != null:
		_stage_label.text = stage
	if _pct != null:
		_pct.text = "%d%%" % roundi(_frac * 100.0)
	if _paint != null:
		_paint.queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_redraw_acc += delta
	_poll_bg()
	if not _finishing:
		# 背景轮换：只在有 ≥2 张、且加载持续时间够长时才切，短加载不强行切
		if _bg_visible and _bg_files.size() > 1 and _bg_job_path == "":
			_bg_elapsed += delta
			if _bg_elapsed >= BG_INTERVAL:
				_bg_elapsed = 0.0
				var next := (_bg_cur + 1) % _bg_files.size()
				_request_bg(next, 1 - _bg_front)
		# 角色轮换：与背景各自计时，组合自然错开
		if _char_panel != null and _char_panel.visible and not _char_fading and _chars.size() > 1:
			_char_elapsed += delta
			if _char_elapsed >= CHAR_INTERVAL:
				_cycle_character()
	# 10fps 的雷光微动足够，避免加载画面本身吃帧
	if _redraw_acc >= 0.1:
		_redraw_acc = 0.0
		if _paint != null:
			_paint.queue_redraw()


func paint_canvas(p: Control) -> void:
	var s := p.size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	var bg_top: Color = _style.get("top", Color("05080e"))
	var bg_mid: Color = _style.get("mid", Color("081420"))
	var bg_bottom: Color = _style.get("bottom", Color("0b1b28"))
	var accent: Color = _style.get("accent", Color("7fd8ff"))
	var title_c: Color = _style.get("title", Color("e8fbff"))
	if _bg_visible:
		# 插画已就位：只压一层自上而下加深的暗角，保证文字与进度条可读
		var bands := 16
		for i in bands:
			var t := float(i) / float(bands - 1)
			var a := lerpf(0.04, 0.62, t * t)
			p.draw_rect(Rect2(0.0, float(i) * s.y / float(bands), s.x,
				ceilf(s.y / float(bands)) + 1.0), Color(0.0, 0.0, 0.0, a))
	else:
		# 渐变兜底（24 段纯色带）
		var bands2 := 24
		var bh := ceilf(s.y / float(bands2)) + 1.0
		for i in bands2:
			var t := float(i) / float(bands2 - 1)
			var c := bg_top.lerp(bg_mid, t * 2.0) if t < 0.5 else bg_mid.lerp(bg_bottom, (t - 0.5) * 2.0)
			p.draw_rect(Rect2(0.0, float(i) * s.y / float(bands2), s.x, bh), c)
		var edge := Color(0.0, 0.0, 0.0, 0.22)
		p.draw_rect(Rect2(0.0, 0.0, s.x, 60.0), edge)
		p.draw_rect(Rect2(0.0, s.y - 60.0, s.x, 60.0), edge)
		p.draw_rect(Rect2(0.0, 0.0, 70.0, s.y), edge)
		p.draw_rect(Rect2(s.x - 70.0, 0.0, 70.0, s.y), edge)
		# 文字区压暗：浅色主题下保证标题与阶段文字可读
		var scrim_bands := 20
		for i in scrim_bands:
			var t2 := float(i) / float(scrim_bands - 1)
			p.draw_rect(Rect2(0.0, s.y * (0.50 + 0.50 * t2), s.x, s.y * 0.5 / float(scrim_bands) + 1.0),
				Color(0.0, 0.0, 0.0, 0.36 * pow(t2, 0.7)))
		# 远景雷光：低频抖动折线，纯装饰；浅色主题不放雷电
		if bg_top.get_luminance() < 0.55:
			_bolt(p, s.x * 0.16, -24.0, s.x * 0.23, s.y * 0.50, 0.7, 0.14, accent, title_c)
			_bolt(p, s.x * 0.84, -30.0, s.x * 0.77, s.y * 0.44, 2.3, 0.11, accent, title_c)
			_bolt(p, s.x * 0.60, -18.0, s.x * 0.65, s.y * 0.38, 4.1, 0.07, accent, title_c)
	p.draw_rect(Rect2(0.0, s.y * 0.92, s.x, 2.0), Color(accent.r, accent.g, accent.b, 0.10))
	var bar := _bar_rect
	p.draw_rect(bar, Color(accent.r, accent.g, accent.b, 0.14))
	if _frac > 0.0:
		var fw := maxf(2.0, bar.size.x * _frac)
		p.draw_rect(Rect2(bar.position, Vector2(fw, bar.size.y)), accent)
		p.draw_rect(Rect2(bar.position + Vector2(fw - 2.0, -2.0), Vector2(3.0, bar.size.y + 4.0)), title_c)
		p.draw_rect(Rect2(bar.position + Vector2(0.0, bar.size.y), Vector2(fw, 6.0)),
			Color(accent.r, accent.g, accent.b, 0.10))
	var sweep := lerpf(-0.25, 1.25, fmod(_t * 0.16, 1.0))
	var sx := bar.position.x + bar.size.x * sweep
	p.draw_rect(Rect2(sx - 40.0, bar.position.y - 1.0, 80.0, bar.size.y + 2.0),
		Color(title_c.r, title_c.g, title_c.b, 0.05))


func _bolt(p: Control, x0: float, y0: float, x1: float, y1: float, ph: float, a: float,
		glow: Color, core: Color) -> void:
	var pts := PackedVector2Array()
	var n := 10
	for i in n:
		var t := float(i) / float(n - 1)
		var j := sin(t * 19.0 + _t * 1.7 + ph) * 13.0 + sin(t * 43.0 + _t * 3.9 + ph * 2.0) * 4.0
		pts.append(Vector2(lerpf(x0, x1, t) + j, lerpf(y0, y1, t)))
	p.draw_polyline(pts, Color(glow.r, glow.g, glow.b, a * 0.5), 3.2, true)
	p.draw_polyline(pts, Color(core.r, core.g, core.b, a), 1.4, true)


## 角色信息区：半透明底板 + 左侧强调线 + 棋子剪影（窄屏不画剪影）
func paint_char_panel(p: Control) -> void:
	var s := p.size
	if s.x <= 1.0 or s.y <= 1.0:
		return
	var accent: Color = _style.get("accent", Color("7fd8ff"))
	# 底板：中间略亮、上下收暗，避免变成一块生硬纯色
	var bands := 10
	for i in bands:
		var t := float(i) / float(bands - 1)
		p.draw_rect(Rect2(0.0, s.y * t, s.x, s.y / float(bands) + 1.0),
			Color(0.02 + accent.r * 0.03, 0.03 + accent.g * 0.03, 0.05 + accent.b * 0.03, 0.22 + 0.10 * sin(t * PI)))
	p.draw_rect(Rect2(0.0, 0.0, 2.0, s.y), Color(accent.r, accent.g, accent.b, 0.85))
	# 顶部 / 底部细线，给信息区一个边界
	p.draw_rect(Rect2(0.0, 0.0, s.x, 1.0), Color(accent.r, accent.g, accent.b, 0.35))
	p.draw_rect(Rect2(0.0, s.y - 1.0, s.x, 1.0), Color(accent.r, accent.g, accent.b, 0.18))
	if _compact:
		return
	# 骑士剪影（100×140 设计坐标映射到左侧区域）
	var art_x := 14.0
	var art_y := 34.0
	var art_w := minf(104.0, s.x * 0.36)
	var art_h := minf(196.0, s.y - 46.0)
	var sx := art_w / 100.0
	var sy := art_h / 140.0
	var center := Vector2(art_x + art_w * 0.5, art_y + art_h * 0.45)
	p.draw_circle(center, art_w * 0.62, Color(accent.r, accent.g, accent.b, 0.05))
	var pts := PackedVector2Array([
		Vector2(26, 132), Vector2(74, 132), Vector2(72, 112), Vector2(62, 100),
		Vector2(70, 86), Vector2(90, 78), Vector2(83, 62), Vector2(60, 56),
		Vector2(67, 38), Vector2(58, 16), Vector2(42, 32), Vector2(36, 18),
		Vector2(22, 42), Vector2(34, 64), Vector2(18, 88), Vector2(24, 110),
	])
	var poly := PackedVector2Array()
	for v in pts:
		poly.append(Vector2(art_x + v.x * sx, art_y + v.y * sy))
	p.draw_colored_polygon(poly, Color(accent.r, accent.g, accent.b, 0.20))
	var outline := poly.duplicate()
	outline.append(poly[0])
	p.draw_polyline(outline, Color(accent.r, accent.g, accent.b, 0.55), 1.6, true)
	# 底座
	p.draw_rect(Rect2(art_x + 14.0 * sx, art_y + art_h - 8.0 * sy, 58.0 * sx, 5.0 * sy),
		Color(accent.r, accent.g, accent.b, 0.35))
	# 眼睛
	p.draw_circle(Vector2(art_x + 52.0 * sx, art_y + 50.0 * sy), 2.2, Color(0.05, 0.07, 0.10, 0.9))


## 全部就绪后淡出：先让棋盘完成一帧绘制，再淡出 0.22s，避免闪一下棋盘。
func finish() -> void:
	if _finishing:
		return
	set_progress("完成", 100.0)
	_finishing = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_SINE)
	await tw.finished
	visible = false
	queue_free()
