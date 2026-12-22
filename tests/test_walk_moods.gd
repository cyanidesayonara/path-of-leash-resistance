extends SceneTree

# Every walk without a chase or a boss has one moment of its own that sets a
# mood off (systems/walk_moods.gd): once, part way out, never in the first
# seconds and never over a mood already on.

var WalkMoodsScript: GDScript
const Mood := preload("res://systems/mood.gd")

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	WalkMoodsScript = load("res://systems/walk_moods.gd")
	var game: Node = root.get_node("Game")
	var sfx: Node = root.get_node("Sfx")
	var kinds := {}
	for lv: String in game.LEVELS:
		var own: bool = lv in game.CHASE_WALKS or lv in game.BOSS_WALKS or lv == "sarria"
		_check(WalkMoodsScript.has_moment(lv) != own,
			"%s: %s" % [lv, "has its own scare, no moment" if own else "has a moment of its own"])
	for lv: String in WalkMoodsScript.MOMENTS.keys():
		var mo: Array = WalkMoodsScript.MOMENTS[lv]
		_check(lv in game.LEVELS, "%s is a walk" % lv)
		_check(float(mo[0]) >= 0.3 and float(mo[0]) <= 0.7, "%s: the moment is part way out" % lv)
		for lang: String in ["en", "ca", "es"]:
			var w: String = I18n.T.get("wmc_" + lv, {}).get(lang, "")
			_check(w != "" and w.length() <= 30, "%s: what set it off is named, short, in %s" % [lv, lang])
		_check(String(mo[2]) == "" or sfx.sound(String(mo[2])) != null, "%s: its sound %s exists" % [lv, mo[2]])
		kinds[int(mo[1])] = int(kinds.get(int(mo[1]), 0)) + 1
	for k: int in [Mood.M.SCARED, Mood.M.BARKY, Mood.M.ZOOMIES, Mood.M.TIRED]:
		_check(int(kinds.get(k, 0)) >= 5, "%s comes on five walks or more (%d)" % [Mood.M.keys()[k], int(kinds.get(k, 0))])

	# El Barri: the cat on the wall
	game.persist = false
	game.ask_tutorial = false
	game.quick_start = true
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m.started = true
	m.frozen = false
	m.auto_walk = false
	var y: float = WalkMoodsScript.at_y(m)
	_check(y < float(m.START_Y) and y > float(m.GATE_Y), "the moment is between the start and the gate (%.0f)" % y)
	m.dog.global_position.y = y - 10.0
	m.elapsed = WalkMoodsScript.EARLIEST_S - 1.0
	WalkMoodsScript.tick(m)
	_check(not m.walk_mood_done, "not in the walk's first seconds")
	m.elapsed = WalkMoodsScript.EARLIEST_S + 1.0
	m.mood.bump(Mood.M.TIRED, 0.8)
	m.mood.tick(0.0)
	WalkMoodsScript.tick(m)
	_check(not m.walk_mood_done and m.mood.active == Mood.M.TIRED, "not over a mood already on")
	m.mood.reset()
	m.dog.global_position.y = y + 200.0
	WalkMoodsScript.tick(m)
	_check(not m.walk_mood_done, "not before she reaches its place")
	m.dog.global_position.y = y - 10.0
	WalkMoodsScript.tick(m)
	m.mood.tick(0.0)
	_check(m.walk_mood_done and m.mood.active == Mood.M.BARKY, "there, the cat sets her barking (%s)" % Mood.M.keys()[m.mood.active])
	_check(m.mood.take_cause() == I18n.t("wmc_barri"), "the mood knows what set it off")
	_check(m.mood.take_cause() == "", "and says it once")
	m.mood.reset()
	WalkMoodsScript.tick(m)
	m.mood.tick(0.0)
	_check(m.mood.active == Mood.M.HAPPY, "once a walk")
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_walk_moods: OK")
		quit(0)
	else:
		quit(1)
