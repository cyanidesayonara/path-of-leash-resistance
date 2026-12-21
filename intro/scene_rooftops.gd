class_name SceneRooftops
extends RefCounted

# Intro 2, "Down from the rooftops": the place first. Dawn over Barcelona's
# roofs (water tanks, chimneys, a basilica's spires far off, pigeons), the
# camera drops down a façade of green shutters, balconies, laundry and
# geraniums to a street door. It opens. Millie steps out, nose down. Your
# human follows, phone up. She looks up at them, then down the street; ears
# up, a crouch - and she lunges, the leash snaps taut, they lurch after her,
# the camera whips along and the title slams in.

const LENGTH := 13.0
const S := 1.5
const STREET := 640.0
const DOOR_X := 640.0
const TITLE_AT := 8.9


static func camera(t: float) -> Array:
	if t >= TITLE_AT:
		return [Vector2(640, 360), 1.0]
	var cy: float = Anim.k(t, [[0.0, -620.0], [0.8, -620.0], [4.6, 470.0, "io"]])
	var cx: float = Anim.k(t, [[0.0, 640.0], [7.9, 680.0, "io"], [8.3, 900.0, "out"], [8.85, 2200.0, "in"]])
	var z: float = Anim.k(t, [[0.0, 1.0], [4.0, 1.0], [5.2, 1.3, "io"], [7.6, 1.3], [7.9, 1.45, "io"], [8.3, 1.2, "out"]])
	return [Vector2(cx, cy), z]


static func _sky(c: CanvasItem) -> void:
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(-600, -1200.0, 3800, 900.0 + 900.0 / 13.0 + 1.0), Color(0.36, 0.42, 0.66), Color(0.99, 0.78, 0.58))
	c.draw_rect(Rect2(-600, -300, 3800, 1200), Color(0.99, 0.80, 0.60))
	# the sun's glow is a gradient: stacked discs read as rings
	FilmStreet.halo(c, Vector2(1020, -470), 340.0, Color(1.0, 0.88, 0.62, 0.55))
	FilmStreet.halo(c, Vector2(1020, -470), 90.0, Color(1.0, 0.96, 0.84, 0.9))
	c.draw_colored_polygon(MillieSide.ellipse(Vector2(1020, -470), Vector2(44, 44)), Color(1.0, 0.97, 0.88))
	# the far city in two depths, the farther paler in the haze
	var farther := Color(0.80, 0.64, 0.66)
	var x0 := -500.0
	var k0 := 0
	while x0 < 2600.0:
		var w0 := 50.0 + fmod(float(k0) * 41.0, 60.0)
		var h0 := 30.0 + fmod(float(k0) * 29.0, 50.0)
		c.draw_rect(Rect2(x0, -400.0 - h0, w0, h0 + 100.0), farther)
		x0 += w0
		k0 += 1
	var far := Color(0.70, 0.54, 0.58)
	var x := -500.0
	var k := 0
	while x < 2600.0:
		var w := 60.0 + fmod(float(k) * 37.0, 70.0)
		var h := 40.0 + fmod(float(k) * 53.0, 80.0)
		c.draw_rect(Rect2(x, -380.0 - h, w, h + 100.0), far)
		# the sun catches the blocks' east edges
		c.draw_rect(Rect2(x + w - 5.0, -380.0 - h, 5.0, h), far.lerp(Color(1.0, 0.82, 0.60), 0.35))
		if k % 3 == 1:
			c.draw_rect(Rect2(x + w * 0.3, -380.0 - h + 14.0, 8.0, 6.0), far.darkened(0.12))
			c.draw_rect(Rect2(x + w * 0.6, -380.0 - h + 14.0, 8.0, 6.0), far.darkened(0.12))
		x += w
		k += 1
	IntroKit.vgrad(c, Rect2(-600, -470.0, 3800, 170.0), Color(0.99, 0.80, 0.60, 0.0), Color(0.99, 0.80, 0.60, 0.45))
	for sp: Array in [[300.0, 260.0], [330.0, 300.0], [362.0, 280.0], [394.0, 240.0]]:
		var bx: float = sp[0]
		var hh: float = sp[1]
		c.draw_rect(Rect2(bx - 9.0, -380.0 - hh, 18.0, hh), far.darkened(0.08))
		c.draw_colored_polygon(MillieSide.ellipse(Vector2(bx, -380.0 - hh), Vector2(9, 18)), far.darkened(0.08))
		c.draw_circle(Vector2(bx, -396.0 - hh), 4.0, far.darkened(0.08))


static func _roofs(c: CanvasItem, t: float) -> void:
	# the neighbouring roofs, terracotta, with what sits on Barcelona roofs
	var tile := Color(0.76, 0.42, 0.28)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-600, -300), Vector2(-100, -390), Vector2(400, -300)]), tile.darkened(0.1))
	c.draw_colored_polygon(PackedVector2Array([Vector2(900, -300), Vector2(1350, -380), Vector2(1900, -300)]), tile)
	# courses of tiles, and the sun along the ridge facing it
	for r in range(1, 5):
		var f := float(r) / 5.0
		c.draw_line(Vector2(-600, -300).lerp(Vector2(-100, -390), f), Vector2(400, -300).lerp(Vector2(-100, -390), f), tile.darkened(0.25), 2.0)
		c.draw_line(Vector2(900, -300).lerp(Vector2(1350, -380), f), Vector2(1900, -300).lerp(Vector2(1350, -380), f), tile.darkened(0.18), 2.0)
	c.draw_line(Vector2(-100, -390), Vector2(400, -300), tile.lightened(0.25), 3.0)
	c.draw_line(Vector2(900, -300), Vector2(1350, -380), tile.lightened(0.3), 3.0)
	for tk: Vector2 in [Vector2(250, -330), Vector2(1240, -360), Vector2(1460, -340)]:
		c.draw_rect(Rect2(tk + Vector2(-26, -50), Vector2(52, 50)).grow(2.0), IntroKit.INK)
		c.draw_rect(Rect2(tk + Vector2(-26, -50), Vector2(52, 50)), Color(0.86, 0.86, 0.84))
		c.draw_colored_polygon(MillieSide.ellipse(tk + Vector2(0, -50), Vector2(26, 6)), Color(0.70, 0.70, 0.70))
	for ch: Vector2 in [Vector2(-40, -400), Vector2(1080, -360)]:
		c.draw_rect(Rect2(ch + Vector2(-10, -40), Vector2(20, 44)), Color(0.56, 0.36, 0.26))
		c.draw_rect(Rect2(ch + Vector2(-16, -46), Vector2(32, 8)), Color(0.40, 0.26, 0.20))
	for an: Vector2 in [Vector2(160, -380), Vector2(1350, -380)]:
		c.draw_line(an, an + Vector2(0, -70), IntroKit.INK, 3.0)
		for j in range(3):
			c.draw_line(an + Vector2(-20 + j * 4, -60 + j * 14), an + Vector2(20 - j * 4, -60 + j * 14), IntroKit.INK, 2.0)
	# pigeons crossing the dawn
	for p in range(3):
		var px := fmod(t * 160.0 + float(p) * 260.0, 2000.0) - 400.0
		var py := -560.0 + float(p) * 40.0 + sin(t * 2.0 + float(p)) * 10.0
		var flap := sin(t * 16.0 + float(p) * 2.0) * 8.0
		c.draw_polyline(PackedVector2Array([Vector2(px - 14, py - flap), Vector2(px, py), Vector2(px + 14, py - flap)]), IntroKit.INK, 3.0)


static func _facade(c: CanvasItem, t: float, door_open: float) -> void:
	var wall := Color(0.88, 0.70, 0.48)
	# the dawn rakes the top floors warm and leaves the street in cool shade
	IntroKit.vgrad(c, Rect2(-600, -300, 3800, STREET + 300), wall.lerp(Color(1.0, 0.80, 0.56), 0.35),
		wall.darkened(0.16).lerp(Color(0.62, 0.56, 0.62), 0.22))
	# the render's old patching: soft lighter and darker patches
	for pt: Vector3 in [Vector3(40, -120, 140), Vector3(900, 60, 180), Vector3(1320, -200, 120), Vector3(420, 300, 110)]:
		c.draw_colored_polygon(MillieSide.ellipse(Vector2(pt.x, pt.y), Vector2(pt.z, pt.z * 0.45)), Color(1, 1, 1, 0.03))
	for pt: Vector3 in [Vector3(-200, 200, 130), Vector3(1180, 280, 150), Vector3(640, -180, 100)]:
		c.draw_colored_polygon(MillieSide.ellipse(Vector2(pt.x, pt.y), Vector2(pt.z, pt.z * 0.4)), Color(0.4, 0.25, 0.15, 0.03))
	# pilasters between the bays, lit on their sunward face
	for px: float in [-210.0, 450.0, 1110.0, 1770.0]:
		c.draw_rect(Rect2(px, -300, 40, 700), Color(1, 1, 1, 0.07))
		c.draw_rect(Rect2(px + 32, -300, 8, 700), Color(0.3, 0.18, 0.1, 0.10))
	# cornice, and the shadow it throws down the wall
	c.draw_rect(Rect2(-600, -286, 3800, 26), Color(0.3, 0.16, 0.10, 0.12))
	c.draw_rect(Rect2(-600, -316, 3800, 24), wall.lightened(0.22))
	c.draw_rect(Rect2(-600, -296, 3800, 4), Color(1, 1, 1, 0.25))
	c.draw_rect(Rect2(-600, -292, 3800, 6), wall.darkened(0.3))
	for dx in range(-30, 160):
		c.draw_rect(Rect2(float(dx) * 24.0, -292, 10, 8), wall.darkened(0.38))
	# three floors of windows with green shutters and iron balconies
	for fl in range(3):
		var wy := -220.0 + float(fl) * 200.0
		# a string course under each floor's sills
		c.draw_rect(Rect2(-600, wy + 166, 3800, 8), wall.lightened(0.10))
		c.draw_rect(Rect2(-600, wy + 174, 3800, 3), wall.darkened(0.22))
		for col in range(-1, 7):
			var wx := 120.0 + float(col) * 220.0
			var win := Rect2(wx, wy, 90, 140)
			c.draw_rect(win.grow(6.0), wall.darkened(0.12))
			# a lintel and keystone over the opening
			c.draw_rect(Rect2(wx - 12, wy - 18, 114, 12), wall.lightened(0.14))
			c.draw_rect(Rect2(wx - 12, wy - 7, 114, 2), wall.darkened(0.25))
			c.draw_colored_polygon(PackedVector2Array([Vector2(wx + 37, wy - 22), Vector2(wx + 53, wy - 22),
				Vector2(wx + 50, wy - 4), Vector2(wx + 40, wy - 4)]), wall.lightened(0.24))
			var lit := (col == 5 and fl == 0) or (col == 1 and fl == 2)
			c.draw_rect(win, Color(0.98, 0.78, 0.44) if lit else Color(0.20, 0.16, 0.14))
			var open := fmod(float(col * 3 + fl), 4.0) < 2.0
			var shut := Color(0.30, 0.52, 0.38)
			if open:
				# the reveal's shadow, a curtain stirring, then the shutters folded back
				if not lit:
					c.draw_rect(Rect2(wx, wy, 90, 12), Color(0, 0, 0, 0.35))
					c.draw_rect(Rect2(wx, wy, 10, 140), Color(0, 0, 0, 0.25))
				var cur := sin(t * 1.4 + float(col)) * 4.0
				var cc := Color(0.96, 0.92, 0.84) if (col + fl) % 2 == 0 else Color(0.90, 0.82, 0.70)
				c.draw_colored_polygon(PackedVector2Array([Vector2(wx + 6, wy + 4), Vector2(wx + 34, wy + 4),
					Vector2(wx + 26 + cur, wy + 96), Vector2(wx + 6, wy + 96)]), Color(cc, 0.85))
				for sx: float in [wx - 40.0, wx + 92.0]:
					c.draw_rect(Rect2(sx, wy, 38, 140), shut)
					c.draw_rect(Rect2(sx + 2, wy + 2, 4, 136), shut.lightened(0.18))
					for sl in range(10):
						c.draw_line(Vector2(sx + 4, wy + 10.0 + float(sl) * 13.0), Vector2(sx + 34, wy + 10.0 + float(sl) * 13.0), shut.darkened(0.22), 1.5)
			else:
				c.draw_rect(win, shut)
				for sl in range(10):
					c.draw_line(Vector2(wx, wy + 8.0 + float(sl) * 13.0), Vector2(wx + 90, wy + 8.0 + float(sl) * 13.0), shut.darkened(0.25), 2.0)
				c.draw_line(Vector2(wx + 45, wy), Vector2(wx + 45, wy + 140), shut.darkened(0.35), 2.0)
			# the balcony: slab and its shadow, rail, bars, and on some a pot of geraniums
			c.draw_colored_polygon(PackedVector2Array([Vector2(wx - 20, wy + 150), Vector2(wx + 110, wy + 150),
				Vector2(wx + 124, wy + 172), Vector2(wx - 6, wy + 172)]), Color(0.25, 0.14, 0.10, 0.16))
			c.draw_rect(Rect2(wx - 20, wy + 140, 130, 10), wall.darkened(0.3))
			c.draw_rect(Rect2(wx - 20, wy + 140, 130, 3), wall.lightened(0.1))
			c.draw_line(Vector2(wx - 18, wy + 100), Vector2(wx + 108, wy + 100), IntroKit.INK, 3.0)
			for bar in range(9):
				c.draw_line(Vector2(wx - 14.0 + float(bar) * 15.0, wy + 100), Vector2(wx - 14.0 + float(bar) * 15.0, wy + 140), IntroKit.INK, 2.0)
			if (col + fl) % 3 == 0:
				c.draw_rect(Rect2(wx + 4, wy + 86, 22, 16), Color(0.74, 0.40, 0.26))
				for gi in range(4):
					c.draw_circle(Vector2(wx + 8.0 + float(gi) * 5.0, wy + 82.0 - float(gi % 2) * 5.0), 5.0, Color(0.88, 0.16, 0.22))
				c.draw_circle(Vector2(wx + 12, wy + 88), 4.0, Color(0.30, 0.52, 0.30))
		# laundry strung across between two balconies on the middle floor
		if fl == 1:
			var la := Vector2(560, wy + 60)
			var lb := Vector2(780, wy + 60)
			c.draw_line(la, lb, IntroKit.INK, 1.5)
			for gi in range(4):
				var gx := la.x + 30.0 + float(gi) * 50.0
				var sway := sin(t * 2.0 + float(gi)) * 3.0
				var gc: Color = [Color(0.96, 0.96, 0.92), Color(0.30, 0.50, 0.82), Color(0.94, 0.70, 0.30), Color(0.86, 0.36, 0.40)][gi]
				c.draw_colored_polygon(PackedVector2Array([Vector2(gx - 14 + sway, wy + 106), Vector2(gx + 14 + sway, wy + 106),
					Vector2(gx + 16 + sway * 2.0, wy + 112), Vector2(gx - 10 + sway * 2.0, wy + 112)]), Color(0.25, 0.14, 0.10, 0.12))
				c.draw_colored_polygon(PackedVector2Array([Vector2(gx - 14, wy + 60), Vector2(gx + 14, wy + 60),
					Vector2(gx + 12 + sway, wy + 100), Vector2(gx - 12 + sway, wy + 100)]), gc)
				c.draw_line(Vector2(gx - 6, wy + 57), Vector2(gx - 6, wy + 64), IntroKit.INK, 2.0)
				c.draw_line(Vector2(gx + 6, wy + 57), Vector2(gx + 6, wy + 64), IntroKit.INK, 2.0)
	# the street floor's stone plinth, block by block
	var stone := Color(0.66, 0.60, 0.54)
	c.draw_rect(Rect2(-600, 404, 3800, STREET - 404), stone)
	c.draw_rect(Rect2(-600, 404, 3800, 6), stone.lightened(0.18))
	for row in range(4):
		var ry := 410.0 + float(row) * 58.0
		c.draw_line(Vector2(-600, ry), Vector2(3200, ry), stone.darkened(0.18), 2.0)
		var off := 0.0 if row % 2 == 0 else 70.0
		for bx in range(-5, 24):
			var jx := float(bx) * 140.0 + off
			c.draw_line(Vector2(jx, ry), Vector2(jx, ry + 58.0), stone.darkened(0.18), 2.0)
	IntroKit.vgrad(c, Rect2(-600, STREET - 60, 3800, 60), Color(0, 0, 0, 0.0), Color(0.1, 0.06, 0.08, 0.22))
	# the street level: shop shutters either side, the door in the middle
	for sx: float in [180.0, 960.0]:
		c.draw_rect(Rect2(sx - 10, 420, 220, STREET - 420), stone.darkened(0.3))
		c.draw_rect(Rect2(sx, 430, 200, STREET - 430), Color(0.56, 0.58, 0.60))
		for sl in range(14):
			c.draw_line(Vector2(sx, 436.0 + float(sl) * 14.0), Vector2(sx + 200, 436.0 + float(sl) * 14.0), Color(0.44, 0.46, 0.48), 2.0)
		c.draw_rect(Rect2(sx, 430, 200, 10), Color(0.38, 0.40, 0.42))
		c.draw_rect(Rect2(sx + 90, STREET - 14, 20, 8), Color(0.30, 0.30, 0.32))
	# faded tags on the shutters, as on every shut shop at dawn
	c.draw_polyline(PackedVector2Array([Vector2(206, 520), Vector2(232, 488), Vector2(250, 530), Vector2(276, 492),
		Vector2(300, 524), Vector2(338, 500)]), Color(0.84, 0.22, 0.52, 0.55), 6.0)
	c.draw_polyline(PackedVector2Array([Vector2(990, 560), Vector2(1010, 520), Vector2(1036, 556), Vector2(1060, 514),
		Vector2(1090, 548)]), Color(0.20, 0.62, 0.66, 0.5), 6.0)
	c.draw_polyline(PackedVector2Array([Vector2(1094, 506), Vector2(1130, 498), Vector2(1110, 534), Vector2(1144, 528)]),
		Color(0.96, 0.72, 0.22, 0.5), 4.0)
	var dr := Rect2(DOOR_X - 90, 400, 180, STREET - 400)
	c.draw_rect(dr.grow(14.0), stone.lightened(0.08))
	c.draw_colored_polygon(MillieSide.ellipse(Vector2(DOOR_X, 400), Vector2(104, 50)), stone.lightened(0.08))
	c.draw_colored_polygon(PackedVector2Array([Vector2(DOOR_X - 12, 346), Vector2(DOOR_X + 12, 346),
		Vector2(DOOR_X + 9, 366), Vector2(DOOR_X - 9, 366)]), stone.lightened(0.24))
	c.draw_rect(dr, Color(0.10, 0.08, 0.07))
	c.draw_colored_polygon(MillieSide.ellipse(Vector2(DOOR_X, 400), Vector2(90, 40)), Color(0.10, 0.08, 0.07))
	# the fanlight's iron fan over the door
	for fi in range(7):
		var fa := PI + PI * float(fi + 1) / 8.0
		c.draw_line(Vector2(DOOR_X, 400), Vector2(DOOR_X, 400) + Vector2(cos(fa) * 86.0, sin(fa) * 38.0), IntroKit.INK.lightened(0.15), 2.0)
	c.draw_line(Vector2(DOOR_X - 90, 400), Vector2(DOOR_X + 90, 400), IntroKit.INK.lightened(0.15), 3.0)
	# two leaves, swinging in
	var lw := 90.0 * (1.0 - door_open * 0.8)
	for side: float in [-1.0, 1.0]:
		var lr := Rect2(DOOR_X - lw if side < 0.0 else DOOR_X, 402, lw, STREET - 402)
		if side > 0.0:
			lr.position.x = DOOR_X + 90.0 - lw
		if side < 0.0:
			lr.position.x = DOOR_X - 90.0
		c.draw_rect(lr, Color(0.44, 0.28, 0.18))
		c.draw_rect(Rect2(lr.position + Vector2(10, 20), Vector2(maxf(lw - 20.0, 1.0), 90)), Color(0.38, 0.24, 0.15))
		c.draw_rect(Rect2(lr.position + Vector2(10, 130), Vector2(maxf(lw - 20.0, 1.0), 90)), Color(0.38, 0.24, 0.15))
		c.draw_rect(Rect2(lr.position + Vector2(10, 20), Vector2(maxf(lw - 20.0, 1.0), 3)), Color(0.56, 0.38, 0.24))
		c.draw_rect(Rect2(lr.position + Vector2(10, 130), Vector2(maxf(lw - 20.0, 1.0), 3)), Color(0.56, 0.38, 0.24))
		if lw > 30.0:
			c.draw_circle(Vector2(lr.position.x + (lw - 14.0 if side < 0.0 else 14.0), 520), 5.0, Color(0.86, 0.70, 0.30))
	# the number over the door and a lamp still burning beside it
	var plate := Vector2(DOOR_X - 150, 380)
	c.draw_rect(Rect2(plate.x - 20, plate.y, 40, 26).grow(2.0), IntroKit.INK)
	c.draw_rect(Rect2(plate.x - 20, plate.y, 40, 26), Color(0.94, 0.94, 0.90))
	c.draw_rect(Rect2(plate.x - 12, plate.y + 6, 24, 14), Color(0.18, 0.36, 0.62))
	var lamp := Vector2(DOOR_X + 150, 360)
	FilmStreet.halo(c, lamp, 110.0, Color(1.0, 0.84, 0.50, 0.30))
	c.draw_line(lamp + Vector2(-30, -30), lamp + Vector2(0, -30), IntroKit.INK, 4.0)
	c.draw_line(lamp + Vector2(0, -30), lamp + Vector2(0, -18), IntroKit.INK, 3.0)
	c.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-14, -18), lamp + Vector2(14, -18),
		lamp + Vector2(10, 12), lamp + Vector2(-10, 12)]), IntroKit.INK)
	c.draw_colored_polygon(PackedVector2Array([lamp + Vector2(-10, -14), lamp + Vector2(10, -14),
		lamp + Vector2(7, 8), lamp + Vector2(-7, 8)]), Color(1.0, 0.88, 0.56))
	# the pavement and the kerb, a panot's flower pressed in each slab
	c.draw_rect(Rect2(-600, STREET, 3800, 200), Color(0.74, 0.70, 0.64))
	IntroKit.vgrad(c, Rect2(-600, STREET, 3800, 40), Color(0.2, 0.14, 0.16, 0.25), Color(0.2, 0.14, 0.16, 0.0))
	c.draw_rect(Rect2(-600, STREET + 120, 3800, 14), Color(0.58, 0.55, 0.50))
	c.draw_rect(Rect2(-600, STREET + 120, 3800, 3), Color(0.84, 0.80, 0.74))
	for px in range(-6, 30):
		c.draw_line(Vector2(float(px) * 110.0, STREET), Vector2(float(px) * 110.0 - 30.0, STREET + 120), Color(0.66, 0.62, 0.56), 2.0)
		var fc := Vector2(float(px) * 110.0 + 40.0, STREET + 60.0)
		for q in range(4):
			var qa := float(q) * PI * 0.5
			c.draw_colored_polygon(MillieSide.ellipse(fc + Vector2(cos(qa) * 16.0, sin(qa) * 7.0), Vector2(12, 5)), Color(0.70, 0.66, 0.60))
		c.draw_colored_polygon(MillieSide.ellipse(fc, Vector2(5, 2.5)), Color(0.68, 0.64, 0.58))


static func draw(c: CanvasItem, t_real: float) -> void:
	var t := Anim.twos(t_real)
	if t_real >= TITLE_AT:
		_title(c, t_real)
		return
	var door_open: float = Anim.k(t, [[4.6, 0.0], [5.0, 1.0, "out"]])
	_sky(c)
	_roofs(c, t_real)
	_facade(c, t_real, door_open)
	# Millie: out of the dark doorway, nose down, then the lunge
	var mx: float = Anim.k(t, [[4.9, DOOR_X - 40.0], [6.0, 780.0, "out"], [7.9, 780.0], [8.6, 1700.0, "in"]])
	var sniff := Anim.span(t, 5.0, 6.2) * (1.0 - Anim.span(t, 6.3, 6.6))
	var crouch := Anim.span(t, 7.3, 7.8) * (1.0 - Anim.span(t, 7.85, 7.95))
	var go := Anim.span(t, 7.85, 7.95)
	var walk := Anim.span(t, 4.9, 6.0) * (1.0 - Anim.span(t, 5.9, 6.0))
	var pose := {
		"lean": 0.25 * sniff + 0.22 * crouch + 0.12 * go,
		"crouch": crouch,
		"head_up": -0.45 * sniff + Anim.k(t, [[6.4, 0.0], [6.7, 0.8, "out"], [7.1, 0.8], [7.3, 0.1, "io"]]),
		"reach": sin(t_real * 13.0) * 0.6 * walk + go,
		"push": -sin(t_real * 13.0) * 0.6 * walk + 0.4 * crouch + 0.9 * go,
		"ear": Anim.k(t, [[7.0, 0.0], [7.2, -0.4, "out"], [7.85, -0.4], [7.95, 1.2, "snap"]]),
		"tail": Anim.k(t, [[6.7, 0.0], [6.9, 0.5, "out"]]) * sin(t_real * 16.0) * (1.0 - go),
		"mouth": 0.8 * go,
		"brow": Anim.k(t, [[6.6, 0.0], [6.8, 1.0, "out"], [7.3, 1.0], [7.5, -1.0, "io"]]),
	}
	var sq := Anim.squash(Anim.k(t, [[7.3, 1.0], [7.8, 0.8, "io"], [7.95, 1.35, "snap"]]))
	if t > 7.9:
		sq = Vector2(1.35, 0.8)
	var mpos := Vector2(mx, STREET + 70.0) + Anim.boil(t_real, 2.0, 0.5)
	# your human: out of the door a beat later, then yanked along
	var hx: float = Anim.k(t, [[5.6, DOOR_X - 60.0], [6.6, 620.0, "out"], [7.95, 620.0], [8.6, 1500.0, "in"]])
	var hwalk := Anim.span(t, 5.6, 6.6) * (1.0 - Anim.span(t, 6.5, 6.6))
	var hgo := Anim.span(t, 7.95, 8.1)
	var hpose := {
		"stride": t_real * 9.0, "stride_amp": maxf(hwalk, hgo),
		"phone": 1.0, "glow": 0.4, "reach": 0.4 + 0.6 * hgo,
		"lean": 0.85 * hgo, "lift": 0.5 * hgo, "head": 0.3 * hgo, "mouth": hgo,
	}
	var hand := Vector2.ZERO
	if t > 5.5:
		hand = IntroKit.human(c, Vector2(hx, STREET + 70.0), S, 1.0, Vector2(1.2, 0.88) if hgo > 0.0 else Vector2.ONE, hpose)
	if t < 4.85:
		IntroKit.fade(c, 1.0 - Anim.span(t_real, 0.0, 1.0))
		return
	var m := IntroKit.millie(c, mpos, S * 0.95, 1.0, sq, pose)
	if t > 5.5:
		IntroKit.leash(c, m["ring"], hand, Anim.k(t, [[5.5, 50.0], [7.8, 40.0], [7.95, 0.0, "snap"]]))
	else:
		# the leash, ahead of whoever is holding it in the dark
		IntroKit.leash(c, m["ring"], Vector2(DOOR_X - 90.0, STREET - 40.0), 30.0)
	if t > 7.9:
		IntroKit.speed_lines(c, mpos + Vector2(-60, -70), Vector2.RIGHT, 160.0)
		IntroKit.speed_lines(c, Vector2(hx, STREET - 160.0), Vector2.RIGHT, 120.0, 3)
	IntroKit.fade(c, 1.0 - Anim.span(t_real, 0.0, 1.0))
	# the whip: a white streak as the camera flies along
	IntroKit.fade(c, Anim.span(t_real, 8.6, 8.9), Color(1.0, 0.95, 0.85))


static func _title(c: CanvasItem, t: float) -> void:
	# the sunny street the lunge took them into, behind the title
	# one smooth gradient: flat bands showed their steps
	IntroKit.vgrad(c, Rect2(0, 0.0, 1280, 720.0 + 720.0 / 7.0 + 1.0), Color(0.99, 0.84, 0.62), Color(0.88, 0.70, 0.48))
	c.draw_rect(Rect2(0, 560, 1280, 160), Color(0.74, 0.70, 0.64))
	IntroTitle.draw(c, t - TITLE_AT, "slam")
	# the thump: dust from where it hit
	var d := Anim.span(t, TITLE_AT + 0.28, TITLE_AT + 0.9)
	if d > 0.0 and d < 1.0:
		for k in range(6):
			var a := float(k) / 5.0 * PI
			IntroKit.puff(c, Vector2(640, 420) + Vector2(cos(a) * (380.0 + d * 120.0), sin(a) * 30.0 + 40.0), 16.0 * (1.0 - d), 1.0 - d)
	IntroKit.fade(c, 1.0 - Anim.span(t, TITLE_AT, TITLE_AT + 0.25), Color(1.0, 0.95, 0.85))
