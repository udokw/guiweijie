extends SceneTree
## 验证两个模式共用同一套 SaveStore，并验证岔路决斗旧存档可迁移。
## 运行：godot --headless --path . --script tools/save_selftest.gd

func _init() -> void:
	var SS = load("res://src/shared/save/SaveStore.gd")
	var k = SS.new("selftest_knight")
	var p = SS.new("selftest_party")
	print("SAVE_DIR_KNIGHT ", k.DIR)
	print("SAVE_DIR_PARTY  ", p.DIR)

	var ok_k: bool = k.write_slot(0, {
		"name": "selftest", "game": {"mode": "knight"},
		"summary": {"turns": 1}, "sections": {"knight": {"ok": true}},
	})
	var rec_k: Dictionary = k.read_slot(0)

	# 旧版岔路决斗 blob → 自动迁移到共享槽
	var legacy := "user://save_party_selftest.json"
	var lf := FileAccess.open(legacy, FileAccess.WRITE)
	if lf != null:
		lf.store_string(JSON.stringify({
			"round_index": 7, "turns": 33, "theme": "leiyu", "saved_at": "selftest"
		}))
		lf.close()
	var migrated: Dictionary = SS.party_payload(p, legacy)
	var ok_p: bool = int(migrated.get("round_index", 0)) == 7
	print("SAVE_SELFTEST knight_write=%s knight_read=%s party_migrate=%s party_dir=%s" % [
		ok_k, rec_k.get("sections", {}).get("knight", {}).get("ok", false), ok_p, p.DIR])

	k.delete_slot(0)
	SS.delete_party(p, legacy)
	var pass_all: bool = ok_k and ok_p and String(k.DIR) != String(p.DIR)
	print("SAVE_SELFTEST_RESULT ", "PASS" if pass_all else "FAIL")
	quit(0 if pass_all else 1)
