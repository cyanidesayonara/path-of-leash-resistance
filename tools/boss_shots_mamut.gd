extends SceneTree

# BOSS SHOTS, EL MAMUT: photograph each beat of La Ciutadella's boss
# (systems/boss_mamut.gd) without playing up to it: the wake, a swipe, a
# stomp, the enrage, a charge, a splash, the spray, the last stand on the
# plinth, the wobble, sitting down and the fountain. Each beat puts the pair
# where it happens and forces his state, then lets the real walk run for a
# moment before the photograph. Films are off (--no-films is implied).
#
#   godot --path . --rendering-method gl_compatibility --script res://tools/boss_shots_mamut.gd -- --out=C:/tmp/mamut

var m: Node2D
var out_dir := "user://boss_shots_mamut"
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
	game.level_id = "ciutadella"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = false
	var BM: GDScript = load("res://systems/boss_mamut.gd")
	var mm = m.mamut
	mm.film_shown = true
	mm.win_film_shown = true

	# the wake: the dog past WAKE_Y, your human held short of him
	_place(Vector2(700, BM.WAKE_Y - 60.0), Vector2(700, BM.HOLD_Y + 160.0))
	await _frames(4)
	mm.transition_to(BM.State.AWAKEN)
	await _shot("wake_ear", 0.5)
	await _shot("wake_trumpet", 0.7)
	await _shot("wake_step", 1.0)

	# part one: a trunk swipe with her in front, then a stomp beside him
	mm.pos = Vector2(640, -2700)
	mm.face_dir = Vector2.DOWN
	mm.update_leg_positions()
	mm.swipe_cd = 99.0
	mm.stomp_cd = 99.0
	_place(Vector2(640, -2540), Vector2(620, -2380))
	mm.transition_to(BM.State.SWIPE)
	await _shot("swipe_warn", 0.45)
	await _shot("swipe_strike", 0.5)
	mm.pos = Vector2(640, -2700)
	mm.update_leg_positions()
	_place(Vector2(760, -2690), Vector2(760, -2500))
	mm.transition_to(BM.State.STOMP)
	await _shot("stomp_warn", 0.5)
	await _shot("stomp_ring", 0.6)

	# part two: the enrage, a charge toward the lake, the splash and the spray
	mm.hp = BM.MAX_HP * 0.5
	mm.phase = 2
	mm.pos = Vector2(600, -2750)
	mm.update_leg_positions()
	_place(Vector2(820, -2760), Vector2(640, -2480))
	mm.transition_to(BM.State.PROWL)
	await _shot("enrage", 0.8)
	mm.pos = Vector2(600, -2750)
	mm.update_leg_positions()
	mm.charge_cd = 99.0
	_place(Vector2(900, -2760), Vector2(660, -2480))
	mm.transition_to(BM.State.CHARGE_WARN)
	await _shot("charge_warn", 0.6)
	await _shot("charge_run", 0.7)
	mm.stun_splash = true
	mm.pos = Vector2(BM.SHORE_X + 40.0, -2760)
	mm.update_leg_positions()
	mm.transition_to(BM.State.STUNNED)
	await _shot("splash", 0.5)
	mm.transition_to(BM.State.SPRAY)
	await _shot("spray_warn", 0.5)
	await _shot("spray", 0.6)

	# part three: back on his plinth, the wobble, sat down, the fountain
	mm.hp = 0.0
	mm.transition_to(BM.State.STAND)
	_place(BM.PLINTH + Vector2(-150, 120), Vector2(700, BM.HOLD_Y))
	await _shot("last_stand", 0.8)
	mm.transition_to(BM.State.WRAPPED)
	await _shot("wobble", 0.7)
	mm.transition_to(BM.State.SAT)
	await _shot("sat", 0.6)
	m.dog.global_position = mm.trunk_tip() + Vector2(30, 20)
	mm.on_bark_action(mm.trunk_tip())
	if mm.state != BM.State.CONTENT:
		mm.transition_to(BM.State.CONTENT)
	await _shot("fountain", 1.2)
	await _shot("fountain_late", 1.2)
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
