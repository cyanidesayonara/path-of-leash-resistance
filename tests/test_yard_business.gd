extends SceneTree

# Her business off the leash: your human gets up from the bench, bags it,
# brings the bag back and bins it on the way home. And the goal "Get your
# business bagged" is ticked by the bagging, never by your human giving up on
# it: sat on the bench they never came, and letting it lie ticked the goal.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _goal(m: Node2D) -> int:
	for q: Dictionary in m.active_quests:
		if String(q.id) == "bag":
			return int(q.fn.call())
	return -1


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for lvl: String in ["barri", "park", "beach", "market"]:
		await _yard(game, lvl)
	print("test_yard_business: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)


# A post in the way, wherever it stands on the line and whatever its size: the
# way round it was planned for a body thinner than theirs, so they leaned on a
# yard tree and crawled along it, sometimes until they let it lie.
func _round_posts(m: Node2D) -> void:
	var h: Node = m.human
	m.set_physics_process(false)
	var start := Vector2(9000.0, 9000.0)
	for ang: float in [0.0, 0.6, PI * 0.5, 2.5, PI, 4.0, PI * 1.5, 5.5]:
		for rad: float in [7.0, 14.0, 22.0]:
			for off: float in [-24.0, -12.0, -5.0, 0.0, 5.0, 12.0, 24.0]:
				var way := Vector2.from_angle(ang)
				var post := StaticBody2D.new()
				var cs := CollisionShape2D.new()
				var ci := CircleShape2D.new()
				ci.radius = rad
				cs.shape = ci
				post.add_child(cs)
				post.position = start + way * 100.0 + way.orthogonal() * off
				m.add_child(post)
				h.global_position = start
				h.velocity = Vector2.ZERO
				h.state = h.HState.WALK
				await physics_frame
				h.fetch_poop(start + way * 220.0)
				var held := 0.0
				for k in range(400):
					h.tick(1.0 / 60.0)
					held = maxf(held, h.poop_stuck_t)
					if h.state != h.HState.GO_POOP:
						break
				_check(h.state == h.HState.BAG and held < 0.5,
					"round a post of %d, %d off the line at %.1f: held up %.2f s" % [rad, off, ang, held])
				post.free()


func _yard(game: Node, lvl: String) -> void:
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	await physics_frame
	var h: Node = m.human
	h.global_position = m.gate_bench
	m.dog.global_position = m.gate_bench + Vector2(60.0, -40.0)
	m._enter_freedom()
	_check(_goal(m) <= 0, lvl + ": not bagged before she has been")
	# three places round the yard, the bench between two of them and it
	var spots := [Vector2(260.0, -170.0), Vector2(-150.0, -230.0), Vector2(120.0, -60.0)]
	for i in range(spots.size()):
		m.business_bagged = false
		h.carrying_bag = false
		m.dog.global_position = m.gate_bench + spots[i]
		m._finish_business(true)
		m.dog.global_position = m.gate_bench + Vector2(200.0, 40.0)
		var was_sent := false
		for k in range(1200):
			await physics_frame
			if h.state == h.HState.GO_POOP:
				was_sent = true
				_check(_goal(m) <= 0, lvl + ": on the way is not bagged") if k % 60 == 0 else null
			if h.carrying_bag:
				break
		_check(was_sent, "%s %d: your human gets up for it" % [lvl, i])
		_check(h.carrying_bag and m.business_bagged, "%s %d: and bags it" % [lvl, i])
		_check(m.business_spot.x == INF, "%s %d: it is off the ground" % [lvl, i])
		if _goal(m) >= 0:
			_check(_goal(m) == 1, "%s %d: and the goal is met" % [lvl, i])
	# done right behind a tree, they go round it: they walked into the trunk
	# until they said "Forget it", and the goal was lost with it
	if lvl == "park":
		var tree := Vector2(INF, INF)
		for t: Vector2 in m.trees:
			if t.distance_to(m.gate_bench) < tree.distance_to(m.gate_bench) and t.distance_to(m.gate_bench) > 90.0:
				tree = t
		_check(tree.x < INF, "the park has a tree to go behind")
		h.global_position = m.gate_bench
		h.velocity = Vector2.ZERO
		h.carrying_bag = false
		m.dog.global_position = tree + (tree - m.gate_bench).normalized() * 34.0
		m._finish_business(true)
		m.dog.global_position = m.gate_bench + Vector2(200.0, 40.0)
		for k in range(1200):
			await physics_frame
			if h.carrying_bag:
				break
		_check(h.carrying_bag, "park: behind a tree it is bagged as well")
	# back on the bench, bag in hand, and no hunt for a bin through the fence
	for k in range(900):
		await physics_frame
		if h.global_position.distance_to(m.gate_bench) < 8.0:
			break
	_check(h.global_position.distance_to(m.gate_bench) < 8.0, lvl + ": back to the bench with it")
	_check(h.state == h.HState.WALK and h.carrying_bag and m.bag_pending, lvl + ": the bag waits for a bin")
	# homeward, past the gate, it goes in one
	m.phase = "home"
	h.unpark()
	h.global_position = Vector2(m.gate_bench.x, float(m.GATE_Y) + 120.0)
	m._bodily(1.0 / 60.0)
	_check(h.state == h.HState.GO_BIN, lvl + ": on the way home they look for a bin")
	# let lie, it is not bagged
	m.business_bagged = false
	m.on_poop_unreachable()
	_check(_goal(m) <= 0, lvl + ": given up on is not bagged")
	if lvl == "barri":
		await _round_posts(m)
	m.queue_free()
	await process_frame
