extends SceneTree
# The off-leash games on a phone: whatever is thrown comes down where she can
# take it, the banner stays with fetch while the fetch round is on, a long
# shout lands on the screen, and your human is pointed at while they are off it
# and waiting for what she carries.

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _open(lvl: String) -> Node2D:
	root.get_node("Game").level_id = lvl
	seed(7)
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	m.dog.global_position = Vector2(640.0, m.GATE_Y - 260.0)
	m.human.global_position = Vector2(640.0, m.GATE_Y - 120.0)
	m.leash.resnap()
	m._enter_freedom()
	m.urge_y = -INF
	await physics_frame
	await physics_frame
	return m


# whether she fits somewhere within `reach` of a spot
func _reachable(m: Node2D, at: Vector2, reach: float) -> bool:
	var disc := CircleShape2D.new()
	disc.radius = 10.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = disc
	q.collision_mask = 1
	q.exclude = [m.dog.get_rid(), m.human.get_rid()]
	for k in range(17):
		var off := Vector2.ZERO if k == 0 else Vector2.from_angle(float(k) * TAU / 16.0) * reach
		q.transform = Transform2D(0.0, at + off)
		if m.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty():
			return true
	return false


func _run() -> void:
	root.size = Vector2i(844, 390)
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var Disc: GDScript = load("res://entities/frisbee.gd")
	var Games: GDScript = load("res://systems/freedom_games.gd")
	var Wants: GDScript = load("res://systems/mood_wiring.gd")
	# La Platja ends in a hotel, La Cremada in the Dimoni's float, Santa
	# Llúcia and Sant Pau in stalls and beds
	for lvl: String in ["beach", "cremada", "llucia", "santpau"]:
		var m: Node2D = await _open(lvl)
		var f: Node2D = Disc.new()
		m.add_child(f)
		f.set_physics_process(false)
		f.setup(m, m.dog, m.human, m._freedom_rect(), 5)
		var lost := 0
		for i in range(300):
			f.streak = i % 4
			f.global_position = m.human.global_position
			f._throw()
			if not _reachable(m, f.to, f.PICK_R - 4.0):
				lost += 1
		_check(lost == 0, "%s: every frisbee comes down where she can take it (%d did not)" % [lvl, lost])
		m.dog_carrying = true
		m.ball.set_physics_process(false)
		lost = 0
		for i in range(120):
			m.ball._throw()
			for k in range(200):
				m.ball._physics_process(1.0 / 60.0)
				if m.ball.state == m.ball.State.RESTING:
					break
			if not _reachable(m, m.ball.global_position, 24.0):
				lost += 1
		_check(lost == 0, "%s: and every ball (%d did not)" % [lvl, lost])
		m.dog_carrying = false
		m.free()
		await process_frame

	# the banner is fetch's until the round is done
	var s: Node2D = await _open("llevant")
	s.dog.global_position.x = s.beach_shore_x(s.dog.global_position.y) + 60.0
	_check(Games.banner(s) == "", "by the sea, the round's own banner shows (%s)" % Games.banner(s))
	s.romp_done = true
	_check(Games.banner(s) != "", "and the waves' once fetch is over")

	# a long shout lands on the screen, and is where it says it is
	s.touch_ui.visible = true
	s.feed.lines.clear()
	s.feed.say("PIGEONS! CREEP UP SLOWLY AND THEN BARK AT THEM", 0)
	var vs: Vector2 = s.feed.get_viewport_rect().size
	for r: Rect2 in s.feed.ink_rects(vs):
		_check(r.position.x >= 0.0 and r.end.x <= vs.x, "the shout is on the screen as it lands (%s of %s)" % [r, vs])

	# your human pointed at, only while they are off the screen and wanted
	_check(Wants.bring_to(s).x == INF, "nothing in her mouth, nobody to point at")
	s.ball.state = s.ball.State.CARRIED
	s.dog_carrying = true
	s.ball.set_physics_process(false)
	s.set_physics_process(false)
	var seen: Transform2D = root.get_canvas_transform().affine_inverse()
	s.human.global_position = seen * Vector2(vs * 0.5)
	_check(Wants.bring_to(s).x == INF, "your human in sight needs no pointing at")
	s.human.global_position = seen * Vector2(vs.x * 0.5, vs.y + 200.0)
	_check(Wants.bring_to(s) == s.human.global_position, "off the screen, they are pointed at")
	s.free()

	# two bars in the vitals never share a name
	var T: Dictionary = load("res://hud/i18n.gd").T
	for lang: String in ["en", "ca", "es"]:
		_check(T["vitals_zoomies"][lang] != T["mood_zoomies"][lang], "%s: the zoomies and being wild have a name each" % lang)
	print("test_freedom_by_touch: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
