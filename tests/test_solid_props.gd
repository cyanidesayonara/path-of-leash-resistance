extends SceneTree
# What stands up is solid (the solid objects pass, December 2026): hydrants,
# which many walks draw as bollards, and the off-leash posts, rocks and
# trough block the dog and your human, and every dog still reaches each of
# them to sniff, mark or drink. Digs stay walkable, and Els Àngels'
# skateboards. A chase wreck
# takes a hydrant's body with it. tools/solid_audit.gd lists the rest.

# loaded at run time: level_build.gd needs the autoloads to compile
var LB: GDScript
var DOG: GDScript

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _solid(m: Node2D, p: Vector2, mask: int) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = mask
	return not m.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _run() -> void:
	LB = load("res://world/level_build.gd")
	DOG = load("res://entities/dog.gd")
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	# the largest dog a body can have, against the reach of each thing
	var biggest := 0.0
	for k: String in game.DOGS:
		biggest = maxf(biggest, DOG.BODY_RADIUS * game.dog_gap_mult(k))
	_check(biggest > 0.0, "the dogs' bodies are read (%.1f)" % biggest)
	_check(LB.PARK_POST_R + biggest < 34.0, "every dog sniffs a post from against it")
	_check(LB.PARK_ROCK_R + biggest < 34.0, "every dog sniffs a rock from against it")
	_check(LB.PARK_TROUGH_BODY.x * 0.5 + biggest < 34.0 and LB.PARK_TROUGH_BODY.y * 0.5 + biggest < 34.0,
		"every dog drinks at the trough from any side")
	for lv: String in ["barri", "beach", "street", "angels"]:
		game.level_id = lv
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for i in range(3):
			await physics_frame
		_check(m.HYDRANT_RADIUS + biggest < 42.0, "%s: every dog marks a hydrant from against it" % lv)
		var flat := lv == "angels"
		for hi in range(m.hydrants.size()):
			var hp: Vector2 = m.hydrants[hi].pos
			if flat:
				_check(not _solid(m, hp, 1), "%s: the skateboard %d at %s is walked over" % [lv, hi, hp])
				continue
			_check(_solid(m, hp, 2) or _solid(m, hp, 1), "%s: hydrant %d at %s is solid" % [lv, hi, hp])
			_check(m.blocker_bodies.has("hydrant_%d" % hi), "%s: hydrant %d's body is wreckable" % [lv, hi])
		for pp: Dictionary in m.park_props:
			var k := String(pp.kind)
			var solid := _solid(m, pp.pos, 1)
			if k in ["post", "rock", "trough", "log", "planter"]:
				_check(solid, "%s: the off-leash %s at %s is solid" % [lv, k, pp.pos])
			elif k == "dig":
				# (a shrub can stand against something solid; a dig never may)
				_check(not solid, "%s: the off-leash dig at %s stays walkable" % [lv, pp.pos])
		# a wrecked hydrant stops being solid
		if m.hydrants.size() > 0 and not flat:
			var hp0: Vector2 = m.hydrants[0].pos
			var CW: GDScript = load("res://systems/chase_wrecks.gd")
			var bl0: Dictionary = {}
			for bl: Dictionary in m.bypasser_blockers:
				if String(bl.get("id", "")) == "hydrant_0":
					bl0 = bl
			_check(not bl0.is_empty(), "%s: hydrant 0 has a blocker entry" % lv)
			if not bl0.is_empty():
				CW.wreck(m, bl0, Vector2.DOWN)
			await physics_frame
			_check(not _solid(m, hp0, 1), "%s: a wrecked hydrant is not solid" % lv)
		m.queue_free()
		await process_frame
	print("test_solid_props: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
