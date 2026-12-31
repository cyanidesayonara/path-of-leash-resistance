extends Node2D

# The leash IS the verlet rope. The visible rope is also the gameplay
# constraint: it wraps poles by colliding with them, winds up, unwinds,
# and slides off under tension like a real rope. There is no separate
# wrap bookkeeping to fall out of sync with what the player sees.
#
# main.gd sets rest_len (the human's retractable reel), calls tick() once
# per physics frame, then reads used_length() vs rest_len for tension and
# dog_pull_dir()/human_pull_dir() (the rope's end tangents) for force
# directions - which is why a wound-up human gets flung in an arc: the
# pull follows the rope around the pole.

const N := 24
const ITER := 11
const POLE_PAD := 13.0
const FRICTION := 0.5
# Stick-slip tuning. The geometry hard-cap is 1.15x; sustained tension
# against static snags must be able to approach free slip inside that cap,
# while intentional single-pole wraps still grip near rest length.
const STRETCH_CAP := 1.15
const STATIC_SLIP_MIN := 0.15
# a bench, a stall or a table catches the rope but never holds a pair still:
# it slips at a lower tension than a post (0.35 held a wrapped pair for
# seconds on El Barri's benches, 0.55 lets her pull free)
const FURNITURE_SLIP_MIN := 0.55
const DYNAMIC_SLIP_MIN := 0.40
# Tension eases in over the first 5% of stretch instead of switching on at
# rest length; both the tug force and the strap's look read the same amount.
const TAUT_ONSET_END := 1.05
# Interior velocity damping on a rope that touches nothing, scaled by the
# taut amount, so a stretched rope settles instead of swinging on and on.
const TAUT_DAMP := 0.1
# Bending: a real strap resists folding back on itself, so slack lies in loose
# curves on the ground instead of the accordion a chain of free joints makes.
# Two points one apart may come no closer than BEND_MIN segments (a turn of
# at most about 2 acos(BEND_MIN / 2) per joint), corrected at BEND_K. A coil
# round a pole is a tight bend by design, and the wrap, the whirl's winding
# measures and its unwinding all read the shape a rope takes as it comes round
# a pole, so while the rope is on a real pole, or an end stands within
# BEND_NEAR of one, no joint within BEND_NEAR of it is bent: there the solver is
# exactly what it was without bending. Nothing winds round a pole the rope only
# lies near, round furniture or round another leash, so by those only the joints
# lying against them (BEND_TOUCH past their radius) are left alone: at BEND_NEAR
# a busy street had no room left for a round loop, and slack stood in sharp
# corners a quarter of the time. A rope with nothing within BEND_BERTH of its
# box bends everywhere without checking.
# 1.9 (about 36 degrees a joint): at 1.55 slack she doubled back over
# crumpled into square kinks; at 1.9 it lies in round loops.
const BEND_MIN := 1.9
# Centreline clearance past a solid rect. The strap is about 4px wide, so this
# keeps it on the outside of a stall, a van or a bench instead of across it.
const RECT_CLEAR := 3.0
const BEND_K := 0.6
const BEND_BERTH := 120.0
const BEND_NEAR := 70.0
const BEND_TOUCH := 8.0
# Run out of slack at speed, the strap is plucked: it rings across itself for a
# moment (drawing alone) and main plays the creak. SLACK_S of slack first, so a
# leash held tight, or worked back and forth at the edge of it, does not buzz.
const PLUCK_SLACK_S := 0.35
const PLUCK_FROM := 60.0       # px a second the ends are parting at, or nothing
const PLUCK_PX := 0.022        # px of swing for each of those
const PLUCK_MAX := 6.0
const PLUCK_HZ := 9.0
const PLUCK_FADE := 6.5
const SNAG_WARM := 0.7          # and how much of its own colour that takes
const SNAG_EASE := 7.0         # how fast the strap warms on another leash, a second
# The pull tangent is the chord over this many segments, so one displaced
# point next to the end cannot steer it; a contact within them falls back to
# the first segment alone.
const TANGENT_RUN := 3
# The human end's own geometry: the last WHIRL_TAIL points, which is exactly
# the window human_end_winding() measures. The whirl's direction is decided by
# stepping the hand WHIRL_PROBE_STEP radians each way round the pole and
# keeping the step that leaves her end less wound (main.gd/_apply_leash).
# Only corners beside the pole count as its coil - WHIRL_COIL_REACH at the
# least, and as far out as her hand when the rope has it further (see
# coil_reach_for()). Rope points held against a pole sit POLE_PAD out from it.
const WHIRL_TAIL := 9
const WHIRL_PROBE_STEP := 0.08
const WHIRL_COIL_REACH := 2.0 * POLE_PAD
# turning below this is no turning at all, so a tie is a tie every time
const WIND_EPS := 1.0e-6
# how close a point has to be to a listed pole to BE that pole (px squared)
const POLE_MATCH_SQ := 1.0
# Public kind names: contact_kind and slip_for() are read by main.gd and
# pinned by tests, so they stay Strings.
const KIND_POLE := "pole"
const KIND_FURNITURE := "furniture"
const KIND_DYNAMIC := "dynamic"
# Internal codes. The solver runs ITER * (N-1) * near-obstacle times per rope
# per frame, and it must not touch a String or a Dictionary in there.
const K_POLE := 0
const K_FURNITURE := 1
const K_DYNAMIC := 2

var pts: Array[Vector2] = []
var prev: Array[Vector2] = []
var dog: Node2D
var human: Node2D
var poles: Array[Vector2] = []
var rest_len := 260.0
var taut := false
var contacts := 0
var static_contacts := 0
var dynamic_contacts := 0
# static contacts that are poles (the rest are furniture): a snag on furniture
# alone is what may be lifted clear (systems/leash_caught.gd)
var pole_contacts := 0
# the pole the rope is caught on nearest the DOG end, which is the one she
# can vault around (see main.gd/_tick_vault). INF when the rope is running
# free. Only STATIC contacts populate this - dynamic leash points must not
# share pole-only vault/shield semantics.
var contact_pole := Vector2(INF, INF)
var contact_kind := ""
var contact_static := false
# the static contact nearest the HUMAN end, and what it is: the thing the
# owner is actually wound on, which is what a whirl orbits
var human_contact_pole := Vector2(INF, INF)
var human_contact_is_pole := false
# nearest dynamic snag (another leash) for tangle presentation. INF when free.
var contact_dynamic := Vector2(INF, INF)
var detached := false
# ... and this is held up over everything, posts too: your human walking round
# what the leash went through (LeashCaught.threaded)
var over_head := false
var near_poles: Array[Vector2] = []
# Effective collision radius for each static entry in `poles`: the object's
# waist-high section plus half the strap. An empty/misaligned array keeps the
# old POLE_PAD for fixtures and old callers.
var pole_radii := PackedFloat32Array()
# authored furniture wrap centres (tables/chairs/parasols/bins). Same
# collision as poles, but typed so slip and contact metadata can differ.
var furniture_poles: Array[Vector2] = []
# A run of `poles` the rope passes over for now, [from, to): a lake's shore
# holds a rope that goes round it, not one that lies across the water.
var let_go := Vector2i.ZERO
# Solid rects the strap must not cross (stalls, vans, benches, the train).
# The circle samples still provide the grip; these stop the strap resting in
# the hollow those circles leave inside the body.
var rope_rects: Array[Rect2] = []
# the walk's side walls (LevelBuild.rope_walls): how far west and east the rope
# may lie at each WALL_STEP down from wall_top. A slack leash lay out over the
# roofs wherever a street bent. Empty: no walls.
const WALL_STEP := 16.0
const WALL_PAIR_OUT := 40.0
const WALL_GIVE := 7.0          # the most one pass moves a point back
var wall_lo := PackedFloat32Array()
var wall_hi := PackedFloat32Array()
var wall_top := 0.0
var walls_off := false          # inside a detour's room
# how far down the walk it may lie: the front of the way home, which a slack
# leash was laid over at every start. INF: no limit
var wall_floor := INF
var _by_floor := false
# those within RECT_NEAR of the rope, gathered as it ticks
var _near_rects: Array[Rect2] = []
const RECT_NEAR := 140.0
# poles typed once and cached, parallel to `poles`. Recovering a pole's kind by
# scanning furniture_poles with a distance match EVERY frame cost more than the
# collision it fed, and matching identity by proximity was fragile besides.
var pole_kinds := PackedInt32Array()
var _kinds_stamp := -1
# scratch reused every tick, so a frame allocates nothing
var _obs_pos := PackedVector2Array()
var _obs_kind := PackedInt32Array()
var _obs_rad := PackedFloat32Array()
var _obs_reach := PackedFloat32Array()    # its radius and a pixel, for the quick test
var _obs_x0 := PackedFloat32Array()
var _obs_x1 := PackedFloat32Array()
var _obs_y0 := PackedFloat32Array()
var _obs_y1 := PackedFloat32Array()
const _CHUNK_SZ := 6
const _CHUNK_N := 4              # ceil((N - 1) / _CHUNK_SZ) = ceil(23 / 6) = 4
const _CHUNK_MARGIN := 24.0
var _c_obs: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
var _c_cnt := PackedInt32Array([0, 0, 0, 0])
var _c_valid := PackedInt32Array([0, 0, 0, 0])
var _c_mx0 := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _c_mx1 := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _c_my0 := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _c_my1 := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _band_out := PackedInt32Array()
var _rect_x0 := PackedFloat32Array()
var _rect_x1 := PackedFloat32Array()
var _rect_y0 := PackedFloat32Array()
var _rect_y1 := PackedFloat32Array()
var _hit_rects := PackedInt32Array()
var _obs_custom_radius := false
var _max_pole_rad := POLE_PAD
var _max_rad_n := -1
# obstacles within BEND_BERTH of the rope's box, and how near each a joint may
# be and still be bent (squared); built lazily on the first bent joint of a tick
var _bend_obs := PackedVector2Array()
var _bend_near := PackedFloat32Array()
var _bend_ready := false
var _bend_rl := 0.0
var _bend_rr := 0.0
var _bend_rt := 0.0
var _bend_rb := 0.0
var _bend_lifted := false
var _bend_on_pole := false
var _bend_p0 := Vector2.ZERO
var _bend_pn := Vector2.ZERO
var _touch := PackedInt32Array()
var _start: Array[Vector2] = []
# points contributed by ANOTHER leash this frame: the rope drapes over
# them, with dynamic slip, without claiming contact_pole
var dynamic_obstacles: Array[Vector2] = []
# while > 0 the rope slides freely on poles (no stick): set during a whirl
# so the choreographed unwind can never be arrested by rope grip
var free_slip_t := 0.0
# while > 0 the rope is lifted clear of furniture: furniture circles and rope
# rects do not collide, so a snag your human cannot walk out of lets go
# (second grand review, finding 2). Posts stay, unless it is over_head.
var furniture_lift_t := 0.0
# the player's leash draws every frame (hero element); NPC-pair leashes
# only need ~30fps, halving their line-heavy rope draw on the web build
var hero := false
# set by an NPC pair whose walkers and rope are out of view: the rope keeps
# its last picture until they come back (never set on the player's leash)
var out_of_view := false
# where the hand end sits relative to the human, in the human's own frame.
# The player's human keeps the default; an NPC owner moves it to the fist
# that actually holds the strap (entities/otherpair.gd).
var hand_offset := Vector2(9, -16)
# and where the dog end sits relative to the dog: the player's dog keeps her
# center; an NPC dog's leash clips to its collar
var dog_offset := Vector2.ZERO


func slip_for(stretch_ratio: float, kind: String) -> float:
	return _slip_code(stretch_ratio, _code_for(kind))


func _code_for(kind: String) -> int:
	if kind == KIND_FURNITURE:
		return K_FURNITURE
	if kind == KIND_DYNAMIC:
		return K_DYNAMIC
	return K_POLE


func _name_for(code: int) -> String:
	if code == K_FURNITURE:
		return KIND_FURNITURE
	if code == K_DYNAMIC:
		return KIND_DYNAMIC
	return KIND_POLE


func _slip_code(stretch_ratio: float, code: int) -> float:
	# POLES KEEP THE ORIGINAL CURVE, deliberately. The soft-lock this hardening
	# pass fixes was terrace FURNITURE refusing to free under a
	# collision-constrained pull. Pole grip is a different thing: it is what
	# holds a wrap for the vault, what accumulates winding, and what decides
	# whether the fling gets right of way - so putting poles on the steep ramp
	# changed three mechanics to fix a fourth (at 10% stretch a pole went from
	# 0.23 slip to 0.72). Nothing in the suite asked for it: every "approaches
	# free slip at the cap" assertion is about furniture and dynamic contacts.
	if code == K_POLE:
		return clampf(0.15 + (stretch_ratio - 1.0) * 0.8, STATIC_SLIP_MIN, 1.0)
	# Furniture and another walker's rope ramp to free slip by STRETCH_CAP, so
	# a snag can always work itself loose inside the geometry cap.
	var amin := FURNITURE_SLIP_MIN if code == K_FURNITURE else DYNAMIC_SLIP_MIN
	var t := clampf((stretch_ratio - 1.0) / (STRETCH_CAP - 1.0), 0.0, 1.0)
	return lerpf(amin, 1.0, t)


# 0 at rest length, 1 from TAUT_ONSET_END on, smooth in between.
func taut_amount(stretch_ratio: float) -> float:
	return smoothstep(1.0, TAUT_ONSET_END, stretch_ratio)


# The spring force main.gd applies for `excess_px` of stretch past rest_len:
# eased in through the onset band, the full spring_k * excess beyond it.
func tension_force(excess_px: float, spring_k: float) -> float:
	if excess_px <= 0.0:
		return 0.0
	var ratio := (rest_len + excess_px) / maxf(rest_len, 1.0)
	return spring_k * excess_px * taut_amount(ratio)


func _ensure_pole_kinds() -> void:
	# Rebuilt only when the pole list or the furniture list changes size, which
	# is what main.gd does at build time (trees and the FUR-GONETA are appended
	# after setup). Two int compares per tick in the steady state.
	if pole_kinds.size() == poles.size() and _kinds_stamp == furniture_poles.size():
		return
	pole_kinds.resize(poles.size())
	# furniture by the pixel it stands on: every pole against every table was
	# half a million distances for each walker who turned up in El Mercat
	var at := {}
	for f in furniture_poles:
		var c := Vector2i(f.floor())
		if at.has(c):
			at[c].append(f)
		else:
			at[c] = [f]
	for i in range(poles.size()):
		var p: Vector2 = poles[i]
		var code := K_POLE
		var pc := Vector2i(p.floor())
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				for f: Vector2 in at.get(pc + Vector2i(dx, dy), []):
					if f.distance_squared_to(p) < 0.25:
						code = K_FURNITURE
		pole_kinds[i] = code
	_kinds_stamp = furniture_poles.size()


# The poles that may be near a rope between y0 and y1, by index and in order.
# A walk has hundreds and each rope asked about every one, every frame, so
# they are sorted once into bands down the walk, shared by every rope on the
# same list. The poles that move (a boss's legs) are in `roaming` and always
# asked about; one that is taken away is read where it is now.
const POLE_BAND := 160.0
const POLE_BANDS_FROM := 48     # poles, below which asking all of them is quicker
var roaming: Array[int] = []
static var _band_poles: Array[Vector2] = []
static var _band_n := -1
static var _bands := {}


func _poles_between(y0: float, y1: float) -> PackedInt32Array:
	var n := poles.size()
	if n < POLE_BANDS_FROM:
		_band_out.resize(n)
		for i in range(n):
			_band_out[i] = i
		return _band_out
	if _band_n != n or not is_same(_band_poles, poles):
		_band_poles = poles
		_band_n = n
		_bands.clear()
		for i in range(n):
			var k := int(floorf(poles[i].y / POLE_BAND))
			var band: PackedInt32Array = _bands.get(k, PackedInt32Array())
			band.append(i)
			_bands[k] = band
	var k0 := int(floorf(y0 / POLE_BAND))
	var k1 := int(floorf(y1 / POLE_BAND))
	if k0 == k1 and roaming.is_empty():
		return _bands.get(k0, PackedInt32Array())
	_band_out.clear()
	for k in range(k0, k1 + 1):
		if _bands.has(k):
			_band_out.append_array(_bands[k])
	for i in roaming:
		if i < n and not _band_out.has(i):
			_band_out.append(i)
	_band_out.sort()
	return _band_out


func setup(d: Node2D, h: Node2D, pole_list: Array[Vector2], max_len: float, straight := false) -> void:
	dog = d
	human = h
	poles = pole_list
	rest_len = max_len
	pts.resize(N)
	prev.resize(N)
	_lay(d.global_position + dog_offset, _hand_pos(), straight)


func _hand_pos() -> Vector2:
	return human.global_position + hand_offset.rotated(human.rotation)


# lays the rope fresh from dog to hand, so re-clipping the leash after the
# off-leash romp doesn't snap. straight lays the old straight line whatever
# the slack: rope fixtures that wind a pole from a known start use it.
func resnap(straight := false) -> void:
	_lay(dog.global_position + dog_offset, _hand_pos(), straight)


# Lays the rope at rest between a and b with its own length: straight when the
# gap takes all of it, otherwise as one round arc through both ends whose arc
# length is rest_len, so every segment starts at its rest length. A straight
# line squeezed into a short gap held all the slack as compression, which the
# solver let out as a zigzag and a loop at the clip. The arc bows behind the
# pair, or the other way if a pole or furniture is in that one's path; if
# both would cross something it lays straight, as it always used to, so a rope
# is never laid through a post.
func _lay(a: Vector2, b: Vector2, straight := false) -> void:
	var chord := a.distance_to(b)
	if not straight and chord < rest_len * 0.999 and chord > 0.001:
		var n := (b - a).orthogonal() / chord
		if n.y < 0.0:
			n = -n
		# up to a half circle of slack lies as one arc; more than that would
		# close the arc into a ring round the pair, so it trails behind them
		# in a U instead, as a slack leash lies when both walk on
		var bight := rest_len > chord * PI * 0.5
		for side: float in [1.0, -1.0]:
			if bight:
				_lay_bight(a, b, n * side)
			else:
				_lay_arc(a, b, n * side)
			if _laid_clear():
				return
			# with the way home close behind them it trails off to one side of
			# the pair instead of up its front
			if bight and side > 0.0 and _past_floor():
				for lean: float in FLOOR_LEANS:
					_lay_bight(a, b, n.rotated(lean))
					if _laid_clear():
						return
	for i in range(N):
		pts[i] = a.lerp(b, float(i) / (N - 1))
		prev[i] = pts[i]


const FLOOR_LEANS: Array[float] = [0.5, -0.5, 0.8, -0.8, 1.1, -1.1]


# Any of it past the floor, with neither of the pair past it themselves (they
# walk in at the door).
func _past_floor() -> bool:
	if pts[0].y > wall_floor or pts[N - 1].y > wall_floor:
		return false
	for p in pts:
		if p.y > wall_floor:
			return true
	return false


func _lay_arc(a: Vector2, b: Vector2, n: Vector2) -> void:
	var chord := a.distance_to(b)
	# the arc's half-angle x: sin(x) / x = chord / length, x in (0, PI)
	var ratio := chord / rest_len
	var lo := 0.0
	var hi := PI
	for _k in range(40):
		var x := (lo + hi) * 0.5
		if sin(x) / x > ratio:
			lo = x
		else:
			hi = x
	var half := (lo + hi) * 0.5
	var r := rest_len / (2.0 * half)
	# the centre sits on the far side of the chord from the bow, at r cos(half)
	var centre := (a + b) * 0.5 - n * r * cos(half)
	var a0 := (a - centre).angle()
	var apex := centre + n * r
	var turn := 1.0
	if (centre + Vector2.from_angle(a0 + half) * r).distance_squared_to(apex) \
			> (centre + Vector2.from_angle(a0 - half) * r).distance_squared_to(apex):
		turn = -1.0
	for i in range(N):
		pts[i] = centre + Vector2.from_angle(a0 + turn * 2.0 * half * float(i) / (N - 1)) * r
		prev[i] = pts[i]
	pts[0] = a
	pts[N - 1] = b
	prev[0] = a
	prev[N - 1] = b


# The rope's own length as a U off the chord along n: two straight legs
# from the ends, joined by the half circle across the chord. The points are
# equal chords apart (every segment at rest), and the legs are as long as
# makes that chain end on b.
func _lay_bight(a: Vector2, b: Vector2, n: Vector2) -> void:
	var chord := a.distance_to(b)
	var seg := rest_len / (N - 1)
	var u := (a - b) / chord
	var turn := 1.0 if u.rotated(PI * 0.5).dot(n) > 0.0 else -1.0
	var lo := 0.0
	var hi := rest_len * 0.5
	for _k in range(24):
		var leg := (lo + hi) * 0.5
		if _bight_chain(a, b, n, u, turn, leg, seg) > 0.0:
			hi = leg
		else:
			lo = leg
	_bight_chain(a, b, n, u, turn, (lo + hi) * 0.5, seg)
	for i in range(N):
		prev[i] = pts[i]
	pts[0] = a
	pts[N - 1] = b
	prev[0] = a
	prev[N - 1] = b


# Lays N points seg apart along the U with legs of length leg; returns how
# far short of b's end of the curve the last point lands (negative: past it).
func _bight_chain(a: Vector2, b: Vector2, n: Vector2, u: Vector2, turn: float, leg: float,
		seg: float) -> float:
	var r := a.distance_to(b) * 0.5
	var total := leg * 2.0 + PI * r
	var s := 0.0
	pts[0] = a
	for i in range(1, N):
		# the curve is never shorter than its chord: start a seg on and walk
		var t := s + seg
		var step := 1.0
		while t < total + seg and _bight_at(a, b, n, u, turn, leg, r, t).distance_to(pts[i - 1]) < seg:
			t += step
		var t0 := maxf(s, t - step)
		for _k in range(10):
			var mid := (t0 + t) * 0.5
			if _bight_at(a, b, n, u, turn, leg, r, mid).distance_to(pts[i - 1]) < seg:
				t0 = mid
			else:
				t = mid
		s = t
		pts[i] = _bight_at(a, b, n, u, turn, leg, r, s)
	return total - s


func _bight_at(a: Vector2, b: Vector2, n: Vector2, u: Vector2, turn: float, leg: float, r: float,
		s: float) -> Vector2:
	var arc := PI * r
	if s <= leg:
		return a + n * s
	if s <= leg + arc:
		return (a + b) * 0.5 + n * leg + u.rotated(turn * (s - leg) / r) * r
	# past the end it runs on straight through b, so the fit can overshoot
	return b + n * (leg * 2.0 + arc - s)


# true when no laid point lies within reach of a pole or furniture, and the
# loop the arc closes with its chord holds none either: a loop laid round a
# post starts the rope wound on it
func _laid_clear() -> bool:
	if _past_floor():
		return false
	var radii_ok := pole_radii.size() == poles.size()
	var loop := PackedVector2Array(pts)
	# nothing outside the rope's own box, by its widest berth, can touch it or
	# lie in its loop
	var box := Rect2(pts[0], Vector2.ZERO)
	for i in range(1, N):
		box = box.expand(pts[i])
	var widest := POLE_PAD
	if radii_ok:
		for rad in pole_radii:
			widest = maxf(widest, rad)
	box = box.grow(widest + 6.0)
	for k in range(poles.size()):
		var q: Vector2 = poles[k]
		if not box.has_point(q):
			continue
		var rr := (pole_radii[k] if radii_ok else POLE_PAD) + 4.0
		if Geometry2D.is_point_in_polygon(q, loop):
			return false
		for i in range(N):
			if pts[i].distance_squared_to(q) < rr * rr:
				return false
	for q: Vector2 in furniture_poles:
		if not box.has_point(q):
			continue
		var rf := POLE_PAD + 4.0
		if Geometry2D.is_point_in_polygon(q, loop):
			return false
		for i in range(N):
			if pts[i].distance_squared_to(q) < rf * rf:
				return false
	for rc: Rect2 in rope_rects:
		for i in range(N):
			if rc.has_point(pts[i]):
				return false
	return true


func tick(delta: float) -> void:
	var seg := rest_len / (N - 1)
	free_slip_t = maxf(0.0, free_slip_t - delta)
	furniture_lift_t = maxf(0.0, furniture_lift_t - delta)
	var lifted := furniture_lift_t > 0.0
	over_head = over_head and lifted
	# stick-slip: grip at low tension (coils hold, winding accumulates),
	# approach free slip by STRETCH_CAP (rope slides off instead of
	# locking forever against furniture/static snags)
	var stretch_ratio := used_length() / maxf(rest_len, 1.0)
	for i in range(1, N - 1):
		var vel := (pts[i] - prev[i]) * 0.94
		prev[i] = pts[i]
		pts[i] += vel
	# reused rather than duplicated: this runs on every rope, every frame
	if _start.size() != N:
		_start.resize(N)
	for i in range(N):
		_start[i] = pts[i]
	# only obstacles near the rope's bounding box matter this frame; the
	# box MUST cover every rope point, not just the endpoints - a partial
	# wind puts both endpoints on one side of the pole, and an
	# endpoint-only box excluded it (the slipping-off regression).
	var rl := pts[0].x
	var rr := pts[0].x
	var rt := pts[0].y
	var rb := pts[0].y
	for rp in pts:
		rl = minf(rl, rp.x)
		rr = maxf(rr, rp.x)
		rt = minf(rt, rp.y)
		rb = maxf(rb, rp.y)
	# Near obstacles as two packed arrays rather than an array of dictionaries:
	# a dictionary per near obstacle per rope per frame was pure allocation
	# churn, and the solver read its fields from inside the innermost loop.
	near_poles.clear()
	_obs_pos.clear()
	_obs_kind.clear()
	_obs_rad.clear()
	_obs_custom_radius = false
	_ensure_pole_kinds()
	# last step's: the counts are taken again after the solve
	var on_pole := pole_contacts > 0
	var radii_ok := pole_radii.size() == poles.size()
	if radii_ok:
		if _max_rad_n != pole_radii.size():
			var mr := POLE_PAD
			for rv in pole_radii:
				if rv > mr:
					mr = rv
			_max_pole_rad = mr
			_max_rad_n = pole_radii.size()
	else:
		_max_pole_rad = POLE_PAD
		_max_rad_n = -1
	_bend_ready = false
	_bend_rl = rl
	_bend_rr = rr
	_bend_rt = rt
	_bend_rb = rb
	_bend_lifted = lifted
	_bend_on_pole = on_pole
	_bend_p0 = pts[0]
	_bend_pn = pts[N - 1]
	var obs_berth := _max_pole_rad + 27.0
	for pi in _poles_between(rt - obs_berth, rb + obs_berth):
		if lifted and (over_head or pole_kinds[pi] == K_FURNITURE):
			continue
		if pi >= let_go.x and pi < let_go.y:
			continue
		var npl: Vector2 = poles[pi]
		var nrad := pole_radii[pi] if radii_ok else POLE_PAD
		var berth := nrad + 27.0
		if npl.x > rl - berth and npl.x < rr + berth and npl.y > rt - berth and npl.y < rb + berth:
			near_poles.append(npl)
			_obs_pos.append(npl)
			_obs_kind.append(pole_kinds[pi])
			_obs_rad.append(nrad)
			_obs_custom_radius = _obs_custom_radius or not is_equal_approx(nrad, POLE_PAD)
	for dob in dynamic_obstacles:
		if dob.x > rl - 40.0 and dob.x < rr + 40.0 and dob.y > rt - 40.0 and dob.y < rb + 40.0:
			near_poles.append(dob)
			_obs_pos.append(dob)
			_obs_kind.append(K_DYNAMIC)
			_obs_rad.append(POLE_PAD)
	# and the blocks: the solver asks about each of them for every segment,
	# every pass, so only those the rope could reach this frame
	_near_rects.clear()
	var reach_box := Rect2(rl, rt, rr - rl, rb - rt).grow(RECT_NEAR)
	for rc in rope_rects:
		if reach_box.intersects(rc, true):
			_near_rects.append(rc)
	var rect_n := _near_rects.size()
	if rect_n > 0:
		_rect_x0.resize(rect_n)
		_rect_x1.resize(rect_n)
		_rect_y0.resize(rect_n)
		_rect_y1.resize(rect_n)
		for ri in range(rect_n):
			var rc: Rect2 = _near_rects[ri]
			_rect_x0[ri] = rc.position.x
			_rect_x1[ri] = rc.end.x
			_rect_y0[ri] = rc.position.y
			_rect_y1[ri] = rc.end.y
	var obs_n := _obs_pos.size()
	_obs_reach.resize(obs_n)
	if obs_n > 4:
		_obs_x0.resize(obs_n)
		_obs_x1.resize(obs_n)
		_obs_y0.resize(obs_n)
		_obs_y1.resize(obs_n)
		for k in range(obs_n):
			var reach := (_obs_rad[k] if _obs_custom_radius else POLE_PAD) + 1.0
			var pl: Vector2 = _obs_pos[k]
			_obs_reach[k] = reach
			_obs_x0[k] = pl.x - reach
			_obs_x1[k] = pl.x + reach
			_obs_y0[k] = pl.y - reach
			_obs_y1[k] = pl.y + reach
		for c in range(_CHUNK_N):
			_c_valid[c] = 0
	else:
		for k in range(obs_n):
			_obs_reach[k] = (_obs_rad[k] if _obs_custom_radius else POLE_PAD) + 1.0
	# which obstacle each rope point ended up against: -1 for none. An int per
	# point, allocated once, replaces a Dictionary of Dictionaries per frame.
	if _touch.size() != N:
		_touch.resize(N)
	for i in range(N):
		_touch[i] = -1
	# The ends do not move during the solve, so they are read once, not per
	# iteration (both are property reads through the engine).
	var dog_end := dog.global_position + dog_offset
	var hand_end := _hand_pos()
	# Obstacles further than this from a segment's bounding box cannot touch it.
	# The margin is POLE_PAD plus slack, so the reject never skips a contact the
	# exact test below would have found.
	var by_wall := _near_wall()
	for _iter in range(ITER):
		pts[0] = dog_end
		pts[N - 1] = hand_end
		# bending first, so the length passes below take back any stretch it
		# adds: a bend that lengthened the rope would read as tension
		if _iter % 4 == 0:
			_bend(seg)
		# a carries pts[i] from the previous step, so each point is read once
		var a: Vector2 = pts[0]
		for i in range(N - 1):
			var b: Vector2 = pts[i + 1]
			var d := b - a
			var dist := d.length()
			if dist < 0.001:
				a = b
				continue
			# stiff against stretch, loose against compression so slack
			# rope drapes instead of contracting into a straight line
			var k := 0.9 if dist > seg else 0.05
			var corr := d * ((dist - seg) / dist) * 0.5 * k
			if i > 0:
				pts[i] = a + corr
			if i + 1 < N - 1:
				b -= corr
				pts[i + 1] = b
			a = b
		# segment-vs-circle collision: point-only checks tunnel when
		# stretched segments straddle the pole between two points.
		if obs_n > 0:
			_collide_circles(obs_n)
		# The circle outline leaves a hollow. A segment that still meets a
		# solid rect is put just outside it, so the strap cannot rest across
		# a stall and haul a body into the face.
		if not _near_rects.is_empty() and not lifted:
			_expel_rects(false)
		if by_wall:
			_keep_in()
	contacts = 0
	static_contacts = 0
	dynamic_contacts = 0
	pole_contacts = 0
	# static contact closest to the dog end owns contact_pole (vault etc.)
	contact_pole = Vector2(INF, INF)
	contact_kind = ""
	human_contact_pole = Vector2(INF, INF)
	human_contact_is_pole = false
	contact_static = false
	contact_dynamic = Vector2(INF, INF)
	# the slip a contact gets depends only on this tick's stretch and the kind,
	# so it is resolved three times per tick rather than once per contact
	var free := free_slip_t > 0.0
	var slip_pole := 1.0 if free else _slip_code(stretch_ratio, K_POLE)
	var slip_furn := 1.0 if free else _slip_code(stretch_ratio, K_FURNITURE)
	var slip_dyn := 1.0 if free else _slip_code(stretch_ratio, K_DYNAMIC)
	for i in range(N):
		var oi := _touch[i]
		if oi < 0:
			continue
		contacts += 1
		var code := _obs_kind[oi]
		var pl2: Vector2 = _obs_pos[oi]
		if code == K_DYNAMIC:
			dynamic_contacts += 1
			if contact_dynamic.x >= INF:
				contact_dynamic = pl2      # nearest the dog end: i ascends
		else:
			static_contacts += 1
			# i ascends from the dog, so the last one wins: nearest the human
			human_contact_pole = pl2
			human_contact_is_pole = code == K_POLE
			if code == K_POLE:
				pole_contacts += 1
			if not contact_static:
				contact_pole = pl2
				contact_kind = _name_for(code)
				contact_static = true
		var slip := slip_dyn
		if code == K_POLE:
			slip = slip_pole
		elif code == K_FURNITURE:
			slip = slip_furn
		var r0: Vector2 = _start[i] - pl2
		var r1: Vector2 = pts[i] - pl2
		if r0.length_squared() > 0.001 and r1.length_squared() > 0.001:
			var da := wrapf(r1.angle() - r0.angle(), -PI, PI)
			pts[i] = pl2 + Vector2.from_angle(r0.angle() + da * slip) * r1.length()
		prev[i] = prev[i].lerp(pts[i], FRICTION)
	_ring(delta)
	# A taut rope touching nothing settles instead of swinging: its interior
	# momentum is damped. A rope on anything keeps all its momentum, which is
	# what winds a coil and slides it off.
	var damp := TAUT_DAMP * taut_amount(stretch_ratio)
	if damp > 0.0 and contacts == 0:
		for i in range(1, N - 1):
			prev[i] = prev[i].lerp(pts[i], damp)
	# Slip slides a contact toward the straight chord, which is through the
	# body. Put back anything that re-entered, without turning the correction
	# into a fling.
	if not _near_rects.is_empty() and not lifted:
		for _pass in range(6):
			if not _expel_rects(true):
				break
	if hero or (Engine.get_physics_frames() % 2 == 0 and not out_of_view):
		Redraw.later(self)


# Is any of the rope at or past a side wall this frame? Not when one of the
# pair is out past it: there it is not between them and the street.
func _near_wall() -> bool:
	var n := wall_lo.size()
	if n == 0 or walls_off:
		return false
	_by_floor = _past_floor()
	if _by_floor:
		return true
	for p: Vector2 in [pts[0], pts[N - 1]]:
		var k := int((p.y - wall_top) / WALL_STEP)
		if k >= 0 and k < n and (p.x < wall_lo[k] - WALL_PAIR_OUT or p.x > wall_hi[k] + WALL_PAIR_OUT):
			return false
	for p in pts:
		var k := int((p.y - wall_top) / WALL_STEP)
		if k >= 0 and k < n and (p.x < wall_lo[k] + WALL_STEP or p.x > wall_hi[k] - WALL_STEP):
			return true
	return false


# Points past a wall come back to it a little at a time, and lose what carried
# them there. The ends are where the pair is, and a point on a post is the
# post's: only the free rope is kept in.
func _keep_in() -> void:
	var n := wall_lo.size()
	for i in range(1, N - 1):
		if _touch[i] >= 0:
			continue
		var p: Vector2 = pts[i]
		if _by_floor and p.y > wall_floor:
			p.y = maxf(wall_floor, p.y - WALL_GIVE)
			pts[i] = p
			prev[i] = Vector2(prev[i].x, p.y)
		var k := int((p.y - wall_top) / WALL_STEP)
		if k < 0 or k >= n:
			continue
		var x := p.x
		if x < wall_lo[k]:
			x = minf(wall_lo[k], x + WALL_GIVE)
		elif x > wall_hi[k]:
			x = maxf(wall_hi[k], x - WALL_GIVE)
		else:
			continue
		pts[i] = Vector2(x, p.y)
		prev[i] = Vector2(x, prev[i].y)


var plucked := 0.0              # how fast the ends parted as it came tight; main takes it
var _pluck := 0.0               # px the middle swings
var _pluck_t := 0.0
var _slack_t := 0.0
var _gap := 0.0
var _snag := 0.0                # 0 its own colour, 1 warm, on another leash

func _ring(delta: float) -> void:
	_snag = move_toward(_snag, 1.0 if dynamic_contacts > 0 else 0.0, SNAG_EASE * delta)
	var gap := pts[0].distance_to(pts[N - 1])
	var parting := (gap - _gap) / maxf(delta, 0.001)
	_gap = gap
	_pluck_t += delta
	# by the ends, not by its length: slack lies in curves as long as it is
	if gap < rest_len * 0.97:
		_slack_t += delta
	elif gap >= rest_len:
		if _slack_t >= PLUCK_SLACK_S and parting > PLUCK_FROM and contacts == 0:
			plucked = parting
			_pluck = minf(parting * PLUCK_PX, PLUCK_MAX)
			_pluck_t = 0.0
		_slack_t = 0.0


# how far across itself the strap is swung at `u` of the way along
func _ring_at(u: float) -> float:
	return _pluck * exp(-PLUCK_FADE * _pluck_t) * (sin(PI * u) * cos(TAU * PLUCK_HZ * _pluck_t)
		+ 0.35 * sin(TAU * u) * cos(TAU * PLUCK_HZ * 2.0 * _pluck_t))


func _ensure_bend_obs() -> void:
	if _bend_ready:
		return
	_bend_ready = true
	_bend_obs.clear()
	_bend_near.clear()
	var rl_b := _bend_rl - BEND_BERTH
	var rr_b := _bend_rr + BEND_BERTH
	var rt_b := _bend_rt - BEND_BERTH
	var rb_b := _bend_rb + BEND_BERTH
	var radii_ok := pole_radii.size() == poles.size()
	var bend_near_sq := BEND_NEAR * BEND_NEAR
	var n := poles.size()
	if n < POLE_BANDS_FROM:
		for pi in range(n):
			if _bend_lifted and (over_head or pole_kinds[pi] == K_FURNITURE):
				continue
			if pi >= let_go.x and pi < let_go.y:
				continue
			var npl: Vector2 = poles[pi]
			if npl.x > rl_b and npl.x < rr_b and npl.y > rt_b and npl.y < rb_b:
				var nrad := pole_radii[pi] if radii_ok else POLE_PAD
				_bend_obs.append(npl)
				var keep := nrad + BEND_TOUCH
				if pole_kinds[pi] == K_POLE and (_bend_on_pole or minf(npl.distance_squared_to(_bend_p0), npl.distance_squared_to(_bend_pn)) < bend_near_sq):
					keep = BEND_NEAR
				_bend_near.append(keep * keep)
	else:
		# order does not matter for _bend (logical OR), so walk bands directly
		# without copying or sorting
		if _band_n != n or not is_same(_band_poles, poles):
			_band_poles = poles
			_band_n = n
			_bands.clear()
			for i in range(n):
				var bk := int(floorf(poles[i].y / POLE_BAND))
				var band: PackedInt32Array = _bands.get(bk, PackedInt32Array())
				band.append(i)
				_bands[bk] = band
		for bk in range(int(floorf(rt_b / POLE_BAND)), int(floorf(rb_b / POLE_BAND)) + 1):
			if not _bands.has(bk):
				continue
			var band: PackedInt32Array = _bands[bk]
			for pi in band:
				if _bend_lifted and (over_head or pole_kinds[pi] == K_FURNITURE):
					continue
				if pi >= let_go.x and pi < let_go.y:
					continue
				var npl: Vector2 = poles[pi]
				if npl.x > rl_b and npl.x < rr_b and npl.y > rt_b and npl.y < rb_b:
					var nrad := pole_radii[pi] if radii_ok else POLE_PAD
					_bend_obs.append(npl)
					var keep := nrad + BEND_TOUCH
					if pole_kinds[pi] == K_POLE and (_bend_on_pole or minf(npl.distance_squared_to(_bend_p0), npl.distance_squared_to(_bend_pn)) < bend_near_sq):
						keep = BEND_NEAR
					_bend_near.append(keep * keep)
		for pi in roaming:
			if pi >= n:
				continue
			if _bend_lifted and (over_head or pole_kinds[pi] == K_FURNITURE):
				continue
			if pi >= let_go.x and pi < let_go.y:
				continue
			var npl: Vector2 = poles[pi]
			if npl.x > rl_b and npl.x < rr_b and npl.y > rt_b and npl.y < rb_b:
				var nrad := pole_radii[pi] if radii_ok else POLE_PAD
				_bend_obs.append(npl)
				var keep := nrad + BEND_TOUCH
				if pole_kinds[pi] == K_POLE and (_bend_on_pole or minf(npl.distance_squared_to(_bend_p0), npl.distance_squared_to(_bend_pn)) < bend_near_sq):
					keep = BEND_NEAR
				_bend_near.append(keep * keep)
	for dob in dynamic_obstacles:
		if dob.x > rl_b and dob.x < rr_b and dob.y > rt_b and dob.y < rb_b:
			_bend_obs.append(dob)
			_bend_near.append((POLE_PAD + BEND_TOUCH) * (POLE_PAD + BEND_TOUCH))


# One pass of the bending constraint (see BEND_MIN), before the solve: it only
# opens joints folded tighter than BEND_MIN allows, so a taut rope (every
# joint near straight) is untouched.
func _bend(seg: float) -> void:
	var bend_min := seg * BEND_MIN
	var bend_min_sq := bend_min * bend_min
	var nob := _bend_obs.size() if _bend_ready else -1
	for i in range(N - 2):
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[i + 2]
		var d := c - a
		var dist_sq := d.length_squared()
		if dist_sq >= bend_min_sq or dist_sq < 0.000001:
			continue
		if nob < 0:
			_ensure_bend_obs()
			nob = _bend_obs.size()
		# a joint near an obstacle keeps the unbent solver's shape; the two
		# points the correction moves count as well as the joint, or a long
		# segment reaches from a joint out of range into a coil round a pole
		var mid: Vector2 = pts[i + 1]
		var close := false
		for k in range(nob):
			var ob: Vector2 = _bend_obs[k]
			var near_sq := _bend_near[k]
			if mid.distance_squared_to(ob) < near_sq or a.distance_squared_to(ob) < near_sq \
					or c.distance_squared_to(ob) < near_sq:
				close = true
				break
		if close:
			continue
		var dist := sqrt(dist_sq)
		var corr := d * ((dist - bend_min) / dist) * 0.5 * BEND_K
		if i > 0:
			pts[i] = a + corr
		if i + 2 < N - 1:
			pts[i + 2] = c - corr


func _collide_circles(obs_n: int) -> void:
	# This is the solver's innermost loop: where posts stand in rows (the
	# Ronda's rails, Tarragona's balcony, Vic's arcades) forty of them are
	# asked about for every segment, every pass, and nearly all are nowhere
	# near it. With more than a few obstacles, split the rope into 4 chunks of
	# 6 segments and cache each chunk's overlapping obstacles in a margin box
	# across solver iterations; if any point leaves that box, rebuild it, and
	# if a push exits the box mid-chunk, finish the remaining obstacles in
	# exact order so floating-point results stay identical.
	if obs_n <= 4:
		for i in range(N - 1):
			var sa: Vector2 = pts[i]
			var sb: Vector2 = pts[i + 1]
			var lo := sa.min(sb)
			var hi := sa.max(sb)
			for oi in range(obs_n):
				var pl: Vector2 = _obs_pos[oi]
				var reach := _obs_reach[oi]
				if pl.x + reach < lo.x or pl.x - reach > hi.x or pl.y + reach < lo.y or pl.y - reach > hi.y:
					continue
				var radius := _obs_rad[oi] if _obs_custom_radius else POLE_PAD
				var cp := sa
				var ab := sb - sa
				var l2 := ab.length_squared()
				if l2 >= 0.0001:
					cp = sa + ab * clampf((pl - sa).dot(ab) / l2, 0.0, 1.0)
				var dp := cp - pl
				var l := dp.length()
				if l < radius and l > 0.001:
					var push := dp / l * (radius - l)
					if i > 0:
						sa += push
						pts[i] = sa
						_touch[i] = oi
					if i + 1 < N - 1:
						sb += push
						pts[i + 1] = sb
						_touch[i + 1] = oi
					lo = sa.min(sb)
					hi = sa.max(sb)
		return
	for c in range(_CHUNK_N):
		var c0 := c * _CHUNK_SZ
		var c1 := mini(c0 + _CHUNK_SZ, N - 1)
		var mx0 := _c_mx0[c]
		var mx1 := _c_mx1[c]
		var my0 := _c_my0[c]
		var my1 := _c_my1[c]
		var ok := _c_valid[c] == 1
		if ok:
			for j in range(c0, c1 + 1):
				var pj: Vector2 = pts[j]
				if pj.x < mx0 or pj.x > mx1 or pj.y < my0 or pj.y > my1:
					ok = false
					break
		var cobs: PackedInt32Array = _c_obs[c]
		var cn := _c_cnt[c]
		if not ok:
			var clo: Vector2 = pts[c0]
			var chi: Vector2 = clo
			for j in range(c0 + 1, c1 + 1):
				var pj: Vector2 = pts[j]
				clo = clo.min(pj)
				chi = chi.max(pj)
			mx0 = clo.x - _CHUNK_MARGIN
			mx1 = chi.x + _CHUNK_MARGIN
			my0 = clo.y - _CHUNK_MARGIN
			my1 = chi.y + _CHUNK_MARGIN
			_c_mx0[c] = mx0
			_c_mx1[c] = mx1
			_c_my0[c] = my0
			_c_my1[c] = my1
			if cobs.size() < obs_n:
				cobs.resize(obs_n)
				_c_obs[c] = cobs
			cn = 0
			for oi in range(obs_n):
				if _obs_x1[oi] < mx0 or _obs_x0[oi] > mx1 or _obs_y1[oi] < my0 or _obs_y0[oi] > my1:
					continue
				cobs[cn] = oi
				cn += 1
			_c_cnt[c] = cn
			_c_valid[c] = 1
		if cn == 0:
			continue
		var escaped := false
		for i in range(c0, c1):
			var sa: Vector2 = pts[i]
			var sb: Vector2 = pts[i + 1]
			var lo := sa.min(sb)
			var hi := sa.max(sb)
			if escaped:
				for oi in range(obs_n):
					if _obs_x1[oi] < lo.x or _obs_x0[oi] > hi.x or _obs_y1[oi] < lo.y or _obs_y0[oi] > hi.y:
						continue
					var pl: Vector2 = _obs_pos[oi]
					var radius := _obs_rad[oi] if _obs_custom_radius else POLE_PAD
					var cp := sa
					var ab := sb - sa
					var l2 := ab.length_squared()
					if l2 >= 0.0001:
						cp = sa + ab * clampf((pl - sa).dot(ab) / l2, 0.0, 1.0)
					var dp := cp - pl
					var l := dp.length()
					if l < radius and l > 0.001:
						var push := dp / l * (radius - l)
						if i > 0:
							sa += push
							pts[i] = sa
							_touch[i] = oi
						if i + 1 < N - 1:
							sb += push
							pts[i + 1] = sb
							_touch[i + 1] = oi
						lo = sa.min(sb)
						hi = sa.max(sb)
			else:
				for ci in range(cn):
					var oi := cobs[ci]
					if _obs_x1[oi] < lo.x or _obs_x0[oi] > hi.x or _obs_y1[oi] < lo.y or _obs_y0[oi] > hi.y:
						continue
					var pl: Vector2 = _obs_pos[oi]
					var radius := _obs_rad[oi] if _obs_custom_radius else POLE_PAD
					var cp := sa
					var ab := sb - sa
					var l2 := ab.length_squared()
					if l2 >= 0.0001:
						cp = sa + ab * clampf((pl - sa).dot(ab) / l2, 0.0, 1.0)
					var dp := cp - pl
					var l := dp.length()
					if l < radius and l > 0.001:
						var push := dp / l * (radius - l)
						if i > 0:
							sa += push
							pts[i] = sa
							_touch[i] = oi
						if i + 1 < N - 1:
							sb += push
							pts[i + 1] = sb
							_touch[i + 1] = oi
						lo = sa.min(sb)
						hi = sa.max(sb)
						if lo.x < mx0 or hi.x > mx1 or lo.y < my0 or hi.y > my1:
							escaped = true
							_c_valid[c] = 0
							for oi2 in range(oi + 1, obs_n):
								if _obs_x1[oi2] < lo.x or _obs_x0[oi2] > hi.x or _obs_y1[oi2] < lo.y or _obs_y0[oi2] > hi.y:
									continue
								var pl2: Vector2 = _obs_pos[oi2]
								var r2 := _obs_rad[oi2] if _obs_custom_radius else POLE_PAD
								var cp2 := sa
								var ab2 := sb - sa
								var l2b := ab2.length_squared()
								if l2b >= 0.0001:
									cp2 = sa + ab2 * clampf((pl2 - sa).dot(ab2) / l2b, 0.0, 1.0)
								var dp2 := cp2 - pl2
								var lb := dp2.length()
								if lb < r2 and lb > 0.001:
									var push2 := dp2 / lb * (r2 - lb)
									if i > 0:
										sa += push2
										pts[i] = sa
										_touch[i] = oi2
									if i + 1 < N - 1:
										sb += push2
										pts[i + 1] = sb
										_touch[i + 1] = oi2
									lo = sa.min(sb)
									hi = sa.max(sb)
							break


# Move a free rope point onto the exit side of a rect. Endpoints stay pinned.
# A point already outside is left where it is, so a later segment cannot pull
# it back across the body.
func _place_outside(end: int, horizontal: bool, positive: bool, edge: float, grown: Rect2, kill_velocity: bool) -> bool:
	if end <= 0 or end >= N - 1:
		return false
	var p: Vector2 = pts[end]
	if not grown.has_point(p):
		return false
	var v := p.x if horizontal else p.y
	if positive:
		if v >= edge:
			return false
	elif v <= edge:
		return false
	if horizontal:
		p.x = edge
	else:
		p.y = edge
	pts[end] = p
	if kill_velocity:
		prev[end] = p
	return true


func _segment_hits_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var x0 := rect.position.x
	var y0 := rect.position.y
	var x1 := rect.end.x
	var y1 := rect.end.y
	if Geometry2D.segment_intersects_segment(a, b, Vector2(x0, y0), Vector2(x1, y0)) != null:
		return true
	if Geometry2D.segment_intersects_segment(a, b, Vector2(x1, y0), Vector2(x1, y1)) != null:
		return true
	if Geometry2D.segment_intersects_segment(a, b, Vector2(x1, y1), Vector2(x0, y1)) != null:
		return true
	return Geometry2D.segment_intersects_segment(a, b, Vector2(x0, y1), Vector2(x0, y0)) != null


# A corner clip: the axis shove left the segment across the rect, so the free
# end steps out to the nearest corner the segment can reach without re-entering.
func _corner_off(end: int, other: int, rect: Rect2, kill_velocity: bool) -> bool:
	if end <= 0 or end >= N - 1:
		return false
	var grown := rect.grow(RECT_CLEAR)
	var p: Vector2 = pts[end]
	var o: Vector2 = pts[other]
	var best := p
	var best_d := INF
	var x0 := grown.position.x
	var y0 := grown.position.y
	var x1 := grown.end.x
	var y1 := grown.end.y
	for k in range(4):
		var corner := Vector2(x0 if k == 0 or k == 3 else x1, y0 if k < 2 else y1)
		var d := p.distance_squared_to(corner)
		if d < best_d and not _segment_hits_rect(o, corner, rect):
			best_d = d
			best = corner
	if best == p:
		return false
	pts[end] = best
	if kill_velocity:
		prev[end] = best
	return true


# True if a segment was moved. `horizontal` exits left/right; otherwise up/down.
func _expel_rects(kill_velocity: bool) -> bool:
	var n := _near_rects.size()
	if n == 0:
		return false
	# reject rects outside the rope's current AABB once per pass: on walks
	# with cliff walls (Ronda) a dozen near rects sit outside the rope itself
	var rlo: Vector2 = pts[0]
	var rhi: Vector2 = rlo
	for j in range(1, N):
		var pj: Vector2 = pts[j]
		rlo = rlo.min(pj)
		rhi = rhi.max(pj)
	if _hit_rects.size() < n:
		_hit_rects.resize(n)
	var hn := 0
	for ri in range(n):
		if _rect_x0[ri] > rhi.x or _rect_x1[ri] < rlo.x or _rect_y0[ri] > rhi.y or _rect_y1[ri] < rlo.y:
			continue
		_hit_rects[hn] = ri
		hn += 1
	if hn == 0:
		return false
	var moved := false
	for i in range(N - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var lo := a.min(b)
		var hi := a.max(b)
		var use_full := moved
		var k := 0
		var cnt := n if use_full else hn
		while k < cnt:
			var ri := k if use_full else _hit_rects[k]
			k += 1
			# _segment_hits_rect tests the exact rect (not grown by RECT_CLEAR),
			# so segments resting at RECT_CLEAR outside a wall reject immediately
			if _rect_x0[ri] > hi.x or _rect_x1[ri] < lo.x or _rect_y0[ri] > hi.y or _rect_y1[ri] < lo.y:
				continue
			var rect: Rect2 = _near_rects[ri]
			if not _segment_hits_rect(a, b, rect):
				continue
			var ab := b - a
			var c := rect.get_center()
			var grown := rect.grow(RECT_CLEAR)
			var horizontal := absf(ab.y) >= absf(ab.x)
			var positive := true
			var edge := 0.0
			if horizontal:
				positive = a.x + b.x >= c.x * 2.0
				edge = rect.end.x + RECT_CLEAR if positive else rect.position.x - RECT_CLEAR
			else:
				positive = a.y + b.y >= c.y * 2.0
				edge = rect.end.y + RECT_CLEAR if positive else rect.position.y - RECT_CLEAR
			if _place_outside(i, horizontal, positive, edge, grown, kill_velocity):
				moved = true
			if _place_outside(i + 1, horizontal, positive, edge, grown, kill_velocity):
				moved = true
			a = pts[i]
			b = pts[i + 1]
			if _segment_hits_rect(a, b, rect):
				var end := i + 1
				var other := i
				if i > 0 and i + 1 < N - 1 and a.distance_squared_to(c) < b.distance_squared_to(c):
					end = i
					other = i + 1
				elif i + 1 >= N - 1:
					end = i
					other = i + 1
				if _corner_off(end, other, rect, kill_velocity):
					moved = true
				a = pts[i]
				b = pts[i + 1]
			lo = a.min(b)
			hi = a.max(b)
			if moved and not use_full:
				use_full = true
				k = ri + 1
				cnt = n
	return moved


func _closest_on_segment(a: Vector2, b: Vector2, c: Vector2) -> Vector2:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return a
	var t := clampf((c - a).dot(ab) / l2, 0.0, 1.0)
	return a + ab * t


func used_length() -> float:
	# actual polyline length: wrapping a pole consumes rope, so this is
	# the gameplay length (compare against rest_len)
	var total := 0.0
	for i in range(N - 1):
		total += pts[i].distance_to(pts[i + 1])
	return total


func winding() -> float:
	# net signed turning of the rope in full turns: a coil around a pole
	# reads as +/-N turns, while gentle slack curves mostly cancel out
	var total := 0.0
	for i in range(1, N - 1):
		var a := pts[i] - pts[i - 1]
		var b := pts[i + 1] - pts[i]
		if a.length_squared() > 0.01 and b.length_squared() > 0.01:
			total += a.angle_to(b)
	return total / TAU


# winding() counted only where the rope touches something static: turning
# round another walker's rope is a tangle, not a pole, and must not borrow
# the pole's pulley
func static_winding() -> float:
	var total := 0.0
	if _touch.size() < N:
		return 0.0
	for i in range(1, N - 1):
		var oi := _touch[i]
		if oi < 0 or _obs_kind[oi] == K_DYNAMIC:
			continue
		var a := pts[i] - pts[i - 1]
		var b := pts[i + 1] - pts[i]
		if a.length_squared() > 0.01 and b.length_squared() > 0.01:
			total += a.angle_to(b)
	return total / TAU


func human_end_winding() -> float:
	# signed turning (radians) of the last few segments at the human end:
	# tells whether the HUMAN is the wound-up one, and which way unwinds
	var total := 0.0
	for i in range(maxi(1, N - 8), N - 1):
		var a := pts[i] - pts[i - 1]
		var b := pts[i + 1] - pts[i]
		if a.length_squared() > 0.01 and b.length_squared() > 0.01:
			total += a.angle_to(b)
	return total


# The human end's last WHIRL_TAIL points, oldest first: the only geometry the
# whirl's direction choice is allowed to look at. Same window
# human_end_winding() measures.
func human_tail() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(maxi(0, N - WHIRL_TAIL), N):
		out.append(pts[i])
	return out


# How far out from a pole the coil an orbit round it could take off reaches:
# that coil lies between the pole and her hand, so the gap out to her hand is
# the measure, plus the pad rope points are held off the pole at. A taut rope's
# corners sit most of that way out, which is why this is not a fixed small
# radius; what it must still exclude is whatever the rope is wound round
# somewhere else, and that is poles away, not hand-lengths. Reads its argument
# only, so the boundary can be pinned without a rope.
func coil_reach_for(hand_gap: float) -> float:
	return maxf(WHIRL_COIL_REACH, hand_gap + POLE_PAD)


# The coil at `pole` her end is standing in, in radians, signed. ONE measure, and
# main adds up this one over the arming window: the whirl's direction and its turn
# budget both come off that single signed average, so an orbit cannot be sent one
# way and sized by something wound the other, and a coil that keeps changing its
# mind nets out to the nothing it is worth.
func coil_winding(pole: Vector2) -> float:
	var tail := human_tail()
	if tail.size() == 0:
		return 0.0
	return pole_winding(tail, pole, coil_reach_for(tail[tail.size() - 1].distance_to(pole)))


# How far round `pole` the rope goes from her hand toward the dog, in
# radians, signed: the angle the rope sweeps about the pole's centre over the
# stretch of it near the pole. Its sign is the way her hand must go round to
# take the coil off (following the rope round eats it), and its size how much
# coil there is. This, not the turning of the polyline (coil_winding), is what
# a whirl is sent and sized by: the turning reads the kinks beside the hand
# and picked the winding-UP way about half the time (2026-12-12, 40 wound
# ropes: the sweep was right in all 40, the turning in 23).
func pole_sweep(pole: Vector2) -> float:
	var reach := coil_reach_for(pts[N - 1].distance_to(pole)) + POLE_PAD
	return sweep_about(PackedVector2Array(pts), pole, reach)


# Reads its arguments only, so a rope can be posed for it
# (tests/test_whirl_guided.gd). `p` runs dog to hand, as the rope does.
func sweep_about(p: PackedVector2Array, pole: Vector2, reach: float) -> float:
	var total := 0.0
	var r2 := reach * reach
	for k in range(p.size() - 1, 0, -1):
		if p[k].distance_squared_to(pole) >= r2 or p[k - 1].distance_squared_to(pole) >= r2:
			continue
		total += wrapf((p[k - 1] - pole).angle() - (p[k] - pole).angle(), -PI, PI)
	return 0.0 if absf(total) < WIND_EPS else total


# The two below read their arguments and nothing else, so the whirl's
# direction choice can be pinned without a rope (tests/test_whirl_guided.gd).

# The tail's signed turning about `pole`, in radians: the corners of the coil
# it is wound in, which is the only part of her end an orbit round THIS pole
# can take off. A long straight run out to the hand therefore cannot outvote
# the coil, and neither can a coil wound round something else further along.
# Nothing beside the pole, or corners beside it that cancel, is no coil here
# and reads as exactly 0.0 - never the whole tail's turning, which is the
# measure this function exists to avoid. Its callers settle their own ties.
func pole_winding(p: PackedVector2Array, pole: Vector2, reach := WHIRL_COIL_REACH) -> float:
	var near := 0.0
	for i in range(1, p.size() - 1):
		if p[i].distance_squared_to(pole) >= reach * reach:
			continue
		var a := p[i] - p[i - 1]
		var b := p[i + 1] - p[i]
		if a.length_squared() <= 0.01 or b.length_squared() <= 0.01:
			continue
		near += a.angle_to(b)
	return 0.0 if absf(near) < WIND_EPS else near


# How much less wound the owner's end would be after a tiny negative-angle
# step round the pole rather than a positive-angle step. An orbit step of
# `step` radians adds exactly that much turning to the rope where it is wound,
# so the two candidates leave the local winding at w + step and w - step, and
# the one with less of it is the way that unwinds. Positive bias commits the
# positive-angle step; a tail wound neither way reads exactly zero, so the tie
# always goes the same way.
#
# Probing by displacing the hand POINT and re-measuring does not work: that
# reads the kink beside the hand, whose sign has nothing to do with which way
# the coil goes. On a rope the dog had wound it picked the winding-UP way.
func unwind_bias_of(local_winding: float, step := WHIRL_PROBE_STEP) -> float:
	var bias := absf(local_winding - step) - absf(local_winding + step)
	return 0.0 if absf(bias) < WIND_EPS else bias


# Is `p` still a real pole in this level - the only thing a whirl may orbit?
# Furniture unwinds nothing (La Rambla's terrace once held an owner in a
# whirl-stumble loop for two minutes) and neither does a point that is in no
# list at all.
# What each of `poles` is (K_POLE, K_FURNITURE), brought up to date first:
# trees and late props are appended after setup, so the cached kinds can be
# short of the list until something asks.
func kinds() -> PackedInt32Array:
	_ensure_pole_kinds()
	return pole_kinds


func is_real_pole(p: Vector2) -> bool:
	if not (is_finite(p.x) and is_finite(p.y)):
		return false
	_ensure_pole_kinds()
	for i in range(poles.size()):
		if pole_kinds[i] == K_POLE and poles[i].distance_squared_to(p) < POLE_MATCH_SQ:
			return true
	return false


# Did any rope point end the last tick resting against the obstacle centred
# within `tol` of p? Read-only: a moving obstacle (El Gat's legs) asks after
# its own contact without the solver keeping any record for it.
func touches(p: Vector2, tol := 6.0) -> bool:
	if _touch.size() != N:
		return false
	var tol_sq := tol * tol
	for i in range(N):
		var k := _touch[i]
		if k >= 0 and k < _obs_pos.size() and _obs_pos[k].distance_squared_to(p) < tol_sq:
			return true
	return false


# true while the rope lies against anything standing in `r`
func touches_in(r: Rect2) -> bool:
	if _touch.size() != N:
		return false
	for i in range(N):
		var k := _touch[i]
		if k >= 0 and k < _obs_pos.size() and r.has_point(_obs_pos[k]):
			return true
	return false


func dog_pull_dir() -> Vector2:
	return _end_tangent(0, 1)


func human_pull_dir() -> Vector2:
	return _end_tangent(N - 1, -1)


# The chord from an end over TANGENT_RUN segments: the sum of those segments,
# so each is weighted by its length. A contact anywhere in that run means the
# rope is on something right by the end, and the pull is the first segment
# alone, as it always was: wraps, vaults and flings aim along it.
func _end_tangent(end: int, step: int) -> Vector2:
	var j := end + step * TANGENT_RUN
	if _touch.size() == N:
		for k in range(1, TANGENT_RUN + 1):
			if _touch[end + step * k] >= 0:
				j = end + step
				break
	var d := pts[j] - pts[end]
	if d.length() <= 0.001:
		d = pts[end + step] - pts[end]
	return d.normalized() if d.length() > 0.001 else Vector2.ZERO


# the stand-in canvas for this node's drawing, made fresh each _draw
var _b: ShapeBatch
# Draw buffers, all 2N-1 samples long, sized once and overwritten by index
# every frame: this runs on every rope on screen, so it must not reallocate.
const VIS_N := 2 * N - 1
# the player's own strap is drawn with a point more between each two of those,
# so its curves are round close up
# joints turning more than this (cosine: 37 degrees) are rounded, in this many passes
const SOFT_COS := 0.8
const SOFT_PASSES := 5
const STRAP_N := 2 * VIS_N - 1
var _vis := PackedVector2Array()
var _strap := PackedVector2Array()
var _soft: Array[Vector2] = []
var _loc := PackedVector2Array()
var _shade := PackedVector2Array()
var _hi := PackedVector2Array()
# Endpoint offsets used only by terminal presentation. Solver points and
# contact state remain untouched.
var presentation_dog_offset := Vector2.ZERO
var presentation_human_offset := Vector2.ZERO
# 0 draws the frozen rope moved by the offsets; 1 draws it pulled straight
# between its moved ends with a little sag. The arrival's pull straightens
# it, so the slack never bunches into a ball as the two ends meet.
var presentation_straighten := 0.0
const PRESENT_SAG := 10.0
# the rope's dropped shadow, from the collar (low) to the hand (high): the
# further off the ground, the further its shadow falls
const SHADE_DOG := Vector2(1.2, 1.8)
const SHADE_HAND := Vector2(3.6, 5.4)
# the player's leash takes the colour of her collar (Game.collar); an NPC's
# keeps the leather brown
const LEATHER := Color(0.55, 0.27, 0.23)


# The rope as drawn, in global coordinates: always VIS_N samples, every solver
# point exactly at the even ones and between each pair a Catmull-Rom midpoint
# so slack curves flow. A segment ending on a contact keeps its chord
# midpoint, and so does one whose curve would bring the strap inside POLE_PAD
# of an obstacle, so the drawn rope never cuts across what the solver
# wrapped it round.
func visible_path() -> PackedVector2Array:
	return _curve(pts)


func _curve(along: Array) -> PackedVector2Array:
	if _vis.size() != VIS_N:
		_vis.resize(VIS_N)
	var has_touch := _touch.size() == N
	var obs_n := _obs_pos.size() if has_touch else 0
	for i in range(N - 1):
		var a: Vector2 = along[i]
		var b: Vector2 = along[i + 1]
		_vis[2 * i] = a
		var chord := (a + b) * 0.5
		_vis[2 * i + 1] = chord
		if has_touch and (_touch[i] >= 0 or _touch[i + 1] >= 0):
			# a span with both ends resting on the same pole is part of a coil:
			# its midpoint goes on the arc round that pole, at the ends' own
			# distance from it, rather than on the chord, so a coil reads as a
			# loop round the trunk and not a polygon. On the arc it is further
			# from the pole than the chord, so it clears it all the better.
			var k := _touch[i]
			if k >= 0 and k == _touch[i + 1] and k < obs_n:
				var pl: Vector2 = _obs_pos[k]
				var ra := a - pl
				var rb := b - pl
				var bis := ra.normalized() + rb.normalized()
				if bis.length_squared() > 0.25:
					_vis[2 * i + 1] = pl + bis.normalized() * (ra.length() + rb.length()) * 0.5
			continue
		var ta: Vector2 = along[mini(i + 1, N - 1)] - along[maxi(i - 1, 0)]
		var tb: Vector2 = along[mini(i + 2, N - 1)] - along[i]
		var mid := chord + (ta - tb) * 0.0625
		var clear := true
		for oi in range(obs_n):
			var pl: Vector2 = _obs_pos[oi]
			var radius := _obs_rad[oi] if _obs_custom_radius and _obs_rad.size() == obs_n else POLE_PAD
			var reach := radius + 1.0
			if pl.x + reach < minf(minf(a.x, b.x), mid.x) or pl.x - reach > maxf(maxf(a.x, b.x), mid.x) \
					or pl.y + reach < minf(minf(a.y, b.y), mid.y) or pl.y - reach > maxf(maxf(a.y, b.y), mid.y):
				continue
			if _closest_on_segment(a, mid, pl).distance_to(pl) < radius \
					or _closest_on_segment(mid, b, pl).distance_to(pl) < radius:
				clear = false
				break
		if clear and not _near_rects.is_empty():
			for rect in _near_rects:
				if _segment_hits_rect(a, mid, rect) or _segment_hits_rect(mid, b, rect):
					clear = false
					break
		if clear:
			_vis[2 * i + 1] = mid
	_vis[VIS_N - 1] = along[N - 1]
	return _vis


func _draw() -> void:
	# every draw call goes through a ShapeBatch standing in for the canvas: runs
	# of shapes become one draw call, same pixels (systems/shape_batch.gd)
	_b = ShapeBatch.new(self)
	_draw_shapes()
	_b.flush()


# The rope with its folds rounded, for drawing alone: slack pushed together
# beside a post stands in sharp corners the solver has to be left (BEND_MIN),
# and a strap does not. The ends and whatever lies against something stay put,
# and nothing is moved into what the rope keeps out of.
func _soften() -> Array:
	var sharp := false
	for _pass in range(SOFT_PASSES):
		var from: Array = _soft if sharp else pts
		var a: Vector2 = from[0]
		var b: Vector2 = from[1]
		for i in range(1, N - 1):
			var c: Vector2 = from[i + 1]
			var u := b - a
			var v := c - b
			a = b
			b = c
			var uv := u.length_squared() * v.length_squared()
			var dot := u.dot(v)
			if uv < 0.01 or (dot > 0.0 and dot * dot > SOFT_COS * SOFT_COS * uv) or _touch.size() != N or _touch[i] >= 0:
				continue
			var turn := SOFT_COS - dot / sqrt(uv)
			var to := a + (v - u) * 0.25 * minf(turn * 2.0, 1.0)
			if _blocked(to):
				continue
			if not sharp:
				sharp = true
				_soft.assign(pts)
				from = _soft
			_soft[i] = to
			a = to
		if not sharp:
			return pts
	return _soft


func _blocked(p: Vector2) -> bool:
	for k in range(_obs_pos.size()):
		var reach := _obs_rad[k] if _obs_custom_radius and k < _obs_rad.size() else POLE_PAD
		if p.distance_squared_to(_obs_pos[k]) < reach * reach:
			return true
	for rect in _near_rects:
		if rect.has_point(p):
			return true
	return false


# The strap as drawn: that curve and, for the player's own, the points between, on the same curve. They stray from the
# path by a pixel at the most, so what it clears they clear.
func strap_path() -> PackedVector2Array:
	var path := _curve(_soften())
	if not hero:
		return path
	if _strap.size() != STRAP_N:
		_strap.resize(STRAP_N)
	for i in range(VIS_N - 1):
		var a := path[i]
		var b := path[i + 1]
		_strap[2 * i] = a
		var bow := ((b - path[maxi(i - 1, 0)]) - (path[mini(i + 2, VIS_N - 1)] - a)) * 0.0625
		_strap[2 * i + 1] = (a + b) * 0.5 + bow.limit_length(1.0)
	_strap[STRAP_N - 1] = path[VIS_N - 1]
	return _strap


func _draw_shapes() -> void:
	var path := strap_path()
	var n := path.size()
	if _loc.size() != n:
		_loc.resize(n)
		_shade.resize(n)
		_hi.resize(n)
	var end_a: Vector2 = path[0] + presentation_dog_offset if n > 0 else Vector2.ZERO
	var end_z: Vector2 = path[n - 1] + presentation_human_offset if n > 0 else Vector2.ZERO
	var ring := Vector2.ZERO
	if contacts == 0 and _pluck > 0.0 and _pluck_t < 0.7:
		ring = (end_z - end_a).orthogonal().normalized()
	for i in range(n):
		var u := float(i) / maxf(float(n - 1), 1.0)
		var p := to_local(path[i] + presentation_dog_offset.lerp(
			presentation_human_offset, u) + (ring * _ring_at(u) if ring != Vector2.ZERO else ring))
		if presentation_straighten > 0.0:
			var line := end_a.lerp(end_z, u) + Vector2(0.0, sin(PI * u) * PRESENT_SAG)
			p = p.lerp(to_local(line), presentation_straighten)
		_loc[i] = p
		_shade[i] = p + SHADE_DOG.lerp(SHADE_HAND, u)
		_hi[i] = p + Vector2(0.0, -0.9)
	# a flat 3px line reads as a debug gizmo. Four passes make it read as
	# webbing: a dropped shadow, a dark edge, the body, and a lit top edge
	# running slightly above the core like light off a strap - plus it
	# cinches thinner and hotter as it comes taut. A dynamic leash snag
	# warms the strap so the tangle reads separately from a pole wrap.
	var tight := taut_amount(used_length() / maxf(rest_len, 1.0))
	var base := LEATHER
	if hero:
		base = _collar_colour(AnimClock.msec())
	var body := base.lerp(base.lightened(0.18), tight)
	if _snag > 0.0:
		body = body.lerp(Color(0.72, 0.38, 0.22).lerp(Color(0.88, 0.42, 0.18), tight), _snag * SNAG_WARM)
	var wide := lerpf(4.2, 3.4, tight)
	_b.draw_polyline(_shade, Color(0.05, 0.04, 0.06, 0.22), wide)
	_b.draw_polyline(_loc, body.darkened(0.35), wide)
	_b.draw_polyline(_loc, body, wide * 0.6)
	_b.draw_polyline(_hi, body.lightened(0.34), wide * 0.24)
	if contact_dynamic.x < INF:
		var cp := to_local(contact_dynamic)
		_b.draw_circle(cp + Vector2(1.2, 1.8), 5.2, Color(0.05, 0.04, 0.06, 0.28))
		_b.draw_circle(cp, 4.6, Color(0.95, 0.55, 0.22, lerpf(0.65, 0.85, tight)))
		_b.draw_circle(cp, 2.0, Color(1.0, 0.85, 0.55, 0.9))
	# the dog end's clasp is on her harness, drawn by the dog over her own
	# back (entities/dog.gd _leash_clip): this end of the rope is under her
	# the owner's end: the retractable reel in their fist, where the strap
	# goes in (the player's own; an NPC's strap ends in a plain loop)
	var hp := to_local(_hand_pos() + presentation_human_offset)
	_b.draw_circle(hp + Vector2(1.5, 2.0), 5.6 if hero else 4.6, Color(0.05, 0.04, 0.06, 0.25))
	if hero:
		_b.draw_circle(hp, 5.4, Color(0.16, 0.16, 0.19))
		_b.draw_circle(hp + Vector2(-0.6, -0.7), 4.0, Color(0.28, 0.29, 0.33))
		_b.draw_circle(hp + Vector2(1.6, -1.8), 1.5, base.lightened(0.2))
	else:
		_b.draw_circle(hp, 4.4, body.darkened(0.45))
		_b.draw_circle(hp, 2.4, body.lightened(0.1))


# The equipped collar's colour (Game.COLLARS), a little toned down to read as
# strap, the rainbow cycling as the dog's own does.
# Looked up at run time: the rope is also built bare by tests, before (or
# without) the autoloads.
func _collar_colour(now_ms: int) -> Color:
	var game: Node = get_node_or_null("/root/Game") if is_inside_tree() else null
	if game == null:
		return LEATHER
	var collars: Dictionary = game.COLLARS
	var key := String(game.collar) if collars.has(game.collar) else "red"
	var c: Color = collars[key].col
	if key == "rainbow":
		c = Color.from_hsv(fmod(float(now_ms) / 1000.0 * 0.35, 1.0), 0.7, 0.9)
	return c.lerp(LEATHER, 0.25)


# The strap's own colour, slack: what the dog's harness clip draws its last
# stretch of rope in (entities/dog.gd), to match the rope.
func strap_colour() -> Color:
	return _collar_colour(AnimClock.msec()) if hero else LEATHER
