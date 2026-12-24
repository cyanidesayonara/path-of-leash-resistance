extends SceneTree

# El Parc is its own park (docs/LEVEL_DESIGN.md): the path opens out round the
# lake, which stands in the middle as an island with a shore to walk on either
# side; the owner keeps to the east shore; the flowerbed edging is a grind
# rail, and so are the path's own edges where it bends; the bandstand's posts
# are solid; the bronze dog can be marked; the sandpit takes prints.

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
	var LevelBuild: GDScript = load("res://world/level_build.gd")
	var game: Node = root.get_node("Game")
	game.level_id = "park"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	var lake: Rect2 = LevelBuild.PARK_LAKE
	var ly: float = lake.get_center().y
	var e: Vector2 = m.walk_edges(ly)
	var W: int = m.Surfaces.S.WATER
	_check(m.surface_at(lake.get_center()) == W, "the lake is water")
	_check(m.surface_at(Vector2((e.x + lake.position.x) * 0.5, ly)) != W, "there is a west shore to walk")
	_check(m.surface_at(Vector2((e.y + lake.end.x) * 0.5, ly)) != W, "and an east shore")

	# the owner keeps to the east shore past the lake
	var human: CharacterBody2D = m.human
	var east := true
	for y in [lake.end.y + 40.0, ly, lake.position.y - 40.0]:
		human.global_position = Vector2(lake.end.x + 60.0, y)
		human.velocity = Vector2.ZERO
		for f in range(900):
			m.elapsed += 1.0 / 30.0
			human._walk(1.0 / 30.0)
			human.global_position.y = y
			east = east and human.global_position.x > lake.end.x + 10.0
	_check(east, "the owner's weave keeps to the east shore past the lake")
	# approaching from the south, the owner is already over before the water
	human.global_position = Vector2(m.walk_cx, lake.end.y + 420.0)
	human.velocity = Vector2.ZERO
	for f in range(600):
		m.elapsed += 1.0 / 30.0
		human._walk(1.0 / 30.0)
		if human.global_position.y < lake.end.y:
			break
	_check(human.global_position.x > lake.end.x, "walking up to the lake, the owner has crossed to the east shore by the water (x %.0f)" % human.global_position.x)

	# the lake's shore holds a leash that goes round it, and lets go of one
	# that lies across the water, till none of it does
	var shore: Vector2i = m.shore_poles
	var c: Vector2 = lake.get_center()
	var on_ring := shore.y - shore.x == 36
	for i in range(shore.x, shore.y):
		on_ring = on_ring and absf(((m.poles[i] - c) / (lake.size * 0.49)).length() - 1.0) < 0.01
	_check(on_ring, "the shore's points are where main says")
	var P: GDScript = load("res://systems/parc.gd")
	var south := Vector2(c.x, lake.end.y + 60.0)
	human.global_position = south + Vector2(60.0, 0.0)
	m.dog.global_position = south
	m.leash.setup(m.dog, human, m.poles, m.LEASH_LENGTH)
	P.tick_shore(m)
	_check(m.leash.let_go == Vector2i.ZERO, "both on the shore, it holds")
	m.dog.global_position = Vector2(c.x, lake.end.y - 60.0)
	m.leash.resnap()
	P.tick_shore(m)
	_check(m.leash.let_go == shore, "she swims, and it lets go")
	for i in range(30):
		m.leash.tick(1.0 / 60.0)
	_check(m.leash.pole_contacts == 0, "nothing in the water catches the leash (%d)" % m.leash.pole_contacts)
	m.dog.global_position = Vector2(lake.position.x - 40.0, c.y)
	human.global_position = Vector2(lake.end.x + 40.0, c.y)
	m.leash.resnap()
	P.tick_shore(m)
	_check(m.leash.let_go == shore, "both out but the leash across, it stays let go")
	m.dog.global_position = south
	human.global_position = south + Vector2(60.0, 0.0)
	m.leash.resnap()
	P.tick_shore(m)
	_check(m.leash.let_go == Vector2i.ZERO, "and holds again once it is clear")

	# grindables: each flowerbed's clipped hedge edging, both long sides
	_check(m.rails.size() == LevelBuild.PARK_BEDS.size() * 2, "every flowerbed's edging is grindable")
	var hedges := true
	for r: Dictionary in m.rails:
		hedges = hedges and String(r["name"]) == "HEDGE RUN"
	_check(hedges, "and grinding it is a hedge run")

	# the bandstand's posts are solid
	var dog: CharacterBody2D = m.dog
	dog.collision_mask = 1
	var bs: Vector2 = LevelBuild.PARK_BANDSTAND
	var post: Vector2 = LevelBuild.bandstand_posts()[0]
	var out_dir: Vector2 = (post - bs).normalized()
	dog.global_position = post + out_dir * 40.0
	for i in range(40):
		dog.velocity = -out_dir * 500.0
		dog.move_and_slide()
	_check(dog.global_position.distance_to(post) > 16.0, "a bandstand post stops the dog")

	# the bronze dog is markable, and not counted as off the path
	var statue: Array = m.hydrants.filter(func(h: Dictionary) -> bool: return String(h.get("kind", "")) == "statue")
	_check(statue.size() == 1, "the bronze dog's plinth is a spot to mark")

	# the sandpit takes prints
	var sp: Vector2 = LevelBuild.PARK_PLAYGROUND.get_center() + Vector2(-28.0, 40.0)
	_check(m._takes_prints(sp), "the sandpit takes prints")
	_check(not m._takes_prints(Vector2(m.walk_cx, -1200.0)), "the gravel path does not")

	# past the gate the dog park is lawn across its whole width, the path's
	# line included; the gravel path below the gate is still gravel
	_check(m.surface_at(Vector2(640.0, m.GATE_Y - 300.0)) == m.Surfaces.S.GRASS, "the dog park's middle handles as grass")
	_check(m.surface_at(Vector2(640.0, m.GATE_Y + 200.0)) == m.Surfaces.S.PAVEMENT, "the path below the gate handles as gravel")

	# after dark the park's own lamps give the light, and nothing else does
	# (the dog park past the gate has its own, test_freedom_lamps)
	var lights: Array[Vector3] = m.night_lights().filter(func(l: Vector3) -> bool: return l.y > m.GATE_Y)
	_check(lights.size() == LevelBuild.PARK_LAMPS.size(), "one light per park lamp (%d)" % lights.size())
	var at_lamps := true
	for l: Vector3 in lights:
		var near := false
		for lp: Vector2 in LevelBuild.PARK_LAMPS:
			near = near or Vector2(l.x, l.y).distance_to(lp) < 12.0
		at_lamps = at_lamps and near
	_check(at_lamps, "every light stands at a park lamp")

	# the papereras are emptied: no bin bags heaped on the gravel
	var sacks := 0
	for ch: Node in m.get_children():
		if "kind" in ch and ch.get_script() == load("res://entities/cone.gd") and String(ch.kind) == "sack":
			sacks += 1
	_check(sacks == 0, "no bin bags lie about the park (%d)" % sacks)
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_parc: OK")
		quit(0)
	else:
		quit(1)
