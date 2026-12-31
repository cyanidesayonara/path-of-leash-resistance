class_name FilmCremada
extends RefCounted

# La Cremada's film, "El Dimoni": the telegraph to run as the walk turns for
# home (systems/home_chase.gd plays it through intro/film_player.gd).
# Badalona's beach on the Nit del Dimoni, side on: the night sea, the Pont del
# Petroli running out on its legs with its lamps, the town behind. The two of
# them heading home along the sand, your human on the phone, past the Dimoni
# enthroned on his float, dark and waiting to be burned. A fizz: his crown
# sparks, and her ears go up. His eyes light. Fire runs round the float, the
# brake cracks and he lurches, then rolls after them, his fork spraying, and a
# rocket bursts over their heads. A push in on her face. She spins, digs in
# and bolts; the leash snaps taut, your human is yanked off after her, and
# RUN! slams in under his grin, the fireworks bursting across the card.

const LENGTH := FilmKit.LENGTH
const BG := Color(0.05, 0.05, 0.12)
const FEET := 640.0              # the sand the pair walks on
const DIMONI_X := -60.0          # where the float stands, behind them
const LIGHT_AT := 2.05           # his eyes light
const FIRE_AT := 2.35            # the float catches
const ROLL_AT := 2.7             # the brake gives
const ROCKET_AT := 3.0           # the first rocket goes up
const BURST_AT := 3.45           # and bursts over them
const BOLT_AT := FilmKit.BOLT_AT
const TITLE_AT := FilmKit.TITLE_AT
const K := 1.05
# the walk's colours (entities/dimoni_threat.gd)
const DEVIL := Color(0.80, 0.14, 0.10)
const DEVIL_DARK := Color(0.50, 0.07, 0.06)
const DEVIL_BLACK := Color(0.10, 0.08, 0.08)
const HORN := Color(0.96, 0.80, 0.34)
const TEETH := Color(0.98, 0.95, 0.86)
const EYE := Color(1.0, 0.92, 0.30)
const DECK := Color(0.40, 0.27, 0.16)
const SKIRT := Color(0.78, 0.16, 0.12)
const SKIRT_GOLD := Color(0.95, 0.74, 0.22)
const WHEEL := Color(0.10, 0.09, 0.08)
const FLAME := Color(1.0, 0.56, 0.12)
const FLAME_CORE := Color(1.0, 0.90, 0.46)
const FLAME_DEEP := Color(0.92, 0.26, 0.06)
const SPARK_YELLOW := Color(0.98, 0.94, 0.40)
const SPARK_ORANGE := Color(0.96, 0.52, 0.12)
const SAND := Color(0.52, 0.46, 0.40)
const SEA := Color(0.08, 0.12, 0.24)
const INK := IntroKit.INK
const ShapeBatch := preload("res://systems/shape_batch.gd")
# the sound cues: [time, sound, pitch, volume dB]
const CUES := [
	[1.30, "hiss", 1.4, -8.0],
	[1.70, "hiss", 1.6, -6.0],
	[LIGHT_AT, "strain", 0.9, -6.0],
	[FIRE_AT, "cracker", 0.8, -4.0],
	[ROLL_AT, "thud", 0.85, -2.0],
	[ROCKET_AT, "whistle", 1.6, -8.0],
	[BURST_AT, "cracker", 1.0, -2.0],
	[BURST_AT + 0.12, "cracker", 1.3, -6.0],
	[4.40, "cracker", 1.1, -6.0],
	[BOLT_AT, "bark", 1.0, -3.0],
	[BOLT_AT + 0.08, "intro_taut", 1.0, -8.0],
	[TITLE_AT, "cracker", 0.8, -2.0],
]


# the camera: [centre, zoom]. On the pair; a pan back along the beach to the
# Dimoni as she looks round, held as he lights and lurches; up with the
# rocket; a whip to a close-up of her; a cut wide on the bolt that runs right
# with them; the card.
static func camera(t: float) -> Array:
	if t >= TITLE_AT:
		return FilmKit.card_camera(t)
	if t >= BOLT_AT:
		var cx: float = Anim.k(t, [[BOLT_AT, 900.0], [TITLE_AT, 1500.0, "in"]])
		return [Vector2(cx, 470.0), 1.0]
	var x: float = Anim.k(t, [[0.0, 600.0], [1.6, 640.0, "io"], [2.1, 260.0, "io"], [3.0, 380.0, "io"],
		[3.45, 520.0, "io"], [3.9, 560.0, "io"], [4.2, 430.0, "io"], [BOLT_AT, 470.0]])
	var y: float = Anim.k(t, [[0.0, 470.0], [2.1, 330.0, "io"], [3.0, 330.0], [3.45, 280.0, "io"], [3.9, 400.0, "io"],
		[4.2, 410.0, "io"]])
	var z: float = Anim.k(t, [[0.0, 1.2], [1.6, 1.25, "io"], [2.1, 0.84, "io"], [3.45, 0.8, "io"], [3.9, 0.92, "io"],
		[4.2, 1.02, "io"], [BOLT_AT, 1.1]])
	return [Vector2(x, y), z]


# where the front of the float is: still, then rolling after them
static func float_x(t: float) -> float:
	return Anim.k(t, [[ROLL_AT, DIMONI_X], [ROLL_AT + 0.25, DIMONI_X + 30.0, "in"], [BOLT_AT, DIMONI_X + 260.0],
		[TITLE_AT, DIMONI_X + 1200.0, "in"]])


static func draw(c: CanvasItem, t_real: float) -> void:
	if t_real >= TITLE_AT:
		_title(c, t_real)
		return
	_beach(c, t_real)
	dimoni(c, Vector2(float_x(t_real), FEET - 40.0), K, t_real, _lit(t_real), _burning(t_real))
	FilmKit.pair(c, t_real, FEET)
	_rocket(c, t_real)
	FilmKit.fades(c, t_real)


static func _lit(t: float) -> float:
	return Anim.span(t, LIGHT_AT, LIGHT_AT + 0.15)


static func _burning(t: float) -> float:
	return Anim.span(t, FIRE_AT, FIRE_AT + 0.3)


# Badalona's beach at night: the sky, the moon, the sea with the Pont del
# Petroli on its legs and its lamps, the town's lights on the far left, the
# promenade wall behind the sand, and the sand
static func _beach(c: CanvasItem, t: float) -> void:
	# one smooth gradient: flat bands showed their steps
	var hz := 300.0
	IntroKit.vgrad(c, Rect2(-1600, -900.0, 4600, 900.0 + hz), Color(0.03, 0.04, 0.15), Color(0.34, 0.22, 0.40))
	for i in range(90):
		var sx := -1500.0 + fposmod(float(i) * 397.0, 4400.0)
		var sy := -840.0 + fposmod(float(i) * 211.0, 960.0)
		var tw := 0.45 + 0.4 * sin(t * 2.0 + float(i) * 1.9)
		c.draw_circle(Vector2(sx, sy), 1.4 + 1.2 * fposmod(float(i) * 0.37, 1.0), Color(0.95, 0.94, 1.0, tw))
	var moon := Vector2(1500.0, -120.0)
	IntroScenery.glow(c, moon, 420.0, Color(0.80, 0.82, 1.0, 0.34))
	c.draw_circle(moon, 60.0, Color(0.97, 0.95, 0.86))
	for cr: Vector3 in [Vector3(-18, -14, 14), Vector3(16, 8, 19), Vector3(-10, 26, 10), Vector3(26, -26, 8)]:
		c.draw_circle(moon + Vector2(cr.x, cr.y), cr.z, Color(0.89, 0.87, 0.80))
	for i in range(4):
		IntroScenery.cloud(c, Vector2(-700.0 + float(i) * 860.0 + t * 6.0, 60.0 - float((i * 3) % 4) * 90.0), 190.0, i, Color(0.42, 0.36, 0.58), Color(0.27, 0.22, 0.42), 0.55)
	# Badalona along the shore, its windows lit, and Sant Adria's three
	# chimneys standing over the far end
	var town := Color(0.13, 0.11, 0.23)
	for k in range(3):
		var chx := -470.0 + float(k) * 62.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(chx - 11, hz), Vector2(chx - 8, hz - 330.0), Vector2(chx + 8, hz - 330.0), Vector2(chx + 11, hz)]), Color(0.17, 0.14, 0.28))
		IntroScenery.glow(c, Vector2(chx, hz - 334.0), 16.0, Color(1.0, 0.25, 0.20, 0.5 + 0.4 * sin(t * 3.0)))
	for i in range(30):
		var tx := -1600.0 + float(i) * 58.0
		var th := 60.0 + 95.0 * fposmod(sin(float(i) * 7.7) * 43.7, 1.0)
		c.draw_rect(Rect2(tx, hz - th, 56.0, th + 4.0), town if i % 2 == 0 else town.lightened(0.04))
		for wy in range(int((th - 14.0) / 17.0)):
			for wx in range(3):
				if fposmod(sin(float(i * 31 + wy * 7 + wx * 13)) * 43758.5, 1.0) < 0.34:
					c.draw_rect(Rect2(tx + 9.0 + float(wx) * 15.0, hz - th + 11.0 + float(wy) * 17.0, 7.0, 9.0), Color(1.0, 0.80, 0.46, 0.85))
	# the sea to the horizon, the sky's last colour lying on it far out
	IntroKit.vgrad(c, Rect2(-1600, hz, 4600, FEET - hz), Color(0.24, 0.20, 0.40), SEA.darkened(0.10))
	for row in range(13):
		var f := float(row) / 12.0
		var y := hz + 7.0 + f * f * 255.0
		var w := 18.0 + f * 80.0
		var gap := w * 2.7
		var n := int(4600.0 / gap)
		for i in range(n):
			var h := fposmod(sin(float(i * 31 + row * 17)) * 43758.5, 1.0)
			var x := -1600.0 + fposmod(float(i) * gap + h * gap * 0.7 + t * (5.0 + 20.0 * f), float(n) * gap)
			var lift := sin(t * 1.8 + h * TAU)
			if lift < -0.3:
				continue
			# bright under the moon, dim away from it
			var near := maxf(0.0, 1.0 - absf(x - moon.x) / (120.0 + 260.0 * f))
			var th := 1.0 + f * 3.2
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.5, y + th), Vector2(x - w * 0.15, y - th * 0.3), Vector2(x + w * 0.2, y - th * 0.4), Vector2(x + w * 0.5, y + th), Vector2(x, y + th * 0.8)]),
				Color(0.42, 0.42, 0.66, 0.35 * (lift + 0.3)).lerp(Color(1.0, 0.96, 0.84, 0.95), near))
	# the Pont del Petroli: a long deck out to sea on thin legs, its lamps lit
	var px0 := 300.0
	var px1 := 2400.0
	var dy := hz - 26.0
	var lx := px0
	while lx < px1:
		c.draw_colored_polygon(PackedVector2Array([Vector2(lx - 4.0, dy + 10.0), Vector2(lx + 4.0, dy + 10.0), Vector2(lx + 7.0, hz + 44.0), Vector2(lx - 7.0, hz + 44.0)]), Color(0.30, 0.28, 0.42))
		c.draw_line(Vector2(lx, dy + 14.0), Vector2(lx + 70.0, hz + 26.0), Color(0.27, 0.25, 0.38), 2.5)
		lx += 70.0
	c.draw_rect(Rect2(px0 - 6.0, dy, px1 - px0, 12.0), Color(0.46, 0.44, 0.58))
	c.draw_rect(Rect2(px0 - 6.0, dy, px1 - px0, 3.0), Color(0.70, 0.66, 0.76))
	for ry: float in [10.0, 20.0]:
		c.draw_line(Vector2(px0, dy - ry), Vector2(px1, dy - ry), Color(0.40, 0.38, 0.52), 1.5)
	lx = px0 + 30.0
	while lx < px1:
		c.draw_line(Vector2(lx, dy), Vector2(lx, dy - 34.0), Color(0.36, 0.34, 0.46), 3.0)
		IntroScenery.glow(c, Vector2(lx, dy - 36.0), 46.0, Color(1.0, 0.84, 0.5, 0.5))
		c.draw_circle(Vector2(lx, dy - 36.0), 4.5, Color(1.0, 0.93, 0.70))
		# its light, broken on the water
		for j in range(4):
			var rw := (9.0 + float(j) * 5.0) * (0.7 + 0.3 * sin(t * 4.0 + float(j) * 2.0 + lx))
			c.draw_line(Vector2(lx - rw, hz + 50.0 + float(j) * 15.0), Vector2(lx + rw, hz + 50.0 + float(j) * 15.0), Color(1.0, 0.82, 0.5, 0.42 - float(j) * 0.09), 2.5)
		lx += 140.0
	# the last wave running up the sand, and the wet it leaves
	IntroKit.vgrad(c, Rect2(-1600, FEET - 40.0, 4600, 600.0), SAND.darkened(0.04).lerp(Color(0.34, 0.30, 0.46), 0.25), SAND.darkened(0.25))
	var up := sin(t * 1.1) * 7.0
	var shore := PackedVector2Array()
	var wet := PackedVector2Array()
	for i in range(93):
		var x := -1600.0 + float(i) * 50.0
		var y := FEET - 38.0 + up + sin(float(i) * 0.55 + t * 0.6) * 5.0 + sin(float(i) * 1.7) * 2.5
		shore.append(Vector2(x, y))
		wet.append(Vector2(x, FEET - 22.0 + sin(float(i) * 0.55) * 5.0))
	var water := PackedVector2Array([Vector2(-1600, FEET - 60.0), Vector2(3000, FEET - 60.0)])
	var damp := water.duplicate()
	for i in range(92, -1, -1):
		water.append(shore[i])
		damp.append(wet[i])
	c.draw_colored_polygon(damp, SAND.darkened(0.30).lerp(Color(0.26, 0.24, 0.42), 0.35))
	c.draw_colored_polygon(water, SEA.lightened(0.06))
	c.draw_polyline(shore, Color(0.88, 0.90, 1.0, 0.85), 4.0, true)
	for p in range(-20, 40):
		var sx := float(p) * 90.0 + fposmod(float(p) * 37.0, 40.0)
		var sy := FEET + 40.0 + fposmod(float(p) * 53.0, 300.0)
		c.draw_colored_polygon(MillieSide.ellipse(Vector2(sx, sy), Vector2(20.0, 4.0)), SAND.darkened(0.32))
		c.draw_colored_polygon(MillieSide.ellipse(Vector2(sx, sy + 3.0), Vector2(18.0, 2.5)), SAND.darkened(0.02))
	# the float's firelight on the sand, once it burns
	var fire := _burning(t)
	if fire > 0.0:
		var flick := 0.8 + 0.2 * sin(t * 23.0) * sin(t * 7.0)
		_glow(c, Vector2(float_x(t) - 80.0, FEET - 160.0), 620.0, Color(1.0, 0.55, 0.15, 0.42 * fire * flick))


# The Dimoni on his float, side on, facing right: the timber float on its
# iron wheels with its painted skirt; the devil seated high on it, red and
# grinning, horns up, one arm holding the fork crammed with fireworks; `lit`
# lights his eyes and the fuse in his crown, `burning` the fire round the
# float and the fork's fountain. `at` is the float's front edge on the ground.
static func dimoni(c: CanvasItem, at: Vector2, k: float, t: float, lit: float, burning: float) -> void:
	var p := func(v: Vector2) -> Vector2: return at + v * k
	var w := 330.0
	c.draw_colored_polygon(MillieSide.ellipse(p.call(Vector2(-w * 0.5, 4)), Vector2(w * 0.6, 14) * k), Color(0, 0, 0, 0.35))
	if burning > 0.0:
		IntroScenery.glow(c, p.call(Vector2(-60, -170)), 380.0 * k, Color(1.0, 0.55, 0.18, 0.5 * burning))
	# the wheels, turning once he rolls: iron-tyred, spoked in wood
	var spin := t * 6.0 if t > ROLL_AT else 0.0
	for wx: float in [-w + 50.0, -60.0]:
		var wc: Vector2 = p.call(Vector2(wx, -34))
		c.draw_circle(wc, 38.0 * k, INK)
		c.draw_circle(wc, 34.0 * k, WHEEL.lightened(0.16))
		c.draw_circle(wc, 29.0 * k, INK)
		c.draw_circle(wc, 27.0 * k, Color(0.20, 0.10, 0.09))
		for sp in range(8):
			c.draw_line(wc, wc + Vector2.from_angle(spin + float(sp) * TAU / 8.0) * 28.0 * k, DECK.lightened(0.10), 5.0 * k)
		c.draw_circle(wc, 10.0 * k, INK)
		c.draw_circle(wc, 7.5 * k, SKIRT_GOLD)
	c.draw_mesh(IntroScenery._mesh(["dimoni_float"], _build_float), null, Transform2D(0.0, Vector2(k, k), 0.0, at))
	# the Dimoni on his throne; the whole of him leans as it rolls, his head
	# nodding with the laugh once he is lit
	var sway := sin(t * 3.0) * 0.025 if t > ROLL_AT else 0.0
	var seat := Vector2(-160, -150)
	var body := Transform2D(sway, Vector2(k, k), 0.0, at) * Transform2D(0.0, Vector2.ZERO)
	body.origin = at + seat * k - (seat * k).rotated(sway)
	# his tail, lashing behind the throne
	var lash := sin(t * 2.6) * 26.0
	var tail_at := PackedVector2Array([Vector2(-262, -150), Vector2(-330, -170), Vector2(-372, -250 + lash * 0.4), Vector2(-352 + lash * 0.3, -330 + lash), Vector2(-388 + lash, -392 + lash)])
	var tail := IntroScenery.ribbon(tail_at, PackedFloat32Array([13, 11, 9, 7, 5]))
	c.draw_colored_polygon(body * IntroScenery.ribbon(tail_at, PackedFloat32Array([17, 15, 13, 11, 9])), INK)
	c.draw_colored_polygon(body * tail, DEVIL_DARK)
	var barb := tail_at[4]
	var bd := (tail_at[4] - tail_at[3]).normalized()
	var spade := PackedVector2Array([barb + bd * 44.0, barb + bd.orthogonal() * 24.0 - bd * 10.0, barb + bd * 3.0, barb - bd.orthogonal() * 24.0 - bd * 10.0])
	c.draw_colored_polygon(body * spade, INK)
	for i in range(4):
		spade[i] = barb + bd * 12.0 + (spade[i] - barb - bd * 12.0) * 0.72
	c.draw_colored_polygon(body * spade, DEVIL)
	c.draw_mesh(IntroScenery._mesh(["dimoni_body"], _build_body), null, body)
	# the arm up with the fork, and its fireworks
	var pump := sin(t * 5.0) * 10.0 if t > ROLL_AT else 0.0
	var hand_at := Vector2(-10, -400 + pump)
	var hand: Vector2 = body * hand_at
	var tip: Vector2 = hand + Vector2(40.0, -140.0) * k
	var butt: Vector2 = hand + Vector2(-34.0, 118.0) * k
	c.draw_line(butt, tip, INK, 13.0 * k)
	c.draw_line(butt, tip, DECK.lightened(0.08), 7.5 * k)
	for px: float in [-24.0, 0.0, 24.0]:
		var prong := tip + Vector2(px, 0.0) * k
		var line := PackedVector2Array([tip + Vector2(0, 14) * k, tip + Vector2(px * 0.9, 6.0) * k, prong + Vector2(px * 0.25, -22.0) * k, prong + Vector2(px * 0.4, -46.0) * k])
		c.draw_polyline(line, INK, 11.0 * k, true)
		c.draw_polyline(line, Color(0.42, 0.38, 0.42), 5.5 * k, true)
		var tube := Rect2(prong + Vector2(px * 0.4 - 8.0, -66.0) * k, Vector2(16, 26) * k)
		c.draw_rect(tube.grow(2.5 * k), INK)
		c.draw_rect(tube, SKIRT_GOLD if px != 0.0 else SKIRT)
		c.draw_rect(Rect2(tube.position + Vector2(0, 9) * k, Vector2(16, 5) * k), TEETH)
		if burning > 0.0:
			sparks(c, prong + Vector2(px * 0.4, -70.0) * k, t + px * 0.01, k * burning, Vector2(px * 0.03, -1.0), 10)
	var arm := PackedVector2Array([Vector2(-122, -318), Vector2(-76, -308), Vector2(-40, -340 + pump * 0.5), hand_at + Vector2(-6, 12)])
	c.draw_colored_polygon(body * IntroScenery.ribbon(arm, PackedFloat32Array([40, 34, 28, 22])), INK)
	c.draw_colored_polygon(body * IntroScenery.ribbon(arm, PackedFloat32Array([36, 30, 24, 18])), DEVIL)
	var under := PackedVector2Array([Vector2(-108, -300), Vector2(-70, -290), Vector2(-30, -330 + pump * 0.5), hand_at + Vector2(3, 14)])
	c.draw_colored_polygon(body * IntroScenery.ribbon(under, PackedFloat32Array([12, 12, 9, 6])), DEVIL_DARK)
	# a gold cuff, and the fist shut round the shaft, clawed
	c.draw_line(body * (hand_at + Vector2(-34, 24)), body * (hand_at + Vector2(12, 40)), INK, 19.0 * k)
	c.draw_line(body * (hand_at + Vector2(-32, 24.6)), body * (hand_at + Vector2(10, 39.4)), SKIRT_GOLD, 13.0 * k)
	c.draw_colored_polygon(body * IntroKit.rrect(Rect2(hand_at + Vector2(-27, -25), Vector2(56, 50)), 20.0), INK)
	c.draw_colored_polygon(body * IntroKit.rrect(Rect2(hand_at + Vector2(-23, -21), Vector2(48, 42)), 17.0), DEVIL)
	for i in range(4):
		var fy := -19.0 + float(i) * 10.5
		c.draw_colored_polygon(body * IntroKit.rrect(Rect2(hand_at + Vector2(-2, fy), Vector2(29, 9.5)), 4.5), DEVIL.lightened(0.08) if i == 0 else DEVIL)
		c.draw_line(body * (hand_at + Vector2(-2, fy + 9.5)), body * (hand_at + Vector2(24, fy + 9.5)), DEVIL_DARK, 2.4 * k)
		c.draw_colored_polygon(body * PackedVector2Array([hand_at + Vector2(-4, fy + 1), hand_at + Vector2(-15, fy + 6), hand_at + Vector2(-4, fy + 8.5)]), TEETH)
	# the head: a mask of papier-mache in profile, nodding
	var hk := k * 1.45
	var nod := (sin(t * 9.0) * 0.045 + 0.03) * lit
	var head := Transform2D(sway + nod - 0.06, Vector2(hk, hk), 0.0, body * Vector2(-140, -420))
	c.draw_mesh(IntroScenery._mesh(["dimoni_head"], _build_head), null, head)
	var hd := head.origin
	# the eye, dark until it is lit, under the scowl
	var eye := Color(0.25, 0.08, 0.06).lerp(EYE, lit)
	if lit > 0.0:
		IntroScenery.glow(c, head * Vector2(34, -9), 62.0 * hk, Color(EYE, 0.55 * lit))
	c.draw_colored_polygon(head * PackedVector2Array([Vector2(12, -18), Vector2(22, -17), Vector2(36, -11), Vector2(52, -7), Vector2(46, 2), Vector2(32, 6), Vector2(19, 1)]), INK)
	c.draw_colored_polygon(head * PackedVector2Array([Vector2(15, -15), Vector2(24, -14), Vector2(36, -9), Vector2(48, -5), Vector2(43, 1), Vector2(32, 3.5), Vector2(21, -1)]), eye)
	c.draw_colored_polygon(head * MillieSide.ellipse(Vector2(36, -3), Vector2(3.2, 6.2), 0.1, 12), DEVIL_BLACK)
	c.draw_colored_polygon(head * IntroScenery.smooth(PackedVector2Array([Vector2(-2, -34), Vector2(16, -31), Vector2(38, -20), Vector2(63, -15), Vector2(60, -7), Vector2(38, -9), Vector2(16, -17), Vector2(2, -23)])), DEVIL_BLACK)
	# the fuse in his crown, fizzing from the first hiss
	var fizz := Anim.span(t, 1.3, 1.45)
	if fizz > 0.0:
		sparks(c, head * Vector2(-6, -72), t, hk * 0.7, Vector2(0.2, -1.0), 12)
	# the fire round the float
	if burning > 0.0:
		# the fire lights him from below: warm up his body from the deck
		IntroScenery.glow(c, p.call(Vector2(-150, -130)), 230.0 * k, Color(1.0, 0.55, 0.18, 0.22 * burning), 0.6)
		# tongues of fire along the deck, each in layers from deep orange out
		# to a white-hot core, curling as they flicker, embers rising off them
		for i in range(11):
			# along the deck, as far as it runs (to -20 from its back end)
			var fx := -w + 16.0 + float(i) * (w - 36.0) / 10.0
			var flick := 0.6 + 0.4 * sin(t * 13.0 + float(i) * 2.1) * sin(t * 7.0 + float(i))
			var base: Vector2 = p.call(Vector2(fx, -136))
			var hgt := (60.0 + fposmod(float(i) * 0.37, 1.0) * 40.0) * flick * burning
			var lean := sin(t * 6.0 + float(i) * 1.3) * 14.0
			for layer in range(3):
				var sc := 1.0 - float(layer) * 0.3
				var col: Color = [FLAME_DEEP, FLAME, FLAME_CORE][layer]
				var tongue := PackedVector2Array([Vector2(-19.0 * sc, 2), Vector2(-17.0 * sc + lean * 0.1, -hgt * 0.32 * sc),
					Vector2(-7.0 * sc + lean * 0.6, -hgt * 0.66 * sc), Vector2(lean * 1.25, -hgt * 1.08 * sc), Vector2(5.0 * sc + lean * 0.5, -hgt * 0.62 * sc),
					Vector2(16.0 * sc + lean * 0.05, -hgt * 0.30 * sc), Vector2(19.0 * sc, 2)])
				c.draw_colored_polygon(Transform2D(0.0, Vector2(k, k), 0.0, base) * IntroScenery.smooth(tongue, 4), Color(col, 0.92))
		for e in range(16):
			var h := fposmod(sin(float(e) * 12.9898) * 43758.5453, 1.0)
			var f := fposmod(t * 0.7 + h, 1.0)
			var ember: Vector2 = p.call(Vector2(lerpf(-w, -20.0, h) + sin(t * 2.0 + float(e)) * 14.0, -170.0 - f * 260.0))
			c.draw_circle(ember, (3.0 * (1.0 - f) + 1.0) * k, Color(FLAME_CORE, (1.0 - f) * burning))


# the float: planks, the painted skirt with its flames and fringe, the carved
# throne. Built once, in the Dimoni's own units
static func _build_float(b: SceneWalkies.Tris) -> void:
	var w := 330.0
	b.rect(Rect2(-w - 3, -123, w + 6, 66), INK)
	b.vgrad(Rect2(-w + 1, -119, w - 2, 58), SKIRT.lightened(0.05), SKIRT.darkened(0.30))
	for i in range(11):
		var x := -w + 16.0 + float(i) * 30.0
		b.poly(IntroScenery.smooth(PackedVector2Array([Vector2(x - 12, -64), Vector2(x - 10, -84), Vector2(x + 2, -112 + float(i % 2) * 12.0), Vector2(x + 6, -86), Vector2(x + 12, -64)])), SKIRT_GOLD.darkened(0.06))
		b.poly(IntroScenery.smooth(PackedVector2Array([Vector2(x - 6, -64), Vector2(x - 4, -78), Vector2(x + 2, -94 + float(i % 2) * 8.0), Vector2(x + 4, -78), Vector2(x + 6, -64)])), FLAME)
	for i in range(23):
		b.oval(Vector2(-w + 8.0 + float(i) * 14.3, -58), Vector2(7.5, 9.5), INK, 12)
		b.oval(Vector2(-w + 8.0 + float(i) * 14.3, -60), Vector2(5.0, 7.5), SKIRT_GOLD, 12)
	b.rect(Rect2(-w - 12, -140, w + 24, 24), INK)
	b.rect(Rect2(-w - 8, -136, w + 16, 16), DECK)
	b.rect(Rect2(-w - 8, -136, w + 16, 5), DECK.lightened(0.18))
	for i in range(7):
		b.rect(Rect2(-w + 30.0 + float(i) * 48.0, -136, 2.5, 16), DECK.darkened(0.4))
	# the throne: a carved back, horned at the corners, buttoned in dark red
	b.poly(PackedVector2Array([Vector2(-306, -136), Vector2(-318, -400), Vector2(-332, -446), Vector2(-292, -424), Vector2(-262, -452), Vector2(-232, -424), Vector2(-196, -440), Vector2(-208, -136)]), INK)
	b.poly(PackedVector2Array([Vector2(-300, -138), Vector2(-311, -400), Vector2(-319, -430), Vector2(-292, -415), Vector2(-262, -442), Vector2(-233, -415), Vector2(-206, -427), Vector2(-214, -138)]), DECK.lightened(0.04))
	b.poly(PackedVector2Array([Vector2(-288, -138), Vector2(-296, -396), Vector2(-262, -420), Vector2(-228, -396), Vector2(-226, -138)]), Color(0.36, 0.08, 0.12))
	b.oval(Vector2(-262, -434), Vector2(6, 6), SKIRT_GOLD, 12)


# him, from the hoof to the shoulders: goat's legs, a barrel of a chest under
# a cape, a gold belt
static func _build_body(b: SceneWalkies.Tris) -> void:
	var fur := Color(0.20, 0.12, 0.13)
	var cape := IntroScenery.smooth(PackedVector2Array([Vector2(-132, -372), Vector2(-206, -388), Vector2(-262, -350), Vector2(-292, -260), Vector2(-306, -140), Vector2(-260, -152), Vector2(-226, -138), Vector2(-196, -150), Vector2(-150, -300)]))
	b.inked(cape, Color(0.16, 0.09, 0.17), 4.0, INK)
	b.clip(cape, IntroScenery.smooth(PackedVector2Array([Vector2(-180, -380), Vector2(-236, -330), Vector2(-262, -230), Vector2(-268, -140), Vector2(-236, -140), Vector2(-226, -250), Vector2(-180, -340)])), Color(0.30, 0.14, 0.28))
	# the far leg, in shade
	_goat_leg(b, Vector2(26, 6), fur.darkened(0.35))
	var torso := IntroScenery.smooth(PackedVector2Array([Vector2(-176, -368), Vector2(-120, -366), Vector2(-76, -330), Vector2(-62, -284), Vector2(-74, -238), Vector2(-66, -196), Vector2(-86, -152), Vector2(-150, -136), Vector2(-222, -146), Vector2(-250, -200), Vector2(-244, -270), Vector2(-228, -338)]))
	b.inked(torso, DEVIL, 4.5, INK)
	# shaded down his back and under the chest, lit along the front
	b.clip(torso, IntroScenery.smooth(PackedVector2Array([Vector2(-260, -390), Vector2(-196, -360), Vector2(-188, -270), Vector2(-176, -200), Vector2(-120, -150), Vector2(-90, -120), Vector2(-280, -110)])), DEVIL_DARK)
	b.clip(torso, IntroScenery.smooth(PackedVector2Array([Vector2(-150, -262), Vector2(-104, -250), Vector2(-66, -268), Vector2(-60, -246), Vector2(-104, -232), Vector2(-152, -244)])), DEVIL_DARK)
	b.clip(torso, IntroScenery.smooth(PackedVector2Array([Vector2(-112, -352), Vector2(-86, -326), Vector2(-74, -290), Vector2(-86, -282), Vector2(-104, -312), Vector2(-124, -340)])), DEVIL.lightened(0.20))
	for i in range(3):
		var y := -222.0 + float(i) * 20.0
		b.clip(torso, IntroScenery.ribbon(PackedVector2Array([Vector2(-138, y), Vector2(-108, y + 6.0), Vector2(-76, y - 1.0)]), PackedFloat32Array([0.5, 2.0, 0.5])), DEVIL_DARK)
	# the collar of the cape and its gold clasp
	b.inked(IntroScenery.smooth(PackedVector2Array([Vector2(-222, -350), Vector2(-216, -404), Vector2(-176, -386), Vector2(-120, -372), Vector2(-104, -350), Vector2(-150, -338)])), Color(0.30, 0.14, 0.28), 4.0, INK)
	b.oval(Vector2(-112, -350), Vector2(14, 14), INK, 14)
	b.oval(Vector2(-112, -350), Vector2(10, 10), SKIRT_GOLD, 14)
	_goat_leg(b, Vector2.ZERO, fur)
	# the belt over the fur's edge
	b.poly(IntroScenery.ribbon(PackedVector2Array([Vector2(-236, -176), Vector2(-160, -160), Vector2(-74, -178)]), PackedFloat32Array([13, 14, 13])), INK)
	b.poly(IntroScenery.ribbon(PackedVector2Array([Vector2(-234, -176), Vector2(-160, -160), Vector2(-77, -178)]), PackedFloat32Array([9, 10, 9])), SKIRT_GOLD.darkened(0.08))
	b.oval(Vector2(-104, -171), Vector2(17, 17), INK, 16)
	b.oval(Vector2(-104, -171), Vector2(12.5, 12.5), SKIRT, 16)


static func _goat_leg(b: SceneWalkies.Tris, by: Vector2, fur: Color) -> void:
	var leg := PackedVector2Array([Vector2(-176, -168), Vector2(-100, -176), Vector2(-40, -168), Vector2(-30, -120), Vector2(-44, -84), Vector2(-22, -48)])
	for i in range(leg.size()):
		leg[i] += by
	var shape := IntroScenery.ribbon(leg, PackedFloat32Array([36, 36, 30, 22, 17, 17]))
	b.inked(shape, fur, 4.0, INK)
	# tufts of it down the shin and off the knee
	for tf: Array in [[-58.0, -128.0], [-64.0, -100.0], [-66.0, -76.0], [-46.0, -52.0], [-120.0, -138.0], [-84.0, -140.0]]:
		var at := Vector2(float(tf[0]), float(tf[1])) + by
		b.tri(at + Vector2(-3, -14), at + Vector2(16, -4), at + Vector2(-13, 12), INK, INK, INK)
		b.tri(at + Vector2(0, -12), at + Vector2(16, -6), at + Vector2(-8, 7), fur, fur, fur)
	b.clip(shape, IntroScenery.ribbon(PackedVector2Array([Vector2(-150, -194) + by, Vector2(-90, -200) + by, Vector2(-32, -190) + by, Vector2(-12, -150) + by]), PackedFloat32Array([10, 11, 11, 7])), fur.lightened(0.16))
	var hoof := PackedVector2Array([Vector2(-42, -48) + by, Vector2(-4, -50) + by, Vector2(22, -26) + by, Vector2(24, -16) + by, Vector2(-44, -16) + by])
	b.inked(hoof, Color(0.30, 0.26, 0.28), 4.0, INK)
	b.quad(Vector2(-6, -46) + by, Vector2(-2, -46) + by, Vector2(4, -17) + by, Vector2(-1, -17) + by, INK)


# the head, in profile, about its middle: a brow, a hooked nose, a chin that
# comes up to meet it and a grin all the way back to the ear
static func _build_head(b: SceneWalkies.Tris) -> void:
	# the far horn, the ear, the hair, then the face over them
	for far: bool in [true, false]:
		var off := Vector2(30, 4) if far else Vector2.ZERO
		var spine := PackedVector2Array([Vector2(-14, -46), Vector2(-26, -80), Vector2(-20, -112), Vector2(2, -136), Vector2(20, -146)])
		for i in range(spine.size()):
			spine[i] += off
		b.inked(IntroScenery.ribbon(spine, PackedFloat32Array([15, 13, 10, 6, 1.0])), HORN.darkened(0.28) if far else HORN, 3.0, INK)
		if far:
			continue
		b.poly(IntroScenery.ribbon(PackedVector2Array([Vector2(-6, -50), Vector2(-17, -80), Vector2(-12, -108), Vector2(6, -132), Vector2(20, -145)]), PackedFloat32Array([5, 5, 4, 2.5, 0.5])), HORN.darkened(0.24))
		for i in range(5):
			var f := 0.12 + float(i) * 0.15
			var q := spine[0].lerp(spine[1], f * 2.0) if f < 0.5 else spine[1].lerp(spine[2], (f - 0.5) * 2.0)
			b.line(q + Vector2(-13.0 + 3.0 * f, 1.0), q + Vector2(12.0 - 3.0 * f, -4.0), HORN.darkened(0.42), 2.2)
	var hair := IntroScenery.smooth(PackedVector2Array([Vector2(30, -58), Vector2(-4, -68), Vector2(-40, -58), Vector2(-66, -36), Vector2(-94, -34), Vector2(-76, -14), Vector2(-100, 2), Vector2(-74, 12), Vector2(-88, 36), Vector2(-58, 38), Vector2(-20, 20)]), 4)
	b.inked(hair, DEVIL_BLACK.lightened(0.03), 3.0, INK)
	var beard := IntroScenery.smooth(PackedVector2Array([Vector2(24, 62), Vector2(76, 62), Vector2(84, 84), Vector2(76, 106), Vector2(92, 126), Vector2(60, 114), Vector2(38, 90)]))
	b.inked(beard, DEVIL_BLACK, 3.0, INK)
	var face := IntroScenery.smooth(PackedVector2Array([Vector2(-14, -60), Vector2(18, -60), Vector2(44, -44), Vector2(58, -26), Vector2(62, -12), Vector2(80, 2), Vector2(98, 22), Vector2(94, 32),
		Vector2(78, 26), Vector2(66, 27), Vector2(72, 36), Vector2(66, 44), Vector2(84, 54), Vector2(90, 68), Vector2(76, 80), Vector2(50, 78), Vector2(18, 66), Vector2(-14, 52), Vector2(-42, 28), Vector2(-54, -6), Vector2(-42, -40)]))
	b.inked(face, DEVIL, 3.5, INK)
	# shaded back under the hair, below the cheek and beneath the nose
	b.clip(face, IntroScenery.smooth(PackedVector2Array([Vector2(-70, -60), Vector2(-28, -40), Vector2(-26, 4), Vector2(-4, 36), Vector2(30, 60), Vector2(70, 74), Vector2(60, 100), Vector2(-70, 80)])), DEVIL_DARK)
	b.clip(face, IntroScenery.smooth(PackedVector2Array([Vector2(62, 10), Vector2(76, 16), Vector2(94, 28), Vector2(92, 40), Vector2(70, 34), Vector2(58, 24)])), DEVIL_DARK)
	b.clip(face, IntroScenery.smooth(PackedVector2Array([Vector2(4, -56), Vector2(34, -48), Vector2(54, -28), Vector2(48, -24), Vector2(28, -38), Vector2(4, -46)])), DEVIL.lightened(0.22))
	b.clip(face, IntroScenery.smooth(PackedVector2Array([Vector2(66, -8), Vector2(80, 4), Vector2(92, 18), Vector2(84, 16), Vector2(70, 4)])), DEVIL.lightened(0.22))
	b.poly(IntroScenery.smooth(PackedVector2Array([Vector2(76, 21), Vector2(84, 20), Vector2(86, 26), Vector2(78, 27)])), DEVIL_BLACK)
	# the cheek, bunched up by the grin
	b.clip(face, MillieSide.ellipse(Vector2(20, 17), Vector2(20, 13), 0.25), DEVIL.lightened(0.10))
	# the widow's peak and the sideburn
	b.poly(IntroScenery.smooth(PackedVector2Array([Vector2(-44, -52), Vector2(-10, -64), Vector2(22, -58), Vector2(34, -46), Vector2(8, -46), Vector2(-10, -34), Vector2(-20, -12), Vector2(-24, 14), Vector2(-38, 26), Vector2(-54, 4)])), DEVIL_BLACK)
	# the grin, its corners up by the ear, and two rows of teeth
	var mouth := IntroScenery.smooth(PackedVector2Array([Vector2(68, 36), Vector2(46, 40), Vector2(22, 36), Vector2(-4, 20), Vector2(-10, 24), Vector2(4, 42), Vector2(26, 58), Vector2(50, 62), Vector2(68, 52)]))
	b.inked(mouth, Color(0.16, 0.03, 0.05), 2.5, INK)
	for i in range(8):
		var u := (float(i) + 0.5) / 8.0
		var top := Vector2(lerpf(2.0, 66.0, u), lerpf(26.0, 38.0, sin(u * PI * 0.62)))
		var sz := 9.5 if i != 6 else 14.0
		b.clip(mouth, PackedVector2Array([top + Vector2(-4.6, -3), top + Vector2(4.6, -3), top + Vector2(3.0, sz * 0.6), top + Vector2(0.4, sz), top + Vector2(-2.8, sz * 0.6)]), TEETH)
		var low := Vector2(lerpf(12.0, 64.0, u), lerpf(47.0, 60.0, sin(u * PI * 0.60)))
		b.clip(mouth, PackedVector2Array([low + Vector2(-4, 4), low + Vector2(4, 4), low + Vector2(0.5, -6)]), TEETH.darkened(0.08))
	# the ear, pointed, with a gold ring in it
	var ear := IntroScenery.smooth(PackedVector2Array([Vector2(-12, 6), Vector2(-26, 14), Vector2(-40, 0), Vector2(-62, -32), Vector2(-34, -24), Vector2(-14, -14)]))
	b.inked(ear, DEVIL, 3.0, INK)
	b.clip(ear, IntroScenery.smooth(PackedVector2Array([Vector2(-20, 2), Vector2(-32, -2), Vector2(-50, -24), Vector2(-32, -17), Vector2(-20, -10)])), DEVIL_DARK)
	for i in range(12):
		var a0 := float(i) / 12.0 * TAU
		var a1 := float(i + 1) / 12.0 * TAU
		b.line(Vector2(-27, 22) + Vector2.from_angle(a0) * 8.0, Vector2(-27, 22) + Vector2.from_angle(a1) * 8.0, SKIRT_GOLD, 3.0)


# the first rocket: off the fork, up over them, and its burst
static func _rocket(c: CanvasItem, t: float) -> void:
	if t < ROCKET_AT or t > BURST_AT + 0.9:
		return
	var from := Vector2(float_x(t) + 30.0 * K, FEET - 40.0 - 600.0 * K)
	var to := Vector2(620.0, 60.0)
	if t < BURST_AT:
		var k := Anim.span(t, ROCKET_AT, BURST_AT)
		var head := from.lerp(to, k) + Vector2(0.0, -sin(k * PI) * 160.0)
		for j in range(6):
			var kk := maxf(0.0, k - float(j + 1) * 0.035)
			var tp := from.lerp(to, kk) + Vector2(0.0, -sin(kk * PI) * 160.0)
			c.draw_circle(tp, 8.0 - float(j), Color(0.6, 0.55, 0.6, 0.5 - float(j) * 0.07))
		c.draw_circle(head, 10.0, SPARK_ORANGE)
		c.draw_circle(head, 5.0, SPARK_YELLOW)
		return
	var b := Anim.span(t, BURST_AT, BURST_AT + 0.9)
	_glow(c, to, 120.0 + b * 260.0, Color(1.0, 0.85, 0.5, 0.5 * (1.0 - b)))
	for i in range(24):
		var a := float(i) * TAU / 24.0
		var r := 30.0 + b * 240.0
		var pt := to + Vector2.from_angle(a) * r + Vector2(0.0, b * b * 90.0)
		c.draw_circle(pt, 7.0 * (1.0 - b) + 1.5, SPARK_YELLOW if i % 2 == 0 else Color(0.95, 0.30, 0.25))


# a soft round pool of light: a gradient, never stacked discs
static func _glow(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var b := ShapeBatch.new(c)
	b.glow(at, r, col, 0.1)
	b.flush()


# a fountain of sparks off `at`, sprayed along `dir`, falling as they go
static func sparks(c: CanvasItem, at: Vector2, t: float, k: float, dir: Vector2, n: int) -> void:
	_glow(c, at, 40.0 * k, Color(1.0, 0.65, 0.20, 0.45))
	c.draw_circle(at, 10.0 * k, Color(1.0, 0.90, 0.50, 0.9))
	var d := dir.normalized()
	for i in range(n):
		var f := fposmod(t * 1.9 + float(i) / float(n), 1.0)
		var spread := d.rotated(sin(float(i) * 2.37) * 0.9)
		var pos := at + spread * f * 130.0 * k + Vector2(0, f * f * 110.0) * k
		c.draw_circle(pos, (4.0 * (1.0 - f) + 1.0) * k, SPARK_YELLOW if i % 2 == 0 else SPARK_ORANGE)


# the card: the night lit orange behind RUN!, the Dimoni rolling in from the
# left, fork up and spraying, bursts going off across the sky
static func _title(c: CanvasItem, t: float) -> void:
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(-200, 0.0, 1680, 720.0 + 104.0), Color(0.16, 0.08, 0.20), Color(0.92, 0.42, 0.14))
	FilmKit.rays(c, t, Vector2(400, 470))
	var d := t - TITLE_AT
	for i in range(4):
		var bt := fposmod(d * 1.3 + float(i) * 0.27, 1.0)
		var at := Vector2(500.0 + float(i) * 260.0, 140.0 + float(i % 2) * 120.0)
		for s in range(16):
			var a := float(s) * TAU / 16.0
			c.draw_circle(at + Vector2.from_angle(a) * (20.0 + bt * 130.0) + Vector2(0.0, bt * bt * 60.0),
				5.0 * (1.0 - bt) + 1.0, SPARK_YELLOW if (s + i) % 2 == 0 else Color(0.95, 0.30, 0.25))
	# his head and fork fill the left of the card, rolling in
	_glow(c, Vector2(380.0 + d * 60.0, 520.0), 560.0, Color(1.0, 0.62, 0.2, 0.5))
	dimoni(c, Vector2(560.0 + d * 60.0, 1010.0), 1.55, t, 1.0, 1.0)
	FilmKit.slam(c, t, "RUN!", Vector2(900, 210))
	IntroKit.fade(c, 1.0 - Anim.span(t, TITLE_AT, TITLE_AT + 0.2), Color(1.0, 0.95, 0.85))
