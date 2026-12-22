extends SceneTree
# CLIP AUDIT: do the leash and the solids agree? A walk keeps what is drawn,
# what bodies bump into (physics) and what the leash wraps (poles, rope_rects)
# in separate lists; where they differ a player sees the leash pass through a
# fountain or catch on nothing. For every walk (or --levels=a,b) it lists:
#   LEASH-THROUGH  a solid body inside the walk that the leash passes through
#   LEASH-SNAG     a leash obstacle standing where nothing is solid
#   godot --headless --path . --script res://tools/clip_audit.gd -- [--levels=a,b]
# What moves is watched by tools/walk_bot.gd (tools/clip_watch.gd).

const Watch := preload("res://tools/clip_watch.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var levels: Array = Array(game.LEVELS)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--levels="):
			levels = Array(a.substr(9).split(","))
	for lv: String in levels:
		game.level_id = lv
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for k in range(4):
			await physics_frame
		var out: Array[String] = through(m)
		out.append_array(snags(m))
		print("== %s: %d" % [lv, out.size()])
		for l in out:
			print("  " + l)
		m.queue_free()
		await process_frame
	quit(0)


# solid shapes with a sample point no leash obstacle reaches
static func through(m: Node2D) -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in Watch.solids(m):
		var r: Rect2 = s.rect
		var c := r.get_center()
		if minf(r.size.x, r.size.y) < 12.0 or maxf(r.size.x, r.size.y) > 460.0:
			continue
		var e: Vector2 = m.walk_edges(c.y)
		if c.x < e.x or c.x > e.y:
			continue
		var pts: Array[Vector2] = [c]
		var h := r.size * 0.5 - Vector2(9.0, 9.0)
		if h.x > 6.0:
			pts.append_array([c + Vector2(h.x, 0), c - Vector2(h.x, 0)])
		if h.y > 6.0:
			pts.append_array([c + Vector2(0, h.y), c - Vector2(0, h.y)])
		var miss := 0
		for p in pts:
			if not roped(m, p):
				miss += 1
		if miss > 0:
			out.append("LEASH-THROUGH %-26s at (%.0f, %.0f) size %.0fx%.0f  %d/%d open" % [s.name, c.x, c.y, r.size.x, r.size.y, miss, pts.size()])
	return out


static func roped(m: Node2D, p: Vector2) -> bool:
	for r: Rect2 in m.rope_rects:
		if r.grow(2.0).has_point(p):
			return true
	for i in range(m.poles.size()):
		var rr := float(m.rope_radii[i]) if i < m.rope_radii.size() else 12.0
		if p.distance_to(m.poles[i]) <= rr + 3.0:
			return true
	return false


static func snags(m: Node2D) -> Array[String]:
	var out: Array[String] = []
	var space: PhysicsDirectSpaceState2D = m.get_world_2d().direct_space_state
	for i in range(m.poles.size()):
		var p: Vector2 = m.poles[i]
		if not Watch.solid_at(space, p, 1 | 8):
			var rr := float(m.rope_radii[i]) if i < m.rope_radii.size() else 12.0
			out.append("LEASH-SNAG pole %d r%.0f at (%.0f, %.0f)" % [i, rr, p.x, p.y])
	return out
