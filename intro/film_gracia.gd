class_name FilmGracia
extends RefCounted

# Festa de Gràcia's film, "Correfoc": the telegraph to run as the walk turns
# for home (systems/home_chase.gd plays it through intro/film_player.gd).
# Night in a narrow street of the vila in festival week, side on: low houses
# with balconies, bunting and paper lanterns strung across. The two of them
# heading home, your human on the phone. A drum booms and a banger cracks:
# her ears go up and she looks back. Round the corner come the fire devils,
# the walk's line seen side on, red and black with horned hoods, each with a
# fork of fireworks held high spraying a fountain of sparks; behind them the
# Drac de Gràcia on its bearers' legs, wings up, breathing sparks. A push in
# on her face. She spins, digs in and bolts; the leash snaps taut, your human
# is yanked off after her, and RUN! slams in with the Drac's jaws spraying
# fire across the card.

const LENGTH := FilmKit.LENGTH
const BG := Color(0.06, 0.05, 0.10)
const FEET := 640.0              # the street the pair walks on
const CORNER_X := -120.0         # the corner the correfoc comes round
const OUT_AT := 2.3              # the first devil rounds the corner
const BOLT_AT := FilmKit.BOLT_AT
const TITLE_AT := FilmKit.TITLE_AT
const DEVIL_K := 1.4
const DRAC_K := 1.7
# the walk's colours (entities/correfoc_threat.gd)
const DEVIL_RED := Color(0.85, 0.18, 0.14)
const DEVIL_BLACK := Color(0.12, 0.12, 0.15)
const DEVIL_HORN := Color(0.92, 0.88, 0.60)
const DRAGON_GREEN := Color(0.22, 0.56, 0.28)
const DRAGON_BELLY := Color(0.78, 0.72, 0.35)
const DRAGON_EYE := Color(0.95, 0.25, 0.15)
const SPARK_YELLOW := Color(0.98, 0.94, 0.40)
const SPARK_ORANGE := Color(0.96, 0.52, 0.12)
const DRUM_WOOD := Color(0.55, 0.38, 0.22)
const SKIN := Color(0.90, 0.72, 0.58)
const INK := IntroKit.INK
# the night going darker round the correfoc and its firelight on the street,
# the smoke it drags behind it, and the masks inside the devils' hoods
const NIGHT := Color(0.02, 0.02, 0.07)
const GLOOM := 0.30
const FIRELIGHT := Color(1.0, 0.56, 0.18)
const SMOKE := Color(0.42, 0.38, 0.42)
const SMOKE_LIT := Color(0.96, 0.58, 0.30)
const MASK_RED := Color(0.78, 0.12, 0.10)
const EYE_WHITE := Color(0.99, 0.94, 0.72)
# the devils, as the walk's line seen side on: [x behind the lead, far rank,
# order round the corner]
const DEVILS := [[-300.0, true, 3], [-110.0, true, 1], [-390.0, false, 4], [-200.0, false, 2], [0.0, false, 0]]
# the sound cues: [time, sound, pitch, volume dB]
const CUES := [
	[1.30, "drum", 0.8, -4.0],
	[1.45, "cracker", 1.0, -6.0],
	[1.90, "drum", 0.8, -4.0],
	[OUT_AT, "cracker", 0.9, -4.0],
	[OUT_AT + 0.15, "cracker", 1.2, -6.0],
	[2.70, "drum", 0.8, -4.0],
	[3.10, "roar", 0.7, -6.0],
	[3.50, "cracker", 1.1, -6.0],
	[4.55, "whistle", 1.3, -10.0],
	[BOLT_AT, "bark", 1.0, -3.0],
	[BOLT_AT + 0.08, "intro_taut", 1.0, -8.0],
	[TITLE_AT, "cracker", 0.6, -2.0],
]


# the camera: [centre, zoom]. On the pair; a pan back down the street when she
# looks round, held as the devils and the Drac come on; a whip to a close-up
# of her; a cut wide on the bolt that runs right with them; the card.
static func camera(t: float) -> Array:
	if t >= TITLE_AT:
		return FilmKit.card_camera(t)
	if t >= BOLT_AT:
		var cx: float = Anim.k(t, [[BOLT_AT, 900.0], [TITLE_AT, 1500.0, "in"]])
		return [Vector2(cx, 470.0), 1.0]
	var x: float = Anim.k(t, [[0.0, 600.0], [1.6, 660.0, "io"], [2.2, 220.0, "io"], [3.9, 340.0, "io"],
		[4.2, 470.0, "io"], [BOLT_AT, 520.0]])
	var y: float = Anim.k(t, [[0.0, 470.0], [2.2, 430.0, "io"], [3.9, 440.0], [4.2, 520.0, "io"]])
	var z: float = Anim.k(t, [[0.0, 1.2], [1.6, 1.25, "io"], [2.2, 0.88, "io"], [3.9, 0.96, "io"], [4.2, 1.32, "io"], [BOLT_AT, 1.42]])
	return [Vector2(x, y), z]


# where the lead devil's feet are; the line and the Drac come on behind
static func lead_x(t: float) -> float:
	return Anim.k(t, [[OUT_AT, CORNER_X], [3.9, 120.0, "out"], [BOLT_AT, 220.0], [TITLE_AT, 1350.0, "in"]])


static func draw(c: CanvasItem, t_real: float) -> void:
	if t_real >= TITLE_AT:
		_title(c, t_real)
		return
	_street(c, t_real)
	if t_real >= OUT_AT:
		_correfoc(c, Anim.twos(t_real), t_real)
	_corner(c)
	FilmKit.pair(c, t_real, FEET)
	FilmKit.fades(c, t_real)


# the vila at night: a deep blue sky, the low houses with their balconies and
# lit windows, bunting and paper lanterns across the street, the glow of the
# correfoc coming up the street before it shows
static func _street(c: CanvasItem, t: float) -> void:
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(-1600, -900.0, 4600, 1000.0 + 130.0), Color(0.08, 0.08, 0.20), Color(0.22, 0.14, 0.28))
	var wall := Color(0.66, 0.50, 0.40)
	c.draw_rect(Rect2(-1600, -60, 4600, FEET - 40.0 + 60.0), wall.darkened(0.35))
	var x := -1500.0
	var k := 0
	while x < 2800.0:
		var w := 260.0
		var tone := wall.darkened(0.25 + 0.12 * float(k % 3))
		c.draw_rect(Rect2(x, -20.0 - float(k % 2) * 60.0, w - 6.0, FEET - 20.0 + float(k % 2) * 60.0), tone)
		for fl in range(2):
			var wy := 60.0 + float(fl) * 220.0
			var win := Rect2(x + 70.0, wy, 110.0, 150.0)
			c.draw_rect(win.grow(6.0), tone.darkened(0.25))
			c.draw_rect(win, Color(1.0, 0.82, 0.48) if (k + fl) % 3 != 1 else Color(0.18, 0.16, 0.22))
			# a balcony, its rail and a flag hung over it
			c.draw_rect(Rect2(x + 54.0, wy + 150.0, 142.0, 10.0), INK)
			for r in range(6):
				c.draw_line(Vector2(x + 60.0 + float(r) * 26.0, wy + 110.0), Vector2(x + 60.0 + float(r) * 26.0, wy + 150.0), INK, 3.0)
			c.draw_line(Vector2(x + 54.0, wy + 110.0), Vector2(x + 196.0, wy + 110.0), INK, 4.0)
			if (k + fl) % 2 == 0:
				for s in range(4):
					c.draw_rect(Rect2(x + 100.0 + float(s) * 12.0, wy + 112.0, 12.0, 60.0),
						Color(0.95, 0.80, 0.20) if s % 2 == 0 else Color(0.80, 0.16, 0.16))
		x += w
		k += 1
	# the correfoc's glow, up the street on the left, flickering, before it shows
	var glow := Anim.span(t, FilmKit.HEAR_AT, OUT_AT) * (0.6 + 0.4 * sin(t * 23.0) * sin(t * 7.0))
	if glow > 0.0:
		_glow(c, Vector2(CORNER_X - 300.0, FEET - 200.0), 520.0, Color(FIRELIGHT, 0.4 * glow))
	# bunting and lanterns strung across
	for line_y: float in [-40.0, 120.0]:
		var xx := -1500.0
		var i := 0
		while xx < 2800.0:
			var y0 := line_y + sin(xx * 0.004) * 30.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(xx, y0), Vector2(xx + 40.0, y0), Vector2(xx + 20.0, y0 + 40.0)]),
				[Color(0.95, 0.80, 0.20), Color(0.80, 0.16, 0.16), Color(0.25, 0.50, 0.85), Color(0.30, 0.70, 0.35)][i % 4])
			if i % 5 == 2:
				c.draw_circle(Vector2(xx + 20.0, y0 + 70.0), 22.0, Color(1.0, 0.70, 0.30, 0.9))
				IntroScenery.glow(c, Vector2(xx + 20.0, y0 + 70.0), 70.0, Color(1.0, 0.70, 0.30, 0.5))
			xx += 52.0
			i += 1
		c.draw_line(Vector2(-1600, line_y), Vector2(3000, line_y), Color(0.2, 0.2, 0.22), 2.0)
	# the street
	c.draw_rect(Rect2(-1600, FEET - 40.0, 4600, 600.0), Color(0.36, 0.34, 0.38))
	for px in range(-15, 30):
		c.draw_line(Vector2(float(px) * 120.0, FEET - 40.0), Vector2(float(px) * 120.0 - 50.0, FEET + 200.0),
			Color(0.30, 0.28, 0.32), 2.0)


# the corner house they come round, in front of the procession
static func _corner(c: CanvasItem) -> void:
	c.draw_rect(Rect2(CORNER_X - 900.0, -300.0, 780.0, FEET - 40.0 + 300.0), Color(0.40, 0.30, 0.26))
	c.draw_rect(Rect2(CORNER_X - 140.0, -300.0, 20.0, FEET - 40.0 + 300.0), Color(0.30, 0.22, 0.20))


# the correfoc coming down the street: the Drac first (it is behind them),
# then the devils, the far rank a step smaller, each one round the corner in
# its turn
static func _correfoc(c: CanvasItem, t: float, t_real: float) -> void:
	var lx := lead_x(t)
	# the street sinks into the night round them, and their fire lights it up
	var come := Anim.span(t, OUT_AT, OUT_AT + 0.8)
	c.draw_rect(Rect2(-1600, -900, 4600, 2400), Color(NIGHT, GLOOM * come))
	var flick := 0.85 + 0.15 * sin(t_real * 21.0) * sin(t_real * 9.0)
	_glow(c, Vector2(lx - 150.0, FEET - 220.0), 620.0, Color(FIRELIGHT, 0.42 * come * flick))
	_glow(c, Vector2(lx - 150.0, FEET + 20.0), 420.0, Color(FIRELIGHT, 0.30 * come * flick))
	_smoke(c, lx, t_real, come)
	var drac_out := Anim.span(t, OUT_AT + 0.5, OUT_AT + 1.0)
	if drac_out > 0.0:
		drac(c, Vector2(lerpf(CORNER_X - 200.0, lx - 330.0, drac_out), FEET - 40.0), DRAC_K * 0.92, t_real)
	for st: Array in DEVILS:
		var out := Anim.span(t, OUT_AT + float(st[2]) * 0.1, OUT_AT + float(st[2]) * 0.1 + 0.3)
		if out <= 0.0:
			continue
		var far: bool = st[1]
		var k := DEVIL_K * (0.88 if far else 1.0)
		var feet := FEET - (18.0 if far else 0.0)
		devil(c, Vector2(lerpf(CORNER_X, lx + float(st[0]), out), feet), k, t_real + float(st[0]) * 0.01)


# a fire devil side on, facing right: red and black, a horned hood, the fork
# of fireworks held high and forward spraying its fountain of sparks
static func devil(c: CanvasItem, at: Vector2, k: float, t: float) -> void:
	var pose := {
		"stride": t * 12.0, "stride_amp": 1.0, "phone": 0.0, "lean": 0.12, "head": -0.2, "reach": 1.0, "lift": 0.0,
		"skin": SKIN, "shirt": DEVIL_RED, "trousers": DEVIL_BLACK, "hair": DEVIL_BLACK, "shoe": DEVIL_BLACK,
	}
	var hand := IntroKit.human(c, at, k, 1.0, Vector2.ONE, pose, 0.0, at.y)
	# the hood over the head, its horns, a painted face
	var up := Vector2.UP.rotated(0.12)
	var head := at + (up * 94.0 + Vector2(0.0, -98.0) + Vector2(4.0, -16.0)) * k
	c.draw_colored_polygon(MillieSide.ellipse(head + Vector2(-4, -2) * k, Vector2(24, 26) * k), DEVIL_BLACK)
	for s: float in [-1.0, 1.0]:
		var base := head + Vector2(s * 12.0 - 2.0, -16.0) * k
		c.draw_colored_polygon(PackedVector2Array([base + Vector2(-5, 0) * k, base + Vector2(5, 0) * k,
			base + Vector2(s * 12.0, -24.0) * k]), DEVIL_HORN)
	# the mask in the hood's opening: red, a slanted eye under a brow drawn
	# down, a wide grin of teeth
	var face := head + Vector2(10, 6) * k
	c.draw_colored_polygon(MillieSide.ellipse(face, Vector2(11, 13) * k), MASK_RED)
	c.draw_colored_polygon(PackedVector2Array([face + Vector2(-1, -6) * k, face + Vector2(9, -9) * k,
		face + Vector2(8, -4) * k, face + Vector2(1, -3) * k]), EYE_WHITE)
	c.draw_circle(face + Vector2(6, -6) * k, 1.6 * k, INK)
	c.draw_line(face + Vector2(-3, -9) * k, face + Vector2(11, -13) * k, INK, 2.6 * k)
	c.draw_colored_polygon(PackedVector2Array([face + Vector2(-2, 3) * k, face + Vector2(11, 1) * k,
		face + Vector2(8, 8) * k, face + Vector2(0, 7) * k]), EYE_WHITE)
	for tth in range(3):
		var tx := float(tth) * 3.6
		c.draw_line(face + Vector2(1.0 + tx, 2.6 - tx * 0.15) * k, face + Vector2(1.0 + tx, 7.4 - tx * 0.1) * k, INK, 1.2 * k)
	# the fork, up and forward, and the fountain off its wheel
	var tip := hand + Vector2(64.0, -88.0) * k
	c.draw_line(hand, tip, DRUM_WOOD, 6.0 * k)
	c.draw_line(tip, tip + Vector2(-12.0, -18.0) * k, DRUM_WOOD, 4.0 * k)
	c.draw_line(tip, tip + Vector2(14.0, -16.0) * k, DRUM_WOOD, 4.0 * k)
	sparks(c, tip + Vector2(0, -14) * k, t, k, Vector2(0.6, -1.0), 22)


# a fountain of sparks off `at`, sprayed along `dir`, falling as they go
static func sparks(c: CanvasItem, at: Vector2, t: float, k: float, dir: Vector2, n: int) -> void:
	_glow(c, at, 70.0 * k, Color(1.0, 0.70, 0.25, 0.55))
	# the wheel spinning on the fork, its burning spokes
	for sp in range(4):
		var a := t * 24.0 + float(sp) * TAU / 4.0
		c.draw_line(at, at + Vector2.from_angle(a) * 12.0 * k, Color(1.0, 0.95, 0.70), 3.0 * k)
	c.draw_circle(at, 6.0 * k, Color(1.0, 0.98, 0.85))
	# the fountain: each spark a streak along its flight, falling and fading
	var d := dir.normalized()
	for p in range(n):
		var f := fposmod(t * 1.9 + float(p) / float(n), 1.0)
		var spread := d.rotated(sin(float(p) * 2.37) * 1.1)
		var pos := at + spread * f * 150.0 * k + Vector2(0, f * f * 120.0) * k
		var vel := spread * 150.0 + Vector2(0, 2.0 * f * 120.0)
		var col := SPARK_YELLOW if p % 2 == 0 else SPARK_ORANGE
		c.draw_line(pos - vel.normalized() * (10.0 * (1.0 - f) + 3.0) * k, pos, Color(col, 1.0 - f * 0.6), (3.0 * (1.0 - f) + 1.0) * k)


# the Drac de Gràcia side on, facing right, on its bearers' legs: the long
# green scaled body with its ridge, wings up, the neck rising to the head with
# its horns and red eye, jaws open breathing sparks, the tail curling behind
static func drac(c: CanvasItem, at: Vector2, k: float, t: float) -> void:
	var bob := sin(t * 6.0) * 6.0 * k
	var o := at - Vector2(0.0, bob)
	var p := func(v: Vector2) -> Vector2: return o + v * k
	c.draw_colored_polygon(MillieSide.ellipse(at + Vector2(0, 4) * k, Vector2(200, 12) * k), Color(0, 0, 0, 0.35))
	# the bearers' legs under the skirt, in step
	for i in range(4):
		var lx := -120.0 + float(i) * 80.0
		var sw := sin(t * 12.0 + float(i) * 1.7) * 14.0
		c.draw_line(p.call(Vector2(lx, -70)), p.call(Vector2(lx + sw, 0)), DEVIL_BLACK, 14.0 * k)
		c.draw_line(p.call(Vector2(lx + 22, -70)), p.call(Vector2(lx + 22 - sw, 0)), DEVIL_BLACK.lightened(0.1), 14.0 * k)
	# the tail, whipping, an arrowhead on its end
	var spine := PackedVector2Array()
	for i in range(6):
		var f := float(i) / 5.0
		spine.append(Vector2(-150.0 - f * 170.0, -128.0 - sin(f * 3.4 + t * 3.0) * 34.0 * (0.4 + f) - f * 42.0))
	c.draw_colored_polygon(Transform2D(0.0, Vector2(k, k), 0.0, o) * IntroScenery.ribbon(spine, PackedFloat32Array([42, 31, 23, 16, 11, 7])), INK)
	c.draw_colored_polygon(Transform2D(0.0, Vector2(k, k), 0.0, o) * IntroScenery.ribbon(spine, PackedFloat32Array([38, 27, 19, 12, 7, 3.5])), DRAGON_GREEN.darkened(0.12))
	var td := (spine[5] - spine[4]).normalized()
	var arrow := PackedVector2Array([spine[5] + td * 46.0, spine[5] + td.orthogonal() * 25.0 - td * 8.0, spine[5] + td * 4.0, spine[5] - td.orthogonal() * 25.0 - td * 8.0])
	c.draw_colored_polygon(Transform2D(0.0, Vector2(k, k), 0.0, o) * arrow, INK)
	for i in range(4):
		arrow[i] = spine[5] + td * 12.0 + (arrow[i] - spine[5] - td * 12.0) * 0.72
	c.draw_colored_polygon(Transform2D(0.0, Vector2(k, k), 0.0, o) * arrow, DRAGON_BELLY)
	# the wing behind, the body with its skirt, the wing in front, beating
	var flap := sin(t * 5.0) * 0.22
	var wing := IntroScenery._mesh(["drac_wing"], _build_wing)
	c.draw_mesh(wing, null, Transform2D(flap * 0.8 + 0.30, Vector2(k, k) * 0.86, 0.0, p.call(Vector2(40, -176))), Color(0.62, 0.62, 0.70))
	c.draw_mesh(IntroScenery._mesh(["drac_body"], _build_body), null, Transform2D(0.0, Vector2(k, k), 0.0, o))
	c.draw_mesh(wing, null, Transform2D(flap, Vector2(k, k), 0.0, p.call(Vector2(-6, -168))))
	# the head on its neck, reared up, nodding; the jaw working under it
	var jaw := 0.25 + 0.15 * sin(t * 8.0)
	var nod := sin(t * 3.0) * 0.05
	var hd: Vector2 = p.call(Vector2(225, -270))
	var head := Transform2D(nod, Vector2(k, k), 0.0, hd)
	c.draw_mesh(IntroScenery._mesh(["drac_jaw"], _build_jaw), null, head * Transform2D(jaw * 1.1 - 0.06, Vector2(-18, 8)))
	c.draw_mesh(IntroScenery._mesh(["drac_head"], _build_head), null, head)
	var ea: Vector2 = head * Vector2(12, -20)
	_glow(c, ea, 34.0 * k, Color(DRAGON_EYE, 0.6))
	c.draw_colored_polygon(head * PackedVector2Array([Vector2(-3, -26), Vector2(10, -26), Vector2(27, -17), Vector2(18, -10), Vector2(5, -12)]), INK)
	c.draw_colored_polygon(head * PackedVector2Array([Vector2(1, -23), Vector2(10, -23), Vector2(23, -16), Vector2(16, -12.5), Vector2(6, -14.5)]), Color(1.0, 0.62, 0.20))
	c.draw_colored_polygon(head * MillieSide.ellipse(Vector2(13, -18), Vector2(2.6, 5.2), 0.2, 10), DRAGON_EYE.darkened(0.55))
	c.draw_colored_polygon(head * IntroScenery.smooth(PackedVector2Array([Vector2(-12, -38), Vector2(8, -35), Vector2(34, -22), Vector2(32, -16), Vector2(12, -25), Vector2(-8, -29)])), DRAGON_GREEN.darkened(0.45))
	sparks(c, hd + Vector2(84, 10 + 20.0 * jaw) * k, t, k * 1.2, Vector2(1.0, 0.15), 28)


# the papier-mache body: scales over a barrel, a ridge of plates down the back,
# a banded belly and the red skirt that hides the bearers
static func _build_body(b: SceneWalkies.Tris) -> void:
	var lit := DRAGON_GREEN.lightened(0.20)
	var dark := DRAGON_GREEN.darkened(0.34)
	for i in range(13):
		var x := -188.0 + float(i) * 25.0
		var y := -170.0 - sin((float(i) + 1.5) / 15.0 * PI) * 28.0
		var h := 26.0 + 16.0 * sin((float(i) + 0.5) / 13.0 * PI)
		b.inked(PackedVector2Array([Vector2(x - 6, y + 12), Vector2(x + 2, y - h), Vector2(x + 25, y + 8)]), DRAGON_BELLY, 3.0, INK)
		b.tri(Vector2(x + 6, y + 10), Vector2(x + 2, y - h), Vector2(x + 25, y + 8), DRAGON_BELLY.darkened(0.22), DRAGON_BELLY.darkened(0.22), DRAGON_BELLY.darkened(0.22))
	# the neck comes out of the same barrel
	var shape := IntroScenery.smooth(PackedVector2Array([Vector2(-206, -138), Vector2(-170, -180), Vector2(-90, -200), Vector2(0, -198), Vector2(76, -186), Vector2(126, -200),
		Vector2(156, -244), Vector2(180, -286), Vector2(214, -278), Vector2(222, -246), Vector2(204, -200), Vector2(180, -140), Vector2(140, -88), Vector2(20, -68), Vector2(-120, -70), Vector2(-190, -94)]))
	b.inked(shape, DRAGON_GREEN, 5.0, INK)
	b.clip(shape, IntroScenery.smooth(PackedVector2Array([Vector2(-230, -120), Vector2(-120, -128), Vector2(20, -122), Vector2(110, -136), Vector2(166, -196), Vector2(200, -262), Vector2(250, -270), Vector2(230, -160), Vector2(150, -50), Vector2(-220, -50)])), dark)
	# the belly's bands, up the front of the neck
	var belly := IntroScenery.ribbon(PackedVector2Array([Vector2(-130, -80), Vector2(20, -78), Vector2(118, -100), Vector2(172, -158), Vector2(200, -218), Vector2(212, -262)]), PackedFloat32Array([8, 18, 22, 19, 14, 9]))
	b.clip(shape, belly, DRAGON_BELLY)
	for i in range(11):
		var f := float(i) / 10.0
		var q := Vector2(-90, -78).bezier_interpolate(Vector2(80, -70), Vector2(170, -120), Vector2(210, -256), f)
		var n := Vector2(0.0, 1.0).rotated(-1.15 * f)
		b.clip(shape, IntroScenery.ribbon(PackedVector2Array([q - n * 24.0, q, q + n * 24.0]), PackedFloat32Array([1.0, 1.8, 1.0])), DRAGON_BELLY.darkened(0.35))
	# the scales, in rows, each a lit crescent with its shadow
	for row in range(4):
		for i in range(12):
			var q := Vector2(-176.0 + float(i) * 25.0 + (12.0 if row % 2 == 1 else 0.0), -178.0 + float(row) * 17.0)
			if q.x > 100.0 or q.x < -186.0 + float(row) * 6.0:
				continue
			var arc := PackedVector2Array([q + Vector2(-11, -2), q + Vector2(-7, 7), q + Vector2(0, 10), q + Vector2(7, 7), q + Vector2(11, -2)])
			b.clip(shape, IntroScenery.ribbon(arc, PackedFloat32Array([0.6, 1.8, 2.2, 1.8, 0.6]), 3), DRAGON_GREEN.darkened(0.36))
			b.clip(shape, IntroScenery.ribbon(PackedVector2Array([q + Vector2(-6, 0), q + Vector2(-2, 4), q + Vector2(3, 4)]), PackedFloat32Array([0.6, 1.8, 0.6]), 3), lit)
	b.clip(shape, IntroScenery.ribbon(PackedVector2Array([Vector2(-160, -176), Vector2(-80, -194), Vector2(10, -191), Vector2(90, -180), Vector2(134, -200), Vector2(164, -246), Vector2(186, -280)]), PackedFloat32Array([1, 4, 4, 3, 4, 4, 2])), lit)
	# the skirt, scalloped and fringed with gold
	b.rect(Rect2(-190, -96, 346, 34), INK)
	b.rect(Rect2(-186, -92, 338, 26), Color(0.80, 0.16, 0.16))
	b.rect(Rect2(-186, -92, 338, 6), Color(0.96, 0.78, 0.30))
	for i in range(17):
		b.oval(Vector2(-176.0 + float(i) * 20.0, -64), Vector2(11, 11), INK, 12)
		b.oval(Vector2(-176.0 + float(i) * 20.0, -67), Vector2(8, 9), Color(0.80, 0.16, 0.16).darkened(0.12) if i % 2 == 0 else Color(0.96, 0.78, 0.30), 12)


# a wing about its shoulder: a bat's, the skin slung between four fingers
static func _build_wing(b: SceneWalkies.Tris) -> void:
	var tips := PackedVector2Array([Vector2(-150, -10), Vector2(-168, -82), Vector2(-128, -146), Vector2(-52, -176)])
	var skin := PackedVector2Array([Vector2(10, 6), Vector2(-60, 14), tips[0], Vector2(-126, -48), tips[1], Vector2(-122, -98), tips[2], Vector2(-76, -128), tips[3], Vector2(-6, -92), Vector2(22, -22)])
	b.inked(skin, Color(0.72, 0.18, 0.16), 4.5, INK)
	for i in range(3):
		b.clip(skin, PackedVector2Array([Vector2(4, -20), tips[i], tips[i].lerp(tips[i + 1], 0.42)]), Color(0.54, 0.11, 0.14))
	for i in range(4):
		var mid := tips[i] * 0.5 + tips[i].orthogonal().normalized() * -9.0
		b.poly(IntroScenery.ribbon(PackedVector2Array([Vector2(4, -10), mid, tips[i]]), PackedFloat32Array([9, 6.5, 3.5])), INK)
		b.poly(IntroScenery.ribbon(PackedVector2Array([Vector2(4, -10), mid, tips[i]]), PackedFloat32Array([5.5, 3.5, 1.0])), DRAGON_GREEN)
	b.oval(Vector2(4, -10), Vector2(17, 17), INK, 16)
	b.oval(Vector2(4, -10), Vector2(13, 13), DRAGON_GREEN.lightened(0.08), 16)


# the jaw about its hinge, tongue and all
static func _build_jaw(b: SceneWalkies.Tris) -> void:
	b.poly(PackedVector2Array([Vector2(-8, -10), Vector2(86, -8), Vector2(92, 6), Vector2(-6, 14)]), Color(0.40, 0.05, 0.08))
	b.poly(IntroScenery.ribbon(PackedVector2Array([Vector2(16, 3), Vector2(50, -4), Vector2(78, 1), Vector2(104, -9)]), PackedFloat32Array([6, 6, 4, 1])), Color(0.92, 0.32, 0.30))
	for i in range(5):
		var x := 26.0 + float(i) * 13.0
		b.tri(Vector2(x, 6), Vector2(x + 10, 6), Vector2(x + 6, -9), Color(1.0, 0.98, 0.90), Color(1.0, 0.98, 0.90), Color(1.0, 0.98, 0.90))
	var shape := IntroScenery.smooth(PackedVector2Array([Vector2(-22, -8), Vector2(6, 2), Vector2(50, 4), Vector2(92, -1), Vector2(97, 9), Vector2(76, 19), Vector2(34, 23), Vector2(-10, 22)]))
	b.inked(shape, DRAGON_GREEN.darkened(0.16), 3.5, INK)
	b.clip(shape, PackedVector2Array([Vector2(-30, 14), Vector2(100, 11), Vector2(100, 40), Vector2(-30, 40)]), DRAGON_BELLY.darkened(0.12))
	for i in range(3):
		var bx := 62.0 - float(i) * 20.0
		b.inked(PackedVector2Array([Vector2(bx, 18), Vector2(bx + 12, 17), Vector2(bx - 2, 36)]), DRAGON_BELLY, 2.0, INK)


# the head about its middle: horns, a frill, a long muzzle and its fangs
static func _build_head(b: SceneWalkies.Tris) -> void:
	for i in range(4):
		var a := 2.35 + float(i) * 0.36
		var q := Vector2(-34, -8) + Vector2.from_angle(a) * 16.0
		b.inked(PackedVector2Array([q + Vector2.from_angle(a + 1.5) * 11.0, q + Vector2.from_angle(a) * 42.0, q + Vector2.from_angle(a - 1.5) * 11.0]), Color(0.86, 0.24, 0.18), 3.0, INK)
	for far: bool in [true, false]:
		var off := Vector2(20, -2) if far else Vector2.ZERO
		var horn := PackedVector2Array([Vector2(-20, -28) + off, Vector2(-34, -54) + off, Vector2(-62, -72) + off, Vector2(-92, -76) + off])
		b.inked(IntroScenery.ribbon(horn, PackedFloat32Array([10, 8, 5, 0.8])), DEVIL_HORN.darkened(0.25) if far else DEVIL_HORN, 3.0, INK)
		if not far:
			for i in range(4):
				var q := horn[0].lerp(horn[1], 0.25 + float(i) * 0.25)
				b.line(q + Vector2(-8, 3), q + Vector2(7, -5), DEVIL_HORN.darkened(0.40), 1.8)
	var shape := IntroScenery.smooth(PackedVector2Array([Vector2(-46, -24), Vector2(-14, -42), Vector2(18, -38), Vector2(40, -20), Vector2(62, -18), Vector2(80, -26), Vector2(96, -16), Vector2(98, -2),
		Vector2(76, 5), Vector2(34, 5), Vector2(-4, 10), Vector2(-30, 26), Vector2(-52, 12)]))
	# fangs behind the lip
	for i in range(6):
		var x := 16.0 + float(i) * 13.0
		var len := 21.0 if i == 5 else (11.0 + float(i % 2) * 4.0)
		b.inked(PackedVector2Array([Vector2(x, 0), Vector2(x + 11, 0), Vector2(x + 6, 3.0 + len)]), Color(1.0, 0.98, 0.90), 1.6, INK)
	b.inked(shape, DRAGON_GREEN, 3.5, INK)
	b.clip(shape, IntroScenery.smooth(PackedVector2Array([Vector2(-60, 0), Vector2(-20, -4), Vector2(30, -4), Vector2(70, -6), Vector2(104, -8), Vector2(100, 14), Vector2(-60, 40)])), DRAGON_GREEN.darkened(0.30))
	b.clip(shape, IntroScenery.smooth(PackedVector2Array([Vector2(-30, -36), Vector2(-12, -40), Vector2(18, -35), Vector2(38, -20), Vector2(60, -16), Vector2(80, -23), Vector2(80, -18), Vector2(58, -11), Vector2(34, -15), Vector2(12, -30)])), DRAGON_GREEN.lightened(0.24))
	b.oval(Vector2(85, -15), Vector2(5, 3.6), DRAGON_GREEN.darkened(0.65), 12)
	for i in range(5):
		b.oval(Vector2(-30.0 + float(i % 3) * 11.0, -6.0 + float(i / 3) * 10.0), Vector2(3.6, 2.8), DRAGON_GREEN.lightened(0.14), 10)


# a round glow fading to nothing at `r`: one fan whose corner colours the GPU
# blends, never a stack of discs
static func _glow(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([at])
	var cols := PackedColorArray([col])
	for i in range(25):
		pts.append(at + Vector2.from_angle(TAU * float(i) / 24.0) * r)
		cols.append(Color(col, 0.0))
	for i in range(24):
		c.draw_polygon(PackedVector2Array([pts[0], pts[i + 1], pts[i + 2]]),
			PackedColorArray([cols[0], cols[i + 1], cols[i + 2]]))


# the smoke the correfoc drags behind it: puffs rolling up and back off the
# fire, lit orange underneath and grey on top, thinning as they climb
static func _smoke(c: CanvasItem, lx: float, t: float, a: float) -> void:
	if a <= 0.0:
		return
	for i in range(14):
		var h := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var f := fposmod(t * 0.35 + h, 1.0)
		var at := Vector2(lx - 520.0 + h * 560.0 - f * 160.0, FEET - 260.0 - f * 260.0)
		var r := (60.0 + 60.0 * h) * (0.7 + f * 0.8)
		var fade := a * (1.0 - f) * 0.55
		IntroScenery.billow(c, at, r, SMOKE, SMOKE_LIT, fade, h * 6.0 + f)


# the card: the street gone dark and smoky behind RUN!, lit orange from the
# fire below, the Drac's head in from the left, jaws wide, spraying its sparks
# across the frame
static func _title(c: CanvasItem, t: float) -> void:
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(-200, 0.0, 1680, 720.0 + 104.0), Color(0.10, 0.07, 0.16), Color(0.86, 0.36, 0.14))
	FilmKit.rays(c, t, Vector2(340, 430))
	_glow(c, Vector2(500.0, 820.0), 700.0, Color(FIRELIGHT, 0.6))
	# the street's roofs and balconies black against the glow
	var x := -200.0
	var k := 0
	var house := Color(0.07, 0.05, 0.08)
	while x < 1500.0:
		var top := 380.0 + float(k % 3) * 36.0
		c.draw_rect(Rect2(x, top, 230.0, 800.0), house)
		c.draw_rect(Rect2(x - 6.0, top - 10.0, 242.0, 12.0), house)
		for fl in range(2):
			var wy := top + 50.0 + float(fl) * 150.0
			if (k + fl) % 3 != 1:
				c.draw_rect(Rect2(x + 80.0, wy, 64.0, 90.0), Color(1.0, 0.72, 0.36, 0.85))
			# the balcony's rail across it, black
			c.draw_line(Vector2(x + 66.0, wy + 62.0), Vector2(x + 158.0, wy + 62.0), house, 5.0)
			for r in range(5):
				c.draw_line(Vector2(x + 70.0 + float(r) * 21.0, wy + 62.0), Vector2(x + 70.0 + float(r) * 21.0, wy + 92.0), house, 3.0)
			c.draw_rect(Rect2(x + 62.0, wy + 90.0, 100.0, 8.0), house)
		x += 236.0
		k += 1
	_smoke(c, 620.0, t, 0.7)
	var d := t - TITLE_AT
	drac(c, Vector2(-520.0 + d * 120.0, 1140.0), 2.6, t)
	FilmKit.slam(c, t, "RUN!", Vector2(900, 210))
	IntroKit.fade(c, 1.0 - Anim.span(t, TITLE_AT, TITLE_AT + 0.2), Color(1.0, 0.95, 0.85))
