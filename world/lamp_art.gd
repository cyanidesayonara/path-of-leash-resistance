extends RefCounted

# The town's lampposts, one for every walk: Barcelona's cast-iron standard,
# a fluted column on an octagonal plinth with four scrolled arms and a glass
# lantern on each. `ground` is what lies under her and the rope (the shadow,
# the plinth, the column); `head` is up top, over everybody.

const Form := preload("res://entities/form.gd")

const IRON := Color(0.30, 0.34, 0.38)
const ARM := 14.5                   # from the column to a lantern's middle
const LANTERN := 5.4
const SHADOW_LEN := 56.0


static func _octagon(at: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(8):
		pts.append(at + Vector2.from_angle(TAU * (float(k) + 0.5) / 8.0) * r)
	return pts


static func ground(b: ShapeBatch, p: Vector2, r: float, shade: Color) -> void:
	# mostly a shadow, seen from above: the long one lying away from it, its
	# arms and lanterns at the end, is what says it is three metres tall
	var far := p + Shade.light * SHADOW_LEN
	var sh := Color(shade, 0.20)
	b.capsule(p, far, 2.8, sh)
	for k in range(4):
		var d := Vector2.from_angle(TAU * float(k) / 4.0) * Vector2(1.0, 0.62)
		b.line(far, far + d * ARM, sh, 2.4)
		b.ellipse(far + d * ARM, LANTERN, LANTERN * 0.7, sh)
	b.rigid(hash([50, r]), p, Vector2.RIGHT, _build_base.bind(r))


static func _build_base(b: ShapeBatch, _f: Vector2, r: float) -> void:
	b.polygon(_octagon(Vector2(1.4, 2.2), r + 7.4), Color(0.02, 0.03, 0.05, 0.26))
	b.polygon(_octagon(Vector2.ZERO, r + 6.8), Form.INK)
	# the plinth's eight faces, each as light as the way it looks
	var out := _octagon(Vector2.ZERO, r + 5.8)
	var top := _octagon(Vector2.ZERO, r + 2.2)
	for k in range(8):
		var n := (out[k] + out[(k + 1) % 8]).normalized()
		var l := n.dot(Form.LIGHT) * 0.20
		b.quad(out[k], out[(k + 1) % 8], top[(k + 1) % 8], top[k], IRON.lightened(l + 0.08) if l > -0.08 else IRON.darkened(-l))
	b.polygon(top, IRON.lightened(0.10))
	b.circle(Vector2.ZERO, r + 0.6, Form.INK)
	Form.lump(b, Vector2.ZERO, Vector2(r, r), Vector2.RIGHT, IRON.lightened(0.16), IRON, 0.34, 0.4)


# `lit` 0..1 is how lit the lamps are, `glass` the colour of the light in them
static func head(b: ShapeBatch, p: Vector2, lit: float, glass: Color, halo: Color) -> void:
	b.rigid(hash([51, lit > 0.0, glass]), p, Vector2.RIGHT, _build_head.bind(lit > 0.0, glass))
	if lit > 0.0:
		for k in range(4):
			b.glow(p + Vector2.from_angle(TAU * float(k) / 4.0) * ARM, 13.0, halo, 0.3)


static func _build_head(b: ShapeBatch, _f: Vector2, lit: bool, glass: Color) -> void:
	for ink: bool in [true, false]:
		for k in range(4):
			var d := Vector2.from_angle(TAU * float(k) / 4.0)
			var x := d.orthogonal()
			# the arm, and the scroll that carries it
			b.line(Vector2.ZERO, d * ARM, Form.INK if ink else IRON.lightened(0.22), 4.2 if ink else 2.2)
			var curl := d.rotated(PI * 0.25) * 6.6
			b.arc(curl, 2.6, 0.0, TAU, 11, Form.INK if ink else IRON.lightened(0.10), 2.6 if ink else 1.1)
			if ink:
				b.polygon(_octagon(d * ARM, LANTERN + 1.4), Form.INK)
				continue
			var at := d * ARM
			b.polygon(_octagon(at, LANTERN + 0.4), IRON)
			Form.lump(b, at, Vector2(LANTERN - 0.8, LANTERN - 0.8), d, glass, glass if lit else glass.darkened(0.16), 0.3, 0.05 if lit else 0.24)
			# the glazing bars, the cap in the middle and its finial
			b.line(at - d * LANTERN, at + d * LANTERN, IRON, 0.8)
			b.line(at - x * LANTERN, at + x * LANTERN, IRON, 0.8)
			b.circle(at, 1.9, Form.INK)
			b.circle(at, 1.3, IRON.lightened(0.34))
	b.circle(Vector2.ZERO, 4.9, Form.INK)
	Form.lump(b, Vector2.ZERO, Vector2(4.1, 4.1), Vector2.RIGHT, IRON.lightened(0.20), IRON, 0.4, 0.4)
	b.circle(Vector2.ZERO, 1.7, Color(0.92, 0.74, 0.32))
