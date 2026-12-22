extends Node2D

const Clay := preload("res://entities/clay.gd")
const CritterArt := preload("res://entities/critter_art.gd")
const TofuScript := preload("res://entities/tofu.gd")

# A critter: squirrel, rat, or (rarely) Tofu the cat. The temptation
# that tugs at the DOG (main.gd applies the pull; Tofu pulls hardest).
# Squirrels and rats are never catchable. Tofu and Millie are NOT
# enemies - Tofu simply keeps a respectful distance, allows the
# occasional boop, and relocates to a new hiding spot with dignity.

var main: Node2D
var dog: Node2D
var kind := "squirrel"  # "squirrel" | "rat" | "cat"
var state := 0  # 0 idle, 1 alert, 2 flee
var flee_dir := Vector2.UP
var hide_target := Vector2(INF, INF)
var hop_t := 0.0
var seed_o := 0.0
var chased := false


func setup(m: Node2D, d: Node2D, k: String = "squirrel") -> void:
	add_to_group("squirrels")
	main = m
	dog = d
	kind = k
	seed_o = randf() * 10.0


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	var dd: float = global_position.distance_to(dog.global_position)
	var alert_r := 220.0 if kind == "cat" else 150.0
	var flee_r := 40.0 if kind == "cat" else 95.0
	match state:
		0:
			hop_t -= delta
			if hop_t <= 0.0:
				hop_t = randf_range(0.8, 2.2)
				if kind != "cat":
					position += Vector2(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
			if dd < alert_r:
				state = 1
		1:
			if dd < flee_r:
				scare()
			elif dd > alert_r + 40.0:
				state = 0
			else:
				# traffic spooks critters too (cats merely disapprove)
				for b in main.riders_cache:
					if global_position.distance_to(b.global_position) < (35.0 if kind == "cat" else 60.0):
						scare()
						break
		2:
			var t: float = main.elapsed
			if kind == "cat" and hide_target.x < INF:
				# a spooked cat skitters and zigzags to a NEW hiding
				# spot, then resettles - cats relocate, they don't leave
				var to := hide_target - global_position
				if to.length() < 12.0:
					state = 0
					hop_t = randf_range(1.0, 2.2)
				else:
					position += to.normalized().rotated(sin(t * 14.0 + seed_o) * 0.6) * 430.0 * delta
			else:
				# zigzag escape, faster than any dog in a straight line
				var wiggle := 0.2 if kind == "cat" else 0.5
				var speed := 460.0 if kind == "cat" else 400.0
				position += flee_dir.rotated(sin(t * 9.0 + seed_o) * wiggle) * speed * delta
				if absf(global_position.y - float(main.cam.position.y)) > 800.0:
					queue_free()
	if not chased and dd < 26.0:
		chased = true
		main.on_critter_chase(global_position, kind)
		scare()
	if Engine.get_physics_frames() % 2 == 0:
		Redraw.later(self)


func scare() -> void:
	if state == 2:
		return
	state = 2
	flee_dir = (global_position - dog.global_position).normalized()
	# prefer escaping along the walk axis rather than into walls
	flee_dir = (flee_dir + Vector2(0, -1.2 if flee_dir.y < 0.0 else 1.2)).normalized()
	if kind == "cat":
		hide_target = main.nearest_cover(global_position, dog.global_position)


func _draw() -> void:
	var t := AnimClock.msec() / 1000.0
	if Clay.offscreen(self, main):
		return
	# which way it looks: its own way idle, at the dog when alert, away when
	# running (the cat at her new hiding spot)
	var face := Vector2.from_angle(seed_o * 2.7)
	if state == 1 and dog != null:
		var to := dog.global_position - global_position
		if to.length() > 0.5:
			face = to.normalized()
	elif state == 2:
		face = flee_dir
		if kind == "cat" and hide_target.x < INF:
			var to := hide_target - global_position
			if to.length() > 0.5:
				face = to.normalized()
	var b := ShapeBatch.new(self)
	var run := 1.0 if state == 2 else 0.0
	match kind:
		"rat":
			Clay.ground_shadow(b, Vector2.ZERO, 7.5, 4.6, 2.0, 0.24)
			CritterArt.rat(b, Vector2.ZERO, face, run, t * 5.0 + seed_o, t * 26.0)
		"cat":
			Clay.ground_shadow(b, Vector2.ZERO, 9.0, 6.0, 4.0, 0.24)
			TofuScript.draw_cat(b, Vector2.ZERO, face, TofuScript.TOFU_COAT, run, 0.0,
				sin(t * 2.0 + seed_o) * 0.45, state == 1, 1.1)
		_:
			var up := state == 1
			Clay.ground_shadow(b, Vector2.ZERO, 8.5, 5.6, 3.0, 0.26)
			CritterArt.squirrel(b, Vector2.ZERO, face, run, up,
				sin(t * (14.0 if up else 6.0) + seed_o) * (0.5 if up else 0.25), t * 24.0)
	b.flush()
