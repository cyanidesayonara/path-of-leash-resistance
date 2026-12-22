extends Node2D

# The Correfoc festival pursuers for Walk 26: Festa de Gràcia.
# A troupe of festive fire devils (Colla de Diables de Gràcia) with sparklers,
# pitchforks (maces de foc), and a paper-mâché fire dragon (Drac de Gràcia).
# They are on foot (systems/chase_squad.gd), the dragon in the middle of the
# line: each runs for their place and goes round anything solid, kicks
# litter aside, skids in what she left lying, and the line waits for whoever
# is held up. The catch is theirs: a body and its fork, and the line while it
# holds together.
# Implements the standard chase threat interface (setup, advance, caught,
# gap_to, threat_boundary, sweep_junk) so systems/home_chase drives it.

const ShapeBatch := preload("res://systems/shape_batch.gd")
const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")

const DEVIL_RED := Color(0.85, 0.18, 0.14)
const DEVIL_BLACK := Color(0.12, 0.12, 0.15)
const DEVIL_HORN := Color(0.92, 0.88, 0.60)
const DRAGON_GREEN := Color(0.22, 0.56, 0.28)
const DRAGON_BELLY := Color(0.78, 0.72, 0.35)
const DRAGON_EYE := Color(0.95, 0.25, 0.15)
const SPARK_YELLOW := Color(0.98, 0.94, 0.40)
const SPARK_ORANGE := Color(0.96, 0.52, 0.12)
const DRUM_WOOD := Color(0.55, 0.38, 0.22)
const DRUM_HEAD := Color(0.92, 0.90, 0.85)
const SMOKE := Color(0.62, 0.60, 0.62, 0.30)
const SHADOW := Color(0.04, 0.05, 0.08, 0.22)
# across the street, the middle ones left out for the dragon
const DEVILS := 7
const DEVIL_R := 22.0
const SkyLook := preload("res://systems/sky.gd")
const DEVIL_REACH := 36.0
# the firelight the forks throw on the paving, as in the film
const FIRELIGHT := Color(1.0, 0.56, 0.18)
const FIRE_POOL := 90.0         # the fork and its fountain, ahead of the body
const DEVIL_BACK := 62.0
const DRAC_POSES := 48             # how finely his sway is cut: each is drawn once
const DRAGON := 3                 # the middle of the line
const HELD_LINES := ["Make way!", "Mind the sparks!", "Coming through!", "Out of the road!"]
const Squad := preload("res://systems/chase_squad.gd")


const SURGE := 0.25
const CATCH_UP := 1.35
const JAM_SECS := 3.0

var main: Node2D
var speed := 140.0
var cur_speed := 140.0
var front_y := 0.0
var cx := 640.0
var half := 220.0
var rumble := 0.0
var kind := "correfoc"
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
var squad = Squad.new()


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, correfoc_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = correfoc_speed
	cur_speed = correfoc_speed
	var slots: Array = []
	for i in range(DEVILS):
		slots.append((float(i) / float(DEVILS - 1) * 2.0 - 1.0) * half * 0.82)
	squad.setup(slots, Vector2(cx, front_y), DEVIL_R, DEVIL_REACH, DEVIL_BACK)


func advance(delta: float, gap := -1.0, aim := 0.0) -> void:
	jammed_now = false
	freed_now = false
	if jam_t > 0.0:
		jam_t = maxf(0.0, jam_t - delta)
		if jam_t == 0.0:
			freed_now = true
			jam_at = Vector2(INF, INF)
		_run(delta)
		queue_redraw()
		return

	# Speed scales slightly with distance to keep tension
	if gap > 0.0:
		var target_speed := speed
		if gap > 450.0:
			target_speed = speed * CATCH_UP
		elif gap < 220.0:
			target_speed = speed * 0.92
		cur_speed = move_toward(cur_speed, target_speed, speed * SURGE * delta * 2.0)
	else:
		cur_speed = speed

	# the line waits for whoever is held up on something
	cur_speed *= squad.pace()
	front_y += cur_speed * delta

	# a respite holds the troupe once, then it is behind them
	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			break

	# Gentle festive swaying
	sway_v += (aim - sway) * 4.0 * delta
	sway_v *= exp(-3.0 * delta)
	sway += sway_v * delta
	sway = clampf(sway, -half * 0.45, half * 0.45)
	_run(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if main != null:
		squad.run(main, delta, Vector2(cx + sway, front_y), cur_speed if jam_t <= 0.0 else 0.0, true, HELD_LINES, true, "Eww!")


func threat_boundary() -> float:
	return squad.front()


# a body and its fork, the line while it holds, or behind the whole troupe
# (whoever slipped by was in the sparks)
func caught(pos: Vector2) -> bool:
	return squad.caught(pos)


func gap_to(p: Vector2) -> float:
	return p.y - squad.front()


func jammed() -> bool:
	return jam_t > 0.0


func jam_remaining() -> float:
	return jam_t


func set_kerb_blocks(blocks: Array[Rect2]) -> void:
	kerb_blocks = blocks


func sweep_junk(junk: Array) -> int:
	return squad.sweep_junk(junk)


# Seen from above, coming south: the smoke they leave, the dragon down the
# middle breathing sparks at the street ahead, and a line of devils across the
# street, each spinning a sparkler on a pole. Everything sits north of the
# front (y <= 0), where caught() reaches.
# a light's colour drawn so it shows as itself under the night's tint, as the
# lamps do (systems/sky.gd light)
func _lit(col: Color) -> Color:
	if main == null or main.get("night_cm") == null:
		return col
	return SkyLook.light(col, (main.night_cm as CanvasModulate).color)


func _draw() -> void:
	var b := ShapeBatch.new()
	# home_chase keeps the node at (walk_cx, front_y); each of them is drawn
	# where they really are (systems/chase_squad.gd)
	var c := Vector2(cx + sway, front_y) - global_position
	var t := float(AnimClock.msec()) * 0.001
	var reach := half * 0.82

	# smoke hanging behind the troupe
	for i in range(7):
		var sx := (float(i) / 6.0 - 0.5) * reach * 2.0
		var drift := sin(t * 0.7 + float(i) * 1.9) * 10.0
		Look.puff(b, c + Vector2(sx + drift, -150.0 - float(i % 3) * 14.0), 58.0, SMOKE)
	for i in range(5):
		var sx := (float(i) / 4.0 - 0.5) * reach * 1.6
		Look.puff(b, c + Vector2(sx, -108.0 + sin(t + float(i)) * 6.0), 44.0, SMOKE.lightened(0.08))

	# the firelight each fork throws on the paving round it, and the Drac's
	# jaws on the street ahead: the night street lit only where they are
	for i in range(DEVILS):
		if i >= squad.members.size():
			continue
		var lp: Vector2 = (squad.members[i]["pos"] as Vector2) - global_position
		var flick := 0.8 + 0.2 * sin(t * 19.0 + float(i) * 2.1)
		var pool := lp + (Vector2(0.0, DEVIL_BACK + 4.0) if i == DRAGON else Vector2(0.0, 36.0))
		b.glow(pool, FIRE_POOL, _lit(Color(FIRELIGHT, 0.5 * flick)), 0.2)

	# the dragon runs in the middle of the line, where its member is
	if squad.members.size() > DRAGON:
		c = (squad.members[DRAGON]["pos"] as Vector2) - global_position + Vector2(0.0, DEVIL_BACK)
	# the Drac, as in the film (intro/film_gracia.gd): bearers' legs under the
	# skirt, the scaled body with its ridge, wings out and beating, the horned
	# head low with a red eye under a scowl and its jaws spraying sparks
	var ink := Form.INK
	var pose := posmod(roundi(t * 3.0 / TAU * float(DRAC_POSES)), DRAC_POSES)
	b.rigid(hash(["the drac", pose]), c, Vector2.DOWN, _build_drac.bind(TAU * float(pose) / float(DRAC_POSES)), true)
	var head := c + Vector2(sin(t * 3.0 + 0.8) * 5.0, -34.0)
	b.glow(head + Vector2(6.0, 9.0), 46.0, Color(SHADOW, 0.34), 0.45)
	var gape := 0.5 + 0.5 * sin(t * 6.0)
	# the lower jaw and the dark of the mouth, a tongue in it
	b.rigid(hash("drac's jaw"), head + Vector2(0.0, 26.0 + gape * 3.0), Vector2.DOWN, _build_jaw, true)
	b.rigid(hash("drac's head"), head, Vector2.DOWN, _build_head)
	# the sparks out of the jaws, sprayed down the street ahead
	b.glow(head + Vector2(0.0, 36.0), 30.0, _lit(Color(1.0, 0.70, 0.25, 0.6)), 0.3)
	# each spark a streak along its flight, fading as it goes
	for k in range(18):
		var f := fposmod(t * 1.6 + float(k) * 0.37, 1.0)
		var ang := PI * 0.5 + sin(float(k) * 2.4) * 0.6
		var dir := Vector2(cos(ang), sin(ang))
		var p := head + Vector2(0.0, 30.0) + dir * f * 56.0
		b.line(p - dir * (8.0 * (1.0 - f) + 2.0), p, _lit(Color(SPARK_YELLOW if k % 2 == 0 else SPARK_ORANGE, 1.0 - f * 0.5)),
			3.0 * (1.0 - f) + 1.0)

	# the devils in a line across the street, as in the film: a red cape over
	# black, the horned hood, and the fork held out ahead spraying its
	# fountain of sparks
	for i in range(DEVILS):
		var u := float(i) / float(DEVILS - 1) * 2.0 - 1.0
		if i == DRAGON or i >= squad.members.size():
			continue
		var held: bool = float(squad.members[i]["stuck_t"]) > 0.4
		var bob := sin(t * (12.0 if held else 5.0) + float(i) * 1.3) * 3.0
		var dp: Vector2 = (squad.members[i]["pos"] as Vector2) - global_position + Vector2(0.0, absf(u) * 14.0 + bob)
		b.glow(dp + Vector2(6.0, 8.0), 32.0, Color(SHADOW, 0.34), 0.4)
		# the fork, out ahead, and its fountain
		var mace := dp + Vector2(-signf(u) * 7.0, 42.0)
		b.rigid(hash("a devil's fork"), mace, (mace - dp).normalized(), _build_fork, true)
		for e: float in [-1.0, 1.0]:
			var foot := sin(t * 12.0 + float(i) * 1.3 + e * PI * 0.5) * 6.0
			b.capsule(dp + Vector2(e * 8.0, 8.0), dp + Vector2(e * 8.5, 13.0 + foot), 5.0, ink)
		var grip := (mace - dp).normalized()
		Look.person(b, dp, DEVIL_RED, Color(0.90, 0.72, 0.58), DEVIL_BLACK.lightened(0.10), DEVIL_BLACK, "short",
			[grip * 13.0 + Vector2(-4.0, 0.0), grip * 22.0 + Vector2(4.0, 0.0)], "baker", DEVIL_RED.darkened(0.12), Color.WHITE, _cape)
		b.rigid(hash("correfoc horns"), dp + Vector2(0.0, 8.0), Vector2.DOWN, _build_horns)
		var wheel := mace + Vector2(0.0, 6.0)
		b.glow(wheel, 22.0, _lit(Color(1.0, 0.70, 0.25, 0.6)), 0.3)
		# the wheel spinning, its burning spokes
		for sp in range(4):
			b.line(wheel, wheel + Vector2.from_angle(t * 24.0 + float(sp) * TAU / 4.0) * 7.0, _lit(Color(1.0, 0.95, 0.70)), 2.0)
		b.circle(wheel, 3.5, _lit(Color(1.0, 0.98, 0.85)))
		for k in range(10):
			var f := fposmod(t * 1.9 + float(k) * 0.1 + float(i) * 0.13, 1.0)
			var a := float(k) * TAU / 10.0 + t * 2.0
			var dir := Vector2(cos(a), sin(a) * 0.8 + 0.5)
			var p := wheel + dir * f * 30.0
			b.line(p - dir.normalized() * (6.0 * (1.0 - f) + 1.5), p,
				_lit(Color(SPARK_YELLOW if k % 2 == 0 else SPARK_ORANGE, 1.0 - f * 0.5)), 2.2 * (1.0 - f) + 0.8)

	b.flush(self)


# the cape's hem, scorched to rags along the back
static func _cape(f: Object) -> void:
	var b: ShapeBatch = f.b
	for k in range(7):
		var u := float(k) / 6.0 * 2.0 - 1.0
		var root: Vector2 = f.p(-6.0 + absf(u) * 5.0, u * 11.0)
		Form.lock(b, root, (-f.fd + f.side * u * 0.5).normalized(), 9.0 - absf(u) * 2.0, 5.4, DEVIL_BLACK)
		Form.lock(b, root, (-f.fd + f.side * u * 0.5).normalized(), 6.6 - absf(u) * 1.6, 3.8, DEVIL_RED.darkened(0.30 if k % 2 == 0 else 0.12))


# the Drac's papier-mache head, coming down the street: horns swept back,
# frilled cheeks, the long upper jaw over its teeth, red eyes under a scowl
static func _build_head(b: ShapeBatch, _fwd: Vector2) -> void:
	var deep := DRAGON_GREEN.darkened(0.42)
	for s: float in [-1.0, 1.0]:
		for k in range(3):
			var root := Vector2(s * (18.0 + float(k) * 2.0), -4.0 + float(k) * 7.0)
			var out := Vector2(s, -0.62 + float(k) * 0.36).normalized()
			Things.card(b, PackedVector2Array([root + out.orthogonal() * 5.0, root + out * 17.0, root - out.orthogonal() * 5.0]), DRAGON_BELLY.darkened(0.08 * float(k)), 1.6)
		var horn := Form.smooth([[Vector2(s * 12.0, -14.0), 5.6, DEVIL_HORN, DEVIL_HORN.darkened(0.2)], [Vector2(s * 23.0, -27.0), 4.4, DEVIL_HORN, DEVIL_HORN.darkened(0.2)],
			[Vector2(s * 24.0, -46.0), 0.5, Color(0.42, 0.26, 0.16), Color(0.42, 0.26, 0.16)]], 4)
		Form.outline(b, horn, 1.8)
		Form.tube(b, horn, 0.26, 0.42)
	# the teeth first: the jaw comes down over their roots
	for k in range(6):
		var u := (float(k) + 0.5) / 6.0 * 2.0 - 1.0
		var at := Vector2(u * 13.0, 21.0 - u * u * 6.0)
		Things.card(b, PackedVector2Array([at + Vector2(-3.0, -3.0), at + Vector2(3.0, -3.0), at + Vector2(u, 7.0 + absf(u) * 3.0)]), Color(0.99, 0.97, 0.90), 1.0)
	var skull := Form.smooth([[Vector2(0, -24), 9.0, DRAGON_GREEN, deep], [Vector2(0, -14), 22.0, DRAGON_GREEN, deep], [Vector2(0, -2), 24.0, DRAGON_GREEN, deep],
		[Vector2(0, 9), 18.0, DRAGON_GREEN, deep], [Vector2(0, 18), 14.5, DRAGON_GREEN, deep], [Vector2(0, 23), 10.0, DRAGON_GREEN, deep]], 3)
	Form.outline(b, skull, 2.4)
	Form.tube(b, skull, 0.22, 0.5)
	for s: float in [-1.0, 1.0]:
		b.circle(Vector2(s * 6.0, 18.0), 4.2, DRAGON_GREEN.lightened(0.10))
		b.ellipse(Vector2(s * 6.2, 19.0), 2.0, 2.5, Color(0.05, 0.04, 0.06))
	# the crest between the brows
	for k in range(4):
		var at := Vector2(0.0, -20.0 + float(k) * 7.0)
		Things.card(b, PackedVector2Array([at + Vector2(-4.6 + float(k) * 0.6, 4.0), at + Vector2(0.0, -5.0), at + Vector2(4.6 - float(k) * 0.6, 4.0)]), DRAGON_BELLY, 1.2)
	for s: float in [-1.0, 1.0]:
		var e := Vector2(s * 12.0, 0.0)
		b.circle(e, 8.0, Form.INK)
		b.circle(e, 6.4, SPARK_YELLOW)
		b.circle(e, 5.0, DRAGON_EYE)
		b.ellipse(e + Vector2(0.0, 0.8), 1.5, 4.0, Form.INK)
		b.circle(e + Vector2(-2.0, -2.0), 1.3, Color.WHITE)
		var brow := Form.smooth([[Vector2(s * 23.0, -13.0), 1.6, DRAGON_GREEN.lightened(0.10), deep], [Vector2(s * 14.0, -8.0), 3.8, DRAGON_GREEN.lightened(0.10), deep],
			[Vector2(s * 4.0, -1.5), 1.8, DRAGON_GREEN.lightened(0.10), deep]], 3)
		Form.outline(b, brow, 1.4)
		Form.tube(b, brow, 0.26, 0.42)


# a devil's horns, up off the hood and back, and the soot-black mask with its
# eyes on her
static func _build_horns(b: ShapeBatch, _fwd: Vector2) -> void:
	for s: float in [-1.0, 1.0]:
		var horn := Form.smooth([[Vector2(s * 8.0, -3.0), 3.6, DEVIL_HORN, DEVIL_HORN.darkened(0.25)], [Vector2(s * 15.0, -9.0), 2.9, DEVIL_HORN, DEVIL_HORN.darkened(0.25)],
			[Vector2(s * 16.0, -21.0), 0.4, Color(0.42, 0.26, 0.16), Color(0.42, 0.26, 0.16)]], 4)
		Form.outline(b, horn, 1.5)
		Form.tube(b, horn, 0.28, 0.42)
	b.polygon(Things.oval(Vector2(0.0, 8.6), Vector2(4.6, 9.0), Vector2.DOWN), Form.INK)
	Look.glare(b, Vector2(0.0, 8.4), 9.6, 2.7, SPARK_YELLOW)


# his wings and the length of him, `sway_t` through one sway (0 to TAU)
static func _build_drac(b: ShapeBatch, _fwd: Vector2, sway_t: float) -> void:
	var c := Vector2.ZERO
	var ink := Form.INK
	var scale := DRAGON_GREEN.lightened(0.04)
	var deep := DRAGON_GREEN.darkened(0.42)
	var flap := sin(sway_t * 2.0) * 0.3
	for s: float in [-1.0, 1.0]:
		var root := c + Vector2(s * 16.0, -92.0)
		var tips: Array[Vector2] = []
		for k in range(4):
			var a := (PI if s < 0.0 else 0.0) + s * (-1.0 + float(k) * 0.46 + flap)
			tips.append(root + Vector2.from_angle(a) * (70.0 - float(k) * 7.0))
		# the skin, hung in scallops between the fingers
		var wing := PackedVector2Array([root])
		var tone := PackedColorArray([deep])
		for k in range(4):
			wing.append(tips[k])
			tone.append(scale.lightened(0.10) if s < 0.0 else scale.darkened(0.12))
			if k < 3:
				wing.append(tips[k].lerp(tips[k + 1], 0.5).lerp(root, 0.26))
				tone.append(deep.lightened(0.10))
		for grown: PackedVector2Array in Geometry2D.offset_polygon(wing, 2.2):
			b.polygon(grown, ink)
		b.shaded(wing, tone)
		for k in range(4):
			var bone := [[root, 3.4, DRAGON_BELLY, DRAGON_BELLY], [tips[k], 0.8, DRAGON_BELLY, DRAGON_BELLY]]
			Form.outline(b, bone, 1.0)
			Form.tube(b, bone, 0.2, 0.4)
	# the body of him: one long scaled tube on hoops, swaying as they run, the
	# bearers' feet out from under the skirt
	var spine: Array = []
	for k in range(7):
		var sy := -166.0 + float(k) * 22.0
		var at := c + Vector2(sin(sway_t - float(k) * 0.8) * 7.0, sy)
		spine.append([at, [1.5, 10.0, 17.0, 22.0, 25.0, 25.0, 18.0][k], scale, deep])
		if k > 0:
			b.glow(at + Vector2(7.0, 9.0), 40.0, Color(SHADOW, 0.26), 0.4)
	for k in range(1, 6):
		var row: Array = spine[k]
		for s: float in [-1.0, 1.0]:
			var step := sin(sway_t * 4.0 + float(k) * 1.9 + s * PI * 0.5) * 5.0
			b.capsule((row[0] as Vector2) + Vector2(s * (float(row[1]) - 1.0), step - 4.0), (row[0] as Vector2) + Vector2(s * (float(row[1]) + 1.5), step + 4.0), 4.2, ink)
	var body := Form.smooth(spine, 4)
	Form.outline(b, body, 2.4)
	Form.tube(b, body, 0.20, 0.5)
	# its scales, a row to every hoop, and the ridge down the back
	for i in range(3, body.size() - 5, 2):
		var row: Array = body[i]
		var r: float = row[1]
		for q in range(5):
			var u := (float(q) - 2.0 + (0.5 if i % 4 == 1 else 0.0)) / 3.1
			b.arc((row[0] as Vector2) + Vector2(u * r, -3.0), r * 0.20, 0.35, PI - 0.35, 5, Color(deep, 0.75), 1.4)
	for i in range(2, body.size() - 4, 3):
		var at: Vector2 = body[i][0]
		var h := 6.0 + float(body[i][1]) * 0.36
		Things.card(b, PackedVector2Array([at + Vector2(-5.0, h * 0.4), at + Vector2(0.0, -h * 0.8), at + Vector2(5.0, h * 0.4)]), DRAGON_BELLY, 1.4)


static func _build_jaw(b: ShapeBatch, _fwd: Vector2) -> void:
	b.polygon(Things.oval(Vector2.ZERO, Vector2(12.0, 14.5), Vector2.DOWN, 16), Form.INK)
	Form.lump(b, Vector2.ZERO, Vector2(10.4, 12.8), Vector2.DOWN, Color(0.58, 0.10, 0.10), Color(0.34, 0.04, 0.06), 0.1, 0.4)
	Form.lump(b, Vector2(0.0, 3.4), Vector2(6.0, 5.0), Vector2.DOWN, Color(0.90, 0.36, 0.34), Color(0.80, 0.24, 0.26), 0.2, 0.3)


static func _build_fork(b: ShapeBatch, fwd: Vector2) -> void:
	Things.rod(b, -fwd * 46.0, Vector2.ZERO, 3.4, DRUM_WOOD, 1.0)
	for e: float in [-1.0, 1.0]:
		Things.rod(b, Vector2.ZERO, Vector2.ZERO + fwd.orthogonal() * e * 7.0 + fwd * 8.0, 2.4, Color(0.40, 0.38, 0.40), 1.0)
