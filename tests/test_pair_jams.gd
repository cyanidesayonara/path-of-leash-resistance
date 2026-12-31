extends SceneTree

# Other people's dogs and their owners never stop for good. Two pairs coming at
# each other down one lane round a hedge get by; a dog called back from behind
# something gets back to its owner; and none stands on its owner's feet.
# (tools/pair_audit.gd --meet and --park do the same over every walk.)

const Solids := preload("res://systems/solids.gd")
const DT := 1.0 / 60.0

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _walk(id: String) -> Node2D:
	root.get_node("Game").level_id = id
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
	return m


func _pair(m: Node2D, at: Vector2, way: Vector2) -> Node2D:
	var p: Node2D = m._make_pair(at, way, false)
	if p != null:
		m.add_child(p)
		p.set_physics_process(false)
	return p


func _run() -> void:
	root.get_node("Game").persist = false
	root.get_node("Sfx").muted = true
	# Horta's hedge blocks: one lane down the left of each
	var m: Node2D = await _walk("horta")
	for y: float in [-1700.0, -2140.0]:
		var up := _pair(m, Vector2(500.0, y + 330.0), Vector2.UP)
		var down := _pair(m, Vector2(500.0, y - 330.0), Vector2.DOWN)
		_check(up != null and down != null, "a pair each way at %.0f" % y)
		if up == null or down == null:
			continue
		m.pairs_cache = [up, down]
		m.cam.position = Vector2(m.walk_cx, y)
		var past := -1.0
		var underfoot := 0.0
		for t in range(60 * 30):
			up._physics_process(DT)
			down._physics_process(DT)
			# crossing in front of them is a moment; standing there is not
			if up.npc_dog.position.distance_to(up.npc_owner.position) < 14.0:
				underfoot += DT
			if up.npc_owner.position.y < down.npc_owner.position.y - 60.0:
				past = t * DT
				break
		_check(past >= 0.0, "past each other at %.0f (up at %s, down at %s)" % [y, up.npc_owner.position.round(), down.npc_owner.position.round()])
		_check(underfoot < 0.8, "the dog is not on its owner's feet (%.1f s)" % underfoot)
		m.pairs_cache = []
		up.queue_free()
		down.queue_free()
		await physics_frame
	m.queue_free()
	await process_frame

	# the Passeig's dog beach, from behind the far edge
	m = await _walk("beach")
	var p: Node2D = m._make_pair(Vector2(m.walk_cx, float(m.GATE_Y) - 120.0), Vector2.DOWN, false)
	_check(p != null and p.initialize_parked_departure(0, m.pair_park_spot(0), Vector2(640.0, -5549.0), 1.0), "a pair parked, its dog off across the space")
	if p != null:
		m.add_child(p)
		p.set_physics_process(false)
		m.pairs_cache = []
		m.cam.position = p.npc_owner.position
		var back := -1.0
		for t in range(60 * 14):
			p._physics_process(DT)
			if p.pair_state == p.PairState.DEPARTING:
				back = t * DT
				break
		_check(back >= 0.0, "called, it comes back (it is at %s)" % p.npc_dog.position.round())
	m.queue_free()
	await process_frame

	# El Besòs: leashed again behind its owner, the dog gets out from underfoot
	m = await _walk("besos")
	p = m._make_pair(Vector2(m.walk_cx, float(m.GATE_Y) - 120.0), Vector2.DOWN, false)
	_check(p != null and p.initialize_parked_departure(1, m.pair_park_spot(1), Vector2(1102.0, -5549.0), 1.0), "a pair parked by the river")
	if p != null:
		m.add_child(p)
		p.set_physics_process(false)
		m.pairs_cache = []
		m.cam.position = p.npc_owner.position
		var out := false
		var underfoot := 0.0
		for t in range(60 * 40):
			p._physics_process(DT)
			if p.pair_state == p.PairState.DEPARTING and p.npc_dog.position.distance_to(p.npc_owner.position) < 14.0:
				underfoot += DT
			if p.pair_state == p.PairState.WALKING:
				out = true
				break
		_check(out, "and out of the gate")
		_check(underfoot < 0.5, "not on its owner's feet on the way (%.1f s)" % underfoot)
	m.queue_free()
	await process_frame

	# Les Atraccions: the spot outside the gate is inside something on this lane
	m = await _walk("atraccions")
	var shut := INF
	for x in range(int(m.walk_cx - m.walk_half) + 60, int(m.walk_cx + m.walk_half) - 60, 6):
		if Solids.blocked(m, Vector2(x, float(m.GATE_Y) + 80.0), 11.0) and Solids.blocked(m, Vector2(x + 24.0, float(m.GATE_Y) + 80.0), 11.0):
			shut = x + 12.0
			break
	_check(shut < INF, "something solid outside the fair's gate")
	p = null
	for x in range(int(m.walk_cx - m.walk_half) + 40, int(m.walk_cx + m.walk_half) - 40, 8):
		if p == null:
			p = m._make_pair(Vector2(x, float(m.GATE_Y) - 120.0), Vector2.DOWN, false)
	_check(p != null and p.initialize_parked_departure(1, m.pair_park_spot(1), Vector2(640.0, -5300.0), 1.0), "a pair parked at the fair")
	if p != null and shut < INF:
		p.walking_lane_x = shut
		m.add_child(p)
		p.set_physics_process(false)
		m.pairs_cache = []
		m.cam.position = p.npc_owner.position
		var away := false
		for t in range(60 * 40):
			p._physics_process(DT)
			if p.pair_state == p.PairState.WALKING and p.npc_owner.position.y > float(m.GATE_Y) + 200.0:
				away = true
				break
		_check(away, "out of the gate and off down the walk (at %s)" % p.npc_owner.position.round())
	m.queue_free()
	await process_frame
	print("test_pair_jams: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
