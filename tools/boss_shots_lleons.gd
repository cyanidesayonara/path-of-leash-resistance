extends SceneTree

# BOSS SHOTS, ELS LLEONS: photograph each beat of El Port's twin bronze lions
# (systems/boss_lleons.gd) without playing up to it: the wake, prowl, pincer,
# roar, double rush, head-bump stun, last stand on the plinths, sat and
# content. Each beat puts the pair where it happens and forces their state,
# then lets the real walk run for a moment before the photograph.
#
#   godot --path . --rendering-method gl_compatibility --script res://tools/boss_shots_lleons.gd -- --out=C:/tmp/lleons

var m: Node2D
var out_dir := "user://boss_shots_lleons"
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
	game.level_id = "port"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = false
	var BL: GDScript = load("res://systems/boss_lleons.gd")
	var b = m.lleons
	b.film_shown = true
	b.win_film_shown = true

	# the wake: dog past WAKE_Y, human held at HOLD_Y
	_place(Vector2(640, BL.WAKE_Y - 60.0), Vector2(640, BL.HOLD_Y + 60.0))
	await _frames(4)
	b.transition_to(BL.State.AWAKEN)
	await _shot("wake_open", 0.7)
	await _shot("wake_down", 1.8)

	# prowl + pincer
	_place(Vector2(640, -4320.0), Vector2(640, BL.HOLD_Y))
	b.lion_a.pos = BL.PLINTH_L + Vector2(20.0, 60.0)
	b.lion_b.pos = BL.PLINTH_R + Vector2(-20.0, 60.0)
	b.transition_to(BL.State.PROWL)
	await _shot("prowl", 0.5)
	b._start_pincer()
	await _shot("pincer_warn", 0.45)
	await _shot("pincer_strike", 0.65)

	# roar
	_place(Vector2(640, -4280.0), Vector2(640, BL.HOLD_Y))
	b._start_roar()
	await _shot("roar_warn", 0.45)
	await _shot("roar_blast", 0.65)

	# phase 2 double rush + stunned head bump
	b.hp = BL.MAX_HP * 0.4
	b.phase = 2
	_place(Vector2(640, -4350.0), Vector2(640, BL.HOLD_Y))
	b._start_rush()
	await _shot("rush_warn", 0.5)
	_place(Vector2(640, -4240.0), Vector2(640, BL.HOLD_Y))
	await _shot("rush_charge", 0.8)
	b._trigger_head_bump()
	await _shot("stunned", 0.6)

	# part 3: last stand on plinths, sat, content
	b.hp = 0.0
	b.lion_a.pos = BL.PLINTH_L
	b.lion_b.pos = BL.PLINTH_R
	b.transition_to(BL.State.STAND)
	_place(BL.PLINTH_L + Vector2(40.0, 80.0), Vector2(640, BL.HOLD_Y))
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
