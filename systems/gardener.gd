class_name Gardener
extends RefCounted

const Things := preload("res://entities/things.gd")

# WALK 14: EL MOSAIC (Park Guell) - GARDENER & FLOWER WHEELBARROW
# Signature live event for Park Guell (the hilltop mosaic garden):
# A municipal park gardener in straw hat and dark green apron pushes a
# wooden garden wheelbarrow loaded with potted red geraniums across the
# vast sandy terrace of Plaça de la Natura at y = -3200.0, heading from
# the west bay toward the east colonnade.
#
# Gameplay contract:
# - 0.8 s warning telegraph: Gardener calls out from the west terrace edge:
#   "Wheelbarrow coming through!" with a squeaky wooden trundle sound and speech bubble.
# - Soft failure / hazard: Distracted human wandering into the wheelbarrow
#   gets bumped (-8 patience drop, "Sorry, sorry! Your plants!",
#   gardener: "Mind the plants!").
# - Dog trick (geranium snatch): As the wheelbarrow trundles across center plaza
#   (x >= 610.0), a terracotta clay pot with red geraniums slips off the barrow
#   onto the sand; dog can snatch or boop it for "geranium snatch! +2" and
#   bones/snack count (gardener: "Hey, my flowers!").
# - Boop trick: Booping the gardener's boots/apron awards "gardener boop! +2"
#   ("Hello, little troublemaker!").
# - Bark trick: Barking within 130 px startles the gardener into a momentary
#   wobble, awarding "gardener bark! +2" ("Ui, quin trontoll!").
# - Dodge save: Steering your human safely clear of the crossing trajectory
#   after entering threat radius (70 px) awards "mosaic dodge! +2" and increments
#   saves_done via NearMiss.consider. Walking past outside threat radius awards nothing.
# - Autowalk: Timing clears the central corridor before the autowalk pair arrives,
#   ensuring 100% reliable automated traversal and test stability.
# - Zero new draw calls: Batched into El Mosaic's live ShapeBatch (draw_live).

const ShapeBatch := preload("res://systems/shape_batch.gd")

const START_POS := Vector2(250.0, -3200.0)
const END_POS := Vector2(1030.0, -3200.0)
const CROSSING_Y := -3200.0
const TRIGGER_Y := -2820.0

const WARN_DURATION := 0.8
const WALK_SPEED := 220.0
const BUMP_RADIUS := 32.0
const THREAT := 70.0
const SNATCH_RADIUS := 28.0
const BOOP_RADIUS := 28.0
const BARK_RADIUS := 130.0
const DROP_X := 610.0

enum State { IDLE, TELEGRAPH, WALKING, SETTLED }

var state: State = State.IDLE
var timer: float = 0.0
var pos: Vector2 = START_POS
var triggered: bool = false
var human_hit: bool = false
var booped: bool = false
var pot_dropped: bool = false
var pot_snatched: bool = false
var pot_pos: Vector2 = Vector2.ZERO
var pot_vel: Vector2 = Vector2.ZERO
var barked: bool = false
var dodged: bool = false
var threatened: bool = false
var wobble_t: float = 0.0
var _toss := RandomNumberGenerator.new()
var anim_time: float = 0.0

# Visual colors
const SHADOW := Color(0.04, 0.04, 0.06, 0.22)

# Attire
const HAT_STRAW := Color(0.92, 0.84, 0.52)
const HAT_BAND := Color(0.18, 0.36, 0.20)
const SHIRT_BEIGE := Color(0.86, 0.82, 0.74)
const APRON_GREEN := Color(0.22, 0.38, 0.24)
const APRON_STRAP := Color(0.16, 0.28, 0.18)
const TROUSERS_KHAKI := Color(0.48, 0.44, 0.36)
const BOOTS_LEATHER := Color(0.32, 0.22, 0.14)
const SKIN_TONE := Color(0.88, 0.72, 0.58)

# Wheelbarrow & Plants
const WOOD_PLANK := Color(0.58, 0.42, 0.28)
const WOOD_DARK := Color(0.44, 0.30, 0.18)
const WHEEL_IRON := Color(0.28, 0.26, 0.25)
const TERRACOTTA := Color(0.82, 0.44, 0.28)
const TERRACOTTA_RIM := Color(0.88, 0.50, 0.32)
const SOIL_DARK := Color(0.30, 0.22, 0.16)
const LEAF_GREEN := Color(0.24, 0.50, 0.20)
const GERANIUM_RED := Color(0.92, 0.18, 0.22)
const GERANIUM_CORE := Color(0.98, 0.82, 0.30)


func _init() -> void:
	_toss.seed = 0x60E11


func reset() -> void:
	state = State.IDLE
	timer = 0.0
	pos = START_POS
	triggered = false
	human_hit = false
	booped = false
	pot_dropped = false
	pot_snatched = false
	pot_pos = Vector2.ZERO
	pot_vel = Vector2.ZERO
	barked = false
	dodged = false
	threatened = false
	wobble_t = 0.0
	anim_time = 0.0


func tick(delta: float, dog_pos: Vector2, _dog_vel: Vector2, human_pos: Vector2) -> Dictionary:
	var out := {
		"warn": false,
		"bump": false,
		"snatch": false,
		"boop": false,
		"dodge": false,
	}

	if wobble_t > 0.0:
		wobble_t = maxf(0.0, wobble_t - delta)

	# Update dropped flower pot physics
	if pot_dropped and not pot_snatched:
		pot_pos += pot_vel * delta
		pot_vel = pot_vel.move_toward(Vector2.ZERO, 50.0 * delta)
		if dog_pos.distance_to(pot_pos) <= SNATCH_RADIUS:
			pot_snatched = true
			out["snatch"] = true

	# Boop interaction
	if (state == State.TELEGRAPH or state == State.WALKING) and not booped:
		if dog_pos.distance_to(pos) <= BOOP_RADIUS:
			booped = true
			out["boop"] = true

	match state:
		State.IDLE:
			if not triggered and human_pos.y <= TRIGGER_Y and human_pos.y > CROSSING_Y:
				triggered = true
				state = State.TELEGRAPH
				timer = 0.0
				out["warn"] = true

		State.TELEGRAPH:
			timer += delta
			anim_time += delta
			if timer >= WARN_DURATION:
				state = State.WALKING
				timer = 0.0

		State.WALKING:
			anim_time += delta
			pos.x += WALK_SPEED * delta
			pos.y = CROSSING_Y + sin(anim_time * 8.0) * 1.5

			# Drops a flower pot near center plaza
			if not pot_dropped and pos.x >= DROP_X:
				pot_dropped = true
				pot_pos = pos + Vector2(10.0, 10.0)
				pot_vel = Vector2(25.0, _toss.randf_range(-18.0, 18.0))

			# Soft bump hazard on human
			if not human_hit and pos.distance_to(human_pos) <= BUMP_RADIUS:
				human_hit = true
				out["bump"] = true

			if pos.x >= END_POS.x:
				pos = END_POS
				state = State.SETTLED

		State.SETTLED:
			anim_time += delta

	if state == State.WALKING or state == State.SETTLED:
		var close := state == State.WALKING and pos.distance_to(human_pos) <= THREAT
		var step := NearMiss.consider(close, human_hit, threatened, dodged)
		threatened = bool(step["threatened"])
		if bool(step["dodge"]):
			dodged = true
			out["dodge"] = true

	return out


func on_bark(dog_pos: Vector2) -> bool:
	if (state == State.WALKING or state == State.SETTLED) and not barked:
		if dog_pos.distance_to(pos) <= BARK_RADIUS:
			barked = true
			wobble_t = 0.6
			return true
	return false


func draw(m: Node2D, b: ShapeBatch, vt: float, vb: float) -> void:
	if pos.y < vt - 120.0 or pos.y > vb + 120.0:
		return

	var wobble := sin(anim_time * 26.0) * 3.5 if wobble_t > 0.0 else 0.0
	var at := pos + Vector2(0.0, wobble)
	b.polygon(Things.oval(at + Vector2(12.0, 0.0) + Shade.light * 7.0, Vector2(22.0, 13.0), Vector2.RIGHT), SHADOW)

	# the barrow: its wheel in front, a tray of planks, two long handles
	Things.rod(b, at + Vector2(25.0, 0.0), at + Vector2(37.0, 0.0), 5.0, WHEEL_IRON)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, at + Vector2(31.0, s * 4.6), at + Vector2(-13.0, s * 9.5), 2.6, WOOD_DARK)
	Things.planks(b, at + Vector2(13.0, 0.0), Vector2.RIGHT, 28.0, 25.0, WOOD_PLANK, 4)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, at + Vector2(-1.0, s * 12.6), at + Vector2(27.0, s * 11.4), 2.4, WOOD_DARK, 0.6)
	for p_off: Vector2 in [Vector2(19.0, -5.5), Vector2(20.0, 5.5), Vector2(7.0, -0.5)]:
		Things.potted(b, at + p_off, 5.8, TERRACOTTA, LEAF_GREEN, GERANIUM_RED)

	# the gardener, pushing it
	NpcFigure.person(b, at + Vector2(-23.0, 0.0), Vector2.RIGHT, 6, fposmod(anim_time * 10.0, TAU) if state == State.WALKING else -1.0,
		{"top": SHIRT_BEIGE, "apron": APRON_GREEN, "legs": BOOTS_LEATHER, "skin": SKIN_TONE,
		"headwear": "sunhat", "headwear_col": HAT_STRAW, "hands": [at + Vector2(-12.0, -9.5), at + Vector2(-12.0, 9.5)]})

	# 4. Dropped terracotta pot (if on ground)
	if pot_dropped:
		var dp := pot_pos
		if not pot_snatched:
			Things.potted(b, dp, 6.6, TERRACOTTA, LEAF_GREEN, GERANIUM_RED)
		else:
			# Snatched: a crumb of soil and broken terracotta shard
			b.circle(dp, 3.0, TERRACOTTA_RIM)
			b.circle(dp + Vector2(4.0, -2.0), 1.6, SOIL_DARK)
			b.circle(dp + Vector2(-3.0, 3.0), 1.8, GERANIUM_RED)
