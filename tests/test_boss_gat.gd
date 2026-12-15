extends SceneTree

# Rambla del Raval, El Gat (systems/boss_gat.gd), on a real walk:
# - registration, a clean level check, and the fifteen goals the fight can earn
# - the legs: rope points with furniture slip, kept out of the static bodies,
#   that follow him in main.poles, main.rope_soft and the leash's own copy
# - he wakes, prowls north only, and swats where the dust ring was: a hit
#   knocks her, a near miss staggers him
# - below half he pounces: a taut leash across him in the air, a palm or a
#   terrace under his landing, or your human flung into him each stun him,
#   and the rope's ends never count; landing on her knocks her, and a miss
#   costs him and leaves him skidding
# - a bark on his nose while dazed is one boop per stun
# - out of fight he walks back to his plinth; three legs within LEG_MEMORY
#   tie him, he topples, and a bark on the snout settles him
# - your human waits short of the plaça until then, and walks on after

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	create_timer(20.0).timeout.connect(func():
		print("FAIL: test watchdog timeout")
		quit(1)
	)
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game._reset_persisted_state()
	root.get_node("Sfx").muted = true
	game.level_id = "raval"

	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = false

	var BG: GDScript = load("res://systems/boss_gat.gd")
	var G: GDScript = load("res://systems/goals.gd")

	# registration
	_check(game.LEVELS.has("raval") and game.CAROUSEL.has("raval"), "raval is a walk")
	_check(String(game.LEVEL_NAMES.get("raval", "")) == "Rambla del Raval", "named Rambla del Raval")
	_check(m.gate_text == "RAMBLA DEL RAVAL", "gate text")
	var problems: Array = load("res://world/level_check.gd").check(m)
	_check(problems.is_empty(), "level check clean: %s" % str(problems))

	var goal_ids: Array = G.LEVEL_GOAL_IDS.get("raval", [])
	_check(goal_ids.size() == 15, "fifteen goals (found %d)" % goal_ids.size())
	for id: String in ["clothesline", "smash", "pummel", "pigeons", "swat"]:
		_check(id in goal_ids, "'%s' goal on the list" % id)
	var defs: Dictionary = m._goal_defs()
	for id: String in goal_ids:
		_check(defs.has(id), "goal '%s' has a definition" % id)

	# the legs
	var gat = m.boss_gat
	_check(gat != null and gat.state == BG.State.IDLE, "starts asleep")
	_check(gat.leg_indices.size() == 4, "four legs registered")
	for k in range(gat.leg_indices.size()):
		var idx: int = gat.leg_indices[k]
		_check(idx >= int(m.body_pole_count), "leg %d has no static body" % k)
		_check(gat.is_leg_index(idx), "leg %d is a leg index" % k)
		_check(m.rope_soft.has(m.poles[idx]), "leg %d is a soft rope point" % k)
		_check(m.leash.furniture_poles.has(m.poles[idx]), "leg %d slips like furniture" % k)
	_check(not gat.is_leg_index(0), "the first palm is no leg")
	gat.pos += Vector2(10.0, -20.0)
	gat.update_leg_positions()
	var leg0: Vector2 = gat.pos + BG.LEG_OFFSETS[0]
	_check(m.poles[gat.leg_indices[0]] == leg0, "main.poles follows him")
	_check(m.rope_soft[gat.leg_soft_indices[0]] == leg0, "rope_soft follows him")
	_check(m.leash.furniture_poles.has(leg0), "the leash's furniture copy follows him")
	gat.pos = BG.START_PLINTH
	gat.update_leg_positions()

	# wake and prowl
	m.human.global_position = Vector2(640.0, -200.0)
	m.dog.global_position = Vector2(640.0, BG.WAKE_Y - 40.0)
	gat.tick_state(0.016)
	_check(gat.state == BG.State.AWAKEN, "she walks past WAKE_Y: he wakes")
	_check(gat.card != null and gat.card_t >= 0.0, "the title card comes up")
	for i in range(int(BG.AWAKEN_TIME / 0.05) + 2):
		gat.tick_state(0.05)
	_check(gat.state == BG.State.PROWL, "the wake played, he climbs down")
	_check(gat.plinth_cracked, "his plinth cracked on the way")
	_check(gat.pos.y < BG.START_PLINTH.y - BG.PLINTH_HALF.y, "he lands off the front of his plinth")
	m.dog.global_position = Vector2(640.0, 400.0)
	var y0: float = gat.pos.y
	m.human.global_position = Vector2(640.0, -1200.0)
	for i in range(60):
		gat.tick_state(0.016)
	_check(gat.pos.y < y0, "he prowls ahead of your human")
	var y1: float = gat.pos.y
	m.human.global_position = Vector2(640.0, 200.0)
	for i in range(60):
		gat.tick_state(0.016)
	_check(gat.pos.y <= y1, "he never walks back south")

	# the swat: a hit, then a near miss
	gat.swat_cooldown = 0.0
	m.dog.global_position = gat.pos + Vector2(0.0, 90.0)
	gat.tick_state(0.016)
	_check(gat.state == BG.State.SWAT, "she comes close: he swats")
	_check(not gat.dust_rings.is_empty(), "the dust ring telegraphs it")
	var dodged0: int = m.gat_swats_dodged
	var hp0: float = gat.hp
	m.dog.global_position = gat.swat_pos
	gat.tick_state(BG.SWAT_WARN + 0.01)
	_check(gat.state == BG.State.PROWL, "the swat lands and he prowls on")
	_check(m.gat_swats_dodged == dodged0 and gat.hp == hp0, "a hit is no dodge")
	gat.swat_cooldown = 0.0
	m.dog.global_position = gat.pos + Vector2(0.0, 90.0)
	gat.tick_state(0.016)
	m.dog.global_position = gat.swat_pos + Vector2(90.0, 0.0)
	gat.tick_state(BG.SWAT_WARN + 0.01)
	_check(m.gat_swats_dodged == dodged0 + 1, "a near miss is a dodge")
	_check(is_equal_approx(gat.hp, hp0 - BG.DODGE_DAMAGE), "a dodge staggers him")

	# phase two
	gat.damage_boss(gat.hp - BG.MAX_HP * 0.5)
	_check(gat.phase == 2, "half his health gone: he pounces")
	gat.transition_to(BG.State.PROWL)
	_check(gat.state == BG.State.ENRAGE, "back on his feet below half, he rears up first")
	for i in range(int(BG.ENRAGE_TIME / 0.05) + 2):
		gat.tick_state(0.05)
	_check(gat.state != BG.State.ENRAGE and gat.enraged, "and only once")
	gat.transition_to(BG.State.PROWL)
	_check(gat.state == BG.State.PROWL, "the next time he just prowls")

	# solid: she is kept out of his body
	m.dog.global_position = gat.pos + Vector2(10.0, 5.0)
	gat.swat_cooldown = 99.0
	gat.pounce_cooldown = 99.0
	gat.tick_state(0.016)
	_check(m.dog.global_position.distance_to(gat.pos) >= BG.BODY_R - 0.5, "she cannot stand inside him")

	# he comes round to her: no faster than his bulk turns, his head first, and
	# no swat at what is behind him
	gat.face_dir = Vector2.DOWN
	gat.stance = Vector2.DOWN
	gat.look_dir = Vector2.DOWN
	m.dog.global_position = gat.pos + Vector2(0.0, -120.0)
	gat.swat_cooldown = 0.0
	gat.tick_state(0.1)
	_check(gat.state == BG.State.PROWL, "she is behind him: no swat")
	_check(absf(Vector2.DOWN.angle_to(gat.face_dir)) <= BG.TURN_ANGRY * 0.1 + 0.01, "he turns, he does not snap round")
	_check(absf(gat.face_dir.angle_to(gat.look_dir)) <= BG.NECK + 0.01, "his head goes as far as his neck")
	var leg_was: Vector2 = gat.leg_poles[0] - gat.pos
	gat.swat_cooldown = 99.0
	for i in range(30):
		m.dog.global_position = gat.pos + Vector2(0.0, -120.0)
		gat.tick_state(0.05)
	_check(gat.face_dir.dot(Vector2.UP) > 0.9, "in a second and a half he faces her")
	_check((gat.leg_poles[0] - gat.pos).distance_to(leg_was) > 40.0, "his feet come round with him")

	# the clothesline: a taut rope across his body, then only its ends
	gat.hp = 90.0
	gat.pos = Vector2(640.0, -1000.0)
	gat.update_leg_positions()
	m.dog.global_position = Vector2(500.0, -1000.0)
	m.human.global_position = Vector2(780.0, -1000.0)
	_lay_rope(m, Vector2(500.0, -1000.0), Vector2(780.0, -1000.0))
	gat.transition_to(BG.State.POUNCE)
	gat.pounce_from = gat.pos
	gat.pounce_to = gat.pos
	gat.state_t = BG.POUNCE_TIME * 0.5
	_check(gat.check_clothesline(), "a taut rope across him is a clothesline")
	gat.tick_state(0.016)
	_check(bool(m.gat_clotheslined) and gat.state == BG.State.STUNNED, "the leash catches him mid-leap")
	_check(is_equal_approx(gat.hp, 90.0 - BG.CLOTHESLINE_DAMAGE), "for CLOTHESLINE_DAMAGE")
	gat.pos = m.leash.pts[0] + Vector2(-30.0, 0.0)
	_check(not gat.check_clothesline(), "rope at her collar is no clothesline")
	gat.pos = Vector2(640.0, -1000.0)
	_lay_rope(m, Vector2(100.0, 100.0), Vector2(200.0, 100.0))

	# one boop per stun
	var nose: Vector2 = gat.pos + gat.face_dir * 48.0
	var hp_b: float = gat.hp
	_check(gat.on_bark_action(nose), "a bark on his nose while dazed is a boop")
	_check(is_equal_approx(gat.hp, hp_b - BG.BOOP_DAMAGE), "the boop hurts his pride")
	_check(not gat.on_bark_action(nose), "one boop per stun")

	# the palm under his landing
	gat.hp = 90.0
	gat.transition_to(BG.State.POUNCE)
	gat.pounce_from = BG.PALMS[4] + Vector2(10.0, 10.0)
	gat.pounce_to = gat.pounce_from
	gat.state_t = 0.01
	gat.tick_state(0.016)
	_check(bool(m.gat_tree_smashed) and gat.state == BG.State.STUNNED, "landing on a palm stuns him")

	# café awnings: pouncing onto one bounces him back into the center off balance,
	# leaving the dog shielded underneath and not tripping the palm/terrace smash flag
	gat.hp = 90.0
	m.gat_tree_smashed = false
	var aw: Rect2 = BG.AWNINGS[0]
	var aw_spot := aw.get_center()
	m.dog.global_position = aw_spot
	m.dog.tumble_t = 0.0
	gat.transition_to(BG.State.POUNCE)
	gat.pounce_from = Vector2(640.0, aw_spot.y)
	gat.pounce_to = aw_spot
	gat.state_t = 0.01
	gat.tick_state(0.016)
	_check(gat.state == BG.State.BOUNCE, "pounce landing on a café awning triggers bounce state")
	_check(m.dog.tumble_t == 0.0, "dog underneath the awning is not knocked by the bounce")
	_check(not bool(m.gat_tree_smashed), "awning bounce does not trip the palm smash flag")
	# mid-bounce airborne height rises cleanly and heads toward rambla center
	gat.tick_state(BG.BOUNCE_TIME * 0.5)
	_check(gat.hop_z > 50.0 and gat.pos.x > aw_spot.x, "mid-bounce arcs him aloft back toward mid-rambla")
	# landing finishes the bounce off balance in STUNNED with extra stun time and damage
	gat.state_t = 0.01
	gat.tick_state(0.02)
	_check(gat.state == BG.State.STUNNED, "awning bounce settles off balance in STUNNED")
	_check(gat.awnings_bounced == 1, "awning bounce increments awnings_bounced counter")
	_check(is_equal_approx(gat.hp, 90.0 - BG.AWNING_DAMAGE), "awning bounce deals AWNING_DAMAGE")
	_check(absf(gat.pos.x - 640.0) <= 60.0 and gat.hop_z == 0.0, "bounce lands him back near rambla center on the ground")
	_check(gat.state_t > BG.STUN_TIME, "awning bounce leaves extra stunned window to capitalize")

	# landing on her knocks her; landing on nothing costs him and he skids
	gat.hp = 90.0
	var hits0: int = m.dog_hits
	gat.transition_to(BG.State.POUNCE)
	gat.pounce_from = Vector2(640.0, -1600.0)
	gat.pounce_to = gat.pounce_from
	m.dog.global_position = gat.pounce_to + Vector2(20.0, 0.0)
	m.dog.tumble_t = 0.0
	gat.state_t = 0.01
	gat.tick_state(0.016)
	_check(m.dog_hits == hits0 + 1 and gat.state == BG.State.PROWL, "a pounce on her knocks her")
	var dodged1: int = m.gat_swats_dodged
	gat.transition_to(BG.State.POUNCE)
	gat.pounce_from = Vector2(640.0, -1600.0)
	gat.pounce_to = gat.pounce_from
	m.dog.global_position = gat.pounce_to + Vector2(200.0, 0.0)
	gat.state_t = 0.01
	gat.tick_state(0.016)
	_check(gat.state == BG.State.SKID and m.gat_swats_dodged == dodged1 + 1, "a miss leaves him skidding")
	_check(is_equal_approx(gat.hp, 90.0 - BG.MISS_DAMAGE), "and costs him MISS_DAMAGE")
	for i in range(int(BG.SKID_TIME / 0.05) + 2):
		gat.tick_state(0.05)
	_check(gat.state == BG.State.PROWL, "then he prowls again")

	# the crouch commits him to where she stood, and the banner says so
	gat.transition_to(BG.State.POUNCE_WARN)
	_check(gat.pounce_to.distance_to(m.dog.global_position) < 70.0, "he aims at where she is")
	_check(gat.fight_status() == "HE'S CROUCHING! OUT OF THE RING", "the crouch's banner")

	# your human, flung
	gat.hp = 90.0
	gat.transition_to(BG.State.POUNCE)
	gat.pos = Vector2(640.0, -1500.0)
	gat.pounce_from = gat.pos
	gat.pounce_to = gat.pos
	gat.state_t = 0.01
	m.human.global_position = gat.pos + Vector2(20.0, 20.0)
	m.human.whirl_flung_t = 1.0
	gat.tick_state(0.016)
	_check(bool(m.gat_human_pummeled) and gat.state == BG.State.STUNNED, "your human flung into him stuns him")
	m.human.whirl_flung_t = 0.0

	# the arena: a yarn stall's basket rocks for its telegraph, then tips
	gat.hp = 90.0
	gat.transition_to(BG.State.PROWL)
	var bp: Vector2 = BG.YARN_BASKETS[0]
	gat.pos = Vector2(700.0, bp.y - 150.0)
	gat.update_leg_positions()
	gat.swat_cooldown = 99.0
	gat.pounce_cooldown = 99.0
	gat.yarn_cd = 0.0
	m.human.global_position = Vector2(640.0, bp.y + 320.0)
	m.dog.global_position = bp + Vector2(-24.0, 0.0)
	gat.tick_state(0.016)
	_check(gat.basket_t[0] >= 0.0 and not gat.basket_tipped[0], "she bumps the basket: it rocks first")
	m.dog.global_position = Vector2(640.0, bp.y + 260.0)
	var warn_steps := int((BG.YARN_WARN - 0.1) / 0.05)
	for i in range(warn_steps):
		gat.tick_state(0.05)
	_check(not gat.basket_tipped[0] and gat.yarn.is_empty(), "it holds through its telegraph")
	_check(gat.state == BG.State.PROWL, "and he is still on the prowl")
	gat.tick_state(0.15)
	_check(gat.basket_tipped[0] and gat.yarn.size() == BG.YARN_BALLS, "then tips its yarn out")
	gat.tick_state(0.016)
	_check(gat.state == BG.State.YARN, "loose yarn: he goes after it")
	_check(gat.fight_status().begins_with("HE'S AFTER THE YARN!"), "the banner says where to bark")
	for i in range(30):
		gat.tick_state(0.05)
	_check(gat.state == BG.State.YARN, "the ball holds him")
	var to_dog: Vector2 = (m.dog.global_position - gat.pos).normalized()
	_check(gat.face_dir.dot(to_dog) < 0.0, "his back is to her (%.2f, him %s, ball %s)" % [gat.face_dir.dot(to_dog), gat.pos, gat.yarn[gat.yarn_ball].p if gat.yarn_ball >= 0 else Vector2.ZERO])
	var hp_y: float = gat.hp
	_check(not gat.on_bark_action(gat.pos + gat.face_dir * 60.0) or gat.state != BG.State.STUNNED, "a bark at his face is no tail tug")
	_check(gat.on_bark_action(gat.tail_pos()), "a bark on his tail")
	_check(is_equal_approx(gat.hp, hp_y - BG.TAIL_DAMAGE) and gat.state == BG.State.STUNNED, "is a tail tug: it hurts and dazes him")
	# the next ball holds him YARN_CHASE, then it is wool and he fights on
	gat.transition_to(BG.State.PROWL)
	gat.yarn_cd = 0.0
	var balls0: int = gat.yarn.size()
	gat.tick_state(0.016)
	_check(gat.state == BG.State.YARN, "the next ball tempts him too")
	for i in range(int(BG.YARN_CHASE / 0.05) + 2):
		gat.tick_state(0.05)
	_check(gat.state == BG.State.PROWL and gat.yarn.size() == balls0 - 1 and gat.yarn_tangles.size() == 1,
		"the chase runs out: the ball is wool and he prowls on")
	gat.tick_state(0.016)
	_check(gat.state == BG.State.PROWL, "and not straight after the next ball")
	# the other basket tips from the leash dragged through it, once
	var bp2: Vector2 = BG.YARN_BASKETS[1]
	_lay_rope(m, bp2 + Vector2(-80.0, 0.0), bp2 + Vector2(80.0, 0.0))
	m.dog.global_position = bp2 + Vector2(0.0, 200.0)
	gat.tick_state(0.016)
	_check(gat.basket_t[1] >= 0.0, "the leash dragged through the other basket rocks it")
	_lay_rope(m, Vector2(100.0, 100.0), Vector2(200.0, 100.0))
	for i in range(int(BG.YARN_WARN / 0.05) + 2):
		gat.tick_state(0.05)
	_check(gat.basket_tipped[1], "and it tips")
	m.dog.global_position = bp + Vector2(-24.0, 0.0)
	gat.tick_state(0.016)
	_check(gat.basket_t[0] < 0.0, "a tipped basket tips once")
	gat.transition_to(BG.State.PROWL)

	# your human waits short of the plaça
	m.human.global_position = Vector2(640.0, BG.HOLD_Y + 100.0)
	gat.tick_state(0.016)
	_check(m.human.tut_hold_y == BG.HOLD_Y, "your human holds at HOLD_Y while he is up")
	_check(gat.status() == "" or gat.status() == gat.status().to_upper(), "the banner is in capitals")

	# out of fight: home to the plinth
	gat.hp = 0.0
	gat.transition_to(BG.State.PROWL)
	_check(gat.state == BG.State.RETREAT, "out of fight he retreats")
	for i in range(1200):
		gat.tick_state(0.05)
		if gat.state != BG.State.RETREAT:
			break
	_check(gat.state == BG.State.ROAR and gat.pos == BG.PEDESTAL_POS, "he reaches his plinth and roars")
	_check(gat.status().begins_with("WRAP THE LEASH"), "the banner asks for the tangle")
	var phase_was: String = m.phase
	var poop_was: int = m.poop_state
	m.phase = "out"
	m.poop_state = 1
	m._update_hud()
	_check(m.hud_status.begins_with("WRAP THE LEASH"), "the last stand outranks the bladder's banner: %s" % m.hud_status)
	m.phase = phase_was
	m.poop_state = poop_was

	# the last stand: he swats at her, telegraphed, while she ties him
	m.dog.global_position = gat.pos + Vector2(110.0, 30.0)
	gat.ls_swat_cd = 0.0
	gat.tick_state(0.016)
	_check(gat.ls_swat_t > 0.0 and not gat.dust_rings.is_empty(), "on his plinth he still swats, with a ring first")
	var cracks0: int = gat.cracks.size()
	gat.tick_state(BG.SWAT_WARN + 0.01)
	_check(gat.cracks.size() == cracks0 + 1 and gat.state == BG.State.ROAR, "the paw lands and he fights on")
	m.dog.global_position = Vector2(640.0, BG.HOLD_Y + 200.0)

	# the tangle: two legs, a stale third, then three in time
	m.elapsed = 100.0
	gat.leg_touch_t.assign([100.0, 100.0, 100.0 - BG.LEG_MEMORY - 0.1, -INF])
	gat.update_leg_tangle()
	_check(gat.state == BG.State.ROAR and gat.legs_tied == 2, "a leg touched too long ago does not count")
	gat.leg_touch_t[2] = 99.5
	gat.update_leg_tangle()
	_check(gat.state == BG.State.WRAPPED, "three legs in LEG_MEMORY tie him up")
	gat.tick_state(BG.WOBBLE_TIME * 0.5)
	_check(gat.state == BG.State.WRAPPED, "tied, he teeters first")
	gat.tick_state(BG.WOBBLE_TIME * 0.5 + 0.01)
	_check(gat.state == BG.State.TOPPLED and bool(m.gat_toppled), "tied, he topples")
	_check(not gat.on_bark_action(Vector2.ZERO) or gat.state != BG.State.PURR, "a bark far away does nothing")
	m.dog.global_position = gat.snout_pos + Vector2(30.0, 0.0)
	_check(gat.on_bark_action(gat.snout_pos), "a bark on the snout")
	_check(gat.beaten() and bool(m.gat_booped), "settles him for good")
	for i in range(50):
		gat.tick_state(0.1)
	_check(gat.fireworks_left == 0, "fireworks over the plaça")
	gat.tick_state(0.016)
	_check(m.human.tut_hold_y != BG.HOLD_Y, "your human walks on into the plaça")

	# solids push-out and fight banner coverage
	var start_plinth := Rect2(BG.START_PLINTH - BG.PLINTH_HALF, BG.PLINTH_HALF * 2.0)
	gat.pos = BG.START_PLINTH + Vector2(10.0, 0.0)
	gat._push_from_solids(false)
	_check(not start_plinth.grow(BG.BODY_R - 1.0).has_point(gat.pos),
		"_push_from_solids pushes El Gat clear of START_PLINTH")
	gat.pos = BG.PALMS[0] + Vector2(8.0, 0.0)
	gat._push_from_solids(false)
	_check(gat.pos.distance_to(BG.PALMS[0]) >= BG.BODY_R + float(m.POLE_RADIUS) - 1.0,
		"_push_from_solids pushes El Gat clear of a palm")
	gat.pos = BG.BENCHES[0] + Vector2(0.0, 6.0)
	gat._push_from_solids(false)
	_check(gat.pos.distance_to(BG.BENCHES[0]) >= BG.BODY_R - 1.0,
		"_push_from_solids pushes El Gat clear of a bench")
	var keep_dog: Vector2 = m.dog.global_position
	m.dog.global_position = gat.pos + Vector2(0.0, 120.0)
	for st: int in [
		BG.State.AWAKEN, BG.State.ENRAGE, BG.State.PROWL, BG.State.SWAT,
		BG.State.POUNCE_WARN, BG.State.POUNCE, BG.State.BOUNCE, BG.State.SKID,
		BG.State.YARN, BG.State.STUNNED, BG.State.RETREAT, BG.State.ROAR,
		BG.State.WRAPPED, BG.State.TOPPLED,
	]:
		gat.state = st
		_check(gat.status().length() > 0, "status() non-empty in state %s" % BG.State.keys()[st])
	m.dog.global_position = keep_dog
	gat.state = BG.State.PURR

	# a retreat reaches his plinth from anywhere in the square, the bollards,
	# kiosk and hydrant round it included (one wedged him for minutes)
	var wedged: Array[String] = []
	for dx in range(-400, 401, 100):
		for dy in range(100, 901, 100):
			gat.transition_to(BG.State.RETREAT)
			gat.pos = BG.PEDESTAL_POS + Vector2(dx, dy)
			gat._push_from_solids(true)
			gat.retreat_seen = gat.pos
			var from: Vector2 = gat.pos
			var t := 0.0
			while t < 12.0 and gat.pos.distance_to(BG.PEDESTAL_POS) > 1.0:
				gat.pos = gat.pos.move_toward(gat.retreat_goal(), BG.RETREAT_SPEED / 60.0)
				gat._push_from_solids(true)
				gat._watch_retreat(1.0 / 60.0)
				t += 1.0 / 60.0
			if gat.pos.distance_to(BG.PEDESTAL_POS) > 1.0:
				wedged.append("%s (stopped at %s)" % [from.round(), gat.pos.round()])
	_check(wedged.is_empty(), "a retreat gets home from all of the square: wedged from %s" % [wedged])
	gat.state = BG.State.PURR

	_check(game.persist == false, "no save was written")
	m.queue_free()
	await process_frame
	if failures.is_empty():
		print("test_boss_gat: %d checks, OK" % checks)
		quit(0)
	else:
		print("test_boss_gat: %d checks, %d FAILURES" % [checks, failures.size()])
		quit(1)


# Lay the rope straight from a to b, stretched well past its rest length.
func _lay_rope(m: Node2D, a: Vector2, b: Vector2) -> void:
	var n: int = m.leash.pts.size()
	for i in range(n):
		var p: Vector2 = a.lerp(b, float(i) / float(n - 1))
		m.leash.pts[i] = p
		if i < m.leash.prev.size():
			m.leash.prev[i] = p
	m.leash.rest_len = a.distance_to(b) * 0.8
