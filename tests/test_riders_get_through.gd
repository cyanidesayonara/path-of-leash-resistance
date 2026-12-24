extends SceneTree

# Every walk with a rider lane, ridden end to end with nobody about: no rider
# goes through anything solid, and none is left standing at it. On La Rambla the
# slow ones, who steer slowly, rode through the living statue; at El Parc three
# in five stopped for good at the lake or the fountain, and at the beach half of
# them did, short of the hotel past the gate.
#
#   godot --headless --path . --script res://tests/test_riders_get_through.gd

const RIDERS := 40
const DT := 1.0 / 30.0
const HELD_S := 5.0
const RIDE_S := 150.0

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
	var walks := 0
	for id: String in game.LEVELS:
		seed(hash(id))
		game.level_id = id
		var m: Node2D = null
		# (which walks have a lane is main's to say, and it takes a walk to ask)
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		if id in m.VLANE_LEVELS or (m.walk_mod != null and m.walk_mod.has_method("rider_lane")):
			walks += 1
			_ride_all(id, m)
		m.queue_free()
		await process_frame
	_check(walks >= 7, "the walks with a rider lane were ridden (%d)" % walks)
	print("test_riders_get_through: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _ride_all(id: String, m: Node2D) -> void:
	m.frozen = false
	m.set_physics_process(false)
	m.set_process(false)
	m.dog.global_position = Vector2(640.0, 9000.0)
	m.human.global_position = Vector2(640.0, 9000.0)
	var ridden := 0
	var through: Array[String] = []
	var held: Array[String] = []
	var past_gate := 0.0
	for _try in range(RIDERS * 12):
		if ridden >= RIDERS:
			break
		m.cam.position.y = lerpf(float(m.START_Y) - 300.0, float(m.GATE_Y) + 300.0, randf())
		m.vspawn_t = 0.0
		var had := get_nodes_in_group("bikes")
		m._vlane(0.0)
		var b: Node2D = null
		for n: Node in get_nodes_in_group("bikes"):
			if not had.has(n):
				b = n
		if b == null:
			continue
		b.set_physics_process(false)
		ridden += 1
		var stood := 0.0
		for i in range(int(RIDE_S / DT)):
			var was: Vector2 = b.global_position
			m.cam.position.y = was.y
			m.elapsed += DT
			b._physics_process(DT)
			if b.is_queued_for_deletion():
				break
			var p: Vector2 = b.global_position
			if b.modulate.a > 0.0:
				past_gate = maxf(past_gate, float(m.GATE_Y) - p.y)
			if b.route.in_body(p):
				through.append("%s at %s" % [b.style, p.round()])
				break
			# (a red light holds them, and lets them go: their speed is down)
			stood = stood + DT if absf(p.y - was.y) < 0.05 and b.speed > 8.0 else 0.0
			if stood > HELD_S:
				held.append("%s at %s by %s" % [b.style, p.round(), b.route.active_blocker_id])
				break
		b.free()
	_check(ridden >= RIDERS / 2, "%s: riders came (%d)" % [id, ridden])
	_check(through.is_empty(), "%s: nobody rides through anything (%s)" % [id, str(through.slice(0, 4))])
	_check(held.is_empty(), "%s: nobody is left standing at something (%s)" % [id, str(held.slice(0, 4))])
	_check(past_gate <= 0.0, "%s: and nobody rides through the gate's fence (%.0f px past it)" % [id, past_gate])
