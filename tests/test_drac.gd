extends SceneTree

const DT := 1.0 / 60.0
var checks := 0
var failures: Array[String] = []

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)

func _initialize() -> void:
	call_deferred("_run")

func _ticks(m: Node2D, secs: float) -> void:
	var n := int(secs / DT)
	for i in range(n):
		m.elapsed += DT
		m.drac.tick_state(DT)

func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "guell"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	m.set_physics_process(false)
	m.set_process(false)
	var BD: GDScript = load("res://systems/boss_drac.gd")
	var G: GDScript = load("res://systems/goals.gd")
	_check(m.drac != null, "El Drac is built")
	_check(m.drac.state == BD.State.IDLE, "asleep on the fountain")
	_check(m.drac.leg_indices.size() == 4, "four legs on the rope")
	var ids: Array = G.LEVEL_GOAL_IDS["guell"]
	_check(ids.size() == 15, "15 goals: %d" % ids.size())
	_check(ids.has("drac_dodge") and ids.has("drac_column") and ids.has("drac_trip"), "boss goals listed")
	_check(not ids.has("drink") and not ids.has("hi") and not ids.has("tofu"), "drink/hi/tofu removed")
	var defs: Dictionary = G.defs(m)
	for id: String in ids:
		_check(defs.has(id), "goal %s is defined" % id)
	var problems: Array = load("res://world/level_check.gd").check(m)
	_check(problems.is_empty(), "level check clean: %s" % str(problems))
	_check(ResourceLoader.exists(BD.FILM), "wake film exists")
	_check(ResourceLoader.exists(BD.FILM_WIN), "win film exists")

	var dr = m.drac
	var LevelBuild: GDScript = load("res://world/level_build.gd")
	var Surfaces: GDScript = load("res://world/surfaces.gd")
	m.human.global_position = Vector2(640.0, BD.HOLD_Y - 400.0)
	m.dog.global_position = Vector2(640.0, BD.HOLD_Y - 500.0)
	_ticks(m, 0.5)
	_check(dr.state == BD.State.IDLE, "still asleep with the pair past him")
	# asleep, the spout tiles are only paving
	m.dog.global_position = dr.spout_tile[0]
	_ticks(m, 0.2)
	_check(dr.spout_phase[0] == 0, "a tile does nothing while he sleeps")

	# the dog held up at his steps and your human walking on past: he wakes
	# for them too, or the pair went by and the walk had no boss
	m.human.global_position = Vector2(860.0, BD.WAKE_Y - 10.0)
	m.dog.global_position = Vector2(666.0, BD.WAKE_Y + 44.0)
	_ticks(m, 0.1)
	_check(dr.state == BD.State.AWAKEN, "wakes as your human passes with the dog behind")
	dr.transition_to(BD.State.IDLE)

	m.human.global_position = Vector2(640.0, BD.HOLD_Y + 120.0)
	m.dog.global_position = Vector2(640.0, BD.WAKE_Y - 30.0)
	_ticks(m, 0.1)
	_check(dr.state == BD.State.AWAKEN, "wakes as she passes")
	_check(m.human.tut_hold_y == BD.HOLD_Y, "your human is held short of him")
	_check(dr.awake_for_draw(), "boss owns the salamander draw")
	_ticks(m, BD.AWAKEN_TIME + 0.1)
	_check(dr.state == BD.State.PROWL, "down off the fountain and prowling")

	# force PROWL after wake
	dr.face_dir = Vector2.DOWN
	dr.tail_cd = 0.0
	dr.jet_cd = 99.0
	var hits0: int = m.dog_hits
	m.dog.global_position = dr.pos + Vector2(0.0, -140.0)  # behind him
	m.dog.tumble_t = 0.0
	dr.card_t = BD.CARD_TIME + BD.CARD_FROM + 0.1
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.TAIL_WHIP, "she is behind him: he whips")
	_ticks(m, BD.TAIL_WARN + 0.05)
	_check(m.dog_hits == hits0 + 1, "the whip knocks her in its rear cone")
	_ticks(m, BD.TAIL_STRIKE + 0.1)
	_check(dr.state == BD.State.PROWL, "and he prowls on")

	dr.face_dir = Vector2.DOWN
	dr.tail_cd = 0.0
	m.dog.tumble_t = 0.0
	var hp0: float = dr.hp
	m.dog.global_position = dr.pos + Vector2(0.0, -150.0)
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.TAIL_WHIP, "a second whip")
	m.dog.global_position = dr.pos + Vector2(260.0, 0.0)
	_ticks(m, BD.TAIL_WARN + 0.05)
	_check(m.drac_dodges == 1 and dr.hp < hp0, "a dodged whip wears him down")

	# nobody stands on his back: your human waiting where he prowls is put
	# out of his trunk after the leash has had its say
	dr.transition_to(BD.State.PROWL)
	var keep_pos: Vector2 = dr.pos
	dr.pos = Vector2(640.0, -800.0)
	dr.face_dir = Vector2.DOWN
	m.human.global_position = dr.pos + Vector2(4.0, 10.0)
	m.walk_mod.keep_out(m)
	var clear := true
	for c: Array in BD.TRUNK:
		if m.human.global_position.distance_to(dr.pos + dr.face_dir * float(c[0])) < float(c[1]) - 0.5:
			clear = false
	_check(clear, "your human is put off his trunk")
	dr.pos = keep_pos
	dr.transition_to(BD.State.PROWL)
	dr.tail_cd = 99.0
	dr.jet_cd = 0.0
	dr.face_dir = Vector2.DOWN
	m.dog.global_position = dr.pos + Vector2(0.0, 180.0)
	m.human.global_position = dr.pos + Vector2(40.0, 200.0)
	var dog0: Vector2 = m.dog.global_position
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.JET, "he lines up a jet")
	_ticks(m, BD.JET_WARN + 0.05)
	_check(m.dog.tumble_t > 0.0 and m.dog.velocity.dot(Vector2.DOWN) > 100.0, "the jet knocks her down its lane")
	_check(dr.surface_at(dog0) == load("res://world/surfaces.gd").S.WATER, "soak puddle left behind")

	# part two: furious below half, slither, column bind, leash trip
	_ticks(m, BD.JET_TIME + 0.1)
	_check(dr.state == BD.State.PROWL, "jet done, he prowls")

	# the arena: three spouts, each fired from its tile across the landing
	_check(dr.spout_at.size() == 3 and dr.spout_tile.size() == 3, "three spouts, three tiles")
	var half: float = BD.SPOUT_W * 0.5 + BD.SPOUT_HIT_R
	for k in range(3):
		_check(dr.spout_lane_hit(k, BD.LANDING, half), "spout %d's lane crosses the landing" % k)
		_check(not dr.spout_lane_hit(k, dr.spout_tile[k], BD.SPOUT_W * 0.5 + BD.TILE_R), "spout %d's tile is out of its lane" % k)
		var e: Vector2 = m.walk_edges(dr.spout_tile[k].y)
		_check(dr.spout_tile[k].x - BD.TILE_R > e.x and dr.spout_tile[k].x + BD.TILE_R < e.y, "spout %d's tile is on the stair" % k)
	dr.pos = BD.LANDING
	dr.face_dir = Vector2.DOWN
	dr.update_leg_positions()
	dr.tail_cd = 99.0
	dr.jet_cd = 99.0
	m.human.global_position = Vector2(640.0, -690.0)
	var hp1: float = dr.hp
	var bones1: int = m.bones
	m.dog.global_position = dr.spout_tile[0]
	_ticks(m, DT * 2.0)
	_check(dr.spout_phase[0] == 1 and dr.spout_warning(0), "her paw on the tile: the spout gurgles")
	_ticks(m, BD.SPOUT_WARN - 0.12)
	_check(dr.spout_phase[0] == 1 and dr.hp == hp1 and dr.state == BD.State.PROWL, "the warning runs before any water")
	_ticks(m, 0.16)
	_check(dr.spout_phase[0] == 2, "then it fires")
	_check(dr.spout_hits == 1 and dr.hp == hp1 - BD.SPOUT_DAMAGE, "the jet catches him for its damage: %f" % dr.hp)
	_check(dr.state == BD.State.STUNNED and dr.state_t > BD.SPOUT_STUN - 0.2, "and dazes him")
	_check(m.bones == bones1 + BD.SPOUT_PAY, "a soak pays through award_points")
	_check(dr.surface_at(dr.spout_at[0] + dr.spout_dir[0] * 200.0) == Surfaces.S.WATER, "the jet wets its lane")
	m.human.global_position = dr.spout_tile[1]
	_ticks(m, DT * 2.0)
	_check(dr.spout_phase[1] == 1, "your human's shoe clicks a tile too")
	m.human.global_position = Vector2(640.0, -690.0)
	_ticks(m, BD.SPOUT_WARN + DT * 3.0)
	_check(dr.spout_phase[1] == 2 and dr.state == BD.State.STUNNED, "the second jet lands while he is dazed")
	_check(dr.spout_hits == 1 and dr.hp == hp1 - BD.SPOUT_DAMAGE, "a jet on a dazed dragon does not daze him twice")
	_ticks(m, BD.SPOUT_FIRE + BD.SPOUT_REST)
	_check(dr.spout_phase[0] == 3, "a held tile does not refire")
	_check(dr.state == BD.State.PROWL, "the daze wears off")
	m.dog.global_position = Vector2(640.0, -700.0)
	_ticks(m, DT * 2.0)
	_check(dr.spout_phase[0] == 0, "stepped off and refilled, it is ready again")

	# loose trencadis: hits knock shards off him, and she can ride one
	_check(dr.loose.size() >= BD.LOOSE_PER_HIT, "hits knock loose tiles off him: %d" % dr.loose.size())
	var on_stair := true
	for lt: Dictionary in dr.loose:
		var le: Vector2 = m.walk_edges((lt["p"] as Vector2).y)
		on_stair = on_stair and (lt["p"] as Vector2).x > le.x and (lt["p"] as Vector2).x < le.y
	_check(on_stair, "the shards land on the stair")
	var n0: int = dr.loose.size()
	m.dog.tumble_t = 0.0
	m.dog.global_position = dr.loose[0]["p"]
	m.dog.velocity = Vector2.ZERO
	_ticks(m, DT)
	_check(dr.rides == 0, "standing still on a shard does not ride it")
	m.dog.velocity = Vector2(200.0, 0.0)
	_ticks(m, DT)
	_check(dr.rides == 1 and m.dog.is_riding() and dr.loose.size() == n0 - 1, "running onto a shard rides it")
	_check(m.dog.ride_vel.length() > BD.RIDE_SPEED - 1.0, "at ride speed")
	dr.transition_to(BD.State.PROWL)
	dr.pos = BD.LANDING
	dr.face_dir = Vector2.DOWN
	dr.update_leg_positions()
	dr.tail_cd = 0.0
	dr.jet_cd = 99.0
	m.dog.global_position = dr.pos + Vector2(0.0, -140.0)
	m.dog.tumble_t = 0.0
	var hits2: int = m.dog_hits
	var hp2: float = dr.hp
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.TAIL_WHIP, "he whips at her on her shard")
	_ticks(m, BD.TAIL_WARN + 0.05)
	_check(m.dog_hits == hits2 and dr.ride_dodges == 1, "the tail passes over a dog on a shard")
	_check(dr.hp == hp2 - BD.DODGE_DAMAGE, "and it counts as a dodge")
	m.dog.ride_t = 0.0
	_ticks(m, BD.TAIL_STRIKE + 0.1)
	_check(dr.riding.is_empty(), "off the shard, it is gone")
	m.dog.global_position = Vector2(640.0, -700.0)
	m.dog.velocity = Vector2.ZERO
	m.dog.ride(Vector2(BD.RIDE_SPEED, 0.0), BD.RIDE_TIME)
	var rp0: Vector2 = m.dog.global_position
	for i in range(12):
		m.dog.tick(DT)
	_check(m.dog.global_position.x - rp0.x > 60.0 and m.dog.is_riding(), "a ride carries her: %s" % str(m.dog.global_position - rp0))
	for i in range(40):
		m.dog.tick(DT)
	_check(not m.dog.is_riding(), "and runs out")

	# serpentine bench: chase him along a stair curve and he grinds to a stop in its bend
	dr.transition_to(BD.State.PROWL)
	dr.hp = 80.0
	dr.phase = 1
	dr.enraged = false
	dr.tail_cd = 99.0
	dr.jet_cd = 99.0
	dr.bench_cd = 0.0
	dr.slither_cd = 99.0
	dr.pos = Vector2(400.0, -950.0)
	var hp_bench: float = dr.hp
	var bones_bench: int = m.bones
	m.human.global_position = Vector2(540.0, -780.0)
	m.dog.global_position = Vector2(400.0, -860.0)
	m.dog.velocity = Vector2(0.0, -180.0)
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.BENCH_WARN, "chased near serpentine bench: bolting warning")
	_check(dr.bench_bend.distance_to(Vector2(422.0, -1132.0)) < 2.0, "bolts toward far bend")
	_ticks(m, BD.BENCH_WARN - 0.1)
	_check(dr.state == BD.State.BENCH_WARN and dr.hp == hp_bench, "0.8s bench warning before bolt")
	_ticks(m, 0.15)
	_check(dr.state == BD.State.BENCH_RUN, "scrambles onto and along the serpentine bench")
	_ticks(m, BD.BENCH_RUN_TIME + 0.05)
	_check(dr.bench_stops == 1, "ground to a stop at the bend")
	_check(is_equal_approx(dr.hp, hp_bench - BD.BENCH_DAMAGE), "bend crash deals bench damage: %f" % dr.hp)
	_check(dr.state == BD.State.STUNNED and dr.state_t > BD.BENCH_STUN - 0.2, "dazed in the bend")
	_check(m.bones == bones_bench + BD.BENCH_PAY, "bench stop pays through award_points")
	_check(dr.bench_spark_t > 0.0, "grind sparks active at the bend")
	_ticks(m, BD.BENCH_STUN + 0.1)
	_check(dr.state == BD.State.PROWL, "bench stun wears off")

	# chasing from the north end sends him to the opposite bend
	dr.bench_cd = 0.0
	dr.tail_cd = 99.0
	dr.jet_cd = 99.0
	dr.slither_cd = 99.0
	dr.pos = Vector2(390.0, -1080.0)
	m.dog.global_position = Vector2(390.0, -1170.0)
	m.dog.velocity = Vector2(0.0, 180.0)
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.BENCH_WARN and dr.bench_bend.distance_to(Vector2(422.0, -918.0)) < 2.0,
		"chasing from the north sends him to the south bend")
	_ticks(m, BD.BENCH_WARN + BD.BENCH_RUN_TIME + 0.1)
	_check(dr.bench_stops == 2, "second bend stop counted")

	# phase 2 slither on the stair stays on the stair (does not snap to hall)
	dr.phase = 2
	dr.enraged = true
	dr.transition_to(BD.State.PROWL)
	dr.pos = BD.LANDING
	dr.face_dir = Vector2.RIGHT
	dr.slither_cd = 0.0
	dr.bench_cd = 99.0
	dr.tail_cd = 99.0
	dr.jet_cd = 99.0
	m.dog.global_position = Vector2(640.0, -700.0)
	m.dog.velocity = Vector2.ZERO
	_ticks(m, DT * 3.0)
	_check(dr.state == BD.State.SLITHER and dr.pos.y >= LevelBuild.MOSAIC_STAIR_Y1,
		"stair slither stays on the stair arena: %s" % str(dr.pos))

	dr.hp = 62.0
	dr.phase = 1
	dr.enraged = false
	dr.pos = BD.LANDING
	dr.face_dir = Vector2.DOWN
	dr.transition_to(BD.State.PROWL)
	m.dog.velocity = Vector2.ZERO
	dr.tail_cd = 99.0
	dr.slither_cd = 1.0
	dr.damage(dr.hp - 45.0)
	_check(dr.phase == 2, "below half he is in part two")
	_ticks(m, DT)
	_check(dr.state == BD.State.ENRAGE, "he enrages first")
	_ticks(m, BD.ENRAGE_TIME + 0.1)
	_check(dr.state == BD.State.PROWL and dr.enraged, "then prowls, furious")

	dr.pos = Vector2(640.0, -1960.0)
	dr.face_dir = Vector2.RIGHT
	dr.slither_cd = 0.0
	dr.tail_cd = 99.0
	dr.jet_cd = 99.0
	m.dog.global_position = Vector2(640.0, -1900.0)
	m.human.global_position = Vector2(640.0, -1800.0)
	var col: Vector2 = Vector2(LevelBuild.MOSAIC_HALL_COLS[3], LevelBuild.MOSAIC_HALL_ROWS[3])
	_ticks(m, DT * 2.0)
	_check(dr.state == BD.State.SLITHER, "he slithers through the hall")
	_check(dr.status() == "WIND HIM AROUND A COLUMN", "slither banner")
	# taut mid-segment across him, rope already on a hall Doric column
	_lay_rope(m, Vector2(500.0, -1960.0), Vector2(780.0, -1960.0))
	_mark_touch(m, col)
	_check(dr.check_column_bind(), "column bind reads the wrapped taut leash")
	_ticks(m, DT)
	_check(m.drac_wound and dr.state == BD.State.STUNNED, "wound round a column")
	var shed_mud := false
	for z: Dictionary in dr.surface_zones:
		if int(z.get("kind", -1)) == Surfaces.S.MUD:
			shed_mud = true
			break
	_check(shed_mud, "slither sheds mud chips")

	dr.transition_to(BD.State.PROWL)
	dr.phase = 2
	dr.enraged = true
	dr.slither_cd = 0.0
	dr.tail_cd = 99.0
	dr.jet_cd = 99.0
	dr.pos = Vector2(640.0, -1960.0)
	m.drac_tripped = false
	# taut across his path, no column wrap required
	_lay_rope(m, Vector2(500.0, -1960.0), Vector2(780.0, -1960.0))
	_clear_touch(m)
	_check(dr.check_trip(), "a taut mid-segment is a trip")
	_check(not dr.check_column_bind(), "trip needs no column")
	_ticks(m, DT * 3.0)
	_check(m.drac_tripped, "tripped with the leash")

	# last stand: retreat, wrap three legs, belly slide, settling boop
	dr.damage(dr.hp)
	_ticks(m, DT)
	_check(dr.state == BD.State.RETREAT, "out of fight he retreats")
	_ticks(m, 6.0)
	_check(dr.state == BD.State.STAND, "last stand on his steps")
	# at his last stand the serpent's spout chokes his own jet
	var bones2: int = m.bones
	m.dog.global_position = dr.spout_tile[2]
	_ticks(m, DT * 2.0)
	_check(dr.spout_phase[2] == 1, "the serpent's tile clicks")
	_ticks(m, BD.SPOUT_WARN + DT * 2.0)
	_check(dr.state == BD.State.STAND and dr.ls_jet_cd > BD.LAST_JET_EVERY, "the serpent's jet chokes his jet, no daze")
	_check(m.bones == bones2 + BD.CHOKE_PAY, "a choke pays")
	for k in range(3):
		dr.leg_touch_t[k] = m.elapsed
	_ticks(m, DT)
	_check(dr.state == BD.State.WRAPPED, "three legs tied")
	_ticks(m, BD.WOBBLE_TIME + 0.1)
	_check(dr.state == BD.State.SLIDE and m.drac_slid, "belly slide down the steps")
	_ticks(m, BD.SLIDE_TIME + 0.1)
	m.dog.global_position = dr.nose_tip()
	load("res://systems/mosaic.gd").on_bark(m, m.dog.global_position)
	_check(dr.state == BD.State.CONTENT and m.drac_settled and m.drac_booped, "boop settles him")
	_ticks(m, DT)
	_check(m.human.tut_hold_y != BD.HOLD_Y, "your human may walk on")

	# a slither through the hall goes round its columns: no part of his spine
	# ever sits on one (they were drawn over him as he passed through them)
	_clear_touch(m)
	m.dog.global_position = Vector2(640.0, -1600.0)
	m.human.global_position = Vector2(640.0, -1500.0)
	m.leash.resnap()
	dr.pos = Vector2(700.0, -1700.0)
	dr.face_dir = Vector2(0.4, -1.0).normalized()
	dr.update_leg_positions()
	dr.transition_to(BD.State.SLITHER)
	var closest := INF
	var steps := 0
	while dr.state == BD.State.SLITHER and steps < int(BD.SLITHER_TIME / DT):
		_ticks(m, DT)
		steps += 1
		var f: Vector2 = dr.face_dir.normalized()
		for along: float in BD.SPINE:
			var p: Vector2 = dr.pos + f * along
			for y: float in LevelBuild.MOSAIC_HALL_ROWS:
				for x: float in LevelBuild.MOSAIC_HALL_COLS:
					closest = minf(closest, p.distance_to(Vector2(x, y)))
	_check(steps > 20, "the hall slither runs (%d steps)" % steps)
	_check(closest >= BD.COLUMN_R + 12.0, "his spine stays off the hall's columns (closest %.0f)" % closest)

	print("test_drac: %d checks, %d failures" % [checks, failures.size()])
	for f in failures:
		print("  " + f)
	quit(1 if failures.size() > 0 else 0)


func _lay_rope(m: Node2D, a: Vector2, b: Vector2) -> void:
	var n: int = m.leash.pts.size()
	for i in range(n):
		var p: Vector2 = a.lerp(b, float(i) / float(n - 1))
		m.leash.pts[i] = p
		if i < m.leash.prev.size():
			m.leash.prev[i] = p
	m.leash.rest_len = a.distance_to(b) * 0.8


func _mark_touch(m: Node2D, col: Vector2) -> void:
	var n: int = m.leash.pts.size()
	m.leash._obs_pos = PackedVector2Array([col])
	m.leash._touch.resize(n)
	for i in range(n):
		m.leash._touch[i] = -1
	m.leash._touch[n / 2] = 0


func _clear_touch(m: Node2D) -> void:
	var n: int = m.leash.pts.size()
	m.leash._obs_pos = PackedVector2Array()
	m.leash._touch.resize(n)
	for i in range(n):
		m.leash._touch[i] = -1
