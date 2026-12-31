extends Node2D

# Another dog-walker: an NPC owner and dog joined by their own leash
# (a real leash.gd rope). They amble along the path. When their leash
# crosses yours, the two ropes drape over each other and TANGLE - the
# flagship dog-park mayhem, emergent from the shared rope physics.

const LeashHand := preload("res://entities/leash_hand.gd")
const Solids := preload("res://systems/solids.gd")
const BypasserRouteScript := preload("res://systems/bypasser_route.gd")
const Clay := preload("res://entities/clay.gd")
const DogAppearanceScript := preload("res://entities/dog_appearance.gd")
const HumanAppearanceScript := preload("res://entities/human_appearance.gd")
const TANGLE_REARM_S := 0.5
# Owner roots briefly on contact; bound so a stuck geometry contact cannot
# freeze the lane forever. 90 frames at 60 Hz = ordinary recovery target.
const TANGLE_ROOT_S := 0.4
const TANGLE_PAUSE_MAX_S := 1.5
# A tangle is hers when she crossed this pair's leash line, between owner
# and dog, this recently: she wove through them or circled them. Only then
# does it pay and does their owner apologise; one that just happens to her is
# a sound and nothing more.
const WEAVE_S := 3.0
# how far either side of their leash line counts as being at it
const WEAVE_REACH := 40.0
# Mercy ramp begins at the taut-escape budget (180 frames); hard release at
# 300 frames so every supported single-pair encounter frees in time.
const TANGLE_MERCY_RAMP_S := 3.0
const TANGLE_MERCY_S := 5.0
const PAIR_CLEARANCE := 48.0
const PAIR_MAX_LATERAL_SPEED := 90.0
const PAIR_MINIMUM_LOOKAHEAD := 240.0
const PAIR_LOOKAHEAD_TIME := 1.35
const DOG_SPEED := 90.0
# A dog that has dropped behind its place (a sniff stop left it there) trots
# to catch up, faster than any owner walks; DOG_TROT is also the fastest the
# dog ever goes on the walk.
const DOG_TROT := 150.0
const DOG_TROT_GAP := 30.0
# the owner ambles at this share of their pace while the dog sniffs or marks
const SNIFF_PACE := 0.75
# The walk: the dog goes a little ahead of its owner and to one side of the
# line, DOG_LEAD along the way they are walking and DOG_SIDE across, and the
# wander roll moves it about that spot (WANDER_ACROSS and WANDER_ALONG of it).
const DOG_LEAD := 70.0
const DOG_SIDE := 16.0
const WANDER_ACROSS := 0.6
const WANDER_ALONG := 0.45
# The leash: LEASH_LEN of strap from the fist to the collar. The owner takes
# in what the dog is not using, down to LEASH_MIN, keeping LEASH_SLACK of it
# as a gentle droop, at LEASH_REEL_SPEED; so slack never trails behind the
# pair. The dog can go LEASH_TAUT past the full length, which is the strap
# drawn taut, and never further than LEASH_CAP from its owner.
const LEASH_LEN := 92.0
const LEASH_MIN := 28.0
const LEASH_SLACK := 1.1
const LEASH_REEL_SPEED := 180.0
const LEASH_TAUT := 1.04
const LEASH_CAP := 118.0
# the fist holding the strap: beside the phone, on the dog's side
const HAND_OUT := 19.0          # how far out they hold the leash
const DOG_DETOUR_OFFSET := 12.0
# share of DOG_LEAD the dog keeps ahead while the pair detours round something
const DETOUR_LEAD := 0.7
# how far to the side of a held-up owner the dog waits
const DOG_WAIT_SIDE := 24.0
# No way ahead for the two abreast (the route wants PAIR_CLEARANCE round
# everything): after this long they stop waiting and thread through in single
# file, round the bodies themselves, for at least THREAD_S. Waiting on, they
# stood there for good: every pair out of Montjuïc's gate, at its escalators.
# Down at the bottom of the walk they go in at the door, as anybody would:
# walking on, they shuffled along the wall there for the rest of the walk.
const DOOR_NEAR := 100.0      # this far above it they turn for it
const DOOR_REACH := 26.0
const DOOR_FADE := 0.45
const BLOCKED_PATIENCE := 0.8
const THREAD_S := 2.0
const SPOT_R := 14.0          # no further than this from one spot
const SPOT_S := 2.0           # for this long: shut, whatever the plan says
const THREAD_PACE := 0.75
const THREAD_LOOK := 60.0     # how far on they aim
const THREAD_FLIP := 1.6      # no headway for this long: the other way round, twice as long each time
const THREAD_BEHIND := 40.0   # the dog comes along behind
const GAP_STEP := 6.0
const THREAD_TURNS := [0.0, 0.4, 0.8, 1.2, 1.57, 1.9, 2.3, 2.7]
const PARK_OWNER_SPEED := 82.0
const PARK_DOG_SPEED := 110.0
const PARK_RECALL_SPEED := 150.0
const PARK_STAY_MIN := 7.0
const PARK_STAY_MAX := 15.0
const RELEASH_DISTANCE := 18.0
# How the pair LOOKS alive (presentation, plus the dog's sniff stops): the
# owner walks only when actually moving and faces where they go; the dog
# eases up to speed instead of gliding, stops now and then to sniff (the
# leash then tows it on), looks at your dog only when it is close, and wags
# harder when it does.
const DOG_ACCEL := 320.0
const SNIFF_MIN := 0.8
const SNIFF_MAX := 1.9
const SNIFF_GAP_MIN := 3.0
const SNIFF_GAP_MAX := 7.5
const CURIOUS_R := 160.0
# a sniff stop goes to a post if there is one coming up by the dog's line: a
# hydrant, a lamppost, a tree, up to SPOT_REACH across and SPOT_AHEAD along
# the way they are walking. A good sniff there gets a reply MARK_P of the
# time, at most MARKS_MAX a walk, and leaves a mark your dog can read.
const SPOT_REACH := 80.0
const SPOT_AHEAD := 150.0
const MARK_P := 0.6
const MARK_T := 1.1
const MARKS_MAX := 2
# meeting your dog nose to nose: the other dog stops and sniffs back, and
# its owner waits that long; GRUMPY_P of dogs would rather not
const GREET_HOLD := 1.4
const GRUMPY_P := 0.2
# Meeting your dog on the way past. A friendly dog spots her from MEET_R and
# pulls over to say hello, its owner slowing to let it; a grumpy one goes
# stiff and stares for MEET_WARN (the telegraph every hazard gets), then
# lunges to the end of its leash barking every BARK_GAP while its owner stops
# and reels it in short. It is over once she is MEET_END away, once a walk.
const MEET_R := 150.0
const MEET_END := 230.0
const MEET_WARN := 0.8
const BARK_GAP := 0.55
const HELLO_PACE := 0.3
# how short a grumpy dog's owner holds it while it lunges
const LUNGE_LEASH := 0.7
# nearer than this to a lunging dog, she gets a fright
const LUNGE_SCARE_R := 46.0
# What the owner's hands are busy with (HumanAppearance.HABITS), by share of
# owners: most are on their phone, some on a call, some just walking the dog,
# some carrying a coffee.
const HABIT_SHARES := {"held": 0.45, "call": 0.15, "free": 0.25, "cup": 0.15}
# a phone owner stops dead now and then to type something
const TYPE_GAP_MIN := 9.0
const TYPE_GAP_MAX := 18.0
const TYPE_T := 1.4
# an owner without a phone in their face looks at your dog this near
const LOOK_R := 220.0
const LOOK_EASE := 6.0
# someone on a call says one line of it as they pass this near
const CALL_SAY_R := 240.0
# the longest a hello or a lunge goes on: then the owner walks on regardless
const HELLO_MAX := 4.0
# a friendly dog coming over stops this close, nose to nose
const NOSE_R := 24.0
const LUNGE_MAX := 4.5
const NAMES := ["a terrier", "a beagle", "a whippet", "a poodle", "a wiener dog", "a labrador",
	"a pit bull", "a pug", "a greyhound", "a collie", "a spaniel", "a chihuahua"]
const POSE_EASE := 0.25

enum PairState {
	WALKING,
	ARRIVING,
	PARKED,
	RECALLING,
	DEPARTING,
	GOING_IN,
}

var main: Node2D
var my_dog: Node2D
var npc_owner: Node2D
var npc_dog: Node2D
var leash: Node2D
var weave_t := 0.0
var _weave_side := 0.0
# this tangle has paid (she wove it); a tangle pays once at most
var tangle_paid := false
var vel := Vector2.ZERO
var owner_col := Color(0.5, 0.45, 0.55)
var dog_col := Color(0.6, 0.5, 0.4)
var owner_appearance_profile: Dictionary = {}
var appearance_profile: Dictionary = {}
var wander_t := 0.0
var wander := Vector2.ZERO
var seed_o := 0.0
var tangled_t := 0.0
# the strap had to haul the dog this frame: no bench may then hold it back
var towed_now := false
var tangle_active := false
var tangle_clear_t := 0.0
var tangle_touching := false
var tangle_root_acc := 0.0
var tangle_hold_t := 0.0
var mercy_shown := false
# After a hard mercy release, stay disengaged until geometry separates so the
# rising-edge reward cannot re-fire every TANGLE_MERCY_S on the same snag.
var mercy_hold := false
var sampled: Array[Vector2] = []
var route: RefCounted
var desired_vertical_speed := 0.0
var blocked_t := 0.0
var _spot_at := Vector2(INF, INF)
var _spot_t := 0.0
var thread_t := 0.0
var thread_side := 1.0
var _thread_best := INF       # the least way left to go so far, and since when
var _thread_still := 0.0
var _thread_try := THREAD_FLIP
var door_y := INF              # from here down they make for the door
var _door_still := 0.0        # no nearer the door for this long
var _door_best := INF
var _thread_round := false    # they have looked for the way through what is ahead
var _thread_x := INF          # and it is here
var pair_state := PairState.WALKING
var park_gate_y := -INF
var park_bounds := Rect2()
var park_spot := Vector2.ZERO
var park_stay_t := 0.0
var park_dog_vel := Vector2.ZERO
var park_slot_id := -1
var park_area_configured := false
var walking_lane_x := 0.0
# the pose: velocities measured from where the owner and dog actually went,
# where each faces, and how far each has walked (the gait follows distance,
# so a rooted owner stands still instead of walking on the spot)
var owner_pose_vel := Vector2.ZERO
var dog_pose_vel := Vector2.ZERO
var owner_face := Vector2.DOWN
var dog_face := Vector2.DOWN
var owner_stride := 0.0
const DOG_GAIT := 0.15             # and of the dog's, whose legs are shorter
const OWNER_GAIT := 0.092          # radians of the walk cycle a pixel walked
var dog_stride := 0.0
var dog_speed_now := 0.0
var sniff_t := 0.0
var sniff_gap := 0.0
var sniff_spot := Vector2(INF, INF)   # the post it is going to, or sniffing
var at_spot := false
var mark_t := 0.0
var marks_left := MARKS_MAX
var dog_name := "a dog"
var greet_t := 0.0
var grumpy := false
# meeting your dog: "" not yet, "hello", "warn", "lunge", then "done"
var meet := ""
var meet_t := 0.0
var bark_t := 0.0
# a bark just went off: the burst at its mouth, for the drawing
var bark_flash := 0.0
var _scared := false
var habit := "held"
var type_t := 0.0
var type_gap := 0.0
# where the owner's head points, on the canvas
var look_dir := Vector2.DOWN
var _said := false
var _habit_rng := RandomNumberGenerator.new()
# your dog has sniffed noses with this one: a hello is over when that sniff is
var _greeted := false
# which side of the line this dog walks on: +1 right, -1 left (in x)
var dog_side := 1.0
var _grip := LeashHand.new()
# how far ahead of the dog's center its collar is drawn
var collar_reach := 0.0
# its own dice, so a sniff stop never moves the shared seed the rest of the
# walk (and the autowalk) depends on
var life_rng := RandomNumberGenerator.new()


func setup(m: Node2D, mine: Node2D, poles: Array[Vector2], start: Vector2, direction: Vector2) -> void:
	add_to_group("pairs")
	main = m
	if main.has_method("street_door"):
		door_y = float(main.START_Y) - DOOR_NEAR
	my_dog = mine
	vel = direction * randf_range(58.0, 82.0)
	seed_o = randf() * 10.0
	life_rng.seed = int(seed_o * 100000.0) + 7
	# from the seed already rolled, so the shared dice are not moved
	dog_side = 1.0 if int(seed_o * 1000.0) % 2 == 0 else -1.0
	_grip.put(owner_face, Vector2(dog_side, owner_face.y))
	sniff_gap = life_rng.randf_range(1.0, SNIFF_GAP_MAX)
	dog_name = NAMES[life_rng.randi() % NAMES.size()]
	grumpy = life_rng.randf() < GRUMPY_P
	# its own dice, so the dog's sniffing keeps the rolls it had
	_habit_rng.seed = int(seed_o * 100000.0) + 31
	habit = _roll_habit(_habit_rng.randf())
	type_gap = _habit_rng.randf_range(TYPE_GAP_MIN * 0.4, TYPE_GAP_MAX)
	owner_face = direction.normalized() if direction.length() > 0.1 else Vector2.DOWN
	dog_face = owner_face
	look_dir = owner_face
	var owner_appearance_key := randi()
	owner_appearance_profile = HumanAppearanceScript.profile_for_key(owner_appearance_key)
	owner_col = owner_appearance_profile["shirt_color"]
	var dog_appearance_key := randi()
	appearance_profile = DogAppearanceScript.profile_for_key(dog_appearance_key)
	dog_col = appearance_profile["base_color"]
	collar_reach = DogAppearanceScript.collar_reach(appearance_profile)
	npc_owner = Node2D.new()
	npc_owner.position = start
	add_child(npc_owner)
	npc_dog = Node2D.new()
	npc_dog.position = start + _lead_offset(owner_face)
	add_child(npc_dog)
	leash = Node2D.new()
	leash.set_script(load("res://entities/leash.gd"))
	leash.z_index = 6
	add_child(leash)
	leash.setup(npc_dog, npc_owner, poles, LEASH_LEN)
	_place_hand()
	leash.rest_len = _leash_want()


func configure_route(
	preferred_x: float,
	min_x: float,
	max_x: float,
	blockers: Array[Dictionary]
) -> bool:
	route = BypasserRouteScript.new(
		preferred_x,
		min_x,
		max_x,
		PAIR_CLEARANCE,
		PAIR_MAX_LATERAL_SPEED,
		PAIR_MINIMUM_LOOKAHEAD,
		PAIR_LOOKAHEAD_TIME
	)
	route.call("configure_blockers", blockers)
	desired_vertical_speed = vel.y
	walking_lane_x = preferred_x
	var formation_offsets: Array[Vector2] = [Vector2.ZERO, npc_dog.position - npc_owner.position]
	var spawn: Dictionary = route.call(
		"find_clear_spawn_x",
		npc_owner.global_position.y,
		desired_vertical_speed,
		formation_offsets
	)
	if not bool(spawn.found):
		route = null
		return false
	var shift_x := float(spawn.x) - npc_owner.global_position.x
	if not is_zero_approx(shift_x):
		npc_owner.position.x += shift_x
		npc_dog.position.x += shift_x
		leash.resnap()
	return true


# how far each is kept outside anything solid (systems/solids.gd)
const OWNER_R := 11.0
const DOG_R := 7.0


func configure_park_area(gate_y: float, bounds: Rect2) -> void:
	park_gate_y = gate_y
	park_bounds = bounds
	park_area_configured = bounds.size.x > 0.0 and bounds.size.y > 0.0


func begin_park_arrival(slot_id: int, spot: Vector2) -> bool:
	if not park_area_configured or pair_state != PairState.WALKING or slot_id < 0:
		return false
	park_slot_id = slot_id
	park_spot = Solids.push_out(main, spot, OWNER_R)
	pair_state = PairState.ARRIVING
	return true


func initialize_parked_departure(
	slot_id: int,
	spot: Vector2,
	dog_position: Vector2,
	stay_time: float
) -> bool:
	if not park_area_configured or pair_state != PairState.WALKING or slot_id < 0:
		return false
	park_slot_id = slot_id
	park_spot = Solids.push_out(main, spot, OWNER_R)
	npc_owner.position = park_spot
	npc_dog.position = Vector2(
		clampf(dog_position.x, park_bounds.position.x, park_bounds.end.x),
		clampf(dog_position.y, park_bounds.position.y, park_bounds.end.y)
	)
	_enter_parked(stay_time)
	return true


func begin_park_recall() -> void:
	# Same cancellation rules on every recall entry, including no-op calls
	# from WALKING tests/paths that only need the tangle cleared.
	_cancel_tangle()
	if pair_state == PairState.PARKED or pair_state == PairState.ARRIVING:
		if pair_state == PairState.ARRIVING:
			park_spot = npc_owner.position
		pair_state = PairState.RECALLING
		park_stay_t = 0.0
		park_dog_vel = Vector2.ZERO
	if pair_state == PairState.RECALLING:
		_suspend_leash()


func begin_departure() -> void:
	begin_home_departure()


func begin_home_departure() -> void:
	if pair_state == PairState.WALKING:
		if desired_vertical_speed < 0.0:
			desired_vertical_speed = absf(desired_vertical_speed)
			vel = Vector2(0.0, desired_vertical_speed)
		return
	begin_park_recall()


func get_pair_state() -> PairState:
	return pair_state


func is_park_lifecycle_active() -> bool:
	return pair_state != PairState.WALKING and pair_state != PairState.GOING_IN


func has_park_slot() -> bool:
	return park_slot_id >= 0


func is_parked() -> bool:
	return pair_state == PairState.PARKED


# how far past the view a pair still redraws: past the box around owner and
# dog, the owner's body and phone, both shadows, the rope's sag and a step
const VIEW_MARGIN := 100.0


func _physics_process(delta: float) -> void:
	if main.phase == "freedom" and not park_area_configured:
		queue_free()
		return
	if main.frozen:
		return
	var owner_was: Vector2 = npc_owner.position
	var dog_was: Vector2 = npc_dog.position
	var seen := Clay.in_view(self, main,
		Rect2(npc_owner.global_position, Vector2.ZERO).expand(npc_dog.global_position), VIEW_MARGIN)
	leash.out_of_view = not seen
	towed_now = false
	tangled_t = maxf(0.0, tangled_t - delta)
	if main.phase == "home" and (
		pair_state == PairState.PARKED or pair_state == PairState.ARRIVING
	):
		begin_park_recall()
	match pair_state:
		PairState.ARRIVING:
			_tick_arriving(delta)
		PairState.PARKED:
			_tick_parked(delta)
		PairState.RECALLING:
			_tick_recalling(delta)
		PairState.DEPARTING:
			_tick_departing(delta)
		PairState.GOING_IN:
			_tick_going_in(delta)
		_:
			_tick_walking(delta, true)
			if desired_vertical_speed > 0.0 and npc_owner.position.y > door_y and greet_t <= 0.0:
				pair_state = PairState.GOING_IN
	if pair_state == PairState.WALKING:
		if absf(npc_owner.position.y - float(main.cam.position.y)) > 1200.0:
			queue_free()
	if pair_state == PairState.WALKING and not towed_now and _in_solid(npc_dog.position) and not _in_solid(dog_was):
		# its wander and its detour lead ignore benches: it stops short instead,
		# but a towed dog follows the strap, or it would leap the bench once freed
		npc_dog.position = dog_was
	# but not while it crosses to their other side to go round something: the
	# two moves were as strong as each other, and it never got over
	var crossing := pair_state == PairState.WALKING and route != null \
		and (bool(route.get("formation_transitioning")) or int(route.get("detour_side")) != 0)
	if (pair_state == PairState.WALKING or pair_state == PairState.PARKED) and not crossing:
		_off_feet(delta)
	if not (pair_state == PairState.RECALLING and _recall_still > RECALL_HOP_S):
		npc_dog.position = Solids.push_out(main, npc_dog.position, DOG_R)
	_update_pose(owner_was, dog_was, delta)
	# owner/dog move via transform every frame; redraw the pose at ~30fps
	if Engine.get_physics_frames() % 2 == 0 and seen:
		Redraw.later(self)


# beside its owner or before them, never stood on their feet
const FEET := 20.0
const FEET_PXPS := 90.0

func _off_feet(delta: float) -> void:
	var off := npc_dog.position - npc_owner.position
	var d := off.length()
	if d >= FEET:
		return
	var out := off / d if d > 0.5 else Vector2(dog_side, 0.0)
	npc_dog.position = npc_owner.position + out * minf(d + FEET_PXPS * delta, FEET)


func _in_solid(p: Vector2) -> bool:
	return route != null and bool(route.call("in_body", p))


# your dog has come up nose to nose: stop, sniff back, the owner waits
func greet() -> void:
	greet_t = GREET_HOLD
	_greeted = true
	sniff_t = maxf(sniff_t, GREET_HOLD)
	sniff_spot = Vector2(INF, INF)
	at_spot = false
	mark_t = 0.0


# Two owners about to share a spot each keep half a body to their own side
# until they are past: they walked through one another, or the whole length of
# a bridge one on top of the other.
const PASS_LOOK := 130.0       # how far up or down the walk they mind another
const PASS_GAP := 34.0         # shoulder to shoulder
const PASS_SPEED := 46.0
const PASS_BACK := 0.4         # the pace of one dropping back behind another
var dropping_back := false     # both going round the same thing: this one waits
# Two coming at each other down one lane round something: neither would leave
# it, and each moved the other back off the spot, for as long as you watched.
# The one coming down steps out of the lane until the other is by.
var _oncoming_x := INF         # the lane somebody is coming up at this one, or INF
const JAM_S := 1.0             # shoulder to shoulder this long with no room to step out
const SQUEEZE_S := 1.5         # and they squeeze past
var _jam_t := 0.0
var _squeeze_t := 0.0

func _keep_apart(delta: float) -> void:
	dropping_back = false
	_oncoming_x = INF
	if route == null or main == null:
		return
	var round_it := thread_t > 0.0 or int(route.get("detour_side")) != 0
	var others: Variant = main.get("pairs_cache")
	if others is not Array:
		return
	var here: Vector2 = npc_owner.global_position
	var lane: float = float(route.get("preferred_x"))
	var near := false
	# and your human, who will not look up: they walked straight through them
	var yours: Variant = main.get("human")
	if is_instance_valid(yours) and yours is Node2D and not round_it:
		var at: Vector2 = (yours as Node2D).global_position
		if absf(at.y - here.y) < PASS_LOOK and absf(here.x - at.x) < PASS_GAP * 1.5:
			near = true
			if absf(here.x - at.x) < PASS_GAP:
				lane = at.x + (1.0 if here.x >= at.x else -1.0) * (PASS_GAP + 2.0)
				# hard against the edge there is no room on that side: the other
				if lane < float(route.get("min_x")) or lane > float(route.get("max_x")):
					lane = at.x - (1.0 if here.x >= at.x else -1.0) * (PASS_GAP + 2.0)
	for o: Variant in others:
		if not is_instance_valid(o) or o is not Node2D or o == self or not is_instance_valid(o.get("npc_owner")):
			continue
		var there: Vector2 = (o.npc_owner as Node2D).global_position
		if absf(there.y - here.y) > PASS_LOOK:
			continue
		var gap := here.x - there.x
		if absf(gap) > PASS_GAP * 1.5:
			continue
		var way := signf(desired_vertical_speed)
		if round_it:
			# no room to go aside: whoever is behind, going the same way
			var ahead := (there.y - here.y) * way
			if way > 0.0 and float(o.desired_vertical_speed) < 0.0 and ahead > -OWNER_R:
				_oncoming_x = there.x
			if way == signf(float(o.desired_vertical_speed)) and ahead < PASS_GAP + 12.0 \
					and (ahead > 1.0 or (ahead > -1.0 and get_instance_id() < o.get_instance_id())):
				dropping_back = true
			continue
		near = true
		if absf(gap) < PASS_GAP:
			# level with each other, whoever came first goes left
			var side := signf(gap) if absf(gap) > 0.5 else (-1.0 if get_instance_id() < o.get_instance_id() else 1.0)
			lane = here.x + side * (PASS_GAP - absf(gap) + 2.0)
	if round_it:
		return
	if not near:
		lane = walking_lane_x
	route.set("preferred_x", move_toward(float(route.get("preferred_x")),
		clampf(lane, float(route.get("min_x")), float(route.get("max_x"))), PASS_SPEED * delta))


func _give_way(before: Vector2, to: Vector2, delta: float) -> Vector2:
	if _oncoming_x == INF:
		return to
	# away from what they are both going round, where there is room for it
	var out := float(route.get("detour_side"))
	if out == 0.0:
		out = 1.0 if before.x > _oncoming_x else -1.0
	for s: float in [out, -out]:
		var x := _oncoming_x + s * PASS_GAP
		if x < float(route.get("min_x")) or x > float(route.get("max_x")) \
				or bool(route.call("in_reach", Vector2(x, before.y))) or Solids.blocked(main, Vector2(x, before.y), OWNER_R * 0.8):
			continue
		# out of the way first, then on
		return Vector2(move_toward(before.x, x, PASS_SPEED * delta),
			before.y if absf(before.x - x) > PASS_GAP * 0.4 else to.y)
	return to


# And if it comes to that, shoulder to shoulder: somebody comes at them too
# fast or too much aslant to step aside for, and they are moved off the spot.
const SHOULDERS := 25.0

func _shoulder_aside(delta: float) -> void:
	if main == null or route == null:
		return
	var others: Variant = main.get("pairs_cache")
	var way := signf(desired_vertical_speed)
	var jammed := false
	_squeeze_t = maxf(0.0, _squeeze_t - delta)
	if others is Array:
		for o: Variant in others:
			if is_instance_valid(o) and o is Node2D and o != self and is_instance_valid(o.get("npc_owner")):
				var at: Vector2 = (o.npc_owner as Node2D).global_position
				var facing := way * float(o.desired_vertical_speed) < 0.0 and (at.y - npc_owner.global_position.y) * way > 0.0
				if facing and at.distance_to(npc_owner.global_position) < SHOULDERS + 4.0:
					jammed = true
				if _squeeze_t <= 0.0 or not facing:
					_off_spot(at)
	_jam_t = _jam_t + delta if jammed else 0.0
	if _jam_t > JAM_S and _squeeze_t <= 0.0:
		_squeeze_t = SQUEEZE_S
		_jam_t = 0.0
	# your human last: whoever else is about, nobody stands in them
	var yours: Variant = main.get("human")
	if is_instance_valid(yours) and yours is Node2D:
		_off_spot((yours as Node2D).global_position)


func _off_spot(at: Vector2) -> void:
	var away: Vector2 = npc_owner.global_position - at
	if away.length() >= SHOULDERS:
		return
	var out := away.normalized() if away.length() > 0.5 else Vector2(1.0, 0.0)
	# straight off, or round to either side if something solid is there
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var to: Vector2 = npc_owner.position + (at + out.rotated(turn) * SHOULDERS - npc_owner.global_position)
		if to.x >= float(route.get("min_x")) and to.x <= float(route.get("max_x")) and not Solids.blocked(main, to, OWNER_R * 0.8):
			npc_owner.position = to
			return


# Their dog is somebody too: it stood in your human's shoes for a sniff, or
# trotted through them on its way across.
const DOG_SHOULDERS := 26.0

func _dog_aside() -> void:
	var yours: Variant = main.get("human") if main != null else null
	if not is_instance_valid(yours) or yours is not Node2D:
		return
	var at: Vector2 = (yours as Node2D).global_position
	var away: Vector2 = npc_dog.global_position - at
	if away.length() >= DOG_SHOULDERS:
		return
	# round the side its owner is on, so the strap does not cross your human
	var out := away.normalized() if away.length() > 0.5 else Vector2(signf(npc_owner.global_position.x - at.x + 0.01), 0.0)
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var to: Vector2 = npc_dog.position + (at + out.rotated(turn) * DOG_SHOULDERS - npc_dog.global_position)
		if not Solids.blocked(main, to, DOG_R):
			npc_dog.position = to
			return


# Held where they stand by a snag or a hello, they still step out of your
# human's way: "Excuse me, go ahead", and your human went through them.
func _make_way(delta: float) -> void:
	var yours: Variant = main.get("human") if main != null else null
	if not is_instance_valid(yours) or yours is not Node2D:
		return
	var away: Vector2 = npc_owner.global_position - (yours as Node2D).global_position
	if absf(away.y) > PASS_LOOK * 0.6 or absf(away.x) > PASS_GAP:
		return
	var side := 1.0 if away.x >= 0.0 else -1.0
	var to: Vector2 = npc_owner.position + Vector2(side * PASS_SPEED * delta, 0.0)
	if to.x < float(route.get("min_x")) or to.x > float(route.get("max_x")) or Solids.blocked(main, to, OWNER_R * 0.8):
		return
	npc_owner.position = to


func _tick_walking(delta: float, _allow_arrival: bool) -> void:
	_keep_apart(delta)
	greet_t = maxf(0.0, greet_t - delta)
	_tick_meet(delta)
	_tick_habit(delta)
	var route_was_clear := (
		route != null
		and int(route.get("detour_side")) == 0
		and not bool(route.get("blocked"))
	)
	if route_was_clear:
		wander_t -= delta
		if wander_t <= 0.0:
			# its own dice: how often this rolls depends on the route, and must
			# not move the shared seed the rest of the walk depends on
			wander_t = life_rng.randf_range(0.6, 1.6)
			wander = Vector2(life_rng.randf_range(-1, 1), life_rng.randf_range(-1, 1)) * 40.0
	var clear_dog_offset := _clear_dog_offset()
	# round an obstacle the dog still goes a little ahead, on the detour's side
	var detour_lead := _lead_offset(Vector2(0.0, desired_vertical_speed)).y * DETOUR_LEAD
	# the owner ambles in their lane; a tangle roots them in place
	if tangled_t <= 0.0 and greet_t <= 0.0 and route != null:
		var before: Vector2 = npc_owner.position
		var formation_offsets: Array[Vector2] = [
			Vector2.ZERO,
			npc_dog.position - before,
		]
		var left_offsets: Array[Vector2] = [
			Vector2.ZERO,
			Vector2(-DOG_DETOUR_OFFSET, detour_lead),
		]
		var right_offsets: Array[Vector2] = [
			Vector2.ZERO,
			Vector2(DOG_DETOUR_OFFSET, detour_lead),
		]
		var clear_offsets: Array[Vector2] = [
			Vector2.ZERO,
			clear_dog_offset,
		]
		var result: Dictionary = route.call(
			"step",
			before,
			desired_vertical_speed,
			delta,
			formation_offsets,
			left_offsets,
			right_offsets,
			clear_offsets
		)
		var to := Vector2(
			float(result.x),
			before.y
				if bool(result.blocked) or bool(result.formation_transitioning)
				else before.y + desired_vertical_speed * delta * _owner_pace()
		)
		# shut, or open by the plan and yet not a step taken
		var held := absf(to.y - before.y) + absf(to.x - before.x) < 0.02 and _owner_pace() > 0.5
		blocked_t = blocked_t + delta if bool(result.blocked) or held else 0.0
		# or stepping, and turned back each time by something the plan was never
		# told of: what counts is whether they have got anywhere
		if before.distance_to(_spot_at) > SPOT_R:
			_spot_at = before
			_spot_t = 0.0
		elif _owner_pace() > 0.5 and _oncoming_x == INF:
			_spot_t += delta
		if blocked_t > BLOCKED_PATIENCE or _spot_t > SPOT_S:
			_spot_t = 0.0
			if thread_t <= 0.0:
				_thread_best = INF
				_thread_still = 0.0
				_thread_try = THREAD_FLIP
				thread_side = dog_side
				_thread_round = false
				_thread_x = INF
			thread_t = THREAD_S
		if thread_t > 0.0:
			thread_t -= delta
			to = _thread(before, delta)
		to = _give_way(before, to, delta)
		# the route knows the big things; trees and odd furniture it was never
		# told of (main.route_blockers) they go round as they meet them
		npc_owner.position = to
		if Solids.blocked(main, to, OWNER_R * 0.8):
			npc_owner.position = Solids.step_to(main, before, to + Vector2(0.0, signf(desired_vertical_speed) * 40.0),
				maxf(before.distance_to(to), absf(desired_vertical_speed) * delta), OWNER_R * 0.8)
	elif route != null:
		_make_way(delta)
	_shoulder_aside(delta)
	var detour_side := int(route.get("detour_side")) if route != null else 0
	var route_blocked := bool(route.get("blocked")) if route != null else false
	if thread_t > 0.0:
		var tail := npc_owner.position - Vector2(0.0, signf(desired_vertical_speed) * THREAD_BEHIND)
		npc_dog.position = npc_dog.position.move_toward(tail, DOG_TROT * delta)
	elif detour_side != 0:
		var detour_target := Vector2(
			float(route.get("detour_target_x")) + detour_side * DOG_DETOUR_OFFSET,
			npc_owner.position.y + detour_lead
		)
		npc_dog.position = _move_dog_lateral_first(
			npc_dog.position,
			detour_target,
			DOG_SPEED * delta
		)
	elif route_blocked:
		# the way ahead is shut: it waits at its owner's side, not on their feet
		npc_dog.position = _move_dog_lateral_first(
			npc_dog.position,
			npc_owner.position + Vector2(dog_side * DOG_WAIT_SIDE, 0.0),
			DOG_SPEED * delta
		)
	else:
		# Outside a detour the dog wanders about its owner, and now and then
		# stops dead with its nose down; the leash tows it on if that goes on
		# too long, which is exactly what a dog on a sniff does.
		var target := npc_owner.position + clear_dog_offset
		if route != null:
			target.x = clampf(
				target.x,
				float(route.get("min_x")),
				float(route.get("max_x"))
			)
		if meet == "hello" and (greet_t > 0.0 or npc_dog.position.distance_to(my_dog.global_position - global_position) < NOSE_R):
			# nose to nose: it stays put for the sniff
			dog_speed_now = 0.0
		elif meet == "hello" or meet == "lunge":
			# straight for your dog, as far as the leash lets it
			var to: Vector2 = my_dog.global_position - global_position
			dog_speed_now = move_toward(dog_speed_now, DOG_TROT * (1.25 if meet == "lunge" else 1.0), DOG_ACCEL * 2.0 * delta)
			npc_dog.position = npc_dog.position.move_toward(to, dog_speed_now * delta)
		elif meet == "warn":
			dog_speed_now = 0.0
		elif mark_t > 0.0:
			mark_t -= delta
			dog_speed_now = 0.0
			if mark_t <= 0.0:
				main.on_npc_mark(sniff_spot + Vector2(0.0, 8.0), dog_col, dog_name)
				marks_left -= 1
				sniff_spot = Vector2(INF, INF)
		elif sniff_t > 0.0:
			sniff_t -= delta
			dog_speed_now = 0.0
			if sniff_t <= 0.0 and at_spot:
				# a good sniff at a post usually deserves a reply
				if marks_left > 0 and life_rng.randf() < MARK_P:
					mark_t = MARK_T
				else:
					sniff_spot = Vector2(INF, INF)
				at_spot = false
		elif sniff_spot.x < INF:
			# off to the post, nose first
			dog_speed_now = move_toward(dog_speed_now, DOG_SPEED, DOG_ACCEL * delta)
			npc_dog.position = npc_dog.position.move_toward(sniff_spot, dog_speed_now * delta)
			if npc_dog.position.distance_to(sniff_spot) < 16.0:
				at_spot = true
				sniff_t = life_rng.randf_range(SNIFF_MIN, SNIFF_MAX)
		else:
			sniff_gap -= delta
			if sniff_gap <= 0.0 and route_was_clear:
				sniff_gap = life_rng.randf_range(SNIFF_GAP_MIN, SNIFF_GAP_MAX)
				sniff_spot = _pick_spot()
				if sniff_spot.x == INF:
					sniff_t = life_rng.randf_range(SNIFF_MIN, SNIFF_MAX)
			var pace := DOG_TROT if npc_dog.position.distance_to(target) > DOG_TROT_GAP else DOG_SPEED
			dog_speed_now = move_toward(dog_speed_now, pace, DOG_ACCEL * delta)
			npc_dog.position = npc_dog.position.move_toward(target, dog_speed_now * delta)
	_dog_aside()
	# keep the dog within their (short) leash; towed off a post, it gives up
	# on it, mark or no mark, and towed off any sniff it comes along
	if _cap_dog_to_owner() and (sniff_spot.x < INF or (sniff_t > 0.0 and greet_t <= 0.0)):
		sniff_spot = Vector2(INF, INF)
		at_spot = false
		sniff_t = 0.0
		mark_t = 0.0
	_tick_leash(delta)
	_sync_leash_taut()
	_sample_rope()


# a post coming up by the dog's line that no dog has marked yet, or none
func _pick_spot() -> Vector2:
	var fwd := signf(desired_vertical_speed)
	# (a stand-in main, as in the tests, has no posts)
	if fwd == 0.0 or main == null or not ("hydrants" in main):
		return Vector2(INF, INF)
	var spots: Array[Vector2] = []
	for h: Dictionary in main.hydrants:
		spots.append(h["pos"])
	for tr: Vector2 in main.trees:
		spots.append(tr)
	for i in range(mini(int(main.deco_pole_count), main.poles.size())):
		spots.append(main.poles[i])
	var best := Vector2(INF, INF)
	var best_d := INF
	var from: Vector2 = npc_owner.position
	for sp: Vector2 in spots:
		var ahead := (sp.y - from.y) * fwd
		if ahead < 20.0 or ahead > SPOT_AHEAD or absf(sp.x - npc_dog.position.x) > SPOT_REACH:
			continue
		if not main._npc_mark_at(sp + Vector2(0.0, 8.0)).is_empty():
			continue
		var d := npc_dog.position.distance_to(sp)
		if d < best_d:
			best_d = d
			best = sp
	# the dog noses up to the post's foot on its own side, not into it
	if best.x < INF:
		best += Vector2(signf(npc_dog.position.x - best.x) * 14.0, 0.0)
	return best


func _update_pose(owner_was: Vector2, dog_was: Vector2, delta: float) -> void:
	if delta <= 0.0:
		return
	var ov: Vector2 = (npc_owner.position - owner_was) / delta
	var dv: Vector2 = (npc_dog.position - dog_was) / delta
	# a re-leash or a respawn is a jump, not a walk
	if ov.length() > 400.0:
		ov = Vector2.ZERO
	if dv.length() > 600.0:
		dv = Vector2.ZERO
	owner_pose_vel = owner_pose_vel.lerp(ov, POSE_EASE)
	dog_pose_vel = dog_pose_vel.lerp(dv, POSE_EASE)
	owner_stride += owner_pose_vel.length() * delta
	dog_stride += dog_pose_vel.length() * delta
	if owner_pose_vel.length() > 8.0:
		owner_face = owner_face.lerp(owner_pose_vel.normalized(), 0.2).normalized()
	var want := dog_face
	var near := my_dog != null and my_dog.global_position.distance_to(npc_dog.global_position) < CURIOUS_R
	if greet_t > 0.0 and my_dog != null:
		want = (my_dog.global_position - npc_dog.global_position).normalized()
	elif mark_t > 0.0 and sniff_spot.x < INF:
		# side on to the post, leg up
		var to_post := Vector2(signf(sniff_spot.x - npc_dog.position.x - 0.01) * -14.0, 0.0)
		want = to_post.normalized().orthogonal()
	elif sniff_t > 0.0 and sniff_spot.x < INF:
		want = (sniff_spot - npc_dog.position + Vector2(0.0, -1.0)).normalized()
	elif sniff_t > 0.0:
		want = dog_face
	elif near:
		want = (my_dog.global_position - npc_dog.global_position).normalized()
	elif dog_pose_vel.length() > 12.0:
		want = dog_pose_vel.normalized()
	if want.length() > 0.5:
		dog_face = dog_face.lerp(want, 0.18).normalized()


func _tick_arriving(delta: float) -> void:
	var before := npc_owner.position
	npc_owner.position = Solids.step_to(main, npc_owner.position, park_spot, PARK_OWNER_SPEED * delta, OWNER_R)
	vel = (npc_owner.position - before) / delta if delta > 0.0 else Vector2.ZERO
	var target := npc_owner.position + _lead_offset(park_spot - npc_owner.position) * 0.55
	npc_dog.position = npc_dog.position.move_toward(target, DOG_SPEED * delta)
	_cap_dog_to_owner()
	_tick_leash(delta)
	_sync_leash_taut()
	_sample_rope()
	if npc_owner.position.is_equal_approx(park_spot):
		_enter_parked(randf_range(PARK_STAY_MIN, PARK_STAY_MAX))


func _enter_parked(stay_time: float) -> void:
	pair_state = PairState.PARKED
	park_stay_t = maxf(stay_time, 0.0)
	park_dog_vel = Vector2.ZERO
	_suspend_leash()


func _tick_parked(delta: float) -> void:
	npc_owner.position = park_spot
	_cancel_tangle()
	if main.phase == "freedom":
		park_stay_t = maxf(0.0, park_stay_t - delta)
		wander_t -= delta
		if wander_t <= 0.0:
			wander_t = randf_range(0.5, 1.5)
			if randf() < 0.4 and my_dog.global_position.distance_to(npc_dog.global_position) < 300.0:
				park_dog_vel = (my_dog.global_position - npc_dog.global_position).normalized() * 150.0
			else:
				park_dog_vel = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * PARK_DOG_SPEED
		npc_dog.position += park_dog_vel * delta
		park_dog_vel = park_dog_vel.move_toward(Vector2.ZERO, 120.0 * delta)
		npc_dog.position.x = clampf(npc_dog.position.x, park_bounds.position.x, park_bounds.end.x)
		npc_dog.position.y = clampf(npc_dog.position.y, park_bounds.position.y, park_bounds.end.y)
	if park_stay_t <= 0.0 and main.phase == "freedom":
		pair_state = PairState.RECALLING


# called back and no nearer for this long, behind something it cannot find a
# way round, a dog hops straight over it: its owner stood there for good
const RECALL_HOP_S := 0.8
var _recall_best := INF
var _recall_still := 0.0

func _tick_recalling(delta: float) -> void:
	npc_owner.position = park_spot
	_cancel_tangle()
	_suspend_leash()
	park_dog_vel = Vector2.ZERO
	var off := npc_dog.position.distance_to(npc_owner.position)
	if off < _recall_best - 4.0:
		_recall_best = off
		# over it, and only then back to minding what is in the way
		if _recall_still <= RECALL_HOP_S or not Solids.blocked(main, npc_dog.position, DOG_R):
			_recall_still = 0.0
	else:
		_recall_still += delta
	if _recall_still > RECALL_HOP_S:
		npc_dog.position = npc_dog.position.move_toward(npc_owner.position, PARK_RECALL_SPEED * delta)
	else:
		npc_dog.position = Solids.step_to(main, npc_dog.position, npc_owner.position, PARK_RECALL_SPEED * delta, DOG_R)
	if npc_dog.position.distance_to(npc_owner.position) <= RELEASH_DISTANCE:
		leash.detached = false
		_cancel_tangle()
		_place_hand()
		leash.rest_len = _leash_want()
		leash.resnap()
		leash.visible = true
		pair_state = PairState.DEPARTING
		desired_vertical_speed = absf(desired_vertical_speed)
		vel = Vector2(0.0, desired_vertical_speed)
		if route != null:
			route.set("preferred_x", walking_lane_x)


func _suspend_leash() -> void:
	leash.detached = true
	leash.visible = false
	_cancel_tangle()
	sampled.clear()


func _tick_going_in(delta: float) -> void:
	var door: Vector2 = main.street_door()
	var before := npc_owner.position
	if tangled_t <= 0.0:
		npc_owner.position = Solids.step_to(main, before, door, PARK_OWNER_SPEED * delta, OWNER_R)
	vel = (npc_owner.position - before) / delta if delta > 0.0 else Vector2.ZERO
	npc_dog.position = npc_dog.position.move_toward(npc_owner.position + _lead_offset(door - npc_owner.position) * 0.55, DOG_SPEED * delta)
	_cap_dog_to_owner()
	_tick_leash(delta)
	_sync_leash_taut()
	_sample_rope()
	# over the step and in; Tibidabo's funicular they board from as near as they get
	var left := npc_owner.position.distance_to(door)
	_door_still = _door_still + delta if tangled_t <= 0.0 and left > _door_best - 4.0 else 0.0
	_door_best = left if _door_still == 0.0 else _door_best
	if modulate.a < 1.0 or npc_owner.position.distance_to(door) < DOOR_REACH or _door_still > 1.0:
		modulate.a = move_toward(modulate.a, 0.0, delta / DOOR_FADE)
		if modulate.a <= 0.0:
			queue_free()


const EXIT_STILL_S := 0.6
var _exit_best := INF
var _exit_still := 0.0

func _tick_departing(delta: float) -> void:
	var gate_exit := Vector2(walking_lane_x, park_gate_y + 80.0)
	var before := npc_owner.position
	npc_owner.position = Solids.step_to(main, npc_owner.position, gate_exit, PARK_OWNER_SPEED * delta, OWNER_R)
	vel = (npc_owner.position - before) / delta if delta > 0.0 else Vector2.ZERO
	var target := npc_owner.position + _lead_offset(gate_exit - npc_owner.position)
	npc_dog.position = npc_dog.position.move_toward(target, DOG_SPEED * delta)
	_off_feet(delta)
	_cap_dog_to_owner()
	_tick_leash(delta)
	_sync_leash_taut()
	_sample_rope()
	# there, or out of the gate and no nearer: the spot can be inside something
	# (Les Atraccions, El Metro), and they stood before it for good
	var left := npc_owner.position.distance_to(gate_exit)
	if left < _exit_best - 2.0:
		_exit_best = left
		_exit_still = 0.0
	else:
		_exit_still += delta
	if npc_owner.position.is_equal_approx(gate_exit) or (_exit_still > EXIT_STILL_S and npc_owner.position.y > park_gate_y):
		pair_state = PairState.WALKING
		desired_vertical_speed = absf(desired_vertical_speed)
		vel = Vector2(0.0, desired_vertical_speed)
		_release_park_spot()


func _release_park_spot() -> void:
	if park_slot_id < 0:
		return
	park_slot_id = -1
	if is_instance_valid(main) and main.has_method("release_pair_park_spot"):
		main.call("release_pair_park_spot", get_instance_id())


func _sample_rope() -> void:
	sampled.clear()
	for i in range(0, leash.N, 2):
		sampled.append(leash.pts[i])


func _sync_leash_taut() -> void:
	# NPC leashes share the player's taut presentation rule: stretch vs reel.
	leash.taut = leash.used_length() > leash.rest_len


# Holds the dog to the strap: no further than the taut leash from the fist,
# and never past LEASH_CAP from the owner. True when it had to tow.
func _cap_dog_to_owner() -> bool:
	var towed := false
	var hand := _hand_local()
	var reach := LEASH_LEN * LEASH_TAUT
	var from_hand := npc_dog.position - hand
	if from_hand.length() > reach:
		npc_dog.position = hand + from_hand.normalized() * reach
		towed = true
	var span := npc_dog.position - npc_owner.position
	if span.length() > LEASH_CAP:
		npc_dog.position = npc_owner.position + span.normalized() * LEASH_CAP
		towed = true
	towed_now = towed_now or towed
	return towed


# A dog with its nose down slows its owner; they do not stop for it. A dog
# saying hello slows them more; a grumpy one barking at yours stops them.
func _owner_pace() -> float:
	if meet == "warn" or meet == "lunge":
		return 0.0
	if meet == "hello":
		return HELLO_PACE
	if type_t > 0.0:
		return 0.0
	if dropping_back:
		return PASS_BACK
	return SNIFF_PACE if (sniff_t > 0.0 or mark_t > 0.0) and greet_t <= 0.0 else 1.0


static func _roll_habit(r: float) -> String:
	for h: String in HABIT_SHARES:
		r -= float(HABIT_SHARES[h])
		if r < 0.0:
			return h
	return "held"


# The owner as a person: a phone owner stops to type now and then; anyone
# whose eyes are free looks at your dog going by; everyone looks down at
# their own when it stops, says hello or kicks off; someone on a call says a
# line of it as they pass.
func _tick_habit(delta: float) -> void:
	type_t = maxf(0.0, type_t - delta)
	var calm := (meet == "" or meet == "done") and tangled_t <= 0.0
	if habit == "held" and calm:
		# the wait for the next pause starts once this one is over
		if type_t <= 0.0:
			type_gap -= delta
		if type_gap <= 0.0:
			type_t = TYPE_T
			type_gap = _habit_rng.randf_range(TYPE_GAP_MIN, TYPE_GAP_MAX)
	elif not calm:
		type_t = 0.0
	var want := owner_face
	var to_mine: Vector2 = npc_dog.position - npc_owner.position
	var to_yours: Vector2 = (my_dog.global_position - global_position - npc_owner.position) if my_dog != null else Vector2.ZERO
	if meet == "lunge" or meet == "warn":
		want = to_mine
	elif habit != "held" and meet == "hello":
		want = to_yours if int(AnimClock.msec() / 900.0) % 2 == 0 else to_mine
	elif habit != "held" and (sniff_t > 0.0 or mark_t > 0.0):
		want = to_mine
	elif habit != "held" and my_dog != null and to_yours.length() < LOOK_R:
		want = to_yours
	if want.length() > 0.01:
		# turned, not blended: a blend through the middle never turns round
		look_dir = look_dir.rotated(look_dir.angle_to(want) * (1.0 - exp(-LOOK_EASE * delta)))
	if habit == "call" and not _said and my_dog != null and to_yours.length() < CALL_SAY_R:
		_said = true
		if main != null and main.has_method("on_pair_call"):
			main.on_pair_call(self)


# Meeting your dog: starts when she comes within MEET_R of this dog, walking
# and untangled; ends when she is MEET_END away. Once a walk.
func _tick_meet(delta: float) -> void:
	bark_flash = maxf(0.0, bark_flash - delta)
	if my_dog == null or main == null:
		return
	var d: float = my_dog.global_position.distance_to(global_position + npc_dog.position)
	if meet == "":
		if d < MEET_R and tangled_t <= 0.0 and not tangle_active:
			meet = "warn" if grumpy else "hello"
			meet_t = MEET_WARN if grumpy else HELLO_MAX
			sniff_spot = Vector2(INF, INF)
			at_spot = false
			sniff_t = 0.0
			mark_t = 0.0
			if main.has_method("on_pair_meet"):
				main.on_pair_meet(self, meet)
		return
	if meet == "done":
		return
	if d > MEET_END or tangled_t > 0.0:
		meet = "done"
		return
	if meet == "hello":
		meet_t -= delta
		if meet_t <= 0.0 or (_greeted and greet_t <= 0.0):
			meet = "done"
	elif meet == "warn":
		meet_t -= delta
		if meet_t <= 0.0:
			meet = "lunge"
			meet_t = LUNGE_MAX
			bark_t = 0.0
			if main.has_method("on_pair_meet"):
				main.on_pair_meet(self, "lunge")
	elif meet == "lunge":
		meet_t -= delta
		if meet_t <= 0.0:
			# the owner hauls it off and walks on
			meet = "done"
			return
		bark_t -= delta
		if bark_t <= 0.0:
			bark_t = BARK_GAP
			bark_flash = 0.22
			if main.has_method("on_pair_bark"):
				main.on_pair_bark(self)
		if not _scared and d < LUNGE_SCARE_R and main.has_method("on_pair_scare"):
			_scared = true
			main.on_pair_scare(self)


# the dog's place on the walk for a pair heading `way`: DOG_LEAD ahead, on its
# own side of the line
func _lead_offset(way: Vector2) -> Vector2:
	var along := signf(way.y) if absf(way.y) > 0.01 else signf(owner_face.y)
	if along == 0.0:
		along = 1.0
	return Vector2(dog_side * DOG_SIDE, along * DOG_LEAD)


func _hand_local() -> Vector2:
	return npc_owner.position + leash.hand_offset


# the strap's fist is the owner's hand on the side it leaves from, and
# the other end is clipped to the collar, wherever the dog faces
func _place_hand(delta := 0.0) -> void:
	leash.hand_offset = _grip.tick(leash, npc_owner.global_position, owner_face, delta) * HAND_OUT
	leash.dog_offset = dog_face * collar_reach


# the strap the owner lets out for where the dog is now
func _leash_want() -> float:
	var collar: Vector2 = npc_dog.position + leash.dog_offset
	var most := LEASH_LEN * (LUNGE_LEASH if meet == "lunge" else 1.0)
	return clampf(_hand_local().distance_to(collar) * LEASH_SLACK, LEASH_MIN, most)


# The owner takes in or lets out strap toward _leash_want(), then the rope
# solves. A leash caught on anything (a pole, furniture, your leash) is never
# taken in: the wrap or the tangle keeps the rope it is using.
func _tick_leash(delta: float) -> void:
	_place_hand(delta)
	var want := _leash_want()
	if want < leash.rest_len and (
		leash.contacts > 0 or tangle_active or tangled_t > 0.0 or not leash.dynamic_obstacles.is_empty()
	):
		want = leash.rest_len
	leash.rest_len = move_toward(leash.rest_len, want, LEASH_REEL_SPEED * delta)
	leash.tick(delta)


func _cancel_tangle() -> void:
	tangled_t = 0.0
	tangle_active = false
	tangle_clear_t = 0.0
	tangle_touching = false
	tangle_root_acc = 0.0
	tangle_hold_t = 0.0
	mercy_shown = false
	mercy_hold = false
	if leash != null:
		leash.dynamic_obstacles.clear()


func _notification(what: int) -> void:
	if (
		what == NOTIFICATION_UNPARENTED
		or what == NOTIFICATION_EXIT_TREE
		or what == NOTIFICATION_PREDELETE
	):
		_cancel_tangle()
		_release_park_spot()


# one step of the owner on their own through what is ahead, round the bodies
func _thread(from: Vector2, delta: float) -> Vector2:
	var way_y := signf(desired_vertical_speed)
	var aim := from + Vector2(0.0, way_y * THREAD_LOOK)
	# an escalator or a moving walkway is gone beside, never along against it
	var run: Rect2 = main.conveyor_zone
	var beside := run.grow_individual(OWNER_R + 6.0, 0.0, OWNER_R + 6.0, 0.0)
	if run.has_area() and beside.intersects(Rect2(from.x - 1.0, minf(from.y, aim.y), 2.0, THREAD_LOOK)):
		var left := beside.position.x - 4.0
		var right := beside.end.x + 4.0
		# only where there is a side to go down: the Metro's hug the wall
		var room: Vector2 = main.walk_edges(run.get_center().y)
		var left_open := left - OWNER_R >= room.x
		var right_open := right + OWNER_R <= room.y
		var go_left := absf(from.x - left) < absf(right - from.x)
		if left_open != right_open:
			go_left = left_open
		aim.x = left if go_left else right
		if not beside.has_point(from):
			aim.y = from.y
	var way := (aim - from).normalized()
	# headway is measured down the walk; none for a while, they try the other side
	var left_to_go := -from.y * way_y
	if left_to_go < _thread_best - 6.0:
		_thread_best = left_to_go
		_thread_still = 0.0
		_thread_try = THREAD_FLIP
		_thread_round = false
	else:
		_thread_still += delta
		if _thread_still > _thread_try:
			_thread_still = 0.0
			_thread_try *= 2.0
			_thread_x = INF
			thread_side = -thread_side
	var dist := absf(desired_vertical_speed) * THREAD_PACE * delta
	var probe := maxf(dist, 4.0)
	if not _thread_round:
		if not _thread_open(from, from + way * probe):
			var ahead: Rect2 = route.call("body_hit", from, from + way * probe)
			if not ahead.has_area():
				ahead = Solids.hit(main, from + way * probe, OWNER_R * 0.8)
			if not ahead.has_area():
				ahead = Rect2(from + way * probe - Vector2(2.0, 2.0), Vector2(4.0, 4.0))
			_thread_round = true
			_thread_x = _gap_x(from.x, ahead)
			if _thread_x < INF:
				_thread_try = maxf(THREAD_FLIP, absf(_thread_x - from.x) / maxf(absf(desired_vertical_speed) * THREAD_PACE, 1.0) + 1.5)
	if _thread_x < INF:
		var across := _thread_x - from.x
		if absf(across) < 3.0:
			_thread_x = INF
		else:
			# along the front of it to the way through, leaning back off its posts
			way = Vector2(signf(across), 0.0)
			thread_side = -way_y * signf(across)
	for a: float in THREAD_TURNS:
		for s: float in ([1.0] if a == 0.0 else [thread_side, -thread_side]):
			var d := way.rotated(a * s)
			# the step as well as the look: one that grazed a corner was undone
			# by _tick_walking, back and on again at it for good
			if _thread_open(from, from + d * probe) and not Solids.blocked(main, from + d * dist, OWNER_R * 0.8):
				return from + d * dist
	return from


# the nearest x at which a body gets past `ahead` and whatever stands beside it
func _gap_x(from_x: float, ahead: Rect2) -> float:
	var e: Vector2 = main.walk_edges(ahead.get_center().y)
	for k in range(1, int((e.y - e.x) / GAP_STEP)):
		for s: float in [thread_side, -thread_side]:
			var x := from_x + float(k) * GAP_STEP * s
			if x < e.x + OWNER_R * 1.5 or x > e.y - OWNER_R * 1.5:
				continue
			var shut := false
			for y: float in [ahead.position.y, ahead.get_center().y, ahead.end.y]:
				if bool(route.call("in_reach", Vector2(x, y))) or Solids.blocked(main, Vector2(x, y), OWNER_R):
					shut = true
					break
			if not shut:
				return x
	return INF


func _thread_open(from: Vector2, p: Vector2) -> bool:
	var e: Vector2 = main.walk_edges(p.y)
	if (p.x < e.x + OWNER_R and p.x < from.x) or (p.x > e.y - OWNER_R and p.x > from.x):
		return false
	if route != null and bool(route.call("enters_body", from, p)):
		return false
	return not Solids.blocked(main, p, OWNER_R * 0.8)


func _move_dog_lateral_first(from: Vector2, target: Vector2, distance: float) -> Vector2:
	var available := maxf(distance, 0.0)
	var lateral_target := Vector2(target.x, from.y)
	var moved := from.move_toward(lateral_target, available)
	available -= moved.distance_to(from)
	return moved.move_toward(target, available)


func _clear_dog_offset() -> Vector2:
	var offset := _raw_clear_dog_offset()
	if route == null:
		return offset
	var route_preferred_x := float(route.get("preferred_x"))
	offset.x = (
		clampf(
			route_preferred_x + offset.x,
			float(route.get("min_x")),
			float(route.get("max_x"))
		)
		- route_preferred_x
	)
	return offset


func _raw_clear_dog_offset() -> Vector2:
	var to_mine := my_dog.global_position - npc_dog.global_position
	# A tangle is already chaotic; do not also steer the NPC dog into the
	# player while the ropes are snagged.
	var curious := Vector2.ZERO
	if tangled_t <= 0.0 and not tangle_active and not mercy_hold and to_mine.length() < 160.0:
		curious = to_mine.normalized() * 34.0
	var lead := _lead_offset(Vector2(0.0, desired_vertical_speed))
	return lead + Vector2(wander.x * WANDER_ACROSS, signf(lead.y) * wander.y * WANDER_ALONG) + curious


# Her leash usually touches theirs before she is through them, so a tangle
# already on pays when she finishes the weave: once, with the apology.
func claim_weave() -> bool:
	if not tangle_active or tangle_paid or weave_t <= 0.0:
		return false
	tangle_paid = true
	main.float_text(npc_owner.position, I18n.t("w_oh_sorry"), Color(1, 0.9, 0.8), main.POP_SAY)
	return true


# Watches for her crossing this pair's leash line, between owner and dog.
func track_weave(dog_pos: Vector2, delta: float) -> void:
	weave_t = maxf(0.0, weave_t - delta)
	if npc_owner == null or npc_dog == null or leash == null or not leash.visible:
		_weave_side = 0.0
		return
	var a: Vector2 = npc_owner.global_position
	var ab: Vector2 = npc_dog.global_position - a
	var l2 := ab.length_squared()
	if l2 < 1.0:
		return
	var rel := dog_pos - a
	var u := rel.dot(ab) / l2
	var cr := ab.cross(rel)
	if u < -0.1 or u > 1.1 or absf(cr) / sqrt(l2) > WEAVE_REACH:
		_weave_side = 0.0
		return
	var side := signf(cr)
	if side == 0.0:
		return
	if _weave_side != 0.0 and side != _weave_side:
		weave_t = WEAVE_S
	_weave_side = side


func update_tangle_state(crossing: bool, delta: float) -> bool:
	tangle_touching = crossing
	if mercy_hold:
		if crossing:
			tangled_t = 0.0
			if leash != null:
				leash.dynamic_obstacles.clear()
				leash.free_slip_t = maxf(leash.free_slip_t, 1.0)
			return false
		mercy_hold = false
	if crossing:
		tangle_hold_t += delta
		if tangle_root_acc < TANGLE_PAUSE_MAX_S:
			tangled_t = TANGLE_ROOT_S
			tangle_root_acc = minf(TANGLE_PAUSE_MAX_S, tangle_root_acc + delta)
		else:
			# Pause budget spent: owner unroots even if geometry still touches.
			tangled_t = 0.0
			tangle_root_acc = TANGLE_PAUSE_MAX_S
		tangle_clear_t = 0.0
		# Visible mercy ramp: free-slip the NPC rope so the snag cannot lock.
		if tangle_hold_t >= TANGLE_MERCY_RAMP_S and leash != null:
			var ramp_t := tangle_hold_t - TANGLE_MERCY_RAMP_S
			leash.free_slip_t = maxf(leash.free_slip_t, 0.35 + ramp_t * 0.4)
			if not mercy_shown and is_instance_valid(main):
				mercy_shown = true
				main.float_text(npc_owner.position, I18n.t("w_excuse_me_go_ahead"), Color(1, 0.92, 0.78), main.POP_SAY)
		if tangle_hold_t >= TANGLE_MERCY_S:
			var need_line := not mercy_shown
			tangled_t = 0.0
			tangle_active = false
			tangle_clear_t = 0.0
			tangle_root_acc = 0.0
			tangle_hold_t = 0.0
			mercy_shown = false
			mercy_hold = true
			if leash != null:
				leash.dynamic_obstacles.clear()
				leash.free_slip_t = maxf(leash.free_slip_t, 1.0)
			if need_line and is_instance_valid(main):
				main.float_text(npc_owner.position, I18n.t("w_excuse_me_go_ahead"), Color(1, 0.92, 0.78), main.POP_SAY)
			return false
		if tangle_active:
			return false
		tangle_active = true
		tangle_paid = weave_t > 0.0
		if tangle_paid:
			main.float_text(npc_owner.position, I18n.t("w_oh_sorry"), Color(1, 0.9, 0.8), main.POP_SAY)
		return true
	tangle_root_acc = maxf(0.0, tangle_root_acc - delta * 2.0)
	tangle_hold_t = maxf(0.0, tangle_hold_t - delta)
	if tangle_active:
		tangle_clear_t += delta
		if tangle_clear_t >= TANGLE_REARM_S:
			tangle_active = false
			tangle_clear_t = 0.0
			tangle_hold_t = 0.0
			mercy_shown = false
	return false


# the stand-in canvas for this node's drawing, made fresh each _draw
var _b: ShapeBatch


func _draw() -> void:
	# every draw call goes through a ShapeBatch standing in for the canvas: runs
	# of shapes become one draw call, same pixels (systems/shape_batch.gd)
	_b = ShapeBatch.new(self)
	_draw_shapes()
	_b.flush()


func _draw_shapes() -> void:
	var t := AnimClock.msec() / 1000.0
	# contact shadows under both ends of the pair, light up-and-left
	for sh in [[npc_owner.position, 15.0], [npc_dog.position, 10.5]]:
		_b.draw_set_transform((sh[0] as Vector2) + Vector2(5.0, 8.0), 0.0, Vector2(1.2, 0.5))
		_b.draw_circle(Vector2.ZERO, sh[1], Color(0.06, 0.05, 0.08, 0.24))
	_b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# drawn from where they actually went, not the lane speed they were given
	var owner_forward := owner_face
	var owner_gait_amount := (
		0.0
		if pair_state == PairState.PARKED or pair_state == PairState.RECALLING
		else clampf(owner_pose_vel.length() / 82.0, 0.0, 1.0)
	)
	var owner_phone_glow := 0.55 + 0.2 * sin(t * 7.3 + seed_o)
	var env: Array = HumanAppearanceScript.env(self)
	HumanAppearanceScript.draw_owner(
		_b,
		owner_appearance_profile,
		npc_owner.position,
		owner_forward,
		owner_stride * OWNER_GAIT + seed_o,
		owner_gait_amount,
		owner_phone_glow,
		"raised" if type_t > 0.0 else habit,
		String(env[0]),
		String(env[1]),
		bool(env[2]),
		int(seed_o * 1000.0),
		look_dir,
		leash.hand_offset
	)
	# NPC dog remains drawn by the pair parent; npc_dog stays the real endpoint.
	var dp: Vector2 = npc_dog.position
	var facing := dog_face
	var dspeed := clampf(dog_pose_vel.length() / 70.0, 0.0, 1.0)
	var bob := sin(dog_stride * DOG_GAIT + seed_o) * 1.5 * dspeed
	# a slow wag while sniffing, an ordinary one walking, a blur when your
	# dog is right there
	var near := my_dog.global_position.distance_to(npc_dog.global_position) < CURIOUS_R
	var wag_rate := 16.0 if near else (4.0 if sniff_t > 0.0 else 8.0)
	# a grumpy dog meeting yours holds its tail still; a friendly one coming
	# over can't keep it still
	if grumpy and (greet_t > 0.0 or meet == "warn" or meet == "lunge"):
		wag_rate = 0.0
	elif meet == "hello":
		wag_rate = 22.0
	var wag := t * wag_rate + seed_o
	DogAppearanceScript.draw_dog(
		_b,
		appearance_profile,
		dp,
		facing,
		bob,
		wag
	)
	# a bark: three short strokes thrown out ahead of its muzzle
	if bark_flash > 0.0:
		var mouth := dp + facing * 15.0
		var side := facing.orthogonal()
		var k := bark_flash / 0.22
		for s: float in [-1.0, 0.0, 1.0]:
			var dir := (facing + side * s * 0.55).normalized()
			_b.draw_line(mouth + dir * (5.0 + 4.0 * (1.0 - k)), mouth + dir * (11.0 + 4.0 * (1.0 - k)), Color(1.0, 0.96, 0.86, 0.9 * k), 2.0)
