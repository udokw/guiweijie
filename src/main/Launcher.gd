extends Node3D
## 《归位·劫》模式选择壳：同一时刻只挂载一个模式子场景。
##  - 启动先显示模式选择；--mode=knight / --mode=party 可直达（验收/快捷方式）。
##  - 切换顺序：remove_child → queue_free → 等一帧 → 再实例化新模式，
##    保证不会同时存在两个主循环、两个 Camera3D、两套 ambient。
##  - 进入模式后按 F10 返回模式选择。

const KNIGHT_SCENE := "res://src/modes/knight/knight.tscn"
const PARTY_SCENE := "res://src/modes/party/party.tscn"
const LoadingScreenScript := preload("res://src/modes/knight/LoadingScreen.gd")

## 岔路决斗可玩的 12 人（共享 characters.json 的 id；swordsman 对应 jianke）。
const PARTY_CHARACTER_IDS := [
	"jianke", "daoshi", "gongshou", "diwang", "anqi", "biaoshi",
	"nvjiang", "jiguan", "danshi", "yueshi", "yingwei", "yulong",
]

var _mode: Node = null
var _mode_id := ""
var _ui: CanvasLayer
var _menu: Control
var _status: Label
var _loading: Node = null


func _ready() -> void:
	_build_ui()
	var mode := _arg("--mode=")
	var shot := _arg("--shot=")
	if "--selftest-loading-filter" in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		_menu.visible = false
		call_deferred("_selftest_loading_filter")
	elif "--selftest-switch" in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		_menu.visible = false
		call_deferred("_selftest_switch")
	elif mode != "" and mode != "menu":
		_menu.visible = false
		call_deferred("_swap_mode", mode)
	elif shot != "":
		call_deferred("_capture_menu", shot)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).keycode == KEY_F10 and _mode != null:
		get_viewport().set_input_as_handled()
		_open_menu()


func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if String(a).begins_with(prefix):
			return String(a).substr(prefix.length())
	return ""


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.name = "LauncherUI"
	_ui.layer = 100
	add_child(_ui)

	var bg := ColorRect.new()
	bg.color = Color("05080e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)

	var title := Label.new()
	title.text = "归位 · 劫"
	title.add_theme_font_size_override("font_size", 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var sub := Label.new()
	sub.text = "双模式融合工程 · 0.1.0"
	sub.add_theme_font_size_override("font_size", 16)
	sub.modulate = Color(1, 1, 1, 0.62)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	box.add_child(spacer)

	var b_knight := Button.new()
	b_knight.text = "骑士飞行棋 · 雷域"
	b_knight.custom_minimum_size = Vector2(420, 72)
	b_knight.add_theme_font_size_override("font_size", 24)
	b_knight.pressed.connect(_on_knight_pressed)
	box.add_child(b_knight)

	var b_party := Button.new()
	b_party.text = "岔路决斗 · 十二人"
	b_party.custom_minimum_size = Vector2(420, 72)
	b_party.add_theme_font_size_override("font_size", 24)
	b_party.pressed.connect(_on_party_pressed)
	box.add_child(b_party)

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 12)
	box.add_child(spacer2)

	var hint := Label.new()
	hint.text = "进入模式后按 F10 返回模式选择"
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.45)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 13)
	_status.modulate = Color(1, 0.55, 0.45, 1)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_status)

	_menu = box


func _on_knight_pressed() -> void:
	_swap_mode("knight")


func _on_party_pressed() -> void:
	_swap_mode("party")


func _swap_mode(id: String) -> void:
	if id != "knight" and id != "party":
		_status.text = "未知模式：%s" % id
		return
	await _unload_mode()
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	get_tree().paused = false
	_mode_id = id
	_menu.visible = false
	_ui.visible = false
	print("LAUNCHER_MODE_LOAD ", id)

	var path := KNIGHT_SCENE if id == "knight" else PARTY_SCENE
	var packed: PackedScene = load(path)
	if packed == null:
		_status.text = "模式加载失败：%s" % path
		_menu.visible = true
		_ui.visible = true
		return

	# 岔路决斗没有自己的启动遮罩：由模式壳显示共享加载画面（只展示可玩的 12 人）。
	if id == "party" and DisplayServer.get_name() != "headless":
		_loading = LoadingScreenScript.new()
		_loading.name = "LauncherLoading"
		add_child(_loading)
		_loading.set_theme_id("leiyu", "岔路决斗")
		if _loading.has_method("set_character_filter"):
			_loading.set_character_filter(PARTY_CHARACTER_IDS)
		_loading.set_progress("载入岔路决斗", 12.0)
		await get_tree().process_frame

	var inst := packed.instantiate()
	inst.name = "Mode_" + id
	add_child(inst)
	_mode = inst
	if _loading != null:
		_loading.set_progress("进入对局", 88.0)
		await get_tree().process_frame
		await _loading.finish()
		_loading = null
	_status.text = ""


func _unload_mode() -> void:
	if _loading != null:
		_loading.queue_free()
		_loading = null
	if _mode == null:
		return
	print("LAUNCHER_MODE_UNLOAD ", _mode_id)
	remove_child(_mode)
	_mode.queue_free()
	_mode = null
	_mode_id = ""
	# 共享 BGM 由壳统一停掉，避免旧模式的环境音残留
	if AudioService != null:
		AudioService.stop_bgm()
	# 等一帧，确保旧模式的相机/音频/主循环真正退出后再装新模式
	await get_tree().process_frame


func _open_menu() -> void:
	await _unload_mode()
	Engine.time_scale = 1.0
	get_tree().paused = false
	_ui.visible = true
	_menu.visible = true


## 验收：岔路决斗加载画面只展示 12 人；别名全部缺失时回退 24 人。
func _selftest_loading_filter() -> void:
	var l = LoadingScreenScript.new()
	add_child(l)
	await get_tree().process_frame
	l.set_character_filter(PARTY_CHARACTER_IDS)
	await get_tree().process_frame
	print("LOADING_FILTER party=%d" % l._chars.size())
	l.set_character_filter(["__missing_a__", "__missing_b__"])
	await get_tree().process_frame
	print("LOADING_FILTER fallback=%d" % l._chars.size())
	l.queue_free()
	get_tree().quit()


## 无头验收：knight → party 连续切换，打印相机/BGM/模式节点数量，证明“先卸再装”。
func _selftest_switch() -> void:
	await _swap_mode("knight")
	await get_tree().create_timer(1.0).timeout
	print("SWITCH_STATE knight mode=%s modes=%d cameras=%d bgm=%s" % [
		_mode_id, _count_mode_nodes(), _count_current_cameras(), AudioService.current_path()])
	await _swap_mode("party")
	await get_tree().create_timer(1.0).timeout
	print("SWITCH_STATE party mode=%s modes=%d cameras=%d bgm=%s" % [
		_mode_id, _count_mode_nodes(), _count_current_cameras(), AudioService.current_path()])
	# 模拟 F10 返回模式选择
	var ev := InputEventKey.new()
	ev.keycode = KEY_F10
	ev.pressed = true
	get_viewport().push_input(ev)
	await get_tree().create_timer(0.5).timeout
	print("SWITCH_STATE menu modes=%d ui=%s" % [_count_mode_nodes(), _ui.visible])
	get_tree().quit()


func _count_mode_nodes() -> int:
	var n := 0
	for c in get_children():
		if String(c.name).begins_with("Mode_"):
			n += 1
	return n


func _count_current_cameras() -> int:
	# 只统计主视口的当前相机；HUD 里的 SubViewport 角色预览相机不算。
	var n := 0
	for c in find_children("*", "Camera3D", true, false):
		if (c as Camera3D).current and c.get_viewport() == get_viewport():
			n += 1
	return n


func _capture_menu(path: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("LAUNCHER_SHOT_SAVED ", path)
	if "--shot-quit" in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		get_tree().quit()
