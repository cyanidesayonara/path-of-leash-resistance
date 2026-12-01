extends SceneTree

# BOSS SHOTS, EL DRAC: photograph each beat of El Mosaic's boss
# (systems/boss_drac.gd) without playing up to it: the wake, a tail whip, the
# fountain jet, the enrage and a slither through the hypostyle hall, a stun,
# the last stand on the fountain, the wobble, the slide and the content end.
# Each beat puts the pair where it happens and forces his state, then lets
# the real walk run for a moment before the photograph. Films are off.
#
#   godot --path . --rendering-method gl_compatibility --script res://tools/boss_shots_drac.gd -- --out=C:/tmp/drac

var m: Node2D
var out_dir := "user://boss_shots_drac"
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
	game.level_id = "guell"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = false
	var BD: GDScript = load("res://systems/boss_drac.gd")
	var d = m.drac
	d.film_shown = true
	d.win_film_shown = true

	# the wake: the dog up the stair past WAKE_Y, your human held below
	_place(Vector2(600, BD.WAKE_Y - 30.0), Vector2(640, BD.HOLD_Y + 160.0))
	await _frames(4)
	d.transition_to(BD.State.AWAKEN)
	await _shot("wake_open", 0.6)
	await _shot("wake_card", 0.9)
	await _shot("wake_down", 1.1)

	# part one, on the stair: a tail whip with her behind him, then the jet
	d.pos = Vector2(640, -1000)
	d.face_dir = Vector2.DOWN
	d.update_leg_positions()
	_place(Vector2(660, -1130), Vector2(640, -780))
	d.transition_to(BD.State.TAIL_WHIP)
	await _shot("tail_warn", 0.45)
	await _shot("tail_strike", 0.4)
	d.pos = Vector2(640, -1000)
	d.face_dir = Vector2.DOWN
	d.update_leg_positions()
	_place(Vector2(640, -820), Vector2(600, -640))
	d.transition_to(BD.State.JET)
	await _shot("jet_warn", 0.5)
	await _shot("jet", 0.45)

	# part two, in the hall: the enrage, a slither, a stun
	d.hp = BD.MAX_HP * 0.5
	d.phase = 2
	d.pos = Vector2(640, -1900)
	d.face_dir = Vector2.DOWN
	d.update_leg_positions()
	_place(Vector2(640, -1720), Vector2(640, -1560))
	d.transition_to(BD.State.PROWL)
	await _shot("enrage", 0.8)
	d.pos = Vector2(640, -2100)
	d.face_dir = Vector2.DOWN
	d.update_leg_positions()
	d.transition_to(BD.State.SLITHER)
	await _shot("slither", 0.7)
	await _shot("slither_late", 0.7)
	d.transition_to(BD.State.STUNNED)
	await _shot("stunned", 0.6)

	# part three, back on the fountain: wobble, slide, boop
	d.hp = 0.0
	d.transition_to(BD.State.STAND)
	_place(BD.PLINTH + Vector2(-130, 140), Vector2(640, BD.HOLD_Y))
	await _shot("last_stand", 0.8)
	d.transition_to(BD.State.WRAPPED)
	await _shot("wobble", 0.7)
	d.transition_to(BD.State.SLIDE)
	await _shot("slide", 0.6)
	d.transition_to(BD.State.CONTENT)
	await _shot("content", 1.2)
	await _shot("content_late", 1.2)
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
