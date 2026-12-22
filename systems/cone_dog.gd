class_name ConeDog
extends RefCounted

const Form := preload("res://entities/form.gd")
const DogLook := preload("res://entities/dog_appearance.gd")
const Things := preload("res://entities/things.gd")

# WALK 20: EL VETERINARI - RUNAWAY CONE-OF-SHAME DOG & DROPPED TREAT
# Signature live event for El Veterinari (the vet clinic):
# A panicked little dog wearing an oversized translucent white Elizabethan
# collar (el gos amb con de vergonya / campana d'Elisabet) bursts out of
# Radiografia at y = -2180.0, scrambling frantically across the slippery
# linoleum corridor towards the east waiting chairs.
#
# Gameplay contract:
# - 0.8 s warning telegraph: Radiografia door rattles ajar at x = 360.0, y = -2200.0,
#   and a vet nurse in clinical teal scrubs pops out with a clipboard waving
#   frantically and shouting "Cone dog on the loose!" with a speech bubble.
# - Soft failure / hazard: distracted human wandering into the cone dog's trajectory
#   gets bumped by the wide plastic cone (-8 patience drop, "Ow, that cone is hard!").
# - Dog trick: as the pup scrambles across the linoleum, a savory clinic treat
#   (bacon pill pocket) drops from its mouth; pouncing or booping it awards
#   "treat snatch! +2".
# - Bark trick: barking near the crossing cone dog startles it into a comic skid
#   and pirouette, awarding "cone bark! +2" (muffled "Yip!").
# - Boop trick: booping the cone directly awards "cone boop! +2".
# - Dodge: steering your human safely clear past the crossing trajectory
#   awards "clinic dodge! +2" / "Whew, nice dodge!".
# - Autowalk: timing naturally clears the center line (x = 640.0) before the
#   autowalk pair arrives, ensuring 100% reliable automated traversal and test stability.
# - Zero new draw calls: batched into El Veterinari's existing ShapeBatch.

const ShapeBatch := preload("res://systems/shape_batch.gd")

const START_POS := Vector2(360.0, -2180.0)
const END_POS := Vector2(885.0, -2180.0)
const CROSSING_Y := -2180.0
const TRIGGER_Y := -2000.0

const WARN_DURATION := 0.8
const RUN_SPEED := 185.0
const BUMP_RADIUS := 32.0
const THREAT := 64.0
const DOOR := Vector2(360.0, -2200.0)
const SNATCH_RADIUS := 28.0
const BOOP_RADIUS := 26.0
const BARK_RADIUS := 140.0
const TREAT_DROP_X := 530.0

enum State { IDLE, TELEGRAPH, RUNNING, SETTLED }

var state: State = State.IDLE
var timer: float = 0.0
var pos: Vector2 = START_POS
var triggered: bool = false
var human_hit: bool = false
var booped: bool = false
var treat_dropped: bool = false
var treat_snatched: bool = false
var treat_pos: Vector2 = Vector2.ZERO
var treat_vel: Vector2 = Vector2.ZERO
var barked: bool = false
var dodged: bool = false
var threatened: bool = false
var anim_time: float = 0.0
var _toss := RandomNumberGenerator.new()

# Visual colors
const SHADOW := Color(0.04, 0.05, 0.08, 0.20)

# Dog colors
const COAT_FAWN := Color(0.82, 0.62, 0.38)
const COAT_DARK := Color(0.55, 0.36, 0.20)
const BELLY_CREAM := Color(0.92, 0.85, 0.72)
const NOSE_BLACK := Color(0.12, 0.10, 0.10)

# Cone of shame
const CONE_WHITE := Color(0.95, 0.97, 1.0, 0.85)
const CONE_RIM := Color(0.85, 0.90, 0.98, 0.95)
const CONE_SHADE := Color(0.75, 0.82, 0.92, 0.50)
const COLLAR_BLUE := Color(0.20, 0.45, 0.85)

# Vet Nurse
const SCRUB_TEAL := Color(0.20, 0.65, 0.60)
const PANTS_WHITE := Color(0.95, 0.95, 0.95)
const HAIR_BROWN := Color(0.35, 0.22, 0.15)
const SKIN_TONE := Color(0.88, 0.72, 0.60)
const CLIPBOARD_WOOD := Color(0.70, 0.55, 0.38)
const CLIPBOARD_PAPER := Color(0.98, 0.98, 0.96)

# Dropped Treat (Bacon Pill Pocket)
const TREAT_BROWN := Color(0.62, 0.32, 0.22)
const TREAT_TAN := Color(0.88, 0.78, 0.58)


func _init() -> void:
	# its own sequence: a treat's scatter must not shift the walk's rng
	_toss.seed = 0xC0E1D06


func reset() -> void:
	state = State.IDLE
	timer = 0.0
	pos = START_POS
	triggered = false
	human_hit = false
	booped = false
	treat_dropped = false
	treat_snatched = false
	treat_pos = Vector2.ZERO
	treat_vel = Vector2.ZERO
	barked = false
	dodged = false
	threatened = false
	anim_time = 0.0


func tick(delta: float, dog_pos: Vector2, _dog_vel: Vector2, human_pos: Vector2) -> Dictionary:
	var out: Dictionary = {
		"warn": false,
		"scuffle": false,
		"bump": false,
		"boop": false,
		"drop_treat": false,
		"snatch": false,
		"dodge": false,
	}

	anim_time += delta

	# Dropped treat physics
	if treat_dropped and not treat_snatched:
		if treat_vel.length() > 2.0:
			treat_pos += treat_vel * delta
			treat_vel = treat_vel.move_toward(Vector2.ZERO, 90.0 * delta)
		if dog_pos.distance_to(treat_pos) < SNATCH_RADIUS:
			treat_snatched = true
			out["snatch"] = true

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
				state = State.RUNNING
				out["scuffle"] = true

		State.RUNNING:
			pos.x += RUN_SPEED * delta

			# Drop treat as dog reaches central floor
			if not treat_dropped and pos.x >= TREAT_DROP_X:
				treat_dropped = true
				treat_pos = pos + Vector2(2.0, 4.0)
				treat_vel = Vector2(50.0, _toss.randf_range(-15.0, 15.0))
				out["drop_treat"] = true

			# Soft bump on distracted human
			if not human_hit and human_pos.distance_to(pos) < BUMP_RADIUS:
				human_hit = true
				out["bump"] = true

			# Dog boop on cone dog
			if not booped and dog_pos.distance_to(pos) < BOOP_RADIUS:
				booped = true
				out["boop"] = true

			# Reached east side
			if pos.x >= END_POS.x:
				pos = END_POS
				state = State.SETTLED

		State.SETTLED:
			pass

	if state == State.RUNNING or state == State.SETTLED:
		var close := state == State.RUNNING and pos.distance_to(human_pos) <= THREAT
		var step := NearMiss.consider(close, human_hit, threatened, dodged)
		threatened = bool(step["threatened"])
		if bool(step["dodge"]):
			dodged = true
			out["dodge"] = true

	return out


func on_bark(bark_pos: Vector2) -> bool:
	if state == State.RUNNING and not barked and pos.distance_to(bark_pos) < BARK_RADIUS:
		barked = true
		return true
	return false


# Vector art batched into El Veterinari's existing ShapeBatch
func draw(m: Node2D, b: ShapeBatch, vt: float, vb: float) -> void:
	if m.lvl != "vet":
		return

	# Only draw if within vertical view span
	if CROSSING_Y < vt - 120.0 or CROSSING_Y > vb + 120.0:
		return

	# 1. Radiografia door swung open when triggered
	if state != State.IDLE:
		var dp := DOOR
		# Open door opening (interior dark hallway)
		b.rect(Rect2(dp.x - 30.0, dp.y - 35.0, 28.0, 70.0), Color(0.15, 0.18, 0.20))
		# Door panel angled open into hallway
		b.rect(Rect2(dp.x - 24.0, dp.y - 32.0, 8.0, 64.0), Color(0.58, 0.42, 0.30))

		# Vet nurse standing at the doorway
		var np := Vector2(dp.x - 12.0, dp.y + 10.0)
		# her scrubs, and a clipboard held at her front
		NpcFigure.person(b, np, Vector2.RIGHT, 21, -1.0, {"top": SCRUB_TEAL, "legs": PANTS_WHITE.darkened(0.08), "skin": SKIN_TONE,
			"hair": HAIR_BROWN, "hair_style": "bun", "hands": [np + Vector2(14.0, 7.0), np + Vector2(15.0, -5.0)]})
		Things.box(b, np + Vector2(18.0, 1.0), Vector2.DOWN, 13.0, 10.0, CLIPBOARD_WOOD, 0.8, 0.0)
		b.rect(Rect2(np.x + 14.6, np.y - 3.6, 6.8, 9.2), CLIPBOARD_PAPER)

	# 2. Dropped treat on linoleum floor
	if treat_dropped and not treat_snatched:
		b.circle(treat_pos + Shade.light * 2.0, 4.0, SHADOW)
		Things.ball(b, treat_pos, 4.2, TREAT_BROWN, 0.24)
		b.circle(treat_pos + Vector2(0.6, 0.8), 1.8, TREAT_TAN)

	# 3. Cone Dog
	if state == State.RUNNING or state == State.SETTLED or state == State.TELEGRAPH:
		var dp := pos
		var running := state == State.RUNNING
		var fwd := Vector2.RIGHT.rotated(sin(anim_time * 22.0) * 0.12 if running else 0.0)
		var sd := fwd.orthogonal()
		b.polygon(Things.oval(dp + Shade.light * 5.0, Vector2(20.0, 9.0), fwd), SHADOW)
		if running:
			# claws finding nothing to hold on the lino
			for q: Vector2 in [Vector2(-24.0, -4.0), Vector2(-27.0, 5.0), Vector2(-22.0, 10.0)]:
				b.line(dp + q, dp + q + Vector2(9.0, 0.0), Color(0.92, 0.96, 0.95, 0.5), 1.2)
		var who: Dictionary = DogLook.get_profile("compact_point_ear")
		DogLook.draw_dog(b, who, dp, fwd, anim_time * 28.0 if running else 0.0, anim_time * (30.0 if running else 6.0))

		# the cone of shame: buckled at the neck, flaring out past the nose,
		# clear enough to see the face inside
		var muzzle := dp + DogLook.mouth_offset(who, fwd)
		var neck := muzzle - fwd * 14.0
		var rim := muzzle + fwd * 4.0
		var cone := PackedVector2Array([neck - sd * 6.0, rim - sd * 17.0, rim + fwd * 3.4 - sd * 9.0, rim + fwd * 4.6, rim + fwd * 3.4 + sd * 9.0, rim + sd * 17.0, neck + sd * 6.0])
		b.shaded(cone, PackedColorArray([Color(CONE_WHITE, 0.62), Color(CONE_WHITE, 0.42), Color(CONE_WHITE, 0.30), Color(CONE_WHITE, 0.26), Color(CONE_SHADE, 0.34), Color(CONE_SHADE, 0.52), Color(CONE_SHADE, 0.62)]))
		for k in range(cone.size() - 1):
			b.line(cone[k], cone[k + 1], Form.INK, 2.4 if k > 0 and k < 5 else 1.6)
		for k in range(1, 5):
			b.line(cone[k], cone[k + 1], CONE_RIM, 1.2)
		Things.rod(b, neck - sd * 6.4, neck + sd * 6.4, 3.4, COLLAR_BLUE)
