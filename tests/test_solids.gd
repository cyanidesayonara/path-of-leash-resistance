extends SceneTree

# What is solid is solid to everybody (systems/solids.gd, level_build.gd's
# rope_from_solids and blocker lists), all read off the physics bodies:
#  1. Solids.push_out moves a walker the short way clear of a box and a round
#     post, and leaves one in the open alone
#  2. Solids.step_to walks round a box to the far side, never inside it
#  3. a body gone, or a shape switched off, stops nobody
#  4. every solid of a middling size on the path stops the leash too: each has
#     a rope obstacle in it (El Gòtic's fountain let the strap through while
#     something unseen beside it caught)
#  5. Carmel's gun pits are on the walkers' routes

const LB := "res://world/level_build.gd"

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _walk(id: String) -> Node2D:
	root.get_node("Game").level_id = id
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	await physics_frame
	m.set_physics_process(false)
	m.set_process(false)
	return m


func _solid(m: Node2D, at: Vector2, shape: Shape2D) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = 1
	var cs := CollisionShape2D.new()
	cs.shape = shape
	b.add_child(cs)
	b.position = at
	m.add_child(b)
	return b


func _run() -> void:
	root.get_node("Game").persist = false
	root.get_node("Sfx").muted = true
	var Solids: GDScript = load("res://systems/solids.gd")
	var m: Node2D = await _walk("oldtown")

	# far off the walk, nothing else about
	var c := Vector2(9000.0, -1000.0)
	var box := RectangleShape2D.new()
	box.size = Vector2(60.0, 60.0)
	var bb := _solid(m, c, box)
	var post := CircleShape2D.new()
	post.radius = 20.0
	_solid(m, c + Vector2(400.0, 0.0), post)
	_check(Solids.push_out(m, c + Vector2(25.0, 0.0), 10.0).is_equal_approx(c + Vector2(40.0, 0.0)), "pushed out of the box the short way")
	_check(Solids.push_out(m, c + Vector2(90.0, 0.0), 10.0) == c + Vector2(90.0, 0.0), "in the open nobody is moved")
	var from_post: Vector2 = Solids.push_out(m, c + Vector2(400.0, 12.0), 10.0) - (c + Vector2(400.0, 0.0))
	_check(absf(from_post.length() - 30.0) < 0.1, "pushed clear of the post (%.1f)" % from_post.length())

	var p := c + Vector2(3.0, -90.0)
	var goal := c + Vector2(3.0, 90.0)
	var inside := 0
	for i in range(400):
		p = Solids.step_to(m, p, goal, 1.5, 10.0)
		if Rect2(c - Vector2(30, 30), Vector2(60, 60)).has_point(p):
			inside += 1
	_check(p.distance_to(goal) < 1.0, "walks round the box to the far side (ends %.0f px off)" % p.distance_to(goal))
	_check(inside == 0, "and never through it (%d frames inside)" % inside)

	(bb.get_child(0) as CollisionShape2D).disabled = true
	_check(not Solids.blocked(m, c, 10.0), "a shape switched off stops nobody")
	(bb.get_child(0) as CollisionShape2D).disabled = false
	_check(Solids.blocked(m, c, 10.0), "and does again switched on")
	bb.free()
	_check(not Solids.blocked(m, c, 10.0), "a body gone stops nobody")

	_check(m.fountains.size() > 0, "El Gòtic has its fountain")
	for f: Vector2 in m.fountains:
		var i: int = m.poles.find(f)
		var solid := 0.0
		for b: Node in m.get_children():
			if b is StaticBody2D and b.get_child_count() > 0 and b.get_child(0) is CollisionShape2D \
					and (b.get_child(0) as CollisionShape2D).shape is CircleShape2D and (b.get_child(0) as Node2D).global_position.distance_to(f) < 4.0:
				solid = maxf(solid, (b.get_child(0) as CollisionShape2D).shape.radius)
		_check(i >= 0 and solid > 0.0 and absf(float(m.rope_radii[i]) - solid) < 8.0,
			"the leash meets the fountain at its rim (rope %.0f, solid %.0f)" % [float(m.rope_radii[i]) if i >= 0 else -1.0, solid])
	load("res://systems/pilones_retractils.gd").tick(m, 0.01)
	_unknown(m)
	m.free()
	await process_frame

	m = await _walk("carmel")
	var ids: Array[String] = []
	for bl: Dictionary in m.route_blockers():
		ids.append(String(bl["id"]))
	_check(ids.has("gun_pit_0") and ids.has("gun_pit_2"), "the walkers' routes know the gun pits")
	_unknown(m)
	m.free()
	print("test_solids: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


# every solid on the path the leash was never told of
func _unknown(m: Node2D) -> void:
	var lb: GDScript = load(LB)
	var missed: Array[String] = []
	for b: Node in m.get_children():
		if not (b is StaticBody2D) or (b as StaticBody2D).collision_layer & 1 == 0 or m.ledge_bodies.has(b):
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or cs.disabled or not (cs.shape is RectangleShape2D or cs.shape is CircleShape2D):
				continue
			var r: Rect2 = (b as Node2D).transform * (cs as Node2D).transform * cs.shape.get_rect()
			var e: Vector2 = m.walk_edges(r.get_center().y)
			if minf(r.size.x, r.size.y) < lb.ROPE_SOLID_MIN or maxf(r.size.x, r.size.y) > lb.ROPE_SOLID_MAX \
					or r.get_center().x < e.x or r.get_center().x > e.y:
				continue
			if not lb._rope_knows(m, r):
				missed.append(str(r))
	_check(missed.is_empty(), "%s: the leash knows every solid on the path %s" % [m.lvl, missed])
