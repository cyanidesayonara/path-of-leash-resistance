extends RefCounted

# The dare-givers (entities/challenger.gd WHO), seen from above like everybody
# on a walk: a figure (entities/figure.gd) at work, with the thing that makes
# them who they are held out where it reads (entities/things.gd). `b` is the
# batch it all goes into, one draw call for the lot; `c` the challenger node,
# asked only for the walk's weather and its shadows; `fd` the way they face
# (the middle of the path), `t` the animation clock in seconds and `s` the
# giver's own phase offset, so two of them never move in step.
#
# Draw from the ground up: the ground, legs, body, what is on the lap, arms
# and hands, then the head. Hands are at the chest, never over a hat.

const Fig := preload("res://entities/figure.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")

const STEEL := Color(0.74, 0.77, 0.81)
const WOOD := Color(0.66, 0.46, 0.27)
const DARK := Color(0.17, 0.17, 0.20)
const BALLOONS: Array[Color] = [Color(0.92, 0.22, 0.28), Color(0.24, 0.52, 0.90), Color(0.98, 0.80, 0.18),
	Color(0.30, 0.74, 0.42), Color(0.86, 0.40, 0.84), Color(0.98, 0.56, 0.18), Color(0.18, 0.72, 0.68)]


# Draws `who`, or returns false if the cast has no such giver.
static func draw(b: ShapeBatch, c: Node2D, who: String, fd: Vector2, t: float, s: float) -> bool:
	match who:
		"kid":
			_kid(b, c, fd, t, s)
		"statue":
			_statue(b, c, fd, t, s)
		"fisher":
			_fisher(b, c, fd, t, s)
		"builder":
			_builder(b, c, fd, t, s)
		"skater":
			_skater(b, c, fd, t, s)
		"busker":
			_busker(b, c, fd, t, s)
		"avia":
			_avia(b, c, fd, t, s)
		"runner":
			_runner(b, c, fd, t, s)
		"painter":
			_painter(b, c, fd, t, s)
		"fan":
			_fan(b, c, fd, t, s)
		"commuter":
			_commuter(b, c, fd, t, s)
		"breaker":
			_breaker(b, c, fd, t, s)
		"kite":
			_kite(b, c, fd, t, s)
		"umbrella":
			_umbrella(b, c, fd, t, s)
		"baker":
			_baker(b, c, fd, t, s)
		"picker":
			_picker(b, c, fd, t, s)
		"castanyera":
			_castanyera(b, c, fd, t, s)
		"scrapper":
			_scrapper(b, c, fd, t, s)
		"nightowl":
			_nightowl(b, c, fd, t, s)
		"flamenco":
			_flamenco(b, c, fd, t, s)
		"catlady":
			_catlady(b, c, fd, t, s)
		"balloons":
			_balloons(b, c, fd, t, s)
		"balloon":
			_balloon(b, c, fd, t, s)
		"hiker":
			_hiker(b, c, fd, t, s)
		"gardener":
			_gardener(b, c, fd, t, s)
		"surfer":
			_surfer(b, c, fd, t, s)
		"ranger":
			_ranger(b, c, fd, t, s)
		"drummer":
			_drummer(b, c, fd, t, s)
		"photographer":
			_photographer(b, c, fd, t, s)
		"chess":
			_chess(b, c, fd, t, s)
		"drone":
			_drone(b, c, fd, t, s)
		"bubbles":
			_bubbles(b, c, fd, t, s)
		"fortune":
			_fortune(b, c, fd, t, s)
		"guide":
			_guide(b, c, fd, t, s)
		"skateboarder":
			_skateboarder(b, c, fd, t, s)
		"potter":
			_potter(b, c, fd, t, s)
		"juggler":
			_juggler(b, c, fd, t, s)
		"devil":
			_devil(b, c, fd, t, s)
		"pilot":
			_pilot(b, c, fd, t, s)
		"monk":
			_monk(b, c, fd, t, s)
		"rider":
			_rider(b, c, fd, t, s)
		"cook":
			_cook(b, c, fd, t, s)
		"instructor":
			_instructor(b, c, fd, t, s)
		"sketcher":
			_sketcher(b, c, fd, t, s)
		"kitesurfer":
			_kitesurfer(b, c, fd, t, s)
		"farmer":
			_farmer(b, c, fd, t, s)
		"haggler":
			_haggler(b, c, fd, t, s)
		"snorkeler":
			_snorkeler(b, c, fd, t, s)
		"gladiator":
			_gladiator(b, c, fd, t, s)
		"florist":
			_florist(b, c, fd, t, s)
		"horchatero":
			_horchatero(b, c, fd, t, s)
		"muralist":
			_muralist(b, c, fd, t, s)
		"caroler":
			_caroler(b, c, fd, t, s)
		"barber":
			_barber(b, c, fd, t, s)
		_:
			return false
	return true


# --- shared parts ----------------------------------------------------------------------

static func _shadow(b: ShapeBatch, c: Node2D, at: Vector2, r: float, a := 0.24) -> void:
	var m: Node2D = c.get("main")
	if m != null:
		m.contact_shadow(b, at, r, r * 0.42, a)


# up and back down over `up` seconds, once every `every`: a sip, a look, a bite
static func _now_and_then(t: float, every: float, up: float, ease_t := 0.35) -> float:
	var w := fmod(t, every)
	return clampf(minf(w / ease_t, (up - w) / ease_t), 0.0, 1.0) if w < up else 0.0


# a mechanical flash, unless the player has turned flashes off
static func _flashes_on() -> bool:
	var loop := Engine.get_main_loop()
	var g: Node = (loop as SceneTree).root.get_node_or_null("Game") if loop is SceneTree else null
	return true if g == null else bool(g.get("flashes"))


# --- the cast --------------------------------------------------------------------------

# The kid from your street, on a bench: slats, the back rail behind, legs out in
# front and one arm up mid-dare.
static func _kid(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var bob := sin(t * 3.0 + s) * 1.2
	_shadow(b, c, -fd * 6.0, 26.0, 0.18)
	Things.planks(b, -fd * 5.0, side, 62.0, 22.0, WOOD, 3, 1.6)
	Things.box(b, -fd * 19.5, side, 62.0, 4.6, WOOD.darkened(0.10))
	for e: float in [-1.0, 1.0]:
		Things.box(b, side * e * 27.0 - fd * 6.0, side, 4.0, 25.0, Color(0.30, 0.31, 0.34), 0.8, 0.0)
	var f := Fig.new(b, c, -fd * 7.0 + fd * bob * 0.3, fd, Color(0.84, 0.27, 0.32), Color(0.88, 0.73, 0.58), Color(0.24, 0.17, 0.12), "short", "cap", Color(0.20, 0.38, 0.66))
	f.sit(Color(0.28, 0.36, 0.54), Color(0.93, 0.92, 0.88), maxf(0.0, sin(t * 5.0 + s)) * 2.0)
	f.body()
	f.arm(1.0, f.p(-8.0, 19.0), 2.0)
	f.arm(-1.0, f.p(13.0, -16.0 - sin(t * 6.0 + s) * 3.4))
	f.head(sin(t * 1.5 + s) * 0.12)


# La Rambla's living statue: on a low box, painted gold from head to toe, arms
# held out stock still, a hat upturned on the paving for coins. Every few
# seconds the head turns, just a little, which is the whole act.
static func _statue(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var gold := Color(0.86, 0.68, 0.26)
	var at := -fd * 4.0
	var side := fd.orthogonal()
	_shadow(b, c, at, 22.0)
	Things.box(b, at, side, 32.0, 32.0, Color(0.36, 0.31, 0.29), 2.4)
	Things.box(b, at, side, 24.0, 24.0, Color(0.50, 0.44, 0.39), 1.4, 0.0)
	_hat_of_coins(b, fd * 27.0 + side * 8.0)
	var f := Fig.new(b, c, at, fd, gold, gold.lightened(0.10), gold.darkened(0.18), "short", "cap", gold.darkened(0.06))
	f.shirt = gold
	f.scarf = Color(0, 0, 0, 0)
	f.coat = false
	f.headwear = "cap"
	f.headwear_col = gold.darkened(0.06)
	f.shoes(gold.darkened(0.30))
	f.body()
	for e: float in [-1.0, 1.0]:
		f.arm(e, f.p(7.0, e * 20.0), 1.6)
	f.head(0.35 * sin(t * 0.7 + s) if fmod(t + s, 6.0) < 1.2 else 0.0)


# A fisherman on an upturned crate at the quay's edge, rod back over his
# shoulder and out behind him, a bucket at his feet.
static func _fisher(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 4.0
	_shadow(b, c, at, 19.0)
	Things.planks(b, at, side, 27.0, 27.0, WOOD.darkened(0.06), 4)
	var bucket := fd * 19.0 - side * 13.0
	Things.tub(b, bucket, 7.0, Color(0.24, 0.50, 0.76), Color(0.44, 0.66, 0.74))
	Things.turned(b, bucket, Vector2.from_angle(0.6 + sin(t * 2.0 + s) * 0.3), [[-3.4, 0.5], [0.0, 1.4], [2.6, 0.9]], Color(0.72, 0.80, 0.86), 0.3, 0.4)
	var f := Fig.new(b, c, at, fd, Color(0.38, 0.48, 0.32), Color(0.80, 0.62, 0.48), Color(0.62, 0.60, 0.58), "bald_spot", "cap", Color(0.18, 0.28, 0.44))
	f.sit(Color(0.28, 0.32, 0.30), Color(0.22, 0.30, 0.20))
	var butt := f.p(8.0, 12.0)
	var tip := f.p(-46.0, 27.0 + sin(t * 1.3 + s) * 2.0)
	Things.rod(b, butt, butt.lerp(tip, 0.4), 2.4, Color(0.42, 0.24, 0.14))
	Things.rod(b, butt.lerp(tip, 0.4), tip, 1.4, Color(0.22, 0.22, 0.25), 0.5)
	b.line(tip, tip - fd * 11.0 + side * 3.0, Color(0.92, 0.92, 0.88, 0.7), 0.8)
	b.circle(tip - fd * 11.0 + side * 3.0, 1.6, Color(0.92, 0.24, 0.20))
	f.body()
	f.arm(-1.0, f.p(12.0, -6.0))
	f.arm(1.0, butt, 2.0)
	Things.ball(b, f.p(5.0, 13.4), 2.0, Color(0.30, 0.31, 0.35), 0.3)
	f.head(sin(t * 0.6 + s) * 0.2)


# A builder on his break, sat on an upturned bucket in his hi-vis, hard hat on,
# a bocadillo in one hand.
static func _builder(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 4.0
	_shadow(b, c, at, 18.0)
	Things.tub(b, at - fd * 8.0, 11.5, Color(0.92, 0.92, 0.90), Color(0.72, 0.72, 0.70), 2.2)
	var hivis := Color(0.99, 0.55, 0.10)
	var f := Fig.new(b, c, at, fd, hivis, Color(0.76, 0.58, 0.44), Color(0.20, 0.16, 0.12), "short", "none")
	f.shirt = hivis
	f.coat = false
	f.sit(Color(0.30, 0.33, 0.42), Color(0.66, 0.46, 0.24))
	f.body()
	# the reflective bands: over each shoulder and round the back
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-8.0, e * 6.0), f.p(8.6, e * 6.0), Color(0.62, 0.64, 0.58), 3.0)
		b.line(f.p(-8.0, e * 6.0), f.p(8.6, e * 6.0), Color(0.95, 0.96, 0.88), 2.0)
	# half eaten, up for a bite every few seconds; between bites he waves it
	# about as he talks
	var bite := _now_and_then(t + s, 3.4, 1.2)
	var hand := f.p(9.0, 15.0 + sin(t * 2.6 + s) * 1.6 * (1.0 - bite)).lerp(f.p(15.0, 4.0), bite)
	f.arm(-1.0, f.p(12.0, -8.0))
	var ax := fd.lerp(-side, bite * 0.8).normalized()
	Things.turned(b, hand + ax * 2.0, ax, [[-4.0, 3.0], [6.0, 3.4]], Color(0.88, 0.66, 0.36))
	b.line(hand - ax * 1.0, hand + ax * 8.6, Color(0.82, 0.28, 0.24), 1.3)
	f.arm(1.0, hand)
	f.head(0.0, "hardhat", Color(0.99, 0.84, 0.14))


# A skater on rollerblades, the way the seafront and the river parks are full of
# them: rocking heel to toe, arms out, helmet and knee pads on.
static func _skater(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var rock := sin(t * 2.4 + s) * 2.0
	_shadow(b, c, Vector2.ZERO, 16.0)
	var f := Fig.new(b, c, -fd * 1.0, fd, Color(0.20, 0.70, 0.64), Color(0.84, 0.66, 0.50), Color(0.30, 0.18, 0.12), "ponytail", "none")
	for e: float in [-1.0, 1.0]:
		# feet apart in a skater's stance, one a little ahead of the other
		var foot := side * e * 11.5 + fd * (rock * e + 1.0)
		for w in range(4):
			for g: float in [-1.0, 1.0]:
				b.circle(foot + fd * (float(w) * 5.4 - 8.0) + side * g * 2.6, 2.4, Form.INK)
				b.circle(foot + fd * (float(w) * 5.4 - 8.0) + side * g * 2.6, 1.7, Color(0.34, 0.92, 0.86))
		Things.turned(b, foot, fd, [[-9.0, 2.6], [-2.0, 3.6], [6.0, 3.4], [10.0, 2.4]], Color(0.95, 0.95, 0.93))
		b.line(foot - side * 2.8 + fd * 1.0, foot + side * 2.8 + fd * 1.0, Color(0.92, 0.28, 0.40), 1.6)
		Things.ball(b, foot * 0.80 + fd * 6.0, 3.0, DARK)
	f.body(Vector2(9.4, 11.6))
	for e: float in [-1.0, 1.0]:
		var hand := f.p(4.0 + rock * e, e * 21.0)
		f.arm(e, hand, 1.4)
		b.line(hand - side * e * 3.4 - fd * 2.4, hand - side * e * 3.4 + fd * 2.4, DARK, 2.8)
	f.head(0.0, "helmet", Color(0.95, 0.28, 0.40), Color(0.46, 0.08, 0.16))


# A busker on a folding stool with a guitar across him, the case open on the
# ground in front for coins, his foot tapping.
static func _busker(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 4.0
	_shadow(b, c, at, 18.0)
	var case_at := fd * 29.0
	Things.box(b, case_at, side, 36.0, 15.0, DARK, 1.2)
	Things.box(b, case_at, side, 31.0, 10.5, Color(0.70, 0.13, 0.19), 1.0, 0.0)
	for k in range(5):
		var q := case_at + side * (float(k) - 2.0) * 5.2 + fd * (float(k % 2) - 0.5) * 4.2
		b.circle(q + Vector2(0.4, 0.6), 1.9, Color(0.36, 0.05, 0.08))
		b.circle(q, 1.7, Color(0.97, 0.82, 0.36) if k % 3 != 1 else Color(0.84, 0.85, 0.88))
	var glint := clampf(sin(t * 3.5 + s), 0.0, 1.0)
	if glint > 0.7:
		b.circle(case_at + side * 5.2, 2.3, Color(1.0, 0.98, 0.75, (glint - 0.7) / 0.3 * 0.75))
	Things.box(b, at, side, 20.0, 20.0, Color(0.38, 0.30, 0.22))
	var skin := Color(0.80, 0.60, 0.46)
	var f := Fig.new(b, c, at, fd, Color(0.88, 0.81, 0.66), skin, Color(0.20, 0.14, 0.11), "long", "none")
	f.sit(Color(0.24, 0.28, 0.38), Color(0.42, 0.26, 0.16), maxf(0.0, sin(t * 7.0 + s)) * 2.0)
	f.body()
	# the guitar across his lap: the neck, then the two bouts and the hole
	var body := f.p(12.0, -2.0)
	var ax := (side - fd * 0.16).normalized()
	Things.rod(b, body, body + ax * 25.0, 3.0, Color(0.30, 0.18, 0.11))
	Things.box(b, body + ax * 27.0, ax.orthogonal(), 4.4, 6.0, Color(0.36, 0.21, 0.12), 0.7, 0.0)
	for k in range(3):
		b.circle(body + ax * (25.0 + float(k) * 2.0) + ax.orthogonal() * 2.9, 0.8, Color(0.92, 0.92, 0.94))
	Things.turned(b, body, ax, [[-10.0, 5.6], [-5.0, 7.8], [0.6, 5.2], [5.0, 6.2], [8.0, 4.6]], Color(0.88, 0.58, 0.25), 0.24, 0.8, 3)
	b.circle(body + ax * 1.0, 3.2, Color(0.96, 0.82, 0.52))
	b.circle(body + ax * 1.0, 2.4, Color(0.18, 0.10, 0.06))
	b.line(body - ax * 6.6 - fd * 2.4, body - ax * 6.6 + fd * 2.4, Color(0.30, 0.18, 0.11), 1.5)
	for k in range(3):
		b.line(body - ax * 6.6 + fd * (float(k) - 1.0) * 0.9, body + ax * 25.0 + fd * (float(k) - 1.0) * 0.9, Color(0.98, 0.96, 0.90, 0.75), 0.4)
	f.arm(1.0, body + ax * (17.0 + sin(t * 0.9 + s) * 2.0), 1.0)
	f.arm(-1.0, body - ax * 2.6 + fd * (sin(t * 9.0 + s) * 1.7), 3.6)
	f.head(sin(t * 3.5 + s) * 0.12)


# An àvia from the market: grey hair in a bun, cardigan, her tartan shopping
# trolley at her side with a leek poking out of it. She jiggles the trolley as
# she talks, and shakes her head at you now and then: tut-tut.
static func _avia(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 2.0
	var jig := sin(t * 7.0 + s) * 1.2
	_shadow(b, c, at, 17.0)
	var trol := at + side * 23.0 + fd * (jig - 1.0)
	for e: float in [-1.0, 1.0]:
		Things.turned(b, trol - fd * 8.6 + side * e * 8.4, fd, [[-2.4, 1.5], [2.4, 1.5]], DARK)
	# the leek and a loaf standing out of the top of it
	Things.box(b, trol, side, 16.5, 19.0, Color(0.72, 0.13, 0.19), 1.0)
	for k: float in [-4.6, 0.0, 4.6]:
		b.line(trol + side * k - fd * 9.0, trol + side * k + fd * 9.0, Color(0.10, 0.30, 0.22), 1.8)
		b.line(trol - side * 7.8 + fd * k, trol + side * 7.8 + fd * k, Color(0.10, 0.30, 0.22), 1.8)
		b.line(trol + side * (k + 1.7) - fd * 9.0, trol + side * (k + 1.7) + fd * 9.0, Color(0.97, 0.88, 0.58, 0.75), 0.6)
	Things.turned(b, trol + side * 2.4 - fd * 3.0, (-fd + side * 0.1).normalized(), [[-3.0, 1.5], [11.0, 1.9]], Color(0.94, 0.95, 0.84))
	for k: float in [-0.4, 0.0, 0.4]:
		Form.lock(b, trol + side * 3.4 - fd * 13.0, (-fd).rotated(k), 11.0, 3.0, Color(0.34, 0.62, 0.28).darkened(absf(k) * 0.5), k * 6.0)
	Things.turned(b, trol - side * 3.6 - fd * 2.0, (-fd - side * 0.2).normalized(), [[-2.0, 2.0], [13.0, 2.3]], Color(0.88, 0.64, 0.34))
	var f := Fig.new(b, c, at, fd, Color(0.62, 0.40, 0.58), Color(0.88, 0.72, 0.60), Color(0.84, 0.84, 0.87), "bun", "none")
	f.shoes(Color(0.30, 0.22, 0.22))
	f.body()
	var grip := trol - side * 9.0 + fd * 11.0
	Things.rod(b, trol + fd * 9.0, grip + side * 3.0, 1.6, STEEL)
	Things.rod(b, grip - side * 1.0, grip + side * 7.0, 2.2, DARK)
	f.arm(1.0, grip + side * 1.0)
	f.arm(-1.0, f.p(12.0, -7.0))
	var tut := 0.3 * sin(t * 9.0) if fmod(t + s, 5.0) < 0.9 else 0.0
	f.head(tut)
	f.glasses(Color(0.50, 0.18, 0.28), tut, true)


# A runner on Montjuïc, stopped to stretch: one leg out behind in a lunge,
# ponytail, a headband, hands on her front knee.
static func _runner(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var lean := (0.5 + 0.5 * sin(t * 1.6 + s)) * 2.0
	_shadow(b, c, Vector2.ZERO, 18.0)
	var skin := Color(0.70, 0.50, 0.36)
	var tights := Color(0.16, 0.17, 0.26)
	var pink := Color(0.99, 0.36, 0.52)
	var f := Fig.new(b, c, fd * lean * 0.5, fd, Color(0.99, 0.78, 0.16), skin, Color(0.16, 0.11, 0.09), "short", "none")
	f.leg(-side * 4.0 - fd * 2.0, -side * 6.0 - fd * 22.0, tights, pink, 3.6)
	f.leg(side * 4.0, side * 5.4 + fd * (18.0 + lean), tights, pink, 3.9)
	b.line(-side * 7.4 - fd * 6.0, -side * 8.4 - fd * 18.0, pink, 1.0)
	f.body(Vector2(9.4, 11.6))
	b.line(f.p(-7.0, 0.0), f.p(-1.0, 0.0), Color(0.14, 0.62, 0.86), 2.0)
	f.arm(1.0, side * 6.4 + fd * (13.0 + lean * 0.6), 2.6, 4.6)
	f.arm(-1.0, side * 3.0 + fd * (13.6 + lean * 0.6), 2.6, 4.6)
	f.head(sin(t * 0.8 + s) * 0.1, "headband", Color(0.16, 0.66, 0.90), f.hair)


# A painter at her easel in Park Güell: a beret, a palette in one hand, the
# canvas on its three legs in front of her with the view half done.
static func _painter(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 5.0
	_shadow(b, c, at, 18.0)
	var easel := fd * 23.0
	for e: float in [-1.0, 1.0]:
		Things.rod(b, easel + side * e * 4.0, easel + side * e * 14.0 + fd * 7.0, 1.8, WOOD)
	Things.rod(b, easel, easel + fd * 11.0, 1.8, WOOD)
	# the canvas leans back, so its face shows: the sky, the hills, the dragon
	Things.box(b, easel, side, 27.0, 9.0, Color(0.96, 0.95, 0.90), 1.0)
	b.quad(easel - side * 12.0 + fd * 0.4, easel + side * 12.0 + fd * 0.4, easel + side * 12.0 + fd * 3.4, easel - side * 12.0 + fd * 3.4, Color(0.42, 0.70, 0.92))
	b.quad(easel - side * 12.0 - fd * 1.4, easel + side * 4.0 - fd * 1.0, easel + side * 9.0 + fd * 1.0, easel - side * 12.0 + fd * 1.8, Color(0.36, 0.62, 0.36))
	b.line(easel - side * 8.0 - fd * 2.6, easel + side * 6.0 - fd * 2.4, Color(0.96, 0.66, 0.20), 2.0)
	b.circle(easel + side * 8.4 + fd * 2.2, 1.7, Color(0.99, 0.84, 0.30))
	b.circle(easel + side * 7.4 - fd * 2.4, 1.6, Color(0.88, 0.28, 0.28))
	Things.plate(b, at, 9.6, Color(0.44, 0.32, 0.22), Color(0.56, 0.42, 0.28))
	var f := Fig.new(b, c, at, fd, Color(0.95, 0.94, 0.89), Color(0.88, 0.72, 0.60), Color(0.70, 0.32, 0.16), "long", "none")
	f.sit(Color(0.28, 0.32, 0.46), Color(0.34, 0.22, 0.16))
	f.body()
	b.circle(f.p(-4.0, -6.0), 1.3, Color(0.26, 0.56, 0.86))
	b.circle(f.p(3.0, 8.0), 1.1, Color(0.90, 0.30, 0.24))
	var pal := f.p(12.0, -14.0)
	b.polygon(Things.oval(pal, Vector2(7.6, 6.4), fd, 16), Form.INK)
	Form.lump(b, pal, Vector2(6.8, 5.6), fd, Color(0.82, 0.62, 0.38), Color(0.74, 0.54, 0.32), 0.1, 0.2)
	for k in range(5):
		Things.ball(b, pal + Vector2.from_angle(float(k) * 1.1 + 0.6) * 3.8, 1.3, [Color(0.90, 0.26, 0.22), Color(0.24, 0.54, 0.88), Color(0.98, 0.80, 0.18), Color(0.30, 0.66, 0.36), Color(0.97, 0.96, 0.92)][k], 0.2, 0.0)
	f.arm(-1.0, pal - fd * 2.0 + side * 3.0)
	var dab := f.p(16.0 + sin(t * 2.8 + s) * 2.0, 6.0 + sin(t * 0.7 + s) * 4.0)
	Things.rod(b, dab, dab + fd * 8.0, 1.2, Color(0.40, 0.24, 0.14), 0.4)
	b.circle(dab + fd * 8.6, 1.3, Color(0.24, 0.54, 0.88))
	f.arm(1.0, dab)
	f.head(0.0, "beret", Color(0.62, 0.14, 0.24))


# A football fan on match day: home colours, a striped scarf round the neck and
# the flag up over his head, waving.
static func _fan(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var blue := Color(0.14, 0.32, 0.70)
	var claret := Color(0.66, 0.11, 0.25)
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, claret, Color(0.86, 0.68, 0.54), Color(0.30, 0.20, 0.14), "short", "cap", blue)
	f.shoes(Color(0.94, 0.94, 0.92))
	f.body()
	for k: float in [-7.0, 0.0, 7.0]:
		b.quad(f.p(-8.6 + absf(k) * 0.24, k - 1.6), f.p(-8.6 + absf(k) * 0.24, k + 1.6), f.p(8.4 - absf(k) * 0.24, k + 1.6), f.p(8.4 - absf(k) * 0.24, k - 1.6), Color(blue, 0.92))
	# the scarf in his team's stripes, both ends down the front
	b.polygon(Things.oval(f.p(4.0), Vector2(6.4, 9.4), fd, 18), Form.INK)
	Form.lump(b, f.p(4.0), Vector2(5.6, 8.6), fd, Color(0.98, 0.80, 0.20), claret, 0.1, 0.3)
	var hand := f.p(6.0, 16.0)
	var top := f.p(-6.0, 25.0)
	f.arm(1.0, hand)
	f.arm(-1.0, f.p(9.0, -15.0 - absf(sin(t * 4.0 + s)) * 3.0))
	f.head(sin(t * 4.0 + s) * 0.10)
	# over his head, so over everything: five stripes rippling off the pole
	Things.rod(b, hand, top - fd * 16.0, 1.8, Color(0.86, 0.82, 0.72))
	var n := 6
	var hem: Array[PackedVector2Array] = []
	for r in range(6):
		var row := PackedVector2Array()
		for k in range(n):
			var u := float(k) / float(n - 1)
			row.append(top - fd * (15.0 - float(r) * 3.4) + side * (u * 24.0) + fd * sin(u * 5.0 - t * 6.0 + s) * 2.6 * u)
		hem.append(row)
	var edge := hem[0].duplicate()
	for r in range(1, 6):
		edge.append(hem[r][n - 1])
	for k in range(n - 2, -1, -1):
		edge.append(hem[5][k])
	for grown: PackedVector2Array in Geometry2D.offset_polygon(edge, 0.8):
		b.polygon(grown, Form.INK)
	for r in range(5):
		for k in range(n - 1):
			var tilt := cos(float(k) / float(n - 1) * 5.0 - t * 6.0 + s) * 0.16
			var col := blue if r % 2 == 0 else claret
			b.quad(hem[r][k], hem[r][k + 1], hem[r + 1][k + 1], hem[r + 1][k], col.lightened(tilt) if tilt > 0.0 else col.darkened(-tilt * 1.5))


# A commuter sat on his wheeled suitcase at L'Estació, tie loosened, phone in
# hand, waiting on a late train: a foot tapping, and every few seconds a look
# up the line.
static func _commuter(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 4.0
	var look := 0.5 * _now_and_then(t + s, 4.5, 1.3, 0.3)
	_shadow(b, c, at, 20.0)
	Things.rod(b, at + side * 14.0 + fd * 4.0, at + side * 24.0 + fd * 4.0, 1.6, STEEL)
	Things.rod(b, at + side * 14.0 - fd * 4.0, at + side * 24.0 - fd * 4.0, 1.6, STEEL)
	Things.rod(b, at + side * 24.0 - fd * 5.0, at + side * 24.0 + fd * 5.0, 2.6, DARK)
	Things.box(b, at, side, 30.0, 21.0, Color(0.20, 0.42, 0.56), 1.8)
	for k: float in [-9.0, -3.0, 3.0, 9.0]:
		b.line(at + side * k - fd * 9.0, at + side * k + fd * 9.0, Color(0.13, 0.29, 0.40), 1.1)
	var f := Fig.new(b, c, at, fd, Color(0.32, 0.35, 0.45), Color(0.84, 0.66, 0.52), Color(0.22, 0.16, 0.12), "short", "none")
	f.cuff = Fig.COAT_CUFF
	f.sit(Color(0.25, 0.27, 0.35), Color(0.16, 0.12, 0.11), maxf(0.0, sin(t * 9.0 + s)) * 2.5)
	f.body()
	# the shirt in the open jacket, and the loosened tie
	b.polygon(PackedVector2Array([f.p(4.0, -4.6), f.p(4.0, 4.6), f.p(10.6, 1.6), f.p(10.6, -1.6)]), Color(0.92, 0.94, 0.98))
	b.line(f.p(6.0, 0.6), f.p(13.6, 1.6), Form.INK, 3.6)
	b.line(f.p(6.0, 0.6), f.p(13.2, 1.5), Color(0.80, 0.18, 0.24), 2.4)
	_phone(b, f, f.p(18.0), t)
	f.arm(1.0, f.p(16.0, 4.4), 2.4)
	f.arm(-1.0, f.p(16.0, -4.4), 2.4)
	f.head(look)


# A breakdancer practising in the ticket hall: a sheet of flattened cardboard
# taped down for a floor, a boombox against the wall behind, and the b-boy on
# it, toprocking in his tracksuit and backwards cap, then dropping into a
# headspin, legs out in a V and turning.
static func _breaker(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var skin := Color(0.62, 0.44, 0.32)
	var pants := Color(0.18, 0.21, 0.32)
	var stripe := Color(0.95, 0.95, 0.93)
	var shoe := Color(0.97, 0.97, 0.95)
	var cap := Color(0.12, 0.50, 0.68)
	# the cardboard: two flattened boxes side by side, their fold, the tape
	var mat := fd * 12.0
	Things.box(b, mat, side, 46.0, 37.0, Color(0.78, 0.62, 0.41), 0.8, 0.5)
	b.line(mat - side * 22.0, mat + side * 22.0, Color(0.58, 0.44, 0.26), 1.4)
	for k: float in [-11.0, 11.0]:
		b.line(mat + side * k - fd * 17.0, mat + side * k + fd * 17.0, Color(0.70, 0.55, 0.35), 0.8)
	for e: float in [-1.0, 1.0]:
		for g: float in [-1.0, 1.0]:
			b.polygon(Things.bar(mat + side * e * 20.0 + fd * g * 15.4, (side + fd * e * g * 0.7).normalized(), 10.0, 4.0), Color(0.95, 0.90, 0.70, 0.92))
	# the boombox against the wall, its two speakers thumping
	var box := -fd * 15.0
	Things.box(b, box, side, 31.0, 13.0, Color(0.24, 0.25, 0.30), 1.6)
	Things.rod(b, box - fd * 5.0 - side * 10.0, box - fd * 5.0 + side * 10.0, 2.0, STEEL)
	var thump := 0.7 if fmod(t * 2.1 + s, 1.0) < 0.2 else 0.0
	for e: float in [-1.0, 1.0]:
		var sp := box + side * e * 9.4 + fd * 0.8
		b.circle(sp, 5.0, STEEL)
		b.circle(sp, 4.1 + thump * 0.5, Color(0.07, 0.07, 0.09))
		Things.ball(b, sp, 1.7 + thump, Color(0.40, 0.41, 0.46), 0.3, 0.0)
	Things.box(b, box + fd * 0.8, side, 6.0, 5.0, Color(0.96, 0.42, 0.18), 0.6, 0.0)
	var u := fmod(t + s * 0.6, 4.4)
	var f := Fig.new(b, c, mat - fd * 2.0, fd, Color(0.96, 0.52, 0.14), skin, Color(0.12, 0.09, 0.08), "short", "none")
	f.cuff = Fig.COAT_CUFF
	if u < 3.0:
		# toprock: stepping across and back, arms swinging in front
		var step := sin(t * 6.2 + s)
		_shadow(b, c, f.at, 15.0)
		for e: float in [-1.0, 1.0]:
			var foot := f.p(12.0 + step * e * 5.0, e * (9.0 - step * e * 4.0))
			f.leg(f.p(0.0, e * 4.0), foot, pants, shoe)
			b.line(f.p(3.0, e * 6.6), foot + side * e * 2.2 - fd * 3.0, stripe, 1.1)
		f.body()
		for e: float in [-1.0, 1.0]:
			f.arm(e, f.p(10.0 + e * step * 5.0, e * (14.0 - step * e * 6.0)))
		f.head(step * 0.12, "backcap", cap)
	else:
		# the headspin: on his head in the middle of the mat, hands planted
		# either side, legs out in a V and turning
		f.at = mat
		_shadow(b, c, mat, 18.0)
		var spin := Vector2.from_angle((u - 3.0) * 11.0 + s)
		for e: float in [-1.0, 1.0]:
			f.arm(e, mat + side * e * 15.0 + fd * 4.0, 2.0)
		f.fd = spin
		f.side = spin.orthogonal()
		f.body(Vector2(9.0, 10.0))
		for k in range(2):
			var leg := spin.rotated(-0.9 if k == 0 else 1.4)
			f.leg(mat + leg * 3.0, mat + leg * 25.0, pants, shoe, 3.8)
			b.line(mat + leg * 7.0 + leg.orthogonal() * 2.4, mat + leg * 21.0 + leg.orthogonal() * 2.0, stripe, 1.1)
		Things.ball(b, mat, 6.2, cap, 0.2)


# El Parc: flying a kite, the string up to it where it dips and climbs on the
# wind, its tail of bows behind
static func _kite(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.28, 0.62, 0.90), Color(0.86, 0.68, 0.52), Color(0.44, 0.26, 0.14), "short", "cap", Color(0.95, 0.38, 0.28))
	f.shoes(Color(0.95, 0.38, 0.28))
	f.body()
	var pull := sin(t * 1.1 + s)
	var hand := f.p(13.0, 11.0 + pull)
	Things.rod(b, hand - side * 5.0, hand + side * 5.0, 3.0, Color(0.96, 0.80, 0.24))
	f.arm(-1.0, hand - side * 4.6 - fd * 0.6)
	f.arm(1.0, hand + side * 3.6 - fd * 0.6)
	f.head(0.35)
	var kite := -fd * 34.0 + side * (42.0 + pull * 6.0) + fd * cos(t * 0.8 + s) * 4.0
	_shadow(b, c, kite + Vector2(16.0, 26.0), 9.0, 0.14)
	b.line(hand, kite, Color(0.98, 0.98, 0.96, 0.8), 0.9)
	var up := (kite - hand).normalized().rotated(sin(t * 2.0 + s) * 0.12)
	var x := up.orthogonal()
	var tail := kite - up * 12.0
	for k in range(4):
		var p := tail - up * 6.5 + x * sin(t * 3.0 + float(k) * 1.1 + s) * 4.0
		b.line(tail, p, Color(0.20, 0.20, 0.24, 0.8), 0.9)
		var d := (p - tail).normalized().orthogonal()
		for e: float in [-1.0, 1.0]:
			Things.card(b, PackedVector2Array([p, p + d * e * 4.0 + up * 1.8, p + d * e * 4.0 - up * 1.8]), BALLOONS[k], 0.6)
		tail = p
	var pts := [kite + up * 9.0, kite + x * 9.0, kite - up * 13.0, kite - x * 9.0]
	for grown: PackedVector2Array in Geometry2D.offset_polygon(PackedVector2Array(pts), 0.9):
		b.polygon(grown, Form.INK)
	for k in range(4):
		var col := Color(0.99, 0.82, 0.18) if k % 2 == 0 else Color(0.93, 0.24, 0.30)
		var a: Vector2 = pts[k]
		var z: Vector2 = pts[(k + 1) % 4]
		var lit := ((a + z) * 0.5 - kite).normalized().dot(Form.LIGHT) * 0.14
		b.polygon(PackedVector2Array([kite, a, z]), col.lightened(lit) if lit > 0.0 else col.darkened(-lit))
	b.line(pts[0], pts[2], Color(0.40, 0.24, 0.14), 0.9)
	b.line(pts[1], pts[3], Color(0.40, 0.24, 0.14), 0.9)


# El Diluvi: selling umbrellas in the rain, one open over his head, the rest
# rolled in a bundle under his arm
static func _umbrella(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 21.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.36, 0.40, 0.32), Color(0.62, 0.44, 0.32), Color(0.12, 0.09, 0.08), "short", "none")
	f.shoes(Color(0.18, 0.18, 0.21))
	f.body()
	var cols: Array[Color] = [Color(0.88, 0.20, 0.26), Color(0.20, 0.44, 0.80), Color(0.98, 0.78, 0.16), Color(0.24, 0.24, 0.28), Color(0.28, 0.66, 0.42)]
	for k in range(5):
		var a := f.p(-6.0 - float(k % 2) * 3.0, -14.0 - float(k) * 2.8)
		Things.turned(b, a, (fd - side * 0.10 * (float(k) - 2.0)).normalized(), [[-2.0, 0.8], [2.0, 1.9], [17.0, 2.0], [22.0, 0.6]], cols[k], 0.24, 0.7)
		b.line(a - fd * 2.0, a - fd * 6.0, Color(0.42, 0.28, 0.16), 1.6)
	f.arm(-1.0, f.p(13.0, -19.0), 4.0)
	f.arm(1.0, f.p(11.0, 4.0))
	f.head()
	# The open one over him, turning in his hand, the way a seller does to show
	# it off: eight panels, each hollowed a little between its ribs
	var top := f.p(3.0, 2.0)
	var turn := t * 0.9 + s
	var rim := PackedVector2Array()
	for k in range(16):
		rim.append(top + Vector2.from_angle(float(k) / 16.0 * TAU + turn) * (21.0 if k % 2 == 0 else 19.0))
	for grown: PackedVector2Array in Geometry2D.offset_polygon(rim, 1.0):
		b.polygon(grown, Form.INK)
	for k in range(8):
		var a := rim[k * 2]
		var m := rim[k * 2 + 1]
		var z := rim[(k * 2 + 2) % 16]
		var lit := (m - top).normalized().dot(Form.LIGHT)
		var col := Color(0.18, 0.44, 0.82) if k % 2 == 0 else Color(0.97, 0.95, 0.91)
		var out := col.lightened(lit * 0.16) if lit > 0.0 else col.darkened(-lit * 0.34)
		b.shaded(PackedVector2Array([top, a, m, z]), PackedColorArray([col, out, out.darkened(0.08), out]))
		b.line(top, a, Color(0.12, 0.13, 0.18, 0.6), 0.7)
	Things.ball(b, top, 1.9, Color(0.24, 0.24, 0.28), 0.3)


# Sarrià at dawn: the baker out of the shop with a tray of loaves, holding it out
# to you, and back, and out again
static func _baker(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var white := Color(0.96, 0.95, 0.92)
	_shadow(b, c, fd * 4.0, 18.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, white, Color(0.88, 0.70, 0.56), Color(0.32, 0.22, 0.15), "short", "none")
	f.shoes(Color(0.30, 0.24, 0.22))
	f.body()
	var tray := f.p(20.0 + maxf(0.0, sin(t * 1.8 + s)) * 3.0)
	Things.box(b, tray, side, 33.0, 15.0, Color(0.62, 0.43, 0.25), 1.4)
	for k in range(4):
		var lp := tray + side * (float(k) - 1.5) * 7.4
		Things.turned(b, lp, (fd + side * 0.12).normalized(), [[-5.0, 1.6], [-2.4, 2.8], [2.4, 2.8], [5.0, 1.6]], Color(0.88, 0.60, 0.28), 0.22)
		for q: float in [-2.6, 0.0, 2.6]:
			b.line(lp + fd * q - side * 1.6, lp + fd * (q + 1.2) + side * 1.6, Color(0.99, 0.87, 0.62), 0.9)
	f.arm(1.0, tray + side * 15.4 - fd * 4.0)
	f.arm(-1.0, tray - side * 15.4 - fd * 4.0)
	f.head(0.0, "baker", white)


# El Bosc: a boletaire with his wicker basket of mushrooms, beret on, working his
# knife round the stalk of a find
static func _picker(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var basket := side * 21.0 + fd * 2.0
	_basket(b, basket, 10.5)
	for k in range(6):
		_mushroom(b, basket + Vector2.from_angle(float(k) * 1.25 + 0.4) * (4.8 if k < 5 else 0.0), 3.3 + float(k % 3) * 0.4, Color(0.62, 0.36, 0.18) if k % 3 != 1 else Color(0.90, 0.52, 0.16))
	Things.rod(b, basket - fd * 10.4, basket + fd * 10.4, 2.0, Color(0.62, 0.42, 0.22))
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.38, 0.47, 0.28), Color(0.84, 0.64, 0.50), Color(0.58, 0.56, 0.54), "short", "none")
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.40, 0.28, 0.18))
	f.body()
	var shroom := f.p(25.0, -5.0)
	_mushroom(b, shroom, 4.8, Color(0.66, 0.38, 0.18))
	var cut := f.p(15.0, -5.0 - sin(t * 4.0 + s) * 2.0)
	b.line(cut, cut + fd * 8.0 - side * 1.0, Form.INK, 2.6)
	b.line(cut, cut + fd * 7.6 - side * 0.9, Color(0.90, 0.92, 0.95), 1.4)
	f.arm(-1.0, cut)
	f.arm(1.0, f.p(5.0, 18.0), 1.0)
	f.head(-0.12, "beret", Color(0.22, 0.22, 0.27))


# La Castanyada: the castanyera at her brazier, chestnuts roasting, a paper cone
# of them held out, a shawl round her shoulders
static func _castanyera(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 8.0
	_shadow(b, c, at, 18.0)
	var f := Fig.new(b, c, at, fd, Color(0.52, 0.20, 0.26), Color(0.86, 0.70, 0.58), Color(0.80, 0.80, 0.83), "bun", "none")
	f.cuff = Fig.COAT_CUFF
	f.sit(Color(0.26, 0.22, 0.30), Color(0.20, 0.16, 0.16))
	var br := fd * 18.0
	Things.tub(b, br, 14.5, Color(0.36, 0.35, 0.39), Color(0.14, 0.10, 0.10), 2.6)
	var glow := 0.75 + 0.25 * sin(t * 4.0 + s)
	b.glow(br, 13.0, Color(1.0, 0.42, 0.08, 0.85 * glow), 0.3)
	for k in range(9):
		_chestnut(b, br + Vector2.from_angle(float(k) * 2.4) * (2.4 + float(k) * 0.92), 2.5)
	f.body()
	# the shawl over it, fringed, its point down her back
	var wool := Color(0.24, 0.44, 0.32)
	var shawl := PackedVector2Array([f.p(5.0, -13.0), f.p(-2.0, -14.6), f.p(-15.0, 0.0), f.p(-2.0, 14.6), f.p(5.0, 13.0), f.p(3.0, 6.0), f.p(3.0, -6.0)])
	Things.card(b, shawl, wool)
	for k in range(5):
		var u := (float(k) + 0.5) / 5.0
		b.line(f.p(-2.0, -14.0).lerp(f.p(-14.4, 0.0), u), f.p(-3.6, -15.8).lerp(f.p(-17.4, 0.0), u), wool.lightened(0.2), 0.9)
		b.line(f.p(-2.0, 14.0).lerp(f.p(-14.4, 0.0), u), f.p(-3.6, 15.8).lerp(f.p(-17.4, 0.0), u), wool.lightened(0.2), 0.9)
	b.line(f.p(-1.0, -11.6), f.p(-10.6, 0.0), Color(0.92, 0.76, 0.34), 1.0)
	b.line(f.p(-1.0, 11.6), f.p(-10.6, 0.0), Color(0.92, 0.76, 0.34), 1.0)
	var cone := f.p(12.0, 18.0 + sin(t * 1.6 + s) * 1.2)
	var d := (fd + side * 0.5).normalized()
	Things.card(b, PackedVector2Array([cone - d * 5.0, cone + d * 7.0 + d.orthogonal() * 5.4, cone + d * 7.0 - d.orthogonal() * 5.4]), Color(0.96, 0.93, 0.85))
	for q: Vector2 in [Vector2(7.0, -2.8), Vector2(7.4, 2.4), Vector2(9.4, 0.0)]:
		_chestnut(b, cone + d * q.x + d.orthogonal() * q.y, 2.5)
	f.arm(1.0, cone - d * 1.0)
	f.arm(-1.0, f.p(13.0, -9.0))
	Things.rod(b, f.p(13.0, -9.0), br - side * 7.0 - fd * 4.0, 1.4, STEEL)
	f.head(sin(t * 0.9 + s) * 0.12)


# La Ferralla: the scrap dealer rocking his trolley, the metal in it rattling
static func _scrapper(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var rock := sin(t * 2.2 + s)
	_shadow(b, c, fd * 8.0, 20.0)
	var cart := fd * (24.0 + rock * 1.6)
	for e: float in [-1.0, 1.0]:
		for g: float in [-1.0, 1.0]:
			Things.turned(b, cart + side * e * 16.4 + fd * g * 7.0, fd, [[-2.8, 1.5], [2.8, 1.5]], DARK)
	Things.box(b, cart, side, 32.0, 23.0, Color(0.34, 0.35, 0.39), 1.0)
	for k: float in [-10.0, -5.0, 0.0, 5.0, 10.0]:
		b.line(cart + side * k - fd * 10.6, cart + side * k + fd * 10.6, Color(0.24, 0.25, 0.28), 1.0)
	var rattle := absf(rock) * 0.7
	Things.rod(b, cart - side * 13.0 + fd * 5.0, cart + side * 9.0 + fd * (8.0 + sin(t * 13.0) * rattle), 3.4, Color(0.80, 0.46, 0.24))
	Things.rod(b, cart - side * 11.0 - fd * 7.0, cart + side * 4.0 + fd * (3.0 + sin(t * 15.0) * rattle), 2.6, STEEL)
	Things.box(b, cart - side * 9.0 + fd * (1.0 + sin(t * 12.0) * rattle), (side + fd * 0.3).normalized(), 8.0, 7.0, Color(0.60, 0.62, 0.56), 1.0, 0.0)
	Things.tub(b, cart + side * 9.0 - fd * (3.0 + sin(t * 14.0) * rattle), 5.8, STEEL, Color(0.30, 0.31, 0.35))
	for k in range(4):
		var p := cart + side * (-1.0 + float(k % 2) * 3.0) + fd * (-7.0 + float(k) * 1.6)
		b.arc(p, 2.4, float(k), float(k) + 4.6, 9, Color(0.90, 0.50, 0.22), 1.1)
	for e: float in [-1.0, 1.0]:
		Things.box(b, cart + side * e * 15.2, fd, 23.0, 1.8, STEEL, 0.5, 0.0)
		Things.box(b, cart + fd * e * 10.8, side, 32.0, 1.8, STEEL, 0.5, 0.0)
	var f := Fig.new(b, c, -fd * 2.0, fd, Color(0.66, 0.44, 0.26), Color(0.72, 0.52, 0.40), Color(0.18, 0.13, 0.11), "short", "none")
	f.shoes(Color(0.32, 0.26, 0.20))
	f.body()
	var grip := cart - fd * 13.6
	Things.rod(b, grip - side * 11.0, grip + side * 11.0, 2.4, Color(0.86, 0.24, 0.20))
	f.arm(1.0, grip + side * 8.0)
	f.arm(-1.0, grip - side * 8.0)
	f.head(0.0, "flatcap", Color(0.36, 0.40, 0.48))


# La Neteja: a night owl on the way home at dawn, sunglasses on, a glow stick
# round her neck and another round her wrist, her heels in her hand
static func _nightowl(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := side * sin(t * 1.3 + s) * 1.5
	_shadow(b, c, at, 15.0)
	var skin := Color(0.90, 0.74, 0.62)
	var f := Fig.new(b, c, at, fd, Color(0.34, 0.16, 0.46), skin, Color(0.96, 0.52, 0.72), "long", "none")
	f.shoes(skin)
	f.body(Vector2(10.0, 12.4))
	for k in range(9):
		var a := float(k) * 2.4
		b.circle(f.p(cos(a) * 6.4, sin(a) * 9.0), 0.9, Color(0.86, 0.66, 1.0, 0.5 + 0.5 * sin(t * 3.0 + a)))
	b.arc(f.p(3.0), 7.6, fd.angle() - 1.7, fd.angle() + 1.7, 13, Color(0.30, 1.0, 0.45, 0.35), 4.4)
	b.arc(f.p(3.0), 7.6, fd.angle() - 1.7, fd.angle() + 1.7, 13, Color(0.62, 1.0, 0.62), 1.8)
	var hand := f.p(10.0, -16.0)
	for e: float in [-1.0, 1.0]:
		var h := hand + fd * 7.0 + side * e * 3.0
		Things.turned(b, h, fd, [[-5.0, 1.3], [-1.0, 1.4], [3.0, 2.4], [7.0, 1.2]], Color(0.94, 0.14, 0.28), 0.4)
		b.circle(h - fd * 5.0, 1.0, Form.INK)
	f.arm(-1.0, hand)
	b.arc(hand - (hand - f.p(3.5, -9.8)).normalized() * 3.6, 3.2, 0.0, TAU, 11, Color(1.0, 0.40, 0.84), 1.5)
	f.arm(1.0, f.p(9.0, 13.0 + sin(t * 2.0 + s) * 2.0))
	f.head(sin(t * 1.3 + s) * 0.2)
	f.glasses(Color(0.09, 0.08, 0.13), sin(t * 1.3 + s) * 0.2)


# Plaça Reial: a flamenco dancer, polka-dot dress and frilled skirt, a flower in
# her hair, one arm up and her fan flicking open and shut
static func _flamenco(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var red := Color(0.88, 0.11, 0.18)
	_shadow(b, c, Vector2.ZERO, 21.0)
	# the skirt swirls: two tiers of frills, turning a little one way and back
	var turn := sin(t * 1.7 + s) * 0.35
	for tier: Array in [[17.0, 14, red.darkened(0.22)], [12.5, 11, red]]:
		var r: float = tier[0]
		var n: int = tier[1]
		for k in range(n):
			b.circle(Vector2.from_angle(float(k) / float(n) * TAU + turn) * r, 5.4, Form.INK)
		b.circle(Vector2.ZERO, r + 1.0, tier[2])
		for k in range(n):
			var d := Vector2.from_angle(float(k) / float(n) * TAU + turn)
			Form.lump(b, d * r, Vector2(4.6, 4.6), d, tier[2], (tier[2] as Color).darkened(0.14), 0.16, 0.34)
			b.line(d * (r - 5.0), d * (r + 3.0), (tier[2] as Color).darkened(0.30), 0.8)
	for k in range(14):
		b.circle(Vector2.from_angle(float(k) * 2.4 + turn) * (9.0 + float(k % 3) * 3.6), 1.3, Color(1.0, 0.97, 0.93))
	var f := Fig.new(b, c, Vector2.ZERO, fd, red, Color(0.84, 0.64, 0.50), Color(0.13, 0.09, 0.09), "bun", "none")
	f.shirt = red
	f.coat = false
	f.scarf = Color(0, 0, 0, 0)
	f.body(Vector2(9.6, 12.0))
	for q: Vector2 in [Vector2(-5.0, -5.0), Vector2(-6.0, 3.0), Vector2(-1.0, 9.0), Vector2(0.0, -10.0), Vector2(5.6, 6.6), Vector2(6.0, -6.0)]:
		b.circle(f.p(q.x, q.y), 1.2, Color(1.0, 0.97, 0.93))
	f.arm(1.0, f.p(-5.0, 17.0), -3.0)
	var hand := f.p(12.0, -14.0)
	var open := 0.5 + 0.5 * sin(t * 3.4 + s)
	var fa := (-side + fd * 0.5).angle()
	var fan := PackedVector2Array([hand])
	for k in range(8):
		fan.append(hand + Vector2.from_angle(fa + (float(k) / 7.0 - 0.5) * 2.0 * (0.12 + 0.95 * open)) * (13.5 if k % 2 == 0 else 12.6))
	Things.card(b, fan, Color(0.98, 0.78, 0.20))
	for k in range(1, 8):
		b.line(hand, fan[k], Color(0.52, 0.10, 0.14), 0.7)
	f.arm(-1.0, hand)
	f.head(sin(t * 1.7 + s) * 0.22)
	# the flower, tucked in over her ear
	var fl := f.p(2.4, -7.4)
	for k in range(5):
		Things.ball(b, fl + Vector2.from_angle(float(k) * 1.257) * 2.2, 1.7, Color(1.0, 0.40, 0.52), 0.2, 0.7)
	b.circle(fl, 1.3, Color(1.0, 0.86, 0.36))


# El Veterinari: a cat owner with the cat in its carrier, two eyes glaring out
# through the grille at the dog
static func _catlady(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, side * 6.0, 20.0)
	var box := side * 23.0 + fd * 5.0
	var shell := Color(0.56, 0.76, 0.82)
	Things.box(b, box, side, 19.0, 26.0, shell, 2.2)
	Things.box(b, box - fd * 3.0, side, 12.0, 13.0, shell.lightened(0.12), 1.0, 0.0)
	Things.rod(b, box - fd * 8.0, box + fd * 2.0, 2.6, Color(0.36, 0.40, 0.46))
	# the front: dark inside, a pair of ears, the eyes, the bars across
	var front := box + fd * 9.6
	Things.box(b, front, side, 15.0, 6.4, Color(0.12, 0.12, 0.15), 0.4, 0.0)
	Things.ball(b, front - fd * 0.6, 3.2, Color(0.90, 0.58, 0.28), 0.1, 0.0)
	for e: float in [-1.0, 1.0]:
		b.polygon(PackedVector2Array([front + side * e * 1.2 + fd * 0.6, front + side * e * 3.6 + fd * 0.8, front + side * e * 3.2 - fd * 2.8]), Color(0.90, 0.58, 0.28))
		if fmod(t + s, 3.6) >= 0.15:
			b.circle(front + side * e * 1.7 + fd * 0.6, 1.2, Color(0.99, 0.90, 0.24))
			b.line(front + side * e * 1.7 - fd * 0.3, front + side * e * 1.7 + fd * 1.5, Form.INK, 0.6)
	for k in range(5):
		b.line(front + side * (float(k) - 2.0) * 3.2 - fd * 3.0, front + side * (float(k) - 2.0) * 3.2 + fd * 3.2, STEEL, 0.8)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.70, 0.44, 0.68), Color(0.90, 0.74, 0.62), Color(0.84, 0.82, 0.86), "curly", "none")
	f.shoes(Color(0.56, 0.32, 0.40))
	f.body()
	for k in range(4):
		b.circle(f.p(-6.0 + float(k) * 0.0, -7.5 + float(k) * 5.0), 1.1, Color(0.96, 0.84, 0.92))
	f.arm(1.0, box - fd * 4.0 - side * 2.0, 1.0)
	f.arm(-1.0, f.p(12.0, -8.0 + sin(t * 2.0 + s) * 1.5))
	f.head(sin(t * 0.8 + s) * 0.16)
	f.glasses(Color(0.86, 0.24, 0.34), sin(t * 0.8 + s) * 0.16, true)


# El Tibidabo: the balloon seller, his bunch bobbing over his head
static func _balloons(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.96, 0.82, 0.28), Color(0.84, 0.66, 0.52), Color(0.26, 0.19, 0.14), "short", "cap", Color(0.90, 0.20, 0.26))
	f.shoes(Color(0.90, 0.20, 0.26))
	f.body()
	var tug := sin(t * 2.2 + s) * 1.6
	var hand := f.p(10.0 + tug * 0.4, 15.0 + tug * 0.5)
	f.arm(1.0, hand)
	f.arm(-1.0, f.p(12.0, -9.0))
	f.head(0.0)
	var mid := hand - fd * 20.0 + side * 13.0
	_shadow(b, c, mid + Vector2(14.0, 26.0), 14.0, 0.13)
	for k in range(6):
		var a := float(k) / float(5) * TAU + 0.3
		var bp := mid + Vector2.from_angle(a) * (10.8 if k < 5 else 0.0) + Vector2(sin(t * 1.4 + float(k)), cos(t * 1.1 + float(k))) * 1.6
		Things.balloon(b, bp, 6.9, BALLOONS[k], hand)


# Les Atraccions: a balloon seller whose bunch tugs upward
static func _balloon(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.18, 0.66, 0.72), Color(0.84, 0.66, 0.52), Color(0.26, 0.19, 0.14), "short", "cap", Color(0.94, 0.30, 0.44))
	f.shoes(Color(0.94, 0.94, 0.92))
	f.body()
	var tug := sin(t * 2.2 + s) * 1.6
	var hand := f.p(10.0 + tug * 0.4, 15.0 + tug * 0.5)
	f.arm(1.0, hand)
	f.arm(-1.0, f.p(12.0, -9.0))
	f.head(0.0)
	var mid := hand - fd * 20.0 + side * 13.0
	_shadow(b, c, mid + Vector2(14.0, 26.0), 14.0, 0.13)
	for k in range(7):
		var a := float(k) / float(6) * TAU + 0.3
		var bp := mid + Vector2.from_angle(a) * (10.8 if k < 6 else 0.0) + Vector2(sin(t * 1.4 + float(k)), cos(t * 1.1 + float(k))) * 1.6
		Things.balloon(b, bp, 6.9, BALLOONS[k], hand)


# La Carretera de les Aigües: a hiker with her pack and two poles, sun hat on,
# leaning on one pole and then the other to catch her breath
static func _hiker(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 18.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.28, 0.60, 0.68), Color(0.82, 0.62, 0.48), Color(0.56, 0.33, 0.18), "bun", "sunhat", Color(0.93, 0.83, 0.58))
	f.shoes(Color(0.56, 0.38, 0.22), 7.0)
	for e: float in [-1.0, 1.0]:
		var lean := maxf(0.0, sin(t * 1.6 + s + (PI if e > 0.0 else 0.0))) * 3.0
		var hand := f.p(9.0 + lean, e * 17.0)
		Things.rod(b, hand - fd * 3.0, hand + fd * 16.0 + side * e * 3.0, 1.6, STEEL)
		b.circle(hand + fd * 13.0 + side * e * 2.4, 2.8, Form.INK)
		b.circle(hand + fd * 13.0 + side * e * 2.4, 1.9, Color(0.90, 0.34, 0.22))
	f.body()
	# the pack over her back, its lid, the straps, the mat rolled under it
	var pack := f.p(-11.0)
	Things.turned(b, pack - fd * 8.4 - side * 10.0, side, [[0.0, 3.2], [20.0, 3.2]], Color(0.30, 0.54, 0.38))
	for e: float in [-1.0, 1.0]:
		b.line(pack - fd * 11.6 + side * e * 5.6, pack - fd * 5.0 + side * e * 5.6, DARK, 1.6)
		b.line(f.p(-5.0, e * 5.6), f.p(7.0, e * 6.4), Form.INK, 3.8)
		b.line(f.p(-5.0, e * 5.6), f.p(7.0, e * 6.4), Color(0.72, 0.24, 0.14), 2.4)
	b.polygon(Things.oval(pack, Vector2(8.2, 11.2), fd, 18), Form.INK)
	Form.lump(b, pack, Vector2(7.4, 10.4), fd, Color(0.94, 0.38, 0.20), Color(0.84, 0.30, 0.16), 0.16, 0.4)
	Things.box(b, pack + fd * 1.0, side, 13.0, 6.4, Color(0.80, 0.28, 0.16), 1.0, 0.0)
	for e: float in [-1.0, 1.0]:
		var lean := maxf(0.0, sin(t * 1.6 + s + (PI if e > 0.0 else 0.0))) * 3.0
		f.arm(e, f.p(9.0 + lean, e * 17.0))
	f.head()


# El Laberint d'Horta: the gardener with his hedge shears snipping, straw hat and
# green overalls
static func _gardener(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.92, 0.88, 0.76), Color(0.80, 0.60, 0.46), Color(0.42, 0.31, 0.20), "short", "sunhat", Color(0.95, 0.83, 0.50))
	f.shoes(Color(0.24, 0.40, 0.26))
	f.body()
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-9.0, e * 4.0), f.p(8.4, e * 6.0), Form.INK, 4.6)
		b.line(f.p(-9.0, e * 4.0), f.p(8.4, e * 6.0), Color(0.24, 0.52, 0.32), 3.2)
	var snip := 0.10 + 0.20 * absf(sin(t * 5.0 + s))
	var pin := f.p(25.0)
	for e: float in [-1.0, 1.0]:
		Things.rod(b, pin, f.p(17.0, -e * (4.0 + snip * 12.0)), 2.6, Color(0.86, 0.30, 0.20))
		var d := fd.rotated(e * snip)
		Things.card(b, PackedVector2Array([pin - d.orthogonal() * 1.6, pin + d * 15.0, pin + d.orthogonal() * 1.6]), Color(0.86, 0.89, 0.93), 0.7)
	b.circle(pin, 1.5, Color(0.36, 0.38, 0.42))
	for e: float in [-1.0, 1.0]:
		f.arm(e, f.p(16.6, e * (4.6 + snip * 12.0)), 4.0)
	for k in range(4):
		var fall := fmod(t * 0.9 + float(k) * 0.25 + s, 1.0)
		var q := pin + fd * (13.0 + float(k) * 3.6) + side * (float(k % 3) - 1.0) * (5.0 + fall * 5.0)
		Form.lock(b, q, Vector2.from_angle(float(k) * 2.0 + fall * 3.0), 4.4, 2.6, Color(0.32, 0.62, 0.28, 1.0 - fall), 1.0)
	f.head()


# Platja de Llevant: a surfer, board under his arm, wetsuit and salty hair,
# looking out over the water for a wave that is not coming
static func _surfer(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, side * 6.0, 22.0)
	var suit := Color(0.18, 0.20, 0.26)
	var skin := Color(0.78, 0.56, 0.40)
	var tilt := fd.rotated(sin(t * 1.1 + s) * 0.07)
	var board := side * 20.0
	Things.turned(b, board, tilt, [[-29.0, 1.6], [-22.0, 5.0], [-6.0, 7.0], [10.0, 6.4], [21.0, 3.4], [26.0, 0.8]], Color(0.98, 0.95, 0.87), 0.12, 0.9, 3)
	var x := tilt.orthogonal()
	for q: Array in [[-20.0, -13.0, Color(0.96, 0.40, 0.26)], [-12.0, -8.0, Color(0.99, 0.74, 0.20)], [-7.0, -4.0, Color(0.14, 0.64, 0.74)]]:
		b.quad(board + tilt * float(q[0]) - x * 5.0, board + tilt * float(q[1]) - x * 5.6, board + tilt * float(q[1]) + x * 5.6, board + tilt * float(q[0]) + x * 5.0, q[2])
	b.line(board - tilt * 27.0, board + tilt * 25.0, Color(0.62, 0.42, 0.24), 0.8)
	var f := Fig.new(b, c, Vector2.ZERO, fd, suit, skin, Color(0.92, 0.76, 0.40), "long", "none")
	f.shirt = suit
	f.shoes(skin)
	f.cuff = Fig.COAT_CUFF
	f.body()
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-7.0, e * 9.0), f.p(6.0, e * 9.6), Color(0.14, 0.70, 0.78), 1.8)
	f.arm(1.0, board + tilt * 7.0 - side * 5.0, 1.0)
	f.arm(-1.0, f.p(9.0, -14.0))
	f.head(sin(t * 0.5 + s) * 0.45)


# Els Senglars: a forest ranger watching for boars through her binoculars, looking
# slowly one way and the other
static func _ranger(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var look := fd.rotated(sin(t * 0.6 + s) * 0.5)
	var khaki := Color(0.66, 0.60, 0.36)
	var f := Fig.new(b, c, Vector2.ZERO, look, khaki, Color(0.82, 0.62, 0.48), Color(0.34, 0.21, 0.12), "short", "sunhat", Color(0.52, 0.40, 0.24))
	f.shoes(Color(0.42, 0.29, 0.17), 7.0)
	f.body()
	for e: float in [-1.0, 1.0]:
		Things.box(b, f.p(1.0, e * 9.4), f.side, 4.0, 6.0, Color(0.26, 0.40, 0.24), 0.6, 0.0)
	Things.ball(b, f.p(7.6, 6.6), 1.9, Color(0.98, 0.82, 0.28), 0.3, 0.6)
	var bino := f.p(19.0)
	for e: float in [-1.0, 1.0]:
		var bar := bino + f.side * e * 3.4
		Things.turned(b, bar, look, [[-4.6, 1.7], [0.0, 2.2], [5.0, 3.0]], Color(0.22, 0.24, 0.26), 0.24)
		b.polygon(Things.oval(bar + look * 6.4, Vector2(0.9, 2.4), look, 10), Color(0.50, 0.76, 0.90))
	b.line(bino - f.side * 2.0, bino + f.side * 2.0, DARK, 2.0)
	for e: float in [-1.0, 1.0]:
		f.arm(e, bino + f.side * e * 5.4 - look * 1.0, 4.0)
	f.head()


# Festa de Gràcia: a festival drummer, the drum slung at his belly and the sticks
# coming down in turn
static func _drummer(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, fd * 6.0, 19.0)
	var f := Fig.new(b, c, -fd * 2.0, fd, Color(0.22, 0.22, 0.28), Color(0.84, 0.66, 0.52), Color(0.22, 0.15, 0.10), "curly", "none")
	f.shoes(Color(0.95, 0.95, 0.93), 7.0)
	f.body()
	# the colla's red scarf, and the strap the drum hangs from
	b.line(f.p(-8.0, -7.0), f.p(8.0, 7.0), Form.INK, 4.0)
	b.line(f.p(-8.0, -7.0), f.p(8.0, 7.0), Color(0.95, 0.92, 0.84), 2.6)
	b.arc(f.p(4.0), 7.0, fd.angle() - 1.8, fd.angle() + 1.8, 13, Form.INK, 5.0)
	b.arc(f.p(4.0), 7.0, fd.angle() - 1.8, fd.angle() + 1.8, 13, Color(0.92, 0.20, 0.22), 3.4)
	var drum := f.p(21.0)
	Things.plate(b, drum, 13.0, Color(0.80, 0.15, 0.18), Color(0.98, 0.94, 0.85), 2.6)
	for k in range(10):
		var d := Vector2.from_angle(float(k) / 10.0 * TAU)
		b.circle(drum + d * 11.8, 1.1, Color(0.99, 0.82, 0.28))
	b.arc(drum, 7.6, 0.0, TAU, 21, Color(0.84, 0.78, 0.66), 0.8)
	for e: float in [-1.0, 1.0]:
		var hit := maxf(0.0, sin(t * 8.0 + s + (PI if e > 0.0 else 0.0)))
		var hand := f.p(9.0 + hit * 2.0, e * (16.0 + hit * 2.0))
		var tip := drum + side * e * (2.4 + hit * 4.0) + fd * (1.0 - hit * 2.0)
		if hit < 0.12:
			b.arc(tip, 3.4, 0.0, TAU, 11, Color(0.84, 0.72, 0.52, 0.8), 0.8)
		Things.rod(b, hand, tip, 1.8, Color(0.88, 0.68, 0.40))
		Things.ball(b, tip, 1.8, Color(0.97, 0.88, 0.68), 0.2, 0.6)
		f.arm(e, hand)
	f.head(sin(t * 4.0 + s) * 0.14)


# Els Búnquers: a photographer at her tripod, the camera on the sunset
static func _photographer(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, fd * 6.0, 18.0)
	var tri := fd * 21.0
	for k in range(3):
		var d := Vector2.from_angle(fd.angle() + float(k) / 3.0 * TAU + 0.5)
		Things.rod(b, tri, tri + d * 15.0, 1.8, Color(0.42, 0.43, 0.48))
		b.circle(tri + d * 15.0, 1.6, DARK)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.36, 0.38, 0.50), Color(0.88, 0.72, 0.60), Color(0.80, 0.30, 0.18), "long", "beanie", Color(0.96, 0.72, 0.18))
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.42, 0.34, 0.32))
	f.body()
	Things.box(b, tri, side, 14.0, 8.0, Color(0.22, 0.22, 0.26), 1.0, 0.5)
	Things.box(b, tri - fd * 0.6, side, 5.0, 4.4, Color(0.34, 0.35, 0.40), 0.6, 0.0)
	Things.turned(b, tri + fd * 4.0, fd, [[0.0, 3.4], [6.0, 4.0]], Color(0.28, 0.29, 0.33), 0.24)
	b.polygon(Things.oval(tri + fd * 11.6, Vector2(1.1, 3.2), fd, 12), Color(0.46, 0.68, 0.94))
	b.circle(tri + side * 5.0 - fd * 1.4, 1.2, Color(0.92, 0.24, 0.20))
	# a shot every few seconds: the flash, bright and gone
	var shot := fmod(t + s, 3.2)
	if shot < 0.16 and _flashes_on():
		b.circle(tri + fd * 13.0, 6.0 + shot * 30.0, Color(1.0, 1.0, 0.94, 0.7 * (1.0 - shot / 0.16)))
	# her hand on the focus ring, turning it
	f.arm(1.0, tri + side * 6.6 + fd * (1.0 + sin(t * 1.7 + s) * 1.6))
	f.arm(-1.0, tri - side * 7.0 - fd * 1.0)
	f.head()


# La Superilla: a chess player at an outdoor table, the board set, waiting for
# somebody to sit down opposite, his hand hovering over a piece
static func _chess(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 11.0
	_shadow(b, c, at, 16.0)
	_shadow(b, c, fd * 12.0, 19.0)
	var f := Fig.new(b, c, at, fd, Color(0.72, 0.58, 0.38), Color(0.80, 0.62, 0.50), Color(0.80, 0.80, 0.83), "bald_spot", "none")
	f.sit(Color(0.34, 0.36, 0.42), Color(0.28, 0.22, 0.18))
	var table := fd * 13.0
	Things.box(b, table, side, 30.0, 30.0, Color(0.62, 0.60, 0.58), 1.8)
	for i in range(6):
		for j in range(6):
			b.polygon(Things.bar(table + side * (float(i) - 2.5) * 4.2 + fd * (float(j) - 2.5) * 4.2, side, 4.2, 4.2), Color(0.95, 0.90, 0.78) if (i + j) % 2 == 0 else Color(0.40, 0.27, 0.19))
	for p: Vector3 in [Vector3(0, 0, 1), Vector3(2, 0, 1), Vector3(5, 0, 1), Vector3(1, 1, 1), Vector3(4, 1, 1), Vector3(3, 2, 1), Vector3(0, 5, 0), Vector3(3, 5, 0), Vector3(4, 5, 0), Vector3(1, 4, 0), Vector3(5, 4, 0), Vector3(2, 3, 0)]:
		var pc := table + side * (p.x - 2.5) * 4.2 + fd * (p.y - 2.5) * 4.2
		var col := Color(0.99, 0.96, 0.88) if p.z > 0.5 else Color(0.18, 0.16, 0.18)
		Things.ball(b, pc, 1.5, col, 0.3, 0.5)
		b.circle(pc - Vector2(0.2, 0.3), 0.6, col.darkened(0.3) if p.z > 0.5 else Color(0.46, 0.44, 0.48))
	f.body()
	f.arm(1.0, f.p(12.6, 6.0))
	f.arm(-1.0, table - fd * 8.0 - side * (2.0 + sin(t * 1.2 + s) * 3.0))
	f.head(0.0)
	f.glasses(Color(0.26, 0.22, 0.20), 0.0, true)


# El Fòrum: a drone pilot, the controller in both hands and the drone hovering out
# over the esplanade, its rotors a blur
static func _drone(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.26, 0.42, 0.62), Color(0.76, 0.56, 0.42), Color(0.14, 0.11, 0.09), "short", "cap", Color(0.24, 0.25, 0.30))
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.92, 0.92, 0.90))
	f.body()
	var ctl := f.p(18.0)
	Things.box(b, ctl, side, 15.0, 8.0, Color(0.24, 0.25, 0.29), 1.0, 0.0)
	Things.box(b, ctl + fd * 2.4, side, 7.0, 3.0, Color(0.36, 0.80, 0.96), 0.4, 0.0)
	for e: float in [-1.0, 1.0]:
		b.line(ctl + side * e * 5.0 + fd * 4.0, ctl + side * e * 7.0 + fd * 9.0, DARK, 1.2)
		Things.ball(b, ctl + side * e * 4.4 - fd * 1.4 + Vector2(sin(t * 2.0 + e), cos(t * 1.7 + e)) * 0.7, 1.6, Color(0.92, 0.36, 0.22), 0.2, 0.5)
		f.arm(e, ctl + side * e * 7.4 - fd * 1.6)
	var dp := fd * 42.0 + side * (12.0 + sin(t * 0.9 + s) * 6.0) + fd * cos(t * 1.3 + s) * 4.0
	f.head(clampf(fd.angle_to(dp), -0.6, 0.6))
	_shadow(b, c, dp + Vector2(12.0, 20.0), 11.0, 0.18)
	for k in range(4):
		var arm := Vector2.from_angle(float(k) * PI * 0.5 + PI * 0.25 + sin(t * 0.9 + s) * 0.15) * 10.0
		Things.rod(b, dp, dp + arm, 2.4, Color(0.36, 0.37, 0.42))
		b.circle(dp + arm, 5.6, Color(0.88, 0.92, 0.96, 0.34))
		b.arc(dp + arm, 5.6, 0.0, TAU, 17, Color(0.30, 0.32, 0.38, 0.5), 0.7)
		var blade := Vector2.from_angle(t * 40.0 + float(k)) * 5.0
		b.line(dp + arm - blade, dp + arm + blade, Color(0.16, 0.16, 0.20, 0.8), 1.2)
		b.circle(dp + arm, 1.2, DARK)
	b.polygon(Things.oval(dp, Vector2(6.4, 4.8), fd, 16), Form.INK)
	Form.lump(b, dp, Vector2(5.6, 4.0), fd, Color(0.95, 0.95, 0.97), Color(0.84, 0.85, 0.90), 0.1, 0.34)
	b.circle(dp + fd * 3.4, 1.4, Color(0.14, 0.16, 0.22))
	b.circle(dp - fd * 3.4, 1.0, Color(0.98, 0.24, 0.20) if fmod(t, 1.0) < 0.5 else Color(0.44, 0.10, 0.10))


# Plaça d'Espanya: a bubble maker, the rope loop between two sticks and a giant
# bubble wobbling off it, her bucket of soap at her feet
static func _bubbles(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var tub := -side * 21.0 + fd * 3.0
	Things.tub(b, tub, 7.4, Color(0.98, 0.76, 0.20), Color(0.60, 0.84, 0.96))
	for k in range(5):
		b.circle(tub + Vector2.from_angle(float(k) * 1.3) * 3.0, 1.7 - float(k % 2) * 0.5, Color(0.95, 0.99, 1.0, 0.9))
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.62, 0.30, 0.78), Color(0.86, 0.68, 0.54), Color(0.94, 0.70, 0.28), "curly", "none")
	f.shoes(Color(0.30, 0.76, 0.70))
	f.body()
	for k in range(3):
		b.arc(f.p(-2.0, 0.0), 6.0 + float(k) * 2.4, fd.angle() + 1.9, fd.angle() + 4.4, 10, [Color(0.98, 0.42, 0.50), Color(0.99, 0.80, 0.26), Color(0.34, 0.82, 0.62)][k], 1.4)
	var sway := sin(t * 0.7 + s) * 1.6
	var h0 := f.p(13.0, 14.0 + sway)
	var h1 := f.p(13.0, -8.0 + sway)
	var t0 := h0 + fd * 17.0 + side * 3.0
	var t1 := h1 + fd * 17.0 + side * 2.0
	Things.rod(b, h0, t0, 1.6, Color(0.84, 0.62, 0.36))
	Things.rod(b, h1, t1, 1.6, Color(0.84, 0.62, 0.36))
	var prev := t0
	for k in range(1, 9):
		var u := float(k) / 8.0
		var q := t0.lerp(t1, u) + fd * sin(u * PI) * 7.0
		b.line(prev, q, Color(0.98, 0.97, 0.93), 1.3)
		prev = q
	f.arm(1.0, h0)
	f.arm(-1.0, h1)
	f.head(0.1)
	var life := fmod(t * 0.35 + s, 1.0)
	_bubble(b, fd * (36.0 + life * 24.0) + side * (4.0 + sin(t * 2.0 + s) * 3.0), 9.0 + life * 9.0, 0.95 * (1.0 - life * life), t)
	for k in range(3):
		_bubble(b, fd * (34.0 + float(k) * 9.0) + side * (18.0 - float(k) * 15.0 + sin(t + float(k) * 2.0 + s) * 5.0), 2.6 + float(k % 2) * 1.2, 0.85, t + float(k))


# Rambla del Raval: a fortune teller at her little table, the crystal ball glowing
# and three cards laid out
static func _fortune(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 11.0
	_shadow(b, c, at, 16.0)
	var plum := Color(0.56, 0.14, 0.46)
	var f := Fig.new(b, c, at, fd, Color(0.28, 0.24, 0.50), Color(0.78, 0.58, 0.44), Color(0.16, 0.10, 0.10), "long", "hood", Color(0.76, 0.16, 0.52))
	f.cuff = 0.6
	f.sit(Color(0.40, 0.14, 0.36), Color(0.30, 0.14, 0.20))
	var table := fd * 14.0
	Things.plate(b, table, 15.6, Color(0.96, 0.76, 0.26), plum, 1.8)
	for k in range(12):
		var d := Vector2.from_angle(float(k) / 12.0 * TAU)
		b.circle(table + d * 11.8, 0.9, Color(0.98, 0.82, 0.36))
	for k in range(3):
		var cp := table + side * (float(k) - 1.0) * 7.2 + fd * (7.4 - absf(float(k) - 1.0) * 2.0)
		var cs := side.rotated((float(k) - 1.0) * -0.22)
		Things.box(b, cp, cs, 5.2, 7.6, Color(0.98, 0.94, 0.82), 0.6, 0.0)
		match k:
			0: b.polygon(Things.oval(cp, Vector2(1.6, 1.6), fd, 9), Color(0.98, 0.72, 0.16))
			1: b.polygon(PackedVector2Array([cp + fd * 2.2, cp + cs * 1.6, cp - fd * 2.2, cp - cs * 1.6]), Color(0.86, 0.16, 0.24))
			_: b.arc(cp, 1.5, 0.6, 4.6, 9, Color(0.22, 0.34, 0.72), 1.0)
	var orb := table - fd * 3.4
	var pulse := 0.7 + 0.3 * sin(t * 2.2 + s)
	b.glow(orb, 14.0, Color(0.62, 0.84, 1.0, 0.55 * pulse))
	Things.plate(b, orb, 5.4, Color(0.90, 0.70, 0.24), Color(0.40, 0.28, 0.12), 1.0)
	Form.lump(b, orb, Vector2(5.6, 5.6), fd, Color(0.74, 0.90, 1.0), Color(0.36, 0.56, 0.92), 0.4, 0.24)
	for k in range(2):
		b.arc(orb, 2.0 + float(k) * 1.4, t * 1.2 + float(k) * 2.0, t * 1.2 + float(k) * 2.0 + 2.6, 8, Color(1, 1, 1, 0.6 * pulse), 0.9)
	b.circle(orb + Form.LIGHT * 2.6, 1.2, Color(1, 1, 1, 0.95))
	f.body()
	for e: float in [-1.0, 1.0]:
		f.arm(e, orb + side * e * (8.0 + sin(t * 1.4 + s) * 1.0) + fd * sin(t * 1.4 + s + e) * 1.4)
	f.head()


# L'Eixample: a tour guide with her flag up on its stick so the group can find
# her, the lanyard and badge round her neck
static func _guide(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.12, 0.60, 0.64), Color(0.88, 0.70, 0.56), Color(0.36, 0.21, 0.11), "bun", "none")
	f.shoes(Color(0.95, 0.95, 0.93))
	f.body()
	for e: float in [-1.0, 1.0]:
		b.line(f.p(1.0, e * 5.6), f.p(12.6, e * 0.8), Color(0.98, 0.80, 0.18), 1.5)
	Things.box(b, f.p(15.0, 0.0), side, 6.0, 6.4, Color(0.97, 0.97, 0.95), 0.6, 0.0)
	b.line(f.p(14.0, -1.8), f.p(14.0, 1.8), Color(0.20, 0.48, 0.80), 1.4)
	var clip := f.p(14.0, -13.0)
	Things.box(b, clip, (side + fd * 0.3).normalized(), 9.0, 12.0, Color(0.60, 0.42, 0.26), 0.8, 0.0)
	Things.box(b, clip, (side + fd * 0.3).normalized(), 7.0, 9.6, Color(0.98, 0.97, 0.93), 0.4, 0.0)
	f.arm(-1.0, clip - fd * 3.0)
	var hand := f.p(7.0, 16.0)
	f.arm(1.0, hand)
	f.head(sin(t * 0.9 + s) * 0.25)
	var top := hand - fd * 21.0 + side * 8.0
	Things.rod(b, hand, top, 1.8, STEEL)
	var wave := sin(t * 3.0 + s) * 2.0
	var x := side
	Things.card(b, PackedVector2Array([top, top + x * 9.0 + fd * wave, top + x * 18.0 - fd * wave * 0.4, top + x * 15.0 + fd * (5.0 + wave * 0.3), top + x * 18.0 + fd * (10.0 - wave * 0.4), top + x * 9.0 + fd * (10.0 + wave), top + fd * 10.0]), Color(1.0, 0.56, 0.12))
	b.circle(top + x * 7.0 + fd * (5.0 + wave * 0.7), 2.4, Color(1.0, 0.97, 0.90))


# Els Àngels: a skateboarder, one foot on the board rolling it to and fro, beanie
# and hoodie
static func _skateboarder(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 18.0)
	var roll := sin(t * 1.4 + s) * 3.0
	var board := side * 7.0 + fd * (4.0 + roll)
	for e: float in [-1.0, 1.0]:
		for g: float in [-1.0, 1.0]:
			Things.turned(b, board + fd * e * 11.0 + side * g * 5.6, fd, [[-1.6, 1.5], [1.6, 1.5]], Color(0.99, 0.88, 0.44))
	Things.turned(b, board, fd, [[-18.0, 3.2], [-14.0, 5.0], [14.0, 5.0], [18.0, 3.2]], Color(0.28, 0.28, 0.33), 0.08)
	b.line(board - fd * 16.0, board + fd * 16.0, Color(0.95, 0.34, 0.26), 1.4)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.52, 0.56, 0.64), Color(0.72, 0.52, 0.38), Color(0.13, 0.10, 0.08), "short", "beanie", Color(0.98, 0.62, 0.14))
	f.cuff = Fig.COAT_CUFF
	f.leg(side * 5.0, board + fd * 7.0, Color(0.30, 0.34, 0.48), Color(0.95, 0.30, 0.24))
	f.leg(-side * 5.0, -side * 8.0 + fd * 10.0, Color(0.30, 0.34, 0.48), Color(0.95, 0.30, 0.24))
	f.body()
	# the hood down his back
	b.polygon(Things.oval(f.p(-6.4), Vector2(5.4, 7.6), fd, 16), Form.INK)
	Form.lump(b, f.p(-6.4), Vector2(4.6, 6.8), fd, f.shirt.darkened(0.08), f.shirt.darkened(0.2), 0.12, 0.4)
	for e: float in [-1.0, 1.0]:
		f.arm(e, f.p(7.0 - roll * e, e * 18.0))
	f.head(sin(t * 0.7 + s) * 0.2)


# El Poble Espanyol: a potter at her wheel, the pot turning on it under her
# clay-brown hands
static func _potter(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 11.0
	var clay := Color(0.80, 0.44, 0.26)
	_shadow(b, c, at, 16.0)
	var f := Fig.new(b, c, at, fd, Color(0.90, 0.84, 0.72), Color(0.86, 0.68, 0.54), Color(0.62, 0.33, 0.17), "bun", "none")
	f.sit(Color(0.32, 0.42, 0.60), Color(0.36, 0.26, 0.20))
	var wheel := fd * 14.0
	Things.plate(b, wheel, 15.0, Color(0.50, 0.51, 0.55), Color(0.66, 0.67, 0.71), 2.0)
	var spin := t * 9.0 + s
	for k in range(3):
		var d := Vector2.from_angle(spin + float(k) * TAU / 3.0)
		b.line(wheel + d * 9.6, wheel + d * 12.4, clay.lightened(0.1), 1.6)
	# the pot: its lip, the throwing rings, the dark down inside it
	b.circle(wheel, 8.8, Form.INK)
	Form.lump(b, wheel, Vector2(8.0, 8.0), fd, clay, clay.darkened(0.1), 0.18, 0.4)
	b.circle(wheel, 6.0, clay.darkened(0.42))
	b.circle(wheel + Vector2(0.5, 0.8), 4.9, clay.darkened(0.62))
	for k in range(2):
		b.arc(wheel, 6.8 + float(k) * 0.7, spin * 0.4 + float(k) * 2.0, spin * 0.4 + float(k) * 2.0 + 2.4, 9, clay.lightened(0.28), 0.6)
	f.body()
	# the apron's bib, spattered
	b.polygon(Things.bar(f.p(5.4), side, 13.0, 8.0), Color(0.36, 0.46, 0.62))
	for q: Vector2 in [Vector2(4.0, 4.0), Vector2(7.0, -3.4), Vector2(-5.0, -8.0)]:
		b.circle(f.p(q.x, q.y), 1.3, clay)
	var muddy := f.skin
	f.skin = Color(0.76, 0.48, 0.32)
	for e: float in [-1.0, 1.0]:
		f.arm(e, wheel + side * e * (8.4 + sin(t * 1.6 + s) * 0.6) - fd * 1.0)
	f.skin = muddy
	f.head(0.0)


# La Ciutadella: a juggler, three clubs going round over his hands
static func _juggler(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 15.0)
	var yellow := Color(0.99, 0.84, 0.20)
	var f := Fig.new(b, c, Vector2.ZERO, fd, yellow, Color(0.84, 0.64, 0.50), Color(0.48, 0.27, 0.14), "curly", "none")
	f.shoes(Color(0.92, 0.24, 0.24), 7.0)
	f.body()
	for k: float in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		b.line(f.p(-8.4 + absf(k) * 0.24, k), f.p(8.0 - absf(k) * 0.24, k), Color(0.92, 0.24, 0.24), 1.7)
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-8.4, e * 3.0), f.p(8.6, e * 4.0), Form.INK, 3.6)
		b.line(f.p(-8.4, e * 3.0), f.p(8.6, e * 4.0), Color(0.20, 0.40, 0.76), 2.4)
	for e: float in [-1.0, 1.0]:
		f.arm(e, f.p(16.0 + maxf(0.0, sin(t * 3.6 + s + e)) * 2.0, e * 11.0))
	f.head(sin(t * 3.6 + s) * 0.12)
	Things.ball(b, f.p(5.0) + fd * 8.6, 1.9, Color(0.95, 0.20, 0.22), 0.4)
	for k in range(3):
		var ph := t * 3.6 + s + float(k) * TAU / 3.0
		var p := f.p(25.0 + sin(ph) * 8.0, cos(ph) * 14.0)
		var d := Vector2.from_angle(ph * 2.0)
		_shadow(b, c, p + Vector2(5.0, 9.0), 4.0, 0.16)
		Things.turned(b, p, d, [[-7.0, 1.3], [-2.0, 1.2], [2.6, 2.8], [6.4, 1.9]], BALLOONS[[0, 1, 3][k]], 0.28)
		b.line(p + d * 1.2 - d.orthogonal() * 1.9, p + d * 1.2 + d.orthogonal() * 1.9, Color(1, 1, 1, 0.9), 1.2)


# La Cremada: a devil from the correfoc, horns and a red suit, his fork spitting
# sparks
static func _devil(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var red := Color(0.82, 0.10, 0.12)
	_shadow(b, c, Vector2.ZERO, 16.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, red, Color(0.82, 0.60, 0.46), Color(0.10, 0.06, 0.06), "short", "none")
	f.shirt = red
	f.coat = false
	f.scarf = Color(0, 0, 0, 0)
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.20, 0.10, 0.10), 7.0)
	# the tail, flicking behind him
	var w := sin(t * 2.6 + s) * 5.0
	var tail := Form.smooth([[f.p(-7.0), 1.7, red, red.darkened(0.2)], [f.p(-15.0, w * 0.5), 1.4, red, red.darkened(0.2)], [f.p(-20.0, w * 1.4), 1.1, red, red.darkened(0.2)]], 3)
	Form.outline(b, tail, 0.8)
	Form.tube(b, tail)
	var te := f.p(-20.0, w * 1.4)
	var td := (te - f.p(-15.0, w * 0.5)).normalized()
	Things.card(b, PackedVector2Array([te + td * 6.0, te + td.orthogonal() * 3.6, te + td * 1.0, te - td.orthogonal() * 3.6]), red)
	f.body()
	for k in range(5):
		b.polygon(PackedVector2Array([f.p(-9.0 + absf(float(k) - 2.0), float(k) * 4.6 - 11.2), f.p(-9.0 + absf(float(k) - 2.0), float(k) * 4.6 - 7.4), f.p(-3.6, float(k) * 4.6 - 9.2)]), Color(0.99, 0.70, 0.14))
	var hand := f.p(10.0, 16.0)
	var head := hand + fd * 20.0 + side * 6.0
	var d := (head - hand).normalized()
	Things.rod(b, hand - d * 9.0, head, 2.4, Color(0.34, 0.30, 0.30))
	Things.rod(b, head - d.orthogonal() * 6.0, head + d.orthogonal() * 6.0, 2.0, Color(0.34, 0.30, 0.30))
	for e: float in [-1.0, 0.0, 1.0]:
		Things.rod(b, head + d.orthogonal() * e * 6.0, head + d.orthogonal() * e * 6.0 + d * 7.0, 1.8, Color(0.34, 0.30, 0.30))
	f.arm(1.0, hand)
	f.arm(-1.0, f.p(11.0, -14.0 + sin(t * 3.0 + s) * 2.0))
	f.head(sin(t * 1.2 + s) * 0.16, "horns", red.darkened(0.08), f.skin)
	var tip := head + d * 7.0
	b.glow(tip, 20.0, Color(1.0, 0.62, 0.16, 0.5))
	for k in range(16):
		var ph := fmod(t * 2.6 + float(k) * 0.37 + s, 1.0)
		var dir := Vector2.from_angle(float(k) * 2.4 + t * 1.3)
		var p := tip + dir * (2.0 + ph * 18.0)
		b.line(p, p - dir * (4.0 * (1.0 - ph) + 1.0), Color(1.0, 0.90 - ph * 0.5, 0.34, 1.0 - ph), 1.4 * (1.0 - ph) + 0.4)
	b.circle(tip, 2.8, Color(1.0, 0.98, 0.80))


# L'Aeroport: a pilot with his cap and stripes, his flight bag at his side, and a
# look at his watch every few seconds
static func _pilot(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var navy := Color(0.17, 0.24, 0.44)
	var gold := Color(0.99, 0.82, 0.30)
	_shadow(b, c, side * 5.0, 19.0)
	var bag := side * 22.0 + fd * 4.0
	Things.box(b, bag, side, 13.0, 24.0, Color(0.36, 0.23, 0.15), 1.8)
	b.line(bag - side * 6.0 - fd * 3.0, bag + side * 6.0 - fd * 3.0, Color(0.22, 0.14, 0.09), 1.4)
	for e: float in [-1.0, 1.0]:
		Things.box(b, bag + side * e * 3.4 - fd * 1.0, side, 2.4, 4.0, gold, 0.4, 0.0)
	Things.rod(b, bag - fd * 5.0, bag + fd * 5.0, 2.8, Color(0.24, 0.16, 0.11))
	var f := Fig.new(b, c, Vector2.ZERO, fd, navy, Color(0.80, 0.60, 0.46), Color(0.44, 0.44, 0.47), "short", "none")
	f.shirt = navy
	f.cuff = 0.9
	f.shoes(Color(0.14, 0.13, 0.16))
	f.body()
	for e: float in [-1.0, 1.0]:
		for k in range(4):
			b.line(f.p(-2.6, e * (6.4 + float(k) * 1.5)), f.p(3.6, e * (6.4 + float(k) * 1.5)), gold, 0.9)
	b.polygon(PackedVector2Array([f.p(4.0, -3.6), f.p(4.0, 3.6), f.p(10.4, 0.0)]), Color(0.96, 0.96, 0.98))
	b.line(f.p(5.0), f.p(11.0), Color(0.10, 0.10, 0.14), 1.8)
	f.arm(1.0, bag - side * 1.0, 1.0)
	var up := _now_and_then(t + s, 4.0, 1.4, 0.3)
	var wrist := f.p(8.0, -14.0).lerp(f.p(16.0, -2.0), up)
	f.arm(-1.0, wrist)
	Things.ball(b, wrist.lerp(f.p(3.5, -9.8), 0.24), 1.8, gold, 0.3, 0.5)
	f.head(-0.14 * up, "pilot", Color(0.98, 0.98, 0.97), gold)


# Montserrat: a Benedictine monk in his black habit, telling the beads of his
# rosary one at a time, the hood down on his shoulders
static func _monk(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var black := Color(0.23, 0.22, 0.26)
	_shadow(b, c, Vector2.ZERO, 19.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, black, Color(0.88, 0.70, 0.58), Color(0.72, 0.72, 0.75), "bald_spot", "none")
	f.shirt = black
	f.coat = false
	f.scarf = Color(0, 0, 0, 0)
	f.cuff = 0.86
	# the skirts of the habit, falling in folds round his feet
	b.circle(f.at, 17.4, Form.INK)
	Form.lump(b, f.at, Vector2(16.6, 16.6), fd, black.darkened(0.14), black.darkened(0.3), 0.10, 0.4)
	for k in range(12):
		var d := Vector2.from_angle(float(k) / 12.0 * TAU + 0.2)
		b.line(f.at + d * 11.0, f.at + d * 16.2, black.darkened(0.45), 1.2)
	f.body(Vector2(11.4, 14.4))
	b.polygon(Things.oval(f.p(-7.0), Vector2(6.8, 9.0), fd, 18), Form.INK)
	Form.lump(b, f.p(-7.0), Vector2(6.0, 8.2), fd, black.lightened(0.10), black, 0.16, 0.4)
	b.polygon(Things.oval(f.p(-5.4), Vector2(3.4, 5.6), fd, 14), black.darkened(0.5))
	var hands := f.p(17.0)
	var told := fmod(t * 1.2 + s, 1.0) * 2.4
	for k in range(14):
		var u := (float(k) * 2.4 + told) / 33.6
		var a := u * TAU
		var q := hands + fd * (6.0 - cos(a) * 6.0) + side * sin(a) * 4.0
		b.circle(q, 1.4, Form.INK)
		b.circle(q, 0.95, Color(0.74, 0.44, 0.22))
	var cross := hands + fd * 16.0
	b.line(hands + fd * 12.0, cross + fd * 3.0, Form.INK, 3.0)
	b.line(cross - side * 2.6, cross + side * 2.6, Form.INK, 3.0)
	b.line(hands + fd * 12.0, cross + fd * 2.4, Color(0.96, 0.80, 0.34), 1.6)
	b.line(cross - side * 2.0, cross + side * 2.0, Color(0.96, 0.80, 0.34), 1.6)
	f.arm(1.0, hands + side * 2.6, 4.0)
	f.arm(-1.0, hands - side * 2.6, 4.0)
	f.head(0.0)


# La Diagonal: a delivery rider by his bike, the insulated box on his back and the
# next order coming in on his phone
static func _rider(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var teal := Color(0.10, 0.72, 0.66)
	_shadow(b, c, side * 6.0, 20.0)
	var bike := side * 21.0
	for e: float in [-1.0, 1.0]:
		Things.turned(b, bike + fd * e * 15.0, fd, [[-9.0, 0.9], [0.0, 1.5], [9.0, 0.9]], Color(0.20, 0.20, 0.23))
	Things.rod(b, bike - fd * 14.0, bike + fd * 12.0, 2.6, Color(0.96, 0.34, 0.26))
	Things.rod(b, bike + fd * 11.0 - side * 9.0, bike + fd * 11.0 + side * 9.0, 2.0, Color(0.36, 0.37, 0.42))
	for e: float in [-1.0, 1.0]:
		Things.rod(b, bike + fd * 10.4 + side * e * 6.6, bike + fd * 10.4 + side * e * 9.6, 3.0, DARK, 0.5)
		Things.box(b, bike - fd * 1.0 + side * e * 4.0, side, 4.6, 3.0, DARK, 0.4, 0.0)
	Things.turned(b, bike - fd * 6.0, fd, [[-4.0, 3.0], [0.0, 2.2], [5.0, 1.0]], DARK, 0.2)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.24, 0.26, 0.32), Color(0.62, 0.44, 0.32), Color(0.12, 0.09, 0.07), "short", "none")
	f.shoes(Color(0.95, 0.95, 0.93))
	f.body()
	var box := f.p(-13.0)
	Things.box(b, box, side, 25.0, 21.0, teal, 2.4)
	Things.box(b, box, side, 17.0, 13.0, teal.lightened(0.10), 0.8, 0.0)
	b.line(box - side * 5.0, box + side * 5.0, Color(1, 1, 1, 0.95), 3.0)
	b.line(box - side * 12.0 + fd * 8.4, box + side * 12.0 + fd * 8.4, Color(0.95, 0.96, 0.80), 1.4)
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-4.0, e * 5.6), f.p(7.4, e * 6.4), teal.darkened(0.2), 2.6)
	var ph := f.p(18.0, -2.0)
	_phone(b, f, ph, t)
	var ping := maxf(0.0, sin(t * 2.5 + s))
	f.arm(-1.0, ph - side * 4.0 - fd * 1.0)
	f.arm(1.0, ph + side * 2.6 + fd * (ping * 2.4 - 1.0))
	f.head(0.0, "helmet", Color(0.96, 0.96, 0.95), Color(0.16, 0.20, 0.26))


# Carrer de Blai: a cook out of the kitchen for a minute, whites and toque, a sip
# of his coffee every few seconds and his cloth in the other hand
static func _cook(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var white := Color(0.96, 0.96, 0.94)
	_shadow(b, c, Vector2.ZERO, 15.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, white, Color(0.80, 0.60, 0.46), Color(0.16, 0.11, 0.09), "short", "none")
	f.shirt = white
	f.cuff = 0.55
	f.shoes(Color(0.20, 0.20, 0.24))
	f.body()
	for e: float in [-1.0, 1.0]:
		for k in range(3):
			b.circle(f.p(float(k) * 3.4 - 0.6, e * 3.4), 1.0, Color(0.28, 0.30, 0.36))
	b.arc(f.p(3.0), 6.8, fd.angle() - 1.7, fd.angle() + 1.7, 12, Form.INK, 3.6)
	b.arc(f.p(3.0), 6.8, fd.angle() - 1.7, fd.angle() + 1.7, 12, Color(0.90, 0.26, 0.22), 2.2)
	var up := _now_and_then(t + s, 3.8, 1.3)
	var cup := f.p(14.0, 13.0).lerp(f.p(18.0, 3.0), up)
	f.arm(1.0, cup)
	Things.tub(b, cup + fd * 3.0, 4.4, Color(0.98, 0.98, 0.96), Color(0.40, 0.24, 0.13), 1.2)
	b.arc(cup + fd * 3.0 + side * 4.6, 1.8, 0.0, TAU, 9, Color(0.98, 0.98, 0.96), 1.1)
	for k in range(2):
		var rise := fmod(t * 0.5 + float(k) * 0.5, 1.0)
		b.circle(cup + fd * 3.0 + Vector2(sin(t * 2.0 + float(k) * 3.0) * 2.0, -4.0 - rise * 9.0), 1.6 + rise * 1.6, Color(1, 1, 1, 0.24 * (1.0 - rise)))
	var flick := sin(t * 3.0 + s) * 1.5
	var cloth := f.p(10.0 + flick, -14.0)
	Things.card(b, PackedVector2Array([cloth + side * 2.4, cloth - side * 2.6, cloth + fd * 11.0 - side * (4.0 + flick), cloth + fd * 13.0 + side * (1.0 - flick)]), Color(0.94, 0.94, 0.90))
	b.line(cloth + fd * 8.4 - side * (3.4 + flick * 0.7), cloth + fd * 9.4 + side * (1.6 - flick * 0.7), Color(0.90, 0.26, 0.22), 1.3)
	f.arm(-1.0, cloth)
	f.head(0.0, "toque", white)


# La Molina: the ski school's instructor in her red jacket and bobble hat, skis
# on, leaning on her poles, the whistle to her lips every so often
static func _instructor(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var red := Color(0.90, 0.15, 0.17)
	_shadow(b, c, Vector2.ZERO, 19.0)
	# a little shuffle on her skis, as instructors do while they wait
	var shuffle := sin((t + s) * 3.0) * 1.5
	for e: float in [-1.0, 1.0]:
		var sk := side * e * 6.4 + fd * shuffle * e
		Things.turned(b, sk, fd, [[-25.0, 2.2], [0.0, 2.2], [20.0, 2.5], [26.0, 1.2]], Color(0.99, 0.84, 0.14), 0.2)
		b.line(sk - fd * 22.0, sk - fd * 8.0, Color(0.12, 0.46, 0.78), 1.5)
		b.line(sk + fd * 12.0, sk + fd * 22.0, Color(0.12, 0.46, 0.78), 1.5)
		Things.turned(b, sk + fd * 3.0, fd, [[-6.0, 2.6], [5.0, 2.8]], Color(0.95, 0.95, 0.97))
	var f := Fig.new(b, c, fd * shuffle * 0.3, fd, red, Color(0.90, 0.72, 0.60), Color(0.44, 0.26, 0.13), "long", "beanie", Color(0.96, 0.96, 0.98))
	f.shirt = red
	f.scarf = Color(0, 0, 0, 0)
	f.headwear = "beanie"
	f.headwear_col = Color(0.93, 0.94, 0.98)
	f.cuff = 0.86
	f.skin = Color(0.90, 0.72, 0.60)
	f.body()
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-7.4, e * 8.6), f.p(7.0, e * 9.4), Color(0.98, 0.98, 0.98), 2.0)
	b.line(f.p(-6.0, -1.8), f.p(-6.0, 1.8), Color(0.98, 0.98, 0.98), 5.0)
	b.line(f.p(-6.0, -1.4), f.p(-6.0, 1.4), red, 1.2)
	b.line(f.p(-7.4, 0.0), f.p(-4.6, 0.0), red, 1.2)
	var face := f.skin
	f.skin = Color(0.20, 0.22, 0.28)
	for e: float in [-1.0, 1.0]:
		var grip := f.p(12.0, e * 16.0)
		var tip := f.p(27.0, e * 22.0)
		Things.rod(b, grip - fd * 3.0, tip, 1.8, STEEL)
		b.arc(grip.lerp(tip, 0.82), 3.0, 0.0, TAU, 13, DARK, 1.2)
		f.arm(e, grip)
	f.skin = face
	f.head(0.0)
	if fmod(t + s, 5.0) < 0.5:
		Things.box(b, f.p(16.0), side, 3.4, 4.0, Color(0.98, 0.90, 0.20), 0.5, 0.0)
		for e: float in [-1.0, 1.0]:
			b.line(f.p(20.0, e * 2.4), f.p(24.0, e * 4.4), Color(1, 1, 1, 0.9), 1.0)


# Sant Pau: a watercolour painter in the dusk gardens, painting the modernista
# brick domes, her brush going between a tin palette and the paper
static func _sketcher(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var at := -fd * 9.0
	_shadow(b, c, at, 17.0)
	var f := Fig.new(b, c, at, fd, Color(0.94, 0.89, 0.80), Color(0.88, 0.70, 0.56), Color(0.46, 0.26, 0.14), "bun", "none")
	var pal := f.p(9.0, 21.0)
	Things.box(b, pal, side, 9.6, 15.0, Color(0.30, 0.32, 0.37), 1.0)
	for k in range(6):
		Things.box(b, pal + side * (float(k % 2) * 4.0 - 2.0) + fd * (float(k / 2) * 4.2 - 4.2), side, 3.2, 3.2, [Color(0.98, 0.70, 0.14), Color(0.14, 0.66, 0.62), Color(0.84, 0.24, 0.44), Color(0.22, 0.42, 0.82), Color(0.72, 0.30, 0.18), Color(0.42, 0.66, 0.28)][k], 0.5, 0.0)
	var jar := f.p(11.0, -19.0)
	b.circle(jar + Vector2(1.0, 1.6), 5.0, Things.SHADE)
	b.circle(jar, 4.9, Form.INK)
	b.circle(jar, 4.1, Color(0.86, 0.94, 0.98))
	b.circle(jar, 3.1, Color(0.36, 0.64, 0.74))
	Things.rod(b, jar, jar - fd * 7.0 - side * 3.0, 1.0, Color(0.60, 0.36, 0.18), 0.4)
	f.sit(Color(0.34, 0.44, 0.60), Color(0.46, 0.28, 0.17))
	var easel := fd * 17.0
	for e: float in [-1.0, 1.0]:
		Things.rod(b, easel + side * e * 7.0, easel + side * e * 11.0 + fd * 13.0, 1.8, WOOD)
	Things.box(b, easel, side, 26.0, 18.0, WOOD.darkened(0.1), 0.8)
	Things.box(b, easel, side, 23.0, 15.4, Color(0.98, 0.96, 0.91), 0.5, 0.0)
	# the wash: an evening sky, the domes, a cypress
	b.quad(easel - side * 9.6 + fd * 2.0, easel + side * 9.6 + fd * 2.0, easel + side * 9.6 + fd * 6.0, easel - side * 9.6 + fd * 6.0, Color(0.96, 0.66, 0.44, 0.8))
	for q: Array in [[-5.0, 3.4, Color(0.76, 0.33, 0.22)], [3.6, 2.8, Color(0.14, 0.62, 0.58)]]:
		var d := easel + side * float(q[0])
		b.polygon(Things.oval(d + fd * 1.0, Vector2(4.2, float(q[1])), fd, 14), q[2])
		b.quad(d - side * float(q[1]) - fd * 5.0, d + side * float(q[1]) - fd * 5.0, d + side * float(q[1]) + fd * 0.6, d - side * float(q[1]) + fd * 0.6, (q[2] as Color).lightened(0.2))
	b.polygon(Things.oval(easel + side * 8.4 - fd * 1.0, Vector2(4.4, 1.3), fd, 10), Color(0.20, 0.42, 0.26))
	f.body()
	f.arm(-1.0, f.p(14.0, -9.0))
	var dab := 0.5 + 0.5 * sin(t * 2.2 + s)
	var hand := (pal - side * 4.0 - fd * 3.0).lerp(easel + side * 3.0 - fd * 6.0, dab)
	Things.rod(b, hand, hand + fd * 7.0, 1.1, Color(0.50, 0.28, 0.14), 0.4)
	f.arm(1.0, hand)
	f.head(0.12 - dab * 0.12, "beret", Color(0.84, 0.24, 0.46))


# Sitges: a kitesurfer at the sand's edge with his board, the control bar in his
# hands and the kite down on the sand behind him, its tips ruffling in the wind
static func _kitesurfer(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 17.0)
	var flutter := sin(t * 3.2 + s) * 2.4
	var kc := -fd * 25.0 + side * 6.0
	# the canopy: panels between its struts, the fat tube of the leading edge
	var lead := PackedVector2Array()
	var trail := PackedVector2Array()
	for i in range(9):
		var u := float(i) / 4.0 - 1.0
		lead.append(kc + side * (u * 24.0) - fd * ((1.0 - u * u) * 13.0 + absf(u) * flutter * 0.4))
		trail.append(kc + side * (u * 21.0) + fd * (4.0 - (1.0 - u * u) * 7.0 + flutter * 0.25 * u))
	var rim := lead.duplicate()
	for i in range(8, -1, -1):
		rim.append(trail[i])
	for grown: PackedVector2Array in Geometry2D.offset_polygon(rim, 1.0):
		b.polygon(Transform2D(0.0, Vector2(2.0, 3.4)) * grown, Things.SHADE)
	for grown: PackedVector2Array in Geometry2D.offset_polygon(rim, 1.0):
		b.polygon(grown, Form.INK)
	for i in range(8):
		var col := Color(0.99, 0.80, 0.18) if i in [3, 4] else (Color(0.96, 0.28, 0.46) if i % 2 == 0 else Color(0.98, 0.96, 0.93))
		var dark := col.darkened(0.24)
		b.grid(PackedVector2Array([lead[i], lead[i + 1], trail[i], trail[i + 1]]), 2, PackedColorArray([col.lightened(0.06), col.lightened(0.06), dark, dark]))
	var tube: Array = []
	for i in range(9):
		tube.append([lead[i], 2.4 - absf(float(i) - 4.0) * 0.25, Color(0.24, 0.30, 0.42), Color(0.16, 0.20, 0.30)])
	Form.outline(b, tube, 0.8)
	Form.tube(b, tube, 0.26, 0.4)
	var board := -side * 21.0 + fd * 2.0
	Things.turned(b, board, fd, [[-17.0, 4.0], [-9.0, 5.2], [9.0, 5.2], [17.0, 4.0]], Color(0.16, 0.74, 0.78), 0.16)
	b.line(board - fd * 15.0, board + fd * 15.0, Color(0.99, 0.82, 0.22), 2.6)
	for e: float in [-1.0, 1.0]:
		Things.box(b, board + fd * e * 5.6, side, 7.6, 4.0, DARK, 0.6, 0.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.10, 0.66, 0.70), Color(0.78, 0.58, 0.42), Color(0.90, 0.72, 0.38), "short", "none")
	f.shoes(f.skin)
	f.body()
	# the harness
	b.arc(f.p(-1.0), 9.0, fd.angle() + 1.2, fd.angle() + TAU - 1.2, 18, Color(0.14, 0.20, 0.34), 3.4)
	var bar := f.p(18.0, sin(t * 2.1 + s) * 1.8)
	b.line(bar - side * 9.0, trail[0], Color(0.96, 0.97, 0.98, 0.75), 0.8)
	b.line(bar + side * 9.0, trail[8], Color(0.96, 0.97, 0.98, 0.75), 0.8)
	Things.rod(b, bar - side * 11.0, bar + side * 11.0, 2.8, Color(0.96, 0.34, 0.26))
	Things.rod(b, bar - side * 2.4, bar + side * 2.4, 3.4, DARK)
	for e: float in [-1.0, 1.0]:
		f.arm(e, bar + side * e * 6.4 - fd * 0.6)
	f.head(sin(t * 0.8 + s) * 0.2)
	f.glasses(Color(0.12, 0.12, 0.18), sin(t * 0.8 + s) * 0.2)


# Vic: a pagès from the plain selling his own cheese, flat cap and winter coat, a
# wheel of it held out in both hands
static func _farmer(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, fd * 4.0, 18.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.46, 0.36, 0.26), Color(0.82, 0.62, 0.48), Color(0.62, 0.58, 0.54), "short", "none")
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.36, 0.28, 0.20))
	f.body()
	b.arc(f.p(3.0), 6.8, fd.angle() - 1.7, fd.angle() + 1.7, 12, Form.INK, 4.2)
	b.arc(f.p(3.0), 6.8, fd.angle() - 1.7, fd.angle() + 1.7, 12, Color(0.80, 0.24, 0.20), 2.8)
	var cheese := f.p(21.0 + maxf(0.0, sin(t * 1.6 + s)) * 2.5)
	Things.plate(b, cheese, 10.6, Color(0.90, 0.64, 0.24), Color(0.99, 0.87, 0.52), 2.0)
	# a wedge cut out of it, so you can see it is a good one
	var a0 := fd.angle() - 0.35
	b.polygon(PackedVector2Array([cheese, cheese + Vector2.from_angle(a0) * 11.6, cheese + Vector2.from_angle(a0 + 0.36) * 12.0, cheese + Vector2.from_angle(a0 + 0.72) * 11.6]), Form.INK)
	b.polygon(PackedVector2Array([cheese + fd * 1.6, cheese + Vector2.from_angle(a0 + 0.12) * 10.4, cheese + Vector2.from_angle(a0 + 0.6) * 10.4]), Color(0.72, 0.50, 0.20))
	for q: Vector2 in [Vector2(-4.0, 3.4), Vector2(-3.0, -4.4), Vector2(1.4, 6.0), Vector2(1.0, -6.4)]:
		b.circle(cheese + fd * q.x + side * q.y, 1.3, Color(0.88, 0.68, 0.32))
	f.arm(1.0, cheese + side * 9.6 - fd * 3.4)
	f.arm(-1.0, cheese - side * 9.6 - fd * 3.4)
	f.head(0.0, "flatcap", Color(0.40, 0.44, 0.40))


# Els Encants: a flea-market haggler leaning over an open crate of finds, one hand
# gesturing a price, the other on the rim
static func _haggler(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, fd * 5.0, 19.0)
	var crate := fd * 20.0
	Things.box(b, crate, side, 34.0, 19.0, WOOD.darkened(0.42), 0.6)
	# a brass lamp, a clock, a teapot and a book
	Things.box(b, crate - side * 11.0, (side + fd * 0.2).normalized(), 7.0, 11.0, Color(0.72, 0.18, 0.22), 0.9, 0.0)
	b.line(crate - side * 13.6 - fd * 4.0, crate - side * 12.0 + fd * 5.0, Color(0.98, 0.82, 0.34), 1.0)
	var clock := crate - side * 1.6 + fd * 2.0
	Things.plate(b, clock, 5.8, Color(0.94, 0.72, 0.28), Color(0.98, 0.97, 0.92), 1.4)
	b.line(clock, clock + Vector2.from_angle(t * 0.6 + s) * 3.4, Form.INK, 0.8)
	b.line(clock, clock + Vector2.from_angle(t * 0.05 + 2.0) * 2.4, Form.INK, 1.1)
	Things.ball(b, crate + side * 9.0 - fd * 1.0, 4.8, Color(0.24, 0.52, 0.72), 0.3)
	Things.rod(b, crate + side * 12.8 + fd * 1.0, crate + side * 15.0 + fd * 4.0, 1.8, Color(0.24, 0.52, 0.72))
	b.circle(crate + side * 9.0 - fd * 1.0, 1.4, Color(0.98, 0.82, 0.34))
	for e: float in [-1.0, 1.0]:
		Things.box(b, crate + fd * e * 9.6, side, 35.0, 2.6, WOOD, 0.7, 0.0)
		Things.box(b, crate + side * e * 17.0, fd, 19.0, 2.6, WOOD, 0.7, 0.0)
	var f := Fig.new(b, c, -fd * 1.5, fd, Color(0.84, 0.76, 0.56), Color(0.82, 0.64, 0.50), Color(0.34, 0.21, 0.13), "short", "none")
	f.shoes(Color(0.42, 0.28, 0.18))
	f.body()
	# a waistcoat over the shirt
	for e: float in [-1.0, 1.0]:
		Things.card(b, PackedVector2Array([f.p(-8.4, e * 0.6), f.p(-6.6, e * 8.0), f.p(5.6, e * 8.6), f.p(8.0, e * 3.4)]), Color(0.58, 0.34, 0.20), 0.6)
	var bob := sin(t * 4.0 + s) * 2.0
	f.arm(-1.0, f.p(13.0 + bob, -15.0))
	f.arm(1.0, crate - fd * 9.0 + side * 9.0)
	f.head(sin(t * 2.0 + s) * 0.14)
	f.glasses(Color(0.30, 0.22, 0.16), sin(t * 2.0 + s) * 0.14, true)


# Camí de Ronda: a snorkeler on a boulder overlooking the cove, wetsuit on, mask
# pushed up on his forehead, yellow fins wiggling
static func _snorkeler(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var fin := Color(0.99, 0.78, 0.12)
	_shadow(b, c, Vector2.ZERO, 22.0)
	# the boulder, with its worn top and a crack or two
	var rock := PackedVector2Array()
	for k in range(11):
		rock.append(-fd * 3.0 + Vector2.from_angle(float(k) / 11.0 * TAU) * (18.0 + 2.6 * sin(float(k) * 2.3)))
	Things.card(b, rock, Color(0.66, 0.60, 0.52), 1.0)
	b.polygon(Transform2D(0.0, Vector2(-1.6, -2.4)) * (Transform2D().scaled(Vector2(0.78, 0.78)) * rock), Color(0.76, 0.70, 0.62))
	b.line(rock[3] * 0.9, rock[4] * 0.45, Color(0.48, 0.42, 0.36), 1.0)
	b.line(rock[8] * 0.95, rock[8] * 0.6 + side * 3.0, Color(0.48, 0.42, 0.36), 1.0)
	var suit := Color(0.18, 0.28, 0.44)
	var f := Fig.new(b, c, -fd * 4.0, fd, suit, Color(0.84, 0.64, 0.50), Color(0.27, 0.18, 0.12), "short", "none")
	f.shirt = suit
	f.cuff = Fig.COAT_CUFF
	for e: float in [-1.0, 1.0]:
		var wig := sin(t * 3.0 + s + e * 0.9) * 0.12
		var d := fd.rotated(-e * 0.16 + wig)
		var heel := f.p(17.0, e * 6.4)
		f.leg(f.p(2.0, e * 5.0), heel, suit, suit)
		Things.card(b, PackedVector2Array([heel - d.orthogonal() * 3.0, heel + d * 14.0 - d.orthogonal() * 6.0, heel + d * 15.6, heel + d * 14.0 + d.orthogonal() * 6.0, heel + d.orthogonal() * 3.0]), fin, 0.9)
		for g: float in [-0.5, 0.5]:
			b.line(heel + d * 3.0 + d.orthogonal() * g * 4.0, heel + d * 13.0 + d.orthogonal() * g * 8.0, Color(0.86, 0.56, 0.08), 0.9)
		Things.ball(b, heel + d * 1.0, 3.0, Color(0.14, 0.70, 0.68), 0.2)
	f.body()
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-7.6, e * 7.8), f.p(7.0, e * 8.6), Color(0.14, 0.76, 0.74), 2.0)
	f.arm(-1.0, f.p(7.0, -16.0), 2.0)
	f.arm(1.0, f.p(7.0, 16.0), 2.0)
	f.head(0.0, "mask", Color(0.62, 0.92, 0.98), Color(0.98, 0.42, 0.20))
	var tube := Form.smooth([[f.p(7.0, 8.6), 1.3, Color(1.0, 0.50, 0.18), Color(0.86, 0.36, 0.10)], [f.p(0.0, 10.4), 1.3, Color(1.0, 0.50, 0.18), Color(0.86, 0.36, 0.10)], [f.p(-9.0, 9.0), 1.3, Color(1.0, 0.50, 0.18), Color(0.86, 0.36, 0.10)]], 3)
	Form.outline(b, tube, 0.7)
	Form.tube(b, tube)
	Things.ball(b, f.p(-9.6, 9.0), 1.7, fin, 0.2, 0.6)


# Tarragona: a Roman-festival re-enactor in a bronze helmet and a red cloak, with a
# wooden sword and a round shield
static func _gladiator(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var bronze := Color(0.90, 0.66, 0.28)
	var red := Color(0.80, 0.16, 0.16)
	_shadow(b, c, Vector2.ZERO, 19.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.92, 0.86, 0.74), Color(0.86, 0.66, 0.50), Color(0.26, 0.18, 0.11), "short", "none")
	f.shoes(Color(0.60, 0.36, 0.20))
	# the cloak off his shoulders, lifting a little
	var lift := sin(t * 1.4 + s) * 1.6
	var cloak := PackedVector2Array([f.p(2.0, -11.0), f.p(-9.0, -13.0 - lift), f.p(-19.0 - lift, -9.0), f.p(-17.0, -3.0), f.p(-20.5 - lift, 2.0), f.p(-17.0, 6.0), f.p(-18.0, 11.0), f.p(-8.0, 13.0 + lift), f.p(2.0, 11.0)])
	Things.card(b, cloak, red, 0.9)
	for k: float in [-6.0, 0.0, 6.0]:
		b.line(f.p(-6.0, k * 0.7), f.p(-16.0, k), red.darkened(0.3), 1.0)
	f.body()
	# the breastplate: moulded, with a strap at each shoulder
	b.polygon(Things.oval(f.p(1.0), Vector2(8.4, 9.6), fd, 18), Form.INK)
	Form.lump(b, f.p(1.0), Vector2(7.6, 8.8), fd, bronze, bronze.darkened(0.2), 0.34, 0.44)
	for e: float in [-1.0, 1.0]:
		b.circle(f.p(3.0, e * 7.0), 1.4, bronze.lightened(0.4))
	var swing := sin(t * 2.4 + s) * 0.35
	var grip := f.p(14.0, -13.0)
	var d := fd.rotated(swing)
	Things.rod(b, grip - d * 5.0, grip + d * 2.0, 2.4, Color(0.44, 0.26, 0.14))
	Things.card(b, PackedVector2Array([grip + d * 2.0 - d.orthogonal() * 2.4, grip + d * 18.0 - d.orthogonal() * 2.4, grip + d * 23.0, grip + d * 18.0 + d.orthogonal() * 2.4, grip + d * 2.0 + d.orthogonal() * 2.4]), Color(0.86, 0.66, 0.40), 0.8)
	b.line(grip + d * 3.0, grip + d * 19.0, Color(0.64, 0.44, 0.24), 0.9)
	Things.rod(b, grip + d * 1.6 - d.orthogonal() * 4.4, grip + d * 1.6 + d.orthogonal() * 4.4, 2.2, Color(0.60, 0.38, 0.20))
	f.arm(-1.0, grip - d * 1.4)
	f.arm(1.0, f.p(11.0, 14.0))
	var sh := f.p(13.0, 17.0)
	Things.plate(b, sh, 11.0, bronze, red, 2.4)
	for k in range(8):
		b.line(sh + Vector2.from_angle(float(k) * PI / 4.0) * 3.0, sh + Vector2.from_angle(float(k) * PI / 4.0) * 7.6, Color(0.99, 0.80, 0.34), 1.1)
	Things.ball(b, sh, 3.0, bronze, 0.4)
	# the helmet, and the crest along it
	f.head(0.0)
	Fig._dome(b, f.p(4.4), Vector2(9.0, 8.6), fd, bronze, 0.4)
	b.polygon(Things.oval(f.p(12.4), Vector2(2.0, 5.0), fd, 12), bronze.darkened(0.3))
	var crest: Array = Form.smooth([[f.p(12.0), 1.6, red.lightened(0.1), red], [f.p(4.0), 2.9, red.lightened(0.1), red], [f.p(-6.0), 3.2, red.lightened(0.1), red], [f.p(-9.6), 1.6, red.lightened(0.1), red]], 3)
	Form.outline(b, crest, 0.8)
	Form.tube(b, crest, 0.16, 0.36)
	for k in range(7):
		b.line(f.p(10.0 - float(k) * 2.8, -2.2), f.p(9.0 - float(k) * 2.8, 2.2), red.darkened(0.34), 0.7)


# Girona: a Temps de Flors florist in a yellow slicker with an armful of blooms
static func _florist(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, fd * 4.0, 18.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.98, 0.78, 0.16), Color(0.84, 0.65, 0.50), Color(0.32, 0.20, 0.14), "bun", "none")
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.24, 0.46, 0.32))
	f.body()
	b.polygon(Things.bar(f.p(5.4), side, 13.0, 8.0), Color(0.24, 0.52, 0.34))
	var bouquet := f.p(22.0, sin(t * 2.0 + s) * 1.6)
	# the stems in their paper, then leaves, then the flowers over them
	Things.card(b, PackedVector2Array([bouquet - fd * 13.0 - side * 2.4, bouquet + fd * 2.0 - side * 9.0, bouquet + fd * 2.0 + side * 9.0, bouquet - fd * 13.0 + side * 2.4]), Color(0.96, 0.92, 0.82))
	for k in range(9):
		var d := Vector2.from_angle(float(k) / 9.0 * TAU)
		Form.lock(b, bouquet + d * 5.0, d, 8.0, 5.0, Color(0.26, 0.56, 0.32) if k % 2 == 0 else Color(0.36, 0.66, 0.36), 1.0)
	f.arm(1.0, bouquet + side * 6.0 - fd * 6.0)
	f.arm(-1.0, bouquet - side * 6.0 - fd * 6.0)
	var blooms: Array[Color] = [Color(0.96, 0.28, 0.48), Color(0.99, 0.82, 0.22), Color(0.66, 0.40, 0.88), Color(0.99, 0.97, 0.92), Color(0.98, 0.50, 0.26)]
	for k in range(7):
		var at := bouquet + (Vector2.from_angle(float(k) * TAU / 6.0 + 0.3) * 6.6 if k < 6 else Vector2.ZERO)
		_flower(b, at, 3.9, blooms[k % 5], float(k))
	f.head(0.0)


# Rambla del Poblenou: an horchatero in his striped apron, serving a cold glass
static func _horchatero(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	var green := Color(0.14, 0.60, 0.44)
	_shadow(b, c, Vector2.ZERO, 16.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.96, 0.95, 0.90), Color(0.86, 0.68, 0.54), Color(0.26, 0.19, 0.15), "short", "cap", green)
	f.shoes(Color(0.36, 0.30, 0.26))
	f.body()
	for k in range(5):
		var x := float(k) * 3.0 - 6.0
		b.quad(f.p(0.6, x - 1.5), f.p(0.6, x + 1.5), f.p(9.4 - absf(x) * 0.2, x + 1.5), f.p(9.4 - absf(x) * 0.2, x - 1.5), green if k % 2 == 0 else Color(0.97, 0.97, 0.94))
	# a tray on one hand with the jug, a full glass offered in the other
	var tray := f.p(15.0, -15.0)
	f.arm(-1.0, tray + side * 4.0 - fd * 4.0)
	Things.plate(b, tray, 9.8, STEEL, Color(0.88, 0.90, 0.94), 1.4)
	Things.tub(b, tray + fd * 1.6 - side * 2.0, 4.8, Color(0.82, 0.90, 0.96), Color(0.98, 0.95, 0.85), 1.0)
	Things.turned(b, tray - fd * 4.6 + side * 2.4, (side - fd * 0.3).normalized(), [[-5.0, 1.2], [5.0, 1.2]], Color(0.90, 0.64, 0.32))
	var glass := f.p(17.0 + maxf(0.0, sin(t * 1.6 + s)) * 3.0, 9.0)
	f.arm(1.0, glass)
	Things.tub(b, glass + fd * 3.4, 5.0, Color(0.88, 0.95, 1.0), Color(0.99, 0.96, 0.87), 1.1)
	Things.rod(b, glass + fd * 3.8, glass + fd * 10.0 + side * 3.4, 1.3, Color(0.94, 0.30, 0.34), 0.5)
	b.circle(glass + fd * 3.0 - Vector2(1.2, 1.4), 1.1, Color(1, 1, 1, 0.9))
	f.head(0.0)


# Les Tres Xemeneies: a muralist shaking up her spray can, the colours of the wall
# all over her hoodie
static func _muralist(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var cans := -side * 21.0 + fd * 6.0
	for k in range(4):
		var at := cans + side * float(k % 2) * 7.4 + fd * (float(k / 2) * 7.4 - 4.0)
		b.circle(at + Vector2(1.0, 1.6), 3.8, Things.SHADE)
		Things.ball(b, at, 3.4, STEEL, 0.3)
		Things.ball(b, at, 2.2, BALLOONS[[0, 2, 4, 6][k]], 0.3, 0.4)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.34, 0.37, 0.48), Color(0.82, 0.64, 0.50), Color(0.24, 0.17, 0.16), "short", "cap", Color(0.94, 0.24, 0.54))
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.95, 0.95, 0.96))
	f.body()
	for q: Array in [[Vector2(-6.0, -5.0), 2.0, 1], [Vector2(-7.0, 2.0), 1.4, 2], [Vector2(-3.0, 9.0), 1.8, 4], [Vector2(2.0, -10.0), 1.5, 6], [Vector2(-1.0, 10.8), 1.0, 0], [Vector2(-5.0, -8.0), 0.9, 2]]:
		b.circle(f.p((q[0] as Vector2).x, (q[0] as Vector2).y), q[1], BALLOONS[q[2]])
	var shake := sin(t * 14.0 + s) * 2.0 if fmod(t + s, 3.0) < 1.6 else 0.0
	var hand := f.p(15.0, 9.0) + fd * shake
	var ax := (fd + side * 0.3).normalized()
	Things.turned(b, hand + ax * 2.0, ax, [[-5.0, 3.2], [5.0, 3.2], [6.4, 2.0]], Color(0.12, 0.74, 0.72), 0.34)
	b.line(hand + ax * -1.0 - ax.orthogonal() * 3.0, hand + ax * -1.0 + ax.orthogonal() * 3.0, Color(0.98, 0.98, 0.96), 2.0)
	Things.ball(b, hand + ax * 9.4, 1.6, Color(0.98, 0.98, 0.96), 0.2, 0.6)
	if shake == 0.0:
		for k in range(7):
			var ph := fmod(t * 2.0 + float(k) * 0.143, 1.0)
			b.circle(hand + ax * (12.0 + ph * 14.0) + ax.orthogonal() * sin(float(k) * 2.7) * ph * 6.0, 1.4 + ph * 2.4, Color(0.12, 0.74, 0.72, 0.42 * (1.0 - ph)))
	f.arm(1.0, hand)
	f.arm(-1.0, f.p(12.0, -8.0))
	f.head(0.1)


# Fira de Santa Llúcia: a caroler in a red barretina, singing out of his book
static func _caroler(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var f := Fig.new(b, c, Vector2.ZERO, fd, Color(0.18, 0.48, 0.32), Color(0.88, 0.72, 0.58), Color(0.38, 0.25, 0.17), "short", "none")
	f.scarf = Color(0.98, 0.80, 0.26)
	f.cuff = Fig.COAT_CUFF
	f.shoes(Color(0.34, 0.26, 0.22))
	f.body()
	var book := f.p(20.0, sin(t * 2.0 + s) * 1.4)
	Things.box(b, book, side, 19.0, 12.0, Color(0.70, 0.16, 0.20), 0.8, 0.0)
	for e: float in [-1.0, 1.0]:
		Things.box(b, book + side * e * 4.5, side, 8.4, 10.0, Color(0.99, 0.96, 0.88), 0.4, 0.0)
		for k in range(3):
			var q := book + side * e * 4.5 + fd * (float(k) * 2.8 - 2.8)
			b.line(q - side * 3.0, q + side * 3.0, Color(0.40, 0.38, 0.40), 0.5)
			b.circle(q + side * (float(k) * 1.8 - 1.8) * e + fd * 0.5, 0.7, Form.INK)
		f.arm(e, book + side * e * 8.6 - fd * 3.4)
	f.head(sin(t * 2.0 + s) * 0.10, "barretina", Color(0.88, 0.16, 0.18), Color(0.16, 0.14, 0.16))
	# the notes going up as he sings
	for k in range(2):
		var ph := fmod(t * 0.45 + float(k) * 0.5 + s, 1.0)
		var n := f.p(28.0 + ph * 12.0, 10.0 - float(k) * 20.0 + sin(ph * 7.0) * 3.0)
		var ink := Color(0.99, 0.84, 0.34, sin(ph * PI))
		b.line(n + Vector2(1.5, 0.0), n + Vector2(1.5, -7.0), ink, 1.0)
		b.line(n + Vector2(1.5, -7.0), n + Vector2(4.6, -5.4), ink, 1.3)
		b.polygon(Things.oval(n, Vector2(2.2, 1.6), Vector2(0.94, -0.34), 10), ink)


# Santa Coloma: a neighbourhood barber in his white coat, scissors snipping, the
# comb in his other hand
static func _barber(b: ShapeBatch, c: Node2D, fd: Vector2, t: float, s: float) -> void:
	var side := fd.orthogonal()
	_shadow(b, c, Vector2.ZERO, 16.0)
	var white := Color(0.95, 0.96, 0.98)
	var f := Fig.new(b, c, Vector2.ZERO, fd, white, Color(0.84, 0.64, 0.48), Color(0.24, 0.17, 0.13), "short", "none")
	f.shirt = white
	f.cuff = 0.55
	f.shoes(Color(0.26, 0.24, 0.26))
	f.body()
	for e: float in [-1.0, 1.0]:
		b.line(f.p(-7.4, e * 9.6), f.p(6.6, e * 10.4), Color(0.88, 0.22, 0.24) if e > 0.0 else Color(0.20, 0.42, 0.82), 1.8)
	# the towel over his shoulder
	Things.card(b, PackedVector2Array([f.p(-10.0, 3.6), f.p(-10.6, 8.6), f.p(9.0, 9.0), f.p(9.6, 4.0)]), Color(0.42, 0.74, 0.86))
	b.line(f.p(-8.0, 3.8), f.p(-8.4, 8.4), Color(0.98, 0.98, 0.98), 1.2)
	b.line(f.p(7.0, 4.2), f.p(6.6, 8.8), Color(0.98, 0.98, 0.98), 1.2)
	var comb := f.p(15.0, -10.0)
	Things.box(b, comb + fd * 4.0, (side + fd * 0.2).normalized(), 17.0, 2.6, Color(0.20, 0.42, 0.82), 0.5, 0.0)
	for k in range(7):
		var q := comb + fd * 4.0 + (side + fd * 0.2).normalized() * (float(k) * 2.4 - 7.2)
		b.line(q + fd * 1.4, q + fd * 4.6, Color(0.14, 0.30, 0.62), 0.9)
	f.arm(-1.0, comb)
	var snip := 0.08 + 0.34 * absf(sin(t * 4.5 + s))
	var hand := f.p(14.0, 9.0 + sin(t * 1.5 + s) * 1.8)
	var pin := hand + fd * 6.0
	for e: float in [-1.0, 1.0]:
		var d := fd.rotated(e * snip)
		b.arc(pin - d * 6.6, 2.4, 0.0, TAU, 11, Form.INK, 2.4)
		b.arc(pin - d * 6.6, 2.4, 0.0, TAU, 11, Color(0.94, 0.70, 0.26), 1.2)
		Things.card(b, PackedVector2Array([pin - d.orthogonal() * 1.2 - d * 3.0, pin + d * 11.0, pin + d.orthogonal() * 1.2 - d * 3.0]), Color(0.88, 0.91, 0.95), 0.6)
	b.circle(pin, 1.0, Color(0.40, 0.42, 0.46))
	f.arm(1.0, hand - fd * 1.0)
	f.head(0.0)
	b.line(f.p(12.6, -2.6), f.p(12.6, 2.6), Color(0.24, 0.17, 0.13), 1.8)


# --- small things several of them have -------------------------------------------------

static func _hat_of_coins(b: ShapeBatch, at: Vector2) -> void:
	Things.plate(b, at, 9.4, Color(0.25, 0.23, 0.26), Color(0.32, 0.29, 0.32), 1.0)
	Things.tub(b, at, 6.0, Color(0.34, 0.31, 0.34), Color(0.16, 0.13, 0.14), 1.2)
	for q: Array in [[Vector2(1.6, -1.2), Color(0.98, 0.84, 0.38)], [Vector2(-1.8, 0.8), Color(0.86, 0.87, 0.90)], [Vector2(0.8, 2.0), Color(0.98, 0.84, 0.38)]]:
		b.circle(at + (q[0] as Vector2) + Vector2(0.3, 0.4), 1.6, Form.INK)
		b.circle(at + (q[0] as Vector2), 1.4, q[1])


static func _phone(b: ShapeBatch, f: Fig, at: Vector2, t: float) -> void:
	Things.box(b, at, f.side, 7.4, 12.0, Color(0.14, 0.14, 0.18), 0.6, 0.0)
	Things.box(b, at + f.fd * 0.4, f.side, 5.6, 9.4, Color(0.62, 0.86, 0.99).lightened(0.2 * maxf(0.0, sin(t * 3.0))), 0.2, 0.0)
	for k in range(3):
		b.line(at + f.fd * (float(k) * 2.4 - 2.4) - f.side * 1.8, at + f.fd * (float(k) * 2.4 - 2.4) + f.side * (1.8 - float(k % 2) * 1.4), Color(0.22, 0.44, 0.70), 0.7)


# a wicker basket: the weave round its rim
static func _basket(b: ShapeBatch, at: Vector2, r: float) -> void:
	Things.tub(b, at, r, Color(0.80, 0.58, 0.32), Color(0.36, 0.24, 0.13), 2.8)
	for k in range(18):
		var a := float(k) / 18.0 * TAU
		var d := Vector2.from_angle(a)
		b.line(at + d * (r - 2.6), at + d.rotated(0.14) * (r - 0.2), Color(0.52, 0.34, 0.17), 0.9)


static func _mushroom(b: ShapeBatch, at: Vector2, r: float, cap: Color) -> void:
	b.circle(at + Vector2(r * 0.5, r * 0.8), r * 0.62 + 0.6, Form.INK)
	b.circle(at + Vector2(r * 0.5, r * 0.8), r * 0.62, Color(0.95, 0.89, 0.76))
	Things.ball(b, at, r, cap, 0.3, 0.7)
	b.arc(at, r * 0.72, 0.4, 2.0, 7, cap.darkened(0.3), 0.6)


static func _chestnut(b: ShapeBatch, at: Vector2, r: float) -> void:
	Things.ball(b, at, r, Color(0.52, 0.25, 0.12), 0.34, 0.6)
	b.line(at - Vector2(r * 0.4, 0.0), at + Vector2(r * 0.4, 0.2), Color(0.98, 0.82, 0.52), 0.8)


static func _bubble(b: ShapeBatch, at: Vector2, r: float, a: float, t: float) -> void:
	b.circle(at, r, Color(0.80, 0.94, 1.0, 0.13 * a))
	b.arc(at, r, 0.0, TAU, 29, Color(0.92, 0.98, 1.0, 0.85 * a), 1.0)
	b.arc(at, r * 0.88, -2.7 + sin(t) * 0.2, -1.3, 10, Color(1.0, 0.66, 0.92, a), r * 0.11)
	b.arc(at, r * 0.88, 0.3, 1.5 + sin(t * 1.3) * 0.2, 10, Color(0.52, 1.0, 0.82, a), r * 0.09)
	b.arc(at, r * 0.88, 2.0, 2.8, 8, Color(1.0, 0.90, 0.46, 0.8 * a), r * 0.07)
	b.polygon(Things.oval(at + Form.LIGHT * r * 0.56, Vector2(r * 0.10, r * 0.22), Form.LIGHT, 9), Color(1, 1, 1, a))


static func _flower(b: ShapeBatch, at: Vector2, r: float, col: Color, turn: float) -> void:
	for k in range(5):
		b.circle(at + Vector2.from_angle(float(k) * 1.257 + turn) * r * 0.62, r * 0.50 + 0.6, Form.INK)
	for k in range(5):
		var d := Vector2.from_angle(float(k) * 1.257 + turn)
		Form.lump(b, at + d * r * 0.62, Vector2(r, r) * 0.50, d, col, col.darkened(0.18), 0.12, 0.26)
	b.circle(at, r * 0.32, Color(0.99, 0.84, 0.30) if col.g < 0.8 else Color(0.90, 0.48, 0.16))
