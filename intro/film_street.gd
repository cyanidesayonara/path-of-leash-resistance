class_name FilmStreet
extends RefCounted

# A Barcelona street front side on, for the films: buildings of three bays in
# stone of slightly different tones split by pilasters, a parapet and a
# chimney or water tank against the sky, tall windows behind iron balconies
# that throw their shadows down the wall, flowerpots and a line of washing,
# shops and doors on the ground floor, and the street's shade gathering toward
# the pavement. Lit from the upper left, as every film is.
#
# One look for three times of day, chosen by `look.light`:
#   "day"   - sunlit stone, shops open, lamps off;
#   "dawn"  - warm low light, every shop's roller shutter down, a few windows
#             lit early, lamps still burning;
#   "night" - the stone in deep blue shade, most windows lit warm, light
#             spilling down the wall under them, shops lit, lamps burning.
# Other keys: `shut` (0..1, how many windows have their shutters closed) and
# `seed` (moves the pattern of pots, washing and lit windows along).
#
# Drawn in a frame whose pavement line is at y 600, moved to `foot`; the
# caller draws the sky behind it and its own pavement in front.

const INK := IntroKit.INK
const FOOT := 600.0
const BAY := 190.0
const STONES := [Color(0.87, 0.77, 0.63), Color(0.89, 0.74, 0.62), Color(0.84, 0.79, 0.70)]
const SHUTTER := Color(0.27, 0.47, 0.40)
const GLASS := Color(0.22, 0.27, 0.36)
const WARM := Color(1.0, 0.82, 0.50)
const NIGHT := Color(0.10, 0.12, 0.26)
const DOOR := Color(0.45, 0.30, 0.20)
const AWNINGS := [Color(0.80, 0.25, 0.35), Color(0.20, 0.55, 0.60), Color(0.95, 0.70, 0.20)]


# the stone as the light leaves it
static func _lit(col: Color, light: String) -> Color:
	match light:
		"night":
			return col.darkened(0.6).lerp(NIGHT, 0.5)
		"dawn":
			return col.lerp(Color(0.95, 0.66, 0.52), 0.22).darkened(0.08)
	return col


static func facade(c: CanvasItem, t: float, foot: float, x0: float, x1: float, look := {}) -> void:
	var light: String = look.get("light", "day")
	var shut: float = look.get("shut", 0.25)
	var sd: int = look.get("seed", 0)
	var night := light == "night"
	var dawn := light == "dawn"
	c.draw_set_transform(Vector2(0.0, foot - FOOT), 0.0, Vector2.ONE)
	var x := floorf(x0 / (BAY * 3.0)) * BAY * 3.0
	var k := int(round(x / BAY)) + sd
	while x < x1:
		var bld := int(floorf(float(k) / 3.0))
		var tone := _lit(STONES[posmod(bld, 3)], light)
		var roof := 40.0 + float(posmod(bld * 7, 3)) * 14.0
		if posmod(k, 3) == 0:
			IntroKit.vgrad(c, Rect2(x, roof, BAY * 3.0, FOOT - roof), tone.lightened(0.06), tone.darkened(0.12))
			c.draw_rect(Rect2(x - 4.0, roof - 18.0, BAY * 3.0 + 8.0, 20.0), tone.lightened(0.14))
			c.draw_rect(Rect2(x - 4.0, roof + 2.0, BAY * 3.0 + 8.0, 6.0), Color(0, 0, 0, 0.16))
			if posmod(bld, 2) == 0:
				c.draw_rect(Rect2(x + 400.0, roof - 64.0, 34.0, 46.0), tone.darkened(0.2))
				c.draw_rect(Rect2(x + 396.0, roof - 70.0, 42.0, 8.0), tone.darkened(0.3))
			else:
				var tank := _lit(Color(0.55, 0.57, 0.58), light)
				c.draw_rect(Rect2(x + 120.0, roof - 54.0, 70.0, 36.0), tank)
				c.draw_rect(Rect2(x + 120.0, roof - 54.0, 70.0, 6.0), tank.lightened(0.12))
			c.draw_rect(Rect2(x - 8.0, roof, 12.0, FOOT - roof), tone.lightened(0.1))
			c.draw_rect(Rect2(x + 4.0, roof, 6.0, FOOT - roof), Color(0, 0, 0, 0.12))
		for fl in range(2):
			_window(c, t, x, 110.0 + float(fl) * 170.0, k, fl, tone, light, shut)
		_ground_floor(c, x, k, tone, light)
		x += BAY
		k += 1
	# at dawn a haze of the low sun over it all, so the street sits back
	# behind whoever is in front of it
	if dawn:
		c.draw_rect(Rect2(x0, -200.0, x1 - x0, FOOT + 200.0), Color(0.98, 0.76, 0.58, 0.16))
	# the street's own shade gathering toward the pavement
	var shade := Color(0.10, 0.08, 0.14)
	IntroKit.vgrad(c, Rect2(x0, 420.0, x1 - x0, FOOT - 420.0), Color(shade, 0.0), Color(shade, 0.12 if night else 0.18))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# one window and its balcony, wy its top
static func _window(c: CanvasItem, t: float, x: float, wy: float, k: int, fl: int, tone: Color, light: String,
		shut: float) -> void:
	var night := light == "night"
	var win := Rect2(x + 46.0, wy, 74.0, 120.0)
	var h := posmod(k * 7 + fl * 3, 10)
	var closed := float(posmod(k * 3 + fl * 5, 8)) < shut * 8.0
	# lit at night most of the time, at dawn now and then
	var lit := (night and h < 7) or (light == "dawn" and h == 2 and not closed)
	c.draw_rect(win.grow(8.0), tone.darkened(0.16))
	if lit:
		IntroKit.vgrad(c, win, WARM.lightened(0.1), WARM.darkened(0.12))
		# someone at home: a lamp's shade or a figure behind the curtain
		if h % 3 == 0:
			c.draw_rect(Rect2(win.position.x + 40.0, wy + 50.0, 18.0, 70.0), Color(0.45, 0.28, 0.20, 0.55))
			c.draw_circle(Vector2(win.position.x + 49.0, wy + 42.0), 11.0, Color(0.45, 0.28, 0.20, 0.55))
		# its light spilling down the wall below
		IntroKit.vgrad(c, Rect2(win.position.x - 16.0, win.end.y, win.size.x + 32.0, 50.0),
			Color(WARM, 0.22 if night else 0.12), Color(WARM, 0.0))
	else:
		c.draw_rect(win, GLASS.darkened(0.4) if night else GLASS)
		c.draw_line(win.position + Vector2(12, 26), win.position + Vector2(40, 60), Color(1, 1, 1, 0.10), 6.0)
	c.draw_rect(Rect2(win.position.x, wy, win.size.x, 10.0), Color(0, 0, 0, 0.25))
	var shut_col := _lit(SHUTTER, light)
	if closed:
		c.draw_rect(win, shut_col)
		for sl in range(8):
			c.draw_line(Vector2(win.position.x, wy + 10.0 + float(sl) * 14.0),
				Vector2(win.end.x, wy + 10.0 + float(sl) * 14.0), shut_col.darkened(0.25), 2.0)
		# light through the slats
		if lit:
			for sl in range(8):
				c.draw_line(Vector2(win.position.x + 4.0, wy + 16.0 + float(sl) * 14.0),
					Vector2(win.end.x - 4.0, wy + 16.0 + float(sl) * 14.0), Color(WARM, 0.5), 2.0)
	else:
		if posmod(k * 3 + fl, 5) == 2:
			c.draw_rect(Rect2(win.position.x, wy + 6.0, 30.0, 114.0), Color(0.93, 0.88, 0.80, 0.85 if lit else 1.0))
		c.draw_rect(Rect2(win.position.x - 24.0, wy, 20.0, 120.0), shut_col)
		c.draw_rect(Rect2(win.end.x + 4.0, wy, 20.0, 120.0), shut_col)
	# the balcony: its shadow down the wall to the lower right (none at
	# night), its slab and its railing
	if not night:
		c.draw_colored_polygon(PackedVector2Array([Vector2(x + 20.0, wy + 127.0), Vector2(x + 146.0, wy + 127.0),
			Vector2(x + 170.0, wy + 152.0), Vector2(x + 44.0, wy + 152.0)]), Color(0, 0, 0, 0.13))
	c.draw_rect(Rect2(x + 20.0, wy + 118.0, 126.0, 9.0), tone.darkened(0.3))
	c.draw_rect(Rect2(x + 20.0, wy + 118.0, 126.0, 3.0), tone.lightened(0.1))
	if posmod(k * 5 + fl * 3, 7) < 3:
		for pp in range(3):
			var px := x + 34.0 + float(pp) * 38.0
			c.draw_rect(Rect2(px, wy + 102.0, 18.0, 16.0), _lit(Color(0.72, 0.36, 0.22), light))
			IntroScenery.crown(c, Vector2(px + 9.0, wy + 96.0), Vector2(13.0, 11.0), _lit(Color(0.30, 0.55, 0.27), light), pp + k)
			if pp == 1:
				c.draw_circle(Vector2(px + 5.0, wy + 92.0), 4.0, _lit(Color(0.92, 0.34, 0.48), light))
	c.draw_line(Vector2(x + 22.0, wy + 84.0), Vector2(x + 144.0, wy + 84.0), INK, 3.0)
	for bb in range(7):
		var bx := x + 24.0 + float(bb) * 20.0
		c.draw_line(Vector2(bx, wy + 84.0), Vector2(bx, wy + 118.0), INK, 2.0)
	if posmod(k + fl * 2, 6) == 4:
		var ly := wy + 70.0
		c.draw_line(Vector2(x + 24.0, ly), Vector2(x + 142.0, ly), Color(0.2, 0.2, 0.2, 0.6), 1.5)
		var cols := [Color(0.95, 0.95, 0.92), Color(0.30, 0.55, 0.85), Color(0.92, 0.66, 0.24)]
		for wsh in range(3):
			var wx := x + 36.0 + float(wsh) * 36.0
			var sway := sin(t * 2.0 + float(wsh)) * 3.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(wx, ly), Vector2(wx + 24.0, ly),
				Vector2(wx + 22.0 + sway, ly + 30.0), Vector2(wx + 2.0 + sway, ly + 30.0)]), _lit(cols[wsh], light))


# a shop under its awning (its roller shutter down at dawn), or a door
static func _ground_floor(c: CanvasItem, x: float, k: int, tone: Color, light: String) -> void:
	if posmod(k, 2) == 0:
		var shop := Rect2(x + 26.0, 470.0, 114.0, FOOT - 470.0)
		if light == "dawn":
			var steel := Color(0.56, 0.58, 0.60)
			c.draw_rect(shop, steel)
			for sl in range(int(shop.size.y / 12.0)):
				c.draw_line(Vector2(shop.position.x, shop.position.y + 6.0 + float(sl) * 12.0),
					Vector2(shop.end.x, shop.position.y + 6.0 + float(sl) * 12.0), steel.darkened(0.2), 2.0)
		else:
			IntroKit.vgrad(c, shop, Color(0.98, 0.86, 0.60), Color(0.74, 0.58, 0.40))
			for sh in range(3):
				c.draw_line(Vector2(shop.position.x + 8.0, 496.0 + float(sh) * 24.0),
					Vector2(shop.end.x - 8.0, 496.0 + float(sh) * 24.0), Color(0.45, 0.32, 0.22, 0.7), 3.0)
			c.draw_rect(shop, Color(GLASS, 0.1 if light == "night" else 0.25))
			if light == "night":
				# the shop's light out across the pavement
				IntroKit.vgrad(c, Rect2(shop.position.x - 20.0, FOOT - 40.0, shop.size.x + 40.0, 40.0),
					Color(WARM, 0.0), Color(WARM, 0.25))
		var awn := _lit(AWNINGS[posmod(k / 2, 3)], light)
		c.draw_rect(Rect2(x + 18.0, 450.0, 130.0, 22.0), awn)
		for st in range(5):
			c.draw_rect(Rect2(x + 18.0 + float(st) * 26.0, 450.0, 13.0, 22.0), awn.lightened(0.3))
		if light != "night":
			c.draw_colored_polygon(PackedVector2Array([Vector2(x + 18.0, 472.0), Vector2(x + 148.0, 472.0),
				Vector2(x + 160.0, 492.0), Vector2(x + 30.0, 492.0)]), Color(0, 0, 0, 0.14))
	else:
		var door := _lit(DOOR, light)
		c.draw_rect(Rect2(x + 52.0, 480.0, 62.0, FOOT - 480.0), door)
		c.draw_circle(Vector2(x + 83.0, 480.0), 31.0, door)
		c.draw_rect(Rect2(x + 58.0, 492.0, 22.0, 40.0), door.darkened(0.2))
		c.draw_rect(Rect2(x + 86.0, 492.0, 22.0, 40.0), door.darkened(0.2))
		c.draw_arc(Vector2(x + 83.0, 480.0), 31.0, PI, TAU, 16, tone.darkened(0.25), 6.0)


# a street lamp at lx, burning or not, its foot at `foot`
static func lamp(c: CanvasItem, lx: float, foot: float, on: bool, t := 0.0) -> void:
	var top := foot - 270.0
	c.draw_rect(Rect2(lx - 5.0, top, 10.0, 270.0), INK)
	c.draw_line(Vector2(lx, top + 6.0), Vector2(lx + 42.0, top - 8.0), INK, 5.0)
	var bulb := Vector2(lx + 46.0, top)
	if on:
		halo(c, bulb, 70.0, Color(1.0, 0.85, 0.50, 0.30 + 0.03 * sin(t * 3.0)))
		c.draw_circle(bulb, 10.0, Color(1.0, 0.95, 0.75))
	else:
		c.draw_circle(bulb, 9.0, Color(0.85, 0.85, 0.80))


# a round pool of light: one fan whose colour fades from the centre out
static func halo(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([at])
	var cols := PackedColorArray([col])
	for i in range(33):
		pts.append(at + Vector2.from_angle(float(i) / 32.0 * TAU) * r)
		cols.append(Color(col, 0.0))
	var tris := PackedVector2Array()
	var tcols := PackedColorArray()
	for i in range(1, 33):
		tris.append_array([pts[0], pts[i], pts[i + 1]])
		tcols.append_array([cols[0], cols[i], cols[i + 1]])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), PackedInt32Array(range(tris.size())), tris, tcols)
