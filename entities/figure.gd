extends RefCounted

# One person at work, seen from above, put together from the same rounded and
# inked parts as everybody on the walk (entities/form.gd,
# entities/human_appearance.gd), to work beside what they hold (entities/things.gd). The
# dare-givers are made of these (entities/challenger_cast.gd).
#
# Call the parts from the ground up: shoes or legs, body, arms, what is held,
# head. Hands are at the chest, so a head and its hat go over them; only what
# is really held up over a head (a balloon, an umbrella) is drawn after it.
# Drawing only, all of it into the caller's one batch.

const Form := preload("res://entities/form.gd")
const HumanLook := preload("res://entities/human_appearance.gd")

const HEAD_R := 8.0
const HEAD_FWD := 5.0
const HALF := Vector2(10.5, 13.5)   # the shoulders: deep, wide
const ARM_W := 5.2
const SKIN_CUFF := 0.12             # a short sleeve stops just past the elbow
const COAT_CUFF := 0.80             # a long one at the wrist
# headwear that is part of who they are, kept on whatever the weather
const OWN_HATS := ["sunhat"]

var b: ShapeBatch
var at := Vector2.ZERO
var fd := Vector2.RIGHT
var side := Vector2.UP
var shirt := Color.WHITE
var skin := Color.WHITE
var hair := Color.BLACK
var style := "short"
var headwear := "none"
var headwear_col := Color.BLACK
var coat := false
var scarf := Color(0, 0, 0, 0)
var cuff := SKIN_CUFF


func _init(batch: ShapeBatch, node: Node, where: Vector2, facing: Vector2, shirt_col: Color, skin_col: Color,
		hair_col: Color, hair_style: String, hat := "none", hat_col := Color.BLACK) -> void:
	b = batch
	at = where
	fd = facing
	side = facing.orthogonal()
	skin = skin_col
	hair = hair_col
	style = hair_style
	var env: Array = HumanLook.env(node)
	var dress: Dictionary = HumanLook.outfit(String(env[0]), String(env[1]), bool(env[2]), 5, shirt_col, hat, hat_col, "none")
	shirt = dress["shirt"]
	coat = bool(dress["coat"])
	scarf = dress["scarf"]
	headwear = hat if hat in OWN_HATS else String(dress["headwear"])
	headwear_col = hat_col if hat in OWN_HATS else dress["headwear_col"]
	if coat:
		cuff = COAT_CUFF


# a spot `f` ahead of them and `s` to their side
func p(f: float, s := 0.0) -> Vector2:
	return at + fd * f + side * s


# --- the person ------------------------------------------------------------------------

func shoes(col: Color, apart := 6.0, f := 9.0) -> void:
	for e: float in [-1.0, 1.0]:
		shoe(p(f, e * apart), col)


func shoe(where: Vector2, col: Color, facing := Vector2.ZERO) -> void:
	HumanLook._draw_shoe(b, where, fd if facing == Vector2.ZERO else facing, 5.6, 3.6, col)


# a leg from the hip to its shoe
func leg(hip: Vector2, foot: Vector2, col: Color, shoe_col: Color, w := 3.5) -> void:
	var to := (foot - hip).normalized()
	shoe(foot + to * 1.5, shoe_col, to)
	# put down by the foot; how long it is, to the pixel, so a stride is a
	# handful of drawings (the hip is under the body)
	var l := roundf(hip.distance_to(foot))
	b.rigid(hash(["figure leg", l, col, w]), foot, to, _build_leg.bind(l, col, w), true, Form.THIN_TURNS)


static func _build_leg(on: ShapeBatch, to: Vector2, l: float, col: Color, w: float) -> void:
	var dark := col.darkened(0.08)
	var rows := [[-to * l, w, col, dark], [-to * l * 0.45, w * 0.94, col, dark], [-to * 1.5, w * 0.78, col, dark]]
	Form.outline(on, rows, 0.8)
	Form.tube(on, rows, 0.12, 0.38)
	on.line(-to * 2.2 - to.orthogonal() * w * 0.7, -to * 2.2 + to.orthogonal() * w * 0.7, col.darkened(0.3), 0.8)


# legs out in front of somebody sitting; `tap` lifts one toe
func sit(legs: Color, shoe_col: Color, tap := 0.0) -> void:
	for e: float in [-1.0, 1.0]:
		leg(p(2.0, e * 5.0), p(17.0 + (tap if e > 0.0 else 0.0), e * 6.4), legs, shoe_col)


func body(half := HALF) -> void:
	if style == "long" and headwear != "hood":
		HumanLook.draw_hair_fall(b, p(HEAD_FWD), fd, HEAD_R, hair)
	HumanLook.draw_torso(b, at, fd, half, shirt, coat, scarf)


# one arm, `s` its side (1 or -1), to a hand at `to`; the elbow bows out
func arm(s: float, to: Vector2, bow := 3.0, w := ARM_W) -> void:
	var from := p(3.5, s * 9.8)
	var along := (to - from).normalized()
	var bend := bow if along.orthogonal().dot(side * s) >= 0.0 else -bow
	# put down by the hand, which may hold something, and kept by its length
	var l := roundf(from.distance_to(to))
	b.rigid(hash(["figure arm", l, bend, w, shirt, skin, cuff]), to, along if along != Vector2.ZERO else fd,
		_build_arm.bind(l, bend, w, shirt, skin, cuff), true, Form.THIN_TURNS)


static func _build_arm(on: ShapeBatch, along: Vector2, l: float, bend: float, w: float, sleeve: Color, hand: Color, to_cuff: float) -> void:
	HumanLook._draw_arm(on, -along * l, -along * l * 0.52 + along.orthogonal() * bend, Vector2.ZERO, w, sleeve, hand, to_cuff)


func head(turn := 0.0, hat := "", hat_col := Color.BLACK, trim := Color.WHITE) -> void:
	var look := fd.rotated(turn)
	var hc := p(HEAD_FWD)
	HumanLook.draw_head(b, hc, look, HEAD_R, skin, hair, style, "none" if hat != "" else headwear, headwear_col)
	if hat != "":
		b.rigid(hash(["hat", hat, hat_col, trim]), hc, look, _build_hat.bind(hat, HEAD_R, hat_col, trim))


# sunglasses over the brow, or clear ones as rings
func glasses(col: Color, turn := 0.0, clear := false) -> void:
	var look := fd.rotated(turn)
	var hc := p(HEAD_FWD) + look * HEAD_R * 0.68
	var sd := look.orthogonal()
	b.line(hc - sd * 5.6, hc + sd * 5.6, col, 1.0)
	for e: float in [-1.0, 1.0]:
		if clear:
			b.arc(hc + sd * e * 3.0, 2.0, 0.0, TAU, 11, col, 0.9)
			continue
		Form.lump(b, hc + sd * e * 3.0, Vector2(1.9, 2.4), look, col, col, 0.3, 0.3)


static func _dome(b: ShapeBatch, c: Vector2, half: Vector2, fwd: Vector2, col: Color, gloss := 0.16) -> void:
	b.polygon(HumanLook._disc_points(c, half + Vector2(0.8, 0.8), fwd), Form.INK)
	Form.lump(b, c, half, fwd, col, col.darkened(0.10), gloss, 0.42)


static func _build_hat(b: ShapeBatch, look: Vector2, kind: String, r: float, col: Color, trim: Color) -> void:
	var sd := look.orthogonal()
	match kind:
		"hardhat":
			# the brim all round, the dome on it and its three ridges
			_dome(b, look * r * 0.10, Vector2(r * 1.30, r * 1.10), look, col.darkened(0.08))
			b.circle(Vector2(0.4, 0.6), r * 0.98, col.darkened(0.34))
			Form.lump(b, Vector2.ZERO, Vector2(r * 0.96, r * 0.92), look, col, col.darkened(0.06), 0.34, 0.36)
			for k: float in [-0.42, 0.0, 0.42]:
				var w := 1.0 if k != 0.0 else 1.8
				b.line(sd * r * k - look * r * 0.62, sd * r * k + look * r * 0.66, col.darkened(0.26), w + 0.9)
				b.line(sd * r * k - look * r * 0.62, sd * r * k + look * r * 0.66, col.lightened(0.24), w)
		"helmet":
			# foam and shell, with the vents running back
			_dome(b, -look * r * 0.06, Vector2(r * 1.16, r * 1.02), look, col, 0.34)
			for k: float in [-0.5, 0.0, 0.5]:
				for q: float in [-0.52, 0.12]:
					var v := look * r * q + sd * r * k * (1.0 - absf(q) * 0.3)
					b.polygon(HumanLook._disc_points(v, Vector2(r * 0.26, r * 0.10), look, 10), trim)
		"toque":
			# a chef's hat: the band, and the puffs gathered over it
			_dome(b, look * r * 0.05, Vector2(r * 1.02, r * 1.02), look, col.darkened(0.08))
			var puffs: Array[Vector2] = []
			for k in range(7):
				puffs.append(Vector2.from_angle(float(k) / 7.0 * TAU + look.angle()) * r * 0.62 - look * r * 0.12)
			for q: Vector2 in puffs:
				b.circle(q, r * 0.50 + 0.8, Form.INK)
			for q: Vector2 in puffs:
				Form.lump(b, q, Vector2(r, r) * 0.50, look, col, col.darkened(0.06), 0.10, 0.30)
			Form.lump(b, -look * r * 0.12, Vector2(r, r) * 0.52, look, col, col.darkened(0.12), 0.12, 0.24)
		"baker":
			# a flat round cap, soft on top
			_dome(b, -look * r * 0.10, Vector2(r * 1.04, r * 1.04), look, col.darkened(0.10))
			Form.lump(b, -look * r * 0.14, Vector2(r, r) * 0.80, look, col, col.darkened(0.04), 0.12, 0.26)
			for k in range(6):
				var d := Vector2.from_angle(float(k) / 6.0 * TAU + look.angle() + 0.3)
				b.line(-look * r * 0.14 + d * r * 0.34, -look * r * 0.14 + d * r * 0.76, col.darkened(0.16), 0.6)
		"beret":
			# pulled down to one side, with its little stalk
			_dome(b, -look * r * 0.18 + sd * r * 0.22, Vector2(r * 1.08, r * 1.16), look, col, 0.20)
			var c := -look * r * 0.22 + sd * r * 0.26
			b.arc(c, r * 0.74, 0.0, TAU, 20, col.darkened(0.2), 0.6)
			b.circle(c, r * 0.15, col.darkened(0.45))
		"flatcap":
			_dome(b, look * r * 0.72, Vector2(r * 0.52, r * 0.80), look, col.darkened(0.22))
			_dome(b, -look * r * 0.10, Vector2(r * 1.10, r * 1.06), look, col)
			for k: float in [-0.36, 0.0, 0.36]:
				b.line(-look * r * 0.96 + sd * r * k * 0.8, look * r * 0.78 + sd * r * k * 1.3, col.darkened(0.24), 0.6)
			b.circle(-look * r * 0.10, r * 0.12, col.darkened(0.36))
		"pilot":
			# the peak, the dark band and the white crown over it
			_dome(b, look * r * 0.92, Vector2(r * 0.46, r * 0.74), look, Color(0.08, 0.08, 0.11), 0.30)
			_dome(b, Vector2.ZERO, Vector2(r * 1.06, r * 1.06), look, Color(0.10, 0.11, 0.17))
			_dome(b, -look * r * 0.10, Vector2(r * 1.02, r * 1.14), look, col)
			b.circle(look * r * 0.62, r * 0.23 + 0.6, Form.INK)
			b.circle(look * r * 0.62, r * 0.23, trim)
		"backcap":
			# a cap on backwards: the peak over the neck, the strap at the brow
			_dome(b, -look * r * 0.98, Vector2(r * 0.52, r * 0.74), look, col.darkened(0.18))
			_dome(b, -look * r * 0.04, Vector2(r * 1.02, r * 1.02), look, col)
			for k in range(3):
				var d := look.rotated(PI * float(k) / 3.0) * r * 0.9
				b.line(-look * r * 0.04 - d, -look * r * 0.04 + d, col.darkened(0.24), 0.6)
			b.arc(look * r * 0.72, r * 0.34, look.angle() + 1.9, look.angle() + 4.4, 8, col.darkened(0.4), 1.0)
		"barretina":
			# the Catalan cap: red, a black band, the end flopping over
			var bend := Form.smooth([[-look * r * 0.2, r * 0.90, col, col.darkened(0.1)], [-look * r * 0.7 - sd * r * 0.7, r * 0.62, col, col.darkened(0.1)],
				[look * r * 0.05 - sd * r * 1.45, r * 0.36, col, col.darkened(0.1)]], 3)
			_dome(b, -look * r * 0.06, Vector2(r * 1.03, r * 1.03), look, trim)
			Form.outline(b, bend, 0.8)
			Form.lump(b, -look * r * 0.18, Vector2(r * 0.90, r * 0.92), look, col, col.darkened(0.1), 0.16, 0.36)
			Form.tube(b, bend, 0.14, 0.42)
		"headband":
			for q: float in [2.6, 1.6]:
				b.arc(-look * r * 0.45, r * 1.10, look.angle() - 1.05, look.angle() + 1.05, 12, Form.INK if q > 2.0 else col, q + 0.4)
			# and the ponytail out of the back of it
			var tail := Form.smooth([[-look * r * 0.95, r * 0.26, trim, trim.darkened(0.1)], [-look * r * 1.45 + sd * r * 0.16, r * 0.34, trim, trim.darkened(0.1)],
				[-look * r * 2.1 - sd * r * 0.1, r * 0.08, trim, trim.darkened(0.1)]], 2)
			Form.outline(b, tail, 0.8)
			Form.tube(b, tail, 0.18, 0.4)
			b.line(-look * r * 1.0 - sd * r * 0.30, -look * r * 1.0 + sd * r * 0.30, col, 1.6)
		"mask":
			# a diving mask pushed up over the hair, on its strap
			for q: float in [2.8, 1.6]:
				b.arc(-look * r * 0.24, r * 1.0, look.angle() + 0.7, look.angle() + TAU - 0.7, 20, Form.INK if q > 2.0 else trim.darkened(0.3), q)
			_dome(b, look * r * 0.30, Vector2(r * 0.42, r * 0.80), look, trim)
			Form.lump(b, look * r * 0.32, Vector2(r * 0.27, r * 0.64), look, col, col.lightened(0.1), 0.4, 0.2)
			b.line(look * r * 0.45 + sd * r * 0.42, look * r * 0.18 + sd * r * 0.18, Color(1, 1, 1, 0.7), 0.9)
		"horns":
			_dome(b, -look * r * 0.18, Vector2(r * 1.14, r * 1.10), look, col)
			b.polygon(HumanLook._disc_points(look * r * 0.58, Vector2(r * 0.46, r * 0.66), look), col.darkened(0.45))
			Form.lump(b, look * r * 0.66, Vector2(r * 0.36, r * 0.54), look, trim, trim.darkened(0.08), 0.12, 0.3)
			for e: float in [-1.0, 1.0]:
				var horn := Form.smooth([[sd * e * r * 0.56 - look * r * 0.1, r * 0.24, Color(0.93, 0.88, 0.74), Color(0.8, 0.7, 0.5)],
					[sd * e * r * 1.02 - look * r * 0.24, r * 0.18, Color(0.93, 0.88, 0.74), Color(0.8, 0.7, 0.5)],
					[sd * e * r * 1.20 + look * r * 0.26, r * 0.04, Color(0.30, 0.18, 0.14), Color(0.30, 0.18, 0.14)]], 3)
				Form.outline(b, horn, 0.7)
				Form.tube(b, horn, 0.16, 0.36)
