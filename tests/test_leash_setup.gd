extends SceneTree

const Leash = preload("res://entities/leash.gd")

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _check_rest(leash: Leash, length: float, what: String) -> void:
	var mn := INF
	var mx := 0.0
	var at_rest := true
	for i in range(Leash.N):
		at_rest = at_rest and leash.pts[i].is_finite() and leash.prev[i].is_equal_approx(leash.pts[i])
		if i < Leash.N - 1:
			var sl: float = leash.pts[i].distance_to(leash.pts[i + 1])
			mn = minf(mn, sl)
			mx = maxf(mx, sl)
	_check(at_rest, what + ": every point finite and at rest")
	_check(mx - mn < 0.01, what + ": segments all one length (%.3f..%.3f)" % [mn, mx])
	_check(absf(leash.used_length() - length) < length * 0.01,
			what + ": the rope is its own length (%.1f of %.1f)" % [leash.used_length(), length])


func _initialize() -> void:
	var leash := Leash.new()
	var dog := Node2D.new()
	var human := Node2D.new()
	root.add_child(leash)
	root.add_child(dog)
	root.add_child(human)

	dog.global_position = Vector2(20, 40)
	human.global_position = Vector2(260, -80)
	leash.setup(dog, human, [], 260.0)

	dog.global_position = Vector2(-75, 125)
	human.global_position = Vector2(85, 25)
	leash.setup(dog, human, [], 320.0)

	_check(leash.pts.size() == Leash.N,
			"repeated setup keeps %d current points (got %d)" % [Leash.N, leash.pts.size()])
	_check(leash.prev.size() == Leash.N,
			"repeated setup keeps %d previous points (got %d)" % [Leash.N, leash.prev.size()])

	# laid at rest: from the dog to the hand, every point finite and at rest
	# (prev == pts), every segment the same length, the rope its own length
	# when the gap is shorter than it, and straight when the gap takes it all
	var ends_ok: bool = leash.pts[0].is_equal_approx(dog.global_position + leash.dog_offset) \
			and leash.pts[Leash.N - 1].is_equal_approx(leash._hand_pos())
	_check(ends_ok, "setup lays the rope from her clip to his hand")
	_check_rest(leash, 320.0, "slack setup")

	dog.global_position = Vector2(0, 0)
	human.global_position = Vector2(0, -600)
	leash.resnap()
	var straight := true
	var a: Vector2 = leash.pts[0]
	var b: Vector2 = leash.pts[Leash.N - 1]
	for i in range(Leash.N):
		straight = straight and leash.pts[i].is_equal_approx(a.lerp(b, float(i) / (Leash.N - 1))) \
				and leash.prev[i].is_equal_approx(leash.pts[i])
	_check(straight, "a gap longer than the leash lays it straight, at rest")

	# a short gap: the slack bows out (an arc, or a U past a half circle's
	# worth), not a squeezed line
	dog.global_position = Vector2(100, 100)
	human.global_position = Vector2(120, 80)
	leash.resnap()
	_check_rest(leash, 320.0, "short-gap resnap")
	var off_line := 0.0
	a = leash.pts[0]
	b = leash.pts[Leash.N - 1]
	for i in range(Leash.N):
		off_line = maxf(off_line, absf((b - a).normalized().cross(leash.pts[i] - a)))
	_check(off_line > 30.0, "short-gap slack bows out in an arc (%.1f)" % off_line)
	# no poles near: it bows behind the pair (down the screen)
	var apex: Vector2 = leash.pts[Leash.N / 2]
	_check(apex.y > (a.y + b.y) * 0.5, "with no pole near, the slack lies behind the pair")
	# a pole where it lay: it bows the other way
	leash.poles = [apex]
	leash.resnap()
	apex = leash.pts[Leash.N / 2]
	_check(apex.y < (a.y + b.y) * 0.5, "the slack bows away from a pole beside it")
	# a post standing inside where the loop would lie: never laid round it,
	# or the rope starts wound on the post
	leash.poles = []
	leash.resnap()
	var inside := Vector2.ZERO
	for i in range(Leash.N):
		inside += leash.pts[i]
	inside /= float(Leash.N)
	leash.poles = [inside]
	leash.resnap()
	_check(not Geometry2D.is_point_in_polygon(inside, PackedVector2Array(leash.pts)),
			"the slack is never laid in a loop round a post")
	# posts on both sides: never laid through one, so it lays straight
	leash.poles = [Vector2(110, 160), Vector2(110, 20)]
	leash.resnap()
	var through := false
	for i in range(Leash.N):
		for q: Vector2 in leash.poles:
			through = through or leash.pts[i].distance_to(q) < Leash.POLE_PAD
	_check(not through, "a rope boxed in by posts is not laid through one")
	leash.poles = []

	# much more slack than a half circle across the gap: a U trailing off to
	# one side of the gap, never a ring round the pair
	dog.global_position = Vector2(0, 0)
	human.global_position = Vector2(30, -40)
	leash.resnap()
	_check_rest(leash, 320.0, "long-slack resnap")
	a = leash.pts[0]
	b = leash.pts[Leash.N - 1]
	var nrm := (b - a).orthogonal().normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	var one_side := true
	var far := 0.0
	for i in range(Leash.N):
		var d := (leash.pts[i] - a).dot(nrm)
		one_side = one_side and d > -1.0
		far = maxf(far, d)
	_check(one_side, "long slack lies all on one side of the gap, not round the pair")
	_check(far > 100.0, "long slack trails well off behind the pair (%.1f)" % far)
	# a little slack: one shallow arc
	human.global_position = Vector2(250, -100)
	leash.resnap()
	_check_rest(leash, 320.0, "little-slack resnap")
	a = leash.pts[0]
	b = leash.pts[Leash.N - 1]
	var c := (a + b) * 0.5
	# its middle a modest way off the chord: not a ring, not a U
	var m: Vector2 = leash.pts[Leash.N / 2]
	var mid_off := m.distance_to(c)
	_check(mid_off > 10.0 and mid_off < 120.0, "a little slack bows gently (%.1f)" % mid_off)

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_leash_setup: OK")
		quit(0)
	else:
		quit(1)
