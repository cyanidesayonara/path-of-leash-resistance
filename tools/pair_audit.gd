extends SceneTree

# Other people walking their dogs, coming out of the off-leash space and going
# down the walk, and coming up it: does any of them stop for good? Each walk
# gets pairs across its width, both ways, the camera kept on them; a pair that
# makes less than MIN_PX in STUCK_S (nothing tangled or greeted) is printed.
#
#   godot --headless --fixed-fps 60 --path . --script res://tools/pair_audit.gd -- montjuic carmel ...
#   (no walk named: every walk; --part=K/N takes every Nth; --door only the
#   last of the way home, in at the building's door; --meet two up and two down
#   at a time, all the way along: do they get past each other; --park a dog
#   called back from all over the off-leash space to each parking spot: does it
#   get there, and does the pair get out of the gate)

const STUCK_S := 12.0        # longer than an owner waits out a sniff
const SECS := 150
const MIN_PX := 20.0      # five times this from where it was counts as moving


# --door: only the last of the way home, in at the door
var door_only := false
const MEET_STEP := 420.0
const MEET_FAR := 420.0
const MEET_SECS := 40
const MEET_STUCK_S := 9.0  # longer than a bark, a sniff or a hello
var meet_only := false
const PARK_BACK_S := 14.0
const PARK_OUT_S := 30.0
var park_only := false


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
		elif a == "--meet":
			meet_only = true
		elif a == "--park":
			park_only = true
		else:
			walks.append(a)
	if walks.is_empty():
		walks = game.LEVELS
	for i in range(walks.size()):
		if i % part[1] == part[0] % part[1]:
			if park_only:
				await _park(game, String(walks[i]))
			elif meet_only:
				await _meet(game, String(walks[i]))
			else:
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


# Two pairs going up and two coming down, met at every part of the walk.
func _meet(game: Node, lvl: String) -> void:
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m.set_physics_process(false)
	m.set_process(false)
	m.phase = "home"
	for p: Node in get_nodes_in_group("pairs"):
		p.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lvl)
	var jams := 0
	var y := float(m.START_Y) - MEET_FAR - 200.0
	while y > float(m.GATE_Y) + MEET_FAR + 100.0:
		var ps: Array = []
		for k in range(4):
			var down := k % 2 == 0
			var from := Vector2(m.walk_cx + rng.randf_range(-0.8, 0.8) * (float(m.walk_half) - 40.0),
				y + (-1.0 if down else 1.0) * (MEET_FAR - 90.0 * float(k / 2)))
			var p: Node2D = m._make_pair(from, Vector2.DOWN if down else Vector2.UP, false)
			if p == null:
				continue
			m.add_child(p)
			p.set_physics_process(false)
			ps.append({"p": p, "at": p.npc_owner.position, "still": 0.0, "said": false})
		m.cam.position = Vector2(m.walk_cx, y)
		for t in range(60 * MEET_SECS):
			m.pairs_cache = ps.map(func(e: Dictionary) -> Node2D: return e.p).filter(func(p: Node2D) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion() and absf(p.npc_owner.position.y - y) <= MEET_FAR + 80.0)
			for e: Dictionary in ps:
				if not is_instance_valid(e.p) or e.p.is_queued_for_deletion() or absf(e.p.npc_owner.position.y - y) > MEET_FAR + 80.0:
					continue
				e.p._physics_process(1.0 / 60.0)
				if e.p.npc_owner.position.distance_to(e.at) > MIN_PX:
					e.at = e.p.npc_owner.position
					e.still = 0.0
				e.still += 1.0 / 60.0
				if e.still > MEET_STUCK_S and not e.said:
					e.said = true
					jams += 1
					print("  %s jam at (%.0f, %.0f) going %s, dog %s off, side %s blocked %s" % [lvl, e.at.x, e.at.y,
						"down" if e.p.desired_vertical_speed > 0.0 else "up", (e.p.npc_dog.position - e.p.npc_owner.position).round(), e.p.route.detour_side, e.p.route.blocked])
		for e: Dictionary in ps:
			if is_instance_valid(e.p):
				e.p.queue_free()
		await physics_frame
		y -= MEET_STEP
	print("MEET %s: %d jams" % [lvl, jams])
	m.queue_free()
	await process_frame


# A dog called back to its owner from all over the off-leash space, then the two
# of them out of the gate.
func _park(game: Node, lvl: String) -> void:
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m.set_physics_process(false)
	m.set_process(false)
	for p: Node in get_nodes_in_group("pairs"):
		p.queue_free()
	m.phase = "home"
	var lost := 0
	var on_feet := 0
	var skipped := 0
	var bounds: Rect2 = m._pair_park_bounds()
	for slot in range(m.PAIR_PARK_SPOTS.size()):
		for k in range(9):
			var from := bounds.position + bounds.size * Vector2(0.08 + 0.42 * float(k % 3), 0.12 + 0.36 * float(k / 3))
			# their lane down the walk, from one side of it to the other
			var lane: float = m.walk_cx + (float((k + slot) % 9) - 4.0) * 0.24 * (float(m.walk_half) - 30.0)
			# (the nearest to it that a pair can have)
			var p: Node2D = null
			for off in range(0, 200, 8):
				for s: float in [1.0, -1.0]:
					if p == null:
						p = m._make_pair(Vector2(lane + s * float(off), float(m.GATE_Y) - 120.0), Vector2.DOWN, false)
			if p == null:
				skipped += 1
				continue
			if not p.initialize_parked_departure(slot, m.pair_park_spot(slot), from, 1.0):
				continue
			m.add_child(p)
			p.set_physics_process(false)
			m.pairs_cache = []
			m.cam.position = p.npc_owner.position
			var t := 0.0
			var limit := PARK_BACK_S
			var feet_t := 0.0
			while t < limit and int(p.pair_state) != 0:
				var was := int(p.pair_state)
				p._physics_process(1.0 / 60.0)
				if was != int(p.pair_state):
					limit = t + PARK_OUT_S
				t += 1.0 / 60.0
				# on the way out, stood on by its own dog
				if int(p.pair_state) == 4 and p.npc_dog.position.distance_to(p.npc_owner.position) < 14.0:
					feet_t += 1.0 / 60.0
			if feet_t > 1.0:
				on_feet += 1
				print("  %s spot %d: the dog on its owner's feet for %.1f s from (%.0f, %.0f)" % [lvl, slot, feet_t, from.x, from.y])
			if int(p.pair_state) != 0:
				lost += 1
				print("  %s spot %d: %s, owner (%.0f, %.0f), dog (%.0f, %.0f) from (%.0f, %.0f)" % [lvl, slot,
					"the dog never got back" if int(p.pair_state) == 3 else "never got out of the gate (state %d)" % p.pair_state,
					p.npc_owner.position.x, p.npc_owner.position.y, p.npc_dog.position.x, p.npc_dog.position.y, from.x, from.y])
			p.queue_free()
	print("PARK %s: %d never made it, %d on the feet, %d not tried" % [lvl, lost, on_feet, skipped])
	m.queue_free()
	await process_frame
