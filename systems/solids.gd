extends RefCounted
# Keeps everybody out of what is solid. The dog, your human and the riders are
# stopped by the physics; everyone else (walkers and their dogs, tourists, the
# park's dogs, Brutus) moves by hand, and each kept to its own list of what was
# in the way, so they walked through whatever that list had missed: alley walls
# at the gate, benches, lampposts. This reads the solid bodies themselves, so
# there is no list to forget.
#
# Static functions over main's state. The bodies are sorted once into bands
# down the walk, and again when main gains or loses one.

const BAND := 240.0
const TURNS := [0.0, 0.5, 1.0, 1.5, 1.8, 2.2, 2.7, -0.5, -1.0, -1.5, -1.8, -2.2]

static var _owner_id := 0
static var _dirty := true
static var _bands := {}          # band -> [[CollisionShape2D, body, body position, Rect2, is circle], ...]


static func _refresh(m: Node) -> void:
	if m.get_instance_id() != _owner_id:
		_owner_id = m.get_instance_id()
		_dirty = true
		# anywhere under main, not only its own children: a body inside another
		# node was missed, one on every walk, and people walked through it
		if m.is_inside_tree() and not m.get_tree().node_added.is_connected(_on_node):
			m.get_tree().node_added.connect(_on_node)
			m.get_tree().node_removed.connect(_on_node)
	if not _dirty:
		return
	_dirty = false
	_bands.clear()
	for b: StaticBody2D in m.find_children("*", "StaticBody2D", true, false):
		if b.collision_layer & 1 == 0 and not b.has_meta("seat"):
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or not (cs.shape is RectangleShape2D or cs.shape is CircleShape2D):
				continue
			var xf: Transform2D = cs.global_transform
			var r: Rect2 = xf * cs.shape.get_rect()
			# a rectangle turned at an angle: its bounding box reaches too far
			if cs.shape is RectangleShape2D and absf(sin(xf.get_rotation() * 2.0)) > 0.01:
				continue
			var e := [cs, b, b.global_position, r, cs.shape is CircleShape2D]
			for k in range(int(floorf(r.position.y / BAND)), int(floorf(r.end.y / BAND)) + 1):
				if not _bands.has(k):
					_bands[k] = []
				_bands[k].append(e)


static func _on_node(n: Node) -> void:
	if n is StaticBody2D:
		_dirty = true


# the solid bodies' boxes within a band of `y`, whichever are solid right now
static func near(m: Node, y: float) -> Array[Rect2]:
	_refresh(m)
	var out: Array[Rect2] = []
	var k := int(floorf(y / BAND))
	for j in [k - 1, k, k + 1]:
		for e: Array in _bands.get(j, []):
			if _live(e):
				var r := _rect(e)
				if not out.has(r):
					out.append(r)
	return out


static func _live(e: Array) -> bool:
	return is_instance_valid(e[0]) and is_instance_valid(e[1]) and not (e[0] as CollisionShape2D).disabled


# where the body is now: the few that move (a van, a train's doors) are read live
static func _rect(e: Array) -> Rect2:
	var r: Rect2 = e[3]
	r.position += (e[1] as Node2D).global_position - (e[2] as Vector2)
	return r


# `p` moved the shortest way clear of every solid by `reach`
static func push_out(m: Node, p: Vector2, reach: float) -> Vector2:
	_refresh(m)
	for _pass in range(3):
		var was := p
		for e: Array in _bands.get(int(floorf(p.y / BAND)), []):
			if not _live(e):
				continue
			var r := _rect(e)
			var g := r.grow(reach)
			if not g.has_point(p):
				continue
			if bool(e[4]):
				var c := r.get_center()
				var d := p - c
				var need := r.size.x * 0.5 + reach
				if d.length() < need:
					p = c + (d.normalized() if d.length() > 0.01 else Vector2.DOWN) * need
				continue
			var w := p.x - g.position.x
			var ea := g.end.x - p.x
			var n := p.y - g.position.y
			var s := g.end.y - p.y
			var least := minf(minf(w, ea), minf(n, s))
			if least == w:
				p.x = g.position.x
			elif least == ea:
				p.x = g.end.x
			elif least == n:
				p.y = g.position.y
			else:
				p.y = g.end.y
		if p == was:
			break
	return p


# the solid `p` is within `reach` of, or an empty rect
static func _hit(m: Node, p: Vector2, reach: float) -> Rect2:
	_refresh(m)
	for e: Array in _bands.get(int(floorf(p.y / BAND)), []):
		if not _live(e):
			continue
		var r := _rect(e)
		if not r.grow(reach).has_point(p):
			continue
		if bool(e[4]) and p.distance_to(r.get_center()) >= r.size.x * 0.5 + reach:
			continue
		return r
	return Rect2()


static func hit(m: Node, p: Vector2, reach: float) -> Rect2:
	return _hit(m, p, reach)


static func blocked(m: Node, p: Vector2, reach: float) -> bool:
	return _hit(m, p, reach).has_area()


# one step of `dist` from `from` toward `to`, round whatever solid is in the way
static func step_to(m: Node, from: Vector2, to: Vector2, dist: float, reach: float) -> Vector2:
	if from.distance_to(to) <= dist:
		return to
	var at := push_out(m, from, reach)
	var way := (to - at).normalized()
	# look a little past the step, or the turn comes only once they touch
	var probe := maxf(dist, 3.0)
	var hit := _hit(m, at + way * probe, reach - 0.5)
	if not hit.has_area():
		return at + way * dist
	var side := -signf(way.cross(hit.get_center() - at))
	if side == 0.0:
		side = 1.0
	for a: float in TURNS:
		var d := way.rotated(a * side)
		if not blocked(m, at + d * probe, reach - 0.5):
			return at + d * dist
	return at


# Loose things (kicked litter, a sign's fruit) from `from` to `to`, bouncing
# off what is solid on the way: litter ended up on the roofs. Asks the physics
# rather than the bands, because the building fronts are thin lines, which the
# bands leave out. Returns [where it got to, its speed after].
const BOUNCE := 0.45


static func roll(m: Node2D, from: Vector2, to: Vector2, vel: Vector2, reach: float) -> Array:
	var p := from
	var left := to - from
	var space := m.get_world_2d().direct_space_state
	for _i in range(3):
		var dist := left.length()
		if dist < 0.01:
			break
		var way := left / dist
		var ray := PhysicsRayQueryParameters2D.create(p, p + way * (dist + reach), 1)
		var got := space.intersect_ray(ray)
		if got.is_empty():
			# dead on a joint a ray can slip between: ask again beside it
			var beside := way.orthogonal() * 0.8
			ray.from += beside
			ray.to += beside
			got = space.intersect_ray(ray)
		if got.is_empty():
			return [p + left, vel]
		var n: Vector2 = got["normal"]
		# on the joint between two lengths of wall it can answer sideways on
		if n.dot(way) > -0.05:
			n = -way
		var go := maxf(0.0, p.distance_to(got["position"]) - reach)
		p += way * go
		left = (left - way * go).bounce(n) * BOUNCE
		if vel.dot(n) < 0.0:
			vel = vel.bounce(n) * BOUNCE
	return [p, vel]


# Whether she can run all the way round a post at `c`, close in: a post set
# into a stall, or with no room behind it, is not one to swing round.
const RING_STEPS := 16


static func can_circle(m: Node2D, c: Vector2, out := 25.0, reach := 10.0) -> bool:
	_refresh(m)
	var space := m.get_world_2d().direct_space_state
	var disc := CircleShape2D.new()
	disc.radius = reach
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = disc
	q.collision_mask = 1
	# a tree in a wide tub is run round further out
	for e: Array in _bands.get(int(floorf(c.y / BAND)), []):
		var r := _rect(e) if _live(e) else Rect2()
		if r.has_area() and r.get_center().distance_squared_to(c) < 9.0:
			var half := r.size.x * 0.5 if bool(e[4]) else r.size.length() * 0.5
			out = maxf(out, half + reach + 2.0)
	for k in range(RING_STEPS):
		q.transform = Transform2D(0.0, c + Vector2.from_angle(TAU * float(k) / float(RING_STEPS)) * out)
		if not space.intersect_shape(q, 1).is_empty():
			return false
	return true
