extends SceneTree
# POST AUDIT: every lamppost and tree standing where nobody would put one.
# For each walk (or the ones named) it lists the posts that are in the water,
# on a bike lane, inside another solid thing, on a bench, or grown into the
# next tree. tests/test_post_places.gd holds the walks to `faults` being empty.
#   godot --headless --path . --script res://tools/post_audit.gd -- [LEVEL...]

const TREE_GAP := 46.0        # trunk to trunk: closer and two crowns read as one blob
const LAMP_GAP := 40.0        # a lamp's lanterns clear of whatever is beside it
const BENCH_CLEAR := Vector2(34.0, 22.0)


static func faults(m: Node2D) -> PackedStringArray:
	var out := PackedStringArray()
	var posts: Array = []                      # [at, is it a lamp, trunk radius]
	for i in range(m.deco_pole_count):
		if m.pole_tree(i) != m.TREE_NONE:
			posts.append([m.poles[i], false])
		elif m.is_lamppost(i):
			posts.append([m.poles[i], true])
	for t: Vector2 in m.trees:
		var twin := false
		for q: Array in posts:
			twin = twin or (q[0] as Vector2).distance_to(t) < 0.5
		if not twin and m.lvl != "scrap":      # the yard's grove is drums and tyres
			posts.append([t, false])
	var space: PhysicsDirectSpaceState2D = m.get_world_2d().direct_space_state
	for i in range(posts.size()):
		var p: Vector2 = posts[i][0]
		var lamp: bool = posts[i][1]
		var what := "%s: %s at (%.0f, %.0f)" % [m.lvl, "lamp" if lamp else "tree", p.x, p.y]
		if m.surface_at(p) == 4:
			out.append(what + " is in the water")
		if m.lvl == "street" and p.y > m.GATE_Y and p.x > m.BLANE_L - 12.0 and p.x < m.BLANE_R + 12.0:
			out.append(what + " is on the bike lane")
		for j in range(i + 1, posts.size()):
			var q: Vector2 = posts[j][0]
			var gap := LAMP_GAP if lamp or bool(posts[j][1]) else TREE_GAP
			if p.distance_to(q) < gap:
				out.append(what + " is %.0f px from the post at (%.0f, %.0f)" % [p.distance_to(q), q.x, q.y])
		for b: Vector2 in m.benches:
			var d := (p - b).abs()
			if minf(d.x, d.y) < BENCH_CLEAR.y and maxf(d.x, d.y) < BENCH_CLEAR.x:
				out.append(what + " stands on the bench at (%.0f, %.0f)" % [b.x, b.y])
		var ask := PhysicsShapeQueryParameters2D.new()
		var c := CircleShape2D.new()
		c.radius = 7.0
		ask.shape = c
		ask.transform = Transform2D(0.0, p)
		ask.collision_mask = 1
		for hit: Dictionary in space.intersect_shape(ask, 16):
			var body: Node2D = hit.collider
			if not body is StaticBody2D:
				continue
			var owner_id: int = body.shape_find_owner(int(hit.shape))
			var at: Vector2 = body.global_transform * (body.shape_owner_get_transform(owner_id).origin)
			var shape: Shape2D = body.shape_owner_get_shape(owner_id, 0)
			if at.distance_to(p) < 3.0 and shape is CircleShape2D:
				continue                        # its own trunk
			if shape is RectangleShape2D and (shape as RectangleShape2D).size.y > 600.0:
				continue                        # the world's side walls, out in its verge
			var size := str((shape as RectangleShape2D).size) if shape is RectangleShape2D else shape.get_class()
			out.append(what + " stands in a solid (%s, middle %.0f, %.0f, %s)" % [body.name, at.x, at.y, size])
	return out


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var levels: Array = Array(OS.get_cmdline_user_args())
	if levels.is_empty():
		levels = game.LEVELS
	for lv: String in levels:
		game.level_id = lv
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for k in range(3):
			await physics_frame
		for f: String in faults(m):
			print(f)
		m.free()
		await process_frame
	quit(0)
