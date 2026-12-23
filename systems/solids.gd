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
		if not m.child_entered_tree.is_connected(_on_child):
			m.child_entered_tree.connect(_on_child)
			m.child_exiting_tree.connect(_on_child)
	if not _dirty:
		return
	_dirty = false
	_bands.clear()
	for b: StaticBody2D in m.find_children("*", "StaticBody2D", true, false):
		if b.collision_layer & 1 == 0:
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


static func _on_child(n: Node) -> void:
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
