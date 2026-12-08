extends Node
## 应用内启动画面：第一帧即白底 + 居中「归位·劫」，后台线程加载主菜单，完成后淡出。
## 与引擎 boot_splash 使用同一张白底图与同一个底色，避免出现「白→字→白→菜单」跳变。

const MENU_SCENE := "res://main.tscn"
const SPLASH_TEX := "res://assets/brand/splash/jie_splash_lockA_white_2560x1440.png"
const FADE_SEC := 0.25
const MIN_VISIBLE_MS := 3000
const BAR_W := 220.0

var _layer: CanvasLayer
var _fade_root: Control
var _art: TextureRect
var _bar: ColorRect
var _menu: Node = null
var _failed := false
var _breath: Tween
var _ready_ms := 0
var _first_frame_tick := -1
var _max_frame_ms := 0.0
var _timeout_shown := false
var _prompt: Control = null
var _adopting := false


func _ready() -> void:
	_ready_ms = Time.get_ticks_msec()
	print("BOOTSPLASH_ABS_READY_MS ", _ready_ms)
	print("BOOTSPLASH_WALL_READY_MS ", int(Time.get_unix_time_from_system() * 1000.0))
	_build()
	var err := ResourceLoader.load_threaded_request(MENU_SCENE, "PackedScene", true)
	if err != OK:
		_fail("无法发起加载（错误 %d）" % err)
	await RenderingServer.frame_post_draw
	_first_frame_tick = Time.get_ticks_msec()
	print("BOOTSPLASH_FIRST_FRAME_MS ", _first_frame_tick - _ready_ms)
	print("BOOTSPLASH_ABS_FIRST_FRAME_MS ", _first_frame_tick)
	print("BOOTSPLASH_WALL_FIRST_FRAME_MS ", int(Time.get_unix_time_from_system() * 1000.0))
	var ready_path := _arg_value("--boot-ready-file=")
	if ready_path != "":
		var f := FileAccess.open(ready_path, FileAccess.WRITE)
		if f != null:
			f.store_string("ready %d" % _first_frame_tick)
			f.close()
	_shot("01_first_frame")


func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 200
	add_child(_layer)

	_fade_root = Control.new()
	_fade_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade_root)

	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 1)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_root.add_child(white)

	_art = TextureRect.new()
	_art.texture = load(SPLASH_TEX)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.modulate.a = 1.0
	_fade_root.add_child(_art)

	# 细进度线：极轻，不抢字形
	var bottom := CenterContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 0.84
	bottom.anchor_bottom = 0.84
	bottom.offset_top = 0
	bottom.offset_bottom = 0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_root.add_child(bottom)

	var track := Control.new()
	track.custom_minimum_size = Vector2(BAR_W, 2)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(track)

	var track_bg := ColorRect.new()
	track_bg.color = Color(0.06, 0.10, 0.11, 0.06)
	track_bg.size = Vector2(BAR_W, 2)
	track.add_child(track_bg)

	_bar = ColorRect.new()
	_bar.color = Color(0.06, 0.10, 0.11, 0.26)
	_bar.size = Vector2(0, 2)
	track.add_child(_bar)

	# 极轻呼吸，避免长时间等待时完全静止（幅度 2.8%，不晃眼）
	_breath = create_tween().set_loops()
	_breath.tween_property(_art, "modulate:a", 0.972, 1.6).set_trans(Tween.TRANS_SINE)
	_breath.tween_property(_art, "modulate:a", 1.0, 1.6).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_max_frame_ms = maxf(_max_frame_ms, delta * 1000.0)
	if not _timeout_shown and _first_frame_tick > 0 and Time.get_ticks_msec() - _first_frame_tick > 15000:
		_timeout_shown = true
		print("BOOTSPLASH_TIMEOUT_PROMPT_MS ", Time.get_ticks_msec() - _first_frame_tick)
		_show_slow_prompt()
	if _menu != null or _failed or _adopting:
		return
	var prog: Array = []
	var st := ResourceLoader.load_threaded_get_status(MENU_SCENE, prog)
	match st:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var p := float(prog[0]) if prog.size() > 0 else 0.0
			_bar.size = Vector2(BAR_W * clampf(p, 0.02, 1.0), 2)
		ResourceLoader.THREAD_LOAD_LOADED:
			print("BOOTSPLASH_ABS_LOAD_DONE_MS ", Time.get_ticks_msec())
			print("BOOTSPLASH_LOAD_DONE_MS ", Time.get_ticks_msec() - _ready_ms)
			_adopt_menu()
		ResourceLoader.THREAD_LOAD_FAILED, ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_fail("主菜单场景加载失败")


func _adopt_menu() -> void:
	_adopting = true
	var packed: PackedScene = ResourceLoader.load_threaded_get(MENU_SCENE)
	if packed == null:
		_fail("主菜单场景为空")
		return
	if _menu != null:
		_adopting = false
		return
	_clear_prompt()
	_menu = packed.instantiate()
	add_child(_menu)

	# 保留原有 --shot 截图工具链：截菜单时不带启动层
	if _has_arg("--shot="):
		_layer.queue_free()
		_layer = null
		set_process(false)
		return

	_bar.size = Vector2(BAR_W, 2)
	print("BOOTSPLASH_ABS_ADOPT_MS ", Time.get_ticks_msec())
	var elapsed := Time.get_ticks_msec() - _first_frame_tick
	var wait := maxi(0, MIN_VISIBLE_MS - elapsed)
	if wait > 0:
		await get_tree().create_timer(wait / 1000.0).timeout
	await get_tree().process_frame
	await get_tree().process_frame

	if _breath != null and _breath.is_valid():
		_breath.kill()
	if _layer == null:
		return
	print("BOOTSPLASH_ABS_FADE_START_MS ", Time.get_ticks_msec())
	var tw := create_tween()
	tw.tween_property(_fade_root, "modulate:a", 0.0, FADE_SEC).set_trans(Tween.TRANS_SINE)
	await tw.finished
	print("BOOTSPLASH_FADE_DONE_MS ", Time.get_ticks_msec() - _ready_ms)
	print("BOOTSPLASH_ABS_FADE_DONE_MS ", Time.get_ticks_msec())
	print("BOOTSPLASH_MAX_FRAME_MS ", "%.1f" % _max_frame_ms)
	_shot("02_after_fade")
	_layer.queue_free()
	_layer = null
	set_process(false)


func _fail(msg: String) -> void:
	_failed = true
	if _breath != null and _breath.is_valid():
		_breath.kill()
	if _art != null:
		_art.modulate.a = 1.0
	print("BOOTSPLASH_ERROR ", msg)

	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)

	var label := Label.new()
	label.text = "启动资源加载失败\n%s\n可尝试直接进入菜单。" % msg
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.55, 0.12, 0.10))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(560, 0)
	box.add_child(label)

	var btn := Button.new()
	btn.text = "仍要进入菜单"
	btn.custom_minimum_size = Vector2(220, 44)
	btn.pressed.connect(_fallback_menu)
	box.add_child(btn)


func _fallback_menu() -> void:
	_clear_prompt()
	if _menu != null:
		return
	var packed: PackedScene = load(MENU_SCENE)
	if packed == null:
		print("BOOTSPLASH_ERROR fallback_failed")
		return
	_menu = packed.instantiate()
	add_child(_menu)
	_adopting = false
	print("BOOTSPLASH_FALLBACK_OK")
	if _layer != null:
		_layer.queue_free()
		_layer = null
	set_process(false)


func _has_arg(prefix: String) -> bool:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if String(a).begins_with(prefix):
			return true
	return false


func _arg_value(prefix: String) -> String:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with(prefix):
			return s.substr(prefix.length())
	return ""


func _show_slow_prompt() -> void:
	if _prompt != null or _fade_root == null:
		return
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_fade_root.add_child(box)

	var label := Label.new()
	label.text = "加载时间较长（已超过 15 秒），可先进入菜单"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.30, 0.24, 0.20))
	box.add_child(label)

	var btn := Button.new()
	btn.text = "直接进入菜单"
	btn.custom_minimum_size = Vector2(200, 40)
	btn.pressed.connect(_fallback_menu)
	box.add_child(btn)
	_prompt = box
	_shot("03_timeout")


func _clear_prompt() -> void:
	if _prompt != null:
		_prompt.queue_free()
		_prompt = null


func _shot(tag: String) -> void:
	var dir := ""
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--boot-shot="):
			dir = s.substr(12)
	if dir == "":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(tag + ".png"))
