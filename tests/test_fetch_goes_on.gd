extends SceneTree

# Fetch off the leash never leaves her jaws stuck: a neighbor who packs up
# while she has their ball waits for it rather than have it vanish out of her
# mouth, and however a held ball goes, she can take the next thing. (It went
# with her still "carrying" it, and no ball, frisbee or rope could be grabbed
# for the rest of the visit.)

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", what)


# the ball at rest well away from its thrower, and the button on it
func _grab(m: Node2D, b: Node2D) -> bool:
	if not is_instance_valid(b):
		return false
	b.state = b.State.RESTING
	b.vel = Vector2.ZERO
	b.global_position = b.thrower.global_position + Vector2(0.0, -150.0)
	m.dog.velocity = Vector2.ZERO
	m.dog.global_position = b.global_position
	Input.action_press("pickup")
	for _i in range(3):
		await physics_frame
	Input.action_release("pickup")
	return is_instance_valid(b) and b.is_carried()


func _bring(m: Node2D, to: Node2D) -> void:
	# (the ball rides 22 px ahead of her)
	m.dog.global_position = to.global_position + Vector2(0.0, 12.0)
	for _i in range(3):
		await physics_frame


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "park"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for _i in range(3):
		await physics_frame
	m._skip_title()
	m.dog.global_position = Vector2(640.0, m.GATE_Y - 300.0)
	m.human.global_position = Vector2(640.0, m.GATE_Y - 60.0)
	m.leash.resnap()
	m._enter_freedom()
	await physics_frame
	_check(m.phase == "freedom", "off the leash")
	# the dog with the rope sits this part out: near it, Grab is for the rope
	var fd: Node2D = m.tug_dog
	_check(is_instance_valid(fd) and fd.rope, "a dog in the park has the rope")
	fd.rope = false

	# three fetches for her own human, through the button
	for n in range(3):
		_check(await _grab(m, m.ball), "fetch %d: Grab takes the ball" % (n + 1))
		await _bring(m, m.human)
	_check(int(m.romp_catches) == 3 and not m.dog_carrying, "three back, and her mouth is free")

	# a neighbor's ball, and they decide to go while she has it
	var pair: Node2D = m._build_park_pair("departure")
	_check(pair != null, "a pair in the park")
	m.add_child(pair)
	pair.park_stay_t = 60.0
	for _i in range(3):
		await physics_frame
	_check(is_instance_valid(m.npc_ball), "a neighbor throws one too")
	var theirs: Node2D = m.npc_ball_pair
	_check(await _grab(m, m.npc_ball), "and she takes it")
	theirs.pair_state = theirs.PairState.RECALLING
	for _i in range(5):
		await physics_frame
	_check(is_instance_valid(m.npc_ball) and m.npc_ball.is_carried(), "they are off, and it is still in her mouth")
	await _bring(m, theirs.npc_owner)
	_check(not m.dog_carrying, "she can bring it back to them, and take the next thing")

	# held when its thrower goes altogether: her mouth is free again
	var b2: Node2D = load("res://entities/ball.gd").new()
	m.add_child(b2)
	b2.setup(m, m.dog, m.human, m.freedom_lo, m.GATE_Y - 30.0)
	b2.state = b2.State.CARRIED
	m.dog_carrying = true
	m.dog.held = b2
	b2.queue_free()
	for _i in range(3):
		await physics_frame
	_check(not m.dog_carrying and m.dog.held == null, "a held ball that goes leaves her jaws free")

	# what her nose is on, or lies against her side, is in reach: Grab takes it
	# and the prompt says so, whichever way she came at it
	var CP: GDScript = load("res://hud/context_prompt.gd")
	var FG: GDScript = load("res://systems/freedom_games.gd")
	CP.used.clear()
	for b3 in [m.ball, m.npc_ball, m.frisbee]:
		if is_instance_valid(b3):
			b3.queue_free()
	await physics_frame
	m.ball = null
	m.frisbee_done = true
	var disc: Node2D = load("res://entities/frisbee.gd").new()
	m.add_child(disc)
	disc.setup(m, m.dog, m.human, m._freedom_rect(), 7)
	m.frisbee = disc
	for off: Vector2 in [Vector2(0.0, 0.0), Vector2(26.0, 0.0), Vector2(38.0, 0.0), Vector2(0.0, 24.0), Vector2(0.0, -24.0), Vector2(-20.0, 0.0)]:
		m.dog_carrying = false
		m.dog.velocity = Vector2.ZERO
		m.dog.facing = Vector2.RIGHT
		disc.state = disc.State.LANDED
		disc.global_position = m.dog.global_position + off
		var pick: Dictionary = CP.choose(m)
		_check(String(pick.get("kind", "")) == "frisbee" and bool(pick.get("reach", false)), "the prompt is up for a frisbee at %s" % off)
		Input.action_press("pickup")
		await physics_frame
		await physics_frame
		Input.action_release("pickup")
		_check(disc.is_carried(), "and Grab takes it")
	disc.queue_free()
	await physics_frame
	m.frisbee = null
	m.dog_carrying = false
	m.dog.held = null

	# the rope: anywhere along it, nose to nose with the dog who holds it too
	fd.rope = true
	fd.set_physics_process(false)
	# on open grass: beside a tree she is pushed off what she is put on
	fd.global_position = Vector2(706.0, m.GATE_Y - 300.0)
	fd.face = Vector2.LEFT
	for gap: float in [66.0, 50.0, 36.0, 26.0]:
		m.dog.global_position = fd.global_position - Vector2(gap, 0.0)
		m.dog.facing = Vector2.RIGHT
		_check(FG.rope_gap(m, fd) < FG.GRAB_R * 1.35, "the rope is in reach %d px from its dog" % int(gap))
	m.dog.global_position = fd.global_position + Vector2(-140.0, 0.0)
	_check(FG.rope_gap(m, fd) > FG.GRAB_R * 1.35, "and not from across the grass")

	# with a ball in her mouth (one is snatched off the bounce, no press) the
	# rope is still hers to take: the ball is put down for it
	var b4: Node2D = load("res://entities/ball.gd").new()
	m.add_child(b4)
	b4.setup(m, m.dog, m.human, m.freedom_lo, m.GATE_Y - 30.0)
	m.ball = b4
	b4.state = b4.State.CARRIED
	m.dog_carrying = true
	m.dog.velocity = Vector2.ZERO
	m.dog.global_position = fd.global_position - Vector2(60.0, 0.0)
	m.dog.facing = Vector2.RIGHT
	await physics_frame
	await physics_frame
	CP.used.clear()
	var tugp: Dictionary = CP.choose(m)
	_check(String(tugp.get("kind", "")) == "tug" and bool(tugp.reach), "the rope's prompt is up with a ball in her mouth")
	Input.action_press("pickup")
	await physics_frame
	await physics_frame
	Input.action_release("pickup")
	_check(m.tug != null and not b4.is_carried(), "and Grab puts the ball down and takes the rope")
	FG._end_tug(m, "")
	m.dog_carrying = false

	# a ball under her nose beside the rope: one press, however long it is
	# held, takes the ball and does not trade it for the rope
	# (your human well away, or the ball is home as soon as she has it)
	m.human.global_position = fd.global_position + Vector2(0.0, 240.0)
	b4.state = b4.State.RESTING
	b4.vel = Vector2.ZERO
	m.dog.velocity = Vector2.ZERO
	m.dog.global_position = fd.global_position - Vector2(66.0, 0.0)
	m.dog.facing = Vector2.RIGHT
	fd.rope = true
	b4.global_position = m.dog.mouth_point()
	var stood: Vector2 = m.dog.global_position
	_check(FG.rope_gap(m, fd) < FG.GRAB_R * 1.35, "the rope is in reach too")
	Input.action_press("pickup")
	for _i in range(20):
		await physics_frame
	Input.action_release("pickup")
	_check(m.dog.global_position.distance_to(stood) < 2.0, "she stands on clear ground")
	_check(m.tug == null and b4.is_carried(), "Grab takes the ball under her nose, not the rope beside it")

	m.queue_free()
	await process_frame
	print("test_fetch_goes_on: ", "OK" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
