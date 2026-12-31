extends SceneTree

# A new player's first minute on a phone: the stick is on the screen before a
# thumb is, showing the way up until it has been pulled once; the button a
# lesson asks for is there and lit; and the phone leaves your human be until
# the first lessons have landed.

var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


func _finger(ui: Control, ev: InputEvent) -> void:
	ev.index = 5
	ui._input(ev)


# On a phone a card with the next walk's name covers the wait for it. One tap
# is one reload, and nothing of the card is left on the walk.
func _on_the_way(game: Node) -> void:
	var flow: Script = load("res://hud/menu_flow.gd")
	var prompts: Script = load("res://hud/prompts.gd")
	var was: int = prompts.device
	for touch: bool in [true, false]:
		prompts.device = prompts.TOUCH if touch else prompts.KEYS
		game.level_id = "tutorial"
		game.quick_start = true
		change_scene_to_file("res://main.tscn")
		while current_scene == null or not current_scene.is_node_ready():
			await process_frame
		var old: Node = current_scene
		flow.to_first_walk(old)
		var cards := _cards()
		_check(cards.size() == (1 if touch else 0), "%s: %d card(s) over the wait" % ["touch" if touch else "keys", cards.size()])
		if touch:
			_check(cards[0].level == "barri", "it names the walk ahead")
			flow.to_first_walk(old)
			_check(_cards().size() == 1, "a second tap brings no second card")
		for i in 90:
			await process_frame
		_check(is_instance_valid(current_scene) and current_scene.lvl == "barri" and not current_scene.tutorial_mode, "the walk is there")
		_check(current_scene.started and not current_scene.frozen, "and under way")
		_check(_cards().is_empty(), "with nothing over it")
	prompts.device = was


func _cards() -> Array:
	return root.get_children().filter(func(c: Node) -> bool: return c is CanvasLayer and "gone" in c)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "tutorial"
	game.ask_tutorial = false
	root.size = Vector2i(844, 390)
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	var tut: Script = load("res://systems/tutorial.gd")
	var touch: Script = load("res://hud/touch_controls.gd")
	var scale: Script = load("res://hud/ui_scale.gd")
	m._skip_title()
	var ui: Control = m.touch_ui
	ui.visible = true
	touch.stick_known = false

	for size: String in ["normal", "large"]:
		game.text_size = size
		root.content_scale_factor = scale.factor_for(Vector2(844.0, 390.0), size)
		await process_frame
		await process_frame
		ui._layout()
		var vs: Vector2 = ui.get_viewport_rect().size
		_check(ui._stick_resting(), "%s: the stick rests on the screen" % size)
		var at: Vector2 = ui._rest().center
		var r: float = ui._rest().r
		_check(Rect2(Vector2.ZERO, vs).encloses(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)), "%s: all of it (%s in %s)" % [size, at, vs])
		_check(at.x + r < ui.split_x, "%s: on the side a thumb brings it up" % size)
		for b: Dictionary in ui.buttons.filter(func(x: Dictionary) -> bool: return ui._shown(x)):
			_check(at.distance_to(b.center) > r + float(b.r), "%s: clear of %s" % [size, b.label])
		var vitals := Rect2(m.panel.position, Vector2(m.panel.CARD_W, m.panel.CARD_H))
		_check(not vitals.grow(r).has_point(at), "%s: clear of the vitals" % size)
	_check(touch.show_pull(0.0) == 0.0 and touch.show_pull(touch.STICK_SHOW_S * 0.6) == 1.0, "its knob goes all the way up and comes back")

	# a thumb on it: the resting one goes, and once pulled it stops showing
	var down := InputEventScreenTouch.new()
	down.position = ui._rest().center
	down.pressed = true
	_finger(ui, down)
	_check(not ui._stick_resting(), "one stick at a time")
	_check(not touch.stick_known, "a touch is not a pull")
	var drag := InputEventScreenDrag.new()
	drag.position = down.position + Vector2(0.0, -80.0)
	_finger(ui, drag)
	_check(touch.stick_known and Input.is_action_pressed("move_up"), "pulled up, she walks and it is known")
	var up := InputEventScreenTouch.new()
	up.position = drag.position
	up.pressed = false
	_finger(ui, up)
	_check(ui._stick_resting() and not Input.is_action_pressed("move_up"), "let go, it rests again")

	# nobody walks off while a new player is still finding the stick: both of
	# them stay where the first picture has them
	m.tut_step = 0
	m.tut_set_off = false
	Input.flush_buffered_events()
	var dog_at: Vector2 = m.dog.global_position
	tut.tick(m, 0.0)
	_check(not m.tut_set_off and m.human.tut_hold_y > m.START_Y - 150.0, "your human waits for her first step")
	_check(dog_at.y > m.START_Y - 60.0, "and she has not been towed off")
	Input.action_press("move_up")
	tut.tick(m, 0.0)
	Input.action_release("move_up")
	_check(m.tut_set_off and m.human.tut_hold_y < m.START_Y - 400.0, "one step and they are off")
	tut.tick(m, 0.0)
	_check(m.human.tut_hold_y < m.START_Y - 400.0, "and do not stop when she does")

	# the first time through, a round button comes up with its lesson
	var was_done: bool = game.tutorial_done
	game.tutorial_done = false
	var up_now := func() -> Array:
		return ui.buttons.filter(func(b: Dictionary) -> bool: return ui._shown(b)).map(func(b: Dictionary) -> String: return b.action)
	var round_ones := ["plant", "bark", "pee", "turbo", "hop"]
	for step: Array in [["walk", []], ["hold", ["plant"]], ["pee", ["plant", "pee"]], ["sniff", round_ones]]:
		m.tut_step = tut.index_of(step[0])
		var there: Array = up_now.call()
		for a: String in round_ones:
			_check((a in there) == (a in step[1]), "first time, %s: %s %s" % [step[0], a, "is there" if a in step[1] else "is not there yet"])
	m.tut_step = 0
	game.tutorial_done = true
	_check("hop" in up_now.call(), "played again, they are all there from the start")
	game.tutorial_done = was_done

	# every button a lesson asks for is on the screen to press
	var asked := 0
	for i in tut.step_count():
		m.tut_step = i
		var id := String(tut.step(i).id)
		for a: String in tut.asks(m):
			asked += 1
			_check(ui.buttons.any(func(b: Dictionary) -> bool: return String(b.action) == a and ui._shown(b)), "%s: %s is on the screen" % [id, a])
		if id == "walk":
			_check(tut.asks(m).is_empty(), "walking asks for no button")
		elif id == "poop":
			_check(tut.asks(m) == ["pee"], "POOP is on PEE's button")
		elif id == "dare":
			_check("bark" in tut.asks(m), "a dare is taken with a bark")
	_check(asked >= 8, "the lessons ask for their buttons (%d)" % asked)

	# the phone keeps quiet for the first lessons
	var quiet_until: int = tut.index_of("hold")
	for i in [0, quiet_until]:
		m.tut_step = i
		m.dog.global_position.y = float(m.tut_start_y)
		tut.tick(m, 0.0)
		m.human.state = m.human.HState.WALK
		m.human.halt_t = 0.0
		m.human.correct_t = 0.0
		m.human.telegraph_t = 0.0
		m.human.event_timer = 0.0
		m.human.tut_hold_y = -INF
		m.human._events(0.016)
		_check((float(m.human.telegraph_t) > 0.0) == (i > 0), "lesson %d: %s" % [i, "the phone is back" if i > 0 else "no phone event"])
	m.queue_free()
	await process_frame
	await _on_the_way(game)
	print("test_first_minute: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
