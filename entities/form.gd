extends RefCounted

# Rounded forms for the animals seen from above: a body, a leg, a tail or a
# head is a spine with a radius at each point, shaded across its width as if
# it were round, by the light the rest of the walk is under. The colours blend
# on the GPU, so there are no bands, and all of it joins the caller's one
# batch. Drawing only: nothing here reads or changes game state.

# toward the light, and how much of it falls from straight above
const LIGHT := Vector2(-0.6, -0.8)
const SIDE := 0.62
const UP := 0.80
const ACROSS := 7        # points across a form, and across a thin one
const THIN_ACROSS := 5
const THIN_R := 4.0
const THIN_TURNS := 16   # ways a kept drawing of a thin part may face
const INK := Color(0.05, 0.045, 0.06)


# points between points: Catmull-Rom through `keys`, each [position, radius,
# colour, edge colour], `steps` to a span
static func smooth(keys: Array, steps := 3) -> Array:
	var out: Array = []
	for i in range(keys.size() - 1):
		var a: Array = keys[maxi(i - 1, 0)]
		var b: Array = keys[i]
		var c: Array = keys[i + 1]
		var d: Array = keys[mini(i + 2, keys.size() - 1)]
		for s in range(steps):
			var f := float(s) / float(steps)
			out.append([(b[0] as Vector2).cubic_interpolate(c[0], a[0], d[0], f),
				maxf(0.0, cubic_interpolate(float(b[1]), float(c[1]), float(a[1]), float(d[1]), f)),
				b[2] if b[2] == c[2] else (b[2] as Color).lerp(c[2], f), b[3] if b[3] == c[3] else (b[3] as Color).lerp(c[3], f)])
	out.append(keys[-1])
	return out


# rows with their far end closed round, for a tail or anything else that ends in
# the open: a tube is cut square where its rows stop
static func rounded(rows: Array) -> Array:
	var last: Array = rows[-1]
	var r := float(last[1])
	var on: Vector2 = ((last[0] as Vector2) - (rows[-2][0] as Vector2)).normalized()
	var out := rows.duplicate()
	for k: Array in [[0.55, 0.84], [0.88, 0.48], [1.0, 0.05]]:
		out.append([(last[0] as Vector2) + on * r * float(k[0]), r * float(k[1]), last[2], last[3]])
	return out


static func _sides(rows: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(rows.size())
	for i in range(rows.size()):
		var t: Vector2 = (rows[mini(i + 1, rows.size() - 1)][0] as Vector2) - (rows[maxi(i - 1, 0)][0] as Vector2)
		out[i] = t.normalized().orthogonal() if t.length_squared() > 0.0001 else Vector2.RIGHT
	return out


# the form itself. `gloss` is how much its lit side shines, `deep` how dark
# its far side goes.
static func tube(b: ShapeBatch, rows: Array, gloss := 0.16, deep := 0.42) -> void:
	var sd := _sides(rows)
	var widest := 0.0
	for r: Array in rows:
		widest = maxf(widest, r[1])
	var n := THIN_ACROSS if widest < THIN_R else ACROSS
	var xs := _xs5 if n == THIN_ACROSS else _xs7
	var tops := _tops5 if n == THIN_ACROSS else _tops7
	if xs.is_empty():
		for k in range(n):
			var across := sin(PI * (float(k) / float(n - 1) - 0.5))
			xs.append(across)
			tops.append(sqrt(maxf(0.0, 1.0 - across * across)) * UP)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.resize(rows.size() * n)
	cols.resize(rows.size() * n)
	var at_i := 0
	var down := deep / 1.1
	var up := gloss / 0.28
	for i in range(rows.size()):
		var row: Array = rows[i]
		var at: Vector2 = row[0]
		var mid: Color = row[2]
		var edge: Color = row[3]
		var toward := sd[i].dot(LIGHT) * SIDE
		var out: Vector2 = sd[i] * float(row[1])
		var flat := mid == edge
		for k in range(n):
			var x := xs[k]
			var lit := x * toward + tops[k]
			var col := mid if flat else mid.lerp(edge, x * x)
			pts[at_i] = at + out * x
			cols[at_i] = col.lightened(minf((lit - 0.72) * up, gloss)) if lit > 0.72 else col.darkened(minf((0.72 - lit) * down, deep))
			at_i += 1
	b.grid(pts, n, cols)


static var _xs5: Array[float] = []
static var _xs7: Array[float] = []
# how much of the light from above each of them takes
static var _tops5: Array[float] = []
static var _tops7: Array[float] = []


# its outline: the same form `grow` larger, in one colour, to draw under it
static func outline(b: ShapeBatch, rows: Array, grow := 0.9, col := INK) -> void:
	var sd := _sides(rows)
	var pts := PackedVector2Array()
	var n := rows.size()
	for i in range(n):
		var at: Vector2 = rows[i][0]
		if i == 0 or i == n - 1:
			at += ((rows[i][0] as Vector2) - (rows[1 if i == 0 else n - 2][0] as Vector2)).normalized() * grow
		var r: float = float(rows[i][1]) + grow
		pts.append(at - sd[i] * r)
		pts.append(at + sd[i] * r)
	b.ribbon(pts, col)


# a round lump under the same light
static func lump(b: ShapeBatch, at: Vector2, half: Vector2, fwd: Vector2, col: Color, edge: Color, gloss := 0.16, deep := 0.42) -> void:
	var rows: Array = []
	# a bead a few pixels across needs no more slices than its size shows
	var big := maxf(half.x, half.y)
	var n := 4 if big < 2.2 else (6 if big < 4.5 else 8)
	for i in range(n + 1):
		var a := PI * (float(i) / float(n) - 0.5)
		rows.append([at + fwd * (sin(a) * half.x), cos(a) * half.y, col.lerp(edge, pow(sin(a), 4.0)), edge])
	tube(b, rows, gloss, deep)


# a lock of fur: a thin leaf from `root` along `dir`, bent toward `bend`
static func lock(b: ShapeBatch, root: Vector2, dir: Vector2, length: float, w: float, col: Color, bend := 0.0) -> void:
	var sd := dir.orthogonal()
	var mid := root + dir * (length * 0.5) + sd * (bend * 0.35)
	var tip := root + dir * length + sd * bend
	b.quad(root - sd * w * 0.5, mid - sd * w * 0.45, tip, mid + sd * w * 0.45, col)
	b.quad(root - sd * w * 0.5, mid + sd * w * 0.45, root + sd * w * 0.5, root, col)


# a leg from the body to its paw, with a white-toed foot pointing along `fwd`
static func leg(b: ShapeBatch, root: Vector2, paw: Vector2, r0: float, r1: float, fur: Color, foot: Color, paw_r: float, fwd: Vector2) -> void:
	# the pose to the nearest half pixel, so a trot is a handful of drawings
	var to := paw - root
	var x := roundf(to.dot(fwd) * 2.0) * 0.5
	var y := roundf(to.dot(fwd.orthogonal()) * 2.0) * 0.5
	b.rigid(hash([8, x, y, r0, r1, fur, foot, paw_r]), root, fwd, _build_leg.bind(Vector2(x, y), r0, r1, fur, foot, paw_r), true, THIN_TURNS)


static func _build_leg(b: ShapeBatch, fwd: Vector2, to: Vector2, r0: float, r1: float, fur: Color, foot: Color, paw_r: float) -> void:
	var root := Vector2.ZERO
	var paw := fwd * to.x + fwd.orthogonal() * to.y
	var rows := [[root, r0, fur, fur], [root.lerp(paw, 0.5), lerpf(r0, r1, 0.7), fur, fur], [paw, r1, fur, fur]]
	outline(b, rows, 0.7)
	b.circle(paw + fwd * paw_r * 0.25, paw_r + 0.7, INK)
	tube(b, rows, 0.12, 0.4)
	lump(b, paw + fwd * paw_r * 0.25, Vector2(paw_r, paw_r * 0.92), fwd, foot, foot.darkened(0.08), 0.1, 0.3)
	var sd := fwd.orthogonal()
	for s: float in [-0.36, 0.36]:
		var at := paw + fwd * paw_r * 0.85 + sd * (paw_r * s)
		b.line(at, at + fwd * paw_r * 0.42, foot.darkened(0.5), 0.45)


# a big round form, inked: a statue's back, its head, its paw. `ink` 0 leaves
# the outline off, for one volume rolling into another.
static func dome(b: ShapeBatch, at: Vector2, half: Vector2, fwd: Vector2, col: Color, edge: Color, ink := 1.8,
		gloss := 0.2, deep := 0.45) -> void:
	var rows: Array = []
	var n := clampi(int(maxf(half.x, half.y) * 0.5), 8, 18)
	for i in range(n + 1):
		var a := PI * (float(i) / float(n) - 0.5)
		rows.append([at + fwd * (sin(a) * half.x), cos(a) * half.y, col.lerp(edge, pow(sin(a), 4.0)), edge])
	if ink > 0.0:
		outline(b, rows, ink)
	tube(b, rows, gloss, deep)


# a tress of carved or combed hair: a leaf that starts in the colour of what it
# grows from and ends in its own, `side` its shaded edge
static func tress(b: ShapeBatch, root: Vector2, dir: Vector2, length: float, w: float, from: Color, to: Color, bend := 0.0) -> void:
	var sd := dir.orthogonal()
	var mid := root + dir * (length * 0.55) + sd * (bend * 0.35)
	var tip := root + dir * length + sd * bend
	var dark := sd if sd.dot(LIGHT) < 0.0 else -sd
	var mc := from.lerp(to, 0.5)
	b.shaded(PackedVector2Array([root - sd * w * 0.36, mid - sd * w * 0.5, tip, mid + sd * w * 0.5, root + sd * w * 0.36]),
		PackedColorArray([from, mc.lightened(0.07) if dark == sd else mc.darkened(0.16), to, mc.darkened(0.16) if dark == sd else mc.lightened(0.07), from]))
	b.line(mid + dark * w * 0.46, tip, to.darkened(0.34), 1.1)
