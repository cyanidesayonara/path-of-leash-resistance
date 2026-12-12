extends SceneTree

# An open manhole trips your human (a crack, a fall, out of the hole) and its
# cover goes back on. On the first walks (main.GENTLE_HOLE_WALKS, through Les
# Obres) every hole does only that (second grand review, finding 1); later a
# walk forgives the first and a second ends it. A cellar hatch counts the
# same. The dog's brink is unchanged.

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
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "rain"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	_check(m.manholes.size() >= 2, "El Diluvi has two open manholes or more (%d)" % m.manholes.size())
	var a: Vector2 = m.manholes[0]
	var b: Vector2 = m.manholes[1]
	var human: CharacterBody2D = m.human
	m.dog.global_position = a + Vector2(0, 200)
	m.auto_walk = false
	m.phone_hp = 3

	human.global_position = a + Vector2(4, 4)
	m._hazards(1.0 / 60.0)
	_check(not m.frozen, "the first manhole does not end the walk")
	_check(m.phone_hp == 2, "...it cracks the phone")
	_check(human.is_fallen(), "...and your human falls")
	_check(human.global_position.distance_to(a) >= 28.0, "...back out of the hole")
	_check(m.holes_tripped.has(a), "...and its cover goes back on")

	human.state = human.HState.WALK
	human.global_position = a
	m._hazards(1.0 / 60.0)
	_check(not m.frozen and m.phone_hp == 2, "a covered manhole is safe to walk over")

	human.state = human.HState.WALK
	human.global_position = b
	m._hazards(1.0 / 60.0)
	_check(not m.frozen, "on an early walk a second manhole only trips your human too")
	_check(m.phone_hp == 1 and human.is_fallen(), "...with a crack and a fall")
	var third: Vector2 = m.manholes[2] if m.manholes.size() > 2 else a
	m.holes_tripped.clear()
	human.state = human.HState.WALK
	human.iframes = 0.0
	human.global_position = third
	m._hazards(1.0 / 60.0)
	_check(not m.frozen and m.phone_hp == 1 and human.is_fallen(), "...and a hole never takes the phone's last bar there")

	# a later walk forgives only the first
	m.lvl = game.LEVELS[m.GENTLE_HOLE_WALKS]
	m.holes_tripped.clear()
	m.phone_hp = 3
	human.state = human.HState.WALK
	human.global_position = a + Vector2(4, 4)
	m._hazards(1.0 / 60.0)
	_check(not m.frozen and m.phone_hp == 2, "a later walk forgives the first manhole")
	human.state = human.HState.WALK
	human.global_position = b
	m._hazards(1.0 / 60.0)
	_check(m.frozen, "...and a second ends the walk")
	_check(m.phone_hp == 2, "...without another crack")

	m.queue_free()
	await process_frame

	# a cellar hatch on the street forgives the same way, and counts as the one
	game.level_id = "street"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	human = m.human
	m.auto_walk = false
	m.phone_hp = 3
	_check(not m.cellars.is_empty() and not m.manholes.is_empty(), "the street has cellar hatches and manholes")
	var c: Rect2 = m.cellars[0]
	m.dog.global_position = c.get_center() + Vector2(0, 300)
	human.global_position = c.get_center()
	m._hazards(1.0 / 60.0)
	_check(not m.frozen and m.phone_hp == 2, "the first cellar hatch trips your human")
	_check(not c.has_point(human.global_position), "...out of the hatch")
	human.state = human.HState.WALK
	human.global_position = c.get_center()
	m._hazards(1.0 / 60.0)
	_check(not m.frozen, "a shut hatch is safe to walk over")
	human.global_position = m.manholes[0]
	m._hazards(1.0 / 60.0)
	_check(not m.frozen, "on La Rambla a manhole after a hatch still only trips")
	_check(m.manholes.size() + m.cellars.size() <= 3, "La Rambla has three holes at most (%d)" % (m.manholes.size() + m.cellars.size()))
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_manhole_trip: OK")
		quit(0)
	else:
		quit(1)
