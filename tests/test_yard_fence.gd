extends SceneTree

# The off-leash area is hers from fence to fence: the walls stand on the
# fences as drawn (they stood 84 px inside them, so she ran into nothing), and
# its floor is drawn over the walk's edges, whose roofs and paving hid benches,
# posts and the ground itself on a third of the walks.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


# the wall down one side of the area, looked for at several depths: other
# things may stand on the way at one of them, not at all
func _reach(m: Node2D, dir: float) -> float:
	var r: Rect2 = m._freedom_rect()
	var best := 0.0
	for f: float in [0.12, 0.3, 0.42, 0.55, 0.68, 0.8, 0.9]:
		var y := r.position.y + r.size.y * f
		var from := Vector2(r.get_center().x + dir * 300.0, y)
		var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(dir * 700.0, 0.0), 1, [m.dog.get_rid(), m.human.get_rid()])
		var hit: Dictionary = m.get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			best = maxf(best, absf(hit["position"].x - r.get_center().x))
	return best


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for id: String in ["street", "park", "santpau", "sarria", "diagonal", "forum", "beach"]:
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		await physics_frame
		var half: float = m._freedom_rect().size.x * 0.5
		var east := _reach(m, 1.0)
		_check(absf(east - half) < 4.0, "%s: the east wall is on the fence (%.0f of %.0f)" % [id, east, half])
		if id != "beach":
			var west := _reach(m, -1.0)
			_check(absf(west - half) < 4.0, "%s: the west wall is on the fence (%.0f of %.0f)" % [id, west, half])
		_check(m.freedomlayer.z_index > m.edge_layer.z_index, "%s: the area's floor is over the walk's edges" % id)
		m.queue_free()
		await process_frame
	print("test_yard_fence: %d checks, %d failed" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
