extends SceneTree

# The First Walk's flow (systems/tutorial.gd): the lesson cards' words, a card
# that cannot flash by, the lead lesson landing on the real leash
# conversation, the hold lesson keeping your human's patience, your human never walking a lesson past the next
# station, the owner's events held off while they wait, the practice yard's
# kid and dares, leaving the yard for the dog park, and the free practice
# never ending by itself.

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
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "tutorial"
	var TUT: GDScript = load("res://systems/tutorial.gd")
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()

	# the cards' words: a title and one short instruction each, in the game's
	# voice, buttons only as tokens
	var lessons := 0
	for i in range(TUT.step_count()):
		var st: Dictionary = TUT.step(i)
		var title := String(st.title)
		var body := String(st.body)
		_check(title.length() > 0 and title.substr(0, 1) == title.substr(0, 1).to_upper() and title.ends_with("."),
			"%s: the title is a short sentence (%s)" % [st.id, title])
		_check(body.length() <= 96, "%s: the body is short (%d chars)" % [st.id, body.length()])
		_check(body.substr(0, 1) == body.substr(0, 1).to_upper(), "%s: the body starts with a capital" % st.id)
		_check(not Prompts.fill(body).contains("{"), "%s: every token in the body fills" % st.id)
		_check(not body.to_lower().contains(" lead ") and not body.to_lower().contains("owner"),
			"%s: says leash and your human" % st.id)
		for key in ["SPACE", "SHIFT", "WASD", "ESC", "ENTER"]:
			_check(not body.contains(key), "%s: no key name written into the text" % st.id)
		if not TUT.is_free(i):
			lessons += 1
	_check(TUT.lesson_count() == lessons and lessons == TUT.step_count() - 2, "two free steps close it, the rest are lessons")
	_check(TUT.index_of("poop") < TUT.index_of("vault") and TUT.index_of("dare") < TUT.index_of("practice")
		and TUT.index_of("practice") < TUT.index_of("park"), "basics, then tricks, then free practice")

	# a new player is through the basics in six cards, the whirl the third of
	# them and their human's bolt after it, and each station is further on than
	# the last
	_check(TUT.index_of("poop") == 5 and TUT.index_of("hold") < 5, "six basics, digging in one of them")
	_check(TUT.index_of("fling") == 2, "the whirl comes straight after leading: the first thing worth telling anyone about")
	for i in range(1, TUT.step_count()):
		_check(float(TUT.step(i).at) <= float(TUT.step(i - 1).at), "%s: its station is no nearer than the one before" % TUT.step(i).id)

	# a lesson that needs your human walking never walks them past the next
	# station: they stop at its spot and wait
	for i in range(TUT.step_count()):
		var st: Dictionary = TUT.step(i)
		if bool(st.get("hold", false)) or TUT.is_free(i):
			continue
		var hp: Vector2 = m.tut_hold_point(i)
		var nxt := -1
		for j in range(i + 1, TUT.step_count()):
			if bool(TUT.step(j).get("hold", false)):
				nxt = j
				break
		_check(nxt >= 0 and is_equal_approx(hp.y, m.tut_hold_point(nxt).y),
			"%s: your human stops at the next station (%.0f)" % [st.id, hp.y])

	# a card is up long enough to read before it can pass
	m.tut_step = TUT.index_of("walk")
	m.tut_card_t = 0.0
	m.tut_start_y = m.dog.global_position.y + 1000.0
	m._tick_tutorial(0.5)
	_check(int(m.tut_step) == TUT.index_of("walk"), "a lesson done in its first moment waits for the card to be read")
	m._tick_tutorial(TUT.MIN_CARD_S)
	_check(int(m.tut_step) == TUT.index_of("lead"), "then it lands")

	# the hold lesson folds in patience: your human waits and still counts
	# the leash, so hauling them shows on their temper
	var h: CharacterBody2D = m.human
	m.tut_step = TUT.index_of("hold")
	m.tut_card_t = 5.0
	m._tick_tutorial(0.0)
	_check(h.tut_mind and h.tut_hold_y > -INF, "waiting for the hold lesson, your human keeps score")
	_check(String(TUT.step(TUT.index_of("hold")).body).contains("patience"), "the hold lesson says pulling too hard costs patience")
	_check(TUT.index_of("hold") + 1 == TUT.index_of("pee"), "the pee lesson follows it")
	h.patience = 1.0

	# while they wait at a lesson, the phone leaves them be
	m.tut_step = TUT.index_of("pee")
	m._tick_tutorial(0.0)
	h.global_position = m.tut_hold_point(m.tut_step)
	h.event_timer = 0.0
	h.telegraph_t = 0.0
	h._events(1.0)
	_check(h.telegraph_t <= 0.0, "no owner event starts while they wait at a lesson")

	# the lead lesson: they stop level with the ring, and a steady sideways
	# pull walks them into it
	m.tut_step = TUT.index_of("lead")
	m.tut_card_t = 5.0
	m._tick_tutorial(0.0)
	var ring: Vector2 = m.tut_ring
	_check(ring.is_equal_approx(TUT.ring_at(m)) and ring.x < m.walk_cx, "the chalk ring is west of the middle, at the station")
	h.global_position = Vector2(ring.x + 160.0, ring.y + 4.0)
	h.velocity = Vector2.ZERO
	_check(h.tut_holding(), "your human waits level with the ring")
	for f in range(240):
		h.felt_pull = Vector2(-600.0, 0.0)
		m._tick_tutorial(1.0 / 60.0)
		if int(m.tut_step) != TUT.index_of("lead"):
			break
		h._walk(1.0 / 60.0)
	_check(int(m.tut_step) == TUT.index_of("lead") + 1,
		"a steady pull leads them into the ring (they stopped at x %.0f, ring at %.0f)" % [h.global_position.x, ring.x])
	h.felt_pull = Vector2.ZERO

	# every meter a lesson outlines is a rect the status card draws
	var HudPanel: GDScript = load("res://hud/hud_panel.gd")
	for i in range(TUT.step_count()):
		var mt := String(TUT.step(i).get("meter", ""))
		if mt != "":
			_check(HudPanel.POINT_RECTS.has(mt), "%s: its meter outline %s is on the status card" % [TUT.step(i).id, mt])

	# the poop lesson's ringed grass is a good spot, and the First Walk pays it
	_check(m.walk_has_good_spots(), "the First Walk has good spots to teach")
	_check(m.poop_spot_good(TUT.poop_grass(m)), "the lesson's ringed grass is a good spot")
	_check(String(TUT.step(TUT.index_of("poop")).body).contains("good spot"), "the poop lesson names good spots")

	# the lessons that need the zoomies give them back while she is not running
	m.tut_step = TUT.index_of("vault")
	m.dog.energy = 0.0
	m.dog.turbo_active = false
	m._tick_tutorial(2.0)
	_check(float(m.dog.energy) > 0.5, "a bar burnt on the way fills again at a trick lesson")
	m.tut_step = TUT.index_of("pee")
	m.dog.energy = 0.0
	m._tick_tutorial(2.0)
	_check(float(m.dog.energy) == 0.0, "and only there")
	m.dog.energy = 1.0

	# the leash left wound on the tetherball post is lifted off it once your
	# human has walked on to the ledge; at the tetherball itself it stays
	var tether := Vector2(640.0, TUT.at("fling"))
	var was_h: Vector2 = h.global_position
	h.global_position = Vector2(790.0, TUT.at("grind") + 130.0)
	for on: String in ["fling", "grind"]:
		m.tut_step = TUT.index_of(on)
		m.tut_card_t = 0.0
		m.leash.over_head = false
		m.leash.contact_pole = tether
		m.leash.pole_contacts = 1
		m._tick_tutorial(TUT.LEFT_ON_S + 0.1)
		_check(m.leash.over_head == (on == "grind"), "%s: the leash on the tetherball post is %s" % [on, "lifted off" if on == "grind" else "left alone"])
	m.leash.over_head = false
	m.leash.furniture_lift_t = 0.0
	m.leash.contact_pole = Vector2(INF, INF)
	m.leash.pole_contacts = 0
	h.global_position = was_h

	# the yard's ledge can be ridden, and two tricks in a row pass the combo
	# lesson; business alone does not
	var yl: PackedVector2Array = TUT.yard_ledge(m)
	m.tut_step = TUT.index_of("combo")
	m.tut_card_t = 5.0
	m.dog.global_position = Vector2(yl[0].x + 6.0, yl[0].y - 50.0)
	m.dog.global_position = Vector2(yl[0].x, yl[0].y - 50.0)
	m.dog.air_vel = Vector2(0, -420)
	m.grind_cd = 0.0
	load("res://systems/hop.gd").land(m)
	_check(m.grind.active, "a hop onto the yard's ledge: she is up on it")
	m.grind.active = false
	m.combo.add("SNIFF", 2)
	m.combo.add("MARK", 3)
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("combo"), "business is not a combo")
	m.combo.add("LEDGE RUN", 4)
	m.combo.add("POLE SWING", 4)
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("dare"), "a grind then a swing is")

	# a lesson counts only what is done under its card: a sniff she finished
	# at the pee bollard is not the sniff lesson, the next bollard's is
	m.tut_step = TUT.index_of("sniff")
	m.tut_card_t = 5.0
	m.hydrants[0].done = true
	m.sniffs_done += 1
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("sniff"), "the pee bollard's sniff does not pass the sniff lesson")
	m.hydrants[1].done = true
	m.sniffs_done += 1
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("turbo"), "the next bollard's does")

	# the pee lesson lands even for a dog who marked its bollard before the
	# card came up: the bollard can be marked again, and an empty tank fills
	var post: Vector2 = m.hydrants[0].pos
	m.tut_step = TUT.index_of("hold")
	m._tick_tutorial(0.0)
	m.marks.append(post)
	m.pee = 0.0
	m.tut_step = TUT.index_of("pee")
	m.tut_card_t = 5.0
	m._tick_tutorial(0.0)
	_check(int(m.tut_step) == TUT.index_of("pee"), "a mark made before the card is not the lesson")
	m._tick_tutorial(1.0)
	_check(float(m.pee) > 0.2, "a tank emptied on the way fills again at the pee lesson")
	m.dog.global_position = post + Vector2(-26.0, 18.0)
	m.dog.velocity = Vector2.ZERO
	Input.action_press("pee")
	for f in range(60):
		m._bodily(1.0 / 60.0)
	Input.action_release("pee")
	_check(m.marks.has(post), "the bollard she marked early can be marked again")
	m._tick_tutorial(0.0)
	_check(int(m.tut_step) == TUT.index_of("poop"), "and that lands the lesson")

	# the way out of a lesson is on the screen: the card's prompt bar is up
	# through the walk, and stands aside for the pause grid
	m._update_tut_card()
	_check(m.feed.skip_offered(), "a lesson's card offers move on")
	m.paused = true
	_check(not m.feed.skip_offered(), "but not over the pause grid")
	m.paused = false

	# the hop lesson sits right after zoomies and passes on a real hop
	_check(TUT.index_of("hop") == TUT.index_of("turbo") + 1 and TUT.index_of("hop") < TUT.index_of("vault"),
		"the hop lesson sits between zoomies and the swing")
	m.tut_step = TUT.index_of("hop")
	m.tut_card_t = 5.0
	m.dog.air_t = 0.0
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("hop"), "standing still does not pass the hop lesson")
	m.dog.air_t = 0.2
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("vault"), "a real hop passes the hop lesson")
	m.dog.air_t = 0.0

	# a trick lesson asks twice and counts on its card
	m.tut_step = TUT.index_of("grind")
	m.tut_card_t = 5.0
	m._tick_tutorial(0.0)
	m._update_tut_card()
	_check(m.tut_label.text.ends_with("0/2"), "the ledge card counts its two (%s)" % m.tut_label.text)
	m.grinds_landed += 1
	m._tick_tutorial(0.1)
	m._update_tut_card()
	_check(int(m.tut_step) == TUT.index_of("grind") and m.tut_label.text.ends_with("1/2"), "one ledge run is not the lesson")
	# up and off again with nothing counted: the feed says what was missing
	m.feed.lines.clear()
	m.grind.begin()
	m._tick_tutorial(0.0)
	m.grind.land()
	m._tick_tutorial(0.0)
	_check(str(m.feed.lines).contains(I18n.t("w_tut_run_along")), "a ride too short to count says so")
	m.grinds_landed += 1
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("combo"), "two are")

	# the poop lesson brings the urge on itself: it never comes on the path
	_check(m.urge_y < -1.0e8, "on the First Walk the urge never comes by itself")
	m.poop_state = 0
	m.tut_step = TUT.index_of("poop")
	m.tut_card_t = 5.0
	m._tick_tutorial(0.1)
	_check(int(m.poop_state) == 1, "the poop lesson's card brings the urge on")
	m.urge_timer = 0.5
	m._tick_tutorial(0.1)
	_check(float(m.urge_timer) >= TUT.POOP_URGE_KEEP - 0.01, "and it does not run out while the card is up")
	m.poop_state = 0

	# the hold lesson stages an "Ooh!" at your human, aimed away from her
	m.tut_step = TUT.index_of("hold")
	m.tut_card_t = 5.0
	h.global_position = Vector2(float(m.walk_cx), m.tut_hold_point(m.tut_step).y)
	h.state = h.HState.WALK
	h.telegraph_t = 0.0
	m.dog.global_position = h.global_position + Vector2(0.0, 200.0)
	for f in range(int((TUT.OOH_FIRST + 0.5) * 60.0)):
		m._tick_tutorial(1.0 / 60.0)
		if float(h.telegraph_t) > 0.0:
			break
	_check(float(h.telegraph_t) > 0.0 and int(h.pending_event) == h.HState.DASH, "your human says Ooh! at the hold lesson")
	_check(h.pending_dash_off.y < 0.0, "and the bolt is aimed away from her")
	var before := int(m.skill_stumbles)
	m.skill_stumbles += 1
	h.telegraph_t = 0.0
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("pee") and m.skill_stumbles == before + 1, "holding them through one bolt lands it")

	# at the ledge they wait where all of it is in reach of the leash
	var at_ledge: Vector2 = m.tut_hold_point(TUT.index_of("grind"))
	var far_end := Vector2(TUT.LEDGE_X, TUT.at("grind") - TUT.LEDGE_HALF)
	_check(at_ledge.distance_to(far_end) < m.LEASH_LENGTH, "the whole ledge is in reach from where your human waits (%.0f)" % at_ledge.distance_to(far_end))

	# the yard: the kid sits there, and dares only once the dare lesson is up
	var kid: Node2D = m.challenge_giver if is_instance_valid(m.challenge_giver) else null
	for c in m.get_children():
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("challenger.gd"):
			kid = c
	_check(kid != null and kid.global_position.is_equal_approx(TUT.yard_kid(m)), "the kid with the dares sits in the yard")
	if kid != null:
		_check(kid.ladder() == TUT.YARD_LADDER and int(kid.ladder()[0][0]) < int(kid.LADDER[0][0]),
			"and the First Walk's dares are easier than a walk's")
	m.tut_step = TUT.index_of("combo")
	_check(not m.tut_dares_open(), "no dares before the dare lesson")
	m.tut_step = TUT.index_of("dare")
	_check(m.tut_dares_open(), "dares from the dare lesson on")
	m.challenge.phase = "live"
	m.tut_card_t = 5.0
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("practice"), "taking a dare passes the lesson, win or lose")
	m.challenge.phase = ""
	m.challenge.active = false

	# leaving the yard: heading for the gate on a tight leash gets your human up
	var bench: Vector2 = TUT.practice_bench(m)
	m._tick_tutorial(0.0)
	_check(h.tut_hold_y > -INF, "in the yard your human waits on the bench")
	m.dog.global_position = Vector2(bench.x + 300.0, bench.y - TUT.YARD_EXIT_Y - 30.0)
	m.leash.taut = true
	m._tick_tutorial(0.0)
	_check(h.tut_hold_y > -INF, "a tight leash toward the kid or a post is not leaving")
	m.dog.global_position = Vector2(bench.x, bench.y - TUT.YARD_EXIT_Y - 30.0)
	m.leash.taut = true
	m._tick_tutorial(0.0)
	_check(h.tut_hold_y == -INF and m.tut_leaving, "toward the gate, your human gets up and goes with her")
	m.phase = "freedom"
	m._tick_tutorial(0.1)
	_check(int(m.tut_step) == TUT.index_of("park"), "through the gate, the dog park's card")
	_check(String(TUT.skip_label(m.tut_step)) == "finish", "which offers finish, not move on")

	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_tutorial_flow: OK")
		quit(0)
	else:
		quit(1)
