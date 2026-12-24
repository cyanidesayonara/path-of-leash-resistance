extends Node2D

# The chase threat of La Cremada (Badalona's Nit del Dimoni): the Dimoni on
# his float. The papier-mache devil sits enthroned on a timber float, his
# fork crammed with fireworks, and the fuse is already lit: the brake gave as
# they turned for home and the whole float rolls up Carrer del Mar after
# them, spraying sparks. One huge, slow juggernaut, not a crowd (Festa de
# Gràcia owns the correfoc devils; no two chases share a threat).
#
# What sets it apart: it fires. Every few seconds a rocket leaves the fork
# for a spot ahead of it - where the dog or your human is heading - and a
# ring fills on the ground where it will land, ROCKET_WARN long. Whoever is
# inside when it lands is knocked (the dog tumbles; your human is bumped, a
# stagger, never a fall). Out of the ring as it lands, near enough to feel
# it, is a dodge. The float itself is the catch line, as every chase's.
#
# What is in its way (systems/chase_vehicle.gd): a float this wide seldom has
# room to swerve, so it is a juggernaut. A post, a hydrant, a bench it rolls
# straight over, juddering, bits flying; something heavy it hits stops it
# dead for a moment (a crash, a shudder), and then it smashes on through.
#
# Implements the standard chase threat interface (setup, advance, caught,
# gap_to, threat_boundary, sweep_junk) so systems/home_chase drives it. Only
# advance() moves it, and home_chase only calls that in the "chase" phase,
# so nothing fires during the warning, the head start or a hold.

const ShapeBatch := preload("res://systems/shape_batch.gd")
const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const ChaseVehicleScript := preload("res://systems/chase_vehicle.gd")

# the float: timber deck, painted skirt, iron-shod wheels
const DECK := Color(0.40, 0.27, 0.16)
const DECK_DARK := Color(0.26, 0.17, 0.10)
const SKIRT := Color(0.78, 0.16, 0.12)
const SKIRT_GOLD := Color(0.95, 0.74, 0.22)
const WHEEL := Color(0.10, 0.09, 0.08)
# the Dimoni: red papier-mache, black brows, gold horns, a toothy grin
const DEVIL := Color(0.80, 0.14, 0.10)
const DEVIL_DARK := Color(0.50, 0.07, 0.06)
const DEVIL_BLACK := Color(0.10, 0.08, 0.08)
const HORN := Color(0.96, 0.80, 0.34)
const TEETH := Color(0.98, 0.95, 0.86)
const EYE := Color(1.0, 0.92, 0.30)
const FORK := Color(0.22, 0.20, 0.20)
const SkyLook := preload("res://systems/sky.gd")
const FLAME := Color(1.0, 0.56, 0.12)
const FLAME_CORE := Color(1.0, 0.90, 0.46)
const FLAME_DEEP := Color(0.92, 0.26, 0.06)
# how many tongues of fire round the burning deck, and embers off them
const FLAMES := 16
const EMBERS := 14
const SPARK := Color(1.0, 0.94, 0.56)
const SMOKE := Color(0.30, 0.28, 0.30, 0.34)
const SHADOW := Color(0.02, 0.02, 0.05, 0.30)
# bright enough to read under the night grade: the ring is the telegraph
const RING := Color(1.0, 0.78, 0.30)
const RING_FILL := Color(1.0, 0.45, 0.12, 0.42)
const BLAST := Color(1.0, 0.84, 0.40)

# the roll: steady, a little surge on the slope, catching up when far back
const SURGE := 0.18
const CATCH_UP := 1.4
const CATCH_UP_GAP := 680.0
const JAM_SECS := 3.0
# how far behind its leading edge the float runs (its deck and the Dimoni)
const FLOAT_DEPTH := 230.0
# the catch line is this share of the corridor's half either side
const CATCH_SPAN := 0.78

# THE ROCKETS
const ROCKET_FIRST := 1.6         # after the chase begins, the first launch
const ROCKET_EVERY := 2.4         # between launches, before the jitter
const ROCKET_JITTER := 0.6
const ROCKET_WARN := 1.0          # the ring fills this long, then it lands
const ROCKET_R := 48.0            # inside this when it lands: hit
const ROCKET_DODGE_R := 120.0     # outside ROCKET_R but inside this: a dodge
const ROCKET_LEAD := 0.55         # aims where its mark will be this much later
const ROCKET_MIN_AHEAD := 90.0    # never lands closer than this ahead of the float
const ROCKET_ARC := 150.0         # how high the rocket climbs, drawn
const MAX_ROCKETS := 3
const BLAST_TIME := 0.45
const DODGE_BONES := 1

var main: Node2D
var speed := 118.0
var cur_speed := 118.0
var front_y := 0.0
var cx := 640.0
var half := 280.0
var kind := "dimoni"
var rumble := 0.0
var sway := 0.0
var sway_v := 0.0
# unused by a float that does not turn; the chase checkpoint snapshots it on
# every threat (systems/chase_checkpoint.gd SWEEPER_FIELDS)
var heading := 0.0
var jams: Array[Vector2] = []
var jam_t := 0.0
var jam_side := 0.0
var jam_at := Vector2(INF, INF)
var kerb_blocks: Array[Rect2] = []
var jammed_now := false
var freed_now := false

# each: {"from": Vector2, "at": Vector2, "t": float (counts up to ROCKET_WARN)}
var rockets: Array[Dictionary] = []
# each: {"at": Vector2, "t": float (counts down from BLAST_TIME)}
var blasts: Array[Dictionary] = []
var fire_t := ROCKET_FIRST
var shots := 0
# what the rockets did, for the walk's goals and the tests
var hits := 0
var dodges := 0
var drive = ChaseVehicleScript.new()


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, float_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = float_speed
	cur_speed = float_speed
	rockets.clear()
	blasts.clear()
	fire_t = ROCKET_FIRST
	position = Vector2(cx, front_y)


func advance(delta: float, gap := -1.0, aim := 0.0) -> void:
	rumble += delta
	jammed_now = false
	freed_now = false
	_tick_rockets(delta)
	if jam_t > 0.0:
		jam_t -= delta
		cur_speed = 0.0
		if jam_t <= 0.0:
			freed_now = true
		if main != null:
			drive.bonk(main, Rect2(), delta)
		queue_redraw()
		return

	var lurch := sin(rumble * 0.9) * 0.6 + sin(rumble * 2.3) * 0.4
	var mult := 1.0 + SURGE * lurch
	if gap > CATCH_UP_GAP:
		mult = maxf(mult, CATCH_UP)
	cur_speed = speed * mult * drive.pace()
	front_y += cur_speed * delta

	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			break

	# a float this heavy barely steers: a slow drift toward the dog's side,
	# or, where there is room, a lumbering swerve round something heavy
	var target_sway: float = clampf(aim, -half * 0.35, half * 0.35)
	var steer := 1.6
	if main != null:
		var room := maxf(half - half * CATCH_SPAN, 0.0) + half * 0.35
		var dodge: float = drive.dodge_sway(main, cx, sway, front_y, half * CATCH_SPAN, room)
		if not is_nan(dodge):
			target_sway = dodge
			steer = 3.2
	sway_v += (target_sway - sway) * steer * delta
	sway_v *= exp(-3.2 * delta)
	sway += sway_v * delta

	fire_t -= delta
	if fire_t <= 0.0 and rockets.size() < MAX_ROCKETS:
		_fire()
		fire_t = ROCKET_EVERY + ROCKET_JITTER * sin(float(shots) * 2.39)
	position = Vector2(cx + sway, front_y)
	_run_over(delta)
	queue_redraw()


# under its wheels: light things it rolls over, heavy ones stop it dead
func body_rect() -> Rect2:
	var w := half * CATCH_SPAN
	return Rect2(cx + sway - w, front_y - FLOAT_DEPTH, w * 2.0, FLOAT_DEPTH)


func _run_over(delta: float) -> void:
	if main == null:
		return
	var body := body_rect()
	var sfx := main.get_node_or_null("/root/Sfx")
	var side: float = drive.slam(main, body, cx)
	if side != 0.0 and jam_t <= 0.0:
		jam_t = drive.SLAM_SECS
		jam_side = side
		jam_at = Vector2(INF, INF)
		jammed_now = true
		main.shake_t = maxf(float(main.shake_t), 0.6)
	if drive.bonk(main, body, delta):
		if sfx != null:
			sfx.play("thud", 1.0, -8.0)
		main.shake_t = maxf(float(main.shake_t), 0.3)
		# the sound every time, the word at most every CRUNCH_TEXT_S: on every
		# step it was noise (second grand review, finding 8)
		if not bool(main.auto_walk) and float(main.elapsed) - crunch_said_at >= CRUNCH_TEXT_S:
			crunch_said_at = float(main.elapsed)
			main.float_text(drive.bonk_at + Vector2(0.0, -24.0), I18n.t("w_crunch"), Color(1.0, 0.86, 0.50))


const CRUNCH_TEXT_S := 3.0
var crunch_said_at := -INF


func jammed() -> bool:
	return jam_t > 0.0


func threat_boundary() -> float:
	return front_y


func caught(p: Vector2) -> bool:
	if p.y <= front_y and p.y >= front_y - FLOAT_DEPTH * 0.6:
		return absf(p.x - (cx + sway)) <= half * CATCH_SPAN
	# rolled right past them: whoever slipped by at the side went under it
	return p.y < front_y - FLOAT_DEPTH * 0.6


func gap_to(p: Vector2) -> float:
	return p.y - front_y


func sweep_junk(_junk: Array) -> int:
	return 0


# where the fork's tip is, in the world: the rockets leave from here
func launcher() -> Vector2:
	return Vector2(cx + sway + 34.0, front_y - FLOAT_DEPTH * 0.55)


# The mark the next rocket goes for: the dog and your human in turn, led by
# their velocity, kept on the corridor and ahead of the float.
func aim_point(target: Vector2, vel: Vector2) -> Vector2:
	var p := target + vel * ROCKET_LEAD
	p.x = clampf(p.x, cx - half + ROCKET_R, cx + half - ROCKET_R)
	p.y = maxf(p.y, front_y + ROCKET_MIN_AHEAD)
	return p


func _fire() -> void:
	if main == null:
		return
	var at: Vector2
	if shots % 2 == 0:
		at = aim_point(main.dog.global_position, main.dog.velocity)
	else:
		at = aim_point(main.human.global_position, main.human.velocity)
	shots += 1
	rockets.append({"from": launcher(), "at": at, "t": 0.0})
	Sfx.play("whistle", 1.6, -10.0)


func _tick_rockets(delta: float) -> void:
	for i in range(blasts.size() - 1, -1, -1):
		blasts[i]["t"] = float(blasts[i]["t"]) - delta
		if float(blasts[i]["t"]) <= 0.0:
			blasts.remove_at(i)
	for i in range(rockets.size() - 1, -1, -1):
		var r: Dictionary = rockets[i]
		r["t"] = float(r["t"]) + delta
		if float(r["t"]) >= ROCKET_WARN:
			rockets.remove_at(i)
			land(r["at"])


# A rocket comes down at `at`: knock whoever is in the ring, count a dodge for
# the dog near it and clear. The autowalk bot is never knocked (CI's selftest
# and the soak carry an unsweepable pair; home_chase does the same for the
# catch).
func land(at: Vector2) -> void:
	blasts.append({"at": at, "t": BLAST_TIME})
	if main == null:
		return
	Sfx.play("cracker", 0.9, -4.0)
	main.shake_t = maxf(float(main.shake_t), 0.3)
	var auto: bool = bool(main.auto_walk)
	var dog_p: Vector2 = main.dog.global_position
	var hum_p: Vector2 = main.human.global_position
	var dd := dog_p.distance_to(at)
	var hd := hum_p.distance_to(at)
	var hit := false
	if dd <= ROCKET_R and not auto:
		hit = true
		main.dog.knocked((dog_p - at).normalized() if dd > 1.0 else Vector2.DOWN, "rocket")
	if hd <= ROCKET_R and not auto:
		hit = true
		main.human.bumped((hum_p - at).normalized() if hd > 1.0 else Vector2.DOWN)
		main.float_text(hum_p, I18n.t("w_yikes"), Color(1.0, 0.85, 0.6))
	if hit:
		hits += 1
		if "cremada_hits" in main:
			main.cremada_hits += 1
		main.float_text(at, I18n.t("w_bang"), BLAST)
		return
	main.float_text(at, I18n.t("w_bang"), BLAST)
	if dd <= ROCKET_DODGE_R or hd <= ROCKET_DODGE_R:
		dodges += 1
		if "cremada_dodges" in main:
			main.cremada_dodges += 1
		main.bones += DODGE_BONES
		main.float_text(dog_p + Vector2(0.0, -30.0), I18n.t("w_dodged") % DODGE_BONES, Color(0.75, 0.9, 1.0))


# The banner while a ring is filling near either of them: the one thing to do.
func rocket_warning() -> bool:
	if main == null:
		return false
	for r: Dictionary in rockets:
		var at: Vector2 = r["at"]
		if at.distance_to(main.dog.global_position) < ROCKET_DODGE_R \
				or at.distance_to(main.human.global_position) < ROCKET_DODGE_R:
			return true
	return false


func _draw() -> void:
	var b := ShapeBatch.new(self)
	var t := rumble
	# the rings on the ground ahead, under everything (world space, so undo
	# the node's own position)
	var o := -position
	for r: Dictionary in rockets:
		_ring(b, Vector2(r["at"]) + o, clampf(float(r["t"]) / ROCKET_WARN, 0.0, 1.0))
	for bl: Dictionary in blasts:
		var k := 1.0 - float(bl["t"]) / BLAST_TIME
		var at: Vector2 = Vector2(bl["at"]) + o
		b.glow(at, ROCKET_R * (1.1 + k * 0.9), Color(BLAST, 0.75 * (1.0 - k)), 0.3)
		for i in range(10):
			var a := float(i) * TAU / 10.0 + 0.3
			b.line(at + Vector2.from_angle(a) * ROCKET_R * (0.3 + k * 0.6),
				at + Vector2.from_angle(a) * ROCKET_R * (0.55 + k * 1.1), Color(SPARK, 1.0 - k), 3.0)
	# where it really is: home_chase keeps the node on the centre line, and
	# the catch follows the sway
	var tint: Color = (main.night_cm as CanvasModulate).color if main != null and main.get("night_cm") != null else Color.WHITE
	paint_float(b, Vector2(cx + sway, front_y) - global_position + drive.jolt(), half * CATCH_SPAN, t, true, tint)
	drive.draw_debris(b, global_position)
	# rockets in flight, over everything: a spark streak and its smoke
	for r: Dictionary in rockets:
		var k := clampf(float(r["t"]) / ROCKET_WARN, 0.0, 1.0)
		var from: Vector2 = Vector2(r["from"]) + o
		var to: Vector2 = Vector2(r["at"]) + o
		var ground := from.lerp(to, k)
		var lift := sin(k * PI) * ROCKET_ARC
		var head := ground + Vector2(0.0, -lift)
		for j in range(4):
			var kk := maxf(0.0, k - float(j + 1) * 0.04)
			var gp := from.lerp(to, kk) + Vector2(0.0, -sin(kk * PI) * ROCKET_ARC)
			Look.puff(b, gp, 7.0 + float(j), Color(SMOKE, 0.5 - float(j) * 0.1))
		b.circle(head, 6.0, FLAME)
		b.circle(head, 3.5, SPARK)
	b.flush()


# The float and the Dimoni with the float's front edge at `c`, `w` either
# side: the walk's parked figure on the beach and the chase's threat are the
# same drawing. `burning`: flames round the deck (the fuse is lit).
static func paint_float(b: ShapeBatch, c: Vector2, w: float, t: float, burning: bool, tint := Color.WHITE) -> void:
	# its glow on the paving ahead: the fireworks light the street, and once
	# it burns, the fire lights it far brighter (drawn through the night's
	# tint as the lamps are, so it shows as firelight)
	var glow_a := (0.42 if burning else 0.20) + 0.06 * sin(t * 9.0)
	b.glow(c + Vector2(0.0, -FLOAT_DEPTH * 0.45), w * (1.9 if burning else 1.5), SkyLook.light(Color(FLAME, glow_a), tint), 0.2)
	b.rect(Rect2(c.x - w - 6.0, c.y - FLOAT_DEPTH + 10.0, w * 2.0 + 12.0, FLOAT_DEPTH), SHADOW)
	# wheels, iron-shod, turning
	for sx: float in [-1.0, 1.0]:
		for wy: float in [-FLOAT_DEPTH + 40.0, -36.0]:
			var wc := c + Vector2(sx * (w + 2.0), wy)
			b.rigid(hash("float wheel"), wc, Vector2.DOWN, _build_wheel, true)
			var spin := fposmod(t * 3.2, 1.0)
			for q in range(3):
				var y := -20.0 + fposmod(spin + float(q) / 3.0, 1.0) * 40.0
				b.line(wc + Vector2(-9.0, y), wc + Vector2(9.0, y), Color(0.44, 0.42, 0.40), 2.6)
	# the deck: planks with their grain, on a dark frame, and a painted skirt
	# with a gold fringe
	b.rigid(hash(["float deck", w]), c, Vector2.DOWN, _build_deck.bind(w))
	# flames licking up all round the deck's edge: each a tongue in layers,
	# deep orange out to a white-hot core, flickering, and embers rising off
	# them into the night
	if burning:
		for i in range(FLAMES):
			var u := float(i) / float(FLAMES - 1)
			var side := i % 2 == 0
			var fx := c.x + lerpf(-w + 12.0, w - 12.0, u)
			var fy := c.y - (16.0 if side else FLOAT_DEPTH - 14.0) + sin(float(i) * 1.7) * 6.0
			var flick := 0.65 + 0.35 * sin(t * 13.0 + float(i) * 2.1) * sin(t * 7.0 + float(i))
			var hgt := (26.0 + 12.0 * fposmod(float(i) * 0.37, 1.0)) * flick
			var lean := sin(t * 5.0 + float(i) * 1.3) * 5.0
			var base := Vector2(fx, fy)
			b.glow(base, 34.0, SkyLook.light(Color(FLAME, 0.5), tint), 0.3)
			Look.flame(b, base, 12.0, hgt, lean, [SkyLook.light(FLAME_DEEP, tint), SkyLook.light(FLAME, tint), SkyLook.light(FLAME_CORE, tint),
				SkyLook.light(Color(1.0, 0.98, 0.88), tint)])
		for e in range(EMBERS):
			var h := fposmod(sin(float(e) * 12.9898) * 43758.5453, 1.0)
			var f := fposmod(t * 0.6 + h, 1.0)
			var ex := c.x + lerpf(-w, w, h) + sin(t * 2.0 + float(e)) * 10.0
			var ey := c.y - FLOAT_DEPTH * 0.5 - f * 160.0
			b.circle(Vector2(ex, ey), 2.2 * (1.0 - f) + 0.8, SkyLook.light(Color(FLAME_CORE, 1.0 - f), tint))
	_dimoni(b, c + Vector2(0.0, -FLOAT_DEPTH * 0.52), t)


# a target ring filling over `k` (0..1): a dashed outline and its fill
func _ring(b: ShapeBatch, at: Vector2, k: float) -> void:
	# a pool of firelight on the paving, growing as the rocket comes down
	b.glow(at, ROCKET_R * (1.5 + k * 0.6), Color(1.0, 0.55, 0.15, 0.35 + 0.35 * k), 0.15)
	b.circle(at, ROCKET_R * k, RING_FILL)
	var dashes := 16
	var pulse := 0.75 + 0.25 * sin(rumble * 18.0)
	for i in range(dashes):
		var a0 := float(i) * TAU / float(dashes) + rumble * 1.5
		var a1 := a0 + TAU / float(dashes) * 0.6
		var p0 := at + Vector2.from_angle(a0) * ROCKET_R
		var p1 := at + Vector2.from_angle(a1) * ROCKET_R
		b.line(p0, p1, Color(0.20, 0.05, 0.02, 0.8), 7.0)
		b.line(p0, p1, Color(RING, pulse), 4.0)
	b.circle(at, 6.0, Color(RING, 0.95))


# The Dimoni enthroned, seen from above and a little in front: shoulders and
# chest, the big head with its horns and grin facing down the street at
# them, one arm up with the fork of fireworks spraying sparks.
static func _dimoni(b: ShapeBatch, at: Vector2, t: float) -> void:
	var bob := sin(t * 2.0) * 2.0
	b.rigid(hash("the dimoni's seat"), at, Vector2.DOWN, _build_seat)
	var nod := roundi(bob * 2.0)
	b.rigid(hash(["dimoni left arm", nod]), at, Vector2.DOWN, _build_left_arm.bind(float(nod) * 0.5), true)
	var hand := at + Vector2(54.0, -46.0 + bob)
	var tip := hand + Vector2(0.0, -46.0)
	b.rigid(hash("dimoni fork"), tip, Vector2.DOWN, _build_fork, true)
	for px: float in [-12.0, 0.0, 12.0]:
		# a firework on each prong, fizzing
		var spray := fposmod(t * 3.0 + px * 0.05, 1.0)
		b.glow(tip + Vector2(px, -20.0), 26.0, Color(FLAME, 0.55 * (1.0 - spray * 0.6)), 0.2)
		for s in range(6):
			var a := -PI * 0.5 + (float(s) - 2.5) * 0.40 + sin(t * 7.0 + float(s)) * 0.2
			var d := Vector2.from_angle(a)
			var q := tip + Vector2(px, -18.0) + d * (10.0 + spray * 34.0 + float(s % 2) * 8.0)
			b.line(q - d * (9.0 * (1.0 - spray) + 2.0), q, Color(SPARK, 1.0 - spray * 0.5), 2.6 * (1.0 - spray) + 0.8)
	b.rigid(hash("dimoni right arm"), hand, Vector2.DOWN, _build_right_arm, true)
	# the head, horns and face, toward the street
	var head := at + Vector2(0.0, 30.0 + bob)
	b.glow(head + Vector2(5.0, 8.0), 62.0, Color(0.05, 0.02, 0.03, 0.42), 0.6)
	b.rigid(hash("the dimoni's head"), head, Vector2.DOWN, _build_face)
	# the eyes burn
	for sx: float in [-1.0, 1.0]:
		b.glow(head + Vector2(sx * 17.0, 2.0), 17.0 + 2.0 * sin(t * 8.0 + sx), Color(1.0, 0.80, 0.20, 0.38), 0.25)
	# sparks off the horns: the fuse is in his crown
	for i in range(8):
		var f := fposmod(t * 2.4 + float(i) * 0.37, 1.0)
		var sx := -1.0 if i % 2 == 0 else 1.0
		var base := head + Vector2(sx * 52.0, -70.0)
		var q := base + Vector2(sx * f * 22.0, -f * 30.0 + f * f * 26.0)
		b.glow(q, 6.0 * (1.0 - f) + 1.5, SPARK, 0.35)


# a length of him: `keys` are [where, radius], shaded and inked
static func _limb(b: ShapeBatch, keys: Array) -> void:
	var rows: Array = []
	for q: Array in keys:
		rows.append([q[0], q[1], DEVIL, DEVIL_DARK])
	rows = Form.smooth(rows, 3)
	Form.outline(b, rows, 2.0)
	b.circle(rows[-1][0], float(rows[-1][1]) + 2.0, Form.INK)
	Form.tube(b, rows, 0.24, 0.5)
	Form.lump(b, rows[-1][0], Vector2.ONE * float(rows[-1][1]), Vector2.DOWN, DEVIL, DEVIL_DARK, 0.24, 0.5)


# the throne, the black cape spread over it, and the red chest and shoulders
static func _build_seat(b: ShapeBatch, _fwd: Vector2) -> void:
	Things.box(b, Vector2(0.0, -56.0), Vector2.RIGHT, 124.0, 40.0, DECK_DARK.lightened(0.12), 5.0)
	for sx: float in [-1.0, 1.0]:
		Things.box(b, Vector2(sx * 58.0, -14.0), Vector2.DOWN, 88.0, 20.0, DECK_DARK.lightened(0.16), 3.6)
		Things.ball(b, Vector2(sx * 58.0, -74.0), 8.0, SKIRT_GOLD, 0.34, 1.8)
	var cape := PackedVector2Array()
	var tone := PackedColorArray()
	for k in range(17):
		var a := PI + PI * float(k) / 16.0
		cape.append(Vector2(cos(a) * 66.0, -20.0 + sin(a) * (62.0 if k % 2 == 0 else 56.0)))
		tone.append(DEVIL_BLACK.lightened(0.16 if k % 2 == 0 else 0.02))
	cape.append(Vector2(56.0, 10.0))
	cape.append(Vector2(-56.0, 10.0))
	tone.append(DEVIL_BLACK)
	tone.append(DEVIL_BLACK.lightened(0.10))
	for grown: PackedVector2Array in Geometry2D.offset_polygon(cape, 2.4):
		b.polygon(grown, Form.INK)
	b.shaded(cape, tone)
	var rows: Array = []
	for i in range(13):
		var a := PI * (float(i) / 12.0 - 0.5)
		rows.append([Vector2(sin(a) * 58.0, -16.0), pow(maxf(cos(a), 0.0), 0.7) * 34.0, DEVIL, DEVIL_DARK])
	Form.outline(b, rows, 2.4)
	Form.tube(b, rows, 0.24, 0.52)
	# hair down the back of him
	for k in range(9):
		for s: float in [-1.0, 1.0]:
			Form.lock(b, Vector2(s * float(k % 3) * 4.0, -8.0 - float(k) * 4.4), Vector2(s * 0.5, -1.0).normalized(), 12.0, 4.4, DEVIL_BLACK)


static func _build_face(b: ShapeBatch, _fwd: Vector2) -> void:
	for sx: float in [-1.0, 1.0]:
		var horn := Form.smooth([[Vector2(sx * 24.0, -24.0), 12.0, HORN.darkened(0.16), HORN.darkened(0.4)], [Vector2(sx * 42.0, -38.0), 9.0, HORN, HORN.darkened(0.3)],
			[Vector2(sx * 54.0, -56.0), 5.6, HORN, HORN.darkened(0.3)], [Vector2(sx * 52.0, -74.0), 0.6, HORN.lightened(0.3), HORN.lightened(0.1)]], 4)
		Form.outline(b, horn, 2.4)
		Form.tube(b, horn, 0.30, 0.5)
		for i in range(1, 9, 2):
			var q: Vector2 = horn[i][0]
			var side := ((horn[i + 1][0] as Vector2) - q).normalized().orthogonal() * float(horn[i][1]) * 0.9
			b.line(q - side, q + side, Color(HORN.darkened(0.55), 0.7), 1.6)
		var ear := Form.smooth([[Vector2(sx * 36.0, 0.0), 8.0, DEVIL, DEVIL_DARK], [Vector2(sx * 50.0, -6.0), 7.0, DEVIL, DEVIL_DARK], [Vector2(sx * 66.0, -16.0), 0.6, DEVIL, DEVIL_DARK]], 4)
		Form.outline(b, ear, 2.2)
		Form.tube(b, ear, 0.24, 0.5)
		Form.lock(b, Vector2(sx * 40.0, -1.6), Vector2(sx * 0.93, -0.36).normalized(), 20.0, 7.0, DEVIL_DARK)
	# the beard under the chin, then the skull over it
	for k in range(5):
		var u := (float(k) - 2.0) / 2.0
		Form.lock(b, Vector2(u * 12.0, 32.0), Vector2(-u * 0.24, 1.0).normalized(), 28.0 - absf(u) * 12.0, 12.0, Form.INK)
	var skull := Form.smooth([[Vector2(0, -42), 14.0, DEVIL, DEVIL_DARK], [Vector2(0, -30), 33.0, DEVIL, DEVIL_DARK], [Vector2(0, -10), 42.0, DEVIL, DEVIL_DARK],
		[Vector2(0, 10), 38.0, DEVIL, DEVIL_DARK], [Vector2(0, 28), 25.0, DEVIL, DEVIL_DARK], [Vector2(0, 40), 9.0, DEVIL, DEVIL_DARK]], 4)
	Form.outline(b, skull, 2.8)
	Form.tube(b, skull, 0.26, 0.5)
	# black hair swept back between the horns
	for k in range(9):
		var u := (float(k) - 4.0) / 4.0
		Form.lock(b, Vector2(u * 17.0, -22.0 + absf(u) * 2.0), Vector2(u * 0.7, -1.0).normalized(), 27.0 - absf(u) * 7.0, 9.0, DEVIL_BLACK.lightened(0.10 if k % 2 == 0 else 0.0), u * 3.0)
	# cheekbones
	for sx: float in [-1.0, 1.0]:
		Form.lump(b, Vector2(sx * 23.0, 14.0), Vector2(6.0, 10.0), Vector2(sx * 0.3, 1.0).normalized(), DEVIL.lightened(0.10), DEVIL, 0.24, 0.3)
	# the eyes, and black brows slanted down over them
	for sx: float in [-1.0, 1.0]:
		var e := Vector2(sx * 17.0, 2.0)
		b.polygon(Things.oval(e, Vector2(8.6, 10.4), Vector2(sx * 0.3, 1.0).normalized(), 16), Form.INK)
		Form.lump(b, e, Vector2(6.8, 8.6), Vector2(sx * 0.3, 1.0).normalized(), EYE, Color(1.0, 0.66, 0.12), 0.3, 0.2)
		b.ellipse(e + Vector2(-sx * 1.4, 1.6), 1.9, 4.6, Form.INK)
		b.circle(e + Vector2(-2.6, -2.2), 1.6, Color.WHITE)
		var brow := Form.smooth([[Vector2(sx * 36.0, -20.0), 1.2, DEVIL_BLACK, DEVIL_BLACK], [Vector2(sx * 22.0, -13.0), 5.4, DEVIL_BLACK, DEVIL_BLACK],
			[Vector2(sx * 5.0, -2.0), 3.0, DEVIL_BLACK, DEVIL_BLACK]], 3)
		Form.outline(b, brow, 1.4)
		Form.tube(b, brow, 0.18, 0.2)
	# the nose, hooked
	var nose := Form.smooth([[Vector2(0, -2), 3.6, DEVIL, DEVIL_DARK], [Vector2(0, 8), 5.0, DEVIL.lightened(0.06), DEVIL_DARK], [Vector2(0, 15), 3.4, DEVIL.lightened(0.06), DEVIL_DARK]], 3)
	Form.outline(b, nose, 1.0, DEVIL_DARK.darkened(0.4))
	Form.tube(b, nose, 0.3, 0.44)
	# the grin, ear to ear, teeth and fangs
	var grin := PackedVector2Array()
	for i in range(11):
		var u := float(i) / 10.0 * 2.0 - 1.0
		grin.append(Vector2(u * 27.0, 19.0 - u * u * 6.0))
	for i in range(10, -1, -1):
		var u := float(i) / 10.0 * 2.0 - 1.0
		grin.append(Vector2(u * 26.0, 33.0 - u * u * 18.0))
	for grown: PackedVector2Array in Geometry2D.offset_polygon(grin, 1.8):
		b.polygon(grown, Form.INK)
	b.polygon(grin, Color(0.24, 0.02, 0.04))
	for i in range(8):
		var u := (float(i) + 0.5) / 8.0 * 2.0 - 1.0
		var q := Vector2(u * 23.0, 19.6 - u * u * 6.0)
		var fang := i == 1 or i == 6
		Things.card(b, PackedVector2Array([q + Vector2(-2.6, 0.0), q + Vector2(2.6, 0.0), q + Vector2(0.4 if fang else 2.2, 10.0 if fang else 5.6),
			q + Vector2(-0.4 if fang else -2.2, 10.0 if fang else 5.6)]), TEETH, 0.0)


static func _build_wheel(b: ShapeBatch, _fwd: Vector2) -> void:
	Things.turned(b, Vector2.ZERO, Vector2.DOWN, [[-22.0, 10.0], [-16.0, 11.5], [16.0, 11.5], [22.0, 10.0]], WHEEL.lightened(0.10), 0.24, 2.0)


static func _build_deck(b: ShapeBatch, _fwd: Vector2, w: float) -> void:
	var c := Vector2.ZERO
	var deck := Rect2(c.x - w, c.y - FLOAT_DEPTH, w * 2.0, FLOAT_DEPTH - 8.0)
	b.rect(deck.grow(2.4), Form.INK)
	Things.box(b, deck.get_center(), Vector2.RIGHT, deck.size.x, deck.size.y, DECK_DARK.lightened(0.08), 5.0, 0.0)
	var n := int(w * 2.0 / 18.0)
	for i in range(n):
		var px := c.x - w + 9.0 + (float(i) + 0.5) * (w * 2.0 - 18.0) / float(n)
		var h := fposmod(sin(float(i) * 5.7) * 91.7, 1.0)
		var tone := DECK.darkened(0.16 * h) if i % 2 == 0 else DECK.lightened(0.07 * h)
		var y0 := c.y - FLOAT_DEPTH + 8.0
		var y1 := c.y - 16.0
		b.rect(Rect2(px - 7.6, y0, 15.2, y1 - y0), tone)
		b.line(Vector2(px - 7.0, y0), Vector2(px - 7.0, y1), tone.lightened(0.14), 1.0)
		b.line(Vector2(px + 2.0 - h * 5.0, lerpf(y0, y1, h * 0.4)), Vector2(px + 2.0 - h * 5.0, lerpf(y0, y1, 0.5 + h * 0.4)), tone.darkened(0.22), 1.0)
		for y: float in [y0 + 6.0, y1 - 8.0]:
			b.circle(Vector2(px, y), 1.4, DECK_DARK.darkened(0.3))
	b.rect(Rect2(c.x - w - 2.0, c.y - 20.0, w * 2.0 + 4.0, 18.0), Form.INK)
	var folds := int(w / 14.0)
	for i in range(folds):
		# the cloth hangs in swags, each lit on the side toward the light
		var x0 := c.x - w + float(i) * w * 2.0 / float(folds)
		var x1 := x0 + w * 2.0 / float(folds)
		b.shaded(PackedVector2Array([Vector2(x0, c.y - 18.0), Vector2(x1, c.y - 18.0), Vector2(x1, c.y - 5.0), Vector2(x0, c.y - 5.0)]),
			PackedColorArray([SKIRT.lightened(0.14), SKIRT.darkened(0.34), SKIRT.darkened(0.24), SKIRT.lightened(0.22)]))
	for i in range(int(w * 2.0 / 14.0)):
		var at := Vector2(c.x - w + 7.0 + float(i) * 14.0, c.y - 2.0)
		b.circle(at, 5.0, Form.INK)
		b.circle(at, 3.8, SKIRT_GOLD.darkened(0.16))
		b.circle(at + Vector2(-0.8, -1.0), 2.2, SKIRT_GOLD.lightened(0.24))
	b.line(Vector2(c.x - w, c.y - 8.0), Vector2(c.x + w, c.y - 8.0), SKIRT_GOLD, 1.8)


static func _build_left_arm(b: ShapeBatch, _fwd: Vector2, bob: float) -> void:
	var at := Vector2.ZERO
	var up := Vector2(0.0, bob)
	# the left arm on the throne, claws over its end; the right one up with
	# the fork
	_limb(b, [[at + Vector2(-44.0, -20.0) + up, 17.0], [at + Vector2(-60.0, 2.0), 12.5], [at + Vector2(-57.0, 24.0), 9.0]])
	for k in range(4):
		var root := at + Vector2(-65.0 + float(k) * 5.2, 27.0)
		_limb(b, [[root, 3.4], [root + Vector2(0.0, 9.0), 2.8]])
		Form.lock(b, root + Vector2(0.0, 9.0), Vector2.DOWN, 7.0, 4.0, DEVIL_BLACK)


static func _build_right_arm(b: ShapeBatch, _fwd: Vector2) -> void:
	var hand := Vector2.ZERO
	var at := Vector2(-54.0, 46.0)
	_limb(b, [[at + Vector2(46.0, -18.0), 17.0], [at + Vector2(64.0, -28.0), 12.5], [hand + Vector2(4.0, 2.0), 10.0]])
	for k in range(4):
		_limb(b, [[hand + Vector2(7.0, -6.0 + float(k) * 5.0), 3.2], [hand + Vector2(-5.0, -5.0 + float(k) * 5.0), 2.8]])


static func _build_fork(b: ShapeBatch, _fwd: Vector2) -> void:
	var tip := Vector2.ZERO
	var hand := Vector2(0.0, 46.0)
	Things.rod(b, hand + Vector2(0.0, 40.0), tip, 5.4, FORK.lightened(0.12), 1.4)
	Things.rod(b, tip + Vector2(-13.0, 0.0), tip + Vector2(13.0, 0.0), 4.6, FORK.lightened(0.12), 1.4)
	for px: float in [-12.0, 0.0, 12.0]:
		Things.rod(b, tip + Vector2(px, 0.0), tip + Vector2(px, -18.0), 4.0, FORK.lightened(0.2), 1.4)
