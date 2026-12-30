extends SceneTree

# The off-leash games in a real level: the course is laid with nothing
# standing on its lane, a run through it scores and sets the best time, the
# rope dog's end starts a tug that moves both dogs, the frisbee comes out once
# fetch is done (after the ball is back) and pays more for an air catch, and
# everything is cleared when the walk turns for home. Nothing is saved.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _open(lvl: String) -> Node2D:
	var game = root.get_node("Game")
	game.persist = false
	game.agility_best = 0.0
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.dog.global_position = Vector2(640.0, m.GATE_Y - 300.0)
	m.human.global_position = Vector2(640.0, m.GATE_Y - 60.0)
	m.leash.resnap()
	m._enter_freedom()
	await physics_frame
	return m


func _close(m: Node2D) -> void:
	m.queue_free()
	await process_frame


func _run() -> void:
	var game = root.get_node("Game")
	# the agility course stands only in El Barri; the other spaces have none,
	# and say nothing about one
	var FG: GDScript = load("res://systems/freedom_games.gd")
	for lvl: String in ["park", "beach", "guell", "site", "market"]:
		var mo: Node2D = await _open(lvl)
		_check(mo.agility == null, "%s: no agility course" % lvl)
		var said := false
		for h: String in FG.hints(mo):
			said = said or h.contains("AGILITY")
		_check(not said, "%s: the hints do not mention agility" % lvl)
		mo.freedom_games_tick(1.0 / 60.0)
		await _close(mo)
	for lvl: String in ["barri"]:
		var m: Node2D = await _open(lvl)
		_check(m.agility != null, "%s: the agility course is there" % lvl)
		if m.agility == null:
			await _close(m)
			continue
		var lane: Rect2 = m.agility.lane_rect()
		var blocked := 0
		for pp in m.park_props:
			if lane.has_point(pp.pos):
				blocked += 1
		for tr: Vector2 in m.trees:
			if lane.grow(-8.0).has_point(tr):
				blocked += 1
		_check(blocked == 0, "%s: nothing stands on the agility lane (%d)" % [lvl, blocked])
		_check(m.games_ground != null and m.games_ground.visible, "%s: the course is drawn" % lvl)
		await _close(m)

	var m: Node2D = await _open("barri")
	# a normal Hop in the off-leash space keeps its visual lift arc across FreedomGames.tick
	m.hop_t = 0.0
	m.dog.air_dur = 0.34
	m.dog.air_t = 0.17
	m.dog.hop = 13.0
	m.freedom_games_tick(1.0 / 60.0)
	_check(m.dog.hop > 10.0, "FreedomGames.tick preserves a normal Hop arc (got %.2f)" % m.dog.hop)
	m.dog.air_t = 0.0
	m.freedom_games_tick(1.0 / 60.0)
	_check(m.dog.hop == 0.0, "and clears hop height once landed (got %.2f)" % m.dog.hop)
	# the rope dog spawns anywhere in the park. This run teleports along the
	# lane, and grabbing her there starts a tug the later check then inherits,
	# with nothing in Millie's mouth. Hold her off the lane until that tug.
	_isolate_tug(m, m.tug_dog)
	if m.tug_dog != null:
		m.tug_dog.global_position = Vector2(140.0, m.freedom_lo + 40.0)
	# --- a run along the lane, the dog steered by hand
	var ag: AgilityCourse = m.agility
	var bones0: int = m.bones
	m.dog.global_position = Vector2(ag.x0 - 40.0, ag.ly)
	m.agility_prev = m.dog.global_position
	var x := ag.x0 - 40.0
	var weave_k := 0
	while x < ag.x1 + 30.0:
		x += 5.0
		var y := ag.ly
		for p: Dictionary in ag.parts:
			if int(p["kind"]) == AgilityCourse.E.WEAVE and absf(x - float(p["x"])) < 14.0:
				y = ag.ly + float(p["side"]) * 16.0
		m.dog.global_position = Vector2(x, y)
		m.freedom_games_tick(1.0 / 60.0)
		if m.dog.hop > 0.0:
			weave_k += 1
		# on the table: sit tight for the count
		var tp: Dictionary = {}
		for p: Dictionary in ag.parts:
			if int(p["kind"]) == AgilityCourse.E.TABLE:
				tp = p
		if not tp.is_empty() and absf(x - float(tp["x"])) < 2.5 and not tp["done"]:
			m.dog.planted = true
			for i in range(int(AgilityCourse.TABLE_S * 60.0) + 6):
				m.freedom_games_tick(1.0 / 60.0)
			m.dog.planted = false
	_check(m.agility_runs == 1, "a run along the course finishes it")
	_check(game.agility_best > 0.0, "the run sets the best time")
	_check(m.bones > bones0, "the run scores")
	_check(weave_k > 0, "she hops over the jumps")

	# --- the rope: grab the free end, and both dogs move with the tug
	var fd: Node2D = m.tug_dog
	_check(fd != null and fd.rope, "one free dog has the rope")
	if fd != null:
		_isolate_tug(m, fd)
		fd.global_position = Vector2(640.0, m.GATE_Y - 250.0)
		fd.face = Vector2.RIGHT
		m.dog.facing = Vector2.LEFT
		m.dog.global_position = fd.rope_end() - m.dog.facing * 22.0
		m.freedom_games_tick(1.0 / 60.0)
		_check(m.tug == null, "walking near the rope does not auto-start a tug")
		Input.action_press("pickup")
		m.freedom_games_tick(1.0 / 60.0)
		Input.action_release("pickup")
		_check(m.tug != null, "pressing Grab at the rope's end starts a tug")
		var fd0: Vector2 = fd.global_position
		for i in range(30):
			m.freedom_games_tick(1.0 / 60.0)
		_check(fd.global_position.distance_to(fd0) > 2.0, "the other dog hauls during the tug")
		_check(m.dog_carrying, "her mouth is full while she tugs")
		for i in range(int(60.0 * (RopeTug.TIME_OUT + 2.0))):
			if m.tug == null:
				break
			m.freedom_games_tick(1.0 / 60.0)
		_check(m.tug == null, "a tug always ends")
		# as it is played: one direction held down, on the grass
		m.rope_carry_t = 0.0
		m.dog_carrying = false
		fd.rope = true
		m.dog.global_position = Vector2(700.0, m.GATE_Y - 280.0)
		fd.global_position = Vector2(634.0, m.GATE_Y - 280.0)
		# the park's trees stand somewhere new each time: none in the tug's lane
		# (one there slows a win to 11 s, which is not what this measures)
		for off: float in [-24.0, 0.0, 24.0]:
			for _k in range(6):
				var hit: KinematicCollision2D = m.dog.move_and_collide(Vector2.ZERO, true)
				m.dog.global_position.y += off
				if hit == null:
					hit = m.dog.move_and_collide(Vector2(240.0, 0.0), true)
				m.dog.global_position.y -= off
				if hit == null:
					break
				(hit.get_collider() as CollisionObject2D).collision_layer = 0
		m.tug = RopeTug.new(m.dog.global_position, fd.global_position)
		m.tug_prev = m.dog.global_position
		m.tug_phase_was = m.tug.phase
		m.dog_carrying = true
		fd.state = fd.S.TUG
		var won0: int = m.tugs_won
		var held := 0.0
		m.dog.input_dir = Vector2.RIGHT
		while m.tug != null and held < RopeTug.TIME_OUT:
			held += 1.0 / 60.0
			m.freedom_games_tick(1.0 / 60.0)
		m.dog.input_dir = Vector2.ZERO
		_check(m.tugs_won == won0 + 1 and held < 11.0, "holding one way wins a tug (%.1f s)" % held)

	# --- the frisbee after fetch, not while the ball is in her mouth
	m.rope_carry_t = 0.0
	m.dog_carrying = false
	m.romp_done = true
	m.ball.state = m.ball.State.CARRIED
	m.freedom_games_tick(1.0 / 60.0)
	_check(not is_instance_valid(m.frisbee), "no frisbee while the ball is in her mouth")
	m.ball.state = m.ball.State.RESTING
	m.freedom_games_tick(1.0 / 60.0)
	_check(is_instance_valid(m.frisbee) and not is_instance_valid(m.ball), "the frisbee replaces the ball after fetch")
	var b1: int = m.bones
	m.on_frisbee_caught(true)
	var air: int = m.bones - b1
	b1 = m.bones
	m.on_frisbee_caught(false)
	_check(air > m.bones - b1, "an air catch pays more than one off the ground")
	# a streak pays more each catch, and a leap more again
	m.frisbee.streak = 1
	m.frisbee.leapt = false
	b1 = m.bones
	m.on_frisbee_caught(true)
	var one: int = m.bones - b1
	m.frisbee.streak = 3
	b1 = m.bones
	m.on_frisbee_caught(true)
	var three: int = m.bones - b1
	m.frisbee.leapt = true
	b1 = m.bones
	m.on_frisbee_caught(true)
	var leap: int = m.bones - b1
	_check(three > one, "a streak of air catches pays more (%d vs %d)" % [three, one])
	_check(leap > three, "a leap catch pays more again (%d vs %d)" % [leap, three])
	_check(m.frisbee.THROWS == 5, "five throws")

	# --- home clears it all
	m.dog.global_position = Vector2(640.0, m.GATE_Y + 60.0)
	m._enter_home()
	await process_frame
	_check(m.tug == null and not is_instance_valid(m.frisbee) and not m.games_ground.visible,
		"the games are cleared for the walk home")
	await _close(m)

	# --- the autowalk never gets the rope or the frisbee
	var m2: Node2D = await _open("park")
	m2.auto_walk = true
	m2._enter_freedom()
	m2.romp_done = true
	if is_instance_valid(m2.ball):
		m2.ball.queue_free()
	m2.freedom_games_tick(1.0 / 60.0)
	_check(m2.tug_dog == null and not is_instance_valid(m2.frisbee), "the autowalk gets no rope and no frisbee")
	await _close(m2)

	print("test_freedom_games_live: %d checks, %s" % [checks, "OK" if failures.is_empty() else "%d FAILED" % failures.size()])
	quit(1 if not failures.is_empty() else 0)


# Same isolation as test_rope_tug_backing.gd. The ball stays in the tree: the
# frisbee check below still reads it. It is only stopped and moved aside, so a
# return cannot clear her mouth during the tug.
func _isolate_tug(m: Node2D, fd: Node2D) -> void:
	m.tug = null
	m.dog_carrying = false
	m.dog.face_lock = Vector2.ZERO
	m.rope_carry_t = 0.0
	_park_toy(m.ball)
	_park_toy(m.npc_ball)
	if is_instance_valid(m.frisbee):
		m.frisbee.queue_free()
		m.frisbee = null
	var spot := Vector2(90.0, m.freedom_lo + 24.0)
	for other in m.get_tree().get_nodes_in_group("freedogs"):
		if other == fd:
			continue
		var od := other as Node2D
		od.global_position = spot
		od.set_physics_process(false)
		spot.x += 36.0
	if is_instance_valid(m.rival):
		m.rival.set_physics_process(false)
		m.rival.global_position = Vector2(90.0, m.GATE_Y - 36.0)
	var box := Rect2(Vector2(120.0, m.GATE_Y - 520.0), Vector2(1080.0, 460.0)).grow(40.0)
	for child in m.get_children():
		if child is StaticBody2D and box.has_point((child as Node2D).global_position):
			(child as Node2D).global_position = Vector2(-400.0, m.GATE_Y)


func _park_toy(toy: Node) -> void:
	if not is_instance_valid(toy):
		return
	var body := toy as Node2D
	body.set_physics_process(false)
	if body.get("state") != null:
		body.state = body.State.RESTING
	body.global_position = Vector2(-400.0, 0.0)
