extends SceneTree
# Every lamppost and tree on every walk stands where one would: not in the
# water, on La Rambla's bike lane, on a bench, inside something solid or grown
# into the next one (tools/post_audit.gd). A lamp had stood on the bike lane
# where the promenade widens round the mosaic.

const Audit := preload("res://tools/post_audit.gd")

var _bad := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for lv: String in game.LEVELS:
		game.level_id = lv
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for k in range(3):
			await physics_frame
		for f: String in Audit.faults(m):
			_bad += 1
			push_error("FAIL " + f)
		if lv == "montjuic":
			# its pines had been lampposts and its lampposts trees
			var lamps := 0
			var pines := 0
			for i in range(m.deco_pole_count):
				lamps += int(m.is_lamppost(i))
				pines += int(m.pole_tree(i) == m.TREE_FOREST)
			if lamps < 10 or pines < 5 or lamps + pines != m.deco_pole_count:
				_bad += 1
				push_error("FAIL montjuic: %d lamps and %d pines of %d posts" % [lamps, pines, m.deco_pole_count])
		m.free()
		await process_frame
	print("post places: %s" % ("PASSED" if _bad == 0 else "%d FAILED" % _bad))
	quit(0 if _bad == 0 else 1)
