extends SceneTree
# Les Atraccions' queue mazes give way (the solid objects pass): running into
# a belt knocks the nearer stanchion over the way she was going, its belts
# drop, it stops being solid and the leash no longer wraps it. A belt she
# only stands beside stays up.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _solid(m: Node2D, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	return not m.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _run() -> void:
	var A: GDScript = load("res://systems/atraccions.gd")
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "atraccions"
	root.get_node("Sfx").muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for i in range(3):
		await physics_frame
	m._skip_title()
	# every queue post is one of main's poles
	for k in range(A.QUEUE_POSTS.size()):
		_check(A.queue_pole_index(m, k) >= 0, "queue post %d is a pole" % k)
	# the Canyon's first belt runs from post 0 to post 1, straight down x
	var a: Vector2 = A.QUEUE_POSTS[0]
	var z: Vector2 = A.QUEUE_POSTS[1]
	var mid := a.lerp(z, 0.5)
	# standing by it, still: nothing falls
	m.dog.global_position = mid + Vector2(30.0, 0.0)
	m.dog.velocity = Vector2.ZERO
	A._tick_queues(m)
	_check(not A.queue_post_down(m, 0) and not A.queue_post_down(m, 1), "a dog standing by a belt leaves it up")
	# running into it, nearer post 0: post 0 goes over, the way she ran
	var hit := a.lerp(z, 0.25)
	m.dog.global_position = hit + Vector2(8.0, 0.0)
	m.dog.velocity = Vector2(-220.0, 0.0)
	A._tick_queues(m)
	_check(A.queue_post_down(m, 0), "running into a belt topples the nearer stanchion")
	_check(not A.queue_post_down(m, 1), "and only that one")
	var i0: int = A.queue_pole_index(m, 0)
	var w: Dictionary = m.wrecked.get("pole_%d" % i0, {})
	_check(not w.is_empty() and (w["dir"] as Vector2).x < 0.0, "it falls the way she was going")
	await physics_frame
	_check(m.poles[i0].distance_to(a) > 10000.0, "the leash no longer wraps a fallen stanchion")
	_check(not m.leash.is_real_pole(a), "the rope no longer counts it as a pole")
	# it finishes falling on the way out, without a chase ticking it
	for f in range(30):
		await physics_frame
	_check(float(m.wrecked["pole_%d" % i0]["t"]) >= 1.0, "it finishes falling on the way out")
	# your human walking into another belt knocks a post over too
	var a2: Vector2 = A.QUEUE_POSTS[6]
	var z2: Vector2 = A.QUEUE_POSTS[7]
	m.human.global_position = a2.lerp(z2, 0.2) + Vector2(-10.0, 0.0)
	m.human.velocity = Vector2(120.0, 0.0)
	m.dog.velocity = Vector2.ZERO
	A._tick_queues(m)
	_check(A.queue_post_down(m, 6), "your human walking into a belt topples a stanchion too")
	# running straight into a stanchion knocks it over
	var s13: Vector2 = A.QUEUE_POSTS[13]
	m.human.velocity = Vector2.ZERO
	m.dog.global_position = s13 + Vector2(20.0, 0.0)
	m.dog.velocity = Vector2(-200.0, 0.0)
	A._tick_queues(m)
	_check(A.queue_post_down(m, 13), "running into a stanchion topples it")
	print("test_queue_topple: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
