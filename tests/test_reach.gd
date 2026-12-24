extends SceneTree

# WHERE SHE CAN GET TO, on every walk. Her own circle is flooded over the solid
# ground from the start line. She must not leave the world or walk out over the
# roofs, everything she is sent to must be somewhere she can reach (a frisbee
# lay on a roof, finds behind the house fronts), and what a walk says stands
# there (walk_stands) must stop her. Your human, who is wider, must have a way
# from the start to the gate, and no gap on the path that looks like a way
# through and is too tight for them (they jammed in the fair's turnstiles).
#
# Run (a share of the walks, or all of them):
#   godot --headless --fixed-fps 60 --path . --script res://tests/test_reach.gd -- --share=1/3

const G := 16.0
# how far past the house fronts' line she may stand: the wall is 6 px behind it
const PAST := 26.0
const HUMAN_R := 15.0
const TIGHT := 40.0      # a gap narrower than this, and they catch in it
const SHUT := 14.0       # ...unless it is plainly no gap at all

var LevelBuild: GDScript
var _seed := 0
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
	var share := [1, 1]
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--share="):
			share = [int(a.substr(8).get_slice("/", 0)), int(a.substr(8).get_slice("/", 1))]
		elif a.begins_with("--walk="):
			only = a.substr(7)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
	LevelBuild = load("res://world/level_build.gd")
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var i := 0
	for id: String in game.LEVELS:
		i += 1
		if id == "tutorial" or (only != "" and id != only) or i % int(share[1]) != int(share[0]) % int(share[1]):
			continue
		# the same walks every run: CI gives --seed=N, which main takes too.
		# Without it main's own run_seed is the clock's, and what hangs on that
		# (El Bosc's high stream) changes from run to run
		seed(hash(id) + _seed)
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for k in range(4):
			await physics_frame
		_walk(id, m)
		m.queue_free()
		await process_frame
	print("test_reach: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks == 0 else 0)


func _walk(id: String, m: Node2D) -> void:
	var space: PhysicsDirectSpaceState2D = m.get_world_2d().direct_space_state
	var bodies: Array[RID] = []
	for b: Node in m.find_children("*", "CharacterBody2D", true, false):
		bodies.append((b as CharacterBody2D).get_rid())
	var seen := {}
	var out := _flood(space, bodies, m.dog.global_position, m.dog.collision_radius(), seen)
	var his := {}
	_flood(space, bodies, m.human.global_position, HUMAN_R, his)
	var north := INF
	for n: Vector2i in his:
		if his[n]:
			north = minf(north, float(n.y) * G)
	# (the metro's ticket gates open for them)
	if id != "metro":
		_check(north < float(m.GATE_Y), "%s: your human has a way to the gate (they get to %.0f)" % [id, north])
	_check(out == Vector2.INF, "%s: she cannot leave the world (she did at %s)" % [id, out])
	if m.built:
		var worst := 0.0
		var where := Vector2.ZERO
		for n: Vector2i in seen:
			var p := Vector2(n) * G
			if not seen[n] or p.y > float(m.START_Y) or p.y < float(m.GATE_Y) + 100.0:
				continue
			var e: Vector2 = m.building_line(p.y)
			# (El Besòs' river side is grass and water, not a roof)
			var past := maxf(e.x - p.x, 0.0 if id == "besos" else p.x - e.y)
			if past > worst:
				worst = past
				where = p
		_check(worst <= PAST, "%s: she stays off the roofs (%.0f px past the fronts at %s)" % [id, worst, where])
	var things: Array = []
	if m.prize_pos.x < INF:
		things.append(["the prize", m.prize_pos, 28.0])
	for l: Dictionary in m.word_letters:
		things.append(["a letter", l.pos, 24.0])
	for f: Dictionary in m.finds:
		things.append(["a buried find", f.pos, 26.0])
	for h: Dictionary in m.hydrants:
		things.append(["a marking spot", h.pos, 40.0])
	for t: Vector2 in m.trees:
		things.append(["a tree", t, 60.0])
	for t: Vector2 in m.bins:
		things.append(["a bin", t, 40.0])
	for t: Vector2 in m.benches:
		things.append(["a bench", t, 40.0])
	for pp: Dictionary in m.park_props:
		things.append(["a " + String(pp.kind), pp.pos, 50.0])
	for t: Array in things:
		# (the metro's upper hall lies past ticket gates that open for her)
		if id == "metro" and (t[1] as Vector2).y < -3900.0:
			continue
		_check(_near(seen, t[1], t[2]), "%s: she can get to %s at %s" % [id, t[0], (t[1] as Vector2).round()])
	_gaps(id, m)
	_posts(id, m)
	_yard(id, m)
	_all_known(id, m)
	for st: Variant in m.walk_stands():
		var c: Vector2 = (st as Rect2).get_center() if st is Rect2 else Vector2(st.x, st.y)
		var pq := PhysicsPointQueryParameters2D.new()
		pq.position = c
		pq.collision_mask = 1
		pq.exclude = bodies
		_check(not space.intersect_point(pq, 1).is_empty(), "%s: what stands at %s stops her" % [id, c.round()])


# whether she stood within `reach` of p, give or take half a step of the flood
func _near(seen: Dictionary, p: Vector2, reach: float) -> bool:
	var c := Vector2i((p / G).round())
	var k := int(ceilf(reach / G)) + 1
	for y in range(-k, k + 1):
		for x in range(-k, k + 1):
			var n := c + Vector2i(x, y)
			if seen.get(n, false) and (Vector2(n) * G).distance_to(p) <= reach + G * 0.5:
				return true
	return false



# everybody who moves by hand steers by Solids: every body on the walk is in it
# (one inside another node was not, and people walked through it), and the
# strollers' way round what is solid ends up clear of it
func _all_known(id: String, m: Node2D) -> void:
	var solids: GDScript = load("res://systems/solids.gd")
	var npc: GDScript = load("res://entities/npc_figure.gd")
	for b: StaticBody2D in m.find_children("*", "StaticBody2D", true, false):
		if b.collision_layer & 1 == 0:
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or cs.disabled or not (cs.shape is RectangleShape2D or cs.shape is CircleShape2D):
				continue
			var xf: Transform2D = cs.global_transform
			if cs.shape is RectangleShape2D and absf(sin(xf.get_rotation() * 2.0)) > 0.01:
				continue
			var r: Rect2 = xf * cs.shape.get_rect()
			var known := false
			for s: Rect2 in solids.near(m, r.get_center().y):
				known = known or s.position.distance_to(r.position) < 1.5
			_check(known, "%s: the walkers know of the solid at %s" % [id, r])
			var c := r.get_center()
			# out on the walk, where strollers have their lines
			var e: Vector2 = m.walk_edges(c.y)
			if known and maxf(r.size.x, r.size.y) < 60.0 and c.y > float(m.GATE_Y) and c.x > e.x + 60.0 and c.x < e.y - 60.0:
				var x: float = c.x + npc.aside(m, c)
				for s: Rect2 in solids.near(m, c.y):
					_check(not s.grow(6.0).has_point(Vector2(x, c.y)), "%s: a stroller gets round %s clear of %s" % [id, r, s])


# what stands past the gate has its own room: no prop, bench or tree in the
# water, in another, or in what the walk's own drawing stands there
func _yard(id: String, m: Node2D) -> void:
	var LB: GDScript = load("res://world/level_build.gd")
	var water: int = load("res://world/surfaces.gd").S.WATER
	var stood: Array[Rect2] = []
	for st: Variant in m.walk_stands():
		stood.append(st if st is Rect2 else Rect2(st.x - st.z, st.y - st.z, st.z * 2.0, st.z * 2.0))
	var laid: Array[Rect2] = m.laid_in_yard()
	# her way home: straight down past your human's bench to the gate. The
	# bench once stopped her there, a step short of the leash
	var q := PhysicsShapeQueryParameters2D.new()
	var lane := RectangleShape2D.new()
	lane.size = Vector2(16.0, 160.0)
	q.shape = lane
	q.transform = Transform2D(0.0, Vector2(m.gate_bench.x, m.gate_bench.y + 30.0))
	q.collision_mask = 1 | 8
	q.exclude = [m.dog.get_rid(), m.human.get_rid()]
	for hit: Dictionary in m.get_world_2d().direct_space_state.intersect_shape(q):
		_check(hit.collider == m.gate_body, "%s: nothing in her way home at the gate (%s)" % [id, hit.collider.global_position])
	var at: Array = []
	for pp: Dictionary in m.park_props:
		if (pp.pos as Vector2).y < float(m.GATE_Y):
			at.append([String(pp.kind), pp.pos, 34.0])
	for b: Vector2 in LB.yard_benches(m):
		at.append(["bench", b, 24.0])
	for i in range(at.size()):
		var p: Vector2 = at[i][1]
		var why := "in the water" if int(m.surface_at(p)) == water else ""
		for r: Rect2 in stood:
			if r.grow(10.0).has_point(p):
				why = "in what stands at %s" % r
		for j in range(i):
			if p.distance_to(at[j][1]) < 24.0:
				why = "on the %s at %s" % [at[j][0], at[j][1]]
		for t: Vector2 in m.trees:
			if t.distance_to(p) < float(at[i][2]):
				why = "in the tree at %s" % t
		_check(why == "", "%s: the %s past the gate at %s is %s" % [id, at[i][0], p, why])
	for t: Vector2 in m.trees:
		for r: Rect2 in laid:
			_check(not r.has_point(t), "%s: no tree on what is laid at %s (%s)" % [id, r, t])


# What the leash can wind round is there to be seen: every post of it on the
# path stands on something solid. El Parc's lake had 36 with nothing there, and
# held her fast in open water; they let go of her now (Parc.tick_shore). The
# ends of El Bosc's fallen trunks are low enough to walk over.
func _posts(id: String, m: Node2D) -> void:
	var kinds: PackedInt32Array = m.leash.kinds()
	var space := m.get_world_2d().direct_space_state
	var c := CircleShape2D.new()
	c.radius = 14.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = c
	q.collision_mask = 1
	q.exclude = [m.dog.get_rid(), m.human.get_rid()]
	for i in range(m.leash.poles.size()):
		var p: Vector2 = m.leash.poles[i]
		var e: Vector2 = m.walk_edges(p.y)
		if kinds[i] != m.leash.K_POLE or (i >= m.shore_poles.x and i < m.shore_poles.y) \
				or p.x < e.x - 10.0 or p.x > e.y + 10.0:
			continue
		if id == "trail" and LevelBuild.TRAIL_LOGS.any(func(l: Array) -> bool: return absf(p.y - float(l[0])) < 20.0):
			continue
		q.transform = Transform2D(0.0, p)
		_check(not space.intersect_shape(q, 1).is_empty(), "%s: the leash's post at %s is something" % [id, p])


func _gaps(id: String, m: Node2D) -> void:
	var all: Array[Rect2] = []
	for st: Variant in m.walk_stands():
		var r: Rect2 = st if st is Rect2 else Rect2(st.x - st.z, st.y - st.z, st.z * 2.0, st.z * 2.0)
		var e: Vector2 = m.walk_edges(r.get_center().y)
		if r.get_center().y > float(m.GATE_Y) and r.get_center().x > e.x and r.get_center().x < e.y:
			all.append(r)
	for i in range(all.size()):
		for j in range(i + 1, all.size()):
			if minf(all[i].end.y, all[j].end.y) <= maxf(all[i].position.y, all[j].position.y):
				continue
			var gap := maxf(all[i].position.x, all[j].position.x) - minf(all[i].end.x, all[j].end.x)
			_check(gap < SHUT or gap >= TIGHT, "%s: your human fits between what stands at %s and %s (%.0f px)" % [
				id, all[i].get_center().round(), all[j].get_center().round(), gap])


# every step of a grid a circle can stand on and get to; where it left the
# world, or INF
func _flood(space: PhysicsDirectSpaceState2D, bodies: Array[RID], from: Vector2, radius: float, seen: Dictionary) -> Vector2:
	var sh := CircleShape2D.new()
	sh.radius = radius
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = sh
	q.collision_mask = 1
	q.exclude = bodies
	var start := Vector2i((from / G).round())
	var todo: Array[Vector2i] = [start]
	seen[start] = true
	var out := Vector2.INF
	while not todo.is_empty() and out == Vector2.INF:
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n := c + d
			if seen.has(n):
				continue
			var p := Vector2(n) * G
			if p.x < -420.0 or p.x > 1500.0 or p.y > 700.0 or p.y < -6000.0:
				out = p
				break
			q.transform = Transform2D(0.0, p)
			if not space.intersect_shape(q, 1).is_empty():
				seen[n] = false
				continue
			# (nor a wall too thin for her circle to touch from either side)
			if not space.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(c) * G, p, 1, bodies)).is_empty():
				continue
			seen[n] = true
			todo.append(n)
	return out
