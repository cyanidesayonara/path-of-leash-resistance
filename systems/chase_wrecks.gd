class_name ChaseWrecks
extends RefCounted

const ShapeBatch := preload("res://systems/shape_batch.gd")

# Fallen wrecks left behind by plowing chase threats (sweeper, Dimoni, snowcat,
# flood): on impact an obstacle records a wreck, stops being solid, and lies
# fallen until it scrolls off the top of the screen.

const FALL_RATE := 4.5
const STANCHION_LEN := 30.0     # a queue stanchion lying down, foot to top


static func kind_of(id: String) -> String:
	if id.begins_with("pole_"):
		return "pole"
	if id.begins_with("hydrant_"):
		return "hydrant"
	if id.begins_with("bench_"):
		return "bench"
	if id.begins_with("fountain_"):
		return "fountain"
	if id.begins_with("tree_"):
		return "tree"
	return "prop"


static func _bl_rect(bl: Dictionary) -> Rect2:
	if bl.has("rect"):
		return bl["rect"]
	var c: Vector2 = bl["center"]
	var rr: float = float(bl["radius"])
	return Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0)


static func wreck(m: Node2D, bl: Dictionary, push_dir: Vector2) -> bool:
	var id := String(bl.get("id", ""))
	if id == "" or m.wrecked.has(id):
		return false
	var rect := _bl_rect(bl)
	var pos := rect.get_center()
	var dir := push_dir.normalized() if push_dir.length_squared() > 0.01 else Vector2(0.2, 1.0).normalized()
	m.wrecked[id] = {
		"id": id,
		"kind": kind_of(id),
		"pos": pos,
		"rect": rect,
		"dir": dir,
		"t": 0.0,
	}
	# a terrace chair is one of main's poles too: it lies as a chair
	# (systems/chair_topple.gd), read here without depending on that script
	if id.begins_with("pole_") and "chairs" in m and not m.chairs.is_empty():
		var pi := int(id.substr(5))
		if pi >= 0 and pi < m.poles.size() and m.chairs.has(m.poles[pi]):
			m.wrecked[id]["kind"] = "chair"
	if m.blocker_bodies.has(id) and is_instance_valid(m.blocker_bodies[id]):
		var body: StaticBody2D = m.blocker_bodies[id]
		body.collision_layer = 0
		body.collision_mask = 0
		return true
	var reach := maxf(rect.size.x, rect.size.y) * 0.5 + 8.0
	for ch: Node in m.get_children():
		if not (ch is StaticBody2D):
			continue
		var sb := ch as StaticBody2D
		if sb.collision_layer == 0:
			continue
		if sb.position.distance_to(pos) > reach:
			continue
		var big_wall := false
		for sc: Node in sb.get_children():
			if sc is CollisionShape2D and (sc as CollisionShape2D).shape is RectangleShape2D:
				var sz := ((sc as CollisionShape2D).shape as RectangleShape2D).size
				if sz.x > 500.0 or sz.y > 500.0:
					big_wall = true
					break
		if not big_wall:
			sb.collision_layer = 0
			sb.collision_mask = 0
	return true


static func tick(m: Node2D, delta: float) -> void:
	for w: Dictionary in m.wrecked.values():
		if bool(w.get("self_tick", false)):
			continue      # a terrace chair falls on ChairTopple's clock
		var t := float(w["t"])
		if t < 1.0:
			w["t"] = minf(1.0, t + delta * FALL_RATE)


static func draw(m: Node2D, b: ShapeBatch, vt: float, vb: float) -> void:
	for w: Dictionary in m.wrecked.values():
		var pos: Vector2 = w["pos"]
		if pos.y < vt - 80.0 or pos.y > vb + 80.0:
			continue
		var dir: Vector2 = w["dir"]
		var k := 1.0 - pow(1.0 - float(w["t"]), 2.0)
		var perp := Vector2(-dir.y, dir.x)
		match String(w["kind"]):
			"pole":
				b.circle(pos, 7.0, Color(0.16, 0.17, 0.19))
				b.circle(pos, 4.2, Color(0.32, 0.34, 0.36))
				var tip := pos + dir * (38.0 * k)
				b.line(pos + Vector2(2.0, 3.0), tip + Vector2(3.0, 4.0), Color(0.05, 0.06, 0.09, 0.24), 5.0)
				b.line(pos, tip, Color(0.20, 0.22, 0.25), 4.6)
				b.line(pos, tip, Color(0.38, 0.40, 0.44), 1.6)
				b.circle(tip, 5.5, Color(0.76, 0.78, 0.72, 0.85))
				for si in range(3):
					var sp := tip + dir * (5.0 + float(si) * 4.0) + perp * (float(si - 1) * 5.0)
					b.rect(Rect2(sp - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), Color(0.92, 0.94, 0.88, 0.7))
			"chair":
				# a terrace chair over on its back: the backrest flat on the
				# ground past the seat, the seat on edge, the legs in the air
				var lift := 1.0 - k
				var c := pos + dir * (6.0 * k)
				var half := perp * 6.5
				var seat_a := c - dir * 1.5
				var seat_z := c + dir * 2.5
				b.capsule(c - half + Vector2(1.5, 2.5), c + half + dir * 10.0 * k + Vector2(1.5, 2.5),
					6.0, Color(0.05, 0.06, 0.09, 0.18))
				var back_z := seat_z + dir * (11.0 * k)
				b.quad(seat_z - half, seat_z + half, back_z + half, back_z - half, Color(0.40, 0.30, 0.20))
				b.line(seat_z + dir * (3.5 * k) - half * 0.8, seat_z + dir * (3.5 * k) + half * 0.8, Color(0.30, 0.22, 0.14), 1.2)
				b.line(seat_z + dir * (7.5 * k) - half * 0.8, seat_z + dir * (7.5 * k) + half * 0.8, Color(0.30, 0.22, 0.14), 1.2)
				b.quad(seat_a - half, seat_a + half, seat_z + half, seat_z - half, Color(0.58, 0.44, 0.30))
				var leg := 9.0 * k + 3.0 * lift
				for side: float in [-0.85, 0.85]:
					var foot := seat_a + perp * (6.5 * side)
					b.line(foot, foot - dir * leg, Color(0.35, 0.27, 0.18), 1.8)
					b.circle(foot - dir * leg, 1.3, Color(0.25, 0.19, 0.12))
			"stanchion":
				# a queue's chrome stanchion on its side, its round foot up
				var tip := pos + dir * (STANCHION_LEN * k)
				b.line(pos + Vector2(1.5, 2.5), tip + Vector2(2.0, 3.0), Color(0.05, 0.06, 0.09, 0.22), 4.0)
				b.line(pos, tip, Color(0.46, 0.48, 0.52), 3.4)
				b.line(pos, tip, Color(0.86, 0.88, 0.92), 1.4)
				b.circle(pos, 6.5, Color(0.40, 0.42, 0.46))
				b.circle(pos, 4.0, Color(0.80, 0.82, 0.86))
				b.circle(tip, 3.2, Color(0.30, 0.32, 0.36))
			"hydrant":
				b.circle(pos, 6.5, Color(0.20, 0.21, 0.23, 0.55))
				var tip := pos + dir * (22.0 * k)
				b.line(pos + Vector2(1.5, 2.5), tip + Vector2(2.0, 3.0), Color(0.05, 0.06, 0.09, 0.24), 7.0)
				b.line(pos, tip, Color(0.18, 0.19, 0.21), 6.2)
				b.circle(tip, 3.6, Color(0.30, 0.32, 0.34))
			"bench":
				for si in range(3):
					var off := perp * (float(si - 1) * 9.0) + dir * (8.0 * k + float(si) * 4.0)
					var a := pos + off - perp * 14.0
					var c := pos + off + perp * 14.0 + dir * (3.0 * (si - 1))
					b.line(a + Vector2(1.5, 2.5), c + Vector2(1.5, 2.5), Color(0.05, 0.06, 0.09, 0.22), 4.5)
					b.line(a, c, Color(0.52, 0.37, 0.24), 4.0)
				for ei: float in [-13.0, 13.0]:
					var ep := pos + perp * ei + dir * (4.0 * k)
					b.rect(Rect2(ep - Vector2(3.5, 2.0), Vector2(7.0, 4.0)), Color(0.16, 0.16, 0.17))
			"fountain":
				b.circle(pos + dir * 10.0, 16.0 * k, Color(0.38, 0.58, 0.72, 0.45))
				b.circle(pos, 7.0, Color(0.42, 0.40, 0.38))
				var tip := pos + dir * (16.0 * k)
				b.circle(tip, 11.0, Color(0.56, 0.54, 0.50))
				b.circle(tip + dir * 3.0, 6.0, Color(0.34, 0.48, 0.58))
				for ci in range(4):
					var cp := tip + perp * (float(ci - 1.5) * 6.0) + dir * 6.0
					b.rect(Rect2(cp - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.62, 0.60, 0.56))
			"tree":
				b.circle(pos, 11.0, Color(0.46, 0.33, 0.20))
				b.circle(pos, 7.0, Color(0.68, 0.54, 0.36))
				var tip := pos + dir * (42.0 * k)
				b.line(pos, tip, Color(0.34, 0.24, 0.14), 10.0)
				b.circle(tip, 18.0, Color(0.22, 0.38, 0.18, 0.90))
				b.circle(tip - dir * 10.0 + perp * 8.0, 13.0, Color(0.28, 0.46, 0.22, 0.85))
			_:
				var r: Rect2 = w["rect"]
				var half_s := clampf(maxf(r.size.x, r.size.y) * 0.45, 10.0, 32.0)
				var mid := pos + dir * (10.0 * k)
				b.rect(Rect2(mid - Vector2(half_s * 0.6, half_s * 0.4), Vector2(half_s * 1.2, half_s * 0.8)),
					Color(0.26, 0.24, 0.22, 0.85))
				for pi in range(4):
					var pp := mid + perp * (float(pi - 1.5) * 8.0) + dir * (float(pi % 2) * 6.0)
					b.line(pp - perp * 6.0, pp + perp * 6.0 + dir * 3.0, Color(0.56, 0.44, 0.28), 3.0)
