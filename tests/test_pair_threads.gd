extends SceneTree

# Somebody walking their dog never stops for good at a gap too narrow for the
# two abreast. Every pair out of Montjuïc's gate used to stand at the top of
# the escalators: the route found no way and they waited. They thread through
# in single file now, down the steps beside, never against the escalator.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "montjuic"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m.set_physics_process(false)
	m.phase = "home"
	var Solids: Script = load("res://systems/solids.gd")
	var run: Rect2 = m.conveyor_zone
	for x: float in [510.0, 600.0, 640.0, 680.0, 770.0]:
		var gate := float(m.GATE_Y)
		var p: Node2D = m._make_pair(Vector2(x, gate - 120.0), Vector2.DOWN, false)
		_check(p != null, "a pair for lane %d" % int(x))
		if p == null:
			continue
		# as _tick_departing leaves them: past the gate, in their lane
		p.npc_dog.position += Vector2(x, gate + 80.0) - p.npc_owner.position
		p.npc_owner.position = Vector2(x, gate + 80.0)
		m.add_child(p)
		p.set_physics_process(false)
		var on_run := 0
		var in_solid := 0
		var t := 0
		while t < 60 * 20 and p.npc_owner.position.y < run.end.y + 60.0:
			m.cam.position = p.npc_owner.position
			p._physics_process(1.0 / 60.0)
			on_run += 1 if run.grow(-4.0).has_point(p.npc_owner.position) else 0
			in_solid += 1 if Solids.blocked(m, p.npc_owner.position, 2.0) else 0
			t += 1
		_check(p.npc_owner.position.y >= run.end.y + 60.0, "lane %d: down past the escalators (%.0f, %.0f)" % [int(x), p.npc_owner.position.x, p.npc_owner.position.y])
		_check(on_run == 0, "lane %d: beside the escalators, not on them (%d frames)" % [int(x), on_run])
		_check(in_solid == 0, "lane %d: through nothing solid (%d frames)" % [int(x), in_solid])
		p.queue_free()
	await _home(m)
	print("test_pair_threads: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)


# down at the bottom they go in at the door, never up and down the wall there
func _home(m: Node2D) -> void:
	for x: float in [480.0, 640.0, 800.0]:
		var p: Node2D = m._make_pair(Vector2(x, float(m.START_Y) - 260.0), Vector2.DOWN, false)
		_check(p != null, "a pair coming home in lane %d" % int(x))
		if p == null:
			continue
		m.add_child(p)
		p.set_physics_process(false)
		var t := 0
		var last := Vector2.ZERO
		while t < 60 * 25 and not p.is_queued_for_deletion():
			m.cam.position = p.npc_owner.position
			p._physics_process(1.0 / 60.0)
			last = p.npc_owner.position
			t += 1
		var door: Vector2 = m.street_door()
		_check(t < 60 * 25, "lane %d: in at the door (still out at %.0f, %.0f, door %.0f, %.0f)" % [int(x), last.x, last.y, door.x, door.y])
		_check(last.distance_to(door) < 40.0, "lane %d: at the door when gone" % int(x))
	await process_frame
