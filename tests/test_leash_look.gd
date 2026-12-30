extends SceneTree

# How the strap looks, over the same rope: a sharp fold in slack is drawn
# rounded and never into a post, what lies against a post stays put, the
# strap is plucked when she runs out of slack and not when it was tight already, and it
# takes the tangle's colour a little at a time.

const Leash := preload("res://entities/leash.gd")
const DT := 1.0 / 60.0

var checks := 0
var failures := 0
var dog: Node2D
var human: Node2D


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _rope(a: Vector2, b: Vector2, posts: Array[Vector2], length: float) -> Node2D:
	var l: Node2D = Leash.new()
	root.add_child(l)
	dog.global_position = a
	human.global_position = b
	l.setup(dog, human, posts, length, true)
	return l


func _turn(p: PackedVector2Array) -> float:
	var out := 0.0
	for i in range(1, p.size() - 1):
		var u := p[i] - p[i - 1]
		var v := p[i + 1] - p[i]
		if u.length() > 1.0 and v.length() > 1.0:
			out = maxf(out, absf(u.angle_to(v)))
	return out


func _run() -> void:
	dog = Node2D.new()
	human = Node2D.new()
	root.add_child(dog)
	root.add_child(human)

	# a lightning bolt beside a post
	var post := Vector2(0.0, 24.0)
	var l := _rope(Vector2(-150, 0), Vector2(150, 0), [post], 320.0)
	l.tick(DT)
	for i in range(8, 15):
		l.pts[i] = Vector2(-80.0 + 12.0 * float(i), -26.0 if i % 2 == 0 else 4.0)
	var hard: float = _turn(PackedVector2Array(l.pts))
	var soft: float = _turn(l.strap_path())
	_check(hard > 2.0 and soft < 1.1, "a fold is drawn round (%.2f to %.2f)" % [hard, soft])
	var near := INF
	for q: Vector2 in l.strap_path():
		near = minf(near, q.distance_to(post))
	_check(near > l.POLE_PAD - 1.0, "and not into the post (%.1f)" % near)
	_check(l.strap_path()[0] == l.pts[0] and l.strap_path()[-1] == l.pts[-1], "its ends stay in the collar and the hand")
	l._touch[10] = 0
	var path: PackedVector2Array = l.strap_path()
	_check(path[20] == l.pts[10], "a point against a post is drawn where it is")
	l.free()

	# run out of slack, and only then
	l = _rope(Vector2(-100, 0), Vector2(100, 0), [], 320.0)
	for k in range(60):
		l.tick(DT)
	_check(l.plucked == 0.0, "standing on a slack leash plucks nothing")
	while dog.global_position.x > -260.0:
		dog.global_position.x -= 260.0 * DT
		l.tick(DT)
	_check(l.plucked > 150.0, "running out of slack plucks it (%.0f)" % l.plucked)
	_check(absf(l._ring_at(0.5)) <= l.PLUCK_MAX * 1.4, "by a few pixels")
	l.plucked = 0.0
	for k in range(60):
		dog.global_position.x = -224.0 - 4.0 * float(k % 2)
		l.tick(DT)
	_check(l.plucked == 0.0, "worked back and forth at the end of it, it does not buzz")
	_check(absf(l._pluck * exp(-l.PLUCK_FADE * l._pluck_t)) < 0.05, "and the ring dies away")

	# the tangle's colour comes and goes
	l._ring(DT)
	l.dynamic_contacts = 1
	l._ring(DT)
	_check(l._snag > 0.0 and l._snag < 0.3, "a tangle warms the strap a little at a time")
	for k in range(20):
		l._ring(DT)
	_check(l._snag == 1.0, "all the way within a third of a second")
	l.free()
	dog.free()
	human.free()
	print("test_leash_look: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
