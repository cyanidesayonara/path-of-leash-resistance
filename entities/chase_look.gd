extends RefCounted

# What the threats on the way home share (entities/*_threat.gd): people drawn
# as everybody on the walk is (entities/figure.gd) but half as big again, the
# glare they all wear, and dust and smoke with no hard edge. They come south,
# toward her, so everything here faces down unless it is told otherwise.
# Drawing only, into the caller's one batch.

const Fig := preload("res://entities/figure.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")

const BIG := 1.62


# a puff of dust, smoke or breath: thick in the middle, nothing at the rim
static func puff(b: ShapeBatch, at: Vector2, r: float, col: Color) -> void:
	if col.a > 0.004:
		b.glow(at, r * 1.3, Color(col, minf(1.0, col.a * 1.25)), 0.25)


# somebody after her. `hands` are where they hold on, in the big drawing's
# own pixels from `at`; `dress` is called with the figure between the arms and
# the head, for what goes on over the top (a vest, a cape)
static func person(b: ShapeBatch, at: Vector2, top: Color, skin: Color, glove: Color, hair: Color, style: String,
		hands: Array, hat := "", hat_col := Color.BLACK, trim := Color.WHITE, dress := Callable(), sleeve := Color(0, 0, 0, 0)) -> void:
	var from := b.size()
	var f := Fig.new(b, null, at, Vector2.DOWN, top, skin, hair, style)
	f.body()
	if sleeve.a > 0.0:
		f.shirt = sleeve
	if dress.is_valid():
		dress.call(f)
	f.skin = glove
	f.cuff = Fig.COAT_CUFF
	for i in range(hands.size()):
		# hands[0] is the west one: side runs east when they face south
		f.arm(-1.0 if ((hands[i] as Vector2).x < 0.0) == (f.side.x > 0.0) else 1.0, at + (hands[i] as Vector2) / BIG)
	f.skin = skin
	f.head(0.0, hat, hat_col, trim)
	b.grow(from, at, BIG)


# eyes fixed on her under brows drawn down, `apart` between them
static func glare(b: ShapeBatch, at: Vector2, apart: float, r: float, white: Color, ink := Form.INK) -> void:
	for s: float in [-1.0, 1.0]:
		var e := at + Vector2(s * apart * 0.5, 0.0)
		b.ellipse(e, r * 1.36, r * 1.08, ink)
		b.ellipse(e, r, r * 0.78, white)
		b.circle(e + Vector2(-s * r * 0.18, r * 0.16), r * 0.46, ink)
		b.polygon(PackedVector2Array([e + Vector2(s * r * 1.7, -r * 1.35), e + Vector2(-s * r * 1.3, -r * 0.35),
			e + Vector2(-s * r * 1.2, r * 0.22), e + Vector2(s * r * 1.7, -r * 0.55)]), ink)


# a hoop: a round frame seen a little from the side, inked, lit along its top
static func hoop(b: ShapeBatch, at: Vector2, half: Vector2, w: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(25):
		pts.append(at + Vector2.from_angle(TAU * float(i) / 24.0) * half)
	for pass_i in range(2):
		for i in range(24):
			var lit := (pts[i] - at).normalized().dot(Form.LIGHT)
			var on := (pts[i + 1] - pts[i]).normalized() * 0.8   # past the joint, or it shows a gap
			b.line(pts[i] - on, pts[i + 1] + on, Form.INK if pass_i == 0 else (col.lightened(0.3 * lit) if lit > 0.0 else col.darkened(-0.3 * lit)),
				w + 1.8 if pass_i == 0 else w)


# the net in it, sagging to a bag below by `sag`
static func mesh(b: ShapeBatch, at: Vector2, half: Vector2, sag: float, col: Color) -> void:
	for k in range(-3, 4):
		var u := float(k) / 3.6
		var h := sqrt(1.0 - u * u)
		b.line(at + Vector2(half.x * u, -half.y * h), at + Vector2(half.x * u * 0.8, half.y * h + sag * h), col, 1.1)
		b.line(at + Vector2(-half.x * h, half.y * u + sag * 0.5 * (u + 1.0)), at + Vector2(half.x * h, half.y * u + sag * 0.5 * (u + 1.0)), col, 1.1)


# a tongue of fire from `base`, `h` high and leaning by `lean`: curved, each
# layer paler. `cols` run from the outside in.
static func flame(b: ShapeBatch, base: Vector2, w: float, h: float, lean: float, cols: Array) -> void:
	for i in range(cols.size()):
		var sc := 1.0 - float(i) / float(cols.size()) * 0.78
		var tip := base + Vector2(lean * sc, -h * sc)
		var pts := PackedVector2Array([tip])
		for u: Vector2 in [Vector2(0.34, -0.62), Vector2(0.86, -0.34), Vector2(0.98, -0.06), Vector2(0.62, 0.16), Vector2(0.0, 0.24),
				Vector2(-0.62, 0.16), Vector2(-0.98, -0.06), Vector2(-0.80, -0.32), Vector2(-0.22, -0.52)]:
			pts.append(base + Vector2(u.x * w * sc - lean * u.y * sc, u.y * h * sc + (h * 0.16 * sc if u.y > 0.0 else 0.0)))
		b.polygon(pts, cols[i])
