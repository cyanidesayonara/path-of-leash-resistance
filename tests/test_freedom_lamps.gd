extends SceneTree

# main.freedom_side_lamps, the shared lamps a walk's night_lights hook hangs
# down both sides of its off-leash area: a pair at each fraction asked for,
# inset from the area's edges, each a wall lamp to the light layer.

const Surfaces := preload("res://world/surfaces.gd")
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
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	var r: Rect2 = m._freedom_rect()
	var fracs: Array[float] = [0.25, 0.6]
	var lamps: Array[Vector3] = m.freedom_side_lamps(fracs, 30.0, 140.0)
	_check(lamps.size() == 4, "a pair for each fraction (%d)" % lamps.size())
	_check(lamps[0] == Vector3(r.position.x + 30.0, r.position.y + r.size.y * 0.25, 140.0), "the first is on the west side, a quarter down")
	_check(lamps[1] == Vector3(r.end.x - 30.0, r.position.y + r.size.y * 0.25, 140.0), "its pair is on the east side")
	_check(lamps[3].y == r.position.y + r.size.y * 0.6, "the second pair is at its own fraction")
	var wall := true
	for l: Vector3 in lamps:
		wall = wall and l.z < m.NIGHT_LAMP_R and r.has_point(Vector2(l.x, l.y))
	_check(wall, "each is a wall lamp inside the off-leash area")
	_check(m.freedom_side_lamps([] as Array[float], 0.0, 100.0).is_empty(), "no fractions, no lamps")
	# no square, yard or dog park is left dark, and no lamp hangs over water
	for id: String in ["street", "gracia", "espanya", "forum", "port"]:
		m.queue_free()
		await process_frame
		game.level_id = id
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		var yard: Rect2 = m._freedom_rect()
		var mid: float = yard.get_center().x
		var up := 0
		var wet := 0
		for l: Vector3 in m.night_lights():
			if l.y < yard.end.y - 60.0:
				up += 1
				if int(m.surface_at(Vector2(l.x + signf(mid - l.x) * 24.0, l.y))) == Surfaces.S.WATER:
					wet += 1
		_check(up >= 2, "%s: its off-leash area has lamps (%d)" % [id, up])
		_check(wet == 0, "%s: none of them over water" % id)
	m.queue_free()
	await process_frame
	# a wall lamp hangs on a wall: the seafronts, the woods and the parks have
	# none, and theirs floated over the promenade
	for id: String in ["beach", "llevant", "trail", "montjuic", "rain"]:
		game.level_id = id
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		var loose: Array[Vector2] = []
		for l: Vector3 in m.street_night_lights():
			if l.z < m.NIGHT_LAMP_R:
				var q := PhysicsShapeQueryParameters2D.new()
				var c := CircleShape2D.new()
				c.radius = 24.0
				q.shape = c
				q.transform = Transform2D(0.0, Vector2(l.x, l.y))
				q.collision_mask = 1
				q.exclude = [m.dog.get_rid(), m.human.get_rid()]
				if m.get_world_2d().direct_space_state.intersect_shape(q).is_empty():
					loose.append(Vector2(l.x, l.y))
		_check(loose.is_empty(), "%s: no wall lamp without a wall %s" % [id, loose])
		if id == "beach":
			_check(m.street_night_lights().size() >= 8, "the seafront's palms are lit instead")
		m.queue_free()
		await process_frame
	print("%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_freedom_lamps: OK")
		quit(0)
	else:
		quit(1)
