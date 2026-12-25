extends SceneTree

# What the game compiles before its first frame. Every script main.gd reaches
# by name is compiled then, and on a phone that was most of the wait behind a
# full progress bar: all 55 walks, for a player about to see one. A walk's own
# code goes through Walks.of(id) and a boss's through Walks.part(path), and
# this fails when something names one directly again.

# the walk the game opens on for a new player, and what its own code uses
const FIRST_WALK := ["res://systems/barri.gd", "res://systems/parc.gd"]
# all the source loaded for the First Walk, in KB (3,154 when this was written;
# it was 6,473 with every walk in it)
const BUDGET_KB := 3450

var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


# Walks.of("vic").HALF is looked up as it runs, so the parser no longer says
# when there is no HALF. This does, for every one in the game's code.
func _named_things_exist(walks: Script) -> void:
	var by_walk := RegEx.create_from_string("Walks\\.of\\(\"(\\w+)\"\\)\\.(\\w+)")
	var by_path := RegEx.create_from_string("Walks\\.part\\(\"([^\"]+)\"\\)\\.(\\w+)")
	var names := {}
	var seen := 0
	for d in ["", "entities/", "systems/", "hud/", "world/", "intro/"]:
		for f in DirAccess.get_files_at("res://" + d):
			if not f.ends_with(".gd") or f == "walks.gd":
				continue
			var src := FileAccess.get_file_as_string("res://" + d + f)
			for re: RegEx in [by_walk, by_path]:
				for hit in re.search_all(src):
					seen += 1
					var path: String = walks.CODE.get(hit.get_string(1), "") if re == by_walk else hit.get_string(1)
					if not names.has(path):
						names[path] = FileAccess.get_file_as_string(path)
					var what := hit.get_string(2)
					var there := RegEx.create_from_string("(?m)^(static func|static var|const|var|enum|class) " + what + "\\b").search(names[path]) != null
					_check(there or what == "new", "%s%s names %s, which %s does not have" % [d, f, what, path])
	_check(seen > 100, "it read the code (%d)" % seen)
	# the one walk's animal or passer-by kept in an untyped variable, its class
	# in the comment: what main asks of it, it has
	var main_src := FileAccess.get_file_as_string("res://main.gd")
	var cast := 0
	for v in RegEx.create_from_string("(?m)^var (\\w+): RefCounted = null +# (?:an? )?([A-Z]\\w+)").search_all(main_src):
		var cls := v.get_string(2)
		var at := ProjectSettings.get_global_class_list().filter(func(c: Dictionary) -> bool: return String(c["class"]) == cls)
		_check(at.size() == 1, "main's %s is a %s" % [v.get_string(1), cls])
		if at.is_empty():
			continue
		cast += 1
		var src := FileAccess.get_file_as_string(at[0]["path"])
		for hit in RegEx.create_from_string("(?<![\\w./])" + v.get_string(1) + "\\.(\\w+)").search_all(main_src):
			var what := hit.get_string(1)
			_check(RegEx.create_from_string("(?m)^(static func|func|static var|const|var|enum|signal) " + what + "\\b").search(src) != null, "%s has no %s, which main asks for" % [cls, what])
	_check(cast > 30, "it found them (%d)" % cast)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "tutorial"
	game.ask_tutorial = false
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await process_frame

	var walks: Script = load("res://systems/walks.gd")
	for id: String in walks.CODE:
		var path: String = walks.CODE[id]
		_check(ResourceLoader.exists(path), "%s: %s is there" % [id, path])
		if path not in FIRST_WALK:
			_check(not ResourceLoader.has_cached(path), "%s is not compiled for the First Walk: reach it through Walks.of(\"%s\")" % [path, id])
	for f in DirAccess.get_files_at("res://systems"):
		if f.begins_with("boss_") and f.ends_with(".gd"):
			_check(not ResourceLoader.has_cached("res://systems/" + f), "%s is not compiled for the First Walk: reach it through Walks.part" % f)

	_named_things_exist(walks)

	var bytes := 0
	for d in ["", "audio/", "entities/", "systems/", "hud/", "world/", "intro/"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd") and ResourceLoader.has_cached("res://" + d + f):
				bytes += FileAccess.get_file_as_bytes("res://" + d + f).size()
	_check(bytes / 1024 < BUDGET_KB, "the start of the game compiles %d KB of source, over %d" % [bytes / 1024, BUDGET_KB])
	_check(bytes / 1024 > 1000, "and the count is a count (%d KB)" % (bytes / 1024))

	# the rest is compiled on the way, before anything ahead needs it
	_check(m.midwalk_left.size() == m.MIDWALK_SCRIPTS.size(), "the First Walk leaves the mid-walk scripts for later")
	var tut: Script = load("res://systems/tutorial.gd")
	m.tut_step = tut.index_of("poop")
	for i in m.MIDWALK_SCRIPTS.size() + 1:
		tut.tick(m, 1.0)
	_check(m.midwalk_left.is_empty(), "and has them by the end of the POOP lesson")
	for path: String in m.MIDWALK_SCRIPTS:
		_check(ResourceLoader.has_cached(path), "%s is ready" % path)
	print("test_boot_load: %d checks, %d failures (%d KB)" % [_checks, _failures, bytes / 1024])
	quit(1 if _failures else 0)
