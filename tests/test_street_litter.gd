extends SceneTree

# What she ploughs through stays on the street:
#  1. litter, balls and a sign's fruit kicked hard at either side of the walk
#     never end up past the front she herself is stopped by
#  2. the dares ring only posts with room to run round, on every walk: not
#     El Mercat's columns, set into the corners of the stalls
#  3. the off-leash yard's back wall stands on its fence, not behind it

const Solids := preload("res://systems/solids.gd")

# a hall, bent streets, a coast path and a riverbank
const WALKS := ["market", "sarria", "vic", "ronda", "rain", "besos"]

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for w: String in WALKS:
		seed(4)
		game.level_id = w
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		await physics_frame
		_litter(m, w)
		if w == "market":
			_marks(m)
		if w == "besos":
			_lamps(m)
		_back_wall(m, w)
		m.queue_free()
		await process_frame
	print("test_street_litter: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _litter(m: Node2D, w: String) -> void:
	var space := m.get_world_2d().direct_space_state
	var out := 0
	var said := ""
	var tried := 0
	var y: float = m.START_Y - 100.0
	while y > m.GATE_Y + 100.0:
		var e: Vector2 = m.walk_edges(y)
		var mid := Vector2((e.x + e.y) * 0.5, y)
		y -= 170.0
		for side: float in [-1.0, 1.0]:
			var ray := PhysicsRayQueryParameters2D.create(mid, mid + Vector2(side * 900.0, 0.0), 1)
			if space.intersect_ray(ray).is_empty() or Solids.blocked(m, mid, 6.0):
				continue
			tried += 1
			var p := mid
			var v := Vector2(700.0 * side, 0.0)
			for _i in range(200):
				var was := p
				var went: Array = Solids.roll(m, p, p + v / 60.0, v, 6.0)
				p = went[0]
				v = (went[1] as Vector2).move_toward(Vector2.ZERO, 110.0 / 60.0)
				if was != p and not space.intersect_ray(PhysicsRayQueryParameters2D.create(was, p, 1)).is_empty():
					out += 1
					said = "%s to %s" % [was, p]
					break
	_check(tried > 20, "%s has fronts to kick at (%d)" % [w, tried])
	_check(out == 0, "%s: %d of %d went through a front (%s)" % [w, out, tried, said])
	# the real thing: a ball in the walk, sent at the wall
	for c: Node2D in get_nodes_in_group("cones"):
		if c.main != m:
			continue
		var from := Vector2((m.walk_edges(-600.0).x + m.walk_edges(-600.0).y) * 0.5, -600.0)
		c.global_position = from
		c.vel = Vector2(900.0, 0.0)
		c.dog.global_position = from + Vector2(0.0, 300.0)
		for _i in range(90):
			c._physics_process(1.0 / 60.0)
		var over := space.intersect_ray(PhysicsRayQueryParameters2D.create(from, c.global_position, 1))
		_check(over.is_empty(), "%s: a %s kicked at the wall stays in the street (x %.0f)" % [w, c.kind, c.global_position.x])
		break


func _marks(m: Node2D) -> void:
	var marks: GDScript = load("res://entities/dare_marks.gd")
	var LB: GDScript = load("res://world/level_build.gd")
	var kinds: PackedInt32Array = m.leash.kinds()
	var lit := 0
	for i in range(m.leash.poles.size()):
		if kinds[i] != m.leash.K_POLE:
			continue
		var p: Vector2 = m.leash.poles[i]
		var in_stall := false
		for blk: Rect2 in LB.MERCAT_BLOCKS:
			in_stall = in_stall or blk.grow(8.0).has_point(p)
		var ok: bool = marks.swingable(m, p)
		if in_stall:
			_check(not ok, "the stall's column at %s is not offered to swing round" % p)
		elif ok:
			lit += 1
	_check(lit > 0, "the hall still has a post to swing round (%d)" % lit)


# El Besòs's lamps stood against the flood wall, lit up and unswingable
func _lamps(m: Node2D) -> void:
	var marks: GDScript = load("res://entities/dare_marks.gd")
	for i in range(m.deco_pole_count):
		_check(marks.swingable(m, m.poles[i]), "she can run round El Besòs's lamp at %s" % m.poles[i])


func _back_wall(m: Node2D, w: String) -> void:
	var space := m.get_world_2d().direct_space_state
	var lo: float = m.freedom_lo
	var top := -INF
	for x in range(300, 1000, 50):
		var got := space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, lo + 1.0), Vector2(x, lo - 200.0), 1))
		if not got.is_empty():
			top = maxf(top, lo - float(got["position"].y))
	_check(top > -INF and top < 6.0, "%s: the back wall is on its fence (%.0f px behind it)" % [w, top])
