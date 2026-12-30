extends Node2D

# The frisbee, after the fetch round: your human throws it long and it floats,
# curving, its shadow on the ground beneath and a ring where it will come
# down, filling as it gets there. Snatch it out of the air for the real
# prize; sprint in under it and she leaps for it, taking it higher; picked
# up off the grass it still counts, just. Air catches in a row are a streak
# that pays more each time, and each throw of a streak goes longer and
# curves harder. Brought back to your human, it goes again, five in all.
#
# Local RNG: the deterministic autowalk crosses this space (and never gets a
# frisbee, but the habit is the rule here).

const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const Solids := preload("res://systems/solids.gd")
const DISC := Color(0.16, 0.66, 0.68)

enum State { WAIT, FLYING, LANDED, CARRIED, DONE }

const THROWS := 5
const WAIT_S := 0.8           # the telegraph: "Ready...?" before every throw
const SPEED := 230.0          # px/s along the ground: it floats
const AIR_H := 34.0           # below this height she can take it out of the air
const LEAP_H := 58.0          # ...or this high, leaping for it at a sprint
const LEAP_R := 34.0
const CATCH_R := 26.0
const PICK_R := 30.0        # from her jaws, on the ground (FreedomGames.jaw_gap)
const RETURN_R := 42.0
const CLEAR_R := 16.0         # it comes down this clear of anything solid
const AIMS := 16              # tries at that before it is nudged off instead

var main: Node2D
var dog: Node2D
var thrower: Node2D
var state := State.WAIT
var area := Rect2()
var from := Vector2.ZERO
var to := Vector2.ZERO
var bow := 0.0
var fly_t := 0.0
var fly_len := 1.0
var top_h := 50.0
var h := 0.0
var spin := 0.0
var wait_t := WAIT_S
var throws_left := THROWS
var air_catches := 0
var streak := 0               # air catches in a row
var leapt := false            # the last catch was a leap
var rng := RandomNumberGenerator.new()


func setup(m: Node2D, d: Node2D, thrower_node: Node2D, rect: Rect2, seed_v: int) -> void:
	main = m
	dog = d
	thrower = thrower_node
	area = rect
	rng.seed = seed_v
	global_position = thrower.global_position
	_get_ready()


func _get_ready() -> void:
	state = State.WAIT
	wait_t = WAIT_S
	global_position = thrower.global_position + Vector2(10, -8)
	if thrower == main.human:
		main.human.say_line(I18n.t("w_ready"))


func _throw() -> void:
	from = global_position
	# a streak earns a harder throw: longer, and bending more
	var hard := clampf(float(streak) / 3.0, 0.0, 1.0)
	# where she can pick it up: a third of them came down on the hotel at the
	# end of La Platja, and the game waited there for good
	for _try in range(AIMS):
		to = _aim(hard)
		if not Solids.blocked(main, to, CLEAR_R):
			break
	to = Solids.push_out(main, to, CLEAR_R)
	fly_len = maxf(from.distance_to(to) / SPEED, 0.6)
	top_h = 44.0 + from.distance_to(to) * 0.05
	bow = rng.randf_range(-70.0, 70.0) * (1.0 + 0.8 * hard)
	fly_t = 0.0
	state = State.FLYING
	if thrower == main.human:
		main.human.throw_pose()
	Sfx.play("fling", 1.3, -10.0)


# long, and out into the space (up the screen, away from the gate)
func _aim(hard: float) -> Vector2:
	var ang := rng.randf_range(-PI * 0.85, -PI * 0.15)
	var dist := rng.randf_range(260.0 + 60.0 * hard, 400.0 + 80.0 * hard)
	var p := from + Vector2.from_angle(ang) * dist
	p.x = clampf(p.x, area.position.x + 40.0, area.end.x - 40.0)
	p.y = clampf(p.y, area.position.y + 40.0, area.end.y - 60.0)
	return p


func is_carried() -> bool:
	return state == State.CARRIED


func in_air() -> bool:
	return state == State.FLYING


func _physics_process(delta: float) -> void:
	if main.frozen or main.phase != "freedom":
		return
	spin += delta * (14.0 if state == State.FLYING else 0.0)
	_hold(dog)
	match state:
		State.WAIT:
			wait_t -= delta
			if wait_t <= 0.0:
				_throw()
		State.FLYING:
			fly_t += delta
			var f := clampf(fly_t / fly_len, 0.0, 1.0)
			var perp := (to - from).orthogonal().normalized()
			global_position = from.lerp(to, f) + perp * bow * sin(PI * f)
			# up fast, a long hang, down soft: the shape of a good throw
			h = top_h * sin(PI * pow(f, 0.8))
			var near := global_position.distance_to(dog.global_position)
			var sprint: bool = dog.turbo_active
			if f > 0.2 and not main.dog_carrying and (
					(h < AIR_H and near < CATCH_R) or (sprint and h < LEAP_H and near < LEAP_R)):
				leapt = h >= AIR_H
				_caught(true)
			elif f >= 1.0:
				state = State.LANDED
				h = 0.0
				streak = 0
		State.LANDED:
			if not main.dog_carrying and FreedomGames.jaw_gap(main, global_position) < PICK_R:
				if main.auto_walk or Input.is_action_pressed("pickup") or Input.is_action_just_pressed("pickup"):
					_caught(false)
		State.CARRIED:
			h = 0.0
			global_position = dog.global_position + dog.facing * 22.0
			if global_position.distance_to(thrower.global_position) < RETURN_R:
				main.dog_carrying = false
				throws_left -= 1
				main.on_frisbee_returned(throws_left)
				if throws_left > 0:
					_get_ready()
				else:
					state = State.DONE
					queue_free()
	Redraw.later(self)


# in her jaws by the rim: the disc out in front of her nose, the muzzle over its edge
func draw_held(c: ShapeBatch, bite: Vector2, fwd: Vector2, _side: Vector2, _jaw: float) -> void:
	var at := bite + fwd * 8.5
	_disc(c, at, Vector2(7.6, 9.2), fwd)


# held: in her mouth, drawn by her between her head and her muzzle
func _hold(d: Node2D) -> void:
	if state == State.CARRIED:
		d.held = self
	elif d.held == self:
		d.held = null


# out of her mouth and onto the grass where she stands
func put_down() -> void:
	state = State.LANDED
	h = 0.0
	main.dog_carrying = false
	_hold(dog)


func _caught(air: bool) -> void:
	state = State.CARRIED
	main.dog_carrying = true
	if air:
		air_catches += 1
		streak += 1
	else:
		leapt = false
	main.on_frisbee_caught(air)


var _b: ShapeBatch


func _draw() -> void:
	if state == State.CARRIED:
		return
	_b = ShapeBatch.new(self)
	# where it will come down: a ring on the grass, filling as it gets there
	if state == State.FLYING:
		var land := to - global_position
		var f := clampf(fly_t / fly_len, 0.0, 1.0)
		var ring := Color(1.0, 0.95, 0.75, 0.35 + 0.4 * f)
		_arc_ring(_b, land, 16.0, 0.0, TAU, 20, Color(0.12, 0.1, 0.09, 0.25), 4.0)
		if f > 0.02:
			_arc_ring(_b, land, 16.0, -PI / 2.0, -PI / 2.0 + TAU * f, maxi(2, int(ceilf(20.0 * f))), ring, 2.5)
		_b.circle(land, 3.0, ring)
	# the shadow stays on the ground and shrinks as the disc climbs: the only
	# way to read height from straight above
	var sr := 9.0 - h * 0.06
	_b.polygon(_ellipse(Vector2(h * 0.25, h * 0.3 + 2.0), Vector2(sr, sr * 0.6), 0.0), Color(0, 0, 0, 0.2))
	var c := Vector2(0, -h)
	var tilt := Vector2.from_angle(sin(spin) * 0.25)
	_disc(_b, c, Vector2(9.6, 7.2), tilt)
	# the spin, as a mark going round the rim
	_b.circle(c + Vector2(cos(spin * 3.0) * 8.0, sin(spin * 3.0) * 5.8), 1.5, Color(1, 0.95, 0.85))
	_b.flush()


# the disc, in the air or in her mouth: a rolled rim, the dished top inside it
# and the maker's rings
static func _disc(b: ShapeBatch, c: Vector2, half: Vector2, ax: Vector2) -> void:
	b.polygon(Things.oval(c, half + Vector2.ONE, ax), Form.INK)
	Form.lump(b, c, half, ax, DISC, DISC.darkened(0.10), 0.22, 0.38)
	b.polygon(Things.oval(c, half * 0.77, ax), DISC.darkened(0.24))
	b.polygon(Things.oval(c + Vector2(0.5, 0.6), half * 0.70, ax), DISC)
	for r: Array in [[0.52, Color(0.98, 0.97, 0.92)], [0.40, DISC], [0.16, Color(0.98, 0.97, 0.92)]]:
		b.polygon(Things.oval(c, half * float(r[0]), ax), r[1])


static func _arc_ring(b: ShapeBatch, c: Vector2, r: float, a0: float, a1: float, steps: int, col: Color, w: float) -> void:
	var prev := c + Vector2.from_angle(a0) * r
	for i in range(1, steps + 1):
		var cur := c + Vector2.from_angle(lerpf(a0, a1, float(i) / float(steps))) * r
		b.line(prev, cur, col, w)
		prev = cur


static func _ellipse(c: Vector2, r: Vector2, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(14):
		var a := TAU * float(i) / 14.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y).rotated(rot))
	return pts
