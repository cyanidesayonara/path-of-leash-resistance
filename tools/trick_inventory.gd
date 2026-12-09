extends SceneTree

# Trick inventory: builds every walk and prints, one line each, where its
# tricks can happen - ledges to grind (and their length), swingable posts on
# the path, water edges and open holes (the brink), bollards to hop - and how
# many of each lie on the way out (before the gate). For the trick review
# (docs/BACKLOG.md 1.83 item 6), to see which walks give a combo room to grow.
#
#   godot --headless --path . --script res://tools/trick_inventory.gd

const ON_PATH_PAD := 40.0       # a post this far outside the path still swings


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	print("walk          ledges(px)   posts  water  holes  bollards  spots/1000px")
	var totals := {"walks": 0, "no_ledge": 0}
	for lv: String in Array(game.LEVELS):
		game.level_id = lv
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		var gate: float = m.GATE_Y
		var ledge_len := 0.0
		for r: Dictionary in m.rails:
			var pts: PackedVector2Array = r["pts"]
			for i in range(1, pts.size()):
				ledge_len += pts[i].distance_to(pts[i - 1])
		var posts := 0
		for p: Vector2 in m.poles:
			if p.y < gate or p.y > 200.0:
				continue
			if not m.leash.is_real_pole(p):
				continue
			var e: Vector2 = m.walk_edges(p.y)
			if p.x > e.x - ON_PATH_PAD and p.x < e.y + ON_PATH_PAD:
				posts += 1
		var holes: int = (m.manholes as Array).size() + (m.cellars as Array).size()
		var water: int = (m.water as Array).size()
		var bollards := 0
		for k: String in m.blocker_bodies:
			if k.begins_with("hydrant_"):
				bollards += 1
		var spots: int = (m.rails as Array).size() + posts + water + holes + bollards
		var per := float(spots) / maxf(absf(gate) / 1000.0, 0.1)
		print("%-12s  %2d (%5.0f)  %5d  %5d  %5d  %8d  %6.1f" % [lv, (m.rails as Array).size(), ledge_len,
			posts, water, holes, bollards, per])
		totals["walks"] += 1
		if (m.rails as Array).is_empty():
			totals["no_ledge"] += 1
		m.free()
		await process_frame
	print("%d walks, %d with no ledge" % [totals["walks"], totals["no_ledge"]])
	quit()
