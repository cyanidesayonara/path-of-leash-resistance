extends SceneTree

# A new player on the CrazyGames build lands in the First Walk on their first
# launch: no film, no menus (grand review, item 8). Only on the portal, only
# on a plain launch, only a new player, and only once.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _fresh(game: Node) -> void:
	game.records = {}
	game.tutorial_done = false
	game.portal_landed = false
	game.level_id = "barri"
	game.quick_start = false
	game.intro_seen = false


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false

	_fresh(game)
	_check(not game.portal_first_launch(false, true), "itch, the Store and desktop keep the film and the menus")
	_check(game.level_id == "barri" and not game.quick_start and not game.intro_seen, "...and nothing changes")

	_fresh(game)
	_check(not game.portal_first_launch(true, false), "a launch with arguments is left alone")

	_fresh(game)
	_check(game.portal_first_launch(true, true), "a new player on the portal lands in gameplay")
	_check(game.level_id == "tutorial", "...in the First Walk")
	_check(game.quick_start, "...started, with no menu in front of it")
	_check(game.intro_seen, "...and no film")
	_check(game.portal_landed, "...and it is remembered")

	game.level_id = "barri"
	game.quick_start = false
	_check(not game.portal_first_launch(true, true), "it happens once, ever")
	_check(game.level_id == "barri", "...the next launch is the title as usual")

	_fresh(game)
	game.tutorial_done = true
	_check(not game.portal_first_launch(true, true), "a player who finished the First Walk gets the title")

	_fresh(game)
	game.records = {"barri": {"bones": 10, "time": 60.0, "perfects": 0, "stars": 1, "goals": [], "style": 0}}
	_check(not game.portal_first_launch(true, true), "a player with a star gets the title")

	_fresh(game)
	game.level_id = "tutorial"
	game.quick_start = true
	game.portal_landed = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	_check(bool(m.tutorial_mode) and bool(m.started) and not bool(m.frozen), "the First Walk is under way on the first frame")
	m.queue_free()
	await process_frame

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_portal_first_launch: OK")
		quit(0)
	else:
		quit(1)
