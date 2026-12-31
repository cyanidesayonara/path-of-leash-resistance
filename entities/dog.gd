extends CharacterBody2D

# The player: Millie, a medium-sized mutt, black with salt and pepper
# thrown in. Fast, agile, responsible for the entire relationship.

const SPEED := 330.0
const ACCEL := 2400.0
const Surfaces := preload("res://world/surfaces.gd")
const GroundSigns := preload("res://systems/ground_signs.gd")
const MoodSign := preload("res://hud/mood_sign.gd")
const MoodWiring := preload("res://systems/mood_wiring.gd")
const NatureCall := preload("res://systems/nature_call.gd")

# what she is recoloured to as stone: shadow to light, by her own colours' value
const STONE_LO := Color(0.66, 0.64, 0.60)
const STONE_HI := Color(0.94, 0.92, 0.86)

var planted := false
# dug in and being hauled anyway: set by main when the leash drags a planted
# dog along, 1.0 on the frame it happens and fading; skid_dir is which way
var skid := 0.0
var skid_dir := Vector2.ZERO
var input_active := false
var dragged := false
# how hard the taut leash has her, 0..1 (the leash's taut amount), set by
# main.gd with `dragged`: control authority eases out with it, not at once
var drag_amt := 0.0
var bladder_slow := false
var sand_slow := false
var swimming := false
# what she is standing on right now, as a Surfaces.S value. Set by main
# each tick from surface_at(); the table in surfaces.gd says what it means.
var surface := Surfaces.S.PAVEMENT
var slick := false
# set by main while she is wading in the flood. One sideways scale inside
# the tick; a multiply on velocity every frame compounded into a crawl.
var flooded := false
const FLOOD_STEER := 0.55
var ice := false
var auto := false
var auto_move := Vector2.ZERO
# the zoomies: a reserve of energy the dog is dying to burn. Turbo spends
# it for a burst of speed; a walk should always shed some, like pee/poop.
var energy := 1.0
# while a dare's clock runs the zoomies are free (main sets it): every swing
# needs them, and a dare is 20-odd seconds of nothing but swings
var free_turbo := false
# set by main each tick from mood.gd: a mood changes how she handles, not just
# how the screen looks, and the handling is meant to land first. 1.0 is an
# ordinary unbothered dog; wobble is a veer in radians the zoomies add on top
# of wherever the player actually pointed.
var mood_speed := 1.0
var mood_accel := 1.0
var mood_wobble := 0.0
var turbo_active := false
const TURBO_MULT := 1.7
# zoomies grip: Millie's, scaled by each breed's acceleration
const TURBO_ACCEL := 3200.0
# the collision circle every walk is built round; a breed's gap_mult scales it
const BODY_RADIUS := 14.0
# A breed drawn on another's frame: the proportions, gait and muzzle are the
# frame's, and only what makes her herself (ears, tail, markings) is her own.
# The ratonero is a smaller, squarer mongrel; the podenco a galgo's frame.
const Form := preload("res://entities/form.gd")
const BODY_PLAN := {"ratonero bodeguero": "mongrel", "podenco": "galgo"}
const DRAW_SCALE := {"ratonero bodeguero": 0.84}
# the white of a tricolor's or a podenco's markings, whatever the coat
const MARK_WHITE := Color(0.93, 0.91, 0.87)
const MARK_TAN := Color(0.74, 0.52, 0.30)
var tumble_t := 0.0
var stone_t := 0.0   # turned to stone by La Lleona: rooted and braced
# riding a loose tile (ride()): time left, of, and the carried velocity
var ride_t := 0.0
var ride_time := 0.0
var ride_vel := Vector2.ZERO
const RIDE_STEER := 2.2
var hole_cd := 0.0
var squat_t := 0.0
var squat_ui := 0.0
# while nature calls: 0 not calling, 1 calling on a poor spot, 2 on a good
# spot (main.poop_spot_good): the bubble over her head then has grass in it
var poop_cue := 0
var bark_cd := 0.0
var bark_anim := 0.0
var peeing := false
var tempted := false
var facing := Vector2.UP
# the way she is drawn facing: `facing` jumps to whatever way is pressed, and
# drawn that way she snapped from one heading to the next (_draw)
var _face_drawn := Vector2.UP
var _face_at := -10             # the physics frame it was last eased on
var hip_dir := Vector2.DOWN
var gait := 0.0
# 0 a trot, 1 the zoomies' gallop: her front paws land together, then her hind
var gallop := 0.0
# Draw-only motion for terminal beats. Gameplay position and rotation stay
# authoritative; the leash receives the same world offset separately.
var presentation_offset := Vector2.ZERO
var presentation_rotation := 0.0
# a cutscene's walking speed (systems/arrival.gd); velocity is zero then
var presentation_speed := 0.0
var flecks: Array[Vector2] = []
var main: Node2D
var preview_mode := false
var preview_collar := ""
var preview_bandana := ""
var preview_coat := ""
# the raw movement input, so main can tell how hard she is scrambling away
# from a brink during a teeter
var input_dir := Vector2.ZERO
# a jump's height (the agility course's jumps): looks only, the body is drawn
# that far up over a shadow that stays on the ground
var hop := 0.0
# The hop (systems/hop.gd): while air_t runs she is off the ground, carried
# at air_vel, her body lifted air_h at the top of the arc. No steering in the
# air; she lands where she meant to.
var air_t := 0.0
var air_dur := 0.0
var air_vel := Vector2.ZERO
var air_h := 0.0
var hop_puff_t := 0.0
var prev_hop := 0.0
var land_squash_t := 0.0
var launch_stretch_dir := Vector2.ZERO
var launch_stretch_t := 0.0
# While set (not zero) she faces this way whatever the stick says: in the rope
# tug she faces the toy, so pulling away from it is backing up, rump first.
var face_lock := Vector2.ZERO
# how braced she is, 0..1, easing in while face_lock holds: front paws
# planted out ahead, back paws spread
var brace := 0.0
const BRACE_RATE := 4.0
# live dog actions (0..1), eased by main while she digs, sniffs, or drinks
var digging := 0.0
var sniffing := 0.0
var drinking := 0.0
# Her idle quirk (Game.DOGS' "quirk"): stood still a while, on a walk or in
# the wardrobe, she does her own small thing now and then. Drawing only: it
# never reaches tick(), so where she is and how fast are untouched. Moving,
# or any input at all, ends it at once.
const QUIRK_FIRST := 4.0       # seconds stood still before the first
const QUIRK_GAP_MIN := 8.0     # then one every this many to...
const QUIRK_GAP_MAX := 15.0
const QUIRK_LEN := 1.5
const QUIRK_STILL_SPEED := 5.0
var quirks := true
var quirk := ""                # the one playing, or ""
var quirk_u := 0.0             # how far through it, 0..1
var _quirk_n := -1             # which of this stillness's quirks it is
var _still_since := 0          # AnimClock msec she was last moving or asked anything
var _still_known := false
var _snorted := -1
# the pose it makes, worked out once a frame for _draw_shapes
var _q_shift := Vector2.ZERO
var _q_scale := Vector2.ONE


func base_speed() -> float:
	return SPEED * (Game.dog_speed_mult() if Game != null else 1.0)


func base_accel() -> float:
	return ACCEL * (Game.dog_accel_mult() if Game != null else 1.0)


func plant_grip_mult() -> float:
	return Game.dog_plant_mult() if Game != null else 1.0


func herd_mult() -> float:
	return Game.dog_herd_mult() if Game != null else 1.0


func muck_mult() -> float:
	return Game.dog_muck_mult() if Game != null else 1.0

var col_shape: CollisionShape2D


func mass_mult() -> float:
	return Game.dog_mass_mult() if Game != null else 1.0


func reel_mult() -> float:
	return Game.dog_reel_mult() if Game != null else 1.0


func gap_mult() -> float:
	return Game.dog_gap_mult() if Game != null else 1.0


func collision_radius() -> float:
	return BODY_RADIUS * gap_mult()


func apply_breed_shape() -> void:
	if col_shape != null and col_shape.shape is CircleShape2D:
		(col_shape.shape as CircleShape2D).radius = collision_radius()


func _dog_key() -> String:
	return Game.dog if Game != null else "millie"


func _dog_breed() -> String:
	return Game.dog_breed(_dog_key()) if Game != null else "mongrel"


func setup(m: Node2D) -> void:
	main = m
	apply_breed_shape()


func set_cosmetic_preview(collar_key: String, bandana_key: String, coat_key := "") -> void:
	preview_collar = collar_key
	preview_bandana = bandana_key
	preview_coat = coat_key
	queue_redraw()


func _coat_data() -> Dictionary:
	# in the wardrobe the highlighted coat shows on the preview dog before
	# you have bought it; in the world it is always the equipped one
	if preview_mode and Game.COATS.has(preview_coat):
		return Game.coat_look(preview_coat)
	return Game.coat_data()


func _cosmetic_collar_key() -> String:
	if preview_mode and Game.COLLARS.has(preview_collar):
		return preview_collar
	return Game.collar if Game.COLLARS.has(Game.collar) else "red"


func _cosmetic_bandana_key() -> String:
	if preview_mode and Game.BANDANAS.has(preview_bandana):
		return preview_bandana
	return Game.bandana if Game.BANDANAS.has(Game.bandana) else "none"


func get_ear_dynamics() -> Dictionary:
	var t := AnimClock.msec() / 1000.0
	var spd := _draw_speed()
	var speed_ratio := clampf(spd / base_speed(), 0.0, 1.8)
	var turbo_f := 1.0 if turbo_active else 0.0
	var wind_trail := speed_ratio * 3.2 + turbo_f * 2.6
	var flutter := sin(t * 34.0) * (0.6 * speed_ratio + 1.4 * turbo_f)
	var target_hip := -facing
	var turn_lag := (-facing).cross(hip_dir)
	var centrifugal_sway := clampf(turn_lag * 6.0, -2.8, 2.8)
	var crouching := peeing or squat_t > 0.0 or squat_ui > 0.0
	var twitch := 0.0
	var twitch_side := 1.0
	if spd < 5.0 and not crouching:
		var idle_cycle := fmod(t + 0.4, 4.2)
		if idle_cycle < 0.22:
			twitch = sin(idle_cycle / 0.22 * TAU) * 1.8
			twitch_side = -1.0 if fmod(t, 8.4) < 4.2 else 1.0
	return {
		"speed_ratio": speed_ratio,
		"wind_trail": wind_trail,
		"flutter": flutter,
		"centrifugal_sway": centrifugal_sway,
		"twitch": twitch,
		"twitch_side": twitch_side,
	}


func _bandana_points(shoulder: Vector2, forward: Vector2) -> PackedVector2Array:
	var side := forward.orthogonal()
	var base := shoulder - forward
	if preview_mode:
		return PackedVector2Array([
			base + side * 7.0,
			base - side * 7.0,
			shoulder - forward * 15.0,
		])
	var speed_ratio := clampf(_draw_speed() / base_speed(), 0.0, 1.8)
	var turbo_f := 1.0 if turbo_active else 0.0
	var wg := float(main.wind_gust) if main != null and main.get("wind_gust") != null else 0.0
	var wd: Vector2 = main.wind_dir if main != null and main.get("wind_dir") != null else Vector2.RIGHT
	var wk := Game.wind_amount()
	var flutter := sin(AnimClock.msec() / 1000.0 * 24.0) * (1.1 * speed_ratio + 1.8 * turbo_f + 1.4 * wg)
	var wind_push := wd * (1.2 * wk + 4.5 * wg)
	return PackedVector2Array([
		base + side * 7.0,
		base - side * 7.0,
		shoulder - forward * (15.0 + speed_ratio * 2.2 + turbo_f * 2.0) + side * flutter + wind_push,
	])


func _ready() -> void:
	z_index = 10
	if not preview_mode:
		collision_layer = 2
		# 1 is everything solid; 8 is what only she has to go round (El Bosc's
		# fallen trunks, which the owner steps over)
		collision_mask = 1 | 8
		# Top down, nothing is a floor or a ceiling. Grounded mode took every
		# south face for a ceiling and threw away her sideways speed while she
		# touched one, so she crept along a block at 5 px/s; floating slides
		# her along any face at any angle, as walls already did
		motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
		wall_min_slide_angle = 0.0
		col_shape = CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = collision_radius()
		col_shape.shape = sh
		add_child(col_shape)
		for i in range(14):
			flecks.append(Vector2.from_angle(randf() * TAU) * randf_range(2.0, 9.5))
	else:
		var preview_rng := RandomNumberGenerator.new()
		preview_rng.seed = 1729
		for i in range(14):
			flecks.append(Vector2.from_angle(preview_rng.randf() * TAU) * preview_rng.randf_range(2.0, 9.5))


func tick(delta: float) -> void:
	if hop_puff_t > 0.0:
		hop_puff_t = maxf(0.0, hop_puff_t - delta)
	if col_shape != null and col_shape.shape is CircleShape2D:
		var cr := collision_radius()
		if not is_equal_approx((col_shape.shape as CircleShape2D).radius, cr):
			(col_shape.shape as CircleShape2D).radius = cr
	bark_cd = maxf(0.0, bark_cd - delta)
	skid = maxf(0.0, skid - delta * 4.0)
	launch_stretch_t = maxf(0.0, launch_stretch_t - delta)
	land_squash_t = maxf(0.0, land_squash_t - delta)
	if prev_hop > 0.5 and hop <= 0.01:
		land_squash_t = 0.16
	prev_hop = hop
	bark_anim = maxf(0.0, bark_anim - delta)
	hole_cd = maxf(0.0, hole_cd - delta)
	if stone_t > 0.0:
		stone_t -= delta
		if air_t > 0.0:
			air_t = 0.0
			hop = 0.0
		planted = true
		input_active = false
		velocity = Vector2.ZERO
		return
	if squat_t > 0.0:
		# answering nature's call: immobile and braced, come what may
		squat_t -= delta
		if air_t > 0.0:
			air_t = 0.0
			hop = 0.0
		planted = true
		input_active = false
		velocity = Vector2.ZERO
		return
	if tumble_t > 0.0:
		tumble_t -= delta
		if air_t > 0.0:
			air_t = 0.0
			hop = 0.0
		planted = false
		input_active = false
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
		move_and_slide()
		rotation += 13.0 * delta
		if tumble_t <= 0.0:
			rotation = 0.0
		return
	if ride_t > 0.0:
		_tick_ride(delta)
		return
	if air_t > 0.0:
		air_t = maxf(0.0, air_t - delta)
		var u := 1.0 - air_t / maxf(air_dur, 0.001)
		hop = sin(PI * u) * air_h if air_t > 0.0 else 0.0
		planted = false
		turbo_active = false
		velocity = air_vel
		move_and_slide()
		if air_t <= 0.0:
			# she keeps a little of it into the landing, not all of it
			velocity = air_vel * 0.55
		return
	var iv := auto_move if auto else _screen_input()
	input_dir = iv
	input_active = iv.length() > 0.1
	planted = Input.is_action_pressed("plant") and not auto
	var answering_nature := Input.is_action_pressed("pee") and not auto
	# turbo: burn the zoomies for a burst of speed while energy lasts
	turbo_active = energy > 0.0 and input_active and (auto or Input.is_action_pressed("turbo"))
	if main != null and main.get("tug") != null:
		turbo_active = false     # nothing to run at: she is backing up on a rope
	if turbo_active and not free_turbo:
		energy = maxf(0.0, energy - 0.28 * delta)
	var b_spd := base_speed()
	var b_acc := base_accel()
	if planted:
		if velocity.length() > b_spd * 0.6:
			skid = 1.0
			skid_dir = -velocity.normalized()
		velocity = Vector2.ZERO
	elif answering_nature:
		# stopping to go; not braced though - a yank interrupts, as in life
		velocity = velocity.move_toward(Vector2.ZERO, 1400.0 * delta)
	else:
		# a taut leash saps the DOG's authority: the heavier human's yanks
		# actually move you (flag set by main.gd/_apply_leash). Crucially,
		# an idle dragged dog barely brakes - braking toward zero was
		# silently cancelling the human's drag forces.
		var accel := b_acc
		if dragged:
			accel = lerpf(b_acc, 1000.0 if input_active else 250.0, drag_amt)
		if slick:
			# wet ground: less grip, more skate
			accel *= 0.45
		if ice:
			# packed snow/ice: barely any grip, momentum carries you
			accel *= 0.32
		# What she is standing on, from surfaces.gd rather than a multiplier
		# hardcoded here: sand is heavy going, grass grips better than it
		# runs, water is a happy dog-paddle. A full bladder is not a surface
		# - it waddles wherever you are - so it stays its own term.
		accel *= Surfaces.grip_mult(surface)
		var top := b_spd * (0.88 if bladder_slow else 1.0) * Surfaces.top_mult(surface)
		if main != null and main.has_method("dog_slope_mult"):
			top *= main.dog_slope_mult(global_position.y, velocity.y)
		if turbo_active:
			top *= TURBO_MULT
			accel = maxf(accel, TURBO_ACCEL * b_acc / ACCEL)
		# the mood goes on last, over the terrain and the turbo, so being
		# scared on sand is both of those things at once
		top *= mood_speed
		accel *= mood_accel
		# the zoomies do not steer: she goes roughly where you pointed. Only
		# the executed direction veers - input_dir keeps the player's actual
		# intent, which is what the rest of the game reads
		var go := iv if mood_wobble == 0.0 else iv.rotated(mood_wobble)
		var wish := go * top
		if flooded:
			wish.x *= FLOOD_STEER
		var prev_vel := velocity
		velocity = velocity.move_toward(wish, accel * delta)
		if face_lock != Vector2.ZERO:
			facing = face_lock
		elif input_active:
			facing = go.normalized()
		var crouching := peeing or squat_t > 0.0 or squat_ui > 0.0
		if not crouching and not planted:
			var spd := prev_vel.length()
			if spd > b_spd * 0.72:
				if input_active and go.dot(prev_vel.normalized()) < 0.2:
					skid = maxf(skid, clampf((spd - b_spd * 0.5) / b_spd, 0.35, 0.75))
					skid_dir = -prev_vel.normalized()
	move_and_slide()
	# floating motion keeps the speed she had into a face; drop it, so what
	# she is pressed against does not hold speed she cannot use
	for i in range(get_slide_collision_count()):
		var n := get_slide_collision(i).get_normal()
		if velocity.dot(n) < 0.0:
			velocity = velocity.slide(n)
	brace = move_toward(brace, 1.0 if face_lock != Vector2.ZERO else 0.0, BRACE_RATE * delta)
	# the hips trail the shoulders: the body hinges mid-turn
	# how she steps on what she is on: quick short steps on sand (no purchase),
	# slow heavy ones in mud, a slightly higher step through grass
	# the stride runs the way she is actually going: backing up, it runs back
	var stepping := velocity.length()
	if velocity.dot(facing) < -0.2 * stepping:
		stepping = -stepping
	gallop = move_toward(gallop, 1.0 if turbo_active and stepping > base_speed() * 0.6 else 0.0, delta * GALLOP_RATE)
	gait += stepping * delta * STEPS_PER_PX * _cadence() * lerpf(1.0, GALLOP_CADENCE, gallop)
	_ease_face(delta)
	var target_hip := -facing
	hip_dir = hip_dir.slerp(target_hip, minf(10.0 * delta, 1.0))
	if hip_dir.length() < 0.1:
		hip_dir = target_hip
	else:
		hip_dir = hip_dir.normalized()
	if Input.is_action_just_pressed("bark") and bark_cd <= 0.0:
		bark_cd = 1.2
		bark_anim = 0.35
		main.on_bark(global_position)


# Riding something loose across the ground (El Drac's shed tiles): she goes
# where it carries her, steering a little, for `time` seconds; a wall ends it.
func ride(v: Vector2, time: float) -> void:
	ride_vel = v
	ride_t = time
	ride_time = time


# The stick and keys mean screen directions: on a turned camera (the
# Diagonal spike) up is up the screen, so it is turned into the world.
func _screen_input() -> Vector2:
	var iv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if main != null and main.cam != null and main.cam.rotation != 0.0:
		iv = iv.rotated(main.cam.rotation)
	return iv


func is_riding() -> bool:
	return ride_t > 0.0


func _tick_ride(delta: float) -> void:
	ride_t -= delta
	planted = false
	var iv := auto_move if auto else _screen_input()
	input_dir = iv
	input_active = iv.length() > 0.1
	if input_active:
		var turn := clampf(ride_vel.angle_to(iv), -RIDE_STEER * delta, RIDE_STEER * delta)
		ride_vel = ride_vel.rotated(turn)
	# full speed off the mark, easing as the tile grinds to a stop
	velocity = ride_vel * lerpf(0.55, 1.0, clampf(ride_t / maxf(ride_time, 0.01), 0.0, 1.0))
	facing = ride_vel.normalized()
	move_and_slide()
	if get_slide_collision_count() > 0:
		ride_t = 0.0
	gait += velocity.length() * delta * 0.02


func trigger_launch_stretch(dir: Vector2, duration: float = 0.28) -> void:
	launch_stretch_dir = dir.normalized()
	launch_stretch_t = duration


func hit_by_rider(dir: Vector2) -> void:
	knocked(dir, "rider")


# bowled over by something moving (a rider, a charging boar): a tumble that
# counts as taking a hit
func knocked(dir: Vector2, cause: String) -> void:
	if tumble_t > 0.0:
		return
	tumble_t = 0.8
	ride_t = 0.0
	velocity = dir * 320.0
	main.on_dog_hit(cause)
	main.float_text(global_position, I18n.t("w_yipe"), Color(1, 0.8, 0.6))


# a statue for `secs`: she neither moves nor can be moved, and it is a hit
func petrify(secs: float) -> void:
	if stone_t > 0.0:
		return
	tumble_t = 0.0
	rotation = 0.0
	ride_t = 0.0
	stone_t = secs
	velocity = Vector2.ZERO
	main.on_dog_hit("gaze")


func fall_in(center: Vector2) -> void:
	# open holes are open holes, dogs included
	if tumble_t > 0.0 or hole_cd > 0.0:
		return
	tumble_t = 1.1
	hole_cd = 2.6
	global_position = center
	velocity = Vector2.ZERO
	main.on_dog_hit("hole")
	main.float_text(center, I18n.t("w_oof_3"), Color(1, 0.85, 0.6))


func forced_squat(duration: float) -> void:
	squat_t = duration
	velocity = Vector2.ZERO


func stumble() -> void:
	# a scrappy little bail off a kerb: she scrabbles, she is fine. Much
	# lighter than hit_by_rider, and it does not count as taking a hit.
	if tumble_t > 0.0:
		return
	tumble_t = 0.35
	velocity *= 0.35


func is_airborne() -> bool:
	return air_t > 0.0


func is_tumbling() -> bool:
	return tumble_t > 0.0


func _process(delta: float) -> void:
	_tick_quirk()
	queue_redraw()
	# what is on her mind, over her head, and where it is, on the ground: the
	# player's dog only, drawn only while there is something and once to clear
	var on: bool = mood_sign_shown() or nature_need() >= 0.0 or (main != null and main.get("dog") == self and MoodWiring.bring_to(main).x < INF)
	if on and _ground == null:
		_ground = GroundSigns.attach(self, _draw_ground)
		_thought = GroundSigns.attach(self, _draw_thought)
		_thought.name = "Thought"
		_thought.z_index = MoodSign.Z
	if _ground != null and (on or _ground_drawn):
		# neither turns with her
		for n: Node2D in [_ground, _thought]:
			n.rotation = -rotation
			n.queue_redraw()
		# and her bubble leaves a key prompt readable
		_aside = _aside.move_toward(MoodSign.aside(global_position), ASIDE_PXPS * delta) if _ground_drawn else MoodSign.aside(global_position)
		_thought.position = _aside.rotated(-rotation)
	_ground_drawn = on


var _ground: Node2D
var _thought: Node2D
var _ground_drawn := false
var _aside := Vector2.ZERO


func mood_sign_shown() -> bool:
	return main != null and main.get("dog") == self and main.get("mood") != null \
		and main.started and not main.tutorial_mode and int(main.mood.active) != 0


# how badly she needs to go, or -1 (systems/nature_call.gd)
func nature_need() -> float:
	return NatureCall.need(main) if main != null and main.get("dog") == self and main.get("poop_state") != null else -1.0


func _draw_ground(gb: ShapeBatch) -> void:
	if nature_need() >= 0.0:
		NatureCall.draw_spot(main, gb)
	if mood_sign_shown():
		MoodWiring.draw_wants(main, gb)
	MoodWiring.draw_bring(main, gb)


func _draw_thought(gb: ShapeBatch) -> void:
	# nothing else is on her mind until she has been: a mood's bubble waits
	if nature_need() >= 0.0:
		MoodSign.nature(gb, nature_need(), poop_cue == 2, AnimClock.msec() / 1000.0)
	elif mood_sign_shown():
		MoodSign.bubble(gb, int(main.mood.active), float(main.mood.intensity), AnimClock.msec() / 1000.0)


# Where in its quirks a dog stood still for `still` seconds is: x the quirk's
# number (-1 between quirks), y how far through it. The gaps are a hash of the
# number, so the same stillness always plays the same way.
static func quirk_phase(still: float) -> Vector2:
	var at := QUIRK_FIRST
	var n := 0
	while at <= still:
		if still < at + QUIRK_LEN:
			return Vector2(n, (still - at) / QUIRK_LEN)
		at += lerpf(QUIRK_GAP_MIN, QUIRK_GAP_MAX, _quirk_hash(n))
		n += 1
	return Vector2(-1.0, 0.0)


static func _quirk_hash(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898 + 4.1414) * 43758.5453, 1.0)


# nothing asked of her and nothing happening to her
func _quirk_idle() -> bool:
	if not quirks or Input.is_anything_pressed():
		return false
	if preview_mode:
		return is_visible_in_tree()
	if main == null or not bool(main.get("started")) or bool(main.get("paused")) or bool(main.get("frozen")):
		return false
	if input_active or planted or peeing or squat_t > 0.0 or squat_ui > 0.0 or tumble_t > 0.0 or ride_t > 0.0:
		return false
	if swimming or hop > 0.0 or bark_anim > 0.0 or face_lock != Vector2.ZERO or skid > 0.0:
		return false
	if digging > 0.05 or sniffing > 0.05 or drinking > 0.05:
		return false
	return _draw_speed() <= QUIRK_STILL_SPEED


func _tick_quirk() -> void:
	var now := AnimClock.msec()
	if not _quirk_idle() or not _still_known:
		_still_since = now
		_still_known = true
		quirk = ""
		quirk_u = 0.0
		_quirk_n = -1
		_snorted = -1
		return
	var ph := quirk_phase(float(now - _still_since) / 1000.0)
	_quirk_n = int(ph.x)
	if _quirk_n < 0:
		quirk = ""
		quirk_u = 0.0
		return
	quirk = Game.dog_quirk(_dog_key()) if Game != null else "sniff"
	quirk_u = ph.y
	# Mochi snorts at your human on every other sit
	if quirk == "sit" and quirk_u >= 0.55 and _snorted != _quirk_n:
		_snorted = _quirk_n
		if _quirk_n % 2 == 0:
			Sfx.play("snort", 1.7, -18.0)


# the stand-in canvas for this node's drawing, made fresh each _draw
var _b: ShapeBatch


# What is in her mouth: anything with draw_held(batch, bite, fwd, side, jaw),
# which her draw calls between her head and her muzzle. The thing's own
# drawing stands down while she holds it.
var held: Object = null
var _bite_local := Vector2.ZERO


# the middle of her jaws, in the world, as she was last drawn
func mouth_point() -> Vector2:
	if _bite_local == Vector2.ZERO:
		return global_position + facing * 18.0
	var sc := _q_scale * float(DRAW_SCALE.get(_dog_breed(), 1.0))
	return global_position + presentation_offset + _q_shift + (_bite_local * sc).rotated(presentation_rotation)


func _draw() -> void:
	# every draw call goes through a ShapeBatch standing in for the canvas: runs
	# of shapes become one draw call, same pixels (systems/shape_batch.gd)
	_b = ShapeBatch.new(self)
	# everything below reads `facing`: the eased heading stands in for it while
	# she is walking about (a menu, a film or a test sets `facing` itself)
	var heading := facing
	if Engine.get_physics_frames() - _face_at <= 2:
		facing = _face_drawn
	_quirk_pose(AnimClock.msec() / 1000.0)
	_draw_xf()
	_draw_shapes()
	facing = heading
	if stone_t > 0.0:
		# a black dog cannot be tinted to stone, so her colours are remapped
		for i in range(_b._colors.size()):
			var c: Color = _b._colors[i]
			if c.a > 0.5:
				_b._colors[i] = Color(STONE_LO.lerp(STONE_HI, c.get_luminance()), c.a)
	_b.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_b.flush()


# how fast she looks to be going: her velocity, or a cutscene's walk
func _draw_speed() -> float:
	return maxf(velocity.length(), presentation_speed)


func _draw_xf(local_pos := Vector2.ZERO, local_rotation := 0.0,
		local_scale := Vector2.ONE) -> void:
	_b.draw_set_transform(presentation_offset + _q_shift + local_pos.rotated(presentation_rotation),
		presentation_rotation + local_rotation, local_scale * _q_scale * float(DRAW_SCALE.get(_dog_breed(), 1.0)))


# How far into each part of her quirk she is this frame (0 with none playing).
var _q_sniff := 0.0       # Millie: nose down...
var _q_sweep := 0.0       # ...and the head swept side to side, -1..1
var _q_stretch := 0.0     # Pipa: front legs out
var _q_sit := 0.0         # Mochi: sat down
var _q_snort := 0.0       # ...the puff of a snort, 0..1 as it spreads
var _q_lie := 0.0         # Bruna: lying down, head up
var _q_tilt := 0.0        # Tito: the head tilt after the tremble
var _q_dig := 0.0         # Perla: a quick scrabble at the ground
var _q_perk := 0.0        # Duna: ears up tall, listening
var _q_look := 0.0        # how far her head is turned to your human
var _q_look_ang := 0.0


func _quirk_pose(t: float) -> void:
	_q_shift = Vector2.ZERO
	_q_scale = Vector2.ONE
	_q_sniff = 0.0
	_q_sweep = 0.0
	_q_stretch = 0.0
	_q_sit = 0.0
	_q_snort = 0.0
	_q_lie = 0.0
	_q_tilt = 0.0
	_q_look = 0.0
	_q_dig = 0.0
	_q_perk = 0.0
	if quirk == "":
		return
	var u := quirk_u
	var side := facing.orthogonal()
	match quirk:
		"sniff":
			_q_sniff = smoothstep(0.0, 0.15, u) * (1.0 - smoothstep(0.85, 1.0, u))
			_q_sweep = sin(u * TAU * 2.0) * _q_sniff
		"stretch":
			_q_stretch = smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.52, 0.66, u))
			var shiver := smoothstep(0.6, 0.66, u) * (1.0 - smoothstep(0.9, 1.0, u))
			_q_shift = side * sin(t * 75.0) * 1.3 * shiver
		"sit":
			# down heavily: quick, with a thump of squash as she lands
			_q_sit = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.88, 1.0, u))
			var thump := clampf(1.0 - absf(u - 0.11) / 0.05, 0.0, 1.0)
			_q_scale = Vector2(1.0 + 0.08 * thump, 1.0 - 0.06 * thump)
			_q_look = smoothstep(0.12, 0.25, u) * (1.0 - smoothstep(0.85, 0.95, u))
			if _quirk_n % 2 == 0:
				_q_snort = clampf((u - 0.55) / 0.25, 0.0, 1.0) if u >= 0.55 and u < 0.8 else 0.0
		"lie":
			_q_lie = smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.85, 1.0, u))
			_q_look = _q_lie
		"scrabble":
			# the ratter at a smell in the ground: a quick dig, then a look up
			_q_dig = smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.55, 0.65, u))
			_q_look = smoothstep(0.65, 0.75, u) * (1.0 - smoothstep(0.9, 1.0, u))
		"listen":
			# the hound hears something: ears up tall, her head turning to it
			_q_perk = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.85, 1.0, u))
			_q_sweep = sin(u * PI * 1.5) * 0.6 * _q_perk
		"tremble":
			var shake := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.5, 0.58, u))
			_q_shift = side * sin(t * 62.0) * 0.8 * shake + facing * sin(t * 47.0) * 0.4 * shake
			_q_tilt = smoothstep(0.6, 0.64, u) * (1.0 - smoothstep(0.9, 1.0, u))
	if _q_look > 0.0:
		# at your human on a walk; in the wardrobe, up at whoever is looking
		_q_look_ang = 0.6
		if not preview_mode and main != null and main.get("human") != null:
			var to: Vector2 = (main.human.global_position - global_position).rotated(-global_rotation)
			_q_look_ang = clampf(facing.angle_to(to), -1.3, 1.3)


# How she moves her legs. A trot swings diagonal pairs (a pace, both legs of
# one side together, is a waddle), the paws under her rather than out beside
# her and the rump all but still over them.
const STEPS_PER_PX := 0.055    # radians of the stride for each px she goes
const STRIDE_PX := 7.5         # how far a paw swings either way of its place
const PAWS_IN := 0.88          # going, the paws come in under her this much
const RUMP_SWAY := 0.42        # of each breed's sway, at a trot
const WAG_GOING := 0.68        # of her wag, at a run: the tail streams behind her
const GALLOP_RATE := 5.0
const GALLOP_CADENCE := 0.72   # longer bounds, fewer of them
const GALLOP_STRIDE := 1.35
const GALLOP_SPLIT := 0.55     # one paw of a pair lands this much after the other
const GALLOP_STRETCH := 0.10   # her back gathers and stretches by this much
const ASIDE_PXPS := 260.0      # how fast her thought bubble gets off a key prompt
const FACE_EASE := 20.0        # how fast her drawing turns to the way she faces


# Where a paw is in its swing, -1 back to 1 forward: brought forward quicker
# than it is pushed back, as a paw on the ground is.
static func _paw_swing(phase: float) -> float:
	return sin(phase + 0.35 * sin(phase))


# The paw's swing at a trot, eased into the gallop's. `sg` is her side (1 her
# right), as `side` is.
func _leg_swing(front: bool, sg: float) -> float:
	var trot := _paw_swing(gait + (0.0 if (sg > 0.0) == front else PI))
	if gallop <= 0.0:
		return trot
	var bound := _paw_swing(gait + (0.0 if front else PI) + (GALLOP_SPLIT if sg > 0.0 else 0.0))
	return lerpf(trot, bound, gallop)


func _ease_face(delta: float) -> void:
	var now := Engine.get_physics_frames()
	if now - _face_at > 2 or face_lock != Vector2.ZERO:
		_face_drawn = facing
	else:
		_face_drawn = Vector2.from_angle(lerp_angle(_face_drawn.angle(), facing.angle(), 1.0 - exp(-FACE_EASE * delta)))
	_face_at = now


# gait by surface (see tick): steps per distance, and how long each step is
func _cadence() -> float:
	var mult := 1.0
	var breed := _dog_breed()
	if breed == "ratonero bodeguero":
		mult = 1.22
	elif breed == "podenco":
		mult = 0.98
	elif breed == "french bulldog":
		mult = 1.25
	elif breed == "galgo":
		mult = 0.95
	elif breed == "gos d'atura":
		mult = 1.04
	elif breed == "chihuahua":
		mult = 1.35
	match surface:
		Surfaces.S.SAND:
			return 1.35 * mult
		Surfaces.S.MUD:
			return 0.8 * mult
		Surfaces.S.GRASS:
			return 1.05 * mult
	return 1.0 * mult


func _stride() -> float:
	var mult := 1.0
	var breed := _dog_breed()
	if breed == "ratonero bodeguero":
		mult = 0.86
	elif breed == "podenco":
		mult = 1.14
	elif breed == "french bulldog":
		mult = 0.80
	elif breed == "galgo":
		mult = 1.20
	elif breed == "gos d'atura":
		mult = 1.05
	elif breed == "chihuahua":
		mult = 0.70
	match surface:
		Surfaces.S.SAND:
			return 0.7 * mult
		Surfaces.S.MUD:
			return 1.25 * mult
		Surfaces.S.GRASS:
			return 1.1 * mult
	return 1.0 * mult


# the light comes from the upper left, as everywhere in the game
const LIGHT_DIR := Vector2(-0.6, -0.8)


# the torso as one shape: a capsule from the shoulders (ra) to the hips (rb)
static func _body_points(a: Vector2, b: Vector2, ra: float, rb: float) -> PackedVector2Array:
	var d := (b - a)
	var fwd := d.normalized() if d.length() > 0.01 else Vector2.DOWN
	var sd := fwd.orthogonal()
	var pts := PackedVector2Array()
	for k in range(9):
		var ang := PI * 0.5 + PI * float(k) / 8.0
		pts.append(a + (fwd * cos(ang) + sd * sin(ang)) * ra)
	for k in range(9):
		var ang := -PI * 0.5 + PI * float(k) / 8.0
		pts.append(b + (fwd * cos(ang) + sd * sin(ang)) * rb)
	return pts


# the head radius of the frame a pricked-eared breed is drawn on
static func head_r_of(podenco: bool) -> float:
	return 5.8 if podenco else 7.0


func _draw_shapes() -> void:
	var t := AnimClock.msec() / 1000.0
	# a squashed contact shadow, offset as if the light is up and to the
	# left. Nothing sells "solid object on ground" faster than this.
	# (a preview built without a main, as in the tests, simply has no shadow)
	if not swimming and main != null:
		var lift: float = 1.0 + clampf(velocity.length() / 700.0, 0.0, 0.35)
		# contact_shadow resets the canvas transform when it is done, so the
		# shadow takes the cutscene offset itself and the body's transform is
		# set again below; otherwise the body drew at her gameplay position
		main.contact_shadow(_b, presentation_offset, 12.0, 8.0 * lift, 0.26)
	if hop > 0.0:
		var leap_s := clampf(hop * 0.016, 0.0, 0.22)
		_draw_xf(Vector2(0.0, -hop), 0.0, Vector2(1.0 - leap_s * 0.4, 1.0 + leap_s * 0.6))
	elif land_squash_t > 0.0:
		var sq := land_squash_t / 0.16
		_draw_xf(Vector2.ZERO, 0.0, Vector2(1.0 + sq * 0.16, 1.0 - sq * 0.12))
	elif launch_stretch_t > 0.0:
		var st := launch_stretch_t / 0.28
		_draw_xf(Vector2.ZERO, 0.0, Vector2(1.0 + st * 0.25, 1.0 - st * 0.14))
	else:
		_draw_xf()
	# the coat comes from data now (Game.COATS), not baked-in colours, so a
	# dog creator later means adding a row of parameters rather than editing
	# this renderer
	var cd: Dictionary = _coat_data()
	var fur: Color = cd.fur
	var fur_dark: Color = cd.dark
	var grizzle: Color = cd.mark
	var crouching := peeing or squat_t > 0.0 or squat_ui > 0.0
	var dig_u := maxf(clampf(digging, 0.0, 1.0), _q_dig)
	var sniff_u := maxf(clampf(sniffing, 0.0, 1.0), _q_sniff)
	var drink_u := clampf(drinking, 0.0, 1.0)
	var bk := sin(clampf(bark_anim / 0.35, 0.0, 1.0) * PI) if bark_anim > 0.0 else 0.0
	var mood_id := int(main.mood.active) if (main != null and main.mood != null) else 0
	var mood_int := clampf(float(main.mood.intensity), 0.0, 1.0) if (main != null and main.mood != null) else 0.0
	var side := facing.orthogonal()
	var look := _dog_breed()
	var breed: String = BODY_PLAN.get(look, look)
	var is_perla := look == "ratonero bodeguero"
	var is_duna := look == "podenco"
	var is_mutt := breed == "mongrel" and not is_perla
	var is_galgo := breed == "galgo"
	var is_frenchie := breed == "french bulldog"
	var is_gos := breed == "gos d'atura"
	var is_tito := breed == "chihuahua"
	var shoulder := facing * ((3.8 if is_tito else (6.8 if is_gos else (4.6 if is_frenchie else (7.5 if is_galgo else 6.0)))) - 1.5 * dig_u)
	var hside := hip_dir.orthogonal()
	if swimming:
		# expanding wake rings behind her happy paddling self
		for i in range(3):
			var rr := fmod(t * 1.4 + i * 0.45, 1.35)
			_b.draw_arc(-facing * 6.0, 12.0 + rr * 26.0, 0, TAU, 22, Color(0.82, 0.9, 1.0, 0.32 * (1.0 - rr / 1.35)), 2.0)
	# THE WIGGLE: the rump swings with the gait
	var b_spd := base_speed()
	var going := clampf(_draw_speed() / b_spd, 0.0, 1.0)
	var wiggle := hside * sin(gait) * going * RUMP_SWAY * (1.0 - 0.7 * gallop) * (2.2 if is_tito else (3.5 if is_frenchie else (2.8 if is_gos else 2.6)))
	# sat, the rump comes in under her; lying, a little
	var hip := shoulder + hip_dir * (10.5 if is_tito else (18.5 if is_gos else (12.5 if is_frenchie else (22.0 if is_galgo else 17.0)))) \
		* (1.0 - 0.4 * _q_sit - 0.08 * _q_lie) * (1.0 + GALLOP_STRETCH * gallop * going * sin(gait + GALLOP_SPLIT * 0.5)) + wiggle
	if is_tito and (_draw_speed() < 6.0 or crouching):
		hip += hside * (sin(t * 36.0) * 0.4)
	# whippy tail: three tapering segments with a traveling wave, tuned by mood and action
	var wag_speed := 3.0 if crouching else 11.0
	var wag_amp := 0.15 if crouching else 0.38
	var tail_len_scale := 1.0
	var tail_angle_bias := 0.0
	if not crouching:
		if turbo_active or mood_id == 3: # ZOOMIES
			wag_speed = lerpf(wag_speed, 22.0, maxf(mood_int, 1.0 if turbo_active else 0.0))
			wag_amp = lerpf(wag_amp, 0.65, maxf(mood_int, 1.0 if turbo_active else 0.0))
		elif mood_id == 0: # HAPPY: perky, cheerful wagging
			wag_speed = lerpf(wag_speed, 16.0, mood_int)
			wag_amp = lerpf(wag_amp, 0.48, mood_int)
		elif mood_id == 2: # BARKY: alert, stiff high tail, fast small twitches
			wag_speed = lerpf(wag_speed, 26.0, mood_int)
			wag_amp = lerpf(wag_amp, 0.15, mood_int)
			tail_len_scale = lerpf(1.0, 1.15, mood_int)
		elif mood_id == 1: # SCARED: tucked under belly, trembling
			wag_speed = lerpf(wag_speed, 18.0, mood_int)
			wag_amp = lerpf(wag_amp, 0.04, mood_int)
			tail_len_scale = lerpf(1.0, 0.45, mood_int)
			tail_angle_bias = lerpf(0.0, PI * 0.85, mood_int)
		elif mood_id == 4: # TIRED: slow, drooping, lazy wag
			wag_speed = lerpf(wag_speed, 4.5, mood_int)
			wag_amp = lerpf(wag_amp, 0.20, mood_int)
			tail_len_scale = lerpf(1.0, 0.85, mood_int)
		elif _draw_speed() < 5.0 and not planted:
			# Idle standing: gentle relaxed tail sway
			wag_speed = 4.0
			wag_amp = 0.22
		elif sniff_u > 0.05 or dig_u > 0.05:
			wag_speed = maxf(wag_speed, 15.5)
			wag_amp = maxf(wag_amp, 0.44)
	wag_amp *= lerpf(1.0, WAG_GOING, going)
	var tail_curl_sgn := 1.0 if facing.x >= -0.01 else -1.0
	# [segment lengths, radii at the root and each segment's end, how much it
	# curls, how fast it goes]: the ratonero's short tail carried up and wagged
	# hard, the bulldog's screw of a stub, the gos d'atura's plume, the
	# chihuahua's sickle over the rump, a galgo's whip, Millie's feathered one
	var plan: Array = [[9.6, 8.4, 7.2], [2.2, 1.7, 2.2, 0.5], 0.0, 1.0]
	if is_perla:
		plan = [[5.0, 4.2], [1.9, 1.5, 0.6], 0.0, 1.2]
	elif is_frenchie:
		plan = [[1.8, 1.6], [2.9, 2.3, 0.9], 0.0, 1.0]
	elif is_gos:
		plan = [[10.0, 8.6, 7.4], [2.6, 3.0, 3.2, 0.7], 0.20, 1.0]
	elif is_tito:
		plan = [[4.6, 3.8, 3.0], [1.4, 1.3, 1.1, 0.4], 0.32, 1.35]
	elif is_galgo:
		plan = [[14.8, 12.4, 10.0], [1.8, 1.3, 0.9, 0.3], 0.16, 1.0]
	var tail_col: Color = fur_dark if is_mutt or is_perla else fur_dark.lerp(fur, 0.45)
	var tail_tip: Color = MARK_WHITE if is_perla or is_duna else tail_col
	# the wag to one of twenty poses a swing, kept like the rest of her
	var wag := [roundf(fposmod(t * wag_speed * float(plan[3]) / TAU, 1.0) * 20.0) / 20.0 * TAU,
		roundf(wag_amp * 20.0) * 0.05, roundf(tail_angle_bias * 10.0) * 0.1, tail_curl_sgn, roundf(tail_len_scale * 10.0) * 0.1,
		3.0 if is_tito or is_frenchie else 4.5]
	var hairs: Color = fur if is_gos else Color.TRANSPARENT
	_b.rigid(hash([16, wag, plan, tail_col, tail_tip, hairs]), hip, hip_dir, _build_tail.bind(wag, plan, tail_col, tail_tip, hairs), true, Form.THIN_TURNS)
	# four legs, trot gait: diagonal pairs move together, tucked when crouching,
	# scrabbling rapidly in front when digging up a buried bone
	# _stride() already carries the breed's stride
	var amp := 0.0 if crouching else going * STRIDE_PX * _stride() * lerpf(1.0, GALLOP_STRIDE, gallop)
	var paws_in := 1.0 if crouching or brace > 0.0 else lerpf(1.0, PAWS_IN, going)
	var dig_scrabble := sin(t * 28.0) * 4.8 * dig_u
	# white-tipped paws, like she stepped in paint and regrets nothing
	var paw := Color(0.78, 0.76, 0.73)
	if surface == Surfaces.S.MUD:
		# sunk in it to the ankles
		paw = Color(0.36, 0.28, 0.20)
	# braced (the rope tug), the front paws dig in out ahead and the back
	# paws spread
	var front_reach := (3.8 if is_tito else (6.5 if is_gos else (4.5 if is_frenchie else (8.0 if is_galgo else 6.0)))) + brace * 3.5 + 2.5 * dig_u
	var paw_r := 1.7 if is_tito else (3.2 if is_gos else (3.4 if is_frenchie else (2.5 if is_galgo else 3.0)))
	var front_spread := 5.2 if is_tito else (8.2 if is_gos else (9.2 if is_frenchie else (6.8 if is_galgo else 8.4)))
	if quirk != "":
		# the stretch's forelegs out long; lying, paws out in front together
		front_reach += 13.0 * _q_stretch + 7.0 * _q_lie
		front_spread += 0.6 * _q_stretch + 1.8 * _q_lie
	var limb: Color = MARK_WHITE.darkened(0.12) if is_perla else fur_dark.lerp(fur, 0.5)
	for sg: float in [-1.0, 1.0]:
		Form.leg(_b, shoulder + side * (front_spread * 0.62 * sg) - facing, shoulder + side * (front_spread * paws_in * sg)
			+ facing * (front_reach + _leg_swing(true, sg) * amp + dig_scrabble * sg), paw_r * 0.95, paw_r * 0.72, limb, paw, paw_r * 0.86, facing)
	if dig_u > 0.05:
		# clods of earth kicked back behind her scrabbling front paws
		for ci in range(3):
			var cp := fmod(t * 7.5 + float(ci) * 0.33, 1.0)
			var clod_at := shoulder - facing * (4.0 + cp * 15.0) + side * (float(ci - 1) * 6.5)
			_b.draw_circle(clod_at, (2.6 - cp * 1.4) * dig_u, Color(0.38, 0.29, 0.20, 0.75 * (1.0 - cp) * dig_u))
	var rear_reach := 1.0 if crouching else (2.8 if is_tito else (4.4 if is_gos else (3.2 if is_frenchie else (5.5 if is_galgo else 4.0))))
	var rear_spread := (4.8 if is_tito else (7.8 if is_gos else (8.4 if is_frenchie else (5.8 if is_galgo else 8.0)))) + brace * 1.5
	if quirk != "":
		# sat, the hind paws come forward under her; lying, out to the side
		rear_reach += 3.0 * _q_sit - 1.5 * _q_lie
		rear_spread += 1.2 * _q_sit + 3.0 * _q_lie
	# (hside points to her left: her hips look the other way from her nose)
	for sg: float in [-1.0, 1.0]:
		Form.leg(_b, hip + hside * (rear_spread * 0.55 * sg) + hip_dir, hip + hside * (rear_spread * paws_in * sg)
			- hip_dir * (rear_reach + _leg_swing(false, -sg) * amp * 0.8), paw_r * 1.25, paw_r * 0.72, limb, paw, paw_r * 0.88, -hip_dir)
	# lean street-dog torso, hinged; the rump drops into the squat. A rim a
	# shade darker on the side away from the light first, then the fur, then
	# the light along her back: plasticine, not a flat cut-out
	var hip_r := (5.4 if is_tito else (9.2 if is_gos else (8.8 if is_frenchie else (7.0 if is_galgo else 9.4)))) if crouching else (4.6 if is_tito else (8.2 if is_gos else (7.6 if is_frenchie else (5.6 if is_galgo else 7.7))))
	var shoulder_r := 5.2 if is_tito else (8.8 if is_gos else (9.8 if is_frenchie else (8.2 if is_galgo else 7.6)))
	if _draw_speed() < 5.0 and not crouching:
		shoulder_r += sin(t * 3.2) * (0.60 if is_frenchie else 0.45)
	if is_frenchie and planted and not crouching:
		shoulder_r += 1.0
		hip_r += 0.8
	if quirk != "":
		# the chest down in the stretch; haunches spread sat; flat out lying
		shoulder_r += 1.6 * _q_lie - 1.2 * _q_stretch
		hip_r += 1.8 * _q_sit + 2.0 * _q_lie
	var rim := Vector2(1.2, 1.6)
	# the ratonero is a white dog, her coat's colour a saddle over her back
	var body_fur: Color = MARK_WHITE if is_perla else fur
	var flank: Color = MARK_WHITE.darkened(0.06) if is_perla else fur.lerp(fur_dark, 0.45)
	# Millie's thighs are silver where the light catches them
	var gz: float = float(cd.get("grizzle", 0.5)) if is_mutt else 0.0
	var thigh := flank.lerp(grizzle, 0.40 * gz)
	var waist: float = 0.98 if is_frenchie else (1.02 if is_gos else (0.62 if is_galgo else (0.84 if is_tito else 0.76)))
	# The torso changes shape only as she turns, swings her rump or breathes, so
	# it is one of a few hundred kept drawings, the pose to half a pixel.
	var to_hip := hip - shoulder
	var pose := [roundf(to_hip.dot(facing) * 2.0) * 0.5, roundf(to_hip.dot(side) * 2.0) * 0.5,
		roundf(facing.angle_to(hip_dir) / TAU * 48.0) / 48.0 * TAU,
		roundf(shoulder_r * 4.0) * 0.25, roundf(hip_r * 4.0) * 0.25, waist, 0.80 if is_frenchie or is_gos else 0.62]
	var coat := [body_fur, flank, thigh, fur, fur_dark, grizzle, gz]
	var kind := "mutt" if is_mutt else look
	_b.rigid(hash([15, pose, coat, kind]), shoulder, facing, _build_torso.bind(pose, coat, kind), true)
	if is_gos:
		# Soft backward-swept shaggy locks along the flanks and haunches
		for fi in range(3):
			var u: float = 0.28 + float(fi) * 0.24
			var fl_center := shoulder.lerp(hip, u)
			var fl_w: float = shoulder_r * (1.0 - u) + hip_r * u - 0.6
			var hair_wobble := sin(t * 7.0 + float(fi) * 1.5) * 0.45
			for sgn: float in [-1.0, 1.0]:
				var fp: Vector2 = fl_center + side * (fl_w * sgn)
				var tip: Vector2 = fp + side * ((1.2 + hair_wobble) * sgn) + hip_dir * 4.2
				Form.lock(_b, fp - side * sgn * 1.5, (tip - fp).normalized(), 6.4, 3.0, fur_dark.lerp(fur, 0.25 * float(fi)))
		# Muck speckles clinging to her coat when wet_paws > 0.0
		if main != null and main.wet_paws > 0.0 and main.SUBSTANCES.has(main.paw_kind):
			var mcol: Color = (main.SUBSTANCES[main.paw_kind] as Dictionary).col
			for mi in range(5):
				var mu: float = 0.15 + float(mi) * 0.18
				var mw: float = shoulder_r * (1.0 - mu) + hip_r * mu + 0.6
				var mp := shoulder.lerp(hip, mu) + side * (mw * (1.0 if mi % 2 == 0 else -1.0))
				_b.draw_circle(mp, 1.4, mcol)
		# Fresh coat grooming glints when main.fresh_coat_t > 0.0
		if main != null and main.fresh_coat_t > 0.0:
			var st: float = AnimClock.msec() * 0.006
			for si in range(4):
				var su: float = 0.2 + float(si) * 0.22
				var sw: float = (shoulder_r * (1.0 - su) + hip_r * su + 4.0) * (1.0 if si % 2 == 0 else -1.0)
				var sp: Vector2 = shoulder.lerp(hip, su) + side * sw
				var sa: float = 0.5 + 0.5 * sin(st * 4.0 + float(si) * 1.57)
				if sa > 0.25:
					var scol := Color(1.0, 0.95, 0.70, sa * 0.85)
					_b.draw_line(sp - Vector2(2.5, 0), sp + Vector2(2.5, 0), scol, 1.4)
					_b.draw_line(sp - Vector2(0, 2.5), sp + Vector2(0, 2.5), scol, 1.4)
					_b.draw_circle(sp, 0.9, Color.WHITE)
	# the Julius K9 harness across the shoulders, and the collar - colour
	# set by the equipped cosmetic (rainbow shimmers)
	var collar_key := _cosmetic_collar_key()
	var col: Color = Game.COLLARS[collar_key].col
	if collar_key == "rainbow":
		col = Color.from_hsv(fmod(t * 0.35, 1.0), 0.7, 0.9)
	var bandana_key := _cosmetic_bandana_key()
	if bandana_key != "none":
		var bcol: Color = Game.BANDANAS[bandana_key].col
		var bandana := _bandana_points(shoulder, facing)
		var edge := bcol.darkened(0.35)
		_b.draw_colored_polygon(bandana, bcol)
		_b.draw_line(bandana[0], bandana[1], edge, 1.5)
		_b.draw_line(bandana[1], bandana[2], edge, 1.5)
		_b.draw_line(bandana[2], bandana[0], edge, 1.5)
	var strap_w := 5.0 if is_tito else (8.6 if is_gos else (9.6 if is_frenchie else (7.5 if is_galgo else 8.0)))
	var strap_thick := 3.8 if is_tito else (6.5 if is_gos else (7.0 if is_frenchie else (6.5 if is_galgo else 6.0)))
	_draw_harness(shoulder, facing, shoulder_r + 0.5, strap_thick, col, is_tito)
	_leash_clip(shoulder)
	var neck := shoulder + facing * (4.2 if is_tito else (7.2 if is_gos else (5.5 if is_frenchie else (9.0 if is_galgo else 6.5))))
	var neck_w := 3.6 if is_tito else (5.8 if is_gos else (6.2 if is_frenchie else (4.5 if is_galgo else 5.5)))
	var neck_thick := 2.4 if is_tito else (3.8 if is_gos else (4.5 if is_frenchie else (4.0 if is_galgo else 3.0)))
	_b.draw_line(neck + side * neck_w, neck - side * neck_w, col, neck_thick)
	# the way her head points: her facing, but for a quirk turning it on the
	# neck (to look at your human, or sweeping a sniff from side to side)
	var hf := facing
	var hs := side
	if quirk != "":
		hf = facing.rotated(_q_look_ang * _q_look + 0.4 * _q_sweep + 0.5 * _q_tilt)
		hs = hf.orthogonal()
	# head with a LONG nose; stretches forward and twitches when sniffing,
	# dips when digging/drinking, surges forward on a bark
	var sniff_twitch := hs * (sin(t * 22.0) * 1.5 * sniff_u)
	var head_reach := 6.5 if is_tito else (10.8 if is_gos else (8.0 if is_frenchie else (13.5 if is_galgo else 10.0)))
	if quirk != "":
		# low and long along the stretched forelegs; drawn back to look up sat
		# or lying with her head up
		head_reach += 3.5 * _q_stretch - 1.2 * _q_sit - 1.5 * _q_lie
	var head := shoulder + hf * (head_reach + 2.0 * sniff_u + 1.2 * drink_u - 1.4 * dig_u + 2.0 * bk) + sniff_twitch
	if _q_tilt > 0.0:
		head += hs * 2.0 * _q_tilt
	var flop := sin(gait) * 1.6
	var ear_perk := 2.2 * sniff_u + 1.8 * bk - (2.4 * mood_int if mood_id == 1 else 0.0) + 3.0 * _q_perk
	var ear_flare := 1.8 * bk + (0.9 * mood_int if mood_id == 4 else 0.0)
	var speed_ratio := clampf(_draw_speed() / b_spd, 0.0, 1.8)
	var turbo_f := 1.0 if turbo_active else 0.0
	var wind_trail := speed_ratio * 3.2 + turbo_f * 2.6
	var flutter := sin(t * 34.0) * (0.6 * speed_ratio + 1.4 * turbo_f)
	var centrifugal_sway := clampf((-facing).cross(hip_dir) * 6.0, -2.8, 2.8)
	var twitch := 0.0
	var twitch_side := 1.0
	if _draw_speed() < 5.0 and not crouching:
		var idle_cycle := fmod(t + 0.4, 4.2)
		if idle_cycle < 0.22:
			twitch = sin(idle_cycle / 0.22 * TAU) * 1.8
			twitch_side = -1.0 if fmod(t, 8.4) < 4.2 else 1.0
	if _q_lie > 0.0:
		# lying watching him, the ears up and flicking, one then the other
		ear_perk += 1.6 * _q_lie
		var flick := fmod(quirk_u * 5.0, 1.0)
		if flick < 0.3:
			twitch = sin(flick / 0.3 * TAU) * 3.2 * _q_lie
			twitch_side = -1.0 if int(quirk_u * 5.0) % 2 == 0 else 1.0
	var head_r := 5.5 if is_tito else (7.8 if is_gos else (8.2 if is_frenchie else (5.8 if is_galgo else 7.0)))
	if is_duna or is_perla or is_tito or is_frenchie:
		# pricked ears, seen from above as they stand out to the sides and a
		# little back: [length, half the width at the root, how far back, how
		# round the tip]. The podenco's huge, a hound listening for rabbits;
		# the ratonero's small and sharp, the tips folded forward; the
		# chihuahua's bigger than his face; the bulldog's round-topped bats
		var ep: Array = [8.4, 3.0, 0.35, 0.3]
		if is_duna:
			ep = [13.0, 3.6, 0.55, 0.3]
		elif is_tito:
			ep = [9.6, 3.6, 0.10, 0.7]
		elif is_frenchie:
			ep = [8.8, 3.6, 0.15, 2.0]
		for sg: float in [-1.0, 1.0]:
			var tw: float = twitch if sg == twitch_side else 0.0
			var back := float(ep[2]) + wind_trail * 0.05 - ear_perk * 0.06 + tw * 0.08 + ear_flare * 0.05
			_ear(head, hf, _build_pricked_ear, [sg, atan2(-back, sg) + 0.5 * _q_tilt, head_r * 0.35 + float(ep[0]) + ear_perk * 0.7, 0.0, 0.0],
				[fur, fur_dark, head_r, float(ep[1]), float(ep[3]), is_perla])
	elif is_gos:
		# Gos d'atura drop ears: triangular hanging ears thickly thatched with long shaggy fringe
		for sg: float in [-1.0, 1.0]:
			var tw: float = twitch if sg == twitch_side else 0.0
			var ear_sway := (sin(gait * 1.5) * 1.2 + centrifugal_sway * 0.6 + tw * 0.6) * sg
			var ear_side := (4.2 + ear_flare * 0.5 + ear_sway) * sg
			var ear_drop := 7.5 + wind_trail * 0.5 - ear_perk * 0.5
			_ear(head, hf, _build_drop_ear, [sg, 0.0, -ear_drop, ear_side, 0.0], [fur, fur_dark])
	elif is_galgo:
		# folded rose ears laying streamlined along the nape of the neck
		for sg: float in [-1.0, 1.0]:
			var ear_side := (3.8 + ear_flare * 0.4 + centrifugal_sway * 0.4) * sg
			var ear_back := 6.5 + wind_trail * 0.4 - ear_perk * 0.6
			_ear(head, hf, _build_rose_ear, [sg, 0.0, -ear_back, ear_side, 0.0], [fur, fur_dark])
	elif is_mutt:
		# high ears, neither of them doing what the other does: one flies out
		# sideways, one folds over with its tip forward
		for sg: float in [-1.0, 1.0]:
			var tw: float = twitch if sg == twitch_side else 0.0
			var flies := sg < 0.0
			var swing := flop * 0.10 * sg + centrifugal_sway * 0.09 + tw * 0.12
			var lay := clampf(wind_trail * 0.11 - ear_perk * 0.10, -0.35, 0.85) + (0.22 if flies else 0.5)
			var bend := (1.2 if flies else 3.6) * (1.0 - clampf(wind_trail * 0.12, 0.0, 0.8))
			_ear(head, hf, _build_mutt_ear, [sg, atan2(-lay, sg) + swing, (9.4 if flies else 7.2) + ear_flare * 0.8 + ear_perk * 0.3, bend, flutter * 0.3], [fur, fur_dark])
	# open jaw and pink tongue during a bark or while lapping water
	if bk > 0.05:
		var jaw_at := head + hf * ((4.8 if is_tito else (6.2 if is_frenchie else 9.5)) + bk * 2.2)
		var jaw_r := 2.2 if is_tito else (4.0 if is_frenchie else 3.2)
		_b.draw_circle(jaw_at, jaw_r, Color(0.38, 0.10, 0.12))
		_b.draw_circle(jaw_at + hf * 1.0, 1.5 if is_tito else (2.5 if is_frenchie else 2.1), Color(0.92, 0.48, 0.54))
	elif drink_u > 0.05:
		var lap := maxf(0.0, sin(t * 16.0)) * drink_u
		if lap > 0.05:
			_b.draw_circle(head + hf * ((6.2 if is_tito else (8.0 if is_frenchie else 11.0)) + lap * 3.8), 1.5 if is_tito else (2.2 if is_frenchie else 2.0), Color(0.94, 0.52, 0.58))
		for di in range(2):
			var dp := fmod(t * 3.4 + float(di) * 0.5, 1.0)
			var drop_dir := hs * (1.0 if di == 0 else -1.0)
			_b.draw_circle(head + hf * ((6.8 if is_tito else (8.5 if is_frenchie else 11.5))) + drop_dir * (2.0 + dp * 4.0 if is_tito else (3.0 + dp * 6.0)), (1.0 if is_tito else 1.4) * (1.0 - dp) * drink_u,
				Color(0.76, 0.90, 1.0, 0.65 * (1.0 - dp) * drink_u))
	# what she holds sits between her jaws, under the muzzle that closes over it
	var muz_reach := 5.2 if is_frenchie else (11.2 if is_gos else (4.8 if is_tito else (13.5 if is_galgo else 10.5)))
	var jaw_w := 4.6 if is_frenchie else (3.8 if is_gos else (2.3 if is_tito else (2.4 if is_galgo else 3.4)))
	_bite_local = head + hf * (muz_reach * 0.6)
	if held != null and is_instance_valid(held):
		held.draw_held(_b, _bite_local, hf, hs, jaw_w)
	if is_mutt:
		_draw_mutt_head(head, hf, fur, fur_dark, grizzle, gz, t)
	else:
		_draw_breed_head(breed, head, hf, fur, fur_dark, grizzle, is_perla)
	if Game.weather == "snow" and not preview_mode:
		var bc := fposmod(t, 2.1)
		if bc < 0.85:
			var bf := bc / 0.85
			var ba := sin(bf * PI) * 0.32
			var snout := head + hf * (head_r + 3.0)
			_b.draw_circle(snout + hf * (bf * 9.0) + Vector2(0.0, -bf * 3.5), 2.1 + bf * 2.4, Color(0.95, 0.97, 1.0, ba))
			_b.draw_circle(snout + hf * (bf * 5.0) + hs * 1.4 + Vector2(0.0, -bf * 2.0), 1.4 + bf * 1.8, Color(0.95, 0.97, 1.0, ba * 0.75))
	# eyes, set back on the skull, with the brows that make her a dog with a
	# plan (the icon's trick): [along the head, out from its middle, how big]
	var es: Array = [1.8, 3.4, 1.0]
	if is_frenchie:
		es = [1.6, 4.7, 1.12]
	elif is_gos:
		es = [2.4, 3.5, 0.95]
	elif is_tito:
		es = [1.5, 2.9, 0.95]
	elif is_galgo:
		es = [2.2, 3.0, 0.82]
	elif is_perla:
		es = [1.8, 3.2, 0.9]
	var brow: Color = fur.lerp(grizzle, 0.85 * maxf(gz, 0.4)).lightened(0.12) if is_mutt else fur.lerp(grizzle, 0.55).lightened(0.05)
	var face := [is_perla, is_duna, is_mutt or is_gos, head_r, es, brow, fur_dark]
	_b.rigid(hash([11, face]), head, hf, _build_eyes.bind(face))
	# the nose, with the shine on it
	var nose_len := 5.0 if is_tito else (5.8 if is_frenchie else (11.8 if is_gos else (14.0 if is_galgo else 11.0)))
	var nose_r := 1.8 if is_tito else (3.0 if is_frenchie else (2.6 if is_gos else (2.0 if is_galgo else 2.6)))
	var nose_shine := 0.6 if is_tito else (0.9 if is_frenchie else (0.7 if is_galgo else 0.9))
	var nose_at := head + hf * nose_len + hs * (sin(t * 28.0) * 0.7 * sniff_u)
	if is_frenchie:
		_b.draw_circle(nose_at + hs * 0.9, nose_r * 0.85, Color(0.05, 0.05, 0.06))
		_b.draw_circle(nose_at - hs * 0.9, nose_r * 0.85, Color(0.05, 0.05, 0.06))
		_b.draw_circle(nose_at, nose_r * 0.9, Color(0.05, 0.05, 0.06))
		_b.draw_circle(nose_at + LIGHT_DIR * nose_shine, nose_shine * 0.75, Color(0.55, 0.55, 0.58))
	else:
		_b.draw_circle(nose_at, nose_r, Color(0.05, 0.05, 0.06))
		_b.draw_circle(nose_at + LIGHT_DIR * nose_shine, nose_shine, Color(0.55, 0.55, 0.58))
	if _q_snort > 0.0:
		# the snort: a puff out of each nostril
		for sg3: float in [-1.0, 1.0]:
			_b.draw_circle(nose_at + hf * (3.0 + 9.0 * _q_snort) + hs * sg3 * (1.5 + 5.0 * _q_snort),
				1.6 + 2.4 * _q_snort, Color(0.94, 0.95, 0.97, 0.8 * (1.0 - _q_snort)))
	if sniff_u > 0.05:
		for si in range(2):
			var sp := 1.0 - fmod(t * 2.4 + float(si) * 0.5, 1.0)
			_b.draw_circle(nose_at + hf * (2.5 + sp * 7.0) + hs * (float(si * 2 - 1) * 2.5 * sp),
				(1.2 + sp * 1.0) * sniff_u, Color(0.88, 0.92, 0.76, 0.45 * (1.0 - sp) * sniff_u))
	if peeing:
		for i in range(2):
			var a := t * 5.0 + i * 2.4
			_b.draw_circle(hip + hip_dir * 10.0 + hside * sin(a) * 3.0, 1.6, Color(0.93, 0.85, 0.4, 0.5))
	if hop_puff_t > 0.0:
		var dust_col := Color(0.72, 0.66, 0.56)
		if ice:
			dust_col = Color(0.85, 0.92, 1.0)
		elif surface == Surfaces.S.SAND:
			dust_col = Color(0.82, 0.72, 0.50)
		elif surface == Surfaces.S.MUD:
			dust_col = Color(0.35, 0.26, 0.18)
		elif surface == Surfaces.S.GRASS:
			dust_col = Color(0.42, 0.48, 0.30)
		elif surface == Surfaces.S.WATER:
			dust_col = Color(0.85, 0.94, 1.0)
		var u := 1.0 - hop_puff_t / 0.22
		for i in range(5):
			var a := TAU * float(i) / 5.0 + 0.3
			var dp := Vector2.from_angle(a) * (8.0 + u * 16.0)
			_b.draw_circle(dp, 2.5 + u * 3.5, Color(dust_col.r, dust_col.g, dust_col.b, 0.42 * (1.0 - u)))
	if skid > 0.0 and not crouching:
		# dust kicked up off the braced front paws, tinted to the surface underfoot
		var dust_col := Color(0.72, 0.66, 0.56)
		if ice:
			dust_col = Color(0.85, 0.92, 1.0)
		elif surface == Surfaces.S.SAND:
			dust_col = Color(0.82, 0.72, 0.50)
		elif surface == Surfaces.S.MUD:
			dust_col = Color(0.35, 0.26, 0.18)
		elif surface == Surfaces.S.GRASS:
			dust_col = Color(0.42, 0.48, 0.30)
		elif surface == Surfaces.S.WATER:
			dust_col = Color(0.85, 0.94, 1.0)
		for i in range(3):
			var kp := fmod(t * 5.0 + float(i) * 0.33, 1.0)
			var dp := facing * (14.0 + kp * 16.0) + side * (float(i) - 1.0) * 8.0 * (1.0 + kp)
			_b.draw_circle(dp, 3.0 + kp * 5.0, Color(dust_col.r, dust_col.g, dust_col.b, 0.40 * skid * (1.0 - kp)))
	if planted and not crouching:
		var mark_count := 6 if is_frenchie else 4
		var mark_w := 4.0 if is_frenchie else 3.0
		var mark_dist := 21.0 if is_frenchie else 19.0
		var mark_len := 8.0 if is_frenchie else 6.0
		for i in range(mark_count):
			var a2 := TAU * float(i) / float(mark_count) + 0.4
			var p := Vector2.from_angle(a2) * mark_dist
			_b.draw_line(p, p + Vector2.from_angle(a2) * mark_len, Color(0.3, 0.25, 0.2), mark_w)
	if tempted and tumble_t <= 0.0:
		_b.draw_line(Vector2(15, -30), Vector2(15, -22), Color(0.95, 0.62, 0.55), 3.0)
		_b.draw_circle(Vector2(15, -18), 2.0, Color(0.95, 0.62, 0.55))
	if bark_anim > 0.0:
		var r := (0.35 - bark_anim) / 0.35
		_b.draw_arc(head + hf * 8.0, 10.0 + r * 34.0, 0, TAU, 24, Color(1, 1, 1, 0.7 * (1.0 - r)), 2.0)
	if squat_ui > 0.0 or squat_t > 0.0:
		for i in range(3):
			_b.draw_circle(Vector2(-8 + i * 8, -26), 2.0, Color(1, 1, 1, 0.7))
		if squat_ui > 0.0:
			_b.draw_arc(Vector2.ZERO, 20.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(squat_ui, 0.0, 1.0), 20, Color(1, 0.95, 0.7), 3.0)
	if swimming:
		# waterline over the hindquarters and little paddle splashes up front
		_b.draw_circle(hip, 11.0, Color(0.42, 0.56, 0.66, 0.5))
		_b.draw_circle(shoulder + facing * 2.0, 9.0, Color(0.42, 0.56, 0.66, 0.32))
		_b.draw_circle(head + facing * 12.0 + side * sin(t * 18.0) * 4.0, 2.2, Color(0.9, 0.95, 1.0, 0.8))
		_b.draw_circle(head + facing * 12.0 - side * sin(t * 18.0) * 4.0, 1.8, Color(0.9, 0.95, 1.0, 0.6))


# An ear, its pose to half a pixel and a few degrees: [which side, the way it
# stands out from the head, how long (or how far back its tip hangs), its bend
# (or how far out the tip is), the flutter at the tip].
func _ear(head: Vector2, hf: Vector2, build: Callable, pose: Array, look: Array) -> void:
	var p := [pose[0], roundf(float(pose[1]) / TAU * 48.0) / 48.0 * TAU, roundf(float(pose[2]) * 2.0) * 0.5, roundf(float(pose[3]) * 2.0) * 0.5, roundf(float(pose[4]) * 2.0) * 0.5]
	_b.rigid(hash([17, build.get_method(), p, look]), head, hf, build.bind(p, look), true, Form.THIN_TURNS)


# up on end, from above: pointed, or a bat's; the pink of the inside facing up
static func _build_pricked_ear(b: ShapeBatch, hf: Vector2, pose: Array, look: Array) -> void:
	var fur: Color = look[0]
	var fur_dark: Color = look[1]
	var head_r := float(look[2])
	var base_w := float(look[3])
	var tip_r := float(look[4])
	var up := _ear_dir(hf, float(pose[1]))
	var ear_h := float(pose[2])
	var root := up * head_r * 0.45 - hf
	var tip := root + up * ear_h + hf * (1.6 if bool(look[5]) else 0.0)
	var skin := fur_dark.lerp(fur, 0.35)
	var ear := Form.smooth([[root, base_w * 0.9, skin, fur_dark], [root + up * ear_h * 0.45, base_w, skin, fur_dark],
		[root + up * ear_h * 0.78, base_w * 0.62 + tip_r * 0.4, skin, fur_dark], [tip, tip_r, skin, fur_dark]])
	Form.outline(b, ear, 0.65)
	Form.tube(b, ear, 0.12, 0.35)
	var pink := fur.lerp(Color(0.90, 0.58, 0.54), 0.62 if fur.v > 0.3 else 0.42)
	var inner := Form.smooth([[root + up * ear_h * 0.30, base_w * 0.45, pink, pink], [root + up * ear_h * 0.55, base_w * 0.52, pink, pink],
		[root.lerp(tip, 0.88), 0.3, pink, pink]], 2)
	Form.tube(b, inner, 0.0, 0.2)


# `angle` is measured in the head's own frame: across it is x, ahead of it y
static func _ear_dir(hf: Vector2, angle: float) -> Vector2:
	return hf.orthogonal() * cos(angle) + hf * sin(angle)


# hanging, thatched with a long shaggy fringe
static func _build_drop_ear(b: ShapeBatch, hf: Vector2, pose: Array, look: Array) -> void:
	var fur: Color = look[0]
	var fur_dark: Color = look[1]
	var sg := float(pose[0])
	var hs := hf.orthogonal()
	var root := hs * 4.6 * sg - hf * 0.5
	var tip := hs * float(pose[3]) + hf * float(pose[2])
	var ear := Form.smooth([[root + hf * 0.8, 2.0, fur_dark, fur_dark], [root.lerp(tip, 0.5) + hs * sg * 1.0, 3.0, fur_dark.lerp(fur, 0.5), fur_dark],
		[tip, 2.2, fur_dark, fur_dark], [tip - hf * 2.2, 0.4, fur_dark, fur_dark]])
	Form.outline(b, ear, 0.6)
	Form.tube(b, ear, 0.12, 0.35)
	for k in range(3):
		Form.lock(b, root.lerp(tip, 0.35 + 0.25 * float(k)) + hs * sg * 1.6, (hs * sg * 0.7 - hf).normalized(), 4.2, 2.0, fur_dark.lerp(fur, 0.25 * float(k)))


# folded back along the nape
static func _build_rose_ear(b: ShapeBatch, hf: Vector2, pose: Array, look: Array) -> void:
	var fur: Color = look[0]
	var fur_dark: Color = look[1]
	var sg := float(pose[0])
	var hs := hf.orthogonal()
	var root := hs * 4.0 * sg - hf * 0.5
	var tip := hs * float(pose[3]) + hf * float(pose[2])
	var ear := Form.smooth([[root + hf * 0.6, 1.4, fur_dark, fur_dark], [root.lerp(tip, 0.5) + hs * sg * 0.8, 2.0, fur_dark.lerp(fur, 0.6), fur_dark],
		[tip - hf * 1.2, 0.3, fur_dark, fur_dark]])
	Form.outline(b, ear, 0.6)
	Form.tube(b, ear, 0.12, 0.35)


# Millie's: one flies out, the other folds over with its tip forward
static func _build_mutt_ear(b: ShapeBatch, hf: Vector2, pose: Array, look: Array) -> void:
	var fur: Color = look[0]
	var fur_dark: Color = look[1]
	var hs := hf.orthogonal()
	var root := hs * 4.4 * float(pose[0]) - hf * 2.6
	var out := _ear_dir(hf, float(pose[1]))
	var el := float(pose[2])
	var bend := float(pose[3])
	var tip := root + out * el + hf * bend + hs * float(pose[4])
	var ear := Form.smooth([[root - out * 1.5, 2.0, fur_dark, fur_dark], [root + out * el * 0.35, 3.4, fur_dark.lerp(fur, 0.6), fur_dark],
		[root + out * el * 0.75 + hf * bend * 0.3, 2.3, fur_dark, fur_dark], [tip, 0.3, fur_dark, fur_dark]])
	Form.outline(b, ear, 0.6)
	Form.tube(b, ear, 0.22, 0.4)


# her tail from the hips at the origin, `back` the way they point: `wag` is
# how far through a swing it is, how wide, how far off straight, which way it
# curls, how long, and where it starts
static func _build_tail(b: ShapeBatch, back: Vector2, wag: Array, plan: Array, col: Color, tip: Color, hairs: Color) -> void:
	var dir := back.rotated(float(wag[2]))
	var at := back * float(wag[5])
	var keys: Array = [[at, float(plan[1][0]), col, col.darkened(0.1)]]
	var segs: Array = plan[0]
	for s in range(segs.size()):
		dir = dir.rotated(sin(float(wag[0]) - s * 0.9) * float(wag[1]) + float(plan[2]) * float(wag[3]))
		at += dir * float(segs[s]) * float(wag[4])
		var c: Color = tip if s == segs.size() - 1 else col
		keys.append([at, float(plan[1][s + 1]), c, c.darkened(0.1)])
	var tail := Form.rounded(Form.smooth(keys))
	Form.outline(b, tail, 0.65)
	if hairs.a > 0.0:
		# the plume's long hair, hanging off both sides of it
		for k in range(2, tail.size() - 4):
			var along := ((tail[k][0] as Vector2) - (tail[k - 1][0] as Vector2)).normalized()
			for sg: float in [-1.0, 1.0]:
				Form.lock(b, tail[k][0], (along + along.orthogonal() * sg * 0.55).normalized(), 6.0, 2.4, col.lerp(hairs, 0.3 * float(k % 2)))
	Form.tube(b, tail, 0.16, 0.4)


# Her torso from the shoulders at the origin, facing `fwd`, and the coat over
# it: `pose` is where the hips are (ahead, across), the way they point, the
# radii at the shoulders and the hips, how much of them is left at the waist
# and at the neck; `kind` her breed, "mutt" for Millie.
static func _build_torso(b: ShapeBatch, fwd: Vector2, pose: Array, coat: Array, kind: String) -> void:
	var hip: Vector2 = fwd * float(pose[0]) + fwd.orthogonal() * float(pose[1])
	var back := fwd.rotated(float(pose[2]))
	var sr := float(pose[3])
	var hr := float(pose[4])
	var waist := float(pose[5])
	var neck := sr * float(pose[6])
	var body: Color = coat[0]
	var flank: Color = coat[1]
	var thigh: Color = coat[2]
	var fur: Color = coat[3]
	var fur_dark: Color = coat[4]
	var grizzle: Color = coat[5]
	var gz := float(coat[6])
	var side := fwd.orthogonal()
	var hside := back.orthogonal()
	var hr2 := roundf(hr * 2.0) * 0.5
	var torso := Form.smooth([
		[fwd * sr * 1.05, neck * 0.72, body, flank],
		[fwd * sr * 0.5, sr * 0.86, body, flank],
		[-fwd, sr, body, flank],
		[hip * 0.38, lerpf(sr, hr, 0.3) * lerpf(waist, 1.0, 0.7), body, flank],
		[hip * 0.68, lerpf(sr, hr, 0.65) * waist, body, flank],
		[hip, hr, body, thigh],
		[hip + back * hr * 0.58, hr * 0.80, body, thigh],
		[hip + back * hr * 0.92, hr * 0.38, body, flank],
		[hip + back * hr, 0.4, body, flank]])
	Form.outline(b, torso)
	if kind == "mutt":
		# a scruffy outline: a few locks lying back off the thighs
		_build_thigh_locks(b, hip, back, hr2, flank.darkened(0.15))
	Form.tube(b, torso, 0.13 if body.v < 0.3 else 0.10, 0.42)
	match kind:
		"ratonero bodeguero":
			# the black saddle over her back
			for g: float in [1.0, 0.86]:
				b.polygon(_body_points(hip * 0.44, hip * 0.86, sr * 0.58 * g, hr * 0.62 * g), fur_dark if g == 1.0 else fur)
		"podenco":
			# the podenco's white chest
			b.circle(fwd * 1.5, sr * 0.5, MARK_WHITE)
		"mutt":
			# silver where the light catches the thighs and shoulders, and a few
			# hairs combed back through it
			for sg: float in [-1.0, 1.0]:
				b.glow(hip + hside * sg * hr * 0.52 + back, hr * 0.62, Color(grizzle, 0.34 * gz))
				b.glow(side * sg * sr * 0.60 - fwd * 3.0, sr * 0.5, Color(grizzle, 0.20 * gz))
			_build_thigh_hairs(b, hip, back, hr2, Color(grizzle, 0.42 * gz))
		"gos d'atura":
			# her coat, long locks lying back in rows
			for r in range(4):
				for k in range(5):
					var x := (float(k) - 2.0 + 0.5 * float(r % 2)) / 2.5
					var u := 0.12 + 0.27 * float(r)
					var at := hip * u + side * x * lerpf(sr, hr, u) * 0.86
					Form.lock(b, at, (back + side * x * 0.35).normalized(), 7.0, 3.2,
						fur.lerp(grizzle if (r + k) % 3 == 0 else fur_dark, 0.30), x * 1.2)


static func _build_thigh_locks(b: ShapeBatch, at: Vector2, back: Vector2, r: float, col: Color) -> void:
	for sg: float in [-1.0, 1.0]:
		for k in range(3):
			var out := (back.orthogonal() * sg).rotated((0.15 + 0.38 * float(k)) * sg)
			Form.lock(b, at + out * (r - 1.6), (out * 0.45 + back).normalized(), 4.6 - 0.5 * float(k), 3.0, col)


static func _build_thigh_hairs(b: ShapeBatch, at: Vector2, back: Vector2, r: float, col: Color) -> void:
	var out := back.orthogonal()
	for sg: float in [-1.0, 1.0]:
		for k in range(4):
			Form.lock(b, at + out * sg * r * (0.36 + 0.13 * float(k)) + back * (float((k * 3) % 4) * 1.7 - 2.5),
				(back + out * sg * 0.25).normalized(), 3.4, 0.8, col, sg * 0.5)


# her blaze, eyes and brows
static func _build_eyes(_b: ShapeBatch, hf: Vector2, look: Array) -> void:
	var head := Vector2.ZERO
	var hs := hf.orthogonal()
	var is_perla: bool = look[0]
	var is_duna: bool = look[1]
	var bushy: bool = look[2]
	var head_r: float = look[3]
	var es: Array = look[4]
	var brow: Color = look[5]
	var fur_dark: Color = look[6]
	if is_perla or is_duna:
		# a white blaze up the middle of her face; the ratonero's tan
		# eyebrow spots either side of it
		Form.lock(_b, head + hf * (head_r * 1.15), -hf, head_r * 1.75, 3.0 if is_perla else 2.4, MARK_WHITE)
		if is_perla:
			for sg5: float in [-1.0, 1.0]:
				_b.draw_circle(head + hf * 0.4 + hs * 2.6 * sg5, 1.3, MARK_TAN)
	for sg2: float in [-1.0, 1.0]:
		var eye := head + hf * float(es[0]) + hs * float(es[1]) * sg2
		var er: float = es[2]
		_b.draw_circle(eye, 2.6 * er, fur_dark.darkened(0.35))
		_b.draw_circle(eye, 2.05 * er, Color(0.97, 0.95, 0.90))
		_b.draw_circle(eye + hf * 0.45 * er, 1.5 * er, Color(0.42, 0.24, 0.10))
		_b.draw_circle(eye + hf * 0.5 * er, 1.05 * er, Color(0.05, 0.04, 0.05))
		_b.draw_circle(eye + hf * 0.3 * er + LIGHT_DIR * 0.65 * er, 0.5 * er, Color.WHITE)
		if is_perla:
			continue
		for k in range(3):
			Form.lock(_b, eye - hf * 1.8 * er + hs * sg2 * (1.7 - 1.3 * float(k)), (hf * 0.5 + hs * sg2 * (0.7 - 0.5 * float(k))).normalized(),
				(2.6 if bushy else 1.7) * er, 1.0, brow)


# The harness, a vest over the shoulders: black webbing bound round a panel in
# her collar's colour, a reflective stripe along the back edge, the steel ring.
func _draw_harness(at: Vector2, f: Vector2, w: float, thick: float, col: Color, small: bool) -> void:
	# her breathing moves its width: to the nearest half pixel. A rainbow
	# collar is a new colour every frame, to the nearest of a few.
	var wide := roundf(w * 2.0) * 0.5
	var c := Color(snappedf(col.r, 0.04), snappedf(col.g, 0.04), snappedf(col.b, 0.04)) if _cosmetic_collar_key() == "rainbow" else col
	_b.rigid(hash([12, wide, thick, c, small]), at, f, _build_harness.bind(wide, thick, c, small))


static func _build_harness(_b: ShapeBatch, f: Vector2, w: float, thick: float, col: Color, small: bool) -> void:
	var at := Vector2.ZERO
	var sd := f.orthogonal()
	var rows: Array = []
	var trim: Array = []
	for i in range(9):
		var x := float(i) / 4.0 - 1.0
		var c := at + sd * (x * w) - f * (thick * 0.42 * x * x)
		var r := thick * (0.5 + 0.10 * cos(x * PI))
		rows.append([c, r, col, col.darkened(0.10)])
		trim.append([c, r + 0.9, Form.INK, Form.INK])
	Form.outline(_b, trim, 0.0)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in range(rows.size()):
		var x := float(i) / 4.0 - 1.0
		# round the barrel of her: bright on top, dark where it goes under
		var lit := sqrt(maxf(0.0, 1.0 - x * x * 0.92)) * 0.85 + x * sd.dot(LIGHT_DIR) * 0.45
		var c := col.lightened(0.14 * clampf(lit - 0.7, 0.0, 1.0)).darkened(0.62 * clampf(0.75 - lit, 0.0, 1.0))
		for e: float in [1.0, -1.0]:
			pts.append((rows[i][0] as Vector2) + f * (float(rows[i][1]) * e))
			cols.append(c)
	_b.grid(pts, 2, cols)
	if not small:
		for i in range(1, 7):
			var a: Vector2 = (rows[i][0] as Vector2) - f * (thick * 0.30)
			var b: Vector2 = (rows[i + 1][0] as Vector2) - f * (thick * 0.30)
			_b.draw_line(a, b, Color(0.80, 0.82, 0.85, 0.85), 0.8)
	var ring := 1.5 if small else 2.2
	_b.draw_circle(at, ring + 0.6, Form.INK)
	_b.draw_circle(at, ring, Color(0.46, 0.48, 0.52))
	_b.draw_circle(at + LIGHT_DIR * 0.5, ring * 0.5, Color(0.82, 0.84, 0.88))


# The other breeds' heads, by their outline from above: [how far along the
# head, how wide], from the nape to the end of the muzzle.
const HEADS := {
	"galgo": [[-6.4, 1.2], [-4.6, 4.0], [-1.4, 5.5], [2.0, 4.6], [5.4, 2.8], [9.4, 2.0], [12.8, 1.7], [14.0, 0.5]],
	"french bulldog": [[-8.0, 1.6], [-6.0, 6.0], [-1.6, 8.3], [2.4, 7.8], [4.8, 6.0], [6.4, 3.6], [7.2, 0.6]],
	"gos d'atura": [[-7.8, 2.2], [-5.4, 6.2], [-1.0, 8.0], [3.0, 6.8], [6.4, 4.8], [9.8, 4.0], [12.0, 1.0]],
	"chihuahua": [[-5.6, 1.4], [-3.8, 4.6], [-0.4, 5.9], [2.2, 4.6], [3.8, 2.4], [5.2, 0.8]],
	"mongrel": [[-6.6, 1.5], [-4.8, 4.9], [-1.0, 6.6], [2.2, 5.6], [5.0, 3.4], [8.8, 2.5], [11.2, 0.7]],
}


func _draw_breed_head(breed: String, head: Vector2, hf: Vector2, fur: Color, fur_dark: Color, mark: Color, white_face: bool) -> void:
	_b.rigid(hash([9, breed, fur, fur_dark, mark, white_face]), head, hf, _build_breed_head.bind(breed, fur, fur_dark, mark, white_face))


static func _build_breed_head(_b: ShapeBatch, hf: Vector2, breed: String, fur: Color, fur_dark: Color, mark: Color, white_face: bool) -> void:
	var head := Vector2.ZERO
	var hs := hf.orthogonal()
	var keys: Array = []
	var prof: Array = HEADS.get(breed, HEADS["mongrel"])
	var flat_face := breed == "french bulldog"
	# the muzzle goes toward her markings; a bulldog's is a dark mask
	var muz: Color = fur_dark.lerp(fur, 0.2) if flat_face else (MARK_WHITE.darkened(0.04) if white_face else fur.lerp(mark, 0.42))
	var end_at: float = prof[-1][0]
	for p: Array in prof:
		var u := smoothstep(1.5, end_at * 0.55, float(p[0]))
		var c := fur.lerp(muz, u)
		keys.append([head + hf * float(p[0]), p[1], c, c.lerp(fur_dark, 0.35 * (1.0 - u * 0.6))])
	var rows := Form.smooth(keys)
	Form.outline(_b, rows)
	if breed == "gos d'atura":
		for sg: float in [-1.0, 1.0]:
			for k in range(6):
				var u := float(k) / 5.0
				Form.lock(_b, head + hf * lerpf(10.4, -4.0, u) + hs * sg * lerpf(2.6, 5.6, sin(u * PI * 0.62)), (hs * sg - hf * lerpf(0.3, 1.0, u)).normalized(),
					4.6, 2.8, fur_dark.lerp(fur, 0.35 + 0.3 * float(k % 2)))
	Form.tube(_b, rows, 0.12, 0.38)
	if flat_face:
		# the jowls either side of a pushed-in nose, and the fold over it
		for sg: float in [-1.0, 1.0]:
			Form.lump(_b, head + hf * 5.0 + hs * sg * 2.6, Vector2(2.4, 2.9), hf, muz.lightened(0.05), muz.darkened(0.15))
		_b.arc(head + hf * 5.4, 3.4, hf.angle() + PI - 1.1, hf.angle() + PI + 1.1, 8, fur_dark.darkened(0.35), 0.9)
	elif breed == "gos d'atura":
		# a mop from the crown down over her eyes
		for k in range(9):
			var x := float(k) - 4.0
			Form.lock(_b, head - hf * (3.4 - 0.12 * x * x) + hs * x * 1.1, (hf + hs * x * 0.13).normalized(), 6.2 - 0.18 * x * x, 2.3,
				fur.lerp(mark, 0.18 + 0.22 * float(k % 2)), x * 0.3)


# Millie's head, an old face on a young dog: a pale crown that never lies flat,
# grizzled cheeks, a light muzzle and the wiry tan beard round it.
func _draw_mutt_head(head: Vector2, hf: Vector2, fur: Color, fur_dark: Color, mark: Color, gz: float, t: float) -> void:
	# the tuft stirs in a few small steps
	var stir := roundf(sin(t * 2.3) * 2.0) * 0.15
	_b.rigid(hash([10, fur, fur_dark, mark, gz, stir]), head, hf, _build_mutt_head.bind(fur, fur_dark, mark, gz, stir))


static func _build_mutt_head(_b: ShapeBatch, hf: Vector2, fur: Color, fur_dark: Color, mark: Color, gz: float, stir: float) -> void:
	var head := Vector2.ZERO
	var hs := hf.orthogonal()
	var g := maxf(gz, 0.35)
	var crown := fur.lerp(mark, 0.62 * g)
	var face := fur.lerp(mark, 0.44 * g)
	var muz := fur.lerp(mark, 0.85 * g).lightened(0.04)
	var tan := muz.lerp(Color(0.60, 0.45, 0.31), 0.45)
	var cheek := face.lerp(tan, 0.35)
	var rows := Form.smooth([
		[head - hf * 7.2, 1.6, fur, fur_dark],
		[head - hf * 5.4, 4.8, fur.lerp(crown, 0.6), fur_dark],
		[head - hf * 2.4, 6.5, crown, fur],
		[head + hf * 1.0, 6.5, face, cheek],
		[head + hf * 4.0, 4.7, face.lerp(muz, 0.5), cheek],
		[head + hf * 7.0, 3.3, muz, tan],
		[head + hf * 10.0, 2.7, muz, tan],
		[head + hf * 11.6, 0.8, muz, tan]])
	Form.outline(_b, rows)
	# the beard and the cheeks, wiry, sweeping back
	for sg: float in [-1.0, 1.0]:
		for k in range(5):
			var u := float(k) / 4.0
			var at := head + hf * lerpf(9.6, 1.0, u) + hs * sg * lerpf(1.7, 5.0, u)
			var dir := (hs * sg * lerpf(0.9, 0.75, u) - hf * lerpf(0.35, 0.8, u)).normalized()
			Form.lock(_b, at, dir, 3.6 - 0.5 * absf(u - 0.4), 2.0, tan.darkened(0.12 * float(k % 2)).lerp(cheek, u))
	Form.tube(_b, rows, 0.12, 0.36)
	# the crown: a tuft with its own ideas, stirring a little
	for k in range(7):
		var x := float(k) - 3.0
		var dir := (-hf + hs * (x * 0.24 + stir * 0.2)).normalized()
		Form.lock(_b, head - hf * (0.6 + 0.5 * float(k % 3)) + hs * x * 1.15, dir, 4.6 + 1.1 * float((k * 2) % 3), 1.5,
			crown.lightened(0.16 if k % 2 == 0 else 0.0), x * 0.35)
	# hairs down the bridge of her nose
	for k in range(4):
		var at := head + hf * (4.0 + 1.5 * float(k)) + hs * (0.9 if k % 2 == 0 else -0.9)
		Form.lock(_b, at, -hf, 2.6, 0.7, Color(fur_dark, 0.45), 0.4 if k % 2 == 0 else -0.4)


# The leash clipped to her harness ring: the rope is tied to her middle and
# drawn under her, so the last of it, from the ring to where it comes out
# from under her, is drawn here on top, with the steel clasp on the ring.
func _leash_clip(ring: Vector2) -> void:
	if main == null or main.get("leash") == null or main.leash.get_parent() == null:
		return
	var l: Node2D = main.leash
	if bool(l.detached) or l.pts.size() < 3 or l.dog != self:
		return
	var out: Vector2 = (l.pts[2] - l.pts[0]).rotated(-global_rotation)
	if out.length_squared() < 1.0:
		return
	var exit := out.normalized() * 15.0
	var strap: Color = l.strap_colour()
	_b.draw_line(ring + Vector2(0.6, 0.9), exit + Vector2(0.6, 0.9), Color(0.05, 0.04, 0.06, 0.3), 3.6)
	_b.draw_line(ring, exit, strap.darkened(0.3), 3.4)
	_b.draw_line(ring, exit, strap, 2.0)
	_b.draw_circle(ring, 2.6, Color(0.46, 0.48, 0.52))
	_b.draw_circle(ring + Vector2(-0.6, -0.6), 1.2, Color(0.86, 0.88, 0.92))
