class_name FilmFlood
extends RefCounted

# El Besòs's film, "The river's up": the telegraph to run as the walk turns
# for home (systems/home_chase.gd plays it through intro/film_player.gd; the
# beats are FilmKit's). The river park at Sant Adrià under a heavy sky, the
# three chimneys on the skyline, the channel calm below the path. The first
# drops; the warning light on its pole starts flashing and the siren goes:
# her ears go up and she looks back upstream. Down the channel comes the
# surge, a wall of grey-green water with a curling white lip, spilling up
# onto the grass and carrying a branch, a traffic cone and an unbothered
# duck. A push in on her stare; she bolts, your human is yanked off after
# her, and RUN! slams in with the wave breaking over the frame.

const LENGTH := FilmKit.LENGTH
const BG := Color(0.08, 0.10, 0.12)
const FEET := 640.0              # the grass path along the flood plain
const BANK := 700.0              # where the plain drops into the channel
const WALL_TOP := 400.0          # the embankment, low enough to show the skyline
const CREST := 360.0             # how far the surge's crest stands over the plain: over your human's head
const LIP := 170.0               # the crest the curl's shape is drawn for; it scales with the crest
const BOLT_AT := FilmKit.BOLT_AT
const TITLE_AT := FilmKit.TITLE_AT
const RAIN_AT := 0.7
const DEEP := Color(0.08, 0.20, 0.28)
const WATER := Color(0.16, 0.34, 0.40)
const PALE := Color(0.62, 0.80, 0.78)
const FOAM := Color(0.93, 0.97, 0.96)
# the light through the crest, and the dark at the body's base (entities/flood.gd)
const GLOW := Color(0.24, 0.52, 0.54)
const DEEP_BASE := Color(0.04, 0.12, 0.17)
# the light going as the surge closes on the pair, and the one flash of
# lightning on its roar (none with flashes turned off)
const GLOOM := 0.34
const FLASH_AT := 2.25
const GRASS := Color(0.42, 0.56, 0.30)
const CONCRETE := Color(0.62, 0.62, 0.60)
const INK := IntroKit.INK
# the sound cues: [time, sound, pitch, volume dB]
const CUES := [
	[RAIN_AT, "rustle", 0.6, -14.0],
	[FilmKit.HEAR_AT, "whistle", 0.8, -4.0],
	[2.3, "rumble", 1.0, -8.0],
	[3.4, "splash", 0.6, -6.0],
	[BOLT_AT, "bark", 1.0, -3.0],
	[BOLT_AT + 0.08, "intro_taut", 1.0, -8.0],
	[TITLE_AT, "splash", 0.45, -2.0],
]


# the camera: on the pair; a pan back up the channel when she looks round,
# held as the surge rolls down; a whip to her stare; wide on the bolt and
# running right with them; the card square on.
static func camera(t: float) -> Array:
	if t >= TITLE_AT:
		return FilmKit.card_camera(t)
	if t >= BOLT_AT:
		var cx: float = Anim.k(t, [[BOLT_AT, 900.0], [TITLE_AT, 1500.0, "in"]])
		return [Vector2(cx, 460.0), 1.0]
	var x: float = Anim.k(t, [[0.0, 600.0], [1.6, 660.0, "io"], [2.3, 220.0, "io"], [3.9, 320.0, "io"],
		[4.2, 470.0, "io"], [BOLT_AT, 520.0]])
	var y: float = Anim.k(t, [[0.0, 460.0], [2.3, 450.0, "io"], [3.9, 460.0], [4.2, 510.0, "io"]])
	var z: float = Anim.k(t, [[0.0, 1.2], [1.6, 1.25, "io"], [2.3, 0.88, "io"], [3.9, 0.98, "io"], [4.2, 1.32, "io"], [BOLT_AT, 1.42]])
	return [Vector2(x, y), z]


# where the surge's leading lip is. The curl and its spray reach a long way
# ahead of x, so it holds well back of your human until the bolt: a near
# miss with daylight under the lip, never a wave breaking over his head.
static func surge_x(t: float) -> float:
	return Anim.k(t, [[0.0, -1500.0], [2.2, -900.0], [3.9, -40.0, "out"], [BOLT_AT, 90.0], [TITLE_AT, 1000.0, "in"]])


static func draw(c: CanvasItem, t_real: float) -> void:
	if t_real >= TITLE_AT:
		_title(c, t_real)
		return
	var rain := Anim.span(t_real, RAIN_AT, RAIN_AT + 1.2)
	_park(c, t_real, rain)
	FilmKit.pair(c, t_real, FEET)
	_channel(c, t_real)
	_gloom(c, t_real)
	_surge(c, surge_x(t_real), t_real, FEET + 18.0)
	_rain(c, t_real, rain)
	_flash(c, t_real)
	FilmKit.fades(c, t_real)


# The light goes before the water comes: the park, the pair and the channel
# darken as the surge rolls down, the wave itself drawn over it untouched
static func _gloom(c: CanvasItem, t: float) -> void:
	var a := GLOOM * Anim.span(t, 1.9, 3.9)
	if a > 0.0:
		c.draw_rect(Rect2(-1800, -900, 4800, 2200), Color(0.02, 0.05, 0.08, a))


# One flash of lightning as the roar comes, the whole frame lit for an
# instant, a second flicker after it. Skipped with flashes turned off.
static func _flash(c: CanvasItem, t: float) -> void:
	var ml := Engine.get_main_loop()
	var gm: Node = ml.root.get_node_or_null("Game") if ml != null and ml is SceneTree else null
	if gm != null and not bool(gm.flashes):
		return
	var a := 0.0
	if t >= FLASH_AT and t < FLASH_AT + 0.1:
		a = 0.42
	elif t >= FLASH_AT + 0.16 and t < FLASH_AT + 0.22:
		a = 0.2
	if a > 0.0:
		c.draw_rect(Rect2(-1800, -900, 4800, 2200), Color(0.86, 0.92, 1.0, a))


# a heavy sky, Sant Adrià's three chimneys on the skyline, the embankment
# wall at the back of the park, and the warning light on its pole
static func _park(c: CanvasItem, t: float, rain: float) -> void:
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(-1800, -900.0, 4800, 1340.0 + 170.0),
		Color(0.46, 0.52, 0.58).darkened(0.18 * rain), Color(0.70, 0.72, 0.72).darkened(0.18 * rain))
	# low storm cloud rolling in over the far shore, darker as the rain comes
	var cloud := Color(0.42, 0.46, 0.52).darkened(0.2 * rain)
	for i in range(12):
		var cx := -1700.0 + float(i) * 410.0 + t * 12.0
		var cy := 80.0 + sin(float(i) * 1.7) * 40.0
		IntroScenery.cloud(c, Vector2(cx, cy + 40.0), 210.0 + float(i % 3) * 40.0, i, cloud.lightened(0.16), cloud.darkened(0.18))
	# the far shore: low blocks and the three chimneys, banded at their tops
	var far := Color(0.52, 0.56, 0.60).darkened(0.1 * rain)
	var x := -1700.0
	var k := 0
	while x < 2900.0:
		var w := 70.0 + fmod(float(k) * 41.0, 80.0)
		var h := 30.0 + fmod(float(k) * 57.0, 70.0)
		c.draw_rect(Rect2(x, 380.0 - h, w, h + 60.0), far)
		x += w
		k += 1
	for cx: float in [1060.0, 1150.0, 1240.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(cx - 22.0, 420.0), Vector2(cx - 13.0, -200.0),
			Vector2(cx + 13.0, -200.0), Vector2(cx + 22.0, 420.0)]), far.darkened(0.12))
		for band in range(2):
			c.draw_rect(Rect2(cx - 14.5 + float(band) * 0.6, -170.0 + float(band) * 40.0, 29.0 - float(band) * 1.2, 14.0),
				Color(0.72, 0.36, 0.30).darkened(0.1 * rain))
		c.draw_rect(Rect2(cx - 15.0, 200.0, 30.0, 10.0), far.lightened(0.12))
	# rain haze between the far shore and the nearer blocks
	IntroKit.vgrad(c, Rect2(-1800, 200.0, 4800, 220.0), Color(0.70, 0.74, 0.76, 0.0), Color(0.70, 0.74, 0.76, 0.35 + 0.15 * rain))
	# the nearer blocks of flats just over the wall, windows in rows
	var mid := Color(0.44, 0.46, 0.50).darkened(0.12 * rain)
	x = -1760.0
	k = 0
	while x < 2900.0:
		var w := 150.0 + fmod(float(k) * 53.0, 90.0)
		var h := 50.0 + fmod(float(k) * 71.0, 60.0)
		var top := WALL_TOP - 24.0 - h
		c.draw_rect(Rect2(x, top, w - 12.0, h + 30.0), mid)
		var wy := top + 14.0
		while wy < WALL_TOP - 30.0:
			var wx := x + 12.0
			while wx < x + w - 30.0:
				var lit := posmod(int(wx * 0.37 + wy * 1.3), 7) == 0
				c.draw_rect(Rect2(wx, wy, 12.0, 10.0), Color(1.0, 0.84, 0.55, 0.8) if lit else mid.darkened(0.25))
				wx += 24.0
			wy += 22.0
		x += w
		k += 1
	# the embankment wall, with its rail along the top, streaked by rain
	c.draw_rect(Rect2(-1800, WALL_TOP, 4800, FEET - 60.0 - WALL_TOP), CONCRETE)
	c.draw_rect(Rect2(-1800, WALL_TOP, 4800, 12), CONCRETE.lightened(0.15))
	for st in range(40):
		var sx := -1700.0 + float(st) * 117.0 + fmod(float(st) * 37.0, 60.0)
		var sl := 40.0 + fmod(float(st) * 53.0, 110.0)
		IntroKit.vgrad(c, Rect2(sx, WALL_TOP + 12.0, 10.0 + float(st % 3) * 6.0, sl),
			Color(0.30, 0.32, 0.30, 0.22), Color(0.30, 0.32, 0.30, 0.0))
	for px in range(-16, 29):
		c.draw_line(Vector2(float(px) * 170.0, WALL_TOP + 12.0), Vector2(float(px) * 170.0, FEET - 60.0), CONCRETE.darkened(0.12), 3.0)
	# a tag or two in the river's colours, faded by the weather, and a drain
	for g: Array in [[-420.0, Color(0.85, 0.30, 0.50)], [360.0, Color(0.20, 0.62, 0.66)], [1580.0, Color(0.95, 0.70, 0.22)]]:
		var gx: float = g[0]
		var gc: Color = Color(g[1], 0.5)
		var pts := PackedVector2Array()
		for i in range(9):
			pts.append(Vector2(gx + float(i) * 18.0, WALL_TOP + 70.0 + sin(float(i) * 1.9 + gx) * 22.0))
		c.draw_polyline(pts, gc, 9.0)
		c.draw_polyline(pts, Color(1, 1, 1, 0.25), 2.5)
	var drain := Vector2(-760.0, FEET - 100.0)
	c.draw_circle(drain, 22.0, CONCRETE.darkened(0.3))
	c.draw_circle(drain, 15.0, Color(0.10, 0.12, 0.14))
	if rain > 0.3:
		c.draw_line(drain + Vector2(0, 10), drain + Vector2(4, 40), Color(PALE, 0.7 * rain), 6.0)
	c.draw_line(Vector2(-1800, WALL_TOP - 24.0), Vector2(3000, WALL_TOP - 24.0), INK, 3.0)
	for px in range(-36, 60):
		c.draw_line(Vector2(float(px) * 80.0, WALL_TOP - 24.0), Vector2(float(px) * 80.0, WALL_TOP), INK, 2.0)
	# the flood plain's grass and its gravel path, puddles filling as it rains
	c.draw_rect(Rect2(-1800, FEET - 60.0, 4800, BANK - FEET + 70.0), GRASS)
	c.draw_rect(Rect2(-1800, FEET - 22.0, 4800, 40.0), Color(0.74, 0.68, 0.56).darkened(0.15 * rain))
	for pd in range(12):
		var pdx := -1500.0 + float(pd) * 390.0 + fmod(float(pd) * 97.0, 140.0)
		var pr := Vector2(40.0 + float(pd % 3) * 18.0, 6.0) * (0.5 + 0.5 * rain)
		c.draw_colored_polygon(MillieSide.ellipse(Vector2(pdx, FEET - 4.0), pr), Color(0.56, 0.62, 0.66, 0.8))
		c.draw_line(Vector2(pdx - pr.x * 0.5, FEET - 6.0), Vector2(pdx + pr.x * 0.2, FEET - 6.0), Color(1, 1, 1, 0.4), 2.0)
	for px in range(-40, 70):
		var gx := float(px) * 70.0 + fmod(float(px) * 23.0, 30.0)
		var tuft := GRASS.darkened(0.2) if px % 2 == 0 else GRASS.lightened(0.1)
		c.draw_line(Vector2(gx, FEET - 60.0), Vector2(gx + 6.0, FEET - 74.0), tuft, 3.0)
		c.draw_line(Vector2(gx + 4.0, FEET - 60.0), Vector2(gx - 2.0, FEET - 70.0), tuft, 2.0)
	# the warning light: amber, flashing from when she hears the siren
	var pole := Vector2(980.0, FEET - 50.0)
	c.draw_rect(Rect2(pole.x - 5.0, pole.y - 320.0, 10.0, 320.0), INK)
	c.draw_rect(Rect2(pole.x - 36.0, pole.y - 330.0, 46.0, 34.0), Color(0.86, 0.86, 0.84))
	c.draw_colored_polygon(PackedVector2Array([pole + Vector2(10, -320), pole + Vector2(44, -336),
		pole + Vector2(44, -290), pole + Vector2(10, -306)]), Color(0.30, 0.32, 0.36))
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	var on := t > FilmKit.HEAR_AT and (true if not flashes_on else fposmod(t * 2.4, 1.0) < 0.5)
	var lamp := pole + Vector2(-13, -342)
	if on:
		IntroScenery.glow(c, lamp, 90.0, Color(1.0, 0.70, 0.15, 0.8))
	c.draw_circle(lamp, 12.0, Color(1.0, 0.72, 0.18) if on else Color(0.55, 0.42, 0.20))
	# the siren's rings off the horn
	if t > FilmKit.HEAR_AT:
		for r in range(3):
			var f := fposmod(t * 1.6 + float(r) / 3.0, 1.0)
			c.draw_arc(pole + Vector2(46, -313), 14.0 + f * 70.0, -0.7, 0.7, 10, Color(INK, 0.5 * (1.0 - f)), 3.0)


# the channel below the bank: calm, rain-pocked water and reeds
static func _channel(c: CanvasItem, t: float) -> void:
	c.draw_rect(Rect2(-1800, BANK, 4800, 18), Color(0.34, 0.40, 0.26))
	c.draw_rect(Rect2(-1800, BANK + 18.0, 4800, 500), WATER)
	for k in range(14):
		var wx := fmod(float(k) * 233.0 + t * 30.0, 4600.0) - 1800.0
		c.draw_line(Vector2(wx, BANK + 50.0 + float(k % 4) * 26.0), Vector2(wx + 60.0, BANK + 50.0 + float(k % 4) * 26.0),
			PALE.darkened(0.2), 2.0)
	for k in range(26):
		var rx := float(k) * 190.0 - 1700.0 + fmod(float(k) * 61.0, 80.0)
		var sway := sin(t * 2.0 + float(k)) * 4.0
		for j in range(3):
			c.draw_line(Vector2(rx + float(j) * 7.0, BANK + 14.0), Vector2(rx + float(j) * 9.0 + sway, BANK - 30.0 - float(j) * 8.0),
				Color(0.30, 0.42, 0.22), 3.0)


# the surge: a body of water up to `level` that rises CREST over it to a
# curling lip at x, foam along the crest and round the lip, and what it carries
static func _surge(c: CanvasItem, x: float, t: float, level: float, crest := CREST, shade := true) -> void:
	if x < -1400.0:
		return
	var top := level - crest
	var l := crest / LIP
	# the shade it throws needs ground to fall on: the card has none
	if shade:
		_looming(c, x, top, l)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var left := x - 2600.0
	pts.append(Vector2(left, BANK + 600.0))
	cols.append(DEEP_BASE)
	var n := 48
	for i in range(n):
		var px := left + (x - left) * float(i) / float(n)
		var near := clampf(1.0 - (x - px) / (320.0 * sqrt(l)), 0.0, 1.0)
		pts.append(Vector2(px, _surface(px, x, t, level, crest)))
		cols.append(DEEP.lerp(GLOW, pow(near, 1.6)))
	# the lip curls over and hangs; the face falls away under it, hollow, to
	# the foot. One smooth curve through these, never a polygon's corners
	var curl := _spline(PackedVector2Array([Vector2(0.0, 0.0), Vector2(34.0, -16.0), Vector2(84.0, 4.0),
		Vector2(104.0, 46.0), Vector2(84.0, 52.0), Vector2(56.0, 34.0), Vector2(50.0, LIP * 0.45),
		Vector2(58.0, LIP * 0.75), Vector2(86.0, LIP + 16.0 / l)]), 6)
	for i in range(curl.size()):
		var q := curl[i]
		pts.append(Vector2(x + q.x * l, top + q.y * l + (_surface(x, x, t, level, crest) - top) * (1.0 if i == 0 else 0.0)))
		# lit through the lip, darkening down the hollow face
		cols.append(GLOW.lightened(0.12).lerp(WATER, clampf((q.y - 30.0) / LIP, 0.0, 1.0)))
	pts.append(Vector2(x + 140.0 * l, BANK + 600.0))
	cols.append(DEEP_BASE)
	c.draw_polygon(pts, cols)
	# the paler, lit face under the lip, shading out into the body all round
	var clear := Color(WATER, 0.0)
	c.draw_polygon(PackedVector2Array([Vector2(x - 200.0 * l, level - crest * 0.25), Vector2(x - 10.0 * l, top + 24.0 * l),
		Vector2(x + 50.0 * l, top + 40.0 * l), Vector2(x + 48.0 * l, top + crest * 0.5), Vector2(x + 78.0 * l, level + 14.0),
		Vector2(x - 200.0 * l, level + 24.0)]), PackedColorArray([clear, Color(GLOW, 0.8), Color(GLOW.lightened(0.1), 0.85),
		Color(WATER, 0.7), Color(DEEP, 0.0), clear]))
	_barrel(c, x, top, l, level)
	_tumbling(c, x, t, level, crest, l)
	for k in range(6):
		var sx := x - 150.0 * l + float(k) * 34.0 * l
		c.draw_line(Vector2(sx, level - crest * 0.1 - float(k) * 24.0 * l), Vector2(sx + 40.0 * l, level + 10.0), PALE.darkened(0.1), 3.0)
	# foam along the crest: one rough band riding the surface, thickest at the
	# lip, its top a boil of uneven bubbles; whitewater heaped round the lip;
	# lace streaming down the face. One band and clumps, never a row of beads
	var band := PackedVector2Array()
	var under := PackedVector2Array()
	var span := 560.0 * sqrt(l)
	var x0 := x - 520.0 * sqrt(l)
	for i in range(41):
		var fx := x0 + float(i) / 40.0 * span
		var near := clampf(1.0 - (x - fx) / (320.0 * sqrt(l)), 0.0, 1.0)
		var sy := _surface(fx, x, t, level, crest)
		band.append(Vector2(fx, sy - 4.0 - 6.0 * near))
		under.append(Vector2(fx, sy + 6.0 + 14.0 * near + sin(fx * 0.09 + t * 7.0) * 3.0))
	under.reverse()
	var foam_poly := band.duplicate()
	foam_poly.append_array(under)
	c.draw_colored_polygon(foam_poly, Color(FOAM, 0.9))
	for i in range(40):
		var h := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
		var fx := x0 + (float(i) + h) / 40.0 * span
		var near := clampf(1.0 - (x - fx) / (320.0 * sqrt(l)), 0.0, 1.0)
		var sy := _surface(fx, x, t, level, crest)
		var r := (5.0 + 9.0 * near) * (0.6 + 0.8 * h) + sin(t * 9.0 + float(i) * 1.7) * 1.5
		c.draw_circle(Vector2(fx, sy - 4.0 - r * 0.4), r, FOAM)
		if h > 0.6:
			c.draw_circle(Vector2(fx + r * 0.6, sy - 6.0 - r * 0.9), r * 0.55, FOAM)
	# the whitewater round the lip: a churning heap, shaded underneath
	var lc := Vector2(x + 62.0 * l, top + 18.0 * l)
	for k in range(18):
		var h := fposmod(sin(float(k) * 78.233) * 12543.53, 1.0)
		var a := -2.3 + float(k) / 17.0 * 2.9
		var rr := (34.0 + 18.0 * h) * l
		var bp := lc + Vector2.from_angle(a + sin(t * 3.0 + float(k)) * 0.05) * rr
		var br := (9.0 + 10.0 * h + sin(t * 11.0 + float(k)) * 2.0) * sqrt(l)
		c.draw_circle(bp + Vector2(0, br * 0.3), br, PALE)
		c.draw_circle(bp, br, FOAM)
	# lace: white streaks pulled down the face as the water rises up it
	for k in range(5):
		var f := fposmod(t * 0.9 + float(k) * 0.2, 1.0)
		var lx := x - (40.0 + float(k) * 34.0) * l
		var ly := _surface(lx, x, t, level, crest)
		c.draw_polyline(PackedVector2Array([Vector2(lx, ly + 12.0), Vector2(lx - 10.0 * l, ly + (40.0 + 60.0 * f) * l),
			Vector2(lx - 4.0 * l, ly + (80.0 + 90.0 * f) * l)]), Color(FOAM, 0.55 * (1.0 - f * 0.5)), 3.0)
	# spray thrown off the lip, and the water pouring off it
	for p in range(16):
		var f := fposmod(t * 2.2 + float(p) / 16.0, 1.0)
		c.draw_circle(Vector2(x + (90.0 + f * 150.0) * l, top + (10.0 - f * 70.0 + f * f * 200.0) * l + sin(float(p) * 2.7) * 16.0),
			(6.0 * (1.0 - f) + 1.0) * sqrt(l), Color(FOAM, 1.0 - f))
	for p in range(5):
		var f := fposmod(t * 3.0 + float(p) / 5.0, 1.0)
		var dx := x + (88.0 + float(p) * 6.0) * l
		c.draw_line(Vector2(dx, top + 50.0 * l + f * (crest - 50.0 * l)), Vector2(dx + 4.0, top + 50.0 * l + f * (crest - 50.0 * l) + 40.0),
			Color(PALE, 0.8 * (1.0 - f)), 4.0)
	# riding it: a branch, a traffic cone on its side, and a duck, unbothered
	var bob := sin(t * 5.0) * 5.0
	var bx := x - 330.0
	var br := Vector2(bx, _surface(bx, x, t, level, crest) - 6.0 + bob)
	c.draw_line(br + Vector2(-70, 12), br + Vector2(70, -14), Color(0.32, 0.22, 0.12), 9.0)
	c.draw_line(br + Vector2(10, -2), br + Vector2(40, -40), Color(0.32, 0.22, 0.12), 5.0)
	c.draw_circle(br + Vector2(44, -44), 12.0, Color(0.36, 0.50, 0.24))
	var cx := x - 170.0
	var cone := Vector2(cx, _surface(cx, x, t, level, crest) - 4.0 - bob)
	c.draw_colored_polygon(PackedVector2Array([cone + Vector2(-34, -14), cone + Vector2(30, -4), cone + Vector2(-34, 10)]),
		Color(0.98, 0.50, 0.10))
	c.draw_line(cone + Vector2(-14, -10), cone + Vector2(-14, 7), FOAM, 6.0)
	var dx := x - 40.0
	var duck := Vector2(dx, _surface(dx, x, t, level, crest) - 14.0 + sin(t * 4.0 + 1.0) * 4.0)
	c.draw_colored_polygon(MillieSide.ellipse(duck, Vector2(26, 13)), Color(0.50, 0.40, 0.30))
	c.draw_circle(duck + Vector2(20, -18), 11.0, Color(0.16, 0.36, 0.22))
	c.draw_colored_polygon(PackedVector2Array([duck + Vector2(29, -20), duck + Vector2(42, -16), duck + Vector2(29, -13)]),
		Color(0.96, 0.74, 0.20))
	c.draw_circle(duck + Vector2(23, -21), 2.0, INK)


# The shade the crest throws ahead of itself: dark at the face, gone a few
# body lengths on, over the wall, the path and whoever is on it. It darkens
# as the surge closes on the pair, so the light goes before the water comes.
static func _looming(c: CanvasItem, x: float, top: float, l: float) -> void:
	var from := x + 80.0 * l
	var reach := 240.0 * l
	var a := 0.5
	var y0 := WALL_TOP - 30.0
	var y1 := BANK + 30.0
	c.draw_polygon(PackedVector2Array([Vector2(from, y0), Vector2(from + reach, y0 + 30.0),
		Vector2(from + reach * 0.8, y1), Vector2(from, y1)]),
		PackedColorArray([Color(0.02, 0.06, 0.09, a), Color(0.02, 0.06, 0.09, 0.0),
		Color(0.02, 0.06, 0.09, 0.0), Color(0.02, 0.06, 0.09, a)]))


# The hollow under the curl: a smooth tube of dark water between the face and
# the sheet pouring off the lip, deepest at the back and lit where the sheet
# falls, the sheet itself a pale curtain that closes it. A hollow the water
# wraps round, never a hole in it or a shard of black.
static func _barrel(c: CanvasItem, x: float, top: float, l: float, _level: float) -> void:
	var o := Vector2(x, top)
	# inside the tube: water seen through the curl, bounded by the lip above,
	# the face behind and the curtain in front; dark up under the lip, lighter
	# lower down, so it reads as water wrapping round, never a mouth
	var tube := _spline(PackedVector2Array([Vector2(102.0, 46.0), Vector2(86.0, 52.0), Vector2(62.0, 38.0),
		Vector2(52.0, 56.0), Vector2(54.0, 80.0), Vector2(66.0, 92.0), Vector2(76.0, 90.0), Vector2(86.0, 76.0),
		Vector2(96.0, 60.0), Vector2(102.0, 46.0)]), 4)
	tube.remove_at(tube.size() - 1)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for q in tube:
		pts.append(o + q * l)
		cols.append(DEEP_BASE.darkened(0.25).lerp(WATER.darkened(0.05), clampf((q.y - 40.0) / 52.0, 0.0, 1.0)))
	c.draw_polygon(pts, cols)
	# the sheet falling off the lip, a curtain lit on its outside
	var sheet := _spline(PackedVector2Array([Vector2(102.0, 46.0), Vector2(94.0, 60.0), Vector2(84.0, 78.0),
		Vector2(74.0, 90.0)]), 4)
	var curtain := PackedVector2Array()
	var curtain_c := PackedColorArray()
	for q in sheet:
		curtain.append(o + q * l)
		curtain_c.append(Color(PALE, 0.85))
	for i in range(sheet.size() - 1, -1, -1):
		curtain.append(o + (sheet[i] + Vector2(-7.0, 2.0)) * l)
		curtain_c.append(Color(GLOW, 0.5))
	c.draw_polygon(curtain, curtain_c)


# What the surge has already taken off the plain, rolling over in its face:
# a park bench and a litter bin, half under, turning as the water turns them.
static func _tumbling(c: CanvasItem, x: float, t: float, level: float, crest: float, l: float) -> void:
	var wood := Color(0.52, 0.36, 0.20)
	var iron := Color(0.12, 0.14, 0.16)
	var bx := x - 70.0 * l
	var bench := Vector2(bx, _surface(bx, x, t, level, crest) + 74.0 * l)
	c.draw_set_transform(bench, t * 2.2 + 0.6, Vector2.ONE * sqrt(l))
	for k in range(3):
		c.draw_rect(Rect2(-46.0, -14.0 + float(k) * 9.0, 92.0, 6.0), wood)
	c.draw_rect(Rect2(-40.0, -18.0, 5.0, 40.0), iron)
	c.draw_rect(Rect2(35.0, -18.0, 5.0, 40.0), iron)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var nx := x - 170.0 * l
	var bin := Vector2(nx, _surface(nx, x, t, level, crest) + 50.0 * l)
	c.draw_set_transform(bin, -t * 3.1, Vector2.ONE * sqrt(l))
	c.draw_rect(Rect2(-14.0, -20.0, 28.0, 40.0), Color(0.24, 0.40, 0.30))
	c.draw_rect(Rect2(-16.0, -22.0, 32.0, 6.0), iron)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# the surge's surface at px: the body's level, rising in the last stretch to
# its crest
static func _surface(px: float, x: float, t: float, level: float, crest: float) -> float:
	var near := clampf(1.0 - (x - px) / (320.0 * sqrt(crest / LIP)), 0.0, 1.0)
	return level - crest * near * near - sin(px * 0.02 + t * 6.0) * 6.0


# A Catmull-Rom curve through `pts`, `steps` points per span, ends included
static func _spline(pts: PackedVector2Array, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in range(n - 1):
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, n - 1)]
		for k in range(steps):
			var u := float(k) / float(steps)
			var u2 := u * u
			var u3 := u2 * u
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3))
	out.append(pts[n - 1])
	return out


# rain: streaks slanting down the frame, thickening as it sets in
static func _rain(c: CanvasItem, t: float, rain: float) -> void:
	if rain <= 0.0:
		return
	var n := int(70.0 * rain)
	for i in range(n):
		var fx := fmod(float(i) * 137.0, 4200.0) - 1500.0
		var fy := fposmod(float(i) * 89.0 + t * 900.0, 1500.0) - 500.0
		var p := Vector2(fx - fy * 0.18, fy)
		c.draw_line(p, p + Vector2(-8.0, 34.0), Color(0.86, 0.92, 0.96, 0.45), 2.0)


# the card: the wave breaking in from the left, its foam across the bottom,
# the duck still riding it
static func _title(c: CanvasItem, t: float) -> void:
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(-200, 0.0, 1680, 720.0 + 104.0), Color(0.56, 0.62, 0.66), Color(0.30, 0.38, 0.44))
	FilmKit.rays(c, t, Vector2(360, 430))
	var d := t - TITLE_AT
	c.draw_set_transform(Vector2(-300.0 + d * 120.0, -420.0 + sin(t * 9.0) * 4.0), 0.0, Vector2(1.6, 1.6))
	_surge(c, 300.0, t, 700.0, 420.0, false)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_rain(c, t, 1.0)
	FilmKit.slam(c, t, "RUN!", Vector2(880, 210))
	IntroKit.fade(c, 1.0 - Anim.span(t, TITLE_AT, TITLE_AT + 0.2), Color(1.0, 0.95, 0.85))
