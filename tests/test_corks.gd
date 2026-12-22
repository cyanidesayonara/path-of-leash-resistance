extends SceneTree

# No round post stands just far enough from the side of a walk for your human
# to jam in the gap (LevelBuild.ease_corks): they are 30 px wide, and posts 40
# px in left exactly 30. Seen on Els Lleons' quay, where they stood in one for
# the whole of the last stand.

const WALKS: Array[String] = ["port", "barri", "llucia", "partit", "girona", "blai"]
# the quay's post that jammed them, walked past with 15.5 px to the side
const QUAY_GAP := Vector2(366.0, -4000.0)

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	var LB: GDScript = load("res://world/level_build.gd")
	game.persist = false
	game._reset_persisted_state()
	game.quick_start = true
	root.get_node("Sfx").muted = true
	for id: String in WALKS:
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		var posts := 0
		var corks := 0
		for b: Node in m.get_children():
			if not (b is StaticBody2D) or (b as StaticBody2D).collision_layer & 1 == 0:
				continue
			for cs: Node in b.get_children():
				if cs is CollisionShape2D and cs.shape is CircleShape2D:
					posts += 1
					if LB.cork_gap(m, cs.global_position, cs.shape.radius) < INF:
						corks += 1
		_check(posts > 0 and corks == 0, "%s: %d of %d posts jam your human" % [id, corks, posts])
		if id == "port":
			m.frozen = true
			for a: Node in m.get_tree().get_nodes_in_group("pairs"):
				a.queue_free()
			await physics_frame
			m.human.global_position = QUAY_GAP
			m.human.move_and_collide(Vector2(0.0, -100.0))
			_check(m.human.global_position.y < -4095.0, "port: they walk through beside the post (stopped at %.0f)" % m.human.global_position.y)
		m.queue_free()
		await process_frame
		await process_frame
	print("test_corks: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
