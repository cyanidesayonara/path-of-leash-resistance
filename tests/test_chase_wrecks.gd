extends SceneTree

# Wrecks left behind by plowing chase threats (systems/chase_wrecks.gd):
# - wrecking an obstacle records it in m.wrecked, disables its StaticBody2D
#   so it stops being solid, and ticks its fall animation to 1.0
# - on La Neteja (sweeper) and El Besos (flood), advancing the threat over
#   obstacles populates m.wrecked and clears their collision layers.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		printerr("FAIL: ", what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var ChaseWrecks: GDScript = load("res://systems/chase_wrecks.gd")
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true

	# --- pure unit check on La Neteja ---
	game.level_id = "neteja"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	m.set_physics_process(false)
	m.set_process(false)

	var pole_bl := {}
	for bl: Dictionary in m.bypasser_blockers:
		if String(bl.get("id", "")) == "pole_0":
			pole_bl = bl
			break
	_check(not pole_bl.is_empty(), "neteja has pole_0 in bypasser_blockers")
	_check(m.blocker_bodies.has("pole_0") and m.blocker_bodies["pole_0"].collision_layer != 0,
		"pole_0 starts solid")
	_check(ChaseWrecks.wreck(m, pole_bl, Vector2(0.4, 1.0)), "wrecking pole_0 succeeds once")
	_check(not ChaseWrecks.wreck(m, pole_bl, Vector2(0.4, 1.0)), "wrecking pole_0 twice is a no-op")
	_check(m.wrecked.has("pole_0"), "pole_0 is recorded in m.wrecked")
	_check(m.blocker_bodies["pole_0"].collision_layer == 0, "pole_0 stops being solid")
	ChaseWrecks.tick(m, 1.0)
	_check(is_equal_approx(float(m.wrecked["pole_0"]["t"]), 1.0), "ChaseWrecks.tick settles fall to 1.0")

	# --- a toppled lamp is gone at once: head, pool of light and all ---
	var lamp := -1
	for i in range(m.deco_pole_count):
		if m.is_lamppost(i) and not m.wrecked.has("pole_%d" % i):
			lamp = i
	var at: Vector2 = m.poles[lamp]
	var shines := func() -> bool:
		return m.night_lights().any(func(l: Vector3) -> bool: return Vector2(l.x, l.y).distance_to(at) < 21.0)
	var lights: int = m.night_lights().size()
	_check(shines.call(), "a lamppost has its pool of light")
	var canopy: Node2D = null
	for c: Node in m.get_children():
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("canopylayer.gd"):
			canopy = c
	canopy._physics_process(0.0)
	var key: Array = canopy._sky_key.duplicate()
	for bl: Dictionary in m.bypasser_blockers:
		if String(bl.get("id", "")) == "pole_%d" % lamp:
			ChaseWrecks.wreck(m, bl, Vector2.DOWN)
	canopy._physics_process(0.0)
	_check(canopy._sky_key != key, "its head comes down without waiting for the camera")
	_check(not shines.call(), "and its light goes out with it")
	_check(m.night_lights().size() == lights - 1, "and no other lamp comes or goes (%d, was %d)" % [m.night_lights().size(), lights])

	# --- put down on top of a post, it does not stand up through the cab ---
	var under := -1
	for i in range(m.deco_pole_count):
		if m.is_lamppost(i) and not m.wrecked.has("pole_%d" % i) and absf(m.poles[i].x - m.walk_cx) < 60.0:
			under = i
	_check(under >= 0, "neteja has a post in the middle of the street")
	m.dog.global_position = Vector2(m.walk_cx, m.poles[under].y + 170.0 + 650.0)
	load("res://systems/home_chase.gd").begin(m)
	_check(m.chase_sweeper.body_rect().has_point(m.poles[under]), "the sweeper is put down on it")
	_check(m.wrecked.has("pole_%d" % under), "and the post is down")
	m.chase_sweeper.free()
	m.chase_sweeper = null
	m.chase_active = false

	# --- live sweeper on La Neteja ---
	var Sweeper: GDScript = load("res://entities/sweeper.gd")
	var sw = Sweeper.new()
	root.add_child(sw)
	sw.setup(m, m.GATE_Y + 200.0, m.walk_cx, m.walk_half, 140.0)
	for f in range(60 * 30):
		sw.advance(1.0 / 60.0, 300.0, 0.0)
	_check(m.wrecked.size() >= 3, "sweeper wrecks light obstacles along the street (%d)" % m.wrecked.size())
	var still_solid := 0
	for wid: String in m.wrecked.keys():
		if m.blocker_bodies.has(wid) and m.blocker_bodies[wid].collision_layer != 0:
			still_solid += 1
	_check(still_solid == 0, "no wrecked obstacle on neteja remains solid (%d)" % still_solid)
	m.queue_free()
	await process_frame

	# --- live flood on El Besos ---
	game.level_id = "besos"
	var mb: Node2D = load("res://main.tscn").instantiate()
	root.add_child(mb)
	if not mb.is_node_ready():
		await mb.ready
	for k in range(3):
		await physics_frame
	mb._skip_title()
	await physics_frame
	mb.set_physics_process(false)
	mb.set_process(false)

	var Flood: GDScript = load("res://entities/flood.gd")
	var fl = Flood.new()
	root.add_child(fl)
	fl.setup(mb, mb.GATE_Y + 200.0, mb.walk_cx, mb.walk_half, 128.0)
	for f in range(60 * 30):
		fl.advance(1.0 / 60.0, 300.0, 0.0)
	_check(mb.wrecked.size() >= 5, "flood wrecks light obstacles along the walk (%d)" % mb.wrecked.size())
	var besos_solid := 0
	for wid: String in mb.wrecked.keys():
		if mb.blocker_bodies.has(wid) and mb.blocker_bodies[wid].collision_layer != 0:
			besos_solid += 1
	_check(besos_solid == 0, "no wrecked obstacle on besos remains solid (%d)" % besos_solid)
	mb.queue_free()
	await process_frame

	if failures.is_empty():
		print("test_chase_wrecks: %d checks, OK" % checks)
		quit(0)
	else:
		print("test_chase_wrecks: %d checks, %d FAILED" % [checks, failures.size()])
		quit(1)
