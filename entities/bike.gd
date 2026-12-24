extends Node2D

# A rider. Crossing bikes at intersections, bike-lane commuters, rollerbladers,
# skaters and kids on scooters all share this script. Art faces +x and the
# node turns smoothly toward the direction of travel.
#
# `kind` is how a rider behaves and what a hit does: "bike" (a commuter: at
# speed it knocks your human flat), "kid" and "roller" (a bump and a "Sorry!").
# `style` is who it is: a city bike, a Bicing, a road cyclist, a mountain
# biker, a delivery courier with the insulated box on their back, an electric
# scooter; a kid on a kick scooter or a little bike; a rollerblader or a
# skater; a parent pushing a pram. Each walk has its own mix (STYLE_MIX), the
# style is read from the rider's own draws, so a seeded walk replays, and
# Outdoors.rider_out says which styles are out in which sky.
#
# Riders ride like people: they hold their side of a lane, pedal or push in
# time with their speed, lean into a turn, ring or call out when someone is
# in their way, steer round them where the lane leaves room and brake where it
# does not. A rider that has slowed right down only bumps; one that could not
# stop in time still knocks your human over.

const Clay := preload("res://entities/clay.gd")
const RiderArt := preload("res://entities/rider_art.gd")

const BypasserRouteScript := preload("res://systems/bypasser_route.gd")
const RIDER_CLEARANCE := 18.0
const RIDER_MAX_LATERAL_SPEED := 220.0
const RIDER_MINIMUM_LOOKAHEAD := 220.0
const RIDER_LOOKAHEAD_TIME := 1.35

# --- how riders ride (tuning) ---------------------------------------------------
const BRAKE_DECEL := 520.0      # px/s/s: the hardest a rider can stop
const BRAKE_PLAN := 0.75       # stops are planned on this share of it, leaving some in hand
const ACCEL := 240.0            # px/s/s: back up to cruising speed
const REACT_TIME := 0.35        # s: a rider's reaction, on top of their stopping distance
const NOTICE_MIN := 70.0        # px: how far ahead a rider watches at the least
const PATH_HALF := 16.0         # half the width a rider needs clear
const PERSON_R := 15.0          # how wide a person or a dog is, for that
const PASS_ROOM := 44.0         # centre to centre, going round someone (a touch is 38)
const STOP_SHORT := 50.0        # px: a stop leaves this much room (a touch is 38)
const DODGE_SLOW := 0.72        # cruising share while steering round someone
const STEER_SHARE := 0.45       # sideways speed per forward speed: no crabbing sideways at a stop
const STEER_MIN := 30.0
const STEER_HARD := 1.0        # and the most, to clear something close ahead
const HELD_TURN := 1.5         # s held up by something before trying its other side
const NOSE := 8.0              # px a rider stops short of what they cannot pass
const EDGE_ROOM := 22.0        # off the walk's edge, when they use its whole width
const STALL_T := 2.4            # s stopped before a rider looks for a way round off the lane
const STALL_WIDEN := 64.0       # how far off the lane they will go then
const FOLLOW_GAP := 64.0        # px behind the rider ahead in the same line
const ABREAST := 28.0           # and how far to a side is out of that line
const SOFT_SPEED := 140.0       # px/s: slower than this a collision is a bump, never a fall
const DOG_SOFT_SPEED := 90.0    # and slower than this they stop against a dog without knocking her
const TURN_RATE := 7.0          # how fast the heading follows the travel
const LEAN_GAIN := 1.0 / 520.0  # lean per px/s/s of turning
const RING_RESET := 2.5         # s clear before the same rider rings again
const CROSS_DODGE := 26.0       # a crossing rider's room either side of its line

# how fast each style rides against what its lane asked for
const STYLE_PACE := {
	"city": 0.86, "bicing": 0.9, "road": 1.18, "mtb": 1.0, "courier": 1.06, "escooter": 0.92,
	"kick": 1.0, "kidbike": 0.95, "roller": 1.0, "skate": 0.95, "pram": 0.8,
}

# Who rides where. Every walk not listed takes "town". A style list is a
# share each; the rider's own hash picks one (style_for).
const STYLE_MIX := {
	"town": {"bike": [["city", 0.28], ["bicing", 0.22], ["courier", 0.24], ["escooter", 0.16], ["road", 0.10]],
		"kid": [["kick", 0.6], ["kidbike", 0.4]], "roller": [["roller", 0.6], ["skate", 0.4]]},
	"park": {"bike": [["city", 0.36], ["bicing", 0.2], ["road", 0.1], ["courier", 0.14], ["escooter", 0.2]],
		"kid": [["kick", 0.45], ["kidbike", 0.55]], "roller": [["roller", 0.7], ["skate", 0.3]]},
	"seafront": {"bike": [["city", 0.3], ["road", 0.26], ["bicing", 0.16], ["escooter", 0.16], ["courier", 0.12]],
		"kid": [["kick", 0.6], ["kidbike", 0.4]], "roller": [["roller", 0.55], ["skate", 0.45]]},
	"trail": {"bike": [["mtb", 0.8], ["road", 0.2]],
		"kid": [["kidbike", 1.0]], "roller": [["roller", 1.0]]},
	"hall": {"bike": [["courier", 1.0]],
		"kid": [["pram", 1.0]], "roller": [["roller", 1.0]]},
}
const WALK_MIX := {
	"park": "park", "ciutadella": "park", "beach": "seafront", "llevant": "seafront", "forum": "seafront",
	"aigues": "trail", "market": "hall",
}

var vel := Vector2.ZERO
var kind := "bike"  # "bike" | "kid" | "roller"
var style := "city"
var main: Node2D
var dog: Node2D
var human: Node2D
var min_dist := 9999.0
var hit_done := false
var tint := Color(0.4, 0.5, 0.45)
var band_lo := 0.0
var band_hi := 0.0
var base_x := 0.0
var wob_seed := 0.0
var swerve_t := 0.0
var route: RefCounted
var desired_vertical_speed := 0.0
# the riding itself
var look := 0                 # the rider's looks, from their own draw
var cruise := 0.0             # the speed they ride at with the way clear
var speed := 0.0              # the speed they are riding at
var axis := Vector2.RIGHT     # the way along their line
var origin := Vector2.ZERO    # a point on that line (a crossing rider's lane)
var lat := 0.0                # a crossing rider's offset from its line
var heading := 0.0
var lean := 0.0               # -1 leaning left, 1 right, into the turn
var crank := 0.0              # pedal stroke (or stride, or push) phase
var braking := false
var stall_t := 0.0
var rang := false
var clear_t := 0.0
var dodge_x := NAN            # where a lane rider is steering to go round someone
var dodge_lat := NAN          # the same for a crossing rider
var lane_lo := 0.0            # the lane a lane rider was given, and their line in it
var lane_hi := 0.0
var lane_x := 0.0
var held_t := 0.0              # s held up by something solid, not by anyone
var off_lane := false          # using the walk's whole width to get round something


func setup(m: Node2D, d: Node2D, h: Node2D, v: Vector2, k: String) -> void:
	add_to_group("bikes")
	main = m
	dog = d
	human = h
	vel = v
	desired_vertical_speed = v.y
	kind = k
	wob_seed = randf() * 10.0
	look = randi()
	if kind == "kid":
		tint = [Color(0.75, 0.55, 0.3), Color(0.5, 0.62, 0.5), Color(0.65, 0.5, 0.62)][look % 3]
	elif kind == "roller":
		tint = [Color(0.20, 0.64, 0.76), Color(0.90, 0.42, 0.48), Color(0.94, 0.72, 0.24)][look % 3]
	else:
		tint = [Color(0.42, 0.5, 0.46), Color(0.55, 0.42, 0.4), Color(0.42, 0.44, 0.56)][look % 3]
	var lv := String(m.get("lvl")) if m != null and m.get("lvl") != null else ""
	style = style_for(kind, lv, fmod(wob_seed * 7.31, 1.0))
	cruise = v.length() * float(STYLE_PACE.get(style, 1.0))
	speed = cruise
	desired_vertical_speed = signf(v.y) * cruise if absf(v.y) > absf(v.x) else v.y
	axis = v.normalized() if v.length() > 0.01 else Vector2.RIGHT
	origin = position
	heading = axis.angle()
	rotation = heading
	crank = wob_seed


# Which style a rider of this kind is on this walk, from a number in [0, 1)
# the rider drew anyway.
static func style_for(k: String, lv: String, h: float) -> String:
	var mix: Dictionary = STYLE_MIX[String(WALK_MIX.get(lv, "town"))]
	var list: Array = mix.get(k, [])
	if list.is_empty():
		return {"bike": "city", "kid": "kick", "roller": "roller"}.get(k, "city")
	var acc := 0.0
	for e: Array in list:
		acc += float(e[1])
		if h < acc:
			return String(e[0])
	return String(list[list.size() - 1][0])


# Riders keep to their own side of a two-way lane: in Spain, the right. A
# lane `lo`..`hi`, travelling up the screen (`up`), and a number in [0, 1):
# where in their half they ride.
static func keep_right(lo: float, hi: float, up: bool, h: float) -> float:
	var mid := (lo + hi) * 0.5
	var half := (hi - lo) * 0.5
	var inset := minf(8.0, half * 0.3)
	return lerpf(mid + inset * 0.5, hi - inset, h) if up else lerpf(lo + inset, mid - inset * 0.5, h)


# Where the rider was going: along their line at their speed. A save reads
# this, not `vel`: a rider swerving round your human was still coming at
# them, and the swerve is the rider seeing it too (main.stumble_saved_phone).
# One set down without a line (speed 0) has only its velocity.
func lane_vel() -> Vector2:
	if speed > 8.0:
		return axis * speed
	return vel


func lane_keep(lo: float, hi: float) -> void:
	# kids weave inside a band instead of holding a line
	band_lo = lo
	band_hi = hi
	base_x = float(route.get("preferred_x")) if route != null else position.x
	swerve_t = randf_range(1.2, 2.8)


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
		RIDER_CLEARANCE,
		RIDER_MAX_LATERAL_SPEED,
		RIDER_MINIMUM_LOOKAHEAD,
		RIDER_LOOKAHEAD_TIME
	)
	route.call("configure_blockers", blockers)
	var spawn: Dictionary = route.call(
		"find_clear_spawn_x",
		global_position.y,
		desired_vertical_speed
	)
	if not bool(spawn.found):
		route = null
		return false
	global_position.x = float(spawn.x)
	lane_lo = minf(min_x, max_x)
	lane_hi = maxf(min_x, max_x)
	lane_x = float(route.get("preferred_x"))
	axis = Vector2(0.0, signf(desired_vertical_speed)) if desired_vertical_speed != 0.0 else axis
	heading = axis.angle()
	rotation = heading
	return true


# how far past the view a rider still redraws: half a bike, its shadow, and
# a step of its travel and the camera's
const VIEW_MARGIN := 60.0

# A rider along the walk comes and goes at its start line: behind it stand
# houses, a station or a fence, and they rode on over the roofs. They fade
# over this stretch past it, and bump nobody once they are half gone. The
# same short of the gate, whose fence they rode through into the dogs' area.
const LEAVE_FROM := 30.0
const LEAVE_TO := 85.0


# How much of a rider at `y` is still there, 1 to 0.
static func here(y: float, start_y: float, gate_y := -INF) -> float:
	var at_gate := 1.0 if gate_y == -INF else smoothstep(gate_y + LEAVE_FROM, gate_y + LEAVE_TO, y)
	return (1.0 - smoothstep(start_y + LEAVE_FROM, start_y + LEAVE_TO, y)) * at_gate


func _physics_process(delta: float) -> void:
	if main.phase == "freedom":
		queue_free()
		return
	if main.frozen:
		return
	if (kind == "kid" or kind == "roller") and band_hi > band_lo:
		swerve_t -= delta
		if swerve_t <= 0.0:
			swerve_t = randf_range(1.2, 2.8)
			base_x = clampf(base_x + randf_range(-70.0, 70.0), band_lo, band_hi)
		var t: float = main.elapsed
		var target_x := base_x + sin(t * 2.4 + wob_seed) * 24.0
		if route != null:
			var route_min := float(route.get("min_x"))
			var route_max := float(route.get("max_x"))
			route.set(
				"preferred_x",
				clampf(target_x, maxf(band_lo, route_min), minf(band_hi, route_max))
			)
	_ride(delta)
	var there := 1.0
	if axis.y != 0.0:
		there = here(global_position.y, float(main.START_Y), float(main.GATE_Y))
		modulate.a = there
	var hp: Vector2 = human.global_position
	var dh := global_position.distance_to(hp)
	min_dist = minf(min_dist, dh)
	if not hit_done and dh < 38.0 and there > 0.5:
		if kind == "bike" and speed >= SOFT_SPEED:
			if human.fall("rider"):
				hit_done = true
		else:
			hit_done = true
			human.bumped((hp - global_position).normalized())
			main.float_text(global_position, sorry_line(), Color(1, 1, 1, 0.9), main.POP_SAY)
	if there > 0.5 and speed >= DOG_SOFT_SPEED and global_position.distance_to(dog.global_position) < 32.0:
		dog.hit_by_rider(vel.normalized())
	var gone_x := global_position.x < -320.0 or global_position.x > 1600.0
	var gone_y := absf(global_position.y - float(main.cam.position.y)) > 1150.0
	var left := there <= 0.0 and (axis.y > 0.0) == (global_position.y > float(main.GATE_Y) + LEAVE_TO)
	if gone_x or gone_y or left:
		if not hit_done and kind == "bike" and min_dist < 80.0:
			main.close_call(human.global_position)
		queue_free()
	if Clay.in_view(self, main, Rect2(global_position, Vector2.ZERO), VIEW_MARGIN):
		Redraw.later(self)


# What a rider says having bumped into your human.
func sorry_line() -> String:
	match style:
		"roller", "skate": return "Coming through!"
		"courier": return I18n.t("w_sorry_in_a_rush")
		"road": return I18n.t("w_watch_it")
		"pram": return I18n.t("w_oops_sorry")
		"escooter": return I18n.t("w_whoa_sorry")
	return "Sorry!"


# The ride for one step: watch the way ahead, choose a speed and a line,
# move, and turn and lean with it.
func _ride(delta: float) -> void:
	var fwd := axis
	# one on the way out does not stop half gone for somebody ahead
	var want := cruise if modulate.a < 1.0 and fwd.y != 0.0 else minf(cruise, _clear_speed(fwd))
	braking = want < speed - 20.0
	speed = move_toward(speed, want, (BRAKE_DECEL if want < speed else ACCEL) * delta)
	stall_t = stall_t + delta if speed < 8.0 else 0.0
	var before := global_position
	if route != null:
		if not is_nan(dodge_x):
			route.set("preferred_x", dodge_x)
		_steer(before, signf(fwd.y), delta)
	else:
		var side := fwd.orthogonal()
		var to_lat := 0.0 if is_nan(dodge_lat) else dodge_lat
		lat = move_toward(lat, to_lat, clampf(speed * STEER_SHARE, STEER_MIN, 160.0) * delta)
		var along := (before - origin).dot(fwd) + speed * delta
		global_position = origin + fwd * along + side * lat
	vel = (global_position - before) / delta if delta > 0.0 else Vector2.ZERO
	# turn toward the travel, never snap; lean with how hard the turn is
	var prev := heading
	if vel.length() > 6.0:
		heading = lerp_angle(heading, vel.angle(), 1.0 - exp(-TURN_RATE * delta))
	var turn := angle_difference(prev, heading) / delta if delta > 0.0 else 0.0
	var lean_to := clampf(turn * speed * LEAN_GAIN, -1.0, 1.0)
	lean = lerpf(lean, lean_to, 1.0 - exp(-6.0 * delta))
	rotation = heading
	# pedals go round with the road; a rider braking freewheels
	if not braking:
		crank += speed * delta * _cadence()
	clear_t += delta


# One step along the route. The route picks the line round what is ahead; this
# makes sure the rider is on it in time. They took the next step forward
# whatever stood there, so a slow one, who steers slowly, rode straight through
# a living statue; and with no way round they stood still for good, far short
# of whatever it was.
func _steer(from: Vector2, dir: float, delta: float) -> void:
	var lateral := clampf(speed * STEER_SHARE, STEER_MIN, RIDER_MAX_LATERAL_SPEED)
	var go := speed
	var ahead: Dictionary = route.call("dead_ahead", from, int(dir), NOTICE_MIN + speed * RIDER_LOOKAHEAD_TIME)
	var to_x := float(route.get("detour_target_x"))
	var no_way := bool(route.get("blocked"))
	if not ahead.is_empty() and not bool(ahead.inside):
		var room := maxf(float(ahead.room) - NOSE, 0.0)
		# past this one first, on the side they are headed or the nearer one
		var past := float(ahead.right) + 1.0 if to_x > from.x else float(ahead.left) - 1.0
		if no_way or absf(to_x - from.x) < 1.0 or (to_x > from.x) != (to_x >= past):
			past = float(ahead.left) - 1.0 if from.x - float(ahead.left) < float(ahead.right) - from.x else float(ahead.right) + 1.0
		var over := absf(past - from.x)
		lateral = clampf(maxf(lateral, speed * over / maxf(room, 1.0)), STEER_MIN, maxf(speed * STEER_HARD, STEER_MIN))
		go = minf(go, lateral * room / maxf(over, 1.0))
		if no_way:
			go = minf(go, sqrt(2.0 * BRAKE_DECEL * BRAKE_PLAN * room))
	route.set("max_lateral_speed", lateral)
	var result: Dictionary = route.call("step", from, dir * speed, delta)
	var x := float(result.x)
	if bool(result.blocked):
		# no way round inside their lane: the whole width of the walk is there
		var e: Vector2 = main.walk_edges(from.y + dir * NOTICE_MIN)
		route.set("min_x", minf(float(route.get("min_x")), e.x + EDGE_ROOM))
		route.set("max_x", maxf(float(route.get("max_x")), e.y - EDGE_ROOM))
		off_lane = true
	elif off_lane and route.get("active_blocker_id") == null:
		off_lane = false
		if is_nan(dodge_x):
			_restore_lane()
	if off_lane:
		var now: Vector2 = main.walk_edges(from.y)
		x = clampf(x, minf(from.x, now.x + EDGE_ROOM), maxf(from.x, now.y - EDGE_ROOM))
	if x != from.x:
		# a clear line is not left for one with something on it too close to
		# get across in front of: they were pulled back into what they had
		# just cleared
		var there: Dictionary = route.call("dead_ahead", Vector2(x, from.y), int(dir), NOTICE_MIN)
		if not there.is_empty() and (ahead.is_empty() or float(there.room) + 1.0 < float(ahead.room)):
			var across := (float(there.right) - from.x) if x > from.x else (from.x - float(there.left))
			if float(there.room) < across * speed / maxf(lateral, 1.0):
				x = from.x
	elif not ahead.is_empty() and float(ahead.room) <= NOSE and is_equal_approx(x, from.x):
		# up against its shoulder and the route's way is through it: slide off
		# the near side
		var near := float(ahead.left) - 1.0 if from.x - float(ahead.left) < float(ahead.right) - from.x else float(ahead.right) + 1.0
		var slid := move_toward(from.x, near, lateral * delta)
		if not route.call("enters_body", from, Vector2(slid, from.y)):
			x = slid
	global_position = Vector2(x, from.y + dir * go * delta)
	# (alongside something is fine; into it is not)
	if route.call("enters_body", from, global_position):
		global_position = Vector2(x, from.y)
	held_t = held_t + delta if speed > 20.0 and absf(global_position.y - from.y) < speed * delta * 0.1 else 0.0
	if held_t > HELD_TURN:
		held_t = 0.0
		route.set("detour_side", -int(route.get("detour_side")))


# how many radians of pedal stroke (or stride, or push) per px travelled
func _cadence() -> float:
	match style:
		"road": return 0.034
		"mtb": return 0.030
		"kidbike": return 0.052
		"roller": return 0.022
		"kick", "skate": return 0.016
		"pram": return 0.05
		"escooter": return 0.0
	return 0.026


# The fastest this rider can go now and still not run into anyone: your
# human and the dog in their path, the rider ahead in their line, and a walk's
# own stop lines (a walk module's rider_hold). Plans a way round where the
# lane has room for one.
func _clear_speed(fwd: Vector2) -> float:
	var limit := INF
	var side := fwd.orthogonal()
	# far enough ahead to stop for someone standing there, and a moment to react
	var notice := maxf(NOTICE_MIN, speed * speed / (2.0 * BRAKE_DECEL * BRAKE_PLAN) + speed * REACT_TIME + STOP_SHORT)
	var need := PATH_HALF + PERSON_R
	var seen := false
	var nearest := INF
	# everyone ahead or alongside, across the rider's line: x for a lane
	# rider, the offset from its line for a crossing one
	var people: Array[float] = []
	for who: Node2D in [human, dog]:
		if who == null:
			continue
		var rel: Vector2 = who.global_position - global_position
		var ahead := rel.dot(fwd)
		var off := rel.dot(side)
		if ahead < -20.0 or ahead > notice + 60.0:
			continue
		people.append(who.global_position.x if route != null else lat + off)
		if ahead >= 0.0 and ahead <= notice and absf(off) < need:
			seen = true
			nearest = minf(nearest, ahead)
	if seen:
		if _plan_dodge(people):
			limit = minf(limit, cruise * DODGE_SLOW)
		else:
			limit = minf(limit, sqrt(2.0 * BRAKE_DECEL * BRAKE_PLAN * maxf(0.0, nearest - STOP_SHORT)))
	elif people.is_empty() and (not is_nan(dodge_x) or not is_nan(dodge_lat)):
		# past them: back to the lane
		dodge_x = NAN
		dodge_lat = NAN
		_restore_lane()
	if seen:
		_ring()
		clear_t = 0.0
	elif clear_t > RING_RESET and rang:
		rang = false
		remove_meta("rang")
	# the rider ahead in the same line sets the pace
	var riders: Variant = main.get("riders_cache")
	if riders is Array:
		for r: Variant in riders:
			if r == self or not is_instance_valid(r) or not (r is Node2D):
				continue
			var o := r as Node2D
			var rv: Variant = o.get("axis")
			if not (rv is Vector2) or (rv as Vector2).dot(fwd) < 0.5:
				continue
			var rel2 := o.global_position - global_position
			var a2 := rel2.dot(fwd)
			if a2 <= 0.0 or a2 > FOLLOW_GAP + notice or absf(rel2.dot(side)) > ABREAST:
				continue
			# (nearer than the gap they drop back: the market's prams, once
			# together, rolled along inside each other)
			limit = minf(limit, maxf(0.0, float(o.get("speed")) + (a2 - FOLLOW_GAP) * 2.0))
	# a walk's own stop lines: red lights, a crossing to give way at
	var wm: Variant = main.get("walk_mod")
	if wm != null and (wm as Object).has_method("rider_hold"):
		var d := float((wm as Object).call("rider_hold", main, global_position, fwd))
		if d >= 0.0:
			limit = minf(limit, sqrt(2.0 * BRAKE_DECEL * BRAKE_PLAN * maxf(0.0, d)))
	return limit


# A line past everyone ahead (`people`, across the rider's line) with room
# for each, inside the lane, or, stopped long enough, just off it: the
# nearest such line to where the rider is. False if there is none.
func _plan_dodge(people: Array[float]) -> bool:
	var lo := lane_lo if route != null else -CROSS_DODGE
	var hi := lane_hi if route != null else CROSS_DODGE
	var cur := global_position.x if route != null else lat
	if stall_t > STALL_T:
		if route != null:
			# off the lane, but never into the walls of the walk
			var e: Vector2 = main.walk_edges(global_position.y)
			lo = maxf(lo - STALL_WIDEN, minf(lo, e.x + RIDER_CLEARANCE))
			hi = minf(hi + STALL_WIDEN, maxf(hi, e.y - RIDER_CLEARANCE))
		else:
			lo -= STALL_WIDEN
			hi += STALL_WIDEN
	var best := NAN
	for p: float in people:
		for c: float in [p - PASS_ROOM, p + PASS_ROOM]:
			if c < lo or c > hi:
				continue
			var clear := true
			for q: float in people:
				if absf(c - q) < PASS_ROOM - 0.01:
					clear = false
					break
			if clear and (is_nan(best) or absf(c - cur) < absf(best - cur)):
				best = c
	if is_nan(best):
		return false
	if route != null:
		dodge_x = best
		route.set("min_x", lo)
		route.set("max_x", hi)
	else:
		dodge_lat = best
	return true


# back to the lane they were given
func _restore_lane() -> void:
	if route == null:
		return
	route.set("min_x", lane_lo)
	route.set("max_x", lane_hi)
	if band_hi <= band_lo:
		route.set("preferred_x", clampf(lane_x, lane_lo, lane_hi))


# The warning every hazard to your human gets: a bell, or a call.
# A walk may ring for a rider first (La Carretera de les Aigües rings them
# as they come up on your human); the meta is that bell, shared.
func _ring() -> void:
	if rang or has_meta("rang"):
		rang = true
		return
	rang = true
	set_meta("rang", true)
	var at := global_position + Vector2(0.0, -22.0)
	match style:
		"roller", "skate", "road":
			main.float_text(at, I18n.t("w_on_your_left"), Color(1, 1, 1, 0.9), main.POP_SAY)
		"kick", "pram":
			main.float_text(at, I18n.t("w_excuse_me"), Color(1, 1, 1, 0.9), main.POP_SAY)
		_:
			main.float_text(at, I18n.t("w_ring_ring"), Color(0.96, 0.94, 0.80))
			var sfx := get_node_or_null("/root/Sfx") if is_inside_tree() else null
			if sfx != null:
				sfx.play("bell", 1.0 + (float(look % 9) - 4.0) * 0.01, -9.0)


# --- drawing -------------------------------------------------------------------------

# Seen from directly above, by entities/rider_art.gd, all through one
# ShapeBatch: one draw call per rider. The node is turned to the heading and
# the picture is not: it is drawn facing the right way on the screen, so the
# light on it does not swing round with the rider.
func _draw() -> void:
	var b := ShapeBatch.new(self)
	b.lod = true
	b.draw_set_transform(Vector2.ZERO, -rotation)
	RiderArt.draw(b, self, Vector2.from_angle(rotation), Shade.light, Game.lamp_glow())
	b.flush()
