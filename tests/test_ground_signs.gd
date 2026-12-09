extends SceneTree

# The ground signs (systems/ground_signs.gd): one grammar for what is about to
# happen to the dog or your human. A ring that fills is something building,
# a ring that closes is something about to land, chevrons where your human
# is about to bolt, a wide circle the leash's next length. Each lies on the
# ground, under the leash, and a dash goes where its chevrons pointed.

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

	# 2. her mood ring: nothing at rest, a brewing mood fills toward taking
	# over, a mood that is on empties as it wears off
	var mood: Node = Mood.new()
	mood.reset()
	_check(mood.sign_mood() == Mood.M.HAPPY, "no ring at rest")
	mood.bump(Mood.M.SCARED, Mood.BREW_SHOW * 0.5)
	mood.tick(0.0)
	_check(mood.sign_mood() == Mood.M.HAPPY, "a flicker of a mood shows nothing")
	mood.bump(Mood.M.SCARED, 0.15)
	mood.tick(0.0)
	_check(mood.sign_mood() == Mood.M.SCARED and mood.active == Mood.M.HAPPY, "a brewing mood shows before it is on")
	var brew: float = mood.sign_fill()
	_check(brew > 0.2 and brew < 1.0, "brewing, the ring is part filled (%.2f)" % brew)
	mood.bump(Mood.M.SCARED, 0.6)
	mood.tick(0.0)
	_check(mood.active == Mood.M.SCARED, "pushed on, the mood takes over")
	var on0: float = mood.sign_fill()
	var last := on0
	var emptied := true
	for k in range(40):
		mood.tick(0.25)
		if mood.active != Mood.M.SCARED:
			break
		if mood.sign_fill() > last + 0.0001:
			emptied = false
		last = mood.sign_fill()
	_check(emptied, "a mood that is on only empties as it wears off")
	_check(last < on0, "it does empty (%.2f -> %.2f)" % [on0, last])
	for a: int in Mood.TINT:
		for b: int in Mood.TINT:
			if a < b:
				var ca: Color = Mood.TINT[a]
				var cb: Color = Mood.TINT[b]
				var d := Vector3(ca.r - cb.r, ca.g - cb.g, ca.b - cb.b).length()
				_check(d > 0.25, "mood colours %s and %s are told apart (%.2f)" % [Mood.M.keys()[a], Mood.M.keys()[b], d])
	for m2: int in Mood.TINT:
		var c: Color = Mood.TINT[m2]
		var o: Color = GS.TEMPER_YELLOW
		_check(Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length() > 0.3, "%s is not your human's temper colour" % Mood.M.keys()[m2])
	mood.free()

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
