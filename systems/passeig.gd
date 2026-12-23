class_name Passeig
extends RefCounted

# WALK: PASSEIG MARÍTIM (the seafront). Its drawing as static functions over
# main's state (main.WALK_MODULES): the cross-section from the sea to the
# blocks behind the promenade, the old works and its chimney, the showers,
# the lifeguard tower, the volleyball court and the chiringuitos, the towels
# on the sand and the recycling stations. The dog beach past the gate is the
# beach freedom kind, which other walks share, so it stays in main.

# the hooks main calls on this walk, held to it by tests/test_walk_hooks.gd
const CityRoofs := preload("res://world/city_roofs.gd")
const HOOKS := ["draw_bin", "draw_cross_section", "draw_edge_layer", "draw_espigo", "draw_freedom", "draw_gate", "draw_live", "draw_moving_ground", "draw_overhead", "draw_parasol", "draw_threshold", "on_bark", "stands", "surface", "takes_prints", "tick"]


const ShapeBatch := preload("res://systems/shape_batch.gd")
const LevelBuild := preload("res://world/level_build.gd")
const Surfaces := preload("res://world/surfaces.gd")
const Letters := preload("res://world/sign_letters.gd")
const Panot := preload("res://world/panot.gd")
const Stones := preload("res://world/stones.gd")

const ROCK_COLS: Array[Color] = [
	Color(0.58, 0.57, 0.54), Color(0.68, 0.67, 0.63),
	Color(0.50, 0.49, 0.47), Color(0.62, 0.60, 0.56),
]
const ESPIGO_SHADOW := Color(0.10, 0.20, 0.26, 0.45)

# A BEACH TOWEL: striped across both ends, fringed, and either someone lying
# on it in the sun or the things they left (flip-flops, a paperback, the sun
# cream). In rain or snow nobody is sunbathing: the towel is left out, wet or
# dusted white. Drawing only; where a towel is and what it does stays put.
const TOWEL_SKINS := [Color(0.94, 0.78, 0.64), Color(0.80, 0.60, 0.44), Color(0.58, 0.40, 0.28), Color(0.96, 0.70, 0.60)]
const TOWEL_HAIR := [Color(0.20, 0.14, 0.10), Color(0.62, 0.42, 0.20), Color(0.86, 0.74, 0.44), Color(0.12, 0.10, 0.10)]
const TOWEL_SUITS := [Color(0.16, 0.30, 0.62), Color(0.86, 0.26, 0.30), Color(0.12, 0.52, 0.46), Color(0.96, 0.62, 0.20)]


# SAND CREEP: what the wind and a thousand pairs of feet bring up off the
# beach, all down the walk. Drawing only - the six drifts in the level data
# are the sand that slows her; this is the dusting round them that makes a
# seafront look lived on. It banks up along the deck's seaward edge, lodges in
# the plank seams and the paving joints, blows inland in thin wisps that fade
# the further they get, piles against the windward side of the palm kerbs and
# the benches, and leaves the beach on people's feet up every ramp.
# Hashed from position, never the RNG: the same walk every visit.
const CREEP_COL := Color(0.87, 0.79, 0.59)        # dry sand, on the timber
const CREEP_DUST := Color(0.86, 0.74, 0.48)       # warmer, to show on pale concrete
const CREEP_DECK_X := 380.0                       # the sand's edge, where the deck starts
const CREEP_INLAND := 980.0                       # the cafe strip, where it gives out
const CREEP_FRINGE_MAX := 24.0                    # widest spill over the deck edge
const CREEP_WISP_ROW := 38.0                      # one chance of a wisp per this many px
const CREEP_WISP_CHANCE := 0.5
const CREEP_GRAIN_ROW := 18.0
const CREEP_DUSTING_ROW := 110.0
const CREEP_DUSTING_CHANCE := 0.45
const CREEP_CHUNK := 200.0                        # built and cached a stretch at a time
const CREEP_REACH := 80.0                         # furthest a piece reaches from its anchor

static var _creep_cache := {}

const SLAB_ROW := 150.0                           # the promenade's cross joints
const SLAB_X0 := 570.0
const SLAB_X1 := 980.0
const SLAB_COL := Color(0.79, 0.76, 0.7)
const SLAB_JOINT := Color(0.71, 0.68, 0.62)
const BIKE_STENCIL_STEP := 600.0


static func _hash(i: float, s: float) -> float:
	var v := sin(i * 12.9898 + s * 78.233) * 43758.5453
	return v - floor(v)


# slow, smooth 0..1 along the walk: where the wind has piled more
static func _swell(y: float, s: float) -> float:
	return clampf(0.5 + 0.32 * sin(y * 0.0123 + s) + 0.18 * sin(y * 0.0317 + s * 2.3), 0.0, 1.0)


static func _fringe(y: float) -> float:
	return 4.0 + CREEP_FRINGE_MAX * pow(_swell(y, 1.3), 2.4) + 5.0 * _swell(y * 3.1, 4.0)


# a tongue of blown sand from `from`, `length` long inland, blunt at the
# seaward end and thinning to nothing; its edge ragged by `s`
static func _tongue(b: ShapeBatch, from: Vector2, length: float, width: float, slope: float, s: float, col: Color) -> void:
	const STEPS := 7
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	for j in range(STEPS + 1):
		var t := float(j) / float(STEPS)
		var hw := width * 0.5 * pow(1.0 - t, 0.8) * minf(1.0, 0.45 + t * 3.0)
		var rag := 0.7 + 0.6 * _hash(float(j), s)
		var rag2 := 0.7 + 0.6 * _hash(float(j) + 31.0, s)
		var c := from + Vector2(t * length, t * length * slope)
		top.append(c + Vector2(0.0, -hw * rag))
		bot.append(c + Vector2(0.0, hw * rag2))
	bot.reverse()
	top.append_array(bot)
	b.polygon(top, col)


# a soft blot with a wobbling edge, `s` picking the wobble
static func _smudge(b: ShapeBatch, at: Vector2, rx: float, ry: float, s: float, col: Color) -> void:
	const N := 14
	var poly := PackedVector2Array()
	for j in range(N):
		var ang := TAU * float(j) / float(N)
		var r := 0.72 + 0.22 * sin(ang * 2.0 + s) + 0.16 * _hash(float(j), s)
		poly.append(at + Vector2(cos(ang) * rx * r, sin(ang) * ry * r))
	b.polygon(poly, col)


# The sand never moves, so each CREEP_CHUNK of the walk is built once, as
# triangles, the first time it comes into view, and every frame after that
# only copies the visible chunks into the world's batch. Building it per
# frame cost the world draw ~2.7 ms.
static func _sand_creep(m: Node2D, b: ShapeBatch, vt: float, vb: float) -> void:
	var lo := maxf(vt - CREEP_REACH, m.GATE_Y - 30.0)
	var hi := minf(vb + CREEP_REACH, m.START_Y + 200.0)
	if hi <= lo:
		return
	var wet := Game.weather == "rain"
	var c := int(floorf(lo / CREEP_CHUNK))
	while float(c) * CREEP_CHUNK < hi:
		var key := Vector2i(c, 1 if wet else 0)
		var chunk: ShapeBatch = _creep_cache.get(key)
		if chunk == null:
			chunk = _creep_chunk(m, float(c) * CREEP_CHUNK, float(c + 1) * CREEP_CHUNK, wet)
			_creep_cache[key] = chunk
		chunk.append_to(b)
		c += 1


# everything whose anchor lies in [y0, y1): the first multiple of each row's
# step at or after y0, so a row is in exactly one chunk
static func _row0(y0: float, step: float) -> float:
	return ceilf(y0 / step) * step


static func _creep_chunk(m: Node2D, y0: float, y1: float, wet: bool) -> ShapeBatch:
	var b := ShapeBatch.new()
	var sand := CREEP_COL.darkened(0.22) if wet else CREEP_COL
	var dust := CREEP_DUST.darkened(0.22) if wet else CREEP_DUST
	var top := maxf(y0, m.GATE_Y - 30.0)
	var bot := minf(y1, m.START_Y + 200.0)
	if bot <= top:
		return b
	# the spill over the deck edge: one ragged band, row by row, so it never
	# shows a seam; a little denser hard against the sand
	const ROW := 16.0
	var y := _row0(top, ROW)
	while y < bot:
		var w0 := _fringe(y)
		var w1 := _fringe(y + ROW)
		var x := CREEP_DECK_X - 2.0
		b.polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w0, y), Vector2(x + w1, y + ROW), Vector2(x, y + ROW)]),
			Color(sand.r, sand.g, sand.b, 0.24))
		b.polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w0 * 0.5, y), Vector2(x + w1 * 0.5, y + ROW), Vector2(x, y + ROW)]),
			Color(sand.r, sand.g, sand.b, 0.18))
		y += ROW
	# sand lodged in the gaps between the planks, here and there, from the
	# edge of the spill
	const PLANK := 22.0
	y = _row0(top, PLANK)
	while y < bot:
		var k := y / PLANK
		var edge := CREEP_DECK_X + _fringe(y) * 0.8
		var run := 6.0 + 34.0 * pow(_hash(k, 2.0), 2.0)
		if _hash(k, 3.0) > 0.5 and edge + run > CREEP_DECK_X + 12.0:
			var mid := minf(edge + run * 0.5, 486.0)
			b.line(Vector2(edge - 4.0, y - 1.0), Vector2(mid, y - 1.0), Color(sand.r, sand.g, sand.b, 0.3), 1.5)
			b.line(Vector2(mid, y - 1.0), Vector2(minf(edge + run, 488.0), y - 1.0), Color(sand.r, sand.g, sand.b, 0.14), 1.5)
		if _hash(k, 5.0) > 0.86:
			var px := 400.0 + 70.0 * _hash(k, 6.0)
			b.line(Vector2(px, y - 1.0), Vector2(px + 6.0 + 12.0 * _hash(k, 7.0), y - 1.0),
				Color(sand.r, sand.g, sand.b, 0.26), 1.5)
		y += PLANK
	# the wind's wisps: mostly starting on the deck or the bike path and
	# reaching across the promenade, fainter the further inland
	y = _row0(top, CREEP_WISP_ROW)
	while y < bot:
		var k := y / CREEP_WISP_ROW
		if _hash(k, 7.0) < CREEP_WISP_CHANCE:
			var x0 := 392.0 + 230.0 * pow(_hash(k, 8.0), 1.8)
			var reach := 1.0 - (x0 - 392.0) / 300.0
			var length := minf((36.0 + 170.0 * pow(_hash(k, 9.0), 1.6)) * (0.5 + 0.5 * reach), CREEP_INLAND - x0)
			var width := 7.0 + 14.0 * _hash(k, 10.0)
			var slope := 0.16 * sin(y * 0.0007) + 0.08 * (_hash(k, 11.0) - 0.5)
			var at := Vector2(x0, y + CREEP_WISP_ROW * _hash(k, 12.0))
			var col := sand if x0 < 490.0 else dust
			var a := 0.07 + 0.06 * reach
			for pass_i in range(2):
				var g := 1.0 - float(pass_i) * 0.4
				_tongue(b, at, length * g, width * (0.6 + 0.4 * g), slope, k + float(pass_i) * 17.0,
					Color(col.r, col.g, col.b, a))
		# a few faint ones well out on the promenade
		if _hash(k, 13.0) < 0.18:
			var at := Vector2(600.0 + 300.0 * _hash(k, 14.0), y + CREEP_WISP_ROW * _hash(k, 15.0))
			_tongue(b, at, 22.0 + 60.0 * _hash(k, 16.0), 6.0 + 8.0 * _hash(k, 17.0), 0.05, k + 51.0,
				Color(dust.r, dust.g, dust.b, 0.08))
		y += CREEP_WISP_ROW
	# thin dustings trodden out over the paving: soft, irregular, stretched
	# along the wind, and far thinner than the drifts that slow her
	y = _row0(top, CREEP_DUSTING_ROW)
	while y < bot:
		var k := y / CREEP_DUSTING_ROW
		if _hash(k, 40.0) < CREEP_DUSTING_CHANCE:
			var u := _hash(k, 41.0)
			var at := Vector2(500.0 + 420.0 * pow(u, 1.5), y + CREEP_DUSTING_ROW * _hash(k, 42.0))
			var size := (1.0 - 0.55 * u) * (0.5 + _hash(k, 43.0))
			var rx := 26.0 + 50.0 * size
			var ry := 12.0 + 18.0 * size * _hash(k, 44.0) + 6.0
			_smudge(b, at, rx, ry, k, Color(dust.r, dust.g, dust.b, 0.08))
			_smudge(b, at - Vector2(rx * 0.18, 0.0), rx * 0.6, ry * 0.65, k + 9.0, Color(dust.r, dust.g, dust.b, 0.06))
		y += CREEP_DUSTING_ROW
	# grit in the paving joints, from the seaward end
	const JOINT := 150.0
	y = _row0(top, JOINT)
	while y < bot:
		var k := y / JOINT
		b.line(Vector2(572.0, y), Vector2(572.0 + 10.0 + 60.0 * pow(_hash(k, 18.0), 2.0), y),
			Color(dust.r, dust.g, dust.b, 0.22), 1.5)
		y += JOINT
	# a little banked against the windward side of the seaward palms' kerbs,
	# and less at the cafe side's
	for ps: Vector2 in m.palm_spots:
		if ps.y < top or ps.y >= bot:
			continue
		var seaward := ps.x < 700.0
		var hs := _hash(ps.y, 19.0)
		if not seaward and hs < 0.55:
			continue
		var col := sand if seaward else dust
		var bank := PackedVector2Array()
		var rx := (6.0 + 6.0 * hs) * (1.0 if seaward else 0.6)
		var ry := 26.0 + 6.0 * _hash(ps.y, 20.0)
		for j in range(9):
			var ang := PI * 0.5 + PI * float(j) / 8.0
			bank.append(Vector2(ps.x - 27.0, ps.y) + Vector2(cos(ang) * rx, sin(ang) * ry))
		b.polygon(bank, Color(col.r, col.g, col.b, 0.26 if seaward else 0.16))
	# the same against the benches' seaward side
	for bn: Vector2 in m.benches:
		if bn.y < top or bn.y >= bot:
			continue
		var hb := _hash(bn.y, 21.0)
		var mound := PackedVector2Array()
		for j in range(9):
			var ang := PI * 0.5 + PI * float(j) / 8.0
			mound.append(Vector2(bn.x - 8.0, bn.y) + Vector2(cos(ang) * (4.0 + 4.0 * hb), sin(ang) * 22.0))
		b.polygon(mound, Color(dust.r, dust.g, dust.b, 0.2))
	# carried up off the beach on feet: a light smear at the head of each
	# ramp, then trails of prints fading out across the promenade
	var heads: Array[float] = [LevelBuild.BEACH_TOWER.y]
	for sp: Vector2 in LevelBuild.BEACH_SHOWERS:
		heads.append(sp.y)
	for ry0: float in heads:
		if ry0 < top or ry0 >= bot:
			continue
		_tongue(b, Vector2(CREEP_DECK_X, ry0), 120.0, 34.0, 0.0, ry0, Color(sand.r, sand.g, sand.b, 0.16))
		for tr in range(3):
			var off := -14.0 + 13.0 * float(tr) + 4.0 * _hash(ry0, 22.0 + float(tr))
			var span := 160.0 + 180.0 * _hash(ry0, 25.0 + float(tr))
			var step := 0
			var fx := 400.0 + 10.0 * float(tr)
			while fx < 400.0 + span:
				var fade := 1.0 - (fx - 400.0) / span
				var side := 4.0 if step % 2 == 0 else -4.0
				var fp := Vector2(fx, ry0 + off + side + 7.0 * sin(fx * 0.017 + float(tr)))
				var col := sand if fx < 490.0 else dust
				# heading inland: the ball of the foot ahead, the heel behind
				var pc := Color(col.r, col.g, col.b, 0.26 * fade + 0.04)
				b.coarse(fp + Vector2(2.2, 0.0), 2.4, pc)
				b.coarse(fp + Vector2(-2.6, 0.0), 1.9, pc)
				fx += 19.0 + 3.0 * _hash(fx, 28.0)
				step += 1
	# loose grains, thickest by the sand
	y = _row0(top, CREEP_GRAIN_ROW)
	while y < bot:
		var k := y / CREEP_GRAIN_ROW
		var n := 2 + int(4.0 * _hash(k, 30.0))
		for gi in range(n):
			var u := _hash(k * 7.0 + float(gi), 31.0)
			var gx := CREEP_DECK_X + (CREEP_INLAND - CREEP_DECK_X) * pow(u, 2.6)
			var gy := y + CREEP_GRAIN_ROW * _hash(k * 7.0 + float(gi), 32.0)
			var fade := 1.0 - (gx - CREEP_DECK_X) / (CREEP_INLAND - CREEP_DECK_X)
			var col := sand if gx < 490.0 else dust
			# a grain is a pixel or two across: a square, two triangles
			var gs := 1.4 + 1.6 * _hash(k * 7.0 + float(gi), 33.0)
			b.rect(Rect2(gx, gy, gs, gs), Color(col.r, col.g, col.b, 0.14 + 0.3 * fade))
		y += CREEP_GRAIN_ROW
	return b


# THE BLOCKS BEHIND THE SEAFRONT, from above: their flat roofs. Tiled
# terraces inside a parapet, a stairwell hut and a water tank or two, a
# sunshade or a washing line, with a narrow street between blocks. Hashed from
# the block's index, so the same walk has the same skyline every visit.
# Real Badalona seafront landmark order from south (station & bus stop) to north (hotel plaza):
const BUS_STOP_RECT := Rect2(984.0, -340.0, 56.0, 128.0)
const SURF_CLUB_RECT := Rect2(1004.0, -1420.0, 176.0, 220.0)
const SURF_RACK_RECT := Rect2(266.0, -1360.0, 96.0, 140.0)
const RESTAURANT_RECT := Rect2(1004.0, -2580.0, 176.0, 250.0)
# its glass pavilion is a building; the terrace in front of it is open
const RESTAURANT_HALL := Rect2(1042.0, RESTAURANT_RECT.position.y + 6.0, 140.0, RESTAURANT_RECT.size.y - 12.0)
const GYM_RECT := Rect2(1004.0, -2980.0, 176.0, 210.0)
const CALISTHENICS_RECT := Rect2(256.0, -2910.0, 88.0, 160.0)
const WORKS_Y := -3780.0
const PORT_PLINTH := Rect2(526.0, -5415.0, 268.0, 34.0)
# all of it is solid, letters and block, up to the hotel's terrace behind it
const HOTEL_SIGN_RECT := Rect2(526.0, -5475.0, 268.0, 94.0)
const HOTEL_RECT := Rect2(452.0, -5620.0, 728.0, 145.0)


static func _roofs(m: Node2D, vt: float, vb: float) -> void:
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	var ftop: float = m.GATE_Y - 30.0
	var bbot: float = m.START_Y + 394.0
	var vis_lo := maxf(ftop, vt - 40.0)
	var vis_hi := minf(bbot, vb + 40.0)
	if vis_hi > vis_lo:
		# continuous eastern building-line stone kerb & threshold strip (x = 1186..1198)
		b.rect(Rect2(1184.0, vis_lo, 4.0, vis_hi - vis_lo), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.14))
		b.rect(Rect2(1188.0, vis_lo, 8.0, vis_hi - vis_lo), Color(0.68, 0.64, 0.57))
		b.line(Vector2(1188.0, vis_lo), Vector2(1188.0, vis_hi), Color(0.54, 0.50, 0.44), 1.6)
		b.line(Vector2(1195.0, vis_lo), Vector2(1195.0, vis_hi), Color(0.78, 0.74, 0.68), 1.4)
		var ky := floorf(vis_lo / 36.0) * 36.0
		while ky < vis_hi:
			if ky >= vis_lo:
				b.line(Vector2(1188.0, ky), Vector2(1196.0, ky), Color(0.52, 0.48, 0.42), 1.2)
			ky += 36.0
	var y: float = m.START_Y + 560.0
	var k := 0
	while y > m.GATE_Y - 40.0:
		var h := 170.0 + fmod(float(k) * 61.0, 110.0)
		var top := y - h
		# the old works stands on this stretch, opposite the Pont del Petroli, and draws itself
		var works: bool = String(m.lvl) == "beach" and top < WORKS_Y + 260.0 and y > WORKS_Y - 300.0
		if y > vt - 40.0 and top < vb + 40.0 and not works:
			var r_top := maxf(top + 8.0, ftop)
			var r_bot := y - 8.0
			if r_bot - r_top > 36.0:
				# side-street cobbled lane in the 16 px gap between blocks
				if top + 8.0 > ftop + 4.0:
					var alley := Rect2(1190.0, top - 8.0, 426.0, 16.0)
					b.rect(alley, Color(0.52, 0.49, 0.44))
					b.line(Vector2(1190.0, alley.get_center().y), Vector2(1340.0, alley.get_center().y), Color(0.42, 0.40, 0.36), 1.5)
				var r := Rect2(1194.0, r_top, 422.0, r_bot - r_top)
				CityRoofs.kept_module(b, r.position.x, 1.0, r.size.x, r.position.y, r.end.y, 300 + k)
		y = top
		k += 1
	b.flush(m._wc)


static func _works(m: Node2D, vt: float, vb: float) -> void:
	# THE OLD DISTILLERY. The landmark of this stretch of coast is a low
	# industrial works with one very tall, very slender brick chimney, and from
	# above the chimney is almost nothing - a small circle. What makes it read
	# as a landmark is its SHADOW: the one light throws it right across the
	# promenade, so you walk through it, which is the only way a tall thing can
	# announce itself in a top-down game.
	#
	# The real works carries a liqueur brand that is very much still trading,
	# so nothing of it is borrowed but the architecture: an old seafront
	# distillery is a shed with a chimney, and that is vernacular rather than
	# anybody's property. The sign reads LA FABRICA - the factory.
	if WORKS_Y < vt - 900.0 or WORKS_Y > vb + 900.0:
		return
	var wx := 1190.0
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.24)
	# Paved stone factory yard apron & kerb bridging the three sheds into the panot promenade
	var yard := Rect2(wx - 70.0, WORKS_Y - 254.0, 214.0, 708.0)
	b.rect(Rect2(yard.position - Vector2(4.0, 0.0), Vector2(4.0, yard.size.y)), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.14))
	b.rect(yard, Color(0.68, 0.64, 0.58))
	b.rect(yard.grow(-5.0), Color(0.73, 0.69, 0.63))
	b.line(yard.position, Vector2(yard.position.x, yard.end.y), Color(0.54, 0.50, 0.44), 2.0)
	b.line(yard.position, Vector2(yard.end.x, yard.position.y), Color(0.54, 0.50, 0.44), 2.0)
	b.line(Vector2(yard.position.x, yard.end.y), yard.end, Color(0.54, 0.50, 0.44), 2.0)
	# Cobblestone yard joints across the courtyard gaps between sheds
	var jy := yard.position.y + 18.0
	while jy < yard.end.y - 6.0:
		b.line(Vector2(yard.position.x + 5.0, jy), Vector2(yard.end.x - 6.0, jy), Color(0.63, 0.59, 0.53), 1.2)
		jy += 18.0
	# Low brick compound wall along the east edge between the sheds
	b.rect(Rect2(wx + 122.0, yard.position.y + 6.0, 10.0, yard.size.y - 12.0), Color(0.56, 0.38, 0.28))
	b.line(Vector2(wx + 124.0, yard.position.y + 6.0), Vector2(wx + 124.0, yard.end.y - 6.0), Color(0.70, 0.50, 0.38), 1.8)
	# the sheds: low, pale rendered walls with ribbed roofs
	for i in range(3):
		var sy := WORKS_Y + float(i) * 240.0 - 240.0
		var sr := Rect2(wx - 60.0, sy, 190.0, 200.0)
		b.rect(Rect2(sr.position + Shade.light * 9.0, sr.size), sh)
		b.rect(sr, Color(0.32, 0.29, 0.25))
		b.rect(sr.grow(-2.5), Color(0.80, 0.76, 0.66))
		# barrel-vaulted roof ribs, which is what says "works" and not "flats"
		for r in range(9):
			var ry := sy + 14.0 + float(r) * 21.0
			b.line(Vector2(wx - 54.0, ry), Vector2(wx + 118.0, ry), Color(0.62, 0.63, 0.62), 5.0)
			b.line(Vector2(wx - 54.0, ry - 1.8), Vector2(wx + 118.0, ry - 1.8), Color(0.86, 0.84, 0.78), 1.2)
	b.flush(m._wc)
	# the chimney: a tapering brick tower, and the long shadow that sells it
	var cx := wx - 34.0
	var cy := WORKS_Y
	m.cast_shadow(m._wc, Vector2(cx, cy), 15.0, 340.0, 0.26)
	var cb := ShapeBatch.new()
	cb.circle(Vector2(cx, cy), 17.0, Color(0.52, 0.34, 0.25))
	cb.circle(Vector2(cx, cy), 12.5, Color(0.63, 0.42, 0.30))
	cb.circle(Vector2(cx - 2.0, cy - 2.0), 8.0, Color(0.72, 0.50, 0.36))
	cb.circle(Vector2(cx, cy), 5.0, Color(0.17, 0.14, 0.13))
	cb.flush(m._wc)
	# a painted sign on the seaward shed wall, facing the walk
	m._draw_world_text(Vector2(wx + 16.0, WORKS_Y + 176.0), "LA FÀBRICA", 17, "paint", 9.0)


static func _bus_stop(m: Node2D, vt: float, vb: float) -> void:
	if not _drawn_window(BUS_STOP_RECT, vt, vb):
		return
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	# yellow metropolitan bus bay markings along the eastern kerb
	var bay := Rect2(BUS_STOP_RECT.position.x - 14.0, BUS_STOP_RECT.position.y - 16.0, 74.0, BUS_STOP_RECT.size.y + 32.0)
	b.rect(bay, Color(0.70, 0.67, 0.60))
	var yel := Color(0.94, 0.78, 0.16, 0.85)
	b.line(bay.position, Vector2(bay.position.x, bay.end.y), yel, 3.0)
	b.line(bay.position, Vector2(bay.end.x, bay.position.y), yel, 2.5)
	b.line(Vector2(bay.position.x, bay.end.y), bay.end, yel, 2.5)
	# glass-and-steel bus shelter canopy and wooden bench
	b.rect(Rect2(BUS_STOP_RECT.position + Shade.light * 7.0, BUS_STOP_RECT.size), sh)
	b.rect(BUS_STOP_RECT, Color(0.22, 0.26, 0.30))
	b.rect(BUS_STOP_RECT.grow(-3.0), Color(0.68, 0.82, 0.88, 0.78))
	for k in range(4):
		var gy := BUS_STOP_RECT.position.y + float(k) * BUS_STOP_RECT.size.y / 3.0
		b.line(Vector2(BUS_STOP_RECT.position.x, gy), Vector2(BUS_STOP_RECT.end.x, gy), Color(0.30, 0.34, 0.38), 1.8)
	b.rect(Rect2(BUS_STOP_RECT.end.x - 16.0, BUS_STOP_RECT.position.y + 18.0, 10.0, BUS_STOP_RECT.size.y - 36.0), Color(0.56, 0.38, 0.24))
	# yellow AMB metropolitan bus totem post at the head of the shelter
	var totem := Rect2(BUS_STOP_RECT.position.x - 4.0, BUS_STOP_RECT.position.y - 26.0, 22.0, 14.0)
	b.rect(Rect2(totem.position + Shade.light * 5.0, totem.size), sh)
	b.rect(totem, Color(0.96, 0.78, 0.14))
	b.rect(Rect2(totem.position.x, totem.position.y, 6.0, totem.size.y), Color(0.84, 0.18, 0.18))
	b.flush(m._wc)
	m._wc.draw_string(m.font, BUS_STOP_RECT.position + Vector2(-4.0, 14.0), "BUS", HORIZONTAL_ALIGNMENT_CENTER, 64.0, 12, Color(0.98, 0.86, 0.24))


static func _surf_club(m: Node2D, vt: float, vb: float) -> void:
	if not _drawn_window(SURF_CLUB_RECT, vt, vb) and not _drawn_window(SURF_RACK_RECT, vt, vb):
		return
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	# landward surf & watersports club house (Club de Mar / Club Bétulo style)
	if _drawn_window(SURF_CLUB_RECT, vt, vb):
		var deck := Rect2(992.0, SURF_CLUB_RECT.position.y - 10.0, 198.0, SURF_CLUB_RECT.size.y + 20.0)
		b.rect(deck, Color(0.54, 0.38, 0.26))
		var dx := deck.position.x + 8.0
		while dx < deck.end.x:
			b.line(Vector2(dx, deck.position.y), Vector2(dx, deck.end.y), Color(0.42, 0.28, 0.18), 1.4)
			dx += 11.0
		var hall := Rect2(1036.0, SURF_CLUB_RECT.position.y + 8.0, 144.0, SURF_CLUB_RECT.size.y - 16.0)
		b.rect(Rect2(hall.position + Shade.light * 9.0, hall.size), sh)
		b.rect(hall, Color(0.94, 0.95, 0.96))
		b.rect(Rect2(hall.position.x, hall.position.y, 10.0, hall.size.y), Color(0.16, 0.44, 0.72))
		# blue nautical roof stripes and solar heater panels
		var sy := hall.position.y + 18.0
		while sy < hall.end.y - 14.0:
			b.line(Vector2(hall.position.x + 16.0, sy), Vector2(hall.end.x - 10.0, sy), Color(0.82, 0.86, 0.90), 2.0)
			sy += 24.0
		# upright surfboards leaning in the club courtyard rack
		var bcols := [Color(0.94, 0.36, 0.28), Color(0.20, 0.68, 0.78), Color(0.96, 0.78, 0.20), Color(0.30, 0.74, 0.48)]
		for i in range(4):
			var bp := Vector2(1012.0, hall.position.y + 26.0 + float(i) * 44.0)
			_ellipse(b, bp + Shade.light * 2.5, 14.0, 4.5, 0.15, sh)
			_ellipse(b, bp, 14.0, 4.5, 0.15, bcols[i])
			b.line(bp - Vector2(11.0, -1.6), bp + Vector2(11.0, 1.6), Color(0.98, 0.98, 0.96), 1.4)
		b.rect(Rect2(hall.position.x + 14.0, hall.end.y - 24.0, 114.0, 18.0), Color(0.14, 0.36, 0.64))
	# seaward surfboard/SUP rack and beach catamarans on the sand
	if _drawn_window(SURF_RACK_RECT, vt, vb):
		_access_ramp(m, b, 380.0, 344.0, SURF_RACK_RECT.get_center().y, 28.0)
		# timber board rack on the sand
		var rk := Rect2(SURF_RACK_RECT.position.x + 28.0, SURF_RACK_RECT.position.y + 8.0, 56.0, 74.0)
		b.rect(Rect2(rk.position + Shade.light * 4.0, rk.size), sh)
		b.line(rk.position, Vector2(rk.position.x, rk.end.y), Color(0.46, 0.30, 0.18), 3.5)
		b.line(Vector2(rk.end.x, rk.position.y), rk.end, Color(0.46, 0.30, 0.18), 3.5)
		var scols := [Color(0.96, 0.44, 0.24), Color(0.22, 0.62, 0.86), Color(0.98, 0.84, 0.24), Color(0.92, 0.30, 0.48), Color(0.24, 0.76, 0.64)]
		for i in range(5):
			var sp := Vector2(rk.get_center().x, rk.position.y + 9.0 + float(i) * 14.0)
			_ellipse(b, sp + Shade.light * 2.0, 24.0, 5.0, 0.0, sh)
			_ellipse(b, sp, 24.0, 5.0, 0.0, scols[i])
			b.line(sp - Vector2(20.0, 0.0), sp + Vector2(20.0, 0.0), Color(0.98, 0.97, 0.92), 1.4)
		# twin-hull beach catamaran with a bright sail resting on the sand
		var cat := Vector2(SURF_RACK_RECT.position.x + 48.0, SURF_RACK_RECT.end.y - 24.0)
		for side: float in [-1.0, 1.0]:
			_ellipse(b, cat + Vector2(0.0, side * 12.0) + Shade.light * 3.0, 28.0, 3.8, 0.0, sh)
			_ellipse(b, cat + Vector2(0.0, side * 12.0), 28.0, 3.8, 0.0, Color(0.96, 0.96, 0.94))
		b.rect(Rect2(cat.x - 14.0, cat.y - 10.0, 28.0, 20.0), Color(0.18, 0.34, 0.56))
		b.polygon(PackedVector2Array([cat + Vector2(-18.0, -2.0), cat + Vector2(22.0, -16.0), cat + Vector2(18.0, 8.0)]), Color(0.96, 0.52, 0.18, 0.90))
	b.flush(m._wc)
	if _drawn_window(SURF_CLUB_RECT, vt, vb):
		m._wc.draw_string(m.font, Vector2(1050.0, SURF_CLUB_RECT.end.y - 19.0), "CLUB DE MAR", HORIZONTAL_ALIGNMENT_CENTER, 114.0, 11, Color(0.98, 0.96, 0.90))


static func _restaurant(m: Node2D, vt: float, vb: float) -> void:
	if not _drawn_window(RESTAURANT_RECT, vt, vb):
		return
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	# Seafront rationalist white nautical pavilion (La Donzella de la Costa style)
	var ter := Rect2(990.0, RESTAURANT_RECT.position.y - 8.0, 198.0, RESTAURANT_RECT.size.y + 16.0)
	b.rect(ter, Color(0.88, 0.85, 0.78))
	b.rect(ter.grow(-4.0), Color(0.94, 0.92, 0.86))
	b.line(ter.position, Vector2(ter.position.x, ter.end.y), Color(0.20, 0.42, 0.68), 3.0)
	# white-tablecloth dining tables along the seaward terrace
	for i in range(4):
		var tp := Vector2(1014.0, RESTAURANT_RECT.position.y + 32.0 + float(i) * 58.0)
		b.circle(tp + Shade.light * 4.0, 13.0, sh)
		b.circle(tp, 13.0, Color(0.97, 0.97, 0.95))
		b.circle(tp, 10.0, Color(0.90, 0.92, 0.95))
		b.circle(tp + Vector2(-3.0, -2.0), 2.4, Color(0.98, 0.98, 0.96))
		b.circle(tp + Vector2(3.5, 2.5), 2.4, Color(0.98, 0.98, 0.96))
		b.circle(tp + Vector2(2.0, -3.0), 1.4, Color(0.76, 0.18, 0.22))
	# white pavilion building with navy awning trim and porthole skylights
	var pav := Rect2(1042.0, RESTAURANT_RECT.position.y + 6.0, 140.0, RESTAURANT_RECT.size.y - 12.0)
	b.rect(Rect2(pav.position + Shade.light * 10.0, pav.size), sh)
	b.rect(pav, Color(0.96, 0.95, 0.92))
	b.rect(pav.grow(-6.0), Color(0.90, 0.88, 0.83))
	# navy-and-white striped awning over the terrace front
	var aw := Rect2(1030.0, pav.position.y + 4.0, 16.0, pav.size.y - 8.0)
	var ay := aw.position.y
	var ak := 0
	while ay < aw.end.y:
		b.rect(Rect2(aw.position.x, ay, aw.size.x, minf(12.0, aw.end.y - ay)),
			Color(0.16, 0.34, 0.60) if ak % 2 == 0 else Color(0.97, 0.96, 0.93))
		ay += 12.0
		ak += 1
	for i in range(3):
		var sk := Vector2(1096.0, pav.position.y + 48.0 + float(i) * 68.0)
		b.circle(sk, 11.0, Color(0.20, 0.38, 0.62))
		b.circle(sk, 8.5, Color(0.66, 0.82, 0.90))
	b.rect(Rect2(pav.position.x + 14.0, pav.end.y - 24.0, 112.0, 18.0), Color(0.16, 0.34, 0.60))
	b.flush(m._wc)
	m._wc.draw_string(m.font, Vector2(1056.0, pav.end.y - 19.0), "RESTAURANT", HORIZONTAL_ALIGNMENT_CENTER, 112.0, 11, Color(0.98, 0.96, 0.90))


static func _gym(m: Node2D, vt: float, vb: float) -> void:
	if not _drawn_window(GYM_RECT, vt, vb) and not _drawn_window(CALISTHENICS_RECT, vt, vb):
		return
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	# Landward glass-fronted seafront fitness club (GIMNÀS)
	if _drawn_window(GYM_RECT, vt, vb):
		var gm := Rect2(1004.0, GYM_RECT.position.y, 176.0, GYM_RECT.size.y)
		b.rect(Rect2(gm.position + Shade.light * 9.0, gm.size), sh)
		b.rect(gm, Color(0.24, 0.26, 0.30))
		b.rect(gm.grow(-5.0), Color(0.22, 0.40, 0.56))
		# glazed seaward wall with row of treadmills & spin bikes facing the sea
		b.rect(Rect2(gm.position.x, gm.position.y + 4.0, 8.0, gm.size.y - 8.0), Color(0.68, 0.86, 0.94, 0.85))
		for i in range(5):
			var ty := gm.position.y + 24.0 + float(i) * 34.0
			b.rect(Rect2(gm.position.x + 16.0, ty - 7.0, 26.0, 14.0), Color(0.14, 0.15, 0.18))
			b.rect(Rect2(gm.position.x + 19.0, ty - 5.0, 18.0, 10.0), Color(0.32, 0.34, 0.38))
			b.rect(Rect2(gm.position.x + 16.0, ty - 6.0, 3.0, 12.0), Color(0.90, 0.34, 0.24))
		# turf sprint track strip & weight rack inside
		b.rect(Rect2(gm.position.x + 54.0, gm.position.y + 14.0, 24.0, gm.size.y - 38.0), Color(0.26, 0.58, 0.36))
		b.rect(Rect2(gm.position.x + 28.0, gm.end.y - 24.0, 110.0, 18.0), Color(0.16, 0.18, 0.22))
	# Seaward beach calisthenics bars on the sand
	if _drawn_window(CALISTHENICS_RECT, vt, vb):
		_access_ramp(m, b, 380.0, 340.0, CALISTHENICS_RECT.get_center().y, 28.0)
		var cr := CALISTHENICS_RECT
		b.rect(cr, Color(0.90, 0.83, 0.66))
		var post_col := Color(0.94, 0.74, 0.16)
		var bar_col := Color(0.32, 0.34, 0.38)
		# monkey-bar ladder & pull-up rig with diagonal shadow on the sand
		var r0 := Vector2(cr.position.x + 18.0, cr.position.y + 20.0)
		var r1 := Vector2(cr.end.x - 18.0, cr.position.y + 20.0)
		var r2 := Vector2(cr.position.x + 18.0, cr.end.y - 20.0)
		var r3 := Vector2(cr.end.x - 18.0, cr.end.y - 20.0)
		b.line(r0 + Shade.light * 14.0, r2 + Shade.light * 14.0, sh, 3.5)
		b.line(r1 + Shade.light * 14.0, r3 + Shade.light * 14.0, sh, 3.5)
		b.line(r0, r2, bar_col, 3.0)
		b.line(r1, r3, bar_col, 3.0)
		var ry := r0.y
		while ry <= r2.y + 0.5:
			b.line(Vector2(r0.x, ry) + Shade.light * 14.0, Vector2(r1.x, ry) + Shade.light * 14.0, sh, 2.2)
			b.line(Vector2(r0.x, ry), Vector2(r1.x, ry), bar_col, 2.2)
			ry += 20.0
		for p: Vector2 in [r0, r1, r2, r3, Vector2(r0.x, (r0.y + r2.y) * 0.5), Vector2(r1.x, (r1.y + r3.y) * 0.5)]:
			b.circle(p + Shade.light * 4.0, 4.5, sh)
			b.circle(p, 4.2, post_col)
	b.flush(m._wc)
	if _drawn_window(GYM_RECT, vt, vb):
		m._wc.draw_string(m.font, Vector2(1032.0, GYM_RECT.end.y - 19.0), "GIMNÀS", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 11, Color(0.96, 0.82, 0.24))


# THE CHIRINGUITOS AND BADALONA LANDMARKS.
static func _landmarks(m: Node2D, vt: float, vb: float) -> void:
	_bus_stop(m, vt, vb)
	_surf_club(m, vt, vb)
	_restaurant(m, vt, vb)
	_gym(m, vt, vb)
	var rb := ShapeBatch.new()
	for sp: Vector2 in LevelBuild.BEACH_SHOWERS:
		if sp.y > vt - 60.0 and sp.y < vb + 60.0:
			_access_ramp(m, rb, 380.0, 345.0, sp.y, 32.0)
	var tw: Vector2 = LevelBuild.BEACH_TOWER
	if tw.y > vt - 120.0 and tw.y < vb + 80.0:
		_access_ramp(m, rb, 380.0, 320.0, tw.y, 32.0)
	rb.flush(m._wc)
	if _drawn_window(LevelBuild.BEACH_COURT, vt, vb):
		_volley_court(m, LevelBuild.BEACH_COURT)
	for sp: Vector2 in LevelBuild.BEACH_SHOWERS:
		if sp.y > vt - 60.0 and sp.y < vb + 60.0:
			m._draw_beach_shower(m._wc, sp)
	if tw.y > vt - 120.0 and tw.y < vb + 80.0:
		m._draw_lifeguard_tower(m._wc, tw, true, false)
	if LevelBuild.BEACH_PIER_Y > vt - 120.0 and LevelBuild.BEACH_PIER_Y < vb + 120.0:
		_pier(m)
		var inward := LevelBuild.beach_ramp_inward()
		_monkey(m, LevelBuild.beach_monkey(), atan2(inward.y, inward.x))
	for i in range(LevelBuild.BEACH_BARS.size()):
		var bar: Rect2 = LevelBuild.BEACH_BARS[i]
		var cn: Rect2 = m.canopies[i] if i < m.canopies.size() else bar
		var whole := cn.merge(bar)
		var deck := Rect2(992.0, whole.position.y - 12.0, 198.0, whole.size.y + 24.0)
		if not _drawn_window(deck, vt, vb):
			continue
		var b := ShapeBatch.new()
		b.rect(deck, Color(0.56, 0.40, 0.27))
		var dx := deck.position.x + 6.0
		while dx < deck.end.x:
			b.line(Vector2(dx, deck.position.y), Vector2(dx, deck.end.y), Color(0.46, 0.32, 0.21), 1.5)
			dx += 11.0
		b.rect(Rect2(deck.position.x, deck.position.y, 4.0, deck.size.y), Color(0.40, 0.28, 0.18))
		b.rect(Rect2(deck.position.x, deck.position.y, deck.size.x, 3.0), Color(0.40, 0.28, 0.18))
		b.rect(Rect2(deck.position.x, deck.end.y - 3.0, deck.size.x, 3.0), Color(0.40, 0.28, 0.18))
		# planters along the back of the deck, oleander in flower
		var py := cn.position.y + 30.0
		while py < cn.end.y - 20.0:
			var box := Rect2(1154.0, py - 22.0, 28.0, 44.0)
			b.rect(Rect2(box.position + Shade.light * 5.0, box.size), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.2))
			b.rect(box, Color(0.62, 0.36, 0.24))
			b.rect(box.grow(-3.0), Color(0.34, 0.26, 0.18))
			for k in range(3):
				var lp := Vector2(box.get_center().x + (-4.0 if k % 2 == 0 else 4.0), box.position.y + 9.0 + float(k) * 13.0)
				b.circle(lp, 9.0, Color(0.22, 0.40, 0.24))
				b.circle(lp - Shade.light * 3.0, 5.0, Color(0.32, 0.52, 0.30))
				b.circle(lp + Vector2(3.0, -2.0), 2.2, Color(0.92, 0.46, 0.62) if i == 0 else Color(0.96, 0.92, 0.94))
			py += 80.0
		_bar_hut(m, b, bar, i == 0, bar.position.y > cn.position.y)
		# the name along the front of the roof: straight on the thatch, on a
		# painted board over the stripes
		var face_y := bar.end.y if bar.position.y < cn.position.y else bar.position.y
		var sign_at := Vector2(bar.position.x + 66.0, face_y + (-8.0 if bar.position.y < cn.position.y else 22.0))
		if i == 1:
			b.rect(Rect2(sign_at.x - 50.0, sign_at.y - 13.0, 100.0, 17.0), Color(0.12, 0.22, 0.40))
		b.flush(m._wc)
		m._wc.draw_string(m.font, sign_at - Vector2(50.0, 0.0), "XIRINGUITO", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 12,
			Color(0.98, 0.96, 0.88) if i == 1 else Color(0.30, 0.18, 0.10))


# EL PONT DEL PETROLI, from above. The wedge and the pier are planked across,
# as a pier is, the boards weathered silver on the pier and browner on the
# wedge, each board its own shade. Pale concrete curbs edge the pier, and its
# rails are stainless: raked posts and cables. Where the wedge stands over
# the sand it throws a shadow, and the rocks banked along its sides and the
# pier's foot are pale riprap. The gate at the head of the pier, between two
# rust-red posts with red bands, stands open.
const PIER_PLANK := Color(0.64, 0.62, 0.58)
const WEDGE_PLANK := Color(0.48, 0.28, 0.22)             # the boardwalk's own timber
const STEP_RISER := Color(0.28, 0.15, 0.11)
const STEP_NOSING := Color(0.62, 0.40, 0.31)
const STEP_W := 11.0
const PLANK_SEAM := Color(0.30, 0.26, 0.22, 0.55)
const PIER_CURB := Color(0.84, 0.83, 0.79)
const PIER_STEEL := Color(0.80, 0.82, 0.84)
const PIER_STEEL_DARK := Color(0.46, 0.48, 0.50)
const PIER_ROCK := Color(0.86, 0.85, 0.82)               # pale granite riprap
const PIER_ROCK_DARK := Color(0.66, 0.65, 0.62)
const GATE_RUST := Color(0.48, 0.26, 0.16)
const PLANK_W := 6.0


static func _pier(m: Node2D) -> void:
	var y := LevelBuild.BEACH_PIER_Y
	var h := LevelBuild.BEACH_PIER_HALF
	var tip := LevelBuild.BEACH_RAMP_TIP_X
	var base := LevelBuild.BEACH_RAMP_BASE_X
	var raised := LevelBuild.BEACH_RAMP_RAISED_X
	var far := -400.0
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.26)
	var b := ShapeBatch.new()
	# shadows: the pier's on the water and the sand, the wedge's where it is
	# above the sand, deeper toward the tip
	b.rect(Rect2(Vector2(far, y - h - 5.0) + Shade.light * 9.0, Vector2(tip - far, h * 2.0 + 10.0)), sh)
	var hr := LevelBuild.beach_ramp_half_at(raised)
	b.polygon(PackedVector2Array([Vector2(raised, y + hr), Vector2(tip, y + h),
		Vector2(tip, y + h) + Shade.light * 9.0, Vector2(raised, y + hr) + Shade.light * 2.0]), sh)
	# the rocks, under everything else
	for rk: Vector2 in LevelBuild.beach_pier_rocks():
		var k := rk.x * 0.37 + rk.y * 0.11
		var r := LevelBuild.BEACH_ROCK_R * (0.85 + 0.35 * _hash(k, 3.0))
		var pts := PackedVector2Array()
		for i in range(7):
			var a := TAU * (float(i) + 0.4 * _hash(k + float(i), 9.0)) / 7.0 + _hash(k, 7.0)
			pts.append(rk + Vector2(cos(a) * 1.15, sin(a) * 0.9).rotated(_hash(k, 2.0) * PI) * r * (0.7 + 0.45 * _hash(k + float(i), 5.0)))
		var shp := PackedVector2Array()
		for q: Vector2 in pts:
			shp.append(q + Shade.light * 3.0)
		b.polygon(shp, sh)
		b.polygon(pts, PIER_ROCK_DARK.lerp(PIER_ROCK, _hash(k, 11.0)))
		b.circle(rk - Shade.light * r * 0.3, r * 0.45, PIER_ROCK.lightened(0.08))
	# the pier: curbs, then the planks between them
	b.rect(Rect2(far, y - h - 5.0, tip - far + 1.0, h * 2.0 + 10.0), PIER_CURB)
	var x := tip
	var n := 0
	while x > far:
		var tone := 0.9 + 0.18 * _hash(float(n), 13.0)
		var col := Color(PIER_PLANK.r * tone, PIER_PLANK.g * tone, PIER_PLANK.b * tone)
		b.rect(Rect2(x - PLANK_W, y - h, PLANK_W - 0.8, h * 2.0), col)
		x -= PLANK_W
		n += 1
	# the wedge: in the boardwalk's own timber, a flight of long steps up from
	# the boardwalk to the pier, each tread planked along its length and its
	# riser a dark line on the landward side, out of the light
	x = base
	n = 0
	while x > tip + 0.5:
		var x0 := maxf(tip, x - STEP_W)
		var ha := LevelBuild.beach_ramp_half_at(x)
		var hb := LevelBuild.beach_ramp_half_at(x0)
		var tone := 0.92 + 0.12 * _hash(float(n), 17.0)
		var col := Color(WEDGE_PLANK.r * tone, WEDGE_PLANK.g * tone, WEDGE_PLANK.b * tone)
		b.polygon(PackedVector2Array([Vector2(x, y - ha), Vector2(x, y + ha), Vector2(x0, y + hb), Vector2(x0, y - hb)]), col)
		for k in range(1, 3):
			var sx := lerpf(x, x0, float(k) / 3.0)
			var sh2 := LevelBuild.beach_ramp_half_at(sx)
			b.line(Vector2(sx, y - sh2), Vector2(sx, y + sh2), PLANK_SEAM, 0.8)
		b.line(Vector2(x - 1.0, y - ha), Vector2(x - 1.0, y + ha), STEP_RISER, 2.0)
		b.line(Vector2(x0 + 1.0, y - hb), Vector2(x0 + 1.0, y + hb), STEP_NOSING, 1.0)
		x -= STEP_W
		n += 1
	# the wedge's edges: a hardwood trim, and up its top half the rails
	for side: float in [-1.0, 1.0]:
		b.line(Vector2(raised, y + side * hr), Vector2(tip, y + side * h), STEP_RISER, 2.5)
		var top := Vector2(tip, y + side * (h + 1.0))
		var mid := Vector2(lerpf(tip, raised, 0.55), y + side * (LevelBuild.beach_ramp_half_at(lerpf(tip, raised, 0.55)) - 2.0))
		b.line(top, mid, PIER_STEEL, 2.0)
		for k in range(1, 4):
			var at := top.lerp(mid, float(k) / 3.0)
			b.rect(Rect2(at - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), PIER_STEEL_DARK)
	# the pier's rails: a steel top rail on each curb, raked posts, two cables
	for side: float in [-1.0, 1.0]:
		var ry := y + side * (h + 3.0)
		b.line(Vector2(far, ry + side * 1.5), Vector2(tip, ry + side * 1.5), Color(PIER_STEEL.r, PIER_STEEL.g, PIER_STEEL.b, 0.55), 0.8)
		b.line(Vector2(far, ry - side * 1.5), Vector2(tip, ry - side * 1.5), Color(PIER_STEEL.r, PIER_STEEL.g, PIER_STEEL.b, 0.55), 0.8)
		var px := tip - 14.0
		while px > far:
			b.line(Vector2(px, ry), Vector2(px + 3.0, ry + side * 3.0), PIER_STEEL_DARK, 2.0)
			px -= 22.0
		b.line(Vector2(far, ry), Vector2(tip, ry), PIER_STEEL, 2.0)
	# the gate: two rust posts at the head of the pier with red bands, and its
	# two leaves swung open against the rails
	for side: float in [-1.0, 1.0]:
		var post := Vector2(tip - 3.0, y + side * (h + 3.0))
		b.rect(Rect2(post + Vector2(-3.5, -3.5) + Shade.light * 3.0, Vector2(7.0, 7.0)), sh)
		b.rect(Rect2(post - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), GATE_RUST)
		b.line(post + Vector2(-3.5, 1.5), post + Vector2(1.5, -3.5), Color(0.80, 0.18, 0.16), 1.6)
		b.line(post + Vector2(-1.5, 3.5), post + Vector2(3.5, -1.5), Color(0.80, 0.18, 0.16), 1.6)
		var leaf_end := post + Vector2(-h + 2.0, -side * 2.0)
		b.line(post + Vector2(-3.5, -side * 2.0), leaf_end, PIER_STEEL_DARK, 2.0)
		var lx := post.x - 7.0
		while lx > leaf_end.x:
			b.line(Vector2(lx, leaf_end.y - 1.5), Vector2(lx, leaf_end.y + 1.5), PIER_STEEL_DARK, 1.0)
			lx -= 4.0
	# foam where the swell meets the pier's curbs out on the water
	var t := AnimClock.msec() / 1000.0
	var fx := LevelBuild.BEACH_PIER_SAND_END - 12.0
	while fx > far:
		var f := 0.5 + 0.5 * sin(t * 1.4 + fx * 0.07)
		for side: float in [-1.0, 1.0]:
			var fy := y + side * (h + 7.0 + 2.0 * f)
			b.line(Vector2(fx, fy), Vector2(fx - 10.0, fy), Color(0.95, 0.98, 0.98, 0.35 + 0.3 * f), 1.5)
		fx -= 18.0
	b.flush(m._wc)


# THE MONKEY (Susana Ruiz's bronze for the old anís works, 2012): a monkey with
# Darwin's face, a heavy brow and a long beard, sat on a pale stone block with
# his feet on the planks and his tail hanging over the edge, holding out a
# bottle with the diamond-cut glass. Bronze, gone green on his back and arms.
# Drawn from above facing `rot`, life size, on his block.
const BRONZE := Color(0.27, 0.19, 0.12)
const BRONZE_MID := Color(0.42, 0.29, 0.17)
const BRONZE_LIT := Color(0.66, 0.48, 0.28)
const PATINA := Color(0.30, 0.40, 0.34)
const BLOCK_STONE := Color(0.66, 0.70, 0.74)            # blue-grey veined marble
const BLOCK_SIDE := Color(0.46, 0.50, 0.55)
const BLOCK_VEIN := Color(0.84, 0.87, 0.90, 0.7)


static func _ellipse(b: ShapeBatch, c: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(14):
		var a := TAU * float(i) / 14.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	b.polygon(pts, col)


static func _quad(b: ShapeBatch, c: Vector2, along: Vector2, half_l: float, half_w: float, col: Color) -> void:
	var across := Vector2(-along.y, along.x)
	b.polygon(PackedVector2Array([c - along * half_l - across * half_w, c + along * half_l - across * half_w,
		c + along * half_l + across * half_w, c - along * half_l + across * half_w]), col)


static func _monkey(m: Node2D, c: Vector2, rot: float) -> void:
	const K := 1.6
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.3)
	var fwd := Vector2.from_angle(rot)
	var along := Vector2(-fwd.y, fwd.x)
	var bl := LevelBuild.BEACH_BLOCK_LEN * 0.5
	var bw := LevelBuild.BEACH_BLOCK_W * 0.5
	# the block, a long dressed stone, its side showing toward the light's far side
	_quad(b, c + Shade.light * 4.0, along, bl, bw, sh)
	_quad(b, c + fwd * 1.5, along, bl, bw + 1.5, BLOCK_SIDE)
	_quad(b, c, along, bl, bw, BLOCK_STONE)
	_quad(b, c - Shade.light * 1.0, along, bl - 3.0, bw - 3.0, BLOCK_STONE.lightened(0.06))
	# a little brass plaque on its face
	b.rect(Rect2(c + along * 14.0 + fwd * (bw - 1.0) - Vector2(2.5, 1.5), Vector2(5.0, 3.0)), Color(0.74, 0.64, 0.36))
	var P := func(v: Vector2) -> Vector2: return c + v.rotated(rot) * K
	# veins in the marble, along the block
	for k in range(3):
		var off := (float(k) - 1.0) * bw * 0.5 + (_hash(float(k), 23.0) - 0.5) * 2.0
		var a0 := c - along * (bl - 4.0) + fwd * off
		var a1 := c + along * (bl - 4.0) + fwd * (off + (_hash(float(k), 29.0) - 0.5) * 4.0)
		b.line(a0, a0.lerp(a1, 0.45) + fwd * 1.2, BLOCK_VEIN, 0.8)
		b.line(a0.lerp(a1, 0.45) + fwd * 1.2, a1, BLOCK_VEIN, 0.8)
	# his shadow, over the block's face and onto the planks
	_ellipse(b, P.call(Vector2(2.0, 0.0)) + Shade.light * 6.0, 8.0 * K, 7.5 * K, rot, sh)
	# the hanging leg: down off the block's front, the foot flat on the planks
	b.line(P.call(Vector2(1.0, 3.6)), P.call(Vector2(5.0, 4.0)), BRONZE, 3.2 * K)
	b.line(P.call(Vector2(5.0, 4.0)), P.call(Vector2(7.5, 4.4)), BRONZE, 2.6 * K)
	_ellipse(b, P.call(Vector2(8.8, 4.6)), 2.2 * K, 1.6 * K, rot + 0.25, BRONZE_MID)
	for t in range(3):
		b.circle(P.call(Vector2(10.6, 3.8 + float(t) * 0.9)), 0.5 * K, BRONZE_MID)
	# the other leg drawn up, knee high, foot on the block
	_ellipse(b, P.call(Vector2(3.5, -5.5)), 2.6 * K, 1.8 * K, rot, BRONZE)
	b.line(P.call(Vector2(0.5, -3.5)), P.call(Vector2(5.5, -4.5)), BRONZE, 3.4 * K)
	b.circle(P.call(Vector2(5.8, -4.6)), 2.6 * K, BRONZE_MID)
	# the body, sat upright: haunches, back, the green come out on it
	_ellipse(b, P.call(Vector2(-1.5, 0.0)), 6.8 * K, 7.0 * K, rot, BRONZE)
	_ellipse(b, P.call(Vector2(-2.5, 0.0)), 4.6 * K, 5.2 * K, rot, BRONZE.lerp(PATINA, 0.55))
	# his tail, round over the hanging leg's thigh
	var prev: Vector2 = P.call(Vector2(-5.5, 4.5))
	for i in range(1, 16):
		var t := float(i) / 15.0
		var a := PI * 1.1 - t * PI * 1.9
		var r := lerpf(5.0, 2.0, t)
		var nxt: Vector2 = P.call(Vector2(1.5, 4.5) + Vector2(cos(a), sin(a)) * r)
		b.line(prev, nxt, BRONZE_MID, (1.7 - t * 0.7) * K)
		prev = nxt
	# the near arm down to the raised knee, the hand over it
	b.line(P.call(Vector2(0.0, -5.0)), P.call(Vector2(5.0, -6.0)), BRONZE_MID, 2.3 * K)
	_ellipse(b, P.call(Vector2(6.4, -5.6)), 1.9 * K, 1.5 * K, rot, BRONZE_LIT.lerp(BRONZE_MID, 0.4))
	# the far arm up at his side, holding the bottle up to look at: upright,
	# so from above its shoulder and stopper, the diamond cut round it
	b.line(P.call(Vector2(0.0, 5.0)), P.call(Vector2(3.0, 8.5)), BRONZE_MID, 2.3 * K)
	var bt: Vector2 = P.call(Vector2(5.0, 9.0))
	b.circle(bt + Shade.light * 4.0, 3.4 * K, sh)
	b.circle(bt, 3.2 * K, BRONZE_MID)
	for k in range(6):
		var a := TAU * float(k) / 6.0 + 0.3
		b.line(bt + Vector2(cos(a), sin(a)) * 1.6 * K, bt + Vector2(cos(a + 0.9), sin(a + 0.9)) * 3.1 * K, BRONZE, 0.7)
	b.circle(bt - Shade.light * 1.5, 1.7 * K, BRONZE_LIT)
	b.circle(bt, 1.0 * K, BRONZE)
	_ellipse(b, P.call(Vector2(3.6, 8.2)), 1.8 * K, 2.2 * K, rot, BRONZE)
	# shoulders, lit from the light's side
	_ellipse(b, P.call(Vector2(-0.5, 0.0)) - Shade.light * 2.0, 4.0 * K, 5.2 * K, rot, BRONZE_MID.lerp(BRONZE_LIT, 0.35))
	# the head: ears out either side, the crown going bald, Darwin's long
	# beard down his chest, his muzzle, and deep-set eyes under a heavy brow,
	# looking at the bottle
	var hrot := rot + 0.35
	var H := func(v: Vector2) -> Vector2: return c + Vector2(1.5, 0.0).rotated(rot) * K + v.rotated(hrot) * K
	_ellipse(b, H.call(Vector2(3.4, 0.0)), 3.6 * K, 3.0 * K, hrot, BRONZE.lerp(PATINA, 0.3))
	for side: float in [-1.0, 1.0]:
		b.circle(H.call(Vector2(-0.5, 4.6 * side)), 2.0 * K, BRONZE)
		b.circle(H.call(Vector2(-0.3, 4.6 * side)), 1.0 * K, BRONZE_MID)
	b.circle(H.call(Vector2(0.0, 0.0)), 4.4 * K, BRONZE_MID)
	b.circle(H.call(Vector2(-0.4, -0.2)) - Shade.light * 1.6, 2.6 * K, BRONZE_LIT)
	_ellipse(b, H.call(Vector2(3.6, 0.0)), 1.8 * K, 2.4 * K, hrot, BRONZE_MID.lerp(BRONZE_LIT, 0.5))
	b.line(H.call(Vector2(2.4, -2.6)), H.call(Vector2(2.4, 2.6)), BRONZE_LIT.lightened(0.1), 1.3 * K)
	for side: float in [-1.0, 1.0]:
		b.circle(H.call(Vector2(3.1, 1.5 * side)), 0.75 * K, Color(0.10, 0.06, 0.03))
	b.circle(H.call(Vector2(5.0, 0.0)), 0.55 * K, Color(0.14, 0.09, 0.05))
	b.flush(m._wc)


static func _access_ramp(m: Node2D, b: ShapeBatch, from_x: float, to_x: float, y: float, w: float = 32.0) -> void:
	var rlen := from_x - to_x
	var ramp := Rect2(to_x, y - w * 0.5, rlen, w)
	b.rect(Rect2(ramp.position + Shade.light * 3.0, ramp.size), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.16))
	b.rect(ramp, Color(0.48, 0.28, 0.22))
	var rx := to_x + 3.0
	while rx < from_x:
		b.line(Vector2(rx, ramp.position.y), Vector2(rx, ramp.end.y), Color(0.34, 0.19, 0.15), 1.5)
		rx += 9.0
	b.line(Vector2(to_x, ramp.position.y), Vector2(from_x, ramp.position.y), Color(0.38, 0.22, 0.17), 2.0)
	b.line(Vector2(to_x, ramp.end.y), Vector2(from_x, ramp.end.y), Color(0.38, 0.22, 0.17), 2.0)
	b.circle(Vector2(to_x + 2.0, y - w * 0.3), 3.0, Color(0.85, 0.78, 0.62, 0.40))
	b.circle(Vector2(to_x + 2.0, y + w * 0.3), 3.0, Color(0.85, 0.78, 0.62, 0.40))


static func _drawn_window(r: Rect2, vt: float, vb: float) -> bool:
	return r.end.y > vt - 60.0 and r.position.y < vb + 60.0


# the bar hut: its roof from above, the counter along the side that faces the
# terrace, and the stools in front (none where a terrace chair already is)
static func _bar_hut(m: Node2D, b: ShapeBatch, r: Rect2, thatch: bool, faces_north: bool) -> void:
	b.rect(Rect2(r.position + Shade.light * 10.0, r.size), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.24))
	var front_y := r.position.y if faces_north else r.end.y
	var out := -1.0 if faces_north else 1.0
	# the counter, a timber top a little proud of the hut
	var counter := Rect2(r.position.x + 8.0, front_y - (10.0 if faces_north else -2.0), r.size.x - 22.0, 8.0)
	b.rect(counter, Color(0.48, 0.32, 0.20))
	b.rect(Rect2(counter.position.x, counter.position.y + 1.0, counter.size.x, 2.5), Color(0.66, 0.48, 0.32))
	var sx := counter.position.x + 12.0
	while sx < counter.end.x - 6.0:
		var st := Vector2(sx, front_y + out * 16.0)
		var clear := true
		for ch: Vector2 in m.chairs:
			if ch.distance_to(st) < 20.0:
				clear = false
		for tb: Vector2 in m.tables:
			if tb.distance_to(st) < 24.0:
				clear = false
		if clear:
			b.circle(st + Shade.light * 2.0, 5.0, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.2))
			b.circle(st, 4.6, Color(0.30, 0.24, 0.18))
			b.circle(st + Vector2(-0.8, -0.8), 3.2, Color(0.56, 0.42, 0.28))
		sx += 22.0
	# the roof
	if thatch:
		b.rect(r, Color(0.66, 0.52, 0.30))
		b.rect(r.grow(-4.0), Color(0.80, 0.66, 0.40))
		var ridge := r.get_center().y
		var tx := r.position.x + 5.0
		var k := 0
		while tx < r.end.x - 4.0:
			var ln := 6.0 + fmod(float(k) * 3.7, 5.0)
			b.line(Vector2(tx, r.position.y + 4.0), Vector2(tx + 1.5, r.position.y + 4.0 + ln), Color(0.62, 0.48, 0.26), 1.5)
			b.line(Vector2(tx + 3.0, r.end.y - 4.0), Vector2(tx + 1.5, r.end.y - 4.0 - ln), Color(0.62, 0.48, 0.26), 1.5)
			tx += 5.0
			k += 1
		b.line(Vector2(r.position.x + 6.0, ridge), Vector2(r.end.x - 6.0, ridge), Color(0.56, 0.42, 0.22), 4.0)
		b.line(Vector2(r.position.x + 6.0, ridge - 2.0), Vector2(r.end.x - 6.0, ridge - 2.0), Color(0.90, 0.78, 0.52), 1.5)
	else:
		b.rect(r, Color(0.20, 0.38, 0.62))
		var stx := r.position.x
		var k := 0
		while stx < r.end.x:
			if k % 2 == 0:
				b.rect(Rect2(stx, r.position.y, minf(12.0, r.end.x - stx), r.size.y), Color(0.95, 0.94, 0.90))
			stx += 12.0
			k += 1
		# the scalloped hem over the counter
		var hx := r.position.x + 6.0
		while hx < r.end.x:
			b.circle(Vector2(hx, front_y), 6.0, Color(0.20, 0.38, 0.62))
			hx += 12.0
		b.line(Vector2(r.position.x, r.get_center().y), Vector2(r.end.x, r.get_center().y), Color(0, 0, 0, 0.12), 2.0)


# The volleyball court on the sand: a raked court inside its tape, scuffed
# where the players land, and the net across the middle on two posts (the
# posts are poles; the net is drawn over the sand, so she goes under it).
static func _volley_court(m: Node2D, court: Rect2) -> void:
	var b := ShapeBatch.new()
	b.rect(court, Color(0.92, 0.86, 0.70))
	var cy := court.get_center().y
	# parallel sand rake comb ridges across court
	var ry := court.position.y + 14.0
	while ry < court.end.y - 8.0:
		if absf(ry - cy) > 12.0:
			b.line(Vector2(court.position.x + 4.0, ry), Vector2(court.end.x - 4.0, ry), Color(0.85, 0.79, 0.63, 0.35), 1.0)
			b.line(Vector2(court.position.x + 4.0, ry + 1.0), Vector2(court.end.x - 4.0, ry + 1.0), Color(0.96, 0.90, 0.75, 0.25), 1.0)
		ry += 16.0
	for k in range(9):
		var sp := court.position + Vector2(fmod(float(k) * 47.0, court.size.x - 20.0) + 10.0,
			fmod(float(k) * 83.0, court.size.y - 20.0) + 10.0)
		b.circle(sp, 3.0 + fmod(float(k) * 1.7, 3.0), Color(0.78, 0.71, 0.55, 0.45))
	var tape := Color(0.20, 0.44, 0.76)
	b.line(court.position, Vector2(court.end.x, court.position.y), tape, 3.0)
	b.line(Vector2(court.position.x, court.end.y), court.end, tape, 3.0)
	b.line(court.position, Vector2(court.position.x, court.end.y), tape, 3.0)
	b.line(Vector2(court.end.x, court.position.y), court.end, tape, 3.0)
	# corner anchor plates
	for cp: Vector2 in [court.position, Vector2(court.end.x, court.position.y), Vector2(court.position.x, court.end.y), court.end]:
		b.circle(cp, 3.5, Color(0.18, 0.38, 0.68))
		b.circle(cp, 1.8, Color(0.85, 0.85, 0.88))
	var posts := LevelBuild.beach_net_posts()
	var a: Vector2 = posts[0]
	var e: Vector2 = posts[1]
	# referee tall chair next to post e
	var ref_p := Vector2(court.end.x + 18.0, cy)
	b.rect(Rect2(ref_p + Shade.light * 16.0 - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18))
	for off: Vector2 in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]:
		b.circle(ref_p + off, 1.8, Color(0.35, 0.35, 0.38))
	b.rect(Rect2(ref_p.x - 4.0, ref_p.y - 5.0, 8.0, 10.0), Color(0.24, 0.52, 0.80))
	b.line(Vector2(ref_p.x + 3.0, ref_p.y - 5.0), Vector2(ref_p.x + 3.0, ref_p.y + 5.0), Color(0.95, 0.95, 0.95), 2.5)
	# guy ropes out to their pegs, then the net's shadow, the mesh and its tape
	for p: Vector2 in [a, e]:
		var out := -1.0 if p.x < court.get_center().x else 1.0
		for dy: float in [-16.0, 16.0]:
			b.line(p, p + Vector2(out * 8.0, dy), Color(0.86, 0.84, 0.78, 0.8), 1.2)
	b.line(a + Shade.light * 22.0, e + Shade.light * 22.0, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18), 4.0)
	b.line(a, e, Color(0.16, 0.16, 0.18, 0.75), 5.0)
	var mx := a.x + 4.0
	while mx < e.x - 2.0:
		b.line(Vector2(mx, a.y - 2.5), Vector2(mx, a.y + 2.5), Color(0.92, 0.92, 0.90, 0.5), 1.0)
		mx += 4.0
	b.line(a + Vector2(0.0, -2.5), e + Vector2(0.0, -2.5), Color(0.97, 0.97, 0.95), 1.6)
	for p: Vector2 in [a, e]:
		b.circle(p + Shade.light * 4.0, 6.0, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22))
		b.circle(p, 5.5, Color(0.30, 0.30, 0.33))
		b.circle(p + Vector2(-1.2, -1.2), 3.2, Color(0.70, 0.72, 0.76))
	b.flush(m._wc)


# beach volleyball players: 2 south of net, 2 north of net
static func _volley_players(m: Node2D) -> void:
	if m.volleyball == null:
		return
	var b := ShapeBatch.new()
	var skins: Array[Color] = [
		Color(0.86, 0.70, 0.54), Color(0.72, 0.54, 0.40),
		Color(0.88, 0.74, 0.60), Color(0.65, 0.48, 0.35)
	]
	var shorts: Array[Color] = [
		Color(0.88, 0.28, 0.22), Color(0.20, 0.65, 0.48),
		Color(0.92, 0.56, 0.16), Color(0.25, 0.45, 0.85)
	]
	var hairs: Array[Color] = [
		Color(0.18, 0.14, 0.12), Color(0.48, 0.32, 0.18),
		Color(0.15, 0.12, 0.10), Color(0.82, 0.65, 0.35)
	]
	# the players belong to La Platja's game; Llevant shares this court and has none
	if m.volleyball != null:
		for pi in range(Volleyball.PLAYERS.size()):
			var pp: Vector2 = Volleyball.PLAYERS[pi]
			# facing the net, on their toes, arms out for the dig; the
			# spiker's arms go up as she telegraphs the hit
			var face := Vector2.UP if pi < 2 else Vector2.DOWN
			var spiking: bool = pi == 0 and m.volleyball.state == Volleyball.St.WARN
			var jig := float(AnimClock.msec()) / 1000.0 * 4.6 + float(pi) * 1.9
			NpcFigure.person(b, pp, face, 90 + pi * 7, jig, {"size": 0.9, "step": 0.3,
				"top": skins[pi], "legs": shorts[pi], "skin": skins[pi], "hair": hairs[pi],
				"hair_style": ["short", "long", "curly", "bun"][pi],
				"arms": NpcFigure.Arms.UP if spiking else NpcFigure.Arms.READY})
			b.line(pp + face.orthogonal() * 4.6 * 0.9, pp - face.orthogonal() * 4.6 * 0.9, shorts[pi], 3.0)

	# the volleyball: in play or held by spiker
	if m.volleyball != null:
		var vb: Volleyball = m.volleyball
		var vp: Vector2 = vb.pos
		var vz: float = vb.z
		# shadow on the sand
		var s_pos: Vector2 = vp + Vector2(Shade.light) * (vz * 0.40 + 3.0)
		var s_rad: float = maxf(2.0, 5.0 - vz * 0.03)
		var s_alpha: float = clampf(0.28 - vz * 0.002, 0.08, 0.28)
		b.circle(s_pos, s_rad, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, s_alpha))
		# volleyball body: white ball with blue & gold curved stripes
		var bp: Vector2 = vp + Vector2(0.0, -vz)
		b.circle(bp, Volleyball.BALL_R, Color(0.96, 0.96, 0.94))
		b.line(bp + Vector2(-3.0, -1.8), bp + Vector2(3.0, 1.8), Color(0.18, 0.44, 0.82), 1.8)
		b.line(bp + Vector2(-1.8, 3.0), bp + Vector2(1.8, -3.0), Color(0.95, 0.82, 0.20), 1.8)
		b.circle(bp + Vector2(-1.0, -1.0), 1.2, Color(1.0, 1.0, 1.0, 0.75))
	b.flush(m._wc)


static func _towel(m: Node2D, twd: Dictionary, i: int) -> void:
	var r: Rect2 = twd.rect
	var col: Color = twd.col
	var wx: String = Game.weather
	if wx == "rain":
		col = col.darkened(0.3)
	m._wc.draw_rect(r, col)
	# stripes across each end, and the fringe past them
	var stripe := Color(1, 1, 1, 0.55) if i % 2 == 0 else col.darkened(0.25)
	for e: float in [r.position.y + 8.0, r.end.y - 13.0]:
		m._wc.draw_rect(Rect2(r.position.x, e, r.size.x, 5.0), stripe)
	var fx := r.position.x + 3.0
	while fx < r.end.x - 1.0:
		m._wc.draw_line(Vector2(fx, r.position.y), Vector2(fx, r.position.y - 4.0), col.lightened(0.2), 1.2)
		m._wc.draw_line(Vector2(fx, r.end.y), Vector2(fx, r.end.y + 4.0), col.lightened(0.2), 1.2)
		fx += 5.0
	if wx == "snow":
		m._wc.draw_rect(r.grow(-3.0), Color(0.96, 0.97, 1.0, 0.55))
	var c := r.get_center()
	var basking: bool = twd.bather and wx != "rain" and wx != "snow" and not Game.night
	if basking:
		var skin: Color = TOWEL_SKINS[i % TOWEL_SKINS.size()]
		var suit: Color = TOWEL_SUITS[(i + 1) % TOWEL_SUITS.size()]
		var sh := Color(0, 0, 0, 0.18)
		# lying on their back, head at the top end: shadow, legs, arms, body
		m._wc.draw_line(c + Vector2(-4, 4) + Shade.light * 2.0, c + Vector2(-5, 30) + Shade.light * 2.0, sh, 6.0)
		m._wc.draw_line(c + Vector2(4, 4) + Shade.light * 2.0, c + Vector2(6, 30) + Shade.light * 2.0, sh, 6.0)
		for s: float in [-1.0, 1.0]:
			var foot := c + Vector2(s * (5.0 + float(i % 2)), 30.0)
			m._wc.draw_line(c + Vector2(s * 4.0, 4.0), foot, skin, 5.5)
			m._wc.draw_circle(foot, 2.8, skin)
			m._wc.draw_line(c + Vector2(s * 8.0, -14.0), c + Vector2(s * 11.0, 2.0), skin.darkened(0.06), 3.6)
			m._wc.draw_circle(c + Vector2(s * 11.0, 2.0), 2.2, skin.darkened(0.06))
		HumanAppearance.draw_torso(m._wc, c + Vector2(0, -8), Vector2.UP, Vector2(9.0, 8.0), skin)
		# the swimsuit: trunks, or a one-piece
		if i % 2 == 0:
			m._wc.draw_rect(Rect2(c.x - 6.0, c.y - 2.0, 12.0, 7.0), suit)
		else:
			m._wc.draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -15), c + Vector2(6, -15),
				c + Vector2(6, 5), c + Vector2(-6, 5)]), suit)
		var head := c + Vector2(0, -24)
		HumanAppearance.draw_head(m._wc, head, Vector2.UP, 6.0, skin, TOWEL_HAIR[i % TOWEL_HAIR.size()],
			"long" if i % 2 == 1 else "short")
		# sunglasses on, eyes shut
		m._wc.draw_line(head + Vector2(-4.0, -2.2), head + Vector2(4.0, -2.2), Color(0.08, 0.08, 0.10), 2.2)
	else:
		# what they left: flip-flops at the foot, the paperback and the sun cream
		for s: float in [-1.0, 1.0]:
			var ff := Vector2(c.x + s * 6.0, r.end.y - 22.0)
			m._wc.draw_colored_polygon(HumanAppearance._disc_points(ff, Vector2(6.0, 3.0), Vector2.UP), Color(0.20, 0.62, 0.86))
			m._wc.draw_line(ff + Vector2(0, -3), ff + Vector2(s * 2.0, 1.0), Color(0.96, 0.96, 0.94), 1.0)
		m._wc.draw_rect(Rect2(c.x - 8.0, c.y - 18.0, 13.0, 9.0), Color(0.94, 0.90, 0.80))
		m._wc.draw_line(Vector2(c.x - 1.5, c.y - 18.0), Vector2(c.x - 1.5, c.y - 9.0), Color(0.6, 0.55, 0.5), 1.0)
		m._wc.draw_rect(Rect2(c.x + 7.0, c.y - 4.0, 5.0, 11.0), Color(0.98, 0.84, 0.30))
		m._wc.draw_rect(Rect2(c.x + 7.5, c.y - 6.0, 4.0, 2.5), Color(0.90, 0.40, 0.20))


# Barcelona seafront selective recycling station:
# three color-coded cylindrical bins (yellow for envasos/plastics, grey for resta, blue for paper)
# on a stainless steel mounting bar. The bin obstacle center remains at bn.
static func _recycling_station(m: Node2D, c: Object, bn: Vector2) -> void:
	m.cast_shadow(c, bn, 14.0, 22.0)
	var b := ShapeBatch.new()
	# horizontal brushed stainless mounting bar
	b.line(bn + Vector2(-15.0, 0), bn + Vector2(15.0, 0), Color(0.70, 0.72, 0.74), 3.0)
	# post footing
	b.circle(bn, 3.5, Color(0.38, 0.40, 0.42))
	# 1. Left bin: yellow (envasos / packaging)
	var p0 := bn + Vector2(-12.0, 0)
	b.circle(p0, 6.5, Color(0.22, 0.24, 0.22))
	b.circle(p0, 5.5, Color(0.88, 0.74, 0.16))
	b.circle(p0 + Vector2(-1.2, -1.2), 3.5, Color(0.96, 0.84, 0.26))
	b.rect(Rect2(p0.x - 3.0, p0.y - 1.2, 6.0, 2.4), Color(0.12, 0.12, 0.14))
	# 2. Center bin: grey (resta / general)
	var p1 := bn + Vector2(0.0, 0)
	b.circle(p1, 6.5, Color(0.22, 0.24, 0.22))
	b.circle(p1, 5.5, Color(0.48, 0.48, 0.46))
	b.circle(p1 + Vector2(-1.2, -1.2), 3.5, Color(0.60, 0.60, 0.58))
	b.rect(Rect2(p1.x - 3.0, p1.y - 1.2, 6.0, 2.4), Color(0.12, 0.12, 0.14))
	# 3. Right bin: blue (paper i cartro / paper)
	var p2 := bn + Vector2(12.0, 0)
	b.circle(p2, 6.5, Color(0.22, 0.24, 0.22))
	b.circle(p2, 5.5, Color(0.18, 0.46, 0.75))
	b.circle(p2 + Vector2(-1.2, -1.2), 3.5, Color(0.30, 0.58, 0.88))
	b.line(p2 + Vector2(-3.5, 0), p2 + Vector2(3.5, 0), Color(0.12, 0.12, 0.14), 1.4)
	# knotted dog waste bag on center bin handle
	b.circle(p1 + Vector2(6.5, 3.5), 3.0, Color(0.78, 0.78, 0.74, 0.85))
	b.line(p1 + Vector2(5.0, 1.5), p1 + Vector2(6.5, 3.5), Color(0.70, 0.70, 0.66), 1.4)
	b.flush(c)


# --- main's walk hooks (main.WALK_MODULES) ---------------------------------------

# THE KITE (systems/kite_flyer.gd): runs only in a kite's weather and hours, and
# is not on the walk at all otherwise. The volleyball stays main's own tick.
static func tick(m: Node2D, delta: float) -> void:
	var k: KiteFlyer = m.kite_flyer
	if k == null or not m.started or m.paused:
		return
	k.sky_ok = KiteFlyer.flies_in(Game.weather, Game.hour)
	var r: Dictionary = k.tick(delta, m.dog.global_position, m.human.global_position, m.phase == "out")
	if bool(r["warn"]):
		m.float_text(KiteFlyer.FLYER_POS + Vector2(0.0, -40.0), I18n.t("w_kite_coming_down"), Color(0.96, 0.94, 0.88), m.POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(r["bump"]):
		m.human.patience = maxf(0.0, m.human.patience - KiteFlyer.BUMP_PATIENCE)
		m.human.bumped(k.bump_dir)
		Sfx.play("bump", 1.1, -3.0)
		m.float_text(m.human.global_position + Vector2(0.0, -32.0), I18n.t("w_ow_is_that_a_kite"), Color(1.0, 0.72, 0.72), m.POP_SAY)
		m.float_text(KiteFlyer.FLYER_POS + Vector2(0.0, -40.0), I18n.t("w_sorry_the_wind_dropped"), Color(0.96, 0.94, 0.88), m.POP_SAY)
	if bool(r["pounce"]):
		m.combo.add("POUNCE", 2)
		m.award_points(2, I18n.t("w_kite_pounce_2"))
		Sfx.play("boop", 1.0, -5.0)
		m.float_text(k.pos + Vector2(0.0, -34.0), I18n.t("w_you_caught_it_thanks"), Color(0.96, 0.94, 0.88), m.POP_SAY)
	if bool(r["dodge"]):
		m.saves_done += 1
		m.combo.add("DODGE", 2)
		m.award_points(2, I18n.t("w_kite_dodge_2"))
		m.float_text(m.human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), m.POP_SAY)


static func on_bark(m: Node2D, pos: Vector2 = Vector2.ZERO) -> void:
	var k: KiteFlyer = m.kite_flyer
	if k == null or not k.on_bark(pos if pos != Vector2.ZERO else m.dog.global_position):
		return
	m.combo.add("BARK", 2)
	m.award_points(2, I18n.t("w_kite_bark_2"))
	m.float_text(KiteFlyer.FLYER_POS + Vector2(0.0, -40.0), I18n.t("w_whoa_easy_there"), Color(0.96, 0.94, 0.88), m.POP_SAY)


# the flyer and his kite, in the world's own batch
static func draw_live(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	if m.kite_flyer != null:
		m.kite_flyer.draw(m, wc, vt, vb, Game.weather == "wind")


# The promenade's big concrete slabs, three across between the 150 joints,
# each a shade off its neighbours the way poured slabs weather. Into the
# world batch: no draw call of their own.
static func _slabs(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	var ftop: float = m.GATE_Y - 30.0
	var lo := maxf(ftop, floorf(vt / SLAB_ROW) * SLAB_ROW)
	var hi := minf(m.START_Y + 210.0, vb)
	var w := (SLAB_X1 - SLAB_X0) / 3.0
	var y := lo
	while y < hi:
		var row := floorf(y / SLAB_ROW)
		var y0 := maxf(y + 1.0, ftop)
		var y1 := minf(y + SLAB_ROW - 1.0, hi)
		if y1 > y0 + 2.0:
			for col in range(3):
				var h := _hash(row * 3.0 + float(col), 4.7)
				var r := Rect2(SLAB_X0 + w * float(col) + 1.0, y0, w - 2.0, y1 - y0)
				var tone := SLAB_COL.darkened(0.05 * h) if h < 0.5 else SLAB_COL.lightened(0.04 * (h - 0.5))
				wc.draw_rect(r, tone)
				wc.draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), tone.lightened(0.07))
		y += SLAB_ROW
	for col in range(1, 3):
		var x := SLAB_X0 + w * float(col)
		wc.draw_line(Vector2(x, maxf(lo, vt - 10.0)), Vector2(x, hi), SLAB_JOINT, 2.0)


# A white bicycle and an arrow painted in each lane of the bike path, up one
# side and down the other, so it reads as a carril bici and not more pavement.
static func _bike_stencils(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	var y := floorf((vt - 40.0) / BIKE_STENCIL_STEP) * BIKE_STENCIL_STEP
	while y < vb + 40.0:
		if y > m.GATE_Y + 60.0 and y < m.START_Y - 40.0:
			_bike_stencil(wc, Vector2(550.0, y), -1.0)
			_bike_stencil(wc, Vector2(510.0, y + BIKE_STENCIL_STEP * 0.5), 1.0)
		y += BIKE_STENCIL_STEP


static func _bike_stencil(b: ShapeBatch, c: Vector2, dir: float) -> void:
	var col := Color(0.97, 0.96, 0.93, 0.7)
	for wy: float in [-8.0, 8.0]:
		var wc := c + Vector2(0.0, wy * dir)
		for k in range(10):
			var a0 := TAU * float(k) / 10.0
			var a1 := TAU * float(k + 1) / 10.0
			b.line(wc + Vector2(cos(a0), sin(a0)) * 5.0, wc + Vector2(cos(a1), sin(a1)) * 5.0, col, 1.6)
	# side on, painted along the lane: rear hub, crank, saddle, head, fork
	var rear := c + Vector2(0.0, 8.0 * dir)
	var crank := c + Vector2(0.0, 1.0 * dir)
	var seat := c + Vector2(-7.0, 3.5 * dir)
	var head := c + Vector2(-7.0, -5.0 * dir)
	for seg: Array in [[rear, crank], [rear, seat], [crank, seat], [seat, head], [crank, head], [head, c + Vector2(0.0, -8.0 * dir)]]:
		b.line(seg[0], seg[1], col, 2.0)
	b.line(seat + Vector2(-1.5, 2.0 * dir), seat + Vector2(-1.5, -2.0 * dir), col, 2.4)
	b.line(head, head + Vector2(-2.5, 2.0 * dir), col, 2.0)
	var ah := c + Vector2(0.0, -26.0 * dir)
	b.line(c + Vector2(0.0, -16.0 * dir), ah, col, 2.4)
	b.polygon(PackedVector2Array([ah + Vector2(-5.0, 2.0 * dir), ah + Vector2(0.0, -6.0 * dir), ah + Vector2(5.0, 2.0 * dir)]), col)


# no edge layer: the cross-section below runs out past the building line
static func draw_edge_layer(_m: Node2D, _c: Object, _vt: float, _vb: float) -> void:
	pass


# Scalloped shoreline bands along the walk so deep sea, shallow turquoise water,
# wet sand, damp swash and dry sand blend organically instead of meeting on
# three straight vertical ruler lines.
static func _shore_seams(m: Node2D, b: ShapeBatch, ftop: float, bottom: float, vt: float, vb: float) -> void:
	const STEP := 24.0
	var y0 := maxf(ftop, floorf((vt - 48.0) / STEP) * STEP)
	var y1 := minf(bottom, ceilf((vb + 48.0) / STEP) * STEP)
	if y1 <= y0:
		return
	var sx0: float = m.BEACH_GATE_SHORE_X - m.BEACH_SHALLOW_W
	var sx2: float = m.BEACH_GATE_SHORE_X + m.BEACH_WET_W
	var mid_sea: Color = m.BEACH_SEA_DEEP.lerp(m.BEACH_SEA_SHALLOW, 0.52)
	var damp_sand: Color = m.BEACH_WET.lerp(m.BEACH_SAND, 0.54)
	var y := y0
	while y < y1:
		var yn := minf(y + STEP, y1)
		# 1. Deep-to-shallow reef transition at x ≈ 110
		var d0 := sin(y * 0.019 + 0.7) * 6.5 + sin(y * 0.047) * 3.0
		var d1 := sin(yn * 0.019 + 0.7) * 6.5 + sin(yn * 0.047) * 3.0
		b.polygon(PackedVector2Array([
			Vector2(sx0 - 10.0, y), Vector2(sx0 + d0, y),
			Vector2(sx0 + d1, yn), Vector2(sx0 - 10.0, yn),
		]), m.BEACH_SEA_DEEP)
		b.polygon(PackedVector2Array([
			Vector2(sx0 + d0 - 6.0, y), Vector2(sx0 + d0 + 7.0, y),
			Vector2(sx0 + d1 + 7.0, yn), Vector2(sx0 + d1 - 6.0, yn),
		]), mid_sea)
		# 2. the shallow-to-wet-sand waterline moves (_waterline)
		# 3. Wet-sand-to-dry-sand swash margin at x ≈ 264
		var t0 := sin(y * 0.041) * 3.4 + sin(y * 0.017 + 1.4) * 2.4
		var t1 := sin(yn * 0.041) * 3.4 + sin(yn * 0.017 + 1.4) * 2.4
		b.polygon(PackedVector2Array([
			Vector2(sx2 - 6.0, y), Vector2(sx2 + t0, y),
			Vector2(sx2 + t1, yn), Vector2(sx2 - 6.0, yn),
		]), m.BEACH_WET)
		b.polygon(PackedVector2Array([
			Vector2(sx2 + t0, y), Vector2(sx2 + 7.0, y),
			Vector2(sx2 + 7.0, yn), Vector2(sx2 + t1, yn),
		]), m.BEACH_SAND)
		b.polygon(PackedVector2Array([
			Vector2(sx2 + t0 - 2.5, y), Vector2(sx2 + t0 + 4.5, y),
			Vector2(sx2 + t1 + 4.5, yn), Vector2(sx2 + t1 - 2.5, yn),
		]), damp_sand)
		y = yn


# Dressed kerbs, timber border beams, drainage channels and ashlar divider courses
# along the longitudinal promenade seams (x = 380, 490, 570, 980).
static func _promenade_kerbs(m: Node2D, b: ShapeBatch, ftop: float, bottom: float, vt: float, vb: float) -> void:
	var y0 := maxf(ftop, vt - 40.0)
	var y1 := minf(m.START_Y + 210.0, minf(bottom, vb + 40.0))
	if y1 <= y0:
		return
	# 1. x = 380: boardwalk seaward fascia board & drop shadow on the sand
	b.rect(Rect2(375.0, y0, 5.0, y1 - y0), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.16))
	b.rect(Rect2(380.0, y0, 4.5, y1 - y0), Color(0.36, 0.20, 0.15))
	b.line(Vector2(384.5, y0), Vector2(384.5, y1), Color(0.56, 0.36, 0.28), 1.2)
	# 2. x = 490: boardwalk landward timber beam + granite bike-path kerb
	b.rect(Rect2(486.0, y0, 4.0, y1 - y0), Color(0.36, 0.20, 0.15))
	b.rect(Rect2(490.0, y0, 5.5, y1 - y0), Color(0.72, 0.69, 0.63))
	b.line(Vector2(490.0, y0), Vector2(490.0, y1), Color(0.46, 0.43, 0.38), 1.4)
	b.line(Vector2(495.5, y0), Vector2(495.5, y1), Color(0.62, 0.59, 0.53), 1.2)
	b.line(Vector2(498.5, y0), Vector2(498.5, y1), Color(0.97, 0.96, 0.93, 0.55), 1.8)
	# 3. x = 570: bike-path eastern stripe + stone gutter channel against the slabs
	b.line(Vector2(562.0, y0), Vector2(562.0, y1), Color(0.97, 0.96, 0.93, 0.55), 1.8)
	b.rect(Rect2(565.5, y0, 6.0, y1 - y0), Color(0.71, 0.68, 0.62))
	b.line(Vector2(565.5, y0), Vector2(565.5, y1), Color(0.58, 0.55, 0.49), 1.2)
	b.line(Vector2(571.5, y0), Vector2(571.5, y1), Color(0.52, 0.49, 0.44), 1.4)
	# 4. x = 980: dressed granite border course between the poured slabs and flower panots
	b.rect(Rect2(976.0, y0, 7.5, y1 - y0), Color(0.70, 0.66, 0.59))
	b.line(Vector2(976.0, y0), Vector2(976.0, y1), Color(0.54, 0.51, 0.45), 1.4)
	b.line(Vector2(983.5, y0), Vector2(983.5, y1), Color(0.58, 0.54, 0.48), 1.4)
	var ky := floorf(y0 / 50.0) * 50.0
	while ky < y1:
		if ky >= y0:
			b.line(Vector2(490.0, ky), Vector2(495.5, ky), Color(0.54, 0.51, 0.45), 1.1)
			b.line(Vector2(565.5, ky), Vector2(571.5, ky), Color(0.54, 0.51, 0.45), 1.1)
			b.line(Vector2(976.0, ky), Vector2(983.5, ky), Color(0.54, 0.51, 0.45), 1.2)
		ky += 50.0


# South end at Estació de Badalona (y ≈ 318..354): closes off the sea and beach
# with a coastal granite retaining seawall & riprap toe in front of the station
# wall, and lays a stone forecourt threshold across the boardwalk, bike path,
# promenade slabs and panot strip so the station bike rack and concourse sit on
# a continuous paved apron.
static func _station_south_edge(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	var wall_y: float = float(m.HOME_Y) + 34.0
	if vb < wall_y - 56.0 or vt > wall_y + 40.0:
		return
	var b := ShapeBatch.new()
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.24)
	# 1. Seaward coastal granite retaining wall & breakwater (x = -400..380)
	var sw_top := wall_y - 28.0
	b.rect(Rect2(-400.0, sw_top - 8.0, 780.0, 8.0), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18))
	# Banked dry sand & driftwood drift against the seawall toe (x = 240..380)
	b.polygon(PackedVector2Array([
		Vector2(236.0, sw_top), Vector2(380.0, sw_top - 14.0),
		Vector2(380.0, sw_top + 2.0), Vector2(236.0, sw_top + 2.0),
	]), Color(m.BEACH_SAND.r, m.BEACH_SAND.g, m.BEACH_SAND.b, 0.85))
	# Riprap quarry stones along the seaward foot of the retaining wall
	_rock_run(b, Vector2(-180.0, sw_top - 3.0), Vector2(256.0, sw_top - 3.0), 10.5, ESPIGO_SHADOW, 41)
	# Dressed granite seawall coping & parapet (x = -400..380, y = sw_top..wall_y + 2)
	b.rect(Rect2(-400.0, sw_top, 784.0, wall_y - sw_top + 2.0), Color(0.66, 0.63, 0.58))
	b.rect(Rect2(-400.0, sw_top + 3.0, 784.0, wall_y - sw_top - 4.0), Color(0.75, 0.72, 0.66))
	b.line(Vector2(-400.0, sw_top), Vector2(384.0, sw_top), Color(0.46, 0.43, 0.38), 2.0)
	b.line(Vector2(-400.0, sw_top + 3.0), Vector2(384.0, sw_top + 3.0), Color(0.84, 0.81, 0.75), 1.5)
	var gx := -360.0
	while gx < 380.0:
		b.line(Vector2(gx, sw_top), Vector2(gx, wall_y), Color(0.56, 0.53, 0.48), 1.3)
		gx += 44.0
	# Coastal steel promenade railing along the seawall top
	b.line(Vector2(-380.0, sw_top + 7.0), Vector2(376.0, sw_top + 7.0), PIER_STEEL_DARK, 2.2)
	var px := -360.0
	while px <= 376.0:
		b.rect(Rect2(px - 2.0, sw_top + 5.0, 4.0, 4.0), Color(0.32, 0.34, 0.38))
		px += 36.0
	# 2. Timber boardwalk south header & stone station forecourt apron (x = 380..1194)
	var ap_top := wall_y - 36.0
	# End beam closing the timber boardwalk at y = ap_top
	b.rect(Rect2(380.0, ap_top - 6.0, 110.0, 6.0), Color(0.32, 0.18, 0.14))
	b.line(Vector2(380.0, ap_top - 6.0), Vector2(490.0, ap_top - 6.0), Color(0.56, 0.36, 0.28), 1.4)
	# Station forecourt ashlar stone apron across boardwalk, bike lane, slabs & panots
	b.rect(Rect2(380.0, ap_top, 814.0, wall_y - ap_top + 2.0), Color(0.76, 0.73, 0.67))
	# Soldier-course granite kerb along the north edge of the station forecourt (y = ap_top..ap_top + 10)
	b.rect(Rect2(380.0, ap_top, 814.0, 10.0), Color(0.68, 0.65, 0.58))
	b.line(Vector2(380.0, ap_top), Vector2(1194.0, ap_top), Color(0.50, 0.47, 0.42), 1.8)
	b.line(Vector2(380.0, ap_top + 10.0), Vector2(1194.0, ap_top + 10.0), Color(0.56, 0.53, 0.47), 1.4)
	var sx := 380.0
	var sk := 0
	while sx < 1190.0:
		var sw := minf(24.0, 1194.0 - sx)
		if sk % 2 == 0:
			b.rect(Rect2(sx + 1.0, ap_top + 1.5, sw - 2.0, 7.0), Color(0.73, 0.70, 0.63))
		b.line(Vector2(sx, ap_top), Vector2(sx, ap_top + 10.0), Color(0.54, 0.51, 0.45), 1.2)
		if sk % 2 == 0:
			b.line(Vector2(sx, ap_top + 10.0), Vector2(sx, wall_y), Color(0.68, 0.65, 0.59), 1.2)
		sx += 24.0
		sk += 1
	b.line(Vector2(380.0, ap_top + 23.0), Vector2(1194.0, ap_top + 23.0), Color(0.68, 0.65, 0.59), 1.2)
	b.rect(Rect2(380.0, wall_y - 4.0, 814.0, 4.0), sh)
	b.flush(wc)


# the ground from the sea to the blocks, in place of main's lawn and walkway
static func draw_cross_section(m: Node2D, wc: ShapeBatch, _top: float, bottom: float, ctop: float, vt: float, vb: float) -> void:
	# where the dog beach's own ground stops: the land starts there, so its
	# edge meets the beach's rather than lying 10 px over it. The sea starts at
	# ctop, under the espigo, and so do the blocks, past the beach's side
	var ftop: float = m.GATE_Y - 30.0
	# Passeig Maritim, west to east: sea, sand, boardwalk, bike
	# path, pavement, cafe strip, buildings
	# The sea, and it is a Mediterranean one: turquoise, not the grey-blue
	# it was. A shallower band nearer the shore, because that is where the
	# colour actually comes from - sand under clear water.
	wc.draw_rect(Rect2(-400, ctop, 630, bottom - ctop), m.BEACH_SEA_DEEP)
	wc.draw_rect(Rect2(m.BEACH_GATE_SHORE_X - m.BEACH_SHALLOW_W, ctop, m.BEACH_SHALLOW_W, bottom - ctop), m.BEACH_SEA_SHALLOW)
	wc.draw_rect(Rect2(230, ftop, 150, bottom - ftop), m.BEACH_SAND)
	# the wet sand at the waterline and the foam on it: the dog beach's
	# shore has both, so here they carry its shore on down the walk
	wc.draw_rect(Rect2(m.BEACH_GATE_SHORE_X, ftop, m.BEACH_WET_W, bottom - ftop), m.BEACH_WET)
	var foam := ShapeBatch.new()
	_shore_seams(m, foam, ftop, bottom, vt, vb)
	# tide drift line: cockle shells (petxines), sea pebbles (codols), posidonia along waterline
	var tdy := maxf(ftop, vt - fmod(vt, 32.0) - 32.0)
	while tdy < minf(bottom, vb + 32.0):
		var tdx: float = m.BEACH_GATE_SHORE_X + m.BEACH_WET_W + sin(tdy * 0.041) * 3.0
		var pk := absi(int(tdy * 0.13)) % 4
		if pk == 0:
			# smooth rounded sea pebble
			foam.circle(Vector2(tdx + 1.5, tdy) + Shade.light * 1.2, 2.2, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18))
			foam.circle(Vector2(tdx + 1.5, tdy), 2.0, Color(0.50, 0.48, 0.44))
			foam.circle(Vector2(tdx + 0.8, tdy - 0.6), 1.0, Color(0.68, 0.66, 0.62))
		elif pk == 1:
			# Mediterranean cockle / tellin shell (petxina)
			foam.polygon(PackedVector2Array([
				Vector2(tdx + 2.0, tdy - 1.5), Vector2(tdx + 5.0, tdy),
				Vector2(tdx + 2.0, tdy + 1.5)
			]), Color(0.96, 0.93, 0.88))
		elif pk == 2:
			# smaller pinkish wedge shell
			foam.circle(Vector2(tdx - 1.0, tdy), 1.6, Color(0.95, 0.84, 0.80))
		else:
			# tiny posidonia sea kelp fleck
			foam.line(Vector2(tdx, tdy), Vector2(tdx + 3.0, tdy + 2.0), Color(0.28, 0.32, 0.20), 1.2)
		tdy += 32.0
	foam.flush(wc)
	# the espigo's rocks again, over the walk's own sea: this ground starts
	# under the dog beach's (ctop) so no gap shows, and without them the sea's
	# straight top edge cut across the breakwater
	m._draw_espigo(wc)
	_promenade(m, bottom, ctop, vt, vb)
	_works(m, vt, vb)
	_promenade_sand(m, vt, vb)
	_landmarks(m, vt, vb)
	_station_south_edge(m, wc, vt, vb)


# What moves on that ground, over the picture of it: the sea's lines, the
# waterline and its foam, and the volleyball.
static func draw_moving_ground(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	var b := ShapeBatch.new()
	_sea_moving(m, b, vt, vb, true)
	b.flush(wc)
	_rocks_again(m, wc, vt, vb)
	if _drawn_window(LevelBuild.BEACH_COURT, vt, vb):
		_volley_players(m)
	_station_foot_again(m, wc, vt, vb)


# The sea's lines and the foam along the sand, here and on Llevant.
static func _sea_moving(m: Node2D, b: ShapeBatch, vt: float, vb: float, waterline: bool) -> void:
	var ftop: float = m.GATE_Y - 30.0
	var bottom: float = m.START_Y + 560.0
	var wt := AnimClock.msec() / 1000.0
	var fy: float = m.GATE_Y - 760.0
	fy += maxf(0.0, ceilf((vt - fy) / 150.0)) * 150.0
	while fy < minf(bottom, vb):
		if fy > vt:
			b.line(Vector2(72.0 + sin(fy * 0.011 + wt * 1.5) * 9.0, fy), Vector2(84.0 + sin(fy * 0.013 + wt * 1.5) * 9.0, fy + 70.0), Color(1, 1, 1, 0.25), 3.0)
		fy += 150.0
	if waterline:
		_waterline(m, b, ftop, bottom, vt, vb, wt)
	var fmy := maxf(ftop, vt - fmod(vt, 52.0) - 52.0)
	while fmy < minf(bottom, vb + 52.0):
		var fmx: float = m.BEACH_GATE_SHORE_X + 4.0 + sin(fmy * 0.02 + wt * 1.4) * 4.0
		var fml := 30.0 + 14.0 * (0.5 + 0.5 * sin(fmy * 0.037))
		b.line(Vector2(fmx, fmy), Vector2(fmx - 2.0, fmy + fml), Color(1, 1, 1, 0.26), 3.0)
		fmy += 52.0


# the shallow water against the wet sand, washing in and out by a few pixels
static func _waterline(m: Node2D, b: ShapeBatch, ftop: float, bottom: float, vt: float, vb: float, wt: float) -> void:
	const STEP := 24.0
	var y := maxf(ftop, floorf((vt - 48.0) / STEP) * STEP)
	var y1 := minf(bottom, ceilf((vb + 48.0) / STEP) * STEP)
	var sx1: float = m.BEACH_GATE_SHORE_X
	while y < y1:
		var yn := minf(y + STEP, y1)
		var w0 := sin(y * 0.024 + wt * 1.1) * 3.2 + sin(y * 0.053) * 1.8
		var w1 := sin(yn * 0.024 + wt * 1.1) * 3.2 + sin(yn * 0.053) * 1.8
		b.polygon(PackedVector2Array([
			Vector2(sx1 - 6.0, y), Vector2(sx1 + w0, y),
			Vector2(sx1 + w1, yn), Vector2(sx1 - 6.0, yn),
		]), m.BEACH_SEA_SHALLOW)
		b.polygon(PackedVector2Array([
			Vector2(sx1 + w0, y), Vector2(sx1 + 6.0, y),
			Vector2(sx1 + 6.0, yn), Vector2(sx1 + w1, yn),
		]), m.BEACH_WET)
		b.line(Vector2(sx1 + w0 + 1.2, y), Vector2(sx1 + w1 + 1.2, yn),
			Color(0.96, 0.99, 1.0, 0.32 + 0.12 * sin(y * 0.03 + wt * 1.6)), 2.6)
		y = yn


# The espigó's rocks once more, over the foam that runs under them.
static func _rocks_again(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	if m.GATE_Y - 30.0 > vt - 60.0 and m.GATE_Y - 30.0 < vb + 60.0:
		m._draw_espigo(wc)


# and the sea wall at the foot of the walk, where the water stops
static func _station_foot_again(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	_station_south_edge(m, wc, vt, vb)


# the deck, the bike path, the pavement, the cafe strip and the blocks' roofs
static func _promenade(m: Node2D, bottom: float, ctop: float, vt: float, vb: float) -> void:
	var wc: ShapeBatch = m._wc
	var ftop: float = m.GATE_Y - 30.0
	# THE TIMBER DECK, nearest the sand. Planks laid across the walk with
	# alternating tones, fastener bolt pairs, and access ramps out to the sand.
	# It stops where the dog beach's sand starts, on an end board, rather than
	# running a plain stub of timber under the beach's palm.
	var deck_top := ftop
	wc.draw_rect(Rect2(380, deck_top, 110, bottom - deck_top), Color(0.46, 0.26, 0.21))
	var bdeck := ShapeBatch.new()
	var py := minf(m.START_Y + 210.0, vb + 22.0 - fmod(vb, 22.0))
	while py - 20.0 >= deck_top and py > vt - 22.0:
		if py < vb and py > vt:
			# plank fill tone variation
			var pcol: Color = [Color(0.46, 0.26, 0.21), Color(0.43, 0.24, 0.19), Color(0.48, 0.28, 0.23)][absi(int(py / 22.0)) % 3]
			bdeck.rect(Rect2(380.0, py - 20.0, 110.0, 20.0), pcol)
			# plank ends, running across the walk the way decking is laid
			bdeck.line(Vector2(380, py), Vector2(490, py), Color(0.32, 0.18, 0.14), 2.0)
			# countersunk bolt pairs near plank edges
			bdeck.circle(Vector2(385.0, py - 5.0), 1.0, Color(0.24, 0.12, 0.08))
			bdeck.circle(Vector2(385.0, py - 15.0), 1.0, Color(0.24, 0.12, 0.08))
			bdeck.circle(Vector2(485.0, py - 5.0), 1.0, Color(0.24, 0.12, 0.08))
			bdeck.circle(Vector2(485.0, py - 15.0), 1.0, Color(0.24, 0.12, 0.08))
		py -= 22.0
	if deck_top > vt - 10.0 and deck_top < vb:
		bdeck.rect(Rect2(380.0, deck_top, 110.0, 5.0), Color(0.32, 0.18, 0.14))
		bdeck.line(Vector2(380.0, deck_top + 5.5), Vector2(490.0, deck_top + 5.5), Color(0.58, 0.38, 0.30), 1.0)
	bdeck.flush(wc)
	# the pale concrete path, with the dashed line down the middle of it
	wc.draw_rect(Rect2(490, ftop, 80, bottom - ftop), Color(0.82, 0.79, 0.73))
	var ddy := minf(m.START_Y + 210.0, vb + 64.0 - fmod(vb, 64.0))
	while ddy > m.GATE_Y and ddy > vt - 64.0:
		if ddy < vb and ddy > vt:
			wc.draw_line(Vector2(530, ddy), Vector2(530, ddy - 26.0), Color(0.97, 0.96, 0.93, 0.8), 3.0)
		ddy -= 64.0
	_bike_stencils(m, wc, vt, vb)
	wc.draw_rect(Rect2(570, ftop, 410, bottom - ftop), Color(0.79, 0.76, 0.7))
	_slabs(m, wc, vt, vb)
	var sy := minf(m.START_Y + 210.0, vb + 150.0 - fmod(vb, 150.0))
	while sy > m.GATE_Y and sy > vt - 150.0:
		if sy < vb and sy > vt:
			wc.draw_line(Vector2(570, sy), Vector2(980, sy), Color(0.71, 0.68, 0.62), 2.0)
		sy -= 150.0
	wc.draw_rect(Rect2(980, ftop, 210, bottom - ftop), Color(0.76, 0.72, 0.65))
	# the town's own pavement along the blocks: flower panots
	Panot.flor(wc, 982.0, 1190.0, maxf(ftop, vt - Panot.FLOR), minf(bottom, vb + Panot.FLOR))
	# The building strip was at x>=1180, and the camera never sees past
	# x=1140 (zoom 1.28 on a fixed x=640) - so the whole landward side of
	# this walk was being drawn where nobody could look at it. Brought
	# inside the frame. A sideways phone sees further, and what it saw was
	# one flat grey (#151): the blocks' roofs now, from the building line
	# at the east wall, with the cafe strip running up to it.
	wc.draw_rect(Rect2(1190, ctop, 510, bottom - ctop), Color(0.35, 0.33, 0.31))
	var bkerb := ShapeBatch.new()
	_promenade_kerbs(m, bkerb, ftop, bottom, vt, vb)
	bkerb.flush(wc)
	_roofs(m, vt, vb)


# what lies on it: the palms' pits, the blown sand and the towels
static func _promenade_sand(m: Node2D, vt: float, vb: float) -> void:
	var wc: ShapeBatch = m._wc
	# SQUARE CUT-OUTS in the paving, one under each palm. The promenade's
	# trees are not planted in a verge, they are set into the concrete in
	# orderly openings with a kerb round them, and that grid of squares
	# down the walk is a good part of what the place looks like.
	for ps: Vector2 in m.palm_spots:
		if ps.y < vt - 60.0 or ps.y > vb + 60.0:
			continue
		var cut := Rect2(ps.x - 27.0, ps.y - 27.0, 54.0, 54.0)
		# the dark rim as a filled rect under the kerb: an outline would flush the batch
		wc.draw_rect(cut, Color(0.43, 0.40, 0.35))
		wc.draw_rect(cut.grow(-2.0), Color(0.62, 0.58, 0.50))
		wc.draw_rect(cut.grow(-5.0), Color(0.40, 0.34, 0.26))  # the soil in it
	_sand_creep(m, wc, vt, vb)
	for t in m.tufts:
		if t.y > vt and t.y < vb and t.x > 110.0 and (t.x < 330.0 or t.x > 1000.0) and t.x < 1170.0:
			wc.draw_circle(t, 4.0, Color(0.78, 0.7, 0.54))
	for ti in range(m.towels.size()):
		if (m.towels[ti].rect as Rect2).end.y > vt - 40.0 and (m.towels[ti].rect as Rect2).position.y < vb + 40.0:
			_towel(m, m.towels[ti], ti)


# The sand's parasols. Furled (dawn, the walk's own sky, and night) each is a
# closed canopy wrapped round its pole and tied, standing in a little mound
# of sand, not a bare stick.
static func draw_parasol(m: Node2D, b: ShapeBatch, p: Vector2, i: int, up: bool) -> void:
	var col: Color = m.PARASOL_COLS[i % 3]
	if up:
		m._parasol_canopy(b, p, col, float(i))
		return
	var foot := p + Vector2(-3.0, 24.0)
	var tip := p + Vector2(3.0, -28.0)
	var d := (tip - foot).normalized()
	var n := Vector2(-d.y, d.x)
	var span := foot.distance_to(tip)
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	b.line(foot + Shade.light * 3.0, tip + Shade.light * 9.0, sh, 6.0)
	b.circle(foot, 6.0, m.BEACH_SAND.darkened(0.10))
	b.circle(foot + Vector2(-1.0, -1.0), 4.0, m.BEACH_SAND.lightened(0.06))
	b.line(foot, tip, Color(0.62, 0.60, 0.56), 2.4)
	# the furled canopy: fattest a third of the way up, tapering to the tip
	var pts := PackedVector2Array()
	for k in range(13):
		var side := 1.0 if k < 7 else -0.8
		var u := float(k if k < 7 else 12 - k) / 6.0
		var w := 5.0 * (0.6 + 0.4 * u / 0.3 if u < 0.3 else 1.0 - 0.85 * (u - 0.3) / 0.7)
		pts.append(foot + d * span * (0.22 + 0.74 * u) + n * w * side)
	b.polygon(pts, col.darkened(0.12))
	b.line(foot + d * span * 0.26 + n * 1.6, foot + d * span * 0.9 + n * 0.4, col.lightened(0.22), 1.6)
	b.line(foot + d * span * 0.52 - n * 4.6, foot + d * span * 0.52 + n * 5.4, Color(0.95, 0.93, 0.88), 1.6)
	b.circle(tip, 1.8, Color(0.40, 0.38, 0.35))


# the cabin of the promenade's lifeguard tower stands over everyone
static func draw_overhead(m: Node2D, c: CanvasItem) -> void:
	m._draw_lifeguard_tower(c, LevelBuild.BEACH_TOWER, false, true)


# A two-course staggered run of tipped quarry stone from `a` to `z`, for the
# espigó breakwater and the south seawall riprap.
static func _rock_run(b: ShapeBatch, a: Vector2, z: Vector2, r: float, shadow: Color, salt: int) -> void:
	var along := (z - a).normalized()
	var across := along.orthogonal()
	var n := int(a.distance_to(z) / (r * 1.25))
	for k in range(n + 1):
		for course in range(2):
			var h := fmod(absf(sin(float(k * 2 + course) * 12.9898 + float(salt) * 0.123) * 43758.5453), 1.0)
			var at := a.lerp(z, float(k) / float(maxi(1, n))) + along * (r * 0.6 * float(course)) \
				+ across * (r * (0.5 if course == 0 else -0.45) + (h - 0.5) * r * 0.5)
			var col: Color = ROCK_COLS[int(h * 97.0) % ROCK_COLS.size()]
			Stones.lit_stone(b, at, r * (0.7 + h * 0.6), col, shadow, h)


# The espigó breakwater across the water at the gate line, rooted into the wet
# and dry sand with banked sand around its landward stones.
static func draw_espigo(m: Node2D, c: Object) -> void:
	var b := ShapeBatch.new()
	var fy: float = m.GATE_Y - 30.0
	var sx: float = m.BEACH_GATE_SHORE_X
	# Banked sand drift & swash foam around the landward root of the breakwater
	_ellipse(b, Vector2(sx + 20.0, fy), 28.0, 18.0, 0.0, Color(m.BEACH_WET.r, m.BEACH_WET.g, m.BEACH_WET.b, 0.65))
	_ellipse(b, Vector2(sx + 32.0, fy), 22.0, 14.0, 0.0, Color(m.BEACH_SAND.r, m.BEACH_SAND.g, m.BEACH_SAND.b, 0.85))
	_rock_run(b, Vector2(m.FREEDOM_WALL_W - 10.0, fy), Vector2(sx + 24.0, fy), 15.0, ESPIGO_SHADOW, 17)
	b.flush(c)


# THE THRESHOLD AT THE GATE (y = GATE_Y - 30 = -5030): joins the boardwalk
# (380..490), bike lane (490..570), concrete promenade slabs (570..980) and
# flower panot cafe strip (980..1190) into the Hotel L'Onada limestone plaza
# (452..1190), with a stepped timber beachhead bastion around the northernmost
# seaward palm at (462, -5000).
static func draw_threshold(m: Node2D, b: ShapeBatch) -> void:
	var fy: float = m.GATE_Y - 30.0
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.22)
	# 1. Seaward timber beachhead landing & steps (x = 380..490, y = fy - 24..fy + 16)
	# Frames the northernmost seaward palm pit (x = 435..489, y = -5027..-4973) and
	# steps down from the boardwalk to the dry sand where the plaza seawall insets to x = 452.
	var step_poly := PackedVector2Array([
		Vector2(380.0, fy + 6.0), Vector2(416.0, fy - 20.0),
		Vector2(490.0, fy - 20.0), Vector2(490.0, fy + 6.0),
	])
	b.polygon(PackedVector2Array([
		Vector2(376.0, fy + 8.0), Vector2(414.0, fy - 22.0),
		Vector2(490.0, fy - 22.0), Vector2(490.0, fy + 8.0),
	]), sh)
	b.polygon(step_poly, Color(0.46, 0.26, 0.21))
	# Three timber steps angling from the boardwalk corner (380, fy) up into the plaza coping (452, fy - 20)
	for st in range(3):
		var t := float(st) / 3.0
		var x_l := lerpf(382.0, 424.0, t)
		var y_t := lerpf(fy + 2.0, fy - 18.0, t)
		b.line(Vector2(x_l, y_t), Vector2(488.0, y_t), Color(0.32, 0.18, 0.14), 2.0)
		b.line(Vector2(x_l + 1.0, y_t + 1.5), Vector2(488.0, y_t + 1.5), Color(0.58, 0.38, 0.30), 1.0)
	b.line(Vector2(380.0, fy + 6.0), Vector2(416.0, fy - 20.0), Color(0.34, 0.19, 0.14), 3.0)
	b.line(Vector2(416.0, fy - 20.0), Vector2(452.0, fy - 20.0), Color(0.34, 0.19, 0.14), 3.0)
	# Blown sand drift softening the re-entrant beach corner at (416..452, fy - 20)
	_smudge(b, Vector2(410.0, fy - 10.0), 26.0, 14.0, 13.7, Color(m.BEACH_SAND.r, m.BEACH_SAND.g, m.BEACH_SAND.b, 0.55))
	_smudge(b, Vector2(434.0, fy - 24.0), 20.0, 11.0, 29.1, Color(CREEP_COL.r, CREEP_COL.g, CREEP_COL.b, 0.38))
	# Re-draw the northernmost seaward palm's stone planter kerb cleanly over the timber bastion
	for ps: Vector2 in m.palm_spots:
		if absf(ps.y - float(m.GATE_Y)) < 45.0:
			var cut := Rect2(ps.x - 27.0, ps.y - 27.0, 54.0, 54.0)
			b.rect(cut, Color(0.43, 0.40, 0.35))
			b.rect(cut.grow(-2.0), Color(0.62, 0.58, 0.50))
			b.rect(cut.grow(-5.0), Color(0.40, 0.34, 0.26))
	# 2. Full-width dressed limestone & granite soldier course across x = 470..1192 at y = fy (-5030)
	var th := Rect2(470.0, fy - 7.0, 722.0, 14.0)
	b.rect(Rect2(th.position.x, th.end.y, th.size.x, 3.0), sh)
	b.rect(th, Color(0.66, 0.63, 0.56))
	# Red-oxide tactile cycle-lane end band where the bike lane (496..565) meets the plaza
	b.rect(Rect2(496.0, fy + 7.0, 69.0, 8.0), Color(0.74, 0.46, 0.38, 0.72))
	b.line(Vector2(496.0, fy + 15.0), Vector2(565.0, fy + 15.0), Color(0.97, 0.96, 0.93, 0.75), 2.0)
	var sx := th.position.x
	var k := 0
	while sx < th.end.x - 1.0:
		var w := minf(22.0, th.end.x - sx)
		var col := Color(0.78, 0.75, 0.68) if k % 2 == 0 else Color(0.73, 0.70, 0.63)
		b.rect(Rect2(sx + 1.0, fy - 5.5, w - 2.0, 11.0), col)
		b.rect(Rect2(sx + 1.0, fy - 5.5, w - 2.0, 2.0), col.lightened(0.08))
		sx += 22.0
		k += 1


# THE GATE INTO THE HOTEL L'ONADA PLAZA: two dressed coastal limestone piers
# aligned directly on the threshold course at y = GATE_Y - 30 (-5030), instead
# of main's generic stone sill floating 24 px south on the promenade slabs.
static func draw_gate(m: Node2D, b: ShapeBatch) -> void:
	var fy: float = m.GATE_Y - 30.0
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.25)
	var gl: float = float(m.gate_l)
	var gr: float = float(m.gate_r)
	# Flush limestone & brass threshold band across the gate mouth [gl, gr] at y = fy
	var sill := Rect2(gl, fy - 5.0, gr - gl, 10.0)
	b.rect(sill, Color(0.82, 0.79, 0.72))
	b.line(Vector2(gl, fy), Vector2(gr, fy), Color(0.68, 0.58, 0.36, 0.85), 2.2)
	var jx := gl + 35.0
	while jx < gr - 4.0:
		b.line(Vector2(jx, sill.position.y), Vector2(jx, sill.end.y), Color(0.64, 0.60, 0.54), 1.4)
		jx += 35.0
	# Dressed coastal limestone gate piers flanking the mouth on the threshold line
	for px: float in [gl - 14.0, gr + 14.0]:
		var pr := Rect2(px - 14.0, fy - 14.0, 28.0, 28.0)
		b.rect(Rect2(pr.position + Shade.light * 8.0, pr.size), sh)
		b.rect(pr, Color(0.60, 0.56, 0.49))
		b.rect(pr.grow(-3.5), Color(0.76, 0.72, 0.64))
		b.rect(pr.grow(-7.0), Color(0.86, 0.83, 0.76))
		b.circle(pr.get_center(), 4.5, Color(0.24, 0.46, 0.68))
		b.circle(pr.get_center() - Vector2(1.0, 1.0), 2.0, Color(0.66, 0.84, 0.94))


# PORT BADALONA, the letters at the end of the promenade that everybody has
# their picture taken with: sky blue, waist thick, "Port" standing on
# "Badalona" with one stem for the P and the B and one for the t and the d, on
# a long pale concrete block cast in three pieces. Seen from above and in
# front like the rest of the walk's upright things: the faces, their depth
# running down behind them, the block below.
const PORT_BLUE := Color(0.13, 0.55, 0.88)
const PORT_X := 30.0                    # x-height; a stem is 13 more
const PORT_W := 9.0                     # how thick a stroke is


# the middle of every stroke, the baseline of "Badalona" at y 0 and x from 0
static func _port_strokes() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var xh := PORT_X
	var r := xh * 0.5 - PORT_W * 0.5
	var up := -xh - 13.0
	var line2 := -xh - 11.0             # what "Port" stands on
	var bowl := func(cx: float, base: float, a0: float, a1: float, n: int) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(n + 1):
			var a := lerpf(a0, a1, float(i) / float(n))
			pts.append(Vector2(cx, base - PORT_W * 0.5 - r) + Vector2(cos(a), sin(a)) * r)
		return pts
	var stem := func(x: float, top: float, bottom: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x, top), Vector2(x, bottom)])
	# a D of a bowl off a stem: the P's and the B's two
	var dee := func(x: float, top: float, bottom: float, wide: float) -> PackedVector2Array:
		var h := (bottom - top) * 0.5
		var pts := PackedVector2Array([Vector2(x, top)])
		for i in range(11):
			var a := lerpf(-PI * 0.5, PI * 0.5, float(i) / 10.0)
			pts.append(Vector2(x + wide - h, top + h) + Vector2(cos(a), sin(a)) * h)
		pts.append(Vector2(x, bottom))
		return pts
	var hw := PORT_W * 0.5
	# the shared stem of the P and the B, foot to top
	var top := line2 - xh - 12.0
	out.append(stem.call(hw, top, 0.0))
	out.append(dee.call(hw, top + hw, line2 - 14.0, 25.0))
	out.append(dee.call(hw, -xh - 6.0 + hw, -xh * 0.5 - 2.0, 20.0))
	out.append(dee.call(hw, -xh * 0.5 - 2.0, -hw, 23.0))
	var x := 33.0
	var step := xh + 3.5
	# Badalona: a d a l o n a
	for ch: String in ["a", "d", "a", "l", "o", "n", "a"]:
		if ch == "l":
			out.append(stem.call(x + hw, up, 0.0))
			x += PORT_W + 3.5
			continue
		if ch == "n":
			out.append(stem.call(x + hw, -xh, 0.0))
			var arch: PackedVector2Array = bowl.call(x + hw + r, 0.0, -PI, 0.0, 12)
			arch.append(Vector2(x + hw + r * 2.0, 0.0))
			out.append(arch)
			x += step
			continue
		out.append(bowl.call(x + hw + r, 0.0, 0.0, TAU, 24))
		if ch == "a":
			out.append(stem.call(x + hw + r * 2.0, -xh, 0.0))
		elif ch == "d":
			# up through "Port" as its t
			var tx := x + hw + r * 2.0
			out.append(stem.call(tx, line2 - xh - 9.0, 0.0))
			out.append(PackedVector2Array([Vector2(tx - 9.0, line2 - xh + hw), Vector2(tx + 11.0, line2 - xh + hw)]))
		x += step
	# Port: the o and the r between the P and the t
	out.append(bowl.call(30.0 + hw + r, line2, 0.0, TAU, 24))
	var rx := 30.0 + step + hw
	out.append(stem.call(rx, line2 - xh, line2))
	out.append(PackedVector2Array([Vector2(rx, line2 - xh + 13.0), Vector2(rx + 4.0, line2 - xh + 7.0), Vector2(rx + 13.0, line2 - xh + hw)]))
	return out


static func port_sign(b: ShapeBatch, sh: Color) -> void:
	var r := PORT_PLINTH
	b.rect(Rect2(r.position + Shade.light * 9.0, r.size), sh)
	# the block, in three pieces: its top, then its front face
	var lip := r.size.y - 13.0
	b.rect(r, Color(0.50, 0.49, 0.47))
	b.rect(Rect2(r.position, Vector2(r.size.x, lip)), Color(0.71, 0.70, 0.67))
	for k in [1.0, 2.0]:
		var jx: float = r.position.x + r.size.x * k / 3.0
		b.line(Vector2(jx, r.position.y), Vector2(jx, r.end.y), Color(0.34, 0.33, 0.31), 1.4)
	b.line(Vector2(r.position.x, r.position.y + lip), Vector2(r.end.x, r.position.y + lip), Color(0.84, 0.83, 0.80), 1.4)
	var strokes := _port_strokes()
	var wide := 0.0
	for pl: PackedVector2Array in strokes:
		for p in pl:
			wide = maxf(wide, p.x + PORT_W * 0.5)
	var at := Vector2(r.get_center().x - wide * 0.5, r.position.y + lip - 6.0)
	# their shadow on the block, a strip rather than a coat of the letters: the
	# strokes overlap, and a see-through one would show every joint
	b.rect(Rect2(at + Vector2(4.0, 0.0), Vector2(wide + 6.0, 6.0)), Color(sh.r, sh.g, sh.b, 0.34))
	# their depth, then the face
	for i in range(5, 0, -1):
		_port_pass(b, strokes, at + Vector2(1.0, 1.1) * float(i), PORT_W, PORT_BLUE.darkened(0.46 if i > 1 else 0.3))
	_port_pass(b, strokes, at, PORT_W, PORT_BLUE)


# one coat of the letters. Every stroke is a run of quads with a disc at its
# bends, so a curve has no notch.
static func _port_pass(b: ShapeBatch, strokes: Array[PackedVector2Array], at: Vector2, w: float, col: Color) -> void:
	for pl in strokes:
		for i in range(pl.size() - 1):
			b.line(pl[i] + at, pl[i + 1] + at, col, w)
			if i > 0:
				b.circle(pl[i] + at, w * 0.5, col)


# THE HOTEL L'ONADA PLAZA (off-leash space at the top of Passeig Marítim):
# coastal limestone esplanade overlooking the sea and the port breakwater, with the
# port's blue letters on their plinth and the white terraced hotel behind.
static func draw_freedom(m: Node2D, ci: Object) -> void:
	var r: Rect2 = m._freedom_rect()
	var top: float = r.position.y
	var bot: float = r.end.y
	var sh := Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.24)
	var b := ShapeBatch.new()
	# 1. Sea, shallows, wet sand, and beach sand along the west side, sampled smoothly
	# along m.beach_shore_x(y) so the curved bay matches _draw_beach_water() with no polygon kink
	var top_y: float = top - 320.0
	var bot_y: float = float(m.GATE_Y)
	b.rect(Rect2(-400.0, top_y, 860.0, bot_y - top_y + 10.0), m.BEACH_SAND)
	const SHORE_STEP := 20.0
	var shore_pts := PackedVector2Array()
	var shallow_in := PackedVector2Array()
	var mid_in := PackedVector2Array()
	var mid_out := PackedVector2Array()
	var wet_out := PackedVector2Array()
	var damp_out := PackedVector2Array()
	var sy := top_y
	while true:
		var yy := minf(sy, bot_y)
		var wobble := sin(yy * 0.029) * 2.2 + sin(yy * 0.061 + 1.1) * 1.2
		var sx: float = m.beach_shore_x(yy) + wobble
		shore_pts.append(Vector2(sx, yy))
		shallow_in.append(Vector2(sx - m.BEACH_SHALLOW_W + sin(yy * 0.019 + 0.7) * 5.0, yy))
		mid_in.append(Vector2(sx - m.BEACH_SHALLOW_W - 6.0 + sin(yy * 0.019 + 0.7) * 5.0, yy))
		mid_out.append(Vector2(sx - m.BEACH_SHALLOW_W + 6.0 + sin(yy * 0.019 + 0.7) * 5.0, yy))
		var wx_out: float = sx + m.BEACH_WET_W + sin(yy * 0.041) * 2.5
		wet_out.append(Vector2(wx_out, yy))
		damp_out.append(Vector2(wx_out + 5.0, yy))
		if yy >= bot_y:
			break
		sy += SHORE_STEP
	# Deep sea polygon
	var deep_poly := PackedVector2Array([Vector2(-400.0, top_y)])
	deep_poly.append_array(shore_pts)
	deep_poly.append(Vector2(-400.0, bot_y))
	b.polygon(deep_poly, m.BEACH_SEA_DEEP)
	# Shallow turquoise band
	var shallow_poly := PackedVector2Array(shallow_in)
	for i in range(shore_pts.size() - 1, -1, -1):
		shallow_poly.append(shore_pts[i])
	b.polygon(shallow_poly, m.BEACH_SEA_SHALLOW)
	# Intermediate reef blend band between deep and shallow sea
	var mid_poly := PackedVector2Array(mid_in)
	for i in range(mid_out.size() - 1, -1, -1):
		mid_poly.append(mid_out[i])
	b.polygon(mid_poly, m.BEACH_SEA_DEEP.lerp(m.BEACH_SEA_SHALLOW, 0.52))
	# Damp sand transition margin
	var damp_poly := PackedVector2Array(shore_pts)
	for i in range(damp_out.size() - 1, -1, -1):
		damp_poly.append(damp_out[i])
	b.polygon(damp_poly, m.BEACH_WET.lerp(m.BEACH_SAND, 0.54))
	# Wet sand swash band
	var wet_poly := PackedVector2Array(shore_pts)
	for i in range(wet_out.size() - 1, -1, -1):
		wet_poly.append(wet_out[i])
	b.polygon(wet_poly, m.BEACH_WET)
	# Tide drift shells & pebbles along the curved bay waterline
	var tdy := top_y + 24.0
	while tdy < bot - 16.0:
		var tdx: float = m.beach_shore_x(tdy) + m.BEACH_WET_W + sin(tdy * 0.041) * 2.5
		var pk := absi(int(tdy * 0.17)) % 3
		if pk == 0:
			b.circle(Vector2(tdx + 1.5, tdy) + Shade.light * 1.2, 2.1, Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.18))
			b.circle(Vector2(tdx + 1.5, tdy), 1.9, Color(0.50, 0.48, 0.44))
		elif pk == 1:
			b.polygon(PackedVector2Array([
				Vector2(tdx + 1.5, tdy - 1.5), Vector2(tdx + 4.5, tdy),
				Vector2(tdx + 1.5, tdy + 1.5),
			]), Color(0.96, 0.93, 0.88))
		else:
			b.line(Vector2(tdx, tdy), Vector2(tdx + 3.0, tdy + 1.8), Color(0.28, 0.32, 0.20), 1.2)
		tdy += 36.0
	# Soft blown sand banked against the seaward foot of the plaza seawall (x = 436..452)
	b.rect(Rect2(438.0, top_y, 8.0, bot - top_y), Color(m.BEACH_SAND.r, m.BEACH_SAND.g, m.BEACH_SAND.b, 0.6))
	b.rect(Rect2(444.0, top_y, 8.0, bot - top_y), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.16))
	# 2. Coastal limestone esplanade paving from the seawall (x = 452) to the east wall (x = 1196)
	var plaza := Rect2(452.0, top_y, 744.0, bot - top_y)
	b.rect(plaza, Color(0.85, 0.82, 0.76))
	b.rect(Rect2(452.0, top - 160.0, 738.0, bot - (top - 160.0)), Color(0.88, 0.85, 0.79))
	# Continuous seaward stone seawall kerb & timber promenade balustrade from top_y to bot
	b.rect(Rect2(448.0, top_y, 4.0, bot - top_y), Color(0.68, 0.64, 0.58))
	b.rect(Rect2(452.0, top_y, 18.0, bot - top_y), Color(0.48, 0.28, 0.22))
	var cpy := top_y + 22.0
	while cpy < bot:
		b.line(Vector2(452.0, cpy), Vector2(470.0, cpy), Color(0.34, 0.19, 0.14), 1.5)
		cpy += 22.0
	b.line(Vector2(452.0, top_y), Vector2(452.0, bot), Color(0.36, 0.20, 0.15), 2.0)
	b.rect(Rect2(470.0, top_y, 4.0, bot - top_y), Color(0.72, 0.68, 0.62))
	b.line(Vector2(474.0, top_y), Vector2(474.0, bot), Color(0.60, 0.56, 0.50), 1.4)
	# Ashlar limestone paving grid across the entire hotel esplanade (top_y to bot)
	var gx := 500.0
	while gx < 1190.0:
		b.line(Vector2(gx, top_y), Vector2(gx, bot), Color(0.79, 0.76, 0.70), 1.4)
		gx += 60.0
	var gy := top_y + 40.0
	while gy < bot:
		b.line(Vector2(474.0, gy), Vector2(1186.0, gy), Color(0.79, 0.76, 0.70), 1.4)
		gy += 60.0
	# Northern coastal garden terrace & stone boundary parapet behind Hotel L'Onada (y = top_y..HOTEL_RECT.position.y)
	var nwall_y := HOTEL_RECT.position.y - 96.0
	b.rect(Rect2(474.0, top_y, 716.0, nwall_y - top_y), Color(0.78, 0.74, 0.67))
	b.rect(Rect2(474.0, nwall_y - 8.0, 716.0, 8.0), Color(0.66, 0.62, 0.56))
	b.line(Vector2(474.0, nwall_y), Vector2(1190.0, nwall_y), Color(0.52, 0.48, 0.42), 2.0)
	# Landscaped coastal planters along the north terrace court behind the hotel
	var pbx := 510.0
	var pbk := 0
	while pbx < 1140.0:
		var bed := Rect2(pbx, nwall_y + 18.0, 88.0, 44.0)
		b.rect(Rect2(bed.position + Shade.light * 5.0, bed.size), sh)
		b.rect(bed, Color(0.62, 0.58, 0.50))
		b.rect(bed.grow(-4.0), Color(0.38, 0.32, 0.24))
		for ti in range(2):
			var lp := Vector2(bed.position.x + 24.0 + float(ti) * 40.0, bed.get_center().y)
			b.circle(lp + Shade.light * 4.0, 14.0, sh)
			b.circle(lp, 13.5, Color(0.22, 0.40, 0.25))
			b.circle(lp - Shade.light * 3.0, 8.0, Color(0.32, 0.52, 0.32))
			b.circle(lp + Vector2(3.0, -2.0), 2.6, Color(0.94, 0.48, 0.62) if (pbk + ti) % 2 == 0 else Color(0.96, 0.92, 0.94))
		pbx += 132.0
		pbk += 1
	# Continuous eastern limestone parapet wall & coping (x = 1184..1200) meeting the walk's building line
	b.rect(Rect2(1180.0, top_y, 4.0, bot - top_y), Color(m.SHADOW_COL.r, m.SHADOW_COL.g, m.SHADOW_COL.b, 0.14))
	b.rect(Rect2(1184.0, top_y, 14.0, bot - top_y), Color(0.66, 0.62, 0.55))
	b.rect(Rect2(1186.5, top_y, 9.0, bot - top_y), Color(0.76, 0.72, 0.65))
	b.line(Vector2(1184.0, top_y), Vector2(1184.0, bot), Color(0.50, 0.46, 0.40), 1.6)
	b.line(Vector2(1198.0, top_y), Vector2(1198.0, bot), Color(0.46, 0.42, 0.37), 1.6)
	var eky := top_y + 36.0
	while eky < bot:
		b.line(Vector2(1184.0, eky), Vector2(1198.0, eky), Color(0.54, 0.50, 0.44), 1.2)
		eky += 36.0
	# Decorative nautical compass inlay in the center of the plaza
	var comp := Vector2(640.0, m.GATE_Y - 290.0)
	b.circle(comp, 44.0, Color(0.76, 0.73, 0.67))
	b.circle(comp, 38.0, Color(0.88, 0.85, 0.79))
	b.circle(comp, 14.0, Color(0.24, 0.46, 0.68, 0.55))
	# 3. Hotel L'Onada (our own name, not a real hotel's) rising behind the north edge of the plaza:
	# modern white curved ship-deck terraces, blue glass railings, and rooftop infinity pool
	var hrect := HOTEL_RECT
	b.rect(Rect2(hrect.position + Shade.light * 14.0, hrect.size), sh)
	b.rect(hrect, Color(0.95, 0.96, 0.97))
	b.rect(hrect.grow(-8.0), Color(0.89, 0.91, 0.93))
	# Stepped white ship-deck balconies with blue glass railings along the south facade
	for tier in range(3):
		var inset := float(tier) * 14.0
		var bal := Rect2(hrect.position.x + inset, hrect.end.y - 26.0 + float(tier) * 8.0, hrect.size.x - inset * 2.0, 10.0)
		b.rect(bal, Color(0.98, 0.98, 0.99))
		b.line(Vector2(bal.position.x, bal.end.y), Vector2(bal.end.x, bal.end.y), Color(0.32, 0.64, 0.84, 0.85), 2.5)
	# Rooftop turquoise infinity pool & sun loungers
	var pool := Rect2(hrect.position.x + 70.0, hrect.position.y + 34.0, 230.0, 82.0)
	b.rect(pool.grow(5.0), Color(0.58, 0.40, 0.26))
	b.rect(pool, Color(0.18, 0.68, 0.82))
	b.rect(pool.grow(-8.0), Color(0.28, 0.78, 0.90))
	for li in range(5):
		var lx := pool.end.x + 28.0 + float(li) * 34.0
		b.rect(Rect2(lx, pool.position.y + 14.0, 18.0, 32.0), Color(0.96, 0.95, 0.92))
		b.rect(Rect2(lx + 2.0, pool.position.y + 16.0, 14.0, 10.0), Color(0.22, 0.48, 0.76))
	# Hotel L'Onada rooftop sign band
	var hband := Rect2(hrect.get_center().x + 20.0, hrect.end.y - 44.0, 220.0, 20.0)
	b.rect(hband, Color(0.14, 0.28, 0.48))
	var hlay: Array = Letters.layout("HOTEL L'ONADA", hband.get_center() + Vector2(0.0, 5.0), 11.0, 196.0)
	for pl: PackedVector2Array in hlay[0]:
		for i in range(pl.size() - 1):
			b.line(pl[i], pl[i + 1], Color(0.98, 0.96, 0.90), 2.0)
	port_sign(b, sh)
	b.flush(ci)
	m._draw_espigo(ci)
	# Esplanade benches on the limestone plaza (clear of hotel building and sign)
	var bcol := Color(0.56, 0.38, 0.24)
	for bx: Vector2 in [
		Vector2(495.0, -5320.0),
		Vector2(1135.0, -5340.0),
		Vector2(530.0, m.GATE_Y - 110.0),
	]:
		m.contact_shadow(ci, bx, 22.0, 8.0, 0.20)
		ci.draw_rect(Rect2(bx.x - 22, bx.y - 5, 44, 10), bcol)
		ci.draw_line(Vector2(bx.x - 20, bx.y - 5), Vector2(bx.x - 20, bx.y + 8), bcol.darkened(0.2), 2.0)
		ci.draw_line(Vector2(bx.x + 20, bx.y - 5), Vector2(bx.x + 20, bx.y + 8), bcol.darkened(0.2), 2.0)
	m.contact_shadow(ci, m.gate_bench, 20.0, 8.0, 0.20)
	ci.draw_rect(Rect2(m.gate_bench.x - 18, m.gate_bench.y - 6, 36, 11), Color(0.54, 0.4, 0.27))
	m._freedom_sign(ci, r, m.gate_text, I18n.t("w_the_hotel_square_by_the_sea"))


# THE SEAFRONT HAS NO GRASS. Its cross-section is sea, sand, boardwalk,
# bike path, promenade, then cafe paving - so once the sea and the sand
# are ruled out, everything left is firm ground. Falling through to the
# generic verge test made the boardwalk and the cafe side read as lawn,
# which is a third of the walk handling wrongly. The sand runs to the deck,
# SAND_TO_X: it stopped 40 px short, so the strip of beach beside the deck
# handled as pavement.
const SAND_TO_X := 380.0


static func surface(m: Node2D, p: Vector2) -> int:
	if LevelBuild.beach_on_pier(p):
		return Surfaces.S.PAVEMENT
	var sand_x: float = 452.0 if p.y <= float(m.GATE_Y) else SAND_TO_X
	if p.x < sand_x:
		return Surfaces.S.SAND
	return Surfaces.S.PAVEMENT


# the sand along the beach takes prints; the promenade and hotel plaza are paved
static func takes_prints(m: Node2D, p: Vector2) -> bool:
	if LevelBuild.beach_on_pier(p):
		return false
	return m.surface_at(p) == Surfaces.S.SAND


# the seafront's bins are recycling stations
static func draw_bin(m: Node2D, c: Object, bn: Vector2) -> void:
	_recycling_station(m, c, bn)


# What stands here and stops her, that no list of `solids` had: she walked
# through it. Rect2s, and Vector3(x, y, radius) for a round thing.
static func stands(_m: Node2D) -> Array:
	var rk := Rect2(SURF_RACK_RECT.position.x + 26.0, SURF_RACK_RECT.position.y + 8.0, 60.0, 74.0)
	var cat := Vector2(SURF_RACK_RECT.position.x + 48.0, SURF_RACK_RECT.end.y - 24.0)
	var out: Array = [BUS_STOP_RECT, rk, Rect2(cat.x - 28.0, cat.y - 15.0, 56.0, 30.0),
		Vector3(LevelBuild.BEACH_TOWER.x, LevelBuild.BEACH_TOWER.y, 17.0)]
	# the climbing frame's feet: she goes under the bars
	var cr := CALISTHENICS_RECT.grow_individual(-18.0, -20.0, -18.0, -20.0)
	for x: float in [cr.position.x, cr.end.x]:
		for y: float in [cr.position.y, cr.get_center().y, cr.end.y]:
			out.append(Vector3(x, y, 5.0))
	# the restaurant's tables
	for i in range(4):
		out.append(Vector3(1014.0, RESTAURANT_RECT.position.y + 32.0 + float(i) * 58.0, 12.0))
	return out
