extends SceneTree

# BOSS SHOTS, LA LLEONA: photograph each beat of Girona's statue boss
# (systems/boss_lleona.gd) without playing up to it: wake, stalk, rake,
# ripple, enrage, bound, gaze, spent, last stand on her column, sat and
# content. Each beat puts the pair where it happens and forces her state,
# then lets the real walk run for a moment before the photograph.
#
#   godot --path . --rendering-method gl_compatibility --script res://tools/boss_shots_lleona.gd -- --out=C:/tmp/lleona-before

var m: Node2D
var out_dir := "user://boss_shots_lleona"
var n := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "girona"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = false
	var BL: GDScript = load("res://systems/boss_lleona.gd")
	var b = m.lleona
	b.film_shown = true
	b.win_film_shown = true

	# the wake: dog past WAKE_Y, human held at HOLD_Y
	_place(Vector2(640, BL.WAKE_Y - 60.0), Vector2(640, BL.HOLD_Y + 60.0))
	await _frames(4)
	b.transition_to(BL.State.AWAKEN)
	await _shot("wake_open", 1.2)
	await _shot("wake_down", 1.5)

	# stalk, rake, ripple
	b.card_t = -1.0
	_place(Vector2(640, -3300.0), Vector2(640, BL.HOLD_Y))
	b.pos = Vector2(640, -3470.0)
	b.face_dir = Vector2.DOWN
	b.transition_to(BL.State.STALK)
	await _shot("stalk", 0.5)
	b.transition_to(BL.State.RAKE)
	await _shot("rake_warn", 0.45)
	await _shot("rake_strike", 0.5)
	b.pos = Vector2(540, -3520.0)
	_place(Vector2(540, -3300.0), Vector2(640, BL.HOLD_Y))
	b.transition_to(BL.State.RIPPLE)
	await _shot("ripple_warn", 0.45)
	await _shot("ripple_go", 0.7)

	# phase 2: enrage, bound, gaze, spent
	b.hp = BL.MAX_HP * 0.45
	b.phase = 2
	b.enraged = true
	_place(Vector2(640, -3240.0), Vector2(640, BL.HOLD_Y))
	b.transition_to(BL.State.ENRAGE)
	await _shot("enrage", 0.65)
	b.pos = Vector2(640, -3460.0)
	b.transition_to(BL.State.BOUND)
	await _shot("bound", 0.35)
	b.pos = BL.PERCHES[1]
	_place(Vector2(640, -3250.0), Vector2(640, BL.HOLD_Y))
	b.transition_to(BL.State.GAZE_WARN)
	await _shot("gaze_warn", 0.45)
	await _shot("gaze_sweep", 0.9)
	b.pos = Vector2(640, -3450.0)
	b.face_dir = Vector2.DOWN
	_place(Vector2(640, -3320.0), Vector2(640, BL.HOLD_Y))
	b.transition_to(BL.State.SPENT)
	await _shot("spent", 0.5)

	# part 3: last stand on her column, sat, content
	b.hp = 0.0
	b.pos = BL.COLUMN
	b.face_dir = Vector2.DOWN
	b.transition_to(BL.State.STAND)
	_place(BL.COLUMN + Vector2(60.0, 90.0), Vector2(640, BL.HOLD_Y))
	await _shot("last_stand", 0.7)
	b.transition_to(BL.State.SAT)
	await _shot("sat", 0.6)
	b.transition_to(BL.State.CONTENT)
	await _shot("content", 0.8)

	print("BOSS SHOTS done: %d in %s" % [n, out_dir])
	quit(0)


func _place(dog_at: Vector2, human_at: Vector2) -> void:
	m.dog.global_position = dog_at
	m.dog.velocity = Vector2.ZERO
	m.human.global_position = human_at
	m.human.velocity = Vector2.ZERO
	m.leash.resnap()


func _frames(k: int) -> void:
	for i in range(k):
		await process_frame


func _shot(label: String, secs: float) -> void:
	var stop := Time.get_ticks_msec() + int(secs * 1000.0)
	while Time.get_ticks_msec() < stop:
		await process_frame
	await RenderingServer.frame_post_draw
	n += 1
	var path := "%s/%02d_%s.png" % [out_dir, n, label]
	root.get_viewport().get_texture().get_image().save_png(path)
	print("BOSS SHOTS %s" % path)
