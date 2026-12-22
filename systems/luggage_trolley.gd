class_name LuggageTrolley
extends RefCounted

const Things := preload("res://entities/things.gd")

# WALK 9 / 19: L'ESTACIÓ - RUNAWAY STATION LUGGAGE TROLLEY
# Signature live event for L'Estació: an overloaded station luggage trolley
# (carretó d'equipatges) slips away on the polished terrazzo concourse floor
# at y = -1210.0, rolling eastward across the concourse with a panicked traveler
# running frantically after it.
#
# Gameplay contract:
# - 0.8 s warning telegraph: traveler loses grip of the trolley at x = 330.0,
#   y = -1210.0, calling out "Luggage cart coming through!" with a speech bubble
#   and rattling casters.
# - Soft failure / hazard: distracted human wandering into the trolley crossing
#   zone gets bumped (patience drop, "Ow, my ankles!").
# - Dog trick: booping or pouncing on the rolling cart / luggage awards
#   "trolley boop! +2". Barking near the runaway cart alerts the station and
#   awards "trolley bark! +2".
# - Dodge: guiding your human onto the moving walkway entrance (x in [570, 710])
#   or safely waiting / maneuvering past the roll trajectory earns
#   "concourse dodge! +2" / "Whew, close one!".
# - Autowalk: timing naturally clears the central walking line before the autowalk
#   pair arrives, ensuring 100% reliable automated soak / CI traversal.
# - Zero new draw calls: batched into ShapeBatch with L'Estació concourse.

const ShapeBatch := preload("res://systems/shape_batch.gd")

const START_POS := Vector2(330.0, -1210.0)
const END_POS := Vector2(940.0, -1210.0)
const CROSSING_Y := -1210.0
const TRIGGER_Y := -1040.0

const WARN_DURATION := 0.8
const ROLL_SPEED := 260.0
const CHASER_SPEED := 180.0
const BUMP_RADIUS := 34.0
const THREAT := 68.0
const BOOP_RADIUS := 32.0
const BARK_RADIUS := 160.0

enum State { IDLE, TELEGRAPH, ROLLING, SETTLED }

var state: State = State.IDLE
var timer: float = 0.0
var pos: Vector2 = START_POS
var chaser_pos: Vector2 = START_POS - Vector2(44.0, 0.0)
var triggered: bool = false
var human_hit: bool = false
var booped: bool = false
var barked: bool = false
var dodged: bool = false
var threatened: bool = false
var last_joint_idx: int = -1

# Visual colors
const SHADOW := Color(0.04, 0.05, 0.08, 0.22)
const CHROME_BRIGHT := Color(0.85, 0.87, 0.90)
const CHROME_MID := Color(0.62, 0.65, 0.70)
const CHROME_DARK := Color(0.38, 0.40, 0.44)
const HANDLE_RED := Color(0.84, 0.20, 0.18)
const WHEEL_BLACK := Color(0.18, 0.18, 0.20)
const WHEEL_HUB := Color(0.72, 0.74, 0.78)

# Luggage colors
const SUITCASE_NAVY := Color(0.18, 0.28, 0.52)
const SUITCASE_YELLOW := Color(0.92, 0.72, 0.18)
const SUITCASE_CORAL := Color(0.82, 0.26, 0.24)
const STRAP_BLACK := Color(0.14, 0.14, 0.16)
const BUCKLE_GOLD := Color(0.88, 0.74, 0.32)

# Passenger colors
const JACKET_TEAL := Color(0.20, 0.52, 0.56)
const PANTS_DARK := Color(0.22, 0.24, 0.28)
const SKIN_TONE := Color(0.84, 0.68, 0.56)
const HAIR_BROWN := Color(0.32, 0.22, 0.16)
const SHOE_BROWN := Color(0.40, 0.28, 0.20)


func reset() -> void:
	state = State.IDLE
	timer = 0.0
	pos = START_POS
	chaser_pos = START_POS - Vector2(44.0, 0.0)
	triggered = false
	human_hit = false
	booped = false
	barked = false
	dodged = false
	threatened = false
	last_joint_idx = -1


func tick(delta: float, dog_pos: Vector2, _dog_vel: Vector2, human_pos: Vector2) -> Dictionary:
	var out: Dictionary = {
		"warn": false,
		"roll": false,
		"clatter": false,
		"bump": false,
		"boop": false,
		"dodge": false,
	}

	match state:
		State.IDLE:
			if not triggered and (dog_pos.y < TRIGGER_Y or human_pos.y < TRIGGER_Y) and human_pos.y > CROSSING_Y:
				state = State.TELEGRAPH
				timer = WARN_DURATION
				triggered = true
				out["warn"] = true

		State.TELEGRAPH:
			timer -= delta
			if timer <= 0.0:
				state = State.ROLLING
				timer = 0.0
				out["roll"] = true

		State.ROLLING:
			timer += delta
			pos.x = minf(END_POS.x, pos.x + ROLL_SPEED * delta)
			chaser_pos.x = minf(END_POS.x - 38.0, chaser_pos.x + CHASER_SPEED * delta)

			# Clatter over terrazzo brass joints (every 132 px)
			var joint_idx := int(pos.x / 132.0)
			if joint_idx != last_joint_idx:
				last_joint_idx = joint_idx
				out["clatter"] = true

			# Check human hazard bump
			if not human_hit and absf(human_pos.y - CROSSING_Y) < BUMP_RADIUS and absf(human_pos.x - pos.x) < BUMP_RADIUS:
				human_hit = true
				out["bump"] = true

			# Check dog boop trick
			if not booped and dog_pos.distance_to(pos) < BOOP_RADIUS:
				booped = true
				out["boop"] = true

			if pos.x >= END_POS.x:
				state = State.SETTLED
				timer = 0.0

		State.SETTLED:
			timer += delta
			if chaser_pos.x < END_POS.x - 38.0:
				chaser_pos.x = minf(END_POS.x - 38.0, chaser_pos.x + CHASER_SPEED * delta)

			# Dog can still boop settled trolley once if not booped yet
			if not booped and dog_pos.distance_to(pos) < BOOP_RADIUS:
				booped = true
				out["boop"] = true

	_dodge(human_pos, out)
	return out


func _dodge(human_pos: Vector2, out: Dictionary) -> void:
	if state != State.ROLLING and state != State.SETTLED:
		return
	var close := state == State.ROLLING and pos.distance_to(human_pos) <= THREAT
	var step := NearMiss.consider(close, human_hit, threatened, dodged)
	threatened = bool(step["threatened"])
	if bool(step["dodge"]):
		dodged = true
		out["dodge"] = true


func on_bark(dog_pos: Vector2) -> bool:
	if state in [State.TELEGRAPH, State.ROLLING] and not barked:
		if dog_pos.distance_to(pos) < BARK_RADIUS or dog_pos.distance_to(chaser_pos) < BARK_RADIUS:
			barked = true
			return true
	return false


func draw(m: Node2D, b: ShapeBatch, vt: float, vb: float) -> void:
	if pos.y < vt - 80.0 or pos.y > vb + 80.0:
		return

	var tremble := Vector2.ZERO
	if state == State.TELEGRAPH:
		tremble.x = sin(timer * 40.0) * 1.5
	elif state == State.ROLLING:
		tremble.y = sin(timer * 28.0) * 1.0

	var tp := pos + tremble
	var cp := chaser_pos

	b.rect(Rect2(tp + Vector2(-20.0, -13.0) + Shade.light * 7.0, Vector2(40.0, 26.0)), SHADOW)

	# the trolley: wheels, a wire deck, the bumper in front, the handle behind
	for wo: Vector2 in [Vector2(15.0, -13.0), Vector2(15.0, 13.0), Vector2(-15.0, -13.0), Vector2(-15.0, 13.0)]:
		Things.rod(b, tp + wo - Vector2(2.6, 0.0), tp + wo + Vector2(2.6, 0.0), 3.4, WHEEL_BLACK, 0.6)
	Things.box(b, tp, Vector2.RIGHT, 40.0, 26.0, CHROME_MID, 1.4, 0.0)
	for k in range(7):
		var wx := tp.x - 15.0 + float(k) * 5.0
		b.line(Vector2(wx, tp.y - 11.0), Vector2(wx, tp.y + 11.0), CHROME_DARK, 0.9)
	Things.rod(b, tp + Vector2(19.0, -12.0), tp + Vector2(23.0, 0.0), 2.4, CHROME_BRIGHT)
	Things.rod(b, tp + Vector2(23.0, 0.0), tp + Vector2(19.0, 12.0), 2.4, CHROME_BRIGHT)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, tp + Vector2(-19.0, 12.0 * s), tp + Vector2(-26.0, 12.0 * s), 2.4, CHROME_BRIGHT)
	Things.rod(b, tp + Vector2(-26.0, -13.0), tp + Vector2(-26.0, 13.0), 3.6, HANDLE_RED)

	# the cases, stacked and shifting as it rolls
	var wobble := sin(timer * 28.0) * 1.5 if state == State.ROLLING else 0.0
	Things.suitcase(b, tp + Vector2(-1.0 + wobble, 0.0), Vector2.RIGHT, 30.0, 21.0, SUITCASE_NAVY)
	Things.suitcase(b, tp + Vector2(1.0 + wobble * 0.7, -1.0), Vector2.RIGHT, 21.0, 14.0, SUITCASE_YELLOW)
	Things.turned(b, tp + Vector2(2.0 + wobble * 0.4, 0.0), Vector2.RIGHT, [[-6.0, 3.4], [0.0, 4.4], [6.0, 3.4]], SUITCASE_CORAL, 0.2, 0.8)
	b.line(tp + Vector2(-8.0 + wobble, -10.0), tp + Vector2(-8.0 + wobble, 10.0), STRAP_BLACK, 2.0)
	b.rect(Rect2(tp.x - 10.0 + wobble, tp.y - 9.0, 4.0, 4.0), BUCKLE_GOLD)

	# the passenger whose it is
	var o := {"top": JACKET_TEAL, "coat": true, "skin": SKIN_TONE, "hair": HAIR_BROWN, "hair_style": "bun"}
	var stride := -1.0
	match state:
		State.TELEGRAPH:
			o["arms"] = NpcFigure.Arms.UP
		State.ROLLING:
			stride = fposmod(timer * 18.0, TAU)
			o["step"] = 1.5
			o["hands"] = [cp + Vector2(20.0, -5.0 + sin(timer * 18.0) * 2.0), cp + Vector2(20.0, 5.0 - sin(timer * 18.0) * 2.0)]
		State.SETTLED:
			o["hands"] = [cp + Vector2(8.0, -5.0), cp + Vector2(8.0, 5.0)]        # on the knees, out of breath
		State.IDLE:
			o["hands"] = [cp + Vector2(13.0, -6.0), cp + Vector2(13.0, 6.0)]
	NpcFigure.person(b, cp, Vector2.RIGHT, 5, stride, o)
