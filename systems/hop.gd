extends RefCounted
# THE HOP (docs/hop.md). One tap: she hops a short way the way she is going,
# over what a dog her size can clear, and lands where she meant to. Onto a
# ledge, it is the way up for a grind. Your human never hops: the rope is
# not lifted, so a cleared bollard still catches it.
#
# What is hoppable is marked on its body: `hop_class` meta, LOW (kerbs,
# trunks) or MEDIUM (bollards). Everything else stays solid to her in the
# air: a hop into a bench is cut short against it, as a run is.
#
# Static functions over main's state, like the other systems.
# rails.gd preloads level_build, which marks bodies with this: loaded, not
# preloaded, to keep the cycle out
const RAILS_PATH := "res://systems/rails.gd"

const LOW := 0
const MEDIUM := 1

const AIR_S := 0.34            # time off the ground, every dog alike
const REST := 0.25             # after landing, before the next
const BUFFER_S := 0.12         # input buffer so a tap just before landing still hops
const ZOOM_MULT := 1.3         # the zoomies carry her further, never higher
const AGILITY_PX := 5.0        # length each agility level adds
const TAUT_FROM := 0.5         # a hop away on a leash tauter than this...
const TAUT_KEEP := 0.35        # ...keeps as little as this at full taut
const STEP := 6.0              # the sweep's spacing along the hop
const MOUNT_REACH := 26.0      # how near a ledge's line a landing gets her up
const CATCH_FROM := 0.25        # how far into a hop a ledge under her catches it
const CATCH_REACH := 12.0      # ...and how near its line
const MIN_STANDING := 30.0     # slower than this, a hop goes where she faces

# [length in px, highest class she clears, lift in px]. Most dogs are not
# big leapers (Santtu, 2026-12-09): knee to waist height at most.
const REACH := {
	"tito": [55.0, LOW, 9.0],
	"mochi": [55.0, LOW, 9.0],
	"perla": [65.0, LOW, 11.0],
	"millie": [75.0, MEDIUM, 13.0],
	"bruna": [80.0, MEDIUM, 14.0],
	"pipa": [95.0, MEDIUM, 16.0],
	"duna": [95.0, MEDIUM, 16.0],
}


static func reach_of(dog_key: String) -> Array:
	return REACH.get(dog_key, REACH["millie"])


static func length_of(dog_key: String) -> float:
	return float(reach_of(dog_key)[0]) + float(Game.get_dog_stat(dog_key, "agility")) * AGILITY_PX


static func clears(dog_key: String, cls: int) -> bool:
	return cls >= 0 and cls <= int(reach_of(dog_key)[1])


static func mark(body: Node, cls: int) -> void:
	body.set_meta("hop_class", cls)


static func mark_ledge(body: Node) -> void:
	body.set_meta("hop_class", LOW)
	body.set_meta("hop_ledge", true)


static func is_ledge(body: Object) -> bool:
	return body != null and bool(body.get_meta("hop_ledge", false))


static func class_of(body: Object) -> int:
	if body == null or not body.has_meta("hop_class"):
		return -1
	return int(body.get_meta("hop_class"))


static func can_hop(m: Node2D) -> bool:
	var dog: CharacterBody2D = m.dog
	if dog.auto or dog.is_airborne() or float(m.hop_cd) > 0.0:
		return false
	if dog.planted or dog.is_tumbling() or dog.is_riding() or dog.swimming:
		return false
	if float(dog.squat_t) > 0.0 or float(dog.stone_t) > 0.0 or bool(dog.peeing):
		return false
	if m.grind.active or m.teeter.active or float(m.leap_t) > 0.0:
		return false
	return true


# Every frame, before the dog moves: a press starts a hop (buffered over BUFFER_S).
static func tick(m: Node2D, delta: float) -> void:
	m.hop_cd = maxf(0.0, float(m.hop_cd) - delta)
	m.hop_buf = maxf(0.0, float(m.hop_buf) - delta)
	# its own press edge: a tap hops once, a held button does not repeat, and
	# no physics frame can miss the press
	var down := Input.is_action_pressed("hop")
	var pressed := down and not bool(m.hop_held)
	m.hop_held = down
	if pressed:
		m.hop_buf = BUFFER_S
	if float(m.hop_buf) > 0.0 and can_hop(m):
		m.hop_buf = 0.0
		start(m)


# Every frame, after the dog has moved: a hop that just ended lands.
static func after_move(m: Node2D) -> void:
	var dog: CharacterBody2D = m.dog
	var air: bool = dog.is_airborne()
	# a ledge under her once she is past the top of the take-off: she comes
	# down on it rather than sailing over (a hop at a ledge means to get up)
	if air and dog.air_t < dog.air_dur * (1.0 - CATCH_FROM) and rail_under(m, CATCH_REACH) >= 0:
		dog.air_t = 0.0
		dog.hop = 0.0
		air = false
	if bool(m.hop_was_air) and not air:
		land(m)
	m.hop_was_air = air


static func start(m: Node2D) -> void:
	var dog: CharacterBody2D = m.dog
	var key := String(Game.dog)
	var v: Vector2 = dog.velocity
	var dir: Vector2 = v.normalized() if v.length() > MIN_STANDING else (dog.facing as Vector2).normalized()
	if dog.input_active:
		dir = (dog.input_dir as Vector2).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	var length := length_of(key)
	if Input.is_action_pressed("turbo") and float(dog.energy) > 0.0:
		length *= ZOOM_MULT
	length *= taut_keep(m, dir)
	var plan := sweep(m, dog.global_position, dir, length, key)
	var travel := float(plan["travel"])
	for b: Object in plan["over"]:
		dog.add_collision_exception_with(b)
	m.hop_over = plan["over"]
	dog.air_dur = AIR_S
	dog.air_t = AIR_S
	dog.air_vel = dir * (travel / AIR_S)
	dog.air_h = float(reach_of(key)[2])
	dog.facing = dir
	dog.hop_puff_t = 0.22
	m.hop_was_air = true
	m.hops = int(m.hops) + 1
	if bool(plan.get("too_tall", false)) and travel < length * 0.6:
		Sfx.play("bump", 1.35, -14.0)
	else:
		Sfx.play("fling", 1.35, -12.0)


# How much of a hop's length a taut leash leaves her: a hop away from your
# human at the end of the rope is pulled up short; toward them, never.
static func taut_keep(m: Node2D, dir: Vector2) -> float:
	var lsh: Node2D = m.leash
	var to_human: Vector2 = (m.human.global_position as Vector2) - (m.dog.global_position as Vector2)
	if to_human.dot(dir) >= 0.0:
		return 1.0
	var taut: float = lsh.taut_amount(lsh.used_length() / maxf(float(lsh.rest_len), 1.0))
	if taut <= TAUT_FROM:
		return 1.0
	return lerpf(1.0, TAUT_KEEP, (taut - TAUT_FROM) / (1.0 - TAUT_FROM))


# Where a hop from `from` along `dir` ends and what she passes over: swept in
# STEPs, a circle her size at each. Something she clears is passed over only
# if she comes out the far side of it; one she cannot clear, or would land
# inside, ends the hop at the last clear point before it. {travel, over}
static func sweep(m: Node2D, from: Vector2, dir: Vector2, length: float, key: String) -> Dictionary:
	var dog: CharacterBody2D = m.dog
	var space := dog.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = dog.collision_radius() * 0.9
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = dog.collision_mask
	q.exclude = [dog.get_rid()]
	var last_clear := 0.0
	var entered := {}
	var over: Array = []
	var too_tall := false
	var s := 0.0
	var travel := length
	while s <= length + 0.01:
		q.transform = Transform2D(0.0, from + dir * s)
		var inside := false
		var blocked := false
		for hit: Dictionary in space.intersect_shape(q, 16):
			var body: Object = hit["collider"]
			var cls := class_of(body)
			if clears(key, cls):
				if is_ledge(body):
					# A ledge is hoppable AND landable (to mount and grind):
					# pass over its collider without cutting the hop short.
					if not over.has(body):
						over.append(body)
				else:
					inside = true
					if not entered.has(body):
						entered[body] = s
			else:
				if cls >= 0:
					too_tall = true
				blocked = true
		if blocked:
			# a run stops against it, and so does a hop: but never inside
			# something she was clearing
			travel = last_clear if inside else length
			break
		if not inside:
			last_clear = s
			for b: Object in entered:
				if not over.has(b):
					over.append(b)
		s += STEP
	if s > length + 0.01 and last_clear < length - STEP:
		travel = last_clear
	# only what she came out the far side of within the travel (ledges are
	# always kept so she can hop onto them and mount the rail)
	var kept: Array = []
	for b: Object in over:
		if is_ledge(b) or float(entered[b]) < travel:
			kept.append(b)
	return {"travel": travel, "over": kept, "too_tall": too_tall}


static func land(m: Node2D) -> void:
	var dog: CharacterBody2D = m.dog
	for b: Object in m.hop_over:
		if is_instance_valid(b):
			dog.remove_collision_exception_with(b)
	m.hop_over = []
	m.hop_cd = REST
	dog.hop_puff_t = 0.22
	Sfx.play("grunt", 1.9, -18.0)
	mount_rail(m)


# A landing on a grindable's line puts her up on it, whichever way she came:
# she rides the way the hop carried her along it, at least the ride's minimum.
static func mount_rail(m: Node2D) -> void:
	var dog: CharacterBody2D = m.dog
	var best := rail_under(m, MOUNT_REACH)
	if best < 0:
		return
	var nb: Dictionary = load(RAILS_PATH).nearest(m.rails[best], dog.global_position)
	var rdir: Vector2 = nb["dir"]
	var along: float = (dog.air_vel as Vector2).dot(rdir)
	if absf(along) < 1.0:
		# square on to it: ride toward its far end
		along = 1.0 if float(nb["s"]) < float(nb["len"]) * 0.5 else -1.0
	var speed := maxf(absf(along), float(m.GRIND_SPEED) * 1.25)
	dog.global_position = nb["q"]
	dog.velocity = rdir * signf(along) * speed
	m.start_grind(best)


# The nearest grindable whose line passes within `reach` of her, away from
# its ends, or -1.
static func rail_under(m: Node2D, reach: float) -> int:
	if m.rails.is_empty() or m.grind.active or float(m.grind_cd) > 0.0:
		return -1
	var rails_gd: GDScript = load(RAILS_PATH)
	var p: Vector2 = m.dog.global_position
	var best := -1
	var best_d := reach
	for i in range(m.rails.size()):
		var n: Dictionary = rails_gd.nearest(m.rails[i], p)
		if float(n["d"]) <= best_d and float(n["s"]) > 4.0 and float(n["s"]) < float(n["len"]) - 4.0:
			best = i
			best_d = float(n["d"])
	return best
