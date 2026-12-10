extends SceneTree

# A walk forgives your human one open manhole (grand review, item 8): the
# first they step in trips them (a crack, a fall, out of the hole) and its
# cover goes back on; a second ends the walk. A cellar hatch counts the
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

	human.global_position = b
	m._hazards(1.0 / 60.0)
	_check(m.frozen, "a second manhole ends the walk")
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
	_check(m.frozen, "after a hatch, a manhole ends the walk")
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_manhole_trip: OK")
		quit(0)
	else:
		quit(1)
