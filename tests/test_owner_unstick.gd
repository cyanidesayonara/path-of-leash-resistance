extends SceneTree

# Your human does not get stuck (main.round_pole_dir, human._check_stuck):
#  1. pulled toward a pole the rope is over beside them, the part of the pull
#     aimed into the pole becomes a step round it; a pull away from the pole,
#     or a pole further off, is left alone
#  2. walking into a wide box across the path, they sidestep round it and
#     carry on, instead of pressing against it for ever
#  3. with nothing in the way they never sidestep
#  4. held against a post by the rope, touching nothing on their own slide
#     (La Neteja's chase, whipped dead centre onto a lamppost), they still
#     count as blocked and step round on the dog's side, where the rope
#     leaves the post; with no pole contact, standing over a post rather
#     than against it, or on a slack leash, they do not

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
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	# no owner event (a call, a selfie) may stop them in any part of this
	m.human.event_timer = 999.0
	await physics_frame

	# 1) round the pole, not into it
	var hp: Vector2 = m.human.global_position
	m.leash.static_contacts = 1
	m.leash.human_contact_is_pole = true
	m.leash.human_contact_pole = hp + Vector2(24, 0)
	var into: Vector2 = m.round_pole_dir(Vector2(1, 0))
	_check(absf(into.length() - 1.0) < 0.001, "the redirected pull is still a direction")
	_check(into.dot(Vector2(1, 0)) < 0.01, "a pull into the pole becomes a step round it (%s)" % into)
	var away: Vector2 = m.round_pole_dir(Vector2(-1, 0))
	_check(away.is_equal_approx(Vector2(-1, 0)), "a pull away from the pole is left alone")
	var slant := Vector2(1, 1).normalized()
	var slanted: Vector2 = m.round_pole_dir(slant)
	_check(slanted.dot(Vector2(1, 0)) < 0.01 and slanted.y != 0.0, "a slanting pull keeps going round, never into it")
	m.leash.human_contact_pole = hp + Vector2(120, 0)
	_check(m.round_pole_dir(Vector2(1, 0)).is_equal_approx(Vector2(1, 0)), "a pole further off is left alone")
	m.leash.human_contact_is_pole = false
	m.leash.human_contact_pole = hp + Vector2(24, 0)
	_check(m.round_pole_dir(Vector2(1, 0)).is_equal_approx(Vector2(1, 0)), "furniture is not a pole to step round")
	m.leash.static_contacts = 0

	# 3) nothing in the way: no sidestep (sampled first, before the box)
	# The dog is held at his heel, beside and behind him and clear of his
	# body: one held overlapping him every frame is pushed out and put back
	# every frame, which shoves him about
	var side0 := false
	for i in range(120):
		m.dog.global_position = m.human.global_position + Vector2(24, 30)
		m.dog.velocity = Vector2.ZERO
		m.human.event_timer = 999.0
		await physics_frame
		if m.human.sidestep_t > 0.0:
			side0 = true
	_check(not side0, "with nothing in the way they never sidestep")

	# 2) a wide box straight across their path
	var y0: float = m.human.global_position.y
	var box := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(150, 30)
	cs.shape = rs
	box.add_child(cs)
	m.add_child(box)
	box.global_position = Vector2(m.human.global_position.x, y0 - 60.0)
	var sidestepped := false
	var past_at := -1
	for i in range(420):
		m.dog.global_position = m.human.global_position + Vector2(24, 30)
		m.dog.velocity = Vector2.ZERO
		# no phone call or selfie stopping them short of the box's far side
		m.human.event_timer = 999.0
		await physics_frame
		if m.human.sidestep_t > 0.0:
			sidestepped = true
		if past_at < 0 and m.human.global_position.y < y0 - 110.0:
			past_at = i
	# a weave that already carries them round it needs no sidestep
	_check(sidestepped or (past_at >= 0 and past_at < 240),
		"walking into the box, they sidestep or are round it within 4 s (past at frame %d)" % past_at)
	_check(m.human.global_position.y < y0 - 110.0,
		"and get past it (%.0f px on, the box's far side is 75 px on)" % (y0 - m.human.global_position.y))
	box.queue_free()

	# 4) pinned by the rope against a post just below them. _check_stuck runs
	# by hand inside one frame, so nothing else moves: a walk_intent far above
	# their real speed is meaning to walk and getting nowhere
	var h: CharacterBody2D = m.human
	# the rope taut: the dog's end of it is hauling on them
	var rest0: float = m.leash.rest_len
	m.leash.rest_len = m.leash.used_length() / 1.2
	for dog_dx: float in [60.0, -60.0]:
		var pole: Vector2 = h.global_position + Vector2(0, 24)
		m.dog.global_position = pole + Vector2(dog_dx, 200)
		m.leash.human_contact_is_pole = true
		m.leash.human_contact_pole = pole
		h.sidestep_t = 0.0
		h.sidestep_keep_t = 0.0
		h.stuck_t = 0.0
		h.walk_intent = Vector2(0, 2000)
		for i in range(30):
			if h.sidestep_t <= 0.0:
				h._check_stuck(1.0 / 60.0, Vector2.DOWN, h.global_position.x)
		_check(h.sidestep_t > 0.0, "pinned at a post with the dog at dx %d, they step round" % int(dog_dx))
		_check(signf(h.sidestep_dir.x) == signf(dog_dx),
			"round the dog's side of the post (dog dx %d, step %s)" % [int(dog_dx), str(h.sidestep_dir)])
	# standing right over a post (one nobody bumps into) is no pin
	m.leash.human_contact_pole = h.global_position + Vector2(0, 6)
	h.sidestep_t = 0.0
	h.stuck_t = 0.0
	h.pin_mem_t = 0.0
	for i in range(30):
		h._check_stuck(1.0 / 60.0, Vector2.DOWN, h.global_position.x)
	_check(h.sidestep_t <= 0.0, "standing over a post, not against it: no sidestep")
	# and a slack leash pins nobody
	m.leash.rest_len = rest0 * 4.0
	m.leash.human_contact_pole = h.global_position + Vector2(0, 24)
	h.stuck_t = 0.0
	h.pin_mem_t = 0.0
	for i in range(30):
		h._check_stuck(1.0 / 60.0, Vector2.DOWN, h.global_position.x)
	_check(h.sidestep_t <= 0.0, "against a post on a slack leash: no sidestep")
	m.leash.rest_len = rest0
	m.leash.human_contact_is_pole = false
	m.leash.human_contact_pole = Vector2(INF, INF)
	h.sidestep_t = 0.0
	h.stuck_t = 0.0
	h.pin_mem_t = 0.0
	h.walk_intent = Vector2(0, 2000)
	for i in range(30):
		h._check_stuck(1.0 / 60.0, Vector2.DOWN, h.global_position.x)
	_check(h.sidestep_t <= 0.0, "no rope on a post and nothing touched: no sidestep")

	m.free()
	print("test_owner_unstick: %d checks, %s" % [checks, "OK" if failures.is_empty() else "%d FAILED" % failures.size()])
	quit(1 if not failures.is_empty() else 0)
