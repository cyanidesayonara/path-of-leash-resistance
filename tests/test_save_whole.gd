extends SceneTree

# A save outlives a bad moment (Game._write_records_file, _load_records_file):
#  1. cut short anywhere, it is read from the backup, not as a fresh start
#  2. with no backup, whatever can be read is
#  3. stopped between putting the old one away and the new one in its place,
#     the new one is read; with no file at all, it is a fresh start, backup or
#     not (a player who deletes their save means it)
#  4. one value of the wrong kind costs itself and nothing else
#  5. a save from before saves had an end still loads

const SAVE := "user://test_save_whole.cfg"
const NEW := "user://test_save_whole_new.cfg"
const BACKUP := "user://test_save_whole_backup.cfg"

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _clear() -> void:
	for p: String in [SAVE, NEW, BACKUP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = true
	game.save_path = SAVE
	_clear()

	game.load_records()
	game.total_bones = 700
	game.records["street"].stars = 3
	game.language = "ca"
	game.save_records()
	_check(not FileAccess.file_exists(NEW), "nothing half done is left beside the save")
	game.total_bones = 777
	game.save_records()
	_check(FileAccess.file_exists(BACKUP), "the save before this one is kept")
	var whole := FileAccess.get_file_as_string(SAVE)

	# 1. cut short, at a spread of places (the errors printed are Godot's)
	var fresh := 0
	for i in range(0, whole.length() - 12, 311):
		_write(SAVE, whole.substr(0, i))
		game.load_records()
		if int(game.total_bones) != 700 or int(game.records["street"].stars) != 3 or game.language != "ca":
			fresh += 1
	_check(fresh == 0, "a save cut short is read from its backup (%d were not)" % fresh)
	# and played on from there, the save is whole again
	game.save_records()
	game.load_records()
	_check(int(game.total_bones) == 700 and FileAccess.get_file_as_string(SAVE).contains("[end]"), "and is written whole again")

	# 2. the same with no backup
	_clear()
	_write(SAVE, whole.substr(0, whole.find("[cosmetics]")))
	game.load_records()
	_check(int(game.records["street"].stars) == 3 and int(game.total_bones) == 777, "with no backup, what can be read is")

	# 3. stopped halfway, and deleted
	_clear()
	_write(NEW, whole)
	game.load_records()
	_check(int(game.total_bones) == 777, "stopped before the new save was in its place, it is found")
	_clear()
	_write(BACKUP, whole)
	game.load_records()
	_check(int(game.total_bones) == 0, "a deleted save stays deleted")

	# 4. the wrong kind of value
	for bad: Array in [["street", "goals", 3], ["street", "bones", [1]], ["cosmetics", "owned", 5], ["cosmetics", "coat", 7],
			["player", "training", "x"], ["player", "dog", {}], ["player", "dog_upgrades", {"millie": {"speed": []}}],
			["tips", "seen", 1], ["achievements", "unlocked", {}], ["settings", "vol_sfx", "loud"], ["settings", "fullscreen", []]]:
		_clear()
		var cf := ConfigFile.new()
		cf.parse(whole)
		cf.set_value(bad[0], bad[1], bad[2])
		cf.save(SAVE)
		game.agility_best = 0.0
		game.load_records()
		_check(int(game.total_bones) == 777 and int(game.records["street"].stars) == 3 and game.language == "ca",
			"%s/%s of the wrong kind costs itself only" % [bad[0], bad[1]])

	# 5. from before: no end, a backup without one either
	_clear()
	var old := whole.substr(0, whole.find("[end]"))
	_write(SAVE, old)
	_write(BACKUP, old.replace("total_bones=777", "total_bones=1"))
	game.load_records()
	_check(int(game.total_bones) == 777, "a save from before they had an end still loads")

	_clear()
	print("\n%d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
