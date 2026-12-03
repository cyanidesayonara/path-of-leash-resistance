extends SceneTree
# SOLID AUDIT: what a walk draws standing up that the dog or your human can
# walk straight through. For every walk (or --level=X) it builds the walk and
# asks the physics, at the middle of each thing, whether anything the dog or
# your human collides with is there. Kinds: posts (main.poles, by their rope
# radius), hydrants, trees, benches, bins, tables, chairs, stalls, the
# off-leash props, the rope's furniture outlines and the blockers walkers and
# threats steer round (by id prefix).
#   godot --headless --path . --script res://tools/solid_audit.gd -- [--level=barri] [--list]
# Prints a line per kind: how many, how many the dog stands in, how many your
# human does. --list adds each passable thing's position. A list to look at,
# not a verdict: a flat thing (a manhole, a puddle) is meant to be walked on.

const DOG_MASK := 1 | 8
const HUMAN_MASK := 1


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var only := _arg("level", "")
	var levels: Array = root.get_node("Game").LEVELS
	for lv: String in levels:
		if only != "" and lv != only:
			continue
		await _audit(lv)
	quit(0)


func _audit(lv: String) -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = lv
	root.get_node("Sfx").muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	var space: PhysicsDirectSpaceState2D = m.get_world_2d().direct_space_state
	var kinds := {}
	var add := func(kind: String, at: Vector2) -> void:
		if not kinds.has(kind):
			kinds[kind] = []
		(kinds[kind] as Array).append(at)
	for i in range(m.poles.size()):
		var r := float(m.rope_radii[i]) if i < m.rope_radii.size() else 0.0
		add.call("post r%d" % int(round(r)), m.poles[i])
	for h in m.hydrants:
		add.call("hydrant", h.pos)
	for t: Vector2 in m.trees:
		add.call("tree", t)
	for b: Vector2 in m.benches:
		add.call("bench", b)
	for b: Vector2 in m.bins:
		add.call("bin", b)
	for t: Vector2 in m.tables:
		add.call("table", t)
	for c: Vector2 in m.chairs:
		add.call("chair", c)
	for s: Vector2 in m.stalls:
		add.call("stall", s)
	for pp: Dictionary in m.park_props:
		add.call("park " + String(pp.get("kind", "?")), pp.pos)
	for r: Rect2 in m.rope_rects:
		add.call("rope rect", r.get_center())
	for bl: Dictionary in m.bypasser_blockers:
		var id := String(bl.get("id", "?"))
		var kind := id.rstrip("0123456789").trim_suffix("_")
		var at: Vector2 = (bl["rect"] as Rect2).get_center() if bl.has("rect") else bl["center"]
		add.call("blocker " + kind, at)
	print("== %s" % lv)
	var names := kinds.keys()
	names.sort()
	for kind: String in names:
		var pts: Array = kinds[kind]
		var dog_in := 0
		var human_in := 0
		var through: Array[String] = []
		for p: Vector2 in pts:
			var d := _solid(space, p, DOG_MASK)
			var h := _solid(space, p, HUMAN_MASK)
			if not d:
				dog_in += 1
				if through.size() < 12:
					through.append("(%.0f, %.0f)" % [p.x, p.y])
			if not h:
				human_in += 1
		print("  %-26s %4d   dog walks through %4d   human %4d" % [kind, pts.size(), dog_in, human_in])
		if "--list" in OS.get_cmdline_user_args() and not through.is_empty():
			print("      " + ", ".join(through))
	m.queue_free()
	await process_frame


static func _solid(space: PhysicsDirectSpaceState2D, p: Vector2, mask: int) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = mask
	q.collide_with_bodies = true
	return not space.intersect_point(q, 1).is_empty()
