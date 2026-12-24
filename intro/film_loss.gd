class_name FilmLoss
extends RefCounted

# The lost walk's film: a short side-on sting played as a walk is lost, just
# before its card (main.gd, _death). The two of them on a street, your human
# on the phone, and then whatever ended the walk, as the card's joke tells
# it: the phone flying and cracking three times, your human down a manhole
# (the phone gets a signal down there), down a cellar onto the delivery, her
# down a hole and fine, both of them over an edge into the sea, or the
# chase's shadow falling over them. A beat to take it in, then an iris closes
# on her and the card comes up. Played by intro/film_player.gd like every
# film, so it is skipped by any key and never plays headless, for the
# autowalk, in a shot run or with --no-films.
#
# One script for every cause: set `cause` before playing it (`for_cause`).

const LENGTH := 3.9
const BG := Color(0.07, 0.07, 0.11)
const FEET := 600.0              # the pavement the pair walks on
const S := FilmKit.S             # the pair's scale, as the chase films'
const INK := IntroKit.INK

# the beats every cause shares
const GAG_AT := 0.95             # what goes wrong starts
const IRIS_AT := 3.05            # the iris starts closing on her
const IRIS_END := 3.75

# the hole in the pavement (manhole, cellar, her hole): its centre and width
const HOLE_X := 780.0
const HOLE_W := 132.0
# the sea wall's edge and the water below it
const EDGE_X := 840.0
const SEA_Y := FEET + 230.0

# the street, Eixample stone in afternoon light
const SKY_TOP := Color(0.46, 0.66, 0.86)
const SKY_LOW := Color(0.93, 0.86, 0.74)
const STONE := Color(0.87, 0.77, 0.63)
const STONE_SHADE := Color(0.74, 0.63, 0.50)
const SHUTTER := Color(0.27, 0.47, 0.40)
const GLASS := Color(0.22, 0.27, 0.36)
const PAVE := Color(0.76, 0.72, 0.66)
const PAVE_FACE := Color(0.58, 0.55, 0.51)
const PAVE_LINE := Color(0.68, 0.64, 0.58)
const SHAFT := Color(0.05, 0.05, 0.07)
const SEA := Color(0.16, 0.42, 0.56)
const SEA_LIT := Color(0.42, 0.68, 0.78)
const STEEL := Color(0.42, 0.44, 0.47)
const CARDBOARD := Color(0.72, 0.53, 0.32)
const EARTH := Color(0.55, 0.40, 0.26)
const PHONE_BODY := Color(0.12, 0.12, 0.15)
const SCREEN := Color(0.55, 0.80, 0.98)
const CRACK := Color(0.96, 0.98, 1.0)

const CAUSES := ["phone", "manhole", "cellar", "trench", "dog_hole", "edge", "chase"]

static var cause := "phone"

# the sound cues per cause: [time, sound, pitch, volume dB]
const CUES_BY := {
	"phone": [[1.05, "bump", 0.8, -6.0], [1.75, "clack", 1.1, -6.0], [2.0, "clack", 0.95, -4.0],
		[2.25, "crack", 1.0, -2.0], [2.7, "groan", 0.9, -10.0]],
	"manhole": [[1.30, "whoa", 1.0, -4.0], [1.75, "grunt", 0.7, -4.0], [2.35, "chime", 1.4, -8.0]],
	"cellar": [[1.30, "whoa", 1.0, -4.0], [1.70, "thud", 0.85, -2.0], [1.95, "rustle", 0.8, -6.0],
		[2.35, "chime", 1.4, -8.0]],
	"trench": [[1.30, "whoa", 1.0, -4.0], [1.75, "thud", 0.7, -3.0], [2.35, "chime", 1.4, -8.0]],
	"dog_hole": [[1.55, "whoa", 1.1, -4.0], [1.85, "intro_taut", 1.0, -8.0], [2.45, "bark", 1.1, -6.0]],
	"edge": [[1.45, "intro_taut", 1.0, -8.0], [1.65, "whoa", 0.95, -3.0], [2.15, "splash", 0.9, -2.0],
		[2.32, "splash", 0.85, -2.0]],
	"chase": [[1.0, "rumble", 1.0, -4.0], [1.25, "hiss", 0.8, -10.0], [2.0, "rumble", 1.2, -3.0]],
}
# the playing cause's cues, as every film's CUES (set by for_cause)
static var CUES: Array = CUES_BY["phone"]


static func for_cause(c: String) -> GDScript:
	cause = c if c in CAUSES else "phone"
	CUES = CUES_BY[cause]
	var me: GDScript = load("res://intro/film_loss.gd")
	return me


static func has_film(c: String) -> bool:
	return c in CAUSES


# ------------------------------------------------------------------ camera

static func camera(t: float) -> Array:
	match cause:
		"phone":
			# a push in on the phone as it lands and cracks, then back out to
			# the two of them
			var p: Vector2 = Anim.k(t, [[0.0, Vector2(640, 430)], [1.6, Vector2(800, 430), "io"],
				[1.85, Vector2(PHONE_REST.x, PHONE_REST.y - 30.0), "snap"], [2.45, Vector2(PHONE_REST.x, PHONE_REST.y - 30.0)],
				[2.75, Vector2(900, 470), "io"]])
			var z: float = Anim.k(t, [[0.0, 1.15], [1.6, 1.1], [1.85, 2.6, "snap"], [2.45, 2.7], [2.75, 1.3, "io"]])
			return [p, z]
		"manhole", "cellar", "trench":
			var p2: Vector2 = Anim.k(t, [[0.0, Vector2(600, 440)], [1.2, Vector2(HOLE_X - 40.0, 440)],
				[1.8, Vector2(HOLE_X, 500), "out"], [2.3, Vector2(HOLE_X, 520), "io"]])
			var z2: float = Anim.k(t, [[0.0, 1.15], [1.2, 1.2], [1.8, 1.45, "out"], [2.3, 1.6, "io"]])
			return [p2, z2]
		"dog_hole":
			var p3: Vector2 = Anim.k(t, [[0.0, Vector2(620, 440)], [1.1, Vector2(HOLE_X - 60.0, 470), "io"],
				[2.2, Vector2(HOLE_X - 50.0, 500), "io"]])
			var z3: float = Anim.k(t, [[0.0, 1.15], [1.1, 1.35, "io"], [2.2, 1.55, "io"]])
			return [p3, z3]
		"edge":
			var p4: Vector2 = Anim.k(t, [[0.0, Vector2(640, 440)], [1.3, Vector2(EDGE_X - 60.0, 470), "io"],
				[1.8, Vector2(EDGE_X + 40.0, 560), "io"], [2.4, Vector2(EDGE_X + 60.0, 590), "io"]])
			var z4: float = Anim.k(t, [[0.0, 1.15], [1.3, 1.2], [1.8, 0.95, "io"], [2.4, 1.05, "io"]])
			return [p4, z4]
		_:
			# chase: a slow creep in on the two of them as the shadow takes them
			var p5: Vector2 = Anim.k(t, [[0.0, Vector2(640, 440)], [2.6, Vector2(700, 480), "io"]])
			var z5: float = Anim.k(t, [[0.0, 1.15], [1.2, 1.2], [2.6, 1.55, "io"]])
			# a shudder as it lands on them
			var sh := Anim.span(t, 2.0, 2.05) * (1.0 - Anim.span(t, 2.05, 2.4))
			if _shake_on():
				p5 += Vector2(sin(t * 91.0), sin(t * 67.0)) * 7.0 * sh
			return [p5, z5]


static func _shake_on() -> bool:
	var ml := Engine.get_main_loop()
	var gm: Node = ml.root.get_node_or_null("Game") if ml != null and ml is SceneTree else null
	return gm == null or bool(gm.screen_shake)


# ------------------------------------------------------------------ draw

static func draw(c: CanvasItem, t_real: float) -> void:
	var t := Anim.twos(t_real)
	if cause == "edge":
		_seafront(c, t_real)
	else:
		_street(c, t_real)
	var subject := Vector2(640, FEET - 60.0)
	match cause:
		"phone":
			subject = _phone_gag(c, t, t_real)
		"manhole", "cellar", "trench":
			subject = _fall_gag(c, t, t_real)
		"dog_hole":
			subject = _dog_hole_gag(c, t, t_real)
		"edge":
			subject = _edge_gag(c, t, t_real)
		_:
			subject = _chase_gag(c, t, t_real)
	# in from the walk, then the iris onto her
	IntroKit.fade(c, 1.0 - Anim.span(t_real, 0.0, 0.3))
	var u := Anim.curve("in", Anim.span(t_real, IRIS_AT, IRIS_END))
	if u > 0.0:
		_iris(c, subject, u)


# a black frame with a round hole on `at`, shut by u (0 open, 1 shut), in
# scene units: one polygon cut in to the hole along a seam
static func _iris(c: CanvasItem, at: Vector2, u: float) -> void:
	var r := 900.0 * (1.0 - u)
	var far := 4000.0
	if r < 1.0:
		c.draw_rect(Rect2(at - Vector2(far, far), Vector2(far, far) * 2.0), Color.BLACK)
		return
	var pts := PackedVector2Array([at + Vector2(far, 0), at + Vector2(far, far), at + Vector2(-far, far),
		at + Vector2(-far, -far), at + Vector2(far, -far), at + Vector2(far, -0.01)])
	for i in range(49):
		pts.append(at + Vector2.from_angle(-0.0002 - float(i) / 48.0 * (TAU - 0.0004)) * r)
	c.draw_colored_polygon(pts, Color.BLACK)


# ------------------------------------------------------------------ the pair

# your human strolling right on the phone, feet at x
static func _walker(c: CanvasItem, x: float, t: float, extra := {}, rot := 0.0, feet := FEET) -> Vector2:
	var pose := {
		"scroll": t * 1.3, "stride": t * 8.0, "stride_amp": 0.6, "phone": 1.0, "glow": 0.5, "reach": 0.4,
	}
	pose.merge(extra, true)
	return IntroKit.human(c, Vector2(x, feet), S, 1.0, Vector2.ONE, pose, rot, FEET)


# her trotting, feet at pos; returns her collar ring and mouth
static func _trotter(c: CanvasItem, pos: Vector2, t: float, extra := {}, face := 1.0, sq := Vector2.ONE) -> Dictionary:
	var pose := {
		"reach": sin(t * 14.0) * 0.6, "push": -sin(t * 14.0) * 0.6, "tail": sin(t * 14.0) * 0.4,
	}
	pose.merge(extra, true)
	return IntroKit.millie(c, pos, S * 0.95, face, sq, pose, FEET)


# ------------------------------------------------------------------ places

# an Eixample street side on in afternoon light (intro/film_street.gd)
static func _street(c: CanvasItem, t: float) -> void:
	IntroKit.vgrad(c, Rect2(-1200, -600.0, 3800, 700.0), SKY_TOP, SKY_LOW)
	FilmStreet.facade(c, t, FEET, -1200.0, 2600.0, {"light": "day"})
	for lx: float in [-420.0, 520.0, 1460.0]:
		FilmStreet.lamp(c, lx, FEET, false)
	_pavement(c, -1200.0, 2600.0)


# the pavement's top from x0 to x1, and its face down to the road
static func _pavement(c: CanvasItem, x0: float, x1: float) -> void:
	c.draw_rect(Rect2(x0, FEET - 30.0, x1 - x0, 34.0), PAVE)
	var px := floorf(x0 / 90.0) * 90.0
	while px < x1:
		if px > x0:
			c.draw_line(Vector2(px, FEET - 30.0), Vector2(px - 18.0, FEET + 4.0), PAVE_LINE, 2.0)
		px += 90.0


# the ground in front of everything: the kerb's face and the road. Drawn over
# whatever is falling, so a body below the pavement's top is hidden by it. A
# hole is a gap in the paving's top only (`_shaft`), side on.
static func _ground_front(c: CanvasItem, hole: bool) -> void:
	var top := FEET + 4.0
	c.draw_rect(Rect2(-1200, top, 3800, 900.0), PAVE_FACE)
	c.draw_line(Vector2(-1200, top), Vector2(2600, top), PAVE_FACE.darkened(0.2), 3.0)
	if hole:
		# the iron collar of the shaft, its rim showing in the kerb's top edge
		c.draw_rect(Rect2(HOLE_X - HOLE_W * 0.5 - 8.0, top - 2.0, HOLE_W + 16.0, 8.0), STEEL)
	# the kerb stone's lit top edge and its joints
	c.draw_rect(Rect2(-1200, top, 3800, 6.0), PAVE_FACE.lightened(0.18))
	var jx := -1200.0
	while jx < 2600.0:
		c.draw_line(Vector2(jx, top), Vector2(jx, top + 64.0), PAVE_FACE.darkened(0.14), 2.0)
		jx += 160.0
	# the road below the kerb: its gutter in shade, then the asphalt with a
	# worn lane line
	c.draw_rect(Rect2(-1200, top + 64.0, 3800, 900.0), Color(0.30, 0.30, 0.33))
	IntroKit.vgrad(c, Rect2(-1200, top + 64.0, 3800, 26.0), Color(0.12, 0.12, 0.15, 0.55), Color(0.12, 0.12, 0.15, 0.0))
	var lx := -1200.0
	while lx < 2600.0:
		c.draw_rect(Rect2(lx, top + 118.0, 90.0, 7.0), Color(0.86, 0.84, 0.78, 0.55))
		lx += 180.0


# the hole's mouth seen from the side: a dark gap in the paving's top, its far
# rim catching the light
static func _shaft(c: CanvasItem) -> void:
	c.draw_rect(Rect2(HOLE_X - HOLE_W * 0.5, FEET - 30.0, HOLE_W, 36.0), SHAFT)
	c.draw_rect(Rect2(HOLE_X - HOLE_W * 0.5, FEET - 30.0, HOLE_W, 5.0), PAVE.darkened(0.25))


# the promenade: sky and a flat sea far off, the sea wall's paving ending at
# EDGE_X, the drop and the water below it
static func _seafront(c: CanvasItem, t: float) -> void:
	IntroKit.vgrad(c, Rect2(-1200, -600.0, 3800, 900.0), SKY_TOP, SKY_LOW)
	IntroKit.vgrad(c, Rect2(-1200, 300.0, 3800, 1200.0), SEA_LIT, SEA)
	c.draw_line(Vector2(-1200, 300.0), Vector2(2600, 300.0), SEA_LIT.lightened(0.3), 2.0)
	# glints on the far water
	for i in range(18):
		var gx := -900.0 + float(i) * 190.0 + fposmod(t * 14.0 + float(i) * 37.0, 40.0)
		var gy := 330.0 + float((i * 7) % 5) * 40.0
		c.draw_line(Vector2(gx, gy), Vector2(gx + 26.0, gy), Color(1, 1, 1, 0.45), 2.0)
	# the railing along the promenade, missing past the slipway's gap
	for rx in range(-12, 8):
		var x := float(rx) * 80.0
		if x > EDGE_X - 120.0:
			break
		c.draw_rect(Rect2(x - 3.0, FEET - 120.0, 6.0, 90.0), Color(0.20, 0.42, 0.40))
	c.draw_line(Vector2(-1200, FEET - 120.0), Vector2(EDGE_X - 120.0, FEET - 120.0), Color(0.20, 0.42, 0.40), 6.0)
	_pavement(c, -1200.0, EDGE_X)


static func _seawall_front(c: CanvasItem) -> void:
	# the wall's stone face below the paving, down to the water
	c.draw_rect(Rect2(-1200, FEET + 4.0, EDGE_X + 1200.0, 900.0), STONE_SHADE)
	for row in range(6):
		var y := FEET + 4.0 + float(row) * 40.0
		c.draw_line(Vector2(-1200, y), Vector2(EDGE_X, y), STONE_SHADE.darkened(0.18), 2.0)
		var off := 0.0 if row % 2 == 0 else 45.0
		var bx := -1200.0 + off
		while bx < EDGE_X:
			c.draw_line(Vector2(bx, y), Vector2(bx, y + 40.0), STONE_SHADE.darkened(0.18), 2.0)
			bx += 90.0
	c.draw_line(Vector2(EDGE_X, FEET - 30.0), Vector2(EDGE_X, FEET + 900.0), STONE_SHADE.darkened(0.3), 4.0)


# the water's surface in front of whoever went in, and its waves
static func _sea_front(c: CanvasItem, t: float) -> void:
	var pts := PackedVector2Array()
	pts.append(Vector2(EDGE_X, SEA_Y + 600.0))
	for i in range(33):
		var x := EDGE_X + float(i) * 50.0
		pts.append(Vector2(x, SEA_Y + sin(t * 4.0 + float(i) * 0.9) * 5.0))
	pts.append(Vector2(EDGE_X + 1600.0, SEA_Y + 600.0))
	c.draw_colored_polygon(pts, SEA)
	c.draw_rect(Rect2(EDGE_X, SEA_Y + 8.0, 1600.0, 4.0), SEA_LIT)


# ------------------------------------------------------------------ phone

# where the phone lands
const PHONE_REST := Vector2(1090, FEET - 34.0)


# He is strolling, she cuts across his feet, he trips and sprawls and the
# phone flies out of his hand, spinning, and lands face up: crack, crack,
# CRACK, the screen goes dark. He lies there; she sits by him, ears flat,
# and looks at us.
static func _phone_gag(c: CanvasItem, t: float, tr: float) -> Vector2:
	var trip := Anim.span(tr, GAG_AT, GAG_AT + 0.12)
	var down := Anim.span(tr, GAG_AT + 0.25, GAG_AT + 0.5)
	var hx: float = Anim.k(t, [[0.0, 380.0], [GAG_AT, 540.0], [GAG_AT + 0.45, 640.0, "out"]])
	# the dog first: ahead of him, then cutting back across in front of his feet
	var mx: float = Anim.k(t, [[0.0, 640.0], [GAG_AT - 0.15, 700.0], [GAG_AT + 0.05, 560.0, "snap"],
		[1.7, 560.0], [1.75, 1620.0, "hold"], [2.4, 1620.0], [2.8, 1190.0, "out"]])
	var dface := -1.0 if t > GAG_AT - 0.15 else 1.0
	var sit := Anim.span(t, 2.75, 2.95)
	var dog_extra := {}
	if sit > 0.0:
		dog_extra = {"sit": sit, "reach": 0.0, "push": 0.0, "ear": -0.6 * sit, "brow": -1.0 * sit, "tail": -0.3,
			"head_up": -0.15 * sit}
	var hand: Vector2
	if down <= 0.0:
		# tripping: pitched forward, feet up, the phone arm flung
		hand = _walker(c, hx, tr, {"lean": 0.9 * trip, "lift": 0.6 * trip, "flail": trip, "mouth": trip,
			"phone": 1.0 - trip, "head": 0.4 * trip})
	else:
		# flat on the pavement, face down, arm still reaching for it
		var rot := lerpf(0.9, 1.52, down)
		hand = _walker(c, hx, tr, {"lean": 0.0, "stride_amp": 0.0, "phone": 0.0, "reach": 1.0, "mouth": 0.7,
			"flail": 0.0}, rot, FEET - 8.0 * down)
		if tr > GAG_AT + 0.5 and tr < GAG_AT + 0.9:
			IntroKit.puff(c, Vector2(hx + 120.0, FEET - 10.0), 26.0, 1.0 - Anim.span(tr, GAG_AT + 0.5, GAG_AT + 0.9))
	var m := _trotter(c, Vector2(mx, FEET), tr, dog_extra, dface)
	IntroKit.leash(c, m["ring"], hand, 30.0)
	# the phone: out of his hand on the trip, an arc over them, spinning, then
	# face up on the paving
	var fly := Anim.span(tr, GAG_AT + 0.08, 1.75)
	if fly > 0.0:
		var p0 := Vector2(hx + 60.0, FEET - 250.0)
		var at := p0.lerp(PHONE_REST, fly) + Vector2(0, -sin(fly * PI) * 260.0)
		var spin := fly * 3.5 * TAU if fly < 1.0 else PI * 0.5
		var cracks := 0
		for ct: float in [1.75, 2.0, 2.25]:
			if tr >= ct:
				cracks += 1
		var bounce := 0.0
		if fly >= 1.0:
			bounce = absf(sin((tr - 1.75) * 18.0)) * 8.0 * (1.0 - Anim.span(tr, 1.75, 2.1))
		_phone(c, at + Vector2(0, -bounce), spin, cracks, tr)
		if tr > 1.75 and tr < 2.4:
			# the jolt of each crack
			var since := fposmod(tr - 1.75, 0.25)
			if since < 0.12:
				var a := 1.0 - since / 0.12
				for kk in range(6):
					var d := Vector2.from_angle(-PI + float(kk) / 5.0 * PI)
					c.draw_line(at + d * (40.0 + since * 120.0), at + d * (52.0 + since * 160.0), Color(INK, a), 3.0)
	_ground_front(c, false)
	return Vector2(mx - 20.0, FEET - 50.0) if tr > 2.5 else PHONE_REST


# a phone at `at`, turned `rot`, its screen cracked `cracks` times (0..3),
# dark once it has its third
static func _phone(c: CanvasItem, at: Vector2, rot: float, cracks: int, t: float) -> void:
	c.draw_set_transform(at, rot, Vector2.ONE)
	var body := Rect2(-30, -15, 60, 30)
	c.draw_colored_polygon(IntroKit.rrect(body.grow(2.5), 8.5), INK)
	c.draw_colored_polygon(IntroKit.rrect(body, 6.0), PHONE_BODY)
	var scr := body.grow(-3.5)
	var lit := SCREEN if cracks < 3 else SCREEN.lerp(Color(0.05, 0.06, 0.09), Anim.span(t, 2.3, 2.6))
	# a last flicker before it goes
	if cracks >= 3 and t < 2.6 and int(t * 30.0) % 3 == 0:
		lit = SCREEN
	c.draw_colored_polygon(IntroKit.rrect(scr, 3.0), lit)
	# each crack a star of lines from its own point
	var origins := [Vector2(-10, -3), Vector2(12, 4), Vector2(2, -1)]
	for i in range(cracks):
		var o: Vector2 = origins[i]
		for kk in range(6 + i * 2):
			var a := float(kk) * 1.13 + float(i) * 0.7
			var len := 9.0 + float((kk * 5 + i * 3) % 7) * 2.5
			var e := o + Vector2.from_angle(a) * len
			e.x = clampf(e.x, scr.position.x, scr.end.x)
			e.y = clampf(e.y, scr.position.y, scr.end.y)
			c.draw_line(o, e, CRACK, 1.2 + 0.4 * float(i))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ holes

# Your human on the phone walks straight over the open hole she went round:
# a beat hanging in the air, a look down, and gone. A thump and dust out of
# the shaft (in the cellar, a box tumbles up). She leans over the edge and
# looks in. Up out of the dark comes his hand, phone and all, and the phone
# finds its bars.
static func _fall_gag(c: CanvasItem, t: float, tr: float) -> Vector2:
	var cellar := cause == "cellar"
	var step_at := 1.18
	var drop_at := step_at + 0.16
	var hx: float = Anim.k(t, [[0.0, 470.0], [step_at, HOLE_X - 10.0]])
	var fall_t := maxf(0.0, tr - drop_at)
	var fall_y := 2600.0 * fall_t * fall_t
	_shaft(c)
	if cellar:
		_cellar_doors(c)
	elif cause == "trench":
		_trench_works(c)
	else:
		_manhole_cover(c)
	# her: trotting ahead, round the hole, then back to its rim to look in
	var mx: float = Anim.k(t, [[0.0, 640.0], [0.7, HOLE_X - HOLE_W * 0.5 - 70.0], [1.15, HOLE_X + HOLE_W * 0.5 + 90.0, "io"],
		[1.7, HOLE_X + HOLE_W * 0.5 + 90.0], [1.95, HOLE_X + HOLE_W * 0.5 + 58.0, "io"]])
	# hopping the gap on the way round
	var hop := sin(Anim.span(tr, 0.75, 1.1) * PI) * 46.0
	var peer := Anim.span(tr, 1.95, 2.15)
	var dface := -1.0 if tr > 1.6 else 1.0
	var dog_extra := {"lean": 0.55 * peer, "head_up": -0.6 * peer, "ear": 0.8 * peer, "tail": 0.5 * peer,
		"reach": sin(tr * 14.0) * 0.6 * (1.0 - peer), "push": -sin(tr * 14.0) * 0.6 * (1.0 - peer)}
	if tr > 1.5 and tr < 1.7:
		dog_extra["head_up"] = 0.7
		dog_extra["ear"] = 1.2
	var m := IntroKit.millie_points(Vector2(mx, FEET - hop), S * 0.95, dface, Vector2.ONE, dog_extra)
	# your human: the step out over nothing, the hang, the look down, the drop
	var hang := Anim.span(tr, step_at, step_at + 0.05)
	var hand := Vector2(HOLE_X, FEET + 200.0)
	if fall_y < 700.0:
		var pose := {"mouth": hang, "head": 0.5 * hang - 0.9 * Anim.span(tr, drop_at, drop_at + 0.1),
			"flail": Anim.span(tr, drop_at, drop_at + 0.08), "lift": 0.5 * hang, "stride_amp": 0.6 * (1.0 - hang),
			"phone": 1.0 - 0.3 * hang}
		var sq := Vector2(0.94, 1.08) if fall_t > 0.0 else Vector2.ONE
		hand = IntroKit.human(c, Vector2(hx, FEET + fall_y), S, 1.0, sq, IntroKit.dressed(c, {
			"scroll": tr * 1.3, "stride": tr * 8.0, "stride_amp": pose["stride_amp"], "phone": pose["phone"],
			"glow": 0.5, "reach": 0.4, "mouth": pose["mouth"], "head": pose["head"], "flail": pose["flail"],
			"lift": pose["lift"]}), 0.0, INF)
		if hang > 0.0 and fall_t <= 0.0:
			# the look down: a bead of sweat
			c.draw_circle(Vector2(hx + 30.0, FEET - 270.0), 6.0, Color(0.70, 0.88, 1.0))
	IntroKit.leash(c, m["ring"], hand, 10.0 if fall_y > 0.0 else 26.0)
	IntroKit.millie(c, Vector2(mx, FEET - hop), S * 0.95, dface, Vector2.ONE, dog_extra, FEET)
	# the thump: dust out of the shaft, and in the cellar a box up and back
	var thump_at := drop_at + 0.36
	var dust := Anim.span(tr, thump_at, thump_at + 0.55)
	# the hand and phone rising out of the dark
	var rise := Anim.curve("back", Anim.span(tr, 2.15, 2.45))
	if tr > 2.15:
		_hand_up(c, Vector2(HOLE_X - 14.0, FEET + 60.0 - rise * 150.0), tr)
	_ground_front(c, true)
	if dust > 0.0 and dust < 1.0:
		for kk in range(5):
			var dx := (float(kk) - 2.0) * 28.0
			IntroKit.puff(c, Vector2(HOLE_X + dx, FEET - 30.0 - dust * (60.0 + float(kk % 2) * 30.0)), 22.0, 1.0 - dust)
	if cellar:
		var bx := Anim.span(tr, thump_at, thump_at + 0.7)
		if bx > 0.0 and bx < 1.0:
			var bp := Vector2(HOLE_X - bx * 245.0, FEET - 40.0 - sin(bx * PI) * 230.0 - bx * 100.0)
			c.draw_set_transform(bp, bx * 7.0, Vector2.ONE)
			IntroKit.box(c, Rect2(-26, -20, 52, 40), 3.0, CARDBOARD)
			c.draw_line(Vector2(-26, -4), Vector2(26, -4), CARDBOARD.darkened(0.3), 3.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		elif bx >= 1.0:
			# the box, landed on top of the stack, a little askew
			c.draw_set_transform(Vector2(HOLE_X - 245.0, FEET - 142.0), 0.12, Vector2.ONE)
			IntroKit.box(c, Rect2(-26, -20, 52, 40), 3.0, CARDBOARD)
			c.draw_line(Vector2(-26, -4), Vector2(26, -4), CARDBOARD.darkened(0.3), 3.0)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	return Vector2(HOLE_X + 20.0, FEET - 80.0)


# the manhole cover, lifted off and leaning against the wall behind the hole
static func _manhole_cover(c: CanvasItem) -> void:
	var at := Vector2(HOLE_X - HOLE_W * 0.5 - 70.0, FEET - 30.0)
	c.draw_set_transform(at, -0.25, Vector2.ONE)
	c.draw_colored_polygon(MillieSide.ellipse(Vector2(0, -40), Vector2(16, 44)), INK)
	c.draw_colored_polygon(MillieSide.ellipse(Vector2(0, -40), Vector2(12, 40)), STEEL)
	for kk in range(4):
		c.draw_line(Vector2(-6, -66.0 + float(kk) * 16.0), Vector2(6, -62.0 + float(kk) * 16.0), STEEL.darkened(0.3), 2.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# the cellar's two steel flaps standing open either side of the hole, and the
# shop's crates stacked by them
static func _cellar_doors(c: CanvasItem) -> void:
	var l := HOLE_X - HOLE_W * 0.5
	var r := HOLE_X + HOLE_W * 0.5
	for side in [[l, -1.0], [r, 1.0]]:
		var x: float = side[0]
		var s: float = side[1]
		var tip := Vector2(x + s * 26.0, FEET - 30.0 - 92.0)
		var pts := PackedVector2Array([Vector2(x, FEET - 30.0), Vector2(x + s * 10.0, FEET - 30.0), tip + Vector2(s * 8.0, 0), tip])
		c.draw_colored_polygon(pts, STEEL)
		c.draw_polyline(PackedVector2Array([pts[0], pts[3], pts[2], pts[1]]), INK, 3.0)
	IntroKit.box(c, Rect2(l - 150.0, FEET - 84.0, 70, 54), 3.0, CARDBOARD)
	IntroKit.box(c, Rect2(l - 140.0, FEET - 124.0, 50, 40), 3.0, CARDBOARD.lightened(0.1))


# Les Obres' trench: the earth heaped behind it, a striped barrier either
# side that they walked between, and a cone
static func _trench_works(c: CanvasItem) -> void:
	var l := HOLE_X - HOLE_W * 0.5
	var r := HOLE_X + HOLE_W * 0.5
	var heap := PackedVector2Array([Vector2(r + 40.0, FEET - 30.0)])
	for kk in range(13):
		var u := float(kk) / 12.0
		heap.append(Vector2(lerpf(r + 44.0, r + 250.0, u), FEET - 30.0 - sin(u * PI) * (70.0 + 9.0 * sin(u * 23.0))))
	heap.append(Vector2(r + 254.0, FEET - 30.0))
	c.draw_colored_polygon(heap, EARTH)
	c.draw_polyline(heap, INK, 3.0)
	for kk in range(6):
		c.draw_circle(Vector2(r + 88.0 + float(kk) * 24.0, FEET - 48.0 - float((kk * 7) % 4) * 8.0), 4.5, EARTH.darkened(0.25))
	for x: float in [l - 128.0, r + 26.0]:
		for lx: float in [x + 10.0, x + 88.0]:
			IntroKit.box(c, Rect2(lx - 4.0, FEET - 112.0, 8, 84), 2.0, STEEL)
		IntroKit.box(c, Rect2(x, FEET - 108.0, 98, 24), 3.0, Color(0.95, 0.93, 0.88))
		for kk in range(3):
			var sx := x + 6.0 + float(kk) * 32.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(sx + 8.0, FEET - 107.0), Vector2(sx + 22.0, FEET - 107.0),
				Vector2(sx + 14.0, FEET - 85.0), Vector2(sx, FEET - 85.0)]), Color(0.86, 0.22, 0.18))
	var cone := Vector2(l - 168.0, FEET - 28.0)
	c.draw_colored_polygon(PackedVector2Array([cone + Vector2(-17, 0), cone + Vector2(17, 0), cone + Vector2(5, -50), cone + Vector2(-5, -50)]), Color(0.95, 0.45, 0.12))
	c.draw_colored_polygon(PackedVector2Array([cone + Vector2(-12, -16), cone + Vector2(12, -16), cone + Vector2(8, -30), cone + Vector2(-8, -30)]), Color(0.96, 0.95, 0.92))
	IntroKit.box(c, Rect2(cone.x - 24.0, cone.y - 3.0, 48, 7), 2.0, Color(0.95, 0.45, 0.12))


# his hand up out of the hole, the phone held high, its bars filling in
static func _hand_up(c: CanvasItem, at: Vector2, t: float, bars_at := 2.3) -> void:
	var look := IntroKit.dressed(c, {})
	var skin: Color = look.get("skin", Color(0.92, 0.76, 0.65))
	var shirt: Color = look.get("shirt", Color(0.20, 0.40, 0.75))
	var wave := sin(t * 9.0) * 0.08
	var base := at + Vector2(0, 200)
	var wrist := at + Vector2(sin(wave) * 20.0, 0)
	c.draw_line(base, wrist, INK, 30.0)
	c.draw_line(base, wrist + Vector2(0, 40), shirt, 24.0)
	c.draw_line(wrist + Vector2(0, 40), wrist, skin, 20.0)
	c.draw_circle(wrist + Vector2(0, -6), 15.0, INK)
	c.draw_circle(wrist + Vector2(0, -6), 12.0, skin)
	# the phone, upright in the fist
	var ph := Rect2(wrist + Vector2(-13, -60), Vector2(26, 46))
	c.draw_colored_polygon(IntroKit.rrect(ph.grow(2.5), 6.0), INK)
	c.draw_colored_polygon(IntroKit.rrect(ph, 4.0), PHONE_BODY)
	c.draw_colored_polygon(IntroKit.rrect(ph.grow(-3.0), 2.0), SCREEN)
	# the bars, one by one, and the screen's glow
	if bars_at < 0.0:
		return
	var bars := int(clampf((t - bars_at) / 0.12, 0.0, 4.0))
	for b in range(4):
		var h := 8.0 + float(b) * 7.0
		var bp := Vector2(ph.end.x + 12.0 + float(b) * 10.0, ph.position.y + 4.0)
		var col := Color(1.0, 0.95, 0.80) if b < bars else Color(1.0, 0.95, 0.80, 0.18)
		c.draw_rect(Rect2(bp - Vector2(0, h), Vector2(7, h)).grow(2.0), Color(INK, col.a))
		c.draw_rect(Rect2(bp - Vector2(0, h), Vector2(7, h)), col)


# ------------------------------------------------------------------ her hole

# She trots ahead and reaches the hole's rim: a wobble on her front paws, and
# in she goes. The leash snaps taut down the shaft and drags him to the rim;
# he lowers the phone at last and looks down. Up pops her head, ears up,
# entirely pleased with herself.
static func _dog_hole_gag(c: CanvasItem, t: float, tr: float) -> Vector2:
	var edge_x := HOLE_X - HOLE_W * 0.5 - 24.0
	var teeter := Anim.span(tr, GAG_AT + 0.1, GAG_AT + 0.6)
	var slip_at := 1.55
	var fall_t := maxf(0.0, tr - slip_at)
	var mx: float = Anim.k(t, [[0.0, 600.0], [GAG_AT + 0.1, edge_x], [slip_at, edge_x], [slip_at + 0.15, HOLE_X, "in"]])
	var my := FEET + minf(2600.0 * fall_t * fall_t, 500.0)
	# the head back up, peeking over the rim
	var pop := Anim.curve("back", Anim.span(tr, 2.35, 2.55)) if tr > 2.35 else 0.0
	var yank := Anim.span(tr, 1.82, 1.9)
	var hx: float = Anim.k(t, [[0.0, 340.0], [1.82, 470.0], [1.95, HOLE_X - HOLE_W * 0.5 - 150.0, "snap"]])
	var look_down := Anim.span(tr, 2.05, 2.3)
	var hand := _walker(c, hx, tr, {"stride_amp": 0.6 * (1.0 - yank), "lean": 0.55 * yank - 0.15 * look_down,
		"reach": 0.4 + 0.6 * yank, "phone": 1.0 - 0.7 * look_down, "head": 0.55 * look_down, "mouth": 0.6 * yank,
		"phone_jolt": yank})
	_shaft(c)
	var wob := sin(tr * 26.0) * teeter * (1.0 - Anim.span(tr, slip_at, slip_at + 0.05))
	var pose := {"lean": 0.25 + 0.35 * wob, "crouch": 0.2 * teeter, "reach": 0.5 * teeter + 0.4 * wob,
		"push": -0.6 * teeter, "ear": 1.2 * teeter, "tail": 0.9 * wob, "mouth": 0.5 * teeter, "brow": 1.0 * teeter}
	var ring: Vector2
	if pop > 0.0:
		var hp := Vector2(HOLE_X - 10.0, FEET + 150.0 - pop * 62.0)
		var mp := {"head_up": 0.6, "ear": 1.3, "mouth": 0.7, "brow": 0.5}
		ring = IntroKit.millie_points(hp, S * 0.95, -1.0, Vector2.ONE, mp)["ring"]
		IntroKit.millie(c, hp, S * 0.95, -1.0, Vector2.ONE, mp, INF)
	elif fall_t <= 0.0:
		var pts := IntroKit.millie_points(Vector2(mx, my), S * 0.95, 1.0, Vector2.ONE, pose)
		ring = pts["ring"]
	else:
		var fpose := {"lean": 1.0, "ear": 1.3, "mouth": 0.9, "reach": 0.8, "push": 0.8}
		var sq := Vector2(0.9, 1.15)
		ring = IntroKit.millie_points(Vector2(mx, my), S * 0.95, 1.0, sq, fpose)["ring"]
		IntroKit.millie(c, Vector2(mx, my), S * 0.95, 1.0, sq, fpose, INF)
	IntroKit.leash(c, ring, hand, 0.0 if fall_t > 0.25 else 24.0)
	if fall_t <= 0.0 and pop <= 0.0:
		IntroKit.millie(c, Vector2(mx, my), S * 0.95, 1.0, Vector2.ONE, pose, FEET)
	_ground_front(c, true)
	if fall_t > 0.0 and fall_t < 0.5:
		IntroKit.speed_lines(c, Vector2(HOLE_X, FEET - 120.0), Vector2.DOWN, 90.0, 3)
	return Vector2(HOLE_X - 30.0, FEET - 30.0)


# ------------------------------------------------------------------ edge

# The slipway's gap in the railing: she runs for the water, wobbles on the
# edge and goes over; the leash snaps taut and yanks him off after her, phone
# held up, and two splashes go up from the sea.
static func _edge_gag(c: CanvasItem, t: float, tr: float) -> Vector2:
	var slip_at := 1.4
	var yank_at := 1.62
	var mfall := maxf(0.0, tr - slip_at)
	var hfall := maxf(0.0, tr - yank_at)
	var teeter := Anim.span(tr, GAG_AT + 0.05, GAG_AT + 0.3)
	var mx: float = Anim.k(t, [[0.0, 600.0], [GAG_AT + 0.05, EDGE_X - 36.0], [slip_at, EDGE_X - 36.0]])
	mx += mfall * 260.0
	var my := FEET + 1500.0 * mfall * mfall
	var hx: float = Anim.k(t, [[0.0, 360.0], [yank_at, 560.0], [yank_at + 0.22, EDGE_X - 10.0, "snap"]])
	hx += hfall * 220.0
	var hy := FEET + 1500.0 * maxf(0.0, hfall - 0.2) * maxf(0.0, hfall - 0.2)
	# the arc up as the leash flings him off the edge
	if hfall > 0.0:
		hy -= sin(Anim.span(hfall, 0.0, 0.4) * PI) * 70.0
	var yank := Anim.span(tr, yank_at, yank_at + 0.08)
	var hand := Vector2.ZERO
	if hy < SEA_Y + 260.0:
		var rot := 0.9 * Anim.span(hfall, 0.1, 0.5)
		hand = IntroKit.human(c, Vector2(hx, hy), S, 1.0, Vector2.ONE, IntroKit.dressed(c, {
			"scroll": tr * 1.3, "stride": tr * 8.0 + yank * tr * 14.0, "stride_amp": 0.6 + 0.7 * yank,
			"phone": 1.0, "glow": 0.5, "reach": 0.4 + 0.6 * yank, "lean": 0.6 * yank, "lift": 0.7 * yank,
			"flail": yank, "mouth": yank, "phone_jolt": yank}), rot, FEET if hy <= FEET else INF)
	var wob := sin(tr * 26.0) * teeter * (1.0 - Anim.span(tr, slip_at, slip_at + 0.05))
	var pose := {"lean": 0.3 + 0.35 * wob + 0.7 * Anim.span(mfall, 0.0, 0.2), "reach": 0.4 * teeter + 0.4 * wob,
		"push": -0.6 * teeter, "ear": 1.2 * teeter, "tail": 0.9 * wob, "mouth": 0.5 + 0.4 * teeter,
		"brow": 1.0 * teeter}
	if mfall <= 0.0:
		pose["reach"] = (sin(tr * 14.0) * 0.6) * (1.0 - teeter) + pose["reach"]
	var ring: Vector2 = Vector2(hx + 200.0, hy)
	if my < SEA_Y + 200.0:
		ring = IntroKit.millie(c, Vector2(mx, my), S * 0.95, 1.0, Vector2.ONE, pose, FEET if my <= FEET else INF)["ring"]
	if hand != Vector2.ZERO:
		IntroKit.leash(c, ring, hand, 0.0 if tr > yank_at else 24.0)
	# up they come: her head, paddling and delighted; his phone hand, held clear
	var bob := Anim.curve("back", Anim.span(tr, 2.55, 2.8)) if tr > 2.55 else 0.0
	if bob > 0.0:
		var bobbing := sin(tr * 5.0) * 4.0
		var dp := Vector2(EDGE_X + 300.0, SEA_Y + 140.0 - bob * 60.0 + bobbing)
		IntroKit.millie(c, dp, S * 0.95, -1.0, Vector2.ONE, {"head_up": 0.5, "ear": 1.0, "mouth": 0.8,
			"tail": 0.0, "reach": sin(tr * 12.0) * 0.6, "push": -sin(tr * 12.0) * 0.6}, INF)
		_hand_up(c, Vector2(EDGE_X + 140.0, SEA_Y + 70.0 - bob * 110.0 - bobbing), tr, -1.0)
	_seawall_front(c)
	_sea_front(c, tr)
	if bob > 0.0:
		for rx: float in [EDGE_X + 140.0, EDGE_X + 300.0]:
			var rr := fposmod(tr * 1.4 + rx * 0.01, 1.0)
			c.draw_arc(Vector2(rx, SEA_Y + 4.0), 30.0 + rr * 50.0, PI * 1.05, PI * 1.95, 16, Color(1, 1, 1, 0.6 * (1.0 - rr)), 3.0)
	# the splashes: hers, then his
	for sp in [[slip_at + sqrt((SEA_Y - FEET) / 1500.0), mx], [yank_at + 0.2 + sqrt((SEA_Y - FEET) / 1500.0), hx]]:
		var at_t: float = sp[0]
		var f := Anim.span(tr, at_t, at_t + 0.7)
		if f > 0.0 and f < 1.0:
			var sx: float = EDGE_X + 120.0 + (sp[1] - EDGE_X) * 0.3
			_splash(c, Vector2(sx, SEA_Y), f)
	return Vector2(EDGE_X + 220.0, SEA_Y - 30.0)


# a column of water thrown up and falling back
static func _splash(c: CanvasItem, at: Vector2, f: float) -> void:
	var h := sin(f * PI) * 170.0
	for kk in range(7):
		var a := -PI * 0.5 + (float(kk) - 3.0) * 0.22
		var tip := at + Vector2.from_angle(a) * h * (1.0 - absf(float(kk) - 3.0) * 0.12)
		c.draw_line(at, tip, Color(SEA_LIT, 0.95 - f * 0.5), 14.0 - absf(float(kk) - 3.0) * 2.0)
		c.draw_circle(tip, 9.0 * (1.0 - f * 0.5), Color(0.92, 0.97, 1.0, 1.0 - f))
	c.draw_colored_polygon(MillieSide.ellipse(at, Vector2(70.0 + f * 60.0, 10.0)), Color(0.92, 0.97, 1.0, 0.7 * (1.0 - f)))


# ------------------------------------------------------------------ chase

# They are walking; the light goes from behind as something huge comes up the
# street. She stops and looks back, ears up; he does not. The shadow climbs
# over them both, two eyes in it, and she flattens her ears.
static func _chase_gag(c: CanvasItem, t: float, tr: float) -> Vector2:
	var stop := Anim.span(tr, 1.1, 1.3)
	var hx: float = Anim.k(t, [[0.0, 400.0], [1.2, 520.0], [2.0, 560.0, "out"]])
	var mx: float = Anim.k(t, [[0.0, 650.0], [1.2, 760.0, "out"]])
	var cower := Anim.span(tr, 2.0, 2.2)
	var hand := _walker(c, hx, tr, {"stride_amp": 0.6 * (1.0 - Anim.span(tr, 1.9, 2.1)),
		"head": 0.5 * cower, "mouth": cower, "phone_jolt": cower, "glow": 0.5})
	var look := Anim.span(tr, 1.3, 1.45)
	var pose := {"reach": sin(tr * 14.0) * 0.6 * (1.0 - stop), "push": -sin(tr * 14.0) * 0.6 * (1.0 - stop),
		"tail": sin(tr * 14.0) * 0.4 * (1.0 - stop) - 0.6 * cower, "head_up": 0.6 * look * (1.0 - cower),
		"ear": 1.2 * look * (1.0 - cower) - 0.6 * cower, "brow": look, "mouth": 0.4 * look, "crouch": 0.5 * cower,
		"sit": 0.0}
	var face := -1.0 if look > 0.5 else 1.0
	var m := IntroKit.millie(c, Vector2(mx, FEET), S * 0.95, face, Vector2.ONE, pose, FEET)
	IntroKit.leash(c, m["ring"], hand, 30.0)
	_ground_front(c, false)
	# the shadow: a soft-edged dark wall sweeping in from the left over
	# everything, then over the whole frame
	var front: float = Anim.k(tr, [[0.6, -900.0], [1.9, 380.0, "in"], [2.05, 900.0, "snap"], [2.8, 1100.0]])
	var dark := Color(0.04, 0.03, 0.08, 0.82)
	c.draw_rect(Rect2(-2000, -1000, front + 2000.0, 3000), dark)
	c.draw_polygon(PackedVector2Array([Vector2(front, -1000), Vector2(front + 220.0, -1000), Vector2(front + 220.0, 2000),
		Vector2(front, 2000)]), PackedColorArray([dark, Color(dark, 0.0), Color(dark, 0.0), dark]))
	# its eyes, high up and narrowing
	var eyes := Anim.span(tr, 1.55, 1.7)
	if eyes > 0.0:
		var ey := 220.0
		var squint := 1.0 - 0.6 * Anim.span(tr, 2.0, 2.2)
		ey = 330.0
		for ex: float in [360.0, 470.0]:
			var e := Vector2(ex, ey + sin(tr * 2.0) * 4.0)
			c.draw_colored_polygon(MillieSide.ellipse(e, Vector2(34, 16 * squint) * eyes), Color(1.0, 0.85, 0.30))
			c.draw_colored_polygon(MillieSide.ellipse(e + Vector2(8, 0), Vector2(8, 13 * squint) * eyes), INK)
	return Vector2(mx, FEET - 50.0)
