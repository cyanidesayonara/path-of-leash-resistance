extends SceneTree

# Your human walks round whoever keeps to one spot, a dare-giver among them:
# they stood right on top of them, one person drawn over another. And falling
# in Les Obres' trench ends the walk on the trench's own card, not a shop's
# cellar door.

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "site"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	var who: Node2D = null
	for g: Node in get_nodes_in_group("challengers"):
		who = g
		break
	_check(who != null, "Les Obres has somebody with a dare")
	if who != null:
		_check(who.global_position in m.standing_people(), "who counts as standing there")
		for off: Vector2 in [Vector2(4.0, 2.0), Vector2(-6.0, 5.0), Vector2(0.0, 12.0)]:
			m.human.global_position = who.global_position + off
			m.dog.global_position = who.global_position + Vector2(0.0, 150.0)
			for f in range(40):
				m._part_from_people()
			var gap: float = m.human.global_position.distance_to(who.global_position)
			_check(gap > m.STANDER_REACH - 3.0, "your human parts from them (%.0f px from %s)" % [gap, off])
	_check(not m.cellars.is_empty(), "the trench is there")
	if not m.cellars.is_empty():
		m.auto_walk = false
		m.human.global_position = m.cellars[0].get_center()
		m.dog.global_position = m.human.global_position + Vector2(0.0, 120.0)
		m._hazards(1.0 / 60.0)
		_check(m.msg_label.visible and m.msg_label.text.contains("TRENCH"), "a human in the trench ends on the trench's card")
	var i18n: GDScript = load("res://hud/i18n.gd")
	_check(String(i18n.t("death_human_trench")).contains("TRENCH"), "the trench has words of its own")
	_check(load("res://intro/film_loss.gd").has_film("trench") and load("res://systems/losses.gd").HINT.has("trench"), "and a film and a hint")
	m.free()
	# whoever has a dare stands on the walk: the hiker had a shoulder in the
	# cliff, the surfer stood in a bin and the drummer in a lamppost
	for id: String in ["aigues", "llevant", "gracia", "scrap"]:
		game.level_id = id
		var w: Node2D = load("res://main.tscn").instantiate()
		root.add_child(w)
		if not w.is_node_ready():
			await w.ready
		await physics_frame
		for g: Node2D in get_nodes_in_group("challengers"):
			var p := g.global_position
			var e: Vector2 = w.walk_edges(p.y)
			_check(p.x > e.x + 18.0 and p.x < e.y - 18.0, "%s: who has a dare is inside the walk" % id)
			for i in range(w.body_pole_count):
				_check(p.distance_to(w.poles[i]) > 28.0, "%s: and not in the post at %s" % [id, w.poles[i]])
			for b: Vector2 in w.bins:
				_check(p.distance_to(b) > 28.0, "%s: nor in the bin at %s" % [id, b])
		w.free()
	print("test_standers: %d checks, %s" % [checks, "OK" if failures == 0 else "%d FAILED" % failures])
	quit(1 if failures > 0 else 0)
