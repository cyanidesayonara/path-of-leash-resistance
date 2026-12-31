extends SceneTree

# Your human holds the leash in one hand and the phone in the other
# (human.hold_leash): the rope ends in that hand, on the side the leash leaves
# from, whichever way they face, so it never runs out from under them. Off the
# leash the hand goes back to the phone.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "street"
	root.get_node("Sfx").muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	m.set_physics_process(false)
	var h: Node2D = m.human
	var l: Node2D = m.leash
	h.state = h.HState.WALK
	for face: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		h.face_dir = face
		h.drag_amt = 0.0
		for k in range(8):
			var way := Vector2.from_angle(TAU * float(k) / 8.0 + 0.2)
			var n: int = l.pts.size()
			for i in range(n):
				l.pts[i] = h.global_position + way * (18.0 + 13.0 * float(n - 1 - i))
			for f in range(60):
				h.hold_leash(l, 1.0 / 60.0)
			var hand: Vector2 = l.hand_offset
			var off := absf(hand.angle_to(way))
			# the phone is straight ahead and an arm goes only so far back
			_check(off <= maxf(h.LeashHand.FRONT, PI - h.LeashHand.BACK) + h.LeashHand.SWAP + 0.01,
				"facing %s, the leash going %.1f: the hand is on its side (%.2f off)" % [face, way.angle(), off])
			_check(absf(face.angle_to(hand)) >= h.LeashHand.FRONT - 0.01, "and clear of the phone")
	# yanked round to face the other way in one frame, the hand stays put
	h.face_dir = Vector2.UP
	for i in range(l.pts.size()):
		l.pts[i] = h.global_position + Vector2(-0.4, 1.0).normalized() * (18.0 + 13.0 * float(l.pts.size() - 1 - i))
	for f in range(60):
		h.hold_leash(l, 1.0 / 60.0)
	var held: Vector2 = l.hand_offset
	h.face_dir = Vector2.DOWN
	h.hold_leash(l, 1.0 / 60.0)
	_check(held.distance_to(l.hand_offset) < 8.0, "spun round, the hand does not jump across them (%.1f px)" % held.distance_to(l.hand_offset))
	_check(l._hand_pos().is_equal_approx(h.global_position + h.leash_hand), "the rope ends in the hand that is drawn")
	_check(h.hold_amt == 1.0, "that hand has the reel")
	l.detached = true
	for f in range(60):
		h.hold_leash(l, 1.0 / 60.0)
	_check(h.hold_amt == 0.0, "and goes back to the phone with the leash off")
	l.detached = false
	h.state = h.HState.WHIRL
	h.hold_leash(l, 1.0 / 60.0)
	_check(l.hand_offset == h.WHIRL_HAND, "a whirl holds it out toward the post")
	m.free()
	await process_frame
	print("test_leash_hand: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
