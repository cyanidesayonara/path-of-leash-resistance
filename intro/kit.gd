class_name IntroKit
extends RefCounted

# Helpers the intro scenes share: placing a puppet (position, scale, which way
# it faces, squash and stretch), a leash between two points that sags when
# slack and goes straight when taut, speed lines, dust puffs, a "..." bubble.

const INK := Color(0.05, 0.04, 0.06)
const LEASH := Color(0.70, 0.16, 0.20)


# a shadow on a floor that stops at `end`, cut off there
static func _shade(c: CanvasItem, at: Vector2, half: Vector2, dark: float, end: float) -> void:
	var pts := MillieSide.ellipse(at, half)
	if at.x - half.x >= end - 1.0:
		return
	if at.x + half.x > end:
		for i in range(pts.size()):
			pts[i].x = minf(pts[i].x, end)
		pts = Geometry2D.convex_hull(pts)
		pts.remove_at(pts.size() - 1)
	c.draw_colored_polygon(pts, Color(0.15, 0.12, 0.10, dark))


# Millie at pos (her feet), facing +1 right or -1 left. Returns where her
# collar ring and her mouth are on screen. `ground` is the floor's y: her
# shadow stays on it when she jumps, smaller and fainter the higher she is.
# Without it there is no floor under her and no shadow; where the floor stops
# short, `floor_end` in the pose is the x it stops at.
static func millie(c: CanvasItem, pos: Vector2, s: float, face: float, sq: Vector2, pose: Dictionary, ground := INF) -> Dictionary:
	pose = pose.duplicate()
	pose["no_shadow"] = true
	pose["_face"] = face
	if not pose.has("breed"):
		var g: Node = c.get_node_or_null("/root/Game")
		if g != null and g.get("dog") != null:
			pose["breed"] = str(g.dog)
	var bid := MillieSide.breed_id_of(pose.get("breed", ""))
	s *= MillieSide.breed_scale(bid)
	if ground != INF:
		var k := clampf(1.0 - maxf(0.0, ground - pos.y) / 160.0, 0.35, 1.0)
		_shade(c, Vector2(pos.x + 4.0 * s, ground + 2.0 * s), Vector2(62.0 * k, 7.0) * s, 0.28 * k, pose.get("floor_end", INF))
	var xs := Vector2(face * s * sq.x, s * sq.y)
	c.draw_set_transform(pos, 0.0, xs)
	var ring_l: Vector2 = MillieSide.draw(c, Vector2.ZERO, 1.0, pose, "hybrid")
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var p := MillieSide.anchors(pose)
	var mouth_l: Vector2 = p["_muzzle"] + Vector2(6, 6)
	return {"ring": pos + ring_l * xs, "mouth": pos + mouth_l * xs}


# where Millie's collar ring and mouth will be for this pose, without drawing
# her (so the leash can be drawn behind her)
static func millie_points(pos: Vector2, s: float, face: float, sq: Vector2, pose: Dictionary) -> Dictionary:
	pose = pose.duplicate()
	if not pose.has("breed"):
		var g: Node = Engine.get_main_loop().root.get_node_or_null("Game") if Engine.get_main_loop() != null else null
		if g != null and g.get("dog") != null:
			pose["breed"] = str(g.dog)
	var bid := MillieSide.breed_id_of(pose.get("breed", ""))
	s *= MillieSide.breed_scale(bid)
	var xs := Vector2(face * s * sq.x, s * sq.y)
	var p := MillieSide.anchors(pose)
	var ring_l: Vector2 = p["_neck"] + Vector2(-8, 6)
	var mouth_l: Vector2 = p["_muzzle"] + Vector2(6, 6)
	return {"ring": pos + ring_l * xs, "mouth": pos + mouth_l * xs}


# your human at pos (their feet). Returns the leash hand on screen. `ground`
# puts their shadow on the floor (none if not given). A pose without its own
# colours is your human: drawn in the player's look (Game.human_look), as
# the walk draws them; passers-by bring their own.
static func human(c: CanvasItem, pos: Vector2, s: float, face: float, sq: Vector2, pose: Dictionary, rot := 0.0,
		ground := INF) -> Vector2:
	pose = dressed(c, pose)
	if ground != INF:
		var lift := maxf(0.0, ground - pos.y)
		var k := clampf(1.0 - lift / 220.0, 0.3, 1.0)
		var w := 46.0 if pose.get("sit", 0.0) < 0.5 else 30.0
		_shade(c, Vector2(pos.x + 6.0 * s, ground + 2.0 * s), Vector2(w * k, 7.0) * s, 0.26 * k, pose.get("floor_end", INF))
	var xs := Vector2(face * s * sq.x, s * sq.y)
	c.draw_set_transform(pos, rot, xs)
	var hand_l: Vector2 = HumanSide.draw(c, pose)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return pos + (hand_l * xs).rotated(rot)


# the pose as drawn: one without its own colours gets your human's look
# (Game.human_look); one with them (a passer-by) is left as it is
static func dressed(c: CanvasItem, pose: Dictionary) -> Dictionary:
	if pose.has("shirt"):
		return pose
	var g: Node = c.get_node_or_null("/root/Game")
	if g == null or g.get("human_look") == null:
		return pose
	var out := pose.duplicate()
	var look: Dictionary = g.human_look
	for k in ["skin", "shirt", "trousers", "hair", "shoe", "hair_style"]:
		if look.has(k):
			out[k] = look[k]
	out["lashes"] = bool(look.get("her", false))
	return out


# THE LEASH AS ROPE: a little verlet rope, so it swings, drags and drapes
# instead of hanging rigid. End a is always held; end b is held or free (then
# it falls and lies on the floor). It is laid once, when the scene starts (or
# time goes backwards), and settled before the first frame so it begins at
# rest; after that its ends simply move, so it never jumps. Well damped, with
# a bending stiffness (every other point kept apart) so it does not wobble or
# fold into zigzags.
const ROPE_N := 24
const ROPE_DAMP := 0.93
const ROPE_ITER := 30
static var rope_p := PackedVector2Array()
static var rope_q := PackedVector2Array()
static var rope_t := -1.0


# `count` steps in a row. The rope is worked on in local arrays and handed back
# at the end: read and written in the statics, settling it took 100 ms of the
# opening film's first frame and of every results card's.
static func _rope_steps(count: int, a: Vector2, b: Vector2, b_held: bool, seg: float, floor_y: float, dt: float, iters := ROPE_ITER) -> void:
	var p := rope_p
	var q := rope_q
	rope_p = PackedVector2Array()
	rope_q = PackedVector2Array()
	var fall := Vector2(0, 1500.0) * dt * dt
	var bend := seg * 1.65
	var last := ROPE_N - 1
	for _s in range(count):
		for i in range(ROPE_N):
			var cur := p[i]
			var vel := (cur - q[i]) * ROPE_DAMP
			q[i] = cur
			p[i] = cur + vel + fall
		for _it in range(iters):
			# links keep their length: `here` is point i as the link before left it
			var here := p[0]
			for i in range(last):
				var next := p[i + 1]
				var d := next - here
				var l := d.length()
				if l >= 0.0001:
					var corr := d * (1.0 - seg / l) * 0.5
					p[i] = here + corr
					next -= corr
				else:
					p[i] = here
				here = next
			p[last] = here
			# bending: two links apart stay at least 1.65 links apart, enough to
			# stop it folding into zigzags but slack enough to drape and lie down
			for i in range(ROPE_N - 2):
				var d2 := p[i + 2] - p[i]
				var l2 := d2.length()
				if l2 < bend and l2 > 0.0001:
					var corr2 := d2 * (1.0 - bend / l2) * 0.35
					p[i] += corr2
					p[i + 2] -= corr2
			for i in range(ROPE_N):
				var at := p[i]
				if at.y > floor_y:
					p[i] = Vector2(at.x, floor_y)
					q[i] = Vector2(lerpf(q[i].x, at.x, 0.5), floor_y)
			p[0] = a
			if b_held:
				p[last] = b
	rope_p = p
	rope_q = q


static func rope(c: CanvasItem, t: float, a: Vector2, b: Vector2, b_held: bool, length: float, floor_y: float, w := 4.0) -> void:
	var seg := length / float(ROPE_N - 1)
	var dt := 1.0 / 240.0
	if rope_t < 0.0 or t < rope_t or rope_p.size() != ROPE_N:
		rope_p.resize(ROPE_N)
		rope_q.resize(ROPE_N)
		var sag := maxf(0.0, (length - a.distance_to(b)) * 0.5)
		for i in range(ROPE_N):
			var f := float(i) / float(ROPE_N - 1)
			var p := a.lerp(b, f) + Vector2(0, sin(f * PI) * sag)
			p.y = minf(p.y, floor_y)
			rope_p[i] = p
			rope_q[i] = p
		# settle it before anyone sees it: dropped in coarse steps, which fall
		# four times as far each, then brought to rest in the fine ones it is
		# played with. 480 fine ones came to the same rest in 100 ms.
		_rope_steps(100, a, b, b_held, seg, floor_y, dt * 2.0, 10)
		for i in range(ROPE_N):
			rope_q[i] = rope_p[i]
		_rope_steps(60, a, b, b_held, seg, floor_y, dt)
		for i in range(ROPE_N):
			rope_q[i] = rope_p[i]
		rope_t = t
	var steps := clampi(int(ceil((t - rope_t) / dt)), 0, 480)
	_rope_steps(steps, a, b, b_held, seg, floor_y, dt)
	rope_t = t
	# drawn through a Catmull-Rom curve, four points to a link, so it is a
	# smooth line and not a chain of straight segments
	var sm := PackedVector2Array()
	for i in range(ROPE_N - 1):
		var p0 := rope_p[maxi(i - 1, 0)]
		var p1 := rope_p[i]
		var p2 := rope_p[i + 1]
		var p3 := rope_p[mini(i + 2, ROPE_N - 1)]
		for k in range(4):
			var u := float(k) / 4.0
			var u2 := u * u
			var u3 := u2 * u
			sm.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3))
	sm.append(rope_p[ROPE_N - 1])
	c.draw_polyline(sm, INK, w + 3.0)
	c.draw_polyline(sm, LEASH, w)
	# the handle loop at the end
	c.draw_arc(rope_p[ROPE_N - 1] + Vector2(0, 6), 9.0, 0, TAU, 28, INK, 5.5)
	c.draw_arc(rope_p[ROPE_N - 1] + Vector2(0, 6), 9.0, 0, TAU, 28, LEASH, 3.0)


# a soft curl of breath (the sigh): no outline, rising and fading
static func breath(c: CanvasItem, at: Vector2, f: float, face := 1.0) -> void:
	if f <= 0.0 or f >= 1.0:
		return
	var a := 0.8 * (1.0 - f)
	var dx := signf(face)
	for k in range(3):
		var p := at + Vector2((30.0 * f + float(k) * 16.0) * dx, -50.0 * f - float(k) * 12.0 + sin(f * 6.0 + float(k)) * 6.0)
		c.draw_colored_polygon(cloud_shape(p, (10.0 + float(k) * 4.0) * (0.6 + f * 0.7), f + float(k)), Color(1, 1, 1, a * 0.75))


# a leash from a to b: `slack` is how far it sags in the middle (0 is taut)
static func leash(c: CanvasItem, a: Vector2, b: Vector2, slack: float, w := 4.0) -> void:
	var pts := PackedVector2Array()
	for i in range(17):
		var f := float(i) / 16.0
		pts.append(a.lerp(b, f) + Vector2(0, sin(f * PI) * slack))
	c.draw_polyline(pts, INK, w + 3.0)
	c.draw_polyline(pts, LEASH, w)


# A leash from a to b with a length of its own: it hangs as low as its slack
# lets it, lies along the floor when there is more than that, and is straight
# only when they are as far apart as it goes.
static func strap(c: CanvasItem, a: Vector2, b: Vector2, length: float, floor_y: float, w := 4.0) -> void:
	var d := a.distance_to(b)
	var sag := sqrt(maxf(0.0, 0.375 * length * (length - d)))
	var pts := PackedVector2Array()
	for i in range(29):
		var f := float(i) / 28.0
		var p := a.lerp(b, f) + Vector2(0, 4.0 * f * (1.0 - f) * sag)
		# down onto the floor in a curve, not a corner
		var over := p.y - (floor_y - 26.0)
		if over > 0.0:
			p.y = floor_y - 26.0 + 25.0 * (1.0 - exp(-over / 25.0))
		pts.append(p)
	c.draw_polyline(pts, INK, w + 3.0, true)
	c.draw_polyline(pts, LEASH, w, true)


# streaks behind something moving fast in direction dir: thin, tapering off
static func speed_lines(c: CanvasItem, at: Vector2, dir: Vector2, length: float, n := 4, a := 0.8) -> void:
	var nrm := dir.orthogonal()
	for i in range(n):
		var off := nrm * (float(i) - float(n - 1) * 0.5) * 18.0
		var back := -dir * (30.0 + float(i % 2) * 22.0)
		var p0 := at + off + back
		for k in range(4):
			var f0 := float(k) / 4.0
			var f1 := float(k + 1) / 4.0
			c.draw_line(p0 - dir * length * f0, p0 - dir * length * f1, Color(INK, a * (1.0 - f0)), 2.5 - f0 * 1.5)


# a puff of dust, `a` going from 1 to 0 as it is spent: a scalloped cloud lit
# from the upper left, that swells and then breaks up small
static func puff(c: CanvasItem, at: Vector2, r: float, a := 1.0, col := Color(0.91, 0.87, 0.81)) -> void:
	if a <= 0.0 or r <= 0.0:
		return
	var grow := r * (0.75 + 0.75 * sin(minf(1.0, (1.0 - a) * 1.25 + 0.12) * PI * 0.62))
	var alpha := minf(1.0, a * 1.8)
	var turn := at.x * 0.013 + (1.0 - a) * 0.5
	c.draw_colored_polygon(cloud_shape(at, grow, turn), Color(col.darkened(0.22).lerp(Color(0.45, 0.38, 0.55), 0.10), 0.72 * alpha))
	c.draw_colored_polygon(cloud_shape(at + Vector2(-0.10, -0.14) * grow, grow * 0.84, turn), Color(col, 0.85 * alpha))
	c.draw_colored_polygon(cloud_shape(at + Vector2(-0.24, -0.32) * grow, grow * 0.48, turn + 0.4), Color(col.lightened(0.55), 0.8 * alpha))


static func cloud_shape(at: Vector2, r: float, turn: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(36):
		var f := float(i) / 36.0
		var lobe := absf(sin(f * PI * 6.0))
		pts.append(at + Vector2.from_angle(f * TAU + turn) * r * (0.80 + 0.22 * pow(lobe, 0.6)) * Vector2(1.0, 0.9))
	return pts


# A vertical gradient filling r, `top` at its top edge to `bottom` at its
# bottom: one quad whose corner colours the GPU blends, so a sky or a backdrop
# has no steps.
static func vgrad(c: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	c.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


static func rrect(r: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for k in range(4):
		for i in range(7):
			var a := -PI * 0.5 + float(k) * PI * 0.5 + float(i) / 6.0 * PI * 0.5
			pts.append(cs[k] + Vector2.from_angle(a) * rad)
	return pts


# a filled shape with the intro's outline round it
static func box(c: CanvasItem, r: Rect2, rad: float, col: Color, w := 3.0) -> void:
	c.draw_colored_polygon(rrect(r.grow(w), rad + w), INK)
	c.draw_colored_polygon(rrect(r, rad), col)


static func dots(c: CanvasItem, at: Vector2, t: float) -> void:
	# a "..." speech bubble with its tail, the dots arriving one by one
	var r := Rect2(at - Vector2(46, 28), Vector2(92, 52))
	var tail := PackedVector2Array([r.position + Vector2(18, 48), r.position + Vector2(40, 48), r.position + Vector2(10, 74)])
	c.draw_colored_polygon(rrect(r.grow(3.0), 23.0), INK)
	c.draw_line(tail[0], tail[2], INK, 7.0)
	c.draw_line(tail[1], tail[2], INK, 7.0)
	c.draw_colored_polygon(tail, Color(0.99, 0.97, 0.92))
	c.draw_colored_polygon(rrect(r, 20.0), Color(0.99, 0.97, 0.92))
	for i in range(3):
		if t > float(i) * 0.25:
			c.draw_circle(r.get_center() + Vector2(-20.0 + float(i) * 20.0, 0), 5.0, INK)


static func fade(c: CanvasItem, a: float, col := Color.BLACK, size := Vector2(1280, 720)) -> void:
	if a > 0.0:
		var _ml := Engine.get_main_loop()
		var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
		if _gm != null and not bool(_gm.flashes) and col.get_luminance() > 0.6:
			col = Color(0.06, 0.07, 0.14)
		# far past the frame: scenes move a camera, and a fade covers the screen
		c.draw_rect(Rect2(-3000, -3000, 7280, 6720), Color(col, clampf(a, 0.0, 1.0)))
