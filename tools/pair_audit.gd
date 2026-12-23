extends SceneTree

# Other people walking their dogs, coming out of the off-leash space and going
# down the walk, and coming up it: does any of them stop for good? Each walk
# gets pairs across its width, both ways, the camera kept on them; a pair that
# makes less than MIN_PX in STUCK_S (nothing tangled or greeted) is printed.
#
#   godot --headless --fixed-fps 60 --path . --script res://tools/pair_audit.gd -- montjuic carmel ...
#   (no walk named: every walk; --part=K/N takes every Nth; --door only the
#   last of the way home, in at the building's door)

const STUCK_S := 12.0        # longer than an owner waits out a sniff
const SECS := 150
const MIN_PX := 20.0      # five times this from where it was counts as moving


# --door: only the last of the way home, in at the door
var door_only := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var walks: Array = []
	var part := [0, 1]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
		elif a == "--door":
			door_only = true
		else:
			walks.append(a)
	if walks.is_empty():
		walks = game.LEVELS
	for i in range(walks.size()):
		if i % part[1] == part[0] % part[1]:
			await _walk(game, String(walks[i]))
	quit()


func _walk(game: Node, lvl: String) -> void:
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	# the walk itself stands still: only the pairs are ticked
	m.set_physics_process(false)
	m.set_process(false)
	var stuck := {}
	var none := 0
	var gate := float(m.GATE_Y)
	for down: bool in ([true] if door_only else [true, false]):
		for lane in range(7):
			var y := (float(m.START_Y) - 420.0 if door_only else gate + 80.0) if down else float(m.START_Y) - 300.0
			var x: float = m.walk_cx + lerpf(-1.0, 1.0, float(lane) / 6.0) * (float(m.walk_half) - 40.0)
			m.phase = "home"
			var p: Node2D = m._make_pair(Vector2(x, y), Vector2.DOWN if down else Vector2.UP, false)
			if p == null:
				none += 1
				# out of the park they take their lane without asking the route
				if not down:
					continue
				p = m._make_pair(Vector2(x, y - 200.0), Vector2.DOWN, false)
				if p == null:
					continue
				var by: float = y - p.npc_owner.position.y
				p.npc_owner.position += Vector2(0.0, by)
				p.npc_dog.position += Vector2(0.0, by)
			m.add_child(p)
			p.set_physics_process(false)
			var last := Vector2.INF
			var still := 0.0
			for t in range(60 * SECS):
				if not is_instance_valid(p) or p.is_queued_for_deletion():
					break
				var at: Vector2 = p.npc_owner.position
				m.cam.position = at
				if last == Vector2.INF or at.distance_to(last) > MIN_PX * 5.0:
					last = at
					still = 0.0
				still += 1.0 / 60.0
				if (not down and at.y < gate + 60.0):
					break
				if still > STUCK_S:
					var key := "%s %d" % ["down" if down else "up", int(at.y / 40.0)]
					stuck[key] = "  %s stuck %s lane %d at (%.0f, %.0f) blocked=%s by %s" % [lvl, "down" if down else "up", lane, at.x, at.y,
						p.route.blocked, p.route.active_blocker_id]
					print(stuck[key])
					break
				p._physics_process(1.0 / 60.0)
				if t == 60 * SECS - 1:
					var slow := "%s %d" % ["down" if down else "up", int(at.y / 40.0)]
					stuck[slow] = "  %s never got there %s lane %d, at (%.0f, %.0f)" % [lvl, "down" if down else "up", lane, at.x, at.y]
					print(stuck[slow])
			if is_instance_valid(p):
				p.queue_free()
	print("PAIRS %s: %d places stuck, %d lanes with no way in" % [lvl, stuck.size(), none])
	m.queue_free()
	await process_frame
