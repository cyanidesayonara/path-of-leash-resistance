class_name NpcFigure
extends RefCounted

# A passer-by drawn the way the other dog walkers are (entities/human_appearance.gd):
# seen from above, a shadow cast along the light, feet that step, arms
# posed for what they are doing, lit shoulders and a head with that person's
# own skin and hair. For the walks' smaller characters (the kids at a
# kickabout, the petanca players, the volleyball players), so nobody on a
# walk is a stack of circles beside a dog walker drawn properly.
#
# `key` is the person's own stable number: the same person looks the same
# every frame. Draws into the caller's ShapeBatch, so no draw call of its own.

const HumanLook := preload("res://entities/human_appearance.gd")
const Things := preload("res://entities/things.gd")
const Form := preload("res://entities/form.gd")
const Gait := preload("res://entities/gait.gd")
const GameScript := preload("res://autoload/game.gd")
const AnimClock := preload("res://systems/anim_clock.gd")
const Solids := preload("res://systems/solids.gd")

# An adult, `size` 1, is as big as the tourists about them (entities/tourist.gd);
# the parts below are laid out for one this many times smaller.
const ADULT := 1.6
const SHOE := Color(0.18, 0.16, 0.15)
const SHADOW := Color(0.04, 0.05, 0.07, 0.22)
const TOPS: Array[Color] = [Color(0.30, 0.38, 0.52), Color(0.62, 0.30, 0.28), Color(0.40, 0.48, 0.36),
	Color(0.78, 0.74, 0.66), Color(0.24, 0.24, 0.27), Color(0.70, 0.56, 0.30), Color(0.52, 0.36, 0.52)]
const LEGS: Array[Color] = [Color(0.22, 0.26, 0.38), Color(0.18, 0.18, 0.20), Color(0.45, 0.40, 0.32),
	Color(0.30, 0.34, 0.30)]
const STYLES: Array[String] = ["short", "curly", "long", "bun", "short", "bald"]

# arm poses
enum Arms { SIDE, BEHIND, READY, UP, THROW }


static func skin_for(key: int) -> Color:
	return GameScript.HUMAN_SKINS[absi(key * 7 + 3) % GameScript.HUMAN_SKINS.size()]


static func hair_for(key: int) -> Color:
	return GameScript.HUMAN_HAIRS[absi(key * 5 + 1) % GameScript.HUMAN_HAIRS.size()]


static func _oval(c: Vector2, rx: float, ry: float, facing: Vector2, n := 12) -> PackedVector2Array:
	var side := facing.orthogonal()
	var pts := PackedVector2Array()
	pts.resize(n)
	for k in range(n):
		var a := TAU * float(k) / float(n)
		pts[k] = c + facing * cos(a) * rx + side * sin(a) * ry
	return pts


# One person at `at` facing `facing`. `stride` is a walk-cycle phase in
# radians, or a negative number standing still. Options (all optional):
# top, legs, skin, hair, hair_style, headwear, headwear_col (Color), size
# (1.0 an adult), arms (Arms), step (0..1, how far the feet swing), scarf
# (Color), stripes (Color, down a team's shirt), coat (bool), apron (Color, over
# the front with its straps behind), vest (Color, open down the middle), tape
# (Color, a reflective band across the shoulders), sit (bool, knees out in
# front), hands ([a, b], where each hand is on the ground plan, in any order;
# Vector2.INF hangs where `arms` puts it).
#
# Somebody standing still, hands where the pose puts them, is drawn once and put
# down again: most of a walk's people are.
static func person(c: ShapeBatch, at: Vector2, facing: Vector2, key: int, stride := -1.0, o := {}) -> void:
	var f := facing.normalized() if facing.length() > 0.01 else Vector2.DOWN
	if stride < 0.0 and not o.has("hands"):
		c.rigid(hash(["person", key, o, Shade.light]), at, f, _stood.bind(key, o), true)
	else:
		_figure(c, at, f, key, stride, o)


static func _stood(c: ShapeBatch, f: Vector2, key: int, o: Dictionary) -> void:
	_figure(c, Vector2.ZERO, f, key, -1.0, o)


static func _figure(c: ShapeBatch, at: Vector2, f: Vector2, key: int, stride: float, o: Dictionary) -> void:
	var side := f.orthogonal()
	var k := absi(key)
	var size := float(o.get("size", 1.0)) * ADULT
	var top: Color = o.get("top", TOPS[k % TOPS.size()])
	var legs: Color = o.get("legs", LEGS[(k / 3) % LEGS.size()])
	var skin: Color = o.get("skin", skin_for(k))
	var hair: Color = o.get("hair", hair_for(k))
	var style := String(o.get("hair_style", STYLES[(k / 2) % STYLES.size()]))
	if style == "bald" and size < 0.9 * ADULT and not o.has("hair_style"):
		style = "curly"   # a child is never drawn bald
	var arms := int(o.get("arms", Arms.SIDE))
	var step := float(o.get("step", 1.0))
	var walking := stride >= 0.0
	# the shadow, cast along the light
	c.draw_colored_polygon(_oval(at + Shade.light * 4.0 * size, 9.0 * size, 7.5 * size, f, 22), SHADOW)
	if bool(o.get("sit", false)):
		# sat down: thighs out in front, the shoes beyond the knees
		for s: float in [-1.0, 1.0]:
			var knee := at + side * s * 3.4 * size + f * 8.6 * size
			HumanLook._draw_shoe(c, knee + f * 2.0 * size, f, 2.8 * size, 1.9 * size, SHOE)
			c.draw_line(at + side * s * 3.0 * size, knee, Form.INK, 5.2 * size)
			c.draw_line(at + side * s * 3.0 * size, knee, legs, 4.0 * size)
			c.draw_line(at + side * s * 2.4 * size + f * 4.0 * size, knee - side * s * 0.8 * size, legs.lightened(0.10), 1.2 * size)
	else:
		_feet(c, at, f, side, size, legs, stride, step)
	# above the hips: the weight over the foot that is down, the shoulders
	# turned against the feet
	var hips := at
	var ahead := f
	if walking:
		var give := minf(step, 1.2)
		at += side * Gait.sway(stride) * 0.55 * give * size
		f = f.rotated(Gait.shoulders(stride) * give)
		side = f.orthogonal()
	# arms, under the shoulders' edge
	var sh_half := 7.2 * size
	var held: Array = o.get("hands", [])
	if held.size() == 2 and held[0] != Vector2.INF and held[1] != Vector2.INF and side.dot(held[0] - held[1]) > 0.0:
		held = [held[1], held[0]]
	for s: float in [-1.0, 1.0]:
		var shoulder := at + side * s * sh_half * 0.82
		var hand: Vector2
		match arms:
			Arms.BEHIND:
				hand = at - f * 5.0 * size + side * s * 2.2 * size
			Arms.READY:
				hand = at + f * 6.5 * size + side * s * 4.0 * size
			Arms.UP:
				hand = at + f * 3.0 * size + side * s * 9.5 * size
			Arms.THROW:
				hand = at + (f * 9.0 + side * 3.0 * s) * size if s > 0.0 else at - f * 2.0 * size + side * s * 7.0 * size
			_:
				hand = shoulder + f * ((Gait.arm(stride, s) * 4.6 + 0.8) * size if walking else 0.4 * size) + side * s * 0.8 * size
		if held.size() == 2 and held[0 if s < 0.0 else 1] != Vector2.INF:
			hand = held[0 if s < 0.0 else 1]
		# put down by the hand, which may hold something; how far off its
		# shoulder is, to the pixel, so a reach is a handful of drawings
		var up := shoulder - hand
		var x := roundf(up.dot(f))
		var y := roundf(up.dot(side))
		c.rigid(hash(["person arm", x, y, s, size, top, skin]), hand, f, _build_arm.bind(Vector2(x, y), s, size, top, skin), true, Form.THIN_TURNS)
	HumanLook.draw_torso(c, at, f, Vector2(4.6 * size, sh_half), top, bool(o.get("coat", false)))
	if o.has("stripes"):
		# a team's shirt: bands from front to back over the shoulders
		for y: float in [-0.72, -0.24, 0.24, 0.72]:
			var q := at + side * sh_half * y
			var deep := 4.6 * size * sqrt(1.0 - y * y) * 0.94
			c.draw_line(q - f * deep, q + f * deep, o["stripes"], sh_half * 0.24)
	if o.has("vest"):
		for s: float in [-1.0, 1.0]:
			_panel(c, at + side * s * sh_half * 0.48, f, Vector2(4.5 * size, sh_half * 0.36), o["vest"])
	if o.has("apron"):
		var cloth: Color = o["apron"]
		for s: float in [-1.0, 1.0]:
			c.draw_line(at + f * 3.0 * size + side * s * 2.8 * size, at - f * 3.8 * size + side * s * 1.4 * size, cloth.darkened(0.16), 1.3 * size)
		_panel(c, at + f * 4.6 * size, f, Vector2(2.6 * size, sh_half * 0.66), cloth, 0.7)
	if o.has("tape"):
		for x: float in [-2.4, 1.9]:
			c.draw_line(at + f * x * size - side * sh_half * 0.78, at + f * x * size + side * sh_half * 0.78, o["tape"], 1.1 * size)
	if o.has("scarf"):
		HumanLook._draw_scarf(c, at, f, Vector2(4.6 * size, sh_half), o["scarf"])
	# the eyes stay on the way ahead, whatever the shoulders do
	HumanLook.draw_head(c, hips.lerp(at, 0.5) + ahead * 0.8 * size, ahead, 4.4 * size, skin, hair, style,
		String(o.get("headwear", "none")), o.get("headwear_col", Color.BLACK))


static func _build_arm(b: ShapeBatch, f: Vector2, up: Vector2, s: float, size: float, top: Color, skin: Color) -> void:
	var side := f.orthogonal()
	var shoulder := f * up.x + side * up.y
	HumanLook._draw_arm(b, shoulder, shoulder * 0.5 + side * s * 0.7 * size, Vector2.ZERO, 3.1 * size, top, skin, 0.3)


static func _feet(c: ShapeBatch, at: Vector2, f: Vector2, side: Vector2, size: float, legs: Color, stride: float, step: float) -> void:
	# feet: stepping one ahead of the other, or stood side by side
	for s: float in [-1.0, 1.0]:
		var fwd := 0.6 * size
		var out := 3.0 * size
		if stride >= 0.0:
			fwd = Gait.foot(stride, s) * 5.0 * step * size
			out *= 1.0 - Gait.PASS_IN * Gait.lift(stride, s)
		var foot := at + side * s * out + f * fwd
		HumanLook._draw_shoe(c, foot + f * 2.2 * size, f, 3.0 * size, 1.9 * size, SHOE)
		c.draw_line(at + side * s * 2.6 * size, foot, Form.INK, 4.4 * size)
		c.draw_line(at + side * s * 2.6 * size, foot, legs, 3.2 * size)


# a piece of clothing over the shoulders, rounded under the same light
static func _panel(c: ShapeBatch, at: Vector2, f: Vector2, half: Vector2, col: Color, ink := 0.0) -> void:
	c.rigid(hash(["panel", half, col, ink]), at, f, _build_panel.bind(half, col, ink), true)


static func _build_panel(b: ShapeBatch, f: Vector2, half: Vector2, col: Color, ink: float) -> void:
	if ink > 0.0:
		b.polygon(_oval(Vector2.ZERO, half.x + ink, half.y + ink, f), Form.INK)
	Form.lump(b, Vector2.ZERO, half, f, col, col.darkened(0.1), 0.14, 0.36)


# --- a crowd ---------------------------------------------------------------------
# One of a crowd of dozens: the same person of a few hundred points, not a few
# thousand, drawn once for each of EXTRA_STEPS in a stride and put down again.
# Options: top, legs, skin, hair, scarf, stripes, cap (Color), arms (SIDE, READY
# or UP), size.
const EXTRA_STEPS := 8


static func extra(b: ShapeBatch, at: Vector2, face: Vector2, key: int, stride := -1.0, o := {}) -> void:
	var step := posmod(int(stride / TAU * float(EXTRA_STEPS)), EXTRA_STEPS) if stride >= 0.0 else -1
	b.rigid(hash(["extra", key, step, o, Shade.light]), at, face, _build_one.bind(key, step, o), true)


static func _build_one(b: ShapeBatch, f: Vector2, key: int, step: int, o: Dictionary) -> void:
	var k := absi(key)
	var full := {"top": TOPS[k % TOPS.size()], "legs": LEGS[(k / 3) % LEGS.size()], "skin": skin_for(k), "hair": hair_for(k)}
	full.merge(o, true)
	build_extra(b, f, TAU * (float(step) + 0.5) / float(EXTRA_STEPS) if step >= 0 else -1.0, full)


static func build_extra(b: ShapeBatch, f: Vector2, stride: float, o: Dictionary) -> void:
	var z := float(o.get("size", 1.0))
	var sd := f.orthogonal()
	var top: Color = o["top"]
	var arms := int(o.get("arms", Arms.SIDE))
	var on := stride >= 0.0
	var tw := Gait.shoulders(stride) if on else 0.0
	var tf := f.rotated(tw)
	var ts := tf.orthogonal()
	b.polygon(Things.oval(Shade.light * 6.0 * z, Vector2(8.0, 12.5) * z, f, 18), Color(0.04, 0.05, 0.07, 0.24))
	for s: float in [-1.0, 1.0]:
		# a leg and its shoe, and the arm that swings against it
		var hip := sd * s * 4.4 * z
		var foot := hip + f * ((Gait.foot(stride, s) * 7.6 if on else 0.0) + 1.0) * z
		b.polygon(Things.oval(foot + f * 3.4 * z, Vector2(5.0, 3.4) * z, f, 8), Form.INK)
		b.line(hip, foot + f * 2.0 * z, o["legs"], 5.2 * z)
		var shoulder := ts * s * 9.4 * z
		var hand := shoulder + (f * (Gait.arm(stride, s) * 7.6 if on else 0.0) + sd * s * 1.2) * z
		if arms == Arms.UP:
			hand = (f * 7.0 + sd * s * 14.5) * z
		elif arms == Arms.READY:
			hand = (f * 10.0 + sd * s * 6.0) * z
		b.line(shoulder, hand, Form.INK, 5.0 * z + 2.0)
		b.polygon(Things.oval(hand, Vector2.ONE * (2.6 * z + 0.9), f, 8), Form.INK)
		b.line(shoulder, hand, top.darkened(0.12), 5.0 * z)
		b.polygon(Things.oval(hand, Vector2(2.6, 2.6) * z, f, 8), o["skin"])
	_round(b, Vector2.ZERO, Vector2(7.2, 11.6) * z, tf, top, 14)
	if o.has("stripes"):
		for y: float in [-0.74, -0.25, 0.25, 0.74]:
			var deep := 7.0 * sqrt(1.0 - y * y) * z
			b.line(ts * 11.6 * y * z - tf * deep, ts * 11.6 * y * z + tf * deep, o["stripes"], 2.8 * z)
	if o.has("scarf"):
		# round the neck, its end over one shoulder
		b.line((f + sd * 5.0) * z, (sd * 7.4 - f * 7.6) * z, Form.INK, 3.4 * z + 1.4)
		b.line((f + sd * 5.0) * z, (sd * 7.2 - f * 7.0) * z, o["scarf"], 3.4 * z)
		_round(b, f * 1.4 * z, Vector2(5.8, 7.6) * z, f, o["scarf"], 10)
	_round(b, f * 1.6 * z, Vector2(6.0, 5.8) * z, f, o["skin"], 12)
	if o.has("cap"):
		b.polygon(Things.oval(f * 6.0 * z, Vector2(4.6, 5.2) * z, f, 8), Form.INK)
		_round(b, f * 0.8 * z, Vector2(5.8, 5.9) * z, f, o["cap"], 12)
	else:
		_round(b, f * 0.2 * z, Vector2(5.4, 5.7) * z, f, o["hair"], 12, 0.0)


# an oval with ink round it, paler toward the light and darker away from it
static func _round(b: ShapeBatch, at: Vector2, half: Vector2, f: Vector2, col: Color, n: int, ink := 0.9) -> void:
	if ink > 0.0:
		b.polygon(Things.oval(at, half + Vector2(ink, ink), f, n), Form.INK)
	var pts := Things.oval(at, half, f, n)
	var cols := PackedColorArray()
	for q: Vector2 in pts:
		var lit := (q - at).normalized().dot(Form.LIGHT)
		cols.append(col.lightened(0.20 * lit) if lit > 0.0 else col.darkened(-0.34 * lit))
	b.shaded(pts, cols)


# Somebody who only ever stands in one place, as a walk's `stands` hook wants
# them: she goes round people, never through them.
const BODY_R := 9.0

static func bodies(at: Array) -> Array:
	var out: Array = []
	for p: Vector2 in at:
		out.append(Vector3(p.x, p.y, BODY_R))
	return out


# People standing together: one block, so nobody is squeezed in among them.
static func group(at: Array) -> Rect2:
	var r := Rect2(at[0], Vector2.ZERO)
	for p: Vector2 in at:
		r = r.expand(p)
	return r.grow(BODY_R)


# Somebody strolling a line of their own that nothing else knows of: they step
# aside for the dog and your human, and back once past. `key` is theirs alone.
const GIVE_R := 30.0
const GIVE_PACE := 150.0
static var _gave := {}

static func give_way(m: Node2D, p: Vector2, key: int) -> Vector2:
	var now := float(AnimClock.msec()) * 0.001
	# how far aside of their line, which side of whoever is in the way, when,
	# and the way round what is solid, looked for again every couple of steps
	var g: Array = _gave.get(key, [0.0, 0.0, -INF, 0.0, 0.0])
	if absf(p.y - float(g[4])) > 2.0 or now < float(g[2]) or now - float(g[2]) > 1.0:
		g[3] = aside(m, p)
		g[4] = p.y
	var round_it: float = g[3]
	# out of sight a while, they have long since gone round
	if now < float(g[2]) or now - float(g[2]) > 1.0:
		g[0] = round_it
	var line := Vector2(p.x + round_it, p.y)
	var want := 0.0
	for who: Variant in [m.dog, m.human]:
		if not is_instance_valid(who):
			continue
		var d: Vector2 = line - (who as Node2D).global_position
		# seen coming: they begin to move over before she is on them
		var near := absf(d.y) / 2.2
		if near >= GIVE_R:
			continue
		var clear := sqrt(GIVE_R * GIVE_R - near * near)
		if absf(d.x) >= clear and absf(d.x + float(g[0]) - round_it) >= clear:
			continue
		if float(g[1]) == 0.0:
			g[1] = 1.0 if d.x >= 0.0 else -1.0
		var by: float = clear * float(g[1]) - d.x
		if absf(by) > absf(want):
			want = by
	if want == 0.0 and absf(float(g[0]) - round_it) < 1.0:
		g[1] = 0.0
	g[0] = move_toward(float(g[0]), round_it + want, clampf(now - float(g[2]), 0.0, 0.1) * GIVE_PACE)
	g[2] = now
	_gave[key] = g
	return p + Vector2(float(g[0]), 0.0)


# how far aside of `p` a stroller must be to pass what is solid there: nothing
# out in the open, growing as they come up to it
const ROUND_R := 11.0
const ROUND_AHEAD := 40.0

static func aside(m: Node2D, p: Vector2) -> float:
	# what of it is near enough to matter, as [left, right, how near]
	var spans: Array = []
	for r: Rect2 in Solids.near(m, p.y):
		var away := maxf(0.0, maxf(r.position.y - ROUND_R - p.y, p.y - r.end.y - ROUND_R))
		if away < ROUND_AHEAD:
			spans.append([r.position.x - ROUND_R, r.end.x + ROUND_R, smoothstep(ROUND_AHEAD, 0.0, away)])
	# the gap to get through is beside all of it that stands together
	var left := p.x
	var right := p.x
	var near := 0.0
	var grew := true
	while grew:
		grew = false
		for sp: Array in spans:
			if float(sp[0]) < right + 0.5 and float(sp[1]) > left - 0.5 and (float(sp[0]) < left or float(sp[1]) > right):
				left = minf(left, sp[0])
				right = maxf(right, sp[1])
				grew = true
	for sp: Array in spans:
		if float(sp[0]) < right and float(sp[1]) > left:
			near = maxf(near, sp[2])
	return ((left if p.x - left < right - p.x else right) - p.x) * near
