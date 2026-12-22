extends RefCounted

# The shapes that things are made of, seen from above, in the same outline and
# under the same light as the people and animals (entities/form.gd): boxes,
# sticks, balls, tubs, sheets of paper. What people hold
# (entities/challenger_cast.gd) and what they drop (entities/junk_art.gd) are
# built from these. Drawing only, into the caller's one batch.

const Form := preload("res://entities/form.gd")
const SHADE := Color(0.05, 0.04, 0.06, 0.24)


# an oval's outline, `half.x` along `fwd`
static func oval(c: Vector2, half: Vector2, fwd: Vector2, n := 14) -> PackedVector2Array:
	var sd := fwd.orthogonal()
	var pts := PackedVector2Array()
	pts.resize(n)
	for k in range(n):
		var a := TAU * float(k) / float(n)
		pts[k] = c + fwd * (cos(a) * half.x) + sd * (sin(a) * half.y)
	return pts


static func bar(where: Vector2, sd: Vector2, length: float, depth: float) -> PackedVector2Array:
	var h := sd * (length * 0.5)
	var d := sd.orthogonal() * (depth * 0.5)
	return PackedVector2Array([where - h - d, where + h - d, where + h + d, where - h + d])


# a flat piece with an ink line round it, its corners toward the light paler
static func card(b: ShapeBatch, pts: PackedVector2Array, col: Color, ink := 0.8) -> void:
	if ink > 0.0:
		for grown: PackedVector2Array in Geometry2D.offset_polygon(pts, ink):
			b.polygon(grown, Color(Form.INK, col.a))
	var mid := Vector2.ZERO
	for q: Vector2 in pts:
		mid += q
	mid /= float(pts.size())
	var cols := PackedColorArray()
	for q: Vector2 in pts:
		var lit := (q - mid).normalized().dot(Form.LIGHT)
		cols.append(col.lightened(lit * 0.12) if lit > 0.0 else col.darkened(-lit * 0.20))
	b.shaded(pts, cols)


# a box from above: its shadow, the ink, the top, and an edge that catches
# the light on two sides and loses it on the others
static func box(b: ShapeBatch, where: Vector2, sd: Vector2, length: float, depth: float, col: Color, edge := 1.2, drop := 1.0) -> void:
	if drop > 0.0:
		b.polygon(bar(where + Vector2(1.4, 2.0) * drop, sd, length + 1.6, depth + 1.6), SHADE)
	b.polygon(bar(where, sd, length + 1.7, depth + 1.7), Form.INK)
	var o := bar(where, sd, length, depth)
	var i := bar(where, sd, length - edge * 2.0, depth - edge * 2.0)
	for k in range(4):
		var n := (k + 1) % 4
		var lit := ((o[k] + o[n]) * 0.5 - where).normalized().dot(Form.LIGHT)
		b.quad(o[k], o[n], i[n], i[k], col.lightened(0.24 * lit) if lit > 0.0 else col.darkened(-0.42 * lit))
	card(b, i, col, 0.0)


# planks side by side on a dark frame: `n` of them, running along `sd`
static func planks(b: ShapeBatch, where: Vector2, sd: Vector2, length: float, depth: float, col: Color, n: int, gap := 1.0) -> void:
	box(b, where, sd, length, depth, col.darkened(0.55), 0.6)
	var fwd := sd.orthogonal()
	var each := (depth - gap) / float(n)
	for k in range(n):
		var q := where + fwd * ((float(k) + 0.5) * each - (depth - gap) * 0.5)
		var tone := col.darkened(0.07 * float(k % 2))
		card(b, bar(q, sd, length - 1.0, each - gap), tone, 0.0)
		b.line(q - sd * length * 0.36, q + sd * length * (0.08 + 0.2 * float(k % 2)), tone.darkened(0.14), 0.5)


# a stick, a handle, a pole: round, inked
static func rod(b: ShapeBatch, from: Vector2, to: Vector2, w: float, col: Color, ink := 0.7) -> void:
	b.capsule(from, to, w * 0.5 + ink, Form.INK)
	b.capsule(from, to, w * 0.5, col.darkened(0.12))
	var off := (to - from).orthogonal().normalized()
	if off.dot(Form.LIGHT) < 0.0:
		off = -off
	b.line(from + off * w * 0.18, to + off * w * 0.18, col.lightened(0.22), w * 0.36)


# anything round: a ball, a pan, a pot's lid
static func ball(b: ShapeBatch, where: Vector2, r: float, col: Color, gloss := 0.18, ink := 0.8) -> void:
	if ink > 0.0:
		b.circle(where, r + ink, Form.INK)
	Form.lump(b, where, Vector2(r, r), Vector2.UP, col, col.darkened(0.08), gloss, 0.42)


# something open at the top: a rim and what is down in it
static func tub(b: ShapeBatch, where: Vector2, r: float, rim: Color, inside: Color, wall := 1.6) -> void:
	b.circle(where + Vector2(1.2, 1.8), r + 0.8, SHADE)
	b.circle(where, r + 0.8, Form.INK)
	Form.lump(b, where, Vector2(r, r), Vector2.UP, rim, rim, 0.26, 0.30)
	b.circle(where, r - wall, inside.darkened(0.35))
	b.circle(where + Vector2(0.4, 0.6), r - wall - 0.7, inside)


# a disc lying flat: a drum skin, a table, a wheel
static func plate(b: ShapeBatch, where: Vector2, r: float, rim: Color, top: Color, wall := 1.8) -> void:
	b.circle(where + Vector2(1.4, 2.2), r + 0.8, SHADE)
	b.circle(where, r + 0.8, Form.INK)
	Form.lump(b, where, Vector2(r, r), Vector2.UP, rim, rim, 0.24, 0.34)
	b.circle(where, r - wall, top)
	b.arc(where, r - wall - 0.5, PI + 0.2, PI * 1.5 + 0.5, 10, top.lightened(0.3), 0.8)


# a balloon on the end of its string
static func balloon(b: ShapeBatch, where: Vector2, r: float, col: Color, from: Vector2) -> void:
	b.line(from, where, Color(0.96, 0.96, 0.94, 0.6), 0.8)
	var down := (from - where).normalized()
	b.circle(where + down * (r + 0.6), 1.5, Form.INK)
	b.circle(where + down * (r + 0.4), 0.9, col.darkened(0.2))
	b.circle(where, r + 0.8, Form.INK)
	Form.lump(b, where, Vector2(r, r), Vector2.UP, col, col.darkened(0.12), 0.26, 0.40)
	b.polygon(oval(where + Form.LIGHT * r * 0.46, Vector2(r * 0.14, r * 0.26), Form.LIGHT, 10), Color(1, 1, 1, 0.75))


# A rounded length of something: a loaf, a bottle, a sausage. `rows` are
# [how far along, radius] from `at` along `ax`
static func turned(b: ShapeBatch, at: Vector2, ax: Vector2, rows: Array, col: Color, gloss := 0.18, ink := 0.8, steps := 2) -> void:
	var keys: Array = []
	var rim := col.darkened(0.08)
	for r: Array in rows:
		keys.append([at + ax * float(r[0]), float(r[1]), col, rim])
	var form := Form.smooth(keys, steps)
	# round both ends over, or they stop like a sawn log
	for e: int in [0, 1]:
		var row: Array = form[0] if e == 0 else form[-1]
		var r := float(row[1])
		if r < 1.2:
			continue
		var out := -ax if e == 0 else ax
		for q: Array in [[0.30, 0.86], [0.52, 0.50]]:
			var cap := [(row[0] as Vector2) + out * r * float(q[0]), r * float(q[1]), col, rim]
			if e == 0:
				form.push_front(cap)
			else:
				form.push_back(cap)
	if ink > 0.0:
		Form.outline(b, form, ink)
	Form.tube(b, form, gloss, 0.42)


# a crumpled sheet: torn round the edge, its creases catching the light. `key`
# picks which crumple.
static func paper(b: ShapeBatch, at: Vector2, half: Vector2, ax: Vector2, col: Color, key := 0, ink := 0.7) -> void:
	var sd := ax.orthogonal()
	var n := 9
	var pts := PackedVector2Array()
	for k in range(n):
		var a := TAU * float(k) / float(n) + 0.35
		var h := 0.78 + 0.30 * _h(float(k) + float(key) * 3.7)
		pts.append(at + ax * cos(a) * half.x * h + sd * sin(a) * half.y * h)
	for grown: PackedVector2Array in Geometry2D.offset_polygon(pts, ink):
		b.polygon(grown, Form.INK)
	# each fold of it tilts its own way
	var mid := at + ax * half.x * 0.16 - sd * half.y * 0.12
	for k in range(n):
		var p0 := pts[k]
		var p1 := pts[(k + 1) % n]
		var tilt := ((p0 + p1) * 0.5 - mid).normalized().dot(Form.LIGHT) * (0.5 if k % 2 == 0 else -0.35) + (_h(float(k) * 2.3 + float(key)) - 0.5) * 0.5
		var c := col.lightened(tilt * 0.5) if tilt > 0.0 else col.darkened(-tilt * 0.36)
		b.shaded(PackedVector2Array([p0, p1, mid]), PackedColorArray([c, c, c.lerp(col, 0.5)]))


static func _h(a: float) -> float:
	var x := sin(a * 12.9898 + 4.1) * 43758.5453
	return x - floorf(x)


# a flowerpot: the clay rim, its leaves all round, the bloom in the middle
static func potted(b: ShapeBatch, at: Vector2, r: float, clay: Color, leaf: Color, bloom: Color) -> void:
	tub(b, at, r, clay, Color(0.26, 0.18, 0.13), r * 0.22)
	for k in range(6):
		var d := Vector2.from_angle(TAU * float(k) / 6.0 + 0.3)
		b.polygon(oval(at + d * r * 0.62, Vector2(r * 0.52 + 0.6, r * 0.32 + 0.6), d, 8), Form.INK)
	for k in range(6):
		var d := Vector2.from_angle(TAU * float(k) / 6.0 + 0.3)
		b.polygon(oval(at + d * r * 0.62, Vector2(r * 0.52, r * 0.32), d, 8), leaf.lightened(0.14 * maxf(0.0, d.dot(Form.LIGHT))).darkened(0.2 * maxf(0.0, -d.dot(Form.LIGHT))))
	for k in range(3):
		ball(b, at + Vector2.from_angle(TAU * float(k) / 3.0 + 0.9) * r * 0.24, r * 0.27, bloom, 0.2, 0.5)


# a suitcase lying flat, seen from above: its shell, two ribs and a handle
static func suitcase(b: ShapeBatch, at: Vector2, sd: Vector2, length: float, depth: float, col: Color) -> void:
	box(b, at, sd, length, depth, col, 1.6, 1.0)
	var f := sd.orthogonal()
	for x: float in [-0.24, 0.24]:
		b.line(at + sd * length * x - f * (depth * 0.5 - 1.8), at + sd * length * x + f * (depth * 0.5 - 1.8), col.darkened(0.22), 1.2)
	b.line(at + sd * -3.0, at + sd * 3.0, Color(0.13, 0.12, 0.14), 2.0)
