extends SceneTree
# Dog walkers keep off one another and off your human: they walked straight
# through each other down a bridge, and through your human anywhere. And what
# lies about for her to pick up lies where it can be seen: no letter of LEASH
# under a tree's crown.

const CLEAR := 22.0            # nearer than this one owner is drawn on another

var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


func _open(lv: String) -> Node2D:
	root.get_node("Game").level_id = lv
	seed(7)
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	await physics_frame
	return m


func _clear_pairs(m: Node2D) -> void:
	for p: Node in get_nodes_in_group("pairs"):
		p.free()
	m.pairs_cache = []
	m.pair_spawn_t = 1000.0


# La Rambla's crowd keeps to the promenade: they walked through the gate and
# across the dog park, and stood in a row against its back fence
func _tourists_turn_back() -> void:
	var m := await _open("street")
	m.human.global_position = m.gate_bench
	m.dog.global_position = m.gate_bench + Vector2(60.0, -40.0)
	m._enter_freedom()
	var out: Array[Node2D] = []
	for i in range(6):
		var t: Node2D = m._spawn_tourist(Vector2(m.walk_cx - 150.0 + 60.0 * float(i), m.GATE_Y + 160.0), -1.0)
		t.speed = 58.0
		out.append(t)
	var over := 0
	for k in range(900):
		await physics_frame
		for t: Node2D in out:
			if is_instance_valid(t) and t.global_position.y < float(m.GATE_Y):
				over += 1
	_check(over == 0, "no tourist walks into the dog park (%d frames past the gate)" % over)
	m.queue_free()
	await process_frame


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.quick_start = true
	root.get_node("Sfx").muted = true
	await _tourists_turn_back()
	for lv: String in ["girona", "eixample"]:
		var m := await _open(lv)
		_clear_pairs(m)
		m.human.global_position.y = -900.0
		m.dog.global_position.y = -960.0
		m.cam.global_position.y = -900.0
		for k in range(100):
			await physics_frame
		for way: float in [1.0, -1.0]:
			_clear_pairs(m)
			var y: float = m.human.global_position.y
			var a: Node2D = m._make_pair(Vector2(m.walk_cx, y + (-90.0 if way > 0.0 else 220.0)), Vector2.UP)
			var b: Node2D = m._make_pair(Vector2(m.walk_cx + 4.0, y - (100.0 if way > 0.0 else 220.0)),
				Vector2.UP if way > 0.0 else Vector2.DOWN)
			_check(a != null and b != null, "%s: two pairs to meet" % lv)
			if a == null or b == null:
				continue
			var least := INF
			for f in range(420):
				await physics_frame
				if not is_instance_valid(a) or not is_instance_valid(b):
					break
				# two put down on one spot need a moment to part
				if f > 90 or way < 0.0:
					least = minf(least, a.npc_owner.global_position.distance_to(b.npc_owner.global_position))
			_check(least >= CLEAR, "%s: owners %s stay off each other (%.0f px)" % [
				lv, "one behind the other" if way > 0.0 else "meeting", least])
		# one set down on your human's very spot is moved off it
		_clear_pairs(m)
		var c: Node2D = m._make_pair(m.human.global_position + Vector2(3.0, -120.0), Vector2.DOWN)
		_check(c != null, "%s: a pair to meet your human" % lv)
		var near := INF
		var dog_near := INF
		for f in range(240):
			if c == null or not is_instance_valid(c):
				break
			await physics_frame
			near = minf(near, c.npc_owner.global_position.distance_to(m.human.global_position))
			dog_near = minf(dog_near, c.npc_dog.global_position.distance_to(m.human.global_position))
		_check(near >= CLEAR, "%s: nobody walks through your human (%.0f px)" % [lv, near])
		_check(dog_near >= CLEAR, "%s: nor does their dog (%.0f px)" % [lv, dog_near])
		m.free()
		await process_frame
	for lv: String in ["eixample", "diagonal", "trail", "street", "atraccions"]:
		var m := await _open(lv)
		for l: Dictionary in m.word_letters:
			_check(not load("res://systems/solids.gd").blocked(m, l.pos, 15.0), "%s: %s lies on nobody and in nothing" % [lv, l.letter])
			for i in range(m.deco_pole_count):
				var kind: int = m.pole_tree(i)
				if kind != m.TREE_NONE:
					_check(m.poles[i].distance_to(l.pos) >= m._crown_r(kind, i),
						"%s: %s is out from under the trees" % [lv, l.letter])
		m.free()
		await process_frame
	# a tourist gives way as well, walking or stopped for a photograph
	var rambla := await _open("barri")
	for t: Node in get_nodes_in_group("tourists"):
		t.free()
	rambla.human.global_position.y = -900.0
	rambla.dog.global_position.y = -960.0
	rambla.cam.global_position.y = -900.0
	for photo: float in [0.0, 60.0]:
		var at: Vector2 = rambla.human.global_position
		var t: Node2D = rambla._spawn_tourist(at + Vector2(3.0, -110.0), 1.0)
		t.photo_t = photo
		var least := INF
		for f in range(240):
			await physics_frame
			if not is_instance_valid(t):
				break
			least = minf(least, t.global_position.distance_to(rambla.human.global_position))
		_check(least >= CLEAR and least < 200.0, "a tourist %s lets your human by (%.0f px)" % [
			"taking a photo" if photo > 0.0 else "walking", least])
		if is_instance_valid(t):
			t.free()
	rambla.free()
	await process_frame
	# lunch on the grass has people round it, and cannot be stood in
	var park := await _open("park")
	var lunches := 0
	for it: Dictionary in park.verge_items:
		if String(it["kind"]) == "picnic":
			lunches += 1
			_check(load("res://systems/solids.gd").blocked(park, it["pos"], 9.0), "nobody stands in the picnic at %s" % it["pos"])
	_check(lunches > 0, "El Parc has its picnics")
	park.free()
	print("test_walkers_make_room: %d checks, %s" % [_checks, "OK" if _failures == 0 else "%d FAILED" % _failures])
	quit(1 if _failures > 0 else 0)
