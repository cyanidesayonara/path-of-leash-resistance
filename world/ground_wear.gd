class_name GroundWear
extends RefCounted

# The marks a walked path collects, laid over a plain corridor so it reads as
# ground and not a colour swatch: pebbles kicked to its edges, footprints and
# tyre tracks down the line people walk, damp patches, oil, ruts, cracks,
# sand blown in, fallen leaves. Each walk names its mix in STYLE.
#
# Drawn into the walk's cached cross-section batch (main._draw_cross_section),
# so it adds no draw call and costs nothing between section redraws. Every
# mark is hashed from its cell down the walk, never the RNG, so a walk looks
# the same every time and seeded walks replay. A mark lands only where the
# ground is the walk's own (main.surface_at matches the centre of the path):
# never on water, a patch, a boardwalk or a lawn.

const CELL := 90.0
const Surfaces := preload("res://world/surfaces.gd")

# per walk, how much of each kind of mark (0 none, 1 the usual amount)
const STYLE := {
	# La Carretera de les Aigues: a gravel track the cyclists ride
	"aigues": {"pebbles": 1.2, "tyres": 2, "prints": 0.35, "damp": 0.25},
	# El Mosaic's sandy esplanade under the colonnade
	"guell": {"pebbles": 0.6, "prints": 0.7, "damp": 0.15, "scuffs": 0.6},
	# the Llevant promenade's concrete, sand blown up off the beach
	"llevant": {"cracks": 0.5, "drift": 0.7, "prints": 0.25, "pebbles": 0.3},
	# El Parc's packed dirt under the plane trees
	"park": {"pebbles": 0.7, "tyres": 1, "prints": 0.5, "leaves": 1.0, "damp": 0.2},
	# La Ferralla's yard: gravel, oil, the forklift's tracks
	"scrap": {"pebbles": 1.0, "oil": 0.6, "ruts": 1},
	# Les Obres: mud ruts from the trucks, standing water
	"site": {"pebbles": 0.6, "ruts": 1, "damp": 0.5, "prints": 0.3},
	# Montjuic's path up the hill
	"montjuic": {"pebbles": 0.8, "prints": 0.5, "leaves": 0.5, "damp": 0.15},
}

const LEAF_COLS := [Color(0.72, 0.44, 0.16, 0.85), Color(0.60, 0.50, 0.18, 0.85),
	Color(0.48, 0.30, 0.14, 0.85), Color(0.78, 0.60, 0.24, 0.85)]


static func applies(lvl: String) -> bool:
	return STYLE.has(lvl)


static func _h(k: int, i: int) -> float:
	return fmod(absf(sin(float(k) * 12.9898 + float(i) * 78.233) * 43758.5453), 1.0)


static func draw(m: Node, b: ShapeBatch, vt: float, vb: float) -> void:
	var st: Dictionary = STYLE.get(String(m.lvl), {})
	if st.is_empty() or b == null:
		return
	var base: Color = m.walkway_col()
	var dark := Color(base.darkened(0.45), 0.20)
	var light := Color(base.lightened(0.30), 0.30)
	var k := int(floorf(vt / CELL)) - 1
	var y := float(k) * CELL
	while y < vb + CELL:
		_cell(m, b, st, k, y, base, dark, light)
		k += 1
		y += CELL


static func _own(m: Node, p: Vector2, s0: int) -> bool:
	var e: Vector2 = m.walk_edges(p.y)
	return p.x > e.x + 4.0 and p.x < e.y - 4.0 and m.surface_at(p) == s0


static func _cell(m: Node, b: ShapeBatch, st: Dictionary, k: int, y: float, base: Color, dark: Color, light: Color) -> void:
	var e: Vector2 = m.walk_edges(y)
	var cx := (e.x + e.y) * 0.5
	var half := (e.y - e.x) * 0.5
	if half < 30.0:
		return
	var s0: int = m.surface_at(Vector2(cx, y + CELL * 0.5))
	if s0 != Surfaces.S.PAVEMENT and s0 != Surfaces.S.SAND and s0 != Surfaces.S.MUD:
		return
	# damp patches: a few soft overlapping blots, darker where the ground holds water
	if _h(k, 30) < float(st.get("damp", 0.0)):
		var dp := Vector2(cx + (_h(k, 31) - 0.5) * half * 1.2, y + _h(k, 32) * CELL)
		if _own(m, dp, s0):
			for j in range(3):
				var o := Vector2((_h(k, 33 + j) - 0.5) * 50.0, (_h(k, 36 + j) - 0.5) * 24.0)
				b.ellipse(dp + o, 26.0 + _h(k, 39 + j) * 22.0, 12.0 + _h(k, 42 + j) * 8.0, Color(base.darkened(0.3), 0.10))
	# oil: dark stains with a lighter rim of soaked grit
	if _h(k, 50) < float(st.get("oil", 0.0)):
		var op := Vector2(cx + (_h(k, 51) - 0.5) * half * 1.3, y + _h(k, 52) * CELL)
		if _own(m, op, s0):
			# a flat, spread stain with a glossy sheen, not a hole: no dark core
			var r := 12.0 + _h(k, 53) * 14.0
			b.ellipse(op, r * 1.5, r * 0.75, Color(0.12, 0.11, 0.13, 0.13))
			b.ellipse(op + Vector2(r * 0.6, r * 0.25), r * 0.9, r * 0.45, Color(0.12, 0.11, 0.13, 0.13))
			b.ellipse(op + Vector2(-r * 0.3, -r * 0.2), r * 0.5, r * 0.18, Color(0.70, 0.72, 0.86, 0.14))
	# sand blown in across the paving, in long pale drifts
	if _h(k, 60) < float(st.get("drift", 0.0)):
		var sp := Vector2(cx + (_h(k, 61) - 0.5) * half * 1.4, y + _h(k, 62) * CELL)
		if _own(m, sp, s0):
			b.ellipse(sp, 34.0 + _h(k, 63) * 30.0, 7.0 + _h(k, 64) * 5.0, Color(0.96, 0.88, 0.68, 0.22))
			b.ellipse(sp + Vector2(16, 5), 18.0, 4.0, Color(0.96, 0.88, 0.68, 0.18))
	# tyre tracks: thin lines that wander down the walk, continuous cell to cell
	var tyres := int(st.get("tyres", 0))
	for j in range(tyres):
		var a := _track_x(cx, half, y, j, 0.42)
		var z := _track_x(cx, half, y + CELL, j, 0.42)
		if _own(m, Vector2(a, y), s0) and _own(m, Vector2(z, y + CELL), s0):
			b.line(Vector2(a, y), Vector2(z, y + CELL), Color(base.darkened(0.35), 0.20), 2.5)
	# ruts: a vehicle's two wheels, wide and dark, with a lighter crest between
	if int(st.get("ruts", 0)) > 0:
		for w: float in [-22.0, 22.0]:
			var a2 := _track_x(cx, half, y, 7, 0.28) + w
			var z2 := _track_x(cx, half, y + CELL, 7, 0.28) + w
			if _own(m, Vector2(a2, y), s0) and _own(m, Vector2(z2, y + CELL), s0):
				b.line(Vector2(a2, y), Vector2(z2, y + CELL), Color(base.darkened(0.4), 0.16), 9.0)
				b.line(Vector2(a2 + 3.0, y), Vector2(z2 + 3.0, y + CELL), Color(base.darkened(0.55), 0.12), 3.0)
	# footprints: a short run of paired prints down the walked line
	if _h(k, 20) < float(st.get("prints", 0.0)):
		var px := cx + (_h(k, 21) - 0.5) * half * 0.7
		var py := y + _h(k, 22) * CELL * 0.4
		for s in range(4):
			var side := -5.0 if s % 2 == 0 else 5.0
			var fp := Vector2(px + side * 1.4 + sin(py * 0.01) * 4.0, py + float(s) * 24.0)
			if _own(m, fp, s0):
				b.ellipse(fp, 4.5, 8.0, Color(base.darkened(0.35), 0.17))
				b.ellipse(fp + Vector2(0, -9.5), 3.6, 3.2, Color(base.darkened(0.35), 0.15))
	# scuffs: the drag of feet, short light swipes
	if _h(k, 70) < float(st.get("scuffs", 0.0)):
		var sc := Vector2(cx + (_h(k, 71) - 0.5) * half, y + _h(k, 72) * CELL)
		if _own(m, sc, s0):
			b.line(sc, sc + Vector2(14.0 * (_h(k, 73) - 0.5), 18.0), light, 3.0)
	# cracks: a jagged hairline in the concrete
	if _h(k, 80) < float(st.get("cracks", 0.0)):
		var c0 := Vector2(cx + (_h(k, 81) - 0.5) * half * 1.4, y + _h(k, 82) * CELL)
		if _own(m, c0, s0):
			var p := c0
			var ang := _h(k, 83) * TAU
			for s in range(4):
				ang += (_h(k, 84 + s) - 0.5) * 1.4
				var q := p + Vector2(cos(ang), sin(ang)) * (10.0 + _h(k, 88 + s) * 12.0)
				if not _own(m, q, s0):
					break
				b.line(p, q, Color(base.darkened(0.5), 0.35), 1.5)
				p = q
	# pebbles: kicked to the sides of the walked line, two tones
	var n := int(round(7.0 * float(st.get("pebbles", 0.0))))
	for i in range(n):
		# pushed outward: more toward the edges than the middle
		var u := _h(k, 100 + i) * 2.0 - 1.0
		var x := cx + signf(u) * sqrt(absf(u)) * (half - 8.0)
		var pp := Vector2(x, y + _h(k, 120 + i) * CELL)
		if _own(m, pp, s0):
			var r2 := 1.6 + _h(k, 140 + i) * 2.2
			b.circle(pp + Vector2(0.8, 0.8), r2, Color(0, 0, 0, 0.12))
			b.circle(pp, r2, dark if i % 3 == 0 else light)
	# fallen leaves, gathered along the edges under the trees
	var nl := int(round(5.0 * float(st.get("leaves", 0.0))))
	for i in range(nl):
		var side2 := -1.0 if _h(k, 160 + i) < 0.5 else 1.0
		var lx := cx + side2 * (half - 6.0 - _h(k, 170 + i) * half * 0.35)
		var lp := Vector2(lx, y + _h(k, 180 + i) * CELL)
		if _own(m, lp, s0):
			b.ellipse(lp, 4.5, 2.6, LEAF_COLS[(k + i) % LEAF_COLS.size()])


# where track j crosses height y: a slow wander either side of a lane
static func _track_x(cx: float, half: float, y: float, j: int, lane: float) -> float:
	var off := (float(j % 2) * 2.0 - 1.0) * half * lane * 0.5
	return cx + off + sin(y / 520.0 + float(j) * 2.3) * half * 0.22 + sin(y / 170.0 + float(j)) * 6.0
