extends SceneTree

# The lamps down a walk's edges after dark and the snow lying round it.
#
# An edge lamp hangs on a wall or stands on a post, never in the air: walks
# lined by hedges, kerbs, quays and fences had wall lamps with no wall, and La
# Rambla's hung over its cross streets, with lit doors in them. A walk says
# which through its `edge_lamp` hook. Snow lay on the path and the trees only,
# the lawns and the roofs green and red beside it (world/snow_cover.gd).

const WALKS := ["street", "rain", "site", "scrap", "poble", "port", "girona", "carmel", "aigues", "encants", "horta"]

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _open(id: String) -> Node2D:
	root.get_node("Game").level_id = id
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	return m


func _walled(m: Node2D, at: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 24.0
	q.shape = c
	q.transform = Transform2D(0.0, at)
	q.collision_mask = 1
	q.exclude = [m.dog.get_rid(), m.human.get_rid()]
	return not m.get_world_2d().direct_space_state.intersect_shape(q).is_empty()


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for id: String in WALKS:
		var m := _open(id)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		var walls := 0
		var posts := 0
		for l: Vector3 in m.street_night_lights():
			if l.z >= m.NIGHT_LAMP_R:
				continue
			_check(not m.in_side_street(l.y, 0.0), "%s: no lamp in the mouth of a side street (%s)" % [id, l])
			if l.z == m.NIGHT_POST_R:
				posts += 1
			else:
				walls += 1
				if id != "girona":
					_check(_walled(m, Vector2(l.x, l.y)), "%s: a wall lamp has its wall (%s)" % [id, l])
		for f: Dictionary in m.night_fronts():
			_check(not m.in_side_street(f.at.y, float(f.w) * 0.5), "%s: no lit door in a side street (%s)" % [id, f.at])
			if id == "poble":
				_check(f.at.y < -640.0, "poble: no lit door on the lawn below the gate (%s)" % f.at)
		match id:
			"aigues":
				_check(walls + posts == 0, "aigues: a mountain track is not lit")
			"scrap", "site", "horta":
				_check(walls == 0 and posts > 5, "%s: no houses, so its lamps are on posts (%d, %d)" % [id, walls, posts])
			"port", "poble":
				_check(walls > 5 and posts > 0, "%s: some on walls, some on posts (%d, %d)" % [id, walls, posts])
			"street":
				_check(posts == 0 and walls > 5, "street: every one on a house (%d, %d)" % [walls, posts])
		m.queue_free()
		await process_frame
	# the snow
	game.sky_from_args = true      # no walk's own sky over it
	game._held_sky = []
	game.weather = "snow"
	for id: String in ["park", "molina", "station"]:
		var m := _open(id)
		if not m.is_node_ready():
			await m.ready
		var lies: bool = id == "park"
		for l: Node2D in [m.edge_layer, m.ground_layer, m.verge_layer, m.freedomlayer]:
			_check((l.material != null) == lies, "%s: snow lies on its ground %s" % [id, lies])
		for p: Node in m.edge_layer.get_children():
			_check((p as Node2D).use_parent_material, "%s: and on every page of it" % id)
		if lies:
			game.weather = "clear"
			m.apply_sky()
			_check(m.edge_layer.material == null, "%s: gone when the sky is changed" % id)
			game.weather = "snow"
		m.queue_free()
		await process_frame
	game.weather = "clear"
	var m := _open("park")
	if not m.is_node_ready():
		await m.ready
	_check(m.edge_layer.material == null, "no snow under a clear sky")
	m.queue_free()
	await process_frame
	print("%d checks, %d failures" % [checks, failures])
	print("test_edge_lamps: %s" % ("OK" if failures == 0 else "FAILED"))
	quit(0 if failures == 0 else 1)
