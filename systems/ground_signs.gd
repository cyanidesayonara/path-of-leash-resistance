extends RefCounted

# Ground signs: what is about to happen to the dog or your human, drawn on the
# pavement round their feet in one grammar, so every signal reads the same.
#
#   a ring that FILLS   something is building (temper, a mood brewing); it
#                       fills clockwise from twelve o'clock on screen, and a
#                       mood that is on empties the same way as it wears off
#   a ring that CLOSES  something is about to happen, landing as it closes
#                       onto the gauge (the "Hey!", a phone event, 0.8 s)
#   chevrons            where they are about to go (the "Ooh!" dash)
#   a wide thin circle  the leash's next length, round your human (the reel)
#   a ring on a place   what her mood wants, in its colour: a critter to
#                       chase, your human's feet to hide at, shade to rest in
#
# The colour says what kind: temper saffron turning red, the correction red,
# a phone event ink white, a mood its own colour (systems/mood.gd TINT). Every
# sign lies on the ground: its own node at Z, under the leash (z 5), the
# characters (z 10) and the props, over the pavement. Quads sharing their
# edges, so a ring has no seams; one draw call while a sign shows, none when
# none does.

const UiKit := preload("res://hud/ui_kit.gd")

const Z := 4                   # under the leash (z 5), over the ground
const W := 2.5                 # px, a gauge as it starts
const W_FULL := 5.0            # px, a gauge full, and a closing ring
const TRACK := 0.16            # alpha of the empty ring a gauge fills
const CLOSE_FROM := 20.0       # px outside the gauge a closing ring starts
const SEGS := 32               # quads in a full ring
const TEMPER_YELLOW := UiKit.SAFFRON
const TEMPER_RED := Color(0.94, 0.20, 0.16)
const PHONE := UiKit.INK
const EDGE := 0.28            # alpha of the dark edge under a sign, so it reads on pale paving
const EDGE_W := 2.5            # px the edge stands out each side
const CHEVRONS := 3            # chevrons along a dash
const CHEVRON_W := 11.0        # px, half a chevron's span
const CHEVRON_LINE := 4.5      # px, a chevron's stroke
const REEL_DASHES := 40        # dashes round the reel's circle
const REEL_W := 2.0            # px, its width


# A node for a parent's ground signs: it lies at Z and calls draw_fn with a
# ShapeBatch whenever it is redrawn. The parent calls queue_redraw on it.
static func attach(parent: Node2D, draw_fn: Callable) -> Node2D:
	var n := Node2D.new()
	n.name = "GroundSigns"
	n.z_as_relative = false
	n.z_index = Z
	n.draw.connect(func() -> void:
		var gb := ShapeBatch.new(n)
		draw_fn.call(gb)
		gb.flush())
	parent.add_child(n)
	return n


# Twelve o'clock on screen, in the frame of a node turned by rotation.
static func top(rotation: float) -> float:
	return -PI * 0.5 - rotation


# An arc as quads sharing their edges: n quads from a0 through sweep.
static func arc(gb: ShapeBatch, c: Vector2, r: float, w: float, a0: float, sweep: float, n: int,
		col: Color) -> void:
	var ri := r - w * 0.5
	var ro := r + w * 0.5
	var d := Vector2.from_angle(a0)
	for k in range(n):
		var e := Vector2.from_angle(a0 + sweep * float(k + 1) / float(n))
		gb.quad(c + d * ri, c + d * ro, c + e * ro, c + e * ri, col)
		d = e


# An arc with the dark edge under it.
static func stroke(gb: ShapeBatch, c: Vector2, r: float, w: float, a0: float, sweep: float, n: int,
		col: Color) -> void:
	arc(gb, c, r, w + EDGE_W * 2.0, a0, sweep, n, Color(0.05, 0.04, 0.08, EDGE * col.a))
	arc(gb, c, r, w, a0, sweep, n, col)


# A gauge filled to fill (0..1): the faint track, then the fill over it,
# thickening as it fills.
# A width w > 0 holds it at that width instead.
static func gauge(gb: ShapeBatch, c: Vector2, r: float, a0: float, fill: float, col: Color, w := -1.0) -> void:
	if fill <= 0.0 or col.a <= 0.0:
		return
	arc(gb, c, r, W, a0, TAU, SEGS, Color(col.r, col.g, col.b, TRACK * minf(col.a * 2.0, 1.0)))
	stroke(gb, c, r, w if w > 0.0 else lerpf(W, W_FULL, fill), a0, TAU * fill,
		maxi(1, int(ceil(float(SEGS) * fill))), col)


# The radius of a ring closing onto a gauge of radius r, left seconds before
# it lands out of total.
static func closing_radius(r: float, left: float, total: float) -> float:
	return lerpf(r, r + CLOSE_FROM, clampf(left / total, 0.0, 1.0))


# Something about to happen, left seconds out of total: a ring closing onto
# the gauge, drawn full under it unless a gauge of its own is already there.
static func closing(gb: ShapeBatch, c: Vector2, r: float, left: float, total: float, col: Color,
		with_gauge := true) -> void:
	if with_gauge:
		arc(gb, c, r, W_FULL, 0.0, TAU, SEGS, Color(col.r, col.g, col.b, col.a * 0.5))
	stroke(gb, c, closing_radius(r, left, total), W_FULL + 1.0, 0.0, TAU, SEGS, col)


# Where they are about to go: chevrons from just past the ring at from toward
# to, the nearest first, each brighter as the moment comes (u 0..1).
static func chevrons(gb: ShapeBatch, from: Vector2, to: Vector2, r: float, u: float, col: Color) -> void:
	var v := to - from
	var len := v.length()
	if len < r + 10.0:
		return
	var d := v / len
	var s := d.orthogonal()
	var span := len - r
	for k in range(CHEVRONS):
		var f := (float(k) + 1.0) / float(CHEVRONS + 1)
		var tip := from + d * (r + span * f)
		# all three from the start, the nearest strongest, brightening as it comes
		var a := col.a * clampf(0.45 + u * 0.55 - float(k) * 0.15, 0.0, 1.0)
		var c := Color(col.r, col.g, col.b, a)
		var e := Color(0.05, 0.04, 0.08, EDGE * a)
		var back := tip - d * CHEVRON_W
		for side: float in [-1.0, 1.0]:
			gb.line(back + s * CHEVRON_W * side, tip, e, CHEVRON_LINE + EDGE_W * 2.0)
		for side: float in [-1.0, 1.0]:
			gb.line(back + s * CHEVRON_W * side, tip, c, CHEVRON_LINE)


# The leash's next length round your human: a thin dashed circle.
static func reach(gb: ShapeBatch, c: Vector2, r: float, col: Color) -> void:
	var step := TAU / float(REEL_DASHES)
	for k in range(REEL_DASHES):
		stroke(gb, c, r, REEL_W, step * float(k), step * 0.55, 2, col)


# An axis-aligned ellipse outline, with the dark edge, half-axes h.
static func ellipse(gb: ShapeBatch, c: Vector2, h: Vector2, w: float, col: Color) -> void:
	var e := Color(0.05, 0.04, 0.08, EDGE * col.a)
	for pass_col: Color in [e, col]:
		var ww := w + EDGE_W * 2.0 if pass_col == e else w
		var prev := c + Vector2(h.x, 0.0)
		for k in range(1, SEGS + 1):
			var ang := TAU * float(k) / float(SEGS)
			var p := c + Vector2(cos(ang) * h.x, sin(ang) * h.y)
			gb.line(prev, p, pass_col, ww)
			prev = p


# An axis-aligned box outline, with the dark edge, half-size h.
static func box(gb: ShapeBatch, c: Vector2, h: Vector2, w: float, col: Color) -> void:
	var e := Color(0.05, 0.04, 0.08, EDGE * col.a)
	var pts := [c + Vector2(-h.x, -h.y), c + Vector2(h.x, -h.y), c + Vector2(h.x, h.y), c + Vector2(-h.x, h.y)]
	for pass_col: Color in [e, col]:
		var ww := w + EDGE_W * 2.0 if pass_col == e else w
		for k in range(4):
			gb.line(pts[k], pts[(k + 1) % 4], pass_col, ww)
