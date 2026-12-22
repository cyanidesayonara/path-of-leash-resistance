extends Node2D

const Solids := preload("res://systems/solids.gd")
const DogAppearanceScript := preload("res://entities/dog_appearance.gd")
const Clay := preload("res://entities/clay.gd")

# An off-leash dog in the freedom area: no owner, no leash, all zoomies.
#
# It used to pick a random direction every second or so, which read as a
# screensaver. Dogs in a park are not random - they are BUSY. This one has
# somewhere to be at all times: a post to check, a message to leave, a new
# arrival to bother, and a strong opinion about being run into.
#
# It leaves marks, which is the other half of the point: the park is a
# noticeboard, so there is something for Millie to read (and to write over).
#
# Local RNG throughout. The deterministic autowalk crosses this area, and
# every randf() here would otherwise shift the global sequence.

enum S { WANDER, SEEK, SNIFF, MARK, PLAY, DODGE, OFFER, TUG }

const TROT := 118.0
const SEEK_SPEED := 132.0
const BOLT := 172.0
const DODGE_SPEED := 210.0
const ACCEL := 620.0
const NAMES := [
	"a spaniel", "a big gray boy", "someone small", "a very wet retriever",
	"a whippet", "a terrier with opinions", "an enormous poodle",
]

var main: Node2D
var my_dog: Node2D
var vel := Vector2.ZERO
var wander_t := 0.0
var seed_o := 0.0
var col := Color(0.6, 0.5, 0.4)
var appearance_profile: Dictionary = {}
var lo := 0.0
var hi := 0.0
var bow := 0.0

var state: S = S.WANDER
var state_t := 0.0
var target := Vector2(INF, INF)
var mark_cd := 6.0
# the roar: a flinch, then a lap. The agility clock is not this timer.
var lap_t := 0.0
var visited: Array[Vector2] = []
var my_name := "a spaniel"
var rng := RandomNumberGenerator.new()
var face := Vector2.DOWN
var lean := 0.0        # sniffing tips her forward, marking tips her sideways
# the rope toy (systems/freedom_games.gd): one dog in each space has it, brings
# it over to offer an end, and holds on through a tug-of-war, during which the
# tug moves her and she only faces Millie
var rope := false
var offer_cd := 4.0


func _appearance_key(y_lo: float, y_hi: float) -> int:
	return (
		roundi(position.x) * 73856093
		+ roundi(position.y) * 19349663
		+ roundi(y_lo) * 83492791
		+ roundi(y_hi) * 2654435761
	)


# Taken straight modulo a power-of-two breed count, the key would pick the
# breed from the low bits of the rounded spawn position alone; mixed first,
# every bit counts. Looks only: the key itself still seeds everything else.
static func _breed_key(key: int) -> int:
	var k := key ^ (key >> 16)
	k = (k * 0x45D9F3B) & 0x7FFFFFFF
	return k ^ (k >> 13)


const BODY_R := 10.0         # kept this far outside anything solid
const PROP_REACH := 52.0     # near enough to sniff something solid from its edge


func setup(m: Node2D, mine: Node2D, y_lo: float, y_hi: float) -> void:
	add_to_group("freedogs")
	main = m
	my_dog = mine
	lo = y_lo
	hi = y_hi
	var appearance_key := _appearance_key(y_lo, y_hi)
	appearance_profile = DogAppearanceScript.profile_for_key(_breed_key(appearance_key))
	var phase_bucket := ((appearance_key % 10000) + 10000) % 10000
	seed_o = float(phase_bucket) / 1000.0
	col = appearance_profile["base_color"]
	rng.seed = appearance_key
	my_name = NAMES[phase_bucket % NAMES.size()]
	# stagger the first errand so a park full of dogs does not sniff in unison
	mark_cd = rng.randf_range(1.5, 7.0)
	lap_t = 0.0


func _physics_process(delta: float) -> void:
	if main.frozen or main.phase != "freedom":
		return
	state_t -= delta
	mark_cd -= delta
	if lap_t > 0.0:
		lap_t -= delta
		if lap_t > 2.0:
			vel = Vector2.ZERO
		else:
			vel = Vector2.from_angle(seed_o + (2.4 - lap_t) * 3.2) * BOLT
		position += vel * delta
		position.x = clampf(position.x, 90.0, 1190.0)
		position.y = clampf(position.y, lo, hi)
		if vel.length() > 14.0:
			face = vel.normalized()
		if Engine.get_physics_frames() % 2 == 0:
			Redraw.later(self)
		return
	offer_cd -= delta
	bow += delta
	var to_mine: Vector2 = my_dog.global_position - global_position
	var d_mine := to_mine.length()
	if state == S.TUG:
		# its body tells the rhythm: low and coiled in the wind-up, thrown back
		# in the heave, eased off while it catches its breath; the head shakes
		# the toy as it hauls
		var tug: RopeTug = main.get("tug")
		var want := 1.0
		var shake := 0.08
		if tug != null:
			match tug.phase:
				RopeTug.P.WIND:
					want = 0.7 + 0.3 * tug.wind_amount()
					shake = 0.14
				RopeTug.P.HEAVE:
					want = 1.0
					shake = 0.3
				_:
					want = 0.35
					shake = 0.06
		if d_mine > 1.0:
			var shake_t: float = tug.t if tug != null else bow
			face = (to_mine / d_mine).rotated(sin(shake_t * RopeTug.SHAKE_HZ) * shake)
		lean = move_toward(lean, want, delta * 6.0)
		if Engine.get_physics_frames() % 2 == 0:
			Redraw.later(self)
		return

	# Getting barged into by a strange dog at speed is worth reacting to,
	# and it is the one thing that interrupts anything else.
	if state != S.DODGE and d_mine < 74.0 and my_dog.velocity.length() > 235.0:
		var closing: bool = my_dog.velocity.normalized().dot(-to_mine.normalized()) > 0.35
		if closing:
			state = S.DODGE
			state_t = 0.55
			var side := to_mine.orthogonal().normalized()
			if rng.randf() < 0.5:
				side = -side
			vel = side * DODGE_SPEED
			lean = 0.0

	match state:
		S.WANDER:
			wander_t -= delta
			if wander_t <= 0.0:
				wander_t = rng.randf_range(0.5, 1.4)
				vel = Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized() * TROT
			if state_t <= 0.0:
				_choose_errand(d_mine)
		S.SEEK:
			if target.x >= INF:
				_go_wander(0.6)
			else:
				var want := target - global_position
				if want.length() < 20.0:
					state = S.SNIFF
					state_t = rng.randf_range(0.9, 1.8)
					vel = Vector2.ZERO
				else:
					vel = vel.move_toward(want.normalized() * SEEK_SPEED, ACCEL * delta)
				if state_t <= -6.0:
					# gave up: something is in the way. Cross it off, or she
					# will pick the same unreachable thing again forever.
					visited.append(target)
					_go_wander(0.8)
		S.SNIFF:
			vel = vel.move_toward(Vector2.ZERO, 900.0 * delta)
			lean = minf(lean + delta * 4.0, 1.0)
			if state_t <= 0.0:
				# a good sniff usually deserves a reply
				if mark_cd <= 0.0 and target.x < INF:
					state = S.MARK
					state_t = 1.1
				else:
					_go_wander(rng.randf_range(1.0, 2.5))
		S.MARK:
			vel = Vector2.ZERO
			lean = minf(lean + delta * 5.0, 1.0)
			if state_t <= 0.0:
				if target.x < INF:
					main.on_npc_mark(target + Vector2(0.0, 8.0), col, my_name)
					visited.append(target)
				mark_cd = rng.randf_range(9.0, 17.0)
				_go_wander(rng.randf_range(0.8, 2.0))
		S.PLAY:
			if d_mine > 340.0 or state_t <= 0.0:
				_go_wander(rng.randf_range(1.0, 2.0))
			elif d_mine < 56.0:
				# the play bow: front end down, back end up, tail going
				vel = vel.move_toward(Vector2.ZERO, 700.0 * delta)
				lean = minf(lean + delta * 3.0, 1.0)
			else:
				lean = maxf(lean - delta * 3.0, 0.0)
				vel = vel.move_toward(to_mine.normalized() * BOLT, ACCEL * delta)
		S.DODGE:
			lean = 0.0
			if state_t <= 0.0:
				_go_wander(0.5)
		S.OFFER:
			# up to her with the rope, then the bow: one end held out
			if d_mine > 420.0 or state_t <= 0.0 or not rope:
				offer_cd = 6.0
				_go_wander(rng.randf_range(1.0, 2.0))
			elif d_mine < 62.0:
				vel = vel.move_toward(Vector2.ZERO, 700.0 * delta)
				lean = minf(lean + delta * 3.0, 1.0)
			else:
				lean = maxf(lean - delta * 3.0, 0.0)
				vel = vel.move_toward(to_mine.normalized() * BOLT, ACCEL * delta)

	if state != S.SNIFF and state != S.MARK and state != S.PLAY and state != S.OFFER:
		lean = maxf(lean - delta * 4.0, 0.0)
	# while she runs the agility course, the park's other dogs keep off it:
	# trotted out sideways, the shorter way, instead of sitting on her table
	var ag: AgilityCourse = main.get("agility")
	if ag != null and ag.running:
		var lane := ag.lane_rect(18.0)
		if lane.has_point(position):
			var out := -1.0 if position.y < ag.ly else 1.0
			vel = vel.move_toward(Vector2(vel.x * 0.5, out * BOLT), ACCEL * 2.0 * delta)
	position += vel * delta
	# round the benches and the trees, not through them; one she was off to
	# sniff is reached at its edge
	var clear := Solids.push_out(main, position, BODY_R)
	if clear != position:
		vel = vel.slide((clear - position).normalized())
		position = clear
		if state == S.SEEK and target.x < INF and position.distance_to(target) < PROP_REACH:
			state = S.SNIFF
			state_t = rng.randf_range(0.9, 1.8)
			vel = Vector2.ZERO
	if state == S.WANDER:
		vel = vel.move_toward(Vector2.ZERO, 120.0 * delta)
	position.x = clampf(position.x, 90.0, 1190.0)
	position.y = clampf(position.y, lo, hi)
	# face where she is going, or what she is looking at
	if vel.length() > 14.0:
		face = vel.normalized()
	elif target.x < INF and (state == S.SNIFF or state == S.MARK):
		var tf := target - global_position
		if tf.length() > 1.0:
			face = tf.normalized()
	elif (state == S.PLAY or state == S.OFFER) and d_mine > 1.0:
		face = to_mine / d_mine
	# the node moves via its transform every frame; the drawn pose only
	# needs ~30fps, halving this entity's draw cost (web-build budget)
	if Engine.get_physics_frames() % 2 == 0:
		Redraw.later(self)


# the free end of the rope she carries: what Millie grabs
func hear_roar() -> void:
	lap_t = 2.4


# the rope toy in her jaws: in a tug its far end runs off to the other dog
# (drawn by the games layer), otherwise its free end dangles out in front,
# offered, and the other knot pokes out of the corner of her mouth
func _draw_held(c: ShapeBatch, bite: Vector2, fwd: Vector2, side: Vector2, jaw: float) -> void:
	if state == S.TUG:
		FreedomGames.draw_rope_bite(c, bite, fwd, side, jaw, -1.0)
		return
	var end := rope_end() - global_position
	var pts := PackedVector2Array([bite + side * (jaw + FreedomGames.ROPE_TAIL) - fwd * 2.5,
		bite + side * (jaw + 1.0) - fwd * 0.5, bite])
	for i in range(1, 5):
		var u := float(i) / 4.0
		pts.append(bite.lerp(end, u) + side * sin(u * PI) * 2.5)
	FreedomGames.draw_rope_path(c, pts, true, true)


# the middle of her jaws, in the world
func mouth_point() -> Vector2:
	var at := global_position + DogAppearanceScript.mouth_offset(appearance_profile, face)
	if lean > 0.01:
		at += face * lean * 3.0
	return at


func rope_end() -> Vector2:
	var sway := face.orthogonal() * sin(bow * 6.0) * 4.0
	return global_position + face * 38.0 + sway


func _go_wander(t: float) -> void:
	state = S.WANDER
	state_t = t
	wander_t = 0.0
	target = Vector2(INF, INF)


func _choose_errand(d_mine: float) -> void:
	# the rope first, before any dice: never under the autowalk, so its
	# random sequence is the one it always was. Only the rope's dog asks.
	if offer_cd <= 0.0 and (rope or main.get("tug_dog") == self) and not main.auto_walk:
		if rope and d_mine < 420.0:
			state = S.OFFER
			state_t = 7.0
			return
		var loose: Vector2 = main.rope_loose
		if not rope and loose.x < INF:
			target = loose
			state = S.SEEK
			state_t = 0.0
			return
	# a new arrival beats furniture, which beats milling about
	if d_mine < 300.0 and rng.randf() < 0.38:
		state = S.PLAY
		state_t = rng.randf_range(2.0, 4.5)
		return
	var best_at := Vector2(INF, INF)
	var best_d := 460.0
	for pp in main.park_props:
		var kind := String(pp.kind)
		if kind == "dig" or kind == "trough":
			continue        # her bone to find, not ours
		var at: Vector2 = pp.pos
		if visited.has(at):
			continue
		var d := global_position.distance_to(at)
		if d < best_d:
			best_d = d
			best_at = at
	if best_at.x >= INF:
		visited.clear()     # the whole park has been checked; go round again
		_go_wander(rng.randf_range(0.8, 1.6))
		return
	target = best_at
	state = S.SEEK
	state_t = 0.0


# the stand-in canvas for this node's drawing, made fresh each _draw
var _b: ShapeBatch


func _draw() -> void:
	# every draw call goes through a ShapeBatch standing in for the canvas: runs
	# of shapes become one draw call, same pixels (systems/shape_batch.gd)
	_b = ShapeBatch.new(self)
	_draw_shapes()
	_b.flush()


func _draw_shapes() -> void:
	if Clay.offscreen(self, main):
		return
	var size: float = appearance_profile.get("size_scale", 1.0)
	Clay.ground_shadow(_b, Vector2.ZERO, 13.0 * size, 7.0 * size, 7.0, 0.24)
	var t := AnimClock.msec() / 1000.0
	var b := sin(bow * 6.0 + seed_o) * 1.5
	# the pose: sniffing crouches her over the spot, marking cocks a leg (a
	# sideways tilt reads as one at this size), the play bow drops her front
	if lean > 0.01:
		var tilt := 0.0
		var squash := Vector2.ONE
		match state:
			S.SNIFF:
				squash = Vector2(1.0 - lean * 0.10, 1.0 + lean * 0.13)
			S.MARK:
				tilt = lean * 0.30
				squash = Vector2(1.0 + lean * 0.06, 1.0 - lean * 0.05)
			S.PLAY, S.OFFER, S.TUG:
				squash = Vector2(1.0 + lean * 0.12, 1.0 - lean * 0.14)
		_b.draw_set_transform(face * lean * 3.0, tilt, squash)
	DogAppearanceScript.draw_dog(
		_b,
		appearance_profile,
		Vector2.ZERO,
		face,
		b,
		t * (18.0 if state == S.PLAY else 12.0) + seed_o,
		0.0,
		Callable(self, "_draw_held") if rope or state == S.TUG else Callable()
	)
	_b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# what she is up to, in the only language a top-down view has room for
	match state:
		S.SNIFF:
			for i in range(3):
				var f := fmod(t * 1.6 + float(i) * 0.33, 1.0)
				_b.draw_circle(face * (13.0 + f * 9.0) + Vector2(0, 4),
					2.2 - f * 1.2, Color(0.85, 0.88, 0.7, 0.5 - f * 0.4))
		S.MARK:
			_b.draw_circle(face * 6.0 + Vector2(0, 10), 3.0 + lean * 2.0,
				Color(0.88, 0.86, 0.42, 0.45))
		S.PLAY:
			if lean > 0.4:
				_b.draw_string(ThemeDB.fallback_font, Vector2(-10, -28), "!",
					HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.95, 0.8, 0.9))
