class_name Barri
extends RefCounted

# WALK 1: EL BARRI (a neighbourhood square). Its drawing as static functions
# over main's state (main.WALK_MODULES): the square's paving and plane trees,
# the petanca pitch and its players, the playground, the fountain, and the
# pipica past the gate. The tutorial is laid out on El Barri (main.lvl is
# "barri" there too), so every hook here also runs in the tutorial.

# the hooks main calls on this walk, held to it by tests/test_walk_hooks.gd
const CityRoofs := preload("res://world/city_roofs.gd")
const HOOKS := ["build_layer", "draw_edge_layer", "draw_fountain", "draw_freedom_ground", "draw_gate_fence", "draw_live", "draw_overhead", "draw_performer", "draw_threshold", "grass_blocked", "night_fronts", "night_lights", "surface", "tree_kind"]


const ShapeBatch := preload("res://systems/shape_batch.gd")
const LevelBuild := preload("res://world/level_build.gd")
const Surfaces := preload("res://world/surfaces.gd")
const Panot := preload("res://world/panot.gd")
const NightFronts := preload("res://world/night_fronts.gd")

const PIPICA_GROUND := Color(0.72, 0.64, 0.48)
const PIPICA_FENCE := Color(0.20, 0.38, 0.27)
# floodlights on the pipica's fence: along the top run, as fractions of its
# width, and one halfway down each side. Under main.NIGHT_LAMP_R, so the light
# layer draws each a bracket and a lit lamp on the post
const PIPICA_LIGHTS_TOP: Array[float] = [0.2, 0.5, 0.8]
const PIPICA_LIGHTS_SIDE: Array[float] = [0.5]
const PIPICA_LIGHT_R := 185.0


# EL BARRI: the petanca pitch with its boules, and the playground.
static func _draw_square(m: Node2D, vt: float, vb: float) -> void:
	var b := ShapeBatch.new()
	# cast-iron tree grates (escocells) under the square's London plane trees
	for tp: Vector2 in m.LevelBuild.BARRI_TREES:
		if tp.y > vt - 60.0 and tp.y < vb + 60.0:
			b.circle(tp, 20.0, Color(0.32, 0.30, 0.28))
			b.circle(tp, 17.0, Color(0.24, 0.20, 0.16))
			b.circle(tp, 14.0, Color(0.38, 0.36, 0.34))
			b.circle(tp, 12.6, Color(0.24, 0.20, 0.16))
			for ri in range(8):
				var ra := TAU * float(ri) / 8.0
				b.line(tp + Vector2.from_angle(ra) * 9.0, tp + Vector2.from_angle(ra) * 19.0, Color(0.18, 0.18, 0.20), 1.0)
	var pp: Rect2 = m.LevelBuild.BARRI_PETANCA
	if pp.end.y > vt - 40.0 and pp.position.y < vb + 40.0:
		# raked sauló inside a timber edging, lying on the square's gravel
		b.rect(Rect2(pp.position + Shade.light * 3.0, pp.size).grow(5.0), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.14))
		b.rect(pp.grow(5.0), Color(0.44, 0.32, 0.20))
		b.rect(Rect2(pp.position - Vector2(5.0, 5.0), Vector2(pp.size.x + 10.0, 2.0)), Color(0.60, 0.46, 0.30))
		b.rect(Rect2(pp.position - Vector2(5.0, 5.0), Vector2(2.0, pp.size.y + 10.0)), Color(0.60, 0.46, 0.30))
		b.rect(pp, Color(0.80, 0.71, 0.53))
		var rake := Color(0.72, 0.63, 0.46, 0.55)
		var ry := pp.position.y + 16.0
		while ry < pp.end.y - 8.0:
			b.line(Vector2(pp.position.x + 6.0, ry), Vector2(pp.end.x - 6.0, ry), rake, 1.2)
			ry += 22.0
		# the throwing circle scratched in at the south end, under the thrower
		var tc := Vector2(pp.position.x + 52.0, pp.end.y - 30.0)
		b.circle(tc, 19.0, Color(0.62, 0.52, 0.36))
		b.circle(tc, 17.0, Color(0.78, 0.69, 0.51))
		# the jack at the far end, and the boules gathered round it
		var jack := pp.position + Vector2(58.0, 30.0)
		if m.petanca != null and m.petanca.state == Petanca.St.WARN:
			# clear telegraph on the sauló during the 0.8s wind-up
			var pulse := 0.55 + 0.35 * sin(float(AnimClock.msec()) * 0.016)
			b.circle(tc, 22.0, Color(0.96, 0.84, 0.30, 0.26 * pulse))
			for step in range(1, 7):
				var ap := tc.lerp(jack, float(step) / 7.0)
				b.circle(ap, 2.2, Color(0.96, 0.86, 0.36, 0.42 * pulse))
		for bo: Vector2 in [Vector2(16, 8), Vector2(-12, 14), Vector2(26, -4), Vector2(-20, -6), Vector2(38, 22)]:
			_boule(m, b, jack + bo)
		if m.petanca != null:
			if (m.petanca.state == Petanca.St.BOWLING or m.petanca.state == Petanca.St.BOOPED) and m.petanca.vel.length() > 12.0:
				var dir: Vector2 = m.petanca.vel.normalized()
				var ppos: Vector2 = m.petanca.pos
				for di in range(1, 4):
					var wake := ppos - dir * float(di) * 9.0
					b.circle(wake, 4.2 - float(di) * 0.7, Color(0.86, 0.78, 0.60, 0.48 - float(di) * 0.12))
			_boule(m, b, m.petanca.pos)
		else:
			_boule(m, b, jack + Vector2(6.0, -13.0))
		# yellow measuring tape (cinta mètrica) measuring distance to closest boule
		b.line(jack, jack + Vector2(6.0, -13.0), Color(0.96, 0.84, 0.18), 1.2)
		b.circle(jack + Vector2(9.0, -17.0) + Shade.light * 1.5, 3.2, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.20))
		b.circle(jack + Vector2(9.0, -17.0), 3.0, Color(0.94, 0.82, 0.16))
		b.circle(jack + Vector2(9.0, -17.0), 1.6, Color(0.20, 0.20, 0.22))
		b.circle(jack + Vector2(0.6, 1.0), 3.4, Color(0, 0, 0, 0.22))
		b.circle(jack, 3.0, Color(0.88, 0.32, 0.20))
		# scoreboard on the west timber rail
		var sb_pos := Vector2(pp.position.x - 14.0, pp.position.y + 40.0)
		b.rect(Rect2(sb_pos + Shade.light * 2.5, Vector2(6.0, 24.0)), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.16))
		b.rect(Rect2(sb_pos, Vector2(6.0, 24.0)), Color(0.50, 0.38, 0.24))
		b.rect(Rect2(sb_pos + Vector2(1.0, 2.0), Vector2(4.0, 20.0)), Color(0.18, 0.20, 0.18))
		b.circle(sb_pos + Vector2(3.0, 6.0), 1.0, Color(0.92, 0.92, 0.90, 0.8))
		b.circle(sb_pos + Vector2(3.0, 16.0), 1.0, Color(0.92, 0.92, 0.90, 0.8))
		# leather boule carrying pouch on the south rail
		var bag_pos := Vector2(pp.position.x + 24.0, pp.end.y + 1.0)
		b.rect(Rect2(bag_pos + Shade.light * 2.0, Vector2(16.0, 9.0)), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18))
		b.rect(Rect2(bag_pos, Vector2(16.0, 9.0)), Color(0.48, 0.30, 0.18))
		b.circle(bag_pos + Vector2(3.0, 4.5), 3.0, Color(0.56, 0.36, 0.22))
		b.circle(bag_pos + Vector2(8.0, 4.5), 3.0, Color(0.56, 0.36, 0.22))
		b.circle(bag_pos + Vector2(13.0, 4.5), 3.0, Color(0.56, 0.36, 0.22))
		b.line(bag_pos + Vector2(2.0, 0.0), bag_pos + Vector2(14.0, 0.0), Color(0.24, 0.14, 0.08), 1.5)
		# the next two, waiting at the feet of the man whose turn is next
		_boule(m, b, pp.position + Vector2(112.0, pp.size.y - 30.0))
		_boule(m, b, pp.position + Vector2(118.0, pp.size.y - 40.0))
	var pg: Rect2 = m.LevelBuild.BARRI_PLAYGROUND
	if pg.end.y > vt - 40.0 and pg.position.y < vb + 40.0:
		m._playground(b, pg)
	b.flush(m._wc)


static func _boule(m: Node2D, b: ShapeBatch, p: Vector2) -> void:
	b.circle(p + Vector2(1, 2), 5.0, Color(0, 0, 0, 0.2))
	b.circle(p, 5.0, Color(0.58, 0.58, 0.60))
	# engraved identification grooves (estriat) on steel boules
	b.circle(p, 3.4, Color(0.44, 0.44, 0.46))
	b.circle(p, 2.8, Color(0.58, 0.58, 0.60))
	b.circle(p, 1.8, Color(0.44, 0.44, 0.46))
	b.circle(p, 1.3, Color(0.58, 0.58, 0.60))
	b.circle(p + Vector2(-1.5, -1.5), 1.6, Color(0.88, 0.88, 0.90))


# El Barri's drinking fountain: a green cast-iron column with its push button,
# the spout over a grate let into the gravel, a dog's bowl at its foot, and
# the gravel darkened all round by the water that misses
static func _font(m: Node2D, f: Vector2) -> void:
	var b := ShapeBatch.new()
	b.circle(f + Vector2(18, 4), 22.0, Color(0.50, 0.44, 0.34, 0.38))
	# the grate under the spout
	var g := Rect2(f + Vector2(9.0, -10.0), Vector2(20.0, 20.0))
	b.rect(g.grow(1.2), Color(0.34, 0.34, 0.36))
	b.rect(g, Color(0.20, 0.20, 0.21))
	for k in range(4):
		b.rect(Rect2(g.position.x + 2.0 + float(k) * 4.6, g.position.y + 2.0, 2.4, 16.0), Color(0.36, 0.36, 0.38))
	# the dog's bowl: a little iron basin at the foot of the column
	b.circle(f + Vector2(1.0, 17.0), 6.5, Color(0.12, 0.24, 0.18))
	b.circle(f + Vector2(0.5, 16.5), 4.5, Color(0.36, 0.56, 0.66))
	# expanding water ripple ring in bowl
	b.circle(f + Vector2(0.5, 16.5), 3.0, Color(0.55, 0.76, 0.88, 0.5))
	b.circle(f + Vector2(0.5, 16.5), 2.2, Color(0.36, 0.56, 0.66))
	b.circle(f + Vector2(-1.0, 15.0), 1.4, Color(0.82, 0.92, 0.98, 0.8))
	# the column's shadow, long, away from the light
	var side := Shade.SUN.orthogonal()
	var tip := f + Shade.light * 46.0
	b.polygon(PackedVector2Array([f + side * 7.0, f - side * 7.0, tip - side * 4.0, tip + side * 4.0]),
		Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.24))
	# the column, its fluted cap and the knob on top
	var iron := Color(0.15, 0.31, 0.23)
	b.circle(f, 9.5, iron.darkened(0.25))
	b.circle(f, 8.0, iron)
	b.circle(f + Vector2(-2.0, -2.0), 5.0, iron.lightened(0.18))
	b.circle(f, 2.6, Color(0.70, 0.62, 0.30))
	# Barcelona City crest (escut de Barcelona) embossed in relief on column
	b.rect(Rect2(f.x - 2.5, f.y + 1.0, 5.0, 6.0), Color(0.72, 0.64, 0.34))
	b.line(Vector2(f.x, f.y + 1.0), Vector2(f.x, f.y + 7.0), Color(0.38, 0.32, 0.16), 0.8)
	b.line(Vector2(f.x - 2.5, f.y + 4.0), Vector2(f.x + 2.5, f.y + 4.0), Color(0.38, 0.32, 0.16), 0.8)
	# the spout, reaching out over the grate, and its drip
	b.line(f + Vector2(7.0, 0.0), f + Vector2(18.0, 0.0), iron.darkened(0.15), 3.0)
	b.circle(f + Vector2(19.0, 0.0), 2.2, Color(0.66, 0.58, 0.28))
	b.circle(f + Vector2(19.0, 3.0), 1.6, Color(0.78, 0.90, 0.98, 0.9))
	b.flush(m._wc)


static func _draw_pipica(m: Node2D, c: Object) -> void:
	var r: Rect2 = m._freedom_rect()
	var b := ShapeBatch.new()
	b.rect(r, PIPICA_GROUND)
	# the sauló worn bare where the dogs run, and inside the gate: soft at the
	# edge, as wear is
	b.glow(r.get_center() + Vector2(0.0, 40.0), 260.0, Color(0.62, 0.54, 0.40, 0.34), 0.3)
	b.glow(Vector2(640.0, r.end.y - 30.0), 150.0, Color(0.62, 0.54, 0.40, 0.42), 0.35)
	# grit and pebbles in the sauló
	for gi in range(160):
		var gp := Vector2(r.position.x + fmod(float(gi) * 197.0, r.size.x),
			r.position.y + fmod(float(gi) * 331.0 + float(gi % 7) * 13.0, r.size.y))
		b.circle(gp, 1.4 + float(gi % 3) * 0.5, Color(0.56, 0.49, 0.37, 0.7) if gi % 2 == 0 else Color(0.82, 0.76, 0.62, 0.7))
	# paw prints, in runs, where somebody's dog went
	for k in range(9):
		var o := Vector2(r.position.x + 120.0 + fmod(float(k) * 263.0, r.size.x - 240.0),
			r.position.y + 90.0 + fmod(float(k) * 157.0, r.size.y - 180.0))
		var dir := Vector2.from_angle(float(k) * 1.7)
		for st in range(4):
			var pp := o + dir * float(st) * 16.0 + dir.orthogonal() * (4.0 if st % 2 == 0 else -4.0)
			b.circle(pp, 2.6, Color(0.56, 0.48, 0.35, 0.55))
	# the fence: across the top and down both sides (the run along the walk's
	# end is drawn with the gate); outside it, a clipped hedge along the
	# street verge, so the dog park sits in the park rather than in a bare
	# green void
	_pipica_verges(b, r)
	_fence(m, b, r.position, Vector2(r.end.x, r.position.y))
	_fence(m, b, r.position, Vector2(r.position.x, r.end.y))
	_fence(m, b, Vector2(r.end.x, r.position.y), r.end)
	# inside the gate: the bag dispenser on its post, and a bin
	var dp := Vector2(m.gate_r + 46.0, r.end.y - 34.0)
	b.polygon(PackedVector2Array([dp + Vector2(-4, 0), dp + Vector2(4, 0), dp + Shade.light * 30.0 + Vector2(3, 0),
		dp + Shade.light * 30.0 - Vector2(3, 0)]), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22))
	b.rect(Rect2(dp - Vector2(8.0, 10.0), Vector2(16.0, 14.0)), PIPICA_FENCE.darkened(0.2))
	b.rect(Rect2(dp - Vector2(6.0, 8.0), Vector2(12.0, 10.0)), PIPICA_FENCE.lightened(0.15))
	b.rect(Rect2(dp.x - 4.0, dp.y - 3.0, 8.0, 3.0), Color(0.30, 0.30, 0.32))
	b.circle(dp + Vector2(0.0, 1.0), 2.0, Color(0.20, 0.60, 0.30))
	var bn := Vector2(m.gate_r + 78.0, r.end.y - 30.0)
	b.circle(bn + Shade.light * 6.0, 10.0, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22))
	b.circle(bn, 10.0, Color(0.28, 0.30, 0.32))
	b.circle(bn, 7.5, Color(0.16, 0.17, 0.18))
	b.flush(c)
	m._draw_freedom_benches(c, r, Color(0.42, 0.30, 0.20))
	m._freedom_sign(c, r, m.gate_text, I18n.t("w_the_off_leash_dog_park"))


# Outside the pipicà's east and west fences: a clipped privet hedge on the
# outer verges, closing the corner where the side streets and blocks end.
static func _pipica_verges(b: ShapeBatch, r: Rect2) -> void:
	for side: float in [-1.0, 1.0]:
		var fx: float = r.position.x if side < 0.0 else r.end.x
		var hx: float = fx - 24.0 if side < 0.0 else fx + 6.0
		b.rect(Rect2(hx, r.position.y - 10.0, 18.0, r.size.y + 10.0), Color(0.20, 0.34, 0.20))
		var hy := r.position.y + 8.0
		while hy < r.end.y - 6.0:
			var hc := Vector2(fx + side * 15.0, hy)
			b.circle(hc, 13.0, Color(0.24, 0.40, 0.23))
			b.circle(hc - Vector2(3.0, 3.0), 6.5, Color(0.32, 0.48, 0.28))
			hy += 26.0


# a run of the pipicà's fence, a to b: green steel posts and a welded mesh
# panel between them, its shadow on the ground beside it
static func _fence(m: Node2D, b: ShapeBatch, a: Vector2, z: Vector2) -> void:
	if a.distance_to(z) < 2.0:
		return
	b.line(a + Shade.light * 5.0, z + Shade.light * 5.0, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18), 4.0)
	b.line(a, z, Color(PIPICA_FENCE.r, PIPICA_FENCE.g, PIPICA_FENCE.b, 0.35), 7.0)
	b.line(a, z, PIPICA_FENCE, 2.5)
	var n := maxi(1, int(a.distance_to(z) / 46.0))
	for k in range(n + 1):
		var q := a.lerp(z, float(k) / float(n))
		b.rect(Rect2(q - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), PIPICA_FENCE.darkened(0.35))
		b.rect(Rect2(q - Vector2(3.0, 3.0), Vector2(3.0, 3.0)), PIPICA_FENCE.lightened(0.25))


# --- main's walk hooks (main.WALK_MODULES) ---------------------------------------

# the lawn runs to the frame's edge, drawn by the world over the edge layer;
# a city block here only ever showed as a grey slab inside the pipica gate
static func draw_edge_layer(_m: Node2D, _c: Object, _vt: float, _vb: float) -> void:
	pass


static func _m_tutorial(m: Node2D) -> bool:
	return m != null and m.tutorial_mode


# no grass on the petanca pitch, the playground or the lawns' beds and pads
static func grass_blocked(m: Node2D, p: Vector2) -> bool:
	return LevelBuild.BARRI_PETANCA.grow(8.0).has_point(p) or LevelBuild.BARRI_PLAYGROUND.grow(8.0).has_point(p) \
		or (not _m_tutorial(m) and _lawn_blocked(p))


# the square, up to the gate, and the neighbourhood round it; the tutorial
# lays its stations out instead
# The streets past the railings (the west street, the east block and their
# pavements) do not move, and rebuilt every redraw they were most of the
# frame: 9 ms of a 17 ms world draw on desktop, 81,000 vertices of panots
# alone. They are drawn once, onto bands of the walk that never redraw, each
# clipped to its own band so a shape that straddles two is drawn once. The
# bands are main's first children: over main's ground, under everything else.
const STREET_BAND := 512.0
const TERRAT_ORIGIN := -6000.0
# what a band asks for beyond its own edges, so a shape anchored just past
# one still reaches in (the widest, a terrace or a shop, is under 200)
const STREET_BAND_REACH := 320.0


static func build_layer(m: Node2D) -> void:
	if m.tutorial_mode:
		return
	var top := _rail_top(m)
	var bot := _rail_bottom(m)
	var y := top
	var i := 0
	while y < bot:
		var y1 := minf(y + STREET_BAND, bot)
		var band := Node2D.new()
		band.name = "BarriStreets%d" % i
		m.add_child(band)
		m.move_child(band, i)
		var clip := Rect2(-2000.0, y, 5280.0, y1 - y)
		RenderingServer.canvas_item_set_custom_rect(band.get_canvas_item(), true, clip)
		RenderingServer.canvas_item_set_clip(band.get_canvas_item(), true)
		band.draw.connect(_draw_street_band.bind(m, band, y, y1))
		band.queue_redraw()
		y = y1
		i += 1


static func _draw_street_band(m: Node2D, band: Node2D, y0: float, y1: float) -> void:
	var top := maxf(y0 - STREET_BAND_REACH, _rail_top(m))
	var bot := minf(y1 + STREET_BAND_REACH, _rail_bottom(m))
	var b := ShapeBatch.new(band)
	_draw_streets(m, b, top, bot)
	b.flush()


static func draw_live(m: Node2D, _wc: ShapeBatch, vt: float, vb: float) -> void:
	if m.tutorial_mode:
		var tb := ShapeBatch.new()
		_draw_south_pavement(m, tb, vt, vb)
		tb.flush(m._wc)
		return
	m._draw_section("gravel", [], vt, vb, func(lo: float, hi: float) -> void:
		var gb := ShapeBatch.new()
		_draw_gravel(m, gb, lo, hi)
		gb.flush(m._wc))
	_draw_square(m, maxf(vt, m.GATE_Y - 30.0), vb)
	m._draw_section("lawns", [], vt, vb, func(lo: float, hi: float) -> void:
		_draw_neighbourhood(m, maxf(lo, _rail_top(m)), minf(hi, _rail_bottom(m))))


# the square's deco poles: plane trees, and the lamp posts between them
static func tree_kind(m: Node2D, p: Vector2) -> int:
	if LevelBuild.BARRI_LAMPS.has(p):
		return m.TREE_NONE
	return m.TREE_PLANE


# the neighbours sitting on some of the benches, drawn over the bench (the
# furniture pass comes after draw_live); the whole walk once, like every
# overhead piece that does not follow the camera
static func draw_overhead(m: Node2D, c: CanvasItem) -> void:
	if m.tutorial_mode:
		return
	var b := ShapeBatch.new()
	var looks: Array = [[Color(0.40, 0.40, 0.44), Color(0.84, 0.84, 0.86)], [Color(0.70, 0.36, 0.30), Color(0.30, 0.22, 0.16)],
		[Color(0.32, 0.46, 0.36), Color(0.86, 0.86, 0.88)], [Color(0.86, 0.72, 0.34), Color(0.16, 0.12, 0.10)]]
	for i in range(m.benches.size()):
		var bn: Vector2 = m.benches[i]
		if _h1(i, 41.0) < 0.42:
			continue
		var look: Array = looks[i % looks.size()]
		var at := bn + Vector2(0.0, -10.0 if i % 2 == 0 else 9.0)
		_person(m, b, at, look[0], look[1])
		# what they brought: a newspaper, a bag of bread for the pigeons, a phone
		var thing := at + Vector2(0.0, 18.0 if i % 2 == 0 else -18.0)
		match i % 3:
			0:
				b.rect(Rect2(thing - Vector2(5, 6), Vector2(10, 12)), Color(0.92, 0.90, 0.84))
				b.line(thing + Vector2(-3, -2), thing + Vector2(3, -2), Color(0.5, 0.5, 0.5), 1.0)
			1:
				b.circle(thing, 4.5, Color(0.86, 0.76, 0.56))
			_:
				b.rect(Rect2(thing - Vector2(3, 5), Vector2(6, 10)), Color(0.16, 0.16, 0.20))
	b.flush(c)


static func draw_freedom_ground(m: Node2D, c: Object) -> void:
	_draw_pipica(m, c)


static func draw_fountain(m: Node2D, f: Vector2) -> void:
	_font(m, f)


# the pipica's threshold: both the square and the pipica are gravel/sauló, so
# instead of a street's wide soldier course of setts, a granite sill and flush
# kerb sit on the gate line while the square's worn track feathers into the
# pipica's sauló through the open mouth.
static func draw_threshold(m: Node2D, b: ShapeBatch) -> void:
	var gy: float = float(m.GATE_Y) - 16.0
	var fy: float = float(m.GATE_Y) - 30.0
	var sy: float = float(m.GATE_Y) - 41.0
	var ge: Vector2 = m.walk_edges(gy)
	var gl: float = maxf(m.gate_l, ge.x)
	var gr: float = minf(m.gate_r, ge.y)
	var mx: float = (gl + gr) * 0.5
	var mw: float = gr - gl
	# fill the strip between the walk's top (sy) and the gate line (gy) with
	# sauló inside the mouth, then feather the square's worn path across it
	b.rect(Rect2(gl - 12.0, sy, mw + 24.0, gy - sy), PIPICA_GROUND)
	b.glow(Vector2(mx, gy - 28.0), mw * 0.44, Color(0.60, 0.52, 0.39, 0.36), 0.35)
	b.glow(Vector2(mx, gy + 10.0), mw * 0.40, Color(0.64, 0.56, 0.42, 0.28), 0.35)
	# granite threshold sill across the gate mouth, flush with the sauló
	var sill := Rect2(gl - 8.0, gy - 3.5, mw + 16.0, 7.0)
	b.rect(Rect2(sill.position.x, sill.end.y, sill.size.x, 1.5), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18))
	b.rect(sill, GRANITE_JOINT)
	var sx := sill.position.x
	var idx := 0
	while sx < sill.end.x - 1.0:
		var sw := minf(24.0, sill.end.x - sx)
		var gcol := GRANITE.lerp(Color(0.64, 0.62, 0.59), float(idx % 2) * 0.45)
		b.rect(Rect2(sx + 0.8, sill.position.y + 0.8, sw - 1.6, sill.size.y - 1.6), gcol)
		sx += 24.0
		idx += 1
	# where the square's side granite edging (394..401 and 880..887) meets the
	# pipica fence line at fy, cap the corners into the gate wings
	for span: Vector2 in [Vector2(394.0, gl - 10.0), Vector2(gr + 10.0, 887.0)]:
		if span.y > span.x:
			b.rect(Rect2(span.x, fy - 2.5, span.y - span.x, 5.0), GRANITE)
			b.rect(Rect2(span.x, fy - 2.5, span.y - span.x, 1.5), Color(0.76, 0.75, 0.72))


# the pipica's fence along the walk's end, out to its corners (main._draw_gate)
static func draw_gate_fence(m: Node2D, b: ShapeBatch, gl: float, gr: float, gy: float) -> void:
	# the pipicà's fence along the walk's end, out to its corners, on the
	# line its collider runs (LevelBuild.build_walls); the off-leash
	# canvas stops under the walk's lawn, so this run is drawn here
	var fr: Rect2 = m._freedom_rect()
	var fy: float = m.GATE_Y - 30.0
	var sy: float = m.GATE_Y - 41.0
	b.rect(Rect2(fr.position.x, sy, m.gate_l - 20.0 - fr.position.x, fy - sy), PIPICA_GROUND)
	b.rect(Rect2(m.gate_r + 20.0, sy, fr.end.x - m.gate_r - 20.0, fy - sy), PIPICA_GROUND)
	# triangle wedges between the angled gate wings and the threshold sill
	b.polygon(PackedVector2Array([Vector2(m.gate_l - 20.0, sy), Vector2(gl - 10.0, sy),
		Vector2(gl - 10.0, gy), Vector2(m.gate_l - 20.0, fy)]), PIPICA_GROUND)
	b.polygon(PackedVector2Array([Vector2(gr + 10.0, sy), Vector2(m.gate_r + 20.0, sy),
		Vector2(m.gate_r + 20.0, fy), Vector2(gr + 10.0, gy)]), PIPICA_GROUND)
	# concrete kerb plinth along the fence's south face, grounding the mesh
	# where the lawns, pavements and side street meet the pipicà
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.20)
	for run: Vector2 in [Vector2(fr.position.x - 3.0, m.gate_l - 18.0), Vector2(m.gate_r + 18.0, fr.end.x + 3.0)]:
		b.rect(Rect2(run.x, fy + 2.5, run.y - run.x, 2.5), sh)
		b.rect(Rect2(run.x, fy - 3.0, run.y - run.x, 6.0), KERB.darkened(0.06))
		b.rect(Rect2(run.x, fy - 3.0, run.y - run.x, 1.8), KERB.lightened(0.10))
	_fence(m, b, Vector2(fr.position.x, fy), Vector2(m.gate_l - 20.0, fy))
	_fence(m, b, Vector2(m.gate_r + 20.0, fy), Vector2(fr.end.x, fy))
	_fence(m, b, Vector2(m.gate_l - 20.0, fy), Vector2(gl - 10.0, gy))
	_fence(m, b, Vector2(m.gate_r + 20.0, fy), Vector2(gr + 10.0, gy))
	for fx: float in [fr.position.x, fr.end.x]:
		_fence(m, b, Vector2(fx, m.GATE_Y - 44.0), Vector2(fx, fy))


static func draw_performer(m: Node2D, wc: ShapeBatch, pf: Vector2, idx: int) -> void:
	# an old man at the petanca in his flat cap, watching the boules with his
	# hands behind his back; the thrower winds up with one in his hand
	var face := Vector2.UP
	if m.petanca != null and m.petanca.pos.distance_to(pf) > 4.0:
		face = m.petanca.pos - pf
	var throwing: bool = idx == 0 and m.petanca != null and m.petanca.state == Petanca.St.WARN
	var key := 71 + idx * 13
	NpcFigure.person(wc, pf, face, key, -1.0, {"size": 1.1,
		"top": [Color(0.42, 0.40, 0.36), Color(0.30, 0.34, 0.42), Color(0.50, 0.44, 0.34)][idx % 3],
		"hair": Color(0.82, 0.82, 0.80), "hair_style": "bald_spot", "headwear": "cap",
		"headwear_col": [Color(0.30, 0.28, 0.26), Color(0.22, 0.24, 0.30), Color(0.40, 0.34, 0.26)][idx % 3],
		"arms": NpcFigure.Arms.THROW if throwing else NpcFigure.Arms.BEHIND})
	if throwing:
		var f := face.normalized()
		wc.draw_circle(pf + (f * 9.0 + f.orthogonal() * 3.0) * 1.1, 3.0, Color(0.58, 0.58, 0.60))
		wc.draw_circle(pf + (f * 9.0 + f.orthogonal() * 3.0) * 1.1 + Vector2(-0.8, -0.8), 1.1, Color(0.86, 0.86, 0.88))


# --- the neighbourhood round the square ---------------------------------------
# The square's lawns end at the park's cast-iron railing, solid (solids), with
# the neighbourhood beyond it in view. West: the pavement in its panots, the
# kerb, the one-way street with motorbikes parked along it, a Bicing dock, a
# bar's terrace on its platform in the parking lane by the entrance and the
# recycling containers near the pipica; the blocks' rooftop terraces beyond.
# East: no street, the block of flats faces the park across its pavement, its
# balconies over the pavement, shop awnings, a pharmacy's green cross, the
# newspaper kiosk and a corner bar's tables. All of it is past the railing,
# where she cannot go; it is drawn in the world pass so the lawn does not
# cover it. The railing runs from the pipica's fence to the street the walk
# starts from; the First Walk has none of it.
#
# Between the railing and the gravel, the lawns change down the walk so no two
# screens are alike: rosemary and a flower bed at the entrance, the old folks'
# exercise corner and the lavender along the plane-tree avenue, the pergola
# and the kiosk's terrace by the square, the parent's bench across from the
# playground, and the allotment beds and newly planted trees before the pipica.
const RAIL_W := 240.0                    # the west railing, clear of the trees
const RAIL_E := 1050.0                   # the east one, clear of the playground
const OUTER_W := 90.0                    # the level walls' inner faces
const OUTER_E := 1190.0
const PAVE_W := 54.0                     # the pavement past the railing
const STREET_W := 120.0                  # the one-way street past the west kerb
const FACADE_E := RAIL_E + PAVE_W        # the east block's front
const RAILING := Color(0.18, 0.26, 0.21)
const PANOT := Color(0.66, 0.64, 0.60)
const KERB := Color(0.78, 0.76, 0.72)
const ASPHALT := Color(0.30, 0.30, 0.32)
const TERRAT := Color(0.74, 0.50, 0.38)
const PARAPET := Color(0.86, 0.80, 0.70)
const BICING_RED := Color(0.84, 0.16, 0.14)
const GRANITE := Color(0.70, 0.69, 0.66)
const GRANITE_JOINT := Color(0.56, 0.55, 0.52)
const TIMBER := Color(0.56, 0.40, 0.26)
const TIMBER_LIT := Color(0.68, 0.52, 0.34)
const RUBBER_GREEN := Color(0.30, 0.50, 0.38)
const GYM_STEEL := Color(0.22, 0.46, 0.66)
const GYM_YELLOW := Color(0.94, 0.78, 0.22)
const KIOSK_GREEN := Color(0.20, 0.40, 0.30)
const BOUGAINVILLEA := Color(0.80, 0.22, 0.52)
const ROSEMARY := Color(0.34, 0.44, 0.34)
const LAVENDER := Color(0.58, 0.48, 0.74)
const SOIL := Color(0.36, 0.26, 0.18)
# the gravel's marks, level space: puddle stains (x, y, radius), leaf drifts
# against the edging (x, y, spread), dropped things (x, y, kind)
const PUDDLE_STAINS: Array[Vector3] = [
	Vector3(600.0, -720.0, 26.0), Vector3(742.0, -1650.0, 20.0), Vector3(560.0, -2900.0, 30.0),
	Vector3(690.0, -3900.0, 22.0), Vector3(610.0, -4480.0, 18.0),
]
const LEAF_DRIFTS: Array[Vector3] = [
	Vector3(412.0, -420.0, 10.0), Vector3(866.0, -1010.0, 10.0), Vector3(412.0, -1520.0, 9.0),
	Vector3(866.0, -2380.0, 10.0), Vector3(412.0, -3300.0, 10.0), Vector3(866.0, -3800.0, 9.0),
	Vector3(412.0, -4700.0, 10.0),
]
const LEAF_COLS: Array[Color] = [Color(0.78, 0.56, 0.22), Color(0.66, 0.40, 0.18), Color(0.86, 0.70, 0.30), Color(0.54, 0.46, 0.22)]
const DROPPED: Array[Vector3] = [
	Vector3(470.0, -600.0, 0.0), Vector3(846.0, -3740.0, 1.0), Vector3(430.0, -2570.0, 2.0),
	Vector3(850.0, -1420.0, 3.0), Vector3(860.0, -4180.0, 0.0),
]
# the gates in the railing, and the worn tracks across the lawn to them
const RAIL_GATES: Array[Vector2] = [
	Vector2(RAIL_W, -1420.0), Vector2(RAIL_E, -2160.0), Vector2(RAIL_W, -3380.0), Vector2(RAIL_E, -4260.0),
]
const BICING_Y := -2760.0
# the side street off the west street meets it at the west gate's crossing
const SIDE_STREET_Y := -3380.0
const SIDE_STREET_HALF := 60.0
const KIOSK_COVERS: Array[Color] = [Color(0.86, 0.24, 0.20), Color(0.24, 0.40, 0.70), Color(0.94, 0.80, 0.24),
	Color(0.92, 0.92, 0.90), Color(0.36, 0.62, 0.36), Color(0.88, 0.52, 0.22)]
const STREET_TREE_STEP := 300.0
const WASHING: Array[Color] = [Color(0.92, 0.90, 0.86), Color(0.40, 0.56, 0.78), Color(0.86, 0.42, 0.40)]

# the lawns' pieces, level space (west lawn 240..400, east lawn 880..1050)
const ROSEMARY_BED := Rect2(262.0, -300.0, 104.0, 330.0)
const FLOWER_BED := Rect2(918.0, -40.0, 100.0, 150.0)
const GYM_PAD := Rect2(906.0, -1070.0, 120.0, 270.0)
const GYM_MACHINES: Array[Vector2] = [
	Vector2(938.0, -1030.0), Vector2(994.0, -980.0), Vector2(940.0, -910.0), Vector2(996.0, -852.0),
]
const LAVENDER_BED := Rect2(266.0, -1330.0, 96.0, 380.0)
const KIOSK := Rect2(950.0, -2490.0, 72.0, 54.0)
const KIOSK_TABLES: Array[Vector2] = [
	Vector2(918.0, -2392.0), Vector2(984.0, -2386.0), Vector2(930.0, -2318.0), Vector2(1000.0, -2312.0),
]
const PERGOLA := Rect2(262.0, -2960.0, 108.0, 230.0)
const PARENT_BENCH := Rect2(300.0, -3884.0, 62.0, 20.0)
const PRAM := Vector2(286.0, -3836.0)
const HORT := Rect2(262.0, -4830.0, 112.0, 300.0)
const ROSE_BED := Rect2(924.0, -740.0, 92.0, 170.0)
const CHESS := Vector2(966.0, -1790.0)
const PICNIC := Rect2(936.0, -3260.0, 64.0, 44.0)
const SPECTATORS := Rect2(300.0, -1900.0, 22.0, 64.0)
const YOUNG_TREES: Array[Vector2] = [Vector2(946.0, -4470.0), Vector2(1004.0, -4640.0), Vector2(944.0, -4810.0)]
const BAG_POST := Vector2(894.0, -4560.0)
# west street: the bar's terrace platform and the recycling containers, in
# the parking lane where motorbikes would otherwise stand
const TERRACE_LANE := Vector2(-150.0, 190.0)     # y from..to
const RECYCLE_LANE := Vector2(-4600.0, -4380.0)
# the east block's ground floor: (y, kind) for its shopfronts
const SHOPS: Array[Vector2] = [
	Vector2(-140.0, 0.0),     # the corner bar, tables out on the pavement
	Vector2(-860.0, 1.0),     # the bakery
	Vector2(-1560.0, 2.0),    # the newspaper kiosk on the pavement
	Vector2(-2900.0, 3.0),    # the pharmacy, its green cross out over the door
	Vector2(-3460.0, 4.0),    # the greengrocer, crates out front
	Vector2(-4200.0, 5.0),    # the hairdresser
	Vector2(-520.0, 6.0),     # the florist, buckets out on the pavement
	Vector2(-2240.0, 0.0),    # a second bar, its terrace by the kiosk gate
	Vector2(-3940.0, 6.0),    # a second florist
	Vector2(-4700.0, 1.0),    # the bakery's other branch, by the pipica
]


# the railing meets the pipica's fence at the top and the street the walk
# starts from at the bottom (the level's bottom wall)
static func _rail_top(m: Node2D) -> float:
	return float(m.GATE_Y) - 30.0


static func _rail_bottom(m: Node2D) -> float:
	return float(m.START_Y) + 160.0


# what is solid past the railings, out to the level walls, and the lawns'
# pieces she cannot walk through; none in the First Walk, which is laid out
# on El Barri without them
static func solids(m: Node2D) -> Array[Rect2]:
	if m.tutorial_mode:
		return []
	var top := _rail_top(m)
	var h := _rail_bottom(m) - top
	var out: Array[Rect2] = [Rect2(OUTER_W, top, RAIL_W - OUTER_W, h), Rect2(RAIL_E, top, OUTER_E - RAIL_E, h)]
	out.append(ROSEMARY_BED)
	out.append(FLOWER_BED)
	for g: Vector2 in GYM_MACHINES:
		out.append(Rect2(g - Vector2(13.0, 13.0), Vector2(26.0, 26.0)))
	out.append(LAVENDER_BED)
	out.append(KIOSK)
	for t: Vector2 in KIOSK_TABLES:
		out.append(Rect2(t - Vector2(12.0, 12.0), Vector2(24.0, 24.0)))
	out.append(PERGOLA)
	out.append(PARENT_BENCH)
	out.append(HORT)
	out.append(ROSE_BED)
	out.append(Rect2(CHESS - Vector2(14.0, 14.0), Vector2(28.0, 28.0)))
	out.append(PICNIC)
	out.append(SPECTATORS)
	for t: Vector2 in YOUNG_TREES:
		out.append(Rect2(t - Vector2(6.0, 6.0), Vector2(12.0, 12.0)))
	return out


# no grass on the lawns' beds, pads and terraces
static func _lawn_blocked(p: Vector2) -> bool:
	for r: Rect2 in [ROSEMARY_BED, FLOWER_BED, GYM_PAD, LAVENDER_BED, PERGOLA, HORT, ROSE_BED, PICNIC]:
		if r.grow(6.0).has_point(p):
			return true
	for g: Vector2 in RAIL_GATES:
		if absf(p.y - g.y) < 24.0:
			return true
	return Rect2(900.0, -2500.0, 136.0, 210.0).has_point(p)


# main.surface_at, through walk_mod: past the railings is the street's
# pavement, or -1 for main's own
static func surface(m: Node2D, p: Vector2) -> int:
	if m.tutorial_mode:
		return -1
	if p.y <= m.GATE_Y:
		# the pipica is sauló, packed hard: soft only round its trees. The
		# hedge verges outside its fence stay main's grass
		if not m._freedom_rect().has_point(p):
			return -1
		return Surfaces.paved_past_gate(m, p, m.trees)
	if p.x < RAIL_W or p.x > RAIL_E:
		return Surfaces.S.PAVEMENT
	return -1


# the street's lamps, and the pipica's floodlights on its fence posts
static func night_lights(m: Node2D) -> Array[Vector3]:
	var out: Array[Vector3] = m.street_night_lights()
	if m.tutorial_mode:
		return out
	var r: Rect2 = m._freedom_rect()
	for f: float in PIPICA_LIGHTS_TOP:
		out.append(Vector3(r.position.x + r.size.x * f, r.position.y + 4.0, PIPICA_LIGHT_R))
	out.append_array(m.freedom_side_lamps(PIPICA_LIGHTS_SIDE, 4.0, PIPICA_LIGHT_R))
	# either side of the gate, where the fence along the walk's end turns in
	var fy: float = m.GATE_Y - 30.0
	out.append(Vector3(m.gate_l - 20.0, fy, PIPICA_LIGHT_R))
	out.append(Vector3(m.gate_r + 20.0, fy, PIPICA_LIGHT_R))
	return out


static func _h1(k: int, salt: float) -> float:
	return fmod(absf(sin(float(k) * 12.9898 + salt) * 43758.5453), 1.0)


static func _shadow(m: Node2D) -> Color:
	return Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.20)


# the gravel itself: granite edging along both sides, a track worn down the
# middle by every walk, and a band of setts across each end of the square
static func _draw_gravel(m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	var lo: float = maxf(top, m.GATE_Y - 16.0)
	var hi: float = minf(bot, _rail_bottom(m))
	if hi <= lo:
		return
	# the worn track: firmer, darker gravel where the feet go, wandering a little
	var y := floorf(lo / 40.0) * 40.0
	while y < hi:
		var cx := 640.0 + sin(y * 0.0021) * 46.0 + sin(y * 0.0057) * 14.0
		b.circle(Vector2(cx, y), 70.0, Color(0.56, 0.48, 0.36, 0.09))
		b.circle(Vector2(cx + 8.0, y + 20.0), 44.0, Color(0.54, 0.46, 0.34, 0.09))
		y += 40.0
	# a scatter of coarser stones and the odd darker patch where water stood
	var k0 := int(floorf(lo / 90.0))
	var k1 := int(ceilf(hi / 90.0))
	for k in range(k0, k1):
		var py := float(k) * 90.0 + _h1(k, 7.0) * 90.0
		var px := 420.0 + _h1(k, 8.0) * 440.0
		if _h1(k, 9.0) > 0.82:
			b.glow(Vector2(px, py), 24.0 + _h1(k, 10.0) * 20.0, Color(0.52, 0.45, 0.34, 0.16), 0.4)
		for s in range(3):
			var sp := Vector2(px + (_h1(k * 3 + s, 11.0) - 0.5) * 60.0, py + (_h1(k * 3 + s, 12.0) - 0.5) * 60.0)
			b.circle(sp, 1.6, Color(0.86, 0.80, 0.68, 0.7))
			b.circle(sp + Vector2(5.0, 3.0), 1.2, Color(0.50, 0.44, 0.34, 0.6))
	# the trees' shade: dapples of sun through the crown on the gravel
	for tp: Vector2 in LevelBuild.BARRI_TREES:
		if tp.y < lo - 120.0 or tp.y > hi + 80.0:
			continue
		var sc := tp + Shade.light * 50.0
		for d in range(7):
			var dp := sc + Vector2((_h1(int(tp.y) + d, 51.0) - 0.5) * 70.0, (_h1(int(tp.y) + d, 52.0) - 0.5) * 34.0)
			b.circle(dp, 3.0 + _h1(int(tp.y) + d, 53.0) * 4.0, Color(1.0, 0.96, 0.80, 0.10))
		b.circle(sc, 16.0, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.06))
	# a pram's two wheel tracks down the east side, a bike's single one down
	# the west, wandering as they go
	var ty := floorf(lo / 24.0) * 24.0
	while ty < hi:
		var px := 700.0 + sin(ty * 0.0031) * 40.0
		var px2 := 700.0 + sin((ty + 24.0) * 0.0031) * 40.0
		for o: float in [-7.0, 7.0]:
			b.line(Vector2(px + o, ty), Vector2(px2 + o, ty + 24.0), Color(0.50, 0.43, 0.32, 0.20), 1.4)
		var bx := 540.0 + sin(ty * 0.0043 + 1.0) * 52.0
		var bx2 := 540.0 + sin((ty + 24.0) * 0.0043 + 1.0) * 52.0
		b.line(Vector2(bx, ty), Vector2(bx2, ty + 24.0), Color(0.50, 0.43, 0.32, 0.16), 1.2)
		ty += 24.0
	# where the rain stood: darker stains with a crust of fine silt round them
	for st: Vector3 in PUDDLE_STAINS:
		if st.y < lo - 60.0 or st.y > hi + 60.0:
			continue
		var sp := Vector2(st.x, st.y)
		# the silt crust fades out into the gravel, the stain darkens inward:
		# a flat rim read as a sticker on the ground
		b.glow(sp, st.z + 8.0, Color(0.80, 0.74, 0.60, 0.14), 0.75)
		b.glow(sp, st.z, Color(0.50, 0.44, 0.34, 0.30), 0.5)
		b.glow(sp + Vector2(st.z * 0.5, 2.0), st.z * 0.65, Color(0.50, 0.44, 0.34, 0.20), 0.4)
		b.glow(sp - Vector2(st.z * 0.4, 1.0), st.z * 0.5, Color(0.46, 0.40, 0.31, 0.18), 0.4)
	# the gravel raked smooth beside the petanca pitch, the rake's teeth in it
	var pp: Rect2 = LevelBuild.BARRI_PETANCA
	if pp.end.y > lo - 20.0 and pp.position.y < hi + 20.0:
		var rk := Rect2(pp.end.x + 10.0, pp.position.y + 20.0, 64.0, pp.size.y - 40.0)
		b.rect(rk, Color(0.82, 0.74, 0.58, 0.35))
		var ry := rk.position.y + 4.0
		while ry < rk.end.y:
			b.line(Vector2(rk.position.x + 2.0, ry), Vector2(rk.end.x - 2.0, ry), Color(0.60, 0.52, 0.40, 0.30), 1.0)
			ry += 5.0
		# the rake, laid down at its edge
		b.line(Vector2(rk.end.x + 4.0, rk.position.y + 10.0), Vector2(rk.end.x + 4.0, rk.position.y + 70.0), Color(0.58, 0.42, 0.26), 2.2)
		b.rect(Rect2(rk.end.x - 6.0, rk.position.y + 6.0, 20.0, 4.0), Color(0.30, 0.30, 0.32))
	# a band of panots across the gravel at each gate in the railing, where the
	# paved path from the gate meets the square
	for g: Vector2 in RAIL_GATES:
		if g.y < lo - 30.0 or g.y > hi + 30.0:
			continue
		_panots(b, 401.0, 880.0, g.y - 18.0, g.y + 18.0, 18.0)
		b.rect(Rect2(401.0, g.y - 20.0, 479.0, 2.0), GRANITE)
		b.rect(Rect2(401.0, g.y + 18.0, 479.0, 2.0), GRANITE)
		b.rect(Rect2(401.0, g.y - 18.0, 479.0, 1.2), GRANITE_JOINT)
		b.rect(Rect2(401.0, g.y + 16.8, 479.0, 1.2), GRANITE_JOINT)
	# things dropped on the gravel: a ball, a dummy, a glove, drifts of leaves
	# against the edging
	for dr: Vector3 in LEAF_DRIFTS:
		if dr.y < lo - 40.0 or dr.y > hi + 40.0:
			continue
		for li in range(14):
			var lp := Vector2(dr.x + (_h1(int(dr.y) + li, 61.0) - 0.5) * dr.z * 2.0,
				dr.y + (_h1(int(dr.y) + li, 62.0) - 0.5) * dr.z * 3.2)
			b.circle(lp, 3.2, LEAF_COLS[li % LEAF_COLS.size()])
	for dt: Vector3 in DROPPED:
		if dt.y < lo - 20.0 or dt.y > hi + 20.0:
			continue
		var dp2 := Vector2(dt.x, dt.y)
		b.circle(dp2 + Shade.light * 2.0, 5.0, Color(0, 0, 0, 0.16))
		match int(dt.z):
			0:      # a child's ball, red and yellow
				b.circle(dp2, 5.5, Color(0.90, 0.24, 0.20))
				b.circle(dp2 + Vector2(-1.5, -1.5), 2.6, Color(0.96, 0.84, 0.26))
			1:      # a dummy
				b.circle(dp2, 4.0, Color(0.56, 0.78, 0.92))
				b.circle(dp2 + Vector2(4, 0), 2.0, Color(0.96, 0.94, 0.90))
			2:      # a glove
				b.rect(Rect2(dp2 - Vector2(4, 3), Vector2(8, 7)), Color(0.36, 0.30, 0.46))
				for f in range(3):
					b.rect(Rect2(dp2.x - 4.0 + float(f) * 3.0, dp2.y - 7.0, 2.0, 4.0), Color(0.36, 0.30, 0.46))
			_:      # a hair clip, bright pink
				b.rect(Rect2(dp2 - Vector2(4, 1.5), Vector2(8, 3)), Color(0.94, 0.40, 0.66))
	# the setts across each end of the square: three rows, staggered
	for sy: float in [-1560.0, -3330.0]:
		if sy < lo - 40.0 or sy > hi + 40.0:
			continue
		b.rect(Rect2(402.0, sy - 20.0, 476.0, 40.0), GRANITE_JOINT)
		for row in range(3):
			var off := 0.0 if row % 2 == 0 else 13.0
			var sx := 402.0 - off
			while sx < 878.0:
				var x0 := maxf(sx + 1.0, 402.0)
				var x1 := minf(sx + 25.0, 878.0)
				if x1 > x0:
					var g := GRANITE.lerp(Color(0.62, 0.60, 0.57), _h1(int(sx) + row * 97, sy))
					b.rect(Rect2(x0, sy - 19.0 + float(row) * 13.0, x1 - x0, 12.0), g)
				sx += 26.0
	# the granite edging between the gravel and the lawns, its shadow on the gravel
	var edge_hi: float = minf(hi, float(m.START_Y) + 64.0)
	if edge_hi > lo:
		for side: float in [-1.0, 1.0]:
			var ex: float = 394.0 if side < 0.0 else 880.0
			b.rect(Rect2(ex + (7.0 if side < 0.0 else -2.0), lo, 2.0, edge_hi - lo), Color(0.40, 0.34, 0.26, 0.30))
			b.rect(Rect2(ex, lo, 7.0, edge_hi - lo), Color(0.60, 0.59, 0.56))
			b.rect(Rect2(ex, lo, 7.0, 1.5), Color(0.74, 0.73, 0.70))
			b.rect(Rect2(ex + 1.0, lo, 2.0, edge_hi - lo), Color(0.72, 0.71, 0.68))
			var jy := floorf(lo / 64.0) * 64.0
			while jy < edge_hi:
				b.rect(Rect2(ex, jy, 7.0, 1.5), Color(0.44, 0.43, 0.41))
				jy += 64.0
			# flush threshold stones where the desire paths cross the edging
			for g: Vector2 in RAIL_GATES:
				if g.y > lo - 24.0 and g.y < edge_hi + 24.0 and ((side < 0.0 and g.x < 640.0) or (side > 0.0 and g.x > 640.0)):
					b.rect(Rect2(ex, g.y - 18.0, 7.0, 36.0), GRANITE.lightened(0.06))
					b.rect(Rect2(ex, g.y - 20.0, 7.0, 2.0), GRANITE_JOINT)
					b.rect(Rect2(ex, g.y + 18.0, 7.0, 2.0), GRANITE_JOINT)
	# along the south entrance (where the park meets the home finca's pavement):
	# a granite border and panot pavement strip across the square and lawns,
	# right up to the finca's wall at START_Y + 94 so no raw gravel or grass
	# peeks between the park and the home block's awnings
	_draw_south_pavement(m, b, lo, hi)


static func _draw_south_pavement(m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	var s_edge: float = float(m.START_Y) + 64.0
	var s_wall: float = float(m.START_Y) + 96.0
	if bot <= s_edge - 8.0 or top >= s_wall + 4.0:
		return
	var x0: float = -400.0 if m.tutorial_mode else RAIL_W
	var x1: float = 1700.0 if m.tutorial_mode else RAIL_E
	_panots(b, x0, x1, s_edge, s_wall, 16.0)
	b.rect(Rect2(x0, s_edge - 4.0, x1 - x0, 5.0), GRANITE)
	b.rect(Rect2(x0, s_edge - 4.0, x1 - x0, 1.5), Color(0.78, 0.77, 0.74))
	b.rect(Rect2(x0, s_edge + 1.0, x1 - x0, 1.5), GRANITE_JOINT)
	var sjx := x0 + 32.0
	while sjx < x1 - 4.0:
		b.rect(Rect2(sjx, s_edge - 4.0, 1.5, 5.0), GRANITE_JOINT)
		sjx += 32.0


static func _draw_neighbourhood(m: Node2D, top: float, bot: float) -> void:
	if bot <= top:
		return
	var b := ShapeBatch.new()
	_desire_paths(m, b, top, bot)
	_draw_lawns(m, b, top, bot)
	b.flush(m._wc)


# what stands past the lawns and does not move: the streets, the railings and
# their gates, and the street's plane trees (drawn once, see build_layer)
static func _draw_streets(m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	_draw_west_street(m, b, top, bot)
	_draw_east_block(m, b, top, bot)
	for side: float in [-1.0, 1.0]:
		var rail: float = RAIL_E if side > 0.0 else RAIL_W
		# the railing: its rail, a post every few feet, and a return along the
		# south lawn edge to the square's granite edging
		var s_rail: float = float(m.START_Y) + 64.0
		var r_bot: float = minf(bot, s_rail)
		if r_bot > top:
			b.rect(Rect2(rail - 2.0, top, 4.0, r_bot - top), RAILING)
			var py := floorf(top / 16.0) * 16.0
			while py < r_bot:
				b.circle(Vector2(rail, py), 2.6, RAILING)
				py += 16.0
		if bot >= s_rail and top <= s_rail + 8.0:
			var rx0: float = RAIL_W if side < 0.0 else 884.0
			var rx1: float = 397.0 if side < 0.0 else RAIL_E
			b.rect(Rect2(rx0, s_rail - 2.0, rx1 - rx0, 4.0), RAILING)
			var rpx := rx0
			while rpx <= rx1 + 1.0:
				b.circle(Vector2(minf(rpx, rx1), s_rail), 2.8, RAILING)
				rpx += 18.0
			b.circle(Vector2(rx1 if side < 0.0 else rx0, s_rail), 4.2, RAILING)
			b.circle(Vector2(rx1 if side < 0.0 else rx0, s_rail), 1.8, RAILING.lightened(0.3))
	for g: Vector2 in RAIL_GATES:
		if g.y > top - 30.0 and g.y < bot + 30.0:
			var gside := 1.0 if g.x > 640.0 else -1.0
			b.rect(Rect2(g.x - 4.0, g.y - 22.0, 8.0, 44.0), PANOT)
			for gy: float in [g.y - 22.0, g.y + 22.0]:
				b.circle(Vector2(g.x, gy), 4.5, RAILING)
				b.circle(Vector2(g.x, gy), 2.0, RAILING.lightened(0.3))
			b.line(Vector2(g.x, g.y - 20.0), Vector2(g.x + gside * 18.0, g.y - 6.0), RAILING, 2.0)
	# the street's plane trees on the pavements, crowns over the railing's foot
	for side: float in [-1.0, 1.0]:
		var rail2: float = RAIL_E if side > 0.0 else RAIL_W
		var ty2 := floorf(top / STREET_TREE_STEP) * STREET_TREE_STEP
		while ty2 < bot + 40.0:
			var tp := Vector2(rail2 + side * 28.0, ty2 + (70.0 if side > 0.0 else 0.0))
			var clear_ends: bool = tp.y > _rail_top(m) + 34.0 and tp.y < float(m.START_Y) + 54.0
			if clear_ends and absf(tp.y - BICING_Y) > 150.0 and not (side > 0.0 and _near_shop(tp.y, 60.0)):
				b.circle(tp + Shade.light * 14.0, 30.0, Color(0, 0, 0, 0.18))
				b.circle(tp, 30.0, Color(0.24, 0.40, 0.22))
				b.circle(tp - Shade.light * 8.0, 20.0, Color(0.32, 0.50, 0.28))
				b.circle(tp - Shade.light * 13.0, 9.0, Color(0.42, 0.60, 0.34))
			ty2 += STREET_TREE_STEP


static func _near_shop(y: float, d: float) -> bool:
	for s: Vector2 in SHOPS:
		if absf(y - s.x) < d + 60.0:
			return true
	return false


static func _panots(b: ShapeBatch, x0: float, x1: float, top: float, bot: float, tile := 27.0) -> void:
	b.rect(Rect2(x0, top, x1 - x0, bot - top), PANOT)
	Panot.flor(b, x0, x1, top, bot, Panot.INK, Panot.SHINE, tile)


static func _street_paperera(m: Node2D, b: ShapeBatch, p: Vector2) -> void:
	b.circle(p + Shade.light * 3.0, 9.0, _shadow(m))
	b.line(p + Vector2(-9.5, 0.0), p + Vector2(9.5, 0.0), Color(0.19, 0.20, 0.22), 2.2)
	for sx: float in [-9.5, 9.5]:
		b.circle(p + Vector2(sx, 0.0), 2.4, Color(0.19, 0.20, 0.22))
	b.circle(p, 7.2, Color(0.63, 0.66, 0.68))
	b.circle(p, 5.0, Color(0.13, 0.14, 0.15))
	b.circle(p + Vector2(-1.0, -1.0), 3.6, Color(0.20, 0.21, 0.23))


static func _street_pilona(m: Node2D, b: ShapeBatch, p: Vector2) -> void:
	b.circle(p + Shade.light * 3.0, 6.0, _shadow(m))
	b.circle(p, 5.2, Color(0.12, 0.12, 0.12))
	b.circle(p, 4.0, Color(0.22, 0.21, 0.20))
	b.circle(p - Vector2(1.0, 1.0), 1.8, Color(0.46, 0.44, 0.40))


static func _zebra(b: ShapeBatch, x0: float, x1: float, cy: float, h := 44.0) -> void:
	var n := 5
	var bw := (x1 - x0) / float(n * 2 - 1)
	for i in range(n):
		var bx := x0 + float(i * 2) * bw
		b.rect(Rect2(bx, cy - h * 0.5, bw, h), Color(0.92, 0.91, 0.87, 0.88))


# West: pavement, kerb, the one-way street, what is parked in its lane, and
# the rooftops of the blocks past it
static func _draw_west_street(m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	var kerb_x := RAIL_W - PAVE_W
	var far_x := kerb_x - STREET_W
	_panots(b, kerb_x, RAIL_W, top, bot, 27.0)
	b.rect(Rect2(kerb_x, top, 6.0, bot - top), KERB)
	b.rect(Rect2(far_x, top, STREET_W, bot - top), ASPHALT)
	# the lane's parking bays, painted (skipped across crossings)
	var by := floorf(top / 92.0) * 92.0
	while by < bot:
		var near_xing := false
		for g: Vector2 in RAIL_GATES:
			if g.x == RAIL_W and absf(by - g.y) < 42.0:
				near_xing = true
				break
		if not near_xing:
			b.rect(Rect2(kerb_x - 48.0, by, 48.0, 1.5), Color(0.86, 0.86, 0.82, 0.45))
		by += 92.0
	# pedestrian crossings at the west railing's gates: panots step down at a dropped kerb
	# onto asphalt with zebra stripes, flanked by cast-iron pilones
	for g: Vector2 in RAIL_GATES:
		if g.x != RAIL_W or g.y < top - 60.0 or g.y > bot + 60.0:
			continue
		b.rect(Rect2(kerb_x - 2.0, g.y - 26.0, 10.0, 52.0), ASPHALT.lightened(0.08))
		b.rect(Rect2(kerb_x + 6.0, g.y - 26.0, 4.0, 52.0), KERB.darkened(0.08))
		_zebra(b, far_x + 12.0, kerb_x - 10.0, g.y, 44.0)
		_street_pilona(m, b, Vector2(kerb_x + 10.0, g.y - 34.0))
		_street_pilona(m, b, Vector2(kerb_x + 10.0, g.y + 34.0))
	# street bins along the west pavement
	for wy: float in [-480.0, -1370.0, -2620.0, -3330.0, -4210.0]:
		if wy > top - 24.0 and wy < bot + 24.0:
			_street_paperera(m, b, Vector2(RAIL_W - 14.0, wy))
	# motorbikes parked nose to the kerb, a gap here and there
	var my := floorf(top / 46.0) * 46.0
	while my < bot:
		var k := int(absf(my) / 46.0)
		var in_terrace := my > TERRACE_LANE.x - 30.0 and my < TERRACE_LANE.y + 10.0
		var in_recycle := my > RECYCLE_LANE.x - 30.0 and my < RECYCLE_LANE.y + 10.0
		var in_xing := false
		for g: Vector2 in RAIL_GATES:
			if g.x == RAIL_W and absf(my + 23.0 - g.y) < 56.0:
				in_xing = true
				break
		if _h1(k, -1.0) > 0.35 and absf(my - BICING_Y) > 140.0 and not in_terrace and not in_recycle and not in_xing:
			_motorbike(b, Vector2(kerb_x - 26.0, my + 23.0), -1.0, _h1(k, 2.0))
		my += 46.0
	if TERRACE_LANE.y > top and TERRACE_LANE.x < bot:
		_lane_terrace(m, b, kerb_x)
	if RECYCLE_LANE.y > top and RECYCLE_LANE.x < bot:
		_recycling(m, b, kerb_x)
	if BICING_Y > top - 140.0 and BICING_Y < bot + 140.0:
		_bicing(m, b, Vector2(kerb_x - 22.0, BICING_Y))
	_terrats(b, far_x, -1.0, top, bot)


# The bar across the road from the entrance puts its terrace out on a timber
# platform in the parking lane: a planter at each end, tables and chairs,
# parasols furled by the kerb
static func _lane_terrace(m: Node2D, b: ShapeBatch, kerb_x: float) -> void:
	var r := Rect2(kerb_x - 50.0, TERRACE_LANE.x, 46.0, TERRACE_LANE.y - TERRACE_LANE.x)
	b.rect(Rect2(r.position + Shade.light * 3.0, r.size), _shadow(m))
	b.rect(r, TIMBER)
	var py := r.position.y + 6.0
	while py < r.end.y:
		b.rect(Rect2(r.position.x, py, r.size.x, 1.0), TIMBER.darkened(0.2))
		py += 8.0
	b.rect(Rect2(r.position.x, r.position.y, 3.0, r.size.y), Color(0.86, 0.86, 0.84))
	for pyy: float in [r.position.y + 10.0, r.end.y - 10.0]:
		b.rect(Rect2(r.position.x + 6.0, pyy - 8.0, 34.0, 16.0), Color(0.40, 0.40, 0.42))
		b.circle(Vector2(r.position.x + 14.0, pyy), 6.0, Color(0.26, 0.46, 0.26))
		b.circle(Vector2(r.position.x + 30.0, pyy), 6.0, Color(0.30, 0.52, 0.28))
	var ty := r.position.y + 50.0
	var k := 0
	while ty < r.end.y - 40.0:
		var tc := Vector2(r.get_center().x, ty)
		for cd: Vector2 in [Vector2(-14, 0), Vector2(14, 0)]:
			b.rect(Rect2(tc + cd - Vector2(5, 5), Vector2(10, 10)), Color(0.28, 0.28, 0.30))
		b.circle(tc + Shade.light * 2.0, 9.0, _shadow(m))
		b.circle(tc, 9.0, Color(0.88, 0.88, 0.86))
		b.circle(tc + Vector2(-3, -2), 2.4, Color(0.94, 0.94, 0.92) if k % 2 == 0 else Color(0.62, 0.34, 0.18))
		b.circle(tc + Vector2(3, 2), 2.0, Color(0.96, 0.84, 0.40))
		ty += 52.0
		k += 1


# The containers in the parking lane: yellow packaging, blue paper, the green
# glass igloo, brown organic, grey everything else
static func _recycling(m: Node2D, b: ShapeBatch, kerb_x: float) -> void:
	var cols: Array[Color] = [Color(0.92, 0.76, 0.18), Color(0.20, 0.42, 0.72), Color(0.22, 0.52, 0.30),
		Color(0.48, 0.32, 0.20), Color(0.42, 0.44, 0.46)]
	var y := RECYCLE_LANE.x + 14.0
	for i in range(cols.size()):
		var c := Vector2(kerb_x - 24.0, y + 20.0)
		if i == 2:
			b.circle(c + Shade.light * 4.0, 19.0, _shadow(m))
			b.circle(c, 19.0, cols[i])
			b.circle(c, 12.0, cols[i].lightened(0.12))
			b.circle(c, 4.0, cols[i].darkened(0.3))
		else:
			var r := Rect2(c - Vector2(18.0, 19.0), Vector2(36.0, 38.0))
			b.rect(Rect2(r.position + Shade.light * 4.0, r.size), _shadow(m))
			b.rect(r, cols[i].darkened(0.15))
			b.rect(r.grow(-3.0), cols[i])
			b.rect(Rect2(r.position.x + 3.0, r.get_center().y - 1.0, r.size.x - 6.0, 2.0), cols[i].darkened(0.25))
			b.rect(Rect2(r.position.x - 2.0, r.position.y + 6.0, 3.0, 8.0), Color(0.2, 0.2, 0.22))
		y += 42.0
	# a flattened box someone left beside them
	b.rect(Rect2(kerb_x - 44.0, y + 6.0, 30.0, 20.0), Color(0.70, 0.56, 0.38))
	b.line(Vector2(kerb_x - 44.0, y + 16.0), Vector2(kerb_x - 14.0, y + 16.0), Color(0.56, 0.44, 0.30), 1.0)


# East: the block of flats faces the park across its pavement. From above,
# its front: balconies out over the pavement with their plants, washing and
# air conditioners, shop awnings and signs at street level, and the roofs.
static func _draw_east_block(m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	_panots(b, RAIL_E, FACADE_E, top, bot, 27.0)
	_terrats(b, FACADE_E, 1.0, top, bot)
	# the facade's foot, a line of shade along it
	b.rect(Rect2(FACADE_E - 4.0, top, 4.0, bot - top), Color(0, 0, 0, 0.12))
	# residential building entries (portal + doormat) between shops
	var dy := floorf(top / 232.0) * 232.0
	while dy < bot:
		if not _near_shop(dy, 20.0):
			b.rect(Rect2(FACADE_E - 5.0, dy - 14.0, 5.0, 28.0), Color(0.28, 0.22, 0.18))
			b.rect(Rect2(FACADE_E - 12.0, dy - 10.0, 7.0, 20.0), Color(0.46, 0.36, 0.28))
			b.rect(Rect2(FACADE_E - 10.0, dy - 8.0, 4.0, 16.0), Color(0.60, 0.48, 0.36))
		dy += 232.0
	# the balconies, one a floor-width apart, skipping the shopfronts
	var y := floorf(top / 58.0) * 58.0
	while y < bot:
		var k := int(absf(y) / 58.0)
		if not _near_shop(y + 20.0, 0.0):
			_balcony(b, Vector2(FACADE_E, y + 10.0), k)
		y += 58.0
	# street bins along the east pavement
	for ey: float in [-260.0, -760.0, -1480.0, -2140.0, -2820.0, -3560.0, -4320.0]:
		if ey > top - 24.0 and ey < bot + 24.0:
			_street_paperera(m, b, Vector2(RAIL_E + 14.0, ey))
	for s: Vector2 in SHOPS:
		if s.x > top - 120.0 and s.x < bot + 120.0:
			_shopfront(m, b, s.x, int(s.y))


static func _balcony(b: ShapeBatch, at: Vector2, k: int) -> void:
	var r := Rect2(at.x - 16.0, at.y, 16.0, 34.0)
	b.rect(Rect2(r.position + Vector2(-3.0, 4.0), r.size), Color(0, 0, 0, 0.14))
	b.rect(r, Color(0.80, 0.76, 0.70))
	b.rect(Rect2(r.position.x, r.position.y, 2.0, r.size.y), Color(0.20, 0.22, 0.24))
	b.rect(Rect2(r.position.x, r.position.y, r.size.x, 2.0), Color(0.20, 0.22, 0.24))
	b.rect(Rect2(r.position.x, r.end.y - 2.0, r.size.x, 2.0), Color(0.20, 0.22, 0.24))
	match int(_h1(k, 21.0) * 5.0):
		0:      # geraniums in a row of pots
			for i in range(3):
				var p := Vector2(r.position.x + 6.0, r.position.y + 7.0 + float(i) * 10.0)
				b.circle(p, 3.6, Color(0.62, 0.36, 0.24))
				b.circle(p, 2.8, Color(0.28, 0.50, 0.26))
				b.circle(p + Vector2(-1, -1), 1.4, Color(0.92, 0.22, 0.30))
		1:      # washing on a rack
			for i in range(3):
				b.rect(Rect2(r.position.x + 3.0, r.position.y + 4.0 + float(i) * 10.0, 7.0, 7.0), WASHING[(k + i) % WASHING.size()])
		2:      # the air conditioner's box and a chair
			b.rect(Rect2(r.position.x + 3.0, r.position.y + 4.0, 8.0, 12.0), Color(0.90, 0.90, 0.88))
			b.circle(Vector2(r.position.x + 7.0, r.position.y + 10.0), 3.0, Color(0.60, 0.62, 0.64))
			b.rect(Rect2(r.position.x + 3.0, r.position.y + 21.0, 7.0, 8.0), Color(0.22, 0.34, 0.50))
		3:      # a bike stood on its end, a big leafy plant
			b.line(Vector2(r.position.x + 5.0, r.position.y + 4.0), Vector2(r.position.x + 5.0, r.position.y + 18.0), Color(0.12, 0.12, 0.12), 2.0)
			b.circle(Vector2(r.position.x + 7.0, r.position.y + 26.0), 5.0, Color(0.24, 0.46, 0.24))
			b.circle(Vector2(r.position.x + 6.0, r.position.y + 25.0), 3.0, Color(0.36, 0.58, 0.32))
		_:      # a flag of a striped blind let down
			for i in range(5):
				b.rect(Rect2(r.position.x + 2.0, r.position.y + 2.0 + float(i) * 6.0, 10.0, 3.0),
					Color(0.84, 0.70, 0.36) if i % 2 == 0 else Color(0.92, 0.88, 0.78))


# a shopfront on the east block: an awning or sign out over the pavement, and
# what it sets out in front
static func _shopfront(m: Node2D, b: ShapeBatch, y: float, kind: int) -> void:
	var fx := FACADE_E
	match kind:
		0:      # the corner bar: a green (or terracotta) awning and its tables on the pavement
			var second := y < -1000.0
			var stripe := Color(0.68, 0.28, 0.22) if second else Color(0.18, 0.44, 0.32)
			_awning(b, Rect2(fx - 30.0, y - 70.0, 30.0, 140.0), stripe, Color(0.92, 0.90, 0.84))
			for i in range(3):
				var tc := Vector2(fx - 42.0, y - 52.0 + float(i) * 52.0)
				b.circle(tc + Shade.light * 2.0, 8.0, _shadow(m))
				b.circle(tc, 8.0, Color(0.74, 0.74, 0.72))
				b.circle(tc + Vector2(-2, -1), 2.2, Color(0.96, 0.84, 0.40))
				for cd: Vector2 in [Vector2(0, -13), Vector2(0, 13)]:
					b.rect(Rect2(tc + cd - Vector2(4.5, 4.5), Vector2(9, 9)), Color(0.30, 0.48, 0.62) if second else Color(0.84, 0.30, 0.20))
			# the A-board with the menu chalked on it
			b.rect(Rect2(fx - 46.0 + Shade.light.x * 2.0, y + 86.0 + Shade.light.y * 2.0, 10.0, 14.0), _shadow(m))
			b.rect(Rect2(fx - 46.0, y + 86.0, 10.0, 14.0), Color(0.16, 0.16, 0.18))
			b.rect(Rect2(fx - 45.0, y + 88.0, 8.0, 10.0), Color(0.86, 0.86, 0.84, 0.28))
		1:      # the corner bakery (forn de pa): warm awning, bread baskets, slatted bench
			b.rect(Rect2(fx - 6.0, y - 48.0, 6.0, 96.0), Color(0.96, 0.84, 0.56))
			_awning(b, Rect2(fx - 28.0, y - 52.0, 28.0, 104.0), Color(0.62, 0.34, 0.18), Color(0.96, 0.91, 0.78))
			# wicker bread baskets with golden baguettes & round loaves
			for bi in range(2):
				var br := Rect2(fx - 46.0, y - 44.0 + float(bi) * 24.0, 16.0, 19.0)
				b.rect(Rect2(br.position + Shade.light * 2.5, br.size), _shadow(m))
				b.rect(br, Color(0.66, 0.48, 0.26))
				b.rect(br.grow(-2.0), Color(0.80, 0.62, 0.36))
				if bi == 0:
					for li in range(3):
						b.line(br.position + Vector2(3.5 + float(li) * 4.5, 3.5), br.position + Vector2(3.5 + float(li) * 4.5, 15.5), Color(0.88, 0.64, 0.26), 2.8)
				else:
					for li in range(4):
						b.circle(br.position + Vector2(5.0 + float(li % 2) * 6.0, 6.0 + float(li / 2) * 7.0), 2.8, Color(0.86, 0.60, 0.24))
			# slatted timber bench by the bakery door
			var bnr := Rect2(fx - 45.0, y + 10.0, 12.0, 36.0)
			b.rect(Rect2(bnr.position + Shade.light * 2.5, bnr.size), _shadow(m))
			b.rect(bnr, TIMBER)
			b.rect(Rect2(bnr.position.x + 1.0, bnr.position.y + 1.0, 3.0, bnr.size.y - 2.0), TIMBER_LIT)
			b.rect(Rect2(bnr.position.x + 6.0, bnr.position.y + 1.0, 3.0, bnr.size.y - 2.0), TIMBER_LIT)
			b.rect(Rect2(bnr.position.x, bnr.position.y, bnr.size.x, 2.0), Color(0.22, 0.22, 0.24))
			b.rect(Rect2(bnr.position.x, bnr.end.y - 2.0, bnr.size.x, 2.0), Color(0.22, 0.22, 0.24))
			# A-board chalk sign
			b.rect(Rect2(fx - 44.0, y + 54.0, 9.0, 12.0), Color(0.32, 0.22, 0.14))
			b.rect(Rect2(fx - 43.0, y + 56.0, 7.0, 8.0), Color(0.20, 0.22, 0.20))
		2:      # the newspaper kiosk (quiosc): green steel, ribbed roof, magazine racks, postcard spinner
			var kr := Rect2(fx - 48.0, y - 40.0, 40.0, 80.0)
			b.rect(Rect2(kr.position + Shade.light * 5.0, kr.size), _shadow(m))
			b.rect(kr, KIOSK_GREEN)
			b.rect(kr.grow(-3.0), KIOSK_GREEN.lightened(0.08))
			# roof ribs & skylight vent
			for ri in range(4):
				b.line(Vector2(kr.position.x + 4.0, kr.position.y + 14.0 + float(ri) * 17.0),
					Vector2(kr.end.x - 4.0, kr.position.y + 14.0 + float(ri) * 17.0), KIOSK_GREEN.darkened(0.18), 1.4)
			b.rect(Rect2(kr.position.x + 12.0, kr.position.y + 24.0, 16.0, 32.0), KIOSK_GREEN.lightened(0.16))
			# front magazine & newspaper rack
			b.rect(Rect2(kr.position.x - 6.0, kr.position.y + 6.0, 6.0, kr.size.y - 12.0), Color(0.88, 0.88, 0.82))
			for i in range(6):
				b.rect(Rect2(kr.position.x - 5.0, kr.position.y + 8.0 + float(i) * 11.0, 4.5, 9.0), KIOSK_COVERS[i])
			# red & white header awning + postcard spinner at south corner
			b.rect(Rect2(kr.position.x + 4.0, kr.position.y - 5.0, kr.size.x - 8.0, 5.0), Color(0.86, 0.20, 0.18))
			var sp := Vector2(kr.position.x - 5.0, kr.end.y + 10.0)
			b.circle(sp + Shade.light * 2.0, 6.5, _shadow(m))
			b.circle(sp, 6.0, Color(0.76, 0.76, 0.74))
			b.line(sp + Vector2(-5, 0), sp + Vector2(5, 0), Color(0.92, 0.90, 0.84), 2.0)
			b.line(sp + Vector2(0, -5), sp + Vector2(0, 5), Color(0.46, 0.70, 0.88), 2.0)
		3:      # the pharmacy: white & mint fascia, projecting illuminated green cross, scale
			b.rect(Rect2(fx - 7.0, y - 46.0, 7.0, 92.0), Color(0.95, 0.97, 0.96))
			b.rect(Rect2(fx - 7.0, y - 46.0, 3.0, 92.0), Color(0.18, 0.62, 0.38))
			var c := Vector2(fx - 22.0, y)
			b.line(Vector2(fx, y), c, Color(0.30, 0.30, 0.32), 2.4)
			b.glow(c, 30.0, Color(0.30, 0.92, 0.42, 0.28 + 0.34 * Game.lamp_glow()))
			b.rect(Rect2(c.x - 11.0, c.y - 4.0, 22.0, 8.0), Color(0.14, 0.64, 0.28))
			b.rect(Rect2(c.x - 4.0, c.y - 11.0, 8.0, 22.0), Color(0.14, 0.64, 0.28))
			b.rect(Rect2(c.x - 2.2, c.y - 8.5, 4.4, 17.0), Color(0.50, 0.96, 0.56))
			b.rect(Rect2(c.x - 8.5, c.y - 2.2, 17.0, 4.4), Color(0.50, 0.96, 0.56))
			# pharmacy scale / poster stand & bay pot by the door
			b.rect(Rect2(fx - 38.0, y + 26.0, 10.0, 12.0), Color(0.88, 0.90, 0.90))
			b.rect(Rect2(fx - 36.0, y + 28.0, 6.0, 6.0), Color(0.24, 0.66, 0.42))
			b.circle(Vector2(fx - 32.0, y - 34.0), 6.5, Color(0.62, 0.36, 0.24))
			b.circle(Vector2(fx - 32.0, y - 34.0), 5.0, Color(0.26, 0.48, 0.26))
		4:      # the greengrocer: a green awning and crates of fruit out front
			_awning(b, Rect2(fx - 28.0, y - 60.0, 28.0, 120.0), Color(0.26, 0.52, 0.28), Color(0.90, 0.92, 0.84))
			var fruit: Array[Color] = [Color(0.96, 0.56, 0.14), Color(0.86, 0.18, 0.16), Color(0.94, 0.86, 0.26), Color(0.50, 0.70, 0.24)]
			for i in range(4):
				var cr := Rect2(fx - 48.0, y - 50.0 + float(i) * 26.0, 18.0, 22.0)
				b.rect(Rect2(cr.position + Shade.light * 2.0, cr.size), _shadow(m))
				b.rect(cr, TIMBER_LIT)
				for f in range(4):
					b.circle(cr.position + Vector2(5.0 + float(f % 2) * 8.0, 6.0 + float(f / 2) * 9.0), 3.6, fruit[i])
		6:      # the florist: a pink awning, buckets of flowers out on the pavement
			_awning(b, Rect2(fx - 26.0, y - 50.0, 26.0, 100.0), Color(0.80, 0.36, 0.50), Color(0.96, 0.92, 0.92))
			var blooms: Array[Color] = [Color(0.94, 0.86, 0.22), Color(0.90, 0.26, 0.32), Color(0.96, 0.96, 0.94), Color(0.62, 0.40, 0.80)]
			var shift := 1 if y < -2000.0 else 0
			for i in range(5):
				var bp := Vector2(fx - 38.0 - float(i % 2) * 8.0, y - 44.0 + float(i) * 20.0)
				b.circle(bp + Shade.light * 2.0, 8.0, _shadow(m))
				b.circle(bp, 7.0, Color(0.30, 0.32, 0.36))
				for f in range(5):
					b.circle(bp + Vector2.from_angle(TAU * float(f) / 5.0) * 3.6, 2.6, blooms[(i + shift) % blooms.size()])
				b.circle(bp, 2.0, Color(0.30, 0.50, 0.26))
		_:      # the hairdresser: a striped blind, barber pole and a pot by the door
			_awning(b, Rect2(fx - 24.0, y - 40.0, 24.0, 80.0), Color(0.30, 0.30, 0.34), Color(0.86, 0.86, 0.88))
			var pole := Vector2(fx - 28.0, y - 48.0)
			b.circle(pole + Shade.light * 2.0, 4.5, _shadow(m))
			b.circle(pole, 4.5, Color(0.92, 0.92, 0.94))
			b.rect(Rect2(pole.x - 2.0, pole.y - 3.5, 4.0, 3.0), Color(0.86, 0.20, 0.20))
			b.rect(Rect2(pole.x - 2.0, pole.y + 0.5, 4.0, 3.0), Color(0.20, 0.40, 0.78))
			b.circle(Vector2(fx - 28.0, y + 52.0), 7.0, Color(0.62, 0.36, 0.24))
			b.circle(Vector2(fx - 28.0, y + 52.0), 5.6, Color(0.28, 0.50, 0.26))


# an awning out over the pavement, its stripes across, its scalloped hem
static func _awning(b: ShapeBatch, r: Rect2, a: Color, c: Color) -> void:
	b.rect(Rect2(r.position + Vector2(-4.0, 5.0), r.size), Color(0, 0, 0, 0.16))
	var y := r.position.y
	var i := 0
	while y < r.end.y:
		b.rect(Rect2(r.position.x, y, r.size.x, minf(10.0, r.end.y - y)), a if i % 2 == 0 else c)
		y += 10.0
		i += 1
	var hy := r.position.y + 5.0
	while hy < r.end.y:
		b.circle(Vector2(r.position.x, hy), 3.0, a)
		hy += 10.0


# The lawns' pieces, in the order she meets them
static func _draw_lawns(m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	if _in_view(ROSEMARY_BED, top, bot):
		_shrub_bed(m, b, ROSEMARY_BED, ROSEMARY, Color(0.66, 0.70, 0.90), 1)
	if _in_view(FLOWER_BED, top, bot):
		_flower_bed(m, b)
	if _in_view(ROSE_BED, top, bot):
		_shrub_bed(m, b, ROSE_BED, Color(0.24, 0.40, 0.22), Color(0.86, 0.18, 0.24), 3)
	if CHESS.y > top - 60.0 and CHESS.y < bot + 60.0:
		_chess(m, b)
	if _in_view(PICNIC, top, bot):
		_picnic(m, b)
	if _in_view(SPECTATORS, top, bot):
		# the petanca's spectators, on a bench facing the pitch
		var sr := SPECTATORS
		b.rect(Rect2(sr.position + Shade.light * 3.0, sr.size), _shadow(m))
		b.rect(sr, TIMBER)
		b.rect(Rect2(sr.position.x, sr.position.y, 4.0, sr.size.y), TIMBER_LIT)
		_person(m, b, sr.position + Vector2(13.0, 16.0), Color(0.44, 0.40, 0.34), Color(0.30, 0.28, 0.26))
		_person(m, b, sr.position + Vector2(13.0, 46.0), Color(0.30, 0.36, 0.30), Color(0.86, 0.86, 0.88))
		b.circle(sr.position + Vector2(-8.0, 30.0), 4.0, Color(0.52, 0.36, 0.22))
	if _in_view(GYM_PAD, top, bot):
		_gym(m, b)
	if _in_view(LAVENDER_BED, top, bot):
		_shrub_bed(m, b, LAVENDER_BED, Color(0.46, 0.52, 0.44), LAVENDER, 2)
	if top < -2280.0 and bot > -2520.0:
		_kiosk_bar(m, b)
	if _in_view(PERGOLA, top, bot):
		_pergola(m, b)
	if top < -3800.0 and bot > -3920.0:
		_parent_bench(m, b)
	if _in_view(HORT, top, bot):
		_hort(m, b)
	for t: Vector2 in YOUNG_TREES:
		if t.y > top - 40.0 and t.y < bot + 40.0:
			_young_tree(m, b, t)
	if BAG_POST.y > top - 30.0 and BAG_POST.y < bot + 30.0:
		_bag_post(m, b, BAG_POST)


static func _in_view(r: Rect2, top: float, bot: float) -> bool:
	return r.end.y > top - 40.0 and r.position.y < bot + 40.0


# a raised bed edged in timber, clipped shrubs in a double row, in flower
static func _shrub_bed(m: Node2D, b: ShapeBatch, r: Rect2, leaf: Color, bloom: Color, salt: int) -> void:
	b.rect(Rect2(r.position + Shade.light * 4.0, r.size), _shadow(m))
	b.rect(r, TIMBER)
	b.rect(r.grow(-4.0), SOIL)
	var y := r.position.y + 18.0
	var k := 0
	while y < r.end.y - 10.0:
		for col in range(2):
			var p := Vector2(r.position.x + r.size.x * (0.28 + 0.44 * float(col)), y + float(col) * 12.0)
			var rr := (16.0 if salt == 1 else 12.0) + _h1(k * 2 + col, float(salt)) * 4.0
			b.circle(p + Shade.light * 4.0, rr, Color(0, 0, 0, 0.16))
			b.circle(p, rr, leaf.darkened(0.15))
			b.circle(p - Shade.light * 4.0, rr * 0.7, leaf)
			var nf := 4 if salt == 1 else 9
			for f in range(nf):
				var fa := TAU * _h1(k * 16 + col * 8 + f, float(salt) + 3.0)
				var fd := rr * (0.3 + 0.5 * _h1(k * 16 + col * 8 + f, float(salt) + 4.0))
				b.circle(p + Vector2.from_angle(fa) * fd, 2.0 if salt == 1 else 2.4, bloom)
		y += 36.0 if salt == 1 else 26.0
		k += 1


# the flower bed by the entrance: a stone edge, the season's planting in rings
static func _flower_bed(m: Node2D, b: ShapeBatch) -> void:
	var r := FLOWER_BED
	b.rect(Rect2(r.position + Shade.light * 3.0, r.size), _shadow(m))
	m._soft_rect(b, r, 18.0, GRANITE)
	m._soft_rect(b, r.grow(-5.0), 14.0, SOIL)
	var c := r.get_center()
	var rings: Array[Color] = [Color(0.92, 0.80, 0.22), Color(0.88, 0.30, 0.40), Color(0.94, 0.94, 0.92)]
	for i in range(3):
		var ry := r.size.y * 0.38 - float(i) * 18.0
		var rx := r.size.x * 0.34 - float(i) * 12.0
		var n := 18 - i * 4
		for j in range(n):
			var a := TAU * float(j) / float(n)
			var p := c + Vector2(cos(a) * rx, sin(a) * ry)
			b.circle(p, 4.4, Color(0.26, 0.46, 0.24))
			b.circle(p + Vector2(-1, -1), 2.4, rings[i])
	b.circle(c, 9.0, Color(0.22, 0.40, 0.22))
	b.circle(c - Shade.light * 2.0, 5.0, Color(0.34, 0.56, 0.30))


# The old folks' exercise corner on its rubber pad: a pedal machine, a double
# walker, a twisting disc and an arm wheel, two neighbours at them
static func _gym(m: Node2D, b: ShapeBatch) -> void:
	var r := GYM_PAD
	m._soft_rect(b, r.grow(3.0), 10.0, RUBBER_GREEN.darkened(0.25))
	m._soft_rect(b, r, 8.0, RUBBER_GREEN)
	var dot := RUBBER_GREEN.lightened(0.1)
	var y := r.position.y + 10.0
	while y < r.end.y:
		var x := r.position.x + 8.0 + fmod(y, 20.0) * 0.3
		while x < r.end.x - 4.0:
			b.circle(Vector2(x, y), 1.0, dot)
			x += 14.0
		y += 12.0
	for i in range(GYM_MACHINES.size()):
		var p: Vector2 = GYM_MACHINES[i]
		b.circle(p + Shade.light * 8.0, 14.0, _shadow(m))
		b.circle(p, 5.0, GYM_STEEL.darkened(0.2))
		match i:
			0:      # pedals: a seat and the crank
				b.rect(Rect2(p.x - 7.0, p.y + 2.0, 14.0, 9.0), GYM_YELLOW)
				b.circle(p + Vector2(0, -11), 6.0, GYM_STEEL)
				b.circle(p + Vector2(0, -11), 2.5, GYM_YELLOW)
			1:      # the walker: two swinging foot plates under a handle bar
				b.line(p + Vector2(-12, -4), p + Vector2(12, -4), GYM_STEEL, 3.0)
				b.rect(Rect2(p.x - 10.0, p.y + 2.0, 8.0, 12.0), GYM_YELLOW)
				b.rect(Rect2(p.x + 2.0, p.y + 6.0, 8.0, 12.0), GYM_YELLOW)
			2:      # the twisting disc to stand on
				b.circle(p + Vector2(0, 8), 10.0, GYM_YELLOW)
				b.circle(p + Vector2(0, 8), 6.0, GYM_YELLOW.darkened(0.2))
				b.line(p + Vector2(-10, -6), p + Vector2(10, -6), GYM_STEEL, 3.0)
			_:      # the arm wheel on its post
				b.circle(p + Vector2(-9, 0), 9.0, GYM_STEEL)
				b.circle(p + Vector2(-9, 0), 6.0, RUBBER_GREEN)
				b.line(p + Vector2(-17, 0), p + Vector2(-1, 0), GYM_YELLOW, 2.0)
	# two neighbours at it: one pedalling, one on the walker
	_person(m, b, GYM_MACHINES[0] + Vector2(0, 6), Color(0.62, 0.34, 0.46), Color(0.86, 0.86, 0.88))
	_person(m, b, GYM_MACHINES[1] + Vector2(0, 8), Color(0.30, 0.42, 0.62), Color(0.72, 0.70, 0.66))


# the kiosk bar by the square: a little green-and-cream cabin, its shutter up,
# and tables out on the lawn on a gravel pad, a couple of regulars
static func _kiosk_bar(m: Node2D, b: ShapeBatch) -> void:
	var pad := Rect2(900.0, -2500.0, 136.0, 210.0)
	m._soft_rect(b, pad, 16.0, Color(0.70, 0.63, 0.50))
	var kr := KIOSK
	b.rect(Rect2(kr.position + Shade.light * 6.0, kr.size), _shadow(m))
	b.rect(kr, Color(0.90, 0.86, 0.76))
	b.rect(kr.grow(-4.0), KIOSK_GREEN)
	for i in range(4):
		b.rect(Rect2(kr.position.x + 4.0 + float(i) * 16.0, kr.position.y + 4.0, 8.0, kr.size.y - 8.0), KIOSK_GREEN.lightened(0.08))
	# the counter's shutter, propped up over the side to the tables
	b.rect(Rect2(kr.position.x + 8.0, kr.end.y, kr.size.x - 16.0, 10.0), Color(0.92, 0.88, 0.80))
	b.rect(Rect2(kr.position.x + 8.0, kr.end.y + 8.0, kr.size.x - 16.0, 2.0), Color(0.80, 0.30, 0.20))
	# the ice cream sign on its stand
	b.circle(Vector2(kr.end.x + 8.0, kr.position.y + 6.0), 6.0, Color(0.96, 0.92, 0.84))
	b.circle(Vector2(kr.end.x + 8.0, kr.position.y + 3.0), 3.4, Color(0.92, 0.52, 0.62))
	for i in range(KIOSK_TABLES.size()):
		var tc: Vector2 = KIOSK_TABLES[i]
		for cd: Vector2 in [Vector2(-14, 2), Vector2(14, -2)]:
			b.rect(Rect2(tc + cd - Vector2(5, 5), Vector2(10, 10)), Color(0.82, 0.30, 0.20))
		b.circle(tc + Shade.light * 3.0, 11.0, _shadow(m))
		b.circle(tc, 11.0, Color(0.30, 0.32, 0.34))
		b.circle(tc, 9.5, Color(0.86, 0.86, 0.84))
		b.circle(tc + Vector2(-3, -2), 2.4, Color(0.62, 0.34, 0.18))
		if i == 1:
			b.circle(tc + Vector2(4, 3), 2.0, Color(0.96, 0.84, 0.40))
	_person(m, b, KIOSK_TABLES[0] + Vector2(-14, 2), Color(0.40, 0.40, 0.44), Color(0.30, 0.28, 0.26))
	_person(m, b, KIOSK_TABLES[3] + Vector2(14, -2), Color(0.70, 0.56, 0.32), Color(0.84, 0.84, 0.86))


# The pergola on the west lawn: timber posts and beams under a bougainvillea,
# two benches in its shade with the petanca's spectators on them
static func _pergola(m: Node2D, b: ShapeBatch) -> void:
	var r := PERGOLA
	m._soft_rect(b, r.grow(4.0), 8.0, Color(0.70, 0.63, 0.50))
	# the benches under it
	for by: float in [r.position.y + 50.0, r.end.y - 70.0]:
		b.rect(Rect2(r.position.x + 20.0, by, 22.0, 60.0), TIMBER)
		b.rect(Rect2(r.position.x + 21.0, by + 1.0, 4.0, 58.0), TIMBER_LIT)
	_person(m, b, Vector2(r.position.x + 34.0, r.position.y + 72.0), Color(0.36, 0.38, 0.40), Color(0.28, 0.26, 0.24))
	_person(m, b, Vector2(r.position.x + 34.0, r.end.y - 40.0), Color(0.56, 0.30, 0.26), Color(0.86, 0.86, 0.88))
	# the beams, and the vine over them, thick at the posts and thin between
	var beam := Color(0.46, 0.32, 0.20)
	for x: float in [r.position.x + 6.0, r.end.x - 10.0]:
		b.rect(Rect2(x + 3.0, r.position.y + 4.0, 4.0, r.size.y), Color(0, 0, 0, 0.16))
		b.rect(Rect2(x, r.position.y, 4.0, r.size.y), beam)
	var cy := r.position.y + 10.0
	while cy < r.end.y:
		b.rect(Rect2(r.position.x, cy, r.size.x, 3.0), beam.lightened(0.1))
		cy += 22.0
	var k := 0
	for post: Vector2 in [r.position + Vector2(8, 8), Vector2(r.end.x - 8.0, r.position.y + 8.0),
			Vector2(r.position.x + 8.0, r.end.y - 8.0), r.end - Vector2(8, 8)]:
		b.circle(post, 6.0, beam.darkened(0.2))
		for j in range(16):
			var a := TAU * _h1(k * 16 + j, 31.0)
			var d := 6.0 + _h1(k * 16 + j, 32.0) * 44.0
			var p := post + Vector2.from_angle(a) * d
			p = Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
			b.circle(p, 8.0 - d * 0.08, Color(0.24, 0.42, 0.22))
			b.circle(p + Vector2(-1.5, -1.5), 4.0 - d * 0.04, BOUGAINVILLEA)
			b.circle(p + Vector2(2.0, 1.0), 2.4, BOUGAINVILLEA.lightened(0.15))
		k += 1


# across from the playground: a parent on a bench, the pram beside them, a
# scooter dropped on the grass
static func _parent_bench(m: Node2D, b: ShapeBatch) -> void:
	var r := PARENT_BENCH
	b.rect(Rect2(r.position + Shade.light * 3.0, r.size), _shadow(m))
	b.rect(r, TIMBER)
	b.rect(Rect2(r.position.x, r.position.y, r.size.x, 4.0), TIMBER_LIT)
	_person(m, b, r.get_center() + Vector2(10, 4), Color(0.86, 0.62, 0.30), Color(0.20, 0.16, 0.14))
	var p := PRAM
	b.rect(Rect2(p + Shade.light * 3.0 - Vector2(10, 14), Vector2(20, 28)), _shadow(m))
	m._soft_rect(b, Rect2(p - Vector2(10, 14), Vector2(20, 28)), 8.0, Color(0.24, 0.30, 0.42))
	m._soft_rect(b, Rect2(p - Vector2(8, 12), Vector2(16, 13)), 6.0, Color(0.32, 0.40, 0.54))
	b.line(p + Vector2(-8, 16), p + Vector2(8, 16), Color(0.18, 0.18, 0.20), 2.0)
	var s := Vector2(352.0, -3790.0)
	b.line(s, s + Vector2(26, 8), Color(0.24, 0.56, 0.86), 3.0)
	b.line(s + Vector2(26, 8), s + Vector2(30, -6), Color(0.24, 0.56, 0.86), 2.0)
	b.circle(s, 3.0, Color(0.14, 0.14, 0.14))
	b.circle(s + Vector2(26, 8), 3.0, Color(0.14, 0.14, 0.14))


# the neighbourhood's allotment by the pipica: raised timber beds with
# lettuces, tomatoes up their canes, and a watering can
static func _hort(m: Node2D, b: ShapeBatch) -> void:
	var r := HORT
	var bed_h := 62.0
	var y := r.position.y
	var k := 0
	while y + bed_h <= r.end.y + 1.0:
		var br := Rect2(r.position.x, y, r.size.x, bed_h)
		b.rect(Rect2(br.position + Shade.light * 4.0, br.size), _shadow(m))
		b.rect(br, TIMBER)
		b.rect(br.grow(-4.0), SOIL)
		match k % 3:
			0:      # lettuces in rows
				for i in range(6):
					for j in range(2):
						var p := br.position + Vector2(14.0 + float(i) * 17.0, 18.0 + float(j) * 24.0)
						b.circle(p, 6.0, Color(0.46, 0.68, 0.30))
						b.circle(p, 3.0, Color(0.62, 0.80, 0.40))
			1:      # tomatoes tied to canes
				for i in range(5):
					var p := br.position + Vector2(16.0 + float(i) * 20.0, br.size.y * 0.5)
					b.circle(p, 9.0, Color(0.24, 0.42, 0.22))
					b.line(p + Vector2(0, -12), p + Vector2(0, 12), Color(0.80, 0.72, 0.50), 1.4)
					b.circle(p + Vector2(4, 3), 2.6, Color(0.86, 0.20, 0.16))
					b.circle(p + Vector2(-3, -4), 2.2, Color(0.90, 0.36, 0.18))
			_:      # chard and a sunflower at the end
				for i in range(4):
					var p := br.position + Vector2(16.0 + float(i) * 20.0, br.size.y * 0.5)
					b.circle(p, 8.0, Color(0.28, 0.50, 0.26))
					b.line(p, p + Vector2(4, -6), Color(0.86, 0.24, 0.30), 1.6)
				var sf := br.position + Vector2(br.size.x - 16.0, br.size.y * 0.5)
				b.circle(sf, 10.0, Color(0.96, 0.78, 0.16))
				b.circle(sf, 5.0, Color(0.36, 0.24, 0.14))
		y += bed_h + 18.0
		k += 1
	# the watering can between the beds
	var wc := Vector2(r.end.x - 20.0, r.position.y + bed_h + 9.0)
	b.circle(wc, 6.0, Color(0.24, 0.56, 0.40))
	b.line(wc, wc + Vector2(-12, -3), Color(0.24, 0.56, 0.40), 2.0)


# the stone chess table, the board inlaid in its top, a game on and two
# players hunched over it
static func _chess(m: Node2D, b: ShapeBatch) -> void:
	var c := CHESS
	b.circle(c + Shade.light * 5.0, 20.0, _shadow(m))
	b.circle(c, 18.0, GRANITE)
	b.rect(Rect2(c - Vector2(10, 10), Vector2(20, 20)), Color(0.86, 0.84, 0.80))
	for i in range(4):
		for j in range(4):
			if (i + j) % 2 == 0:
				b.rect(Rect2(c.x - 10.0 + float(i) * 5.0, c.y - 10.0 + float(j) * 5.0, 5.0, 5.0), Color(0.30, 0.28, 0.26))
	for pc: Vector2 in [Vector2(-6, -7), Vector2(3, -3), Vector2(-2, 6), Vector2(7, 4)]:
		b.circle(c + pc, 1.6, Color(0.96, 0.96, 0.94) if pc.y < 0.0 else Color(0.12, 0.12, 0.12))
	for s: Vector2 in [Vector2(0, -30), Vector2(0, 30)]:
		b.circle(c + s, 8.0, GRANITE.darkened(0.1))
	_person(m, b, c + Vector2(0, -30), Color(0.42, 0.36, 0.30), Color(0.84, 0.84, 0.86))
	_person(m, b, c + Vector2(0, 30), Color(0.26, 0.30, 0.38), Color(0.30, 0.28, 0.26))


# a timber picnic table on the east lawn, its benches, a family's lunch
static func _picnic(m: Node2D, b: ShapeBatch) -> void:
	var r := PICNIC
	b.rect(Rect2(r.position + Shade.light * 4.0, r.size), _shadow(m))
	for by: float in [r.position.y, r.end.y - 9.0]:
		b.rect(Rect2(r.position.x, by, r.size.x, 9.0), TIMBER)
	var t := Rect2(r.position.x + 4.0, r.position.y + 13.0, r.size.x - 8.0, 18.0)
	b.rect(t, TIMBER_LIT)
	for i in range(4):
		b.rect(Rect2(t.position.x, t.position.y + float(i) * 4.5, t.size.x, 1.0), TIMBER)
	b.rect(Rect2(t.position.x + 8.0, t.position.y + 3.0, 14.0, 10.0), Color(0.92, 0.92, 0.90))
	b.circle(t.position + Vector2(34.0, 9.0), 4.0, Color(0.90, 0.36, 0.22))
	b.circle(t.position + Vector2(46.0, 7.0), 3.0, Color(0.96, 0.84, 0.40))
	_person(m, b, Vector2(r.position.x + 16.0, r.position.y + 4.0), Color(0.36, 0.56, 0.70), Color(0.24, 0.18, 0.14))
	_person(m, b, Vector2(r.end.x - 16.0, r.end.y - 4.0), Color(0.88, 0.70, 0.30), Color(0.50, 0.34, 0.20))


# a newly planted tree tied to its two stakes, a ring of bare earth round it
static func _young_tree(m: Node2D, b: ShapeBatch, t: Vector2) -> void:
	b.circle(t, 16.0, SOIL.lightened(0.15))
	b.circle(t + Shade.light * 10.0, 16.0, Color(0, 0, 0, 0.14))
	for sx: float in [-9.0, 9.0]:
		b.circle(t + Vector2(sx, 0), 2.2, Color(0.66, 0.54, 0.36))
		b.line(t + Vector2(sx, 0), t, Color(0.86, 0.80, 0.60), 1.0)
	b.circle(t, 15.0, Color(0.30, 0.50, 0.26))
	b.circle(t - Shade.light * 4.0, 10.0, Color(0.40, 0.62, 0.32))
	b.circle(t, 2.4, Color(0.42, 0.32, 0.22))


# the dog-bag dispenser: a green post, the roll's box, a bin under it
static func _bag_post(m: Node2D, b: ShapeBatch, p: Vector2) -> void:
	b.circle(p + Shade.light * 6.0, 7.0, _shadow(m))
	b.circle(p, 3.0, RAILING)
	b.rect(Rect2(p.x - 6.0, p.y - 18.0, 12.0, 12.0), Color(0.20, 0.50, 0.30))
	b.rect(Rect2(p.x - 3.0, p.y - 15.0, 6.0, 6.0), Color(0.94, 0.94, 0.92))
	b.circle(p + Vector2(0, 12), 6.0, Color(0.30, 0.32, 0.34))
	b.circle(p + Vector2(0, 12), 4.0, Color(0.16, 0.16, 0.18))


# a neighbour seen from above, sitting or standing: shoulders, head, hair
static func _person(m: Node2D, b: ShapeBatch, p: Vector2, body: Color, hair: Color) -> void:
	b.circle(p + Shade.light * 3.0, 10.0, _shadow(m))
	b.circle(p, 9.5, body)
	b.circle(p + Vector2(0, 2), 7.0, body.darkened(0.12))
	b.circle(p + Vector2(0, -3), 5.2, Color(0.84, 0.68, 0.56))
	b.circle(p + Vector2(0, -4), 5.0, hair)
	b.circle(p + Vector2(-1.5, -5.5), 1.6, hair.lightened(0.2))


# the paved paths across the lawn from each gate in the railing to the gravel
static func _desire_paths(_m: Node2D, b: ShapeBatch, top: float, bot: float) -> void:
	for g: Vector2 in RAIL_GATES:
		if g.y < top - 40.0 or g.y > bot + 40.0:
			continue
		var x0: float = minf(g.x, 394.0 if g.x < 640.0 else 887.0)
		var x1: float = maxf(g.x, 394.0 if g.x < 640.0 else 887.0)
		_panots(b, x0, x1, g.y - 18.0, g.y + 18.0, 18.0)
		b.rect(Rect2(x0, g.y - 20.0, x1 - x0, 2.0), GRANITE)
		b.rect(Rect2(x0, g.y + 18.0, x1 - x0, 2.0), GRANITE)
		b.rect(Rect2(x0, g.y - 18.0, x1 - x0, 1.2), GRANITE_JOINT)
		b.rect(Rect2(x0, g.y + 16.8, x1 - x0, 1.2), GRANITE_JOINT)


static func _motorbike(b: ShapeBatch, p: Vector2, side: float, v: float) -> void:
	var col := Color(0.16, 0.18, 0.22)
	if v > 0.66:
		col = Color(0.70, 0.18, 0.16)
	elif v > 0.33:
		col = Color(0.86, 0.84, 0.80)
	var ax := Vector2(side, 0.0)
	b.rect(Rect2(p.x - 18.0 + 3.0, p.y - 4.0 + 5.0, 36.0, 10.0), Color(0, 0, 0, 0.25))
	b.circle(p - ax * 14.0, 5.0, Color(0.10, 0.10, 0.10))
	b.circle(p + ax * 14.0, 5.0, Color(0.10, 0.10, 0.10))
	b.rect(Rect2(p.x - 12.0, p.y - 5.5, 24.0, 11.0), col)
	# scooter leg-shield fairing & windshield glint
	b.circle(p - ax * 8.0, 5.5, col.lightened(0.12))
	b.line(p - ax * 10.0 + Vector2(0, -5), p - ax * 10.0 + Vector2(0, 5), Color(0.74, 0.86, 0.94, 0.7), 1.6)
	# dark saddle
	b.rect(Rect2(p.x - 3.0, p.y - 4.0, 11.0, 8.0), Color(0.12, 0.12, 0.13))
	b.line(p - ax * 13.0 + Vector2(0, -8), p - ax * 13.0 + Vector2(0, 8), Color(0.60, 0.62, 0.64), 2.0)
	# rear top-box on some scooters, or a helmet left on the seat
	if v > 0.55:
		b.rect(Rect2(p.x + ax.x * 9.0 - 4.0, p.y - 5.0, 8.0, 10.0), Color(0.18, 0.18, 0.20))
	elif v < 0.2:
		b.circle(p + ax * 3.0, 4.5, Color(0.92, 0.90, 0.30))


# The Bicing dock on the west street: concrete apron, red-and-white totem,
# dock plinths and red Bicing bikes with white front baskets
static func _bicing(m: Node2D, b: ShapeBatch, at: Vector2) -> void:
	b.rect(Rect2(at.x - 22.0, at.y - 128.0, 44.0, 256.0), Color(0.36, 0.36, 0.38))
	b.rect(Rect2(at.x - 22.0, at.y - 128.0, 44.0, 2.0), Color(0.86, 0.86, 0.84, 0.55))
	b.rect(Rect2(at.x - 22.0, at.y + 126.0, 44.0, 2.0), Color(0.86, 0.86, 0.84, 0.55))
	b.rect(Rect2(at.x - 6.0, at.y - 110.0, 12.0, 220.0), Color(0.46, 0.46, 0.48))
	# red-and-white Bicing totem at the north end
	var tot := Rect2(at.x - 11.0, at.y - 126.0, 22.0, 20.0)
	b.rect(Rect2(tot.position + Shade.light * 3.0, tot.size), _shadow(m))
	b.rect(tot, BICING_RED)
	b.rect(Rect2(tot.position.x + 2.0, tot.position.y + 2.0, tot.size.x - 4.0, 10.0), Color(0.94, 0.94, 0.92))
	b.rect(Rect2(tot.position.x + 4.0, tot.position.y + 4.0, tot.size.x - 8.0, 6.0), Color(0.44, 0.74, 0.88))
	var y := at.y - 96.0
	var k := 0
	while y < at.y + 104.0:
		b.circle(Vector2(at.x, y), 3.4, Color(0.24, 0.24, 0.26))
		if k % 4 != 2:
			b.line(Vector2(at.x - 17.0, y + 3.0), Vector2(at.x + 17.0, y + 3.0), _shadow(m), 3.0)
			b.circle(Vector2(at.x - 15.0, y), 4.0, Color(0.12, 0.12, 0.12))
			b.circle(Vector2(at.x + 15.0, y), 4.0, Color(0.12, 0.12, 0.12))
			b.line(Vector2(at.x - 15.0, y), Vector2(at.x + 14.0, y), BICING_RED, 3.4)
			b.line(Vector2(at.x - 12.0, y - 6.0), Vector2(at.x - 12.0, y + 6.0), Color(0.70, 0.72, 0.74), 1.6)
			b.rect(Rect2(at.x - 19.0, y - 4.0, 6.0, 8.0), Color(0.94, 0.94, 0.92))
			b.rect(Rect2(at.x + 4.0, y - 3.0, 6.0, 6.0), Color(0.16, 0.16, 0.18))
		y += 24.0
		k += 1


# The rooftop terraces past the street: each building its own depth, a
# parapet round its terrat of red tiles, a water tank, a skylight, and a
# washing line or pots of geraniums along the street front. On the west side,
# a side street opens across the roofs at the west gate's crossing.
static func _terrats(b: ShapeBatch, x0: float, side: float, top: float, bot: float) -> void:
	# laid out from one fixed origin, so a roof is where it is whatever the
	# view: from the view's own 600 px step the roofs reshuffled as you walked
	var y := TERRAT_ORIGIN
	var k := 0
	while y + 70.0 + _h1(k, 1.0) * 60.0 <= top:
		y += 70.0 + _h1(k, 1.0) * 60.0
		k += 1
	var s0 := SIDE_STREET_Y - SIDE_STREET_HALF
	var s1 := SIDE_STREET_Y + SIDE_STREET_HALF
	while y < bot:
		var depth := 70.0 + _h1(k, 1.0) * 60.0
		var ny := y + depth
		if ny > top:
			# split only at the side street, never at the view's edge, or a
			# parapet cap would draw along the top of the screen
			var y0 := y
			var y1 := ny
			var spans: Array[Vector2] = []
			if side < 0.0 and y0 < s1 and y1 > s0:
				if y0 < s0:
					spans.append(Vector2(y0, s0))
				if y1 > s1:
					spans.append(Vector2(s1, y1))
			elif y1 - y0 > 0.5:
				spans.append(Vector2(y0, y1))
			for sp: Vector2 in spans:
				_terrat_roof(b, x0, side, sp.x, sp.y, k)
		y = ny
		k += 1
	if side < 0.0:
		_side_street(b, x0, top, bot)


static func _terrat_roof(b: ShapeBatch, x0: float, side: float, y0: float, y1: float, k: int) -> void:
	# a house on the street, the yard behind, a house on the next street
	# (world/city_roofs.gd)
	var d := [150.0, 226.0, 372.0, 520.0]
	var at := func(a: float, z: float) -> Rect2: return Rect2(minf(x0 + side * a, x0 + side * z), y0, absf(z - a), y1 - y0)
	CityRoofs.house(b, at.call(0.0, d[0]), k * 5 + 1)
	CityRoofs._yard(b, at.call(d[0], d[1]), k * 5 + 2)
	CityRoofs.house(b, at.call(d[1], d[2]), k * 5 + 3)
	CityRoofs.house(b, at.call(d[2], d[3]), k * 5 + 4)


# The side street's mouth, opening between the roofs: panot pavements along
# both building fronts turning the corner into the main west street, a kerb
# with corner returns, asphalt to the edge of the screen, and a zebra across
# the mouth.
static func _side_street(b: ShapeBatch, x0: float, top: float, bot: float) -> void:
	var s0 := SIDE_STREET_Y - SIDE_STREET_HALF
	var s1 := SIDE_STREET_Y + SIDE_STREET_HALF
	if s1 < top or s0 > bot:
		return
	var sw := 14.0
	b.rect(Rect2(x0 - 520.0, s0, 520.0, s1 - s0), ASPHALT)
	_panots(b, x0 - 520.0, x0, s0, s0 + sw, 14.0)
	_panots(b, x0 - 520.0, x0, s1 - sw, s1, 14.0)
	b.rect(Rect2(x0 - 520.0, s0 + sw, 520.0, 5.0), KERB)
	b.rect(Rect2(x0 - 520.0, s1 - sw - 5.0, 520.0, 5.0), KERB)
	b.rect(Rect2(x0 - 520.0, s0, 520.0, 2.0), Color(0, 0, 0, 0.14))
	b.rect(Rect2(x0 - 520.0, s1 - 2.0, 520.0, 2.0), Color(0, 0, 0, 0.14))
	# stop line and centre dashes down the side street
	b.rect(Rect2(x0 - 54.0, s0 + sw + 7.0, 3.5, (s1 - s0) * 0.5 - sw - 9.0), Color(0.92, 0.91, 0.87, 0.78))
	var dx := x0 - 96.0
	while dx > x0 - 500.0:
		b.rect(Rect2(dx, SIDE_STREET_Y - 1.2, 24.0, 2.4), Color(0.86, 0.86, 0.82, 0.50))
		dx -= 52.0
	_zebra_across(b, s0 + sw + 9.0, s1 - sw - 9.0, x0 - 44.0, x0 - 8.0)


# a zebra for a street running east-west: five bars stacked down its width
static func _zebra_across(b: ShapeBatch, y0: float, y1: float, x0: float, x1: float) -> void:
	var n := 5
	var bh := (y1 - y0) / float(n * 2 - 1)
	for i in range(n):
		b.rect(Rect2(x0, y0 + float(i * 2) * bh, x1 - x0, bh), Color(0.92, 0.91, 0.87, 0.88))


static func night_fronts(m: Node2D) -> Array[Dictionary]:
	if m.tutorial_mode:
		return []
	var out: Array[Dictionary] = []
	for i in range(SHOPS.size()):
		var s: Vector2 = SHOPS[i]
		var kind := "bar" if int(s.y) == 0 else "shop"
		out.append(NightFronts.front(Vector2(FACADE_E, s.x), -1.0, kind, 400 + i))
	# on the doors' grid in _draw_east_block, every 232 px
	var y := ceilf(maxf(float(m.GATE_Y) + 40.0, -4800.0) / 232.0) * 232.0
	var k := 0
	while y < minf(float(m.START_Y) + 60.0, 200.0):
		if not _near_shop(y, 20.0):
			var nk := NightFronts.kind_of(k + 500)
			if nk == "home" or nk == "tv":
				out.append(NightFronts.front(Vector2(FACADE_E, y), -1.0, nk, k + 500))
		y += 232.0
		k += 1
	return out
