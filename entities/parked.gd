extends RefCounted

# What stands parked along a street, seen from above: bikes, Bicing's bikes,
# mopeds, cars, taxis and vans, in the same outline and under the same light as
# the people (entities/form.gd) and as whoever rides past (entities/rider_art.gd).
# Every walk parks these, never its own. `f` is the way the nose points, the
# origin the middle of it. Each looks the same wherever it stands, so it goes
# through ShapeBatch.rigid; none reads the clock.

const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const Shade := preload("res://systems/shade.gd")

const SHADOW := Color(0.05, 0.04, 0.08, 0.22)
const TYRE := Color(0.13, 0.13, 0.15)
const GLASS := Color(0.20, 0.27, 0.35)
const STEEL := Color(0.66, 0.68, 0.70)
const BICING := Color(0.86, 0.16, 0.15)
const LAMP := Color(1.0, 0.96, 0.82)
const TAIL := Color(0.78, 0.13, 0.12)
const FRAMES: Array[Color] = [
	Color(0.20, 0.44, 0.62), Color(0.74, 0.22, 0.20), Color(0.24, 0.46, 0.36),
	Color(0.90, 0.72, 0.24), Color(0.88, 0.88, 0.85), Color(0.22, 0.22, 0.26),
]
const PAINTS: Array[Color] = [
	Color(0.90, 0.89, 0.86), Color(0.68, 0.18, 0.17), Color(0.24, 0.32, 0.46), Color(0.56, 0.58, 0.60),
	Color(0.24, 0.25, 0.28), Color(0.85, 0.72, 0.26), Color(0.32, 0.47, 0.44),
]
enum Kind { HATCH, SALOON, TAXI }


static func _p(f: Vector2, x: float, y := 0.0) -> Vector2:
	return f * x - f.orthogonal() * y


# --- on two wheels -------------------------------------------------------------

# A bike 44 long. `narrow` turns the bars a little, for one in a tight row.
static func bike(b: ShapeBatch, at: Vector2, f: Vector2, frame: Color, basket := false, narrow := false) -> void:
	_cast(b, at + Shade.light * 5.0, f, Vector2(21.0, 3.2))
	b.rigid(hash(["parked bike", frame, basket, narrow]), at, f, _build_bike.bind(frame, basket, narrow), true)


static func _build_bike(b: ShapeBatch, f: Vector2, frame: Color, basket: bool, narrow: bool) -> void:
	for x: float in [-13.0, 13.0]:
		Things.rod(b, _p(f, x - 7.6), _p(f, x + 7.6), 3.0, TYRE, 0.8)
	# mudguard, tube, chain side
	Things.rod(b, _p(f, -17.0), _p(f, -9.0), 2.2, frame.darkened(0.15), 0.5)
	Things.rod(b, _p(f, -9.0), _p(f, 11.0), 3.0, frame)
	b.line(_p(f, -10.0, 2.2), _p(f, 0.0, 2.2), Form.INK, 1.2)
	b.circle(_p(f, 0.0, 2.2), 2.0, STEEL.darkened(0.25))
	# a pedal each side
	for s: float in [-1.0, 1.0]:
		Things.box(b, _p(f, s * 2.6, s * 4.4), -f.orthogonal(), 3.0, 2.0, TYRE, 0.4, 0.0)
	if basket:
		Things.box(b, _p(f, 17.0), -f.orthogonal(), 9.0, 7.0, Color(0.70, 0.52, 0.30), 1.2, 0.0)
		for k in range(3):
			b.line(_p(f, 15.0 + float(k) * 2.0, -3.2), _p(f, 15.0 + float(k) * 2.0, 3.2), Color(0.46, 0.32, 0.18), 0.7)
	_bars(b, f, 11.0, 7.0 if narrow else 9.0, 1.5 if narrow else 3.0)
	_seat(b, f, -7.0)


# Bicing's: red, thick through the step, a white guard over the back wheel and
# the carrier in front of the bars
static func bicing(b: ShapeBatch, at: Vector2, f: Vector2) -> void:
	_cast(b, at + Shade.light * 5.0, f, Vector2(21.0, 3.8))
	b.rigid(hash("bicing bike"), at, f, _build_bicing, true)


static func _build_bicing(b: ShapeBatch, f: Vector2) -> void:
	for x: float in [-13.0, 13.0]:
		Things.rod(b, _p(f, x - 7.2), _p(f, x + 7.2), 3.4, TYRE, 0.8)
	Things.turned(b, _p(f, -14.0), f, [[-5.0, 2.4], [4.0, 2.8]], Color(0.94, 0.94, 0.92), 0.2, 0.7)
	Things.rod(b, _p(f, -9.0), _p(f, 11.0), 4.4, BICING)
	for s: float in [-1.0, 1.0]:
		Things.box(b, _p(f, s * 2.6, s * 4.6), -f.orthogonal(), 3.0, 2.2, TYRE, 0.4, 0.0)
	Things.box(b, _p(f, 16.6), -f.orthogonal(), 8.0, 6.4, BICING.darkened(0.1), 1.0, 0.0)
	b.rect(Rect2(_p(f, 16.4) - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), Color(0.96, 0.96, 0.94))
	_bars(b, f, 10.6, 7.2, 2.0)
	_seat(b, f, -7.0)


# A moped, 44 long: leg shield, seat, sometimes a top box or a helmet left on it
static func moped(b: ShapeBatch, at: Vector2, f: Vector2, col: Color, extra := 0) -> void:
	_cast(b, at + Shade.light * 6.0, f, Vector2(20.0, 6.0))
	b.rigid(hash(["parked moped", col, extra]), at, f, _build_moped.bind(col, extra), true)


static func _build_moped(b: ShapeBatch, f: Vector2, col: Color, extra: int) -> void:
	for x: float in [-13.5, 15.5]:
		Things.rod(b, _p(f, x - 4.6), _p(f, x + 4.6), 4.6, TYRE, 0.8)
	b.capsule(_p(f, -17.0, 4.6), _p(f, -9.0, 4.6), 1.8, Form.INK)
	b.capsule(_p(f, -17.0, 4.6), _p(f, -9.0, 4.6), 1.1, STEEL)
	# the tail and the floor, then the shield and the nose over the front wheel
	Things.box(b, _p(f, 1.5), -f.orthogonal(), 9.0, 11.0, Color(0.27, 0.27, 0.29), 0.8, 0.0)
	Things.turned(b, _p(f, -10.0), f, [[-7.0, 3.2], [-2.0, 5.6], [5.0, 5.4]], col, 0.26)
	Things.turned(b, _p(f, 12.0), f, [[-4.0, 6.4], [0.0, 5.6], [5.0, 2.8]], col, 0.28)
	Things.turned(b, _p(f, -8.0), f, [[-5.0, 3.0], [0.0, 3.8], [5.0, 3.0]], Color(0.20, 0.17, 0.17), 0.24, 0.6)
	_bars(b, f, 9.0, 9.0, 2.0)
	b.circle(_p(f, 13.0), 2.0, Form.INK)
	b.circle(_p(f, 13.0), 1.4, LAMP)
	b.circle(_p(f, -17.4), 1.3, TAIL)
	if extra == 1:
		Things.box(b, _p(f, -16.0), -f.orthogonal(), 10.0, 8.0, Color(0.25, 0.25, 0.28), 1.4, 0.0)
	elif extra == 2:
		Things.ball(b, _p(f, -7.0), 4.6, Color(0.93, 0.82, 0.28), 0.3)
		b.line(_p(f, -3.6, -2.6), _p(f, -3.6, 2.6), GLASS, 1.8)


static func _bars(b: ShapeBatch, f: Vector2, x: float, half: float, back: float) -> void:
	for s: float in [-1.0, 1.0]:
		Things.rod(b, _p(f, x), _p(f, x - back, s * half), 1.7, STEEL, 0.7)
		Things.rod(b, _p(f, x - back * 0.8, s * (half - 2.6)), _p(f, x - back, s * half), 2.5, TYRE.lightened(0.08), 0.6)


static func _seat(b: ShapeBatch, f: Vector2, x: float) -> void:
	Things.turned(b, _p(f, x), f, [[-3.0, 2.6], [0.0, 2.4], [4.0, 0.9]], Color(0.26, 0.20, 0.17), 0.24, 0.7)


static func _cast(b: ShapeBatch, at: Vector2, f: Vector2, half: Vector2) -> void:
	b.polygon(Things.oval(at, half + Vector2(1.0, 1.0), f, 14), Color(SHADOW, SHADOW.a * 0.5))
	b.polygon(Things.oval(at, half, f, 14), Color(SHADOW, SHADOW.a * 0.6))


# --- on four -------------------------------------------------------------------

# A car filling `half` (half its length, half its width).
static func car(b: ShapeBatch, at: Vector2, f: Vector2, half: Vector2, col: Color, kind := Kind.HATCH) -> void:
	_block_shadow(b, at, f, half, 9.0)
	b.rigid(hash(["parked car", half, col, kind]), at, f, _build_car.bind(half, col, kind))


static func _build_car(b: ShapeBatch, f: Vector2, half: Vector2, col: Color, kind: int) -> void:
	var l := half.x
	var w := half.y
	var paint := Color(0.20, 0.20, 0.23) if kind == Kind.TAXI else col
	for x: float in [-0.60, 0.60]:
		for s: float in [-1.0, 1.0]:
			Things.box(b, _p(f, l * x, s * (w - 1.0)), -f.orthogonal(), 4.0, l * 0.30, TYRE, 0.6, 0.0)
	# the body: rounded at the nose, squarer at the tail
	var body := _hull(f, l, w, w * 0.62, w * 0.42)
	_solid(b, body, paint, w * 0.20)
	if kind == Kind.TAXI:
		# the yellow doors
		for s: float in [-1.0, 1.0]:
			b.polygon(PackedVector2Array([_p(f, l * 0.18, s * w), _p(f, -l * 0.46, s * w), _p(f, -l * 0.46, s * w * 0.66), _p(f, l * 0.18, s * w * 0.66)]),
				Color(0.96, 0.78, 0.16))
	# the bonnet's two creases and the door seams
	for s: float in [-1.0, 1.0]:
		b.line(_p(f, l * 0.86, s * w * 0.42), _p(f, l * 0.36, s * w * 0.60), paint.darkened(0.20), 0.9)
		b.line(_p(f, -l * 0.12, s * w * 0.72), _p(f, -l * 0.12, s * w * 0.97), Color(Form.INK, 0.55), 0.8)
		# mirrors, lamps
		Things.turned(b, _p(f, l * 0.24, s * (w + 1.6)), f, [[-1.0, 1.6], [1.4, 1.2]], paint, 0.2, 0.6)
		b.polygon(PackedVector2Array([_p(f, l * 0.95, s * w * 0.40), _p(f, l * 0.88, s * w * 0.86), _p(f, l * 0.76, s * w * 0.90), _p(f, l * 0.84, s * w * 0.50)]), Form.INK)
		b.polygon(PackedVector2Array([_p(f, l * 0.93, s * w * 0.46), _p(f, l * 0.87, s * w * 0.80), _p(f, l * 0.79, s * w * 0.84), _p(f, l * 0.85, s * w * 0.54)]), LAMP)
		b.capsule(_p(f, -l * 0.95, s * w * 0.50), _p(f, -l * 0.92, s * w * 0.80), 1.3, TAIL)
	# the cabin: glass all round, and the roof on it
	var tail := -0.56 if kind == Kind.SALOON or kind == Kind.TAXI else -0.86
	var glass := PackedVector2Array([_p(f, l * 0.36, -w * 0.62), _p(f, l * 0.42, 0.0), _p(f, l * 0.36, w * 0.62), _p(f, l * 0.10, w * 0.84),
		_p(f, l * (tail + 0.14), w * 0.80), _p(f, l * tail, w * 0.62), _p(f, l * tail, -w * 0.62), _p(f, l * (tail + 0.14), -w * 0.80), _p(f, l * 0.10, -w * 0.84)])
	Things.card(b, glass, GLASS, 0.8)
	# the sky in the windscreen
	b.polygon(PackedVector2Array([_p(f, l * 0.34, -w * 0.46), _p(f, l * 0.37, -w * 0.10), _p(f, l * 0.15, -w * 0.02), _p(f, l * 0.13, -w * 0.40)]), Color(0.72, 0.82, 0.90, 0.45))
	var roof := PackedVector2Array([_p(f, l * 0.10, -w * 0.58), _p(f, l * 0.14, 0.0), _p(f, l * 0.10, w * 0.58), _p(f, l * 0.02, w * 0.68),
		_p(f, l * (tail + 0.24), w * 0.66), _p(f, l * (tail + 0.17), w * 0.54), _p(f, l * (tail + 0.17), -w * 0.54), _p(f, l * (tail + 0.24), -w * 0.66), _p(f, l * 0.02, -w * 0.68)])
	Things.card(b, roof, paint.lightened(0.05), 0.7)
	for s: float in [-1.0, 1.0]:
		# the pillar between the side windows
		b.line(_p(f, -l * 0.16, s * w * 0.62), _p(f, -l * 0.16, s * w * 0.82), paint, 1.8)
	if kind == Kind.TAXI:
		Things.box(b, _p(f, -l * 0.04), -f.orthogonal(), w * 0.62, 4.0, Color(0.56, 0.86, 0.48), 0.6, 0.6)


# A van filling `half`. Its own livery is the caller's, drawn on the roof after:
# `stripe` with any alpha runs a band down both flanks.
static func van(b: ShapeBatch, at: Vector2, f: Vector2, half: Vector2, col: Color, stripe := Color(0, 0, 0, 0), ribs := true) -> void:
	_block_shadow(b, at, f, half, 20.0)
	b.rigid(hash(["parked van", half, col, stripe, ribs]), at, f, _build_van.bind(half, col, stripe, ribs))


static func _build_van(b: ShapeBatch, f: Vector2, half: Vector2, col: Color, stripe: Color, ribs: bool) -> void:
	var l := half.x
	var w := half.y
	for x: float in [-0.56, 0.62]:
		for s: float in [-1.0, 1.0]:
			Things.box(b, _p(f, l * x, s * (w + 0.4)), -f.orthogonal(), 5.0, l * 0.26, TYRE, 0.8, 0.0)
	_solid(b, _hull(f, l, w, w * 0.44, w * 0.16), col, w * 0.10)
	for s: float in [-1.0, 1.0]:
		# mirrors on their arms, lamps, the back lights
		Things.rod(b, _p(f, l * 0.66, s * w * 0.9), _p(f, l * 0.70, s * (w + 4.0)), 1.6, TYRE, 0.5)
		Things.turned(b, _p(f, l * 0.72, s * (w + 4.4)), f, [[-2.4, 2.4], [2.4, 2.0]], TYRE.lightened(0.14), 0.24, 0.7)
		b.capsule(_p(f, l * 0.965, s * w * 0.50), _p(f, l * 0.93, s * w * 0.76), 2.5, Form.INK)
		b.capsule(_p(f, l * 0.965, s * w * 0.50), _p(f, l * 0.93, s * w * 0.76), 1.7, LAMP)
		b.capsule(_p(f, -l * 0.975, s * w * 0.66), _p(f, -l * 0.975, s * w * 0.86), 1.5, TAIL)
	# the windscreen, raked, and the short bonnet before it
	Things.card(b, PackedVector2Array([_p(f, l * 0.84, -w * 0.70), _p(f, l * 0.88, 0.0), _p(f, l * 0.84, w * 0.70), _p(f, l * 0.60, w * 0.84), _p(f, l * 0.62, 0.0), _p(f, l * 0.60, -w * 0.84)]), GLASS, 0.9)
	b.polygon(PackedVector2Array([_p(f, l * 0.83, -w * 0.60), _p(f, l * 0.86, -w * 0.22), _p(f, l * 0.64, -w * 0.30), _p(f, l * 0.63, -w * 0.72)]), Color(0.72, 0.82, 0.90, 0.42))
	b.line(_p(f, l * 0.65, w * 0.08), _p(f, l * 0.74, w * 0.56), Form.INK, 1.0)
	# the roof: one pressing over cab and box, its edge catching the light
	var roof := _hull(f, l * 0.76, w * 0.86, w * 0.20, w * 0.14)
	for k in range(roof.size()):
		roof[k] += f * (-l * 0.19)
	_solid(b, roof, col.lightened(0.04), w * 0.07, 0.5)
	if ribs:
		for k in range(5):
			var x := l * (0.34 - 0.27 * float(k))
			b.line(_p(f, x, -w * 0.66), _p(f, x, w * 0.66), col.darkened(0.16), 1.5)
			b.line(_p(f, x - 1.4, -w * 0.66), _p(f, x - 1.4, w * 0.66), col.lightened(0.4), 0.8)
	if stripe.a > 0.0:
		for s: float in [-1.0, 1.0]:
			b.line(_p(f, l * 0.48, s * w * 0.93), _p(f, -l * 0.90, s * w * 0.93), stripe, w * 0.10)
	# the back doors' seam
	b.line(_p(f, -l * 0.995), _p(f, -l * 0.955), Form.INK, 1.2)


# --- the parts -----------------------------------------------------------------

# a body's outline: `nose` and `back` are how far its corners are rounded
static func _hull(f: Vector2, l: float, w: float, nose: float, back: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for c: Array in [[1.0, -1.0, nose, 0.0], [1.0, 1.0, nose, 1.0], [-1.0, 1.0, back, 0.0], [-1.0, -1.0, back, 1.0]]:
		var r: float = c[2]
		var o := Vector2(float(c[0]) * (l - r), float(c[1]) * (w - r))
		for k in range(5):
			var a := PI * 0.5 * float(k) / 4.0
			if float(c[3]) > 0.5:
				a = PI * 0.5 - a
			# flat along the front, tighter round the corner
			pts.append(_p(f, o.x + float(c[0]) * cos(a) * r, o.y + float(c[1]) * sin(a) * r))
	# the four corners were walked front left, front right, back right, back left
	var out := PackedVector2Array()
	for k: int in [4, 3, 2, 1, 0, 9, 8, 7, 6, 5, 14, 13, 12, 11, 10, 19, 18, 17, 16, 15]:
		out.append(pts[k])
	return out


# a pressed panel: ink round it, an edge `rim` wide that turns away from the
# light, and the top
static func _solid(b: ShapeBatch, pts: PackedVector2Array, col: Color, rim: float, ink := 1.1) -> void:
	for grown: PackedVector2Array in Geometry2D.offset_polygon(pts, ink):
		b.polygon(grown, Form.INK)
	var mid := Vector2.ZERO
	for q: Vector2 in pts:
		mid += q
	mid /= float(pts.size())
	var n := pts.size()
	var inner := PackedVector2Array()
	for k in range(n):
		var nrm := ((pts[(k + 1) % n] - pts[k - 1]) as Vector2).orthogonal().normalized()
		if nrm.dot(pts[k] - mid) < 0.0:
			nrm = -nrm
		inner.append(pts[k] - nrm * rim)
	var edge := PackedColorArray()
	var top := PackedColorArray()
	for k in range(n):
		var lit := (pts[k] - inner[k]).normalized().dot(Form.LIGHT)
		edge.append(col.lightened(0.26 * lit) if lit > 0.0 else col.darkened(-0.40 * lit))
		top.append(col.lightened(0.10 * lit) if lit > 0.0 else col.darkened(-0.08 * lit))
	b.shaded(pts, edge)
	b.shaded(inner, top)


static func _block_shadow(b: ShapeBatch, at: Vector2, f: Vector2, half: Vector2, high: float) -> void:
	for q: Array in [[1.15, 2.5, 0.45], [1.0, 0.0, 0.70]]:
		var pts := _hull(f, half.x + float(q[1]), half.y + float(q[1]), half.y * 0.5, half.y * 0.4)
		for k in range(pts.size()):
			pts[k] += at + Shade.light * high * float(q[0])
		b.polygon(pts, Color(SHADOW, SHADOW.a * float(q[2])))
