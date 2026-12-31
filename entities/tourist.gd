extends Node2D

const Solids := preload("res://systems/solids.gd")
const HumanLook := preload("res://entities/human_appearance.gd")
const Things := preload("res://entities/things.gd")
const Gait := preload("res://entities/gait.gd")

# One of La Rambla's or El Mosaic's crowd: a tourist ambling up or down the
# promenade, stopping now and then for a photo; or, at El Mosaic, standing in
# the queue at the gate, or posing round the salamander for photos of it (and
# of any dog who comes up to drink). The crowd is what the pickpockets work,
# and what the dog and her owner have to thread. Tourists are not bodies: they
# step aside from the dog, the owner and each other rather than blocking, so a
# crowd can be dense without ever wedging the walk shut. Solid bodies (stalls,
# lampposts, the salamander: systems/solids.gd) are another matter: an ambler sees
# one coming and steps round it, and nobody ever stands inside one.
#
# Self-managing and order-independent, like the other critters and bikes.

const WALK_MIN := 34.0
const WALK_MAX := 58.0
const GIVE_WAY_R := 34.0       # step aside from anything this close
const SHOULDERS := 26.0        # and never nearer your human than this
const PHOTO_T := 2.2
const TURN_BACK := 70.0        # an ambler heads back this far short of the gate, or a little more
const BODY_R := 12.0           # kept this far outside any solid body
const BODY_GAP := 8.0          # and an ambler aims this much further out
const LOOK_AHEAD := 120.0      # how far ahead an ambler sees a body coming

var main: Node2D
var rng: RandomNumberGenerator
var dir := -1.0                # -1 walking north (up the screen), +1 south
var speed := 45.0
var lane_x := 640.0            # where across the promenade they walk
var photo_t := 0.0
var next_photo := 6.0
var col := Color.WHITE
var hair := Color.BLACK
var has_wallet := true
var robbed_t := 0.0            # the "!" after a lift
var cheer_t := 0.0             # clapping for a dog who got a wallet back
var look := "map"              # what they are holding: map, camera, stick
var mode := "amble"            # amble | queue | pose | wait (stand facing `face`)
var anchor := Vector2.ZERO     # where a queuer or poser stands
var face := Vector2.ZERO       # what a poser photographs
var shuffle_t := 0.0           # the queue edging forward
# the outfit worked out for the key and weather it was last drawn with: the
# same every frame, and rebuilding it each draw cost the crowd milliseconds
var _dress_key := []
var _dress := {}
# what their upper half is kept under (ShapeBatch.rigid), arms down and up; 0
# until it is asked for
var _upper_key: Array[int] = [0, 0]


func setup(m: Node2D, r: RandomNumberGenerator, at: Vector2, d: float) -> void:
	add_to_group("tourists")
	main = m
	rng = r
	# a spot picked at random across the walk can land on a stall: start
	# beside it instead
	global_position = _out_of_bodies(at)
	lane_x = global_position.x
	dir = d
	speed = rng.randf_range(WALK_MIN, WALK_MAX)
	next_photo = rng.randf_range(4.0, 12.0)
	col = [Color(0.92, 0.45, 0.35), Color(0.35, 0.60, 0.85), Color(0.95, 0.85, 0.40),
		Color(0.55, 0.75, 0.45), Color(0.85, 0.85, 0.88), Color(0.70, 0.45, 0.75)][rng.randi() % 6]
	hair = [Color(0.15, 0.12, 0.10), Color(0.55, 0.40, 0.22), Color(0.85, 0.75, 0.50), Color(0.60, 0.60, 0.62)][rng.randi() % 4]
	look = ["map", "camera", "stick", "map"][rng.randi() % 4]


# stand in one place instead of walking: in the gate queue, or posing and
# photographing `at`
func stand(how: String, at: Vector2) -> void:
	mode = how
	anchor = global_position
	face = at
	shuffle_t = rng.randf_range(3.0, 7.0)
	if how == "pose":
		look = "camera" if rng.randf() < 0.6 else "stick"
		next_photo = rng.randf_range(0.5, 3.0)


func facing() -> Vector2:
	if mode == "amble":
		return Vector2(0.0, dir)
	var to_dog: Vector2 = main.dog.global_position - global_position
	# a poser turns to photograph a dog who comes close
	if mode == "pose" and to_dog.length() < 130.0:
		return to_dog.normalized()
	if mode == "queue":
		return Vector2.UP
	var to := face - global_position
	return to.normalized() if to.length() > 1.0 else Vector2.UP


func is_stopped() -> bool:
	return photo_t > 0.0


func robbed() -> void:
	has_wallet = false
	robbed_t = 1.2


func cheer() -> void:
	cheer_t = 1.8


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	robbed_t = maxf(0.0, robbed_t - delta)
	cheer_t = maxf(0.0, cheer_t - delta)
	if mode != "amble":
		_tick_standing(delta)
		return
	if photo_t > 0.0:
		photo_t -= delta
		# stopped for the picture, not blind: your human walked through them
		global_position.x += _give_way() * delta
		_settle()
		return
	next_photo -= delta
	if next_photo <= 0.0:
		photo_t = PHOTO_T
		next_photo = rng.randf_range(8.0, 16.0)
		return
	var e: Vector2 = main.walk_edges(global_position.y)
	lane_x = clampf(lane_x, e.x + 30.0, e.y - 30.0)
	# the promenade ends at the gate and at the way in, and they turn round:
	# they used to walk on across the dog park and stand in a row at its fence
	var turn := TURN_BACK + fposmod(lane_x * 7.0, 60.0)
	if dir < 0.0 and global_position.y < float(main.GATE_Y) + turn:
		dir = 1.0
	elif dir > 0.0 and global_position.y > float(main.START_Y) - 40.0:
		dir = -1.0
	var step := Vector2(0.0, dir * speed)
	# drift back to their line (or round the body in it), and give way to
	# whatever is in the road
	step.x = (_clear_x(lane_x) - global_position.x) * 1.5
	step.x += _give_way()
	global_position += step * delta
	_settle()


# how fast, and which way across, they step out of the road of the pair
func _give_way() -> float:
	var side := 0.0
	for other: Node2D in [main.dog, main.human]:
		var away: Vector2 = global_position - other.global_position
		if away.length() < GIVE_WAY_R + 14.0:
			side += signf(away.x + 0.01) * 90.0
	return side


# Where they end up: shoulder to shoulder with your human at the closest, on
# the walk, and out of anything solid.
func _settle() -> void:
	var e: Vector2 = main.walk_edges(global_position.y)
	var at: Vector2 = main.human.global_position
	var away := global_position - at
	if away.length() < SHOULDERS:
		global_position = at + (away.normalized() if away.length() > 0.5 else Vector2.RIGHT) * SHOULDERS
	global_position.x = clampf(global_position.x, e.x + 16.0, e.y - 16.0)
	global_position = _out_of_bodies(global_position)


# where across to walk instead of `x`: the nearer side of the first solid body
# ahead whose span covers `x`, if that side fits the walk, else `x`
func _clear_x(x: float) -> float:
	var y := global_position.y
	var best_ahead := INF
	var goal := x
	for r: Rect2 in Solids.near(main, y):
		var g := r.grow(BODY_R + BODY_GAP)
		if x < g.position.x or x > g.end.x:
			continue
		var near := g.end.y if dir < 0.0 else g.position.y
		var far := g.position.y if dir < 0.0 else g.end.y
		if (far - y) * dir < 0.0:
			continue
		var ahead := maxf(0.0, (near - y) * dir)
		if ahead > LOOK_AHEAD or ahead >= best_ahead:
			continue
		var e: Vector2 = main.walk_edges(r.get_center().y)
		var west_ok := g.position.x >= e.x + 16.0
		var east_ok := g.end.x <= e.y - 16.0
		var west_nearer := absf(x - g.position.x) <= absf(g.end.x - x)
		if west_ok and (west_nearer or not east_ok):
			goal = g.position.x
		elif east_ok:
			goal = g.end.x
		else:
			continue
		best_ahead = ahead
	return goal


# `p` moved the shortest way out of any solid body it is inside
func _out_of_bodies(p: Vector2) -> Vector2:
	return Solids.push_out(main, p, BODY_R)


func _tick_standing(delta: float) -> void:
	if mode == "pose":
		photo_t = maxf(0.0, photo_t - delta)
		next_photo -= delta
		if next_photo <= 0.0:
			photo_t = PHOTO_T * 0.6
			next_photo = rng.randf_range(2.5, 6.0)
	elif mode == "queue":
		# the queue edges forward a step, then the next person closes up
		shuffle_t -= delta
		if shuffle_t <= 0.0:
			shuffle_t = rng.randf_range(4.0, 8.0)
			anchor.y -= 6.0
	# step aside for the dog and her human, then back into place
	var home := anchor
	for other: Node2D in [main.dog, main.human]:
		var away: Vector2 = global_position - other.global_position
		if away.length() < GIVE_WAY_R + 14.0:
			home += away.normalized() * (GIVE_WAY_R + 16.0 - away.length())
	global_position = _out_of_bodies(global_position.lerp(home, minf(1.0, delta * 6.0)))


const SKINS := [Color(0.92, 0.76, 0.62), Color(0.62, 0.44, 0.32), Color(0.82, 0.64, 0.50), Color(0.45, 0.30, 0.22)]


# how far past the view a tourist still redraws: their shadow and a selfie
# stick reach this far
const VIEW_MARGIN := 60.0
const GAIT_PX := 0.13          # radians of the walk cycle a pixel walked
const TURN_EASE := 9.0         # how quickly they are seen to turn round

var walked := 0.0
var walked_v := 0.0
var _was_at := Vector2(INF, INF)
var _face_a := INF


func _process(delta: float) -> void:
	var gone := global_position.distance_to(_was_at) if _was_at.x < INF else 0.0
	_was_at = global_position
	# a jump is being put somewhere else, not a step
	if gone < 20.0 and delta > 0.0:
		walked += gone
		walked_v = lerpf(walked_v, gone / delta, 1.0 - exp(-8.0 * delta))
	_face_a = lerp_angle(_face_a, facing().angle(), 1.0 - exp(-TURN_EASE * delta)) if _face_a < INF else facing().angle()
	# the crowd is kept well past both ends of the view; one out of sight
	# keeps its last picture and redraws the frame it comes back into view
	var cam: Camera2D = main.cam if main != null else null
	if cam != null:
		var half := get_viewport_rect().size * 0.5 / cam.zoom + Vector2(VIEW_MARGIN, VIEW_MARGIN)
		var d := global_position - cam.get_screen_center_position()
		if absf(d.x) > half.x or absf(d.y) > half.y:
			return
	queue_redraw()


func _draw() -> void:
	var t := AnimClock.msec() / 1000.0
	var b := ShapeBatch.new(self)
	b.lod = true
	b.circle(Vector2(3, 4), 11.0, Color(0, 0, 0, 0.18))
	var fwd := Vector2.from_angle(_face_a) if _face_a < INF else facing()
	# drawn like every other person: from above, dressed for the weather,
	# and a holiday look of their own (a cap or a sunhat, now and then)
	var k := int(absf(lane_x) * 7.0) + int(col.r * 100.0)
	var own_hat: String = ["none", "cap", "none", "sunhat"][k % 4]
	var env: Array = HumanLook.env(self)
	var dkey := [k, env]
	if dkey != _dress_key:
		_dress_key = dkey
		_upper_key = [0, 0]
		_dress = HumanLook.outfit(String(env[0]), String(env[1]), bool(env[2]), k, col, own_hat,
			[Color(0.92, 0.84, 0.62), Color(0.86, 0.30, 0.28), Color(0.25, 0.45, 0.70)][k % 3], "none")
	var dress: Dictionary = _dress
	var skin: Color = SKINS[k % SKINS.size()]
	# walking, the feet go by the ground they cover, the weight over each in turn
	var pace := clampf(walked_v / 20.0, 0.0, 1.0) if photo_t <= 0.0 else 0.0
	var ph := walked * GAIT_PX + lane_x
	var over := fwd.orthogonal()
	var c0 := over * Gait.sway(ph) * 0.9 * pace
	for sg: float in [-1.0, 1.0]:
		var ahead := lerpf(6.0, 1.4 + Gait.foot(ph, sg) * 9.5, pace)
		HumanLook._draw_shoe(b, over * 4.8 * sg * (1.0 - Gait.PASS_IN * Gait.lift(ph, sg) * pace) + fwd * ahead, fwd, 4.8, 3.0, Color(0.30, 0.27, 0.28))
	# everything over the feet moves as one: drawn once for each way they face
	var up := photo_t > 0.0
	if _upper_key[int(up)] == 0:
		_upper_key[int(up)] = hash(["tourist", look, up, dress, skin, hair, k % 5])
	b.rigid(_upper_key[int(up)], c0, fwd.rotated(Gait.shoulders(ph) * 0.8 * pace), _build_upper.bind(dress, skin, k, up), true)
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	if flashes_on and photo_t > 0.0 and fmod(photo_t, 0.9) < 0.08:
		b.circle(fwd * 16.0, 7.0, Color(1, 1, 0.9, 0.8))     # the flash
	b.flush(self)
	if robbed_t > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-4, -18), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.5, 0.4))
	if cheer_t > 0.0 and fmod(t, 0.3) < 0.15:
		draw_line(Vector2(-10, -8), Vector2(-4, -12), Color(1, 1, 1, 0.8), 1.5)
		draw_line(Vector2(10, -8), Vector2(4, -12), Color(1, 1, 1, 0.8), 1.5)


func _build_upper(b: ShapeBatch, fwd: Vector2, dress: Dictionary, skin: Color, k: int, up: bool) -> void:
	var c0 := Vector2.ZERO
	HumanLook.draw_torso(b, c0, fwd, Vector2(9.0, 11.5), dress["shirt"], bool(dress["coat"]), dress["scarf"])
	_draw_holding(b, c0, fwd, dress, skin, up)
	HumanLook.draw_head(b, c0 + fwd * 3.0, fwd, 6.4, skin, hair, ["short", "long", "curly", "bun", "short"][k % 5],
		String(dress["headwear"]), dress["headwear_col"])
	if String(dress["eyewear"]) == "sunglasses":
		var sd := fwd.orthogonal()
		b.circle(c0 + fwd * 7.2 + sd * 2.3, 1.7, Color(0.08, 0.08, 0.1))
		b.circle(c0 + fwd * 7.2 - sd * 2.3, 1.7, Color(0.08, 0.08, 0.1))


# What they have in their hands, held out in front of the chest: drawn before
# the head, so nobody wears their map for a hat.
func _draw_holding(b: ShapeBatch, c0: Vector2, fwd: Vector2, dress: Dictionary, skin: Color, up: bool) -> void:
	var side := fwd.orthogonal()
	var hands: Array[Vector2] = []
	match look:
		"map":
			# the free one from the tourist office, unfolded in both hands
			var at := c0 + fwd * 16.5
			for e: float in [-1.0, 1.0]:
				for k in range(2):
					var mid := at + side * e * (2.9 + float(k) * 5.6)
					Things.card(b, Things.bar(mid, side, 5.6, 11.0), Color(0.98, 0.96, 0.88) if (k == 0) == (e > 0.0) else Color(0.88, 0.88, 0.82), 0.7)
			b.line(at - side * 10.0 - fwd * 2.0, at + side * 9.6 + fwd * 3.0, Color(0.98, 0.72, 0.22), 1.5)
			b.line(at - side * 6.0 + fwd * 4.6, at + side * 3.0 - fwd * 4.6, Color(0.42, 0.66, 0.86), 1.3)
			b.line(at + side * 4.0 - fwd * 4.6, at + side * 8.0 + fwd * 4.4, Color(0.42, 0.66, 0.86), 1.1)
			b.polygon(Things.oval(at - side * 6.4 - fwd * 2.0, Vector2(2.0, 1.6), fwd, 9), Color(0.48, 0.74, 0.42))
			b.circle(at + side * 1.8, 1.4, Color(0.90, 0.22, 0.24))
			hands = [at - side * 11.0 - fwd * 3.0, at + side * 11.0 - fwd * 3.0]
		"camera":
			# up at the eye for the photo, at the chest on the way
			var at := c0 + fwd * (18.0 if up else 14.5)
			Things.turned(b, at + fwd * 2.0, fwd, [[0.0, 2.4], [4.6, 2.9]], Color(0.24, 0.25, 0.29), 0.2, 0.7)
			b.polygon(Things.oval(at + fwd * 7.4, Vector2(0.8, 2.1), fwd, 9), Color(0.52, 0.76, 0.96))
			Things.box(b, at, side, 11.0, 6.4, Color(0.22, 0.22, 0.26), 0.9, 0.0)
			b.line(at - side * 4.6 - fwd * 1.0, at + side * 4.6 - fwd * 1.0, Color(0.74, 0.76, 0.80), 1.2)
			for e: float in [-1.0, 1.0]:
				b.line(c0 + fwd * 2.0 + side * e * 5.0, at + side * e * 4.6 - fwd * 2.0, Color(0.78, 0.26, 0.24), 1.1)
			hands = [at - side * 6.0 - fwd * 0.6, at + side * 6.0 - fwd * 0.6]
		"none":
			# nothing: in the queue for chestnuts, arms down
			hands = [c0 + fwd * 5.0 - side * 10.5, c0 + fwd * 5.0 + side * 10.5]
		_:
			# the selfie stick, run out for the photo, the phone looking back
			var grip := c0 + fwd * 11.0 + side * 9.0
			var tip := c0 + fwd * (30.0 if up else 19.0) + side * 7.0
			Things.rod(b, grip - fwd * 3.0, tip, 1.5, Color(0.40, 0.41, 0.46), 0.6)
			Things.box(b, tip, side, 11.0, 4.6, Color(0.16, 0.16, 0.20), 0.6, 0.0)
			b.line(tip - side * 4.0 - fwd * 1.0, tip + side * 4.0 - fwd * 1.0, Color(0.60, 0.84, 0.98), 1.4)
			hands = [c0 + fwd * 7.0 - side * 13.0, grip]
	for k in range(2):
		var s := -1.0 if k == 0 else 1.0
		var from := c0 + fwd * 2.4 + side * s * 8.2
		HumanLook._draw_arm(b, from, from.lerp(hands[k], 0.48) + side * s * 2.4, hands[k], 4.4, dress["shirt"], skin,
			0.80 if bool(dress["coat"]) else 0.12)
