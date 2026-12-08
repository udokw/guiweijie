extends Node
## 共享音频服务（autoload）：两个模式共用同一个 BGM 播放器。
## 只负责环境音/BGM；各模式自己的短音效仍由模式内的 Sfx 节点处理，
## 好处是切换模式时不会残留第二套 ambient，也不会出现两个 BGM 叠加。

const BGM_DIR := "res://assets/shared/sounds"

var _player: AudioStreamPlayer
var _current_path := ""
var _enabled := true


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "SharedBGM"
	add_child(_player)
	process_mode = Node.PROCESS_MODE_ALWAYS


func play_bgm(theme_id: String, volume_db := -18.0) -> void:
	if not _enabled:
		return
	var path := "%s/amb_%s.wav" % [BGM_DIR, theme_id]
	if theme_id == "leiyu":
		path = "%s/amb_leiyu_bgm.wav" % BGM_DIR
	if not ResourceLoader.exists(path):
		return
	_player.volume_db = volume_db
	if _current_path == path:
		if not _player.playing:
			_player.play()
		return
	var stream = load(path)
	if stream is AudioStreamWAV:
		var w := stream as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * float(w.mix_rate))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_current_path = path
	_player.stream = stream
	_player.play()


func stop_bgm() -> void:
	_current_path = ""
	if _player != null:
		_player.stop()


func set_enabled(on: bool) -> void:
	_enabled = on
	if not on:
		stop_bgm()


func is_playing() -> bool:
	return _player != null and _player.playing


func current_path() -> String:
	return _current_path
