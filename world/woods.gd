extends RefCounted

# A wood from above, for every walk that has one beside it or round its
# clearing: crowns of several kinds and every size, in clumps with glades
# between, over a floor of leaf litter, ferns and stones. Every tree of a
# town walk is drawn from here too (`crown`, `palm`), so a street's planes, a
# park's chestnuts and the wood behind them are one hand's work: clumps of
# leaves with ragged edges, each lit from the upper left, inked round the
# whole. Each crown is built once per kind and shape and stamped after that.

const ShapeBatch := preload("res://systems/shape_batch.gd")

enum K { HOLM, PINE, ALEPPO, OAK, FIR, SNOW_FIR, OLIVE, CYPRESS, TOWN, PLANE, CHESTNUT, ORANGE, SHRUB }
const SHAPES := 4
const INK := Color(0.05, 0.09, 0.08)
const SHADOW_SIDES := 28        # a crown's shadow lies bare on the paving, where corners show

# The clumps a crown is made of: how many round the outside, how far out and
# how big (of 100), the points of leaf round each and how deep they cut, and
# its colours in the shade, in between and in the light
const LEAVES := {
	K.HOLM: [8, 60.0, 37.0, 12, 0.13, Color(0.12, 0.23, 0.14), Color(0.20, 0.36, 0.19), Color(0.38, 0.55, 0.28)],
	K.PINE: [9, 64.0, 33.0, 18, 0.30, Color(0.13, 0.27, 0.19), Color(0.22, 0.41, 0.25), Color(0.46, 0.64, 0.36)],
	K.ALEPPO: [7, 60.0, 37.0, 16, 0.28, Color(0.24, 0.35, 0.16), Color(0.38, 0.51, 0.23), Color(0.62, 0.72, 0.36)],
	K.OAK: [8, 60.0, 37.0, 11, 0.18, Color(0.40, 0.25, 0.11), Color(0.66, 0.41, 0.15), Color(0.92, 0.68, 0.28)],
	K.OLIVE: [7, 58.0, 38.0, 16, 0.24, Color(0.29, 0.35, 0.27), Color(0.45, 0.52, 0.40), Color(0.68, 0.74, 0.60)],
	K.TOWN: [8, 60.0, 38.0, 12, 0.17, Color(0.13, 0.31, 0.17), Color(0.23, 0.49, 0.24), Color(0.49, 0.71, 0.33)],
	K.PLANE: [9, 62.0, 36.0, 10, 0.22, Color(0.24, 0.38, 0.17), Color(0.40, 0.57, 0.25), Color(0.68, 0.80, 0.42)],
	K.CHESTNUT: [7, 58.0, 40.0, 12, 0.20, Color(0.10, 0.25, 0.15), Color(0.18, 0.41, 0.21), Color(0.38, 0.61, 0.29)],
	K.SHRUB: [6, 56.0, 44.0, 11, 0.20, Color(0.14, 0.28, 0.17), Color(0.25, 0.43, 0.24), Color(0.47, 0.64, 0.35)],
	K.ORANGE: [7, 58.0, 40.0, 12, 0.14, Color(0.10, 0.28, 0.15), Color(0.17, 0.43, 0.20), Color(0.38, 0.64, 0.28)],
}

# snow lying on the crowns, set by the walk from its sky (main._ready and the
# canopy layer)
static var snowy := false

# what a place's wood is made of, its floor, and what lies on it
const LOOKS := {
	"collserola": {"kinds": [K.HOLM, K.HOLM, K.PINE, K.ALEPPO, K.OAK], "floor": Color(0.20, 0.25, 0.15), "litter": Color(0.36, 0.31, 0.18), "glade": Color(0.31, 0.38, 0.21)},
	"autumn": {"kinds": [K.OAK, K.OAK, K.HOLM, K.PINE, K.ALEPPO], "floor": Color(0.25, 0.23, 0.15), "litter": Color(0.50, 0.33, 0.16), "glade": Color(0.38, 0.34, 0.20)},
	"garden": {"kinds": [K.HOLM, K.CYPRESS, K.PINE, K.HOLM], "floor": Color(0.19, 0.27, 0.16), "litter": Color(0.30, 0.33, 0.18), "glade": Color(0.34, 0.45, 0.26)},
	"river": {"kinds": [K.OAK, K.ALEPPO, K.OAK, K.OLIVE], "floor": Color(0.22, 0.29, 0.18), "litter": Color(0.34, 0.36, 0.20), "glade": Color(0.36, 0.46, 0.26)},
	"mountain": {"kinds": [K.HOLM, K.ALEPPO, K.PINE, K.HOLM], "floor": Color(0.30, 0.29, 0.22), "litter": Color(0.44, 0.39, 0.29), "glade": Color(0.50, 0.46, 0.36)},
	"dry": {"kinds": [K.PINE, K.OLIVE, K.HOLM, K.ALEPPO], "floor": Color(0.36, 0.34, 0.21), "litter": Color(0.50, 0.44, 0.27), "glade": Color(0.52, 0.48, 0.30)},
	"snow": {"kinds": [K.SNOW_FIR, K.SNOW_FIR, K.SNOW_FIR, K.FIR], "floor": Color(0.74, 0.80, 0.90), "litter": Color(0.62, 0.70, 0.84), "glade": Color(0.90, 0.94, 0.99)},
}
const WALK_LOOK := {
	"trail": "collserola", "boars": "autumn", "aigues": "collserola", "besos": "river", "horta": "garden",
	"guell": "dry", "vic": "river", "girona": "garden", "montserrat": "mountain", "molina": "snow",
}

static var _stamps := {}


static func look(lvl: String) -> String:
	return String(WALK_LOOK.get(lvl, "collserola"))


static func _h(k: int) -> float:
	var h := k * 374761393 + 668265263
	h = (h ^ (h >> 13)) * 1274126177
	return float(absi(h ^ (h >> 16)) % 100003) / 100003.0


# one crown of radius `r`; `far` for scenery nobody walks beside (a tree in a
# courtyard behind the roofs), at about a third of the triangles
static func crown(b: ShapeBatch, kind: int, p: Vector2, r: float, k: int, far := false) -> void:
	var key := kind * 10 + k % SHAPES + (1000 if snowy else 0) + (2000 if far else 0)
	var rec: ShapeBatch = _stamps.get(key)
	if rec == null:
		rec = ShapeBatch.new()
		rec.lod = true
		_build(rec, kind, k % SHAPES, far)
		_stamps[key] = rec
	# built at a hundred px, so that its discs get the corners they need
	b._points.append_array(Transform2D(0.0, Vector2(r, r) * 0.01, 0.0, p) * rec._points)
	b._colors.append_array(rec._colors)


# a low bush, onto a canvas or into a batch
static func bush(c: Object, p: Vector2, r: float, k: int) -> void:
	if c is ShapeBatch:
		crown(c, K.SHRUB, p, r, k)
		return
	var b := ShapeBatch.new()
	crown(b, K.SHRUB, p, r, k)
	b.flush(c)


# a disc of as few corners as it can be without showing them at this size
static func _disc(b: ShapeBatch, p: Vector2, r: float, c: Color, sides := 0) -> void:
	var n := sides if sides > 0 else (14 if r > 50.0 else (9 if r > 20.0 else 6))
	var pts := PackedVector2Array()
	for i in range(n):
		pts.append(p + Vector2.from_angle(TAU * (float(i) + 0.5) / float(n)) * r)
	b.polygon(pts, c)


# a clump of leaves: a dome with a ragged rim, blended from `lit` on the side
# the light falls to `dark` on the other
static func _clump(b: ShapeBatch, p: Vector2, r: float, points: int, cut: float, spin: float, lit: Color, dark: Color) -> void:
	var up := -Shade.light.normalized()
	var mid := dark.lerp(lit, 0.62)
	var n := points * 2
	var last := Vector2.ZERO
	var last_c := dark
	for i in range(n + 1):
		var d := Vector2.from_angle(TAU * float(i) / float(n) + spin)
		var q := p + d * r * (1.0 if i % 2 == 0 else 1.0 - cut)
		var c := dark.lerp(lit, clampf(0.42 + d.dot(up) * 0.52, 0.0, 1.0))
		if i > 0:
			b._points.append_array(PackedVector2Array([p + up * r * 0.24, last, q]))
			b._colors.append_array(PackedColorArray([mid, last_c, c]))
		last = q
		last_c = c


static func _clump_ink(b: ShapeBatch, p: Vector2, r: float, points: int, cut: float, spin: float) -> void:
	var pts := PackedVector2Array()
	for i in range(points * 2):
		pts.append(p + Vector2.from_angle(TAU * float(i) / float(points * 2) + spin) * (r * (1.0 if i % 2 == 0 else 1.0 - cut) + 3.6))
	b.polygon(pts, INK)


static func _build(b: ShapeBatch, kind: int, v: int, far := false) -> void:
	var up := -Shade.light.normalized()
	var s := kind * 101 + v * 17
	_disc(b, Shade.light * 34.0, 92.0, Color(0.03, 0.06, 0.05, 0.32), SHADOW_SIDES)
	match kind:
		K.FIR, K.SNOW_FIR:
			_build_fir(b, s, kind == K.SNOW_FIR)
			return
		K.CYPRESS:
			_build_cypress(b, s)
			return
	var lk: Array = LEAVES[kind]
	var n: int = lk[0]
	var out: float = lk[1]
	var cr: float = lk[2]
	var points: int = lk[3]
	var cut: float = lk[4]
	var dark: Color = lk[5]
	var mid: Color = lk[6]
	var lit: Color = lk[7]
	if kind == K.OAK:
		# turning, some of them further than others
		var warm := _h(s + 3)
		mid = mid.lerp(Color(0.56, 0.47, 0.18), warm * 0.7)
		lit = lit.lerp(Color(0.80, 0.72, 0.30), warm * 0.7)
	if far:
		points = maxi(points / 2, 6)
	var ring: Array[Vector3] = []
	for i in range(n):
		var a := TAU * (float(i) + 0.30 * (_h(s + i * 3) - 0.5)) / float(n) + _h(s) * 6.0
		ring.append(Vector3(cos(a) * out, sin(a) * out, cr * (0.88 + 0.24 * _h(s + i * 5 + 1))))
	for q: Vector3 in ring:
		_clump_ink(b, Vector2(q.x, q.y), q.z, points, cut, q.x)
	# the dark of the crown's inside, seen between the clumps
	_disc(b, Vector2.ZERO, 62.0, dark.darkened(0.35))
	# the outside, the far side first, so the lit clumps lie over the others
	ring.sort_custom(func(q: Vector3, w: Vector3) -> bool: return Vector2(q.x, q.y).dot(up) < Vector2(w.x, w.y).dot(up))
	for q: Vector3 in ring:
		var at := Vector2(q.x, q.y)
		var l := clampf(0.5 + at.dot(up) / (out * 2.2), 0.0, 1.0)
		_clump(b, at, q.z, points, cut, q.x, dark.lerp(mid, 0.30 + 0.7 * l).lerp(lit, l * l * 0.55), dark.lerp(mid, l * 0.35))
	# the ones on top, each over its own shade
	var inner := 3 if far else 6
	for i in range(inner):
		var a := TAU * float(i) / float(inner) + _h(s + 9) * 6.0
		var at := Vector2.from_angle(a) * out * (0.50 + 0.10 * _h(s + i * 7)) + up * 7.0
		var r := cr * (0.74 + 0.16 * _h(s + i * 11))
		var l := clampf(0.55 + at.dot(up) / (out * 1.5), 0.0, 1.0)
		_disc(b, at - up * 5.0, r * 0.98, Color(dark.darkened(0.45), 0.42))
		_clump(b, at, r, points, cut, a, mid.lerp(lit, 0.18 + 0.75 * l), dark.lerp(mid, 0.45 + 0.4 * l))
	var top := up * 17.0
	_disc(b, top - up * 6.0, cr * 0.84, Color(dark.darkened(0.45), 0.42))
	_clump(b, top, cr * 0.86, points, cut, _h(s + 4) * 6.0, lit.lightened(0.06), mid)
	# single leaves catching the light, and dark gaps between
	for i in range(0 if far else 12):
		var at := Vector2.from_angle(float(i) * 2.4 + _h(s + 6) * 6.0) * (16.0 + 5.6 * float(i))
		var d := Vector2.from_angle(float(i) * 1.9 + _h(s + i))
		var bright := at.dot(up) > -20.0
		var c := lit.lightened(0.22) if bright else dark.darkened(0.2)
		b.quad(at - d * 5.5, at + d.orthogonal() * 2.8, at + d * 5.5, at - d.orthogonal() * 2.8, c)
	match kind:
		K.CHESTNUT:
			# its candles of white flower
			for i in range(6):
				var at := Vector2.from_angle(float(i) * 1.13 + _h(s + 8) * 6.0) * (28.0 + 9.0 * float(i % 4))
				_disc(b, at + Vector2(1.5, 2.5), 7.0, Color(dark.darkened(0.4), 0.6))
				_disc(b, at, 6.6, Color(0.97, 0.92, 0.86))
				_disc(b, at + up * 1.8, 3.0, Color(1.0, 0.72, 0.68))
		K.ORANGE:
			for i in range(9):
				var at := Vector2.from_angle(float(i) * 2.4 + _h(s + 8) * 6.0) * (20.0 + 7.4 * float(i))
				_disc(b, at + Vector2(1.5, 2.5), 8.6, INK)
				_disc(b, at, 7.4, Color(0.96, 0.52, 0.12))
				_disc(b, at + up * 2.4, 3.2, Color(1.0, 0.76, 0.36))
	if snowy:
		for q: Vector3 in ring:
			var at := Vector2(q.x, q.y)
			if at.dot(up) > -out * 0.5:
				_clump(b, at + up * 7.0, q.z * 0.66, points, cut, q.y, Color(0.99, 1.0, 1.0), Color(0.74, 0.82, 0.92))
		_clump(b, up * 20.0, cr * 1.05, points, cut, 1.0, Color(1, 1, 1), Color(0.80, 0.87, 0.95))


static func _build_fir(b: ShapeBatch, s: int, snow: bool) -> void:
	var up := -Shade.light.normalized()
	for tier in range(4):
		var tr := 94.0 - 24.0 * float(tier)
		var n := 11 - tier
		var c := up * 5.0 * float(tier)
		for ink: bool in [true, false]:
			if ink and tier > 0:
				_disc(b, c - up * 5.0, tr * 0.80, Color(0.03, 0.09, 0.09, 0.45))
				continue
			for i in range(n):
				var d := Vector2.from_angle(float(i) * TAU / float(n) + float(tier) * 0.4 + _h(s))
				var x := d.orthogonal() * tr * 0.27
				if ink:
					b.polygon(PackedVector2Array([c - x * 1.2, c + d * (tr + 5.0), c + x * 1.2]), INK)
					continue
				var l := clampf(0.5 + d.dot(up) * 0.5, 0.0, 1.0)
				var col := Color(0.11, 0.26, 0.22).lerp(Color(0.34, 0.54, 0.38), l * (0.5 + 0.16 * float(tier)))
				b.polygon(PackedVector2Array([c - x, c + d * tr, c]), col.lightened(0.07))
				b.polygon(PackedVector2Array([c, c + d * tr, c + x]), col.darkened(0.14))
				if snow or snowy:
					var w := Color(0.98, 0.99, 1.0).lerp(Color(0.72, 0.81, 0.92), 1.0 - l)
					b.polygon(PackedVector2Array([c - x * 0.62 + up * 3.0, c + d * tr * 0.86 + up * 3.0, c + x * 0.34 + up * 3.0]), w)
	_disc(b, up * 17.0, 10.0, Color(1, 1, 1) if snow or snowy else Color(0.56, 0.74, 0.46))


# tall and tight: rings of upright sprays up to its tip, which leans to the
# light because it is nearer the eye
static func _build_cypress(b: ShapeBatch, s: int) -> void:
	var up := -Shade.light.normalized()
	_clump_ink(b, Vector2.ZERO, 70.0, 15, 0.12, _h(s))
	for i in range(5):
		var f := float(i) / 4.0
		var at := up * 26.0 * f
		if i > 0:
			_disc(b, at - up * 5.0, lerpf(70.0, 12.0, f) * 0.98, Color(0.03, 0.09, 0.06, 0.40))
		_clump(b, at, lerpf(70.0, 12.0, f), 15 - i * 2, 0.14, _h(s + i) * 6.0,
			Color(0.24, 0.42, 0.25).lerp(Color(0.48, 0.66, 0.36), f), Color(0.08, 0.19, 0.13).lerp(Color(0.18, 0.34, 0.20), f))
	if snowy:
		_clump(b, up * 20.0, 38.0, 11, 0.14, 1.0, Color(1, 1, 1), Color(0.76, 0.84, 0.93))


# A palm seen from above, `r` to the tips of its fronds: a long ring of them
# below, a shorter one over it, and the heart with its dates. `t` is the clock
# for the sea breeze it nods in, 0 on a layer drawn once.
static func palm(b: ShapeBatch, p: Vector2, r: float, spin: float, t := 0.0) -> void:
	for tier in range(2):
		# each ring kept whole and nodding on its own: two copies a palm
		var nod := 0.0 if t == 0.0 else sin(t * (0.7 + 0.25 * float(tier)) + p.y * 0.01 + float(tier) * 1.7) * 0.05
		b.rigid(hash([40, roundi(r), tier, snowy]), p, Vector2.from_angle(spin + nod), _build_ring.bind(r, tier))
	palm_heart(b, p, r / 38.0)


static func _build_ring(b: ShapeBatch, d: Vector2, r: float, tier: int) -> void:
	var n := 9 if tier == 0 else 6
	for j in range(n):
		_build_frond(b, d.rotated(TAU * float(j) / float(n) + float(tier) * 0.35), r * (1.0 if tier == 0 else 0.68), tier)


static func palm_heart(b: ShapeBatch, p: Vector2, s := 1.0) -> void:
	b.rigid(hash([41, roundi(s * 20.0)]), p, Vector2.RIGHT, _build_heart.bind(s))


static func _build_heart(b: ShapeBatch, _f: Vector2, s: float) -> void:
	var p := Vector2.ZERO
	var up := -Shade.light.normalized()
	for i in range(5):
		var at := p + Vector2.from_angle(float(i) * TAU / 5.0 + 0.5) * 6.2 * s
		_disc(b, at, 3.6 * s, INK)
		_disc(b, at, 2.7 * s, Color(0.86, 0.50, 0.16))
		_disc(b, at + up * 0.8 * s, 1.2 * s, Color(1.0, 0.74, 0.34))
	_disc(b, p, 5.8 * s, INK)
	_clump(b, p, 4.9 * s, 7, 0.2, 0.3, Color(0.80, 0.68, 0.44), Color(0.42, 0.30, 0.18))


# One frond along `d`: a spine, the leaflets a saw edge down both sides, the
# side the light falls on paler
static func _build_frond(b: ShapeBatch, d: Vector2, ln: float, tier: int) -> void:
	var up := -Shade.light.normalized()
	var x := d.orthogonal()
	var teeth := 7
	var base := Color(0.20, 0.44, 0.22) if tier == 0 else Color(0.31, 0.57, 0.26)
	base = base.lerp(Color(0.52, 0.72, 0.32), clampf(d.dot(up) * 0.35 + 0.1, 0.0, 0.4))
	var spine: Array[Vector2] = []
	for i in range(teeth + 1):
		var f := float(i) / float(teeth)
		spine.append(d * ln * f + x * sin(f * PI * 0.5) * ln * 0.07)
	for ink: bool in [true, false]:
		for e: float in [-1.0, 1.0]:
			var lit := (x * e).dot(up) > 0.0
			var col := INK if ink else (base.lightened(0.14) if lit else base.darkened(0.20))
			for i in range(teeth):
				var f := float(i) / float(teeth)
				var w := ln * 0.26 * sin(clampf(f * 0.86 + 0.16, 0.0, 1.0) * PI) + 1.0
				var tip := spine[i] + (x * e * w + d * w * 0.95)
				var a := spine[i]
				var z := spine[mini(i + 1, teeth)]
				if ink:
					var g := (tip - a).normalized() * 0.9
					b.polygon(PackedVector2Array([a - d * 0.9 - x * e * 0.6, tip + g - d * 0.5, tip + g + d * 0.9, z + d * 0.9 - x * e * 0.6]), INK)
				else:
					b.polygon(PackedVector2Array([a, tip, z]), col if i % 2 == 0 else col.darkened(0.06))
	for i in range(teeth):
		b.line(spine[i], spine[i + 1], base.lightened(0.34), 1.1)
	if snowy:
		b.line(spine[1] + up, spine[teeth - 1] + up, Color(0.98, 0.99, 1.0, 0.9), 2.6)


# the floor under them: litter in drifts, ferns, stones, a lit glade
static func ground(b: ShapeBatch, r: Rect2, name: String, salt: int, per := 5200.0) -> void:
	var lk: Dictionary = LOOKS[name]
	var snow := name == "snow"
	b.rect(r, lk.floor)
	var n := int(r.size.x * r.size.y / (per * 5.0))
	for i in range(n):
		var p := r.position + r.size * Vector2(_h(salt + i * 3), _h(salt + i * 7 + 1))
		var rad := minf(60.0 + 70.0 * _h(salt + i), minf(r.size.x, r.size.y) * 0.5)
		p = p.clamp(r.position + Vector2(rad, rad), r.end - Vector2(rad, rad)) if r.size.x > rad * 2.0 and r.size.y > rad * 2.0 else r.get_center()
		b.glow(p, rad, Color(lk.glade if i % 3 == 0 else lk.litter, 0.55))
	n = int(r.size.x * r.size.y / per)
	for i in range(n):
		var p := r.position + Vector2(8, 8) + (r.size - Vector2(16, 16)) * Vector2(_h(salt + i * 11 + 5), _h(salt + i * 13 + 2))
		match int(_h(salt + i * 5) * 4.0):
			0:
				if not snow:
					for f in range(5):
						b.line(p, p + Vector2.from_angle(-PI * 0.5 + (float(f) - 2.0) * 0.6) * (8.0 + 3.0 * float(f % 2)), Color(0.34, 0.50, 0.24, 0.85), 2.0)
			1:
				b.circle(p + Vector2(2, 3), 5.0, Color(0, 0, 0, 0.2))
				b.circle(p, 4.6, Color(0.52, 0.50, 0.46))
				b.circle(p - Vector2(1.2, 1.4), 2.6, Color(0.68, 0.66, 0.62) if not snow else Color(0.95, 0.97, 1.0))
			_:
				b.ellipse(p, 3.4, 2.2, Color((lk.litter as Color).lightened(0.16), 0.8))


# a clearing's own ground: the grass (or the snow) in soft patches, worn where
# everyone runs, tufts and stones, its edge fraying into the wood's floor
static func clearing(b: ShapeBatch, r: Rect2, name: String) -> void:
	var lk: Dictionary = LOOKS[name]
	var g: Color = lk.glade
	b.rect(r, g)
	var c := r.get_center()
	for i in range(26):
		var rad := 90.0 + 90.0 * _h(i * 3 + 1)
		var p := Vector2(lerpf(r.position.x + rad, r.end.x - rad, _h(i * 7)), lerpf(r.position.y + rad, r.end.y - rad, _h(i * 11 + 3)))
		b.glow(p, rad, Color(g.lightened(0.12) if i % 2 == 0 else g.darkened(0.13), 0.6))
	b.glow(c, 260.0, Color(lk.litter, 0.55), 0.2)
	b.glow(c, 130.0, Color((lk.litter as Color).darkened(0.08), 0.5), 0.2)
	for i in range(int(r.size.x * r.size.y / 5200.0)):
		var p := r.position + Vector2(14, 14) + (r.size - Vector2(28, 28)) * Vector2(_h(i * 5 + 40), _h(i * 9 + 41))
		if name == "snow":
			if i % 3 == 0:
				b.ellipse(p + Vector2(2, 3), 9.0, 4.0, Color(0.62, 0.70, 0.84, 0.5))
				b.ellipse(p, 9.0, 4.0, Color(0.97, 0.99, 1.0))
			continue
		for f in range(3):
			b.line(p + Vector2(2.0 * float(f - 1), 0), p + Vector2(3.4 * float(f - 1), -7.0 - 2.0 * float(f % 2)), g.lightened(0.22) if f == 1 else g.darkened(0.25), 1.6)
		if i % 9 == 0:
			b.circle(p + Vector2(4, -4), 1.8, Color(0.96, 0.92, 0.78) if i % 2 == 0 else Color(0.94, 0.76, 0.34))
	# the wood's floor reaching in along all four sides
	var f: Color = lk.floor
	for e: Array in [[r.position, Vector2(r.end.x, r.position.y), Vector2(0, 54)], [Vector2(r.position.x, r.end.y), r.end, Vector2(0, -34)],
			[r.position, Vector2(r.position.x, r.end.y), Vector2(54, 0)], [Vector2(r.end.x, r.position.y), r.end, Vector2(-54, 0)]]:
		b.band(PackedVector2Array([e[0], e[1], (e[0] as Vector2) + e[2], (e[1] as Vector2) + e[2]]), 2, f, PackedFloat32Array([0.9, 0.0]))


# trees over a rectangle, back to front, leaving `keep` clear (a clearing)
static func trees(b: ShapeBatch, r: Rect2, name: String, salt: int, step := 62.0, keep := Rect2()) -> void:
	var kinds: Array = (LOOKS[name] as Dictionary).kinds
	var row := 0
	var y := r.position.y + step * 0.4
	while y < r.end.y + step * 0.2:
		var x := r.position.x + step * (0.2 + 0.5 * float(row % 2))
		var col := 0
		while x < r.end.x:
			var k := salt * 131 + row * 57 + col * 13
			var p := Vector2(x + (_h(k) - 0.5) * step * 0.7, y + (_h(k + 1) - 0.5) * step * 0.6)
			var rad := step * (0.40 + 0.36 * _h(k + 2))
			# a clump every so often, a gap every so often
			if _h(k + 3) > 0.10 and not (keep.has_area() and keep.grow(rad * 0.75).has_point(p)):
				crown(b, int(kinds[int(_h(k + 4) * float(kinds.size())) % kinds.size()]), p, rad, k)
			x += step
			col += 1
		y += step * 0.82
		row += 1


# One row of a wood along a path's edge, outward from `line`, kept.
static func kept_row(b: ShapeBatch, name: String, line: float, side: float, y: float, step: float, depth: float, salt: int, fade := false) -> void:
	var key := [name, line, side, y, depth, fade]
	var kept := ShapeBatch.walk_kept("woods")
	var rec: ShapeBatch = kept.get(key)
	if rec == null:
		rec = ShapeBatch.new()
		rec.lod = true
		_row(rec, name, line, side, y, step, depth, salt)
		ShapeBatch.keep(kept, key, rec, 220)
	rec.append_to(b)


static func _row(b: ShapeBatch, name: String, line: float, side: float, y: float, step: float, depth: float, salt: int) -> void:
	var kinds: Array = (LOOKS[name] as Dictionary).kinds
	var n := int(depth / 64.0)
	for j in range(n):
		var k := salt * 71 + j * 19
		var off := 20.0 + 64.0 * float(j) + 34.0 * _h(k)
		var rad := (26.0 + 22.0 * _h(k + 2)) * (0.82 if j == 0 else 1.0)
		if _h(k + 3) < 0.12 and j > 0:
			continue
		crown(b, int(kinds[int(_h(k + 4) * float(kinds.size())) % kinds.size()]), Vector2(line + side * off, y + step * (0.2 + 0.6 * _h(k + 1))), rad, k)
	# undergrowth along the line itself
	for j in range(3):
		var k := salt * 37 + j * 7
		if _h(k + 5) < 0.42:
			continue
		var p := Vector2(line + side * (24.0 * _h(k) - 8.0), y + step * (_h(k + 6) * 0.3 + 0.33 * float(j)))
		var r := 6.0 + 9.0 * _h(k + 1)
		var c: Color = ((LOOKS[name] as Dictionary).glade as Color).darkened(0.18)
		b.circle(p + Shade.light * 4.0, r, Color(0.03, 0.06, 0.05, 0.28))
		b.circle(p, r, c.darkened(0.15))
		b.circle(p - Shade.light * r * 0.35, r * 0.6, c.lightened(0.10))
		if _h(k + 2) < 0.35 and name != "snow":
			b.circle(p - Shade.light * r * 0.2, 1.8, Color(0.86, 0.34, 0.24))
