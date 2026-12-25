class_name ShapeBatch
extends RefCounted

# Merges a run of filled circles, polygons, rects and wide lines into ONE draw
# call. The Compatibility renderer gives every circle and polygon its own draw
# call, and starts a new one whenever a rect follows a line or the other way
# round, and draw calls are what the web build pays for.
#
# The vertices are the engine's own. draw_circle is a 64-segment fan around
# the centre (RendererCanvasCull::canvas_item_add_ellipse), draw_line with a
# width is a quad offset by half the width along the normal, a filled
# draw_rect is its four corners, and draw_colored_polygon is triangulated by
# Geometry2D.triangulate_polygon. Each is rebuilt here with the same 32-bit
# float operations in the same order (Vector2 methods run the engine's own
# code), and shapes are submitted in the order they were added, so the picture
# is the same pixel for pixel: tests/test_shape_batch.gd renders both ways
# and compares.
#
# Two ways to use it:
# - explicitly: b.circle(), b.rect(), b.line(), b.polygon(), then b.flush()
# - as a stand-in canvas: ShapeBatch.new(self) has draw_circle, draw_rect,
#   draw_line, draw_colored_polygon and draw_set_transform with the
#   CanvasItem signatures, so a drawing function that takes `c` can be handed
#   the batch unchanged. Whatever it cannot reproduce exactly - outlined
#   rects, lines with the default width of -1 (real GL lines, not triangles),
#   antialiasing, textures - flushes what is queued and goes straight to the
#   canvas, so order and pixels are kept either way.
# The batch is drawn where flush() is called, under the draw_set_transform in
# force at that moment; the stand-in's draw_set_transform flushes first.
# Anything else the function draws (text, arcs) must go to the real canvas,
# after a flush().

const SEGMENTS := 64
# With `lod` on, a circle gets only as many sides as keep its rim within this
# many pixels of the true circle: 8 for a 2 px dot, 19 at 10 px, all 64 from
# about 110 px. A sign or a lawn of small discs is most of a million vertices
# a redraw at 64 sides each, for detail no screen can show.
const LOD_SAG := 0.15
const LOD_MIN := 8
# a distance crowd mark: 8 sides, not the engine's circle. circle() stays the
# 64-segment fan that matches draw_circle; this one is for hundreds of dots
const COARSE := 8

# One circle as the engine builds it, laid out as a plain triangle list (the
# centre, then two neighbouring rim points, for each of the 64 segments):
# angle = i * (TAU / 64) in 32-bit floats, cos and sin rounded to 32 bits.
# circle() moves it into place with one Transform2D multiply, native code, so
# a batched circle costs a few microseconds of script instead of a loop over
# its 192 vertices.
static var _unit_fan := PackedVector2Array()
static var _coarse_fan := PackedVector2Array()
static var _half_buf := PackedByteArray([0, 0])

static var stats = null
var canvas: CanvasItem
# fewer sides for small circles (LOD_SAG). Off by default: circle() then
# matches draw_circle pixel for pixel, which tests/test_shape_batch.gd checks
var lod := world_lod
# what a new batch starts with. main turns it on round everything it draws of
# the walk (main._draw, the ground, edge and off-leash layers), so the batches
# each walk's own code makes along the way are drawn no finer than a walk shows
static var world_lod := false
# A batch with no canvas records, to be replayed later (append_to): its shapes,
# and in their place among them every call only a canvas can make (text,
# arcs, outlines, a transform), with its arguments. A replay makes the same
# calls in the same order, so it draws what drawing live would have.
# Each entry: [shapes queued before it, method, arguments].
var _ops: Array = []
# unit fans by side count, built as needed
static var _lod_fans := {}
# a triangle list: every three points are a triangle, drawn in order
var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _fill := PackedColorArray()
var _fan_fill := PackedColorArray()
var _quad_fill := PackedColorArray()
var _coarse_fill := PackedColorArray()

# a rect as two triangles, (0,0) (1,0) (1,1) and (0,0) (1,1) (0,1); read only
static var UNIT_QUAD := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)])


func _init(ci: CanvasItem = null) -> void:
	canvas = ci
	_fan_fill.resize(SEGMENTS * 3)
	_quad_fill.resize(6)
	_coarse_fill.resize(COARSE * 3)


static func _build_unit() -> void:
	var f := PackedFloat32Array([TAU / SEGMENTS, 0.0, 0.0, 0.0])
	var step := f[0]
	var rim := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		f[1] = i * step
		var angle := f[1]
		rim.append(Vector2(cos(angle), sin(angle)))
	for i in range(SEGMENTS):
		_unit_fan.append(Vector2.ZERO)
		_unit_fan.append(rim[i])
		_unit_fan.append(rim[i + 1])


# the renderer stores a line's colour as half floats (a primitive's
# per-point colours), so the same value has to arrive here rounded that way
static func _as_half(c: Color) -> Color:
	var out := c
	for i in range(4):
		_half_buf.encode_half(0, c[i])
		out[i] = _half_buf.decode_half(0)
	return out


func _add_colors(color: Color, n: int) -> void:
	if _fill.size() != n:
		_fill.resize(n)
	_fill.fill(color)
	_colors.append_array(_fill)


# draw_circle(pos, radius, color), filled
func circle(pos: Vector2, radius: float, color: Color) -> void:
	if lod:
		var n := lod_sides(radius)
		if n < SEGMENTS:
			var fan: PackedVector2Array = _lod_fans.get(n, PackedVector2Array())
			if fan.is_empty():
				fan = _build_fan(n)
				_lod_fans[n] = fan
			_points.append_array(Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), pos) * fan)
			_add_colors(color, n * 3)
			return
	if _unit_fan.is_empty():
		_build_unit()
	# The engine computes cos * radius, then adds the centre, in 32-bit floats.
	# This transform's x row is (radius, 0) and its y row (0, radius), so it
	# does exactly that: radius * cos + 0 * sin, plus the centre.
	_points.append_array(Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), pos) * _unit_fan)
	_fan_fill.fill(color)
	_colors.append_array(_fan_fill)


# Axis-aligned filled ellipse, batched with no draw_set_transform flush.
func ellipse(pos: Vector2, rx: float, ry: float, color: Color) -> void:
	if lod:
		var n := lod_sides(maxf(rx, ry))
		if n < SEGMENTS:
			var fan: PackedVector2Array = _lod_fans.get(n, PackedVector2Array())
			if fan.is_empty():
				fan = _build_fan(n)
				_lod_fans[n] = fan
			_points.append_array(Transform2D(Vector2(rx, 0.0), Vector2(0.0, ry), pos) * fan)
			_add_colors(color, n * 3)
			return
	if _unit_fan.is_empty():
		_build_unit()
	_points.append_array(Transform2D(Vector2(rx, 0.0), Vector2(0.0, ry), pos) * _unit_fan)
	_fan_fill.fill(color)
	_colors.append_array(_fan_fill)


# Same placement as circle(), eight sides instead of 64. A crowd of these stays
# one draw call and does not spend the frame building full circles.
func coarse(pos: Vector2, radius: float, color: Color) -> void:
	if _coarse_fan.is_empty():
		_build_coarse()
	_points.append_array(Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), pos) * _coarse_fan)
	_coarse_fill.fill(color)
	_colors.append_array(_coarse_fill)


# how many sides keep a circle of this radius within LOD_SAG of round
static func lod_sides(radius: float) -> int:
	if radius <= LOD_SAG * 2.0:
		return LOD_MIN
	return clampi(ceili(PI / acos(1.0 - LOD_SAG / radius)), LOD_MIN, SEGMENTS)


static func _build_fan(n: int) -> PackedVector2Array:
	var step := TAU / float(n)
	var fan := PackedVector2Array()
	for i in range(n):
		fan.append(Vector2.ZERO)
		fan.append(Vector2(cos(float(i) * step), sin(float(i) * step)))
		fan.append(Vector2(cos(float(i + 1) * step), sin(float(i + 1) * step)))
	return fan


static func _build_coarse() -> void:
	var step := TAU / float(COARSE)
	var rim := PackedVector2Array()
	for i in range(COARSE + 1):
		var angle := float(i) * step
		rim.append(Vector2(cos(angle), sin(angle)))
	for i in range(COARSE):
		_coarse_fan.append(Vector2.ZERO)
		_coarse_fan.append(rim[i])
		_coarse_fan.append(rim[i + 1])


# draw_rect(r, color), filled. The engine's corners are position,
# position + (w, 0), position + size and position + (0, h); the unit square
# scaled by (w, h) and moved to position gives the same sums in 32 bits
# (w * 1 + 0 * h + x), in one native multiply.
func rect(r: Rect2, color: Color) -> void:
	_points.append_array(Transform2D(Vector2(r.size.x, 0.0), Vector2(0.0, r.size.y), r.position) * UNIT_QUAD)
	_quad_fill.fill(color)
	_colors.append_array(_quad_fill)


# draw_line(from, to, color, width) for width >= 0
func line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	assert(width >= 0.0, "ShapeBatch.line: a width of -1 is a GL line; draw it directly")
	var dir := (from - to).orthogonal().normalized()
	var t := dir * width * 0.5
	var a := from + t
	var c := to - t
	_points.append(a)
	_points.append(from - t)
	_points.append(c)
	_points.append(a)
	_points.append(c)
	_points.append(to + t)
	_quad_fill.fill(_as_half(color))
	_colors.append_array(_quad_fill)


# Four corners in order, as draw_rect's two triangles (a b c, then a c d), so
# a rect given by its corners draws the same pixels as rect(). A slanted one
# is a strip that follows a bend.
func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
	_points.append(a)
	_points.append(b)
	_points.append(c)
	_points.append(a)
	_points.append(c)
	_points.append(d)
	_quad_fill.fill(color)
	_colors.append_array(_quad_fill)


# a rounded bar from a to b, radius r: a body, a limb, a case. One line and
# its two round ends, batched like any shape. A see-through one (a shadow) is
# one outline, so that nothing in it is laid twice: a post's shadow was darker
# at its foot and its tip than along it.
func capsule(a: Vector2, b: Vector2, r: float, color: Color) -> void:
	if color.a < 1.0 and a.distance_squared_to(b) > 0.0001:
		var half := maxi((lod_sides(r) if lod else SEGMENTS) / 2, 3)
		var from := (b - a).angle() + PI / 2.0
		var rim := PackedVector2Array()
		for i in range(half + 1):
			rim.append(a + Vector2.from_angle(from + PI * float(i) / float(half)) * r)
		for i in range(half + 1):
			rim.append(b + Vector2.from_angle(from + PI + PI * float(i) / float(half)) * r)
		var mid := (a + b) * 0.5
		for i in range(rim.size()):
			_points.append_array(PackedVector2Array([mid, rim[i], rim[(i + 1) % rim.size()]]))
		_add_colors(color, rim.size() * 3)
		return
	if a.distance_squared_to(b) > 0.0001:
		line(a, b, color, r * 2.0)
	circle(a, r, color)
	circle(b, r, color)


# An open stroked arc built from batched line segments (no batch break).
func arc(center: Vector2, radius: float, start_angle: float, end_angle: float,
		point_count: int, color: Color, width: float) -> void:
	if point_count < 2:
		return
	var steps := point_count - 1
	var span := end_angle - start_angle
	var prev := center + Vector2(cos(start_angle), sin(start_angle)) * radius
	for i in range(1, point_count):
		var a := start_angle + span * (float(i) / float(steps))
		var cur := center + Vector2(cos(a), sin(a)) * radius
		line(prev, cur, color, width)
		prev = cur


# draw_colored_polygon(points, color)
func polygon(points: PackedVector2Array, color: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(points)
	if tri.is_empty():
		return        # the engine draws nothing for a degenerate polygon either
	for i in tri:
		_points.append(points[i])
	_add_colors(color, tri.size())


# draw_polygon(points, colors): a colour at each corner, blended across the
# shape by the GPU, so a lit face can shade into its dark with no steps
func shaded(points: PackedVector2Array, colors: PackedColorArray) -> void:
	var tri := Geometry2D.triangulate_polygon(points)
	if tri.is_empty():
		return
	for i in tri:
		_points.append(points[i])
		_colors.append(colors[i])


# Rows of points, `n` to a row, with a colour at each: the sheet between them,
# blended by the GPU. A rounded form (entities/form.gd) is one.
# This is most of what an animal costs to draw, so each corner is read once.
func grid(pts: PackedVector2Array, n: int, cols: PackedColorArray) -> void:
	var rows := pts.size() / n
	var at := _points.size()
	var more := maxi(rows - 1, 0) * (n - 1) * 6
	_points.resize(at + more)
	_colors.resize(at + more)
	var k := 0
	for r in range(rows - 1):
		var a := pts[k]
		var c := pts[k + n]
		var ca := cols[k]
		var cc := cols[k + n]
		for i in range(n - 1):
			k += 1
			var b := pts[k]
			var d := pts[k + n]
			var cb := cols[k]
			var cd := cols[k + n]
			_points[at] = a
			_points[at + 1] = b
			_points[at + 2] = d
			_points[at + 3] = a
			_points[at + 4] = d
			_points[at + 5] = c
			_colors[at] = ca
			_colors[at + 1] = cb
			_colors[at + 2] = cd
			_colors[at + 3] = ca
			_colors[at + 4] = cd
			_colors[at + 5] = cc
			a = b
			c = d
			ca = cb
			cc = cd
			at += 6
		k += 1


# the same sheet, two points to a row, in one colour: an outline
func ribbon(pts: PackedVector2Array, color: Color) -> void:
	var rows := pts.size() / 2
	if rows < 2:
		return
	var at := _points.size()
	_points.resize(at + (rows - 1) * 6)
	var a := pts[0]
	var b := pts[1]
	for r in range(1, rows):
		var c := pts[r * 2]
		var d := pts[r * 2 + 1]
		_points[at] = a
		_points[at + 1] = b
		_points[at + 2] = d
		_points[at + 3] = a
		_points[at + 4] = d
		_points[at + 5] = c
		a = c
		b = d
		at += 6
	_add_colors(color, (rows - 1) * 6)


# A rigid part of a figure (a head and its hat, a body in its shirt), drawn
# once for each way it may face and put down after that with one native
# multiply: a walk has twenty people on screen and most of each is the same
# from frame to frame. `key` says everything it looks like but where it is and
# which way it faces; `build(batch, facing)` draws it round the origin. It is
# turned the last few degrees from the nearest of TURNS drawings, so it moves
# smoothly while the light stays put. The oldest goes when RIGID_MAX are kept.
# A part a few pixels wide, in many poses, can do with fewer `turns`.
const TURNS := 32
const RIGID_MAX := 400
static var _rigid := {}
# legs and other small parts, which come in many poses, kept apart so they do
# not push the heads out
static var _rigid_small := {}


func rigid(key: int, at: Vector2, facing: Vector2, build: Callable, small := false, turns := TURNS) -> void:
	var angle := facing.angle()
	var turn := posmod(roundi(angle / TAU * turns), turns)
	var near := TAU * float(turn) / float(turns)
	var k := key * TURNS + turn
	var pool := _rigid_small if small else _rigid
	var kept: Variant = pool.get(k)
	if kept == null:
		var b := ShapeBatch.new()
		b.lod = true
		build.call(b, Vector2.from_angle(near))
		if pool.size() >= (RIGID_MAX * 3 if small else RIGID_MAX):
			for oldest: int in pool:
				pool.erase(oldest)
				break
		kept = [b._points, b._colors]
		pool[k] = kept
	_points.append_array(Transform2D(angle - near, at) * (kept[0] as PackedVector2Array))
	_colors.append_array(kept[1])


# A shape built once as a triangle list round the origin, put down by `xf`:
# one native multiply per copy, for a figure repeated by the hundred (a paving
# tile's relief) that polygon() would triangulate again every time.
func stamp(tris: PackedVector2Array, xf: Transform2D, color: Color) -> void:
	_points.append_array(xf * tris)
	_add_colors(color, tris.size())


# A soft band across a strip: rows of points (left to right, the same count in
# each row) with a colour per row, blended between rows by the GPU. Rows
# fading to an alpha of zero at the strip's edges give a light or a sheen with
# no hard edge and no steps. `row_alpha` scales each row's colour; each row is
# `pts[r * n .. r * n + n)`. A column's alpha may also fade: `col_alpha`
# multiplies each column (empty means all ones).
func band(pts: PackedVector2Array, n: int, color: Color, row_alpha: PackedFloat32Array, col_alpha := PackedFloat32Array()) -> void:
	var rows := pts.size() / n
	for r in range(rows - 1):
		for i in range(n - 1):
			var a := r * n + i
			var q := [a, a + 1, a + n + 1, a, a + n + 1, a + n]
			for v: int in q:
				_points.append(pts[v])
				var ca := 1.0 if col_alpha.is_empty() else col_alpha[v % n]
				_colors.append(Color(color.r, color.g, color.b, color.a * row_alpha[v / n] * ca))


# A soft round light: `color` at the centre fading smoothly to nothing at
# `radius`. Stacked flat discs show their edges as rings; this is a few ring
# strips whose vertex colours the GPU blends, so the falloff has no steps, and
# it joins the batch's one draw call like any other shape. The falloff is
# 1 - smoothstep: flat at the centre, easing out to nothing at the rim. `core`
# (0..1) holds full strength out to that fraction of the radius first.
# Two meshes: a pool of light wants its full circle, a lamp's small halo
# a few pixels across does not, and a dozen of them are drawn every frame.
const GLOW_SMALL_R := 48.0
const GLOW_MESHES := [[32, 6], [16, 4]]   # [segments, rings]
# each mesh's unit glow as a triangle list (a centre fan, then a quad strip
# per ring), and the ring each vertex lies on, built once
static var _glow_unit: Array[PackedVector2Array] = []
static var _glow_ring: Array[PackedInt32Array] = []
# the vertex colours of a glow, by mesh, colour and core: lamps share one,
# and a pulsing glow comes back to the same few
static var _glow_cols := {}
const GLOW_CACHE := 96


static func _build_glow() -> void:
	for mesh: Array in GLOW_MESHES:
		var segs: int = mesh[0]
		var rings: int = mesh[1]
		var unit := PackedVector2Array()
		var ring := PackedInt32Array()
		var rim := PackedVector2Array()
		for i in range(segs + 1):
			rim.append(Vector2.from_angle(TAU * float(i) / float(segs)))
		for k in range(1, rings + 1):
			var r0 := float(k - 1) / float(rings)
			var r1 := float(k) / float(rings)
			for i in range(segs):
				if k == 1:
					unit.append_array([Vector2.ZERO, rim[i] * r1, rim[i + 1] * r1])
					ring.append_array([0, 1, 1])
				else:
					unit.append_array([rim[i] * r0, rim[i] * r1, rim[i + 1] * r1,
						rim[i] * r0, rim[i + 1] * r1, rim[i + 1] * r0])
					ring.append_array([k - 1, k, k, k - 1, k, k - 1])
		_glow_unit.append(unit)
		_glow_ring.append(ring)


func glow(pos: Vector2, radius: float, color: Color, core := 0.0) -> void:
	if _glow_unit.is_empty():
		_build_glow()
	var mi := 1 if radius < GLOW_SMALL_R else 0
	var rings: int = GLOW_MESHES[mi][1]
	# alpha to 1/256: what 8-bit output shows, and it keeps the cache small
	var c := Color(color.r, color.g, color.b, roundf(color.a * 256.0) / 256.0)
	var cr := snappedf(core, 0.05)
	var key := [mi, c, cr]
	var cols: PackedColorArray = _glow_cols.get(key, PackedColorArray())
	if cols.is_empty():
		var ring_col: Array[Color] = []
		for k in range(rings + 1):
			var t := float(k) / float(rings)
			var u := clampf((t - cr) / maxf(0.001, 1.0 - cr), 0.0, 1.0)
			ring_col.append(Color(c.r, c.g, c.b, 0.0 if k == rings else c.a * (1.0 - smoothstep(0.0, 1.0, u))))
		var ring: PackedInt32Array = _glow_ring[mi]
		cols.resize(ring.size())
		for i in range(ring.size()):
			cols[i] = ring_col[ring[i]]
		if _glow_cols.size() >= GLOW_CACHE:
			_glow_cols.clear()
		_glow_cols[key] = cols
	_points.append_array(Transform2D(Vector2(radius, 0.0), Vector2(0.0, radius), pos) * _glow_unit[mi])
	_colors.append_array(cols)


# Scales what was queued since `from` (a size() taken earlier) about `at`: a
# drawing made at one size, used at another.
func grow(from: int, at: Vector2, k: float) -> void:
	if absf(k - 1.0) > 0.0001:
		_move(from, Transform2D(Vector2(k, 0.0), Vector2(0.0, k), at * (1.0 - k)))


# Turns what was queued since `from` by `angle` about the origin.
func turn(from: int, angle: float) -> void:
	if absf(angle) > 0.0001:
		_move(from, Transform2D(angle, Vector2.ZERO))


# in one native multiply, not point by point
func _move(from: int, xf: Transform2D) -> void:
	var tail := xf * _points.slice(from)
	_points.resize(from)
	_points.append_array(tail)


# how many vertices are waiting to be drawn
func size() -> int:
	return _points.size()


# Draws what is queued onto ci (the batch's own canvas by default). ci may be
# another ShapeBatch standing in for a canvas: the shapes then join its queue,
# still in order, and go out in its draw call.
func flush(ci: Object = null) -> void:
	if _points.is_empty():
		return
	var target: Object = ci if ci != null else canvas
	if stats != null and target is Node and (target as Node).get_script() != null:
		var sk: String = (target as Node).get_script().resource_path.get_file()
		stats[sk] = int(stats.get(sk, 0)) + _points.size()
	if target == null:
		# recording: the shapes stay queued, in order, for append_to
		return
	if target is ShapeBatch:
		var outer: ShapeBatch = target
		outer._points.append_array(_points)
		outer._colors.append_array(_colors)
	else:
		var item: CanvasItem = target
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), PackedInt32Array(), _points, _colors)
	_points = PackedVector2Array()
	_colors = PackedColorArray()


# Append retained geometry without consuming it. Static, expensive shape runs
# can be built once and still join the caller's single draw call each frame.
# A recording's canvas calls are made on the target in their place. A long run
# of a frozen recording is drawn as a mesh the GPU keeps instead of joining the
# queue: same place in the order, one more draw call, nothing uploaded.
func append_to(target: ShapeBatch) -> void:
	if target.canvas != null:
		_plays += 1
		if _plays == FREEZE_PLAYS and _meshes.is_empty():
			freeze()
	if _ops.is_empty() and _meshes.is_empty():
		target._points.append_array(_points)
		target._colors.append_array(_colors)
		return
	var at := 0
	for op: Array in _ops:
		_append_run(target, at, int(op[0]))
		at = maxi(at, int(op[0]))
		target.callv(op[1], op[2])
	_append_run(target, at, _points.size())


# This recording's shapes, moved: for one with nothing but shapes in it.
func place(target: ShapeBatch, xf: Transform2D) -> void:
	assert(_ops.is_empty(), "ShapeBatch.place: a recording with canvas calls in it cannot be moved")
	target._points.append_array(xf * _points)
	target._colors.append_array(_colors)


func _append_run(target: ShapeBatch, from: int, to: int) -> void:
	if to <= from:
		return
	var mesh: ArrayMesh = _meshes.get(from)
	if mesh != null and target.canvas != null:
		target.flush()
		RenderingServer.canvas_item_add_mesh(target.canvas.get_canvas_item(), mesh.get_rid())
	elif from == 0 and to == _points.size():
		target._points.append_array(_points)
		target._colors.append_array(_colors)
	else:
		target._points.append_array(_points.slice(from, to))
		target._colors.append_array(_colors.slice(from, to))


# Fewer vertices than this are cheaper joined to the caller's draw call than
# drawn on their own.
const FREEZE_MIN := 1500
# A recording freezes by itself once it has been replayed this many times:
# nothing is recorded over again that often.
const FREEZE_PLAYS := 3
var _meshes := {}     # first vertex of a run -> its ArrayMesh
var _plays := 0
# A canvas shows a mesh until its next redraw, which can be after the recording
# is dropped (the weather turns, a chase starts): the last few are held here.
const HELD := 24
static var _held: Array = []
# What a walk keeps of its own places (a row of a wood, a block of roofs), each
# module's in a drawer by its name: no other walk can use them, and El Parc's
# trees alone are 50 MB, so they go when a different walk begins.
static var _walk := ""
static var _walk_kept := {}


static func walk_kept(module: String) -> Dictionary:
	return _walk_kept.get_or_add(module, {})


# Put one away, the oldest going when `most` are kept: she has walked furthest
# from it. Emptying the whole drawer drew every row in sight again in one frame.
static func keep(drawer: Dictionary, key: Variant, rec: ShapeBatch, most: int) -> void:
	if drawer.size() >= most:
		for oldest: Variant in drawer:
			drawer.erase(oldest)
			break
	drawer[key] = rec


static func walk_begins(id: String) -> void:
	if id == _walk:
		return
	_walk = id
	_walk_kept.clear()
	_held.clear()


# Keep a finished recording's long runs on the GPU.
func freeze() -> void:
	_meshes.clear()
	var at := 0
	for i in range(_ops.size() + 1):
		var to: int = _points.size() if i == _ops.size() else int(_ops[i][0])
		if to - at >= FREEZE_MIN:
			_meshes[at] = mesh_of(_points.slice(at, to), _colors.slice(at, to))
			_held.append(_meshes[at])
			if _held.size() > HELD:
				_held.pop_front()
		at = maxi(at, to)


static func mesh_of(points: PackedVector2Array, colors: PackedColorArray) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- the stand-in canvas: CanvasItem's signatures -----------------------------

# Ahead of a call only the canvas can make: flushes the queue and says go on,
# or, recording, notes the call in its place (packed arrays and arrays copied:
# a caller may refill its buffer once the call returns) and says stop.
func _live(method: String, args: Array) -> bool:
	if canvas == null:
		var kept := []
		for a: Variant in args:
			kept.append(a.duplicate() if a is Array or (typeof(a) >= TYPE_PACKED_BYTE_ARRAY and typeof(a) <= TYPE_PACKED_VECTOR4_ARRAY) else a)
		_ops.append([_points.size(), method, kept])
		return false
	flush()
	return true


func draw_circle(pos: Vector2, radius: float, color: Color, filled := true, width := -1.0, antialiased := false) -> void:
	if filled and not antialiased:
		circle(pos, radius, color)
		return
	if not _live("draw_circle", [pos, radius, color, filled, width, antialiased]):
		return
	canvas.draw_circle(pos, radius, color, filled, width, antialiased)


func draw_rect(r: Rect2, color: Color, filled := true, width := -1.0, antialiased := false) -> void:
	if filled and not antialiased:
		rect(r, color)
		return
	if not _live("draw_rect", [r, color, filled, width, antialiased]):
		return
	canvas.draw_rect(r, color, filled, width, antialiased)


func draw_line(from: Vector2, to: Vector2, color: Color, width := -1.0, antialiased := false) -> void:
	if width >= 0.0 and not antialiased:
		line(from, to, color, width)
		return
	if not _live("draw_line", [from, to, color, width, antialiased]):
		return
	canvas.draw_line(from, to, color, width, antialiased)


func draw_colored_polygon(points: PackedVector2Array, color: Color, uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	if uvs.is_empty() and texture == null:
		polygon(points, color)
		return
	if not _live("draw_colored_polygon", [points, color, uvs, texture]):
		return
	canvas.draw_colored_polygon(points, color, uvs, texture)


func draw_polygon(points: PackedVector2Array, colors: PackedColorArray, uvs := PackedVector2Array(), texture: Texture2D = null) -> void:
	if uvs.is_empty() and texture == null and colors.size() == points.size():
		shaded(points, colors)
		return
	if not _live("draw_polygon", [points, colors, uvs, texture]):
		return
	canvas.draw_polygon(points, colors, uvs, texture)


func draw_set_transform(pos: Vector2, rotation := 0.0, scale := Vector2.ONE) -> void:
	if not _live("draw_set_transform", [pos, rotation, scale]):
		return
	canvas.draw_set_transform(pos, rotation, scale)


# Everything else a stand-in's caller may draw: queued shapes go first, so the
# order on the canvas is the order of the calls.
func draw_arc(...args: Array) -> void:
	if not _live("draw_arc", args):
		return
	canvas.callv("draw_arc", args)


func draw_polyline(...args: Array) -> void:
	if not _live("draw_polyline", args):
		return
	canvas.callv("draw_polyline", args)


func draw_string(...args: Array) -> void:
	if not _live("draw_string", args):
		return
	canvas.callv("draw_string", args)


func draw_string_outline(...args: Array) -> void:
	if not _live("draw_string_outline", args):
		return
	canvas.callv("draw_string_outline", args)


func draw_multiline_string(...args: Array) -> void:
	if not _live("draw_multiline_string", args):
		return
	canvas.callv("draw_multiline_string", args)


func draw_char(...args: Array) -> void:
	if not _live("draw_char", args):
		return
	canvas.callv("draw_char", args)


func draw_style_box(...args: Array) -> void:
	if not _live("draw_style_box", args):
		return
	canvas.callv("draw_style_box", args)
