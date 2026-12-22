extends SceneTree

# The ground signs (systems/ground_signs.gd): one grammar for what is about to
# happen and where to go. A ring that fills is your human's patience running
# out, a ring that closes is something about to land, chevrons where your human
# is about to bolt, arrows pointing in a spot to go to, a wide circle the
# leash's next length. Each lies on the ground, under the leash, and a dash
# goes where its chevrons pointed. Her mood is a picture (hud/mood_sign.gd).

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
	var GS: GDScript = load("res://systems/ground_signs.gd")
	var Mood: GDScript = load("res://systems/mood.gd")

	# 1. a closing ring closes, from outside the gauge onto it
	var r0: float = GS.closing_radius(26.0, 0.8, 0.8)
	var r1: float = GS.closing_radius(26.0, 0.0, 0.8)
	_check(r0 > 26.0 + 10.0, "a closing ring starts well outside the gauge (%.1f)" % r0)
	_check(is_equal_approx(r1, 26.0), "and lands on it (%.1f)" % r1)
	_check(GS.Z < 5, "signs lie under the leash (z %d)" % GS.Z)

	# 2. three colours, three meanings, told apart
	var cols := [GS.TEMPER_RED, GS.PHONE, GS.HERE]
	for i in range(3):
		for j in range(i):
			var d3 := Vector3(cols[i].r - cols[j].r, cols[i].g - cols[j].g, cols[i].b - cols[j].b).length()
			_check(d3 > 0.35, "sign colours %d and %d are told apart (%.2f)" % [i, j, d3])
	# and a picture for every mood that is on, none for a dog at rest
	var MS: GDScript = load("res://hud/mood_sign.gd")
	for md: int in Mood.M.values():
		var ib := ShapeBatch.new()
		MS.icon(ib, md, Vector2.ZERO, 1.0)
		_check((ib.size() > 0) == (md != Mood.M.HAPPY), "%s has %s" % [Mood.M.keys()[md], "no picture" if md == Mood.M.HAPPY else "its picture"])

	# 3. a dash goes where its chevrons pointed
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	var h = m.human
	for trial in range(6):
		h.pending_bench = false
		h.pending_event = h.HState.DASH
		h._pick_dash()
		var shown: Vector2 = h.pending_dash_at()
		h._fire_event()
		_check(h.state == h.HState.DASH, "trial %d: the dash fires" % trial)
		_check(h.dash_target.distance_to(shown) < 0.5, "trial %d: it bolts where the chevrons pointed" % trial)
		h.state = h.HState.WALK
	_check(h.get_node_or_null("GroundSigns") != null, "your human has a ground node")
	var gn: Node2D = h.get_node("GroundSigns")
	_check(not gn.z_as_relative and gn.z_index < m.leash.z_index, "under the leash (z %d < %d)" % [gn.z_index, m.leash.z_index])

	# 4. what a mood wants, on the ground
	var MW: GDScript = load("res://systems/mood_wiring.gd")
	var d = m.dog
	d.energy = 1.0
	m.mood.reset()
	m.mood.bump(Mood.M.SCARED, 1.0)
	m.mood.tick(0.016)
	d.rotation = 1.0
	d._process(0.016)
	var dg: Node2D = d.get_node_or_null("GroundSigns")
	_check(dg != null and is_equal_approx(dg.rotation, -1.0), "her signs lie flat as she turns")
	var th: Node2D = d.get_node_or_null("Thought")
	_check(th != null and is_equal_approx(th.rotation, -1.0) and th.z_index > 10, "her thought is over her head, upright")
	for pair: Array in [[Mood.M.BARKY, true], [Mood.M.SCARED, true], [Mood.M.TIRED, true], [Mood.M.ZOOMIES, false]]:
		m.mood.reset()
		m.mood.bump(pair[0], 1.0)
		m.mood.tick(0.016)
		_check(m.mood.shows_wants() == pair[1], "%s %s what it wants" % [Mood.M.keys()[pair[0]], "shows" if pair[1] else "needs no sign of"])
	# barky, a chase scores double, but not the chase that made her barky
	m.mood.reset()
	m.mood.tick(0.016)
	var b0: int = m.bones
	m.on_critter_chase(d.global_position, "squirrel")
	_check(m.bones - b0 == 2, "a chase, not yet barky: +2 (%d)" % (m.bones - b0))
	m.mood.bump(Mood.M.BARKY, 0.6)
	m.mood.tick(0.016)
	_check(m.mood.active == Mood.M.BARKY, "chasing makes her barky")
	b0 = m.bones
	m.on_critter_chase(d.global_position, "squirrel")
	_check(m.bones - b0 == 4, "barky, a chase scores double (%d)" % (m.bones - b0))
	# scared, hiding at your human's feet calms her faster than standing off
	var left: Array[float] = []
	for near: bool in [true, false]:
		m.mood.reset()
		m.mood.bump(Mood.M.SCARED, 1.0)
		m.mood.tick(0.016)
		d.global_position = m.human.global_position + Vector2(0.0, 30.0 if near else 300.0)
		_check(MW.hiding(m) == near, "hiding is at their feet (%s)" % near)
		for i in range(60):
			MW._ambient(m, 1.0 / 60.0)
		left.append(float(m.mood.charge[Mood.M.SCARED]))
	_check(left[0] < left[1] - 0.15, "hiding by your human calms her (%.2f vs %.2f)" % [left[0], left[1]])
	# tired, the shade she is shown is shade she would be in
	if not m.trees.is_empty():
		var sh: Array = MW.nearest_shade(m, m.trees[0], 400.0)
		_check(not sh.is_empty() and MW.in_shade(m, sh[1]), "the shade outlined is shade")
	m.free()

	print("test_ground_signs: %d checks, %s" % [checks, "OK" if failures.is_empty() else "%d FAILED" % failures.size()])
	quit(1 if not failures.is_empty() else 0)
