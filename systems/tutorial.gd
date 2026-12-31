extends RefCounted

# THE FIRST WALK: a calm, safe place to learn each verb one at a time.
#
# No traffic, no chases, no walkers, nothing that can end your walk, and one
# instruction at a time with room to practice it for as long as you like
# before the next arrives. Every lesson is skippable, because a tutorial that
# traps a player who cannot do the thing is worse than no tutorial at all.
#
# Three parts.
#   THE BASICS (up to "poop"): what every walk needs, and the best thing on
#     the leash, whirling your human round a post, before anything dull: a new
#     player is on a real walk inside a few minutes, or gone. THAT'S THE BASICS
#     then offers the first real walk straight away, or the tricks. Whoever
#     goes gets the next three lessons as tips there (Tips.first_walk).
#   THE TRICKS (up to "dare"): sniffing, the zoomies, hopping, the leash as a pivot, ledges,
#     combos and dares.
#   FREE PRACTICE ("practice", "park"): a yard holding a little of
#     everything, then the dog park off the leash. Nothing is asked of you
#     there and nothing ends by itself; the prompt bar's finish button, any
#     time, is the way out.
#
# The steps are DATA so the teaching order can be retuned without touching
# the driver below. Each lesson has a STATION: "at" is how far up the walk it
# stands, holding exactly what the lesson needs (LevelBuild lays the props out
# from these numbers). "hold" means your human waits at the station until the
# lesson lands or is skipped; a lesson that needs them walking leaves it off.
# "stand" (-1 west, 1 east) puts the waiting human by that edge of the path,
# for a lesson whose target is off to one side; "bench" seats them on a park
# bench at their spot, on the phone. "mid" stands them mid-path: left wherever
# the tetherball flung them, the far end of the ledge was past the leash. "mind" keeps a waiting human counting
# their patience. "meter" names the HUD meter the lesson uses (hud_panel.gd
# outlines it). "ghost" names the hint drawn in the world while the lesson is
# up (world/tutorial_layer.gd). "yard" steps share the practice yard's bench.
# "refill" tops the zoomies back up while she is not running: those lessons
# need them, and a bar burnt on the way must not leave a lesson undoable.
# "loose" leaves the waiting human unbraced (main.TUT_BRACE), and "back"
# overrides how far short of the station they wait: tetherball needs them
# close to the post and windable.
# "free" marks the practice steps, which are not lessons and have no check:
# their skip is "finish".
# "demo" has two chalk ghosts of the pair show the move at the station until she
# has the leash on the post herself (world/whirl_ghost.gd). "again" is what the
# card says once it has been done the first time.
# "reps" asks for the move that many times before the lesson lands (the card
# counts them), so a trick is practiced, not stumbled into once. A lesson only
# counts what is done while its card is up (count_of, against main.tut_base).
const STEPS: Array[Dictionary] = [
	{
		"id": "walk", "at": 60.0, "hold": false,
		"title": "Walk time.",
		"body": "Head up the path with {move_with}. Your human follows, eyes on the phone.",
	},
	{
		"id": "lead", "at": -450.0, "hold": true, "ghost": "ring",
		"title": "Lead the way.",
		"body": "The leash is real rope: a steady pull steers your human. Walk them through the chalk ring.",
	},
	{
		"id": "fling", "refill": true, "reps": 2, "at": -800.0, "hold": true, "ghost": "wind", "demo": true, "loose": true, "back": 90.0,
		"title": "Tetherball.",
		"body": "Your human is waiting by the post. Run around it twice to wind them up, then pull away.",
		"again": "Again, and aim: as they whirl, tap {plant} to let go where the arrows point.",
	},
	{
		"id": "hold", "at": -1150.0, "hold": true, "mind": true, "back": 0.0,
		"title": "Hold them back.",
		"body": "Your human bolts where the arrows point. Hold {plant} first. Pull hard and they lose patience.",
	},
	{
		"id": "pee", "at": -1550.0, "hold": true, "bench": true, "meter": "tank", "ghost": "hydrant",
		"title": "Leave your mark.",
		"body": "Hold {pee} at the bollard. The yellow bar is your pee.",
	},
	{
		"id": "poop", "at": -1950.0, "hold": true, "bench": true, "ghost": "grass",
		"title": "Nature calls.",
		"body": "Grass or earth is a good spot. Stand on it, hold {poop}, then let your human bag it.",
	},
	{
		"id": "sniff", "at": -2400.0, "hold": true, "bench": true, "ghost": "hydrant",
		"title": "A good sniff.",
		"body": "Stand still by the bollard for a long read. The slower you go, the farther you smell.",
	},
	{
		"id": "turbo", "refill": true, "at": -2800.0, "hold": false, "meter": "zoomies",
		"title": "The zoomies.",
		"body": "Hold {turbo} to run flat out. It burns the green bar.",
	},
	{
		"id": "hop", "at": -3000.0, "hold": false,
		"title": "Take a hop.",
		"body": "Tap {hop} to jump over low curbs, puddles and bollards.",
	},
	{
		"id": "vault", "refill": true, "at": -3450.0, "hold": true, "bench": true, "ghost": "swing",
		"title": "Swing around a post.",
		"body": "Hold {turbo} and run around the far side of the lamppost, along the arrows.",
	},
	{
		"id": "grind", "refill": true, "reps": 2, "at": -3900.0, "hold": true, "mid": true, "ghost": "ledge",
		"title": "Ride the ledge.",
		"body": "Tap {hop} beside the ledge to hop up, and run along it. Steer against the wobble.",
	},
	{
		"id": "combo", "refill": true, "at": -4600.0, "hold": true, "bench": true, "yard": true,
		"title": "Chain them.",
		"body": "Land a swing then a grind back to back and the combo multiplies your bones.",
	},
	{
		"id": "dare", "refill": true, "at": -4600.0, "hold": true, "bench": true, "yard": true,
		"title": "Take a dare.",
		"body": "The kid on the bench has dares. Bark to take one. Losing costs nothing.",
	},
	{
		"id": "practice", "refill": true, "at": -4600.0, "hold": true, "bench": true, "yard": true, "free": true,
		"title": "Practice yard.",
		"body": "Try anything, as long as you like. Head through the gate when you're done.",
	},
	{
		"id": "park", "at": -5200.0, "hold": false, "free": true,
		"title": "Off the leash.",
		"body": "The dog park is all yours: fetch the ball, dig the loose dirt, say hi.",
	},
]

# the last lesson of THE BASICS: THAT'S THE BASICS follows it
const BASICS_END := "poop"
# where your human waits, this far south of the lesson's station
const HOLD_BACK := 150.0
# how far in from the path's edge a lesson's "stand" puts the waiting human
const STAND_IN := 60.0
# a lesson card is up at least this long before it can be passed, so no card
# flashes by unread (the leash goes tight the moment your human sits down)
const MIN_CARD_S := 0.9
# the lead lesson's chalk ring: its radius, and how far west of the path's
# middle it is drawn at the lesson's station. Your human walks up to it and
# stops level with it; a steady sideways pull then walks them across
# (LEAD_PULL: the rope tension that gets them stepping, LEAD_STEP: how far
# ahead of themselves a full pull aims them)
const RING_R := 60.0
const RING_X := 150.0
const LEAD_PULL := 140.0
const LEAD_STEP := 120.0
# how fast a "refill" lesson tops the zoomies back up, per second, while she
# is not running (they burn at 0.28)
const ZOOM_REFILL := 0.3
# the pee lesson: the tank fills back up to this, this fast a second, while
# she is not going. There is no water on the First Walk, and a tank emptied on
# the way must not leave the lesson undoable (a mark takes 0.11)
const TANK_KEEP := 0.4
const TANK_REFILL := 0.3
# the hold lesson stages an "Ooh!" this long after its card comes up, and
# again this long after each one is over; the bolt is aimed away from her and
# long enough to reach the end of the leash (OOH_REACH past it), so a dog dug
# in anywhere on the leash catches it
const OOH_FIRST := 1.5
const OOH_EVERY := 2.0
const OOH_REACH := 110.0
const OOH_MIN := 150.0
const OOH_MAX := 420.0
# the swing lesson: caught round the post this long, this close, without a
# swing, she is told to back round it; then not again for a while
const CAUGHT_S := 2.0
const CAUGHT_R := 170.0
const CAUGHT_AGAIN := 6.0
# a leash still wound on the last lesson's post, this far south of where your
# human waits, is lifted off it after this long, for this long (_tick_left_on)
const LEFT_ON_PAST := 60.0
const LEFT_ON_S := 1.0
const LEFT_ON_LIFT_S := 0.65
# moved less than this all that while, she is held
const WOUND_STILL := 20.0
# a poop lesson's urge never runs out while its card is up
const POOP_URGE_KEEP := 4.0
# the practice yard, around the bench your human waits on (practice_bench):
# two lampposts, a hydrant, a stone ledge and the kid with the dares, each in
# reach of a full leash from the bench
const YARD_POLES: Array[Vector2] = [Vector2(-150.0, -200.0), Vector2(-60.0, -300.0)]
const YARD_HYDRANT := Vector2(60.0, -190.0)
const YARD_LEDGE_X := 190.0
const YARD_LEDGE_Y0 := 10.0
const YARD_LEDGE_Y1 := -250.0
const YARD_KID := Vector2(-200.0, -330.0)
# a lost ball lies in the yard, the one piece of loose junk on the First Walk
const YARD_BALL := Vector2(100.0, -90.0)
# leaving the yard: she has pulled the leash tight this far north of the
# bench, inside this far of the path's middle (heading for the gate, not for
# the kid or a post), and your human gets up and walks her to the gate
const YARD_EXIT_Y := 340.0
const YARD_EXIT_X := 150.0
# the vault lesson's lamppost stands this far beyond its station. A swing
# needs under 190 px of rope past the post (main._tick_vault), and under the
# zoomies the leash stretches to about 400: from 150 px away the rope past it
# was always too long, from 260 it swings
# (the yard's posts keep the same 250 px or more from its bench)
const VAULT_POST_AHEAD := 110.0
# the grind lesson's ledge (systems/rails.gd)
const LEDGE_X := 520.0
# a pond beside the path after the ledge, to splash in: no lesson of its own
# since the brink at water went (docs/trick-review.md)
const POND_Y := -4270.0
const LEDGE_HALF := 150.0
# the kid's dares in the yard: easier than a walk's (entities/challenger.gd)
const YARD_LADDER := [[2, 20.0], [3, 20.0], [5, 25.0]]


static func index_of(id: String) -> int:
	for i in range(STEPS.size()):
		if String(STEPS[i]["id"]) == id:
			return i
	return -1


static func at(id: String) -> float:
	var i := index_of(id)
	return float(STEPS[i]["at"]) if i >= 0 else 0.0


static func step_count() -> int:
	return STEPS.size()


static func step(i: int) -> Dictionary:
	if i < 0 or i >= STEPS.size():
		return {"id": "", "title": "", "body": "", "at": 0.0, "hold": false}
	return STEPS[i]


# The lessons, not counting the free practice at the end.
static func lesson_count() -> int:
	var n := 0
	for st: Dictionary in STEPS:
		if not bool(st.get("free", false)):
			n += 1
	return n


static func is_free(i: int) -> bool:
	return bool(step(i).get("free", false))


# What the card's prompt bar offers for the step up: moving on from a lesson,
# finishing from the free practice.
static func skip_label(i: int) -> String:
	return "finish" if is_free(i) else "move on"


static func vault_post() -> Vector2:
	return Vector2(640.0, at("vault") - VAULT_POST_AHEAD)


# The yard's bench: where your human waits through the practice steps.
static func practice_bench(m: Node2D) -> Vector2:
	return Vector2(float(m.walk_cx), at("practice") + HOLD_BACK)


static func yard_poles(m: Node2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var b := practice_bench(m)
	for o: Vector2 in YARD_POLES:
		out.append(b + o)
	return out


static func yard_hydrant(m: Node2D) -> Vector2:
	return practice_bench(m) + YARD_HYDRANT


static func yard_ledge(m: Node2D) -> PackedVector2Array:
	var b := practice_bench(m)
	return PackedVector2Array([Vector2(b.x + YARD_LEDGE_X, b.y + YARD_LEDGE_Y0),
		Vector2(b.x + YARD_LEDGE_X, b.y + YARD_LEDGE_Y1)])


static func yard_kid(m: Node2D) -> Vector2:
	return practice_bench(m) + YARD_KID


# The patch of lawn the poop lesson points at: level with the bench, just
# onto the west grass, well inside a full leash (squatting at the end of the
# leash, the tow from your human keeps interrupting her)
static func poop_grass(m: Node2D) -> Vector2:
	var y := at("poop") + HOLD_BACK
	var e: Vector2 = m.walk_edges(y)
	return Vector2(e.x - 40.0, y)


# Dares are offered once the dare lesson is up, never earlier (the kid sits
# within earshot of the brink station).
static func dares_open(m: Node2D) -> bool:
	return int(m.tut_step) >= index_of("dare")


# --- the driver: main.gd calls these through same-name forwarders ---------

# One check per lesson, each written against what the game already tracks,
# so the tutorial teaches the REAL mechanics rather than a scripted imitation
# of them.
static func reps_of(i: int) -> int:
	return int(step(i).get("reps", 1))


# The counter a counted lesson reads, as the game already keeps it; -1 for a
# lesson that checks something else.
static func count_of(m: Node2D, id: String) -> int:
	match id:
		"pee": return m.marks.size()
		"sniff":
			# a bollard read past the pee lesson's: the one she was just at
			# finishes its sniff under the next card, which is not this lesson
			var n := 0
			for k in range(1, m.hydrants.size()):
				if bool(m.hydrants[k].done):
					n += 1
			return n
		"hold": return int(m.skill_stumbles)
		"vault": return int(m.vaults_landed)
		"fling": return int(m.flings_done)
		"grind": return int(m.grinds_landed)
		"combo": return int(m.combo.tricks)
	return -1


# The lessons before your human's first bolt ("hold"): the phone leaves them
# be, so no "LOST SIGNAL!" comes up beside a new player's first instruction.
static func quiet(i: int) -> bool:
	return i < index_of("hold")


# The touch buttons the lesson up asks for: the {actions} its card names, but
# not moving, which is the stick. Pooping is PEE's button under another name.
static func asks(m: Node2D) -> Array:
	var st := step(int(m.tut_step))
	var out: Array = ["bark"] if String(st.id) == "dare" else []
	for a: String in ["plant", "pee", "turbo", "hop"]:
		if body_of(m, st).contains("{%s}" % a):
			out.append(a)
	if String(st.body).contains("{poop}"):
		out.append("pee")
	return out


# What the card says now: a trick done once may ask for a little more.
static func body_of(m: Node2D, st: Dictionary) -> String:
	return String(st.get("again", st.body)) if done_count(m) > 0 else String(st.body)


# The lamppost of the tetherball lesson.
static func fling_post() -> Vector2:
	return Vector2(640.0, at("fling"))


# How many times the lesson up has been done since its card came up.
static func done_count(m: Node2D) -> int:
	var c := count_of(m, String(step(int(m.tut_step)).id))
	return maxi(0, c - int(m.tut_base)) if c >= 0 else 0


static func step_done(m: Node2D, id: String) -> bool:
	var c := count_of(m, id)
	if c >= 0 and id != "combo":
		return c - int(m.tut_base) >= reps_of(index_of(id))
	match id:
		"walk": return float(m.tut_start_y) - m.dog.global_position.y > 240.0
		"lead": return m.human.global_position.distance_to(m.tut_ring) < RING_R
		"turbo": return m.dog.turbo_active and float(m.dog.energy) < 0.94
		"hop": return m.dog.is_airborne()
		# done once your human has it in the bag, as the card asks her to let
		# them, and not a walk to the bin later: that was six seconds of waiting
		"poop": return int(m.poop_state) == 2 and (bool(m.business_bagged) or not bool(m.bag_pending))
		"combo": return m.combo.mult() >= 2 and int(m.combo.tricks) - int(m.tut_base) >= 2
		"dare": return String(m.challenge.phase) == "live"
	# the free practice has no check: it ends when she goes through the gate
	# (practice) or when the player says so
	return false


# Where your human waits for lesson i: y short of the station, and x by the
# path's edge when the lesson gives a "stand" (INF when it does not, so they
# keep their own place in the weave).
static func hold_point(m: Node2D, i: int) -> Vector2:
	var st := step(i)
	if not bool(st.get("hold", false)):
		# a lesson that needs them walking still never walks them past the
		# next station: they stop there and wait for the lesson to land
		if not bool(st.get("free", false)):
			for j in range(i + 1, STEPS.size()):
				if bool(STEPS[j].get("hold", false)):
					return Vector2(INF, hold_point(m, j).y)
		return Vector2(INF, -INF)
	# the lead lesson: they stop level with the ring, wherever they are across
	if String(st.id) == "lead":
		return Vector2(INF, float(st["at"]))
	var y := float(st["at"]) + float(st.get("back", HOLD_BACK))
	var side := int(st.get("stand", 0))
	if side == 0:
		# a lesson with a bench seats them on it, mid-path
		var middle: bool = bool(st.get("bench", false)) or bool(st.get("mid", false))
		return Vector2(float(m.walk_cx) if middle else INF, y)
	var e: Vector2 = m.walk_edges(y)
	return Vector2((e.x + STAND_IN) if side < 0 else (e.y - STAND_IN), y)


# how far ahead of where she starts your human waits for her first step
const WAIT_AHEAD := 90.0


# She has been told to go somewhere, once: from then on they walk.
static func _set_off(m: Node2D) -> bool:
	if not bool(m.tut_set_off):
		m.tut_set_off = Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.3 \
			or float(m.START_Y) - m.dog.global_position.y > 60.0
	return bool(m.tut_set_off)


# On the first time through, a round button comes up with the lesson that is
# about it, and the rest once the basics are done: a phone showed seven under
# "Head up the path with the stick".
static func button_met(m: Node2D, action: String) -> bool:
	if not bool(m.tutorial_mode) or m.get_node("/root/Game").tutorial_done or int(m.tut_step) > index_of(BASICS_END):
		return true
	for i in range(int(m.tut_step) + 1):
		var body := String(STEPS[i].body)
		if i < int(m.tut_step) or int(m.tut_rep) > 0:
			body += String(STEPS[i].get("again", ""))
		if body.contains("{%s}" % action) or (action == "pee" and body.contains("{poop}")):
			return true
	return false


static func tick(m: Node2D, delta: float) -> void:
	m.tut_flash = maxf(0.0, float(m.tut_flash) - delta)
	var was := floorf(float(m.tut_card_t))
	m.tut_card_t = float(m.tut_card_t) + delta
	var st := step(int(m.tut_step))
	var id := String(st.id)
	# what the way ahead needs is compiled now, one script a second, while she
	# is busy standing still (main.midwalk_left)
	if int(m.tut_step) >= index_of("pee") and floorf(float(m.tut_card_t)) > was:
		m.compile_ahead()
	# a lesson counts from when its card came up
	if int(m.tut_base_step) != int(m.tut_step):
		m.tut_base_step = int(m.tut_step)
		# the sniff lesson's bollard is read under its card, even if she read
		# it on the way past
		if id == "sniff" and m.hydrants.size() > 1:
			m.hydrants[1].done = false
			m.hydrants[1].progress = 0.0
		if id == "pee":
			_free_bollard(m)
		m.tut_base = maxi(0, count_of(m, id))
		m.tut_rep = 0
		m.tut_ooh_t = OOH_FIRST
	m.hud_point = String(st.get("meter", ""))
	# your human waits at a lesson that wants them still, just short of it
	var hp := hold_point(m, int(m.tut_step))
	if id == "practice" and _leaving_yard(m):
		hp = Vector2(INF, -INF)
	# nobody walks off with a player still finding the keys: she was towed down
	# the screen and under the prompt, and your human behind the card
	if id == "walk" and not _set_off(m):
		hp = Vector2(INF, float(m.START_Y) - WAIT_AHEAD)
	m.human.tut_hold_y = hp.y
	m.human.tut_hold_x = hp.x
	m.human.tut_mind = bool(st.get("mind", false))
	m.human.tut_quiet = quiet(int(m.tut_step))
	# a waiting human leaves the reel alone at full length: a lesson's target
	# is laid out for the whole leash, and a click to 170 would put it out of reach
	if bool(st.get("hold", false)) and float(m.leash_target) < m.LEASH_LENGTH:
		m.set_leash_target(m.LEASH_LENGTH)
	if bool(st.get("refill", false)) and not m.dog.turbo_active:
		m.dog.energy = minf(1.0, float(m.dog.energy) + ZOOM_REFILL * delta)
	if id == "pee" and float(m.pee) < TANK_KEEP and not Input.is_action_pressed("pee"):
		m.pee = minf(TANK_KEEP, float(m.pee) + TANK_REFILL * delta)
	if id == "lead":
		_tick_lead(m)
	if id == "hold":
		_tick_hold(m, delta)
	if id == "poop":
		_tick_poop(m)
	# a chain that banked while the card was up starts again from nothing
	if id == "combo" and int(m.combo.tricks) < int(m.tut_base):
		m.tut_base = 0
	if id == "vault":
		_tick_caught(m, delta)
	if id == "grind":
		_tick_ledge(m)
	_tick_demo(m, delta, bool(st.get("demo", false)) and int(m.tut_rep) == 0)
	_tick_left_on(m, delta, float(st.get("at", 0.0)))
	# a counted move landed short of its reps: say so, and go again
	var n := done_count(m)
	if n > int(m.tut_rep):
		m.tut_rep = n
		if n < reps_of(int(m.tut_step)):
			m.get_node("/root/Sfx").play("star", 0.95)
			m.feed.say(I18n.t("w_tut_once_more"), m.EventFeed.Tone.GOOD)
	if id == "" or bool(m.finished):
		return
	if Input.is_action_just_pressed("share"):
		skip(m)
		return
	# the yard's practice ends when she goes through the gate into the park
	if id == "practice" and String(m.phase) == "freedom":
		advance(m, true)
		return
	# and the park's card goes when she leaves it: on the way home it would
	# still say "Off the leash."
	if id == "park" and String(m.phase) == "home":
		advance(m, false)
		return
	if float(m.tut_card_t) < MIN_CARD_S:
		return
	if step_done(m, id):
		advance(m, true)


# The ghosts who show a trick, there while it is new and gone with its lesson.
static func _tick_demo(m: Node2D, delta: float, on: bool) -> void:
	if not is_instance_valid(m.tut_ghost):
		if not on:
			return
		m.tut_ghost = Walks.part("res://world/whirl_ghost.gd").new()
		m.add_child(m.tut_ghost)
		m.tut_ghost.setup(m, fling_post())
	var post := fling_post()
	var busy: bool = not on or m.human.is_whirling() or (int(m.leash.pole_contacts) > 0
			and m.leash.contact_pole.distance_to(post) < 4.0)
	m.tut_ghost.play(delta, busy)
	if not on and m.tut_ghost.lit <= 0.0:
		m.tut_ghost.queue_free()
		m.tut_ghost = null


# Done practicing: once she heads for the gate on a tight leash, your human
# stops waiting and walks on with her, and keeps walking.
static func _leaving_yard(m: Node2D) -> bool:
	if bool(m.tut_leaving):
		return true
	var b := practice_bench(m)
	var d: Vector2 = m.dog.global_position
	if d.y < b.y - YARD_EXIT_Y and absf(d.x - b.x) < YARD_EXIT_X and m.leash.taut:
		m.tut_leaving = true
	return bool(m.tut_leaving)


# The lead lesson: the ring sits at its station, west of the middle. Your
# human walks up weaving and the pull steers them as on any walk; if they
# arrive level with it and outside, they wait there, and a steady sideways
# pull walks them across, a step at a time. There is no failing it.
static func ring_at(m: Node2D) -> Vector2:
	return Vector2(float(m.walk_cx) - RING_X, at("lead"))


static func _tick_lead(m: Node2D) -> void:
	m.tut_ring = ring_at(m)
	var h: Node2D = m.human
	if not h.tut_holding():
		return
	var px: float = h.felt_pull.x
	if absf(px) < LEAD_PULL:
		h.tut_hold_x = h.global_position.x
		return
	var e: Vector2 = m.walk_edges(h.global_position.y)
	var step := clampf(px / m.human.GIVE_FULL, -1.0, 1.0) * LEAD_STEP
	h.tut_hold_x = clampf(h.global_position.x + step, e.x + 30.0, e.y - 30.0)


# The hold lesson: your human waits at the station, and every few seconds
# spots something and bolts, telegraphed like any walk's "Ooh!" (the bubble
# and the chevrons of systems/ground_signs.gd). The bolt is aimed away from
# her and long enough to reach the end of the leash, so a dog dug in catches
# it wherever she stands: that is the stumble (human.on_leash_yank) it counts.
static func _tick_hold(m: Node2D, delta: float) -> void:
	var h: Node2D = m.human
	# no phone events of their own while this lesson stages them
	h.event_timer = maxf(float(h.event_timer), 2.0)
	if int(h.state) in [h.HState.DASH, h.HState.STUMBLE]:
		# bolting (or caught): off their spot for now; they come back after
		h.tut_hold_y = -INF
		m.tut_ooh_t = OOH_EVERY
		return
	if float(h.telegraph_t) > 0.0 or not h.tut_holding() or int(h.state) != h.HState.WALK:
		return
	m.tut_ooh_t = float(m.tut_ooh_t) - delta
	if float(m.tut_ooh_t) > 0.0:
		return
	m.tut_ooh_t = OOH_EVERY
	var away: Vector2 = h.global_position - m.dog.global_position
	var d := away.length()
	var dir := away / d if d > 1.0 else Vector2.UP
	h.pending_event = h.HState.DASH
	h.pending_bench = false
	h.pending_dash_bench = null
	h.pending_dash_set = true
	h.pending_dash_off = dir * clampf(float(m.leash_len) - d + OOH_REACH, OOH_MIN, OOH_MAX)
	h._show_bubble(I18n.t("w_ooh"))
	h.telegraph_t = h.TELEGRAPH


# The pee lesson's bollard takes a mark once, like any other. One she marked
# on the way, before the card, is hers to mark again: with nothing else in
# reach the lesson could never land. The stain stays where it was.
static func _free_bollard(m: Node2D) -> void:
	if m.hydrants.is_empty():
		return
	var at: Vector2 = m.hydrants[0].pos
	if not m.marks.has(at):
		return
	m.marks.erase(at)
	m.puddles.append({"pos": at + Vector2(6.0, 10.0), "r": 6.0})
	m._update_hud()


# The ledge lesson: a hop straight across the ledge puts her up on it and off
# again at once, with the ride's name shouted and nothing counted. Say what
# was missing. (A fall says so itself.)
static func _tick_ledge(m: Node2D) -> void:
	var up: bool = m.grind.active
	if up and not bool(m.tut_on_ledge):
		m.tut_ledge_rides = int(m.grinds_landed)
	elif bool(m.tut_on_ledge) and not up and int(m.grinds_landed) == int(m.tut_ledge_rides) \
			and absf(float(m.grind.lean)) < m.grind.LIMIT:
		m.feed.say(I18n.t("w_tut_run_along"), m.EventFeed.Tone.LOUD)
	m.tut_on_ledge = up


# The swing lesson: a leash wound round the post without a swing leaves her a
# short rope and no run-up. Caught that way for a while, she is told how out:
# back round the post the way she came.
static func _tick_caught(m: Node2D, delta: float) -> void:
	var post: Vector2 = vault_post()
	var caught: bool = m.leash.static_contacts > 0 and m.leash.contact_pole.distance_to(post) < 4.0 		and float(m.vault_t) <= 0.0 and m.dog.global_position.distance_to(post) < CAUGHT_R
	m.tut_caught_t = float(m.tut_caught_t) + delta if caught else 0.0
	if float(m.tut_caught_t) >= CAUGHT_S:
		m.tut_caught_t = -CAUGHT_AGAIN
		m.feed.say(I18n.t("w_tut_leash_caught"), m.EventFeed.Tone.LOUD)


# A lesson done round a post (the swing, the tetherball) can leave the leash
# wound on it while your human walks on to the next station: she was pinned to
# the post, with a card up asking for something out of her reach. That post is
# behind them both, so they lift the leash off it.
static func _tick_left_on(m: Node2D, delta: float, station: float) -> void:
	var post: Vector2 = m.leash.contact_pole
	var left_on: bool = int(m.leash.pole_contacts) > 0 and is_finite(post.y) \
			and post.y > station + HOLD_BACK + LEFT_ON_PAST \
			and m.human.global_position.y < post.y - LEFT_ON_PAST
	# and one she has wound on herself, hauling away from it: on a walk that
	# whirls them, but braced at a lesson nobody moves, and there she stood
	if not left_on and int(m.leash.pole_contacts) > 0 and float(m.vault_t) <= 0.0 \
			and m.human.tut_holding() and not m.tut_loose() and m._dog_strains():
		if m.dog.global_position.distance_to(m.tut_wound_at) > WOUND_STILL:
			m.tut_wound_at = m.dog.global_position
			m.tut_left_on_t = 0.0
		left_on = true
	m.tut_left_on_t = float(m.tut_left_on_t) + delta if left_on else 0.0
	if float(m.tut_left_on_t) >= LEFT_ON_S:
		m.tut_left_on_t = 0.0
		m.leash.furniture_lift_t = LEFT_ON_LIFT_S
		m.leash.over_head = true


# The poop lesson brings the urge on as its card comes up (on a walk it comes
# at a spot up the path, which the station's grass was short of), and keeps
# it from running out while the lesson is learned.
static func _tick_poop(m: Node2D) -> void:
	if int(m.poop_state) == 0:
		m.poop_state = 1
		m.urge_timer = m.POOP_URGE_S
		m.float_text(m.dog.global_position, I18n.t("w_uh_oh"), Color(1, 0.9, 0.6))
	elif int(m.poop_state) == 1:
		m.urge_timer = maxf(float(m.urge_timer), POOP_URGE_KEEP)


# The prompt bar's button: skippable, always. A lesson is moved on from; in
# the free practice the same button finishes the First Walk.
static func skip(m: Node2D) -> void:
	if is_free(int(m.tut_step)):
		m._finish_tutorial_walk()
	else:
		advance(m, false)


static func advance(m: Node2D, earned: bool) -> void:
	var was := String(step(int(m.tut_step)).id)
	m.tut_step = int(m.tut_step) + 1
	m.tut_card_t = 0.0
	# the basics done: a card offering the first real walk now, or the tricks
	if was == BASICS_END and not bool(m.tut_basics_seen):
		m.MenuFlow.open_basics(m)
	m.tut_flash = 1.1
	if earned:
		Tips.learned(was)
		m.get_node("/root/Sfx").play("star", 1.15)
		m.bones = int(m.bones) + 2
		m.float_text(m.dog.global_position + Vector2(0.0, -30.0), I18n.t("w_tut_learned_2"), Color(0.7, 1.0, 0.75))
	else:
		m.get_node("/root/Sfx").play("ui", 0.9)
	m._update_hud()


static func update_card(m: Node2D) -> void:
	if not bool(m.started):
		return
	var st := step(int(m.tut_step))
	if String(st.id) == "" or bool(m.finished):
		m.tut_label.visible = false
		m.tut_hint.visible = false
		return
	m.tut_label.visible = true
	m.tut_hint.visible = true
	m.tut_label.text = I18n.of_english(String(st.title))
	var reps := reps_of(int(m.tut_step))
	if reps > 1:
		m.tut_label.text += "  %d/%d" % [mini(done_count(m), reps), reps]
	# the skip button is offered in the card's own prompt bar (event_feed.gd),
	# never written into the sentence
	m.tut_skippable = true
	m.tut_skip_label = skip_label(int(m.tut_step))
	m.tut_hint.text = Prompts.fill(I18n.of_english(body_of(m, st)))
	# a green flash of acknowledgement as each lesson lands
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	var glow: float = clampf(float(m.tut_flash), 0.0, 1.0) if flashes_on else 0.0
	m.tut_label.modulate = Color(1, 1, 1).lerp(Color(0.6, 1.0, 0.65), glow)
