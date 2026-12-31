extends CharacterBody2D

const Solids := preload("res://systems/solids.gd")
const Gait := preload("res://entities/gait.gd")
const LeashHand := preload("res://entities/leash_hand.gd")
const HumanLook := preload("res://entities/human_appearance.gd")
const GroundSigns := preload("res://systems/ground_signs.gd")
const SkyLook := preload("res://systems/sky.gd")

# The human. Dead weight with a phone. Walks north on autopilot,
# occasionally does something stupid. Telegraphs it first, to be fair.

enum HState { WALK, STOPPED, DRIFT, DASH, SELFIE, FILM, SIGNAL, CALL, WHIRL, GO_POOP, BAG, GO_BIN, TOSS, STUMBLE, FALLEN, GOAL }

const WALK_SPEED := 92.0
# the walk from above: how far each shoe swings ahead of and behind the hip,
# how far the shoulders roll back against it, and how much of the body's
# sway the head carries
const STRIDE := 12.0
const GAIT_PX := 0.08          # radians of the walk cycle a pixel walked
# One hand has the leash's reel and the other the phone. The leash hand is on
# whichever side the leash leaves from, this far round from the way they face
# (radians: clear of the phone in front, no further back than an arm goes), so
# the strap never runs out under them. It is where the rope really ends
# (leash.hand_offset), as the other dog walkers' is.
const HAND_DRAG := 4.0         # px further out, hauled on
const HAND_PICK := 6.0         # px further out, down with the bag
const HAND_POST := 14.0        # px the hand keeps from a post's middle (leash.POLE_PAD and a bit)
const BAG_WHITE := Color(0.9, 0.9, 0.92)
# a fall from above: how long they lie there, how long the sprawl takes to
# open out, and how long the dust they kick up hangs
const FALL_TIME := 1.6
const FALL_SETTLE := 0.25
const FALL_DUST_T := 0.45
# the last part of a fall: they gather their legs, grab the phone and get up
const FALL_RISE := 0.45
# a sunhat's brim reaches past the hands: they hold the phone this much further
# out, so it stays in their hands and not on the hat
const BRIM_REACH := 9.0
# a stumble from above: the arms windmill, the phone is juggled, the body
# lurches the way they were thrown; fades out over its last STUMBLE_FADE s
const STUMBLE_FLAIL := 15.0
const STUMBLE_LURCH := 4.0
const STUMBLE_FADE := 0.25
const SHOULDER_ROLL := 2.4
const HEAD_FOLLOW := 0.6
# seconds without getting closer to the poop before they let it lie
const POOP_GIVE_UP := 2.5
# the whirl's orbit radius, and how fast it tightens onto it from wherever
# the owner was when it began (px/s)
const WHIRL_R := 38.0
const WHIRL_TIGHTEN := 200.0
var whirl_r := WHIRL_R
# The whirl, tuned. Spin-up is rad/s^2: a base rate plus whatever the dog is
# pulling with (main.gd feeds whirl_pull the leash tension, so the pole works
# as a pulley), and the pull fades over the frames after it stops.
const WHIRL_SPIN_BASE := 7.0
const WHIRL_SPIN_PER_PULL := 0.009
# slow enough round (half a second) that the way they will fly can be read off
# the ground and let go at (WHIRL_LET_GO)
const WHIRL_OMEGA_MAX := 13.0
const WHIRL_PULL_DECAY := 0.9
# how much faster than the orbit she spins on the spot, for the look of it
# the omega an orbit starts at, whatever she came in with: slow enough that
# the lift-off reads before it whips round
const WHIRL_OMEGA_START := Vector2(5.0, 9.0)
# a whoosh every time she comes round, higher the faster she goes
const WHIRL_SWISH_PITCH := Vector2(0.75, 1.5)
# the fling: px/s per rad/s of orbit, floored and capped
const WHIRL_FLING_PER_OMEGA := 73.0
const WHIRL_FLING_MIN := 360.0
const WHIRL_FLING_MAX := 950.0
# Release. The launch is the tangent, once it points within this cone of the
# dog - the wait is what aims it, so there is nothing to correct. The wait is
# mostly BEFORE the wound-turn budget: from WHIRL_EARLY_ARC short of it (at
# most WHIRL_EARLY_SHARE of the budget), because a release a little early
# leaves the leash wound the way she is already going, which the launch peels
# off, while every bit of orbit past the budget winds it back on the other way
# and arrests the fling against the post (tools/leash_audit.gd: 0.6 of a turn
# of grace there left a fifth of flung humans pinned to the post). If the
# tangent never points at the dog she orbits at most WHIRL_EXTRA_ARC past the
# budget, and only THAT launch leans toward the dog, by at most
# WHIRL_BLEND_MAX - under a quarter turn, so a lean can never reach the far
# side of the radius and reverse the way she was going round.
const WHIRL_AIM_COS := 0.5
const WHIRL_EARLY_ARC := 0.5 * TAU
const WHIRL_EARLY_SHARE := 0.4
const WHIRL_EXTRA_ARC := 0.15 * TAU
const WHIRL_BLEND_MAX := PI / 3.0
# The orbit's own timer, and the bail: a whirl that outlives the timer, or one
# whose pole stops being somewhere she could be wound on, staggers out along
# the tangent she is already on instead of being flung.
const WHIRL_TIMEOUT := 3.5
const WHIRL_LOSE_R := 140.0
const WHIRL_BAIL_MIN := 60.0
const WHIRL_BAIL_SPEED := 260.0
const WHIRL_BAIL_STUMBLE := 0.7
# The aimed whirl (PoLR 2's docs/specs/whirl.md). From WHIRL_LET_GO of a turn
# the ground shows the way they would fly this instant, and a fresh tap of
# "plant" lets them go that way; nobody tapping, the orbit above decides.
# WHIRL_SUPER round and it is a super whirl: they leave spinning, arms out,
# bowling over what they pass (sweep_vel, fling_force).
const WHIRL_LET_GO := 0.35 * TAU
const WHIRL_SUPER := 1.5 * TAU
const SUPER_SPIN := 26.0          # rad/s at full tilt
const SUPER_FORCE := 1.5          # what a statue feels of it, against a plain fling
const SUPER_REACH := 24.0         # px further out loose things are caught
const AIM_LEN := Vector2(110.0, 190.0)   # px the aim reaches, from first to super
var let_go := false               # flung by her tap, not when the coil ran out
var super_whirl := false
var super_angle := 0.0
var _super_chimed := false
# how long she reads as stretched out along a fling after one. Cosmetic.
const WHIRL_STRETCH_T := 0.35
# where her hand is on the leash, as entities/leash.gd clips the rope to it
const WHIRL_HAND := Vector2(9.0, -16.0)
const PANIC_SPEED := 230.0

# how far before and after an island the owner is already on its side
const ISLAND_LEAD := 400.0
# Island with "face": an island he must not walk into end on. Still across
# its end within FACE_CLEAR of its rect, he only crosses; nearer than
# FACE_BACK, he backs off as he crosses (the rect is grown past his radius)
const FACE_CLEAR := 50.0
const FACE_BACK := 15.0
# main.owner_keepouts: from KEEPOUT_LEAD before one until KEEPOUT_TRAIL past
# its far side, he aims at least KEEPOUT_GAP clear of its aisle-side face
const KEEPOUT_LEAD := 200.0
const KEEPOUT_TRAIL := 30.0
const KEEPOUT_GAP := 40.0
# ...and how far before a narrow the owner lines up for it
const NARROW_LEAD := 480.0
# how far short of a lesson's stop the owner starts drifting to its standing x
const TUT_STAND_LEAD := 420.0
var state: HState = HState.WALK
var state_t := 0.0
var event_timer := 4.0
var telegraph_t := 0.0
const SAID_S := 3.5   # how long a line stays up while they walk on
var said_t := 0.0
var pending_event: HState = HState.STOPPED
# a dash is decided as it is telegraphed, so the ground can show where to:
# the offset from where they stand (or the bench) it bolts for
var pending_dash_off := Vector2.ZERO
var pending_dash_bench: Variant = null
var pending_dash_set := false
# A hazard may reserve the bubble for its warning beat. Owner events and the
# reel wait, so the promised warning cannot be overwritten before it lands.
var external_warning_t := 0.0
var drift_dir := 1.0
var dash_target := Vector2.ZERO
var pending_bench := false
var sit_after_dash := false
var iframes := 0.0
var halt_t := 0.0
var pull_cd := 0.0
var reel_timer := 5.0
# The reel is telegraphed like every other owner event: "Click!" first, and
# the new length only REEL_WARN later, so the change never lands unseen.
const REEL_WARN := 0.8
# The reel answers her manners, never chance: below REEL_SHORT_AT patience
# your human reels her in, at REEL_LONG_AT or more they let some out, and in
# between it stays put. Never while she swings round a post.
const REEL_SHORT_AT := 0.6
const REEL_LONG_AT := 0.9
const REEL_MIN := 170.0
const REEL_MAX := 430.0
const REEL_STEP := 20.0   # a click smaller than this is not worth one
const TELEGRAPH := 0.8         # s every event is telegraphed before it fires
var reel_pending_t := 0.0
var reel_pending_len := 0.0
var whirl_pole := Vector2.ZERO
var whirl_dir := 1.0
var whirl_omega := 0.0
var whirl_angle := 0.0
var whirl_turns := 0.0
# signed angular progress round whirl_pole in the direction committed at
# arming. It only grows, and nothing resets it: the budget is the turn count
# the rope was wound by, swept once, one way.
var whirl_unwound := 0.0
var whirl_pull := 0.0
var just_flung := false
var whirl_flung_t := 0.0
# set when an orbit was abandoned rather than flung, so main.gd can keep the
# rope slipping while she staggers clear without paying her for a fling
var whirl_bailed := false
# where the last whoosh of the orbit was, as an angle round the pole
var _swish_at := 0.0
var face_dir := Vector2.UP
var hgait := 0.0
# Draw-only motion for terminal beats; gameplay state remains at the caught
# transform until the loss card or a continue.
var presentation_offset := Vector2.ZERO
var presentation_rotation := 0.0
# a cutscene's walking speed (systems/arrival.gd): the body is frozen and
# moved by presentation_offset, so velocity is zero, but the legs still step
var presentation_speed := 0.0
# 0 the phone is out in front, 1 it is in the pocket (the arrival home)
var phone_away := 0.0
var chain_target := Vector2.ZERO
var carrying_bag := false
var bin_stuck_t := 0.0
# seconds heading for the poop without getting any closer to it
var poop_stuck_t := 0.0
var poop_last_d := INF
# THE PHONE CALL: once a walk the owner takes a call and stops dead for an
# age. Their obliviousness stops being an obstacle and becomes the dog's
# window - see main.gd, which lets the leash right out for the duration.
var call_used := false
var call_total := 0.0
var wading := false
var pond_bank_x := 0.0
var homeward := false
# the tutorial holds the owner here (north of it is where they stop); -INF off
var tut_hold_y := -INF
# the first lessons of the First Walk: no phone event of any kind
var tut_quiet := false
var tut_hold_x := INF
# waiting at the patience lesson, they still keep score of the leash
var tut_mind := false
# waiting at a lesson, they hold their ground: dragged further than this past
# their spot, they walk back to it (main.gd braces them against the pull)
const HOLD_ROUND := 1.5          # between tries at a way round to where they are held
const HOLD_NEAR := 60.0          # and how far below the line they start one
var hold_round_t := 0.0
const TUT_HOLD_SLACK := 30.0
var parked := false
var park_target := Vector2.ZERO
var park_throw_t := 0.0
var strain := false
# Being dragged, shown: when the leash is taut and they are moving somewhere
# other than where they are walking, they turn to the pull, brace their feet,
# lean back, reach along the leash and scuff dust at their heels, instead of
# "walking" cheerfully towards the dog. Presentation only.
const DRAG_MIN := 50.0      # px/s of motion away from where they mean to go
const DRAG_EASE := 5.0
var walk_intent := Vector2.ZERO
# Walking into something (a bin, a stall, a post) they would otherwise press
# against for ever: blocked for STUCK_T while meaning to walk, they sidestep
# along it for SIDESTEP_T, and for as long as it still blocks them up to
# SIDESTEP_MAX; the way that is more forward, or with nothing to choose,
# toward the middle of the path. Blocked again within SIDESTEP_KEEP, they keep
# to the side they chose, so they do not dither either side of a wide thing.
const STUCK_T := 0.3
const SIDESTEP_T := 0.55
const SIDESTEP_MAX := 2.0
const SIDESTEP_KEEP := 1.5
const STUCK_SPEED := 0.35   # moving at under this share of what they meant
var stuck_t := 0.0
var sidestep_t := 0.0
var sidestep_total := 0.0
var sidestep_keep_t := 0.0
var sidestep_dir := Vector2.ZERO
var sidestep_was := Vector2.ZERO
# Walking round what the leash went through (LeashCaught.threaded): lifted over
# it, the shortest way past. Empty while they are not
const ROUND_S := 7.0            # given up on after this
const ROUND_PAST := 70.0        # this far on past where they stood: round it
const ROUND_BODY := 14.0
# the room a chore's way round leaves them: more than their own body's 15, or
# they lean on what they are walking round and crawl along it
const CHORE_BODY := 17.0
const ROUND_CELL := 10.0
const ROUND_WIDE := 24          # cells to either side
const ROUND_BACK := 8           # cells back the way they came
const ROUND_SPEED := 85.0
var round_way := PackedVector2Array()
var round_t := 0.0
const SIDESTEP_DEAD := 0.2
var sidestep_dead_t := 0.0
# the faces they have met in the last TOUCH_MEMORY: [normal, time left]. In a
# crook they bear on one side and then the other, seldom both in one frame
const TOUCH_MEMORY := 0.5
var _touching: Array = []
# out of a crook, they hold to that side of it this long before the dog's pull
# or the path may draw them across again, or they dropped straight back in
const CROOK_HOLD := 2.0
var crook_t := 0.0
var crook_side := 0.0
# Held against a post by the rope rather than walking into it: their own slide
# may touch nothing on most frames, so the hand's rope contact counts as
# blocked too, and they step round on the dog's side (_check_stuck). Only
# against its face (from PIN_TOUCH, a solid post's radius plus theirs, less
# some give) with the leash taut: standing over a post nobody bumps into,
# nothing is pressing them anywhere
const PIN_TOUCH := 18.0
const PIN_REACH := 40.0
const PIN_MEMORY := 0.25
var pin_pole := Vector2(INF, INF)
var pin_mem_t := 0.0
var drag_amt := 0.0
var drag_dir := Vector2.DOWN
var panic := false
# THE LEASH CONVERSATION. Your human answers the leash like a person, not a
# fridge: a steady, moderate pull leads them (sideways across the path, a bit
# quicker if it is the way they are going, slower and waiting if it is back);
# hard, constant hauling wears their patience down, and when it runs out it is
# a telegraphed "Hey!" and a correction - a step back and a short leash. Dug in
# when it lands, it is them that stumbles. A slack leash builds patience back,
# and a patient human lets the reel out longer. They wait while she does her
# business. Tuning by playtest.
# Dia de Partit's river. 1 and 0 on every other walk. Pace and aim only:
# the accel in _walk is the motor, and the crowd never touches it.
const CROWD_PACE_MIN := 0.92
const CROWD_PACE_MAX := 1.18
var crowd_pace := 1.0
var crowd_shift := 0.0
# the match, once kick-off has come (systems/match_day.gd). Pace only.
const MATCH_PACE_MIN := 0.88
var match_on := false
var match_pace := 1.0
# walk modules may drop this for a soft live crowd (Tarragona castellers):
# 1 is normal; below that they crawl without touching the motor
const WALK_PACE_MIN := 0.12
var walk_pace := 1.0
# the away goal: they walk it off, they do not plant
var slump_t := 0.0
const GOAL_HOLD := 1.6
var score_bug: Label
var bar_done := false
var bar_armed := false
var bar_watching := false
var mutter_t := 5.0
var mutter_i := 0
const MUTTERS: Array[String] = ["Come on, come on...", "Come on, ref!", "No, no, no!"]
const GIVE_FULL := 520.0       # rope tension at which they give way fully
const GIVE_LAT := 150.0        # px across the path a full pull leads them
const GIVE_FWD := 0.35         # pulled their way: up to this much quicker
const GIVE_BACK := 0.65        # pulled back: up to this much slower
const PULL_EASE := 2.5         # 1/s: how fast the felt pull follows the rope
# LEADING, as the lead goal counts it: drawn across the path by a pull at
# least this much of a full give, and never so hard it costs patience. A dog
# walking straight ahead pulls along the path, not across it.
const LEAD_ACROSS := 0.4
const PATIENCE_HARD := 760.0   # tension above which patience drains (leading is full at GIVE_FULL)
const PATIENCE_DRAIN := 0.17   # per second at a hard pull
const PATIENCE_BACK := 1.25    # drain times this when she pulls them back the way they came
const PATIENCE_REFILL := 0.28  # per second with the leash easy (visibly cools the ring in ~2.5 s)
const PATIENCE_EASE := 0.6     # s the leash must stay easy before patience builds back, so tugging adds up
const PATIENCE_WARN := 0.45    # below this they glance up and grumble
const CORRECT_WARN := 0.8      # the "Hey!" telegraph, as every owner event
const CORRECT_HAUL := 240.0    # px/s they step back with
const CORRECT_REEL := 0.65     # the leash, cut to this much of its length
const CORRECT_REST := 0.7      # patience after a correction
const CORRECT_GRACE := 8.0     # s after a correction before patience drains again
# their temper, on the ground round their feet (systems/ground_signs.gd): a
# gauge that fills as patience runs down, saffron turning red, then through
# the "Hey!" a red ring closing in, the yank landing as it closes
const ANNOY_SHOW := 0.8        # patience below which the gauge begins
const ANNOY_RED := 0.15        # patience at which it is full and red
const ANNOY_R := 26.0          # px, the ring's radius round their feet
const ANNOY_FLASH := 9.0       # Hz of the closing red ring's pulse
const REACH_ALPHA := 0.55      # the reel's next length, at its strongest
const WAIT_MAX := 4.0          # s they wait while she does her business
const BROWSE_NEAR := 110.0     # px from the dog a detour gallery's browser stops
const BROWSE_PACE := 0.55      # of WALK_SPEED, ambling after her in a gallery
var felt_pull := Vector2.ZERO
# seconds she has led them across the path this walk (LEAD_ACROSS)
var led_s := 0.0
var _pull_now := Vector2.ZERO
var patience := 1.0
var easy_t := 0.0              # s the leash has been easy
# the away column is carrying them south. Refreshed while they stand in it.
var march_t := 0.0
# on Montjuïc they wear a sunhat, until a gust takes it (montjuic.blow_hat)
var hat_off := false
var correct_t := 0.0
var glance_t := 0.0
var grumbled := false
var waited := 0.0
var grace_t := 0.0
# the dog was already dug in when the HEY went up: bracing then is no answer
# to the telegraph, so it earns nothing (holding plant cannot farm the reward)
var planted_at_hey := false
var ice := false
var wobble_seed := 0.0
var main: Node2D
var bubble: Label


func setup(m: Node2D) -> void:
	main = m


func _ready() -> void:
	z_index = 10
	# their signs lie on the ground, under the leash (z 5): their own node
	_ground = GroundSigns.attach(self, _draw_ground)
	collision_layer = 4
	collision_mask = 1
	wobble_seed = randf() * 10.0
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 15.0
	cs.shape = sh
	add_child(cs)
	# what the owner is about to do, telegraphed: this Label holds the line and
	# when it shows; main draws it, in the bubble every voice in the world uses
	# (world/speech_bubble.gd, laid out by world/pops_layer.gd), so the Label
	# itself is never seen
	bubble = Label.new()
	bubble.self_modulate = Color(1, 1, 1, 0)
	bubble.position = Vector2(-60, -92)
	bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_theme_font_size_override("font_size", 15)
	bubble.add_theme_color_override("font_color", Color(0.12, 0.11, 0.12))
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.98, 0.97, 0.94)
	bsb.set_corner_radius_all(9)
	bsb.content_margin_left = 9
	bsb.content_margin_right = 9
	bsb.content_margin_top = 2
	bsb.content_margin_bottom = 3
	bsb.shadow_color = Color(0, 0, 0, 0.2)
	bsb.shadow_size = 3
	bubble.add_theme_stylebox_override("normal", bsb)
	bubble.visible = false
	add_child(bubble)
	# the score in the corner of the phone, once the match is on
	score_bug = Label.new()
	score_bug.text = "0-0"
	score_bug.position = Vector2(14, -78)
	score_bug.add_theme_font_size_override("font_size", 11)
	score_bug.add_theme_color_override("font_color", Color(0.16, 0.38, 0.18))
	score_bug.visible = false
	add_child(score_bug)


func is_fallen() -> bool:
	return state == HState.FALLEN


func tick(delta: float) -> void:
	walk_intent = Vector2.ZERO
	iframes = maxf(0.0, iframes - delta)
	pull_cd = maxf(0.0, pull_cd - delta)
	halt_t = maxf(0.0, halt_t - delta)
	# counted here, whatever they are doing: the leash is held up until it ends
	if not round_way.is_empty():
		round_t += delta
		if round_t > ROUND_S or state in [HState.FALLEN, HState.WHIRL]:
			round_way.clear()
	whirl_flung_t = maxf(0.0, whirl_flung_t - delta)
	state_t -= delta
	# a line said while they simply walk on is over in a few seconds ("Forget
	# it." stayed up through the whole of a boss)
	if state == HState.WALK and telegraph_t <= 0.0:
		said_t += delta
		if said_t > SAID_S:
			bubble.visible = false
	slump_t = maxf(0.0, slump_t - delta)
	# parked at the off-leash area: shuffle to the bench, then play
	# fetch - throwing the ball out for the dog to bring back
	# (they get up from it for her business, below, and come back)
	if parked and state not in [HState.GO_POOP, HState.BAG]:
		park_throw_t = maxf(0.0, park_throw_t - delta)
		var to_seat := park_target - global_position
		if to_seat.length() > 6.0:
			velocity = to_seat.normalized() * 70.0
			move_and_slide()
		else:
			velocity = Vector2.ZERO
		if park_throw_t <= 0.0 and not bubble.visible:
			_show_bubble("...")
		_rest(delta)
		return
	# spooked witless (the "bolt" chase): the owner forgets the phone and
	# SPRINTS for home, dragging the dog behind them - the leash flips from
	# your tool into a tow-rope you are on the wrong end of
	if panic:
		velocity = velocity.move_toward(Vector2(0, PANIC_SPEED), 800.0 * delta)
		move_and_slide()
		face_dir = Vector2.DOWN
		hgait += delta
		if not bubble.visible:
			_show_bubble(I18n.t("w_aah"))
		return
	# strain is cleared and re-set by main.gd/_apply_leash each frame
	match state:
		HState.FALLEN:
			velocity = Vector2.ZERO
			if state_t <= 0.0:
				state = HState.WALK
				rotation = 0.0
				iframes = 1.5
		HState.STUMBLE:
			velocity = velocity.move_toward(Vector2.ZERO, 550.0 * delta)
			move_and_slide()
			if super_whirl:
				super_angle += whirl_dir * SUPER_SPIN * clampf(velocity.length() / 500.0, 0.25, 1.0) * delta
				# still dizzy-round as they slow, then back to a stumble
				if velocity.length() < 90.0:
					_end_super()
			if state_t <= 0.0:
				_end_super()
				state = HState.WALK
		HState.STOPPED:
			velocity = velocity.move_toward(Vector2.ZERO, 320.0 * delta)
			move_and_slide()
			if state_t <= 0.0:
				state = HState.WALK
				bubble.visible = false
		HState.SELFIE:
			# shuffles backward for a better angle, oblivious
			velocity = velocity.move_toward(Vector2(0, 22.0), 220.0 * delta)
			move_and_slide()
			if state_t <= 0.0:
				state = HState.WALK
				bubble.visible = false
		HState.FILM:
			# walks backwards while filming, weaving
			var sway := sin(main.elapsed * 4.0) * 30.0
			velocity = velocity.move_toward(Vector2(sway, 62.0), 220.0 * delta)
			move_and_slide()
			if state_t <= 0.0:
				state = HState.WALK
				bubble.visible = false
		HState.GOAL:
			# rooted: two hops on the spot, then they remember the phone
			var hop := sin((GOAL_HOLD - maxf(state_t, 0.0)) / 0.8 * TAU)
			velocity = Vector2(0.0, -hop * 70.0)
			move_and_slide()
			if state_t <= 0.0:
				state = HState.WALK
				velocity = Vector2.ZERO
				bubble.visible = false
		HState.CALL:
			# planted, one hand to the ear, shifting their weight. They are
			# not going anywhere and they are not watching the dog.
			var shuf := sin(main.elapsed / 0.9) * 6.0
			velocity = velocity.move_toward(Vector2(shuf, 0.0), 180.0 * delta)
			move_and_slide()
			_chat(delta)
			if state_t <= 0.0:
				state = HState.WALK
				bubble.visible = false
		HState.SIGNAL:
			# no bars: plants and holds the phone aloft, wandering a step in
			# hope of a signal - a dead stop as far as the dog is concerned
			var hunt := sin(main.elapsed * 2.5) * 10.0
			velocity = velocity.move_toward(Vector2(hunt, 0.0), 260.0 * delta)
			move_and_slide()
			if state_t <= 0.0:
				state = HState.WALK
				bubble.visible = false
		HState.GO_POOP:
			# duty overrides doomscrolling: walk to the scene
			var to_poop := chain_target - global_position
			# wedged, or held off by the leash: judged frame to frame, after
			# the leash has had its say, and they let it lie rather than walk
			# at it forever
			if to_poop.length() > poop_last_d - 0.2:
				poop_stuck_t += delta
			else:
				poop_stuck_t = maxf(0.0, poop_stuck_t - delta)
			poop_last_d = to_poop.length()
			if poop_stuck_t > POOP_GIVE_UP:
				poop_stuck_t = 0.0
				state = HState.WALK
				main.on_poop_unreachable()
				_show_bubble(I18n.t("w_forget_it"))
			elif to_poop.length() < 22.0:
				poop_stuck_t = 0.0
				state = HState.BAG
				state_t = 2.0
				velocity = Vector2.ZERO
				_show_bubble(I18n.t("w_bagging_it"))
			else:
				velocity = velocity.move_toward(_way_to(chain_target) * 120.0, 300.0 * delta)
				move_and_slide()
		HState.BAG:
			velocity = Vector2.ZERO
			if state_t <= 0.0:
				carrying_bag = true
				main.on_business_picked()
				if main.bins_in_reach(global_position):
					chain_target = main.nearest_bin(global_position)
					state = HState.GO_BIN
					_show_bubble(I18n.t("w_where_s_a_trash_can"))
				else:
					# off the leash: the bag goes back to the bench with them,
					# and in a bin on the way home
					state = HState.WALK
					bubble.visible = false
		HState.GO_BIN:
			var to_bin := chain_target - global_position
			var before_x := global_position
			# close enough, OR wedged against something (a parked van):
			# a stuck owner just lobs the bag from where they stand
			if to_bin.length() < 70.0 or bin_stuck_t > 1.2:
				state = HState.TOSS
				state_t = 0.55
				velocity = Vector2.ZERO
				face_dir = to_bin.normalized()
				bin_stuck_t = 0.0
				_show_bubble(I18n.t("w_in_it_goes"))
			else:
				velocity = velocity.move_toward(_way_to(chain_target) * 120.0, 300.0 * delta)
				move_and_slide()
				if global_position.distance_to(before_x) < 0.6:
					bin_stuck_t += delta
				else:
					bin_stuck_t = 0.0
		HState.TOSS:
			velocity = Vector2.ZERO
			if state_t <= 0.0:
				carrying_bag = false
				bubble.visible = false
				main.toss_bag(global_position + face_dir * 14.0, chain_target)
				state = HState.STOPPED
				state_t = 0.8
		HState.WHIRL:
			# cartoon tetherball: choreographed accelerating orbit that
			# runs for exactly as many turns as the rope was wound, the one
			# way it committed to at arming (the rope free-slips along
			# underneath). Pulling harder spins it up faster - the leash as
			# a pulley.
			if state_t <= 0.0 or not _whirl_pole_ok():
				# out of time, or the pole is not where the orbit is any
				# more: leave under control instead of orbiting nothing
				bail_whirl()
			else:
				whirl_omega = minf(whirl_omega + (WHIRL_SPIN_BASE + whirl_pull * WHIRL_SPIN_PER_PULL) * delta,
					WHIRL_OMEGA_MAX)
				whirl_pull *= WHIRL_PULL_DECAY
				var was := whirl_angle
				whirl_angle += whirl_dir * whirl_omega * delta
				whirl_unwound += whirl_dir * (whirl_angle - was)
				whirl_r = move_toward(whirl_r, WHIRL_R, WHIRL_TIGHTEN * delta)
				global_position = whirl_pole + Vector2.from_angle(whirl_angle) * whirl_r
				velocity = Vector2.from_angle(whirl_angle + whirl_dir * PI / 2.0) * whirl_omega * whirl_r
				# held out flat at the end of the leash: the hand, where the rope
				# is clipped (leash.hand_offset), always toward the pole, so the
				# rope runs straight from her grip and her body flies out
				# behind it (_draw_whirl_body)
				rotation = (whirl_pole - global_position).angle() - WHIRL_HAND.angle()
				if whirl_unwound >= WHIRL_SUPER and not _super_chimed:
					_super_chimed = true
					Sfx.play("star", 1.3, -6.0)
				if absf(whirl_angle - _swish_at) >= PI:
					_swish_at = whirl_angle
					var f := clampf(whirl_omega / WHIRL_OMEGA_MAX, 0.0, 1.0)
					Sfx.play("fling", lerpf(WHIRL_SWISH_PITCH.x, WHIRL_SWISH_PITCH.y, f), -14.0 + 6.0 * f)
				# Orbit the wound amount, releasing the first time the tangent
				# sweeps at the dog from WHIRL_EARLY_ARC short of it and at most
				# WHIRL_EXTRA_ARC past it (over-orbiting re-wraps the rope the
				# other way and the fling gets arrested). The ordinary release has nothing left to
				# decide: the orbit waited for the tangent, so the tangent IS
				# the launch. Only the launch the cap forces leans, and if even
				# a full lean would throw her away from the dog there is no
				# fling to be had and she staggers out instead.
				if can_let_go() and Input.is_action_just_pressed("plant") and not main.auto_walk:
					let_go = true
					release_whirl()
				elif whirl_unwound >= whirl_turns - minf(WHIRL_EARLY_ARC, whirl_turns * WHIRL_EARLY_SHARE):
					var tangent := Vector2.from_angle(whirl_angle + whirl_dir * PI / 2.0)
					var aim := _aim_at_dog()
					if aim != Vector2.ZERO and tangent.dot(aim) > WHIRL_AIM_COS:
						release_whirl()
					elif whirl_unwound >= whirl_turns + WHIRL_EXTRA_ARC:
						if whirl_can_fling(global_position - whirl_pole, whirl_dir, aim):
							release_whirl(1.0)
						else:
							bail_whirl()
		_:
			if state == HState.DASH and state_t <= 0.0:
				_end_dash()
			_walk(delta)
	_events(delta)
	_converse(delta)
	_fiddle_with_reel(delta)
	_track_drag(delta)
	# face the direction of travel - except when deliberately walking
	# backwards (filming, backing up for a selfie)
	hgait += velocity.length() * delta * GAIT_PX
	if velocity.length() > 12.0:
		var ft := velocity.normalized()
		if state == HState.FILM or state == HState.SELFIE:
			ft = -ft
		# looking up from the phone at her, and longer while a "Hey!" winds up
		if (glance_t > 1.6 or correct_t > 0.0) and main != null:
			var at: Vector2 = main.dog.global_position - global_position
			if at.length() > 1.0:
				ft = at.normalized()
		face_dir = face_dir.slerp(ft, minf(8.0 * delta, 1.0))
		if face_dir.length() < 0.1:
			face_dir = ft
		else:
			face_dir = face_dir.normalized()


# Off the leash on the bench there is nothing to mind: any temper cools as it
# would on an easy leash, and a "Hey!" that was coming is dropped.
func _rest(delta: float) -> void:
	_pull_now = Vector2.ZERO
	felt_pull = Vector2.ZERO
	correct_t = 0.0
	easy_t += delta
	if easy_t >= PATIENCE_EASE:
		patience = minf(1.0, patience + PATIENCE_REFILL * delta)
	if patience > PATIENCE_WARN + 0.15:
		grumbled = false


func _converse(delta: float) -> void:
	felt_pull = felt_pull.lerp(_pull_now, minf(PULL_EASE * delta, 1.0))
	_pull_now = Vector2.ZERO
	glance_t = maxf(0.0, glance_t - delta)
	grace_t = maxf(0.0, grace_t - delta)
	if external_warning_t > 0.0:
		return
	# only a walking owner minds: on a call, in an orbit, down or held for a
	# lesson they are not keeping score
	var minding := state in [HState.WALK, HState.DRIFT] and (tut_hold_y == -INF or tut_mind)
	if correct_t > 0.0:
		# something else took over mid-telegraph (an orbit, a fall, a call):
		# the correction is off, and leaves them still short of patience
		if not (state in [HState.WALK, HState.DRIFT]):
			correct_t = 0.0
			patience = maxf(patience, 0.2)
			if bubble.text == I18n.t("w_hey"):
				bubble.visible = false
			return
		correct_t -= delta
		if correct_t <= 0.0:
			_correct()
		return
	if not minding:
		return
	var t := felt_pull.length()
	if t <= PATIENCE_HARD and absf(felt_pull.x) >= GIVE_FULL * LEAD_ACROSS \
			and state == HState.WALK and not bool(main.dog.planted):
		led_s += delta
	if t > PATIENCE_HARD and grace_t <= 0.0:
		var fwd := Vector2(0.0, 1.0 if homeward else -1.0)
		var back := PATIENCE_BACK if felt_pull.dot(fwd) < 0.0 else 1.0
		patience -= PATIENCE_DRAIN * clampf(t / PATIENCE_HARD, 1.0, 2.0) * back * delta
		easy_t = 0.0
	elif not strain:
		easy_t += delta
		if easy_t >= PATIENCE_EASE:
			patience = minf(1.0, patience + PATIENCE_REFILL * delta)
	if patience < PATIENCE_WARN:
		# looking up from the phone: the first warning is a mutter, then a
		# glance at her every couple of seconds
		if not grumbled and telegraph_t <= 0.0:
			grumbled = true
			notice(I18n.t("w_ugh"), 1.0)
		if glance_t <= 0.0:
			glance_t = 2.2
	elif patience > PATIENCE_WARN + 0.15:
		grumbled = false
	if patience <= 0.0 and telegraph_t <= 0.0 and halt_t <= 0.0:
		correct_t = CORRECT_WARN
		planted_at_hey = bool(main.dog.planted)
		_show_bubble(I18n.t("w_hey"), I18n.t("owner_had_enough"))


# How full the ring is for a patience (0 shows nothing, 1 is all the way
# round). Pure, so a test can hold the ramp.
static func annoyance_of(pat: float) -> float:
	return clampf((ANNOY_SHOW - pat) / (ANNOY_SHOW - ANNOY_RED), 0.0, 1.0)


# The temper ring's colour for a patience and a "Hey!" telegraph, alpha its
# strength.
static func annoyance_tint(pat: float, hey_t: float, tsec: float) -> Color:
	var hot := GroundSigns.TEMPER_RED
	if hey_t > 0.0:
		var f := 0.75 + 0.25 * sin(tsec * TAU * ANNOY_FLASH)
		return Color(hot.r, hot.g, hot.b, f)
	var a := annoyance_of(pat)
	if a <= 0.0:
		return Color(hot.r, hot.g, hot.b, 0.0)
	return Color(hot.r, hot.g, hot.b, 0.55 + 0.4 * a)


# The closing red ring's radius through the "Hey!": wide as it starts, onto
# the gauge as the yank lands.
static func hey_ring_radius(hey_t: float) -> float:
	return GroundSigns.closing_radius(ANNOY_R, hey_t, CORRECT_WARN)


# Whether anything is on the ground round them this frame.
func has_ground_sign() -> bool:
	if state == HState.WHIRL:
		return can_let_go()
	return correct_t > 0.0 or telegraph_t > 0.0 or reel_pending_t > 0.0 or annoyance_of(patience) > 0.0


func _draw_ground(gb: ShapeBatch) -> void:
	if not has_ground_sign():
		return
	if state == HState.WHIRL:
		# the way they would fly, let go of now: further the longer they go round
		var charge := clampf(whirl_unwound / WHIRL_SUPER, 0.0, 1.0)
		GroundSigns.chevrons(gb, Vector2.ZERO, whirl_aim().rotated(-rotation) * lerpf(AIM_LEN.x, AIM_LEN.y, charge),
			ANNOY_R, charge, GroundSigns.PHONE)
		return
	var tc := AnimClock.msec() / 1000.0
	var a0 := GroundSigns.top(rotation)
	# the reel's next length, under everything else: her reach once it lands
	if reel_pending_t > 0.0:
		var u := 1.0 - reel_pending_t / REEL_WARN
		var ink := GroundSigns.PHONE
		GroundSigns.reach(gb, Vector2.ZERO, reel_pending_len, Color(ink.r, ink.g, ink.b, REACH_ALPHA * smoothstep(0.0, 0.3, u)))
	if correct_t > 0.0:
		GroundSigns.closing(gb, Vector2.ZERO, ANNOY_R, correct_t, CORRECT_WARN, annoyance_tint(patience, correct_t, tc))
		return
	GroundSigns.gauge(gb, Vector2.ZERO, ANNOY_R, a0, annoyance_of(patience), annoyance_tint(patience, 0.0, tc))
	if telegraph_t > 0.0:
		# a phone event coming: the white ring closes on them, and a dash
		# shows where they will bolt
		var ink := GroundSigns.PHONE
		GroundSigns.closing(gb, Vector2.ZERO, ANNOY_R, telegraph_t, TELEGRAPH, ink,
			annoyance_of(patience) <= 0.0)
		if pending_event == HState.DASH and pending_dash_set:
			var to := (pending_dash_at() - global_position).rotated(-rotation)
			GroundSigns.chevrons(gb, Vector2.ZERO, to, ANNOY_R + 8.0, 1.0 - telegraph_t / TELEGRAPH, ink)


func _correct() -> void:
	if main != null and main.has_method("tip"):
		main.tip("correct")
	patience = CORRECT_REST
	grace_t = CORRECT_GRACE
	grumbled = false
	bubble.visible = false
	# a click already armed would land after this and undo the short leash
	reel_pending_t = 0.0
	var to_dog: Vector2 = main.dog.global_position - global_position
	var away := -to_dog.normalized() if to_dog.length() > 1.0 else Vector2(0.0, 1.0 if homeward else -1.0)
	if main.dog.planted:
		# she was ready for it: the haul meets a dog dug in, and it is him
		# that lurches forward
		state = HState.STUMBLE
		state_t = 0.5
		velocity = -away * 150.0
		if not planted_at_hey:
			main.on_correction_braced(global_position)
		return
	velocity += away * CORRECT_HAUL
	main.set_leash_target(float(main.leash_len) * CORRECT_REEL, true)
	main.on_correction(global_position)


func is_correcting() -> bool:
	return correct_t > 0.0


# She is going round a post on the zoomies, or flying off one: the rope is
# the move, and a click mid-swing would change it under her.
func _dog_swinging() -> bool:
	return float(main.vault_t) > 0.0 or (bool(main.dog.turbo_active) and int(main.leash.static_contacts) > 0)


func _fiddle_with_reel(delta: float) -> void:
	# fiddles with the retractable leash every few seconds, independent of the
	# event system: a "Click!" when her manners call for one
	if external_warning_t > 0.0:
		return
	if reel_pending_t > 0.0:
		reel_pending_t -= delta
		if reel_pending_t <= 0.0:
			# a click due mid-swing waits for her to land
			if _dog_swinging():
				reel_pending_t = delta * 0.5
			else:
				main.set_leash_target(reel_pending_len)
	if tut_hold_y > -INF:
		reel_pending_t = 0.0
		return
	if state in [HState.FALLEN, HState.STUMBLE, HState.WHIRL]:
		return
	reel_timer -= delta
	if reel_timer > 0.0:
		return
	if telegraph_t > 0.0 or correct_t > 0.0 or _dog_swinging():
		reel_timer = 0.5
		return
	reel_timer = randf_range(4.0, 8.0)
	var now: float = float(main.leash_target)
	var want := now
	if patience < REEL_SHORT_AT:
		# fed up: in she comes, the more the crosser they are
		want = maxf(REEL_MIN, now - (REEL_MAX - REEL_MIN) * (0.15 + 0.35 * (REEL_SHORT_AT - patience) / REEL_SHORT_AT))
	elif patience >= REEL_LONG_AT:
		# a nice walk earns slack
		want = minf(REEL_MAX, now + randf_range(40.0, 90.0))
	if absf(want - now) < REEL_STEP:
		return
	reel_pending_len = want
	reel_pending_t = REEL_WARN
	_show_bubble(I18n.t("w_click"))
	var tw := create_tween()
	tw.tween_interval(REEL_WARN + 0.3)
	tw.tween_callback(func() -> void:
		if telegraph_t <= 0.0:
			bubble.visible = false)


# Waiting at a tutorial lesson (main.tut_hold_point): at or past their spot.
func tut_holding() -> bool:
	return tut_hold_y > -INF and not homeward and global_position.y <= tut_hold_y + 10.0


func _walk(delta: float) -> void:
	# the tutorial's owner waits at a lesson (main.TUT_HOLD_BACK): stood still
	# on the phone until it is done, shuffling over to the lesson's spot first
	if _held_off(delta):
		return
	if global_position.y <= tut_hold_y and not homeward:
		var want := Vector2.ZERO
		if tut_hold_x < INF and absf(global_position.x - tut_hold_x) > 6.0:
			want = Vector2(signf(tut_hold_x - global_position.x) * WALK_SPEED * 0.6, 0.0)
		# towed on past their spot: back they go, so the lesson stays in reach
		if global_position.y < tut_hold_y - TUT_HOLD_SLACK:
			want.y = WALK_SPEED * 0.6
		velocity = velocity.move_toward(want, 400.0 * delta)
		move_and_slide()
		return
	if halt_t > 0.0:
		velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
		move_and_slide()
		return
	# a detour gallery (systems/detour.gd) is off the street's route: they
	# browse, ambling after her and stopping near her, so she leads the visit
	# and leaves by the SORTIDA when she chooses, not when they walk her there
	if main.detour_active:
		if state == HState.DRIFT and state_t <= 0.0:
			state = HState.WALK
			bar_watching = false
		var to_dog: Vector2 = main.dog.global_position - global_position
		var browse := Vector2.ZERO
		if to_dog.length() > BROWSE_NEAR:
			browse = to_dog.normalized() * WALK_SPEED * BROWSE_PACE
		velocity = velocity.move_toward(browse, 400.0 * delta)
		move_and_slide()
		return
	# she is doing her business: a decent human waits, for a while
	if main.dog.squat_t > 0.0 or main.dog.peeing:
		waited += delta
		if waited < WAIT_MAX:
			if waited <= delta * 1.5 and telegraph_t <= 0.0 and correct_t <= 0.0:
				notice(I18n.t("w_go_ahead"), 1.4)
			velocity = velocity.move_toward(Vector2.ZERO, 400.0 * delta)
			move_and_slide()
			return
	else:
		waited = 0.0
	# game time, not the wall clock: the weave decides where the owner (and a
	# dragged dog) is across the path, so it must not depend on how long the
	# game took to boot or how fast this machine renders (#6)
	var t: float = main.elapsed
	var speed := WALK_SPEED
	# the path where the owner IS, so the weave follows a bend instead of
	# drifting off the outside of it (El Bosc's pinch, El Mosaic's serpentine)
	var here: Vector2 = main.walk_edges(global_position.y)
	var cx: float = (here.x + here.y) * 0.5
	var half: float = (here.y - here.x) * 0.5
	# where the path splits round an island (El Parc's lake) the owner keeps
	# to its side of it, and starts crossing over early enough to get there.
	# An island may set its own "lead". Where two are in range (El Mercat's
	# stall blocks, each on the other side), the one beside them wins, then
	# the nearest one ahead: the one behind is already passed.
	var isl_pick: Dictionary = {}
	var isl_rank := INF
	var isl_beside := false
	# how hard the owner may cut across the path for the weave; an island
	# with a short cross aisle before it may allow more ("steer")
	var lat_max := 0.8
	var fwd_sign := 1.0 if homeward else -1.0
	for isl: Dictionary in main.islands:
		var ir: Rect2 = isl["rect"]
		var lead: float = float(isl.get("lead", ISLAND_LEAD))
		if global_position.y > ir.position.y - lead and global_position.y < ir.end.y + lead:
			var rank := 0.0
			var ahead_by: float = (ir.position.y - global_position.y) if fwd_sign > 0.0 else (global_position.y - ir.end.y)
			var behind_by: float = (global_position.y - ir.end.y) if fwd_sign > 0.0 else (ir.position.y - global_position.y)
			if ahead_by > 0.0:
				rank = ahead_by
			elif behind_by > 0.0:
				rank = 100000.0 + behind_by
			if rank <= isl_rank:
				isl_rank = rank
				isl_pick = isl
				isl_beside = rank == 0.0
	if not isl_pick.is_empty():
		var pr: Rect2 = isl_pick["rect"]
		var side: float = float(isl_pick["side"])
		# level with it already, he keeps to the side he is on: the other side
		# is through the island, and pressing into its flank pinned him there
		# (a dog that pulled him into El Mercat's other aisle, #153)
		if isl_beside:
			side = 1.0 if global_position.x > pr.get_center().x else -1.0
		elif bool(isl_pick.get("follow", false)) and main != null and main.dog != null:
			# an island with "follow" (Horta's hedge blocks): she has already
			# gone round one side of it, so he goes her way rather than his,
			# where his own side and hers held them both at the hedge's end
			var dp: Vector2 = main.dog.global_position
			var dog_there: bool = dp.y < pr.end.y if fwd_sign < 0.0 else dp.y > pr.position.y
			if dog_there and absf(dp.x - pr.get_center().x) > pr.size.x * 0.5:
				side = 1.0 if dp.x > pr.get_center().x else -1.0
		var lo: float = (pr.end.x + 30.0) if side > 0.0 else (here.x + 30.0)
		var hi: float = (here.y - 30.0) if side > 0.0 else (pr.position.x - 30.0)
		cx = (lo + hi) * 0.5
		half = maxf((hi - lo) * 0.5 + 60.0, 70.0)
		lat_max = float(isl_pick.get("steer", lat_max))
	# where the path narrows to a single line (a plank over a trench) the
	# owner lines up for it early and keeps to it
	# (only on the way up to it and across it: once past, the path is theirs
	# again, or a narrow just before an island would steer them into it)
	for nw: Dictionary in main.narrows:
		var lo_y: float = float(nw["y0"]) - (NARROW_LEAD if homeward else 0.0)
		var hi_y: float = float(nw["y1"]) + (0.0 if homeward else NARROW_LEAD)
		if global_position.y > lo_y and global_position.y < hi_y:
			cx = (float(nw["x0"]) + float(nw["x1"])) * 0.5
			half = (float(nw["x1"]) - float(nw["x0"])) * 0.5 + 60.0
			if state == HState.DASH:
				dash_target.x = clampf(dash_target.x, float(nw["x0"]), float(nw["x1"]))
	var tx := cx + sin(t * 0.35 + wobble_seed) * minf(110.0, half - 60.0)
	if tut_hold_x < INF and global_position.y < tut_hold_y + TUT_STAND_LEAD:
		tx = tut_hold_x
	if state == HState.DRIFT:
		if bar_watching and felt_pull.length() > 500.0:
			state = HState.WALK
			bar_watching = false
		else:
			tx = cx + drift_dir * (half - 70.0)
			speed = 72.0
			if state_t <= 0.0:
				state = HState.WALK
				bar_watching = false
	# forward is up on the way out, down on the walk home
	var fwd_y := 1.0 if homeward else -1.0
	# led by the leash: a steady pull draws them across the path and speeds or
	# slows them along it (the conversation, above)
	if state == HState.WALK or state == HState.DRIFT:
		var hm: float = main.dog.herd_mult() if (main != null and main.dog != null) else 1.0
		var give_lat: float = GIVE_LAT * hm
		var give_fwd: float = GIVE_FWD * (1.0 + (hm - 1.0) * 0.4)
		tx = clampf(tx + clampf(felt_pull.x / GIVE_FULL, -1.0, 1.0) * give_lat + crowd_shift, cx - half + 40.0, cx + half - 40.0)
		var along := felt_pull.y * fwd_y / GIVE_FULL
		speed *= 1.0 + give_fwd * clampf(along, 0.0, 1.0) - GIVE_BACK * clampf(-along, 0.0, 1.0)
		speed *= clampf(crowd_pace, CROWD_PACE_MIN, CROWD_PACE_MAX)
		speed *= clampf(match_pace, MATCH_PACE_MIN, 1.0)
		speed *= clampf(walk_pace, WALK_PACE_MIN, 1.0)
		if slump_t > 0.0:
			speed *= 0.7
	# a solid thing against the path's edge just ahead (El Mercat's wall
	# stalls): he aims wide of it before he meets it, not into its end
	for ko: Rect2 in main.owner_keepouts:
		var ko_ahead: float = (ko.position.y - global_position.y) if homeward else (global_position.y - ko.end.y)
		var ko_behind: float = (global_position.y - ko.end.y) if homeward else (ko.position.y - global_position.y)
		if ko_ahead < KEEPOUT_LEAD and ko_behind < KEEPOUT_TRAIL:
			if ko.get_center().x < (here.x + here.y) * 0.5:
				tx = maxf(tx, ko.end.x + KEEPOUT_GAP)
			else:
				tx = minf(tx, ko.position.x - KEEPOUT_GAP)
	crook_t = maxf(0.0, crook_t - delta)
	if crook_t > 0.0:
		var hold := global_position.x + crook_side * 12.0
		tx = maxf(tx, hold) if crook_side > 0.0 else minf(tx, hold)
	var fwd_amt := 1.0
	# still across the end of the island he is making for: across first, then
	# on. Walking on into its end face, he met its corner column sliding along
	# it and wedged in the corner between the two (El Mercat, #153)
	if not isl_pick.is_empty() and state != HState.DASH:
		var fr: Rect2 = isl_pick["rect"]
		var gap: float = (fr.position.y - global_position.y) if homeward else (global_position.y - fr.end.y)
		if bool(isl_pick.get("face", false)) and global_position.x > fr.position.x and global_position.x < fr.end.x and gap > -FACE_CLEAR and gap < FACE_CLEAR:
			fwd_amt = clampf((gap - FACE_BACK) / (FACE_CLEAR - FACE_BACK), -0.5, 1.0)
	var lat := clampf((tx - global_position.x) / 60.0, -1.0, 1.0) * lat_max
	if fwd_amt < 1.0:
		lat = signf(tx - global_position.x + 0.001) * lat_max
	var dir := Vector2(lat, fwd_y * fwd_amt).normalized()
	if state == HState.DASH:
		var to_target := dash_target - global_position
		if to_target.length() < 14.0:
			_end_dash()
			velocity = Vector2.ZERO
			return
		dir = to_target.normalized()
		speed = 250.0
	# heavy: momentum builds and bleeds slowly, lunges harder during a dash.
	# No motor sapping while strained: leash tension vs mass (main.gd)
	# decides the tug of war, and the human is the heavy one.
	var accel := 420.0 if state == HState.DASH else 240.0
	if wading:
		# reluctant wader: wants OUT, heads for the nearest bank, slowed
		# by the water and by dignity
		dir = Vector2(signf(pond_bank_x - global_position.x + 0.001), -0.15).normalized()
		speed = 46.0
		accel = 200.0
	if ice:
		# a heavy body on ice: grip drops, so momentum carries the owner
		# past where they meant to stop - and the leash yanks compound it
		accel *= 0.4
	# the hill (Montjuic): slower up, quicker down; 1.0 on every other walk
	if main != null and main.has_method("slope_mult"):
		speed *= main.slope_mult(global_position.y, fwd_y)
	if sidestep_t > 0.0:
		sidestep_t -= delta
		dir = (sidestep_dir + dir * 0.25).normalized()
	if not round_way.is_empty():
		_walk_round(delta)
		return
	if march_t > 0.0:
		march_t = maxf(0.0, march_t - delta)
		velocity = Vector2(0.0, Walks.part("res://systems/march.gd").SPEED)
		move_and_slide()
		return
	walk_intent = dir * speed
	velocity = velocity.move_toward(dir * speed, accel * delta)
	move_and_slide()
	_check_stuck(delta, dir, cx)


# On the way over to where a boss's last stand holds them, with something
# solid between (a palm or the kiosk beside El Gat): the way round it, once
# every HOLD_ROUND. Stood against it for good, they held the leash short of
# going round him, and he could not be tied from that side.
func _held_off(delta: float) -> bool:
	hold_round_t = maxf(0.0, hold_round_t - delta)
	if tut_hold_x == INF or homeward or global_position.y > tut_hold_y + HOLD_NEAR:
		return false
	if round_way.is_empty() and hold_round_t <= 0.0 and absf(global_position.x - tut_hold_x) > 6.0:
		var goal := Vector2(tut_hold_x, tut_hold_y)
		var to := (goal - global_position).normalized()
		for i in range(get_slide_collision_count()):
			if get_slide_collision(i).get_normal().dot(to) < -0.4:
				hold_round_t = HOLD_ROUND
				go_round(way_round(goal))
				break
	if round_way.is_empty():
		return false
	_walk_round(delta)
	return true


# The shortest way past what stands in front of them (or to `goal`), as points
# to walk through; empty if there is none they fit. A flood over a small grid, once.
func way_round(goal := Vector2.INF) -> PackedVector2Array:
	var fwd := 1.0 if homeward else -1.0
	var here := global_position
	var from := {Vector2i.ZERO: Vector2i.ZERO}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var at := 0
	while at < queue.size():
		var c := queue[at]
		at += 1
		var there := float(c.y) * ROUND_CELL >= ROUND_PAST
		if goal != Vector2.INF:
			there = (here + Vector2(float(c.x), float(c.y) * fwd) * ROUND_CELL).distance_to(goal) < ROUND_CELL
		if there:
			var out := PackedVector2Array()
			while c != Vector2i.ZERO:
				out.append(here + Vector2(float(c.x), float(c.y) * fwd) * ROUND_CELL)
				c = from[c]
			out.reverse()
			return out
		for step: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n := c + step
			if from.has(n) or absi(n.x) > ROUND_WIDE or n.y < -ROUND_BACK:
				continue
			var p := here + Vector2(float(n.x), float(n.y) * fwd) * ROUND_CELL
			var e: Vector2 = main.walk_edges(p.y)
			if p.x < e.x + ROUND_BODY or p.x > e.y - ROUND_BODY or Solids.blocked(main, p, ROUND_BODY):
				continue
			from[n] = c
			queue.append(n)
	return PackedVector2Array()


func go_round(way: PackedVector2Array) -> void:
	round_way = way
	round_t = 0.0
	sidestep_t = 0.0


func going_round() -> bool:
	return not round_way.is_empty() and state == HState.WALK


func _walk_round(delta: float) -> void:
	while not round_way.is_empty() and global_position.distance_to(round_way[0]) < ROUND_CELL * 0.75:
		round_way.remove_at(0)
	if round_way.is_empty():
		stuck_t = 0.0
		crook_t = 0.0
		return
	walk_intent = (round_way[0] - global_position).normalized() * ROUND_SPEED
	velocity = velocity.move_toward(walk_intent, 600.0 * delta)
	var was := global_position
	move_and_slide()
	# wedged between two things exactly their width, they cannot slide out:
	# ease them along the way, which is known to be clear
	var step := walk_intent * delta
	if global_position.distance_to(was) < step.length() * 0.3 and not Solids.blocked(main, was + step, ROUND_BODY):
		global_position = was + step


# The dog is in their way and cannot give it (main._part_bodies): the same
# sidestep as walking into anything else, round her
func sidestep_round(side: Vector2) -> void:
	if sidestep_t > 0.0:
		return
	sidestep_dir = side
	sidestep_t = SIDESTEP_T
	sidestep_total = 0.0


# Blocked while meaning to walk: after STUCK_T, a sidestep along whatever is in
# the way (see STUCK_T). Reads the slide's own collisions, so it only ever
# reacts to something they actually walked into, or a post the rope pins them
# against (PIN_REACH).
func _check_stuck(delta: float, dir: Vector2, path_cx: float) -> void:
	sidestep_keep_t = maxf(0.0, sidestep_keep_t - delta)
	_note_touches(delta)
	if sidestep_t > 0.0:
		sidestep_total += delta
		# into something else and going nowhere: not that way. Pick again now,
		# while both are remembered (_out_of_crook)
		if get_slide_collision_count() > 0 and _touching.size() >= 2 \
				and get_real_velocity().length() < walk_intent.length() * STUCK_SPEED:
			sidestep_dead_t += delta
			if sidestep_dead_t > SIDESTEP_DEAD:
				sidestep_dead_t = 0.0
				sidestep_t = 0.0
				stuck_t = STUCK_T
		else:
			sidestep_dead_t = 0.0
		# still against it: keep going along it, up to the cap
		if sidestep_t > 0.0 and get_slide_collision_count() > 0 and sidestep_total < SIDESTEP_MAX:
			sidestep_t = maxf(sidestep_t, 0.2)
		if sidestep_t <= delta:
			sidestep_keep_t = SIDESTEP_KEEP
		return
	# a post the rope holds them against: their hand's rope contact on a real
	# pole, under PIN_REACH away, remembered for PIN_MEMORY so a contact that
	# flickers frame to frame still counts as one
	pin_mem_t = maxf(0.0, pin_mem_t - delta)
	var lsh = main.leash if main != null else null
	var pin_d := global_position.distance_to(lsh.human_contact_pole) if lsh != null else INF
	if lsh != null and bool(lsh.human_contact_is_pole) \
			and pin_d >= PIN_TOUCH and pin_d < PIN_REACH \
			and lsh.taut_amount(lsh.used_length() / lsh.rest_len) >= 0.5:
		pin_pole = lsh.human_contact_pole
		pin_mem_t = PIN_MEMORY
	var pinned := pin_mem_t > 0.0
	if get_slide_collision_count() == 0 and not pinned:
		stuck_t = 0.0
		return
	var meant := walk_intent.length()
	if meant < 1.0 or get_real_velocity().length() > meant * STUCK_SPEED:
		stuck_t = 0.0
		return
	stuck_t += delta
	if stuck_t < STUCK_T:
		return
	stuck_t = 0.0
	var normal := (global_position - pin_pole).normalized() if pinned \
			else _blocked_normal()
	var side := normal.orthogonal()
	var ahead := side.dot(dir)
	sidestep_was = sidestep_dir
	if pinned:
		# round the post the way the rope leaves it, toward the dog: the
		# other way winds it on and pins them harder
		ahead = side.dot(main.dog.global_position - pin_pole)
	elif sidestep_keep_t > 0.0 and sidestep_dir != Vector2.ZERO:
		ahead = side.dot(sidestep_dir)
	elif absf(ahead) < 0.05:
		ahead = side.x * (path_cx - global_position.x)
	sidestep_dir = side if ahead >= 0.0 else -side
	if not pinned:
		sidestep_dir = _out_of_crook(sidestep_dir, dir)
	sidestep_t = SIDESTEP_T
	sidestep_total = 0.0


func _note_touches(delta: float) -> void:
	for i in range(_touching.size() - 1, -1, -1):
		_touching[i][1] = float(_touching[i][1]) - delta
		if float(_touching[i][1]) <= 0.0:
			_touching.remove_at(i)
	for k in get_slide_collision_count():
		var n := get_slide_collision(k).get_normal()
		var known := false
		for e: Array in _touching:
			if (e[0] as Vector2).dot(n) > 0.95:
				e[0] = n
				e[1] = TOUCH_MEMORY
				known = true
				break
		if not known:
			_touching.append([n, TOUCH_MEMORY])


# Wedged between two things (a bench and the fountain beside it at Els
# Encants), the way along the summed normal ran straight back into one of
# them, either way, and they stood there. When it does, they go along the face
# of one of the two instead: whichever way touches neither, best the way they
# meant, and rather across than back.
func _out_of_crook(want: Vector2, dir: Vector2) -> Vector2:
	var normals: Array[Vector2] = []
	for e: Array in _touching:
		normals.append(e[0])
	if normals.size() < 2 or normals.all(func(n: Vector2) -> bool: return want.dot(n) > -0.15):
		return want
	var best := want
	var best_score := -INF
	for n: Vector2 in normals:
		for c: Vector2 in [n.orthogonal(), -n.orthogonal()]:
			if not normals.all(func(o: Vector2) -> bool: return c.dot(o) > -0.1):
				continue
			var score := c.dot(dir) + absf(c.x) * 0.5
			if sidestep_keep_t > 0.0:
				score += c.dot(sidestep_was) * 0.5
			if score > best_score:
				best_score = score
				best = c
	if best_score > -INF and absf(best.x) > 0.2:
		crook_t = CROOK_HOLD
		crook_side = signf(best.x)
	return best


# What blocks them, as one normal: every body they touch counted once, summed.
# In a crook between two things (a tree against a wall, a post off a cannon's
# rim) the first collision alone sent the sidestep along one into the other,
# for ever; the sum points out of the crook. One body: its own normal.
func _blocked_normal() -> Vector2:
	var sum := Vector2.ZERO
	var seen: Array[Object] = []
	for k in get_slide_collision_count():
		var c := get_slide_collision(k)
		var o := c.get_collider()
		if seen.has(o):
			continue
		seen.append(o)
		sum += c.get_normal()
	if sum.length() < 0.001:
		return get_slide_collision(0).get_normal()
	return sum.normalized()


# the match is on: mutters, and one drift to the bar's window, telegraphed
func _match_events(delta: float) -> void:
	if state != HState.WALK or halt_t > 0.0 or correct_t > 0.0:
		return
	if telegraph_t > 0.0:
		telegraph_t -= delta
		if telegraph_t <= 0.0:
			bubble.visible = false
			_fire_bar()
		return
	mutter_t -= delta
	if mutter_t <= 0.0 and not bar_armed:
		mutter_t = randf_range(7.0, 12.0)
		notice(MUTTERS[mutter_i % MUTTERS.size()], 1.3)
		mutter_i += 1
	# alongside BAR LA PENYA, once. The bubble is the 0.8 s warning.
	if not bar_done and global_position.y < -1760.0 and global_position.y > -2140.0:
		bar_done = true
		bar_armed = true
		_show_bubble(I18n.t("w_ooh_look_at_the_replay"))
		telegraph_t = TELEGRAPH


func _fire_bar() -> void:
	bar_armed = false
	if felt_pull.length() > 500.0:
		return
	state = HState.DRIFT
	state_t = WAIT_MAX
	drift_dir = -1.0
	bar_watching = true
	_show_bubble(I18n.t("w_ooh_look_at_the_replay"), I18n.t("owner_watching_bar"))


func _events(delta: float) -> void:
	if external_warning_t > 0.0:
		return
	if match_on:
		_match_events(delta)
		return
	# a "Hey!" winding up owns the bubble: no new event starts over it
	if state != HState.WALK or halt_t > 0.0 or correct_t > 0.0:
		return
	# waiting at a First Walk lesson they keep still and let her practice; the
	# phone gets them between stations, as it does on every walk
	if tut_holding() and telegraph_t <= 0.0:
		return
	if tut_quiet:
		return
	if telegraph_t > 0.0:
		telegraph_t -= delta
		if telegraph_t <= 0.0:
			bubble.visible = false
			_fire_event()
		return
	event_timer -= delta
	if event_timer <= 0.0:
		event_timer = randf_range(3.5, 6.5)
		var roll := randf()
		pending_bench = false
		if main.signal_prone and roll < 0.45:
			# out in the woods there are no bars, ever
			pending_event = HState.SIGNAL
			_show_bubble(I18n.t("w_no_bars_out_here"))
		# the one long call never comes with a boss up: they would stand off to
		# the side of the fight for the length of it
		elif not call_used and roll < 0.08 and not (main.has_method("boss_up") and main.boss_up()):
			pending_event = HState.CALL
			_show_bubble(I18n.t("w_ring_ring_2"))
		elif roll < 0.18:
			pending_event = HState.STOPPED
			_show_bubble(I18n.t("w_ring_ring_3"))
			# a ringing phone is NOISE - in the scrapyard it wakes the guards
			main.on_phone_noise(global_position)
		elif roll < 0.36:
			pending_event = HState.DRIFT
			_show_bubble(I18n.t("w_typing_a_reply"))
		elif roll < 0.5:
			pending_event = HState.DASH
			_pick_dash()
			_show_bubble(I18n.t("w_ooh"))
		elif roll < 0.62:
			pending_event = HState.SELFIE
			_show_bubble(I18n.t("w_selfie_time"))
		elif roll < 0.72:
			pending_event = HState.FILM
			_show_bubble(I18n.t("w_getting_this_on_video"))
		elif roll < 0.84:
			pending_event = HState.SIGNAL
			_show_bubble(I18n.t("w_signal"))
		else:
			pending_event = HState.DASH
			pending_bench = true
			_pick_dash()
			_show_bubble(I18n.t("w_so_tired"))
		telegraph_t = TELEGRAPH


func _fire_event() -> void:
	match pending_event:
		HState.STOPPED:
			state = HState.STOPPED
			state_t = randf_range(1.5, 2.8)
			_show_bubble(I18n.t("w_ring_ring_3"), I18n.t("owner_answer"))
		HState.DRIFT:
			state = HState.DRIFT
			state_t = 1.8
			_show_bubble(I18n.t("w_typing_a_reply"), I18n.t("owner_texting"))
			drift_dir = 1.0 if randf() < 0.5 else -1.0
		HState.SELFIE:
			state = HState.SELFIE
			state_t = 2.2
			_show_bubble(I18n.t("w_selfie_time"), I18n.t("owner_selfie"))
		HState.FILM:
			state = HState.FILM
			state_t = randf_range(1.6, 2.4)
			_show_bubble(I18n.t("w_getting_this_on_video"), I18n.t("owner_filming"))
		HState.SIGNAL:
			state = HState.SIGNAL
			state_t = randf_range(2.6, 4.2)
			_show_bubble(I18n.t("w_no_signal"), I18n.t("owner_no_signal"))
		HState.CALL:
			# a proper natter: long enough to be a real opportunity
			state = HState.CALL
			state_t = randf_range(16.0, 21.0)
			call_total = state_t
			call_used = true
			_show_bubble(I18n.t("w_hello_oh_hi"), I18n.t("owner_loose"))
		HState.DASH:
			var de: Vector2 = main.walk_edges(global_position.y)
			var lo: float = de.x + 40.0
			var hi: float = de.y - 40.0
			if not pending_dash_set:
				_pick_dash()
			pending_dash_set = false
			if pending_bench:
				var b = pending_dash_bench
				if b == null:
					state = HState.STOPPED
					state_t = 2.0
					return
				sit_after_dash = true
				dash_target = b as Vector2
				state = HState.DASH
				state_t = 2.2
			else:
				state = HState.DASH
				state_t = 1.2
				dash_target = global_position + pending_dash_off
				dash_target.x = clampf(dash_target.x, lo, hi)


# Where a dash goes, decided as it is telegraphed: a bench for the tired
# one, else a bolt up and to one side.
func _pick_dash() -> void:
	pending_dash_set = true
	pending_dash_bench = null
	if pending_bench:
		pending_dash_bench = main.nearest_bench(global_position)
		return
	pending_dash_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, -0.3)).normalized() * randf_range(130.0, 210.0)


# Where the telegraphed dash will end, from where they stand now.
func pending_dash_at() -> Vector2:
	if pending_bench:
		return pending_dash_bench as Vector2 if pending_dash_bench != null else global_position
	var at := global_position + pending_dash_off
	if main != null and main.has_method("walk_edges"):
		var de: Vector2 = main.walk_edges(global_position.y)
		at.x = clampf(at.x, de.x + 40.0, de.y - 40.0)
	return at


func _end_dash() -> void:
	if sit_after_dash:
		sit_after_dash = false
		state = HState.STOPPED
		state_t = 3.0
		_show_bubble(I18n.t("w_hang_on_one_second"))
	else:
		state = HState.WALK


# a remark that is not an event: the bubble for this long, then gone
func notice(text: String, secs: float) -> void:
	if state in [HState.FALLEN, HState.WHIRL]:
		return
	_show_bubble(text)
	var tw := create_tween()
	tw.tween_interval(secs)
	tw.tween_callback(func() -> void:
		if bubble.text == I18n.of_english(text):
			bubble.visible = false)


# Patience lost to something the dog did (a walk's own rule, not the leash):
# none in the grace after a correction, as the leash's own drain.
func lose_patience(amount: float) -> void:
	if grace_t > 0.0:
		return
	patience = maxf(0.0, patience - amount)


func can_warn_external() -> bool:
	return state == HState.WALK and telegraph_t <= 0.0 and correct_t <= 0.0 \
		and reel_pending_t <= 0.0 and external_warning_t <= 0.0 and not bubble.visible


func warn_external(text: String, secs: float) -> bool:
	if not can_warn_external():
		return false
	external_warning_t = secs
	_show_bubble(text)
	return true


func clear_external_warning(text: String) -> void:
	external_warning_t = 0.0
	if bubble.text == I18n.of_english(text):
		bubble.visible = false


# The call, a line at a time with pauses to listen: one "Hello?" stood over
# them for all twenty seconds of it. The goodbye comes CALL_BYE seconds before
# they hang up and walk on, so the slack never ends without a word. Worked out
# from how long the call has run, so it needs no state of its own.
const CALL_LINES: Array[String] = ["w_call_mhm", "w_call_no_way", "w_call_just_out", "w_call_say_again", "w_call_classic"]
const CALL_EVERY := 3.4
const CALL_SAYS := 2.3
const CALL_BYE := 2.0


func _chat(delta: float) -> void:
	if state_t <= CALL_BYE:
		if state_t + delta > CALL_BYE:
			_show_bubble(I18n.t("w_call_bye"))
		return
	var now := call_total - state_t
	var was := now - delta
	var turn := int(now / CALL_EVERY)
	if turn > 0 and int(was / CALL_EVERY) < turn and state_t > CALL_BYE + 1.0:
		_show_bubble(I18n.t(CALL_LINES[(turn + int(call_total * 10.0)) % CALL_LINES.size()]))
	elif fmod(now, CALL_EVERY) >= CALL_SAYS and fmod(was, CALL_EVERY) < CALL_SAYS:
		bubble.visible = false


func _show_bubble(text: String, dog_news: String = "") -> void:
	# The bubble is diegetic and stays where it belongs, over the owner's head.
	# But the player is watching the DOG - that is the whole camera of this
	# game - so anything that changes what she can get away with was landing
	# out in the corner of the eye and going unread. dog_news is the same
	# moment said again next to her, in her voice.
	said_t = 0.0
	bubble.text = I18n.of_english(text)
	bubble.reset_size()
	bubble.position.x = -bubble.size.x * 0.5
	bubble.visible = true
	if dog_news != "" and main != null and main.has_method("owner_news"):
		main.owner_news(dog_news)


func is_whirling() -> bool:
	return state == HState.WHIRL


# The stadium has already telegraphed this. A whirl is not interrupted:
# the roar does not plant them mid-orbit.
func match_react(side: String) -> bool:
	if is_whirling() or is_fallen():
		return false
	if side == "home":
		state = HState.GOAL
		state_t = GOAL_HOLD
		_show_bubble(I18n.t("w_gooool"))
	elif side == "away":
		slump_t = 3.0
		_show_bubble(I18n.t("w_no"))
	else:
		_show_bubble(I18n.t("w_what"))
	return true


func start_whirl(pole: Vector2, dir: float, turns: float) -> void:
	if state == HState.WHIRL or state == HState.FALLEN:
		return
	# a pole nobody could find is not something to be swung round
	if not (is_finite(pole.x) and is_finite(pole.y)):
		return
	state = HState.WHIRL
	state_t = WHIRL_TIMEOUT
	whirl_pole = pole
	# the direction main.gd committed to at arming, and the only one this
	# orbit will ever have
	whirl_dir = 1.0 if dir >= 0.0 else -1.0
	whirl_turns = clampf(turns, 0.6, 4.0) * TAU
	whirl_unwound = 0.0
	whirl_pull = 0.0
	whirl_bailed = false
	super_whirl = false
	let_go = false
	_super_chimed = false
	whirl_angle = (global_position - pole).angle()
	# the orbit starts where they are and tightens in, rather than snapping
	# them onto the 30 px circle on the first frame
	whirl_r = global_position.distance_to(pole)
	whirl_omega = clampf(velocity.length() / maxf(whirl_r, 30.0), WHIRL_OMEGA_START.x, WHIRL_OMEGA_START.y)
	_swish_at = whirl_angle
	telegraph_t = 0.0
	_show_bubble(I18n.t("w_wheee"))


# Far enough round to be let go of.
func can_let_go() -> bool:
	return state == HState.WHIRL and whirl_unwound >= WHIRL_LET_GO


# The way they would fly, let go of now.
func whirl_aim() -> Vector2:
	return Vector2.from_angle(whirl_angle + whirl_dir * PI / 2.0)


# In the air off a super whirl, spinning.
func super_flying() -> bool:
	return super_whirl and state == HState.STUMBLE


func _end_super() -> void:
	if super_whirl:
		super_whirl = false
		face_dir = Vector2.from_angle(super_angle)


# How hard they land on a statue, against a plain fling.
func fling_force() -> float:
	return SUPER_FORCE if super_flying() else 1.0


# How fast they meet a loose thing at `p`: spinning, whichever side it is on.
func sweep_vel(p: Vector2) -> Vector2:
	return (p - global_position).normalized() * velocity.length() if super_flying() else velocity


func sweep_reach() -> float:
	return SUPER_REACH if super_flying() else 0.0


# the orbit is only honest while the pole is still somewhere she could be
# wound on; main.gd checks the harder question of whether it is a pole at all
func _whirl_pole_ok() -> bool:
	if not (is_finite(whirl_pole.x) and is_finite(whirl_pole.y)):
		return false
	return global_position.distance_squared_to(whirl_pole) < WHIRL_LOSE_R * WHIRL_LOSE_R


func _aim_at_dog() -> Vector2:
	if main == null or main.dog == null:
		return Vector2.ZERO
	var to_dog: Vector2 = main.dog.global_position - global_position
	return to_dog.normalized() if to_dog.length() > 0.001 else Vector2.ZERO


# The launch direction. The tangent always moves away from the pole, so
# getting stuck on it is geometrically impossible, and `lean` is how far the
# budget has been overrun: a tangent that never lined up is leaned toward the
# dog, by less than a quarter turn, so the launch always keeps the angular
# direction the orbit had. Reads its arguments only.
func whirl_fling_dir(radial: Vector2, spin: float, aim: Vector2, lean: float) -> Vector2:
	var out := radial.normalized().rotated(spin * PI / 2.0)
	if aim == Vector2.ZERO or lean <= 0.0:
		return out
	var turn := clampf(out.angle_to(aim), -WHIRL_BLEND_MAX, WHIRL_BLEND_MAX) * minf(lean, 1.0)
	return out.rotated(turn)


# Is there a dogward launch to be had at all? The lean is bounded, so a dog
# sitting behind the way she is going cannot be thrown at: a launch that still
# points away from her is worse than no fling, so that is a stagger instead.
# A dog with no direction to give (at her feet, or none at all) is no reason to
# refuse. Reads its arguments only.
func whirl_can_fling(radial: Vector2, spin: float, aim: Vector2) -> bool:
	if aim == Vector2.ZERO:
		return true
	return whirl_fling_dir(radial, spin, aim, 1.0).dot(aim) > 0.0


# Which way she is already going round a point: the tie-break for a rope with
# no opinion about which way unwinds it (main.gd/_apply_leash). Reads its
# arguments only; a dead stop is settled the same way every time.
func orbit_sense(radial: Vector2, vel: Vector2) -> float:
	var sense := signf(radial.cross(vel))
	return sense if sense != 0.0 else 1.0


# `lean` is how far the launch may be turned toward the dog, 0 for not at all:
# only a release forced by the extra-arc cap gets one, because every other
# release already waited for the tangent to point where it wanted.
func release_whirl(lean := 0.0) -> void:
	if state != HState.WHIRL:
		return
	# The "toward the dog" part is release timing: the orbit waits for the
	# tangent to sweep at the dog. Fast flings sail PAST her, whose turn it
	# then is to get yanked along (the bungee).
	var radial := global_position - whirl_pole
	if radial.length() < 0.001 or not (is_finite(radial.x) and is_finite(radial.y)):
		radial = Vector2.from_angle(whirl_angle)
	var launch := whirl_fling_dir(radial, whirl_dir, _aim_at_dog(), lean)
	state = HState.STUMBLE
	state_t = 1.0
	rotation = 0.0
	bubble.visible = false
	whirl_pull = 0.0
	velocity = launch * clampf(whirl_omega * WHIRL_FLING_PER_OMEGA, WHIRL_FLING_MIN, WHIRL_FLING_MAX)
	just_flung = true
	super_whirl = whirl_unwound >= WHIRL_SUPER
	super_angle = launch.angle()
	whirl_flung_t = WHIRL_STRETCH_T
	main.float_text(global_position, I18n.t("w_aaaah"), Color(1, 0.9, 0.6))
	main.shake_t = maxf(float(main.shake_t), 0.35)
	if main.dog != null and main.dog.has_method("trigger_launch_stretch"):
		main.dog.trigger_launch_stretch(launch, 0.25)


func bail_whirl() -> void:
	# Not a fling: the orbit ran out of time or lost its pole, so she carries
	# on along the tangent she is already travelling, at a stagger, from
	# exactly where she stands. No snap, and nothing to score.
	if state != HState.WHIRL:
		return
	var away := velocity.normalized()
	if away == Vector2.ZERO or not (is_finite(away.x) and is_finite(away.y)):
		away = Vector2.from_angle(whirl_angle + whirl_dir * PI / 2.0)
	state = HState.STUMBLE
	state_t = WHIRL_BAIL_STUMBLE
	rotation = 0.0
	whirl_pull = 0.0
	velocity = away * clampf(whirl_omega * whirl_r, WHIRL_BAIL_MIN, WHIRL_BAIL_SPEED)
	whirl_bailed = true
	_show_bubble(I18n.t("w_ugh_i_m_dizzy"))
	var tw := create_tween()
	tw.tween_interval(WHIRL_BAIL_STUMBLE + 0.3)
	tw.tween_callback(func() -> void:
		if telegraph_t <= 0.0:
			bubble.visible = false)


# a line in the speech bubble for a moment, from the park bench (the
# frisbee's "ready...?", which is the telegraph before every throw)
func say_line(text: String) -> void:
	_show_bubble(text)
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(func() -> void:
		if bubble.text == I18n.of_english(text):
			bubble.visible = false)


func throw_pose() -> void:
	park_throw_t = 0.5
	_show_bubble(I18n.t("w_go_get_it"))
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func() -> void:
		if not parked or park_throw_t <= 0.0:
			bubble.visible = false)


func park_at(seat: Vector2) -> void:
	parked = true
	park_target = seat
	state = HState.WALK
	state_t = 0.0
	telegraph_t = 0.0


func unpark() -> void:
	parked = false
	homeward = true
	bubble.visible = false
	_show_bubble(I18n.t("w_okay_time_to_head_home"))


func is_on_call() -> bool:
	return state == HState.CALL


func call_left() -> float:
	return maxf(0.0, state_t) if state == HState.CALL else 0.0


func is_available_for_chore() -> bool:
	return state == HState.WALK and not parked


# sat on the off-leash space's bench, and not in the middle of a throw
func can_leave_bench() -> bool:
	return parked and state == HState.WALK and park_throw_t <= 0.0


func fetch_poop(spot: Vector2) -> void:
	if state in [HState.FALLEN, HState.WHIRL, HState.GO_POOP, HState.BAG, HState.GO_BIN, HState.TOSS]:
		return
	state = HState.GO_POOP
	poop_stuck_t = 0.0
	poop_last_d = INF
	chain_target = spot
	telegraph_t = 0.0
	_show_bubble(I18n.t("w_ugh_hold_on"))


# which way to walk on a chore: straight there, round whatever solid stands
# between. They walked into a tree beside it until they let it lie
func _way_to(to: Vector2) -> Vector2:
	var step := Solids.step_to(main, global_position, to, 3.0, CHORE_BODY) - global_position
	return step.normalized() if step.length() > 0.1 else (to - global_position).normalized()


func show_nag() -> void:
	# opinions about where dogs belong, delivered without looking up
	if state != HState.WALK or telegraph_t > 0.0:
		return
	_show_bubble(I18n.t("w_come_on_let_s_go"))
	var tw := create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		if telegraph_t <= 0.0:
			bubble.visible = false)


# No time for the chore (a chase, a boss fight): heading for it or for a bin,
# they give up and walk on, a bag already picked up kept in hand. Bent over
# it or tossing, they finish. True if they gave something up.
func give_up_chore() -> bool:
	if state != HState.GO_POOP and state != HState.GO_BIN:
		return false
	state = HState.WALK
	bin_stuck_t = 0.0
	return true


func resume_to_bin(bin: Vector2) -> void:
	# chain interrupted while already carrying the bag: head for a bin
	if state in [HState.FALLEN, HState.WHIRL, HState.GO_BIN, HState.TOSS]:
		return
	state = HState.GO_BIN
	chain_target = bin
	telegraph_t = 0.0
	_show_bubble(I18n.t("w_where_s_a_trash_can"))


func bumped(dir: Vector2) -> void:
	# a slow scooter kid is a shove, not a wipeout
	if state in [HState.FALLEN, HState.WHIRL]:
		return
	_end_super()
	state = HState.STUMBLE
	state_t = 0.45
	velocity = dir * 190.0
	external_warning_t = 0.0
	telegraph_t = 0.0
	bubble.visible = false


# the way they are drawn facing: hauled on, turned toward the pull
func facing_drawn() -> Vector2:
	if super_flying():
		return Vector2.from_angle(super_angle)
	return face_dir.slerp(drag_dir, drag_amt).normalized() if drag_amt > 0.01 else face_dir


var leash_hand := WHIRL_HAND   # where the hand on the reel is, from their middle
var hold_amt := 1.0            # 1 while that hand has the reel, 0 with the leash off
var _grip := LeashHand.new()

# Which hand has the leash and where it is, given to the rope as its end.
func hold_leash(l: Node2D, delta: float) -> void:
	var fd := facing_drawn()
	hold_amt = move_toward(hold_amt, 0.0 if bool(l.detached) else 1.0, 5.0 * delta)
	if state == HState.WHIRL:
		# held out toward the post: the orbit turns all of them to it
		leash_hand = WHIRL_HAND
		_grip.put(fd, WHIRL_HAND)
		l.hand_offset = leash_hand
		return
	if super_flying():
		# spinning on it: the leash runs to their middle, not round them
		leash_hand = leash_hand.move_toward(Vector2.ZERO, 240.0 * delta)
		l.hand_offset = leash_hand
		return
	var out := WHIRL_HAND.length() + HAND_DRAG * drag_amt
	var way := INF
	if state == HState.BAG:
		way = LeashHand.FRONT * 0.5
		out += HAND_PICK
	leash_hand = _grip.tick(l, global_position, fd, delta, way) * move_toward(leash_hand.length(), out, 60.0 * delta)
	# beside a post the hand stays outside where the rope can lie, or the
	# strap spikes out of the post and back in to it
	for k in range(l.near_poles.size()):
		var post: Vector2 = l.near_poles[k] - global_position
		var off := leash_hand - post
		if off.length_squared() < HAND_POST * HAND_POST and post.length() > HAND_POST * 0.5:
			leash_hand = post + (off.normalized() if off.length() > 0.5 else -post.normalized()) * HAND_POST
	l.hand_offset = leash_hand


func _track_drag(delta: float) -> void:
	var off := velocity - walk_intent
	var dragged := strain and off.length() > DRAG_MIN and not (state in [HState.WHIRL, HState.FALLEN])
	drag_amt = move_toward(drag_amt, 1.0 if dragged else 0.0, DRAG_EASE * delta)
	if off.length() > 5.0:
		drag_dir = drag_dir.slerp(off.normalized(), minf(6.0 * delta, 1.0)).normalized()


# the leash's pull on them this frame: toward the dog along the rope, times
# its tension (main.gd/_leash_tug); read on the next tick
func feel_pull(dir: Vector2, tension: float) -> void:
	_pull_now = dir * tension


func notify_strain() -> void:
	if state != HState.FALLEN:
		strain = true


func on_leash_yank(dir: Vector2, dog_planted: bool, yank_speed: float) -> void:
	if state == HState.FALLEN:
		return
	if dog_planted and pull_cd <= 0.0 and yank_speed > 110.0 and state != HState.STUMBLE:
		pull_cd = 1.0
		state = HState.STUMBLE
		state_t = 0.55
		velocity = -dir * (yank_speed * 0.9 + 90.0)
		telegraph_t = 0.0
		bubble.visible = false
		main.float_text(global_position, I18n.t("w_whoa_there"), Color(1, 1, 1), main.POP_SAY)
		main.skill_stumbles += 1
		main.on_stumble_save(global_position)


# `crack`: false for a fall that spares the phone (a hole on an early walk
# when the phone is down to its last bar)
func fall(_reason: String, crack := true) -> bool:
	if state == HState.FALLEN or iframes > 0.0:
		return false
	state = HState.FALLEN
	state_t = FALL_TIME
	velocity = Vector2.ZERO
	rotation = PI / 2.0 * (1.0 if randf() < 0.5 else -1.0)
	telegraph_t = 0.0
	bubble.visible = false
	if crack:
		main.crack_phone(global_position)
	return true


func halt(duration: float) -> void:
	if state in [HState.WALK, HState.DRIFT, HState.DASH]:
		halt_t = duration
		state = HState.WALK
		move_and_collide(Vector2(0, 16))
		_show_bubble(I18n.t("w_huh"))
		var tw := create_tween()
		tw.tween_interval(duration)
		tw.tween_callback(func() -> void: bubble.visible = false)


func _process(_delta: float) -> void:
	queue_redraw()
	# the ground node draws only while there is a ring, and once more to clear it
	var ring := has_ground_sign()
	if ring or _ground_drawn:
		_ground.queue_redraw()
	_ground_drawn = ring


# the stand-in canvas for this node's drawing, made fresh each _draw
var _b: ShapeBatch
var _ground: Node2D
var _ground_drawn := false


func _draw() -> void:
	# every draw call goes through a ShapeBatch standing in for the canvas: runs
	# of shapes become one draw call, same pixels (systems/shape_batch.gd)
	_b = ShapeBatch.new(self)
	_draw_xf()
	_draw_shapes()
	_b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_b.flush()


func _draw_xf(local_pos := Vector2.ZERO, local_rotation := 0.0,
		local_scale := Vector2.ONE) -> void:
	_b.draw_set_transform(presentation_offset + local_pos.rotated(presentation_rotation),
		presentation_rotation + local_rotation, local_scale)


func _draw_shapes() -> void:
	# at night the phone is a real light source: a cold blue-white pool on
	# the pavement in front of them. The joke of the whole game, lit.
	if Game.night and phone_away <= 0.0:
		var pt := AnimClock.msec() / 1000.0
		var pulse := 0.9 + 0.1 * sin(pt * 6.1)
		var lit := face_dir * 26.0
		var sky := SkyLook.tint(Game.level_id, Game.sky, true)
		_b.glow(lit, 104.0, SkyLook.light(Color(0.66, 0.80, 1.0, 0.22 * pulse), sky), 0.1)
	# contact shadow first, matching the dog's light direction. A fallen
	# owner's shadow spreads out under them.
	if not wading:
		var spread := 1.45 - 0.45 * clampf(1.0 - state_t / FALL_RISE, 0.0, 1.0) if state == HState.FALLEN else 1.0
		if state == HState.WHIRL:
			# off the ground: the shadow falls further off, smaller and fainter,
			# and stretched out along her body
			var lift := clampf(whirl_omega / WHIRL_OMEGA_MAX, 0.3, 1.0)
			var out := -WHIRL_HAND.normalized()
			_draw_xf(Vector2(9.0, 16.0).rotated(-rotation) * lift + out * 14.0, out.angle(), Vector2(1.9, 0.62))
			_b.draw_circle(Vector2.ZERO, 14.0, Color(0.06, 0.05, 0.08, 0.2))
		else:
			_draw_xf(Vector2(5.0, 9.0), 0.0, Vector2(1.2 * spread, 0.52))
			_b.draw_circle(Vector2.ZERO, 16.0, Color(0.06, 0.05, 0.08, 0.28))
		_draw_xf()
	# your human's look (Game.human_look), the same person the films draw
	var look: Dictionary = Game.human_look
	var woman: bool = bool(look.get("her", false))
	var shirt: Color = look.get("shirt", HumanSide.SHIRT)
	var skin: Color = look.get("skin", HumanSide.SKIN)
	var pants: Color = look.get("trousers", HumanSide.TROUSERS)
	var hair_col: Color = look.get("hair", HumanSide.HAIR)
	var hair_style := String(look.get("hair_style", "short"))
	var t := AnimClock.msec() / 1000.0
	# dragged: turned to face the pull
	var fd := facing_drawn()
	var side := fd.orthogonal()
	# feet step along the walking direction; dragged, they are braced wide
	# and forward and slide instead
	var stepping := maxf(velocity.length(), presentation_speed) > 5.0 and drag_amt < 0.5
	# the shoulders roll against the stride: the shoulder over the foot in
	# front swings back, so the walk shows above the waist, not only below it
	var roll := sin(hgait) * SHOULDER_ROLL if stepping else 0.0
	var chest := fd.rotated(Gait.shoulders(hgait)) if stepping else fd
	var brace := side * (7.0 + 3.0 * drag_amt) + fd * 6.0 * drag_amt
	var brace2 := -side * (7.0 + 3.0 * drag_amt) + fd * 6.0 * drag_amt
	if drag_amt > 0.3 and velocity.length() > 40.0:
		# dust scuffed up at the heels as they are hauled along
		for k in range(3):
			var ph := fmod(t * 5.0 + float(k) * 0.33, 1.0)
			var dust := Color(0.94, 0.91, 0.84, 0.6 * (1.0 - ph) * drag_amt)
			_b.draw_circle(brace - fd * (20.0 + ph * 16.0) + side * (ph * 4.0), 3.0 + ph * 4.0, dust)
			_b.draw_circle(brace2 - fd * (20.0 + ph * 16.0) - side * (ph * 4.0), 3.0 + ph * 4.0, dust)
	# dressed for the weather (human_appearance.gd outfit): a raincoat and
	# hood in the rain, coat, scarf and hat in the snow, shades by the sea
	var dress: Dictionary = HumanLook.outfit(Game.weather, Game.level_id, Game.night, 3 if woman else 2, shirt,
		"none", Color.BLACK, "none")
	shirt = dress["shirt"]
	if (Game.level_id == "montjuic" or (Game.level_id == "sitges" and not Game.night)) and String(dress["headwear"]) == "none" and not hat_off:
		dress["headwear"] = "sunhat"
		dress["headwear_col"] = Color(0.92, 0.84, 0.62)
	# where the head is, for what is drawn over it below (a goal, the phone
	# held up for a signal, the stars of a fall)
	var head := WHIRL_HAND.normalized() * 4.0
	if state == HState.WHIRL:
		_draw_whirl_body(t, skin, shirt, pants, hair_col, top_style_of(hair_style), dress)
	elif state == HState.FALLEN:
		head = _draw_fallen_body(skin, shirt, pants, hair_col, top_style_of(hair_style), dress)
	else:
		# shoes, toes out in front
		var shoe: Color = look.get("shoe", pants.darkened(0.4))
		for sg: float in [1.0, -1.0]:
			var fp := brace if sg > 0.0 else brace2
			if stepping:
				fp += fd * Gait.foot(hgait, sg) * STRIDE - side * sg * 7.0 * Gait.PASS_IN * Gait.lift(hgait, sg)
			HumanLook._draw_shoe(_b, fp + fd * 1.5, fd, 6.4, 4.2, shoe)
		# body with a slight walking sway; dragged, leaning back against the pull
		var step_sway := side * (Gait.sway(hgait) * 1.3) if stepping else Vector2.ZERO
		var sway := step_sway - fd * 5.0 * drag_amt
		var stum := clampf(state_t / STUMBLE_FADE, 0.0, 1.0) if state == HState.STUMBLE else 0.0
		if stum > 0.0 and velocity.length() > 20.0:
			sway += velocity.normalized() * STUMBLE_LURCH * stum
		HumanLook.draw_torso(_b, sway, chest, Vector2(13.5, 17.0), shirt, bool(dress["coat"]), dress["scarf"])
		# arms reaching forward to the phone, then the phone, at chest height:
		# the head and its brim go over them
		var sleeve := shirt.darkened(0.08)
		var reach := fd * BRIM_REACH if String(dress["headwear"]) == "sunhat" else Vector2.ZERO
		# one hand on the reel (hold_leash), the other on the phone; both on the
		# phone with the leash off
		var picking := state == HState.BAG
		var aloft := state == HState.SIGNAL or state == HState.GOAL
		var reel_sg := 1.0 if leash_hand.dot(side) >= 0.0 else -1.0
		for sg: float in [-1.0, 1.0]:
			if aloft and (sg != reel_sg or (state == HState.GOAL and hold_amt < 0.5)):
				continue  # up over their head: drawn after it
			var shoulder := sway + side * 10.0 * sg - fd * roll * sg
			var elbow := side * 7.0 * sg + fd * 9.0 + (sway - fd * roll * sg) * 0.5
			var hand := side * 4.0 * sg + fd * 17.5 + reach
			if stum > 0.0:
				# flung out wide and wheeling, each arm its own way round
				var wheel := Vector2.from_angle(t * STUMBLE_FLAIL * sg + sg * 1.9) * 9.0
				var flail := shoulder + side * sg * 15.0 + fd * 4.0 + wheel
				hand = hand.lerp(flail, stum)
				elbow = elbow.lerp(shoulder.lerp(flail, 0.5) + side * sg * 3.0, stum)
			var reeling := hold_amt > 0.0 and sg == reel_sg and not super_flying()
			if super_flying():
				# arms straight out, spinning like a top
				hand = shoulder + side * sg * 17.0
				elbow = shoulder + side * sg * 8.5
			if reeling:
				hand = hand.lerp(leash_hand, hold_amt)
				elbow = elbow.lerp(shoulder.lerp(leash_hand, 0.5) + side * sg * 3.0, hold_amt)
				if picking:
					# down to the evidence, the bag over that hand
					_b.draw_circle(hand + fd * 3.0, 6.2, HumanLook.Form.INK)
					_b.draw_circle(hand + fd * 3.0, 5.4, BAG_WHITE)
			if stum > 0.0 or reeling:
				HumanLook._draw_arm(_b, shoulder, elbow, hand, 6.4, sleeve, skin)
			else:
				HumanLook._draw_arm_kept(_b, fd, shoulder, elbow, hand, 6.4, sleeve, skin)
		# the phone, held out front until an arrival puts it in the pocket
		var away := clampf(phone_away, 0.0, 1.0)
		var glow := (0.55 + 0.2 * sin(t * 7.3)) * (1.0 - away)
		var phone_at := (fd * 24.0 + reach).lerp(fd * -4.0, away) + side * 16.0 * away
		var phone_sc := lerpf(1.0, 0.42, away)
		var phone_rot := fd.angle() + PI / 2.0
		if stum > 0.0:
			# juggled, not dropped
			phone_at += side * sin(t * 17.0) * 5.0 * stum + fd * absf(sin(t * 11.0)) * 3.0 * stum
			phone_rot += sin(t * 13.0) * 0.6 * stum
		if aloft:
			phone_sc = 0.0  # it is up in the air with the hand: drawn there
		_draw_xf(phone_at, phone_rot, Vector2(phone_sc, phone_sc))
		_b.draw_rect(Rect2(-6.8, -9.8, 13.6, 19.6), HumanLook.Form.INK)
		_b.draw_rect(Rect2(-6, -9, 12, 18), Color(0.22, 0.23, 0.27))
		_b.draw_rect(Rect2(-5.1, -8.1, 10.2, 16.2), Color(0.08, 0.08, 0.10))
		var screen := Color(0.42, 0.74, 0.34, glow) if match_on else Color(0.7, 0.85, 1.0, glow)
		_b.draw_rect(Rect2(-4.5, -7, 9, 14), screen)
		if away < 0.7:
			if match_on:
				# match day: miniature football pitch markings on screen
				var line_col := Color(1.0, 1.0, 1.0, 0.45 * glow)
				_b.draw_line(Vector2(-4.0, 0.0), Vector2(4.0, 0.0), line_col, 0.8)
				_b.draw_arc(Vector2.ZERO, 2.2, 0, TAU, 12, line_col, 0.8)
				_b.draw_circle(Vector2(sin(t * 4.0) * 2.2, cos(t * 3.1) * 3.5), 0.9, Color(1, 1, 1, 0.8 * glow))
			else:
				# doomscrolling: micro-posts and card outlines scrolling up the feed
				var post_col := screen.lightened(0.24)
				post_col.a = 0.55 * glow
				var bar_col := screen.darkened(0.22)
				bar_col.a = 0.45 * glow
				var scroll := fmod(t * 7.5, 5.5)
				for pi in range(3):
					var py := -5.5 + float(pi) * 5.5 - scroll
					if py > -6.2 and py < 5.0:
						_b.draw_rect(Rect2(-3.6, py, 7.2, 1.2), post_col)
						if py + 2.2 < 5.4:
							_b.draw_rect(Rect2(-3.6, py + 1.8, 4.5, 0.8), bar_col)
			# periodic thumb swipe flick along the bottom-right corner
			var swipe_ph := fmod(t * 0.45, 1.0)
			var flick := sin(clampf(swipe_ph / 0.14, 0.0, 1.0) * PI) * 2.2 if swipe_ph < 0.14 else 0.0
			_b.draw_circle(Vector2(2.8, 4.5 - flick), 1.3, skin)
		_draw_xf()
		# head: seen from above, a proper head of hair in their style
		head = fd * 5.0 - fd * 6.0 * drag_amt + step_sway * HEAD_FOLLOW
		var hood: bool = String(dress["headwear"]) == "hood"
		if hair_style == "ponytail" and not hood:
			# swinging against the stride, tied high
			var swing := side * roll * 1.4
			var tail := HumanLook.Form.smooth([[head - fd * 6.0, 2.2, hair_col, hair_col.darkened(0.12)],
				[head - fd * 11.0 + swing * 0.4, 3.9, hair_col, hair_col.darkened(0.12)],
				[head - fd * 17.0 + swing, 2.8, hair_col, hair_col.darkened(0.12)], [head - fd * 21.0 + swing * 1.6, 0.5, hair_col, hair_col.darkened(0.12)]])
			HumanLook.Form.outline(_b, tail, 0.8)
			HumanLook.Form.tube(_b, tail, 0.16, 0.42)
			_b.draw_circle(head - fd * 8.4, 2.6, Color(0.86, 0.30, 0.42))
		elif hair_style == "long" and not hood:
			HumanLook.draw_hair_fall(_b, head, fd, 8.6, hair_col)
		var top_style: String = top_style_of(hair_style)
		HumanLook.draw_head(_b, head, fd, 9.0, skin, hair_col, top_style, String(dress["headwear"]),
			dress["headwear_col"])
		if Game.night and phone_away < 0.7:
			var face_glow := Color(0.68, 0.84, 1.0, 0.20 * (0.55 + 0.2 * sin(t * 7.3)) * (1.0 - phone_away))
			_b.draw_circle(head + fd * 4.6, 4.2, face_glow)
		if String(dress["eyewear"]) == "sunglasses":
			for sg2: float in [-1.0, 1.0]:
				_b.draw_circle(head + fd * 5.9 + side * 3.2 * sg2, 2.4, Color(0.08, 0.08, 0.10))
			_b.draw_line(head + fd * 5.9 + side * 1.0, head + fd * 5.9 - side * 1.0, Color(0.08, 0.08, 0.10), 1.0)
		if aloft:
			# the phone thrust skyward, hunting for a bar that will not come,
			# or both of them cheering
			for sg: float in [-1.0, 1.0]:
				if sg == reel_sg and (state == HState.SIGNAL or hold_amt >= 0.5):
					continue
				var from := sway + side * 10.0 * sg
				var way := 1.0 if from.x >= 0.0 else -1.0
				var up := head + (Vector2(15.0 * way, -19.0 + sin(t * 14.0 + sg) * 2.0) if state == HState.GOAL
					else Vector2(6.0 * way, -24.0 + sin(t * 5.0) * 1.5))
				_raised_arm(from, head, up, sleeve, skin, sg != reel_sg)
		if Game.weather == "snow":
			var hc := fposmod(t + 0.9, 2.7)
			if hc < 0.95:
				var hf2 := hc / 0.95
				var bp := head + fd * (9.0 + hf2 * 11.0) + Vector2(0.0, -hf2 * 4.5)
				_b.draw_circle(bp, 2.6 + hf2 * 3.2, Color(0.95, 0.97, 1.0, sin(hf2 * PI) * 0.28))
	if wading:
		# waist-deep, phone held higher, ripples of shame around the middle
		_b.draw_circle(Vector2(0, 4), 17.0, Color(0.42, 0.56, 0.66, 0.55))
		for i in range(2):
			var rr := fmod(t * 1.3 + i * 0.5, 1.2)
			_b.draw_arc(Vector2(0, 4), 16.0 + rr * 18.0, 0, TAU, 20, Color(0.82, 0.9, 1.0, 0.3 * (1.0 - rr / 1.2)), 2.0)
	# whatever she has stood in, now on your trousers. The compounding joke:
	# they never notice, and it stacks up over the whole walk.
	for sm in main.owner_smudges:
		var sc: Color = main.SUBSTANCES[String(sm.kind)].col
		var so: Vector2 = sm.off
		_b.draw_circle(so, 4.6, Color(sc.r, sc.g, sc.b, 0.85))
		_b.draw_circle(so + Vector2(-2.6, -2.2), 2.0, Color(sc.r, sc.g, sc.b, 0.8))
		_b.draw_circle(so + Vector2(2.6, -2.2), 2.0, Color(sc.r, sc.g, sc.b, 0.8))
	if carrying_bag:
		# hung from the hand with the reel in it
		_b.draw_circle(leash_hand * 0.8 - fd * 4.0, 5.3, HumanLook.Form.INK)
		_b.draw_circle(leash_hand * 0.8 - fd * 4.0, 4.5, BAG_WHITE)
	if state == HState.SIGNAL:
		# no bars, over the phone held up
		var up := head + Vector2(6.0 if leash_hand.dot(side) * side.x <= 0.0 else -6.0, -26.0)
		for b in range(3):
			_b.draw_rect(Rect2(up.x - 5.0 + b * 3.0, up.y - 15.0 - b * 2.0, 2.0, 4.0 + b * 2.0), Color(0.6, 0.6, 0.65))
		_b.draw_line(up + Vector2(-6, -18), up + Vector2(7, -6), Color(1, 0.4, 0.4), 2.0)
	if state == HState.FALLEN and state_t > FALL_RISE * 0.5:
		for i in range(3):
			var a := t * 3.0 + TAU * i / 3.0
			_b.draw_circle(head + Vector2.from_angle(a) * 22.0, 2.5, Color(1, 0.9, 0.4))
	elif state == HState.WHIRL:
		# The orbit, read from outside: where she has just been, how fast she
		# is going now, and that she is still being hauled in. The node itself
		# is spinning, so world directions come back into its frame and the
		# arcs animate freely.
		var spin := clampf(whirl_omega / WHIRL_OMEGA_MAX, 0.0, 1.0)
		var inward := clampf((whirl_r - WHIRL_R) / WHIRL_R, 0.0, 1.0)
		for j in range(4):
			var back := whirl_angle - whirl_dir * (0.12 + 0.11 * float(j))
			var ghost := whirl_pole + Vector2.from_angle(back) * whirl_r
			_b.draw_circle((ghost - global_position).rotated(-rotation), 11.0 - 1.8 * float(j),
				Color(0.92, 0.9, 0.95, (0.26 - 0.055 * float(j)) * spin))
		# speed lines, longer and brighter the faster the orbit has wound up
		for j in range(3):
			_b.draw_arc(Vector2.ZERO, 23.0 + j * 6.0, PI * 0.15, PI * (0.85 + 0.1 * spin), 10,
				Color(1, 1, 1, (0.34 - j * 0.09) * (0.45 + 0.55 * spin)), 2.5 + spin)
		if inward > 0.02:
			# grit kicked up behind her while the orbit still tightens in
			var out := (global_position - whirl_pole).normalized().rotated(-rotation)
			for k in range(3):
				var ph := fmod(t * 6.0 + float(k) * 0.33, 1.0)
				_b.draw_circle(out * (14.0 + ph * 20.0), 2.5 + ph * 3.5,
					Color(0.94, 0.91, 0.84, 0.5 * (1.0 - ph) * inward))
	elif main.whirl_arm_amount() > 0.0:
		# the quarter second before an orbit: the rope taking up round the
		# pole she is about to go round, so it is never a surprise
		var wind: float = main.whirl_arm_amount()
		var to_pole: Vector2 = main.leash.human_contact_pole - global_position
		if to_pole.length() > 1.0 and is_finite(to_pole.x) and is_finite(to_pole.y):
			var at := to_pole.normalized().rotated(-rotation) * 16.0
			for k in range(2):
				_b.draw_arc(at, 9.0 + 7.0 * float(k) * wind, 0.0, TAU, 12,
					Color(1.0, 0.95, 0.7, 0.34 * wind / (1.0 + float(k))), 2.0)
	elif strain:
		_b.draw_line(Vector2(16, -36), Vector2(16, -27), Color(1, 0.85, 0.3), 3.0)
		_b.draw_circle(Vector2(16, -22), 2.0, Color(1, 0.85, 0.3))
	if super_flying():
		# the air going round with them
		for k in range(2):
			var a := super_angle + PI * float(k) - rotation
			_b.draw_arc(Vector2.ZERO, 31.0, a - whirl_dir * 1.5, a, 12, Color(1.0, 0.97, 0.88, 0.5), 3.0)
			_b.draw_arc(Vector2.ZERO, 37.0, a - whirl_dir * 1.0, a, 10, Color(1.0, 0.97, 0.88, 0.25), 2.0)
	if whirl_flung_t > 0.0 and velocity.length() > 60.0:
		# flung: stretched out along the launch, with the air she left behind
		var amt := whirl_flung_t / WHIRL_STRETCH_T
		var trail := -velocity.normalized().rotated(-rotation)
		for k in range(3):
			var o := side * (6.0 - 6.0 * float(k))
			_b.draw_line(o, o + trail * (26.0 + 14.0 * float(k)) * amt,
				Color(1.0, 0.97, 0.88, 0.40 * amt), 3.0 - 0.6 * float(k))


# An arm thrown up over the head, on the screen's own up, `phone` in its fist.
func _raised_arm(shoulder: Vector2, head: Vector2, hand: Vector2, sleeve: Color, skin: Color, phone: bool) -> void:
	var sg := 1.0 if shoulder.x >= 0.0 else -1.0
	var elbow := shoulder.lerp(hand, 0.5) + Vector2(3.0 * sg, 0.0)
	# round the head, not across the face
	if absf(elbow.x - head.x) < 12.0:
		elbow.x = head.x + 12.0 * sg
	if phone:
		_draw_xf(hand + Vector2(0.0, -5.0), 0.12 * sg, Vector2(0.9, 0.9))
		_b.draw_rect(Rect2(-6.8, -9.8, 13.6, 19.6), HumanLook.Form.INK)
		_b.draw_rect(Rect2(-6, -9, 12, 18), Color(0.22, 0.23, 0.27))
		_b.draw_rect(Rect2(-4.5, -7, 9, 14), Color(0.7, 0.85, 1.0, 0.8))
		_draw_xf()
	HumanLook._draw_arm(_b, shoulder, elbow, hand, 6.4, sleeve, skin)


# how the top of the head is drawn for a hair style seen from above
static func top_style_of(hair_style: String) -> String:
	return String({"ponytail": "long", "bob": "long", "long": "long"}.get(hair_style, hair_style))


# Whirling: swung round the pole on her own leash like a tetherball, held
# out flat. Both hands on the leash where it is clipped (toward the pole),
# head between her arms, body and legs flying out behind, the legs kicking,
# the phone still clutched in one hand. The node is turned so that hand
# faces the pole (the WHIRL tick), so all of this is in its own frame.
# Flat on the ground from above: legs out behind, arms flung wide, the phone
# skidded out of reach ahead, and a ring of dust kicked up as they land.
# Returns where the head is, for the stars. Batched like the rest of the
# body: no draw call of its own.
func _draw_fallen_body(skin: Color, shirt: Color, pants: Color, hair_col: Color, top_style: String,
		dress: Dictionary) -> Vector2:
	var fd := face_dir
	var side := fd.orthogonal()
	# 0 as they land, 1 once settled: the sprawl opens out and the phone
	# slides to a stop over the first FALL_SETTLE seconds
	var since := FALL_TIME - state_t
	var k := clampf(since / FALL_SETTLE, 0.0, 1.0)
	var ease := 1.0 - (1.0 - k) * (1.0 - k)
	# 0 while down, 1 as they stand: the sprawl draws in under them
	var rk := clampf(1.0 - state_t / FALL_RISE, 0.0, 1.0)
	var rise := rk * rk * (3.0 - 2.0 * rk)
	if since < FALL_DUST_T:
		var d := since / FALL_DUST_T
		for j in range(7):
			var a := TAU * float(j) / 7.0 + 0.4
			var at := Vector2.from_angle(a) * Vector2(30.0, 22.0) * (0.7 + 0.6 * d)
			_b.draw_circle(at.rotated(fd.angle()), 4.0 + 5.0 * d, Color(0.94, 0.91, 0.84, 0.55 * (1.0 - d)))
	var shoe: Color = Game.human_look.get("shoe", pants.darkened(0.4))
	for sg: float in [-1.0, 1.0]:
		var hip := -fd * 9.0 + side * 5.0 * sg
		var foot := -fd * (24.0 + 6.0 * ease) + side * (7.0 + 5.0 * ease * (1.0 if sg > 0.0 else 0.6)) * sg
		foot = foot.lerp(-fd * 6.0 + side * 8.0 * sg, rise)
		hip = hip.lerp(fd * 2.0 + side * 6.0 * sg, rise)
		var trouser := [[hip, 4.6, pants, pants.darkened(0.1)], [hip.lerp(foot, 0.5), 4.0, pants, pants.darkened(0.1)],
			[foot, 3.4, pants, pants.darkened(0.1)]]
		HumanLook.Form.outline(_b, trouser, 0.8)
		HumanLook._draw_shoe(_b, foot - fd * 2.0, -fd, 5.8, 3.8, shoe)
		HumanLook.Form.tube(_b, trouser, 0.12, 0.4)
	HumanLook.draw_torso(_b, -fd * 2.0 * (1.0 - rise), fd, Vector2(15.0, 12.5).lerp(Vector2(13.5, 16.0), rise),
		shirt, bool(dress["coat"]), dress["scarf"])
	var sleeve := shirt.darkened(0.08)
	# where the phone lies, and where it ends up: back in the hand
	var phone_at := fd * (22.0 + 16.0 * ease) + side * 9.0 * ease
	var held := fd * 13.0 + side * 6.0
	for sg: float in [-1.0, 1.0]:
		var sh := side * 11.0 * sg + fd * 6.0
		var hand := sh + (side * sg * (9.0 + 9.0 * ease) + fd * (6.0 + 6.0 * ease))
		if sg > 0.0:
			# the phone hand goes for it first and brings it in
			var reach := clampf(rise * 2.0, 0.0, 1.0)
			hand = hand.lerp(phone_at, reach).lerp(held, clampf(rise * 2.0 - 1.0, 0.0, 1.0))
		else:
			hand = hand.lerp(side * -9.0 + fd * 10.0, rise)
		HumanLook._draw_arm(_b, sh, sh.lerp(hand, 0.5) + fd * 1.5, hand, 6.4, sleeve, skin)
	var head := (fd * 17.0).lerp(fd * 5.0, rise)
	HumanLook.draw_head(_b, head, fd, 9.0, skin, hair_col, top_style, String(dress["headwear"]), dress["headwear_col"])
	# the phone, face up and still lit, out of reach past the hands until
	# they grab it on the way up
	var pick := clampf(rise * 2.0 - 1.0, 0.0, 1.0)
	if rise >= 0.5:
		phone_at = phone_at.lerp(held, pick)
	_draw_xf(phone_at, fd.angle() + PI / 2.0 + 0.6 * ease * (1.0 - pick), Vector2(0.75, 0.75))
	_b.draw_rect(Rect2(-6, -9, 12, 18), Color(0.1, 0.1, 0.12))
	_b.draw_rect(Rect2(-4.5, -7, 9, 14), Color(0.7, 0.85, 1.0, 0.75))
	_draw_xf()
	return head


# Batched like the rest of her: no draw call of its own.
func _draw_whirl_body(t: float, skin: Color, shirt: Color, pants: Color, hair_col: Color, top_style: String,
		dress: Dictionary) -> void:
	var fd := WHIRL_HAND.normalized()
	var side := fd.orthogonal()
	var grip := WHIRL_HAND
	var spin := clampf(whirl_omega / WHIRL_OMEGA_MAX, 0.0, 1.0)
	var shoe: Color = Game.human_look.get("shoe", pants.darkened(0.4))
	# legs out behind, longer as she flies flatter, kicking
	var reach := 26.0 + 8.0 * spin
	for sg: float in [-1.0, 1.0]:
		var kick := sin(t * 19.0 + sg * 1.7) * (2.0 + 2.5 * spin)
		var hip := -fd * 9.0 + side * 5.0 * sg
		var foot := -fd * reach + side * (8.0 * sg + kick)
		var trouser := [[hip, 4.6, pants, pants.darkened(0.1)], [hip.lerp(foot, 0.5), 4.0, pants, pants.darkened(0.1)],
			[foot, 3.4, pants, pants.darkened(0.1)]]
		HumanLook.Form.outline(_b, trouser, 0.8)
		HumanLook._draw_shoe(_b, foot - fd * 2.0, -fd, 5.8, 3.8, shoe)
		HumanLook.Form.tube(_b, trouser, 0.12, 0.4)
	HumanLook.draw_torso(_b, -fd * 3.0, fd, Vector2(13.0, 16.0), shirt, bool(dress["coat"]), dress["scarf"])
	# both arms up the leash to her grip
	var sleeve := shirt.darkened(0.08)
	for sg: float in [-1.0, 1.0]:
		var sh := side * 10.0 * sg
		var hand := grip + side * 2.5 * sg
		HumanLook._draw_arm(_b, sh, sh.lerp(hand, 0.5), hand, 6.4, sleeve, skin)
	# the phone, still in her fist: she is not letting go of that
	_draw_xf(grip - side * 7.0, fd.angle() + PI / 2.0 + 0.5, Vector2(0.7, 0.7))
	_b.draw_rect(Rect2(-6.8, -9.8, 13.6, 19.6), HumanLook.Form.INK)
	_b.draw_rect(Rect2(-6, -9, 12, 18), Color(0.1, 0.1, 0.12))
	_b.draw_rect(Rect2(-4.5, -7, 9, 14), Color(0.7, 0.85, 1.0, 0.6))
	_draw_xf()
	# head between her arms, hair blown back
	var head := fd * 4.0
	HumanLook.draw_head(_b, head, fd, 9.0, skin, hair_col, top_style, String(dress["headwear"]), dress["headwear_col"])
	for k in range(3):
		var streak := head - fd * (11.0 + float(k) * 3.0) + side * (float(k) - 1.0) * 4.0
		_b.draw_line(streak, streak - fd * (5.0 + 5.0 * spin), Color(hair_col.r, hair_col.g, hair_col.b, 0.55), 2.0)
