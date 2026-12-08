extends Node
## 统一验收计时器（autoload）：仅在命令行带 --quit-after=<秒> 时生效。
## 用于无头跑局/截图流水线在固定时长后正常退出；正常游玩零开销。

func _ready() -> void:
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if String(a).begins_with("--quit-after="):
			var sec := float(String(a).substr(13))
			if sec <= 0.0:
				return
			await get_tree().create_timer(sec).timeout
			print("SMOKE_QUIT after=%.1fs" % sec)
			get_tree().quit()
			return
