extends Node2D

# Every visible person in a CrowdRiver, in one ShapeBatch, redrawn at 30 fps
# like the NPC pairs. Each is a person inked and lit like the rest
# (entities/form.gd) but of a few hundred points, not a few thousand: a hundred
# and forty of them are drawn thirty times a second. The river only ever faces
# up or down the street, so a look in a step of its stride is drawn once and put
# down again (ShapeBatch.rigid). A shopper's umbrella is a second layer of this same script, above the
# leash, because the canopy is overhead and the strap is at the waist. Fans are
# data; nothing here is a body or a rope contact.

const Partit := preload("res://systems/partit.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const REDRAW := 0.033
const STEPS := 6       # poses to a stride
const LEGS: Array[Color] = [Color(0.24, 0.28, 0.40), Color(0.20, 0.20, 0.23), Color(0.42, 0.38, 0.32)]
const LOOKS := 9       # people a crowd is made of
enum { HOME, AWAY, VENDOR, SHOPPER }
const BAND := 520.0

const COATS: Array[Color] = [
	Color(0.18, 0.24, 0.36), Color(0.46, 0.22, 0.18),
	Color(0.28, 0.34, 0.26), Color(0.24, 0.22, 0.24),
]
const CANOPIES: Array[Color] = [
	Color(0.72, 0.16, 0.18), Color(0.16, 0.28, 0.48),
	Color(0.78, 0.62, 0.18), Color(0.14, 0.14, 0.16), Color(0.52, 0.60, 0.46),
]

var main: Node2D
var river: CrowdRiver
# the overhead pass: canopies only, so the leash draws under them
var draw_canopies := false
var _acc := 0.0
var flush_count := 0
var _cost_us := 0
var _cost_n := 0
var _blue: Color = Partit.HOME_BLUE.darkened(0.22)
var _claret: Color = Partit.HOME_CLARET.darkened(0.22)
var _orange: Color = Partit.AWAY_ORANGE.darkened(0.22)
var _slate: Color = Partit.AWAY_SLATE.darkened(0.22)
var _skin: Array[Color] = []
var _hair: Array[Color] = []


func setup(m: Node2D) -> void:
	main = m
	river = m.match_crowd
	_colors()


func _colors() -> void:
	if not _skin.is_empty():
		return
	for c: Color in Partit.SKINS:
		_skin.append(c.darkened(0.12))
	for c: Color in Partit.HAIRS:
		_hair.append(c.darkened(0.08))


func _process(delta: float) -> void:
	if main == null or river == null:
		return
	_acc += delta
	if _acc < REDRAW:
		return
	_acc = 0.0
	queue_redraw()


func _draw() -> void:
	if river == null or main == null or main.cam == null:
		return
	var timed := bool(main.get("_draw_cost_on"))
	var t0 := Time.get_ticks_usec() if timed else 0
	var b := ShapeBatch.new(self)
	paint(b, main.cam.position.y)
	b.flush()
	flush_count += 1
	if timed:
		_cost_us += Time.get_ticks_usec() - t0
		_cost_n += 1
		if _cost_n >= 30:
			print("CROWDCOST %d fans %dus avg over %d draws" % [river.active_count(), _cost_us / _cost_n, _cost_n])
			_cost_us = 0
			_cost_n = 0


# one batch, however many fans are in the band
func paint(b: ShapeBatch, cam_y: float) -> void:
	_colors()
	var top := cam_y - BAND
	var bot := cam_y + BAND
	for i in river.count:
		if river.on[i] == 0:
			continue
		var y: float = river.py[i]
		if y < top or y > bot:
			continue
		if river.shuffle:
			if draw_canopies:
				_canopy(b, i)
			else:
				_shopper(b, i)
		else:
			_fan(b, i)
	if _terrace():
		_terrace_fans(b, top, bot)


func _fan(b: ShapeBatch, i: int) -> void:
	var at := Vector2(river.px[i], river.py[i])
	if river.hop[i] > 0.0:
		at.y -= sin((1.0 - river.hop[i] / CrowdRiver.HOP_T) * PI) * 7.0
	if river.kind[i] == 2:
		_someone(b, at, Vector2.DOWN, VENDOR, i, river.phase[i])
		return
	var won: bool = river.flow_mode == CrowdRiver.MODE_OUT and river.out_rate >= CrowdRiver.OUT_WIN - 1.0
	_someone(b, at, Vector2.DOWN if river.heading_south(i) else Vector2.UP, AWAY if river.kind[i] == 1 else HOME, i, river.phase[i], won and i % 3 != 0)
	if won:
		# the ticker tape
		var spin := sin(river.phase[i] * 3.0) * 7.0
		b.rect(Rect2(at.x + spin, at.y - 18.0, 3.0, 2.0), Color(0.95, 0.84, 0.28))
		b.rect(Rect2(at.x - spin * 0.6, at.y - 22.0, 2.0, 3.0), Color(0.22, 0.46, 0.86))


func _shopper(b: ShapeBatch, i: int) -> void:
	# the head leads the way they are walking: shoppers walk both ways
	_someone(b, Vector2(river.px[i], river.py[i]), Vector2.DOWN if river.heading_south(i) else Vector2.UP, SHOPPER, i, river.phase[i])


# one of the crowd, in the nearest of STEPS poses to `stride` (under zero, stood
# still)
func _someone(b: ShapeBatch, at: Vector2, face: Vector2, who: int, i: int, stride: float, cheer := false) -> void:
	var look := i % LOOKS
	var step := posmod(int(stride / TAU * float(STEPS)), STEPS) if stride >= 0.0 else -1
	b.rigid(hash(["crowd", who, look, step, cheer, Shade.light]), at, face, _build.bind(who, look, step, cheer), true)


func _build(b: ShapeBatch, f: Vector2, who: int, look: int, step: int, cheer: bool) -> void:
	var sd := f.orthogonal()
	var skin := _skin[look % _skin.size()]
	var hair := _hair[(look * 2 + look / 3) % _hair.size()]
	var top: Color = [_blue, _orange, Color(0.62, 0.56, 0.44), COATS[look % COATS.size()]][who]
	var legs := LEGS[look % LEGS.size()]
	var sw := sin(TAU * (float(step) + 0.5) / float(STEPS)) if step >= 0 else 0.0
	b.polygon(Things.oval(Shade.light * 6.0, Vector2(8.0, 12.5), f, 10), Color(0.04, 0.05, 0.07, 0.24))
	for s: float in [-1.0, 1.0]:
		# a leg and its shoe, and the arm that swings against it
		var hip := sd * s * 4.4
		var foot := hip + f * (sw * s * 7.0 + 1.0)
		b.polygon(Things.oval(foot + f * 3.4, Vector2(5.0, 3.4), f, 8), Form.INK)
		b.line(hip, foot + f * 2.0, legs, 5.2)
		var shoulder := sd * s * 9.4
		var hand := shoulder + f * (-sw * s * 7.0) + sd * s * 1.2
		if cheer:
			hand = f * 7.0 + sd * s * 14.5
		elif who == VENDOR or who == SHOPPER:
			hand = f * 10.0 + sd * s * 6.0
		b.line(shoulder, hand, Form.INK, 7.0)
		b.polygon(Things.oval(hand, Vector2(3.5, 3.5), f, 8), Form.INK)
		b.line(shoulder, hand, top.darkened(0.12), 5.0)
		b.polygon(Things.oval(hand, Vector2(2.6, 2.6), f, 8), skin)
	if who == VENDOR:
		# the tray of cans slung from the neck
		b.polygon(Things.bar(f * 13.0, sd, 23.0, 12.0), Form.INK)
		b.polygon(Things.bar(f * 13.0, sd, 21.0, 10.0), Color(0.46, 0.33, 0.20))
		for k in range(4):
			b.polygon(Things.oval(f * 13.0 + sd * (float(k) * 4.6 - 6.9), Vector2(1.9, 1.9), f, 6), Color(0.80, 0.20, 0.18) if k % 2 == 0 else Color(0.90, 0.88, 0.84))
	_round(b, Vector2.ZERO, Vector2(7.2, 11.6), f, top, 14)
	if who == HOME:
		for y: float in [-0.74, -0.25, 0.25, 0.74]:
			var deep := 7.0 * sqrt(1.0 - y * y)
			b.line(sd * 11.6 * y - f * deep, sd * 11.6 * y + f * deep, _claret, 2.8)
	if who == AWAY or (who == HOME and look % 3 != 1):
		# a scarf round the neck, its end over one shoulder
		var knit := _slate if who == AWAY else (_claret.lightened(0.16) if look % 2 == 0 else Color(0.86, 0.72, 0.30))
		b.line(f * 1.0 + sd * 5.0, -f * 7.6 + sd * 7.4, Form.INK, 4.8)
		b.line(f * 1.0 + sd * 5.0, -f * 7.0 + sd * 7.2, knit, 3.4)
		_round(b, f * 1.4, Vector2(5.8, 7.6), f, knit, 10)
	_round(b, f * 1.6, Vector2(6.0, 5.8), f, skin, 12)
	# the hair, or a cap with its peak
	if who == VENDOR:
		b.polygon(Things.oval(f * 6.0, Vector2(4.6, 5.2), f, 8), Form.INK)
		_round(b, f * 0.8, Vector2(5.8, 5.9), f, Color(0.30, 0.32, 0.40), 12)
	else:
		_round(b, f * 0.2, Vector2(5.4, 5.7), f, hair, 12, 0.0)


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


func _canopy(b: ShapeBatch, i: int) -> void:
	var c := Vector2(river.px[i], river.py[i] - 2.0)
	main._brolly_canopy(b, c, CANOPIES[i % CANOPIES.size()], float(i) * 1.7)


# the bar's terrace, once the match is on: a knot of shirts at the window,
# not part of the river and not bodies
const TERRACE: Array[Vector2] = [
	Vector2(400.0, -1860.0), Vector2(438.0, -1910.0), Vector2(392.0, -1970.0),
	Vector2(446.0, -2035.0), Vector2(404.0, -2088.0), Vector2(368.0, -1944.0),
	Vector2(458.0, -1876.0),
]


func _terrace() -> bool:
	return main.match_day != null and main.match_day.phase >= MatchDay.Ph.MATCH


func _terrace_fans(b: ShapeBatch, top: float, bot: float) -> void:
	var i := 0
	for p in TERRACE:
		i += 1
		if p.y < top or p.y > bot:
			continue
		_someone(b, p, Vector2.LEFT, HOME, i, -1.0)
