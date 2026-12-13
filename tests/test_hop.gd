extends SceneTree

# The hop (docs/hop.md, systems/hop.gd), on El Parc with real input: a
# medium dog hops a bollard and a small one cannot; a bench-high thing is
# never cleared; a hop away on a taut leash is cut short; a hop onto a
# hedge's edge starts a grind, and running along it with the zoomies no
# longer does.

var checks := 0
var failures: Array[String] = []
var Hop: GDScript


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


# a press of the action, held until released
func _act(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _frames(n: int) -> void:
	for i in range(n):
		await physics_frame


func _calm(m: Node2D) -> void:
	for b in m.get_tree().get_nodes_in_group("bikes"):
		b.queue_free()
	m.human.event_timer = 999.0
	m.human.telegraph_t = 0.0
	m.hop_cd = 0.0
	m.grind_cd = 0.0
	if m.grind.active:
		m.grind.active = false


# Stand her at `at`, your human at `hum`, and hop toward `dir` (an action),
# holding it; returns where she lands.
func _hop(m: Node2D, at: Vector2, hum: Vector2, dir: String, turbo := false) -> Vector2:
	_calm(m)
	m.dog.global_position = at
	m.dog.velocity = Vector2.ZERO
	m.human.global_position = hum
	m.human.velocity = Vector2.ZERO
	m.leash.resnap()
	await physics_frame
	Input.action_press(dir)
	if turbo:
		Input.action_press("turbo")
	await physics_frame
	_act("hop", true)
	await physics_frame
	await physics_frame
	_act("hop", false)
	var t := 0
	while m.dog.is_airborne() and t < 60:
		await physics_frame
		t += 1
	var landed: Vector2 = m.dog.global_position
	Input.action_release(dir)
	Input.action_release("turbo")
	return landed


func _run() -> void:
	Hop = load("res://systems/hop.gd")
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.ask_tutorial = false

	# the rules, without a walk
	_check(Hop.clears("millie", Hop.MEDIUM) and Hop.clears("millie", Hop.LOW), "Millie clears low and medium")
	_check(Hop.clears("tito", Hop.LOW) and not Hop.clears("tito", Hop.MEDIUM), "Tito clears only low things")
	_check(not Hop.clears("duna", Hop.MEDIUM + 1) and not Hop.clears("duna", -1), "no dog clears anything higher, or anything unmarked")
	var longest := 0.0
	for k: String in Hop.REACH:
		longest = maxf(longest, float(Hop.REACH[k][0]))
	_check(longest <= 100.0, "a hop is modest: the longest is %.0f px" % longest)

	for dog_key: String in ["millie", "tito"]:
		game.dog = dog_key
		game.level_id = "park"
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		m.arriving = false
		m.frozen = false
		await _frames(20)
		var hb: StaticBody2D = m.blocker_bodies.get("hydrant_0")
		_check(hb != null and Hop.class_of(hb) == Hop.MEDIUM, "a bollard is marked medium")
		var bp: Vector2 = hb.global_position
		var land := await _hop(m, bp + Vector2(0, 42), bp + Vector2(0, 110), "move_up")
		if dog_key == "millie":
			_check(land.y < bp.y - 12.0, "Millie hops the bollard (landed %.0f, bollard %.0f)" % [land.y, bp.y])
		else:
			_check(land.y > bp.y, "Tito cannot hop the bollard (landed %.0f, bollard %.0f)" % [land.y, bp.y])
		_check(m.dog.get_collision_exceptions().is_empty(), "%s: nothing is left passable after landing" % dog_key)
		_check(m.hops >= 1, "%s: the hop is counted" % dog_key)

		if dog_key == "millie":
			# taut: your human well behind on a short leash
			m.leash_len = 120.0
			m.set_leash_target(120.0)
			m.dog.global_position = bp + Vector2(160, 0)
			m.human.global_position = bp + Vector2(160, 150)
			m.leash.resnap()
			await _frames(2)
			var away: float = Hop.taut_keep(m, Vector2.UP)
			var toward: float = Hop.taut_keep(m, Vector2.DOWN)
			_check(away < 0.9 and toward == 1.0, "a taut leash cuts a hop away (%.2f), never one toward (%.2f)" % [away, toward])
			m.leash_len = 230.0
			m.set_leash_target(230.0)

			# onto a hedge: up on it
			var r: Dictionary = m.rails[0]
			var pts: PackedVector2Array = r["pts"]
			var mid: Vector2 = (pts[0] + pts[pts.size() - 1]) * 0.5
			var side := Vector2(-1, 0) if absf(pts[0].x - pts[pts.size() - 1].x) < 1.0 else Vector2(0, 1)
			var dir := "move_right" if side.x < 0.0 else "move_up"
			await _hop(m, mid + side * 38.0, mid + side * 38.0 + Vector2(0, 90), dir)
			_check(m.grind.active, "a hop onto the hedge's edge starts a grind")
			await _frames(40)
			# running along it with the zoomies: stays down
			_calm(m)
			var along: Vector2 = (pts[pts.size() - 1] - pts[0]).normalized()
			m.dog.global_position = pts[0] + along * 20.0
			m.human.global_position = pts[0] + along * 20.0 + Vector2(0, 80)
			m.leash.resnap()
			var act := "move_up" if along.y < -0.5 else ("move_down" if along.y > 0.5 else ("move_right" if along.x > 0.0 else "move_left"))
			Input.action_press(act)
			Input.action_press("turbo")
			var rode := false
			for i in range(40):
				await physics_frame
				rode = rode or m.grind.active
			Input.action_release(act)
			Input.action_release("turbo")
			_check(not rode, "running along a ledge with the zoomies no longer gets her up")
		m.queue_free()
		await _frames(2)

	# Solid tutorial stone ledge: blocks running through on the ground, hops up to grind
	game.dog = "tito"
	game.level_id = "tutorial"
	var tm: Node2D = load("res://main.tscn").instantiate()
	root.add_child(tm)
	if not tm.is_node_ready():
		await tm.ready
	tm.arriving = false
	tm.frozen = false
	await _frames(10)
	_calm(tm)
	var tr: Dictionary = tm.rails[0]
	var tpts: PackedVector2Array = tr["pts"]
	var tmid: Vector2 = (tpts[0] + tpts[tpts.size() - 1]) * 0.5
	tm.dog.global_position = tmid + Vector2(-30.0, 0.0)
	tm.human.global_position = tmid + Vector2(-90.0, 0.0)
	tm.leash.resnap()
	Input.action_press("move_right")
	await _frames(35)
	Input.action_release("move_right")
	_check(tm.dog.global_position.x < tmid.x - 4.0,
		"stone ledge blocks running through on the ground (dog x=%.1f, ledge x=%.1f)" % [tm.dog.global_position.x, tmid.x])
	await _hop(tm, tmid + Vector2(-34.0, 0.0), tmid + Vector2(-90.0, 40.0), "move_right")
	_check(tm.grind.active, "even Tito hops up onto the solid stone ledge to grind")
	# Hop input buffer: a tap while hop_cd still has 0.06 s left fires as soon as it clears
	_calm(tm)
	tm.dog.global_position = tmid + Vector2(-120.0, 0.0)
	tm.human.global_position = tmid + Vector2(-180.0, 0.0)
	tm.leash.resnap()
	tm.hop_cd = 0.06
	tm.hop_buf = 0.0
	var hops_before: int = tm.hops
	_act("hop", true)
	await _frames(2)
	_act("hop", false)
	await _frames(10)
	_check(tm.hops == hops_before + 1, "a hop tapped just before cooldown ends fires from the buffer")
	tm.queue_free()
	await _frames(2)

	print("test_hop: %d checks, %d failed" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
