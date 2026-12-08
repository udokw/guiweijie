extends RefCounted

## 启动分段计时器（仅 --boot-profile 时启用，正式运行零开销）。
## 时间基准：Time.get_ticks_usec() —— 引擎启动后的微秒数，因此第一条 mark
## 的绝对值就是「引擎初始化（含窗口/Vulkan 设备）+ 项目与主场景加载」的耗时。
static var enabled := false
static var marks: Array = []

static func begin() -> void:
	if marks.is_empty():
		marks.append({"label": "scene_instanced", "usec": Time.get_ticks_usec()})

static func mark(label: String) -> void:
	if not enabled:
		return
	marks.append({"label": label, "usec": Time.get_ticks_usec()})

## 输出 JSON：marks + 首帧帧时序列，供优化前后对比。
static func dump(path: String, frame_ms: Array) -> void:
	if not enabled:
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Boot: 无法写入 " + path)
		return
	var rows: Array = []
	var prev := 0
	for m in marks:
		var us: int = int(m["usec"])
		rows.append({
			"label": String(m["label"]),
			"abs_ms": snappedf(float(us) / 1000.0, 0.01),
			"delta_ms": snappedf(float(us - prev) / 1000.0, 0.01),
		})
		prev = us
	var spikes: Array = []
	for i in frame_ms.size():
		if float(frame_ms[i]) >= 40.0:
			spikes.append({"frame": i, "ms": frame_ms[i]})
	f.store_string(JSON.stringify({
		"frames": frame_ms,
		"spikes": spikes,
		"spike_count": spikes.size(),
		"marks": rows,
	}, "\t"))
	f.close()
	print("BOOT_PROFILE_SAVED ", path, " frames=", frame_ms.size(), " spikes=", spikes.size())
