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
const SOUTH := 92.0    # the house fronts' line, down from the start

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
	# nobody is out over the roofs of the houses at the start line: they step
	# in and out under its awnings
	var bot := minf(cam_y + BAND, float(main.START_Y) + SOUTH)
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
	var o := {"skin": _skin[look % _skin.size()], "hair": _hair[(look * 2 + look / 3) % _hair.size()], "legs": LEGS[look % LEGS.size()],
		"top": [_blue, _orange, Color(0.62, 0.56, 0.44), COATS[look % COATS.size()]][who],
		"arms": NpcFigure.Arms.UP if cheer else (NpcFigure.Arms.READY if who >= VENDOR else NpcFigure.Arms.SIDE)}
	if who == HOME:
		o["stripes"] = _claret
	if who == AWAY or (who == HOME and look % 3 != 1):
		o["scarf"] = _slate if who == AWAY else (_claret.lightened(0.16) if look % 2 == 0 else Color(0.86, 0.72, 0.30))
	if who == VENDOR:
		o["cap"] = Color(0.30, 0.32, 0.40)
	NpcFigure.build_extra(b, f, TAU * (float(step) + 0.5) / float(STEPS) if step >= 0 else -1.0, o)
	if who == VENDOR:
		# the tray of cans slung from the neck
		var sd := f.orthogonal()
		b.polygon(Things.bar(f * 13.0, sd, 23.0, 12.0), Form.INK)
		b.polygon(Things.bar(f * 13.0, sd, 21.0, 10.0), Color(0.46, 0.33, 0.20))
		for k in range(4):
			b.polygon(Things.oval(f * 13.0 + sd * (float(k) * 4.6 - 6.9), Vector2(1.9, 1.9), f, 6), Color(0.80, 0.20, 0.18) if k % 2 == 0 else Color(0.90, 0.88, 0.84))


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
