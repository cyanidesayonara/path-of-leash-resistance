extends Node2D

const Clay := preload("res://entities/clay.gd")
const CritterArt := preload("res://entities/critter_art.gd")

# A pigeon. Waddles around minding its own business until someone gets
# close, then the whole flock scatters. Pure distraction; scattering a
# flock is its own reward. At El Mosaic it is a monk parakeet instead,
# feeding under the palms: green, loud, and off over the terrace wall.

var main: Node2D
var dog: Node2D
var human: Node2D
var flying := false
var gull := false
var parakeet := false
var wall_side := 0.0           # a parakeet flies off over this side's wall
var fly_dir := Vector2.UP
var wander_t := 0.0
var seed_o := 0.0
var wary := 70.0               # takes off when someone comes this close (PigeonGame sets it)


func setup(m: Node2D, d: Node2D, h: Node2D, is_gull: bool = false) -> void:
	add_to_group("pigeons")
	main = m
	dog = d
	human = h
	gull = is_gull
	seed_o = randf() * 10.0


func make_parakeet(side: float) -> void:
	parakeet = true
	wall_side = side


# how far past the view a bird still redraws: its spread wings, shadow and a
# step of flight
const VIEW_MARGIN := 40.0


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	if flying:
		position += fly_dir * 430.0 * delta
		if absf(global_position.y - float(main.cam.position.y)) > 700.0:
			queue_free()
	else:
		wander_t -= delta
		if wander_t <= 0.0:
			wander_t = randf_range(0.5, 1.4)
			position += Vector2(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0))
		var threat := minf(
			global_position.distance_to(dog.global_position),
			global_position.distance_to(human.global_position))
		if threat < wary:
			scare()
		elif _chased():
			scare()
			# off ahead of it and out to the sides, not back over it
			fly_dir = Vector2(randf_range(-1.0, 1.0), 0.7).normalized()
		else:
			# traffic scatters pigeons too
			for b in main.riders_cache:
				if global_position.distance_to(b.global_position) < 90.0:
					scare()
					break
	if Engine.get_physics_frames() % 2 == 0 and Clay.in_view(self, main, Rect2(global_position, Vector2.ZERO), VIEW_MARGIN):
		Redraw.later(self)


# whatever is coming down the walk behind the pair puts them up too: a flock
# stood on the river as it came over them
const CHASED_AHEAD := 190.0


func _chased() -> bool:
	var th: Node2D = main.get("chase_sweeper")
	return th != null and is_instance_valid(th) and global_position.y < th.global_position.y + CHASED_AHEAD \
		and global_position.y > th.global_position.y - 120.0


func scare() -> void:
	if flying:
		return
	flying = true
	if gull and main != null and "port_gulls_startled" in main:
		main.port_gulls_startled += 1
	# El Raval's goal counts the ones she put up, not the ones El Gat did: out
	# to her bark's reach, and his roars leave the flocks short of him alone
	if main != null and main.lvl == "raval" and global_position.distance_to(dog.global_position) < 200.0:
		main.raval_pigeons_scattered += 1
	fly_dir = (global_position - dog.global_position).normalized().rotated(randf_range(-0.5, 0.5))
	if parakeet:
		# up into the palms over the wall, all shouting about it
		fly_dir = Vector2(wall_side, randf_range(-0.9, -0.2)).normalized()
		main.parakeet_squawk(global_position)


func _draw() -> void:
	if Clay.offscreen(self, main):
		return
	var t := AnimClock.msec() / 1000.0
	var fwd := fly_dir.normalized() if flying else Vector2.from_angle(seed_o * 2.3)
	var kind := "gull" if gull else ("parakeet" if parakeet else "pigeon")
	var s: float = CritterArt.BIRDS[kind].s
	var b := ShapeBatch.new(self)
	b.lod = true
	if flying:
		# wings spread wide from above, beating; the shadow left far below
		Clay.ground_shadow(b, Vector2.ZERO, 7.0 * s, 3.4 * s, 16.0, 0.16)
		CritterArt.bird_flying(b, kind, Vector2.ZERO, fwd, sin(t * 24.0 + seed_o))
	else:
		Clay.ground_shadow(b, Vector2.ZERO, 6.4 * s, 4.0 * s, 2.0, 0.24)
		# the head nods forward as it walks
		CritterArt.bird_stood(b, kind, Vector2.ZERO, fwd, t * 7.0 + seed_o, maxf(0.0, sin(t * 7.0 + seed_o)) * 1.3)
	b.flush()
