extends SceneTree
# CROOK AUDIT: where your human can wedge. For every walk (or --level=X) it
# builds the walk and lists each pair of solid things your human collides with
# that stand closer together than they are wide: too narrow to pass, so a notch
# they can walk into. A notch with a third solid near both is a pocket: the
# way out is back the way they came, which a taut leash forbids (El Carmel's
# prize post off the summit cannon, Diagonal's pilona between a tree and the
# wall, both found by the walk bot in December 2026).
#   godot --headless --path . --script res://tools/crook_audit.gd -- [--level=carmel] [--all]
# Prints the pockets, and with --all every narrow pair. A list to look at, not
# a verdict: a gap against the walk's edge, outside the path, harms nobody.

const HUMAN_MASK := 1
const HUMAN_R := 15.0
const NARROW := HUMAN_R * 2.0


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var only := _arg("level", "")
	var show_all := "--all" in OS.get_cmdline_user_args()
	var game: Node = root.get_node("Game")
	game.persist = false
	game.ask_tutorial = false
	root.get_node("Sfx").muted = true
	var total := 0
	for lv: String in game.LEVELS:
		if only != "" and lv != only:
			continue
		total += await _audit(lv, show_all)
	print("CROOK AUDIT: %d pockets" % total)
	quit(0)


# Each solid as [kind, centre, radius or half size]: circles and unrotated
# rectangles. Anything else is listed once as skipped.
func _solids(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is StaticBody2D and (c.collision_layer & HUMAN_MASK) != 0:
			for s in c.get_children():
				if not (s is CollisionShape2D) or s.disabled or s.shape == null:
					continue
				var at: Vector2 = s.global_position
				var rot: float = s.global_rotation
				if s.shape is CircleShape2D:
					out.append(["c", at, (s.shape as CircleShape2D).radius])
				elif s.shape is RectangleShape2D and absf(fmod(rot, PI * 0.5)) < 0.01:
					var hs: Vector2 = (s.shape as RectangleShape2D).size * 0.5
					if absf(fmod(rot, PI)) > 0.01:
						hs = Vector2(hs.y, hs.x)
					out.append(["r", at, hs])
		_solids(c, out)


func _gap(a: Array, b: Array) -> float:
	if a[0] == "c" and b[0] == "c":
		return (a[1] as Vector2).distance_to(b[1]) - float(a[2]) - float(b[2])
	if a[0] == "r" and b[0] == "r":
		var d: Vector2 = ((a[1] as Vector2) - (b[1] as Vector2)).abs() - (a[2] as Vector2) - (b[2] as Vector2)
		if d.x > 0.0 and d.y > 0.0:
			return d.length()
		return maxf(d.x, d.y)
	var c: Array = a if a[0] == "c" else b
	var r: Array = b if a[0] == "c" else a
	var lo: Vector2 = (r[1] as Vector2) - (r[2] as Vector2)
	var hi: Vector2 = (r[1] as Vector2) + (r[2] as Vector2)
	var p: Vector2 = c[1]
	var q := Vector2(clampf(p.x, lo.x, hi.x), clampf(p.y, lo.y, hi.y))
	return p.distance_to(q) - float(c[2])


# how far a solid stands off the nearer edge of the walk (e: left, right x)
func _edge_gap(a: Array, e: Vector2) -> float:
	var p: Vector2 = a[1]
	var half: float = float(a[2]) if a[0] == "c" else (a[2] as Vector2).x
	return minf(p.x - half - e.x, e.y - p.x - half)


func _near_point(a: Array, b: Array) -> Vector2:
	return ((a[1] as Vector2) + (b[1] as Vector2)) * 0.5


func _audit(lv: String, show_all: bool) -> int:
	var game: Node = root.get_node("Game")
	game.level_id = lv
	game.quick_start = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	await physics_frame
	var solids: Array = []
	_solids(m, solids)
	if _arg("near", "") != "":
		var xy := _arg("near", "").split(",")
		var np := Vector2(float(xy[0]), float(xy[1]))
		for s0 in solids:
			if (s0[1] as Vector2).distance_to(np) < 200.0:
				print("  near: ", s0)
		print("  edges at y: ", m.walk_edges(np.y))
	var pockets := 0
	var lines: Array[String] = []
	for i in solids.size():
		for j in range(i + 1, solids.size()):
			var g := _gap(solids[i], solids[j])
			if g <= 0.5 or g >= NARROW:
				continue
			var at := _near_point(solids[i], solids[j])
			# only notches someone walking the path can reach
			var e: Vector2 = m.walk_edges(at.y)
			if at.x < e.x - 10.0 or at.x > e.y + 10.0:
				continue
			var third := -1
			# the walk's own edge is a wall too, whatever builds it
			if _edge_gap(solids[i], e) < NARROW and _edge_gap(solids[j], e) < NARROW:
				third = -2
			for k in solids.size():
				if third != -1 or k == i or k == j:
					continue
				if _gap(solids[k], solids[i]) < NARROW and _gap(solids[k], solids[j]) < NARROW \
						and _gap(solids[k], solids[i]) > -1.0 and _gap(solids[k], solids[j]) > -1.0:
					third = k
					break
			var desc := "%s %s r%s + %s %s r%s gap %.0f" % [solids[i][0], (solids[i][1] as Vector2).round(), str(solids[i][2]),
				solids[j][0], (solids[j][1] as Vector2).round(), str(solids[j][2]), g]
			if third != -1:
				pockets += 1
				var with := "the walk's edge" if third == -2 else "%s %s" % [solids[third][0], (solids[third][1] as Vector2).round()]
				lines.append("  POCKET %s, with %s" % [desc, with])
			elif show_all:
				lines.append("  narrow %s" % desc)
	print("%s: %d solids, %d pockets" % [lv, solids.size(), pockets])
	for l in lines:
		print(l)
	m.queue_free()
	await physics_frame
	return pockets
