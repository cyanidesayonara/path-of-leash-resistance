extends SceneTree
# Whoever crosses a walk for its event (the florist, the gardener with their
# wheelbarrow, the boars) goes in a straight line from START_POS to END_POS:
# nothing solid stands on that line and, on a built-up walk, it neither starts
# nor ends in a house. Half of them went through a stall, a car, the
# dare-giver or a wall.
#   godot --headless --path . --script res://tests/test_crossings.gd -- --share=1/3

# out of the undergrowth, up a side street, in off the sea and off the river bank
const FROM_BEYOND := ["boars", "oldtown", "llevant", "trail", "besos"]

var checks := 0
var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL: " + what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var share := [1, 1]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--share="):
			share = [int(a.substr(8).get_slice("/", 0)), int(a.substr(8).get_slice("/", 1))]
	var met := 0
	var i := 0
	for id: String in game.LEVELS:
		i += 1
		if i % int(share[1]) != int(share[0]) % int(share[1]):
			continue
		seed(hash(id))
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for k in range(2):
			await physics_frame
		met += _walk(id, m)
		m.free()
	_check(met >= 20 / int(share[1]), "the walks' crossers are there to be checked (%d)" % met)
	print("test_crossings: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _walk(id: String, m: Node2D) -> int:
	var solids: GDScript = load("res://systems/solids.gd")
	var met := 0
	for prop: Dictionary in m.get_property_list():
		if int(prop.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var o: Variant = m.get(prop.name)
		if not (o is Object) or not is_instance_valid(o) or o.get_script() == null:
			continue
		var c: Dictionary = o.get_script().get_script_constant_map()
		if not (c.has("START_POS") and c.has("END_POS")):
			continue
		met += 1
		var a: Vector2 = c["START_POS"]
		var b: Vector2 = c["END_POS"]
		var e: Vector2 = m.walk_edges(a.y)
		if not id in FROM_BEYOND:
			for p: Vector2 in [a, b]:
				_check(p.x > e.x and p.x < e.y, "%s: the %s starts and ends on the walk (%s, edges %s)" % [id, prop.name, p, e])
		var steps := int(a.distance_to(b) / 4.0) + 1
		for r: Rect2 in solids.near(m, a.y):
			# the side walls are those from beyond's own way in
			if id in FROM_BEYOND and r.size.y > 400.0:
				continue
			var through := false
			for s in range(steps + 1):
				through = through or r.grow(6.0).has_point(a.lerp(b, float(s) / float(steps)))
			_check(not through, "%s: the %s does not go through what stands at %s" % [id, prop.name, r])
	return met
