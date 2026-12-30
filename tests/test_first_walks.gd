extends SceneTree

# A new player's first walks bring things in one at a time (Game.OPENS_AFTER):
# no moods on the first, no dares until the third, and everything for a player
# with walks behind them, in free play, and for tests and tools.

var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	_check(game.has_opened("moods") and game.has_opened("dares"), "everything is on for a tool")
	game.records = {}
	game.free_play = false
	_check(game.walks_finished() == 0, "a new player has finished none")
	game.records = {"barri": {"bones": 12, "time": 90.0}}
	_check(game.walks_finished() == 1, "and then one")
	game.free_play = true
	_check(game.walks_finished() >= 2, "free play opens everything")
	game.free_play = false

	for n in [0, 1, 2]:
		game.first_walks = n
		game.level_id = "barri"
		game.quick_start = true
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for _i in range(5):
			await physics_frame
		m.mood.bump(1, 1.0)
		var charged := 0.0
		for k in m.mood.charge:
			charged = maxf(charged, float(m.mood.charge[k]))
		_check((charged > 0.0) == (n >= 1), "walk %d: moods %s" % [n + 1, "on" if n >= 1 else "off"])
		# nobody asks "Want a dare?" where none can be taken
		for c: Node2D in get_nodes_in_group("challengers"):
			_check(c.speech().is_empty() == (n < 2), "walk %d: the dare-giver %s" % [n + 1, "talks" if n >= 2 else "says nothing"])
			m.phase = "home"
			_check(c.speech().is_empty(), "walk %d: nor on the way home" % (n + 1))
			m.phase = "out"
		m.start_challenge(null, 3, 10.0)
		_check(bool(m.challenge.showing()) == (n >= 2), "walk %d: dares %s" % [n + 1, "on" if n >= 2 else "off"])
		m.queue_free()
		await process_frame
	print("test_first_walks: ", "OK" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
