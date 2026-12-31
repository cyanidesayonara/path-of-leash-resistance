extends Node2D

# The First Walk's tetherball, shown before it is asked for: two chalk ghosts
# of the pair wind up, whirl and fly, over and over, round the very post
# (PoLR 2's docs/specs/first-walk.md). What they do was recorded from the game
# (tools/whirl_ghost_record.gd into whirl_demo.gd) and they are drawn by the
# pair's own scripts, so they cannot show what the game does not do. They
# never tick, touch or are touched. They make way as soon as she has the leash
# on the post herself, and come back if she has given it up.

const Demo := preload("res://world/whirl_demo.gd")
const INK := preload("res://world/whirl_ghost.gdshader")
const Dog := preload("res://entities/dog.gd")
const Human := preload("res://entities/human.gd")

const Z := 6                    # over the leash, under everyone who walks
const WAIT_S := 0.8             # the card is up this long before they start
const GAP_S := 0.7              # between one showing and the next
const FADE_S := 0.35
const BACK_S := 3.0             # off the post this long, she is shown again
const DOG_GAIT := 0.055         # radians of her walk a pixel
const ROPE_W := 4.0

var main: Node2D
var dog: Node2D
var human: Node2D
var t := -WAIT_S
var lit := 0.0
var away := 0.0
var gone := false
var _rope := PackedVector2Array()


func setup(m: Node2D, at: Vector2) -> void:
	main = m
	name = "WhirlGhost"
	position = at
	z_index = Z
	var mat := ShaderMaterial.new()
	mat.shader = INK
	material = mat
	dog = Dog.new()
	dog.preview_mode = true
	human = Human.new()
	human.main = m
	for n: CharacterBody2D in [dog, human]:
		add_child(n)
		n.set_process(false)
		n.collision_layer = 0
		n.collision_mask = 0
		n.use_parent_material = true
		n.z_index = 0
	_pose(0.0, 0.0)


static func length_s() -> float:
	return float(Demo.DATA.size() / Demo.ROW - 1) / Demo.FPS


# Called by the tutorial's tick, so a paused walk stops them too.
func play(delta: float, busy: bool) -> void:
	away = 0.0 if busy else away + delta
	gone = busy or (gone and away < BACK_S)
	var here := not gone
	if not here and lit <= 0.0:
		t = -0.01
		visible = false
		return
	t += delta
	var end := length_s()
	if t > end + GAP_S:
		t = 0.0
		human.hgait = 0.0
		dog.gait = 0.0
	var on := here and t >= 0.0 and t < end - FADE_S
	lit = move_toward(lit, 1.0 if on else 0.0, delta / FADE_S)
	visible = lit > 0.0
	material.set_shader_parameter("show", lit)
	_pose(clampf(t, 0.0, end), delta)


func _at(i: int, k: int) -> float:
	return Demo.DATA[i * Demo.ROW + k]


func _pose(at: float, delta: float) -> void:
	var f := at * Demo.FPS
	var i := mini(int(f), Demo.DATA.size() / Demo.ROW - 2)
	var u := f - float(i)
	var v2 := func(k: int) -> Vector2:
		return Vector2(lerpf(_at(i, k), _at(i + 1, k), u), lerpf(_at(i, k + 1), _at(i + 1, k + 1), u))
	dog.position = v2.call(0)
	dog.velocity = v2.call(2)
	dog.facing = Vector2.from_angle(lerp_angle(_at(i, 4), _at(i + 1, 4), u))
	dog.gait += dog.velocity.length() * delta * DOG_GAIT
	human.position = v2.call(5)
	human.velocity = v2.call(7)
	human.face_dir = Vector2.from_angle(lerp_angle(_at(i, 9), _at(i + 1, 9), u))
	human.state = int(_at(i, 10))
	human.state_t = 0.6
	human.rotation = 0.0
	human.whirl_omega = _at(i, 13)
	human.whirl_dir = _at(i, 14)
	human.super_whirl = _at(i, 15) > 0.5
	_rope.resize(Demo.ROPE)
	for k in range(Demo.ROPE):
		_rope[k] = v2.call(16 + k * 2)
	if human.state == human.HState.WHIRL:
		# round the post, not across it between two frames
		var a := lerpf(_at(i, 11), _at(i + 1, 11), u) if int(_at(i + 1, 10)) == human.HState.WHIRL else _at(i, 11) + _at(i, 13) * _at(i, 14) * u / Demo.FPS
		human.whirl_angle = a
		human.whirl_r = _at(i, 12)
		human.whirl_pole = global_position
		human.position = Vector2.from_angle(a) * human.whirl_r
		human.rotation = a + PI - human.WHIRL_HAND.angle()
		human.velocity = Vector2.from_angle(a + human.whirl_dir * PI * 0.5) * human.whirl_omega * human.whirl_r
		_rope[Demo.ROPE - 1] = human.position + human.WHIRL_HAND.rotated(human.rotation)
	elif human.super_whirl:
		human.super_angle += human.whirl_dir * human.SUPER_SPIN * delta
		human.leash_hand = Vector2.ZERO
	else:
		human.hgait += human.velocity.length() * delta * human.GAIT_PX
		human.leash_hand = (_rope[Demo.ROPE - 1] - human.position).limit_length(24.0)
	dog.queue_redraw()
	human.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# the few points kept of it, curved through
	var line := PackedVector2Array()
	for k in range(_rope.size() - 1):
		var a := _rope[k]
		var b := _rope[k + 1]
		var before := _rope[maxi(k - 1, 0)]
		var after := _rope[mini(k + 2, _rope.size() - 1)]
		for j in range(4):
			line.append(a.cubic_interpolate(b, before, after, float(j) / 4.0))
	line.append(_rope[_rope.size() - 1])
	draw_polyline(line, Color(0.95, 0.93, 0.85), ROPE_W)
