class_name IntroScenery
extends RefCounted

# What the films' places are made of: leafy crowns, hedges, clouds, light,
# smoke. Each is drawn once into a mesh and stamped after that, so a tree with
# three hundred points costs a film's frame one draw call. Never a stack of
# flat discs in their place: a disc reads as a disc at any size, and two of
# them see-through show each other's edges.
#
# Lit from the upper left, as every film is; `rim` puts a second, low light on
# the other side (a sunset, a fire).

static var _kept := {}


static func _mesh(key: Array, build: Callable) -> ArrayMesh:
	var k := key.hash()
	if _kept.size() > 400:
		_kept.clear()
	if not _kept.has(k):
		var b := SceneWalkies.Tris.new()
		build.call(b)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = b.pts
		arrays[Mesh.ARRAY_COLOR] = b.cols
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_kept[k] = m
	return _kept[k]


static func _h(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + 4.1) * 43758.5453, 1.0)


# leaves in the light: brighter and yellower by what they are, so a black
# wood against a sunset stays black
static func _sunlit(col: Color) -> Color:
	return Color(minf(1.0, col.r * 1.36 + 0.015), minf(1.0, col.g * 1.22 + 0.012), minf(1.0, col.b * 1.08))


# a clump of leaves: a round with a scalloped edge
static func _clump(at: Vector2, r: Vector2, turn: float, lobes: int) -> PackedVector2Array:
	var pts := PackedVector2Array([at])
	var n := lobes * 4
	for i in range(n + 1):
		var f := float(i) / float(n)
		pts.append(at + Vector2.from_angle(f * TAU + turn) * r * (0.90 + 0.12 * absf(sin(f * PI * float(lobes)))))
	return pts


# A crown of leaves about `at`, `r` its radii: clumps piled up, each lit on
# its upper left and shaded under, with a few leaves picked out. `sd` picks
# one of the shapes; `rim` is a colour for a low light from the right.
static func crown(c: CanvasItem, at: Vector2, r: Vector2, col: Color, sd := 0, rim := Color(0, 0, 0, 0)) -> void:
	var kind := posmod(sd, 7)
	var m := _mesh(["crown", kind, col, rim], func(b: SceneWalkies.Tris) -> void:
		var clumps: Array[Vector3] = []
		for i in range(9):
			var a := float(i) / 9.0 * TAU + float(kind)
			var out := 0.52 + 0.14 * _h(kind * 31 + i)
			clumps.append(Vector3(cos(a) * out, sin(a) * out * 0.9, 0.36 + 0.12 * _h(kind * 17 + i * 3)))
		clumps.append(Vector3(0.0, 0.0, 0.62))
		var under := col.darkened(0.30).lerp(Color(0.12, 0.14, 0.30), 0.14)
		var lit := _sunlit(col)
		for q in clumps:
			b.fan(_clump(Vector2(q.x, q.y), Vector2(q.z, q.z), q.x * 3.0, 9), under)
		for q in clumps:
			b.fan(_clump(Vector2(q.x - 0.045, q.y - 0.065), Vector2(q.z, q.z) * 0.86, q.x * 3.0 + 0.2, 8), col)
		if rim.a > 0.0:
			for q in clumps:
				if q.x > 0.15 and q.y < 0.35:
					b.fan(_clump(Vector2(q.x + q.z * 0.40, q.y - q.z * 0.12), Vector2(q.z * 0.42, q.z * 0.62), q.y * 5.0, 6), col.lerp(Color(rim, 1.0), rim.a * 0.55))
					b.fan(_clump(Vector2(q.x + q.z * 0.58, q.y - q.z * 0.16), Vector2(q.z * 0.20, q.z * 0.40), q.y * 5.0, 5), col.lerp(Color(rim, 1.0), rim.a))
		# the upper left of the crown catches the light, clump by clump
		for q in clumps:
			if q.x + q.y < 0.25:
				b.fan(_clump(Vector2(q.x - q.z * 0.26, q.y - q.z * 0.34), Vector2(q.z * 0.52, q.z * 0.40), q.y * 4.0, 6), lit)
		# a few leaves picked out, light on the shade and dark on the light
		for i in range(26):
			var a := _h(kind * 7 + i) * TAU
			var d := sqrt(_h(kind * 13 + i * 5)) * 0.78
			var p := Vector2(cos(a), sin(a)) * d
			var light := p.x + p.y > 0.0
			var ld := Vector2.from_angle(-0.7 + _h(i) * 1.2)
			b.tri(p - ld * 0.05, p + ld.orthogonal() * 0.017, p + ld * 0.05, col if light else under, col if light else under, col if light else under)
			b.tri(p - ld * 0.05, p - ld.orthogonal() * 0.017, p + ld * 0.05, col if light else under, col if light else under, col if light else under))
	c.draw_mesh(m, null, Transform2D(0.0, r, 0.0, at))


# A tree side on, its foot at `foot`: a trunk forking into its crown.
static func tree(c: CanvasItem, foot: Vector2, h: float, r: Vector2, col: Color, bark: Color, sd := 0, rim := Color(0, 0, 0, 0)) -> void:
	var top := foot - Vector2(0.0, h)
	var w := maxf(5.0, r.x * 0.085)
	c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-w * 1.35, 0), foot + Vector2(-w * 0.8, -h * 0.16),
		top + Vector2(-w * 0.7, 0), top + Vector2(-r.x * 0.42, -r.y * 0.35), top + Vector2(-r.x * 0.36, -r.y * 0.42), top + Vector2(0, -r.y * 0.12),
		top + Vector2(r.x * 0.36, -r.y * 0.46), top + Vector2(r.x * 0.44, -r.y * 0.38), top + Vector2(w * 0.7, 0),
		foot + Vector2(w * 0.8, -h * 0.16), foot + Vector2(w * 1.35, 0)]), bark)
	c.draw_colored_polygon(PackedVector2Array([foot + Vector2(w * 0.2, 0), top + Vector2(w * 0.15, 0), top + Vector2(w * 0.7, 0),
		foot + Vector2(w * 0.8, -h * 0.16), foot + Vector2(w * 1.35, 0)]), bark.darkened(0.25))
	crown(c, top - Vector2(0.0, r.y * 0.55), r, col, sd, rim)


# A Mediterranean umbrella pine: a leaning bare trunk, its limbs spreading
# like ribs under a wide flat crown of needles in layers.
static func umbrella(c: CanvasItem, foot: Vector2, h: float, w: float, col: Color, bark: Color, sd := 0) -> void:
	var lean := (_h(sd + 3) - 0.5) * w * 0.30
	var top := foot + Vector2(lean, -h)
	var bw := maxf(4.0, w * 0.045)
	c.draw_colored_polygon(PackedVector2Array([foot + Vector2(-bw, 0), foot.lerp(top, 0.55) + Vector2(-bw * 0.7 - lean * 0.12, 0),
		top + Vector2(-bw * 0.5, 0), top + Vector2(bw * 0.5, 0), foot.lerp(top, 0.55) + Vector2(bw * 0.7 - lean * 0.12, 0), foot + Vector2(bw, 0)]), bark)
	for k in range(5):
		var a := (float(k) - 2.0) / 2.0
		c.draw_line(top + Vector2(0, 6), top + Vector2(a * w * 0.62, -w * 0.15 - (1.0 - absf(a)) * w * 0.05), bark, bw * 0.75)
	var m := _mesh(["umbrella", posmod(sd, 5), col], func(b: SceneWalkies.Tris) -> void:
		var k := posmod(sd, 5)
		var under := col.darkened(0.32).lerp(Color(0.12, 0.14, 0.30), 0.12)
		var lit := _sunlit(col)
		var pads: Array[Vector3] = []
		for i in range(8):
			var u := (float(i) + 0.5) / 8.0 * 2.0 - 1.0
			pads.append(Vector3(u * 0.82, 0.04 - (1.0 - u * u) * 0.20 + _h(k * 5 + i) * 0.05, 0.25 + 0.07 * _h(k * 9 + i)))
		for q in pads:
			b.fan(_clump(Vector2(q.x, q.y + 0.03), Vector2(q.z, q.z * 0.50), q.x, 8), under)
		for q in pads:
			b.fan(_clump(Vector2(q.x - 0.02, q.y - 0.025), Vector2(q.z * 0.92, q.z * 0.40), q.x + 1.0, 8), col)
		for q in pads:
			if q.x < 0.55:
				b.fan(_clump(Vector2(q.x - 0.05, q.y - 0.07), Vector2(q.z * 0.56, q.z * 0.18), q.x + 2.0, 6), lit))
	c.draw_mesh(m, null, Transform2D(0.0, Vector2(w, w), 0.0, top + Vector2(0, -w * 0.15)))


# A clipped hedge along the ground from x0 to x1, `h` high.
static func hedge(c: CanvasItem, x0: float, x1: float, foot: float, h: float, col: Color, sd := 0) -> void:
	var x := x0
	var i := sd
	while x < x1:
		var r := h * (0.56 + 0.12 * _h(i))
		crown(c, Vector2(x, foot - h * 0.42), Vector2(r * 1.25, r), col, i)
		x += h * 0.72
		i += 1


# A cloud: heaped tops, a soft base, lit above and lilac under.
static func cloud(c: CanvasItem, at: Vector2, s: float, sd := 0, lit := Color(1.0, 0.99, 0.97), under := Color(0.84, 0.87, 0.95),
		alpha := 1.0) -> void:
	var m := _mesh(["cloud", posmod(sd, 5), lit, under, alpha], func(b: SceneWalkies.Tris) -> void:
		var k := posmod(sd, 5)
		var heaps: Array[Vector3] = []
		var peak := 0.34 + 0.30 * _h(k * 3 + 1)
		for i in range(7):
			var u := float(i) / 6.0 * 2.0 - 1.0
			var high := maxf(0.0, 1.0 - absf(u * 0.5 + 0.5 - peak) * 1.6)
			var r := 0.17 + 0.16 * high + 0.07 * _h(k * 7 + i)
			heaps.append(Vector3(u * 1.08 + 0.05 * _h(k + i), -0.06 - 0.24 * high * high, r))
		# one outline, so a see-through cloud shows none of what it is made of
		var top := PackedVector2Array()
		for i in range(61):
			var x := -1.32 + 2.64 * float(i) / 60.0
			var y := 0.0
			for q in heaps:
				var d := x - q.x
				if absf(d) < q.z:
					y = minf(y, q.y - sqrt(q.z * q.z - d * d))
			top.append(Vector2(x, y))
		for i in range(60):
			var p := top[i]
			var q := top[i + 1]
			var hp := clampf(-p.y / 0.55, 0.0, 1.0)
			var hq := clampf(-q.y / 0.55, 0.0, 1.0)
			var cp := Color(under.lerp(lit, pow(hp, 0.6)), alpha)
			var cq := Color(under.lerp(lit, pow(hq, 0.6)), alpha)
			b.quad4(p, q, Vector2(q.x, 0.0), Vector2(p.x, 0.0), cp, cq, Color(under, alpha * hq), Color(under, alpha * hp))
			# its underside goes to nothing, where a ruled base looked cut out
			b.quad4(Vector2(p.x, 0.0), Vector2(q.x, 0.0), Vector2(q.x * 0.94, 0.15), Vector2(p.x * 0.94, 0.15),
				Color(under, alpha * hp), Color(under, alpha * hq), Color(under, 0.0), Color(under, 0.0))
		# the heaps' own shade, inside the outline
		for j in range(1, 6):
			var q := heaps[j]
			var arc := PackedVector2Array()
			for i in range(9):
				var a := -1.0 + float(i) / 8.0 * 1.5
				arc.append(Vector2(q.x, q.y) + Vector2.from_angle(a) * q.z * 0.86)
			for i in range(8):
				if arc[i + 1].y > -0.03:
					break
				var w0 := 0.045 * sin(float(i) / 8.0 * PI)
				var w1 := 0.045 * sin(float(i + 1) / 8.0 * PI)
				var n0 := (arc[i] - Vector2(q.x, q.y)).normalized()
				var n1 := (arc[i + 1] - Vector2(q.x, q.y)).normalized()
				b.quad(arc[i], arc[i + 1], arc[i + 1] - n1 * w1, arc[i] - n0 * w0, Color(under, 0.7 * alpha)))
	c.draw_mesh(m, null, Transform2D(0.0, Vector2(s, s), 0.0, at))


# a round light fading out along a smooth curve: no edge, no steps
static func glow(c: CanvasItem, at: Vector2, r: float, col: Color, squash := 1.0) -> void:
	var m := _mesh(["glow"], func(b: SceneWalkies.Tris) -> void:
		b.bloom(Vector2.ZERO, Vector2.ONE, Color.WHITE))
	c.draw_mesh(m, null, Transform2D(0.0, Vector2(r, r * squash), 0.0, at), col)


# A lamp's beam from `at` along `dir`, `spread` wide at its far end, strongest
# at the lamp and gone by the end and at its two sides.
static func beam(c: CanvasItem, at: Vector2, dir: Vector2, spread: float, col: Color) -> void:
	var side := dir.normalized().orthogonal()
	var v := PackedVector2Array()
	var cs := PackedColorArray()
	for half: float in [-1.0, 1.0]:
		for i in range(6):
			var f0 := float(i) / 6.0
			var f1 := float(i + 1) / 6.0
			var a0 := Color(col, col.a * pow(1.0 - f0, 1.5))
			var a1 := Color(col, col.a * pow(1.0 - f1, 1.5))
			var m0 := at + dir * f0
			var m1 := at + dir * f1
			var e0 := m0 + side * half * (6.0 + spread * 0.5 * f0)
			var e1 := m1 + side * half * (6.0 + spread * 0.5 * f1)
			v.append_array([m0, m1, e1, m0, e1, e0])
			cs.append_array([a0, a1, Color(col, 0.0), a0, Color(col, 0.0), Color(col, 0.0)])
	RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), PackedInt32Array(), v, cs)


# a billow of smoke or steam: a scalloped cloud, its underside another colour
static func billow(c: CanvasItem, at: Vector2, r: float, col: Color, under: Color, a: float, turn := 0.0) -> void:
	if a <= 0.01:
		return
	c.draw_colored_polygon(IntroKit.cloud_shape(at, r, turn), Color(under, a))
	c.draw_colored_polygon(IntroKit.cloud_shape(at + Vector2(-0.05, -0.09) * r, r * 0.90, turn), Color(col, a))
	c.draw_colored_polygon(IntroKit.cloud_shape(at + Vector2(-0.20, -0.30) * r, r * 0.50, turn + 0.5), Color(col.lightened(0.18), a))


# a smooth closed outline through the points of `p`
static func smooth(p: PackedVector2Array, n := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := p.size()
	for i in range(m):
		var a := p[posmod(i - 1, m)]
		var b := p[i]
		var d := p[(i + 1) % m]
		var e := p[(i + 2) % m]
		for k in range(n):
			out.append(b.cubic_interpolate(d, a, e, float(k) / float(n)))
	return out


# a smooth open line through the points of `p`
static func ribbon_line(p: PackedVector2Array, n := 6) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(p.size() - 1):
		for k in range(n):
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], float(k) / float(n)))
	out.append(p[p.size() - 1])
	return out


# a limb, a horn, a tail: a smooth band along `spine`, `w` its half width at
# each point of it
static func ribbon(spine: PackedVector2Array, w: PackedFloat32Array, n := 6) -> PackedVector2Array:
	var line := PackedVector2Array()
	var wide := PackedFloat32Array()
	var m := spine.size()
	for i in range(m - 1):
		for k in range(n):
			var f := float(k) / float(n)
			line.append(spine[i].cubic_interpolate(spine[i + 1], spine[maxi(i - 1, 0)], spine[mini(i + 2, m - 1)], f))
			wide.append(lerpf(w[i], w[i + 1], f))
	line.append(spine[m - 1])
	wide.append(w[m - 1])
	var out := PackedVector2Array()
	var back := PackedVector2Array()
	for i in range(line.size()):
		var d := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		out.append(line[i] + d * wide[i])
		back.append(line[i] - d * wide[i])
	back.reverse()
	out.append_array(back)
	return out


# A palm side on: a ringed, slightly leaning trunk and a head of drooping
# feathered fronds, the far ones darker; `sway` moves the fronds' tips.
static func palm(c: CanvasItem, foot: Vector2, h: float, r: float, leaf: Color, bark: Color, sway := 0.0, sd := 0) -> void:
	var lean := (_h(sd + 5) - 0.5) * 0.22 * h
	var top := foot + Vector2(lean, -h)
	var w := r * 0.085
	var m := _mesh(["palm", posmod(sd, 4), bark, h, r], func(b: SceneWalkies.Tris) -> void:
		var n := int(h / (r * 0.10))
		for i in range(n):
			var u0 := float(i) / float(n)
			var u1 := float(i + 1) / float(n)
			var p0 := Vector2(lean * u0 * u0, -h * u0)
			var p1 := Vector2(lean * u1 * u1, -h * u1)
			var w0 := w * (1.25 - 0.45 * u0 + 0.5 * pow(1.0 - u0, 8.0))
			b.quad(p0 + Vector2(-w0, 0), p0 + Vector2(w0, 0), p1 + Vector2(w0 * 0.86, 0), p1 + Vector2(-w0 * 0.86, 0), bark)
			b.quad(p0 + Vector2(w0 * 0.25, 0), p0 + Vector2(w0, 0), p1 + Vector2(w0 * 0.86, 0), p1 + Vector2(w0 * 0.25, 0), bark.darkened(0.22))
			b.quad(p1 + Vector2(-w0 * 0.86, 0), p1 + Vector2(w0 * 0.86, 0), p1 + Vector2(w0 * 0.86, 2.5), p1 + Vector2(-w0 * 0.86, 2.5), bark.darkened(0.30)))
	c.draw_mesh(m, null, Transform2D(0.0, foot))
	for layer in range(2):
		var frond := _mesh(["frond", leaf, layer], func(b: SceneWalkies.Tris) -> void:
			var col := leaf.darkened(0.30) if layer == 0 else leaf
			var spine: Array[Vector2] = []
			for i in range(15):
				var u := float(i) / 14.0
				spine.append(Vector2(u, -0.34 * sin(u * 2.5) + 0.36 * u * u))
			for i in range(14):
				var a := spine[i]
				var d := (spine[i + 1] - a).normalized()
				var u := float(i) / 14.0
				var len := 0.25 * sin((0.14 + u * 0.80) * PI)
				for side: float in [-1.0, 1.0]:
					var tip := a + (d * 0.75 + d.orthogonal() * side * 0.55 + Vector2(0, 0.45)).normalized() * len
					var root := spine[i + 1].lerp(a, 0.05)
					b.tri(a, root, tip, col.darkened(0.12) if side < 0.0 else col, col, _sunlit(col) if side < 0.0 else col.darkened(0.15))
				b.line(a, spine[i + 1], _sunlit(col), 0.016 * (1.2 - u)))
		var count := 5 if layer == 0 else 7
		for i in range(count):
			var f := (float(i) + 0.5) / float(count) * 2.0 - 1.0
			var dir := 1.0 if f >= 0.0 else -1.0
			var up := (1.0 - absf(f)) * 1.05 - 0.12 + 0.10 * _h(sd * 7 + i + layer * 20)
			var sz := r * (0.88 + 0.22 * _h(sd * 3 + i * 5 + layer))
			var turn := -dir * up + sin(sway + float(i) * 1.7) * 0.03
			c.draw_mesh(frond, null, Transform2D(Vector2(dir, 0.0).rotated(turn) * sz * lerpf(0.55, 1.0, minf(1.0, absf(f) * 1.6)),
				Vector2(0.0, 1.0).rotated(turn) * sz, top))
	c.draw_mesh(_mesh(["dates", bark], func(b: SceneWalkies.Tris) -> void:
		b.oval(Vector2.ZERO, Vector2(1.5, 1.2), bark.darkened(0.25), 14)
		b.oval(Vector2(-0.2, -0.2), Vector2(1.1, 0.8), bark, 12)), null, Transform2D(0.0, Vector2(w, w), 0.0, top))
