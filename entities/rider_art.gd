extends RefCounted

# How everybody on wheels is drawn (entities/bike.gd): the machine, and on it a
# person made of the same parts as the people on the walk
# (entities/human_appearance.gd), a little smaller for bending to it, and kids
# smaller again. Drawing only, into the caller's one batch.
#
# All of it is laid out from the rider's middle with `_p(f, x, y)`: x ahead
# along `f`, the way they face on the screen, and y to their right. The light
# stays put as they turn, so nothing here is drawn in the rider's own frame.
# What keeps its shape is drawn once and kept (ShapeBatch.rigid): the machine,
# the torso, the head, and the legs in each of POSES strokes.

const Gait := preload("res://entities/gait.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const Fig := preload("res://entities/figure.gd")
const HumanLook := preload("res://entities/human_appearance.gd")
const GameScript := preload("res://autoload/game.gd")

const UNDER := 0                     # the shadow, the machine and the legs
const OVER := 1                      # shoulders, arms, head and what is on the back
const POSES := 24                    # how finely a stroke of the pedals is cut
const HALF := Vector2(8.2, 11.0)     # a grown rider's shoulders
const HEAD_R := 6.6
const KID_HALF := Vector2(6.6, 8.6)
const KID_R := 6.0

const HELMETS: Array[Color] = [Color(0.92, 0.30, 0.22), Color(0.98, 0.84, 0.26), Color(0.26, 0.56, 0.86),
	Color(0.94, 0.94, 0.92), Color(0.22, 0.24, 0.28), Color(0.36, 0.70, 0.46)]
const TYRE := Color(0.17, 0.17, 0.20)
const STEEL := Color(0.52, 0.54, 0.60)
const GRIP := Color(0.18, 0.18, 0.20)
const SHADOW := Color(0.05, 0.05, 0.08, 0.24)
# everyday tops and trousers; sport tops are brighter
const TOPS: Array[Color] = [Color(0.34, 0.46, 0.68), Color(0.74, 0.34, 0.30), Color(0.46, 0.58, 0.42),
	Color(0.88, 0.84, 0.74), Color(0.30, 0.31, 0.36), Color(0.84, 0.64, 0.30), Color(0.60, 0.42, 0.62)]
const BOTTOMS: Array[Color] = [Color(0.26, 0.32, 0.48), Color(0.24, 0.24, 0.28), Color(0.54, 0.48, 0.38),
	Color(0.36, 0.42, 0.36)]
const SPORT: Array[Color] = [Color(0.95, 0.36, 0.20), Color(0.20, 0.62, 0.86), Color(0.86, 0.20, 0.42),
	Color(0.30, 0.74, 0.40), Color(0.98, 0.80, 0.20), Color(0.24, 0.28, 0.40)]
const FRAMES: Array[Color] = [Color(0.18, 0.44, 0.70), Color(0.74, 0.22, 0.20), Color(0.24, 0.52, 0.36),
	Color(0.88, 0.87, 0.82), Color(0.22, 0.22, 0.26), Color(0.90, 0.64, 0.20)]
# Bicing's bikes: white, with red
const BICING_WHITE := Color(0.95, 0.95, 0.93)
const BICING_RED := Color(0.86, 0.15, 0.17)
# the courier's insulated box: a deep violet, no company's colour
const BOX := Color(0.50, 0.28, 0.70)
const REFLECT := Color(0.86, 0.88, 0.90)
const HIVIS := Color(0.80, 0.95, 0.24)
const WICKER := Color(0.76, 0.57, 0.33)
const PRAMS: Array[Color] = [Color(0.26, 0.38, 0.56), Color(0.48, 0.58, 0.50), Color(0.74, 0.42, 0.46), Color(0.30, 0.30, 0.34)]
const LAMP := Color(1.0, 0.96, 0.82)
const TAIL := Color(1.0, 0.18, 0.14)


static func _p(f: Vector2, x: float, y := 0.0) -> Vector2:
	return f * x - f.orthogonal() * y


static func _pick(list: Array, look: int, salt: int) -> Variant:
	return list[(look / salt) % list.size()]


static func _pose(crank: float) -> int:
	return posmod(roundi(crank / TAU * float(POSES)), POSES)


# `r` is the rider (entities/bike.gd), `f` the way they face, `sh` where
# shadows fall and `night` how lit the lamps are.
static func draw(b: ShapeBatch, r: Node2D, f: Vector2, sh: Vector2, night: float) -> void:
	var look: int = r.look
	var style: String = r.style
	# leaning into the turn; sitting back on the brakes. To the half pixel, so
	# the arms that reach from it are a few drawings and not one a frame.
	var body := Vector2(-1.5 if r.braking else 0.0, snappedf(float(r.lean) * 4.0, 0.5))
	var pose := _pose(r.crank)
	var env: Array = HumanLook.env(r)
	var tip := snappedf(float(r.lean), 0.2) if style == "skate" else 0.0
	var o := [style, look, body, pose, r.tint, String(env[0]), bool(env[2]), sh, night > 0.3, tip]
	# what is under them moves with the pedals; the rest of them only leans
	_parts(b, f, UNDER, o)
	if style == "kidbike":
		_streamers(b, f, r.crank)
	if style == "courier" and night > 0.3:
		b.glow(_p(f, 20.0), 11.0, Color(0.55, 0.78, 0.95, 0.40))
	var key := [style, look, body, r.tint, o[5], o[6], tip]
	if style == "roller":
		key.append(pose)
	b.rigid(hash(key), Vector2.ZERO, f, _parts.bind(OVER, o))
	if style == "road" and float(r.speed) > 380.0:
		for i in range(3):
			var x := -(36.0 + float(i) * 11.0)
			b.line(_p(f, x, -5.0 + float(i) * 5.0), _p(f, x - 9.0, -5.0 + float(i) * 5.0), Color(1, 1, 1, 0.24), 2.0)
	# lights after dark: a lamp ahead and a red one behind
	if night >= 0.3 and style in ["city", "bicing", "road", "courier", "escooter"]:
		var ends := Vector2(20.0, -21.0) if style == "escooter" else Vector2(31.0, -31.0)
		b.glow(_p(f, ends.x + 18.0), 30.0 * night, Color(LAMP, 0.30 * night))
		b.circle(_p(f, ends.x), 2.0, LAMP)
		b.glow(_p(f, ends.y), 10.0, Color(TAIL, 0.5 * night * (1.6 if r.braking else 1.0)))
		b.circle(_p(f, ends.y), 1.6, TAIL)


# One layer of a rider. `o` is all that decides how they look: style, look,
# how far the body has shifted, the stroke, their colour, the sky's kind and
# whether it is night, where shadows fall, whether the lamps are lit, the lean.
static func _parts(b: ShapeBatch, f: Vector2, layer: int, o: Array) -> void:
	var look: int = o[1]
	var body: Vector2 = o[2]
	var pose: int = o[3]
	var tint: Color = o[4]
	var sh: Vector2 = o[7]
	var who := {"skin": GameScript.HUMAN_SKINS[(look / 7) % GameScript.HUMAN_SKINS.size()], "hair": GameScript.HUMAN_HAIRS[(look / 11) % GameScript.HUMAN_HAIRS.size()],
		"style": _pick(["short", "long", "short", "bun"], look, 19), "env": [o[5], "", o[6]], "look": look}
	match String(o[0]):
		"road": _road(b, f, layer, look, body, pose, who, sh)
		"mtb": _mtb(b, f, layer, look, body, pose, who, sh)
		"courier": _courier(b, f, layer, look, body, pose, who, sh, o[8])
		"escooter": _escooter(b, f, layer, look, body, who, sh)
		"kidbike": _kidbike(b, f, layer, look, body, pose, who, tint, sh)
		"roller": _roller(b, f, layer, look, body, pose, who, tint, sh)
		"skate": _skate(b, f, layer, look, body, pose, who, sh, o[9])
		"pram": _pram(b, f, layer, look, body, pose, who, sh)
		"kick": _kick(b, f, layer, look, body, pose, who, tint, sh)
		_: _city(b, f, layer, look, body, pose, who, sh, String(o[0]) == "bicing")


# --- the parts ------------------------------------------------------------------------

static func _shade(b: ShapeBatch, f: Vector2, at: Vector2, half: Vector2) -> void:
	b.polygon(Things.oval(at, half + Vector2(1.5, 1.5), f, 18), Color(SHADOW, SHADOW.a * 0.5))
	b.polygon(Things.oval(at, half - Vector2(1.5, 1.0), f, 18), Color(SHADOW, SHADOW.a * 0.6))


# a tyre from above: a dark round length, the rim showing along the top of it
static func _wheel(b: ShapeBatch, f: Vector2, x: float, half: float, w: float, y := 0.0, knobbly := false) -> void:
	Things.rod(b, _p(f, x - half + w * 0.5, y), _p(f, x + half - w * 0.5, y), w, TYRE, 0.9)
	if knobbly:
		var k := x - half + 2.0
		while k < x + half - 1.0:
			b.line(_p(f, k, y - w * 0.66), _p(f, k, y + w * 0.66), Form.INK, 1.3)
			k += 3.0
		b.line(_p(f, x - half + 2.0, y), _p(f, x + half - 2.0, y), TYRE.lightened(0.16), w * 0.34)


# a bar across: its two halves meet `at` and sweep by `back` to grips `half` out
static func _bars(b: ShapeBatch, f: Vector2, x: float, half: float, back: float, grip := GRIP) -> void:
	for s: float in [-1.0, 1.0]:
		Things.rod(b, _p(f, x), _p(f, x - back, s * half), 2.2, STEEL, 0.8)
		Things.rod(b, _p(f, x - back * 0.8, s * (half - 3.4)), _p(f, x - back, s * (half + 0.8)), 3.2, grip, 0.8)


static func _saddle(b: ShapeBatch, f: Vector2, x: float) -> void:
	Things.turned(b, _p(f, x), f, [[-4.0, 3.0], [0.0, 2.8], [5.0, 1.0]], Color(0.24, 0.19, 0.17), 0.24, 0.8)


# the top half of them: hair down the back, shoulders, scarf or raincoat, and
# the way they are dressed for the sky
static func _dress(who: Dictionary, top: Color) -> Dictionary:
	var env: Array = who.env
	if String(env[0]) == "clear":
		return {"shirt": top, "coat": false, "scarf": Color(0, 0, 0, 0), "headwear": "none", "headwear_col": Color.BLACK}
	return HumanLook.outfit(String(env[0]), "", bool(env[2]), int(who.look), top, "none", Color.BLACK, "none")


static func _torso(b: ShapeBatch, f: Vector2, at: Vector2, half: Vector2, who: Dictionary, dress: Dictionary, head_r: float) -> void:
	if String(who.style) == "long" and String(dress.headwear) != "hood":
		HumanLook.draw_hair_fall(b, at + f * half.x * 0.45, f, head_r, who.hair)
	HumanLook.draw_torso(b, at, f, half, dress.shirt, bool(dress.coat), dress.scarf)


# their head, with a helmet on it or whatever the sky has put there
static func _head(b: ShapeBatch, look: Vector2, at: Vector2, r: float, who: Dictionary, dress: Dictionary, helmet := Color(0, 0, 0, 0),
		kind := "helmet", trim := Color(0.12, 0.12, 0.15)) -> void:
	var bare := helmet.a < 0.5
	HumanLook.draw_head(b, at, look, r, who.skin, who.hair, "short" if not bare and String(who.style) == "bun" else String(who.style),
		String(dress.headwear) if bare else "none", dress.headwear_col)
	if not bare:
		b.rigid(hash(["rider hat", kind, helmet, trim, r]), at, look, _build_helmet.bind(kind, r, helmet, trim), true)


static func _build_helmet(b: ShapeBatch, look: Vector2, kind: String, r: float, col: Color, trim: Color) -> void:
	var sd := look.orthogonal()
	match kind:
		"aero":
			# long and low, drawn out to a tail
			var rows := Form.smooth([[look * r * 0.86, r * 0.62, col, col.darkened(0.12)], [look * r * 0.30, r * 0.98, col, col.darkened(0.12)],
				[-look * r * 0.40, r * 0.94, col, col.darkened(0.12)], [-look * r * 1.30, r * 0.40, col, col.darkened(0.12)], [-look * r * 1.55, r * 0.14, col, col.darkened(0.12)]], 3)
			Form.outline(b, rows, 0.9)
			Form.tube(b, rows, 0.34, 0.44)
			for k: float in [-0.44, 0.0, 0.44]:
				b.line(look * r * 0.62 + sd * r * k, -look * r * 0.72 + sd * r * k * 0.62, trim, 1.7)
		"peak":
			# a trail helmet: the peak out over the brow
			Things.card(b, PackedVector2Array([look * r * 0.5 + sd * r * 0.84, look * r * 1.44 + sd * r * 0.60, look * r * 1.58, look * r * 1.44 - sd * r * 0.60,
				look * r * 0.5 - sd * r * 0.84]), trim.lightened(0.10), 0.9)
			Fig._build_hat(b, look, "helmet", r, col, trim)
		"kid":
			Fig._build_hat(b, look, "helmet", r, col, col.darkened(0.30))
			# stickers all over it
			for q: Array in [[Vector2(-0.30, 0.42), Color(1, 1, 1)], [Vector2(0.44, -0.46), Color(1.0, 0.86, 0.30)], [Vector2(-0.56, -0.44), Color(0.98, 0.46, 0.66)]]:
				var at := look * r * (q[0] as Vector2).x + sd * r * (q[0] as Vector2).y
				b.circle(at, r * 0.23, Form.INK)
				b.circle(at, r * 0.17, q[1])
		_:
			Fig._build_hat(b, look, kind, r, col, trim)


# both arms, from shoulders at (sh.x, +-sh.y) to hands at (grip.x, +-grip.y).
# The shoulders have moved by `body`; the bars have not.
static func _arms(b: ShapeBatch, f: Vector2, sh: Vector2, grip: Vector2, body: Vector2, sleeve: Color, skin: Color, long: bool, w := 4.4) -> void:
	b.rigid(hash(["rider arms", sh, grip, body, sleeve, skin, long, w]), Vector2.ZERO, f, _build_arms.bind(sh, grip, body, sleeve, skin, long, w), true)


static func _build_arms(b: ShapeBatch, f: Vector2, sh: Vector2, grip: Vector2, body: Vector2, sleeve: Color, skin: Color, long: bool, w: float) -> void:
	for s: float in [-1.0, 1.0]:
		var from := _p(f, sh.x + body.x, s * sh.y + body.y)
		var to := _p(f, grip.x, s * grip.y)
		HumanLook._draw_arm(b, from, from.lerp(to, 0.48) + _p(f, -0.6, s * 2.6), to, w, sleeve, skin, 0.80 if long else 0.12)


# legs going round on the pedals: the knees come up and go back in turn either
# side of the frame. `g` is [hip x, crank x, how far out, reach]
static func _pedal(b: ShapeBatch, f: Vector2, pose: int, g: Array, body_x: float, legs: Color, shoe: Color, w := 3.5) -> void:
	b.rigid(hash(["pedal", pose, g, body_x, legs, shoe, w]), Vector2.ZERO, f, _build_pedal.bind(pose, g, body_x, legs, shoe, w), true)


static func _build_pedal(b: ShapeBatch, f: Vector2, pose: int, g: Array, body_x: float, legs: Color, shoe: Color, w: float) -> void:
	for s: float in [-1.0, 1.0]:
		var ph := TAU * float(pose) / float(POSES) + (0.0 if s > 0.0 else PI)
		var out: float = g[2]
		var reach: float = g[3]
		var foot := Vector2(float(g[1]) + cos(ph) * reach, s * (out - 0.6))
		b.line(_p(f, foot.x, 0.0), _p(f, foot.x, foot.y), Form.INK, 2.0)
		_leg(b, f, Vector2(float(g[0]) + body_x, s * 4.0), Vector2(float(g[1]) + 4.0 + cos(ph) * reach * 0.7, s * (out + 2.4)), foot, legs, shoe, w)


# hip, knee and foot; the shoe first, the shin into it, the thigh over both
static func _leg(b: ShapeBatch, f: Vector2, hip: Vector2, knee: Vector2, foot: Vector2, col: Color, shoe: Color, w := 3.5, toe := Vector2.ZERO) -> void:
	var dark := col.darkened(0.10)
	var ahead := f if toe == Vector2.ZERO else toe
	HumanLook._draw_shoe(b, _p(f, foot.x, foot.y) + ahead * 1.4, ahead, w * 1.36, w * 0.86, shoe)
	var rows := Form.smooth([[_p(f, foot.x, foot.y), w * 0.72, col, dark], [_p(f, knee.x, knee.y), w * 0.94, col, dark], [_p(f, hip.x, hip.y), w * 1.05, col, dark]], 2)
	Form.outline(b, rows, 0.8)
	b.circle(rows[-1][0], w * 1.05 + 0.8, Form.INK)
	b.circle(rows[-1][0], w * 1.05, dark)
	Form.tube(b, rows, 0.16, 0.40)


# --- the riders -----------------------------------------------------------------------

# A city bike or a Bicing: sitting up, a basket on the front, everyday clothes.
static func _city(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, sh: Vector2, bicing: bool) -> void:
	var frame: Color = BICING_WHITE if bicing else _pick(FRAMES, look, 3)
	var dress := _dress(who, _pick(TOPS, look, 5))
	var helmeted := look % 4 == 0 if bicing else look % 5 >= 3
	if layer == UNDER:
		_shade(b, f, sh * 7.0, Vector2(31.0, 10.0))
		b.rigid(hash(["city bike", frame, bicing, look % 4]), Vector2.ZERO, f, _build_city.bind(frame, bicing, look % 4))
		_pedal(b, f, pose, [-9.0, 1.0, 7.0, 6.5], body.x, _pick(BOTTOMS, look, 17), Color(0.92, 0.90, 0.86) if look % 3 == 0 else Color(0.34, 0.25, 0.20))
		return
	_torso(b, f, _p(f, -7.0 + body.x, body.y), HALF, who, dress, HEAD_R)
	_arms(b, f, Vector2(-4.0, 8.2), Vector2(14.0, 11.0), body, dress.shirt, who.skin, bool(dress.coat))
	_head(b, f, _p(f, -3.4 + body.x * 1.3, body.y * 1.3), HEAD_R, who, dress, _pick(HELMETS, look, 13) if helmeted else Color(0, 0, 0, 0))


static func _build_city(b: ShapeBatch, f: Vector2, frame: Color, bicing: bool, load: int) -> void:
	var s := -f.orthogonal()
	_wheel(b, f, -20.0, 11.0, 5.0)
	_wheel(b, f, 21.0, 11.0, 5.0)
	# mudguards over the tyres, the frame between them, the chain guard
	Things.rod(b, _p(f, -29.0), _p(f, -14.0), 3.0, frame.darkened(0.14))
	Things.rod(b, _p(f, 20.0), _p(f, 28.0), 3.0, frame.darkened(0.14))
	Things.rod(b, _p(f, -4.0, 2.4), _p(f, -18.0, 2.0), 2.6, frame.darkened(0.30))
	Things.rod(b, _p(f, -20.0), _p(f, 17.0), 4.4, frame)
	if bicing:
		# the red down tube, and the solid front carrier with its fairing
		Things.rod(b, _p(f, -6.0), _p(f, 14.0), 2.6, BICING_RED, 0.0)
		Things.box(b, _p(f, 27.0), s, 15.0, 10.0, BICING_RED, 1.4, 0.0)
		Things.box(b, _p(f, 26.4), s, 11.0, 6.4, BICING_WHITE, 1.0, 0.0)
		b.line(_p(f, 26.4, -2.4), _p(f, 26.4, 2.4), BICING_RED, 2.2)
	else:
		# a rack behind, a wicker basket in front with something in it
		for y: float in [-2.6, 2.6]:
			Things.rod(b, _p(f, -28.0, y), _p(f, -17.0, y), 1.2, STEEL, 0.6)
		var c := _p(f, 27.0)
		Things.box(b, c, s, 16.0, 11.4, WICKER, 1.6, 0.0)
		Things.box(b, c, s, 12.4, 8.0, WICKER.darkened(0.42), 0.4, 0.0)
		for k in range(5):
			for q: float in [-1.0, 1.0]:
				var a := _p(f, 27.0 + q * 4.8, -6.0 + float(k) * 3.0)
				b.line(a - f * 0.8, a + f * 0.8, WICKER.darkened(0.36), 0.8)
		match load:
			0:
				# the shopping: a loaf and something green
				Things.turned(b, _p(f, 28.0, -1.0), s.rotated(0.3), [[-7.0, 1.6], [0.0, 2.2], [7.0, 1.5]], Color(0.90, 0.62, 0.30))
				for k in range(3):
					Things.ball(b, _p(f, 24.6 + float(k % 2), -1.0 + float(k) * 2.4), 1.9, Color(0.42, 0.68, 0.32), 0.2, 0.6)
			1:
				# flowers, for somebody
				for k in range(5):
					var q := _p(f, 25.0 + float(k % 3) * 2.2, -3.6 + float(k) * 1.8)
					Things.ball(b, q, 2.0, [Color(0.98, 0.52, 0.62), Color(0.99, 0.84, 0.34), Color(0.94, 0.94, 0.98)][k % 3], 0.2, 0.6)
					b.circle(q, 0.7, Color(0.80, 0.50, 0.16))
			2:
				# a jumper pulled off in the sun
				Form.lump(b, c, Vector2(3.4, 5.4), f, Color(0.86, 0.36, 0.30), Color(0.66, 0.22, 0.20), 0.2, 0.4)
				b.line(_p(f, 25.0, -3.0), _p(f, 28.6, 2.2), Color(0.60, 0.20, 0.18), 0.8)
	_bars(b, f, 17.0, 11.0, 3.0)
	_saddle(b, f, -12.0)


# A road cyclist: down on the drops, long and low, skinny tyres, lycra.
static func _road(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, sh: Vector2) -> void:
	var jersey: Color = _pick(SPORT, look, 3)
	var frame: Color = _pick(FRAMES, look, 5)
	if layer == UNDER:
		_shade(b, f, sh * 6.0, Vector2(31.0, 8.0))
		b.rigid(hash(["road bike", frame]), Vector2.ZERO, f, _build_road_bike.bind(frame))
		_pedal(b, f, pose, [-11.0, 0.0, 6.4, 6.8], body.x, Color(0.18, 0.18, 0.22), Color(0.96, 0.96, 0.94), 3.2)
		return
	_arms(b, f, Vector2(7.0, 6.6), Vector2(20.5, 7.4), body, jersey, who.skin, false, 4.0)
	b.rigid(hash(["road back", jersey]), _p(f, body.x, body.y), f, _build_road_back.bind(jersey))
	_head(b, f, _p(f, 12.5 + body.x * 1.3, body.y * 1.3), HEAD_R * 0.94, who, {"headwear": "none", "headwear_col": Color.BLACK},
		_pick(HELMETS, look, 13), "aero")


static func _build_road_bike(b: ShapeBatch, f: Vector2, frame: Color) -> void:
	_wheel(b, f, -21.0, 11.0, 3.2)
	_wheel(b, f, 21.0, 11.0, 3.2)
	Things.rod(b, _p(f, -21.0), _p(f, 18.0), 3.4, frame)
	# drop bars: narrow, the hoods forward
	Things.rod(b, _p(f, 18.0, -7.4), _p(f, 18.0, 7.4), 2.2, GRIP, 0.8)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, _p(f, 18.0, s * 7.4), _p(f, 23.0, s * 7.0), 2.6, GRIP, 0.8)
	_saddle(b, f, -13.0)


# the back stretched along the top tube: jersey, side stripes, three pockets
static func _build_road_back(b: ShapeBatch, f: Vector2, jersey: Color) -> void:
	var dark := jersey.darkened(0.10)
	var black := Color(0.18, 0.18, 0.22)
	var rows := Form.smooth([[_p(f, -15.0), 5.4, black, black], [_p(f, -10.5), 7.0, black, black], [_p(f, -9.5), 7.4, jersey, dark], [_p(f, -1.0), 8.2, jersey, dark],
		[_p(f, 6.0), 8.8, jersey, dark], [_p(f, 10.0), 5.6, jersey, dark]], 3)
	Form.outline(b, rows, 0.9)
	Form.tube(b, rows, 0.24, 0.46)
	var trim := jersey.lightened(0.55) if jersey.get_luminance() < 0.6 else jersey.darkened(0.45)
	for s: float in [-1.0, 1.0]:
		b.line(_p(f, -8.0, s * 5.2), _p(f, 7.0, s * 6.0), trim, 1.5)
		b.line(_p(f, -8.6, s * 1.7), _p(f, -4.0, s * 1.7), jersey.darkened(0.35), 0.9)
	b.line(_p(f, -4.0, -4.6), _p(f, -4.0, 4.6), jersey.darkened(0.35), 1.0)


# A mountain biker: fat knobbly tyres, wide flat bars, a trail helmet with a
# peak and a hydration pack.
static func _mtb(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, sh: Vector2) -> void:
	var jersey: Color = _pick(SPORT, look, 5)
	var frame: Color = _pick(FRAMES, look, 7)
	var dress := {"shirt": jersey, "coat": false, "scarf": Color(0, 0, 0, 0), "headwear": "none", "headwear_col": Color.BLACK}
	if layer == UNDER:
		_shade(b, f, sh * 6.5, Vector2(31.0, 11.0))
		b.rigid(hash(["mountain bike", frame]), Vector2.ZERO, f, _build_mtb.bind(frame))
		_pedal(b, f, pose, [-8.0, 1.0, 7.6, 6.6], body.x, Color(0.24, 0.26, 0.31), Color(0.42, 0.33, 0.26))
		return
	# out of the saddle, the weight forward
	_torso(b, f, _p(f, -1.0 + body.x, body.y), HALF, who, dress, HEAD_R)
	b.rigid(hash("hydration pack"), _p(f, -6.6 + body.x, body.y), f, _build_pack, true)
	_arms(b, f, Vector2(2.0, 8.2), Vector2(16.5, 13.0), body, jersey, who.skin, false)
	_head(b, f, _p(f, 5.0 + body.x * 1.3, body.y * 1.3), HEAD_R, who, dress, _pick(HELMETS, look, 13), "peak")


static func _build_mtb(b: ShapeBatch, f: Vector2, frame: Color) -> void:
	_wheel(b, f, -20.0, 11.4, 7.0, 0.0, true)
	_wheel(b, f, 21.0, 11.4, 7.0, 0.0, true)
	Things.rod(b, _p(f, -20.0), _p(f, 17.0), 4.6, frame)
	Things.box(b, _p(f, 18.0), -f.orthogonal(), 9.0, 4.4, STEEL.darkened(0.2), 0.8, 0.0)
	_bars(b, f, 17.0, 13.6, 0.8)
	_saddle(b, f, -12.0)


static func _build_pack(b: ShapeBatch, f: Vector2) -> void:
	var col := Color(0.34, 0.42, 0.38)
	Things.turned(b, Vector2.ZERO, f, [[-5.0, 4.2], [0.0, 5.2], [4.0, 4.2]], col, 0.2)
	b.line(_p(f, -4.0, -3.2), _p(f, -4.0, 3.2), col.darkened(0.45), 0.9)
	b.line(_p(f, 3.0, 2.0), _p(f, 7.0, 6.4), Color(0.30, 0.60, 0.86), 1.2)


# A food-delivery courier on an e-bike: the big insulated box on their back,
# reflective strips, a phone on the bars.
static func _courier(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, sh: Vector2, lit: bool) -> void:
	var wet := String((who.env as Array)[0]) == "rain"
	var jacket := Color(0.86, 0.78, 0.20) if wet else Color(0.27, 0.29, 0.35)
	var dress := {"shirt": jacket, "coat": true, "scarf": Color(0, 0, 0, 0), "headwear": "none", "headwear_col": Color.BLACK}
	if layer == UNDER:
		_shade(b, f, sh * 7.0, Vector2(31.0, 11.0))
		b.rigid(hash(["courier bike", lit]), Vector2.ZERO, f, _build_courier_bike.bind(lit))
		_pedal(b, f, pose, [-8.0, 1.0, 7.0, 6.5], body.x, Color(0.24, 0.25, 0.30), Color(0.94, 0.94, 0.92))
		return
	_torso(b, f, _p(f, -4.0 + body.x, body.y), HALF, who, dress, HEAD_R)
	_arms(b, f, Vector2(-1.0, 8.4), Vector2(15.0, 11.0), body, jacket, who.skin, true)
	b.rigid(hash(["courier box", wet]), _p(f, -14.0 + body.x * 0.8, body.y * 0.8), f, _build_courier_box.bind(wet))
	_head(b, f, _p(f, 2.6 + body.x * 1.3, body.y * 1.3), HEAD_R, who, dress, HIVIS if look % 2 == 0 else Color(0.94, 0.94, 0.92))


static func _build_courier_bike(b: ShapeBatch, f: Vector2, lit: bool) -> void:
	_wheel(b, f, -20.0, 11.0, 5.8)
	_wheel(b, f, 21.0, 11.0, 5.8)
	Things.rod(b, _p(f, -20.0), _p(f, 17.0), 4.8, Color(0.24, 0.25, 0.29))
	# the battery on the down tube, its charge showing
	Things.box(b, _p(f, 6.0), f, 13.0, 6.4, Color(0.17, 0.17, 0.20), 1.0, 0.0)
	b.line(_p(f, 1.6), _p(f, 5.6), Color(0.30, 0.90, 0.48) if lit else Color(0.44, 0.60, 0.48), 1.8)
	_bars(b, f, 17.0, 11.0, 2.0)
	# the phone in its mount
	Things.box(b, _p(f, 20.0), -f.orthogonal(), 7.4, 5.0, Color(0.12, 0.12, 0.15), 0.8, 0.0)
	b.polygon(Things.bar(_p(f, 20.0), -f.orthogonal(), 5.4, 3.2), Color(0.55, 0.80, 0.98))
	_saddle(b, f, -11.0)


# tall, so its shadow falls further; the lid zipped down over it
static func _build_courier_box(b: ShapeBatch, f: Vector2, wet: bool) -> void:
	var s := -f.orthogonal()
	for k in range(3):
		b.polygon(Things.bar(Vector2(1.6, 2.4) * float(k + 1), s, 25.0, 22.0), Color(0.04, 0.03, 0.07, 0.14))
	Things.box(b, Vector2.ZERO, s, 24.0, 21.0, BOX, 2.8, 0.0)
	for q: float in [-1.0, 1.0]:
		b.line(_p(f, -9.0, q * 9.2), _p(f, 9.0, q * 9.2), REFLECT, 2.0)
	b.line(_p(f, 0.0, -7.6), _p(f, 0.0, 7.6), BOX.darkened(0.36), 1.0)
	# a bowl with its steam: supper
	b.circle(Vector2.ZERO, 6.2, BOX.darkened(0.30))
	b.circle(Vector2.ZERO, 5.4, Color(0.97, 0.94, 0.86))
	b.polygon(PackedVector2Array([_p(f, -0.4, -3.6), _p(f, -0.4, 3.6), _p(f, -2.8, 2.0), _p(f, -2.8, -2.0)]), BOX)
	for q: float in [-1.6, 0.0, 1.6]:
		b.line(_p(f, 0.8, q), _p(f, 3.0, q + 0.4), BOX, 0.8)
	if wet:
		for q: Vector2 in [Vector2(5.0, -6.0), Vector2(-6.0, 5.0), Vector2(6.0, 6.0)]:
			b.circle(_p(f, q.x, q.y), 1.3, Color(1, 1, 1, 0.45))


# An electric scooter: standing on the narrow deck, one foot ahead of the
# other, both hands on the bar.
static func _escooter(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, who: Dictionary, sh: Vector2) -> void:
	var dress := _dress(who, _pick(TOPS, look, 3))
	var legs: Color = _pick(BOTTOMS, look, 7)
	if layer == UNDER:
		_shade(b, f, sh * 5.0, Vector2(23.0, 9.0))
		b.rigid(hash(["e-scooter", legs, body]), Vector2.ZERO, f, _build_escooter.bind(legs, body), true)
		return
	_torso(b, f, _p(f, -3.4 + body.x, body.y), HALF, who, dress, HEAD_R)
	_arms(b, f, Vector2(-0.6, 8.2), Vector2(14.0, 10.6), body, dress.shirt, who.skin, bool(dress.coat))
	_head(b, f, _p(f, 0.6 + body.x * 1.3, body.y * 1.3), HEAD_R, who, dress, _pick(HELMETS, look, 13) if look % 10 < 3 else Color(0, 0, 0, 0))


static func _build_escooter(b: ShapeBatch, f: Vector2, legs: Color, body: Vector2) -> void:
	_wheel(b, f, -18.0, 5.0, 4.4)
	_wheel(b, f, 17.0, 5.0, 4.4)
	Things.rod(b, _p(f, -16.0), _p(f, 12.0), 8.4, Color(0.26, 0.27, 0.31), 0.9)
	b.line(_p(f, -14.0), _p(f, 9.0), Color(0.40, 0.42, 0.46), 4.4)
	for k in range(6):
		b.line(_p(f, -12.0 + float(k) * 4.0, -2.0), _p(f, -12.0 + float(k) * 4.0, 2.0), Color(0.26, 0.27, 0.31), 0.8)
	b.line(_p(f, 11.0), _p(f, 16.0), Color(0.30, 0.82, 0.74), 2.0)
	_leg(b, f, Vector2(-3.0, 2.0) + body, Vector2(4.0, 3.4) + body * 0.5, Vector2(5.0, 1.4), legs, Color(0.94, 0.94, 0.92))
	_leg(b, f, Vector2(-6.0, -2.0) + body, Vector2(-7.0, -3.2) + body * 0.5, Vector2(-10.0, -1.4), legs, Color(0.94, 0.94, 0.92))
	_bars(b, f, 14.6, 10.8, 0.6)
	Things.box(b, _p(f, 14.6), -f.orthogonal(), 5.6, 4.0, Color(0.20, 0.21, 0.25), 0.7, 0.0)
	b.line(_p(f, 14.6, -1.4), _p(f, 14.6, 1.4), Color(0.50, 0.92, 0.70), 1.4)


# --- kids -----------------------------------------------------------------------------

# On a kick scooter: one foot on the deck, the other pushing along.
static func _kick(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, tint: Color, sh: Vector2) -> void:
	var col := tint.lightened(0.10)
	var dress := _dress(who, col)
	if layer == UNDER:
		_shade(b, f, sh * 4.0, Vector2(18.0, 8.0))
		b.rigid(hash(["kick scooter", col, look % 2, pose]), Vector2.ZERO, f, _build_kick.bind(col, look % 2 == 0, pose), true)
		return
	_torso(b, f, _p(f, -2.4 + body.x, body.y), KID_HALF, who, dress, KID_R)
	_arms(b, f, Vector2(-0.4, 6.0), Vector2(12.0, 7.8), body, dress.shirt, who.skin, bool(dress.coat), 3.6)
	_head(b, f, _p(f, 1.4 + body.x * 1.3, body.y * 1.3), KID_R, who, dress, _pick(HELMETS, look, 13), "kid")


static func _build_kick(b: ShapeBatch, f: Vector2, col: Color, red: bool, pose: int) -> void:
	var shoe := Color(0.92, 0.32, 0.30) if red else Color(0.30, 0.52, 0.90)
	var jeans := Color(0.34, 0.42, 0.64)
	for x: float in [-15.0, 14.5]:
		_wheel(b, f, x, 4.4, 4.0)
	Things.rod(b, _p(f, -13.0), _p(f, 12.0), 7.0, col.darkened(0.16), 0.9)
	b.line(_p(f, -10.0), _p(f, 7.0), col.lightened(0.24), 3.0)
	# the pushing foot: down and back, then up and forward
	var push := sin(TAU * float(pose) / float(POSES))
	var pf := Vector2(-3.0 - push * 11.0, -8.0 if push > -0.2 else -5.6)
	_leg(b, f, Vector2(-3.0, -3.0), Vector2(-1.0 - push * 3.0, -6.6), pf, jeans, shoe, 3.0)
	_leg(b, f, Vector2(-3.0, 2.6), Vector2(3.0, 3.6), Vector2(2.0, 1.4), jeans, shoe, 3.0)
	_bars(b, f, 12.4, 8.0, 0.4, col.lightened(0.24))


# On a little bike, with stabilisers and streamers.
static func _kidbike(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, tint: Color, sh: Vector2) -> void:
	var frame: Color = _pick(SPORT, look, 5)
	var dress := _dress(who, tint.lightened(0.10))
	if layer == UNDER:
		_shade(b, f, sh * 4.5, Vector2(21.0, 9.0))
		b.rigid(hash(["kid's bike", frame]), Vector2.ZERO, f, _build_kidbike.bind(frame), true)
		_pedal(b, f, pose, [-7.0, 0.0, 5.4, 4.8], body.x, Color(0.34, 0.42, 0.64), Color(0.92, 0.32, 0.30), 3.0)
		return
	_torso(b, f, _p(f, -5.0 + body.x, body.y), KID_HALF, who, dress, KID_R)
	_arms(b, f, Vector2(-3.0, 6.0), Vector2(10.4, 7.8), body, dress.shirt, who.skin, bool(dress.coat), 3.6)
	_head(b, f, _p(f, -1.4 + body.x * 1.3, body.y * 1.3), KID_R, who, dress, _pick(HELMETS, look, 13), "kid")


# off the ends of a kid's bars
static func _streamers(b: ShapeBatch, f: Vector2, crank: float) -> void:
	for s: float in [-1.0, 1.0]:
		for k in range(2):
			b.line(_p(f, 9.6, s * 8.6), _p(f, 3.6 - float(k) * 1.6, s * (10.6 + float(k) * 1.8 + sin(crank * 2.0 + s + float(k)) * 1.4)), [Color(1.0, 0.44, 0.72), Color(1.0, 0.86, 0.34)][k], 1.3)


static func _build_kidbike(b: ShapeBatch, f: Vector2, frame: Color) -> void:
	_wheel(b, f, -13.0, 7.4, 4.4)
	_wheel(b, f, 14.0, 7.4, 4.4)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, _p(f, -13.0), _p(f, -14.0, s * 8.0), 1.6, STEEL, 0.7)
		_wheel(b, f, -14.0, 3.6, 3.2, s * 8.6)
	Things.rod(b, _p(f, -13.0), _p(f, 11.0), 4.2, frame)
	_bars(b, f, 11.0, 8.0, 0.8, frame.lightened(0.3))
	_saddle(b, f, -9.0)


# --- on their own feet ----------------------------------------------------------------

# A rollerblader: an inline-skate push-off stride, arms swinging against it.
static func _roller(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, tint: Color, sh: Vector2) -> void:
	var stride := sin(TAU * float(pose) / float(POSES))
	var dress := {"shirt": tint, "coat": false, "scarf": Color(0, 0, 0, 0), "headwear": "none", "headwear_col": Color.BLACK}
	var c := Vector2(-1.0, snappedf(stride * 1.4, 0.5)) + body
	if layer == UNDER:
		_shade(b, f, sh * 4.5, Vector2(17.0, 11.0))
		b.rigid(hash(["roller legs", pose, who.skin, tint]), Vector2.ZERO, f, _build_roller_legs.bind(stride, who.skin, tint), true)
		return
	b.rigid(hash(["roller arms", pose, who.skin, tint, body.y]), Vector2.ZERO, f, _build_roller_arms.bind(stride, c, who.skin, tint), true)
	_torso(b, f, _p(f, c.x, c.y), HALF * 0.94, who, dress, HEAD_R)
	_head(b, f.rotated(stride * 0.08), _p(f, 4.4 + body.x, c.y * 1.1), HEAD_R, who, dress, _pick(HELMETS, look, 13))


static func _build_roller_legs(b: ShapeBatch, f: Vector2, stride: float, skin: Color, tint: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var push := stride * s
		var foot := Vector2(-3.0 - push * 7.5, s * (6.0 + maxf(0.0, push) * 5.0))
		var toe := _p(f, 1.0, s * (0.14 + maxf(0.0, push) * 0.30)).normalized()
		var at := _p(f, foot.x, foot.y)
		# four wheels on a rail under the boot
		Things.rod(b, at - toe * 8.0, at + toe * 8.0, 2.4, Color(0.30, 0.31, 0.36), 0.8)
		for k in range(4):
			Things.ball(b, at + toe * (-7.2 + float(k) * 4.8), 1.9, Color(0.98, 0.50, 0.28), 0.2, 0.7)
		_leg(b, f, Vector2(-3.0, s * 4.0), Vector2(3.0 - push * 3.0, s * 5.6), foot, skin, Color(0.94, 0.95, 0.97), 3.3, toe)
		Things.ball(b, _p(f, 3.0 - push * 3.0, s * 5.6), 2.8, Color(0.24, 0.25, 0.30), 0.2, 0.8)
		b.line(at - toe.orthogonal() * 2.4, at + toe.orthogonal() * 2.4, tint, 1.5)


static func _build_roller_arms(b: ShapeBatch, f: Vector2, stride: float, c: Vector2, skin: Color, tint: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var swing := -stride * s
		var from := _p(f, c.x + 1.4, c.y + s * 8.0)
		var to := _p(f, 4.0 + swing * 11.0, s * (14.5 - maxf(swing, 0.0) * 5.0))
		HumanLook._draw_arm(b, from, from.lerp(to, 0.5) + _p(f, -1.4, s * 2.8), to, 4.2, tint, skin)
		var d := (to - from).normalized()
		b.line(to - d * 3.4 - d.orthogonal() * 2.4, to - d * 3.4 + d.orthogonal() * 2.4, Color(0.24, 0.25, 0.30), 2.4)


# A skater: stood sideways on the board, pushing off with the back foot now
# and then, arms out for balance.
static func _skate(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, sh: Vector2, lean: float) -> void:
	var art: Color = _pick(SPORT, look, 3)
	var dress := _dress(who, _pick(TOPS, look, 5))
	var push := sin(TAU * float(pose) / float(POSES))
	var across := -f.orthogonal()
	var c := Vector2(-0.5, -1.0) + body
	var tip := snappedf(lean, 0.2)
	var bare := String(dress.headwear) != "none"
	if layer == UNDER:
		_shade(b, f, sh * 4.0, Vector2(20.0, 9.0))
		b.rigid(hash(["skateboard", art, look % 2, pose if push > 0.2 else -1]), Vector2.ZERO, f, _build_skate.bind(art, look % 2 == 0, push), true)
		return
	b.rigid(hash(["skater arms", dress.shirt, who.skin, bool(dress.coat), c, tip]), Vector2.ZERO, f,
		_build_skate_arms.bind(c, tip, dress.shirt, who.skin, bool(dress.coat)), true)
	_torso(b, across, _p(f, c.x, c.y), HALF * 0.94, who, dress, HEAD_R)
	# looking where they are going, over the shoulder
	_head(b, (f + across * 0.35).normalized(), _p(f, c.x + 1.4, c.y + 3.0), HEAD_R, who, dress, Color(0, 0, 0, 0) if bare else art, "backcap")


static func _build_skate(b: ShapeBatch, f: Vector2, art: Color, pale: bool, push: float) -> void:
	for x: float in [-11.5, 11.5]:
		for s: float in [-1.0, 1.0]:
			Things.ball(b, _p(f, x, s * 5.4), 2.2, Color(0.97, 0.94, 0.84), 0.1, 0.8)
	Things.turned(b, Vector2.ZERO, f, [[-15.0, 4.8], [-9.0, 5.2], [9.0, 5.2], [15.0, 4.8]], Color(0.80, 0.60, 0.36), 0.10, 0.9)
	Things.turned(b, Vector2.ZERO, f, [[-13.5, 3.9], [13.5, 3.9]], Color(0.21, 0.21, 0.24), 0.06, 0.0)
	b.line(_p(f, -4.0, -3.6), _p(f, 4.0, 3.6), art, 2.6)
	var shoe := Color(0.95, 0.95, 0.93) if pale else Color(0.92, 0.36, 0.30)
	var jeans := Color(0.30, 0.38, 0.56)
	var across := -f.orthogonal()
	_leg(b, f, Vector2(4.0, -2.0), Vector2(8.6, 0.0), Vector2(9.5, 1.0), jeans, shoe, 3.4, (across + f * 0.4).normalized())
	if push > 0.2:
		_leg(b, f, Vector2(-4.0, -2.0), Vector2(-5.0 - push * 4.0, 5.6), Vector2(-3.0 - push * 14.0, 9.6), jeans, shoe, 3.4)
	else:
		_leg(b, f, Vector2(-4.0, -2.0), Vector2(-9.0, 0.0), Vector2(-10.5, 1.0), jeans, shoe, 3.4, across)


static func _build_skate_arms(b: ShapeBatch, f: Vector2, c: Vector2, lean: float, top: Color, skin: Color, long: bool) -> void:
	for s: float in [-1.0, 1.0]:
		var from := _p(f, c.x + s * 7.6, c.y + 1.0)
		var to := _p(f, c.x + s * 18.0, c.y + 4.0 + lean * 5.0 * s)
		HumanLook._draw_arm(b, from, from.lerp(to, 0.5) + _p(f, 0.0, -1.8), to, 4.2, top, skin, 0.8 if long else 0.12)


# A parent pushing a pram ahead of them, walking.
static func _pram(b: ShapeBatch, f: Vector2, layer: int, look: int, body: Vector2, pose: int, who: Dictionary, sh: Vector2) -> void:
	var dress := _dress(who, _pick(TOPS, look, 3))
	if layer == UNDER:
		_shade(b, f, sh * 4.0 + f * 8.0, Vector2(27.0, 12.0))
		b.rigid(hash(["pram", _pick(PRAMS, look, 5)]), Vector2.ZERO, f, _build_pram.bind(_pick(PRAMS, look, 5)), true)
		b.rigid(hash(["pram legs", pose, _pick(BOTTOMS, look, 7)]), Vector2.ZERO, f, _build_walk.bind(TAU * float(pose) / float(POSES), _pick(BOTTOMS, look, 7)), true)
		return
	_torso(b, f, _p(f, -12.0 + body.x, body.y), HALF, who, dress, HEAD_R)
	_arms(b, f, Vector2(-9.0, 8.0), Vector2(3.4, 7.0), body, dress.shirt, who.skin, bool(dress.coat))
	_head(b, f, _p(f, -8.0 + body.x * 1.3, body.y * 1.3), HEAD_R, who, dress)


static func _build_walk(b: ShapeBatch, f: Vector2, phase: float, legs: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var ahead := Gait.foot(phase, s) * 11.0
		var y := s * 4.8 * (1.0 - Gait.PASS_IN * Gait.lift(phase, s))
		_leg(b, f, Vector2(-13.0, s * 4.4), Vector2(-12.0 + ahead * 0.5, y), Vector2(-11.0 + ahead, y), legs, Color(0.34, 0.25, 0.20), 3.4)


static func _build_pram(b: ShapeBatch, f: Vector2, col: Color) -> void:
	for x: float in [9.0, 29.0]:
		for s: float in [-1.0, 1.0]:
			_wheel(b, f, x, 4.4, 3.4, s * 10.0)
	Things.rod(b, _p(f, 9.0, -9.0), _p(f, 9.0, 9.0), 1.6, STEEL)
	Things.rod(b, _p(f, 29.0, -9.0), _p(f, 29.0, 9.0), 1.6, STEEL)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, _p(f, 3.6, s * 7.0), _p(f, 10.0, s * 6.0), 1.8, STEEL)
	Things.rod(b, _p(f, 3.6, -7.4), _p(f, 3.6, 7.4), 3.0, Color(0.38, 0.27, 0.20), 0.8)
	# the carrycot, whoever is in it, the blanket over them, the hood
	Things.turned(b, _p(f, 20.0), f, [[-10.0, 7.4], [0.0, 8.8], [9.0, 7.4]], col, 0.16, 0.9)
	Things.turned(b, _p(f, 20.0), f, [[-8.0, 5.8], [0.0, 7.0], [8.0, 5.6]], col.darkened(0.44), 0.0, 0.0)
	Things.ball(b, _p(f, 17.0), 3.8, Color(0.93, 0.74, 0.60), 0.16, 0.8)
	b.arc(_p(f, 17.0), 3.0, f.angle() + 2.2, f.angle() + 4.1, 7, Color(0.44, 0.28, 0.18), 1.6)
	Things.turned(b, _p(f, 25.0), f, [[-3.4, 6.0], [1.0, 6.2], [4.0, 4.8]], Color(0.97, 0.92, 0.84), 0.08, 0.7)
	for y: float in [-3.0, 0.0, 3.0]:
		b.line(_p(f, 21.6, y), _p(f, 29.0, y * 0.8), Color(0.94, 0.62, 0.60), 0.9)
	var hood := PackedVector2Array()
	for k in range(9):
		var a := PI * (0.5 + float(k) / 8.0)
		hood.append(_p(f, 13.6 + cos(a) * 6.4, sin(a) * 9.4))
	Things.card(b, hood, col.lightened(0.08), 0.9)
	for k: float in [0.72, 0.9, 1.1, 1.28]:
		var d := _p(f, cos(PI * k) * 6.0, sin(PI * k) * 9.0)
		b.line(_p(f, 13.6), _p(f, 13.6) + d, col.darkened(0.28), 0.8)
