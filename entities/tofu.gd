extends Node2D

const Clay := preload("res://entities/clay.gd")

# The "bring Tofu home" quest. Tofu the cat has escaped again (she does
# this in real life) and turns up loose on the walk home. You cannot grab
# her - she keeps her skittish distance - so you HERD her: get close and
# she bolts to the next hiding spot further south, and you press her along
# spot by spot until she is all the way home. Home, she trots down to the
# doorstep, sits and looks back for you, and slips in first when the door opens.

const FLEE_R := 145.0
const DART_SPEED := 330.0
const TROT_SPEED := 120.0

var main: Node2D
var my_dog: Node2D
var spots: Array[Vector2] = []  # ordered north -> south, home last
# routes[k]: the waypoints of the dart from spots[k] to spots[k + 1]
var routes: Array = []
var idx := 0
var way_i := 0
var darting := false
var home := false
var seed_o := 0.0
var alert_t := 0.0
# home: where she waits for you, whether she is there yet, and how far in
# through the door she is (0 on the step, 1 gone)
var step := Vector2(INF, INF)
var on_step := false
var in_u := 0.0
var in_from := Vector2.ZERO


func setup(m: Node2D, mine: Node2D, hide_spots: Array[Vector2], dart_routes: Array = []) -> void:
	add_to_group("tofu")
	main = m
	my_dog = mine
	spots = hide_spots
	routes = dart_routes
	seed_o = randf() * 10.0
	if spots.size() > 0:
		global_position = spots[0]


func _physics_process(delta: float) -> void:
	if main.frozen or spots.is_empty():
		return
	if home:
		_trot_home(delta)
		return
	alert_t = maxf(0.0, alert_t - delta)
	if darting:
		var target := dart_target()
		global_position = global_position.move_toward(target, DART_SPEED * delta)
		if global_position.distance_to(target) < 4.0:
			if target != spots[idx]:
				way_i += 1
			else:
				darting = false
				if idx >= spots.size() - 1:
					_go_home()
	else:
		# hiding: bolt to the next spot south when the dog closes in
		if my_dog.global_position.distance_to(global_position) < FLEE_R:
			alert_t = 0.4
			if idx < spots.size() - 1:
				idx += 1
				way_i = 0
				darting = true
			else:
				_go_home()
	if Engine.get_physics_frames() % 2 == 0:
		Redraw.later(self)


func _go_home() -> void:
	home = true
	main.on_tofu_home(global_position)
	if main.has_method("tofu_doorstep"):
		step = main.tofu_doorstep()


# down to the doorstep at a trot, then sit there and wait for you
func _trot_home(delta: float) -> void:
	if on_step or step.x >= INF:
		if Engine.get_physics_frames() % 2 == 0:
			Redraw.later(self)
		return
	global_position = global_position.move_toward(step, TROT_SPEED * delta)
	if global_position.distance_to(step) < 1.0:
		on_step = true
	Redraw.later(self)


# The arrival drives her in: u 0 where she stands, 1 through the door. Called
# while the walk is frozen, so it moves her itself.
func go_in(u: float, front: Vector2, inside: Vector2, door: Vector2) -> void:
	if not home:
		return
	if in_u <= 0.0 and u > 0.0:
		in_from = global_position
	in_u = u
	var e := smoothstep(0.0, 1.0, u)
	var a := in_from.lerp(front, e)
	global_position = a.lerp(front.lerp(inside, e), e)
	modulate.a = 1.0 - smoothstep(door.y - 6.0, inside.y, global_position.y)
	visible = u < 1.0
	queue_redraw()


func dart_target() -> Vector2:
	if idx >= 1 and idx - 1 < routes.size():
		var way: Array = routes[idx - 1]
		if way_i < way.size():
			return way[way_i]
	return spots[idx]


const Form := preload("res://entities/form.gd")

# Tofu's own coat, the real Tofu's: a dilute calico. White underneath, face
# and paws; ginger over her back with smoky patches along it; a grey cap split
# by a peach blaze; a ringed ginger tail; and the hot pink harness she always
# manages to wriggle out of the house in
const TOFU_COAT := {
	"base": Color(0.95, 0.93, 0.90),
	"patch": Color(0.80, 0.56, 0.36),
	"smoke": Color(0.43, 0.41, 0.41),
	"blaze": Color(0.90, 0.72, 0.55),
	"tail": Color(0.78, 0.58, 0.41),
	"rings": Color(0.44, 0.40, 0.38),
	"tip": Color(0.86, 0.76, 0.65),
	"muzzle": Color(0.99, 0.98, 0.95),
	"eyes": Color(0.74, 0.82, 0.34),
	"harness": Color(0.93, 0.20, 0.52),
}


func _draw() -> void:
	var t := AnimClock.msec() / 1000.0
	if Clay.offscreen(self, main):
		return
	var going := home and ((not on_step and step.x < INF) or (in_u > 0.0 and in_u < 1.0))
	var wag := sin(t * (2.0 if home and not going else (10.0 if darting or going else 5.0)) + seed_o) * (0.2 if home and not going else 0.45)
	# she watches the dog from her hiding spot, looks where she runs, and on
	# the step looks back up the street for you
	var face := Vector2.DOWN
	if going:
		face = Vector2.DOWN if in_u > 0.0 else (step - global_position).normalized() if global_position.distance_to(step) > 0.5 else Vector2.DOWN
	elif home and on_step and my_dog != null:
		var back := my_dog.global_position - global_position
		face = back.normalized() if back.length() > 0.5 else Vector2.UP
	elif darting and idx < spots.size():
		var to: Vector2 = dart_target() - global_position
		if to.length() > 0.5:
			face = to.normalized()
	elif not home and my_dog != null:
		var to := my_dog.global_position - global_position
		if to.length() > 0.5:
			face = to.normalized()
	var b := ShapeBatch.new(self)
	Clay.ground_shadow(b, Vector2.ZERO, 9.0, 6.0, 4.0, 0.24)
	draw_cat(b, Vector2.ZERO, face, TOFU_COAT, 1.0 if darting else (0.6 if going else 0.0), 0.0, wag, alert_t > 0.0 or darting, 1.1)
	if home and not going and in_u <= 0.0:
		for i in range(2):
			var a := t * 2.0 + i * 3.0
			_heart(b, Vector2(0, -14) + Vector2.from_angle(a) * 8.0, 2.2, Color(0.95, 0.5, 0.6, 0.85))
	b.flush()
	if not home and (alert_t > 0.0 or darting):
		draw_string(ThemeDB.fallback_font, Vector2(-4, -14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.5))


static func _heart(c: Object, at: Vector2, r: float, col: Color) -> void:
	c.draw_circle(at + Vector2(-r * 0.5, 0), r * 0.62, col)
	c.draw_circle(at + Vector2(r * 0.5, 0), r * 0.62, col)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-r * 1.08, r * 0.2), at + Vector2(r * 1.08, r * 0.2), at + Vector2(0, r * 1.3)]), col)


# A cat seen from straight above, shared by Tofu, the critter cat and the
# wall cats. `run` (0..1) stretches her from a sitting loaf into a dash;
# `arch` (0..1) bunches her up with her fur on end and her tail a
# bottlebrush. Only filled shapes and wide lines, so a ShapeBatch keeps her
# in one draw call.
static func draw_cat(b: ShapeBatch, at: Vector2, face: Vector2, coat: Dictionary, run: float,
		arch: float, swish: float, alert: bool, s := 1.0) -> void:
	var fwd := face.normalized() if face.length() > 0.01 else Vector2.DOWN
	var side := fwd.orthogonal()
	var base: Color = coat["base"]
	var under := base.darkened(0.10)
	var tail_col: Color = coat.get("tail", base)
	var tip_col: Color = coat.get("tip", tail_col)
	var patch: Variant = coat.get("patch", null)
	var stripe: Variant = coat.get("stripe", null)
	var smoke: Variant = coat.get("smoke", null)
	var rings: Variant = coat.get("rings", stripe)
	var half := Vector2(lerpf(6.4, 9.0, run), lerpf(5.7, 4.1, run)) * s * (1.0 + arch * 0.12)
	var body_c := at - fwd * (1.0 * s)
	var head_c := at + fwd * lerpf(5.6, 9.0, run) * s
	var hr := 4.3 * s
	# the tail: wrapped round her feet sitting, streaming out running
	var tw := (1.45 + arch * 1.2) * s
	var wrap := 1.0 if swish >= 0.0 else -1.0
	var keys: Array = []
	for k in range(6):
		var f := float(k) / 5.0
		var sit_p := body_c + (-fwd).rotated(f * 1.5 * wrap) * (half.x * 0.8 + f * 6.4 * s)
		var run_p := body_c - fwd * (half.x * 0.85 + f * 12.0 * s) + side * sin(swish * 3.0 + f * 2.5) * f * 3.0 * s
		var col := tail_col.lerp(tip_col, f * f)
		keys.append([sit_p.lerp(run_p, maxf(run, arch * 0.8)), tw * (1.0 if k < 5 else 0.35), col, col.darkened(0.08)])
	var tail := Form.smooth(keys)
	if rings != null:
		# the dark rings round it, closer together toward the end
		for i in range(3, tail.size() - 1, 3):
			for c in [2, 3]:
				tail[i][c] = (rings as Color).lerp(tail_col, 0.15)
	tail = Form.rounded(tail)
	Form.outline(b, tail, 0.6 * s)
	Form.tube(b, tail, 0.12, 0.36)
	# her legs, white: tucked in sitting, only the front toes showing; reaching
	# out front and back at a run
	for k in range(4):
		var front := k < 2
		var sd := 1.0 if k % 2 == 0 else -1.0
		var root := body_c + fwd * (half.x * (0.5 if front else -0.55)) + side * sd * half.y * 0.6
		var reach := (4.4 + sd * swish * 6.0) * run
		var paw := root + side * sd * (1.0 + 1.0 * run) * s + fwd * (reach if front else -reach) * s
		if front and run < 0.3:
			paw = head_c + fwd * 0.6 * s + side * sd * 3.0 * s
		elif run < 0.3:
			paw = root + side * sd * 1.9 * s + fwd * 1.0 * s
		Form.leg(b, root, paw, 1.9 * s, 1.35 * s, base, coat.get("muzzle", base.lightened(0.12)), 1.6 * s, fwd)
	# the body, fur on end all round when arched
	if arch > 0.05:
		for k in range(16):
			var out := Vector2.from_angle(TAU * float(k) / 16.0)
			Form.lock(b, body_c + fwd * out.x * half.x * 0.85 + side * out.y * half.y * 0.85,
				(fwd * out.x + side * out.y).normalized(), 4.2 * s * arch, 2.6 * s, base.darkened(0.25))
	var over: Color = patch if patch != null else base
	var rows := Form.smooth([
		[body_c + fwd * half.x, half.y * 0.34, base, under],
		[body_c + fwd * half.x * 0.66, half.y * 0.74, base, under],
		[body_c + fwd * half.x * 0.18, half.y * 0.92, over, under],
		[body_c - fwd * half.x * 0.28, half.y * (1.0 - 0.08 * run), over, under],
		[body_c - fwd * half.x * 0.68, half.y * 0.82, over, under],
		[body_c - fwd * half.x * 0.95, half.y * 0.36, over, under],
		[body_c - fwd * half.x, 0.3, base, under]])
	Form.outline(b, rows, 0.75 * s)
	Form.tube(b, rows, 0.10, 0.34)
	if smoke != null:
		# smoky patches along the spine, no two alike
		for m: Array in [[0.10, 0.30, 0.30, 0.26], [-0.30, -0.26, 0.34, 0.30], [-0.62, 0.22, 0.22, 0.24], [-0.05, -0.50, 0.18, 0.16]]:
			_spot(b, body_c + fwd * half.x * float(m[0]) + side * half.y * float(m[1]), half.x * float(m[2]), half.y * float(m[3]) * 1.5, fwd, smoke)
	if stripe != null:
		for k in range(4):
			var x := half.x * (0.34 - float(k) * 0.30)
			var hy := half.y * 0.60 * sqrt(maxf(0.0, 1.0 - pow(x / half.x, 2.0)))
			for sd: float in [-1.0, 1.0]:
				Form.lock(b, body_c + fwd * x, (side * sd - fwd * 0.25).normalized(), hy, 1.5 * s, stripe)
	var harness: Variant = coat.get("harness", null)
	if harness != null:
		# a little vest: pink, bound in black, its clip on her back
		var sh := body_c + fwd * half.x * 0.42
		var hy := half.y * 0.95
		for pass_i in range(2):
			var g := 0.5 * s if pass_i == 0 else 0.0
			var c: Color = Form.INK if pass_i == 0 else harness
			b.polygon(PackedVector2Array([sh + side * (hy + g) + fwd * (1.0 * s + g), sh + fwd * (1.7 * s + g), sh - side * (hy + g) + fwd * (1.0 * s + g),
				sh - side * (hy + g) - fwd * (1.2 * s + g), sh - side * 1.6 * s - fwd * (3.2 * s + g), sh + side * 1.6 * s - fwd * (3.2 * s + g),
				sh + side * (hy + g) - fwd * (1.2 * s + g)]), c)
		b.circle(sh - fwd * 1.6 * s, 0.9 * s, Color(0.85, 0.85, 0.82))
	# the ears first, so the skull sits over their bases: tall, a little apart
	var cap: Variant = smoke if smoke != null else patch
	var ear_col: Color = cap if cap != null else base
	for sd: float in [-1.0, 1.0]:
		var e0 := head_c + fwd * 1.3 * s + side * sd * hr * 0.62
		var e1 := head_c - fwd * 2.9 * s + side * sd * hr * 0.42
		var tip := head_c + side * sd * (hr + 2.7 * s) * (1.0 - arch * 0.15) - fwd * (1.9 + arch * 1.8) * s
		var col := ear_col
		if smoke != null and sd > 0.0:
			col = (patch as Color)
		b.polygon(PackedVector2Array([e0 + fwd * 0.7 * s, tip + (tip - head_c).normalized() * 0.9 * s, e1 - fwd * 0.7 * s]), Form.INK)
		b.polygon(PackedVector2Array([e0, tip, e1]), col)
		b.polygon(PackedVector2Array([e0.lerp(e1, 0.22), e0.lerp(e1, 0.5).lerp(tip, 0.78), e0.lerp(e1, 0.72)]), Color(0.93, 0.66, 0.64))
	# the skull, cheeks and a short white muzzle
	var hrows := Form.smooth([
		[head_c - fwd * hr, 0.4 * s, base, under],
		[head_c - fwd * hr * 0.72, hr * 0.68, base, under],
		[head_c - fwd * hr * 0.1, hr * 1.02, base, under],
		[head_c + fwd * hr * 0.42, hr * 0.86, base, under],
		[head_c + fwd * hr * 0.82, hr * 0.50, coat.get("muzzle", base), under],
		[head_c + fwd * hr * 1.06, hr * 0.18, coat.get("muzzle", base), under]])
	Form.outline(b, hrows, 0.75 * s)
	Form.tube(b, hrows, 0.10, 0.30)
	if cap != null:
		if smoke != null:
			# the cap: smoke one side, smoke and ginger the other, a white and
			# peach blaze up the middle
			_spot(b, head_c - fwd * hr * 0.32 - side * hr * 0.48, hr * 0.56, hr * 0.42, fwd, smoke)
			_spot(b, head_c - fwd * hr * 0.38 + side * hr * 0.46, hr * 0.46, hr * 0.38, fwd, smoke)
			_spot(b, head_c + fwd * hr * 0.02 + side * hr * 0.60, hr * 0.34, hr * 0.26, fwd, patch)
			_spot(b, head_c - fwd * hr * 0.36, hr * 0.50, hr * 0.13, fwd, coat.get("blaze", base))
		else:
			_spot(b, head_c - fwd * hr * 0.34, hr * 0.56, hr * 0.80, fwd, cap)
		if stripe != null:
			for k in [-1.0, 0.0, 1.0]:
				Form.lock(b, head_c + fwd * hr * 0.05 + side * k * hr * 0.26, -fwd, hr * 0.7, 0.9 * s, stripe)
	for sd: float in [-1.0, 1.0]:
		for w: float in [-0.3, 0.1]:
			var wr := head_c + fwd * hr * 0.72 + side * sd * hr * 0.36
			b.line(wr, wr + (side * sd + fwd * w).normalized() * 4.6 * s, Color(1, 1, 1, 0.55), 0.35 * s)
	b.circle(head_c + fwd * hr * 1.02, 0.72 * s, Color(0.90, 0.52, 0.56))
	var eye: Color = coat.get("eyes", Color(0.85, 0.85, 0.35))
	var er := (1.35 if alert else 1.2) * s
	for sd: float in [-1.0, 1.0]:
		var ep := head_c + fwd * hr * 0.36 + side * sd * hr * 0.46
		b.circle(ep, er + 0.4 * s, Form.INK)
		b.circle(ep, er, eye)
		b.capsule(ep - fwd * er * 0.35, ep + fwd * er * 0.35, (0.62 if alert else 0.34) * s, Color(0.05, 0.04, 0.05))
		b.circle(ep + Form.LIGHT * er * 0.42, 0.30 * s, Color.WHITE)


# a marking on her coat: an oval with a soft edge, under the same light
static func _spot(b: ShapeBatch, at: Vector2, rx: float, ry: float, fwd: Vector2, col: Color) -> void:
	b.polygon(Clay.ellipse_pts(at, Vector2(rx, ry), fwd, 12), Color(col, 0.45))
	b.polygon(Clay.ellipse_pts(at, Vector2(rx, ry) * 0.82, fwd, 12), col)
