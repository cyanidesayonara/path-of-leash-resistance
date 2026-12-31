extends Node2D

# The devourer for the chase legs (homage to Crash Bandicoot's boulder
# runs and, ultimately, Indiana Jones). A street sweeper careens south
# down the corridor, eating the path behind it. On average it is SLOWER
# than a hustling, pulling dog but FASTER than the owner's phone-zombie
# dawdle - so it never scares the oblivious owner, and it is on YOU to drag
# the dead weight south ahead of the brushes. Stop to sniff around and the
# gap closes. Its leading (south) edge is the kill line.
#
# THE BOULDER. It lurches rather than cruising (SURGE, which averages out
# to the base speed), and once it has dropped far enough back to leave the
# screen it guns it (CATCH_UP) until it looms at the top edge again: the
# threat is something you watch bearing down, not a rumble behind the
# camera. It only ever goes faster than its lurch for being FAR away.
#
# THE RESPITES. Where the level marks one (jams), a broom snags a dumpster
# at the kerb and the machine stalls for JAM_SECS - the breather the Crash
# runs are built around, and the one safe moment to stop for dog business.
#
# DRAWING IT AS A MACHINE. A normal compact road sweeper: the cab at the
# front, the hopper behind, and a gutter broom on a swing arm at each front
# corner. The kill line still spans the whole corridor (otherwise the chase
# is a dodge, not a run), so the brooms out at the kerbs and the spray
# between them are what visibly sweeps it. The body careens about inside
# the street and the arms reach to keep the brooms on the kerbs.
#
# WHAT IS IN ITS WAY (systems/chase_vehicle.gd). A cartoonishly strong
# machine: a parked van, a stall, a fountain in its lane it swerves round,
# hard, if there is room; a post, a hydrant or a bench it bonks straight over,
# juddering, bits flying, a little slower for it. Only the jams stop it.
#
# Everything here obeys the one light (Shade.light), like every other object
# in the game: the machine throws a real shadow south-east, ahead of itself
# and toward the player.
#
# Local space: the kill line is y = 0 and the machine sits at NEGATIVE y
# (north, behind the line). It advances by moving its own origin south.
# The body is drawn in its own frame, centred, with +y its nose, and turned
# by the heading it is swerving at.

const BODY_HALF := 80.0
const CAB_HALF := 72.0
const BODY_HALF_LEN := 128.0
# where the body's centre sits behind the kill line
const BODY_Y := -176.0
const BROOM_R := 34.0
const BROOM_Y := -30.0
# furthest a broom's arm reaches out past the side of the body, and how
# gradually it swings in round something parked at the kerb
const ARM_REACH := 160.0
const BLOCK_EASE := 40.0
# careening: a spring toward a wobbling target that leans at the dog
const SWERVE_K := 6.0
const SWERVE_DAMP := 3.0
const SWERVE_TRACK := 0.5
# the most the body turns off straight while it swerves (radians)
const HEADING_MAX := 0.26
# lurching, either side of the base speed
const SURGE := 0.22
# gunning it once it is this far behind the pair, up to CATCH_UP faster
# over CATCH_UP_RAMP more
const CATCH_UP_GAP := 420.0
const CATCH_UP_RAMP := 300.0
const CATCH_UP := 0.8
# a broom snagging a dumpster
const JAM_SECS := 2.2
# loose junk the brooms reach is flung down the street, this far
const FLING_MIN := 240.0
const FLING_MAX := 420.0

var main: Node2D
var speed := 140.0  # the base speed; cur_speed is this lurching
var cur_speed := 140.0
var front_y := 0.0  # the leading (south) edge in world space - the kill line
var cx := 640.0
var half := 520.0
var rumble := 0.0
var kind := "sweeper"  # "sweeper" (slow), "bolt" (fast), "both" (emergency)
var sway := 0.0  # the body's offset from the centre line
var sway_v := 0.0
var heading := 0.0
# world-space points where a broom snags: x says which kerb, y is where the
# kill line is when it does. Each one fires once.
var jams: Array[Vector2] = []
var jam_t := 0.0
var jam_side := 0.0
# the jam it last snagged on (INF before the first), for home_chase to tell
# a respite from a checkpoint
var jam_at := Vector2(INF, INF)
# world-space rects parked at the kerbs, which the brooms swing in round
# (except a dumpster still waiting to jam one)
var kerb_blocks: Array[Rect2] = []
# set for one tick when a jam starts or ends, for home_chase to announce
var jammed_now := false
var freed_now := false
# the machine's own dice, so flinging junk never moves the walk's seeded
# random sequence
var _rng := RandomNumberGenerator.new()
const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const ChaseVehicleScript := preload("res://systems/chase_vehicle.gd")
var drive = ChaseVehicleScript.new()
const DODGE_K := 2.2              # how much harder it steers to get round something than to wander
# the face's menace ramps from MENACE_NEAR + MENACE_RAMP of runway down to MENACE_NEAR
const MENACE_NEAR := 80.0
const MENACE_RAMP := 420.0
# the headlamps' beams down the road at her, and how far they reach
const BEAM_LEN := 300.0
# the headlamp eyes' size against the lamps they grew from: big enough to read
# as a face from across the street, as the film's one great eye does
const TOOTH := Color(0.98, 0.94, 0.84)
const EYE_SCALE := 1.4
# set at the top of each _draw: where the eyes look (body frame) and how close she is
var _look := Vector2(0.0, 1.0)
var _menace := 0.0


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, sweeper_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = sweeper_speed
	cur_speed = sweeper_speed
	_rng.seed = 0x5EE9


# gap: how far ahead the rearmost of the pair is (negative leaves it at its
# lurch). aim: the dog's offset from the centre line, which it swerves at.
func advance(delta: float, gap := -1.0, aim := 0.0) -> void:
	rumble += delta
	jammed_now = false
	freed_now = false
	if jam_t > 0.0:
		jam_t -= delta
		cur_speed = 0.0
		if jam_t <= 0.0:
			freed_now = true
		# the bits still fly while it is held
		if main != null:
			drive.bonk(main, Rect2(), delta)
		return
	var lurch := sin(rumble * 0.9) * 0.6 + sin(rumble * 2.3 + 1.0) * 0.4
	var mult := 1.0 + SURGE * lurch
	if gap >= 0.0:
		mult += CATCH_UP * clampf((gap - CATCH_UP_GAP) / CATCH_UP_RAMP, 0.0, 1.0)
	cur_speed = speed * mult * drive.pace()
	front_y += cur_speed * delta
	_swerve(delta, aim)
	_run_over(delta)
	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			break


func _swerve(delta: float, aim: float) -> void:
	var room := maxf(half - BODY_HALF - 14.0, 0.0)
	var wobble := sin(rumble * 1.3) * 0.7 + sin(rumble * 0.47 + 2.0) * 0.3
	var want := lerpf(wobble * room, clampf(aim, -room, room), SWERVE_TRACK)
	var k := SWERVE_K
	if main != null:
		# something heavy coming up in its lane: round it, hard
		var dodge := drive.dodge_sway(main, cx, sway, front_y, BODY_HALF, room)
		if not is_nan(dodge):
			want = dodge
			k = SWERVE_K * DODGE_K
	sway_v += ((want - sway) * k - sway_v * SWERVE_DAMP) * delta
	sway = clampf(sway + sway_v * delta, -room, room)
	heading = clampf(atan2(sway_v, maxf(cur_speed, 60.0)), -HEADING_MAX, HEADING_MAX)


# a post, a hydrant, a bench under its body: straight over it, BONK
func body_rect() -> Rect2:
	return Rect2(cx + sway - BODY_HALF, front_y + BODY_Y - BODY_HALF_LEN, BODY_HALF * 2.0, BODY_HALF_LEN * 2.0)


func _run_over(delta: float) -> void:
	if main == null:
		return
	var body := body_rect()
	var side: float = drive.slam(main, body, cx)
	if side != 0.0 and jam_t <= 0.0:
		# nowhere to swerve: it hits it, stalls, and then smashes on through
		jam_t = drive.SLAM_SECS
		jam_side = side
		jam_at = Vector2(INF, INF)
		jammed_now = true
	if drive.bonk(main, body, delta):
		# looked up, not named: the sweeper also runs where there are no autoloads
		var sfx := main.get_node_or_null("/root/Sfx")
		if sfx != null:
			sfx.play("thud", 1.1, -8.0)
		main.shake_t = maxf(float(main.shake_t), 0.3)
		if not bool(main.auto_walk):
			main.float_text(drive.bonk_at + Vector2(0.0, -24.0), I18n.t("w_bonk"), Color(1.0, 0.92, 0.60))


func jammed() -> bool:
	return jam_t > 0.0


func caught(p: Vector2) -> bool:
	# a body is swept once the leading edge has reached it (it is now
	# north of / inside the brushes)
	return p.y <= front_y


func gap_to(p: Vector2) -> float:
	# how much runway is left before this body is caught (negative = gone)
	return p.y - front_y


# The brushes are both the first visible edge and the gameplay line.
func threat_boundary() -> float:
	return front_y


# The brooms reach loose junk on the kill line: the first time, it is flung
# down the street toward the pair; anything that comes back under them is
# sucked into the hopper. Returns how many were flung.
func sweep_junk(junk: Array) -> int:
	var flung := 0
	for c in junk:
		if not is_instance_valid(c):
			continue
		var p: Vector2 = c.global_position
		if p.y > front_y + 6.0 or p.y < front_y - 70.0:
			continue
		if int(c.swept) > 0:
			c.queue_free()
			continue
		var k: Dictionary = c.KINDS[c.kind]
		var reach := _rng.randf_range(FLING_MIN, FLING_MAX)
		# the brooms sweep inward, toward the middle of the machine
		var across := clampf((p.x - (cx + sway)) / maxf(half, 1.0), -1.0, 1.0)
		var dir := Vector2(-across * 0.5 + _rng.randf_range(-0.2, 0.2), 1.0).normalized()
		c.vel = dir * sqrt(2.0 * float(k.slide) * reach)
		c.spin = _rng.randf_range(-12.0, 12.0)
		c.swept = 1
		c.flung_t = 1.4
		flung += 1
	return flung


func _palette() -> Dictionary:
	# municipal orange by default; the fast variant is a red truck and the
	# "both" emergency is a fire engine
	match kind:
		"bolt":
			return {
				"body": Color(0.68, 0.13, 0.11), "lit": Color(0.84, 0.24, 0.18),
				"dark": Color(0.42, 0.07, 0.06), "trim": Color(0.93, 0.90, 0.86),
			}
		"both":
			return {
				"body": Color(0.72, 0.09, 0.07), "lit": Color(0.90, 0.20, 0.14),
				"dark": Color(0.44, 0.05, 0.05), "trim": Color(0.95, 0.93, 0.90),
			}
		_:
			return {
				"body": Color(0.86, 0.47, 0.09), "lit": Color(0.98, 0.63, 0.18),
				"dark": Color(0.52, 0.26, 0.05), "trim": Color(0.95, 0.86, 0.62),
			}


# a rounded rectangle as one polygon, corners in three steps
static func _rr(r: Rect2, rad: float) -> PackedVector2Array:
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	var pts := PackedVector2Array()
	for ci in range(4):
		for s in range(4):
			pts.append(cs[ci] + Vector2.from_angle(-PI * 0.5 + float(ci) * PI * 0.5 + float(s) * PI / 6.0) * rad)
	return pts


func _draw() -> void:
	var b := ShapeBatch.new(self)
	var full := half * 2.0
	var pal := _palette()
	var steel_lit := Color(0.40, 0.41, 0.45)
	var stuck := jam_t > 0.0
	# it shudders against the dumpster while stuck, and idles otherwise
	var jig := Vector2(sin(rumble * 61.0), cos(rumble * 47.0)) * (3.0 if stuck else 0.8)
	var body_at := Vector2(sway, BODY_Y) + jig + drive.jolt()
	var body_xf := Transform2D(-heading, body_at)
	# the face watches her: its eyes follow the dog, and it squints and
	# gnashes harder the closer she is to the brushes
	_look = Vector2(0.0, 1.0)
	_menace = 0.0
	if main != null and main.get("dog") != null:
		var dp: Vector2 = main.dog.global_position
		var to: Vector2 = body_xf.affine_inverse() * (dp - global_position) - Vector2(0.0, BODY_HALF_LEN - 8.0)
		if to.length_squared() > 1.0:
			_look = to.normalized()
		_menace = 1.0 - clampf((gap_to(dp) - MENACE_NEAR) / MENACE_RAMP, 0.0, 1.0)
	if stuck:
		_menace = 1.0

	# --- the road it has already been over --------------------------------
	# ground-up and oil-dark, and deliberately featureless: the eye should
	# read it as "no longer a place you can be", not as more pavement
	b.draw_rect(Rect2(-half, -1600.0, full, 1600.0), Color(0.09, 0.09, 0.11, 0.95))
	# freshly scoured strip right behind the brooms, still wet
	b.draw_rect(Rect2(-half, -74.0, full, 74.0), Color(0.15, 0.16, 0.19, 0.92))
	# paired tyre tracks and watery comb marks make the wake belong to this
	# machine instead of reading as a generic black fail zone.
	for k in range(2):
		var tx := (-1.0 if k == 0 else 1.0) * (BODY_HALF - 8.0) + sway
		b.draw_rect(Rect2(tx - 7.0, -520.0, 14.0, 430.0), Color(0.05, 0.05, 0.06, 0.22))
		for i in range(6):
			var wy := -106.0 - float(i) * 66.0 - fmod(rumble * 18.0, 66.0)
			b.draw_rect(Rect2(tx - 8.0, wy, 16.0, 4.0), Color(0.31, 0.35, 0.38, 0.18))
	# swirl marks drifting back up the wake
	for i in range(16):
		var gx := -half + fmod(float(i) * 137.0 + rumble * 40.0, full)
		var gy := -70.0 - fmod(float(i) * 90.0 + rumble * 30.0, 430.0)
		b.draw_circle(Vector2(gx, gy), 3.0, Color(0.32, 0.30, 0.25, 0.30))

	# --- the shadow -------------------------------------------------------
	# thrown ahead of the machine and toward the player, which is what makes
	# it read as a tall solid object bearing down rather than a flat sprite
	if main != null:
		main.cast_shadow(b, body_at + Vector2(0.0, 70.0), BODY_HALF, 80.0, 0.30)

	# --- the spray: the kill line made visible, kerb to kerb --------------
	# a real sweeper wets the road ahead of its brooms to lay the dust
	b.draw_rect(Rect2(-half, -16.0, full, 16.0), Color(0.72, 0.84, 0.95, 0.18))
	var n_mist := int(full / 16.0)
	for i in range(n_mist):
		var mx := -half + 8.0 + float(i) * 16.0
		var ph := fmod(rumble * 2.6 + float(i) * 0.37, 1.0)
		Look.puff(b, Vector2(mx, -4.0 - ph * 22.0), 5.0 + ph * 9.0, Color(0.93, 0.97, 1.0, 0.60 * (1.0 - ph)))

	# --- the broom arms and brooms, out at the kerbs ----------------------
	for s: float in [-1.0, 1.0]:
		var anchor: Vector2 = body_xf * Vector2(s * (CAB_HALF - 8.0), BODY_HALF_LEN - 22.0)
		# a snagged broom stays out where the dumpster stopped it, dead still
		var snagged := stuck and s == jam_side
		var bx := s * (half - BROOM_R - 4.0) if snagged else _broom_x(s)
		if absf(bx - anchor.x) > ARM_REACH:
			bx = anchor.x + s * ARM_REACH
		var broom := Vector2(bx, BROOM_Y)
		# painted like the machine, or against the dark of the wake it is lost
		var elbow := anchor.lerp(broom, 0.5) + Vector2(0.0, -18.0)
		var arm := Form.smooth([[anchor, 6.4, pal.body, pal.dark], [elbow, 7.0, pal.body, pal.dark], [broom, 5.4, pal.body, pal.dark]], 3)
		Form.outline(b, arm, 2.2)
		Form.tube(b, arm, 0.26, 0.42)
		# the hydraulic ram that swings it
		Things.rod(b, anchor + Vector2(0.0, -24.0), elbow, 5.0, steel_lit, 1.4)
		Things.ball(b, anchor, 7.6, steel_lit, 0.24, 1.8)
		Things.ball(b, elbow, 6.0, steel_lit, 0.24, 1.8)
		# the broom: tufts of bristle round a dished steel plate, spinning inward
		b.glow(broom + Vector2(5.0, 7.0), BROOM_R * 1.45, Color(0.02, 0.02, 0.04, 0.42), 0.6)
		var spin := 0.0 if snagged else -s * rumble * 9.0
		b.rigid(hash("sweeper broom"), broom, Vector2.from_angle(spin), _build_broom)
		if snagged:
			# sparks off the dumpster it is grinding against, spraying back
			# and in off its end
			for i in range(8):
				var ph := fmod(rumble * 5.0 + float(i) * 0.31, 1.0)
				var sp := broom + Vector2(-s * ph * 40.0 + sin(float(i) * 2.1) * 14.0 * ph, BROOM_R - ph * 46.0)
				b.draw_circle(sp, 2.6 * (1.0 - ph), Color(1.0, 0.86, 0.36, 1.0 - ph))
		else:
			# grit thrown inward off the bristles
			for i in range(6):
				var ph := fmod(rumble * 2.2 + float(i) * 0.37 + (0.5 if s > 0.0 else 0.0), 1.0)
				var gp := broom + Vector2(-s * ph * 70.0, -sin(ph * PI) * 26.0)
				b.draw_circle(gp, 2.6 * (1.0 - ph), Color(0.78, 0.72, 0.54, 0.8 * (1.0 - ph)))

	# --- the machine body, in its own swerving frame ----------------------
	b.draw_set_transform(body_at, -heading)
	_draw_body(b, pal, stuck)
	b.draw_set_transform(Vector2.ZERO)

	# A wash of beacon light on the road it is about to take: full corridor
	# width, one gradient feathering out ahead (a trapezoid's straight edges
	# read as wedges lying on the road, and stacked bands as steps).
	var glow: float = 0.055 + 0.025 * sin(rumble * 6.0)
	b.band(PackedVector2Array([Vector2(-half, -6.0), Vector2(half, -6.0), Vector2(-half, 52.0), Vector2(half, 52.0)]),
		2, Color(1.0, 0.80, 0.30, glow), PackedFloat32Array([1.0, 0.0]))
	# the headlamps' beams down the road at her, soft-sided, brighter after
	# dark and as it closes in
	var lamp_k := 0.5
	var _gm2: Node = get_node_or_null("/root/Game")
	if _gm2 != null and _gm2.has_method("lamp_glow"):
		lamp_k = float(_gm2.lamp_glow())
	var beam_a := (0.10 + 0.24 * lamp_k) * (0.8 + 0.4 * _menace)
	var fwd: Vector2 = body_xf.basis_xform(Vector2(0.0, 1.0))
	var side: Vector2 = body_xf.basis_xform(Vector2(1.0, 0.0))
	for s: float in [-1.0, 1.0]:
		var lp: Vector2 = body_xf * Vector2(s * (CAB_HALF - 18.0), BODY_HALF_LEN - 4.0)
		var pts := PackedVector2Array()
		for row: Vector2 in [Vector2(0.0, 8.0), Vector2(BEAM_LEN * 0.4, 44.0), Vector2(BEAM_LEN, 96.0)]:
			for k in range(3):
				pts.append(lp + fwd * row.x + side * (row.y * float(k - 1)))
		b.band(pts, 3, Color(1.0, 0.94, 0.70, beam_a), PackedFloat32Array([1.0, 0.55, 0.0]),
			PackedFloat32Array([0.0, 1.0, 0.0]))
	drive.draw_debris(b, global_position)
	b.flush()


# Where the broom on side s (-1 west, 1 east) sits across the street, in
# local x: out at the kerb, swung in round anything parked there. The swing
# ramps over BLOCK_EASE either side of the thing, so it reads as the arm
# pulling in as the machine comes up on it rather than a jump.
func _broom_x(s: float) -> float:
	var bx := s * (half - BROOM_R - 4.0)
	var off := Vector2(cx, front_y)
	for r: Rect2 in kerb_blocks:
		var lr := Rect2(r.position - off, r.size)
		if signf(lr.get_center().x) != s:
			continue
		if _waits_to_jam(r):
			continue
		var dy := maxf(maxf(lr.position.y - BROOM_Y, BROOM_Y - lr.end.y), 0.0)
		var f := 1.0 - clampf((dy - BROOM_R) / BLOCK_EASE, 0.0, 1.0)
		if f <= 0.0:
			continue
		var inner := (lr.position.x - BROOM_R - 4.0) if s > 0.0 else (lr.end.x + BROOM_R + 4.0)
		if (inner - bx) * s < 0.0:
			bx = lerpf(bx, inner, f)
	return bx


func _waits_to_jam(r: Rect2) -> bool:
	for j: Vector2 in jams:
		if j.x > r.position.x and j.x < r.end.x and absf(j.y - r.position.y) < 10.0:
			return true
	return false


# The body in its own frame: centred, nose (+y) south.
func _draw_body(b: ShapeBatch, pal: Dictionary, stuck: bool) -> void:
	var L := BODY_HALF_LEN
	var steer := clampf(-heading * 1.8, -0.5, 0.5)

	# --- wheels, peeking out under the sides ------------------------------
	for w: Array in [[L - 58.0, steer], [-L + 42.0, 0.0]]:
		for s: float in [-1.0, 1.0]:
			var wc := Vector2(s * (BODY_HALF - 2.0), float(w[0]))
			b.rigid(hash("sweeper wheel"), wc, Vector2.DOWN.rotated(float(w[1])), _build_wheel, true)
			# the treads coming round
			var fwd := Vector2.DOWN.rotated(float(w[1]))
			for k in range(3):
				var y := fposmod(rumble * 90.0 + float(k) * 13.3, 40.0) - 20.0
				b.line(wc + fwd * y - fwd.orthogonal() * 9.0, wc + fwd * y + fwd.orthogonal() * 9.0, Color(0.30, 0.30, 0.34), 2.0)

	# the hopper, the cab and all that is bolted to them, kept
	b.rigid(hash(["sweeper hull", kind]), Vector2.ZERO, Vector2.DOWN, _build_hull.bind(pal))
	# the exhaust stack, puffing harder as it guns it
	var ex := Vector2(BODY_HALF - 18.0, L - 118.0)
	var puff := clampf(cur_speed / maxf(speed, 1.0), 0.4, 1.8)
	if stuck:
		puff = 1.8
	for i in range(4):
		var pf := fmod(rumble * (0.8 + 0.6 * puff) + float(i) * 0.25, 1.0)
		Look.puff(b, ex + Vector2(4.0, -pf * 50.0 * puff), 7.0 + pf * 12.0 * puff,
			Color(0.42, 0.42, 0.46, 0.42 * (1.0 - pf)))

	# the driver, in hi-vis, behind the glass: Spain drives on the right, so the
	# seat is on the machine's left, which is east as it comes at you
	b.line(Vector2(-34.0, L - 17.0), Vector2(-34.0, L - 17.0) + Vector2.from_angle(-0.7 - 0.5 * absf(sin(rumble * 2.2))) * 32.0, Form.INK, 2.6)
	# the grille between the lamps, a grimace of steel teeth, as in the film
	# (intro/film_sweeper.gd): to a dog, the machine has a face. The jaw
	# champs as it drives, wider and faster the closer she is
	var jaw := (1.5 + 3.5 * _menace) * (0.5 + 0.5 * sin(rumble * (9.0 + 7.0 * _menace)))
	b.draw_colored_polygon(_rr(Rect2(-35.0, L - 17.0, 70.0, 24.0 + jaw), 7.0), Form.INK)
	b.draw_colored_polygon(_rr(Rect2(-32.0, L - 14.0, 64.0, 18.0 + jaw), 5.0), Color(0.30, 0.05, 0.05))
	for i in range(6):
		var tx := -28.0 + float(i) * 9.6
		Things.card(b, PackedVector2Array([Vector2(tx, L - 14.0), Vector2(tx + 8.4, L - 14.0), Vector2(tx + 4.2, L - 3.0)]), TOOTH, 1.0)
		Things.card(b, PackedVector2Array([Vector2(tx + 8.4, L + 4.0 + jaw), Vector2(tx, L + 4.0 + jaw), Vector2(tx + 4.2, L - 5.0 + jaw)]), TOOTH.darkened(0.08), 1.0)
	for i in range(7):
		b.draw_circle(Vector2(-CAB_HALF + 16.0 + float(i) * (CAB_HALF * 2.0 - 32.0) / 6.0, L + 1.0), 2.4,
			Color(0.70, 0.84, 0.95))
	# the headlamps as glaring eyes that follow her, under brows scowling in
	# toward the grille; the lids drop into a squint as it closes in
	var m := _menace
	var e := EYE_SCALE
	for k in range(2):
		var s := -1.0 if k == 0 else 1.0
		var lamp := Vector2(s * (CAB_HALF - 20.0), L - 10.0)
		b.glow(lamp + Vector2(0.0, 4.0), (30.0 + 10.0 * m) * e, Color(1.0, 0.90, 0.55, 0.35 + 0.25 * m), 0.25)
		b.draw_circle(lamp, 13.0 * e, Form.INK)
		b.draw_circle(lamp, 11.4 * e, Color(0.62, 0.63, 0.68))
		b.draw_circle(lamp, 10.2 * e, Form.INK)
		Form.lump(b, lamp, Vector2(9.4, 9.4) * e, Vector2.DOWN, Color(1.0, 0.98, 0.88), Color(1.0, 0.84, 0.46), 0.1, 0.16)
		var pupil := lamp + _look * 3.8 * e
		b.draw_circle(pupil, lerpf(4.4, 3.0, m) * e, Color(0.08, 0.08, 0.10))
		b.draw_circle(pupil + Vector2(-1.2, -1.2) * e, 1.1 * e, Color(1.0, 1.0, 1.0, 0.9))
		# the lid, body-coloured, cutting the top of the eye on a slant
		b.draw_colored_polygon(PackedVector2Array([lamp + Vector2(s * 12.5, -13.0) * e, lamp + Vector2(-s * 12.5, -13.0) * e,
			lamp + Vector2(-s * 12.5, -3.5 + 4.0 * m) * e, lamp + Vector2(s * 12.5, -8.0 + 2.5 * m) * e]), pal.body)
		b.line(lamp + Vector2(-s * 11.0, -3.5 + 4.0 * m) * e, lamp + Vector2(s * 11.5, -8.0 + 2.5 * m) * e, Form.INK, 2.0)
		var brow := Form.smooth([[lamp + Vector2(s * 17.0, -16.0 + 3.0 * m) * e, 3.0 * e, pal.body, pal.dark], [lamp + Vector2(s * 3.0, -12.5 + 4.0 * m) * e, 5.2 * e, pal.body, pal.dark],
			[lamp + Vector2(-s * 14.0, -6.0 + 4.5 * m) * e, 3.4 * e, pal.body, pal.dark]], 3)
		Form.outline(b, brow, 2.2)
		Form.tube(b, brow, 0.28, 0.46)

	# --- beacons ----------------------------------------------------------
	# a bar across the back of the cab roof: amber strobes for the sweeper,
	# blue-and-red for the emergency variant. They alternate, which reads as
	# urgency at a glance, and go frantic while it is stuck.
	var by := L - 108.0
	Things.rod(b, Vector2(-44.0, by), Vector2(44.0, by), 8.0, Color(0.26, 0.26, 0.30), 2.0)
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	var on := fmod(rumble, 0.2 if stuck else 0.5) < (0.1 if stuck else 0.25)
	if kind == "both":
		var red_on := true if not flashes_on else on
		var blue_on := true if not flashes_on else not on
		if red_on:
			b.glow(Vector2(-32.0, by), 32.0, Color(1.0, 0.24, 0.20, 0.45), 0.2)
		if blue_on:
			b.glow(Vector2(32.0, by), 32.0, Color(0.32, 0.46, 1.0, 0.45), 0.2)
		Things.ball(b, Vector2(-32.0, by), 7.0, Color(1.0, 0.24, 0.20) if red_on else Color(0.34, 0.08, 0.07), 0.4, 1.8)
		Things.ball(b, Vector2(32.0, by), 7.0, Color(0.32, 0.46, 1.0) if blue_on else Color(0.09, 0.13, 0.34), 0.4, 1.8)
	else:
		for bx: float in [-32.0, 32.0]:
			var lit: bool = true if not flashes_on else (on if bx < 0.0 else not on)
			if lit:
				b.glow(Vector2(bx, by), 32.0, Color(1.0, 0.80, 0.25, 0.55), 0.2)
			Things.ball(b, Vector2(bx, by), 7.0, Color(1.0, 0.78, 0.16) if lit else Color(0.48, 0.34, 0.08), 0.4, 1.8)
	if stuck:
		# steam off the hopper while it strains
		for i in range(5):
			var pf := fmod(rumble * 1.4 + float(i) * 0.2, 1.0)
			Look.puff(b, Vector2(-20.0 + float(i) * 10.0, -L + 40.0 - pf * 60.0), 9.0 + pf * 20.0,
				Color(0.92, 0.92, 0.94, 0.45 * (1.0 - pf)))


# a steel box with its corners and edges rounded over, inked: `soft` is how
# wide the turned edge is
static func _hull(b: ShapeBatch, r: Rect2, rad: float, col: Color, soft: float) -> void:
	b.polygon(_rr(r.grow(2.6), rad + 2.6), Form.INK)
	var outer := _rr(r, rad)
	var inner := _rr(r.grow(-soft), maxf(rad - soft * 0.5, 2.0))
	var n := outer.size()
	var edge := PackedColorArray()
	var top := PackedColorArray()
	for i in range(n):
		var lit := (outer[i] - inner[i]).normalized().dot(Form.LIGHT)
		edge.append(col.lightened(0.34 * lit) if lit > 0.0 else col.darkened(-0.55 * lit))
		# the flat of it: palest at the corner toward the light
		var u := (inner[i] - r.get_center()).dot(Form.LIGHT) / (r.size.length() * 0.5)
		top.append(col.lightened(0.16 * u) if u > 0.0 else col.darkened(-0.18 * u))
	for i in range(n):
		var k := (i + 1) % n
		b.shaded(PackedVector2Array([outer[i], outer[k], inner[k], inner[i]]), PackedColorArray([edge[i], edge[k], top[k], top[i]]))
	b.shaded(inner, top)


static func _build_wheel(b: ShapeBatch, fwd: Vector2) -> void:
	Things.turned(b, Vector2.ZERO, fwd, [[-21.0, 9.0], [-15.0, 11.0], [15.0, 11.0], [21.0, 9.0]], Color(0.17, 0.17, 0.20), 0.24, 2.0)


static func _build_broom(b: ShapeBatch, fwd: Vector2) -> void:
	var straw := Color(0.90, 0.74, 0.32)
	var turn := fwd.angle()
	for pass_ in range(2):
		for i in range(18):
			var a := turn + float(i) * TAU / 18.0
			var dir := Vector2.from_angle(a)
			# the tufts trail, each a little fan of bristle
			var tip := Vector2.from_angle(a - 0.16) * (BROOM_R + (1.0 if i % 2 == 0 else -2.0))
			var wide := dir.orthogonal() * 4.6
			if pass_ == 0:
				b.polygon(PackedVector2Array([dir * 12.0 - wide * 0.8, tip - wide * 1.5 + dir, tip + wide * 1.5 + dir, dir * 12.0 + wide * 0.8]), Form.INK)
			else:
				var tone := straw.lightened(0.10) if i % 2 == 0 else straw.darkened(0.14)
				b.shaded(PackedVector2Array([dir * 12.0 - wide * 0.5, tip - wide, tip + wide, dir * 12.0 + wide * 0.5]),
					PackedColorArray([tone.darkened(0.45), tone, tone, tone.darkened(0.45)]))
				b.line(dir * 16.0, tip, tone.darkened(0.30), 1.0)
	b.circle(Vector2.ZERO, 14.2, Form.INK)
	Form.lump(b, Vector2.ZERO, Vector2(12.4, 12.4), Vector2.DOWN, Color(0.56, 0.57, 0.62), Color(0.36, 0.37, 0.42), 0.30, 0.44)
	for i in range(4):
		b.circle(Vector2.from_angle(turn + float(i) * TAU / 4.0) * 8.4, 1.6, Color(0.16, 0.16, 0.19))
	Things.ball(b, Vector2.ZERO, 3.6, Color(0.96, 0.86, 0.62), 0.3, 1.2)


# everything on the machine that keeps still: hopper, tank, livery, cab,
# windscreen with the driver behind it, mirrors and bumper
static func _build_hull(b: ShapeBatch, _fwd: Vector2, pal: Dictionary) -> void:
	var L := BODY_HALF_LEN
	var body: Color = pal.body
	var dark: Color = pal.dark
	var trim: Color = pal.trim
	_hull(b, Rect2(-BODY_HALF, -L, BODY_HALF * 2.0, L * 2.0 - 104.0), 16.0, body, 9.0)
	# the lid, hinged at the back: ribs pressed into it, bolts between
	for sy: float in [-L + 26.0, -L + 70.0, -L + 112.0]:
		b.line(Vector2(-BODY_HALF + 11.0, sy), Vector2(BODY_HALF - 11.0, sy), dark, 3.2)
		b.line(Vector2(-BODY_HALF + 11.0, sy + 2.6), Vector2(BODY_HALF - 11.0, sy + 2.6), body.lightened(0.30), 1.4)
		if sy < -L + 30.0:
			continue
		for rx in range(5):
			Things.ball(b, Vector2(-BODY_HALF + 20.0 + float(rx) * (BODY_HALF * 2.0 - 40.0) / 4.0, sy - 7.0), 2.2, body.lightened(0.10), 0.3, 1.0)
	# the water tank's filler cap, and the hose coiled on the flank
	Things.ball(b, Vector2(-BODY_HALF * 0.45, -L + 90.0), 9.0, Color(0.40, 0.41, 0.46), 0.2, 1.8)
	b.line(Vector2(-BODY_HALF * 0.45 - 6.0, -L + 90.0), Vector2(-BODY_HALF * 0.45 + 6.0, -L + 90.0), Form.INK, 2.4)
	var reel := Vector2(BODY_HALF * 0.42, -L + 132.0)
	var hose := Color(0.20, 0.52, 0.34)
	b.circle(reel, 18.4, Form.INK)
	for k in range(3):
		var rr := 16.4 - float(k) * 3.8
		b.circle(reel, rr, hose.darkened(0.34))
		b.arc(reel, rr - 1.5, 0.0, TAU, 22, hose.lightened(0.10), 1.9)
	b.circle(reel, 5.4, Form.INK)
	Things.ball(b, reel, 3.8, Color(0.62, 0.63, 0.68), 0.24, 0.0)
	# reflective chevrons on the tail, for the traffic behind it
	for i in range(5):
		var x0 := -BODY_HALF + 16.0 + float(i) * (BODY_HALF * 2.0 - 32.0) / 5.0
		Things.card(b, PackedVector2Array([Vector2(x0, -L + 7.0), Vector2(x0 + 13.0, -L + 7.0), Vector2(x0 + 21.0, -L + 18.0), Vector2(x0 + 8.0, -L + 18.0)]),
			Color(0.90, 0.16, 0.12) if i % 2 == 0 else trim, 0.8)
	# the exhaust stack
	Things.ball(b, Vector2(BODY_HALF - 18.0, L - 118.0), 7.4, Color(0.42, 0.42, 0.47), 0.2, 1.8)
	b.circle(Vector2(BODY_HALF - 18.0, L - 118.0), 4.0, Color(0.05, 0.05, 0.07))
	# wing mirrors on their stalks, out where a driver would need them
	for s: float in [-1.0, 1.0]:
		b.line(Vector2(s * (CAB_HALF - 4.0), L - 44.0), Vector2(s * (CAB_HALF + 9.0), L - 40.0), Form.INK, 4.0)
		_hull(b, Rect2(s * (CAB_HALF + 11.0) - 8.0, L - 46.0, 16.0, 11.0), 4.0, Color(0.28, 0.28, 0.32), 2.4)
	_hull(b, Rect2(-CAB_HALF, L - 112.0, CAB_HALF * 2.0, 112.0), 20.0, body, 11.0)
	# the roof, a raised panel with a hatch in it
	var roof := Rect2(-CAB_HALF + 14.0, L - 98.0, CAB_HALF * 2.0 - 28.0, 36.0)
	_hull(b, roof, 10.0, (pal.lit as Color), 5.0)
	b.polygon(_rr(Rect2(-20.0, L - 91.0, 40.0, 22.0), 5.0), dark)
	b.polygon(_rr(Rect2(-18.4, L - 89.4, 36.8, 18.8), 4.0), (pal.lit as Color).darkened(0.06))
	# windscreen at the south end: it drives south, so the glass and the driver
	# behind it face down the road at you
	var glass := Rect2(-CAB_HALF + 9.0, L - 57.0, CAB_HALF * 2.0 - 18.0, 43.0)
	b.polygon(_rr(glass.grow(2.2), 9.0), Form.INK)
	var pane := _rr(glass, 7.0)
	var tone := PackedColorArray()
	for q: Vector2 in pane:
		tone.append(Color(0.34, 0.48, 0.58).lerp(Color(0.10, 0.14, 0.19), clampf((q.y - glass.position.y) / glass.size.y, 0.0, 1.0)))
	b.shaded(pane, tone)
	# hi-vis shoulders, a face and a cap
	var at := Vector2(26.0, L - 33.0)
	Form.lump(b, at + Vector2(0.0, -4.0), Vector2(8.0, 15.0), Vector2.DOWN, Color(0.92, 0.60, 0.14), Color(0.70, 0.40, 0.08), 0.2, 0.4)
	b.circle(at + Vector2(0.0, 1.0), 8.6, Form.INK)
	Form.lump(b, at + Vector2(0.0, 1.0), Vector2(7.2, 7.2), Vector2.DOWN, Color(0.80, 0.60, 0.46), Color(0.62, 0.42, 0.32), 0.2, 0.36)
	b.polygon(Things.oval(at + Vector2(0.0, 2.4), Vector2(3.4, 7.4), Vector2.DOWN), Color(0.12, 0.18, 0.32))
	Form.lump(b, at + Vector2(0.0, -2.0), Vector2(6.8, 7.8), Vector2.DOWN, Color(0.24, 0.36, 0.60), Color(0.14, 0.22, 0.40), 0.24, 0.4)
	for q: Vector2 in [Vector2(-48.0, 11.0), Vector2(-33.0, 4.0)]:
		b.polygon(PackedVector2Array([Vector2(q.x, glass.position.y + 1.0), Vector2(q.x + q.y, glass.position.y + 1.0),
			Vector2(q.x + q.y - 14.0, glass.end.y - 1.0), Vector2(q.x - 14.0, glass.end.y - 1.0)]), Color(0.80, 0.94, 1.0, 0.20))
	b.line(Vector2(0.0, glass.position.y), Vector2(0.0, glass.end.y), Form.INK, 3.4)
	# the spray bar on the front bumper, its nozzles feeding the mist
	_hull(b, Rect2(-CAB_HALF - 6.0, L - 11.0, CAB_HALF * 2.0 + 12.0, 16.0), 6.0, Color(0.36, 0.37, 0.42), 4.0)
	for i in range(7):
		Things.ball(b, Vector2(-CAB_HALF + 4.0 + float(i) * (CAB_HALF * 2.0 - 8.0) / 6.0, L + 2.0), 2.4, Color(0.70, 0.84, 0.95), 0.3, 1.0)
