extends SceneTree

# The tutorial's owner holds their ground at a lesson (human.tut_holding,
# main.TUT_BRACE): she can pull ahead as hard as she likes and they stay by
# the lesson, so the pair never overruns the tutorial into the dog park with
# lessons still to do. Once the lesson moves on, they walk on.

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
	seed(1)
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "tutorial"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame

	# the swing lesson: a holding one, out by the lamppost
	var vi: int = m.TutorialSteps.index_of("vault")
	m.tut_step = vi
	var hp: Vector2 = m.tut_hold_point(vi)
	m.human.global_position = Vector2(640, hp.y + 5.0)
	m.dog.global_position = Vector2(640, hp.y - 120.0)
	m.leash.resnap()
	await physics_frame
	# no owner event (a call, a selfie) may stop them mid-test
	m.human.event_timer = 999.0
	# she pulls on ahead, flat out, for six seconds
	Input.action_press("move_up")
	Input.action_press("turbo")
	for i in range(360):
		m.dog.energy = 1.0
		# the brace, not their patience: six seconds of hauling would
		# otherwise end in a correction, a step back by design
		m.human.patience = 1.0
		m.human.event_timer = 999.0
		await physics_frame
	Input.action_release("move_up")
	Input.action_release("turbo")
	var past: float = hp.y - m.human.global_position.y
	_check(past < m.human.TUT_HOLD_SLACK + 25.0,
		"pulled flat out, your human stays by the lesson (%.0f px past their spot)" % past)
	_check(absf(past) < 60.0, "and is still by their spot (%.0f px off it)" % past)

	# the lesson skipped: they walk on to the next
	m.tut_step = vi + 1
	var y0: float = m.human.global_position.y
	for i in range(240):
		# and no phone call or selfie stopping them in the window
		m.human.event_timer = 999.0
		await physics_frame
	_check(m.human.global_position.y < y0 - 60.0, "with the lesson moved on, they walk on")

	# in the practice yard, the leash wound twice round a lamppost and her
	# hauling away from it: nobody whirls while your human is braced, so they
	# lift it off her
	m.tut_step = m.TutorialSteps.index_of("dare")
	var post: Vector2 = m.TutorialSteps.yard_poles(m)[0]
	var hp2: Vector2 = m.tut_hold_point(m.tut_step)
	m.human.global_position = hp2
	m.human.velocity = Vector2.ZERO
	m.dog.global_position = post + Vector2(60.0, 60.0)
	m.leash.resnap()
	await physics_frame
	var a0: float = (m.dog.global_position - post).angle()
	for i in range(100):
		m.dog.global_position = post + Vector2.from_angle(a0 + TAU * 2.0 * i / 100.0) * 40.0
		m.dog.velocity = Vector2.ZERO
		await physics_frame
	var wound: float = absf(m.leash.pole_sweep(post)) / TAU
	_check(m.leash.pole_contacts > 0 and wound > 1.0, "the leash is wound on the lamppost (%.1f turns)" % wound)
	Input.action_press("move_up")
	Input.action_press("move_left")
	var freed := false
	for i in range(240):
		m.human.event_timer = 999.0
		await physics_frame
		freed = freed or m.leash.pole_contacts == 0
	Input.action_release("move_up")
	Input.action_release("move_left")
	_check(freed, "hauling on it, she is let off the post")

	m.free()
	print("test_tutorial_brace: %d checks, %s" % [checks, "OK" if failures.is_empty() else "%d FAILED" % failures.size()])
	quit(1 if not failures.is_empty() else 0)
