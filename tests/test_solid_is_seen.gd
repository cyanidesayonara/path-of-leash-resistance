extends SceneTree
# Nothing solid that is not seen. People culled to 60 px round the middle of
# the screen were solid and invisible until she was nearly on them; a vending
# machine was never drawn; marks on a cabinet's corner had a body of their
# own; bins and benches stood inside desks and palms.

# half the tallest view the camera shows, less than any margin in use
const LEAST_MARGIN := 100.0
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
	_margins()

	var build: GDScript = load("res://world/level_build.gd")
	for lv: String in game.LEVELS:
		var m := await _walk(game, lv)
		var rects: Array = build.level_solid_rects(m)
		var kinds := {"bench": m.benches, "bin": m.bins, "fountain": m.fountains}
		for kind: String in kinds:
			if kind == "fountain" and not build.stands_a_fountain(m):
				continue
			for p: Vector2 in kinds[kind]:
				for s: Array in rects:
					# a fountain can be the middle of its own solid basin
					if kind == "fountain" and (s[1] as Rect2).get_center().distance_to(p) < 4.0:
						continue
					_check(not (s[1] as Rect2).has_point(p), "%s: the %s at %s stands inside %s" % [lv, kind, p, s[0]])
				if kind != "bench":
					continue
				var seat := Rect2(p - m.BENCH_BODY_SIZE * 0.5, m.BENCH_BODY_SIZE)
				for i in range(int(m.body_pole_count)):
					_check(not seat.grow(float(m.POLE_RADIUS) - 4.0).has_point(m.poles[i]),
						"%s: the bench at %s stands on the post at %s" % [lv, p, m.poles[i]])
		if lv == "trail":
			for p: Vector2 in m.fountains:
				_check(not _solid_at(m, p), "trail: nothing is drawn at %s, so nothing stands there" % p)
		elif lv == "vet":
			_check(not _solid_at(m, Vector2(424.0, -3156.0)), "vet: the mark on the cabinet's corner has no body of its own")
		elif lv == "barri":
			_check(not _solid_at(m, Vector2(318.0, -4560.0)), "barri: the allotment ends with its last bed")
		m.queue_free()
		await process_frame
	print("test_solid_is_seen: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


# view_lo and view_hi measure from the middle of the screen
func _margins() -> void:
	var re := RegEx.create_from_string("view_(?:lo|hi)\\(([0-9.]+)\\)")
	for dir: String in ["res://", "res://systems/", "res://world/", "res://entities/", "res://hud/"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			for r: RegExMatch in re.search_all(FileAccess.get_file_as_string(dir + f)):
				_check(float(r.get_string(1)) >= LEAST_MARGIN, "%s%s draws only %s px round the middle of the screen" % [dir, f, r.get_string(1)])


func _solid_at(m: Node2D, p: Vector2) -> bool:
	for b: Node in m.get_children():
		if not (b is StaticBody2D) or (b as StaticBody2D).collision_layer & 1 == 0:
			continue
		for c: Node in b.get_children():
			if not (c is CollisionShape2D) or (c as CollisionShape2D).shape == null:
				continue
			var r: Rect2 = ((b as Node2D).transform * (c as Node2D).transform) * (c as CollisionShape2D).shape.get_rect()
			if r.has_point(p):
				return true
	return false


func _walk(game: Node, lv: String) -> Node2D:
	game.level_id = lv
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	return m
