extends SceneTree
# She goes round the people of a walk's live events, not through them
# (main._part_from_people): run at the florist, the skater, the shopkeeper and
# the fisherman, she never ends a frame inside them, and a boop still reaches.

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _run() -> void:
	var game := root.get_node("Game")
	game.persist = false
	game.quick_start = true
	root.get_node("Sfx").muted = true
	for id: String in ["street", "angels", "rain", "port"]:
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		for i in range(4):
			await physics_frame
		m._skip_title()
		var who: Array[Vector2] = m.event_people()
		_check(who.size() == 1, "%s: its event person is there to be met (%d)" % [id, who.size()])
		if who.is_empty():
			m.free()
			continue
		var at := who[0]
		var nearest := INF
		for way: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2(signf(at.x - 640.0), 0.0)]:
			m.dog.global_position = at - way * 40.0
			m.dog.velocity = way * 200.0
			for i in range(24):
				m.dog.move_and_collide(way * 3.0)
				m._part_from_people()
				nearest = minf(nearest, (m.dog.global_position as Vector2).distance_to(at))
		_check(nearest > 9.0, "%s: she does not get inside them (%.1f px)" % [id, nearest])
		_check(m.PERSON_REACH < 26.0, "a boop still reaches")
		m.free()
	print("test_event_people: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
