extends SceneTree
# A walk laid out in its own file draws its props where that file says, so
# LevelBuild.fit_props_to_corridor must leave them there. The fair and
# Espanya were missing from its list: their posts, trunks and masts were
# solid (and showed as grey dots) up to 60 px from the belts, crowns and
# flags drawn for them.

# walks whose files are written for the old 300..980 corridor and draw their
# props from main's lists, after the fit
const FITTED := ["besos", "montjuic", "neteja"]
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var posts := {
		"atraccions": ["QUEUE_POSTS", "PALMS", "JUNGLE_TREES", "PARK_LAMPS"],
		"espanya": ["FLAGPOLES", "COLUMN_POSTS"],
	}
	for lv: String in posts:
		var m := await _walk(game, lv)
		var consts: Dictionary = (load("res://systems/%s.gd" % lv) as GDScript).get_script_constant_map()
		var drawn: Array[Vector2] = []
		for n: String in posts[lv]:
			for p: Vector2 in consts[n]:
				drawn.append(p)
				_check(m.poles.has(p), "%s %s: %s is a post where it is drawn" % [lv, n, p])
		for i in range(int(m.deco_pole_count)):
			_check(drawn.has(m.poles[i]), "%s: nothing is drawn for the post at %s" % [lv, m.poles[i]])
		m.queue_free()
		await process_frame

	# any other walk with its own file: the fit must not touch it
	var build: GDScript = load("res://world/level_build.gd")
	for lv: String in game.LEVELS:
		if FITTED.has(lv) or not ResourceLoader.exists("res://systems/%s.gd" % lv):
			continue
		_check(build.keeps_its_places(lv), "%s has its own layout: keep it out of the fit (LevelBuild.KEEPS_ITS_PLACES)" % lv)
	print("test_props_where_drawn: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _walk(game: Node, lv: String) -> Node2D:
	game.level_id = lv
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	return m
