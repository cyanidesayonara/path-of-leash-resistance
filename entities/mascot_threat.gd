extends Node2D

# The chase threat of Les Atraccions: the park's mascots. Five foam-headed
# characters of the park's own invention, hand in glove across the path, with
# fixed grins and eyes that never blink: the corsair gull, the cowboy sun, the
# prawn, the jungle lizard, and in the middle the biggest, a dog that is not a
# dog. They only want a hug.
#
# What sets them apart: the flop. Every few seconds one spreads its arms and a
# lane fills on the ground ahead of it (FLOP_WARN), then it throws itself down
# the lane on its belly. In the lane is a tumble; a step out of it is a dodge,
# and the mascot is left flat on its foam, getting up.
#
# They are a squad on foot (systems/chase_squad.gd): each runs for its place in
# the line and goes round anything solid. The catch is theirs: a mascot's body
# and gloves, and the linked gloves while the line is together. One that is
# flopping catches nobody: the flop is a knock, the line is the hug.
#
# Implements the standard chase threat interface (setup, advance, caught,
# gap_to, threat_boundary, sweep_junk) so systems/home_chase drives it.

const ShapeBatch := preload("res://systems/shape_batch.gd")
const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const Squad := preload("res://systems/chase_squad.gd")

# the line, west to east; the film draws the same five (intro/film_mascots.gd)
const CAST := ["gull", "sun", "dog", "prawn", "lizard"]
const BODY := {"gull": Color(0.95, 0.95, 0.92), "sun": Color(0.98, 0.74, 0.16), "dog": Color(0.62, 0.40, 0.24),
	"prawn": Color(0.96, 0.48, 0.42), "lizard": Color(0.34, 0.66, 0.32)}
const COSTUME := {"gull": Color(0.16, 0.24, 0.46), "sun": Color(0.50, 0.28, 0.16), "dog": Color(0.80, 0.16, 0.34),
	"prawn": Color(0.16, 0.56, 0.58), "lizard": Color(0.94, 0.62, 0.20)}
const GLOVE := Color(0.97, 0.97, 0.95)
const INK := Color(0.10, 0.08, 0.12)
const TEETH := Color(1.0, 0.99, 0.94)
const WARN := Color(1.0, 0.34, 0.50)

const LINE_BACK := 70.0
const MASCOT_R := 24.0
const MASCOT_REACH := 36.0
const HELD_LINES := ["Hug!", "Smile!", "Wait for me!", "Photo!", "Friends!"]

const SPEED_DEFAULT := 134.0
const SURGE := 0.12
const CATCH_UP := 1.35
const CATCH_UP_GAP := 650.0
const JAM_SECS := 3.0
const CATCH_SPAN := 0.72

const FLOP_FIRST := 2.0
const FLOP_EVERY := 2.8
const FLOP_JITTER := 0.5
const FLOP_WARN := 0.9
const FLOP_SPEED := 840.0          # a belly slide, which the squad's drag stops
const FLOP_LEN := 205.0            # in about this far
const FLOP_W := 60.0
const FLOP_SLIDE := 0.5            # how long of it can hurt
const FLOP_DOWN := 1.5             # flat on its foam, getting up
const FLOP_HIT_R := 40.0
const FLOP_DODGE_R := 120.0
const FLOP_LEAD := 0.45
const FLOP_TURN := 0.55            # how far off straight down the path it aims
const FLOP_NEAR := 40.0
const FLOP_FAR := 360.0

# what they stopped for, while jammed
const SNAG_CAROUSEL := 1
const SNAG_QUEUE := 2
const QUEUE_JAM_Y := -1850.0

var main: Node2D
var speed := SPEED_DEFAULT
var cur_speed := SPEED_DEFAULT
var front_y := 0.0
var cx := 640.0
var half := 260.0
var kind := "mascots"
var rumble := 0.0
var sway := 0.0
var sway_v := 0.0
var heading := 0.0
var jams: Array[Vector2] = []
var jam_t := 0.0
var jam_side := 0.0
var jam_at := Vector2(INF, INF)
var kerb_blocks: Array[Rect2] = []
var jammed_now := false
var freed_now := false

# the flop being telegraphed or under way: {"i", "t", "from", "dir", "slid",
# "near", "hit_dog", "hit_human"}; empty between flops
var flop: Dictionary = {}
var flop_t := FLOP_FIRST
var flop_count := 0
var hits := 0
var dodges := 0
var squad: Squad = Squad.new()


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, squad_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = squad_speed
	cur_speed = squad_speed
	flop = {}
	flop_t = FLOP_FIRST
	position = Vector2(cx, front_y)
	var slots: Array = []
	var mw := half * CATCH_SPAN
	for i in range(CAST.size()):
		slots.append(lerpf(-mw + 30.0, mw - 30.0, float(i) / float(CAST.size() - 1)))
	squad.setup(slots, Vector2(cx, front_y), MASCOT_R, MASCOT_REACH, LINE_BACK)


func advance(delta: float, gap := -1.0, aim := 0.0) -> void:
	rumble += delta
	jammed_now = false
	freed_now = false

	if jam_t > 0.0:
		jam_t -= delta
		cur_speed = 0.0
		if jam_t <= 0.0:
			freed_now = true
		_tick_flop(delta)
		_tick_squad(delta)
		return

	var mult := 1.0 + SURGE * sin(rumble * 1.8) * 0.5
	if gap > CATCH_UP_GAP:
		mult = maxf(mult, CATCH_UP)
	# the line waits for whoever is held up, or flat on the ground
	cur_speed = speed * mult * squad.pace()
	front_y += cur_speed * delta

	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			# nobody flops from a ride
			if not flop.is_empty() and not bool(flop["slid"]):
				flop = {}
			break

	var target_sway: float = clampf(aim, -half * 0.4, half * 0.4)
	sway_v += (target_sway - sway) * 2.2 * delta
	sway_v *= exp(-3.8 * delta)
	sway += sway_v * delta

	if not jammed():
		flop_t -= delta
		if flop_t <= 0.0 and flop.is_empty():
			_start_flop()
	_tick_flop(delta)
	position = Vector2(cx + sway, front_y)
	_tick_squad(delta)


func _tick_squad(delta: float) -> void:
	if main != null:
		squad.run(main, delta, Vector2(cx + sway, front_y), cur_speed, true, HELD_LINES, true, I18n.t("w_eww"))
	queue_redraw()


func jammed() -> bool:
	return jam_t > 0.0


# the member who is off its feet, out of the line and catching nobody
func flopped() -> int:
	return int(flop["i"]) if not flop.is_empty() and bool(flop["slid"]) else -1


func _front() -> float:
	var y := -INF
	var out := flopped()
	for i in range(squad.members.size()):
		if i != out:
			y = maxf(y, (squad.members[i]["pos"] as Vector2).y + MASCOT_REACH)
	return y


func threat_boundary() -> float:
	return _front()


func gap_to(p: Vector2) -> float:
	return p.y - _front()


func caught(p: Vector2) -> bool:
	var out := flopped()
	if out < 0:
		return squad.caught(p)
	for i in range(squad.members.size()):
		if i == out:
			continue
		var q: Vector2 = squad.members[i]["pos"]
		if Geometry2D.get_closest_point_to_segment(p, q, q + Vector2(0.0, MASCOT_REACH)).distance_to(p) < MASCOT_R + 6.0:
			return true
		if i + 1 < squad.members.size() and i + 1 != out and squad.belt_held(i):
			var a := q + Vector2(0.0, MASCOT_REACH * 0.6)
			var b := (squad.members[i + 1]["pos"] as Vector2) + Vector2(0.0, MASCOT_REACH * 0.6)
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < Squad.BELT_REACH:
				return true
	return p.y < squad.rear() - Squad.BEHIND


func sweep_junk(junk: Array) -> int:
	return squad.sweep_junk(junk)


# a continue put the line back: nobody is mid-flop
func continued() -> void:
	flop = {}
	flop_t = FLOP_FIRST


# --- the flop -------------------------------------------------------------------

# the next one, by turns at the dog and at your human, from whoever in the line
# is nearest across the path
func _start_flop() -> void:
	flop_t = 0.4
	if main == null or squad.members.is_empty():
		return
	var who: Node2D = main.dog if flop_count % 2 == 0 else main.human
	var at: Vector2 = who.global_position + (who.velocity as Vector2) * FLOP_LEAD
	var best := -1
	for i in range(squad.members.size()):
		var mb: Dictionary = squad.members[i]
		if float(mb["stuck_t"]) > 0.3 or float(mb["slip_t"]) > 0.0 or squad.clambering(i):
			continue
		if best < 0 or absf((mb["pos"] as Vector2).x - at.x) < absf((squad.members[best]["pos"] as Vector2).x - at.x):
			best = i
	if best < 0:
		return
	# the line runs on while it winds up: the lane starts where it will be
	var from := (squad.members[best]["pos"] as Vector2) + Vector2(0.0, cur_speed * FLOP_WARN)
	var to := at - from
	if to.y < FLOP_NEAR or to.length() > FLOP_FAR:
		return
	var ang := clampf(wrapf(to.angle() - PI * 0.5, -PI, PI), -FLOP_TURN, FLOP_TURN)
	flop = {"i": best, "t": 0.0, "from": from, "dir": Vector2.DOWN.rotated(ang), "slid": false,
		"near": INF, "hit_dog": false, "hit_human": false}
	flop_count += 1
	if Sfx != null:
		Sfx.play("whoop", 0.88, -5.0)


func _tick_flop(delta: float) -> void:
	if flop.is_empty():
		return
	flop["t"] = float(flop["t"]) + delta
	var mb: Dictionary = squad.members[int(flop["i"])]
	if not bool(flop["slid"]):
		if float(flop["t"]) < FLOP_WARN:
			return
		flop["slid"] = true
		flop["t"] = 0.0
		# carried on its belly by the squad's own skid, round nothing, over nothing
		mb["vel"] = (flop["dir"] as Vector2) * FLOP_SPEED
		mb["slip_t"] = FLOP_DOWN
		mb["said"] = true
		if Sfx != null:
			Sfx.play("squelch", 0.85, -3.0)
		return
	var p: Vector2 = mb["pos"]
	if float(flop["t"]) <= FLOP_SLIDE:
		_flop_touch(p)
	elif float(flop["near"]) < INF:
		_end_slide()
	if float(flop["t"]) >= FLOP_DOWN:
		flop = {}
		flop_t = FLOP_EVERY - FLOP_DOWN + FLOP_JITTER * sin(float(flop_count) * 2.7)


func _flop_touch(p: Vector2) -> void:
	if main == null or bool(main.auto_walk):
		return
	var dp: Vector2 = main.dog.global_position
	var hp: Vector2 = main.human.global_position
	flop["near"] = minf(float(flop["near"]), minf(dp.distance_to(p), hp.distance_to(p)))
	if not bool(flop["hit_dog"]) and dp.distance_to(p) <= FLOP_HIT_R:
		flop["hit_dog"] = true
		_count_hit()
		main.dog.knocked(_shove(dp, p), "mascot")
		main.float_text(dp + Vector2(0.0, -30.0), I18n.t("w_oof"), Color(1.0, 0.4, 0.3))
	if not bool(flop["hit_human"]) and hp.distance_to(p) <= FLOP_HIT_R:
		flop["hit_human"] = true
		_count_hit()
		main.human.bumped(_shove(hp, p))
		main.float_text(hp + Vector2(0.0, -30.0), I18n.t("w_no_photos_please"), Color(1.0, 0.94, 0.90), main.POP_SAY)


# bowled on down the path, away from the line rather than back into it
func _shove(at: Vector2, from: Vector2) -> Vector2:
	var away := (at - from).normalized() if at.distance_to(from) > 1.0 else Vector2.ZERO
	return (away + (flop["dir"] as Vector2) * 1.5).normalized()


func _count_hit() -> void:
	hits += 1
	main.atraccions_flop_hits += 1


func _end_slide() -> void:
	var near: float = flop["near"]
	flop["near"] = INF
	if bool(flop["hit_dog"]) or bool(flop["hit_human"]) or near > FLOP_DODGE_R:
		return
	dodges += 1
	main.atraccions_flop_dodges += 1
	main.combo.add("HUG DODGE", 1)
	main.award_points(1, I18n.t("w_dodged_1"))


func flop_end() -> Vector2:
	return (flop["from"] as Vector2) + (flop["dir"] as Vector2) * FLOP_LEN


# the banner's cue: a lane is filling on one of the pair
func flop_warning() -> bool:
	if main == null or flop.is_empty() or bool(flop["slid"]):
		return false
	for who: Node2D in [main.dog, main.human]:
		var q := Geometry2D.get_closest_point_to_segment(who.global_position, flop["from"], flop_end())
		if q.distance_to(who.global_position) < FLOP_DODGE_R:
			return true
	return false


# --- drawing ---------------------------------------------------------------------

func _draw() -> void:
	var b := ShapeBatch.new(self)
	if not flop.is_empty() and not bool(flop["slid"]):
		_draw_lane(b)
	var snag := 0
	if jam_t > 0.0:
		snag = SNAG_QUEUE if absf(jam_at.y - QUEUE_JAM_Y) < 80.0 else SNAG_CAROUSEL
	var spots: Array[Vector2] = []
	var moods: Array[float] = []
	var links: Array[bool] = []
	var winding := int(flop["i"]) if not flop.is_empty() and not bool(flop["slid"]) else -1
	var out := flopped()
	for i in range(squad.members.size()):
		spots.append((squad.members[i]["pos"] as Vector2) - global_position)
		moods.append(1.0 if i == winding else (2.0 if i == out or squad.slipping(i) else 0.0))
		links.append(squad.belt_held(i) and i != out and i + 1 != out)
	var out_dir: Vector2 = flop["dir"] if out >= 0 else Vector2.DOWN
	paint_line(b, spots, moods, links, out_dir, rumble, snag)
	b.flush()


func _draw_lane(b: ShapeBatch) -> void:
	var k := clampf(float(flop["t"]) / FLOP_WARN, 0.0, 1.0)
	var pulse := 0.5 + 0.5 * sin(rumble * 14.0)
	var from := (flop["from"] as Vector2) - global_position
	var to := flop_end() - global_position
	var side := (flop["dir"] as Vector2).orthogonal() * FLOP_W * 0.5
	b.line(from, to, Color(WARN, 0.16 + 0.08 * pulse), FLOP_W)
	b.line(from, from.lerp(to, maxf(k, 0.02)), Color(WARN, 0.30), FLOP_W)
	b.circle(to, FLOP_W * 0.5, Color(WARN, 0.16 + 0.16 * k))
	for sd: float in [-1.0, 1.0]:
		b.line(from + side * sd, to + side * sd, Color(1.0, 0.86, 0.92, 0.85), 2.5)
	# a heart, where it means to land
	_heart(b, to, 11.0 + 5.0 * k, Color(1.0, 0.36, 0.52, 0.5 + 0.4 * k))


static func _heart(b: ShapeBatch, at: Vector2, r: float, col: Color) -> void:
	for s: float in [-1.0, 1.0]:
		b.circle(at + Vector2(s * r * 0.5, -r * 0.3), r * 0.58, col)
	b.polygon(PackedVector2Array([at + Vector2(-r, -r * 0.1), at + Vector2(r, -r * 0.1), at + Vector2(0.0, r * 1.1)]), col)


# The line where it is (`spots`, local): `moods` 0 running, 1 winding up with
# its arms wide, 2 flat on its belly; `links[i]` gloves linked between i and
# i + 1; `snag` what they have stopped for.
static func paint_line(b: ShapeBatch, spots: Array[Vector2], moods: Array[float], links: Array[bool], out_dir: Vector2,
		t: float, snag := 0) -> void:
	var at_: Array[Vector2] = []
	for i in range(spots.size()):
		var p := spots[i]
		if snag == SNAG_CAROUSEL:
			# up and down, as on the horses
			p += Vector2(sin(t * 2.6 + float(i) * 1.3) * 5.0, sin(t * 4.0 + float(i) * 1.6) * 8.0)
		elif snag == SNAG_QUEUE:
			p += Vector2(0.0, absf(sin(t * 6.0 + float(i))) * -2.0)
		elif moods[i] < 2.0:
			p += Vector2(sin(t * 6.5 + float(i) * 1.7) * 3.5, absf(sin(t * 13.0 + float(i) * 1.7)) * -5.0)
		at_.append(p)
	for i in range(at_.size() - 1):
		if links[i] and snag == 0:
			var l := at_[i] + Vector2(20.0, 14.0)
			var r := at_[i + 1] + Vector2(-20.0, 14.0)
			var held := [[l, 4.2, GLOVE, GLOVE.darkened(0.08)], [r, 4.2, GLOVE, GLOVE.darkened(0.08)]]
			Form.outline(b, held, 2.0, INK)
			Form.tube(b, held, 0.1, 0.36)
	for i in range(at_.size()):
		var who := String(CAST[i % CAST.size()])
		if moods[i] >= 2.0:
			paint_flat(b, at_[i], who, out_dir, t)
		else:
			paint_mascot(b, at_[i], who, t + float(i) * 0.7, moods[i], 1.16 if who == "dog" else 1.0)
	if snag == SNAG_QUEUE and not at_.is_empty():
		# the rope they would never dream of stepping over
		var y := at_[at_.size() / 2].y + 44.0
		var x0 := at_[0].x - 24.0
		var x1 := at_[at_.size() - 1].x + 24.0
		for k in range(6):
			var px := lerpf(x0, x1, float(k) / 5.0)
			if k < 5:
				var nx := lerpf(x0, x1, float(k + 1) / 5.0)
				b.line(Vector2(px, y), Vector2((px + nx) * 0.5, y + 10.0), Color(0.70, 0.18, 0.20), 5.0)
				b.line(Vector2((px + nx) * 0.5, y + 10.0), Vector2(nx, y), Color(0.70, 0.18, 0.20), 5.0)
			b.circle(Vector2(px, y), 7.0, INK)
			b.circle(Vector2(px, y), 5.0, Color(0.90, 0.74, 0.30))
	elif snag == SNAG_CAROUSEL:
		for i in range(at_.size()):
			var p := at_[i]
			b.line(p + Vector2(0.0, -34.0), p + Vector2(0.0, -70.0), Color(0.94, 0.78, 0.34), 5.0)
			for q in range(2):
				var f := fposmod(t * 0.9 + float(i) * 0.23 + float(q) * 0.5, 1.0)
				b.circle(p + Vector2(18.0 - float(q) * 34.0 + sin(f * 8.0) * 6.0, -40.0 - f * 34.0), 3.4, Color(1.0, 0.92, 0.50, 1.0 - f))


# one mascot from above, running south at you. `arms` 0 linked, 1 flung wide.
static func paint_mascot(b: ShapeBatch, p: Vector2, who: String, t: float, arms: float, k := 1.0) -> void:
	var body: Color = BODY[who]
	var cos_: Color = COSTUME[who]
	var from := b.size()
	b.glow(p + Vector2(7.0, 11.0), 42.0, Color(0.04, 0.05, 0.10, 0.38), 0.45)
	# big shoes slapping along
	for s: float in [-1.0, 1.0]:
		_shoe(b, p + Vector2(s * 10.0, 18.0 + sin(t * 13.0 + s * PI * 0.5) * 9.0), Vector2.DOWN)
	b.rigid(hash(["mascot suit", who]), p + Vector2(0.0, -2.0), Vector2.DOWN, _build_suit.bind(cos_))
	for s: float in [-1.0, 1.0]:
		var wave := sin(t * 9.0 + s) * 3.0
		var hand := p + Vector2(s * lerpf(22.0, 46.0, arms), lerpf(16.0, 12.0, arms) + wave)
		_arm(b, p + Vector2(s * 18.0, 0.0), hand, cos_, Vector2(s * 0.5 * arms, 1.0).normalized())
	b.grow(from, p, k)
	_head(b, p + Vector2(0.0, 2.0) * k, who, body, t, k * (1.0 + 0.08 * arms))


# the plush body: shoulders, a fold down the back and two buttons
static func _build_suit(b: ShapeBatch, _fwd: Vector2, col: Color) -> void:
	var rows: Array = []
	for i in range(13):
		var a := PI * (float(i) / 12.0 - 0.5)
		rows.append([Vector2(sin(a) * 25.5, 0.0), pow(maxf(cos(a), 0.0), 0.7) * 15.5, col, col.darkened(0.10)])
	Form.outline(b, rows, 2.4, INK)
	Form.tube(b, rows, 0.20, 0.46)
	b.line(Vector2(0.0, -14.0), Vector2(0.0, 0.0), col.darkened(0.30), 1.4)
	for s: float in [-1.0, 1.0]:
		b.line(Vector2(s * 15.0, -10.0), Vector2(s * 12.0, 2.0), col.darkened(0.24), 1.2)


static func _shoe(b: ShapeBatch, at: Vector2, fwd: Vector2) -> void:
	b.rigid(hash("mascot shoe"), at, fwd, _build_shoe, true)


static func _build_shoe(b: ShapeBatch, fwd: Vector2) -> void:
	var at := Vector2.ZERO
	var red := Color(0.86, 0.20, 0.24)
	b.polygon(Things.oval(at, Vector2(12.2, 8.4), fwd), INK)
	Form.lump(b, at, Vector2(10.0, 6.4), fwd, red, red.darkened(0.12), 0.32, 0.44)
	Form.lump(b, at + fwd * 6.2, Vector2(3.6, 5.0), fwd, Color(0.98, 0.94, 0.88), Color(0.90, 0.84, 0.78), 0.1, 0.3)


# a stuffed sleeve and the glove at its end, three fat fingers and a thumb
static func _arm(b: ShapeBatch, shoulder: Vector2, hand: Vector2, col: Color, point: Vector2) -> void:
	# the pose to the pixel, so a wave is a handful of drawings
	var to := hand - shoulder
	var x := roundf(to.dot(point))
	var y := roundf(to.dot(point.orthogonal()))
	b.rigid(hash(["mascot arm", x, y, col]), hand, point, _build_arm.bind(Vector2(x, y), col), true)


static func _build_arm(b: ShapeBatch, point: Vector2, to: Vector2, col: Color) -> void:
	var hand := Vector2.ZERO
	var shoulder := -(point * to.x + point.orthogonal() * to.y)
	var rows := [[shoulder, 6.4, col, col.darkened(0.10)], [shoulder.lerp(hand, 0.6), 5.4, col, col.darkened(0.10)], [hand, 5.0, col, col.darkened(0.10)]]
	Form.outline(b, rows, 1.9, INK)
	Form.tube(b, rows, 0.20, 0.44)
	var sd := point.orthogonal()
	var tips: Array[Vector2] = []
	for f in range(3):
		tips.append(hand + point.rotated((float(f) - 1.0) * 0.62) * 8.8)
	tips.append(hand + sd * signf(sd.dot(shoulder - hand)) * 6.6)
	for q: Vector2 in tips:
		b.circle(q, 5.4, INK)
	b.circle(hand, 9.2, INK)
	for q: Vector2 in tips:
		Form.lump(b, q, Vector2(3.6, 3.6), point, GLOVE, GLOVE.darkened(0.06), 0.05, 0.32)
	Form.lump(b, hand, Vector2(7.2, 7.2), point, GLOVE, GLOVE.darkened(0.06), 0.05, 0.30)
	for f: float in [-1.0, 0.0, 1.0]:
		b.line(hand + sd * f * 2.8 - point * 3.0, hand + sd * f * 2.8 + point * 1.0, Color(INK, 0.55), 1.0)


# flat on its belly, sliding or lying there, arms out ahead, feet kicking
static func paint_flat(b: ShapeBatch, p: Vector2, who: String, dir: Vector2, t: float) -> void:
	var f := dir
	var s := f.orthogonal()
	var cos_: Color = COSTUME[who]
	b.glow(p + Vector2(4.0, 7.0), 46.0, Color(0.04, 0.05, 0.10, 0.36), 0.5)
	for sd: float in [-1.0, 1.0]:
		var kick := sin(t * 16.0 + sd) * 6.0
		var leg := [[p - f * 18.0 + s * sd * 9.0, 6.0, cos_, cos_.darkened(0.1)], [p - f * (40.0 + kick) + s * sd * 12.0, 5.0, cos_, cos_.darkened(0.1)]]
		Form.outline(b, leg, 1.9, INK)
		Form.tube(b, leg, 0.2, 0.44)
		_shoe(b, p - f * (46.0 + kick) + s * sd * 12.0, -f)
		_arm(b, p + f * 6.0 + s * sd * 16.0, p + f * 34.0 + s * sd * (24.0 + sin(t * 12.0 + sd) * 4.0), cos_, f)
	var torso := Form.smooth([[p - f * 40.0, 7.0, cos_, cos_.darkened(0.1)], [p - f * 32.0, 16.0, cos_, cos_.darkened(0.1)], [p - f * 14.0, 19.0, cos_, cos_.darkened(0.1)],
		[p + f * 8.0, 17.0, cos_, cos_.darkened(0.1)]], 3)
	Form.outline(b, torso, 2.4, INK)
	Form.tube(b, torso, 0.2, 0.46)
	_head(b, p + f * 24.0, who, BODY[who], t, 1.0)


# the foam head: too big, too round, the grin stitched on, the eyes wide.
# What flaps and sways is drawn each frame; the rest is one rigid piece.
static func _head(b: ShapeBatch, p: Vector2, who: String, body: Color, t: float, k: float) -> void:
	var from := b.size()
	match who:
		"dog":
			for s: float in [-1.0, 1.0]:
				var flap := sin(t * 11.0 + s) * 4.0
				flap = roundf(flap)
				b.rigid(hash(["mascot ear", s, flap]), p, Vector2.DOWN, _build_ear.bind(s, flap), true)
		"prawn":
			for s: float in [-1.0, 1.0]:
				var sway := sin(t * 5.0 + s) * 8.0
				sway = roundf(sway)
				b.rigid(hash(["mascot feeler", s, sway]), p, Vector2.DOWN, _build_feeler.bind(s, sway, body), true)
	b.rigid(hash(["mascot head", who]), p, Vector2.DOWN.rotated(sin(t * 2.0) * 0.05), _build_foam.bind(who, body))
	b.grow(from, p, k)


# a point of `who`'s crown, from the head's middle along `d`
static func _spike(b: ShapeBatch, d: Vector2, w: float, l: float, col: Color) -> void:
	var rows := [[d * 19.0, w, col, col.darkened(0.12)], [d * (24.0 + l * 0.4), w * 0.62, col, col.darkened(0.12)], [d * (24.0 + l), 0.4, col, col.darkened(0.12)]]
	Form.outline(b, rows, 2.0, INK)
	Form.tube(b, rows, 0.24, 0.42)


static func _build_foam(b: ShapeBatch, fwd: Vector2, who: String, body: Color) -> void:
	# built facing down, then turned the little it nods
	var from := b.size()
	match who:
		"sun":
			for i in range(12):
				_spike(b, Vector2.from_angle(float(i) * TAU / 12.0), 6.4 if i % 2 == 0 else 5.0, 13.0 if i % 2 == 0 else 8.0, Color(0.98, 0.58, 0.14))
		"lizard":
			for i in range(5):
				_spike(b, Vector2.from_angle(-PI * 0.5 + (float(i) - 2.0) * 0.44), 7.0, 17.0 - absf(float(i) - 2.0) * 3.0, Color(0.92, 0.32, 0.48))
	b.circle(Vector2.ZERO, 27.6, INK)
	Form.lump(b, Vector2.ZERO, Vector2(25.0, 25.0), Vector2.DOWN, body, body.darkened(0.10), 0.22, 0.48)
	b.glow(Form.LIGHT * 13.0, 11.0, Color(1, 1, 1, 0.34), 0.1)
	# what each wears on it
	match who:
		"gull":
			var navy := Color(0.15, 0.22, 0.44)
			var gold := Color(0.96, 0.78, 0.24)
			for k in range(3):
				Form.lock(b, Vector2(-5.0 + float(k) * 5.0, -14.0), Vector2(-0.4 + float(k) * 0.4, 1.0).normalized(), 9.0, 4.0, body.darkened(0.10))
			Things.card(b, PackedVector2Array([Vector2(-31.0, -4.0), Vector2(-18.0, -22.0), Vector2(0.0, -34.0), Vector2(18.0, -22.0), Vector2(31.0, -4.0), Vector2(0.0, -14.0)]), navy, 2.2)
			b.shaded(PackedVector2Array([Vector2(-31.0, -4.0), Vector2(-18.0, -22.0), Vector2(0.0, -34.0), Vector2(0.0, -14.0)]),
				PackedColorArray([navy.lightened(0.10), navy.lightened(0.24), navy.lightened(0.20), navy.lightened(0.05)]))
			for s: float in [-1.0, 1.0]:
				b.line(Vector2(s * 28.0, -6.6), Vector2(0.0, -17.0), gold, 2.2)
			Things.ball(b, Vector2(0.0, -21.5), 3.2, gold, 0.34, 1.2)
		"sun":
			# a flat cap, well down
			var tweed := Color(0.52, 0.31, 0.17)
			b.polygon(Things.oval(Vector2(0.0, -7.0), Vector2(9.4, 25.0), Vector2.DOWN, 20), INK)
			Form.lump(b, Vector2(0.0, -7.0), Vector2(7.4, 23.0), Vector2.DOWN, tweed.darkened(0.2), tweed.darkened(0.3), 0.14, 0.4)
			b.polygon(Things.oval(Vector2(0.0, -15.0), Vector2(14.4, 26.4), Vector2.DOWN, 20), INK)
			Form.lump(b, Vector2(0.0, -15.0), Vector2(12.2, 24.2), Vector2.DOWN, tweed.lightened(0.06), tweed, 0.2, 0.44)
			for k: float in [-0.6, -0.2, 0.2, 0.6]:
				b.line(Vector2(k * 14.0, -25.0), Vector2(k * 32.0, -8.0), tweed.darkened(0.26), 1.0)
			Things.ball(b, Vector2(0.0, -18.0), 2.6, tweed, 0.24, 0.8)
		"dog":
			Form.lump(b, Vector2(0.0, -14.0), Vector2(9.0, 6.0), Vector2.DOWN, body.lightened(0.16), body.lightened(0.04), 0.1, 0.2)
			for s: float in [-1.0, 1.0]:
				Form.lump(b, Vector2(s * 7.4, 11.0), Vector2(10.4, 10.0), Vector2.DOWN, Color(0.90, 0.75, 0.55), Color(0.82, 0.64, 0.44), 0.12, 0.3)
		"prawn":
			for i in range(4):
				var w := 17.0 - float(i) * 2.0
				var y := -7.0 - float(i) * 4.6
				b.arc(Vector2(0.0, y - 12.0), w, PI * 0.5 - 0.95, PI * 0.5 + 0.95, 9, body.darkened(0.30), 2.0)
				b.arc(Vector2(0.0, y - 10.4), w, PI * 0.5 - 0.85, PI * 0.5 + 0.85, 9, body.lightened(0.24), 1.0)
		"lizard":
			for q: Vector3 in [Vector3(-13, -11, 3.4), Vector3(-5, -16, 4.0), Vector3(5, -12, 2.8), Vector3(13, -13, 3.6), Vector3(-18, 3, 2.4), Vector3(19, 2, 2.8), Vector3(0, -21, 2.6)]:
				Form.lump(b, Vector2(q.x, q.y), Vector2(q.z, q.z * 1.15), Vector2.DOWN, body.darkened(0.28), body.darkened(0.34), 0.1, 0.3)
	# the eyes: white saucers, the pupils tiny and fixed on you
	var up := 0.0 if who == "dog" else 1.0
	for s: float in [-1.0, 1.0]:
		var e := Vector2(s * 9.5, -1.0 + up)
		b.circle(e, 8.9, INK)
		Form.lump(b, e, Vector2(7.2, 7.2), Vector2.DOWN, Color.WHITE, Color(0.93, 0.93, 0.97), 0.0, 0.26)
		b.circle(e + Vector2(-s * 1.2, 2.0), 2.7, INK)
		b.circle(e + Vector2(-s * 1.2 - 0.9, 1.1), 0.9, Color.WHITE)
	if who == "gull":
		var beak := Color(0.98, 0.68, 0.18)
		b.line(Vector2(-13.0, 13.0), Vector2(13.0, 13.0), INK, 2.4)
		var rows := Form.smooth([[Vector2(0.0, 6.0), 5.0, beak, beak.darkened(0.12)], [Vector2(0.0, 12.0), 7.0, beak, beak.darkened(0.12)], [Vector2(0.0, 22.0), 4.0, beak, beak.darkened(0.12)],
			[Vector2(0.0, 28.0), 1.0, beak, beak.darkened(0.12)]], 3)
		Form.outline(b, rows, 2.0, INK)
		Form.tube(b, rows, 0.26, 0.44)
		b.circle(Vector2(0.0, 22.0), 2.0, Color(0.88, 0.24, 0.16))
		for s: float in [-1.0, 1.0]:
			b.line(Vector2(s * 2.0, 10.0), Vector2(s * 2.0, 12.6), INK, 1.2)
	else:
		if who == "dog":
			b.polygon(Things.oval(Vector2(0.0, 6.0), Vector2(5.4, 7.4), Vector2.DOWN), INK)
			b.ellipse(Vector2(-2.2, 4.0), 2.2, 1.2, Color(1, 1, 1, 0.6))
		# the grin, ear to ear, every tooth showing
		var y := 13.0 if who == "dog" else 11.0
		var grin := PackedVector2Array()
		for i in range(9):
			var u := float(i) / 8.0 * 2.0 - 1.0
			grin.append(Vector2(u * 17.0, y + 4.0 - u * u * 6.0))
		for i in range(8, -1, -1):
			var u := float(i) / 8.0 * 2.0 - 1.0
			grin.append(Vector2(u * 16.0, y + 13.0 - u * u * 12.0))
		b.polygon(grin, INK)
		for i in range(7):
			var u := (float(i) + 0.5) / 7.0 * 2.0 - 1.0
			var q := Vector2(u * 12.8, y + 8.0 - u * u * 8.6)
			var h := 3.0 - 1.1 * u * u
			Things.card(b, PackedVector2Array([q + Vector2(-1.65, -h), q + Vector2(1.65, -h), q + Vector2(1.5, h), q + Vector2(-1.5, h)]), TEETH, 0.0)
		for s: float in [-1.0, 1.0]:
			b.glow(Vector2(s * 17.0, y - 1.0), 6.0, Color(0.96, 0.30, 0.36, 0.40), 0.1)
	# built facing down: turn it to the way it was asked for
	b.turn(from, fwd.angle() - PI * 0.5)


static func _build_ear(b: ShapeBatch, _fwd: Vector2, s: float, flap: float) -> void:
	var brown := Color(0.42, 0.25, 0.15)
	var ear := Form.smooth([[Vector2(s * 16.0, -15.0), 6.0, brown, brown.darkened(0.12)], [Vector2(s * (29.0 + flap * 0.5), -6.0), 9.5, brown, brown.darkened(0.12)],
		[Vector2(s * (34.0 + flap), 12.0), 9.0, brown, brown.darkened(0.12)], [Vector2(s * (33.0 + flap), 21.0), 3.0, brown, brown.darkened(0.12)]], 3)
	Form.outline(b, ear, 2.4, INK)
	Form.tube(b, ear, 0.2, 0.46)


static func _build_feeler(b: ShapeBatch, _fwd: Vector2, s: float, sway: float, body: Color) -> void:
	var feeler := Form.smooth([[Vector2(s * 8.0, -16.0), 3.0, body, body.darkened(0.12)], [Vector2(s * 21.0 + sway * 0.7, -40.0), 2.2, body, body.darkened(0.12)],
		[Vector2(s * 42.0 + sway, -52.0), 0.6, body, body.darkened(0.12)]], 4)
	Form.outline(b, feeler, 1.6, INK)
	Form.tube(b, feeler, 0.24, 0.4)
