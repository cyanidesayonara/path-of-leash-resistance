extends SceneTree

# The key cap over what she can grab (hud/context_prompt.gd): over the tug
# dog's rope when she is near it, gone with BUTTON PROMPTS off, gone once she
# has the rope, and no longer shown once a kind has been done twice.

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
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "park"
	var CP: GDScript = load("res://hud/context_prompt.gd")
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
	for k in range(5):
		await physics_frame
	var fd: Node2D = m.tug_dog
	_check(is_instance_valid(fd) and fd.rope, "the park has a dog with a rope")
	if is_instance_valid(fd):
		var stand := func(gap: float) -> void:
			fd.set_physics_process(false)
			# straight out past the rope's end, whichever way he happens to
			# face: from his side of it she is beside the rope, not short of it
			m.dog.facing = (fd.mouth_point() - fd.rope_end()).normalized()
			m.dog.global_position = fd.rope_end() - m.dog.facing * (22.0 + gap)
		stand.call(400.0)
		_check(CP.choose(m).is_empty(), "nothing shows far from the rope")
		stand.call(40.0)
		var p: Dictionary = CP.choose(m)
		_check(String(p.get("kind", "")) == "tug" and not bool(p.reach), "near the rope: TUG, dimmed (%s)" % str(p))
		stand.call(10.0)
		p = CP.choose(m)
		_check(String(p.get("kind", "")) == "tug" and bool(p.reach), "in reach: TUG, full (%s)" % str(p))
		game.button_prompts = false
		_check(CP.choose(m).is_empty(), "BUTTON PROMPTS off hides it")
		game.button_prompts = true
		m.dog_carrying = true
		_check(CP.choose(m).is_empty(), "nothing shows while her mouth is full")
		m.dog_carrying = false
		CP.used["tug"] = CP.LEARNED
		_check(CP.choose(m).is_empty(), "a kind done twice is no longer shown")
		CP.used.clear()
		# her thought bubble leaves the prompt readable, wherever she takes the
		# rope from: the word stood across the picture
		var MS: GDScript = load("res://hud/mood_sign.gd")
		var cp: Node2D = null
		for n: Node in m.get_children():
			if n.get_script() == CP:
				cp = n
		for a in range(12):
			m.dog.facing = Vector2.from_angle(TAU * float(a) / 12.0)
			m.dog.global_position = fd.rope_end() - m.dog.facing * 32.0
			cp._process(0.0)
			var at: Vector2 = m.dog.global_position
			var mine := Rect2(at + MS.aside(at) + MS.AT - MS.ROOM, MS.ROOM * 2.0)
			_check(MS.prompt_box.has_area() and not mine.grow(-0.1).intersects(MS.prompt_box), "from %d degrees the bubble is off the prompt" % (a * 30))
		stand.call(400.0)
		cp._process(0.0)
		_check(MS.aside(m.dog.global_position) == Vector2.ZERO, "with nothing to press it stays over her")
	m.queue_free()
	await process_frame
	print("test_context_prompt: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
