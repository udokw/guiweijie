extends CanvasLayer
## 岔路决斗版 HUD：主菜单、四人状态、双骰、路线选择、三秒决斗、结算。
## 全部用代码搭建，保持原版的金色描边 + 深色半透明面板观感。

const D := preload("res://src/modes/party/PartyData.gd")

signal start_game(theme_id: String, style_index: int)
signal theme_previewed(theme_id: String)
signal character_previewed(index: int)
signal roll_pressed
signal die_chosen(index: int)
signal route_chosen(route: String)
signal action_chosen(action: String)
signal duel_done(choice: int)
signal choice_made(choice_id: String)
signal menu_pressed
signal save_requested
signal load_requested
signal quit_requested
signal pause_requested
signal resume_requested
signal look_sensitivity_changed(value: float)

const GOLD := Color("f0c878")
## 血条低血量呼吸：≤30% 触发，周期 3.2s，光晕透明度 0.10~0.26（慢、轻）
const HP_LOW_RATIO := 0.30
const HP_BREATH_PERIOD := 3.2
const HP_GLOW_MIN := 0.10
const HP_GLOW_MAX := 0.26
const TEXT := Color("f2ead8")
const MUTED := Color(1, 1, 1, 0.55)
const PANEL_BG := Color(0.035, 0.05, 0.085, 0.94)
const PANEL_SOFT := Color(0.04, 0.055, 0.09, 0.82)

var _save_store: SaveStore
var _menu: Control
var _front: Control
var _front_start: Button
var _front_continue: Button
var _front_status: Label
var _setup_start: Button
var _load_layer: Control
var _load_info: Label
var _load_read: Button
var _load_del: Button
var _load_back: Button
var _game: Control
var _route_layer: Control
var _duel_layer: Control
var _gameover_layer: Control
var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_body: Label
var _toast_tween: Tween

var _theme_idx := 1
var _char_idx := 0
var _theme_buttons: Array = []
var _char_buttons: Array = []
var _theme_title: Label
var _char_skill: Label

## 创建对局底部抽屉：与骑士模式同一套「贴边抽屉 + 把手」交互
var _setup_drawer: PanelContainer
var _setup_drawer_body: Control
var _setup_handle: Button
var _setup_drawer_open := true
var _setup_drawer_tween: Tween
var _setup_summary: Label
var _setup_prefetch: Label
const SETUP_DRAWER_H := 292.0
const SETUP_HANDLE_H := 38.0

var _turn_label: Label
var _step_hint: Label
var _cards: Array = []
var _log_text: RichTextLabel
var _log_lines: Array = []
var _log_panel: PanelContainer
var _log_toggle: Button
var _help_panel: PanelContainer
var _help_btn: Button
var _hide_btn: Button
var _hud_chrome: Array = []
var _ui_hidden := false
var _log_open := false

var _die_a: DieFace
var _die_b: DieFace
var _die_a_cap: Label
var _die_b_cap: Label
var _status: Label
var _buttons: HBoxContainer
var _dice_a := 1
var _dice_b := 1

var _duel_active := false
var _duel_time := 0.0
var _duel_side := 0
var _duel_atk: Label
var _duel_def: Label
var _duel_timer: Label
var _duel_bar: ProgressBar
var _duel_sub: Label
var _duel_result: Label
var _duel_buttons: HBoxContainer

var _choice_layer: Control
var _choice_panel: PanelContainer
var _choice_title: Label
var _choice_body: Label
var _choice_buttons: VBoxContainer
var _choice_active := false

var _center_label: Label

## 开局加载指示：重建棋盘/加载棋子期间盖一层静态提示，避免看起来像死机
var _busy_layer: Control
var _busy_label: Label

var _go_title: Label
var _go_body: Label

## 顶部队伍抽屉
var _drawer: PanelContainer
var _drawer_body: Control
var _drawer_btn: Button
var _drawer_open := true
var _drawer_tween: Tween
const DRAWER_OPEN_BOTTOM := 208.0
const DRAWER_CLOSED_BOTTOM := 58.0

## 掷骰点数选择浮层：贴右侧，非模态（不挡棋盘操作）
var _die_popup: PanelContainer
var _die_popup_btns: VBoxContainer
var _die_popup_title: Label

## 沉浸模式头顶血条：2D 投影叠层
var _hp_layer: Control
var _hp_bars: Array = []
var _hp_prev: Dictionary = {}
## 队伍卡里的迷你血条：与头顶血条共用低血阈值/呼吸参数/队伍色
var _card_bars: Array = []
var _card_prev: Dictionary = {}
var _hp_clock := 0.0

## ESC 游戏菜单 / 设置
var _pause_layer: Control
var _pause_panel: PanelContainer
var _pause_title: Label
var _pause_sub: Label
var _pause_resume: Button
var _pause_save: Button
var _pause_load: Button
var _pause_settings_btn: Button
var _pause_home: Button
var _pause_quit: Button
var _settings_only := false
var _pause_status_label: Label
var _settings_box: VBoxContainer
var _vol_slider: HSlider
var _scale_slider: HSlider
var _sens_slider: HSlider
var _vol_value: Label
var _scale_value: Label
var _sens_value: Label
var _pause_open := false

const SETTINGS_PATH := "user://settings.json"
const SAVE_PATH := "user://save_party.json"


class HpBar extends Control:
	var hp := 20
	var max_hp := 20
	var col := Color("e0503f")
	var flash := 0.0
	## 低血量：外圈用队伍色做缓慢呼吸光晕；glow 由 Hud 每帧写入当前透明度
	var glow := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(112, 16)
		custom_minimum_size = size

	func _draw() -> void:
		var w := size.x
		var h := 15.0
		# 低血量呼吸光晕：多层队伍色描边，只做外圈，不改变填充色
		if glow > 0.001:
			var a := glow
			for i in 3:
				var grow := 2.0 + 2.2 * float(i)
				var ring := StyleBoxFlat.new()
				ring.bg_color = Color(0, 0, 0, 0)
				ring.border_color = Color(col.r, col.g, col.b, a * (1.0 - 0.24 * float(i)))
				ring.set_border_width_all(2)
				ring.set_corner_radius_all(8)
				draw_style_box(ring, Rect2(-grow, -grow, w + grow * 2.0, h + grow * 2.0))
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.02, 0.03, 0.05, 0.82)
		bg.border_color = Color(0, 0, 0, 0.65)
		bg.set_border_width_all(1)
		bg.set_corner_radius_all(7)
		draw_style_box(bg, Rect2(0, 0, w, h))
		var ratio := clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
		var fill_rect := Rect2(1.5, 1.5, maxf(0.0, (w - 3.0) * ratio), h - 3.0)
		if ratio > 0.0:
			# 底色永远是队伍色；受伤只在外圈闪一下白边，绝不把蓝队染成红队
			var fill := StyleBoxFlat.new()
			fill.bg_color = col
			fill.set_corner_radius_all(6)
			draw_style_box(fill, fill_rect)
		var border := StyleBoxFlat.new()
		border.bg_color = Color(0, 0, 0, 0)
		border.border_color = Color(1, 1, 1, 0.82)
		border.set_border_width_all(1)
		border.set_corner_radius_all(7)
		draw_style_box(border, Rect2(0, 0, w, h))
		# 极轻的受伤反馈：只闪一圈白色描边，位置完全不动
		if flash > 0.01:
			var fa := 0.42 * clampf(flash * 1.6, 0.0, 1.0)
			var fl := StyleBoxFlat.new()
			fl.bg_color = Color(0, 0, 0, 0)
			fl.border_color = Color(1, 1, 1, fa)
			fl.set_border_width_all(2)
			fl.set_corner_radius_all(8)
			draw_style_box(fl, Rect2(-1.5, -1.5, w + 3.0, h + 3.0))
		var font := ThemeDB.fallback_font
		var text := "%d/%d" % [hp, max_hp]
		var fs := 11
		var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var pos := Vector2((w - ts.x) * 0.5, h * 0.5 + float(fs) * 0.36)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.92))
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.98))


## 队伍卡里的迷你血条：同一阈值、同一呼吸节奏、同一队伍色
class CardHpBar extends Control:
	var hp := 20
	var max_hp := 20
	var col := Color("e0503f")
	var flash := 0.0
	var glow := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(0, 6)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w := size.x
		var h := maxf(5.0, size.y)
		if glow > 0.001:
			var a := glow
			var halo := StyleBoxFlat.new()
			halo.bg_color = Color(col.r, col.g, col.b, a * 0.35)
			halo.set_corner_radius_all(5)
			draw_style_box(halo, Rect2(-2.0, -2.0, w + 4.0, h + 4.0))
			var ring := StyleBoxFlat.new()
			ring.bg_color = Color(0, 0, 0, 0)
			ring.border_color = Color(col.r, col.g, col.b, a)
			ring.set_border_width_all(1)
			ring.set_corner_radius_all(4)
			draw_style_box(ring, Rect2(-1.5, -1.5, w + 3.0, h + 3.0))
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.02, 0.03, 0.05, 0.85)
		bg.set_corner_radius_all(3)
		draw_style_box(bg, Rect2(0, 0, w, h))
		var ratio := clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
		if ratio > 0.0:
			var fill := StyleBoxFlat.new()
			fill.bg_color = col
			fill.set_corner_radius_all(3)
			draw_style_box(fill, Rect2(0, 0, maxf(0.0, w * ratio), h))
		if flash > 0.01:
			var fa := 0.42 * clampf(flash * 1.6, 0.0, 1.0)
			var fl := StyleBoxFlat.new()
			fl.bg_color = Color(0, 0, 0, 0)
			fl.border_color = Color(1, 1, 1, fa)
			fl.set_border_width_all(1)
			fl.set_corner_radius_all(4)
			draw_style_box(fl, Rect2(-1.0, -1.0, w + 2.0, h + 2.0))


class DieFace extends Control:
	var value := 1
	var accent := Color("ffe6b8")

	func _init(v := 1, col := Color("ffe6b8")) -> void:
		value = clampi(v, 1, 6)
		accent = col
		custom_minimum_size = Vector2(60, 60)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_value(v: int) -> void:
		value = clampi(v, 1, 6)
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.07, 0.085, 0.13, 0.97)
		sb.border_color = accent
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		draw_style_box(sb, r)
		var pips := {
			1: [4], 2: [0, 8], 3: [0, 4, 8],
			4: [0, 2, 6, 8], 5: [0, 2, 4, 6, 8], 6: [0, 2, 3, 5, 6, 8],
		}
		var list: Array = pips.get(value, [4])
		var rr: float = minf(size.x, size.y) * 0.085
		for k in list:
			var col: int = int(k) % 3
			var row: int = int(k) / 3
			var c := Vector2(size.x * (0.22 + 0.28 * float(col)), size.y * (0.22 + 0.28 * float(row)))
			draw_circle(c, rr, accent)


func _ready() -> void:
	_save_store = SaveStore.new("party")
	layer = 8
	# 暂停时菜单仍要响应输入与滑杆
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_menu(root)
	_build_front(root)
	_build_load_screen(root)
	_build_game(root)
	_build_route(root)
	_build_duel(root)
	_build_choice(root)
	_build_gameover(root)
	_build_toast(root)
	_build_die_popup(root)
	_build_hp_overlay(root)
	_build_pause(root)
	_build_busy(root)
	_apply_menu_defaults()
	set_process(true)
	call_deferred("_load_settings")


# ---------------------------------------------------------------- 样式工具

func _style(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _btn_style(bg: Color, border: Color, radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


func _panel(bg := PANEL_BG, border := Color(1, 1, 1, 0.12), bw := 1, radius := 16) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(bg, border, bw, radius))
	return p


func _btn(text: String, min_size := Vector2(120, 38), fs := 15) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.28))
	b.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.12)))
	b.add_theme_stylebox_override("hover", _btn_style(Color(1, 1, 1, 0.13), GOLD))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(1, 1, 1, 0.20), GOLD))
	b.add_theme_stylebox_override("disabled", _btn_style(Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.05)))
	# 键盘焦点只用金色描边提示，不改变按钮底色
	b.add_theme_stylebox_override("focus", _btn_style(Color(0, 0, 0, 0), Color("ffe6b8"), 12))
	return b


## 主菜单按钮：允许键盘焦点，悬停/按下沿用 _btn 的样式
func _menu_btn(text: String, min_size := Vector2(380, 48), fs := 19) -> Button:
	var b := _btn(text, min_size, fs)
	b.focus_mode = Control.FOCUS_ALL
	return b


func _label(text: String, size := 15, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## 队伍唯一色源：队伍卡、头顶血条、回合文字都用这里，杜绝各写一份颜色
func _team_color(t: int) -> Color:
	return D.TEAM_COLORS[posmod(t, D.TEAM_COLORS.size())]


## 低血量呼吸：0 = 最暗，1 = 最亮；周期 3.2s，起始为暗端
func hp_pulse() -> float:
	return 0.5 - 0.5 * cos(_hp_clock * TAU / HP_BREATH_PERIOD)


func _hp_glow_alpha() -> float:
	return lerpf(HP_GLOW_MIN, HP_GLOW_MAX, hp_pulse())


# ---------------------------------------------------------------- 主菜单

func _build_menu(root: Control) -> void:
	_menu = Control.new()
	_menu.name = "Menu"
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(_menu)
	root.add_child(_menu)

	# 贴底抽屉：默认展开，点把手收起后整块滑出屏幕，只留把手，把 3D 画面让出来
	var panel := PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 12
	panel.offset_right = -12
	panel.offset_bottom = -SETUP_HANDLE_H
	panel.offset_top = -SETUP_HANDLE_H - SETUP_DRAWER_H
	panel.clip_contents = true
	var ps := _style(Color(0.028, 0.04, 0.07, 0.95), Color(1, 1, 1, 0.14), 1, 18)
	ps.corner_radius_bottom_left = 4
	ps.corner_radius_bottom_right = 4
	panel.add_theme_stylebox_override("panel", ps)
	_menu.add_child(panel)
	_setup_drawer = panel

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(holder)
	var vb := _vbox(8)
	_full(vb)
	holder.add_child(vb)
	_setup_drawer_body = holder

	var head := _hbox(12)
	vb.add_child(head)
	var head_title := _label("创 建 对 局", 22, Color("ffe6b8"))
	head_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(head_title)
	_setup_summary = _label("", 13, Color("d9c9a8"))
	_setup_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_setup_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_setup_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_setup_summary)
	_setup_prefetch = _label("", 11, Color("9fe0ff"))
	_setup_prefetch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_setup_prefetch)
	var collapse := _btn("收起 ▾", Vector2(76, 26), 12)
	collapse.pressed.connect(func(): _set_setup_drawer(false))
	head.add_child(collapse)

	var row := _hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(row)

	# 主题
	var left := _vbox(5)
	left.custom_minimum_size = Vector2(378, 0)
	row.add_child(left)
	left.add_child(_label("① 棋盘主题（16 套，点选即时预览）", 14, GOLD))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 5)
	left.add_child(grid)
	for i in D.THEME_IDS.size():
		var b := _btn(D.THEME_SHORT[i], Vector2(90, 32), 13)
		var idx := i
		b.pressed.connect(func(): _pick_theme(idx))
		grid.add_child(b)
		_theme_buttons.append(b)
	_theme_title = _label(D.THEME_NAMES[_theme_idx], 13, Color("d9c9a8"))
	left.add_child(_theme_title)

	# 角色
	var right := _vbox(5)
	right.custom_minimum_size = Vector2(530, 0)
	row.add_child(right)
	right.add_child(_label("② 你的角色（12 位国风骑士）", 14, GOLD))
	var cgrid := GridContainer.new()
	cgrid.columns = 4
	cgrid.add_theme_constant_override("h_separation", 6)
	cgrid.add_theme_constant_override("v_separation", 5)
	right.add_child(cgrid)
	for i in D.CHARACTERS.size():
		var ch: Dictionary = D.CHARACTERS[i]
		var b := _btn("%s · %s" % [ch["name"], ch["skill"]], Vector2(128, 32), 12)
		var idx2 := i
		b.pressed.connect(func(): _pick_char(idx2))
		cgrid.add_child(b)
		_char_buttons.append(b)
	_char_skill = _label("", 12, Color("cfe8d8"))
	_char_skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_char_skill)

	var bottom := _hbox(14)
	vb.add_child(bottom)
	var note := _label("双骰：一颗走格，另一颗放技能/道具 · 先跑完 40 格进入中央战场", 11, MUTED)
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bottom.add_child(note)
	var back := _btn("返 回", Vector2(96, 40), 15)
	back.focus_mode = Control.FOCUS_ALL
	back.pressed.connect(func(): show_main_menu())
	bottom.add_child(back)
	var start := _btn("开 始 游 戏", Vector2(190, 40), 18)
	start.focus_mode = Control.FOCUS_ALL
	start.add_theme_stylebox_override("normal", _btn_style(Color("c99a4e"), Color("ffe0a0"), 12))
	start.add_theme_stylebox_override("hover", _btn_style(Color("e0b060"), Color("fff0c0"), 12))
	start.add_theme_stylebox_override("pressed", _btn_style(Color("b5863f"), Color("fff0c0"), 12))
	start.add_theme_color_override("font_color", Color("1a1206"))
	start.add_theme_color_override("font_hover_color", Color("1a1206"))
	start.pressed.connect(func(): start_game.emit(D.THEME_IDS[_theme_idx], _char_idx))
	bottom.add_child(start)
	_setup_start = start

	# 常驻把手：抽屉收起后仍贴底，显示当前选择，点它展开
	_setup_handle = Button.new()
	_setup_handle.anchor_left = 0.5
	_setup_handle.anchor_right = 0.5
	_setup_handle.anchor_top = 1.0
	_setup_handle.anchor_bottom = 1.0
	_setup_handle.offset_left = -170.0
	_setup_handle.offset_right = 170.0
	_setup_handle.offset_top = -SETUP_HANDLE_H + 4.0
	_setup_handle.offset_bottom = -6.0
	_setup_handle.focus_mode = Control.FOCUS_NONE
	_setup_handle.add_theme_font_size_override("font_size", 13)
	var hs := _btn_style(Color(0.05, 0.072, 0.115, 0.94), Color(GOLD.r, GOLD.g, GOLD.b, 0.62), 10)
	hs.corner_radius_bottom_left = 4
	hs.corner_radius_bottom_right = 4
	_setup_handle.add_theme_stylebox_override("normal", hs)
	_setup_handle.add_theme_stylebox_override("hover", _btn_style(Color(0.10, 0.085, 0.05, 0.96), GOLD, 10))
	_setup_handle.add_theme_stylebox_override("pressed", _btn_style(Color(0.14, 0.11, 0.06, 0.98), GOLD, 10))
	_setup_handle.add_theme_color_override("font_color", Color("ffe6b8"))
	_setup_handle.pressed.connect(_toggle_setup_drawer)
	_menu.add_child(_setup_handle)

	# 创建对局屏由主菜单的「开始游戏」进入，默认不显示
	_menu.visible = false


func _toggle_setup_drawer() -> void:
	_set_setup_drawer(not _setup_drawer_open)


func _set_setup_drawer(open: bool, animate := true) -> void:
	_setup_drawer_open = open
	if _setup_drawer == null or _setup_drawer_body == null:
		return
	_paint_setup_summary()
	if _setup_drawer_tween != null and _setup_drawer_tween.is_valid():
		_setup_drawer_tween.kill()
	var target := -SETUP_HANDLE_H - SETUP_DRAWER_H if open else -SETUP_HANDLE_H
	if not animate:
		_setup_drawer.offset_top = target
		_setup_drawer_body.visible = open
		return
	if open:
		_setup_drawer_body.visible = true
	_setup_drawer_tween = create_tween()
	_setup_drawer_tween.tween_property(_setup_drawer, "offset_top", target, 0.24) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_setup_drawer_tween.tween_callback(func():
		if not _setup_drawer_open:
			_setup_drawer_body.visible = false)


func _paint_setup_summary() -> void:
	if _setup_summary != null:
		_setup_summary.text = "%s · %s" % [D.THEME_NAMES[_theme_idx], D.CHARACTERS[_char_idx]["name"]]
	if _setup_handle != null:
		_setup_handle.text = "%s 创建对局 · %s / %s" % [
			"▾" if _setup_drawer_open else "▸",
			D.THEME_NAMES[_theme_idx], D.CHARACTERS[_char_idx]["name"]]


## 资源预载进度（进入创建界面时由 Game 推送）
func set_prefetch_status(text: String) -> void:
	if _setup_prefetch != null:
		_setup_prefetch.text = text


# ---------------------------------------------------------------- 启动主菜单

func _build_front(root: Control) -> void:
	_front = Control.new()
	_front.name = "Front"
	_full(_front)
	_front.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_front)

	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.012, 0.024, 0.58)
	_full(dim)
	_front.add_child(dim)

	var title := _label("岔 路 决 斗", 58, Color("ffe6b8"))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.offset_top = 66
	title.offset_bottom = 152
	_front.add_child(title)

	var sub := _label("单 机 四 人 局 · 你 + 3 名 AI", 18, Color("d9c9a8"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.anchor_left = 0.0
	sub.anchor_right = 1.0
	sub.offset_top = 156
	sub.offset_bottom = 186
	_front.add_child(sub)

	var panel := _panel(Color(0.028, 0.04, 0.07, 0.94), Color(1, 1, 1, 0.14), 1, 20)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -240
	panel.offset_right = 240
	panel.offset_top = -160
	panel.offset_bottom = 280
	_front.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var vb := _vbox(8)
	margin.add_child(vb)

	var head := _label("主 菜 单", 24, GOLD)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(head)
	vb.add_child(HSeparator.new())

	_front_start = _menu_btn("开 始 游 戏")
	_front_start.add_theme_stylebox_override("normal", _btn_style(Color("c99a4e"), Color("ffe0a0"), 12))
	_front_start.add_theme_stylebox_override("hover", _btn_style(Color("e0b060"), Color("fff0c0"), 12))
	_front_start.add_theme_stylebox_override("pressed", _btn_style(Color("b5863f"), Color("fff0c0"), 12))
	_front_start.add_theme_color_override("font_color", Color("1a1206"))
	_front_start.add_theme_color_override("font_hover_color", Color("1a1206"))
	_front_start.add_theme_color_override("font_focus_color", Color("1a1206"))
	_front_start.pressed.connect(func(): show_setup())
	vb.add_child(_front_start)

	_front_continue = _menu_btn("继 续 上 局")
	_front_continue.pressed.connect(func(): load_requested.emit())
	vb.add_child(_front_continue)

	var loadb := _menu_btn("读 取 进 度")
	loadb.pressed.connect(func(): _open_load_screen())
	vb.add_child(loadb)

	var settings := _menu_btn("设 置")
	settings.pressed.connect(func(): _open_settings_only())
	vb.add_child(settings)

	var quitb := _menu_btn("退 出 游 戏")
	quitb.pressed.connect(func(): quit_requested.emit())
	vb.add_child(quitb)

	vb.add_child(HSeparator.new())
	_front_status = _label("", 12, Color("c9c2b4"))
	_front_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_front_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_front_status)

	var hint := _label("↑ ↓ 选择 · Enter 确认 · Esc 返回", 11, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)


func _build_busy(root: Control) -> void:
	_busy_layer = Control.new()
	_busy_layer.name = "Busy"
	_full(_busy_layer)
	_busy_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_busy_layer.visible = false
	root.add_child(_busy_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.028, 0.72)
	_full(dim)
	_busy_layer.add_child(dim)
	var center := CenterContainer.new()
	_full(center)
	_busy_layer.add_child(center)
	var panel := _panel(Color(0.03, 0.045, 0.075, 0.96), GOLD, 1, 16)
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)
	var vb := _vbox(6)
	panel.add_child(vb)
	_busy_label = _label("载入对局…", 20, GOLD)
	_busy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_busy_label)
	var tip := _label("正在装配棋盘与棋子，请稍候", 12, MUTED)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tip)


func show_busy(text := "载入对局…") -> void:
	if _busy_layer == null:
		return
	_busy_label.text = text
	_busy_layer.visible = true


func hide_busy() -> void:
	if _busy_layer != null:
		_busy_layer.visible = false


func _build_load_screen(root: Control) -> void:
	_load_layer = Control.new()
	_load_layer.name = "LoadScreen"
	_full(_load_layer)
	_load_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_load_layer.visible = false
	root.add_child(_load_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.012, 0.024, 0.66)
	_full(dim)
	_load_layer.add_child(dim)
	var center := CenterContainer.new()
	_full(center)
	_load_layer.add_child(center)
	var panel := _panel(Color(0.028, 0.04, 0.07, 0.97), GOLD, 2, 18)
	panel.custom_minimum_size = Vector2(500, 0)
	center.add_child(panel)
	var vb := _vbox(12)
	panel.add_child(vb)
	var title := _label("读 取 进 度", 26, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	vb.add_child(HSeparator.new())
	_load_info = _label("", 14, TEXT)
	_load_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_load_info.custom_minimum_size = Vector2(0, 64)
	vb.add_child(_load_info)
	var row := _hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	_load_read = _menu_btn("读 取 存 档", Vector2(150, 44), 16)
	_load_read.pressed.connect(func():
		_load_layer.visible = false
		load_requested.emit())
	row.add_child(_load_read)
	_load_del = _menu_btn("删 除 存 档", Vector2(150, 44), 16)
	_load_del.pressed.connect(func(): _delete_save())
	row.add_child(_load_del)
	_load_back = _menu_btn("返 回", Vector2(120, 44), 16)
	_load_back.pressed.connect(func(): close_load_screen())
	row.add_child(_load_back)


func _read_save_summary() -> Dictionary:
	# 与 Game 共用同一份 SaveStore；旧版 user://save_party.json 会自动迁移。
	return SaveStore.party_payload(_save_store)


func _save_brief(data: Dictionary) -> String:
	var theme := String(data.get("theme", ""))
	var ti := D.THEME_IDS.find(theme)
	if ti >= 0:
		theme = D.THEME_NAMES[ti]
	return "第 %d 轮 · 总回合 %d · 主题 %s" % [
		int(data.get("round_index", 1)), int(data.get("turns", 0)), theme]


func refresh_save_state() -> void:
	if _front == null:
		return
	var data := _read_save_summary()
	var has_save := not data.is_empty()
	_front_continue.disabled = not has_save
	_front_status.text = ("存档就绪：%s" % _save_brief(data)) if has_save else "暂无存档 · 「继续上局」不可用"
	_refresh_load_screen()


func _refresh_load_screen() -> void:
	if _load_layer == null:
		return
	var data := _read_save_summary()
	var has_save := not data.is_empty()
	_load_read.disabled = not has_save
	_load_del.disabled = not has_save
	if has_save:
		_load_info.text = "本地存档：%s\n保存时间：%s" % [
			_save_brief(data), String(data.get("saved_at", "—"))]
	else:
		_load_info.text = "暂无存档。\n开始对局后，可在 ESC 菜单中「保存进度」，之后从这里读取。"


func _open_load_screen() -> void:
	_refresh_load_screen()
	_load_layer.visible = true
	call_deferred("_focus_load")


func close_load_screen() -> void:
	if _load_layer != null:
		_load_layer.visible = false


func _delete_save() -> void:
	SaveStore.delete_party(_save_store)
	refresh_save_state()
	call_deferred("_focus_load")


func _focus_front() -> void:
	if _front == null or not _front.visible:
		return
	if _front_continue != null and not _front_continue.disabled:
		_front_continue.grab_focus()
	elif _front_start != null:
		_front_start.grab_focus()


func _focus_load() -> void:
	if _load_layer == null or not _load_layer.visible:
		return
	if _load_read != null and not _load_read.disabled:
		_load_read.grab_focus()
	elif _load_back != null:
		_load_back.grab_focus()


func show_main_menu() -> void:
	_front.visible = true
	_menu.visible = false
	_game.visible = false
	_route_layer.visible = false
	_duel_layer.visible = false
	_gameover_layer.visible = false
	hide_choice()
	hide_die_popup()
	close_load_screen()
	_close_pause(false)
	if _hp_layer != null:
		_hp_layer.visible = false
	_duel_active = false
	refresh_save_state()
	call_deferred("_focus_front")


func show_setup() -> void:
	_front.visible = false
	_menu.visible = true
	_game.visible = false
	_route_layer.visible = false
	_duel_layer.visible = false
	_gameover_layer.visible = false
	hide_choice()
	hide_die_popup()
	close_load_screen()
	_close_pause(false)
	if _hp_layer != null:
		_hp_layer.visible = false
	_duel_active = false
	_apply_menu_defaults()
	if _setup_start != null:
		call_deferred("_focus_setup")


func _focus_setup() -> void:
	if _menu != null and _menu.visible and _setup_start != null:
		_setup_start.grab_focus()


func _open_settings_only() -> void:
	if _pause_open:
		return
	_settings_only = true
	_pause_open = true
	_prepare_pause_ui(true)
	_pause_layer.visible = true
	call_deferred("_focus_pause")


func _focus_pause() -> void:
	if _pause_open and _pause_resume != null:
		_pause_resume.grab_focus()


func _apply_menu_defaults() -> void:
	_paint_theme_buttons()
	_paint_char_buttons()
	_set_setup_drawer(true, false)
	_paint_setup_summary()


func _pick_theme(i: int) -> void:
	_theme_idx = i
	_paint_theme_buttons()
	_paint_setup_summary()
	theme_previewed.emit(D.THEME_IDS[i])


func _pick_char(i: int) -> void:
	_char_idx = i
	_paint_char_buttons()
	_paint_setup_summary()
	character_previewed.emit(i)


func _paint_theme_buttons() -> void:
	for i in _theme_buttons.size():
		var b: Button = _theme_buttons[i]
		if i == _theme_idx:
			b.add_theme_stylebox_override("normal", _btn_style(Color(0.55, 0.42, 0.22, 0.78), GOLD, 9))
			b.add_theme_color_override("font_color", Color("ffe6b8"))
		else:
			b.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.1), 9))
			b.add_theme_color_override("font_color", TEXT)
	_theme_title.text = D.THEME_NAMES[_theme_idx]


func _paint_char_buttons() -> void:
	for i in _char_buttons.size():
		var b: Button = _char_buttons[i]
		if i == _char_idx:
			b.add_theme_stylebox_override("normal", _btn_style(Color(0.20, 0.42, 0.30, 0.82), Color("8ff0c0"), 9))
			b.add_theme_color_override("font_color", Color("eafff2"))
		else:
			b.add_theme_stylebox_override("normal", _btn_style(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.1), 9))
			b.add_theme_color_override("font_color", TEXT)
	var ch: Dictionary = D.CHARACTERS[_char_idx]
	_char_skill.text = "技能「%s」：%s（消耗 3 行动点，每局一次）" % [ch["skill"], ch["desc"]]


# ---------------------------------------------------------------- 对局 HUD

func _build_game(root: Control) -> void:
	_game = Control.new()
	_game.name = "GameUI"
	_game.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(_game)
	root.add_child(_game)

	# 顶部：抽屉式队伍面板。收起只留「第几轮 / 轮到谁 + 步骤」两行，展开显示四队卡片
	var drawer := _panel(Color(0.025, 0.035, 0.06, 0.74), Color(1, 1, 1, 0.10), 1, 12)
	drawer.anchor_left = 0.0
	drawer.anchor_right = 1.0
	drawer.offset_left = 8
	drawer.offset_right = -104
	drawer.offset_top = 6
	drawer.offset_bottom = DRAWER_OPEN_BOTTOM
	drawer.clip_contents = true
	_game.add_child(drawer)
	_hud_chrome.append(drawer)
	_drawer = drawer
	# 用普通 Control 包一层，隔断 VBox 的最小高度：收起时才不会被内容撑住
	var dvb_holder := Control.new()
	dvb_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawer.add_child(dvb_holder)
	var dvb := _vbox(3)
	_full(dvb)
	dvb_holder.add_child(dvb)

	var head := _hbox(8)
	dvb.add_child(head)
	_drawer_btn = _btn("▾ 队伍", Vector2(78, 24), 12)
	_drawer_btn.pressed.connect(_toggle_drawer)
	head.add_child(_drawer_btn)
	_turn_label = _label("", 14, GOLD)
	_turn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_turn_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_turn_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_turn_label.add_theme_constant_override("shadow_offset_x", 1)
	_turn_label.add_theme_constant_override("shadow_offset_y", 2)
	head.add_child(_turn_label)

	_step_hint = _label("", 10, Color("ffe6b8"))
	_step_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_step_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_step_hint.add_theme_constant_override("shadow_offset_x", 1)
	_step_hint.add_theme_constant_override("shadow_offset_y", 2)
	dvb.add_child(_step_hint)

	# 抽屉展开区：队伍卡 + 中央战场状态 + 双骰 + 行动按钮，全部收进同一块，底部不再常驻面板
	var body := _vbox(4)
	dvb.add_child(body)
	_drawer_body = body

	var top_row := _hbox(6)
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(top_row)
	for t in 4:
		var card := _panel(Color(0.03, 0.045, 0.075, 0.72), _team_color(t), 1, 10)
		card.custom_minimum_size = Vector2(0, 50)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(card)
		var cvb := _vbox(0)
		card.add_child(cvb)
		var h := _hbox(5)
		cvb.add_child(h)
		var dot := ColorRect.new()
		dot.color = _team_color(t)
		dot.custom_minimum_size = Vector2(9, 9)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dot)
		var nm := _label("", 13, TEXT)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nm)
		var tag := _label("", 10, Color("ffd9a0"))
		h.add_child(tag)
		var stat := _label("", 10, MUTED)
		stat.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cvb.add_child(stat)
		var cbar := CardHpBar.new()
		cbar.col = _team_color(t)
		cvb.add_child(cbar)
		_card_bars.append(cbar)
		_cards.append({"panel": card, "dot": dot, "name": nm, "tag": tag, "stat": stat, "hpbar": cbar})

	# 中央战场状态：并入抽屉展开区，不再单独占一条
	_center_label = _label("", 11, Color("c8b8ff"))
	_center_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_center_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_center_label.add_theme_constant_override("shadow_offset_x", 1)
	_center_label.add_theme_constant_override("shadow_offset_y", 2)
	body.add_child(_center_label)

	# 战报：默认收起为一个贴边小按钮，点开才显示半透明面板
	_log_toggle = _btn("战报", Vector2(0, 30), 12)
	_log_toggle.anchor_left = 0.0
	_log_toggle.anchor_top = 1.0
	_log_toggle.anchor_bottom = 1.0
	_log_toggle.offset_left = 8
	_log_toggle.offset_right = 250
	_log_toggle.offset_top = -40
	_log_toggle.offset_bottom = -8
	_log_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_log_toggle.pressed.connect(_toggle_log)
	_game.add_child(_log_toggle)
	_hud_chrome.append(_log_toggle)

	var log_panel := _panel(Color(0.03, 0.045, 0.08, 0.72), Color(1, 1, 1, 0.08), 1, 10)
	log_panel.anchor_left = 0.0
	log_panel.anchor_top = 1.0
	log_panel.anchor_bottom = 1.0
	log_panel.offset_left = 8
	log_panel.offset_right = 300
	log_panel.offset_top = -222
	log_panel.offset_bottom = -44
	log_panel.visible = false
	_game.add_child(log_panel)
	_log_panel = log_panel
	var lvb := _vbox(3)
	log_panel.add_child(lvb)
	var lh := _hbox(6)
	lvb.add_child(lh)
	var ltitle := _label("战 报", 12, GOLD)
	ltitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lh.add_child(ltitle)
	var lclose := _btn("收起", Vector2(54, 24), 11)
	lclose.pressed.connect(_toggle_log)
	lh.add_child(lclose)
	_log_text = RichTextLabel.new()
	_log_text.bbcode_enabled = false
	_log_text.scroll_following = true
	_log_text.custom_minimum_size = Vector2(0, 140)
	_log_text.add_theme_font_size_override("normal_font_size", 12)
	_log_text.add_theme_color_override("default_color", Color("d8d2c4"))
	lvb.add_child(_log_text)

	# 双骰 + 状态 + 行动按钮：从原底部常驻面板挪进抽屉，收起时只留顶部两行提示
	var main_row := _hbox(8)
	main_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(main_row)
	_die_a = DieFace.new(1, Color("ffd28a"))
	_die_a.custom_minimum_size = Vector2(34, 34)
	main_row.add_child(_die_a)
	_die_a_cap = _label("A·1", 10, MUTED)
	main_row.add_child(_die_a_cap)
	_die_b = DieFace.new(1, Color("9fe0ff"))
	_die_b.custom_minimum_size = Vector2(34, 34)
	main_row.add_child(_die_b)
	_die_b_cap = _label("B·1", 10, MUTED)
	main_row.add_child(_die_b_cap)
	_status = _label("", 12, Color("ffe6b8"))
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	main_row.add_child(_status)

	_buttons = _hbox(6)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(_buttons)

	# 右下角帮助 / 收起面板
	_help_btn = _btn("?", Vector2(30, 28), 14)
	_help_btn.anchor_left = 1.0
	_help_btn.anchor_right = 1.0
	_help_btn.anchor_top = 1.0
	_help_btn.anchor_bottom = 1.0
	_help_btn.offset_left = -74
	_help_btn.offset_right = -44
	_help_btn.offset_top = -42
	_help_btn.offset_bottom = -10
	_help_btn.pressed.connect(_toggle_help)
	_game.add_child(_help_btn)
	_hud_chrome.append(_help_btn)

	_hide_btn = _btn("收起面板", Vector2(88, 26), 11)
	_hide_btn.anchor_left = 1.0
	_hide_btn.anchor_right = 1.0
	_hide_btn.offset_left = -100
	_hide_btn.offset_right = -8
	_hide_btn.offset_top = 6
	_hide_btn.offset_bottom = 34
	_hide_btn.pressed.connect(_toggle_hud)
	_game.add_child(_hide_btn)

	var help_panel := _panel(Color(0.03, 0.045, 0.08, 0.90), Color(1, 1, 1, 0.10), 1, 10)
	help_panel.anchor_left = 1.0
	help_panel.anchor_right = 1.0
	help_panel.anchor_top = 1.0
	help_panel.anchor_bottom = 1.0
	help_panel.offset_left = -360
	help_panel.offset_right = -40
	help_panel.offset_top = -220
	help_panel.offset_bottom = -50
	help_panel.visible = false
	_game.add_child(help_panel)
	_help_panel = help_panel
	var help_text := _label("目标：跑完 40 格进入中央战场。\n中央战场：多人进场则决战；单人需守满 30 轮；唯一存活者已进场且无人可挑战时提前结算。\n岔路：安全 / 危险 +2 格 / 资源 +2 金币与护盾（少走 1 格）。\n双骰：一颗走格，另一颗放技能或买道具。\n镜头：左键拖动旋转，右键拖动平移，滚轮缩放，方向键/WASD 旋转，R 重置。", 11, Color(1, 1, 1, 0.72))
	help_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_panel.add_child(help_text)


func _toggle_drawer() -> void:
	_set_drawer(not _drawer_open)


## 抽屉展开/收起：只动画高度，内容裁切在面板内，不新增任何常驻提示条
func _set_drawer(open: bool, animate := true) -> void:
	_drawer_open = open
	if _drawer == null or _drawer_body == null:
		return
	_drawer_btn.text = "▾ 队伍" if open else "▸ 队伍"
	if _drawer_tween != null and _drawer_tween.is_valid():
		_drawer_tween.kill()
	var target := DRAWER_OPEN_BOTTOM if open else DRAWER_CLOSED_BOTTOM
	if not animate:
		_drawer.offset_bottom = target
		_drawer_body.visible = open
		return
	if open:
		_drawer_body.visible = true
	_drawer_tween = create_tween()
	_drawer_tween.tween_property(_drawer, "offset_bottom", target, 0.22) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_drawer_tween.tween_callback(func():
		if not _drawer_open:
			_drawer_body.visible = false)


func _toggle_log() -> void:
	_log_open = not _log_open
	_log_panel.visible = _log_open


func _toggle_help() -> void:
	_help_panel.visible = not _help_panel.visible


func _set_ui_hidden(hidden: bool) -> void:
	_ui_hidden = hidden
	for c in _hud_chrome:
		if is_instance_valid(c):
			c.visible = not hidden
	_hide_btn.text = "显示面板" if hidden else "收起面板"
	if hidden:
		_log_panel.visible = false
		_help_panel.visible = false
	else:
		_log_panel.visible = _log_open
	if _hp_layer != null:
		_hp_layer.visible = hidden and _game.visible


func _toggle_hud() -> void:
	_set_ui_hidden(not _ui_hidden)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if _load_layer != null and _load_layer.visible:
			close_load_screen()
		elif _pause_open:
			_close_pause(true)
		elif _gameover_layer.visible:
			# 结算界面按 ESC 直接回主菜单
			menu_pressed.emit()
		elif _front != null and _front.visible:
			pass
		elif _menu != null and _menu.visible:
			# 创建对局屏按 ESC 返回主菜单
			show_main_menu()
		elif _game.visible:
			_open_pause()
		return
	if event.keycode == KEY_TAB and not _pause_open and _game.visible:
		_toggle_hud()


func show_menu() -> void:
	# 兼容旧调用：创建对局屏现在只从主菜单进入
	show_setup()


func show_game() -> void:
	if _front != null:
		_front.visible = false
	_menu.visible = false
	_game.visible = true
	_route_layer.visible = false
	_duel_layer.visible = false
	_gameover_layer.visible = false
	hide_choice()
	hide_die_popup()
	_close_pause(false)
	_log_open = false
	if _log_panel != null:
		_log_panel.visible = false
	if _help_panel != null:
		_help_panel.visible = false
	if _ui_hidden:
		_set_ui_hidden(false)
	_set_drawer(true, false)


func update_players(players: Array, current: int) -> void:
	for t in _cards.size():
		if t >= players.size():
			continue
		var p: Dictionary = players[t]
		var c: Dictionary = _cards[t]
		c["dot"].color = _team_color(t)
		var alive := bool(p.get("alive", true))
		var you := not bool(p.get("is_ai", false))
		var tag := "你" if you else "AI"
		if not alive:
			tag = "淘汰"
		elif bool(p.get("in_center", false)):
			tag = ("你 · 中央" if you else "AI · 中央")
		c["name"].text = ("▶ " if t == current and alive else "") + "%s · %s" % [D.TEAM_NODES[t], p.get("char_name", "")]
		c["tag"].text = tag
		c["tag"].add_theme_color_override("font_color", Color("ffe6b8") if you else Color("9fc8ff"))
		if not alive:
			c["tag"].add_theme_color_override("font_color", Color("ff8a7a"))
		var status := _status_text(p)
		var bag := _bag_text(p)
		c["stat"].text = "HP %d/%d  金币 %d  进度 %d/%d  背 %s%s" % [
			int(p.get("hp", 0)), int(p.get("max_hp", 0)), int(p.get("coins", 0)),
			int(p.get("progress", 0)), int(p.get("goal_progress", 40)), bag, status,
		]
		var hp_now := int(p.get("hp", 0))
		var hp_max := maxi(1, int(p.get("max_hp", 1)))
		var cbar: CardHpBar = c.get("hpbar")
		if cbar != null:
			if _card_prev.has(t) and hp_now < int(_card_prev[t]):
				cbar.flash = 0.62
			_card_prev[t] = hp_now
			cbar.hp = hp_now
			cbar.max_hp = hp_max
			cbar.col = _team_color(t)
			cbar.glow = 0.0 if not alive else _hp_glow_alpha() if hp_now * 1.0 <= hp_max * HP_LOW_RATIO else 0.0
			cbar.queue_redraw()
		var border: Color = GOLD if t == current else _team_color(t).darkened(0.15)
		if not alive:
			border = Color(0.35, 0.35, 0.35, 0.6)
		var bw := 2 if t == current else 1
		c["panel"].add_theme_stylebox_override("panel", _style(
			Color(0.055, 0.07, 0.11, 0.86) if t == current else Color(0.03, 0.045, 0.075, 0.68),
			border, bw, 10))
		c["panel"].modulate = Color(1, 1, 1, 1.0 if alive else 0.55)


func _status_text(p: Dictionary) -> String:
	var parts: Array = []
	for st in p.get("statuses", []):
		var id := String(st.get("id", ""))
		if id == "":
			continue
		var n := {"haste": "疾", "slow": "缓", "focus": "专", "weak": "弱", "poison": "毒", "center_guard": "守"}
		parts.append("%s%d" % [n.get(id, id), int(st.get("turns", 1))])
	if bool(p.get("shield", false)):
		parts.append("盾")
	if parts.is_empty():
		return ""
	return " · " + " ".join(parts)


func _bag_text(p: Dictionary) -> String:
	var bag: Dictionary = p.get("bag", {})
	var cap := int(p.get("bag_capacity", 4))
	if bag.is_empty():
		return "0/%d" % cap
	var bits: Array = []
	for id in bag.keys():
		var defs: Dictionary = p.get("item_defs", {})
		var nm := String(defs.get(id, {}).get("name", id))
		bits.append("%s×%d" % [nm, int(bag[id])])
	return "%d/%d · %s" % [bag.size(), cap, " ".join(bits)]


func set_center(text: String) -> void:
	_center_label.text = text
	if text != "" and not _drawer_open:
		_set_drawer(true)


func set_turn(text: String, color: Color) -> void:
	_turn_label.text = text
	_turn_label.add_theme_color_override("font_color", color)


func set_step_hint(text: String) -> void:
	_step_hint.text = "→ " + text


func set_dice(a: int, b: int) -> void:
	_dice_a = a
	_dice_b = b
	_die_a.set_value(a)
	_die_b.set_value(b)
	_die_a_cap.text = "A·%d" % a
	_die_b_cap.text = "B·%d" % b


func _clear_buttons() -> void:
	for c in _buttons.get_children():
		c.queue_free()


func enable_roll(on: bool, text := "") -> void:
	_clear_buttons()
	hide_die_popup()
	if text != "":
		_status.text = text
	if on and text == "":
		_status.text = "点击棋盘中央的骰子掷点"


func show_die_choice(a: int, b: int) -> void:
	set_dice(a, b)
	_clear_buttons()
	_status.text = "点选右侧点数决定走格，另一颗成为行动点"
	if not _drawer_open:
		_set_drawer(true)
	_show_die_popup(a, b)


func _build_die_popup(root: Control) -> void:
	var p := _panel(Color(0.03, 0.045, 0.08, 0.92), GOLD, 1, 14)
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -206.0
	p.offset_right = -16.0
	p.offset_top = -106.0
	p.offset_bottom = 106.0
	p.visible = false
	_game.add_child(p)
	_die_popup = p
	var vb := _vbox(6)
	p.add_child(vb)
	_die_popup_title = _label("选择走格点数", 14, GOLD)
	_die_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_die_popup_title)
	var sub := _label("另一颗成为行动点", 10, MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	_die_popup_btns = _vbox(8)
	vb.add_child(_die_popup_btns)


## 点数选择浮层：贴右边、不压棋盘中心、无全屏遮罩，弹出期间相机照常可操作
func _show_die_popup(a: int, b: int) -> void:
	if _die_popup == null:
		return
	for c in _die_popup_btns.get_children():
		c.queue_free()
	var ba := _btn("A · %d   走 %d 格" % [a, a], Vector2(0, 56), 16)
	ba.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ba.add_theme_stylebox_override("normal", _btn_style(Color(0.35, 0.27, 0.14, 0.92), Color("ffd28a"), 12))
	ba.pressed.connect(func():
		hide_die_popup()
		die_chosen.emit(0))
	_die_popup_btns.add_child(ba)
	var bb := _btn("B · %d   走 %d 格" % [b, b], Vector2(0, 56), 16)
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.add_theme_stylebox_override("normal", _btn_style(Color(0.14, 0.26, 0.35, 0.92), Color("9fe0ff"), 12))
	bb.pressed.connect(func():
		hide_die_popup()
		die_chosen.emit(1))
	_die_popup_btns.add_child(bb)
	_die_popup.visible = true


func hide_die_popup() -> void:
	if _die_popup != null:
		_die_popup.visible = false


func show_action(ap: int, coins: int, skill_name: String, skill_desc: String,
		skill_available: bool, items: Array, move_points := 0) -> void:
	_clear_buttons()
	_status.text = "走格 %d · 行动点 %d · 金币 %d · 道具：%s" % [move_points, ap, coins, "无" if items.is_empty() else " ".join(items)]
	if not _drawer_open:
		_set_drawer(true)
	var sb := _btn("技能 · %s" % skill_name, Vector2(160, 34), 13)
	sb.tooltip_text = skill_desc + "（消耗 3 行动点，每局一次）"
	sb.disabled = not skill_available
	if skill_available:
		sb.add_theme_stylebox_override("normal", _btn_style(Color(0.18, 0.36, 0.25, 0.85), Color("8ff0c0"), 10))
	sb.pressed.connect(func(): action_chosen.emit("skill"))
	_buttons.add_child(sb)
	var shop := _btn("买道具（2 金币）", Vector2(128, 34), 13)
	shop.disabled = coins < 2
	if coins >= 2:
		shop.add_theme_stylebox_override("normal", _btn_style(Color(0.34, 0.25, 0.10, 0.85), Color("ffd166"), 10))
	shop.pressed.connect(func(): action_chosen.emit("shop"))
	_buttons.add_child(shop)
	var skip := _btn("跳过（+1 金币）", Vector2(116, 34), 13)
	skip.pressed.connect(func(): action_chosen.emit("skip"))
	_buttons.add_child(skip)


func show_route() -> void:
	_route_layer.visible = true


func hide_route() -> void:
	_route_layer.visible = false


func toast(title: String, body: String, color: Color) -> void:
	_toast_title.text = title
	_toast_title.add_theme_color_override("font_color", color)
	_toast_body.text = body
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.45)
	_toast_tween.tween_callback(func():
		_toast_panel.visible = false
		_toast_panel.modulate.a = 1.0)


func log_line(text: String) -> void:
	_log_lines.append(text)
	if _log_lines.size() > 40:
		_log_lines.pop_front()
	_log_text.text = "\n".join(_log_lines)
	if _log_toggle != null:
		var short := text
		if short.length() > 20:
			short = short.substr(0, 20) + "…"
		_log_toggle.text = "战报 · " + short


func clear_log() -> void:
	_log_lines.clear()
	_log_text.text = ""


# ---------------------------------------------------------------- 路线选择

func _build_route(root: Control) -> void:
	_route_layer = Control.new()
	_route_layer.name = "Route"
	_full(_route_layer)
	_route_layer.visible = false
	root.add_child(_route_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.18)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(dim)
	_route_layer.add_child(dim)
	var panel := _panel(PANEL_BG, GOLD, 2, 16)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -310
	panel.offset_right = 310
	panel.offset_top = -262
	panel.offset_bottom = -12
	_route_layer.add_child(panel)
	var vb := _vbox(6)
	panel.add_child(vb)
	var title := _label("前 方 岔 路 · 选 择 路 线", 20, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := _label("三种路线各有代价，选择后本次移动立即生效", 12, MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var row := _hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	var safe := _btn("安全长路\n正常前进 · 无额外风险", Vector2(168, 82), 13)
	safe.add_theme_stylebox_override("normal", _btn_style(Color(0.16, 0.34, 0.22, 0.88), Color("8ff0c0"), 12))
	safe.pressed.connect(func(): _choose_route("safe"))
	row.add_child(safe)
	var danger := _btn("危险捷径\n额外 +2 格\n可能遭遇埋伏", Vector2(168, 82), 13)
	danger.add_theme_stylebox_override("normal", _btn_style(Color(0.38, 0.14, 0.14, 0.88), Color("ff6a5a"), 12))
	danger.pressed.connect(func(): _choose_route("danger"))
	row.add_child(danger)
	var res := _btn("资源岔路\n+2 金币与护盾\n本次少走 1 格", Vector2(168, 82), 13)
	res.add_theme_stylebox_override("normal", _btn_style(Color(0.36, 0.28, 0.10, 0.88), Color("ffd166"), 12))
	res.pressed.connect(func(): _choose_route("resource"))
	row.add_child(res)
	var note := _label("危险捷径：40% 损失 1 金币，30% 与随机对手决斗，30% 平安通过。", 11, Color(1, 1, 1, 0.45))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(note)


func _choose_route(route: String) -> void:
	hide_route()
	route_chosen.emit(route)


# ---------------------------------------------------------------- 通用选择面板

func _build_choice(root: Control) -> void:
	_choice_layer = Control.new()
	_choice_layer.name = "Choice"
	_full(_choice_layer)
	_choice_layer.visible = false
	root.add_child(_choice_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.20)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(dim)
	_choice_layer.add_child(dim)
	var panel := _panel(PANEL_BG, GOLD, 2, 16)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -320
	panel.offset_right = 320
	panel.offset_top = -306
	panel.offset_bottom = -12
	_choice_layer.add_child(panel)
	_choice_panel = panel
	var vb := _vbox(6)
	panel.add_child(vb)
	_choice_title = _label("", 20, GOLD)
	_choice_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_choice_title)
	_choice_body = _label("", 12, Color("f2ead8"))
	_choice_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_choice_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choice_body.custom_minimum_size = Vector2(600, 36)
	vb.add_child(_choice_body)
	_choice_buttons = _vbox(5)
	vb.add_child(_choice_buttons)


func show_choice(title: String, body: String, options: Array) -> void:
	_choice_active = true
	_choice_layer.visible = true
	_choice_title.text = title
	_choice_body.text = body
	for c in _choice_buttons.get_children():
		c.queue_free()
	for opt in options:
		var o: Dictionary = opt
		var text := String(o.get("text", "选项"))
		var b := _btn(text, Vector2(0, 34), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = bool(o.get("disabled", false))
		if o.has("color"):
			var col: Color = o["color"]
			b.add_theme_stylebox_override("normal", _btn_style(Color(col.r * 0.28, col.g * 0.28, col.b * 0.28, 0.92), col, 10))
			b.add_theme_color_override("font_color", col.lightened(0.35))
		var id := String(o.get("id", ""))
		b.pressed.connect(func(): _choice_pick(id))
		_choice_buttons.add_child(b)
	# 面板高度贴合选项数量：选项少时不留下大块空面板挡棋盘
	var need := 108.0 + float(options.size()) * 39.0
	_choice_panel.offset_top = -clampf(need, 170.0, 360.0)


func _choice_pick(id: String) -> void:
	if not _choice_active:
		return
	_choice_active = false
	hide_choice()
	choice_made.emit(id)


func hide_choice() -> void:
	if _choice_layer != null:
		_choice_layer.visible = false
	_choice_active = false


# ---------------------------------------------------------------- 三秒决斗

func _build_duel(root: Control) -> void:
	_duel_layer = Control.new()
	_duel_layer.name = "Duel"
	_full(_duel_layer)
	_duel_layer.visible = false
	root.add_child(_duel_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.025, 0.16)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(dim)
	_duel_layer.add_child(dim)
	var panel := _panel(Color(0.03, 0.04, 0.07, 0.92), Color("ff8a6a"), 3, 16)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -286
	panel.offset_bottom = -12
	_duel_layer.add_child(panel)
	var vb := _vbox(4)
	panel.add_child(vb)
	var title := _label("三 秒 决 斗", 24, Color("ffb08a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	_duel_sub = _label("攻击 > 诈唬 > 防御 > 攻击 · 平局进攻方胜", 12, MUTED)
	_duel_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_duel_sub)
	var names := _hbox(16)
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(names)
	_duel_atk = _label("", 17, Color("ffb0a0"))
	_duel_atk.custom_minimum_size = Vector2(210, 0)
	_duel_atk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	names.add_child(_duel_atk)
	names.add_child(_label("VS", 14, GOLD))
	_duel_def = _label("", 17, Color("a0c8ff"))
	_duel_def.custom_minimum_size = Vector2(210, 0)
	names.add_child(_duel_def)
	_duel_timer = _label("3", 34, Color("ffe6b8"))
	_duel_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_duel_timer)
	_duel_bar = ProgressBar.new()
	_duel_bar.custom_minimum_size = Vector2(0, 8)
	_duel_bar.show_percentage = false
	_duel_bar.max_value = 100
	_duel_bar.value = 100
	_duel_bar.add_theme_stylebox_override("background", _style(Color(1, 1, 1, 0.08), Color(0, 0, 0, 0), 0, 6))
	_duel_bar.add_theme_stylebox_override("fill", _style(Color("ff9a6a"), Color(0, 0, 0, 0), 0, 6))
	vb.add_child(_duel_bar)
	_duel_buttons = _hbox(10)
	_duel_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_duel_buttons)
	var names3 := ["攻 击", "防 御", "诈 唬"]
	var colors := [Color("ff7a5a"), Color("7fb8ff"), Color("c9a0ff")]
	for i in 3:
		var b := _btn(names3[i], Vector2(150, 46), 17)
		b.add_theme_stylebox_override("normal", _btn_style(Color(colors[i].r * 0.3, colors[i].g * 0.3, colors[i].b * 0.3, 0.9), colors[i], 12))
		b.add_theme_stylebox_override("hover", _btn_style(colors[i].darkened(0.35), Color.WHITE, 12))
		var idx := i
		b.pressed.connect(func(): _duel_pick(idx))
		_duel_buttons.add_child(b)
	_duel_result = _label("", 16, Color("ffe6b8"))
	_duel_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_duel_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_duel_result)


func show_duel(atk_name: String, atk_color: Color, def_name: String, def_color: Color, human_side: int) -> void:
	_duel_layer.visible = true
	_duel_active = true
	_duel_time = 3.0
	_duel_side = human_side
	_duel_atk.text = atk_name
	_duel_atk.add_theme_color_override("font_color", atk_color.lightened(0.25))
	_duel_def.text = def_name
	_duel_def.add_theme_color_override("font_color", def_color.lightened(0.25))
	_duel_sub.text = "你是%s方 · 3 秒内选择，超时随机" % ("进攻" if human_side == 0 else "防守")
	_duel_timer.text = "3"
	_duel_bar.value = 100
	_duel_result.text = ""
	for c in _duel_buttons.get_children():
		c.visible = true
		c.disabled = false
	set_process(true)


func _duel_pick(choice: int) -> void:
	if not _duel_active:
		return
	_duel_active = false
	for c in _duel_buttons.get_children():
		c.disabled = true
	_duel_timer.text = "已选择"
	_duel_result.text = "等待对手亮出选择…"
	duel_done.emit(clampi(choice, 0, 2))


func _process(delta: float) -> void:
	# ESC 暂停时血条呼吸和决斗倒计时都停住
	if get_tree().paused:
		return
	_hp_clock += delta
	var glow := _hp_glow_alpha()
	for bar in _hp_bars:
		if bar == null:
			continue
		bar.glow = glow if bar.hp > 0 and bar.hp * 1.0 <= bar.max_hp * HP_LOW_RATIO else 0.0
		if bar.flash > 0.0:
			bar.flash = maxf(0.0, bar.flash - delta * 1.9)
			if bar.visible:
				bar.queue_redraw()
	for bar in _card_bars:
		if bar == null:
			continue
		bar.glow = glow if bar.hp > 0 and bar.hp * 1.0 <= bar.max_hp * HP_LOW_RATIO else 0.0
		if bar.flash > 0.0:
			bar.flash = maxf(0.0, bar.flash - delta * 1.9)
		if bar.flash > 0.0 or bar.glow > 0.0:
			bar.queue_redraw()
	if not _duel_active:
		return
	_duel_time -= delta
	if _duel_time <= 0.0:
		_duel_time = 0.0
		_duel_pick(randi() % 3)
		return
	_duel_timer.text = str(int(ceil(_duel_time)))
	_duel_bar.value = (_duel_time / 3.0) * 100.0


func show_duel_result(text: String, color: Color) -> void:
	_duel_result.text = text
	_duel_result.add_theme_color_override("font_color", color)


func hide_duel() -> void:
	_duel_layer.visible = false
	_duel_active = false


# ---------------------------------------------------------------- 沉浸模式头顶血条

func _build_hp_overlay(root: Control) -> void:
	_hp_layer = Control.new()
	_hp_layer.name = "HpOverlay"
	_full(_hp_layer)
	_hp_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_layer.visible = false
	_game.add_child(_hp_layer)
	for t in 4:
		var bar := HpBar.new()
		bar.visible = false
		_hp_layer.add_child(bar)
		_hp_bars.append(bar)


## 只把世界坐标投影成 HUD 坐标，不依赖 Viewport 拉伸模式：
## 2560×1440 + 1280×720 2× 包装的截图流程也能得到同一套屏幕位置。
func _project_to_ui(world: Vector3, cam: Camera3D, ui_size: Vector2) -> Vector2:
	var cp: Vector3 = cam.global_transform.affine_inverse() * world
	if cp.z > -cam.near or cp.z < -cam.far:
		return Vector2.INF
	var clip: Vector4 = cam.get_camera_projection() * Vector4(cp.x, cp.y, cp.z, 1.0)
	if clip.w <= 0.0001:
		return Vector2.INF
	var ndc := Vector3(clip.x, clip.y, clip.z) / clip.w
	if ndc.x < -1.15 or ndc.x > 1.15 or ndc.y < -1.15 or ndc.y > 1.15:
		return Vector2.INF
	return Vector2((ndc.x + 1.0) * 0.5 * ui_size.x, (1.0 - (ndc.y + 1.0) * 0.5) * ui_size.y)


## 每帧由 Game 调用：沉浸模式（HUD 全隐藏）才显示，HUD 展开时由顶部抽屉展示 HP
func update_hp_overlay(players: Array, cam: Camera3D) -> void:
	if _hp_layer == null:
		return
	var show := _ui_hidden and _game.visible and not _pause_open and is_instance_valid(cam)
	_hp_layer.visible = show
	if not show:
		# 即使不显示，也同步记录当前 HP，避免切回沉浸模式时把旧伤当成新伤闪白
		for p in players:
			_hp_prev[int(p.get("team", 0))] = int(p.get("hp", 0))
		return
	var ui_size := _hp_layer.size
	if ui_size.x < 8.0 or ui_size.y < 8.0:
		return
	for bar in _hp_bars:
		bar.visible = false
	var items: Array = []
	for p in players:
		var team := int(p.get("team", 0))
		if team < 0 or team >= _hp_bars.size():
			continue
		if not bool(p.get("alive", true)):
			continue
		var node = p.get("node", null)
		if not is_instance_valid(node):
			continue
		var hp := int(p.get("hp", 0))
		var max_hp := maxi(1, int(p.get("max_hp", 1)))
		var bar: HpBar = _hp_bars[team]
		# 掉血瞬间闪红（含护盾抵挡后仍掉血的情况）
		if _hp_prev.has(team) and hp < int(_hp_prev[team]):
			bar.flash = 0.62
		_hp_prev[team] = hp
		# 每队再加一点纵向错位：同格并排时也不会完全重叠
		var head: Vector3 = (node as Node3D).global_position + Vector3(0, 206.0 + 26.0 * float(team), 0)
		var sp := _project_to_ui(head, cam, ui_size)
		if sp == Vector2.INF:
			continue
		items.append({"bar": bar, "pos": sp, "hp": hp, "max": max_hp, "team": team})
	items.sort_custom(func(a, b): return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y)
	var placed: Array = []
	for it in items:
		var bar: HpBar = it["bar"]
		var team := int(it["team"])
		bar.hp = int(it["hp"])
		bar.max_hp = int(it["max"])
		bar.col = _team_color(team)
		bar.glow = _hp_glow_alpha() if bar.hp * 1.0 <= bar.max_hp * HP_LOW_RATIO else 0.0
		var sp: Vector2 = it["pos"]
		var pos := sp - Vector2(56.0, 22.0)
		var guard := 0
		while guard < 8:
			var r := Rect2(pos, Vector2(112.0, 15.0))
			var hit := false
			for q in placed:
				var qr: Rect2 = q
				if qr.grow(1.0).intersects(r):
					hit = true
					break
			if not hit:
				break
			pos.y -= 17.0
			guard += 1
		placed.append(Rect2(pos, Vector2(112.0, 15.0)))
		bar.position = pos
		bar.visible = true
		bar.queue_redraw()


# ---------------------------------------------------------------- ESC 菜单 / 设置

func _build_pause(root: Control) -> void:
	_pause_layer = Control.new()
	_pause_layer.name = "Pause"
	_full(_pause_layer)
	_pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_layer.visible = false
	root.add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.008, 0.012, 0.024, 0.62)
	_full(dim)
	_pause_layer.add_child(dim)

	var center := CenterContainer.new()
	_full(center)
	_pause_layer.add_child(center)
	var panel := _panel(Color(0.028, 0.04, 0.07, 0.97), GOLD, 2, 18)
	panel.custom_minimum_size = Vector2(430, 0)
	center.add_child(panel)
	_pause_panel = panel
	var vb := _vbox(9)
	panel.add_child(vb)
	var title := _label("游 戏 菜 单", 26, GOLD)
	_pause_title = title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := _label("已暂停 · 按 ESC 继续", 11, MUTED)
	_pause_sub = sub
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	_pause_status_label = _label("", 11, Color("8ff0c0"))
	_pause_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_pause_status_label)
	vb.add_child(HSeparator.new())

	var resume := _btn("继 续 游 戏", Vector2(0, 40), 16)
	_pause_resume = resume
	resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume.add_theme_stylebox_override("normal", _btn_style(Color(0.55, 0.42, 0.22, 0.85), GOLD, 12))
	resume.pressed.connect(func(): _close_pause(true))
	vb.add_child(resume)
	var save := _btn("保 存 进 度", Vector2(0, 36), 14)
	_pause_save = save
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func(): save_requested.emit())
	vb.add_child(save)
	var loadb := _btn("读 取 存 档", Vector2(0, 36), 14)
	_pause_load = loadb
	loadb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loadb.pressed.connect(func(): load_requested.emit())
	vb.add_child(loadb)
	var settings := _btn("设 置", Vector2(0, 36), 14)
	_pause_settings_btn = settings
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(func(): _settings_box.visible = not _settings_box.visible)
	vb.add_child(settings)
	var home := _btn("返 回 主 菜 单", Vector2(0, 36), 14)
	_pause_home = home
	home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home.pressed.connect(func():
		_close_pause(false)
		menu_pressed.emit())
	vb.add_child(home)
	var quitb := _btn("退 出 游 戏", Vector2(0, 36), 14)
	_pause_quit = quitb
	quitb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quitb.pressed.connect(func(): quit_requested.emit())
	vb.add_child(quitb)

	_settings_box = _vbox(6)
	_settings_box.visible = false
	vb.add_child(_settings_box)
	_settings_box.add_child(HSeparator.new())
	_settings_box.add_child(_label("主音量", 12, Color("d9c9a8")))
	var vol_row := _hbox(8)
	_settings_box.add_child(vol_row)
	_vol_slider = _slider(0, 100, 1)
	vol_row.add_child(_vol_slider)
	_vol_value = _label("80%", 12, TEXT)
	_vol_value.custom_minimum_size = Vector2(52, 0)
	vol_row.add_child(_vol_value)
	_settings_box.add_child(_label("3D 渲染缩放（画质 / 性能）", 12, Color("d9c9a8")))
	var scale_row := _hbox(8)
	_settings_box.add_child(scale_row)
	_scale_slider = _slider(50, 125, 5)
	scale_row.add_child(_scale_slider)
	_scale_value = _label("100%", 12, TEXT)
	_scale_value.custom_minimum_size = Vector2(52, 0)
	scale_row.add_child(_scale_value)
	_settings_box.add_child(_label("操作灵敏度（旋转 / 平移）", 12, Color("d9c9a8")))
	var sens_row := _hbox(8)
	_settings_box.add_child(sens_row)
	_sens_slider = _slider(30, 250, 10)
	sens_row.add_child(_sens_slider)
	_sens_value = _label("1.0x", 12, TEXT)
	_sens_value.custom_minimum_size = Vector2(52, 0)
	sens_row.add_child(_sens_value)
	_vol_slider.value_changed.connect(func(_v): _apply_from_sliders())
	_scale_slider.value_changed.connect(func(_v): _apply_from_sliders())
	_sens_slider.value_changed.connect(func(_v): _apply_from_sliders())


func _slider(lo: float, hi: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 20)
	s.focus_mode = Control.FOCUS_NONE
	return s


func _prepare_pause_ui(settings_only: bool) -> void:
	_settings_only = settings_only
	if _pause_title != null:
		_pause_title.text = "设 置" if settings_only else "游 戏 菜 单"
	if _pause_sub != null:
		_pause_sub.text = "主菜单设置 · 按 ESC 返回" if settings_only else "已暂停 · 按 ESC 继续"
	if _pause_status_label != null:
		_pause_status_label.visible = not settings_only
	if _pause_resume != null:
		_pause_resume.visible = true
		_pause_resume.text = "返 回" if settings_only else "继 续 游 戏"
		_pause_resume.focus_mode = Control.FOCUS_ALL
	if _pause_save != null:
		_pause_save.visible = not settings_only
	if _pause_load != null:
		_pause_load.visible = not settings_only
	if _pause_settings_btn != null:
		_pause_settings_btn.visible = not settings_only
	if _pause_home != null:
		_pause_home.visible = not settings_only
	if _pause_quit != null:
		_pause_quit.visible = not settings_only
	if _settings_box != null:
		_settings_box.visible = settings_only


func _open_pause() -> void:
	if _pause_open:
		return
	_pause_open = true
	_prepare_pause_ui(false)
	_pause_layer.visible = true
	_pause_status_label.text = ""
	pause_requested.emit()


func _close_pause(emit_resume: bool) -> void:
	if _pause_layer == null:
		return
	var was_open := _pause_open
	var was_settings := _settings_only
	_pause_open = false
	_settings_only = false
	_pause_layer.visible = false
	if emit_resume and was_open and not was_settings:
		resume_requested.emit()


func close_pause() -> void:
	_close_pause(false)


func pause_status(text: String) -> void:
	if _pause_status_label != null:
		_pause_status_label.text = text


func _apply_from_sliders() -> void:
	if _vol_slider == null or _scale_slider == null or _sens_slider == null:
		return
	var vol := _vol_slider.value / 100.0
	var scale := _scale_slider.value / 100.0
	var sens := _sens_slider.value / 100.0
	_apply_settings(vol, scale, sens, true)


func _apply_settings(vol: float, scale: float, sens: float, persist: bool) -> void:
	AudioServer.set_bus_mute(0, vol <= 0.001)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(vol, 0.0001)))
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = clampf(scale, 0.5, 1.25)
	if _vol_value != null:
		_vol_value.text = "%d%%" % int(round(vol * 100.0))
	if _scale_value != null:
		_scale_value.text = "%d%%" % int(round(scale * 100.0))
	if _sens_value != null:
		_sens_value.text = "%.1fx" % sens
	look_sensitivity_changed.emit(clampf(sens, 0.3, 2.5))
	if persist:
		_save_settings(vol, scale, sens)


func _save_settings(vol: float, scale: float, sens: float) -> void:
	var data := {
		"master_volume": vol,
		"render_scale": scale,
		"look_sensitivity": sens,
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func _load_settings() -> void:
	var vol := 0.8
	var scale := 1.0
	var sens := 1.0
	if FileAccess.file_exists(SETTINGS_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if parsed is Dictionary:
			vol = clampf(float(parsed.get("master_volume", vol)), 0.0, 1.0)
			scale = clampf(float(parsed.get("render_scale", scale)), 0.5, 1.25)
			sens = clampf(float(parsed.get("look_sensitivity", sens)), 0.3, 2.5)
	if _vol_slider != null:
		_vol_slider.set_value_no_signal(vol * 100.0)
	if _scale_slider != null:
		_scale_slider.set_value_no_signal(scale * 100.0)
	if _sens_slider != null:
		_sens_slider.set_value_no_signal(sens * 100.0)
	_apply_settings(vol, scale, sens, false)


# ---------------------------------------------------------------- 结算 & 提示

func _build_gameover(root: Control) -> void:
	_gameover_layer = Control.new()
	_gameover_layer.name = "GameOver"
	_full(_gameover_layer)
	_gameover_layer.visible = false
	root.add_child(_gameover_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.025, 0.40)
	_full(dim)
	_gameover_layer.add_child(dim)
	var center := CenterContainer.new()
	_full(center)
	_gameover_layer.add_child(center)
	var panel := _panel(PANEL_BG, GOLD, 3, 18)
	panel.custom_minimum_size = Vector2(520, 290)
	center.add_child(panel)
	var vb := _vbox(14)
	panel.add_child(vb)
	_go_title = _label("", 34, GOLD)
	_go_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_go_title)
	_go_body = _label("", 17, TEXT)
	_go_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_go_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_go_body)
	var row := _hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	# 对局结束后只回主菜单，不在结算界面直接重开
	var home := _btn("返 回 主 菜 单", Vector2(240, 50), 18)
	home.add_theme_stylebox_override("normal", _btn_style(Color(0.55, 0.42, 0.22, 0.85), GOLD, 12))
	home.pressed.connect(func(): menu_pressed.emit())
	row.add_child(home)


func show_game_over(title: String, body: String, color: Color) -> void:
	hide_choice()
	hide_die_popup()
	_close_pause(false)
	_gameover_layer.visible = true
	_go_title.text = title
	_go_title.add_theme_color_override("font_color", color)
	_go_body.text = body


func hide_game_over() -> void:
	_gameover_layer.visible = false


func _build_toast(root: Control) -> void:
	_toast_panel = _panel(Color(0.03, 0.045, 0.08, 0.96), GOLD, 2, 14)
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -220
	_toast_panel.offset_right = 220
	_toast_panel.offset_top = 108
	_toast_panel.offset_bottom = 158
	_toast_panel.visible = false
	# 提示条可能盖住悬浮骰子，必须让点击穿透，保证玩家仍能点骰子
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_panel)
	var vb := _vbox(2)
	_toast_panel.add_child(vb)
	_toast_title = _label("", 17, GOLD)
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_toast_title)
	_toast_body = _label("", 13, Color(1, 1, 1, 0.72))
	_toast_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_toast_body)
