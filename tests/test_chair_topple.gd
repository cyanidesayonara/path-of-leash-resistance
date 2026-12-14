extends SceneTree
# Terrace chairs give way (systems/chair_topple.gd): she runs into one at
# turbo (Mochi at her plain run), your
# human is hauled into one, or the leash hauls on one bent round it, and it
# goes over the way it was pushed, stops being solid and no longer holds the
# rope. Standing by one, walking past at your human's pace or a rope running
# straight past leave it up; a chair somebody sits on never goes over. Every
# chair on every walk with a terrace has a body to topple.

const LEVELS := ["street", "beach", "partit", "eixample", "poble", "blai", "sitges"]
const DT := 1.0 / 60.0

var CT: GDScript
var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _solid(m: Node2D, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	return not m.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _load(level: String) -> Node2D:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = level
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for i in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	return m


# a free chair, far from the start, the dog and your human parked beside it
# and still
func _free_chair(m: Node2D, skip: Array[int] = []) -> int:
	for ci in range(m.chairs.size()):
		if ci in skip or CT.taken(m, m.chairs[ci]) or CT.is_down(m, ci):
			continue
		return ci
	return -1


func _park(m: Node2D, ch: Vector2) -> void:
	m.dog.global_position = ch + Vector2(160.0, 0.0)
	m.human.global_position = ch + Vector2(-160.0, 40.0)
	m.chair_dog_last = m.dog.global_position
	m.chair_hum_last = m.human.global_position
	m.chair_dog_run = 0.0
	m.chair_hum_run = 0.0


func _run() -> void:
	root.get_node("Sfx").muted = true
	CT = load("res://systems/chair_topple.gd")
	for level: String in LEVELS:
		var m: Node2D = await _load(level)
		_check(not m.chairs.is_empty(), "%s has terrace chairs" % level)
		var idx: Array = CT.pole_index(m)
		for ci in range(m.chairs.size()):
			_check(int(idx[ci]) >= 0, "%s: chair %d has a body to topple" % [level, ci])
		for p: Vector2 in m.chairs_taken:
			_check(m.chairs.has(p), "%s: a seated chair %s is a chair" % [level, p])
		if level == "eixample":
			await _behaviour(m)
		if level == "blai":
			_check(not m.chairs_taken.is_empty(), "blai seats diners")
			var ch: Vector2 = m.chairs_taken[0]
			var ci: int = m.chairs.find(ch)
			_park(m, ch)
			m.dog.global_position = ch + Vector2(20.0, 0.0)
			m.chair_dog_last = ch + Vector2(26.0, 0.0)
			CT.tick(m, DT)
			_check(not CT.is_down(m, ci), "a chair somebody sits on stays up when she runs into it")
		m.queue_free()
		await physics_frame
	print("test_chair_topple: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)


func _behaviour(m: Node2D) -> void:
	var ci := _free_chair(m)
	var ch: Vector2 = m.chairs[ci]
	var pi: int = int(CT.pole_index(m)[ci])
	_check(_solid(m, ch), "a standing chair is solid")
	# standing beside it, still: nothing
	_park(m, ch)
	m.dog.global_position = ch + Vector2(23.0, 0.0)
	m.chair_dog_last = m.dog.global_position
	CT.tick(m, DT)
	CT.tick(m, DT)
	_check(not CT.is_down(m, ci), "a dog standing by a chair leaves it up")
	# running into it from the east: over it goes, westward
	m.chair_dog_last = ch + Vector2(31.0, 0.0)     # 8 px a frame, 480 px/s: turbo
	CT.tick(m, DT)
	_check(CT.is_down(m, ci), "running into a chair topples it")
	var w: Dictionary = m.wrecked.get("pole_%d" % pi, {})
	_check(not w.is_empty() and String(w["kind"]) == "chair", "it lies as a chair")
	_check(not w.is_empty() and (w["dir"] as Vector2).x < 0.0, "it falls the way she ran")
	_check(m.poles[pi].distance_to(ch) > 10000.0, "the leash no longer wraps it")
	await physics_frame
	_check(not _solid(m, ch), "a toppled chair is not solid")
	for f in range(20):
		CT.tick(m, DT)
	_check(float(w["t"]) >= 1.0, "it finishes falling without a chase ticking it")
	_check(int(m.chairs_toppled) == 1, "the walk counts it")

	# your human at a walk: stays up; hauled: over
	var c2 := _free_chair(m)
	var ch2: Vector2 = m.chairs[c2]
	_park(m, ch2)
	m.human.global_position = ch2 + Vector2(-26.0, 0.0)
	m.chair_hum_last = ch2 + Vector2(-27.5, 0.0)    # 90 px/s
	CT.tick(m, DT)
	_check(not CT.is_down(m, c2), "your human walking into a chair leaves it up")
	m.chair_hum_last = ch2 + Vector2(-30.0, 0.0)    # 240 px/s
	m.chair_hum_run = 0.0
	CT.tick(m, DT)
	_check(CT.is_down(m, c2), "your human hauled into a chair topples it")

	# the rope: running straight past a chair leaves it; bent round it, taut,
	# hauls it over toward the inside of the bend
	var c3 := _free_chair(m)
	var ch3: Vector2 = m.chairs[c3]
	_park(m, ch3)
	var lsh: Node2D = m.leash
	var n: int = lsh.pts.size()
	var a := ch3 + Vector2(-150.0, -60.0)
	var z := ch3 + Vector2(150.0, -60.0)
	var straight: Array[Vector2] = []
	for k in range(n):
		straight.append(a.lerp(z, float(k) / float(n - 1)) + Vector2(0.0, 60.0 - 23.0))
	lsh.pts = straight
	lsh.rest_len = lsh.used_length() / 1.08
	for f in range(30):
		CT.tick(m, DT)
	_check(not CT.is_down(m, c3), "a taut rope running straight past a chair leaves it up")
	var bent: Array[Vector2] = []
	var apex := ch3 + Vector2(0.0, 23.0)
	for k in range(n):
		var t := float(k) / float(n - 1)
		bent.append(a.lerp(apex, t * 2.0) if t <= 0.5 else apex.lerp(z, t * 2.0 - 1.0))
	lsh.pts = bent
	lsh.rest_len = lsh.used_length() / 1.08
	CT.tick(m, DT)
	_check(not CT.is_down(m, c3), "the rope does not topple a chair in one frame")
	for f in range(int(ceil(CT.ROPE_S / DT)) + 2):
		CT.tick(m, DT)
	_check(CT.is_down(m, c3), "a taut rope bent round a chair hauls it over")
	var w3: Dictionary = m.wrecked.get("pole_%d" % int(CT.pole_index(m)[c3]), {})
	_check(not w3.is_empty() and (w3["dir"] as Vector2).y < 0.0, "toward the inside of the bend")
	lsh.rest_len = lsh.used_length()

	# her heft: a plain run (330 px/s) is not enough for Millie, turbo is;
	# Mochi bowls one over at her plain run (277); Tito only at full turbo (617)
	var game: Node = root.get_node("Game")
	var was: String = game.dog
	for case: Array in [["millie", 5.5, false], ["millie", 8.0, true], ["mochi", 4.6, true],
			["tito", 8.0, false], ["tito", 10.2, true]]:
		game.dog = String(case[0])
		var cb := _free_chair(m)
		_check(cb >= 0, "a chair left for %s" % case[0])
		if cb < 0:
			break
		var chb: Vector2 = m.chairs[cb]
		_park(m, chb)
		m.dog.global_position = chb + Vector2(23.0, 0.0)
		m.chair_dog_last = chb + Vector2(23.0 + float(case[1]), 0.0)
		CT.tick(m, DT)
		_check(CT.is_down(m, cb) == bool(case[2]), "%s at %d px/s %s a chair over" % [case[0],
			int(float(case[1]) / DT), "knocks" if case[2] else "does not knock"])
	game.dog = was
