extends SceneTree

# Every moving walkway and escalator has solid sides and open ends: nobody
# walks through its balustrade, and everybody gets on and off at the ends
# (L'Estacio, Montjuic, Els Bunquers, Plaça d'Espanya; L'Aeroport and El
# Metro build theirs with their walls). Going home, your human walks beside
# a belt that runs the way out rather than against it.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _solid_at(m: Node2D, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	return not m.get_world_2d().direct_space_state.intersect_point(q, 4).is_empty()


func _runs(lv: String) -> Array:
	match lv:
		"station":
			return [load("res://world/level_build.gd").ESTACIO_WALKWAY]
		"montjuic":
			var M: GDScript = load("res://systems/montjuic.gd")
			return [Rect2(640.0 - M.ESC_W * 0.5, M.ESC_TOP, M.ESC_W, M.ESC_BOTTOM - M.ESC_TOP)]
		"carmel":
			return [load("res://systems/carmel.gd").ESCALATOR_ZONE]
		"espanya":
			var E: GDScript = load("res://systems/espanya.gd")
			return [E.ESCALATOR_L, E.ESCALATOR_R]
		"aeroport":
			return [load("res://systems/aeroport.gd").WALKWAY_RECT]
	return []


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.ask_tutorial = false
	game.quick_start = true
	for lv: String in ["station", "montjuic", "carmel", "espanya", "aeroport"]:
		game.level_id = lv
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for i in range(3):
			await physics_frame
		for run: Rect2 in _runs(lv):
			var mid := run.get_center().y
			var left := false
			var right := false
			for dx in range(-12, 13):
				left = left or _solid_at(m, Vector2(run.position.x + float(dx), mid))
				right = right or _solid_at(m, Vector2(run.end.x + float(dx), mid))
			_check(left and right, "%s: the run at x %.0f has a solid side on its left and right" % [lv, run.position.x])
			for ey: float in [run.position.y + 2.0, run.end.y - 2.0]:
				var open := true
				for fx in range(14, int(run.size.x) - 13, 4):
					open = open and not _solid_at(m, Vector2(run.position.x + float(fx), ey))
				_check(open, "%s: the run at x %.0f is open at y %.0f" % [lv, run.position.x, ey])
			_check(not _solid_at(m, Vector2(run.get_center().x - run.size.x * 0.25, mid)), "%s: the run is clear to ride" % lv)
		if lv in ["station", "montjuic", "carmel"]:
			m._enter_home()
			_check(m.owner_keepouts.has(m.conveyor_zone), "%s: going home, your human walks beside the belt" % lv)
		if lv == "aeroport":
			m._enter_home()
			_check(not m.owner_keepouts.has(load("res://systems/aeroport.gd").WALKWAY_RECT), "aeroport: its walkway stops for the chase, and stays a corridor home")
		m.queue_free()
		await process_frame
		await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_walkway_rails: OK")
		quit(0)
	else:
		quit(1)
