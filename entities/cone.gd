extends Node2D

const JunkArt := preload("res://entities/junk_art.gd")
const Solids := preload("res://systems/solids.gd")

# Loose junk that exists to be kicked. Dog, human, riders and the other dog
# walkers all send it
# skittering; it spins, slides and settles wherever physics leaves it,
# because nobody in history has ever put a cone back.
#
# One script, several KINDS, because the fun is in the variety of heft: a
# drink can rattles away twice as far as a cone, a rubbish sack barely
# shifts and kills your momentum, a lost ball fairly flies. Same physics,
# different mass and friction, and each one drawn (entities/junk_art.gd) so you
# can tell at a glance how heavy it is going to feel.

var main: Node2D
var dog: Node2D
var human: Node2D
var vel := Vector2.ZERO
# further than this from the camera, a resting cone or piece of junk skips its
# checks; must stay above bike.gd's 1150px cull plus the largest hit radius
const SLEEP_DIST := 1250.0
var spin := 0.0
var kind := "cone"
var art := "cone"               # which drawing of its kind (entities/junk_art.gd)
# the chase sweeper's brooms: how often they have reached this (flung the
# first time, swallowed the next), and how long a fling can still knock the
# dog over
var swept := 0
var flung_t := 0.0
const FLUNG_KNOCK_SPEED := 160.0

# Per-kind feel. kick: how much of the speed it is met at it leaves with; top:
# the most it can leave with, whatever hit it; drag: how fast it slows; r: how
# big it is. Everything has weight: a ball used to leave half as fast again as
# she ran and rolled for several screens (tests/test_kick_weight.gd).
# slide: its drag while the chase sweeper's brooms have it, which throw it
# hard (entities/sweeper.gd).
const KINDS := {
	"cone":   {"kick": 0.60, "top": 270.0, "drag": 430.0, "slide": 300.0, "r": 9.0},
	"can":    {"kick": 0.85, "top": 380.0, "drag": 360.0, "slide": 150.0, "r": 6.0},
	"bottle": {"kick": 0.75, "top": 340.0, "drag": 360.0, "slide": 200.0, "r": 7.0},
	"ball":   {"kick": 0.90, "top": 400.0, "drag": 240.0, "slide": 110.0, "r": 8.0},
	"sack":   {"kick": 0.30, "top": 130.0, "drag": 640.0, "slide": 620.0, "r": 13.0},
	"crate":  {"kick": 0.38, "top": 160.0, "drag": 560.0, "slide": 520.0, "r": 12.0},
	"wetfloor": {"kick": 0.62, "top": 280.0, "drag": 420.0, "slide": 280.0, "r": 10.0},
}
# whatever leans on it shoves it clear at this speed at least, so it is never
# left standing inside somebody
const NUDGE := 45.0
# a knock softer than this is a nudge, and makes no clatter
const CLATTER := 60.0


func setup(m: Node2D, d: Node2D, h: Node2D, knd := "cone") -> void:
	add_to_group("cones")
	main = m
	dog = d
	human = h
	kind = knd if KINDS.has(knd) else "cone"
	rotation = randf() * TAU
	# whose drink it was, from where it lies: the walk's random sequence is
	# not to change with its colours
	art = kind
	if kind == "can":
		art = ["can", "can_gold", "can", "can_blue"][int(absf(position.x * 0.7 + position.y * 1.3)) % 4]


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	# At rest and far off-camera, nothing can reach it: riders are freed
	# 1150px from the camera (bike.gd) and the dog and owner stay near it. So
	# skip the kick checks - a walk has around a hundred of these, and they
	# each tested the dog, the owner and every rider every frame.
	if vel.length_squared() <= 1.0 and absf(global_position.y - float(main.cam.position.y)) > SLEEP_DIST:
		return
	var k: Dictionary = KINDS[kind]
	var hit_r: float = float(k.r) + 15.0
	if flung_t > 0.0:
		flung_t -= delta
		if vel.length() > FLUNG_KNOCK_SPEED and global_position.distance_to(dog.global_position) < hit_r:
			dog.knocked(vel.normalized(), "junk")
			vel *= 0.35
			flung_t = 0.0
	_kick_by(dog.global_position, dog.velocity, hit_r)
	_kick_by(human.global_position, human.sweep_vel(global_position), hit_r + 2.0 + human.sweep_reach())
	for b in main.riders_cache:
		_kick_by(b.global_position, b.vel, hit_r + 4.0)
	# the other dog walkers and their dogs shove it aside too, instead of
	# walking through it as if it were not there
	for pr in main.pairs_cache:
		if typeof(pr) == TYPE_OBJECT and not is_instance_valid(pr):
			continue
		var pv: Vector2 = pr.vel
		if is_instance_valid(pr.npc_owner):
			_kick_by(pr.npc_owner.global_position, pv, hit_r + 2.0)
		if is_instance_valid(pr.npc_dog):
			_kick_by(pr.npc_dog.global_position, pv, hit_r)
	if vel.length_squared() > 1.0:
		# off the walls and whatever else is solid, not up on the roofs
		var went := Solids.roll(main, global_position, global_position + vel * delta, vel, float(k.r) * 0.7)
		global_position = went[0]
		vel = went[1]
		vel = vel.move_toward(Vector2.ZERO, float(k.slide if swept > 0 else k.drag) * delta)
		rotation += spin * delta
		spin = move_toward(spin, 0.0, 6.0 * delta)
		# anything punted into a hole is gone, and it is glorious
		for m in main.manholes:
			if global_position.distance_to(m) < 16.0:
				main.float_text(global_position, I18n.t("w_plop_2"), Color(0.8, 0.85, 0.9))
				queue_free()
				return
		for c in main.cellars:
			if (c as Rect2).has_point(global_position):
				main.float_text(global_position, I18n.t("w_plop_2"), Color(0.8, 0.85, 0.9))
				queue_free()
				return
		if main.pond.size.x > 0.0 and (main.pond as Rect2).has_point(global_position):
			main.float_text(global_position, I18n.t("w_ploosh"), Color(0.6, 0.8, 1.0))
			queue_free()
			return
		Redraw.later(self)


func _kick_by(p: Vector2, v: Vector2, r: float) -> void:
	var d := global_position - p
	var l := d.length()
	if l < r and l > 0.001:
		var k: Dictionary = KINDS[kind]
		# only what is coming at it counts: brushed past, it is brushed aside,
		# and somebody standing by it does not send it off
		var n := d / l
		var out := clampf(v.dot(n) * float(k.kick), NUDGE, float(k.top))
		var gain := out - vel.dot(n)
		if gain <= 0.0:
			return
		vel += n * gain
		# it turns as fast as it goes, not on the spot
		var turn := randf_range(-1.0, 1.0)
		if gain > CLATTER:
			spin = turn * out * 0.03
		if gain > CLATTER and main.has_method("on_junk_kicked"):
			main.on_junk_kicked(global_position, kind)


func _draw() -> void:
	# The node turns as it is punted; the light does not. So the canvas is
	# turned back, and the thing drawn lying the way the node points.
	draw_set_transform(Vector2.ZERO, -rotation)
	var b := ShapeBatch.new(self)
	# a contact shadow, so it sits on the ground instead of floating. Heavier
	# things get a bigger, darker one.
	var k: Dictionary = KINDS[kind]
	var rr := float(k.r)
	var heft := clampf(620.0 / float(k.drag), 0.35, 1.5)
	main.contact_shadow(b, Vector2.ZERO, rr * 1.15, 3.0 + rr * 0.35, 0.14 + 0.10 * heft)
	JunkArt.draw(b, art, Vector2.ZERO, Vector2.from_angle(rotation))
	b.flush()
