extends SceneTree

# The off-leash space, off the happy path (found playing the First Walk,
# 2026-12-14):
# - your human's temper cools on the bench: parked, they never ran the
#   patience code, so a red ring brought in stayed red the whole visit
# - one visit a walk: leaving, the gate shuts behind them once both are
#   through, and she cannot get back in, held at a closed gate with a word
#   from your human, not walked into an emptied park on the leash
# - the First Walk's "Off the leash." card goes when she leaves the park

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
	root.get_node("Game").level_id = lvl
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


func _frames(n: int) -> void:
	for i in range(n):
		await physics_frame


func _close(m: Node2D) -> void:
	Input.action_release("move_up")
	Input.action_release("move_down")
	m.queue_free()
	await process_frame


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	var keep_level: String = game.level_id
	var T: GDScript = load("res://systems/tutorial.gd")

	# 1. the bench cools them down, on a walk and on the First Walk
	for lvl in ["park", "tutorial"]:
		var m := await _open(lvl)
		m.human.patience = 0.3
		await _frames(300)
		_check(m.human.patience > 0.9, "%s: patience cools on the bench (%.2f after 5 s)" % [lvl, m.human.patience])
		await _close(m)

	# 2. one visit: the gate shuts once both are through, and holds her
	var m := await _open("park")
	_check(m.gate_body == null and m.gate_shut == 0.0, "the gate stands open while they are in the park")
	m.dog.global_position = Vector2(640.0, m.GATE_Y + 60.0)
	await _frames(2)
	_check(String(m.phase) == "home", "walking out through the gate starts the way home")
	_check(m.gate_body == null, "the gate does not shut while your human is still inside")
	m.dog.global_position = Vector2(640.0, m.GATE_Y + 200.0)
	m.human.global_position = Vector2(640.0, m.GATE_Y + 120.0)
	m.leash.resnap()
	await _frames(40)
	_check(m.gate_body != null, "the gate shuts once both are through")
	_check(m.gate_shut >= 1.0, "the leaves have swung to (%.2f)" % m.gate_shut)
	# she runs back at it, hard, with your human beside her
	m.human.global_position = Vector2(560.0, m.GATE_Y + 90.0)
	m.dog.global_position = Vector2(640.0, m.GATE_Y + 90.0)
	m.leash.resnap()
	m.human.bubble.visible = false
	m.gate_say_cd = 0.0
	Input.action_press("move_up")
	Input.action_press("turbo")
	var top := INF
	var said := false
	for i in range(180):
		await physics_frame
		top = minf(top, m.dog.global_position.y)
		said = said or (m.human.bubble.visible and m.human.bubble.text == I18n.t("w_home_is_this_way"))
	Input.action_release("move_up")
	Input.action_release("turbo")
	_check(top > m.GATE_Y, "she cannot get back into the park (got to %.0f, gate at %.0f)" % [top, m.GATE_Y])
	_check(String(m.phase) == "home", "nosing at the gate never reopens the park")
	_check(said, "your human says home is this way")
	await _close(m)

	# 3. the First Walk's last card goes when she leaves the park
	m = await _open("tutorial")
	var park_i := -1
	for i in range(T.STEPS.size()):
		if String(T.STEPS[i].id) == "park":
			park_i = i
	m.tut_step = park_i
	m.tut_card_t = 5.0
	await _frames(2)
	_check(String(T.step(int(m.tut_step)).id) == "park", "the park's card is up in the park")
	m.dog.global_position = Vector2(640.0, m.GATE_Y + 60.0)
	await _frames(4)
	_check(String(m.phase) == "home", "the First Walk heads home through the gate")
	_check(String(T.step(int(m.tut_step)).id) == "", "no \"Off the leash.\" card on the way home")
	_check(not m.finished, "leaving the park does not end the First Walk on the spot")
	await _close(m)

	game.level_id = keep_level
	print("test_yard_once: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
