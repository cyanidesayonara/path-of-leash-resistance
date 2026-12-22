extends Node2D

const Clay := preload("res://entities/clay.gd")
const CritterArt := preload("res://entities/critter_art.gd")

# A duck family member crossing the path in a line: mother in front,
# ducklings behind. A moving no-go zone - disturbing them is quest
# failure material, not points. They hop away flustered and regroup.

var main: Node2D
var dog: Node2D
var vel := Vector2.ZERO
var leader := false
var flustered := false
var noted := false
var bob_seed := 0.0


func setup(m: Node2D, d: Node2D, direction: float, is_leader: bool) -> void:
	add_to_group("ducklings")
	main = m
	dog = d
	vel = Vector2(direction * 42.0, 0)
	leader = is_leader
	bob_seed = randf() * 10.0


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	# ducks fear everything with legs or wheels, as is wise
	var threat_pos: Vector2 = dog.global_position
	var dd: float = global_position.distance_to(dog.global_position)
	var hd: float = global_position.distance_to(main.human.global_position)
	if hd < dd:
		dd = hd
		threat_pos = main.human.global_position
	for b in main.riders_cache:
		var bd: float = global_position.distance_to(b.global_position)
		if bd < dd:
			dd = bd
			threat_pos = b.global_position
	if dd < 36.0 and not flustered:
		flustered = true
		if not noted:
			noted = true
			main.on_duck_disturbed(global_position)
	if flustered:
		position += (global_position - threat_pos).normalized() * 130.0 * delta
		if dd > 75.0:
			flustered = false
	else:
		position += vel * delta
		position.y += sin(float(main.elapsed) * 8.0 + bob_seed) * 6.0 * delta
	if position.x < 240.0 or position.x > 1040.0:
		queue_free()
	if Engine.get_physics_frames() % 2 == 0:
		Redraw.later(self)


func _draw() -> void:
	if Clay.offscreen(self, main):
		return
	var t := AnimClock.msec() / 1000.0
	var fwd := Vector2(signf(vel.x) if vel.x != 0.0 else 1.0, 0.0)
	if flustered and dog != null:
		var away := global_position - dog.global_position
		if away.length() > 0.5:
			fwd = away.normalized()
	# the waddle: a rock from side to side, quicker when flustered
	fwd = fwd.rotated(sin(t * (16.0 if flustered else 8.0) + bob_seed) * 0.12)
	var step := t * (16.0 if flustered else 8.0) + bob_seed
	var b := ShapeBatch.new(self)
	b.lod = true
	if leader:
		Clay.ground_shadow(b, Vector2.ZERO, 10.0, 6.6, 3.0, 0.26)
		CritterArt.hen(b, Vector2.ZERO, fwd, step)
	else:
		Clay.ground_shadow(b, Vector2.ZERO, 6.0, 4.2, 2.0, 0.24)
		CritterArt.duckling(b, Vector2.ZERO, fwd, step)
	b.flush()
