extends Node3D
## 岔路决斗（核心循环 v0.2）
## 飞行棋走格 + 自走棋式背包/装备占位 + 三国杀式 HP/攻击范围/道具。
## 本阶段规则唯一来源：docs/design/core-loop-design.md；全部数值：assets/data/game_config.json。

const D := preload("res://src/modes/party/PartyData.gd")
const HudScript := preload("res://src/modes/party/Hud.gd")
const ContentPacksScript := preload("res://src/shared/content/ContentPacks.gd")
const CONFIG_PATH := "res://assets/modes/party/data/game_config.json"

const RING_R := 940.0
const TILE_TOP := 8.0
const CAM_DIST_MIN := 1000.0
const CAM_DIST_MAX := 6000.0
const CAM_PAN_LIMIT := 1800.0
const CAM_PITCH_MIN := 6.0
const CAM_PITCH_MAX := 84.0
const SAVE_PATH := "user://save_party.json"
const SAVE_VERSION := 1
const THEME_PITCH := {
	"cozy": 38.0, "dusk": 46.0, "frost": 44.0, "ember": 40.0,
	"jade": 42.0, "void": 34.0, "dune": 36.0, "clock": 24.0,
	"suzhou": 25.0, "taihe": 22.0, "pingyao": 27.0, "lujiazui": 20.0,
	"venice": 32.0, "iceland": 24.0, "camp": 38.0, "leiyu": 42.0,
}

var arena: PartyArena
var save_store: SaveStore
var hud
var sfx
var ambient: AudioStreamPlayer
var camera: Camera3D

var CFG: Dictionary = {}
var RING_N := 40
var GOAL_PROGRESS := 40
var START_INDEX: Array = [0, 10, 20, 30]
var JUNCTIONS: Array = [5, 15, 25, 35]
var TILE_TYPES: Dictionary = {}

var pts: Dictionary = {}
var ring: Array = []
var theme_id := "dusk"

var players: Array = []
var current := 0
var human_style := 0
var started := false
var game_over := false
var winner := -1
var turns := 0

var round_index := 1
var round_starter := 0
var turn_in_round := 0
var center_started := false
var center_countdown := 0
var center_armed_round := 0
var center_entries: Array = []
var elimination_order: Array = []

var phase := "menu"
var busy := false
var dice_a := 1
var dice_b := 1

## 相机目标值（输入直接改这些），实际渲染走 _s_* 平滑值
var cam_yaw := deg_to_rad(34.0)
var cam_pitch := deg_to_rad(46.0)
var cam_dist := 3040.0
var cam_target := Vector3(0, 20, 0)
var _s_yaw := cam_yaw
var _s_pitch := cam_pitch
var _s_dist := cam_dist
var _s_target := cam_target
var _yaw_vel := 0.0
var _pitch_vel := 0.0
var look_sens := 1.0
var dragging := false
var panning := false
## 骰子点击：左键按下时判定是否落在中央骰子上，松手位移够小才算点击
var _dice_click_armed := false
var _click_start := Vector2.ZERO
## 触摸手势状态：单指平移 / 双指捏合缩放 + 双指拖动
var _touches: Dictionary = {}
var _touch_start: Dictionary = {}
var _pinch_dist := 0.0
var _pinch_mid := Vector2.ZERO

## 创建界面资源预载：天空/HDRI 与当前角色 GLB 后台线程加载，命中后常驻缓存
var _prefetch_cache: Dictionary = {}
var _prefetch_queue: Array = []
var _prefetch_done: Dictionary = {}
var _prefetch_current := ""
var _prefetch_total := 0
## 只保留当前选中角色的 GLB 缓存（每个约 25MB，全留会吃掉几百 MB）
var _prefetch_piece_path := ""

var _rebuilding := false
## 创建界面主题预览：全部主题世界常驻缓存（实测 16 套约 +544MB 静态内存）
var _preview_cache: Dictionary = {}
## 预览请求代号：连点时丢弃过期的构建结果
var _preview_gen := 0
var _preview_building := false
## 从点击到新世界激活之间为 true（含让出的一帧反馈）
var _preview_pending := false
## 用户当前想看的主题（预建完成时若仍是它，自动替换上屏）
var _preview_desired := ""
## 全部主题开机预建队列/进度
var _prebuild_queue: Array = []
var _prebuild_started := false
var _prebuilding := false
var _prebuild_done := false
var _main_warm_done := false
const PREVIEW_CACHE_MAX := 16
var sim_speed := 1.0
var autoplay := false
var auto_human := false
var autoplay_theme := "dusk"
var shots_mode := false
var shot_theme := "suzhou"
var _startup_audit := false
var _no_prebuild := false
var _t_ready := 0
var _t_prebuild_begin := 0
var _t_prebuild_end := 0
var shot_prefix := ""
var shot_pitch := 0.0
var shot_dist := 0.0


func _ready() -> void:
	# 模式壳会把参数放在普通 cmdline args；直接跑 party.tscn 时放在 user args。
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	_t_ready = Time.get_ticks_msec()
	_startup_audit = "--startup-audit" in args
	_no_prebuild = "--no-prebuild" in args
	if _startup_audit:
		print("STARTUP_READY_ABS_MS ", _t_ready)
	# 触摸设备：由 InputEventScreenTouch/Drag 统一处理手势，避免与模拟鼠标重复触发
	if DisplayServer.is_touchscreen_available():
		Input.set_emulate_mouse_from_touch(false)
	if "--autoplay" in args:
		autoplay = true
		sim_speed = 6.0
	if "--autoplay-human" in args:
		auto_human = true
		sim_speed = 6.0
	if "--shots" in args:
		shots_mode = true
	for a in args:
		if String(a).begins_with("--shot-theme="):
			shot_theme = String(a).split("=", true, 1)[1]
		elif String(a).begins_with("--autoplay-theme="):
			autoplay_theme = String(a).split("=", true, 1)[1]
		elif String(a).begins_with("--shot-prefix="):
			shot_prefix = String(a).split("=", true, 1)[1]
		elif String(a).begins_with("--shot-pitch="):
			shot_pitch = float(String(a).split("=", true, 1)[1])
		elif String(a).begins_with("--shot-dist="):
			shot_dist = float(String(a).split("=", true, 1)[1])
	save_store = SaveStore.new("party")
	_load_config()
	ContentPacksScript.ensure_ready()
	D.apply_content(ContentPacksScript.overlay_json("data/characters.json", []))
	if _content_report_requested():
		_print_content_report()
		get_tree().quit()
		return
	_build_board_data()
	_setup_camera()
	sfx = PartySfx.new()
	sfx.enabled = true
	add_child(sfx)
	hud = HudScript.new()
	add_child(hud)
	hud.start_game.connect(_on_start_game)
	hud.theme_previewed.connect(_on_theme_preview)
	hud.character_previewed.connect(_on_character_preview)
	hud.roll_pressed.connect(_on_roll_pressed)
	hud.die_chosen.connect(_on_die_chosen)
	hud.route_chosen.connect(_on_route_chosen)
	hud.action_chosen.connect(_on_action_chosen)
	hud.menu_pressed.connect(_on_back_to_menu)
	hud.save_requested.connect(_on_save_requested)
	hud.load_requested.connect(_on_load_requested)
	hud.quit_requested.connect(func(): get_tree().quit())
	hud.pause_requested.connect(_on_pause_requested)
	hud.resume_requested.connect(_on_resume_requested)
	hud.look_sensitivity_changed.connect(func(v: float): look_sens = clampf(v, 0.3, 2.5))
	get_tree().paused = false
	hud.show_main_menu()
	if _startup_audit:
		call_deferred("_mark_startup_menu")
	call_deferred("_rebuild_arena", false)
	# 开机预建时，建场本身就会把 16 套主题的天空/材质读进来；如果再并行跑线程预载，
	# load_threaded_get 会在主线程收尾，反而拖慢启动和首批点击。预建结束后再补角色 GLB。
	var will_prebuild := not _no_prebuild and not shots_mode and not autoplay and not auto_human \
			and not ("--theme-build-audit" in args) and not ("--prebuild-memory-audit" in args)
	if will_prebuild:
		call_deferred("_prebuild_all_themes")
	else:
		call_deferred("_start_prefetch")
	if "--startup-audit" in args:
		call_deferred("_run_startup_audit")
	elif "--theme-click-audit" in args:
		call_deferred("_run_theme_click_audit")
	elif "--rotate-center-audit" in args:
		call_deferred("_run_rotate_audit")
	elif "--theme-build-audit" in args:
		call_deferred("_run_theme_build_audit")
	elif "--preview-fidelity-audit" in args:
		call_deferred("_run_preview_fidelity_audit")
	elif "--prebuild-memory-audit" in args:
		call_deferred("_run_prebuild_memory_audit")
	elif "--ui-timing-audit" in args:
		call_deferred("_run_ui_timing_audit")
	elif shots_mode:
		call_deferred("_run_shots")
	elif autoplay or auto_human:
		call_deferred("_run_autoplay")


func _wait(sec: float) -> void:
	# process_always=false：ESC 暂停时等待也会停住，不会在菜单背后继续结算
	await get_tree().create_timer(maxf(0.001, sec / sim_speed), false).timeout


func _trace(msg: String) -> void:
	if autoplay or auto_human:
		print("TRACE ", msg)


# ---------------------------------------------------------------- 配置

func _load_config() -> void:
	# 内容包：同路径 JSON 作为 res:// 基线的 merge patch 叠加；无包时等价于原逻辑
	var data = ContentPacksScript.read_json_with_patch("data/game_config.json", CONFIG_PATH, {})
	if not (data is Dictionary):
		push_error("无法读取 game_config.json")
		return
	CFG = data
	var board: Dictionary = CFG.get("board", {})
	RING_N = int(board.get("ring_tiles", 40))
	GOAL_PROGRESS = int(board.get("goal_progress", 40))
	START_INDEX = _int_array(board.get("start_indices", [0, 10, 20, 30]))
	JUNCTIONS = _int_array(board.get("junctions", [5, 15, 25, 35]))
	TILE_TYPES.clear()
	var tiles: Dictionary = board.get("tiles", {})
	# 先铺普通类型，再让起点/岔路覆盖，保证优先级
	for type_id in ["event", "combat", "shop", "start", "junction"]:
		for idx in _int_array(tiles.get(type_id, [])):
			TILE_TYPES[int(idx)] = type_id


func _int_array(a) -> Array:
	var out: Array = []
	if a is Array:
		for v in a:
			out.append(int(v))
	return out


func _tile_type(idx: int) -> String:
	return String(TILE_TYPES.get(posmod(idx, RING_N), "normal"))


func _cfg(path: Array, fallback = null):
	var cur = CFG
	for key in path:
		if not (cur is Dictionary) or not cur.has(key):
			return fallback
		cur = cur[key]
	return cur


func _content_report_requested() -> bool:
	return "--content-report" in OS.get_cmdline_user_args()


## 验证用：打印内容包最终生效值；正常游戏不会走到这里
func _print_content_report() -> void:
	var th: Dictionary = PartyArena.THEMES.get("dusk", {})
	ContentPacksScript.apply_theme_overrides(PartyArena.THEMES)
	th = PartyArena.THEMES.get("dusk", th)
	var sky := String(th.get("sky", ""))
	var char_name := ""
	for ch in D.CHARACTERS:
		if String(ch.get("slug", "")) == "swordsman":
			char_name = String(ch.get("name", ""))
			break
	print("CONTENT_REPORT game=party client=%s packs=%s damage_max=%s dart=%s swordsman=%s theme_ambient=%s theme_sky=%s theme_tex=%s" % [
		ContentPacksScript.client_version(),
		",".join(ContentPacksScript.active_ids()),
		str(_cfg(["combat", "damage_max"], "?")),
		str(_cfg(["items", "defs", "dart", "name"], "?")),
		char_name,
		str(th.get("ambient", "?")),
		sky,
		ContentPacksScript.texture_info(sky),
	])


# ---------------------------------------------------------------- 棋盘数据

func _build_board_data() -> void:
	var data = ContentPacksScript.read_json_with_patch("data/board.json", "res://assets/shared/data/board.json", {})
	var base_points: Dictionary = data.get("points", {}) if data is Dictionary else {}
	pts.clear()
	var a0 := deg_to_rad(360.0 / float(RING_N) - 180.0)
	for k in RING_N:
		var ang := a0 + TAU * float(k) / float(RING_N)
		pts["BS%02d" % k] = [cos(ang) * RING_R, 1.0, sin(ang) * RING_R]
	for key in base_points.keys():
		if String(key).begins_with("GL"):
			var p: Array = base_points[key]
			pts[key] = [float(p[0]) * 2.04, float(p[1]) if p.size() > 1 else 1.0, float(p[2]) * 2.04]
	for t in 4:
		var ang2 := a0 + TAU * float(t) / 4.0
		for k in 4:
			pts["HM%d_%d" % [t + 1, k + 1]] = [cos(ang2) * (1058.0 - 36.0 * k), 1.0, sin(ang2) * (1058.0 - 36.0 * k)]
			pts["HB%d_%d" % [t + 1, k + 1]] = [cos(ang2) * (1168.0 + 26.0 * k), 1.0, sin(ang2) * (1168.0 + 26.0 * k)]
	ring.clear()
	for k in RING_N:
		ring.append("BS%02d" % k)


func _pt(name: String, y := TILE_TOP) -> Vector3:
	var p: Array = pts.get(name, [0.0, 1.0, 0.0])
	return Vector3(float(p[0]), y, float(p[2]))


func _ring_pos(idx: int) -> Vector3:
	return _pt("BS%02d" % posmod(idx, RING_N))


func _base_pos(team: int) -> Vector3:
	return _pt("HM%d_1" % (team + 1), TILE_TOP + 2.0)


func _goal_pos(team: int) -> Vector3:
	return _pt("GL%d_4" % (team + 1), TILE_TOP + 4.0)


func _center_pos(team: int) -> Vector3:
	var off := deg_to_rad(float(_cfg(["center", "slot_angle_offset_deg"], 45.0)))
	var r := float(_cfg(["center", "slot_radius"], 330.0))
	var a := off + TAU * float(team) / 4.0
	return Vector3(cos(a) * r, TILE_TOP + 2.0, sin(a) * r)


func _branch_danger_pos(idx: int) -> Vector3:
	var p := _ring_pos(idx)
	var inward := Vector3(-p.x, 0.0, -p.z).normalized()
	var q := p + inward * 175.0
	return Vector3(q.x, TILE_TOP + 6.0, q.z)


func _branch_resource_pos(idx: int) -> Vector3:
	var p := _ring_pos(idx)
	var out := Vector3(p.x, 0.0, p.z).normalized()
	var q := p + out * 200.0
	return Vector3(q.x, TILE_TOP + 6.0, q.z)


# ---------------------------------------------------------------- 相机

## 棋盘几何中心：优先用 Arena 的环道格节点，Arena 尚未建好时退回环道坐标平均
func _board_pivot() -> Vector3:
	if is_instance_valid(arena) and arena.has_method("board_focus_point"):
		return arena.board_focus_point()
	return _audit_board_center()


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 34.0
	camera.near = 1.0
	camera.far = 9000.0
	add_child(camera)
	camera.current = true
	_update_camera()


func _fit_camera() -> void:
	cam_yaw = deg_to_rad(34.0)
	cam_pitch = deg_to_rad(float(THEME_PITCH.get(theme_id, 46.0)))
	cam_dist = 3040.0
	# 旋转/俯仰的唯一 pivot：棋盘几何中心。四角到屏幕中心对称，切主题也不漂移
	cam_target = _board_pivot()
	camera.fov = 34.0
	camera.far = 9000.0
	match theme_id:
		"suzhou":
			cam_dist = 2700.0
		"taihe":
			cam_dist = 3100.0
		"pingyao":
			cam_dist = 2900.0
		"lujiazui":
			cam_dist = 3500.0
			camera.far = 12000.0
		"iceland":
			cam_dist = 3400.0
			camera.far = 40000.0
		"leiyu":
			cam_dist = 3200.0
			camera.far = 24000.0
	_apply_cam_limits()
	if shot_pitch > 0.0:
		cam_pitch = deg_to_rad(shot_pitch)
	if shot_dist > 0.0:
		cam_dist = shot_dist
	_ensure_camera_ready()
	_snap_camera()


func _ensure_camera_ready() -> void:
	# 场景重建 / 切换主题后强制夺回 current，避免出现“有声音但画面全黑”。
	if camera == null:
		_setup_camera()
	camera.current = true
	camera.near = 1.0
	if camera.far < 9000.0:
		camera.far = 9000.0


func _apply_cam_limits() -> void:
	cam_dist = clampf(cam_dist, CAM_DIST_MIN, CAM_DIST_MAX)
	cam_pitch = clampf(cam_pitch, deg_to_rad(CAM_PITCH_MIN), deg_to_rad(CAM_PITCH_MAX))
	cam_target.x = clampf(cam_target.x, -CAM_PAN_LIMIT, CAM_PAN_LIMIT)
	cam_target.z = clampf(cam_target.z, -CAM_PAN_LIMIT, CAM_PAN_LIMIT)
	cam_target.y = clampf(cam_target.y, 0.0, 220.0)


## 立即把平滑值对齐到目标值：重建棋盘 / 复位 / 截图时避免从上一个主题扫过来
func _snap_camera() -> void:
	_apply_cam_limits()
	_yaw_vel = 0.0
	_pitch_vel = 0.0
	_s_yaw = cam_yaw
	_s_pitch = cam_pitch
	_s_dist = cam_dist
	_s_target = cam_target
	_update_camera()


## 屏幕拖动 → 世界平面平移：内容跟随手指/鼠标移动，位移量随镜头距离缩放
func _pan_camera_by_pixels(delta: Vector2) -> void:
	var k := cam_dist * 0.0016 * look_sens
	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	cam_target += (fwd * delta.y - right * delta.x) * k
	_apply_cam_limits()


func _zoom_camera(factor: float) -> void:
	cam_dist = clampf(cam_dist * factor, CAM_DIST_MIN, CAM_DIST_MAX)


func _update_camera() -> void:
	if camera == null:
		return
	# 任意偏航角都绕棋盘中心环绕；俯仰角被夹在 6°~84°，永远不会翻到棋盘底下或顶部翻转
	var dir := Vector3(sin(_s_yaw), 0.0, cos(_s_yaw))
	var cp := cos(_s_pitch) * _s_dist
	var sp := sin(_s_pitch) * _s_dist
	camera.position = _s_target + dir * cp + Vector3(0, sp, 0)
	# 低角度时也要确保相机在地面之上：按棋盘中心抬到安全高度，避免穿到棋盘底下
	var min_cam_y := _board_pivot().y + 40.0
	if camera.position.y < min_cam_y:
		camera.position.y = min_cam_y
	camera.look_at(_s_target, Vector3.UP)


func _process(delta: float) -> void:
	# 鼠标在窗口外松开时可能收不到 release，主动纠正拖拽状态
	if panning and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) \
			and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		panning = false
	if dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dragging = false
	# 方向键 / WASD：与左键拖动同手感旋转棋盘（右 → 棋盘右转，下 → 俯仰抬高）
	var kx := Input.get_axis("ui_left", "ui_right")
	var ky := Input.get_axis("ui_up", "ui_down")
	if Input.is_physical_key_pressed(KEY_A):
		kx = -1.0
	if Input.is_physical_key_pressed(KEY_D):
		kx = 1.0
	if Input.is_physical_key_pressed(KEY_W):
		ky = -1.0
	if Input.is_physical_key_pressed(KEY_S):
		ky = 1.0
	if not is_zero_approx(kx) or not is_zero_approx(ky):
		cam_yaw -= kx * 1.5 * delta * look_sens
		cam_pitch = clampf(cam_pitch + ky * 1.1 * delta * look_sens,
			deg_to_rad(CAM_PITCH_MIN), deg_to_rad(CAM_PITCH_MAX))
		_apply_cam_limits()
	# 松手后保留一点旋转惯性，再指数衰减；拖动中不叠加速度
	var yv := _yaw_vel
	var pv := _pitch_vel
	if not dragging:
		cam_yaw += yv * delta
		cam_pitch += pv * delta
		var damp := exp(-delta * 7.0)
		_yaw_vel = yv * damp
		_pitch_vel = pv * damp
		if absf(_yaw_vel) < 0.001:
			_yaw_vel = 0.0
		if absf(_pitch_vel) < 0.001:
			_pitch_vel = 0.0
		_apply_cam_limits()
	# 目标值 → 渲染值：指数平滑，缩放 / 平移 / 旋转都不会一跳一跳
	var k := 1.0 - exp(-delta * 13.0)
	_s_yaw = lerpf(_s_yaw, cam_yaw, k)
	_s_pitch = lerpf(_s_pitch, cam_pitch, k)
	_s_dist = lerpf(_s_dist, cam_dist, k)
	_s_target = _s_target.lerp(cam_target, k)
	_update_camera()
	if is_instance_valid(hud):
		hud.update_hp_overlay(players, camera)
	_poll_prefetch()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			# 左键：拖动棋盘旋转（环绕）；松手位移很小时判定为点击骰子
			dragging = event.pressed
			if event.pressed:
				panning = false
				_click_start = event.position
				_dice_click_armed = _can_roll_by_click() and _ray_hits_dice(event.position)
				_yaw_vel = 0.0
				_pitch_vel = 0.0
			else:
				var was_armed := _dice_click_armed
				_dice_click_armed = false
				if was_armed and event.position.distance_to(_click_start) < 12.0 and _can_roll_by_click():
					_on_roll_pressed()
		elif event.button_index == MOUSE_BUTTON_RIGHT or event.button_index == MOUSE_BUTTON_MIDDLE:
			# 右键（含中键）：拖动棋盘锚点平移
			panning = event.pressed
			if event.pressed:
				dragging = false
				_dice_click_armed = false
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(0.90)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(1.112)
	elif event is InputEventMouseMotion:
		if dragging:
			# 画面跟随鼠标：向右拖 → 棋盘跟向右转；向下拖 → 近端下沉（俯仰抬高）
			cam_yaw -= event.relative.x * 0.005 * look_sens
			cam_pitch = clampf(cam_pitch + event.relative.y * 0.004 * look_sens,
				deg_to_rad(CAM_PITCH_MIN), deg_to_rad(CAM_PITCH_MAX))
			# 记录角速度用于松手后的惯性（只按最后一段位移估算，幅度保守）
			_yaw_vel = clampf(-event.relative.x * 0.075 * look_sens, -3.5, 3.5)
			_pitch_vel = clampf(event.relative.y * 0.055 * look_sens, -2.0, 2.0)
		elif panning:
			_pan_camera_by_pixels(event.relative)
	elif event is InputEventMagnifyGesture:
		# 触控板 / 桌面触屏的捏合手势
		_zoom_camera(1.0 / maxf(event.factor, 0.05))
	elif event is InputEventPanGesture:
		_pan_camera_by_pixels(event.delta * 18.0)
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			_touch_start[event.index] = event.position
		else:
			var start: Vector2 = _touch_start.get(event.index, event.position)
			_touches.erase(event.index)
			_touch_start.erase(event.index)
			if _touches.size() < 2:
				_pinch_dist = 0.0
			if event.position.distance_to(start) < 14.0 and _can_roll_by_click() \
					and _ray_hits_dice(event.position):
				_on_roll_pressed()
	elif event is InputEventScreenDrag:
		if not _touches.has(event.index):
			return
		_touches[event.index] = event.position
		if _touches.size() >= 2:
			_handle_pinch()
		else:
			_pan_camera_by_pixels(event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_fit_camera()
			return
		if event.keycode == KEY_EQUAL or event.keycode == KEY_PLUS or event.keycode == KEY_KP_ADD:
			_zoom_camera(0.90)
			return
		if event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_zoom_camera(1.112)
			return


## 当前是否处于「玩家该点骰子」的状态
func _can_roll_by_click() -> bool:
	return started and not game_over and not get_tree().paused and phase == "roll" and not busy \
		and players.size() > 0 and not bool(players[current].get("is_ai", false))


## 屏幕坐标射线是否命中棋盘中央的骰子（用包围球，足够宽容）
func _ray_hits_dice(screen_pos: Vector2) -> bool:
	if not is_instance_valid(camera) or not is_instance_valid(arena):
		return false
	var center: Vector3 = arena.dice_world_position()
	if center == Vector3.ZERO:
		return false
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	var radius := 46.0 * 2.45 * 1.55
	var oc := origin - center
	var b := oc.dot(dir)
	var c := oc.length_squared() - radius * radius
	var disc := b * b - c
	if disc < 0.0:
		return false
	var t := -b - sqrt(disc)
	return t > 0.0


func _handle_pinch() -> void:
	var keys := _touches.keys()
	if keys.size() < 2:
		return
	var a: Vector2 = _touches[keys[0]]
	var b: Vector2 = _touches[keys[1]]
	var d := a.distance_to(b)
	var mid := (a + b) * 0.5
	if _pinch_dist <= 1.0:
		_pinch_dist = d
		_pinch_mid = mid
		return
	cam_dist = clampf(cam_dist * (_pinch_dist / maxf(d, 1.0)), CAM_DIST_MIN, CAM_DIST_MAX)
	var delta := mid - _pinch_mid
	if delta.length() > 0.5:
		_pan_camera_by_pixels(delta)
	_update_camera()
	_pinch_dist = d
	_pinch_mid = mid


# ---------------------------------------------------------------- 场景重建

func _detach_active_from_cache() -> void:
	for id in _preview_cache:
		if _preview_cache[id] == arena:
			_preview_cache.erase(id)
			return


func _rebuild_arena(with_players: bool) -> void:
	if _rebuilding:
		return
	_rebuilding = true
	_preview_gen += 1
	for p in players:
		if is_instance_valid(p.get("node", null)):
			p["node"].queue_free()
	players.clear()
	if is_instance_valid(arena):
		# 进入正式对局时把当前预览世界从缓存摘掉再释放；其余 15 套隐藏世界继续常驻，
		# 这样打完一局回到菜单再点任何主题仍然即时。
		_detach_active_from_cache()
		arena.queue_free()
		arena = null
	await get_tree().process_frame
	arena = PartyArena.new()
	arena.name = "PartyArena"
	add_child(arena)
	arena.sfx = sfx
	if not PartyArena.THEMES.has(theme_id):
		push_warning("Theme: 未知主题 %s，回退 dusk" % theme_id)
		theme_id = "dusk"
	arena.build(pts, ring, D.TEAM_COLORS, theme_id, 100.0, 1.0)
	_build_branch_markers()
	_build_tile_markers()
	_fit_camera()
	_update_ambient()
	if with_players:
		_build_players()
	_rebuilding = false
	if with_players:
		hud.update_players(players, current)
	else:
		_preview_cache[theme_id] = arena


func _build_branch_markers() -> void:
	for idx in JUNCTIONS:
		var p := _ring_pos(idx)
		var inward := Vector3(-p.x, 0.0, -p.z).normalized()
		var out := -inward
		var dp := p + inward * 175.0
		var rp := p + out * 200.0
		var dn := arena.spawn_event_cell(Vector3(dp.x, TILE_TOP, dp.z), Color("ff6a5a"), "险")
		if dn != null:
			dn.name = "DangerPad%d" % idx
		var rn := arena.spawn_event_cell(Vector3(rp.x, TILE_TOP, rp.z), Color("ffd166"), "资")
		if rn != null:
			rn.name = "ResourcePad%d" % idx
		var safe := arena._billboard_label("安", Color("8ff0c0"), 42.0)
		safe.position = Vector3(p.x, 120.0, p.z)
		arena.add_child(safe)


func _build_tile_markers() -> void:
	var colors := {"shop": Color("ffd166"), "event": Color("9fe0ff"), "combat": Color("ff8a7a")}
	var symbols := {"shop": "商", "event": "事", "combat": "战"}
	for idx in TILE_TYPES.keys():
		var t := String(TILE_TYPES[idx])
		if not symbols.has(t):
			continue
		var p := _ring_pos(int(idx))
		var lbl := arena._billboard_label(String(symbols[t]), Color(colors[t]), 24.0)
		lbl.position = Vector3(p.x, 74.0, p.z)
		arena.add_child(lbl)


func _update_ambient() -> void:
	# 与骑士飞行棋共用 AudioService；雷域 BGM 也走同一首 amb_leiyu_bgm.wav。
	AudioService.play_bgm(theme_id, -12.0 if theme_id == "leiyu" else -18.0)


# ---------------------------------------------------------------- 开局

func _on_theme_preview(id: String) -> void:
	if started:
		return
	if id == theme_id and not _preview_pending and is_instance_valid(arena):
		return
	_preview_gen += 1
	var gen := _preview_gen
	_preview_desired = id
	# 1) 先在旧棋盘上做轻量换色，保证点击当帧就有反馈
	theme_id = id
	if is_instance_valid(arena):
		arena.set_theme(id, true)
	# 2) 已预建好的世界 → 直接切，不等
	if _preview_cache.has(id):
		var cached: PartyArena = _preview_cache[id]
		if is_instance_valid(cached):
			_preview_pending = false
			_activate_preview(id, cached)
			return
	# 3) 开机预建还没轮到它：轻预览先顶上，插队到预建队列最前，建好后自动替换
	if _prebuilding and not _prebuild_done:
		_prebuild_queue.erase(id)
		_prebuild_queue.push_front(id)
		_preview_pending = true
		if is_instance_valid(hud):
			hud.set_prefetch_status("正在生成主题世界…")
		return
	# 4) 预建已结束（例如打完一局重新回菜单）才走同步兜底
	_preview_pending = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if started or gen != _preview_gen:
		_preview_pending = false
		return
	_preview_building = true
	var built := _make_preview_arena(id)
	_preview_building = false
	_preview_pending = false
	_preview_cache[id] = built
	_paint_prefetch_status()
	if started or gen != _preview_gen:
		return
	_activate_preview(id, built)


func _is_setup_visible() -> bool:
	return is_instance_valid(hud) and hud._menu != null and hud._menu.visible


## 启动画面是否仍在不透明覆盖（BootSplash 的 _layer 在淡出后才置空）。
## 只有确定看不见时才做后台预热，避免菜单背后闪一下别的主题。
func _splash_still_opaque() -> bool:
	var cs := get_tree().current_scene
	if cs == null:
		return false
	var l = cs.get("_layer")
	return l != null and is_instance_valid(l)


func _make_preview_arena(id: String) -> PartyArena:
	var a := PartyArena.new()
	a.name = "PartyArenaPreview"
	add_child(a)
	a.sfx = sfx
	a.build(pts, ring, D.TEAM_COLORS, id, 100.0, 1.0)
	# 标记也要建在新棋盘上；这两个函数通过 arena 指针取节点
	var prev := arena
	arena = a
	_build_branch_markers()
	_build_tile_markers()
	arena = prev
	a.set_preview_active(false)
	return a


## 离屏预热：在独立 SubViewport 的世界里把主题渲染一帧，触发 shader 编译与天空辐照度生成。
## 全程不可见，不会在菜单上闪一下；完成后把 arena 归位到主场景并隐藏。
func _warm_preview_arena(a: PartyArena) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.world_3d = World3D.new()
	# 与主视口保持同一套管线参数，避免离屏预热编译的是另一套 shader 变体
	var main_vp := get_viewport()
	vp.msaa_3d = main_vp.msaa_3d
	vp.screen_space_aa = main_vp.screen_space_aa
	vp.use_taa = main_vp.use_taa
	vp.use_debanding = main_vp.use_debanding
	vp.scaling_3d_mode = main_vp.scaling_3d_mode
	vp.scaling_3d_scale = main_vp.scaling_3d_scale
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.near = 1.0
	cam.far = 30000.0
	vp.add_child(cam)
	# 用与真实预览完全一致的机位，确保棋盘和主题近景真正进画面（否则可能被山体/建筑挡住）
	var tid := a.theme_id
	var pitch := deg_to_rad(float(THEME_PITCH.get(tid, 46.0)))
	var dist := 3040.0
	match tid:
		"suzhou":
			dist = 2700.0
		"taihe":
			dist = 3100.0
		"pingyao":
			dist = 2900.0
		"lujiazui":
			dist = 3500.0
		"iceland":
			dist = 3400.0
		"leiyu":
			dist = 3200.0
	var pivot := _board_pivot()
	var yaw := deg_to_rad(34.0)
	var dir := Vector3(sin(yaw), 0.0, cos(yaw))
	cam.position = pivot + dir * cos(pitch) * dist + Vector3(0.0, sin(pitch) * dist, 0.0)
	cam.look_at(pivot, Vector3.UP)
	cam.current = true
	a.reparent(vp, false)
	a.set_preview_active(true)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	# 第二帧换俯瞰机位，把环绕在棋盘外围、真实机位看不到的主题物件也画一遍
	cam.position = Vector3(0.0, 7200.0, 0.5)
	cam.fov = 76.0
	cam.look_at(Vector3.ZERO, Vector3.UP)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	a.set_preview_active(false)
	a.reparent(self, false)
	vp.queue_free()


func _activate_preview(id: String, a: PartyArena) -> void:
	if a == arena:
		theme_id = id
		a.set_preview_active(true)
		return
	var old := arena
	arena = a
	theme_id = id
	a.set_preview_active(true)
	if is_instance_valid(old):
		old.set_preview_active(false)
	_prune_preview_cache()


func _prune_preview_cache() -> void:
	if _preview_cache.size() <= PREVIEW_CACHE_MAX:
		return
	for id in _preview_cache.keys():
		if _preview_cache.size() <= PREVIEW_CACHE_MAX:
			break
		if String(id) == theme_id:
			continue
		var a: PartyArena = _preview_cache[id]
		if a == arena:
			continue
		_preview_cache.erase(id)
		if is_instance_valid(a):
			a.queue_free()


## 开机把 16 套主题世界全部预建；重场景排在前面，尽量在 3s 启动画面内完成。
## 没建完的继续逐帧排队，点击未就绪主题时轻预览顶上，建好自动替换。
func _prebuild_all_themes() -> void:
	if _prebuild_started:
		return
	_prebuild_started = true
	_prebuilding = true
	while _rebuilding:
		await get_tree().process_frame
	_t_prebuild_begin = Time.get_ticks_msec()
	if _startup_audit:
		print("STARTUP_PREBUILD_BEGIN_ABS_MS ", _t_prebuild_begin)
	var order: Array = []
	# 苏园是默认展示主题，先建；随后把轻量主题一口气建完（每套 20~40ms），
	# 让启动画面刚淡出时大部分主题已可即时点开，最后再啃重场景。
	for id in ["suzhou", "cozy", "frost", "ember", "jade", "void", "dune", "clock",
			"camp", "iceland", "leiyu", "taihe", "pingyao", "lujiazui", "venice"]:
		if D.THEME_IDS.has(id):
			order.append(id)
	for id in D.THEME_IDS:
		if not order.has(id):
			order.append(id)
	_prebuild_queue = order
	_paint_prefetch_status()
	while not _prebuild_queue.is_empty():
		if started:
			break
		var id := String(_prebuild_queue.pop_front())
		if _preview_cache.has(id) and is_instance_valid(_preview_cache[id]):
			_paint_prefetch_status()
			continue
		# 让出一帧，保证用户点击的换色/选中态已经上屏
		await get_tree().process_frame
		if started:
			break
		# 期间用户点了别的主题：把它插到队首，当前主题放回队尾
		if _preview_desired != "" and _preview_desired != id \
				and not _preview_cache.has(_preview_desired):
			_prebuild_queue.push_back(id)
			continue
		_preview_building = true
		var bt := Time.get_ticks_msec()
		var a := _make_preview_arena(id)
		if _startup_audit:
			print("STARTUP_PREBUILD_THEME %s ms=%d" % [id, Time.get_ticks_msec() - bt])
		# 在离屏 SubViewport 里渲染一帧：把该主题的 shader 编译 / 天空辐照度生成
		# 挪到启动画面背后，玩家第一次点开时不再有二三百毫秒的首帧停顿。
		var wt := Time.get_ticks_msec()
		await _warm_preview_arena(a)
		if _startup_audit:
			print("STARTUP_WARM_THEME %s ms=%d" % [id, Time.get_ticks_msec() - wt])
		_preview_building = false
		_preview_cache[id] = a
		_paint_prefetch_status()
		if _preview_desired == id:
			_preview_pending = false
			if not started and _is_setup_visible():
				_activate_preview(id, a)
		# 趁启动画面还不透明，提前把「创建界面 + 换两次主题」这条主视口路径走一遍；
		# 主视口首次启用新的环境/后处理组合会停顿两三百毫秒，放在这里就不影响点击。
		if not _main_warm_done and not started and _preview_desired == "" \
				and _splash_still_opaque() and _preview_cache.has("cozy") \
				and _preview_cache.has("dusk"):
			_main_warm_done = true
			var before_id := theme_id
			var saved_idx: int = hud._theme_idx
			hud.show_setup()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			for tid2 in ["cozy", "dusk"]:
				var idx := D.THEME_IDS.find(tid2)
				if idx >= 0:
					# 走真实点击路径（含按钮重绘），把 UI 首次绘制成本也在这里吃掉
					hud._pick_theme(idx)
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
			# 预热不能改玩家原有的主题选择；恢复选中态和原来那套世界
			hud._theme_idx = saved_idx
			hud._paint_theme_buttons()
			hud._paint_setup_summary()
			var back: PartyArena = _preview_cache.get(before_id, null)
			if back != null and is_instance_valid(back):
				_activate_preview(before_id, back)
			_preview_desired = ""
			hud.show_main_menu()
			await get_tree().process_frame
	_prebuilding = false
	_prebuild_done = _preview_cache.size() >= D.THEME_IDS.size()
	_preview_pending = false
	_paint_prefetch_status()
	_t_prebuild_end = Time.get_ticks_msec()
	if _startup_audit:
		print("STARTUP_PREBUILD_END_ABS_MS ", _t_prebuild_end)
		print("STARTUP_PREBUILD_MS ", _t_prebuild_end - _t_prebuild_begin)
		print("STARTUP_PREBUILD_THEMES %d" % _preview_cache.size())
		print("STARTUP_MEM_MB %.1f" % _static_mem_mb())
	# 天空等资源已被建场加载；这里只补角色 GLB 等剩余预载
	call_deferred("_start_prefetch")


func _on_character_preview(index: int) -> void:
	var i := posmod(index, D.CHARACTERS.size())
	var slug := String(D.CHARACTERS[i].get("slug", ""))
	if slug == "":
		return
	var path := PartyArena.default_piece_asset_path(slug)
	if path == _prefetch_piece_path:
		return
	_prefetch_piece_path = path
	# 释放上一个角色的 GLB 缓存，避免连点 12 个角色把内存吃满
	for k in _prefetch_cache.keys():
		if String(k).ends_with(".glb") and String(k) != path:
			_prefetch_cache.erase(k)
	var kept: Array = []
	for q in _prefetch_queue:
		if String(q).ends_with(".glb") and String(q) != path:
			_prefetch_total -= 1
		else:
			kept.append(q)
	_prefetch_queue = kept
	_queue_prefetch(path)


# ---------------------------------------------------------------- 创建界面预载

func _start_prefetch() -> void:
	# 1) 16 套主题的天空/HDRI：园林的 4K HDR 是点击卡顿主因，优先在后台解压
	for id in PartyArena.THEMES.keys():
		var th: Dictionary = PartyArena.THEMES[id]
		var sky_path: String = ContentPacksScript.resolve_theme_asset(String(id), String(th.get("sky", "")))
		if sky_path.begins_with("res://") and ContentPacksScript.path_readable(sky_path):
			_queue_prefetch(sky_path)
	# 2) 当前选中的角色 GLB（约 25MB/个，只预载当前选择，避免一次吃掉几百 MB）
	var slug := String(D.CHARACTERS[0].get("slug", ""))
	_prefetch_piece_path = PartyArena.default_piece_asset_path(slug)
	_queue_prefetch(_prefetch_piece_path)
	_paint_prefetch_status()


func _queue_prefetch(path: String) -> void:
	if path == "" or _prefetch_cache.has(path) or _prefetch_done.has(path):
		return
	if path == _prefetch_current or _prefetch_queue.has(path):
		return
	_prefetch_queue.append(path)
	_prefetch_total += 1
	_paint_prefetch_status()
	_pump_prefetch()


func _pump_prefetch() -> void:
	while _prefetch_current == "":
		if _prefetch_queue.is_empty():
			_paint_prefetch_status()
			return
		var p: String = String(_prefetch_queue.pop_front())
		if ResourceLoader.has_cached(p):
			_prefetch_cache[p] = ResourceLoader.load(p)
			_prefetch_done[p] = true
			continue
		if ResourceLoader.load_threaded_request(p, "", true) == OK:
			_prefetch_current = p
		else:
			_prefetch_done[p] = true
	_paint_prefetch_status()


func _poll_prefetch() -> void:
	if _prefetch_current == "":
		return
	var st := ResourceLoader.load_threaded_get_status(_prefetch_current)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		# 过期的角色 GLB 不再保留引用，让引擎回收
		if not _prefetch_current.ends_with(".glb") or _prefetch_current == _prefetch_piece_path:
			_prefetch_cache[_prefetch_current] = ResourceLoader.load_threaded_get(_prefetch_current)
	_prefetch_done[_prefetch_current] = true
	_prefetch_current = ""
	_pump_prefetch()


func _paint_prefetch_status() -> void:
	if not is_instance_valid(hud) or not hud.has_method("set_prefetch_status"):
		return
	# 主题世界构建中：不要被预载轮询覆盖掉"正在生成主题世界…"
	if _preview_pending or _preview_building:
		return
	if _prebuilding:
		var total := D.THEME_IDS.size()
		hud.set_prefetch_status("预建主题 %d/%d" % [mini(_preview_cache.size(), total), total])
		return
	if _prefetch_total <= 0:
		hud.set_prefetch_status("")
	elif _prefetch_done.size() >= _prefetch_total and _prefetch_current == "" and _prefetch_queue.is_empty():
		hud.set_prefetch_status("预载完成")
	else:
		hud.set_prefetch_status("预载 %d/%d" % [_prefetch_done.size(), _prefetch_total])


func _on_start_game(theme: String, style_index: int) -> void:
	if _rebuilding:
		await _wait_ready()
	theme_id = theme
	human_style = posmod(style_index, D.CHARACTERS.size())
	started = true
	game_over = false
	winner = -1
	turns = 0
	current = 0
	round_index = 1
	round_starter = 0
	turn_in_round = 0
	center_started = false
	center_countdown = 0
	center_armed_round = 0
	center_entries.clear()
	elimination_order.clear()
	phase = "roll"
	busy = false
	get_tree().paused = false
	hud.close_pause()
	hud.hide_die_popup()
	# 重建棋盘 + 装 4 个角色 GLB 是同步重活：先亮加载指示，再干重活
	hud.show_busy("载入对局…")
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await _rebuild_arena(true)
	hud.hide_busy()
	hud.clear_log()
	hud.show_game()
	hud.set_dice(1, 1)
	hud.set_center("")
	hud.log_line("开局：你是「%s」。" % D.CHARACTERS[human_style]["name"])
	hud.log_line("规则：40 格 → 中央战场；先到者触发 30 轮倒计时。")
	hud.log_line("落地后攻击范围内可攻击/用道具；阵营、天赋、装备库待开放。")
	hud.toast("四人局开始", "你 + 3 名 AI · 跑完 40 格进入中央战场", Color("ffe6b8"))
	if is_instance_valid(arena):
		arena.play_voice(human_style, "select", -4.0)
	await _wait(0.8)
	_begin_turn()


func _build_players() -> void:
	var ai_pool: Array = []
	for i in D.CHARACTERS.size():
		if i != human_style:
			ai_pool.append(i)
	ai_pool.shuffle()
	players.clear()
	var base_hp := int(_cfg(["combat", "base_hp"], 20))
	var base_atk := int(_cfg(["combat", "base_atk"], 2))
	var base_def := int(_cfg(["combat", "base_def"], 1))
	var bag_cap := int(_cfg(["bag", "capacity"], 4))
	for t in 4:
		var style_idx := human_style if t == 0 else int(ai_pool[t - 1])
		var ch: Dictionary = D.CHARACTERS[style_idx]
		var node: Node3D = arena.make_piece(t, style_idx, "guofeng")
		arena.add_child(node)
		node.position = _base_pos(t)
		arena.piece_face_center(node)
		players.append({
			"team": t,
			"style": style_idx,
			"char_name": String(ch["name"]),
			"skill": String(ch["skill"]),
			"skill_desc": String(ch["desc"]),
			"effect": String(ch["effect"]),
			"value": int(ch["value"]),
			"is_ai": t != 0 or autoplay,
			"hp": base_hp,
			"max_hp": base_hp,
			"atk": base_atk,
			"def": base_def,
			"coins": 0,
			"bag": {},
			"bag_capacity": bag_cap,
			"item_defs": _cfg(["items", "defs"], {}),
			"goal_progress": GOAL_PROGRESS,
			"shield": false,
			"progress": 0,
			"ring": int(START_INDEX[t]),
			"on_board": false,
			"in_center": false,
			"alive": true,
			"finished": false,
			"skill_used": false,
			"duel_bonus": 0,
			"move_bonus": 0,
			"statuses": [],
			"center_guard": false,
			"skip_turn": 0,
			"entry_order": 0,
			"equipment": {"weapon": null, "armor": null, "accessory": null},
			"faction": null,
			"talent": null,
			"node": node,
		})


# ---------------------------------------------------------------- 回合循环

func _begin_turn(skip_start_tick := false) -> void:
	if game_over:
		return
	var p: Dictionary = players[current]
	if not bool(p.get("alive", true)):
		_advance_turn()
		return
	phase = "start"
	busy = false
	# 读档时当前回合的开始效果已经结算过，不再重复扣中毒伤害
	if not skip_start_tick:
		_tick_turn_start(p)
	if game_over:
		return
	if not bool(p.get("alive", true)):
		_advance_turn()
		return
	if int(p.get("skip_turn", 0)) > 0:
		p["skip_turn"] = int(p["skip_turn"]) - 1
		hud.log_line("%s 被迷烟影响，跳过本回合。" % p["char_name"])
		hud.toast("跳过回合", "%s 无法行动" % p["char_name"], Color("c9a0ff"))
		await _wait(0.5)
		_advance_turn()
		return
	hud.update_players(players, current)
	var who := "你" if not bool(p["is_ai"]) else "AI"
	hud.set_turn("第 %d 轮 · 当前回合：%s（%s队 · %s）" % [
		round_index, who, D.TEAM_NODES[current], p["char_name"]],
		D.TEAM_COLORS[current].lightened(0.55))
	arena.set_active_team(current)
	arena.set_dice_hint(false)
	if bool(p.get("in_center", false)):
		await _center_turn(p)
		return
	phase = "roll"
	if p["is_ai"]:
		hud.set_step_hint("AI 正在思考并自动行动…")
		hud.enable_roll(false, "%s 正在思考…" % p["char_name"])
		await _wait(0.65)
		_do_roll()
	else:
		hud.set_step_hint("点击棋盘中央的骰子掷点")
		hud.enable_roll(true, "轮到你了：点击棋盘中央的骰子掷点")
		arena.set_dice_hint(true)
		if turns == 0:
			arena.play_voice(p["style"], "idle", -8.0)
		if auto_human:
			call_deferred("_auto_roll")


func _tick_turn_start(p: Dictionary) -> void:
	var keep: Array = []
	for st in p.get("statuses", []):
		if String(st.get("id", "")) == "poison":
			var dmg := int(_cfg(["buffs", "poison", "damage"], 1))
			hud.log_line("%s 中毒，受到 %d 伤害。" % [p["char_name"], dmg])
			_take_damage(p, dmg)
			if not bool(p.get("alive", true)):
				p["statuses"] = []
				return
			st["turns"] = int(st.get("turns", 1)) - 1
			if int(st["turns"]) > 0:
				keep.append(st)
		else:
			keep.append(st)
	p["statuses"] = keep
	if int(p.get("skip_turn", 0)) <= 0 and bool(p.get("center_guard", false)):
		p["center_guard"] = false
		_remove_status(p, "center_guard")


func _on_roll_pressed() -> void:
	if phase != "roll" or busy or game_over:
		return
	_do_roll()


func _do_roll() -> void:
	if busy or game_over:
		return
	busy = true
	phase = "rolling"
	arena.set_dice_hint(false)
	dice_a = randi_range(1, 6)
	dice_b = randi_range(1, 6)
	hud.enable_roll(false, "骰子滚动中…")
	hud.set_step_hint("骰子滚动中…")
	hud.set_dice(dice_a, dice_b)
	sfx.play("dice_roll", -4.0)
	if is_instance_valid(arena):
		await arena.roll_dice(dice_a)
	await _wait(0.18)
	var p: Dictionary = players[current]
	if p["is_ai"]:
		await _wait(0.25)
		var idx := _ai_pick_move_die(p)
		phase = "pick_die"
		_on_die_chosen(idx)
	else:
		phase = "pick_die"
		busy = false
		hud.set_step_hint("第二步：选一颗骰子走格；另一颗成为行动点")
		hud.show_die_choice(dice_a, dice_b)
		if auto_human:
			call_deferred("_auto_pick_die")


func _ai_pick_move_die(p: Dictionary) -> int:
	var skill_cost := int(_cfg(["turn", "skill_ap_cost"], 3))
	if not bool(p["skill_used"]) and maxi(dice_a, dice_b) >= skill_cost:
		return 0 if dice_a <= dice_b else 1
	return 0 if dice_a >= dice_b else 1


func _on_die_chosen(index: int) -> void:
	if phase != "pick_die" or game_over:
		return
	hud.hide_die_popup()
	phase = "move"
	busy = true
	hud.set_step_hint("棋子移动中…")
	var p: Dictionary = players[current]
	var move_points := dice_a if index == 0 else dice_b
	var ap := dice_b if index == 0 else dice_a
	sfx.play("ui_click", -6.0)
	await _execute_move(p, move_points, ap)


func _execute_move(p: Dictionary, move_points: int, ap: int) -> void:
	hud.log_line("%s 走 %d 格，行动点 %d。" % [p["char_name"], move_points, ap])
	var bonus := int(p.get("move_bonus", 0))
	if bonus > 0:
		move_points += bonus
		p["move_bonus"] = 0
	if _has_status(p, "haste"):
		var hv := int(_cfg(["buffs", "haste", "move"], 2))
		move_points += hv
		_remove_status(p, "haste")
		hud.toast("疾行生效", "本次额外前进 %d 格" % hv, Color("9fe0ff"))
	if _has_status(p, "slow"):
		var sv := absi(int(_cfg(["buffs", "slow", "move"], -1)))
		move_points = maxi(1, move_points - sv)
		_remove_status(p, "slow")
		hud.toast("迟缓生效", "本次少走 %d 格" % sv, Color("c9a0ff"))
	var junction := _first_junction_crossed(p, move_points)
	var route := "safe"
	if junction >= 0:
		if p["is_ai"] or auto_human:
			route = _ai_pick_route(p)
		if not p["is_ai"]:
			hud.set_step_hint("前方岔路：安全长路 / 危险捷径 / 资源岔路，点击一张路线卡")
			hud.show_route()
			if auto_human:
				call_deferred("_auto_route", route)
			route = await hud.route_chosen
			hud.hide_route()
		if p["is_ai"]:
			await _wait(0.3)
		_log_route(p, route)
	await _walk(p, move_points, route, junction)
	if game_over:
		return
	if bool(p.get("in_center", false)):
		_advance_turn()
		return
	if route == "danger" and bool(p.get("alive", true)):
		await _danger_event(p)
	if game_over:
		return
	if not bool(p.get("alive", true)):
		_advance_turn()
		return
	await _landing(p)
	if game_over:
		return
	if not bool(p.get("alive", true)) or bool(p.get("in_center", false)):
		_advance_turn()
		return
	await _attack_window(p)
	if game_over:
		return
	if not bool(p.get("alive", true)) or bool(p.get("in_center", false)):
		_advance_turn()
		return
	await _action_phase(p, ap, move_points)
	if game_over:
		return
	_advance_turn()


func _first_junction_crossed(p: Dictionary, steps: int) -> int:
	if int(p["progress"]) >= GOAL_PROGRESS:
		return -1
	var base_idx: int = int(p["ring"]) if bool(p["on_board"]) else int(START_INDEX[int(p["team"])])
	var maxj := int(_cfg(["board", "max_junctions_per_move"], 1))
	var found := 0
	for s in range(1, steps + 1):
		var idx := posmod(base_idx + s, RING_N)
		if JUNCTIONS.has(idx):
			found += 1
			if found > maxj:
				break
			return idx
	return -1


func _ai_pick_route(p: Dictionary) -> String:
	var behind := int(p["progress"]) < int(_cfg(["ai", "behind_progress"], 24))
	var poor := int(p["coins"]) < int(_cfg(["ai", "poor_coins"], 3))
	var group := "behind"
	if not behind and not poor:
		group = "leading_rich"
	elif not behind and poor:
		group = "leading_poor"
	var weights: Dictionary = _cfg(["ai", "route_weights", group], {"safe": 0.4, "danger": 0.3, "resource": 0.3})
	var r := randf()
	var acc := 0.0
	for key in ["safe", "danger", "resource"]:
		acc += float(weights.get(key, 0.0))
		if r <= acc:
			return key
	return "safe"


func _log_route(p: Dictionary, route: String) -> void:
	match route:
		"danger":
			hud.log_line("%s 选了危险捷径。" % p["char_name"])
		"resource":
			hud.log_line("%s 绕去资源岔路。" % p["char_name"])
		_:
			hud.log_line("%s 走安全长路。" % p["char_name"])


func _walk(p: Dictionary, steps: int, route: String, junction: int) -> void:
	if steps <= 0:
		return
	if not bool(p["on_board"]):
		p["on_board"] = true
		p["ring"] = int(START_INDEX[int(p["team"])])
		p["progress"] = 0
		await _leap_to(p, _ring_pos(int(p["ring"])), 170.0)
	var remaining := steps
	var junction_done := false
	while remaining > 0 and int(p["progress"]) < GOAL_PROGRESS and bool(p.get("alive", true)):
		p["ring"] = posmod(int(p["ring"]) + 1, RING_N)
		p["progress"] = int(p["progress"]) + 1
		remaining -= 1
		var now_idx := int(p["ring"])
		if route == "danger" and not junction_done and now_idx == junction:
			junction_done = true
			if is_instance_valid(arena):
				arena.pulse(_ring_pos(now_idx), Color("ff6a5a"))
			await _leap_to(p, _branch_danger_pos(now_idx), 180.0)
			var extra := int(_cfg(["routes", "danger", "extra_tiles"], 2))
			while extra > 0 and int(p["progress"]) < GOAL_PROGRESS:
				p["ring"] = posmod(int(p["ring"]) + 1, RING_N)
				p["progress"] = int(p["progress"]) + 1
				extra -= 1
			if int(p["progress"]) < GOAL_PROGRESS:
				await _leap_to(p, _ring_pos(int(p["ring"])), 150.0)
			hud.toast("危险捷径", "+%d 格，代价即将结算" % extra, Color("ff9a7a"))
			continue
		if route == "resource" and not junction_done and now_idx == junction:
			junction_done = true
			if is_instance_valid(arena):
				arena.pulse(_ring_pos(now_idx), Color("ffd166"))
			await _leap_to(p, _branch_resource_pos(now_idx), 190.0)
			var rcoins := int(_cfg(["routes", "resource", "coins"], 2))
			p["coins"] = int(p["coins"]) + rcoins
			_give_shield(p)
			if is_instance_valid(arena):
				arena.item_pickup(_branch_resource_pos(now_idx), Color("ffd166"))
			var rslow := absi(int(_cfg(["routes", "resource", "extra_tiles"], -1)))
			hud.toast("资源岔路", "+%d 金币 · 获得护盾 · 本次少走 %d 格" % [rcoins, rslow], Color("ffd166"))
			hud.log_line("%s 获得 %d 金币与护盾。" % [p["char_name"], rcoins])
			p["ring"] = posmod(int(p["ring"]) - 1, RING_N)
			p["progress"] = maxi(0, int(p["progress"]) - 1)
			await _leap_to(p, _ring_pos(int(p["ring"])), 150.0)
			continue
		await _hop_to(p, _ring_pos(int(p["ring"])), remaining == 0)
	if int(p["progress"]) >= GOAL_PROGRESS and bool(p.get("alive", true)):
		await _enter_center(p)
	hud.update_players(players, current)


func _landing(p: Dictionary) -> void:
	if int(p["progress"]) >= GOAL_PROGRESS:
		await _enter_center(p)
		return
	if bool(p.get("safe_turn", false)):
		hud.update_players(players, current)
		return
	if is_instance_valid(arena):
		arena.pulse(_ring_pos(int(p["ring"])), D.TEAM_COLORS[int(p["team"])])
	var opponent = _opponent_on_tile(p)
	if opponent != null:
		await _duel(p, opponent, false)
		if game_over:
			return
	else:
		var t := _tile_type(int(p["ring"]))
		match t:
			"shop":
				await _shop(p, int(_cfg(["turn", "shop_price_discount"], 1)), "商店格")
			"event":
				await _random_event(p)
			"combat":
				if _attack_targets(p).is_empty():
					var tile_coins := int(_cfg(["rewards", "combat_tile_coins"], 1))
					p["coins"] = int(p["coins"]) + tile_coins
					sfx.play("item", -4.0)
					hud.toast("战斗格", "攻击范围内没有目标，获得 %d 金币" % tile_coins, Color("ff8a7a"))
					hud.log_line("%s 在战斗格获得 %d 金币。" % [p["char_name"], tile_coins])
				else:
					hud.log_line("%s 落在战斗格，攻击范围内有目标，进入攻击窗口。" % p["char_name"])
	hud.update_players(players, current)


func _opponent_on_tile(p: Dictionary):
	for q in players:
		if q == p:
			continue
		if not bool(q.get("alive", true)) or not bool(q.get("on_board", false)) or bool(q.get("in_center", false)):
			continue
		if int(q["ring"]) == int(p["ring"]) and int(q["progress"]) < GOAL_PROGRESS:
			return q
	return null


func _advance_turn() -> void:
	if game_over:
		return
	turns += 1
	turn_in_round += 1
	if turn_in_round >= players.size():
		turn_in_round = 0
		_end_round()
		if game_over:
			return
		round_index += 1
		round_starter = (round_starter + 1) % players.size()
		current = round_starter
	else:
		current = (current + 1) % players.size()
	_begin_turn()


func _end_round() -> void:
	if game_over:
		return
	if center_started and round_index > center_armed_round:
		center_countdown = maxi(0, center_countdown - 1)
		_refresh_center_label()
		hud.log_line("中央战场倒计时：剩余 %d 轮。" % center_countdown)
		_trace("countdown round=%d left=%d" % [round_index, center_countdown])
		if center_countdown <= 0:
			_resolve_center_timeout()
			return
	if not center_started and round_index >= int(_cfg(["center", "fallback_max_rounds"], 60)):
		_resolve_progress_timeout()


func _refresh_center_label() -> void:
	if not center_started:
		hud.set_center("")
		return
	var alive := 0
	for q in players:
		if bool(q.get("alive", true)) and bool(q.get("in_center", false)):
			alive += 1
	hud.set_center("中央战场 · 剩余 %d 轮 · 在场 %d" % [center_countdown, alive])


# ---------------------------------------------------------------- 随机事件 / 商店

func _weighted_pick(table: Array) -> Dictionary:
	var total := 0
	for item in table:
		total += int(item.get("weight", 0))
	if total <= 0:
		return {}
	var r := randi_range(1, total)
	var acc := 0
	for item in table:
		acc += int(item.get("weight", 0))
		if r <= acc:
			return item
	return {}


func _random_event(p: Dictionary) -> void:
	var table: Array = _cfg(["events", "table"], [])
	var ev := _weighted_pick(table)
	var id := String(ev.get("id", "nothing"))
	match id:
		"coins_small", "coins_big":
			var c := int(ev.get("coins", 1))
			p["coins"] = int(p["coins"]) + c
			hud.toast("事件·拾获", "+%d 金币" % c, Color("ffd166"))
			hud.log_line("%s 拾获 %d 金币。" % [p["char_name"], c])
		"heal":
			var h := int(ev.get("heal", 3))
			_heal(p, h)
			hud.toast("事件·泉水", "回复 %d HP" % h, Color("8ff0c0"))
		"hurt":
			var d := int(ev.get("damage", 2))
			_take_damage(p, d)
			hud.toast("事件·伏击", "受到 %d 伤害" % d, Color("ff8a7a"))
			hud.log_line("%s 遭到伏击，受到 %d 伤害。" % [p["char_name"], d])
		"item_common":
			var pool: Array = _cfg(["items", "shop_pool"], [])
			if not pool.is_empty():
				var iid := String(pool[randi() % pool.size()])
				if _add_item(p, iid):
					hud.toast("事件·补给", "获得 %s" % _item_name(iid), Color("9fe0ff"))
		"buff_move":
			_add_status(p, "haste")
			hud.toast("事件·疾行", "下次移动 +2 格", Color("9fe0ff"))
		"buff_atk":
			_add_status(p, "focus")
			hud.toast("事件·专注", "下次决斗攻击 +2", Color("c9a0ff"))
		"debuff_slow":
			_add_status(p, "slow")
			hud.toast("事件·泥沼", "下次移动 -1 格", Color("c9a0ff"))
		"debuff_weak":
			_add_status(p, "weak")
			hud.toast("事件·虚弱", "下次决斗防御 -1", Color("c9a0ff"))
		_:
			hud.toast("事件", "无事发生", Color(1, 1, 1, 0.6))
	if not bool(p.get("alive", true)):
		_check_last_alive()
	hud.update_players(players, current)


func _danger_event(p: Dictionary) -> void:
	var table: Array = _cfg(["routes", "danger", "risk_table"], [])
	var ev := _weighted_pick(table)
	match String(ev.get("id", "safe")):
		"lose_coin":
			var loss := int(ev.get("coins", 1))
			p["coins"] = maxi(0, int(p["coins"]) - loss)
			sfx.play("ui_error", -6.0)
			hud.toast("捷径埋伏", "损失 %d 金币" % loss, Color("ff9a7a"))
			hud.log_line("%s 在捷径损失 %d 金币。" % [p["char_name"], loss])
		"duel":
			var others: Array = []
			for q in players:
				if q != p and bool(q.get("alive", true)) and bool(q.get("on_board", false)) and not bool(q.get("in_center", false)):
					others.append(q)
			if not others.is_empty():
				var target: Dictionary = others[randi() % others.size()]
				hud.toast("捷径遭遇", "%s 与 %s 爆发决斗！" % [p["char_name"], target["char_name"]], Color("ff9a7a"))
				hud.log_line("%s 在捷径遭遇 %s。" % [p["char_name"], target["char_name"]])
				await _duel(p, target, false)
			else:
				hud.toast("捷径平安", "没有遇到对手", Color("8ff0c0"))
		_:
			hud.toast("有惊无险", "安全通过危险捷径", Color("8ff0c0"))


func _shop(p: Dictionary, price: int, title: String) -> void:
	var pool: Array = (_cfg(["items", "shop_pool"], []) as Array).duplicate()
	pool.shuffle()
	var offers: Array = []
	for i in mini(3, pool.size()):
		offers.append(String(pool[i]))
	if offers.is_empty():
		return
	var bag_full := (p["bag"] as Dictionary).size() >= int(p.get("bag_capacity", 4))
	if bool(p["is_ai"]):
		await _wait(0.35)
		if int(p["coins"]) >= price and not bag_full:
			var iid := _ai_pick_shop_item(offers)
			_buy_item(p, iid, price)
		return
	var opts: Array = []
	for iid in offers:
		var def: Dictionary = (_cfg(["items", "defs"], {}) as Dictionary).get(iid, {})
		opts.append({
			"id": "buy:" + iid,
			"text": "%s · %d 金币 — %s" % [def.get("name", iid), price, def.get("desc", "")],
			"color": Color("ffd166"),
			"disabled": int(p["coins"]) < price or bag_full,
		})
	opts.append({"id": "pass", "text": "跳过商店", "color": Color(1, 1, 1, 0.5)})
	var body := "%s · 金币 %d · 背包 %d/%d%s" % [
		title, int(p["coins"]), (p["bag"] as Dictionary).size(), int(p.get("bag_capacity", 4)),
		"（背包已满）" if bag_full else "",
	]
	var pick := await _ask("商 店", body, opts)
	if pick.begins_with("buy:"):
		_buy_item(p, pick.substr(4), price)


func _ai_pick_shop_item(offers: Array) -> String:
	var weights: Dictionary = _cfg(["ai", "shop_weights"], {})
	var best := String(offers[0])
	var best_w := -1.0
	var jitter := float(_cfg(["ai", "shop_random_jitter"], 0.6))
	for iid in offers:
		var w := float(weights.get(iid, 1)) + randf() * jitter
		if w > best_w:
			best_w = w
			best = String(iid)
	return best


func _buy_item(p: Dictionary, id: String, price: int) -> bool:
	if int(p["coins"]) < price:
		hud.toast("无法购买", "金币不足", Color("ff9a7a"))
		return false
	if not _add_item(p, id):
		return false
	p["coins"] = int(p["coins"]) - price
	sfx.play("item", -4.0)
	hud.toast("购得 " + _item_name(id), _item_desc(id), Color("ffd166"))
	hud.log_line("%s 花 %d 金币购买 %s。" % [p["char_name"], price, _item_name(id)])
	hud.update_players(players, current)
	return true


# ---------------------------------------------------------------- 背包 / 状态 / HP

func _item_name(id: String) -> String:
	return String((_cfg(["items", "defs"], {}) as Dictionary).get(id, {}).get("name", id))


func _item_desc(id: String) -> String:
	return String((_cfg(["items", "defs"], {}) as Dictionary).get(id, {}).get("desc", ""))


func _item_type(id: String) -> String:
	return String((_cfg(["items", "defs"], {}) as Dictionary).get(id, {}).get("type", ""))


func _add_item(p: Dictionary, id: String, count := 1) -> bool:
	var bag: Dictionary = p["bag"]
	if bag.has(id):
		bag[id] = int(bag[id]) + count
		return true
	if bag.size() >= int(p.get("bag_capacity", 4)):
		hud.toast("背包已满", "无法获得 %s" % _item_name(id), Color("ff9a7a"))
		return false
	bag[id] = count
	return true


func _has_item(p: Dictionary, id: String) -> bool:
	return (p["bag"] as Dictionary).has(id) and int((p["bag"] as Dictionary)[id]) > 0


func _remove_item(p: Dictionary, id: String, count := 1) -> bool:
	var bag: Dictionary = p["bag"]
	if not bag.has(id):
		return false
	bag[id] = int(bag[id]) - count
	if int(bag[id]) <= 0:
		bag.erase(id)
	return true


func _status_def(id: String) -> Dictionary:
	return _cfg(["buffs", id], {})


func _add_status(p: Dictionary, id: String) -> void:
	var turns := int(_status_def(id).get("turns", 1))
	for st in p["statuses"]:
		if String(st.get("id", "")) == id:
			st["turns"] = maxi(int(st.get("turns", 0)), turns)
			return
	p["statuses"].append({"id": id, "turns": turns})


func _has_status(p: Dictionary, id: String) -> bool:
	for st in p["statuses"]:
		if String(st.get("id", "")) == id:
			return true
	return false


func _remove_status(p: Dictionary, id: String) -> void:
	var keep: Array = []
	for st in p["statuses"]:
		if String(st.get("id", "")) != id:
			keep.append(st)
	p["statuses"] = keep


func _status_value(p: Dictionary, field: String) -> int:
	var total := 0
	for st in p["statuses"]:
		var d := _status_def(String(st.get("id", "")))
		total += int(d.get(field, 0))
	return total


func _heal(p: Dictionary, amount: int) -> void:
	if not bool(p.get("alive", true)):
		return
	var before := int(p["hp"])
	p["hp"] = mini(int(p["max_hp"]), before + amount)
	hud.log_line("%s 回复 %d HP。" % [p["char_name"], int(p["hp"]) - before])


func _take_damage(p: Dictionary, amount: int) -> Dictionary:
	var dmg := maxi(0, amount)
	var shield_used := false
	var guard_used := false
	if _has_status(p, "guard"):
		dmg = maxi(0, dmg - int(_cfg(["combat", "guard_damage_reduction"], 2)))
		_remove_status(p, "guard")
		guard_used = true
	if bool(p.get("shield", false)):
		dmg = maxi(0, dmg - int(_cfg(["combat", "shield_damage_reduction"], 2)))
		p["shield"] = false
		if is_instance_valid(arena):
			arena.remove_shield(p["node"])
		shield_used = true
	p["hp"] = maxi(0, int(p["hp"]) - dmg)
	if is_instance_valid(arena):
		arena.hit_flash(p["node"], 60.0)
	if int(p["hp"]) <= 0:
		_eliminate(p)
	return {"damage": dmg, "shield": shield_used, "guard": guard_used}


func _eliminate(p: Dictionary) -> void:
	if not bool(p.get("alive", true)):
		return
	p["alive"] = false
	p["hp"] = 0
	p["in_center"] = false
	p["on_board"] = false
	p["shield"] = false
	(p["bag"] as Dictionary).clear()
	(p["statuses"] as Array).clear()
	if not elimination_order.has(int(p["team"])):
		elimination_order.append(int(p["team"]))
	if is_instance_valid(arena) and is_instance_valid(p.get("node", null)):
		arena.piece_blast(p["node"])
		p["node"].queue_free()
	sfx.play("ui_error", -4.0)
	hud.toast("淘汰", "%s队 · %s 被淘汰" % [D.TEAM_NODES[int(p["team"])], p["char_name"]], Color("ff8a7a"))
	hud.log_line("%s 被淘汰。" % p["char_name"])
	_trace("eliminate team=%d round=%d hp=%d" % [int(p["team"]), round_index, int(p["hp"])])
	hud.update_players(players, current)
	_check_last_alive()
	_check_center_victory()


func _check_last_alive() -> void:
	if game_over:
		return
	var alive: Array = []
	for q in players:
		if bool(q.get("alive", true)):
			alive.append(q)
	if alive.size() == 1:
		var last: Dictionary = alive[0]
		var center_alive := 0
		for q in players:
			if bool(q.get("alive", true)) and bool(q.get("in_center", false)):
				center_alive += 1
		# 提前判胜只允许“唯一存活者已进入中央，且中央没有其他存活进入者”；
		# 存活者还在环道时必须继续跑到进场，不能直接判胜。
		if bool(last.get("in_center", false)) and center_alive == 1:
			_declare_winner(last, "最后存活", "其他队伍全部淘汰，且唯一存活者已进入中央战场")
	elif alive.is_empty():
		var last: Dictionary = players[int(elimination_order[-1])] if not elimination_order.is_empty() else players[0]
		_declare_winner(last, "最后淘汰者", "全灭兜底")


func _give_shield(p: Dictionary) -> void:
	if bool(p.get("shield", false)):
		return
	p["shield"] = true
	if is_instance_valid(arena):
		arena.add_shield(p["node"])


# ---------------------------------------------------------------- 攻击窗口 / 道具

func _ring_distance(a: int, b: int) -> int:
	var d := absi(a - b)
	return mini(d, RING_N - d)


func _attack_targets(p: Dictionary) -> Array:
	var out: Array = []
	if bool(p.get("in_center", false)):
		return out
	for q in players:
		if q == p:
			continue
		if not bool(q.get("alive", true)) or not bool(q.get("on_board", false)) or bool(q.get("in_center", false)):
			continue
		var d := _ring_distance(int(p["ring"]), int(q["ring"]))
		# 同格对手已在落地阶段结算同格决斗，攻击窗口只处理 1~N 格
		if d >= 1 and d <= int(_cfg(["combat", "ring_attack_range"], 3)):
			out.append(q)
	return out


func _attack_window(p: Dictionary) -> void:
	var targets := _attack_targets(p)
	if targets.is_empty():
		return
	if bool(p["is_ai"]):
		var w: Dictionary = _cfg(["ai", "attack_weights"], {})
		var r := randf()
		if r <= float(w.get("attack", 0.55)):
			var target: Dictionary = targets[randi() % targets.size()]
			await _duel(p, target, false)
		elif r <= float(w.get("attack", 0.55)) + float(w.get("item", 0.25)):
			var item := _pick_offensive_item(p)
			if item != "":
				await _use_item(p, item, targets[randi() % targets.size()])
		return
	var opts: Array = []
	for t in targets:
		opts.append({
			"id": "attack:%d" % int(t["team"]),
			"text": "攻击 %s · %s（HP %d）" % [D.TEAM_NODES[int(t["team"])], t["char_name"], int(t["hp"])],
			"color": Color("ff8a7a"),
		})
	for iid in _offensive_items(p):
		opts.append({
			"id": "item:" + iid,
			"text": "使用 %s — %s" % [_item_name(iid), _item_desc(iid)],
			"color": Color("c9a0ff"),
		})
	opts.append({"id": "pass", "text": "跳过攻击窗口", "color": Color(1, 1, 1, 0.5)})
	var body := "攻击范围 %d 格内：%s\n选择一个行动（每回合最多 1 次）" % [
		int(_cfg(["combat", "ring_attack_range"], 3)),
		"，".join(targets.map(func(t): return "%s队·%s" % [D.TEAM_NODES[int(t["team"])], t["char_name"]])),
	]
	var pick := await _ask("攻 击 窗 口", body, opts)
	if pick == "pass":
		return
	if pick.begins_with("attack:"):
		var team := int(pick.substr(7))
		var target = _find_player(team)
		if target != null:
			await _duel(p, target as Dictionary, false)
	elif pick.begins_with("item:"):
		var iid := pick.substr(5)
		var target_pick := await _ask_targets("选择目标", targets)
		if not target_pick.is_empty():
			await _use_item(p, iid, target_pick)


func _offensive_items(p: Dictionary) -> Array:
	var out: Array = []
	for iid in (p["bag"] as Dictionary).keys():
		var t := _item_type(String(iid))
		if t == "attack" or t == "control":
			out.append(String(iid))
	return out


func _pick_offensive_item(p: Dictionary) -> String:
	var list := _offensive_items(p)
	return String(list[randi() % list.size()]) if not list.is_empty() else ""


func _ask_targets(title: String, targets: Array) -> Dictionary:
	if targets.is_empty():
		return {}
	var opts: Array = []
	for t in targets:
		opts.append({
			"id": "target:%d" % int(t["team"]),
			"text": "%s队 · %s（HP %d）" % [D.TEAM_NODES[int(t["team"])], t["char_name"], int(t["hp"])],
			"color": D.TEAM_COLORS[int(t["team"])].lightened(0.25),
		})
	opts.append({"id": "back", "text": "取消", "color": Color(1, 1, 1, 0.5)})
	var pick := await _ask(title, "选择一个目标", opts)
	if not pick.begins_with("target:"):
		return {}
	var found = _find_player(int(pick.substr(7)))
	return found if found != null else {}


func _find_player(team: int):
	for q in players:
		if int(q["team"]) == team:
			return q
	return null


func _use_item(p: Dictionary, id: String, target: Dictionary = {}) -> void:
	if not _has_item(p, id):
		return
	var def: Dictionary = (_cfg(["items", "defs"], {}) as Dictionary).get(id, {})
	var value := int(def.get("value", 0))
	sfx.play("item", -4.0)
	var used := false
	match id:
		"heal_potion":
			_heal(p, value)
			hud.toast("使用 疗伤药", "回复 %d HP" % value, Color("8ff0c0"))
			used = true
		"dart":
			if not target.is_empty() and bool(target.get("alive", true)):
				_remove_item(p, id)
				_take_damage(target, value)
				if is_instance_valid(arena):
					arena.orb_fly(Vector3(p["node"].position.x, TILE_TOP + 60, p["node"].position.z),
						Vector3(target["node"].position.x, TILE_TOP + 60, target["node"].position.z), Color("ff8a7a"))
				hud.toast("使用 飞镖", "%s 受到 %d 伤害" % [target["char_name"], value], Color("ff8a7a"))
				hud.log_line("%s 用飞镖击中 %s。" % [p["char_name"], target["char_name"]])
				used = true
		"smoke":
			if not target.is_empty() and bool(target.get("alive", true)):
				_remove_item(p, id)
				if bool(target.get("in_center", false)):
					target["skip_turn"] = int(target.get("skip_turn", 0)) + 1
					hud.toast("使用 迷烟", "%s 将跳过 1 回合" % target["char_name"], Color("c9a0ff"))
				else:
					await _retreat(target, value)
					hud.toast("使用 迷烟", "%s 退后 %d 格" % [target["char_name"], value], Color("c9a0ff"))
				used = true
		"charm":
			_remove_item(p, id)
			p["duel_bonus"] = int(p.get("duel_bonus", 0)) + value
			hud.toast("使用 锦囊", "下次决斗攻击 +%d" % value, Color("c9a0ff"))
			used = true
		"feather":
			_remove_item(p, id)
			p["move_bonus"] = int(p.get("move_bonus", 0)) + value
			hud.toast("使用 疾行符", "下次移动 +%d 格" % value, Color("9fe0ff"))
			used = true
		"amulet":
			_remove_item(p, id)
			_give_shield(p)
			hud.toast("使用 护身符", "获得护盾", Color("8ff0c0"))
			used = true
	if used:
		hud.update_players(players, current)
		if not bool(p.get("alive", true)):
			_check_last_alive()


# ---------------------------------------------------------------- 决斗

func _duel(atk: Dictionary, def: Dictionary, in_center: bool) -> void:
	if game_over or not bool(atk.get("alive", true)) or not bool(def.get("alive", true)):
		return
	busy = true
	sfx.play("duel", -2.0)
	arena.set_active_team(int(atk["team"]))
	var human_side := -1
	if not bool(atk["is_ai"]):
		human_side = 0
	elif not bool(def["is_ai"]):
		human_side = 1
	var atk_pick := -1
	var def_pick := -1
	var ai_pick := randi() % 3
	if human_side < 0:
		atk_pick = ai_pick
		def_pick = randi() % 3
		hud.toast("AI 决斗", "%s 对上 %s" % [atk["char_name"], def["char_name"]], Color("ffb08a"))
		hud.log_line("AI 决斗：%s vs %s" % [atk["char_name"], def["char_name"]])
		await _wait(0.55)
	else:
		hud.set_step_hint("三秒决斗：攻击 > 诈唬 > 防御 > 攻击，点击你的选择")
		hud.show_duel(atk["char_name"] + "（你）" if human_side == 0 else atk["char_name"],
			D.TEAM_COLORS[int(atk["team"])],
			def["char_name"] + "（你）" if human_side == 1 else def["char_name"],
			D.TEAM_COLORS[int(def["team"])], human_side)
		arena.play_voice(int(atk["style"]), "hit", -4.0)
		if auto_human:
			call_deferred("_auto_duel")
		var choice: int = await hud.duel_done
		if human_side == 0:
			atk_pick = choice
			def_pick = ai_pick
		else:
			def_pick = choice
			atk_pick = ai_pick
	var tri := int(_cfg(["combat", "triangle_bonus"], 3))
	var atk_roll := randi_range(1, 6)
	var def_roll := randi_range(1, 6)
	var atk_bonus := _tri_bonus(atk_pick, def_pick, tri)
	atk_bonus += int(atk.get("atk", 2))
	atk_bonus += _status_value(atk, "atk")
	atk_bonus += int(atk.get("duel_bonus", 0))
	var def_bonus := _tri_bonus(def_pick, atk_pick, tri)
	def_bonus += int(def.get("def", 1))
	def_bonus += _status_value(def, "def")
	if bool(def.get("center_guard", false)):
		def_bonus += int(_cfg(["center", "defend_bonus"], 2))
	atk["duel_bonus"] = 0
	def["duel_bonus"] = 0
	_remove_status(atk, "focus")
	_remove_status(def, "weak")
	if bool(def.get("center_guard", false)):
		def["center_guard"] = false
		_remove_status(def, "center_guard")
	var atk_score := atk_roll + atk_bonus
	var def_score := def_roll + def_bonus
	var def_wins_tie := bool(_cfg(["combat", "defender_wins_tie"], true))
	var atk_win: bool = (atk_score > def_score) if def_wins_tie else (atk_score >= def_score)
	var win_p: Dictionary = atk if atk_win else def
	var lose_p: Dictionary = def if atk_win else atk
	var text := "%s：%s %d + %d = %d\n%s：%s %d + %d = %d" % [
		atk["char_name"], _pick_name(atk_pick), atk_roll, atk_bonus, atk_score,
		def["char_name"], _pick_name(def_pick), def_roll, def_bonus, def_score,
	]
	if is_instance_valid(arena) and is_instance_valid(atk.get("node", null)) and is_instance_valid(lose_p.get("node", null)):
		arena.piece_lunge(atk["node"])
		await _wait(0.3)
		arena.piece_hit(lose_p["node"])
		arena.play_voice(int(win_p["style"]), "win", -4.0)
		arena.play_voice(int(lose_p["style"]), "hit", -6.0)
	if human_side >= 0:
		hud.show_duel_result(text + "\n%s 胜出" % win_p["char_name"], Color("ffe6b8"))
	await _wait(1.3)
	hud.hide_duel()
	var diff := absi(atk_score - def_score)
	var dmg := clampi(diff, int(_cfg(["combat", "damage_min"], 1)), int(_cfg(["combat", "damage_max"], 8)))
	var res := _take_damage(lose_p, dmg)
	var win_coins := int(_cfg(["rewards", "duel_win_coins"], 1))
	win_p["coins"] = int(win_p["coins"]) + win_coins
	var dmg_txt := "%d 伤害" % int(res.get("damage", 0))
	_trace("duel round=%d atk=%d def=%d center=%s atk_score=%d def_score=%d loser=%d damage=%d loser_hp=%d" % [
		round_index, int(atk["team"]), int(def["team"]), "1" if in_center else "0",
		atk_score, def_score, int(lose_p["team"]), int(res.get("damage", 0)), int(lose_p["hp"])])
	hud.log_line("决斗：%s 胜 %s（%d:%d），造成 %s，胜者 +%d 金币。" % [
		win_p["char_name"], lose_p["char_name"], atk_score, def_score, dmg_txt, win_coins])
	if not bool(lose_p.get("alive", true)):
		hud.toast("决斗结果", "%s 被淘汰" % lose_p["char_name"], Color("ff8a7a"))
	elif in_center:
		hud.toast("中央决斗", "%s 受到 %s" % [lose_p["char_name"], dmg_txt], Color("ff9a7a"))
	elif bool(res.get("shield", false)):
		hud.toast("护盾抵挡", "%s 的护盾抵消了退后" % lose_p["char_name"], Color("8ff0c0"))
		sfx.play("shield", -4.0)
	else:
		hud.toast("决斗结果", "%s 受到 %s并退回 %d 格" % [
			lose_p["char_name"], dmg_txt, int(_cfg(["combat", "ring_retreat"], 3))], Color("ff9a7a"))
		await _retreat(lose_p, int(_cfg(["combat", "ring_retreat"], 3)))
	hud.update_players(players, current)
	_check_center_victory()
	if not game_over and not bool(atk.get("alive", true)):
		_check_last_alive()


func _tri_bonus(choice: int, opponent: int, bonus: int) -> int:
	if choice == 0 and opponent == 2:
		return bonus
	if choice == 2 and opponent == 1:
		return bonus
	if choice == 1 and opponent == 0:
		return bonus
	return 0


func _triangle(choice: int, opponent: int) -> int:
	return _tri_bonus(choice, opponent, int(_cfg(["combat", "triangle_bonus"], 3)))


func _pick_name(i: int) -> String:
	return ["攻击", "防御", "诈唬"][clampi(i, 0, 2)]


func _retreat(p: Dictionary, n: int) -> void:
	if bool(p.get("in_center", false)):
		return
	var back := mini(n, int(p["progress"]))
	if back <= 0:
		return
	for i in back:
		p["progress"] = maxi(0, int(p["progress"]) - 1)
		p["ring"] = posmod(int(START_INDEX[int(p["team"])]) + int(p["progress"]), RING_N)
		await _hop_to(p, _ring_pos(int(p["ring"])), i == back - 1, true)
	hud.update_players(players, current)


# ---------------------------------------------------------------- 行动阶段

func _action_phase(p: Dictionary, ap: int, move_points: int) -> void:
	if game_over or not bool(p.get("alive", true)):
		return
	var skill_cost := int(_cfg(["turn", "skill_ap_cost"], 3))
	var shop_cost := int(_cfg(["turn", "shop_cost"], 2))
	var skip_coins := int(_cfg(["turn", "skip_coins"], 1))
	var skill_ok := ap >= skill_cost and not bool(p["skill_used"])
	if bool(p["is_ai"]):
		await _wait(0.45)
		var ai_skill_chance := float(_cfg(["ai", "skill_chance"], 0.7))
		var ai_shop_chance := float(_cfg(["ai", "shop_chance"], 0.6))
		if skill_ok and randf() < ai_skill_chance:
			await _do_skill(p)
		elif int(p["coins"]) >= shop_cost and (p["bag"] as Dictionary).size() < int(p.get("bag_capacity", 4)) and randf() < ai_shop_chance:
			await _shop(p, shop_cost, "行动阶段购买")
		elif _has_item(p, "heal_potion") and int(p["hp"]) < int(p["max_hp"]):
			await _use_item(p, "heal_potion")
		else:
			p["coins"] = int(p["coins"]) + skip_coins
			hud.log_line("%s 跳过行动，+%d 金币。" % [p["char_name"], skip_coins])
		hud.update_players(players, current)
		return
	hud.set_step_hint("第三步：用行动点放技能 / 买道具 / 用自用道具 / 跳过")
	var opts: Array = []
	opts.append({
		"id": "skill", "text": "技能 · %s（%d AP）" % [p["skill"], skill_cost],
		"color": Color("8ff0c0"), "disabled": not skill_ok,
	})
	opts.append({
		"id": "shop", "text": "买道具（%d 金币）" % shop_cost,
		"color": Color("ffd166"),
		"disabled": int(p["coins"]) < shop_cost or (p["bag"] as Dictionary).size() >= int(p.get("bag_capacity", 4)),
	})
	for iid in _self_items(p):
		opts.append({
			"id": "item:" + iid,
			"text": "使用 %s — %s" % [_item_name(iid), _item_desc(iid)],
			"color": Color("9fe0ff"),
		})
	opts.append({"id": "skip", "text": "跳过（+%d 金币）" % skip_coins, "color": Color(1, 1, 1, 0.5)})
	var body := "本次走格 %d · 行动点 %d · 金币 %d · 背包 %d/%d\nHP %d/%d" % [
		move_points, ap, int(p["coins"]), (p["bag"] as Dictionary).size(), int(p.get("bag_capacity", 4)),
		int(p["hp"]), int(p["max_hp"]),
	]
	var pick := await _ask("行 动 阶 段", body, opts)
	if pick == "skill" and skill_ok:
		await _do_skill(p)
	elif pick == "shop":
		await _shop(p, shop_cost, "行动阶段购买")
	elif pick.begins_with("item:"):
		await _use_item(p, pick.substr(5))
	else:
		p["coins"] = int(p["coins"]) + skip_coins
		hud.log_line("你跳过行动，+%d 金币。" % skip_coins)
	hud.update_players(players, current)


func _self_items(p: Dictionary) -> Array:
	var out: Array = []
	for iid in (p["bag"] as Dictionary).keys():
		var t := _item_type(String(iid))
		if t == "self" or t == "buff" or t == "defense":
			out.append(String(iid))
	return out


func _do_skill(p: Dictionary) -> void:
	if bool(p["skill_used"]):
		return
	p["skill_used"] = true
	hud.log_line("%s 发动技能「%s」。" % [p["char_name"], p["skill"]])
	if is_instance_valid(arena):
		arena.piece_lunge(p["node"])
		arena.play_voice(int(p["style"]), "skill", -3.0)
		arena.skill_burst(Vector3(p["node"].position.x, TILE_TOP, p["node"].position.z), int(p["style"]))
	var effect := String(p["effect"])
	var value := int(p["value"])
	match effect:
		"move":
			hud.toast("技能", "%s：前进 %d 格" % [p["skill"], value], Color("8ff0c0"))
			await _skill_move(p, value, false)
		"shield":
			_give_shield(p)
			hud.toast("技能", "获得护盾，免疫一次退后并减伤", Color("8ff0c0"))
		"coins":
			p["coins"] = int(p["coins"]) + value
			hud.toast("技能", "获得 %d 金币" % value, Color("ffd166"))
		"duel":
			p["duel_bonus"] = int(p["duel_bonus"]) + value
			hud.toast("技能", "下次决斗攻击 +%d" % value, Color("c9a0ff"))
		"shield_duel":
			_give_shield(p)
			p["duel_bonus"] = int(p["duel_bonus"]) + value
			hud.toast("技能", "获得护盾，下次决斗 +%d" % value, Color("8ff0c0"))
		"coins_shield":
			p["coins"] = int(p["coins"]) + value
			_give_shield(p)
			hud.toast("技能", "获得 %d 金币与护盾" % value, Color("ffd166"))
		"shield_coins":
			_give_shield(p)
			p["coins"] = int(p["coins"]) + value
			hud.toast("技能", "获得护盾与 %d 金币" % value, Color("8ff0c0"))
		"move_safe":
			hud.toast("技能", "前进 %d 格，本回合不触发决斗" % value, Color("8ff0c0"))
			await _skill_move(p, value, true)
		"duel_shield":
			p["duel_bonus"] = int(p["duel_bonus"]) + value
			_give_shield(p)
			hud.toast("技能", "获得护盾，下次决斗 +%d" % value, Color("c9a0ff"))
	sfx.play("skill", -3.0)
	hud.update_players(players, current)


func _skill_move(p: Dictionary, steps: int, safe: bool) -> void:
	await _walk(p, steps, "safe", -1)
	if bool(p.get("in_center", false)):
		return
	if safe:
		p["safe_turn"] = true
	await _landing(p)
	p["safe_turn"] = false
	hud.update_players(players, current)


# ---------------------------------------------------------------- 中央战场

func _enter_center(p: Dictionary) -> void:
	if game_over or bool(p.get("in_center", false)):
		return
	p["in_center"] = true
	p["finished"] = true
	p["progress"] = GOAL_PROGRESS
	p["ring"] = int(START_INDEX[int(p["team"])])
	center_entries.append(int(p["team"]))
	p["entry_order"] = center_entries.size()
	if is_instance_valid(arena):
		arena.set_active_team(int(p["team"]))
		arena.pulse(_ring_pos(int(p["ring"])), D.TEAM_COLORS[int(p["team"])])
		await _leap_to(p, _center_pos(int(p["team"])), 260.0)
		arena.piece_victory(p["node"])
		arena.finish_beam(_center_pos(int(p["team"])), D.TEAM_COLORS[int(p["team"])])
		arena.play_voice(int(p["style"]), "win", -2.0)
	sfx.play("win", 0.0)
	if not center_started:
		center_started = true
		center_countdown = int(_cfg(["center", "countdown_rounds"], 30))
		center_armed_round = round_index
		hud.toast("中央战场开启", "%d 轮倒计时开始！" % center_countdown, Color("c8b8ff"))
		hud.log_line("%s 首个进入中央战场，%d 轮倒计时开始。" % [p["char_name"], center_countdown])
		_trace("center_open team=%d round=%d countdown=%d" % [int(p["team"]), round_index, center_countdown])
	else:
		hud.toast("进入中央战场", "%s 加入决战！" % p["char_name"], Color("c8b8ff"))
		hud.log_line("%s 进入中央战场（第 %d 位）。" % [p["char_name"], center_entries.size()])
		_trace("center_join team=%d round=%d order=%d" % [int(p["team"]), round_index, center_entries.size()])
	_refresh_center_label()
	hud.update_players(players, current)
	_check_last_alive()


func _center_turn(p: Dictionary) -> void:
	phase = "center"
	busy = false
	var targets := _center_targets(p)
	hud.update_players(players, current)
	_refresh_center_label()
	if bool(p["is_ai"]):
		hud.set_step_hint("中央战场：AI 正在行动…")
		await _wait(0.6)
		await _ai_center_action(p, targets)
		if game_over:
			return
		_check_center_victory()
		_advance_turn()
		return
	hud.set_step_hint("中央战场：攻击 / 防御 / 调息 / 用道具")
	var opts: Array = []
	for t in targets:
		opts.append({
			"id": "attack:%d" % int(t["team"]),
			"text": "攻击 %s · %s（HP %d）" % [D.TEAM_NODES[int(t["team"])], t["char_name"], int(t["hp"])],
			"color": Color("ff8a7a"),
		})
	opts.append({"id": "defend", "text": "防御（+%d 防御，回复 %d HP）" % [
		int(_cfg(["center", "defend_bonus"], 2)), int(_cfg(["center", "defend_heal"], 1))], "color": Color("7fb8ff")})
	opts.append({"id": "rest", "text": "调息（回复 %d HP，+1 金币）" % int(_cfg(["center", "rest_heal"], 2)), "color": Color("8ff0c0")})
	for iid in (p["bag"] as Dictionary).keys():
		opts.append({
			"id": "item:" + String(iid),
			"text": "使用 %s — %s" % [_item_name(String(iid)), _item_desc(String(iid))],
			"color": Color("c9a0ff"),
		})
	var body := "剩余 %d 轮 · 在场 %d 人 · 你的 HP %d/%d" % [
		center_countdown, _center_alive_count(), int(p["hp"]), int(p["max_hp"])]
	var pick := await _ask("中 央 战 场", body, opts)
	if pick.begins_with("attack:"):
		var target = _find_player(int(pick.substr(7)))
		if target != null:
			await _duel(p, target as Dictionary, true)
	elif pick == "defend":
		center_defend(p)
	elif pick == "rest":
		_heal(p, int(_cfg(["center", "rest_heal"], 2)))
		var rest_coins := int(_cfg(["center", "rest_coins"], 1))
		p["coins"] = int(p["coins"]) + rest_coins
		hud.toast("调息", "回复 HP 并获得 %d 金币" % rest_coins, Color("8ff0c0"))
	elif pick.begins_with("item:"):
		var iid := pick.substr(5)
		if _item_type(iid) == "attack" or _item_type(iid) == "control":
			var target_pick := await _ask_targets("选择目标", targets)
			if not target_pick.is_empty():
				await _use_item(p, iid, target_pick as Dictionary)
		else:
			await _use_item(p, iid)
	hud.update_players(players, current)
	if game_over:
		return
	_check_center_victory()
	if game_over:
		return
	_advance_turn()


func _center_targets(p: Dictionary) -> Array:
	var out: Array = []
	for q in players:
		if q == p:
			continue
		if bool(q.get("alive", true)) and bool(q.get("in_center", false)):
			out.append(q)
	return out


func _center_alive_count() -> int:
	var n := 0
	for q in players:
		if bool(q.get("alive", true)) and bool(q.get("in_center", false)):
			n += 1
	return n


func _ai_center_action(p: Dictionary, targets: Array) -> void:
	var heal_threshold := float(_cfg(["ai", "center_heal_threshold"], 0.45))
	var rest_threshold := float(_cfg(["ai", "center_rest_threshold"], 0.32))
	var rest_chance := float(_cfg(["ai", "center_rest_chance"], 0.55))
	if _has_item(p, "heal_potion") and int(p["hp"]) < int(p["max_hp"]) * heal_threshold:
		await _use_item(p, "heal_potion")
		return
	if targets.is_empty():
		if int(p["hp"]) < int(p["max_hp"]):
			center_defend(p)
		else:
			_center_rest(p)
		return
	if int(p["hp"]) < int(p["max_hp"]) * rest_threshold and randf() < rest_chance:
		_center_rest(p)
		return
	var target: Dictionary = targets[0]
	for t in targets:
		if int(t["hp"]) < int(target["hp"]):
			target = t
	await _duel(p, target, true)


func center_defend(p: Dictionary) -> void:
	p["center_guard"] = true
	_add_status(p, "center_guard")
	_heal(p, int(_cfg(["center", "defend_heal"], 1)))
	hud.toast("防御", "%s 进入防御姿态" % p["char_name"], Color("7fb8ff"))
	hud.log_line("%s 在中央战场防御。" % p["char_name"])


func _center_rest(p: Dictionary) -> void:
	_heal(p, int(_cfg(["center", "rest_heal"], 2)))
	var rest_coins := int(_cfg(["center", "rest_coins"], 1))
	p["coins"] = int(p["coins"]) + rest_coins
	hud.toast("调息", "%s 回复 HP 并获得 %d 金币" % [p["char_name"], rest_coins], Color("8ff0c0"))
	hud.log_line("%s 在中央战场调息。" % p["char_name"])


func _check_center_victory() -> void:
	if game_over or not center_started:
		return
	var alive: Array = []
	for q in players:
		if bool(q.get("alive", true)) and bool(q.get("in_center", false)):
			alive.append(q)
	if center_entries.size() >= 2 and alive.size() == 1:
		_declare_winner(alive[0], "中央决战胜利", "%s 击败其他进入者" % alive[0]["char_name"])
	# 中央进入者全灭时不立即结算：倒计时继续，环道仍可进场；
	# 到倒计时结束仍无中央存活者，再由 _resolve_center_timeout 做最后淘汰者兜底。


func _resolve_center_timeout() -> void:
	if game_over:
		return
	var alive: Array = []
	for q in players:
		if bool(q.get("alive", true)) and bool(q.get("in_center", false)):
			alive.append(q)
	if alive.size() == 1:
		_declare_winner(alive[0], "%s队 · %s 守擂成功" % [D.TEAM_NODES[int(alive[0]["team"])], alive[0]["char_name"]],
			"中央战场 %d 轮倒计时结束，唯一存活进入者" % int(_cfg(["center", "countdown_rounds"], 30)))
		return
	if alive.size() > 1:
		alive.sort_custom(func(a, b):
			if int(a["hp"]) != int(b["hp"]):
				return int(a["hp"]) > int(b["hp"])
			if int(a["coins"]) != int(b["coins"]):
				return int(a["coins"]) > int(b["coins"])
			return int(a["entry_order"]) < int(b["entry_order"]))
		_declare_winner(alive[0], "中央决战超时裁决", "%d 轮结束，%s HP 最高" % [
			int(_cfg(["center", "countdown_rounds"], 30)), alive[0]["char_name"]])
		return
	var last: Dictionary = players[int(elimination_order[-1])] if not elimination_order.is_empty() else players[0]
	_declare_winner(last, "中央战场全灭", "最后被淘汰者胜")


func _resolve_progress_timeout() -> void:
	if game_over:
		return
	var ranked: Array = []
	for q in players:
		if bool(q.get("alive", true)):
			ranked.append(q)
	if ranked.is_empty():
		ranked = players.duplicate()
	ranked.sort_custom(func(a, b):
		if int(a["progress"]) != int(b["progress"]):
			return int(a["progress"]) > int(b["progress"])
		if int(a["coins"]) != int(b["coins"]):
			return int(a["coins"]) > int(b["coins"])
		return int(a["hp"]) > int(b["hp"]))
	_declare_winner(ranked[0], "超时裁决", "无人进入中央战场，%s 进度最高" % ranked[0]["char_name"])


# ---------------------------------------------------------------- 胜负结算

func _declare_winner(p: Dictionary, title: String, reason: String) -> void:
	if game_over:
		return
	game_over = true
	winner = int(p["team"])
	busy = true
	hud.hide_die_popup()
	if is_instance_valid(arena):
		arena.set_dice_hint(false)
		arena.set_active_team(winner)
		if is_instance_valid(p.get("node", null)):
			arena.piece_victory(p["node"])
			arena.finish_beam(Vector3(p["node"].position.x, TILE_TOP, p["node"].position.z), D.TEAM_COLORS[winner])
		arena.play_voice(int(p["style"]), "win", -2.0)
	sfx.play("win", 0.0)
	hud.toast("对局结束", "%s队 · %s 获胜" % [D.TEAM_NODES[winner], p["char_name"]], D.TEAM_COLORS[winner])
	hud.log_line("%s队 · %s 获胜（%s）。" % [D.TEAM_NODES[winner], p["char_name"], reason])
	await _wait(1.2)
	var body := "%s\n第 %d 轮 · 总回合 %d\nHP %d/%d · 金币 %d · 进度 %d/%d · 中央 %s" % [
		reason, round_index, turns, int(p["hp"]), int(p["max_hp"]), int(p["coins"]),
		int(p["progress"]), int(p.get("goal_progress", 40)),
		"是" if bool(p.get("in_center", false)) else "否",
	]
	hud.show_game_over("%s队 · %s 获胜" % [D.TEAM_NODES[winner], p["char_name"]], body,
		D.TEAM_COLORS[winner].lightened(0.2))
	if autoplay:
		print("AUTOPLAY_RESULT winner=%d style=%d rounds=%d turns=%d coins=%d hp=%d progress=%d center=%s reason=%s" % [
			winner, int(p["style"]), round_index, turns, int(p["coins"]), int(p["hp"]),
			int(p["progress"]), "1" if bool(p.get("in_center", false)) else "0", reason])
		await _wait(0.2)
		get_tree().quit()
	elif auto_human:
		print("AUTOPLAY_HUMAN_RESULT winner=%d style=%d rounds=%d turns=%d coins=%d hp=%d progress=%d center=%s reason=%s" % [
			winner, int(p["style"]), round_index, turns, int(p["coins"]), int(p["hp"]),
			int(p["progress"]), "1" if bool(p.get("in_center", false)) else "0", reason])
		await _wait(0.2)
		get_tree().quit()


# ---------------------------------------------------------------- 通用选择

func _ask(title: String, body: String, options: Array) -> String:
	if is_instance_valid(hud):
		hud.show_choice(title, body, options)
	if auto_human:
		call_deferred("_auto_choice", options)
	var id: String = await hud.choice_made
	return id


func _auto_choice(options: Array) -> void:
	await _wait(0.3)
	for o in options:
		if not bool(o.get("disabled", false)):
			if is_instance_valid(hud):
				hud._choice_pick(String(o.get("id", "")))
			return


# ---------------------------------------------------------------- 自测/截图模式

func _wait_ready() -> void:
	while _rebuilding or arena == null:
		await _wait(0.2)


func _wait_prebuild_done() -> void:
	var guard := 0
	# 预建是 deferred 启动的：先等它真正开始，再等它结束
	while not _prebuild_started and guard < 600:
		await _wait(0.01)
		guard += 1
	while _prebuilding:
		await _wait(0.05)


## 启动打点：菜单真正上屏（一帧画完）的时间
func _mark_startup_menu() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("STARTUP_MENU_ABS_MS ", Time.get_ticks_msec())
	print("STARTUP_MENU_AFTER_READY_MS ", Time.get_ticks_msec() - _t_ready)


func _run_autoplay() -> void:
	await _wait_ready()
	await _wait(0.5)
	await _on_start_game(autoplay_theme, randi() % D.CHARACTERS.size())


func _auto_roll() -> void:
	await _wait(0.25)
	if phase == "roll" and not busy and not game_over:
		_on_roll_pressed()


func _auto_pick_die() -> void:
	await _wait(0.25)
	if phase == "pick_die" and not game_over:
		_on_die_chosen(randi() % 2)


func _auto_route(route: String) -> void:
	await _wait(0.3)
	if is_instance_valid(hud):
		hud._choose_route(route)


func _auto_action(action: String) -> void:
	await _wait(0.35)
	if is_instance_valid(hud):
		hud.action_chosen.emit(action)


func _auto_duel() -> void:
	await _wait(0.45)
	if is_instance_valid(hud):
		hud._duel_pick(randi() % 3)


func _save_shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://screenshots")
	DirAccess.make_dir_recursive_absolute(dir)
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(shot_prefix + shot_name + ".png"))
	print("SHOT_SAVED ", shot_name)


func _shot_cam(yaw_deg: float, pitch_deg: float, dist: float, ty := 30.0) -> void:
	cam_yaw = deg_to_rad(yaw_deg)
	cam_pitch = deg_to_rad(pitch_deg)
	cam_dist = dist
	cam_target = Vector3(0, ty, 0)
	_snap_camera()


func _run_shots() -> void:
	await _wait_ready()
	# 等共享启动画面淡出，避免截图截到白底 splash
	await _wait(4.2)
	# 正常启动：先主菜单，再由「开始游戏」进入创建对局
	hud.show_main_menu()
	await _wait(0.4)
	await _save_shot("01_front_menu")
	# 键盘路径验证：把焦点放到「开始游戏」并按 Enter，而不是直接调用 show_setup()
	hud._front_start.grab_focus()
	var key_down := InputEventKey.new()
	key_down.keycode = KEY_ENTER
	key_down.pressed = true
	get_viewport().push_input(key_down)
	var key_up := InputEventKey.new()
	key_up.keycode = KEY_ENTER
	key_up.pressed = false
	get_viewport().push_input(key_up)
	await _wait(0.4)
	await _save_shot("01b_setup")
	# 创建界面抽屉：收起后应只剩底部把手，3D 画面完整露出
	hud._set_setup_drawer(false, false)
	await _wait(0.35)
	await _save_shot("01c_setup_drawer_closed")
	hud._set_setup_drawer(true, false)
	await _wait(0.25)
	await _on_start_game(shot_theme, 0)
	while _rebuilding or players.size() < 4:
		await _wait(0.2)
	await _wait(3.4)
	await _save_shot("02_board")

	# 抽屉：展开 → 收起
	hud._set_drawer(false)
	await _wait(0.4)
	await _save_shot("03_drawer_closed")
	hud._set_drawer(true)
	await _wait(0.4)

	if players.size() >= 4:
		# 把两枚棋子放到相邻格，验证沉浸血条的远距可读与互不重叠
		for i in 2:
			var p: Dictionary = players[i]
			p["on_board"] = true
			p["progress"] = 2 + i
			p["ring"] = 2 + i
			if is_instance_valid(p["node"]):
				p["node"].position = _ring_pos(2 + i)
			arena.piece_face_center(p["node"])
		for p in players:
			p["hp"] = int(p["max_hp"])
		hud.update_players(players, current)
		hud._set_ui_hidden(true)
		await _wait(0.4)
		await _save_shot("04_hp_normal")
		# 受伤但仍是 45%：正常掉血 + 白色描边一闪，位置完全不动
		players[0]["hp"] = 9
		await _wait(0.12)
		await _save_shot("04b_hp_hit")
		# 低血量 15%：队伍色呼吸光晕（等白边退掉、呼吸到亮端再截）
		players[1]["hp"] = 3
		await _wait(0.55)
		var guard := 0
		while hud.hp_pulse() < 0.85 and guard < 120:
			await _wait(0.05)
			guard += 1
		await _save_shot("04c_hp_low")
		# 队伍卡迷你血条：同一阈值 / 同一呼吸 / 同一队伍色
		hud.update_players(players, current)
		hud._set_ui_hidden(false)
		await _wait(0.4)
		guard = 0
		while hud.hp_pulse() < 0.85 and guard < 120:
			await _wait(0.05)
			guard += 1
		await _save_shot("04d_card_low")

	# 低角度与俯视角：验证不穿地、不翻转，棋格与第三层装饰都看得见
	_shot_cam(34.0, 9.0, 2900.0, 36.0)
	await _wait(0.5)
	await _save_shot("05_low_angle")
	_shot_cam(34.0, 82.0, 3800.0, 30.0)
	await _wait(0.5)
	await _save_shot("06_top_view")

	# 骰子点数浮层 + 同时旋转棋盘：浮层非模态，棋盘照常可转
	_shot_cam(88.0, 28.0, 2900.0, 30.0)
	phase = "roll"
	busy = false
	hud.show_die_choice(5, 3)
	await _wait(0.5)
	await _save_shot("07_dice_popup_rotated")
	hud.hide_die_popup()

	# ESC 菜单：走真实的 暂停 → 截图 → 再按 ESC 恢复 流程
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	hud._unhandled_input(esc)
	hud.pause_status("已保存：第 1 轮 · 总回合 4")
	await get_tree().create_timer(0.4, true).timeout
	await _save_shot("08_pause_menu")
	hud._settings_box.visible = true
	await get_tree().create_timer(0.35, true).timeout
	await _save_shot("08b_settings")
	hud._settings_box.visible = false
	hud._unhandled_input(esc)
	await get_tree().create_timer(0.35, true).timeout

	# 保存 → 改动 → 读取，验证 HP / 位置 / 轮次能读回
	_on_save_requested()
	players[0]["hp"] = 1
	if is_instance_valid(players[0]["node"]):
		players[0]["node"].position = _center_pos(0)
	var saved := _read_save()
	if not saved.is_empty():
		await _apply_save(saved)
		await _wait(0.6)
		await _save_shot("09_save_loaded")
	# 攻击窗口 / 中央战场作为回归对照
	hud.show_choice("攻 击 窗 口", "攻击范围 3 格内：蓝队·道士，绿队·弓手\n选择一个行动（每回合最多 1 次）", [
		{"id": "attack:1", "text": "攻击 蓝队 · 道士（HP 12）", "color": Color("ff8a7a")},
		{"id": "item:dart", "text": "使用 飞镖 — 对攻击范围内目标造成 3 伤害", "color": Color("c9a0ff")},
		{"id": "pass", "text": "跳过攻击窗口", "color": Color(1, 1, 1, 0.5)},
	])
	await _wait(0.4)
	await _save_shot("10_attack_window")
	hud.hide_choice()

	# 实机点击中央骰子：射线命中 → 掷骰 → 右侧点数浮层
	phase = "roll"
	busy = false
	var dice_ui: Vector2 = hud._project_to_ui(arena.dice_world_position(), camera, hud._hp_layer.size)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = dice_ui
	_unhandled_input(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = dice_ui
	_unhandled_input(release)
	await _wait(4.0)
	await _save_shot("11_dice_click_roll")

	# 对局结束 → 返回主菜单（走真实的 menu_pressed 信号）
	hud.hide_die_popup()
	hud.show_game_over("红队 · 剑客 获胜", "演示结算：对局结束后可返回主菜单\n第 3 轮 · 总回合 12 · HP 12/20 · 进度 34/40", Color("ff8a7a"))
	await _wait(0.5)
	await _save_shot("12_game_over")
	hud.menu_pressed.emit()
	for i in 40:
		if not _rebuilding:
			break
		await _wait(0.1)
	await _wait(0.5)
	await _save_shot("13_return_main_menu")
	# 读取进度面板（主菜单入口）
	hud._open_load_screen()
	await _wait(0.4)
	await _save_shot("13b_load_progress")
	hud.close_load_screen()
	await _wait(0.3)
	get_tree().quit()


# ---------------------------------------------------------------- 验收审计

## 棋盘几何中心（环道点的平均位置；环道关于原点对称，y 取铺装面）
func _audit_board_center() -> Vector3:
	var acc := Vector3.ZERO
	var n := ring.size()
	for i in n:
		acc += _ring_pos(i)
	if n == 0:
		return Vector3.ZERO
	acc /= float(n)
	acc.y = TILE_TOP
	return acc


## 验收：旋转 pivot、棋盘中心投影像素偏移、四角对称性、俯仰极限
func _count_meshes(node: Node) -> int:
	var n := 0
	if node is MeshInstance3D:
		n += 1
	for c in node.get_children():
		n += _count_meshes(c)
	return n


## 验收：单主题完整建场耗时与网格数（正式开局的同量级基线）
func _run_theme_build_audit() -> void:
	await _wait_ready()
	await _wait(4.2)
	for tid in ["dusk", "cozy", "frost", "ember", "jade", "void", "dune", "clock", "suzhou", "taihe", "pingyao", "lujiazui", "venice", "iceland", "camp", "leiyu"]:
		var a := PartyArena.new()
		a.name = "BuildAuditArena"
		add_child(a)
		a.sfx = sfx
		var t0 := Time.get_ticks_msec()
		a.build(pts, ring, D.TEAM_COLORS, tid, 100.0, 1.0)
		var ms := Time.get_ticks_msec() - t0
		var wm := _count_meshes(a._world) if a._world != null else 0
		print("THEME_BUILD %s ms=%d meshes=%d world_meshes=%d" % [tid, ms, _count_meshes(a), wm])
		a.queue_free()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	print("THEME_BUILD_DONE")
	get_tree().quit()


func _static_mem_mb() -> float:
	return float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0


## 验收：全部主题常驻的内存增量（不做任何淘汰）
func _run_prebuild_memory_audit() -> void:
	await _wait_ready()
	await _wait(4.2)
	var base := _static_mem_mb()
	var held: Array = [arena]
	var t0 := Time.get_ticks_msec()
	print("PREBUILD_MEM base_mb=%.1f initial_theme=%s meshes=%d" % [base, theme_id, _count_meshes(arena)])
	for tid in D.THEME_IDS:
		if tid == theme_id:
			continue
		var a := PartyArena.new()
		a.name = "MemAuditArena_" + tid
		add_child(a)
		a.sfx = sfx
		var bt := Time.get_ticks_msec()
		a.build(pts, ring, D.TEAM_COLORS, tid, 100.0, 1.0)
		a.set_preview_active(false)
		held.append(a)
		print("PREBUILD_MEM %s build_ms=%d meshes=%d mem_mb=%.1f delta_mb=%.1f" % [
			tid, Time.get_ticks_msec() - bt, _count_meshes(a), _static_mem_mb(), _static_mem_mb() - base])
	print("PREBUILD_MEM_TOTAL ms=%d arenas=%d mem_mb=%.1f delta_mb=%.1f" % [
		Time.get_ticks_msec() - t0, held.size(), _static_mem_mb(), _static_mem_mb() - base])
	# 再加一套正式对局（苏园 + 4 个角色 GLB），确认游戏中最坏内存
	var ga := PartyArena.new()
	ga.name = "MemAuditGameArena"
	add_child(ga)
	ga.sfx = sfx
	ga.build(pts, ring, D.TEAM_COLORS, "suzhou", 100.0, 1.0)
	for i in 4:
		ga.make_piece(i, i % D.CHARACTERS.size(), "guofeng")
	ga.set_preview_active(false)
	print("PREBUILD_MEM_WITH_GAME mem_mb=%.1f delta_mb=%.1f game_meshes=%d" % [
		_static_mem_mb(), _static_mem_mb() - base, _count_meshes(ga)])
	get_tree().quit()


## 验收：cozy / 冰岛 / 苏州三个主题各点一次预览，量真实世界网格数并截图；再各正式开局一局
func _run_preview_fidelity_audit() -> void:
	await _wait_ready()
	await _wait(4.2)
	await _wait_prebuild_done()
	hud.show_setup()
	await _wait(0.4)
	for tid in ["cozy", "iceland", "suzhou"]:
		var ti := D.THEME_IDS.find(tid)
		if ti < 0:
			continue
		var t0 := Time.get_ticks_msec()
		hud._pick_theme(ti)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var fb := Time.get_ticks_msec() - t0
		var guard := 0
		while (_preview_pending or _preview_building or _rebuilding) and guard < 1200:
			await _wait(0.02)
			guard += 1
		await RenderingServer.frame_post_draw
		var ct := Time.get_ticks_msec() - t0
		var wm := _count_meshes(arena._world) if is_instance_valid(arena) and arena._world != null else 0
		print("PREVIEW_FIDELITY %s feedback_ms=%d content_ms=%d meshes=%d world_meshes=%d" % [
			tid, fb, ct, _count_meshes(arena), wm])
		await _save_shot("preview_%s_ui" % tid)
		# 干净截图：隐藏菜单/抽屉，只看真实主题世界
		if is_instance_valid(hud):
			hud._menu.visible = false
			hud._front.visible = false
			hud._set_setup_drawer(false)
		await _wait(0.25)
		await _save_shot("preview_" + tid)
		if is_instance_valid(hud):
			hud._menu.visible = true
			hud._set_setup_drawer(true)
		await _wait(0.1)
	# 正式开局：确认完整装配没被预览缓存改坏
	for tid in ["cozy", "iceland", "suzhou"]:
		await _on_start_game(tid, 0)
		await _wait(0.4)
		var wm2 := _count_meshes(arena._world) if is_instance_valid(arena) and arena._world != null else 0
		print("PREVIEW_START %s meshes=%d world_meshes=%d players=%d" % [
			tid, _count_meshes(arena), wm2, players.size()])
		await _save_shot("preview_start_" + tid)
		await _on_back_to_menu()
		await _wait(0.5)
	print("PREVIEW_FIDELITY_DONE")
	get_tree().quit()


func _run_rotate_audit() -> void:
	await _wait_ready()
	# 等共享启动画面淡出，截图才是棋盘本身
	await _wait(4.2)
	_fit_camera()
	_snap_camera()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var vp := get_viewport().get_visible_rect().size
	var screen_center := vp * 0.5
	var board := _audit_board_center()
	var projected := camera.unproject_position(board)
	print("ROTATE_AUDIT pivot=(%.2f,%.2f,%.2f) board_center=(%.2f,%.2f,%.2f) screen=(%.2f,%.2f) offset_px=(%.2f,%.2f) dist_px=%.2f" % [
		cam_target.x, cam_target.y, cam_target.z,
		board.x, board.y, board.z,
		projected.x, projected.y,
		projected.x - screen_center.x, projected.y - screen_center.y,
		projected.distance_to(screen_center)])
	for yaw in [0.0, 45.0, 90.0, 135.0, 180.0]:
		cam_yaw = deg_to_rad(yaw)
		_snap_camera()
		await RenderingServer.frame_post_draw
		var c := camera.unproject_position(_audit_board_center())
		var ds: Array = []
		var quarter: int = maxi(ring.size() / 4, 1)
		for k in [0, quarter, quarter * 2, quarter * 3]:
			ds.append(camera.unproject_position(_ring_pos(int(k))).distance_to(screen_center))
		# 全环投影包围盒中心：透视俯视下四角到中心距离天然不等，但包围盒中心应压在屏幕中心
		var box := Rect2()
		var first_pt := true
		for i in ring.size():
			var sp := camera.unproject_position(_ring_pos(i))
			if first_pt:
				box = Rect2(sp, Vector2.ZERO)
				first_pt = false
			else:
				box = box.expand(sp)
		var box_center := box.get_center()
		print("ROTATE_AUDIT yaw=%.0f center_offset_px=(%.2f,%.2f) dist=%.2f board_box_center_offset_px=(%.2f,%.2f) corners=[%.1f,%.1f,%.1f,%.1f]" % [
			yaw, c.x - screen_center.x, c.y - screen_center.y,
			c.distance_to(screen_center),
			box_center.x - screen_center.x, box_center.y - screen_center.y,
			ds[0], ds[1], ds[2], ds[3]])
	for p in [CAM_PITCH_MIN, CAM_PITCH_MAX]:
		cam_pitch = deg_to_rad(p)
		_snap_camera()
		await RenderingServer.frame_post_draw
		var b := camera.unproject_position(_audit_board_center())
		print("ROTATE_AUDIT pitch=%.0f cam_y=%.2f board_offset_px=(%.2f,%.2f)" % [
			p, camera.position.y, b.x - screen_center.x, b.y - screen_center.y])
	cam_pitch = deg_to_rad(float(THEME_PITCH.get(theme_id, 46.0)))
	cam_yaw = deg_to_rad(34.0)
	_snap_camera()
	if is_instance_valid(hud):
		if hud._menu != null:
			hud._menu.visible = false
		if hud._front != null:
			hud._front.visible = false
	await _wait(0.2)
	await _save_shot("rotate_center_yaw34")
	cam_yaw = deg_to_rad(124.0)
	_snap_camera()
	await _wait(0.2)
	await _save_shot("rotate_center_yaw124")
	print("ROTATE_AUDIT_DONE")
	get_tree().quit()


## 验收：启动阶段全主题预建的额外耗时 / 菜单进入时间 / 常驻内存
func _run_startup_audit() -> void:
	await _wait_ready()
	if _no_prebuild:
		await _wait(0.2)
		print("STARTUP_NO_PREBUILD_MEM_MB %.1f" % _static_mem_mb())
		print("STARTUP_AUDIT_DONE")
		get_tree().quit()
		return
	await _wait_prebuild_done()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("STARTUP_AUDIT_DONE")
	get_tree().quit()


## 验收：全部主题逐个点击，量 handler / 首帧 / 真实几何就绪耗时与网格数
func _run_theme_click_audit() -> void:
	await _wait_ready()
	await _wait_prebuild_done()
	hud.show_setup()
	await _wait(0.35)
	# 角色 GLB 预载与主题世界无关；先等它彻底结束，避免把它的首帧上传算进主题点击
	var pg := 0
	while (_prefetch_current != "" or not _prefetch_queue.is_empty()) and pg < 600:
		await _wait(0.05)
		pg += 1
	await _wait(1.0)
	var worst := 0
	for tid in D.THEME_IDS:
		var r := await _click_measure(tid)
		print("THEME_CLICK %s handler_ms=%d feedback_ms=%d content_ms=%d meshes=%d world_meshes=%d" % [
			tid, r["handler"], r["feedback"], r["content"], r["meshes"], r["world"]])
		worst = maxi(worst, int(r["content"]))
	# 第二轮：区分「首次激活的一次性 shader/天空生成」与「每次激活都慢」
	var worst2 := 0
	for tid in D.THEME_IDS:
		var r := await _click_measure(tid)
		print("THEME_CLICK2 %s handler_ms=%d feedback_ms=%d content_ms=%d" % [
			tid, r["handler"], r["feedback"], r["content"]])
		worst2 = maxi(worst2, int(r["content"]))
	print("THEME_CLICK_WORST_MS %d" % worst)
	print("THEME_CLICK2_WORST_MS %d" % worst2)
	print("THEME_CLICK_CACHE %d" % _preview_cache.size())
	print("THEME_CLICK_MEM_MB %.1f" % _static_mem_mb())
	print("THEME_CLICK_DONE")
	get_tree().quit()


func _click_measure(tid: String) -> Dictionary:
	var ti := D.THEME_IDS.find(tid)
	var ts := Time.get_ticks_msec()
	var ts_us := Time.get_ticks_usec()
	hud._pick_theme(ti)
	var handler_ms := int((Time.get_ticks_usec() - ts_us) / 1000)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var fb := Time.get_ticks_msec() - ts
	var guard := 0
	while (_preview_pending or _preview_building or _rebuilding) and guard < 600:
		await _wait(0.02)
		guard += 1
	await RenderingServer.frame_post_draw
	var ct := Time.get_ticks_msec() - ts
	var meshes := _count_meshes(arena) if is_instance_valid(arena) else 0
	var wm := _count_meshes(arena._world) if is_instance_valid(arena) and arena._world != null else 0
	await _wait(0.05)
	return {"handler": handler_ms, "feedback": fb, "content": ct, "meshes": meshes, "world": wm}


## 验收：创建界面点击到首帧反馈 / 到内容就绪的毫秒数
func _run_ui_timing_audit() -> void:
	await _wait_ready()
	await _wait(0.8)
	await _wait_prebuild_done()
	hud.show_setup()
	await _wait(0.4)
	var theme_feedback := 0
	var theme_content := 0
	# 逐个点热门主题（含带 4K HDR / 风暴 / 雨幕 shader 的）测最坏情况
	for tid in ["suzhou", "iceland", "pingyao", "leiyu", "dusk"]:
		var ti := D.THEME_IDS.find(tid)
		if ti < 0:
			continue
		var ts := Time.get_ticks_msec()
		var ts_us := Time.get_ticks_usec()
		hud._pick_theme(ti)
		var handler_ms := int((Time.get_ticks_usec() - ts_us) / 1000)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var fb := Time.get_ticks_msec() - ts
		var guard0 := 0
		while (_rebuilding or _preview_pending or _preview_building) and guard0 < 600:
			await _wait(0.05)
			guard0 += 1
		await RenderingServer.frame_post_draw
		var ct := Time.get_ticks_msec() - ts
		print("UI_THEME %s handler_ms=%d feedback_ms=%d content_ms=%d" % [tid, handler_ms, fb, ct])
		if tid == "suzhou":
			theme_feedback = fb
			theme_content = ct
	# 角色：点选第 4 位（帝王）
	var t0 := Time.get_ticks_msec()
	var t0_us := Time.get_ticks_usec()
	hud._pick_char(3)
	var char_handler := int((Time.get_ticks_usec() - t0_us) / 1000)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var char_feedback := Time.get_ticks_msec() - t0
	print("UI_TIMING theme_feedback_ms=%d theme_content_ms=%d char_feedback_ms=%d char_handler_ms=%d" % [
		theme_feedback, theme_content, char_feedback, char_handler])
	print("UI_TIMING_DONE")
	get_tree().quit()


# ---------------------------------------------------------------- 动画小工具

func _hop_to(p: Dictionary, target: Vector3, heavy := false, pushed := false) -> void:
	var node: Node3D = p["node"]
	if not is_instance_valid(node):
		return
	var from := node.position
	var dist := Vector2(target.x - from.x, target.z - from.z).length()
	if dist < 2.0:
		arena.piece_face_center(node)
		return
	var dir := (target - from)
	dir.y = 0.0
	arena.piece_face_dir(node, dir.normalized())
	if pushed:
		arena.piece_pushed(node)
	var dur: float = PieceAnim.STEP_TIME * (1.35 if heavy else 1.0) / sim_speed
	if dist > 300.0:
		dur *= 1.25
	var arc := 48.0 if heavy else 32.0
	var t := create_tween()
	t.tween_method(_hop_step.bind(node, from, Vector3(target.x, TILE_TOP, target.z), arc), 0.0, 1.0, dur) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sfx.play("step", -12.0, randf_range(0.94, 1.06))
	await t.finished
	if is_instance_valid(node):
		node.position = Vector3(target.x, TILE_TOP, target.z)
	arena.piece_face_center(node)


func _hop_step(v: float, node: Node3D, from: Vector3, to: Vector3, arc: float) -> void:
	if not is_instance_valid(node):
		return
	var pos := from.lerp(to, v)
	pos.y = from.y + (to.y - from.y) * v + sin(v * PI) * arc
	node.position = pos


func _leap_to(p: Dictionary, target: Vector3, height: float) -> void:
	var node: Node3D = p["node"]
	if not is_instance_valid(node):
		return
	sfx.play("launch", -10.0)
	await arena.piece_launch(node, Vector3(target.x, TILE_TOP, target.z), height)
	arena.piece_face_center(node)


# ---------------------------------------------------------------- 暂停 / 存档

func _on_pause_requested() -> void:
	get_tree().paused = true
	dragging = false
	panning = false
	_dice_click_armed = false
	_yaw_vel = 0.0
	_pitch_vel = 0.0


func _on_resume_requested() -> void:
	get_tree().paused = false


func _on_save_requested() -> void:
	if not started or game_over:
		hud.pause_status("当前没有进行中的对局")
		return
	if busy:
		hud.pause_status("结算动画中，请等本回合稳定后再保存")
		return
	var data := _capture_save()
	if not SaveStore.write_party(save_store, data):
		hud.pause_status("保存失败：%s" % save_store.slot_path(SaveStore.PARTY_SLOT))
		return
	hud.refresh_save_state()
	hud.pause_status("已保存：第 %d 轮 · 总回合 %d" % [round_index, turns])
	hud.toast("已保存", "第 %d 轮 · 总回合 %d" % [round_index, turns], Color("8ff0c0"))


func _on_load_requested() -> void:
	var data := _read_save()
	if data.is_empty():
		hud.pause_status("未找到存档：%s" % save_store.slot_path(SaveStore.PARTY_SLOT))
		hud.toast("读取失败", "未找到可用存档", Color("ff8a7a"))
		hud.refresh_save_state()
		return
	get_tree().paused = false
	hud.close_pause()
	await _apply_save(data)
	hud.refresh_save_state()


func _capture_save() -> Dictionary:
	var list: Array = []
	for p in players:
		var q: Dictionary = {}
		for key in ["team", "style", "char_name", "skill", "skill_desc", "effect", "value", "is_ai",
				"hp", "max_hp", "atk", "def", "coins", "bag", "bag_capacity", "goal_progress",
				"shield", "progress", "ring", "on_board", "in_center", "alive", "finished",
				"skill_used", "duel_bonus", "move_bonus", "statuses", "center_guard", "skip_turn",
				"entry_order"]:
			if p.has(key):
				q[key] = p[key]
		list.append(q)
	return {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"theme": theme_id,
		"human_style": human_style,
		"round_index": round_index,
		"round_starter": round_starter,
		"turn_in_round": turn_in_round,
		"turns": turns,
		"current": current,
		"center_started": center_started,
		"center_countdown": center_countdown,
		"center_armed_round": center_armed_round,
		"center_entries": center_entries.duplicate(),
		"elimination_order": elimination_order.duplicate(),
		"rng_seed": randi(),
		"camera": {
			"yaw": cam_yaw, "pitch": cam_pitch, "dist": cam_dist,
			"tx": cam_target.x, "ty": cam_target.y, "tz": cam_target.z,
		},
		"players": list,
	}


func _read_save() -> Dictionary:
	# 共享 SaveStore：1 号槽 sections.party；旧版 user://save_party.json 首次读取自动迁移。
	return SaveStore.party_payload(save_store)


func _apply_save(data: Dictionary) -> void:
	var ver := int(data.get("version", 0))
	if ver <= 0 or ver > SAVE_VERSION:
		hud.toast("读取失败", "存档版本不支持（%d）" % ver, Color("ff8a7a"))
		return
	var saved_list = data.get("players", [])
	if not (saved_list is Array) or (saved_list as Array).size() < 2:
		hud.toast("读取失败", "存档缺少队伍数据", Color("ff8a7a"))
		return
	theme_id = String(data.get("theme", theme_id))
	if not PartyArena.THEMES.has(theme_id):
		theme_id = "dusk"
	human_style = posmod(int(data.get("human_style", 0)), D.CHARACTERS.size())
	round_index = maxi(1, int(data.get("round_index", 1)))
	round_starter = posmod(int(data.get("round_starter", 0)), 4)
	turn_in_round = clampi(int(data.get("turn_in_round", 0)), 0, 3)
	turns = maxi(0, int(data.get("turns", 0)))
	center_started = bool(data.get("center_started", false))
	center_countdown = maxi(0, int(data.get("center_countdown", 0)))
	center_armed_round = int(data.get("center_armed_round", 0))
	center_entries = _int_array(data.get("center_entries", []))
	elimination_order = _int_array(data.get("elimination_order", []))
	started = true
	game_over = false
	winner = -1
	busy = false
	phase = "roll"
	await _rebuild_arena(false)
	_restore_players(saved_list)
	if players.is_empty():
		hud.toast("读取失败", "存档队伍数据无法还原", Color("ff8a7a"))
		return
	current = clampi(int(data.get("current", 0)), 0, maxi(0, players.size() - 1))
	var cam: Dictionary = data.get("camera", {}) if data.get("camera") is Dictionary else {}
	if not cam.is_empty():
		cam_yaw = float(cam.get("yaw", cam_yaw))
		cam_pitch = float(cam.get("pitch", cam_pitch))
		cam_dist = float(cam.get("dist", cam_dist))
		cam_target = Vector3(float(cam.get("tx", cam_target.x)), float(cam.get("ty", cam_target.y)),
			float(cam.get("tz", cam_target.z)))
		_snap_camera()
	# 随机种子：只保证「读档之后」的随机序列一致，无法回溯读档前已经发生的随机
	seed(int(data.get("rng_seed", 0)))
	hud.hide_game_over()
	hud.hide_die_popup()
	hud.show_game()
	hud.clear_log()
	hud.set_dice(1, 1)
	hud.set_center("")
	hud.log_line("读取存档：第 %d 轮 · 总回合 %d。" % [round_index, turns])
	hud.update_players(players, current)
	_refresh_center_label()
	if is_instance_valid(arena):
		arena.set_active_team(current)
	var who := "AI" if bool(players[current].get("is_ai", true)) else "你"
	hud.toast("读取存档", "第 %d 轮 · 当前回合：%s（%s）" % [round_index, who, players[current]["char_name"]],
		Color("8ff0c0"))
	await _wait(0.25)
	_begin_turn(true)


func _restore_players(saved_list: Array) -> void:
	players.clear()
	var sorted_list: Array = saved_list.duplicate()
	sorted_list.sort_custom(func(a, b):
		return int((a as Dictionary).get("team", 0)) < int((b as Dictionary).get("team", 0)))
	var bag_cap := int(_cfg(["bag", "capacity"], 4))
	for raw in sorted_list:
		if not (raw is Dictionary):
			continue
		var r: Dictionary = raw
		var team := clampi(int(r.get("team", players.size())), 0, 3)
		var style_idx := clampi(int(r.get("style", 0)), 0, D.CHARACTERS.size() - 1)
		var ch: Dictionary = D.CHARACTERS[style_idx]
		var node: Node3D = null
		if bool(r.get("alive", true)) and is_instance_valid(arena):
			node = arena.make_piece(team, style_idx, "guofeng")
			arena.add_child(node)
			if bool(r.get("in_center", false)):
				node.position = _center_pos(team)
			elif bool(r.get("on_board", false)):
				node.position = _ring_pos(int(r.get("ring", 0)))
			else:
				node.position = _base_pos(team)
			arena.piece_face_center(node)
		players.append({
			"team": team,
			"style": style_idx,
			"char_name": String(r.get("char_name", ch["name"])),
			"skill": String(r.get("skill", ch["skill"])),
			"skill_desc": String(r.get("skill_desc", ch["desc"])),
			"effect": String(r.get("effect", ch["effect"])),
			"value": int(r.get("value", ch["value"])),
			"is_ai": bool(r.get("is_ai", team != 0)),
			"hp": int(r.get("hp", _cfg(["combat", "base_hp"], 20))),
			"max_hp": int(r.get("max_hp", _cfg(["combat", "base_hp"], 20))),
			"atk": int(r.get("atk", _cfg(["combat", "base_atk"], 2))),
			"def": int(r.get("def", _cfg(["combat", "base_def"], 1))),
			"coins": int(r.get("coins", 0)),
			"bag": _int_dict(r.get("bag", {})),
			"bag_capacity": int(r.get("bag_capacity", bag_cap)),
			"item_defs": _cfg(["items", "defs"], {}),
			"goal_progress": int(r.get("goal_progress", GOAL_PROGRESS)),
			"shield": bool(r.get("shield", false)),
			"progress": clampi(int(r.get("progress", 0)), 0, GOAL_PROGRESS),
			"ring": posmod(int(r.get("ring", 0)), RING_N),
			"on_board": bool(r.get("on_board", false)),
			"in_center": bool(r.get("in_center", false)),
			"alive": bool(r.get("alive", true)),
			"finished": bool(r.get("finished", false)),
			"skill_used": bool(r.get("skill_used", false)),
			"duel_bonus": int(r.get("duel_bonus", 0)),
			"move_bonus": int(r.get("move_bonus", 0)),
			"statuses": _status_list(r.get("statuses", [])),
			"center_guard": bool(r.get("center_guard", false)),
			"skip_turn": int(r.get("skip_turn", 0)),
			"entry_order": int(r.get("entry_order", 0)),
			"equipment": {"weapon": null, "armor": null, "accessory": null},
			"faction": null,
			"talent": null,
			"node": node,
		})
	if players.is_empty():
		push_error("存档队伍数据为空")


func _int_dict(v) -> Dictionary:
	var out: Dictionary = {}
	if v is Dictionary:
		for k in v.keys():
			out[String(k)] = int(v[k])
	return out


func _status_list(v) -> Array:
	var out: Array = []
	if v is Array:
		for s in v:
			if s is Dictionary:
				out.append({"id": String(s.get("id", "")), "turns": maxi(1, int(s.get("turns", 1)))})
	return out


# ---------------------------------------------------------------- 菜单返回

func _on_back_to_menu() -> void:
	get_tree().paused = false
	hud.close_pause()
	hud.hide_die_popup()
	hud.hide_game_over()
	hud.show_main_menu()
	started = false
	game_over = false
	winner = -1
	players.clear()
	if is_instance_valid(arena):
		arena.set_dice_hint(false)
	await _rebuild_arena(false)
	# 回到菜单后补齐之前因开局被中断的预建主题
	_prebuild_done = _preview_cache.size() >= D.THEME_IDS.size()
	if not _prebuild_done and not _prebuilding:
		_prebuild_started = false
		call_deferred("_prebuild_all_themes")


func _on_route_chosen(_route: String) -> void:
	pass


func _on_action_chosen(_action: String) -> void:
	pass
