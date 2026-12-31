extends RefCounted

# A walk's name made OUT OF the walk, as loose things lying on the ground:
# fallen leaves on the neighbourhood path, cut flowers from La Rambla's
# stalls, a flowerbed in El Parc, heaped sand on the passeig, puddles in El
# Diluvi, fruit tipped out at El Mercat, sticks in the woods, traffic cones at
# the works, chestnuts at the Castanyada, torch-cut plate at the scrapyard,
# trencadis on the terraces, soap suds at the dawn clean-up, sunflower seed
# scarf along the letters on match day, dark setts laid into the alley's paving, lights set into the
# concourse floor that go dark under whoever stands on them,
# river pebbles by the Besòs, the cactus garden on Montjuïc, mooring rope on
# the wharf, palm fronds in the square, dog biscuits at the vet, fairground
# bulbs on Tibidabo, pine cones on the hillside track, tennis balls on the
# first walk - and in snow, whatever the walk, her own paw prints.
#
# The pieces are physical, and the walk starts right on top of them: the dog,
# the human and the rope shove, roll and scatter them, cones topple, suds
# pop, planted flowers spring back, sand scuffs flat, puddles ring. They stay
# where they end up, so you come home past whatever you did to the name.
#
# Nothing here pushes back: pieces never touch the dog, the human or the rope
# (the behaviour snapshot does not change), and all the noise is a hash of
# the piece index, so a name lies the same way every run and every shot.
#
# The letters come from world/sign_letters.gd as strokes; a material is a
# rule for what goes along a stroke and how it behaves.

const Letters := preload("res://world/sign_letters.gd")
const Solids := preload("res://systems/solids.gd")

# the material per walk; a walk not listed keeps main.gd's drawn styles
const MATERIALS := {
	"barri": "leaves", "diagonal": "papers", "metro": "brollies", "blai": "pintxos", "santpau": "oranges", "ronda": "floats", "tarragona": "tesserae", "sarria": "pastries", "street": "carnations", "park": "flowerbed", "beach": "sand",
	"rain": "puddle", "market": "fruit", "trail": "sticks", "site": "cones",
	"spook": "chestnuts", "scrap": "plate", "guell": "trencadis", "neteja": "suds",
	"partit": "scarf", "oldtown": "setts", "station": "studs", "besos": "pebbles",
	"montjuic": "cactus", "port": "rope", "reial": "fronds", "vet": "biscuits",
	"tibidabo": "bulbs", "aigues": "pinecones", "horta": "topiary", "llevant": "shells", "sitges": "seaglass", "boars": "pipes", "gracia": "tickets", "carmel": "rubble", "superilla": "pingpong", "forum": "solar", "espanya": "cascade", "eixample": "planeballs", "angels": "wheels", "poble": "azulejos", "ciutadella": "feathers", "cremada": "casings", "aeroport": "bagtags", "montserrat": "rosemary", "molina": "snowflakes", "atraccions": "stubs", "raval": "pegs", "tutorial": "balls",
	"encants": "buttons",
	"vic": "cheeses",
	"girona": "petals",
	"poblenou": "fartons",
	"xemeneies": "caps",
	"llucia": "tinsel",
	"santacoloma": "dominoes",
}
# No glow or bed under the pieces: a name reads on its ground by each piece's
# own dark edge and contact shadow, the way a real thing lying there would.
# A name that will not fit on one line at least this tall is broken in two at
# the space nearest its middle, rather than shrunk.
const NAME_MIN_H := 42.0
const LINE_PITCH := 1.5
const SPLIT_MIN := 3             # letters either side of a break (LES / ATRACCIONS; not EL / BOSC)
# The pieces fall into place when a sign is laid out: left to right over
# REVEAL_SWEEP seconds, each landing in REVEAL_DROP from DROP_H cap heights up.
const REVEAL_SWEEP := 0.55
const REVEAL_DROP := 0.38
const DROP_H := 0.9

# How each material moves. spacing: piece pitch along a stroke, in cap
# heights; r: contact radius; drag: how fast a shove dies (per second);
# take: how much of a body's speed a piece picks up; spring: pull back to
# where it was laid (planted things); fixed: laid in, does not move at all.
const FEEL := {
	"leaves": {"spacing": 0.105, "r": 0.09, "drag": 5.0, "take": 1.1, "spin": 5.0},
	"casings": {"spacing": 0.08, "r": 0.10, "drag": 3.0, "take": 1.2, "spin": 7.0},
	"feathers": {"spacing": 0.10, "r": 0.115, "drag": 3.5, "take": 1.3, "spin": 6.0, "align": true},
	"pipes": {"spacing": 0.07, "r": 0.05, "drag": 6.0, "take": 1.3, "spin": 6.0},
	"carnations": {"spacing": 0.15, "r": 0.09, "drag": 4.0, "take": 0.9, "spin": 3.0},
	"flowerbed": {"spacing": 0.075, "r": 0.06, "drag": 7.0, "take": 0.8, "spring": 14.0},
	"sand": {"spacing": 0.085, "r": 0.075, "drag": 9.0, "take": 0.35, "scuff": true},
	"fruit": {"spacing": 0.14, "r": 0.075, "drag": 2.8, "take": 1.2, "roll": true},
	"sticks": {"spacing": 0.34, "r": 0.04, "drag": 6.0, "take": 0.7, "spin": 2.0, "segment": true},
	"cones": {"spacing": 0.3, "r": 0.12, "gap": 2.4, "drag": 3.2, "take": 0.9, "spin": 2.0, "topple": true},
	"chestnuts": {"spacing": 0.14, "r": 0.08, "drag": 3.2, "take": 1.1, "roll": true},
	"plate": {"spacing": 0.5, "r": 0.09, "drag": 9.0, "take": 0.35, "spin": 1.0, "segment": true},
	"suds": {"spacing": 0.055, "r": 0.05, "drag": 3.0, "take": 1.4, "pop": true},
	"pegs": {"spacing": 0.15, "r": 0.06, "drag": 5.0, "take": 1.1, "spin": 5.0, "align": true},
	"tickets": {"spacing": 0.15, "r": 0.065, "drag": 4.0, "take": 1.3, "spin": 6.0, "align": true},
	"stubs": {"spacing": 0.11, "r": 0.042, "gap": 1.22, "drag": 4.2, "take": 1.25, "spin": 5.5, "align": true},
	"brollies": {"spacing": 0.17, "r": 0.075, "drag": 4.6, "take": 1.2, "spin": 3.0, "align": true},
	"papers": {"spacing": 0.16, "r": 0.07, "drag": 4.5, "take": 1.2, "spin": 4.0, "align": true},
	"pintxos": {"spacing": 0.15, "r": 0.07, "drag": 4.0, "take": 1.1, "spin": 3.0, "align": true},
	"oranges": {"spacing": 0.14, "r": 0.075, "drag": 3.0, "take": 1.1, "roll": true},
	"floats": {"spacing": 0.14, "r": 0.08, "drag": 3.0, "take": 1.15, "roll": true},
	"buttons": {"spacing": 0.13, "r": 0.07, "drag": 3.4, "take": 1.1, "roll": true},
	"tesserae": {"spacing": 0.09, "r": 0.055, "drag": 4.0, "take": 0.9, "spin": 2.0, "align": true},
	"cheeses": {"spacing": 0.14, "r": 0.075, "drag": 3.2, "take": 1.1, "roll": true},
	"petals": {"spacing": 0.12, "r": 0.08, "drag": 4.2, "take": 1.15, "spin": 5.5},
	"fartons": {"spacing": 0.15, "r": 0.07, "drag": 3.8, "take": 1.1, "spin": 3.5, "align": true},
	"caps": {"spacing": 0.13, "r": 0.068, "drag": 3.4, "take": 1.2, "roll": true},
	"tinsel": {"spacing": 0.14, "r": 0.075, "drag": 3.6, "take": 1.15, "spin": 4.0},
	"dominoes": {"spacing": 0.15, "r": 0.072, "drag": 4.2, "take": 1.1, "spin": 3.2, "align": true},
	"pastries": {"spacing": 0.15, "r": 0.07, "drag": 4.0, "take": 1.1, "spin": 3.0, "align": true},
	"bagtags": {"spacing": 0.16, "r": 0.07, "drag": 4.5, "take": 1.2, "spin": 5.0, "align": true},
	"snowflakes": {"spacing": 0.16, "r": 0.11, "drag": 3.6, "take": 0.9, "spin": 2.0},
	"rosemary": {"spacing": 0.18, "r": 0.07, "drag": 5.2, "take": 0.8, "spin": 3.5, "segment": true},
	"pebbles": {"spacing": 0.11, "r": 0.07, "drag": 4.0, "take": 1.0, "roll": true},
	"cactus": {"spacing": 0.16, "r": 0.085, "drag": 7.0, "take": 0.6, "spring": 12.0},
	"scarf": {"spacing": 0.24, "r": 0.06, "drag": 7.0, "take": 0.6, "spin": 1.2, "segment": true},
	"rope": {"spacing": 0.2, "r": 0.05, "drag": 7.0, "take": 0.6, "spin": 1.5, "segment": true},
	"fronds": {"spacing": 0.3, "r": 0.06, "drag": 6.0, "take": 0.8, "spin": 2.5, "segment": true},
	"biscuits": {"spacing": 0.15, "r": 0.075, "drag": 4.0, "take": 1.1, "spin": 4.0, "align": true},
	"pinecones": {"spacing": 0.15, "r": 0.08, "drag": 3.6, "take": 1.0, "roll": true, "align": true},
	"shells": {"spacing": 0.14, "r": 0.075, "drag": 3.5, "take": 1.0, "spin": 3.0},
	"seaglass": {"spacing": 0.14, "r": 0.075, "drag": 3.2, "take": 1.0, "spin": 3.5},
	"rubble": {"spacing": 0.16, "r": 0.08, "drag": 3.0, "take": 1.0, "spin": 3.0},
	"balls": {"spacing": 0.15, "r": 0.075, "drag": 2.6, "take": 1.2, "roll": true},
	"pingpong": {"spacing": 0.14, "r": 0.07, "drag": 2.4, "take": 1.3, "roll": true},
	"solar": {"spacing": 0.16, "r": 0.08, "drag": 4.0, "take": 0.8, "spin": 2.0, "align": true},
	"planeballs": {"spacing": 0.14, "r": 0.075, "drag": 3.0, "take": 1.1, "roll": true},
	"cascade": {"spacing": 0.14, "r": 0.075, "drag": 4.5, "take": 1.0, "spin": 3.5},
	"wheels": {"spacing": 0.14, "r": 0.075, "drag": 2.8, "take": 1.3, "roll": true},
	"azulejos": {"spacing": 0.15, "r": 0.08, "drag": 3.6, "take": 0.9, "spin": 2.8, "align": true},
	"bulbs": {"fixed": true},
	"setts": {"fixed": true},
	"topiary": {"fixed": true},
	"studs": {"fixed": true, "lights": true},
	"puddle": {"fixed": true, "splash": true},
	"trencadis": {"fixed": true},
	"prints": {"fixed": true},
}

const TOPPLE_SPEED := 150.0  # a cone hit harder than this goes over
# the rope brushes things aside rather than sweeping them up: this much of a
# body's shove
const ROPE_TAKE := 0.3
# a body kicks things to the side rather than pushing them along in front:
# how much of the push is turned sideways, away from the way it is going
const KICK_ASIDE := 1.4
# Everything in a name has some weight: a piece takes this much of a shove,
# never leaves faster than PIECE_TOP, and rolls to a stop on the ground's own
# drag as well as its material's. A tennis ball crossed the whole path and
# half the lawn (tests/test_kick_weight.gd holds how far each may go).
const SHOVE := 0.95
const PIECE_TOP := 230.0
const GROUND_DRAG := 30.0
const REST := 3.0            # below this speed a piece is lying still
# how far off the stroke a piece laid along it may turn (radians, full spread)
const ALIGN_JITTER := 0.7


# the space between letters for a material: fat pieces want air between
# letters, or two letters read as one
static func gap_for(mat: String) -> float:
	return float((FEEL.get(mat, {}) as Dictionary).get("gap", Letters.GAP))


static func material_for(lvl: String, weather: String) -> String:
	if weather == "snow":
		return "prints"
	return String(MATERIALS.get(lvl, ""))


# A walk's name: at full size on one line if it fits, else in two lines when
# one line would have to shrink below NAME_MIN_H. The first line keeps the
# top a one-line name of height `h` on baseline `at` would have, and a second
# hangs below it; `w` is the widest line.
static func build_name(txt: String, at: Vector2, h: float, mat: String, key: float, max_w: float) -> Dictionary:
	var gap := gap_for(mat)
	var up := txt.to_upper()
	var w1 := Letters.width(up, h, gap)
	var h1 := h if w1 <= max_w else h * max_w / w1
	var best := -1
	# never leave an article on a line of its own: EL / BOSC reads as two words
	if h1 < NAME_MIN_H and " " in up:
		var mid := float(up.length()) * 0.5
		for i in range(up.length()):
			if up.substr(i, 1) != " " or i < SPLIT_MIN or up.length() - i - 1 < SPLIT_MIN:
				continue
			if best < 0 or absf(float(i) - mid) < absf(float(best) - mid):
				best = i
	var top := at.y - h
	var sign := {}
	if best < 0:
		sign = build(txt, Vector2(at.x, top + h1), h1, mat, key, max_w)
		sign.w = Letters.width(up, float(sign.h), gap)
		sign.baseline = top + h1
	else:
		var a := up.substr(0, best)
		var b := up.substr(best + 1)
		var wa := Letters.width(a, h, gap)
		var wb := Letters.width(b, h, gap)
		var h2 := minf(h, h * max_w / maxf(wa, wb))
		var pitch := h2 * LINE_PITCH
		var la: Array = Letters.layout(a, Vector2(at.x, top + h2), h2, INF, gap)
		var lb: Array = Letters.layout(b, Vector2(at.x, top + h2 + pitch), h2, INF, gap)
		var lines: Array = []
		lines.append_array(la[0])
		lines.append_array(lb[0])
		sign = _from_lines(txt, mat, lines, h2, key, top - h2 * 0.3, top + h2 + pitch + h2 * 0.5)
		sign.w = Letters.width(a if wa > wb else b, h2, gap)
		sign.baseline = top + h2 + pitch
	return sign


# deterministic noise in 0..1 for piece i of the name with this key
static func _h(i: int, key: float, salt := 0.0) -> float:
	var n := sin(float(i) * 12.9898 + key * 78.233 + salt * 37.719) * 43758.5453
	return n - floorf(n)


static func _j(i: int, key: float, salt: float, amp: float) -> Vector2:
	return Vector2(_h(i, key, salt) - 0.5, _h(i, key, salt + 1.3) - 0.5) * 2.0 * amp


# A sign: `txt` centred on `at`, cap height `h`, fitted to `max_w`, in `mat`.
static func build(txt: String, at: Vector2, h: float, mat: String, key: float, max_w: float) -> Dictionary:
	var lay: Array = Letters.layout(txt, at, h, max_w, gap_for(mat))
	return _from_lines(txt, mat, lay[0], float(lay[1]), key, at.y - float(lay[1]) * 1.3, at.y + float(lay[1]) * 0.5)


static func _from_lines(txt: String, mat: String, lines: Array, h: float, key: float, top: float, bottom: float) -> Dictionary:
	var feel: Dictionary = FEEL.get(mat, {"fixed": true})
	var sign := {"txt": txt, "mat": mat, "lines": lines, "h": h, "key": key, "pieces": [], "rings": [],
		"feel": feel, "top": top, "bottom": bottom, "moving": false, "born": -100.0}
	if bool(feel.get("fixed", false)):
		return sign
	var pieces: Array = sign.pieces
	var sp: float = float(feel.spacing) * h
	var n := 0
	if bool(feel.get("segment", false)):
		# a stick or a plate per stretch of stroke, overlapping its
		# neighbours a little the way things laid by hand do
		for pl: PackedVector2Array in lines:
			var pts := Letters.points([pl], sp)
			for i in range(1, pts.size()):
				var a := pts[i - 1] + _j(n, key, 12.0, h * 0.02)
				var b := pts[i] + _j(n, key, 13.0, h * 0.02)
				var d := b - a
				pieces.append(_piece(n, key, (a + b) * 0.5, float(feel.r) * h,
					{"len": d.length() * 1.2, "rot": d.angle(), "first": i == 1, "last": i == pts.size() - 1}))
				n += 1
		return sign
	if bool(feel.get("align", false)):
		# long things laid along the stroke, each a little off true: turned
		# every which way, a word of them reads as a heap
		for pl: PackedVector2Array in lines:
			var pts := Letters.points([pl], sp)
			for i in range(pts.size()):
				var d := pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]
				var rot := d.angle() if d.length() > 0.1 else PI * 0.5
				rot += (_h(n, key, 3.0) - 0.5) * ALIGN_JITTER
				pieces.append(_piece(n, key, pts[i] + _j(n, key, 0.0, h * 0.015), float(feel.r) * h, {"rot": rot}))
				n += 1
		return sign
	var laid := PackedVector2Array()
	for q in Letters.points(lines, sp):
		# cones are fat: where two strokes meet, or a stroke's end lands just
		# past its last cone, one cone stands for both, or the letter clots
		if mat == "cones":
			var near := false
			for o in laid:
				near = near or o.distance_to(q) < sp * 0.7
			if near:
				continue
			laid.append(q)
		var jit := 0.0 if mat == "cones" else h * 0.025
		pieces.append(_piece(n, key, q + _j(n, key, 0.0, jit), float(feel.r) * h, {}))
		n += 1
	return sign


# the bed a flower name lies in, round its strokes' extent, or the one it
# shares with the line above it (main sets "planter" on both)
static func planter_rect(sign: Dictionary) -> Rect2:
	if sign.has("planter"):
		return sign.planter
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for pl: PackedVector2Array in sign.lines:
		for v in pl:
			lo = lo.min(v)
			hi = hi.max(v)
	if lo.x > hi.x:
		return Rect2()
	return Rect2(lo, hi - lo).grow(float(sign.h) * PLANTER_PAD)


static func _piece(n: int, key: float, p: Vector2, r: float, extra: Dictionary) -> Dictionary:
	var pc := {"p": p, "home": p, "v": Vector2.ZERO, "rot": _h(n, key, 3.0) * TAU, "w": 0.0,
		"r": r, "var": _h(n, key, 2.0), "up": true, "size": 1.0, "alive": true, "len": 0.0}
	pc.merge(extra, true)
	return pc


# One step. bodies: [[position, velocity, radius], ...]; rope: the leash's
# points with their velocities, [[p, v], ...]. Returns the number of cones
# knocked over this step, so main can clonk.
static func tick(sign: Dictionary, bodies: Array, rope: Array, dt: float, t: float, main: Node = null) -> int:
	var feel: Dictionary = sign.feel
	var toppled := 0
	if bool(feel.get("lights", false)):
		_tick_lights(sign, bodies, rope, dt, t)
		return 0
	if bool(feel.get("splash", false)):
		_tick_splash(sign, bodies, dt, t)
		return 0
	if bool(feel.get("fixed", false)):
		return 0
	# nothing near: nothing moves, and nothing to do
	var near := false
	for b: Array in bodies:
		var bp: Vector2 = b[0]
		if bp.y > float(sign.top) - 80.0 and bp.y < float(sign.bottom) + 80.0:
			near = true
	if not near and not bool(sign.moving):
		return 0
	var take: float = float(feel.take)
	var drag: float = float(feel.drag)
	var spring: float = float(feel.get("spring", 0.0))
	var seg: bool = bool(feel.get("segment", false))
	var moving := false
	# whether anything drawn changed: the sign's canvas (world/sign_layer.gd)
	# redraws when `rev` moves on, and only then
	var changed := false
	var hits: Array = []
	for b: Array in bodies:
		hits.append(b)
	if near:
		for rp: Array in rope:
			hits.append([rp[0], rp[1], 3.0, true])
	for pc: Dictionary in sign.pieces:
		if not bool(pc.alive):
			continue
		var p: Vector2 = pc.p
		var rot0: float = pc.rot
		var size0: float = pc.size
		var up0: bool = pc.up
		for b: Array in hits:
			var bp: Vector2 = b[0]
			var bv: Vector2 = b[1]
			var br: float = float(b[2])
			var cp := p
			if seg:
				cp = _closest_on(pc, bp)
			var d := cp - bp
			var reach: float = br + float(pc.r)
			if d.length_squared() >= reach * reach:
				continue
			var dist := maxf(0.001, d.length())
			var nrm := d / dist
			var is_rope: bool = b.size() > 3
			var k: float = take * (ROPE_TAKE if is_rope else 1.0)
			if not is_rope and bv.length() > 1.0:
				# kicked aside: turn the push away from the line of travel,
				# to whichever side the piece already is (or its own, dead ahead)
				var fwd := bv.normalized()
				var lat := nrm - fwd * nrm.dot(fwd)
				if lat.length() < 0.2:
					lat = fwd.orthogonal() * (1.0 if float(pc["var"]) > 0.5 else -1.0)
				nrm = (nrm + lat.normalized() * KICK_ASIDE).normalized()
			if bool(feel.get("pop", false)):
				pc.alive = false
				sign.rings.append({"p": p, "t": t, "big": false})
				break
			# out of the way, then carried along with whatever hit it
			# out of the way round the side, so a body walks through a letter
			# rather than shoving a pile of it along in front
			p += nrm * (reach - dist) * (0.5 if spring > 0.0 or is_rope else 1.2)
			var vn: float = maxf(0.0, (bv - (pc.v as Vector2)).dot(d / dist))
			if vn > 0.0:
				pc.v = (pc.v as Vector2) + nrm * vn * k * (1.0 if is_rope else SHOVE)
				if (pc.v as Vector2).length() > PIECE_TOP:
					pc.v = (pc.v as Vector2).normalized() * PIECE_TOP
				var sp: float = float(feel.get("spin", 0.0))
				if sp > 0.0:
					pc.w = float(pc.w) + (1.0 if nrm.cross(bv) > 0.0 else -1.0) * minf(bv.length(), 200.0) / 200.0 * sp
				if bool(feel.get("topple", false)) and bool(pc.up) and vn > TOPPLE_SPEED and not is_rope:
					pc.up = false
					pc.rot = bv.angle()
					toppled += 1
			if bool(feel.get("scuff", false)):
				# a heap of sand spreads and flattens under a paw
				pc.size = maxf(0.35, float(pc.size) - dt * 1.6)
		var v: Vector2 = pc.v
		if spring > 0.0:
			v += ((pc.home as Vector2) - p) * spring * dt
		v *= exp(-drag * dt)
		if spring <= 0.0:
			v = v.move_toward(Vector2.ZERO, GROUND_DRAG * dt)
		p += v * dt
		if main != null and p != (pc.p as Vector2) and spring <= 0.0:
			var went := Solids.roll(main, pc.p, p, v, float(pc.r))
			p = went[0]
			v = went[1]
		pc.w = float(pc.w) * exp(-drag * dt)
		pc.rot = float(pc.rot) + float(pc.w) * dt
		if bool(feel.get("roll", false)):
			# round things roll: the highlight turns with the distance covered
			pc.rot = float(pc.rot) + v.length() * dt / maxf(1.0, float(pc.r))
		if v.length() < REST and spring <= 0.0:
			v = Vector2.ZERO
		elif v.length() >= REST:
			moving = true
		changed = changed or p != (pc.p as Vector2) or float(pc.rot) != rot0 or float(pc.size) != size0 \
				or bool(pc.up) != up0 or not bool(pc.alive)
		pc.p = p
		pc.v = v
	sign.moving = moving
	if changed:
		sign.rev = int(sign.get("rev", 0)) + 1
	_age_rings(sign, t)
	return toppled


static func _closest_on(pc: Dictionary, q: Vector2) -> Vector2:
	var half := Vector2.from_angle(float(pc.rot)) * float(pc.len) * 0.5
	var p: Vector2 = pc.p
	return Geometry2D.get_closest_point_to_segment(q, p - half, p + half)


static func _tick_splash(sign: Dictionary, bodies: Array, dt: float, t: float) -> void:
	# a puddle does not move, but anything running through it rings it
	var pts: PackedVector2Array = sign.get("splash_pts", PackedVector2Array())
	if pts.is_empty():
		pts = Letters.points(sign.lines, float(sign.h) * 0.08)
		sign.splash_pts = pts
	var reach := float(sign.h) * 0.12
	for b: Array in bodies:
		var bp: Vector2 = b[0]
		var bv: Vector2 = b[1]
		if bv.length() < 30.0 or bp.y < float(sign.top) - 20.0 or bp.y > float(sign.bottom) + 20.0:
			continue
		for q in pts:
			if q.distance_squared_to(bp) < reach * reach:
				var last := -1.0
				if not sign.rings.is_empty():
					last = float(sign.rings[sign.rings.size() - 1].t)
				if t - last > 0.12:
					sign.rings.append({"p": bp, "t": t, "big": true})
				break
	_age_rings(sign, t)


# Lights in the floor: each one goes dark while anyone, or the leash, lies
# over it, and comes back up when they move on, with a flare as it does.
const STUD_PITCH := 0.12      # cap heights between lights
const STUD_DIM := 14.0        # how fast a covered light goes out (per second)
const STUD_GLOW := 5.0        # and comes back
static func stud_points(sign: Dictionary) -> PackedVector2Array:
	var pts: PackedVector2Array = sign.get("stud_pts", PackedVector2Array())
	if pts.is_empty():
		pts = Letters.points(sign.lines, float(sign.h) * STUD_PITCH)
		sign.stud_pts = pts
		var cover := PackedFloat32Array()
		cover.resize(pts.size())
		sign.cover = cover
	return pts


static func _tick_lights(sign: Dictionary, bodies: Array, rope: Array, dt: float, t: float) -> void:
	var pts := stud_points(sign)
	var cover: PackedFloat32Array = sign.cover
	var near := false
	for b: Array in bodies:
		var bp: Vector2 = b[0]
		near = near or (bp.y > float(sign.top) - 60.0 and bp.y < float(sign.bottom) + 60.0)
	var changed := false
	var hits: Array = []
	if near:
		hits.append_array(bodies)
		for rp: Array in rope:
			hits.append([rp[0], rp[1], 3.0])
	for i in range(pts.size()):
		var on := false
		for b: Array in hits:
			var reach := float(b[2]) + float(sign.h) * 0.04
			if (b[0] as Vector2).distance_squared_to(pts[i]) < reach * reach:
				on = true
				break
		var c0 := cover[i]
		var c1 := minf(1.0, c0 + STUD_DIM * dt) if on else maxf(0.0, c0 - STUD_GLOW * dt)
		if c0 > 0.5 and c1 <= 0.5:
			sign.rings.append({"p": pts[i], "t": t, "big": false})
		if c1 != c0:
			cover[i] = c1
			changed = true
	sign.cover = cover
	if changed:
		sign.rev = int(sign.get("rev", 0)) + 1
	_age_rings(sign, t)


static func _age_rings(sign: Dictionary, t: float) -> void:
	var keep: Array = []
	for r: Dictionary in sign.rings:
		if t - float(r.t) < 0.8:
			keep.append(r)
	sign.rings = keep


# --- drawing ------------------------------------------------------------------

# Whether the sign's picture changes with time alone: puddles shimmer, suds
# breathe, bulbs chase, rings fade, and a sign just laid out is still falling
# into place. Anything else looks the same until a piece moves.
static func animated(sign: Dictionary, t: float) -> bool:
	var mat := String(sign.mat)
	return mat == "puddle" or mat == "suds" or mat == "bulbs" or mat == "studs" or not (sign.rings as Array).is_empty() \
		or revealing(sign, t)


static func revealing(sign: Dictionary, t: float) -> bool:
	return t - float(sign.get("born", -100.0)) < REVEAL_SWEEP + REVEAL_DROP + 0.1


# overshoots a little and settles: a thing dropped onto the ground
static func _ease_back(u: float) -> float:
	var k := 1.6
	var v := u - 1.0
	return 1.0 + (k + 1.0) * v * v * v + k * v * v


static func draw(c: Object, sign: Dictionary, t: float, light: Vector2) -> void:
	var h: float = sign.h
	var key: float = sign.key
	var lines: Array = sign.lines
	# falling into place: each piece drawn from above its spot, landing in turn
	# left to right; where the pieces lie is not touched
	var held: Array = []
	if revealing(sign, t) and not (sign.pieces as Array).is_empty():
		var age := t - float(sign.born)
		var x0 := INF
		var x1 := -INF
		for pc: Dictionary in sign.pieces:
			x0 = minf(x0, (pc.home as Vector2).x)
			x1 = maxf(x1, (pc.home as Vector2).x)
		for i in range(sign.pieces.size()):
			var pc: Dictionary = sign.pieces[i]
			held.append([pc.p, pc.r, pc.len])
			var f := ((pc.home as Vector2).x - x0) / maxf(1.0, x1 - x0)
			var u := clampf((age - f * REVEAL_SWEEP - _h(i, key, 41.0) * 0.06) / REVEAL_DROP, 0.0, 1.0)
			var e := _ease_back(u)
			pc.p = (pc.p as Vector2) + Vector2((_h(i, key, 42.0) - 0.5) * h * 0.3, -h * DROP_H) * (1.0 - e)
			var grow := clampf(u * 1.8, 0.0, 1.0)
			pc.full_r = pc.r
			pc.grow = maxf(0.01, grow)
			pc.r = float(pc.r) * maxf(0.01, grow)
			pc.len = float(pc.len) * grow
	# what a hard-to-read material lies on (BACKINGS)
	_under(c, sign, "backing_drawn", _backing.bind(sign, h))
	match String(sign.mat):
		"leaves":
			_leaves(c, sign, h)
		"feathers":
			_feathers(c, sign, h)
		"casings":
			_casings(c, sign, h)
		"pipes":
			_pipes(c, sign, h)
		"carnations":
			_carnations(c, sign, h)
		"flowerbed":
			_stroke(c, lines, h * 0.22, Color(0.36, 0.26, 0.17))
			_stroke(c, lines, h * 0.15, Color(0.25, 0.42, 0.20))
			_flowerbed(c, sign, h)
		"sand":
			_sand(c, sign, h, light)
		"puddle":
			_puddle(c, lines, h, key, t, light)
		"fruit":
			_fruit(c, sign, h, light)
		"sticks":
			_sticks(c, sign, h)
		"cones":
			_cones(c, sign, h, light)
		"chestnuts":
			_chestnuts(c, sign, h, light)
		"plate":
			_plate(c, sign, h)
		"trencadis":
			_trencadis(c, lines, h, key)
		"suds":
			_stroke(c, lines, h * 0.16, Color(0.22, 0.26, 0.30, 0.22))
			_suds(c, sign, h, t)
		"prints":
			_prints(c, lines, h, light)
		"pegs":
			_pegs(c, sign, h)
		"setts":
			_setts(c, lines, h, key, light)
		"topiary":
			_topiary(c, lines, h, key, light)
		"tickets":
			_tickets(c, sign, h)
		"stubs":
			_stubs(c, sign, h)
		"papers":
			_papers(c, sign, h)
		"pintxos":
			_pintxos(c, sign, h)
		"oranges":
			_oranges(c, sign, h)
		"floats":
			_floats(c, sign, h)
		"buttons":
			_buttons(c, sign, h)
		"tesserae":
			_tesserae(c, sign, h, light)
		"cheeses":
			_cheeses(c, sign, h)
		"petals":
			_petals(c, sign, h)
		"fartons":
			_fartons(c, sign, h)
		"caps":
			_caps(c, sign, h)
		"tinsel":
			_tinsel(c, sign, h)
		"dominoes":
			_dominoes(c, sign, h)
		"brollies":
			_brollies(c, sign, h)
		"pastries":
			_pastries(c, sign, h)
		"pebbles":
			_pebbles(c, sign, h, light)
		"cactus":
			_cactus(c, sign, h, light)
		"rope":
			_rope(c, sign, h)
		"scarf":
			_scarf(c, sign, h)
		"fronds":
			_fronds(c, sign, h)
		"biscuits":
			_biscuits(c, sign, h, light)
		"pinecones":
			_pinecones(c, sign, h, light)
		"shells":
			_shells(c, sign, h, light)
		"rubble":
			_rubble(c, sign, h, light)
		"balls":
			_balls(c, sign, h, light)
		"pingpong":
			_pingpong(c, sign, h, light)
		"solar":
			_solar(c, sign, h, light)
		"planeballs":
			_planeballs(c, sign, h, light)
		"cascade":
			_cascade(c, sign, h, light)
		"wheels":
			_wheels(c, sign, h, light)
		"azulejos":
			_azulejos(c, sign, h, light)
		"seaglass":
			_seaglass(c, sign, h, light)
		"bulbs":
			_bulbs(c, lines, h, t)
		"studs":
			_studs(c, sign, h, t)
		"bagtags":
			_bagtags(c, sign, h)
		"snowflakes":
			_snowflakes(c, sign, h)
		"rosemary":
			_rosemary(c, sign, h)
	for k in range(held.size()):
		var pc: Dictionary = sign.pieces[k]
		pc.p = held[k][0]
		pc.r = held[k][1]
		pc.len = held[k][2]
		pc.erase("full_r")
		pc.erase("grow")
	for r: Dictionary in sign.rings:
		var age: float = (t - float(r.t)) / 0.8
		var rr: float = h * (0.05 + age * (0.3 if bool(r.big) else 0.12))
		c.draw_arc(r.p, rr, 0, TAU, 16, Color(0.9, 0.94, 1.0, 0.6 * (1.0 - age)), 1.5)


static func _stroke(c: Object, lines: Array, w: float, col: Color, off := Vector2.ZERO) -> void:
	# a thick stroke with round joints: segments, and a disc at every vertex
	for pl: PackedVector2Array in lines:
		for i in range(pl.size()):
			c.draw_circle(pl[i] + off, w * 0.5, col)
			if i > 0:
				c.draw_line(pl[i - 1] + off, pl[i] + off, col, w)


static func _pick(cols: Array, v: float) -> Color:
	return cols[int(v * float(cols.size())) % cols.size()]


static func _leaves(c: Object, sign: Dictionary, h: float) -> void:
	# plane-tree leaves raked into letters, browns and yellows, each turned
	# its own way
	var cols := [Color(0.78, 0.46, 0.16), Color(0.86, 0.66, 0.22), Color(0.62, 0.34, 0.14),
		Color(0.72, 0.56, 0.20), Color(0.55, 0.40, 0.18)]
	# a leaf: an almond with a dark edge, its midrib and its stalk, so a word of
	# them reads on pale sand as leaves, not as slivers
	var b: ShapeBatch = c if c is ShapeBatch else ShapeBatch.new(c as CanvasItem)
	for pc: Dictionary in sign.pieces:
		var r := _size(pc.r)
		_put(b, hash(["leaf shade", r]), (pc.p as Vector2) + Vector2(1.6, 2.0), pc.rot, _build_leaf_shade.bind(r))
	for pc: Dictionary in sign.pieces:
		var col := _pick(cols, float(pc["var"]))
		var r := _size(pc.r)
		_put(b, hash(["leaf", r, col]), pc.p, pc.rot, _build_leaf.bind(r, col))
	if b != c:
		b.flush()


# One piece of a name, drawn round the origin by `lay` and kept with the piece
# (`pass_n`: its shadow, then itself): put down where it lies, turned with it as
# it is kicked, and drawn afresh once it has turned enough for the light on it
# to be wrong, or been trodden to another size.
const PIECE_TURN := 0.2


static func _lay_piece(c: Object, pc: Dictionary, pass_n: int, lay: Callable) -> void:
	var b: ShapeBatch = c if c is ShapeBatch else ShapeBatch.new(c as CanvasItem)
	var rot: float = pc.get("rot", 0.0)
	# still falling into place: kept at its full size and put down smaller, and
	# not built until it starts to fall, or one frame builds them all
	var grow: float = pc.get("grow", 1.0)
	if grow <= 0.01:
		return
	var now_r: float = pc.r
	pc.r = pc.get("full_r", now_r)
	var shape := [pc.r, pc.get("size", 1.0), Shade.light, b.lod]
	var kept: Array = pc.get(pass_n, [])
	if kept.is_empty() or kept[1] != shape or absf(angle_difference(kept[0], rot)) > PIECE_TURN:
		var rec := ShapeBatch.new()
		rec.lod = b.lod
		lay.call(rec)
		kept = [rot, shape, rec]
		pc[pass_n] = kept
	pc.r = now_r
	(kept[2] as ShapeBatch).place(b, Transform2D(rot - float(kept[0]), Vector2(grow, grow), 0.0, pc.p))
	if b != c:
		b.flush()


# What lies still under a name's pieces, recorded with the sign the first time.
static func _under(c: Object, sign: Dictionary, what: String, lay: Callable) -> void:
	if not c is ShapeBatch:
		lay.call(c)
		return
	if not sign.has(what):
		var rec := ShapeBatch.new()
		rec.lod = (c as ShapeBatch).lod
		lay.call(rec)
		sign[what] = rec
	(sign[what] as ShapeBatch).append_to(c)


# A piece drawn once for each size and colour and put down at its own turn: a
# name is a couple of hundred of them, laid thirty times a second while they
# fall into place or somebody walks through them.
static func _put(b: ShapeBatch, key: int, p: Vector2, rot: float, build: Callable) -> void:
	b.rigid(key, p, Vector2.from_angle(rot), build, true, 1)


static func _size(r: float) -> float:
	return maxf(0.05, snappedf(r, 0.25))


static func _build_leaf_shade(b: ShapeBatch, _f: Vector2, r: float) -> void:
	b.polygon(_leaf(Vector2.ZERO, 0.0, r * 1.05), Color(0, 0, 0, 0.16))


static func _build_leaf(b: ShapeBatch, _f: Vector2, r: float, col: Color) -> void:
	b.polygon(_leaf(Vector2.ZERO, 0.0, r * 1.08), col.darkened(0.42))
	b.polygon(_leaf(Vector2.ZERO, 0.0, r), col)
	b.polygon(_leaf(Vector2.RIGHT.orthogonal() * r * 0.12, 0.0, r * 0.62), col.lightened(0.10))
	b.line(Vector2(-r * 0.95, 0.0), Vector2(r * 0.95, 0.0), col.darkened(0.40), maxf(1.0, r * 0.12))
	b.line(Vector2(-r * 0.95, 0.0), Vector2(-r * 1.35, 0.0) + Vector2.RIGHT.orthogonal() * r * 0.18, col.darkened(0.45), maxf(1.0, r * 0.12))


# an almond-shaped leaf `r` long either side of `p`, turned to `rot`
static func _leaf(p: Vector2, rot: float, r: float) -> PackedVector2Array:
	var ax := Vector2.from_angle(rot)
	var ay := ax.orthogonal()
	var out := PackedVector2Array()
	for i in range(9):
		var t := float(i) / 8.0
		out.append(p + ax * lerpf(-r, r * 1.1, t) - ay * r * 0.56 * pow(sin(PI * t), 0.75))
	for i in range(7, 0, -1):
		var t := float(i) / 8.0
		out.append(p + ax * lerpf(-r, r * 1.1, t) + ay * r * 0.56 * pow(sin(PI * t), 0.75))
	return out


static func _feathers(c: Object, sign: Dictionary, _h: float) -> void:
	# the zoo palms' parakeets have been moulting: green feathers with a pale
	# shaft and a yellow-green underside, each lying its own way, rotated by
	# hand so the whole name stays one batch
	var cols := [Color(0.18, 0.58, 0.22), Color(0.26, 0.66, 0.24), Color(0.14, 0.48, 0.24),
		Color(0.42, 0.70, 0.22), Color(0.20, 0.52, 0.36)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var col := _pick(cols, float(pc["var"]))
			var r: float = pc.r
			var p := Vector2.ZERO
			var ax := Vector2.from_angle(float(pc.rot))
			var ay := ax.orthogonal()
			var vane := PackedVector2Array([p - ax * r * 1.3, p - ax * r * 0.2 + ay * r * 0.8,
				p + ax * r * 1.0 + ay * r * 0.4, p + ax * r * 1.3, p + ax * r * 0.3 - ay * r * 0.75,
				p - ax * r * 0.9 - ay * r * 0.4])
			var shadow := PackedVector2Array()
			for v in vane:
				shadow.append(v + Vector2(0.8, 1.0))
			on.draw_colored_polygon(shadow, Color(0, 0, 0, 0.13))
			on.draw_colored_polygon(vane, col)
			on.draw_colored_polygon(PackedVector2Array([p - ax * r * 0.2 - ay * r * 0.1, p + ax * r * 0.9 + ay * r * 0.1,
				p + ax * r * 0.3 - ay * r * 0.5]), Color(0.78, 0.86, 0.34))
			on.draw_line(p - ax * r * 1.5, p + ax * r * 1.25, Color(0.08, 0.30, 0.16), 1.2))


static func _casings(c: Object, sign: Dictionary, _h: float) -> void:
	# spent firework casings from the night before: short cardboard tubes in
	# red, yellow and blue paper, each with a charred, split end, lying every
	# which way. Rotated by hand so the whole name stays one batch.
	var cols := [Color(0.82, 0.16, 0.12), Color(0.94, 0.74, 0.18), Color(0.20, 0.36, 0.72),
		Color(0.70, 0.12, 0.14), Color(0.92, 0.48, 0.14)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var col := _pick(cols, float(pc["var"]))
			var r: float = pc.r
			var p := Vector2.ZERO
			var ax := Vector2.from_angle(float(pc.rot))
			var ay := ax.orthogonal()
			var a := p - ax * r * 1.3
			var b := p + ax * r * 1.3
			var w := r * 0.55
			var sh := Vector2(0.8, 1.0)
			on.draw_colored_polygon(PackedVector2Array([a + ay * w + sh, b + ay * w + sh, b - ay * w + sh, a - ay * w + sh]), Color(0, 0, 0, 0.14))
			on.draw_colored_polygon(PackedVector2Array([a + ay * w, b + ay * w, b - ay * w, a - ay * w]), col)
			on.draw_colored_polygon(PackedVector2Array([a + ay * w * 0.35, b + ay * w * 0.35, b + ay * w * 0.8, a + ay * w * 0.8]), col.lightened(0.25))
			# the charred end, split open
			on.draw_colored_polygon(PackedVector2Array([b + ay * w * 1.2, b + ax * r * 0.45, b - ay * w * 1.2, b - ax * r * 0.1]), Color(0.10, 0.08, 0.08)))


static func _pipes(c: Object, sign: Dictionary, h: float) -> void:
	# sunflower seed shells, spat out the way a whole stand of fans does: little
	# black teardrops striped grey, most split open, each lying its own way.
	# Rotated by hand rather than with draw_set_transform, so the whole name
	# stays one batch on the sign layer instead of a draw call a shell.
	var cols := [Color(0.14, 0.13, 0.12), Color(0.22, 0.20, 0.18), Color(0.30, 0.28, 0.25)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var col := _pick(cols, float(pc["var"]))
			var r: float = pc.r
			var p := Vector2.ZERO
			var ax := Vector2.from_angle(float(pc.rot))
			var ay := ax.orthogonal()
			on.draw_colored_polygon(_shell(p + Vector2(0.6, 0.8), ax, ay, r), Color(0, 0, 0, 0.14))
			on.draw_colored_polygon(_shell(p, ax, ay, r), col)
			on.draw_line(p - ax * r * 0.8, p + ax * r * 1.1, Color(0.78, 0.76, 0.70, 0.85), 1.0)
			if float(pc["var"]) > 0.4:
				# split: the pale inside of the other half showing
				on.draw_colored_polygon(_shell(p + ay * r * 0.5 - ax * r * 0.2, ax, ay, r * 0.6), Color(0.86, 0.82, 0.70)))


# a seed shell's outline: a teardrop, blunt at the back, pointed at the front
static func _shell(p: Vector2, ax: Vector2, ay: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(8):
		var a := TAU * float(k) / 8.0
		var along := cos(a) * r * (1.4 if cos(a) > 0.0 else 1.0)
		pts.append(p + ax * along + ay * sin(a) * r * 0.5)
	return pts


static func _carnations(c: Object, sign: Dictionary, h: float) -> void:
	# a municipal flower bed with the name planted in it: a granite kerb round
	# a rectangle of dark soil and low ground cover, the letters a band of
	# foliage set with carnations (a stem, two leaves and a frilled head). On
	# the bare paving the heads blended into La Rambla's cream waves and the
	# word was hard to make out; on the bed every colour reads, and the
	# foliage keeps the letters when the flowers are kicked about.
	var cols := [Color(0.88, 0.16, 0.22), Color(0.96, 0.52, 0.64), Color(0.98, 0.96, 0.92),
		Color(0.94, 0.72, 0.20)]
	_under(c, sign, "bed_drawn", func(on: Object) -> void:
		_flower_planter(on, sign, h)
		_stroke(on, sign.lines, h * 0.24, Color(0.22, 0.44, 0.20))
		_stroke(on, sign.lines, h * 0.15, Color(0.33, 0.56, 0.27)))
	var b: ShapeBatch = c if c is ShapeBatch else ShapeBatch.new(c as CanvasItem)
	for pc: Dictionary in sign.pieces:
		var r := _size(pc.r)
		_put(b, hash(["carnation stem", r]), pc.p, pc.rot, _build_stem.bind(r))
	for pc: Dictionary in sign.pieces:
		var r := _size(pc.r)
		var col := _pick(cols, float(pc["var"]))
		_put(b, hash(["carnation shade", r]), (pc.p as Vector2) + Vector2(1.2, 1.5), 0.0, _build_flower_shade.bind(r))
		_put(b, hash(["carnation", r, col]), pc.p, pc.rot, _build_carnation.bind(r, col))
	if b != c:
		b.flush()


static func _build_stem(b: ShapeBatch, _f: Vector2, r: float) -> void:
	b.line(Vector2.ZERO, Vector2(-r * 2.4, 0.0), Color(0.30, 0.50, 0.24), 1.8)
	b.line(Vector2(-r * 1.2, 0.0), Vector2(-r * 1.2, 0.0) + Vector2.from_angle(0.9) * r * 0.9, Color(0.30, 0.50, 0.24), 1.4)


static func _build_flower_shade(b: ShapeBatch, _f: Vector2, r: float) -> void:
	b.circle(Vector2.ZERO, r * 0.8, Color(0, 0, 0, 0.18))


static func _build_carnation(b: ShapeBatch, _f: Vector2, r: float, col: Color) -> void:
	for k in range(6):
		b.circle(Vector2.from_angle(TAU * float(k) / 6.0) * r * 0.45, r * 0.45, col)
	b.circle(Vector2.ZERO, r * 0.4, col.darkened(0.2))


# the planter a flower name lies in: its kerb, soil and ground cover, round
# the strokes' extent
const PLANTER_PAD := 0.42          # cap heights of bed round the letters


static func _flower_planter(c: Object, sign: Dictionary, h: float) -> void:
	# a sign sharing the bed of the one above it lies in that one's
	if bool(sign.get("bed_shared", false)):
		return
	var r := planter_rect(sign)
	if r.size.x <= 0.0:
		return
	var kerb := maxf(5.0, h * 0.14)
	c.draw_rect(Rect2(r.position + Vector2(3.0, 4.0), r.size).grow(kerb), Color(0.05, 0.05, 0.08, 0.24))
	c.draw_rect(r.grow(kerb), Color(0.66, 0.63, 0.58))
	c.draw_rect(Rect2(r.position - Vector2(kerb, kerb), Vector2(r.size.x + kerb * 2.0, 2.5)), Color(0.80, 0.78, 0.73))
	c.draw_rect(r, Color(0.27, 0.20, 0.14))
	# the ground cover: low clumps over the soil, a hash of the bed's own
	var key: float = sign.key
	# fine and low against the soil, so it reads as a texture and the letters
	# keep the contrast
	var n := int(r.size.x * r.size.y / (h * h * 0.05))
	for i in range(n):
		var q := r.position + Vector2(_h(i, key, 70.0) * r.size.x, _h(i, key, 71.0) * r.size.y)
		var cr := maxf(1.6, h * (0.025 + 0.02 * _h(i, key, 72.0)))
		c.draw_circle(q, cr, Color(0.30, 0.26, 0.16).lerp(Color(0.24, 0.30, 0.17), _h(i, key, 73.0)))


# What a name lies on where its own material vanishes into the ground, the
# way the place would show it: Tibidabo's bulbs on the fairground's marquee
# board, La Castanyada's chestnuts on the seller's newspaper, and on a paved
# walk a flat panel of the street's own tiles (TILE_TONES). Only where the
# backing is a thing the place would have: a patch of darker ground under a
# name reads as a stain, not a frame.
# Round the strokes' extent, as a flower bed is (planter_rect).
const BACKINGS := {"bulbs": "board", "chestnuts": "newspaper", "pastries": "timber", "cheeses": "timber",
	"stubs": "tiles",
	"bagtags": "tiles", "pebbles": "tiles", "pintxos": "tiles", "casings": "tiles", "cascade": "tiles",
	"tickets": "tiles", "brollies": "tiles", "scarf": "tiles", "puddle": "tiles", "pegs": "tiles",
	"fronds": "tiles", "seaglass": "tiles", "tesserae": "tiles"}
# a tile panel in the walk's own paving: [field, border course, joints], each
# the street's tone a shade off so the panel lies in it, not on it
const WARM_TILE := [Color(0.80, 0.73, 0.67), Color(0.70, 0.62, 0.57), Color(0.66, 0.59, 0.55)]
const GRANITE_TILE := [Color(0.74, 0.73, 0.71), Color(0.62, 0.61, 0.60), Color(0.56, 0.55, 0.54)]
# a dark slate for pieces lighter than their street, a pale terrazzo for
# dark ones (the brollies' navy and red)
const PALE_TILE := [Color(0.84, 0.83, 0.80), Color(0.72, 0.71, 0.68), Color(0.66, 0.65, 0.62)]
const DARK_TILE := [Color(0.30, 0.31, 0.34), Color(0.24, 0.25, 0.28), Color(0.21, 0.22, 0.25)]
const SANDSTONE_TILE := [Color(0.82, 0.76, 0.64), Color(0.70, 0.64, 0.54), Color(0.64, 0.58, 0.49)]
const TILE_TONES := {
	"pastries": WARM_TILE, "pintxos": DARK_TILE, "casings": GRANITE_TILE, "tickets": GRANITE_TILE,
	"brollies": PALE_TILE, "scarf": GRANITE_TILE, "puddle": GRANITE_TILE, "pegs": DARK_TILE,
	"cascade": SANDSTONE_TILE, "fronds": SANDSTONE_TILE,
	# the fairground's ticket stubs on the dark tiles by the turnstiles
	"stubs": [Color(0.22, 0.27, 0.33), Color(0.17, 0.21, 0.26), Color(0.15, 0.18, 0.22)],
	# pale pieces want a darker field: the terminal's terrazzo, the river
	# path's slate, Sitges' terracotta
	"bagtags": [Color(0.46, 0.48, 0.52), Color(0.37, 0.39, 0.43), Color(0.33, 0.35, 0.39)],
	"pebbles": [Color(0.24, 0.27, 0.30), Color(0.19, 0.22, 0.25), Color(0.17, 0.19, 0.22)],
	"seaglass": [Color(0.66, 0.47, 0.38), Color(0.56, 0.39, 0.31), Color(0.50, 0.35, 0.28)],
}
# a backing sits a little tighter under the letters than a bed, clear of the
# gloss below
const BACKING_PAD := 0.30


# a rounded rectangle's outline, clockwise from the top-left corner's start,
# closed (the first point again at the end), turned `ang` round its centre
static func _rr_loop(r: Rect2, rad: float, ang := 0.0) -> PackedVector2Array:
	rad = clampf(rad, 0.0, minf(r.size.x, r.size.y) * 0.5)
	var seg := 6
	var out := PackedVector2Array()
	var ks := [Vector2(r.end.x - rad, r.position.y + rad), r.end - Vector2(rad, rad),
		Vector2(r.position.x + rad, r.end.y - rad), r.position + Vector2(rad, rad)]
	for k in range(4):
		for i in range(seg + 1):
			var t := -PI * 0.5 + (float(k) + float(i) / float(seg)) * PI * 0.5
			out.append((ks[k] as Vector2) + Vector2.from_angle(t) * rad)
	out.append(out[0])
	if ang != 0.0:
		var ctr := r.get_center()
		for i in range(out.size()):
			out[i] = ctr + (out[i] - ctr).rotated(ang)
	return out


# a rounded rectangle, filled, its edge feathering out to nothing over
# `feather`: a damp patch, a shadow. One gradient, no rings (ShapeBatch.band).
static func _soft_rr(c: Object, r: Rect2, rad: float, feather: float, col: Color, ang := 0.0) -> void:
	var inner := _rr_loop(r, rad, ang)
	c.polygon(inner.slice(0, inner.size() - 1), col)
	if feather <= 0.0:
		return
	var outer := _rr_loop(r.grow(feather), rad + feather, ang)
	var pts := inner.duplicate()
	pts.append_array(outer)
	c.band(pts, inner.size(), col, PackedFloat32Array([1.0, 0.0]))


static func _rr(c: Object, r: Rect2, rad: float, col: Color, ang := 0.0) -> void:
	var loop := _rr_loop(r, rad, ang)
	c.polygon(loop.slice(0, loop.size() - 1), col)


# a point `u` (0..1) of the way round a rectangle's edge, clockwise from the top-left
static func _perim(r: Rect2, u: float) -> Vector2:
	var per := (r.size.x + r.size.y) * 2.0 * u
	if per < r.size.x:
		return Vector2(r.position.x + per, r.position.y)
	if per < r.size.x + r.size.y:
		return Vector2(r.end.x, r.position.y + per - r.size.x)
	if per < r.size.x * 2.0 + r.size.y:
		return Vector2(r.end.x - (per - r.size.x - r.size.y), r.end.y)
	return Vector2(r.position.x, r.end.y - (per - r.size.x * 2.0 - r.size.y))


# the shadow under something lying on the ground: soft, a little down-right
static func _lying_shadow(c: Object, r: Rect2, rad: float, h: float, ang := 0.0) -> void:
	_soft_rr(c, Rect2(r.position + Vector2(h * 0.05, h * 0.08), r.size), rad, h * 0.22,
		Color(0.04, 0.04, 0.07, 0.26), ang)


# what a sign lies on: its own (a gate's words, set by main) or its material's
static func backing_of(sign: Dictionary) -> String:
	return String(sign.get("backing", BACKINGS.get(String(sign.mat), "")))


static func _backing(c: Object, sign: Dictionary, h: float) -> void:
	var style := backing_of(sign)
	if style == "" or bool(sign.get("bed_shared", false)):
		return
	var r := planter_rect(sign)
	if r.size.x <= 0.0:
		return
	# tighter than a bed: the strokes' extent at BACKING_PAD
	r = r.grow(-float(sign.h) * (PLANTER_PAD - BACKING_PAD))
	var key: float = sign.key
	match style:
		"board":
			# the fairground's marquee: a dark board in an old-gold frame, its
			# bulbs evenly round the frame
			var fr := maxf(4.0, h * 0.11)
			var o := r.grow(fr)
			_lying_shadow(c, o, h * 0.12, h)
			_rr(c, o, h * 0.12, Color(0.50, 0.35, 0.17))
			_rr(c, r, h * 0.06, Color(0.15, 0.09, 0.12))
			var ring := r.grow(fr * 0.5)
			var n := int((ring.size.x + ring.size.y) * 2.0 / (h * 0.34))
			for i in range(n):
				var q := _perim(ring, float(i) / float(n))
				c.circle(q, fr * 0.34, Color(0.30, 0.20, 0.10))
				c.circle(q, fr * 0.24, Color(1.0, 0.86, 0.56))
		"tiles":
			# flat in the pavement: a field of plain square tiles, a shade paler
			# than the street, inside a border course of darker ones, the joints
			# fine. Nothing raised, nothing casting a shadow.
			var t := h * 0.95
			var bw := maxf(4.0, h * 0.16)
			var o := r.grow(bw)
			var tones: Array = sign.get("tones", TILE_TONES.get(String(sign.mat), WARM_TILE))
			var joint: Color = tones[2]
			var edge: Color = tones[1]
			var field: Color = tones[0]
			c.rect(o, joint)
			# the border course, tile by tile
			var n := maxi(1, int(round(o.size.x / (bw * 3.0))))
			var step := o.size.x / float(n)
			for i in range(n):
				var x := o.position.x + step * float(i)
				for y in [o.position.y, r.end.y]:
					c.rect(Rect2(x + 1.0, y + 1.0, step - 2.0, bw - 2.0),
						edge.lerp(edge.lightened(0.05), _h(i, key, 95.0 + y)))
			var m := maxi(1, int(round(r.size.y / (bw * 3.0))))
			var vs := r.size.y / float(m)
			for j in range(m):
				var y2 := r.position.y + vs * float(j)
				for x2 in [o.position.x, r.end.x]:
					c.rect(Rect2(x2 + 1.0, y2 + 1.0, bw - 2.0, vs - 2.0),
						edge.lerp(edge.lightened(0.05), _h(j, key, 97.0 + x2)))
			# the field: whole squares, the last row and column cut to fit
			var cols := maxi(1, int(round(r.size.x / t)))
			var rows := maxi(1, int(round(r.size.y / t)))
			var tw := r.size.x / float(cols)
			var th := r.size.y / float(rows)
			for j in range(rows):
				for i in range(cols):
					var k := j * cols + i
					c.rect(Rect2(r.position.x + tw * float(i) + 0.8, r.position.y + th * float(j) + 0.8, tw - 1.6, th - 1.6),
						field.lerp(field.lightened(0.05), _h(k, key, 99.0)))
		"timber":
			# a trader's board laid down: Vic's cheese board, Sarrià's bakery
			# board. Planks across, a darker rim, the grain faint, so the
			# goods read on it as they do on the stall
			var fr := maxf(3.0, h * 0.08)
			var o := r.grow(fr)
			_lying_shadow(c, o, h * 0.06, h)
			_rr(c, o, h * 0.06, Color(0.27, 0.17, 0.10))
			var n := maxi(2, int(round(r.size.y / (h * 0.42))))
			var ph := r.size.y / float(n)
			for j in range(n):
				var pr := Rect2(r.position.x, r.position.y + ph * float(j) + 0.8, r.size.x, ph - 1.6)
				var tone := Color(0.44, 0.29, 0.17).lerp(Color(0.52, 0.35, 0.21), _h(j, key, 120.0))
				c.rect(pr, tone)
				for g: float in [0.3, 0.72]:
					var gy := pr.position.y + pr.size.y * g
					var wob := (_h(j, key, 121.0 + g) - 0.5) * ph * 0.2
					c.line(Vector2(pr.position.x + h * 0.15, gy), Vector2(pr.end.x - h * 0.15, gy + wob),
						Color(0.33, 0.21, 0.12, 0.45), maxf(1.0, h * 0.02))
				# a nail at each end of the plank
				for nx: float in [pr.position.x + h * 0.12, pr.end.x - h * 0.12]:
					c.circle(Vector2(nx, pr.get_center().y), maxf(1.2, h * 0.025), Color(0.62, 0.60, 0.56))
		"newspaper":
			# the chestnut seller's newspaper: two sheets, a little crooked, the
			# print faint so the chestnuts read over it
			var under := Rect2(r.position + Vector2(h * 0.3, h * 0.12), r.size).grow(h * 0.05)
			_lying_shadow(c, under, 2.0, h, 0.035)
			_rr(c, under, 2.0, Color(0.80, 0.77, 0.69), 0.035)
			_lying_shadow(c, r, 2.0, h, -0.015)
			_rr(c, r, 2.0, Color(0.88, 0.85, 0.77), -0.015)
			var ctr := r.get_center()
			var ink := Color(0.50, 0.48, 0.44, 0.32)
			var w := maxf(1.4, h * 0.03)
			# a headline across the top, then columns of print
			var hy := r.position.y + h * 0.22
			c.line(ctr + (Vector2(r.position.x + h * 0.25, hy) - ctr).rotated(-0.015),
				ctr + (Vector2(r.end.x - h * 0.25, hy) - ctr).rotated(-0.015), Color(ink, 0.45), h * 0.09)
			var col_w := h * 1.1
			var cx := r.position.x + h * 0.25
			while cx + col_w * 0.6 < r.end.x:
				var ly := hy + h * 0.2
				while ly < r.end.y - h * 0.15:
					var a2 := Vector2(cx, ly)
					var b2 := Vector2(minf(cx + col_w * 0.85, r.end.x - h * 0.2), ly)
					c.line(ctr + (a2 - ctr).rotated(-0.015), ctr + (b2 - ctr).rotated(-0.015), ink, w)
					ly += h * 0.12
				cx += col_w


static func _flowerbed(c: Object, sign: Dictionary, h: float) -> void:
	# the planting in a municipal flowerbed; shoved plants spring back
	var cols := [Color(0.92, 0.22, 0.24), Color(0.98, 0.84, 0.26), Color(0.98, 0.96, 0.92),
		Color(0.84, 0.40, 0.72)]
	for pc: Dictionary in sign.pieces:
		c.draw_circle(pc.p, float(pc.r) * 0.8, Color(0.33, 0.55, 0.26))
	for pc: Dictionary in sign.pieces:
		if float(pc["var"]) < 0.35:
			continue
		var p: Vector2 = (pc.p as Vector2) + Vector2.from_angle(float(pc.rot)) * float(pc.r) * 0.3
		c.draw_circle(p, h * 0.03, _pick(cols, fmod(float(pc["var"]) * 7.3, 1.0)))
		c.draw_circle(p, h * 0.011, Color(0.98, 0.84, 0.3))


static func _sand(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# sand blown and swept into letters on the paving: a pale drift along
	# each stroke with a grainy edge, the heaps low mounds lit on the sun's
	# side with only a soft contact shadow (sand has no dark rim), and loose
	# grains round them. A paw spreads a heap flat, paler and wider, and kicks
	# its grains further out.
	var sand := Color(0.93, 0.85, 0.66)
	var lit := Color(0.99, 0.94, 0.80)
	var damp := Color(0.80, 0.70, 0.52)
	_stroke(c, sign.lines, h * 0.30, Color(sand.r, sand.g, sand.b, 0.22))
	_stroke(c, sign.lines, h * 0.18, Color(sand.r, sand.g, sand.b, 0.30))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var s: float = pc.size
			var r: float = float(pc.r) * (1.35 - 0.35 * s)
			on.draw_circle(Vector2.ZERO + light * r * 0.35 * s, r * 1.05, Color(0.42, 0.34, 0.22, 0.16 * s)))
	for i in range(sign.pieces.size()):
		var pc: Dictionary = sign.pieces[i]
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var s: float = pc.size
			var r: float = float(pc.r) * (1.35 - 0.35 * s)
			var p := Vector2.ZERO
			var a := 0.55 + 0.45 * s
			on.draw_circle(p, r, Color(sand.r, sand.g, sand.b, a).lerp(Color(damp.r, damp.g, damp.b, a), 0.25 * float(pc["var"])))
			on.draw_circle(p - light * r * 0.32 * s, r * 0.58, Color(lit.r, lit.g, lit.b, 0.75 * s))
			# loose grains about the heap, flung wider once it is spread
			var spread := r * (1.25 + 0.9 * (1.0 - s))
			for k in range(3):
				var g := Vector2.from_angle(TAU * _h(i, float(sign.key), 50.0 + float(k))) * spread * (0.8 + 0.4 * _h(i, float(sign.key), 60.0 + float(k)))
				var gc := lit if k == 0 else damp
				on.draw_circle(p + g, maxf(1.1, r * 0.16), Color(gc.r, gc.g, gc.b, 0.7)))


static func _puddle(c: Object, lines: Array, h: float, key: float, t: float, light: Vector2) -> void:
	# the rain has pooled in the letters: dark water, the sky along one edge,
	# and drops landing in it
	_stroke(c, lines, h * 0.19, Color(0.18, 0.21, 0.26, 0.5), Vector2(0, 1.5))
	_stroke(c, lines, h * 0.16, Color(0.34, 0.40, 0.48, 0.88))
	_stroke(c, lines, h * 0.06, Color(0.74, 0.82, 0.90, 0.45), -light * h * 0.04)
	var pts := Letters.points(lines, h * 0.5)
	for i in range(pts.size()):
		var ph := fmod(t * 0.7 + _h(i, key, 9.0), 1.0)
		c.draw_arc(pts[i], h * (0.02 + ph * 0.09), 0, TAU, 14, Color(0.85, 0.9, 0.95, 0.45 * (1.0 - ph)), 1.2)


static func _fruit(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# a crate's worth tipped out along the letters: oranges, lemons, apples.
	# They roll, and a good shove sends one a long way.
	var kinds := [[Color(0.96, 0.56, 0.12), 1.0], [Color(0.96, 0.86, 0.26), 0.8],
		[Color(0.78, 0.14, 0.12), 0.95], [Color(0.52, 0.72, 0.20), 0.95]]
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(2, 2.5), float(pc.r), Color(0, 0, 0, 0.2))
	for pc: Dictionary in sign.pieces:
		var kind: Array = kinds[int(float(pc["var"]) * kinds.size()) % kinds.size()]
		var col: Color = kind[0]
		var r: float = float(pc.r) * float(kind[1])
		var p: Vector2 = pc.p
		c.draw_circle(p, r, col)
		c.draw_circle(p - light * r * 0.35, r * 0.32, col.lightened(0.35))
		# the stalk turns as it rolls
		var sd := Vector2.from_angle(float(pc.rot))
		c.draw_line(p + sd * r * 0.55, p + sd * r * 0.95, Color(0.30, 0.45, 0.18), 1.6)


static func _sticks(c: Object, sign: Dictionary, h: float) -> void:
	# twigs laid end to end along the strokes, the odd one forked
	for pc: Dictionary in sign.pieces:
		var half := Vector2.from_angle(float(pc.rot)) * float(pc.len) * 0.5
		var p: Vector2 = pc.p
		var col := Color(0.70, 0.60, 0.46).lerp(Color(0.80, 0.72, 0.58), float(pc["var"]))
		c.draw_line(p - half + Vector2(2, 2), p + half + Vector2(2, 2), Color(0, 0, 0, 0.3), h * 0.09)
		c.draw_line(p - half, p + half, Color(0.26, 0.19, 0.12), h * 0.1)
		c.draw_line(p - half * 0.98, p + half * 0.98, col, h * 0.07)
		c.draw_line(p - half * 0.9 - Vector2(0, h * 0.012), p + half * 0.9 - Vector2(0, h * 0.012), col.lightened(0.3), h * 0.02)
		if float(pc["var"]) > 0.7:
			c.draw_line(p, p + half.rotated(0.7) * 0.7, Color(0.26, 0.19, 0.12), h * 0.05)
			c.draw_line(p, p + half.rotated(0.7) * 0.7, col, h * 0.03)


static func _cones(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# traffic cones set out in letters. From above an upright cone is a
	# square foot, an orange ring and a white band; knocked over, it lies on
	# its side pointing the way it was hit.
	for pc: Dictionary in sign.pieces:
		var p: Vector2 = pc.p
		var r: float = pc.r
		if bool(pc.up):
			c.draw_circle(p + light * r * 0.9, r * 0.9, Color(0, 0, 0, 0.18))
			c.draw_set_transform(p, float(pc.rot) * 0.1, Vector2.ONE)
			# the foot only peeks out round the cone: a full dark square per cone
			# turned a word into a black smudge with orange spots in it
			c.draw_rect(Rect2(-r * 0.86, -r * 0.86, r * 1.72, r * 1.72), Color(0.16, 0.16, 0.17))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c.draw_circle(p, r * 0.84, Color(0.96, 0.42, 0.10))
			c.draw_arc(p, r * 0.5, 0, TAU, 14, Color(0.96, 0.96, 0.94), r * 0.2)
			c.draw_circle(p, r * 0.22, Color(0.98, 0.56, 0.20))
		else:
			var dir := Vector2.from_angle(float(pc.rot))
			var side := dir.orthogonal()
			var base := p - dir * r * 1.1
			var tip := p + dir * r * 1.3
			c.draw_colored_polygon(PackedVector2Array([base + side * r * 0.85 + Vector2(2, 2),
				tip + Vector2(2, 2), base - side * r * 0.85 + Vector2(2, 2)]), Color(0, 0, 0, 0.18))
			c.draw_colored_polygon(PackedVector2Array([base + side * r * 0.85, tip, base - side * r * 0.85]),
				Color(0.96, 0.42, 0.10))
			var m0 := base.lerp(tip, 0.35)
			var m1 := base.lerp(tip, 0.55)
			c.draw_colored_polygon(PackedVector2Array([m0 + side * r * 0.56, m1 + side * r * 0.39,
				m1 - side * r * 0.39, m0 - side * r * 0.56]), Color(0.96, 0.96, 0.94))
			c.draw_line(base + side * r, base - side * r, Color(0.16, 0.16, 0.17), r * 0.35)


static func _chestnuts(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# roast chestnuts from the stall, set out in letters
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.r), Color(0, 0, 0, 0.22))
	# a thin warm rim under every nut first, so no nut covers its neighbour's
	# and a dark shell still has an edge on a festival night
	for pc: Dictionary in sign.pieces:
		c.draw_circle(pc.p, float(pc.r) * 1.12, Color(0.96, 0.78, 0.48))
	for pc: Dictionary in sign.pieces:
		var p: Vector2 = pc.p
		var r: float = pc.r
		var ax := Vector2.from_angle(float(pc.rot))
		c.draw_circle(p, r, Color(0.56, 0.28, 0.12))
		# roasted: the scored cross split open on the golden flesh, turning
		# with the nut as it rolls
		c.draw_line(p - ax * r * 0.55, p + ax * r * 0.55, Color(0.98, 0.82, 0.42), r * 0.42)
		c.draw_line(p - ax.orthogonal() * r * 0.4, p + ax.orthogonal() * r * 0.4, Color(0.98, 0.82, 0.42), r * 0.3)
		c.draw_circle(p - light * r * 0.5, r * 0.2, Color(0.86, 0.60, 0.36))


static func _plate(c: Object, sign: Dictionary, h: float) -> void:
	# letters cut from rusted sheet with a torch: a scorched edge, rust on the
	# face, and a rivet at each end
	for pc: Dictionary in sign.pieces:
		var half := Vector2.from_angle(float(pc.rot)) * float(pc.len) * 0.5
		var p: Vector2 = pc.p
		c.draw_line(p - half + Vector2(2, 2), p + half + Vector2(2, 2), Color(0, 0, 0, 0.25), h * 0.16)
		c.draw_line(p - half, p + half, Color(0.20, 0.12, 0.08), h * 0.16)
		c.draw_line(p - half * 0.97, p + half * 0.97, Color(0.54, 0.29, 0.15), h * 0.12)
		c.draw_circle(p + half * 0.3, h * 0.025, Color(0.70, 0.40, 0.18) if float(pc["var"]) > 0.5 else Color(0.38, 0.20, 0.11))
		for e in [-0.8, 0.8]:
			c.draw_circle(p + half * e, h * 0.03, Color(0.62, 0.62, 0.60))


static func _trencadis(c: Object, lines: Array, h: float, key: float) -> void:
	# trencadis: broken tile set in white mortar, cobalt and turquoise and
	# yellow, every shard its own odd shape. Set in, so it stays.
	_stroke(c, lines, h * 0.19, Color(0.90, 0.88, 0.82))
	var pts := Letters.points(lines, h * 0.065)
	var cols := [Color(0.12, 0.30, 0.70), Color(0.18, 0.62, 0.70), Color(0.34, 0.62, 0.30),
		Color(0.96, 0.80, 0.24), Color(0.92, 0.50, 0.18), Color(0.97, 0.96, 0.92)]
	for i in range(pts.size()):
		var poly := PackedVector2Array()
		var sides := 3 + int(_h(i, key, 27.0) * 3.0)
		var rot := _h(i, key, 28.0) * TAU
		for k in range(sides):
			var a := rot + TAU * float(k) / float(sides)
			poly.append(pts[i] + Vector2(cos(a), sin(a)) * h * (0.036 + _h(i * 7 + k, key, 29.0) * 0.028))
		c.draw_colored_polygon(poly, _pick(cols, _h(i, key, 26.0)))


static func _suds(c: Object, sign: Dictionary, h: float, t: float) -> void:
	# soap foam after the sweeper, in bubbles; run through and they pop
	for pc: Dictionary in sign.pieces:
		if not bool(pc.alive):
			continue
		var rr: float = float(pc.r) * (0.5 + float(pc["var"])) * (0.9 + 0.1 * sin(t * 1.5 + float(pc.rot)))
		c.draw_circle(pc.p, rr, Color(0.96, 0.98, 1.0, 0.72))
		c.draw_circle((pc.p as Vector2) - Vector2(rr, rr) * 0.35, rr * 0.3, Color(1, 1, 1, 0.9))


static func _prints(c: Object, lines: Array, h: float, light: Vector2) -> void:
	# snow: she has walked the letters out herself, left and right of the
	# line, and trodden a shallow track along them: its blue shade is what
	# makes the word read on white
	_stroke(c, lines, h * 0.30, Color(0.56, 0.65, 0.82, 0.30))
	_stroke(c, lines, h * 0.18, Color(0.48, 0.57, 0.78, 0.28))
	var n := 0
	for pl: PackedVector2Array in lines:
		var pts := Letters.points([pl], h * 0.15)
		for i in range(pts.size()):
			n += 1
			var dir := Vector2.DOWN
			if pts.size() > 1:
				var a := pts[maxi(0, i - 1)]
				var b := pts[mini(pts.size() - 1, i + 1)]
				if a.distance_to(b) > 0.1:
					dir = (b - a).normalized()
			var side := 1.0 if n % 2 == 0 else -1.0
			_paw(c, pts[i] + dir.orthogonal() * side * h * 0.05, dir, h * 0.085, light)


static func _paw(c: Object, at: Vector2, dir: Vector2, s: float, light: Vector2) -> void:
	var hollow := Color(0.30, 0.37, 0.54, 0.92)
	var lip := Color(1, 1, 1, 0.8)
	var side := dir.orthogonal()
	c.draw_circle(at + light * s * 0.25, s * 0.55, lip)
	c.draw_circle(at, s * 0.5, hollow)
	for k in range(4):
		var off := dir * s * 0.75 + side * s * (float(k) - 1.5) * 0.42 - dir * absf(float(k) - 1.5) * s * 0.18
		c.draw_circle(at + off + light * s * 0.12, s * 0.22, lip)
		c.draw_circle(at + off, s * 0.19, hollow)


# --- the walks' own things ------------------------------------------------------

# a piece's outline turned to its own angle by hand: one batch, no transforms
static func _oval(p: Vector2, rot: float, rx: float, ry: float, n := 10) -> PackedVector2Array:
	var ax := Vector2.from_angle(rot)
	var ay := ax.orthogonal()
	var pts := PackedVector2Array()
	for k in range(n):
		var a := TAU * float(k) / float(n)
		pts.append(p + ax * cos(a) * rx + ay * sin(a) * ry)
	return pts


static func _box(p: Vector2, rot: float, hx: float, hy: float) -> PackedVector2Array:
	var ax := Vector2.from_angle(rot) * hx
	var ay := Vector2.from_angle(rot).orthogonal() * hy
	return PackedVector2Array([p - ax - ay, p + ax - ay, p + ax + ay, p - ax + ay])


static func _pegs(c: Object, sign: Dictionary, h: float) -> void:
	# clothes pegs dropped off El Gòtic's washing lines: two halves and the
	# steel spring, in every colour a line of laundry has
	var cols := [Color(0.90, 0.20, 0.20), Color(0.18, 0.46, 0.86), Color(0.98, 0.80, 0.16),
		Color(0.22, 0.66, 0.36), Color(0.94, 0.94, 0.90)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_colored_polygon(_box((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.rot), r * 1.5, r * 0.55), Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var rot: float = pc.rot
		var col := _pick(cols, float(pc["var"]))
		var ay := Vector2.from_angle(rot).orthogonal()
		c.draw_colored_polygon(_box(p, rot, r * 1.5, r * 0.55), col.darkened(0.45))
		c.draw_colored_polygon(_box(p - ay * r * 0.16, rot, r * 1.4, r * 0.22), col)
		c.draw_colored_polygon(_box(p + ay * r * 0.16, rot, r * 1.4, r * 0.22), col.lightened(0.15))
		c.draw_circle(p - Vector2.from_angle(rot) * r * 0.2, r * 0.26, Color(0.78, 0.80, 0.82))


static func _tickets(c: Object, sign: Dictionary, h: float) -> void:
	# used tickets blown about the concourse: orange or magenta card, the black
	# magnetic stripe across it, the odd one clipped
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_colored_polygon(_box((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.rot), r * 1.25, r * 0.78), Color(0, 0, 0, 0.30))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var rot: float = pc.rot
		var ax := Vector2.from_angle(rot)
		var card := Color(0.96, 0.58, 0.16) if float(pc["var"]) > 0.3 else Color(0.84, 0.24, 0.50)
		c.draw_colored_polygon(_box(p, rot, r * 1.3, r * 0.82), Color(0.22, 0.14, 0.10))
		c.draw_colored_polygon(_box(p, rot, r * 1.2, r * 0.72), card)
		c.draw_colored_polygon(_box(p + ax * r * 0.55, rot, r * 0.2, r * 0.72), Color(0.12, 0.10, 0.10))
		if float(pc["var"]) > 0.6:
			c.draw_circle(p - ax * r * 0.5, r * 0.18, Color(0.22, 0.14, 0.10))


static func _stubs(c: Object, sign: Dictionary, h: float) -> void:
	# torn ride-ticket stubs on the park path: saffron and magenta halves, a
	# ragged edge where they were torn at the turnstile
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_box(Vector2.ZERO + Vector2(1.5, 2.0), float(pc.rot), r * 1.15, r * 0.7), Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			var card := Color(0.96, 0.72, 0.18) if float(pc["var"]) > 0.45 else Color(0.86, 0.22, 0.52)
			on.draw_colored_polygon(_box(p, rot, r * 1.15, r * 0.68), Color(0.22, 0.14, 0.10))
			on.draw_colored_polygon(_box(p, rot, r * 1.05, r * 0.58), card)
			# ragged tear
			on.draw_colored_polygon(_box(p + ax * r * 0.35, rot, r * 0.12, r * 0.58), Color(0.96, 0.94, 0.90))
			on.draw_circle(p - ax * r * 0.4, r * 0.14, Color(0.18, 0.16, 0.14)))


static func _brollies(c: Object, sign: Dictionary, _h: float) -> void:
	# umbrellas left behind at the top of the metro's stairs: furled, a
	# canopy in its colour round the shaft, the hooked handle, the tip
	const COLS: Array[Color] = [Color(0.16, 0.18, 0.24), Color(0.74, 0.16, 0.18), Color(0.18, 0.38, 0.62),
		Color(0.92, 0.70, 0.16), Color(0.30, 0.52, 0.34)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_colored_polygon(_box((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.rot), r * 1.4, r * 0.42), Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var rot: float = pc.rot
		var ax := Vector2.from_angle(rot)
		var ay := ax.orthogonal()
		var col: Color = COLS[int(float(pc["var"]) * 97.0) % COLS.size()]
		c.draw_colored_polygon(PackedVector2Array([p - ax * r * 1.2, p + ax * r * 0.7 - ay * r * 0.4,
			p + ax * r * 0.95, p + ax * r * 0.7 + ay * r * 0.4]), col)
		c.draw_line(p - ax * r * 0.9, p + ax * r * 0.6, col.lightened(0.3), maxf(1.0, r * 0.12))
		c.draw_line(p + ax * r * 0.95, p + ax * r * 1.3, Color(0.20, 0.16, 0.12), maxf(1.2, r * 0.18))
		c.draw_circle(p + ax * r * 1.3 + ay * r * 0.16, r * 0.17, Color(0.20, 0.16, 0.12))
		c.draw_circle(p - ax * r * 1.24, r * 0.08, Color(0.70, 0.70, 0.72))


static func _papers(c: Object, sign: Dictionary, _h: float) -> void:
	# the kiosk's newspapers blown off its rack: folded newsprint, a black
	# masthead bar, a column of grey type, the odd one with a red banner
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_box(Vector2.ZERO + Vector2(1.5, 2.0), float(pc.rot), r * 1.3, r * 0.9), Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			var ay := ax.orthogonal()
			var v := float(pc["var"])
			on.draw_colored_polygon(_box(p, rot, r * 1.32, r * 0.92), Color(0.40, 0.38, 0.34))
			on.draw_colored_polygon(_box(p, rot, r * 1.24, r * 0.84), Color(0.93, 0.91, 0.84))
			on.draw_colored_polygon(_box(p - ay * r * 0.56, rot, r * 1.1, r * 0.14), Color(0.10, 0.10, 0.10))
			on.draw_colored_polygon(_box(p + ay * r * 0.12 - ax * r * 0.4, rot, r * 0.5, r * 0.38), Color(0.62, 0.61, 0.58))
			on.draw_colored_polygon(_box(p + ay * r * 0.12 + ax * r * 0.45, rot, r * 0.5, r * 0.38), Color(0.70, 0.69, 0.66))
			if v > 0.65:
				on.draw_colored_polygon(_box(p - ay * r * 0.3, rot, r * 1.1, r * 0.1), Color(0.80, 0.16, 0.14)))


static func _pintxos(c: Object, sign: Dictionary, _h: float) -> void:
	# the name laid out in pintxos, as on a bar counter: a slice of bread
	# each, what is on it, the toothpick through it
	var tops: Array[Color] = [Color(0.96, 0.82, 0.30), Color(0.80, 0.18, 0.16), Color(0.62, 0.20, 0.14),
		Color(0.70, 0.46, 0.22), Color(0.34, 0.40, 0.24)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_box(Vector2.ZERO + Vector2(1.5, 2.0), float(pc.rot), r * 1.2, r * 0.85), Color(0, 0, 0, 0.26)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			var ay := ax.orthogonal()
			var v := float(pc["var"])
			on.draw_colored_polygon(_box(p, rot, r * 1.2, r * 0.85), Color(0.68, 0.48, 0.26))
			on.draw_colored_polygon(_box(p - ay * r * 0.06, rot, r * 1.08, r * 0.72), Color(0.88, 0.70, 0.42))
			var top: Color = tops[int(v * 5.0) % tops.size()]
			on.draw_colored_polygon(_box(p - ay * r * 0.1, rot, r * 0.8, r * 0.5), top)
			on.draw_colored_polygon(_box(p - ay * r * 0.22 - ax * r * 0.25, rot, r * 0.25, r * 0.16), top.lightened(0.3))
			on.draw_line(p + ay * r * 0.6 - ax * r * 0.2, p - ay * r * 1.25 + ax * r * 0.35, Color(0.86, 0.74, 0.52), maxf(1.0, r * 0.12)))


static func _oranges(c: Object, sign: Dictionary, _h: float) -> void:
	# bitter oranges dropped from the hospital's garden trees, with a leaf or two
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.r) * 1.05, Color(0, 0, 0, 0.26))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var rot: float = pc.rot
		var ax := Vector2.from_angle(rot)
		var v := float(pc["var"])
		c.draw_circle(p, r, Color(0.84, 0.42, 0.10))
		c.draw_circle(p - Vector2(r * 0.18, r * 0.18), r * 0.76, Color(0.96, 0.56, 0.16))
		c.draw_circle(p - Vector2(r * 0.35, r * 0.35), r * 0.26, Color(1.0, 0.78, 0.36))
		if v > 0.4:
			c.draw_line(p, p + ax * (r * 1.3), Color(0.24, 0.46, 0.20), maxf(1.4, r * 0.32))


const FLOAT_COLS: Array[Color] = [
	Color(0.80, 0.42, 0.22),  # terracotta net float
	Color(0.18, 0.62, 0.60),  # sea-glass turquoise float
	Color(0.88, 0.66, 0.24),  # painted saffron buoy
	Color(0.76, 0.62, 0.42),  # weathered cork float
]


static func _floats(c: Object, sign: Dictionary, _h: float) -> void:
	# Mediterranean fishing floats and cork bobbins washed up from the coves
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.r) * 1.08, Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var rot: float = pc.rot
		var ax := Vector2.from_angle(rot)
		var v := float(pc["var"])
		var col := FLOAT_COLS[int(v * 99.0) % FLOAT_COLS.size()]
		c.draw_circle(p, r, col.darkened(0.28))
		c.draw_circle(p - Vector2(r * 0.14, r * 0.14), r * 0.78, col)
		c.draw_line(p - ax * (r * 0.7), p + ax * (r * 0.7), Color(0.24, 0.18, 0.12, 0.55), maxf(1.0, r * 0.22))
		c.draw_circle(p - Vector2(r * 0.34, r * 0.34), r * 0.25, col.lightened(0.45))
		if v > 0.55:
			c.draw_line(p + ax * (r * 0.75), p + ax * (r * 1.35), Color(0.76, 0.68, 0.52), maxf(1.1, r * 0.24))


const BUTTON_COLS: Array[Color] = [
	Color(0.18, 0.22, 0.48), Color(0.72, 0.16, 0.20), Color(0.90, 0.88, 0.82),
	Color(0.28, 0.52, 0.34), Color(0.55, 0.40, 0.22), Color(0.86, 0.62, 0.16),
]


static func _buttons(c: Object, sign: Dictionary, _h: float) -> void:
	# loose coat buttons from a flea-market tin: round, two or four holes, brass rim
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			on.draw_circle(Vector2.ZERO + Vector2(1.5, 2.0), float(pc.r) * 1.05, Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var v := float(pc["var"])
			var col := BUTTON_COLS[int(v * 97.0) % BUTTON_COLS.size()]
			on.draw_circle(p, r, Color(0.55, 0.48, 0.28))
			on.draw_circle(p, r * 0.88, col)
			on.draw_circle(p - Vector2(r * 0.18, r * 0.18), r * 0.28, col.lightened(0.35))
			var holes := 4 if v > 0.45 else 2
			for i in range(holes):
				var a := float(i) * TAU / float(holes) + float(pc.rot)
				on.draw_circle(p + Vector2.from_angle(a) * r * 0.32, r * 0.12, Color(0.12, 0.10, 0.08)))


static func _cheeses(c: Object, sign: Dictionary, _h: float) -> void:
	# Vic market wheels of mató and cured cheese, rind and pale paste
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.r) * 1.08, Color(0, 0, 0, 0.26))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var v := float(pc["var"])
		var rind := Color(0.78, 0.62, 0.28) if v > 0.5 else Color(0.86, 0.74, 0.48)
		var paste := Color(0.96, 0.90, 0.72) if v > 0.5 else Color(0.94, 0.82, 0.42)
		c.draw_circle(p, r, rind.darkened(0.18))
		c.draw_circle(p, r * 0.88, rind)
		c.draw_circle(p - Vector2(r * 0.12, r * 0.12), r * 0.62, paste)
		c.draw_circle(p - Vector2(r * 0.28, r * 0.28), r * 0.22, paste.lightened(0.2))


const PETAL_COLS: Array[Color] = [
	Color(0.92, 0.34, 0.50), Color(0.96, 0.74, 0.22), Color(0.84, 0.24, 0.26),
	Color(0.56, 0.40, 0.82), Color(0.94, 0.88, 0.76),
]


static func _petals(c: Object, sign: Dictionary, _h: float) -> void:
	# Temps de Flors flower petals scattered on the wet dusk stone
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.4, 2.0), float(pc.r) * 1.04, Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var v := float(pc["var"])
		var ax := Vector2.from_angle(float(pc.rot))
		var ay := ax.orthogonal()
		var col := PETAL_COLS[int(v * 97.0) % PETAL_COLS.size()]
		c.draw_colored_polygon(PackedVector2Array([
			p - ax * r * 1.15, p + ay * r * 0.65, p + ax * r * 1.15, p - ay * r * 0.65,
		]), col.darkened(0.22))
		c.draw_circle(p, r * 0.72, col)
		c.draw_circle(p - Vector2(r * 0.22, r * 0.22), r * 0.26, col.lightened(0.36))


static func _fartons(c: Object, sign: Dictionary, _h: float) -> void:
	# Poblenou's sugar-glazed fartons scattered along the Rambla flagstones
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var half := Vector2.from_angle(float(pc.rot)) * r * 1.45
		var w := r * 1.15
		var p: Vector2 = pc.p
		c.draw_line(p - half + Vector2(1.8, 2.2), p + half + Vector2(1.8, 2.2), Color(0, 0, 0, 0.30), w)
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var half := Vector2.from_angle(float(pc.rot)) * r * 1.45
		var w := r * 1.15
		var p: Vector2 = pc.p
		c.draw_line(p - half, p + half, Color(0.42, 0.24, 0.10), w)
		c.draw_line(p - half * 0.88, p + half * 0.88, Color(0.84, 0.56, 0.22), w * 0.74)
		c.draw_line(p - half * 0.72, p + half * 0.72, Color(0.99, 0.96, 0.88), w * 0.34)


const CAP_COLS: Array[Color] = [
	Color(0.95, 0.64, 0.16), Color(0.10, 0.66, 0.64), Color(0.84, 0.22, 0.48),
	Color(0.68, 0.86, 0.24), Color(0.24, 0.48, 0.88),
]


static func _caps(c: Object, sign: Dictionary, _h: float) -> void:
	# Xemeneies' spray-paint nozzle caps popped along the skate concrete
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.4, 2.0), float(pc.r) * 1.06, Color(0, 0, 0, 0.32))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col := CAP_COLS[int(float(pc["var"]) * 97.0) % CAP_COLS.size()]
		# bright to the rim: a dark one on the dark tiles left specks of
		# colour that no letter could be read from
		c.draw_circle(p, r * 1.08, col.darkened(0.2))
		c.draw_circle(p, r * 0.9, col.lerp(Color(1.0, 0.98, 0.92), 0.42))
		c.draw_circle(p, r * 0.2, Color(0.12, 0.12, 0.14))


const TINSEL_COLS: Array[Color] = [
	Color(0.86, 0.18, 0.22), Color(0.96, 0.78, 0.22), Color(0.16, 0.58, 0.32), Color(0.96, 0.94, 0.88),
]


static func _tinsel(c: Object, sign: Dictionary, _h: float) -> void:
	# Fira de Santa Llúcia's sparkling baubles and pine-gold foil clusters
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.r) * 1.08, Color(0, 0, 0, 0.30))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col := TINSEL_COLS[int(float(pc["var"]) * 97.0) % TINSEL_COLS.size()]
		c.draw_circle(p, r, col.darkened(0.28))
		c.draw_circle(p, r * 0.84, col)
		c.draw_circle(p - Vector2(r * 0.24, r * 0.24), r * 0.28, col.lightened(0.42))


static func _dominoes(c: Object, sign: Dictionary, _h: float) -> void:
	# Santa Coloma's ivory double-six domino tiles rimmed in slate black
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var ln := r * 2.25
		var w := r * 1.25
		c.draw_colored_polygon(_box((pc.p as Vector2) + Vector2(1.8, 2.2), float(pc.rot), ln, w), Color(0, 0, 0, 0.32))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var rot: float = pc.rot
		var ln := r * 2.25
		var w := r * 1.25
		c.draw_colored_polygon(_box(p, rot, ln, w), Color(0.14, 0.14, 0.16))
		c.draw_colored_polygon(_box(p, rot, ln * 0.86, w * 0.82), Color(0.98, 0.96, 0.90))
		var dir := Vector2.from_angle(rot)
		var perp := dir.orthogonal()
		c.draw_line(p - perp * w * 0.36, p + perp * w * 0.36, Color(0.14, 0.14, 0.16), 1.3)
		c.draw_circle(p - dir * ln * 0.24, w * 0.15, Color(0.14, 0.14, 0.16))
		c.draw_circle(p + dir * ln * 0.24, w * 0.15, Color(0.14, 0.14, 0.16))


# a croissant's three lobes along its curve, and their bake from the
# underside to the glazed top (consts: _pastries runs every frame)
const PASTRY_LOBES: Array[float] = [-1.0, 0.0, 1.0]
const PASTRY_COLS: Array[Color] = [Color(0.62, 0.38, 0.16), Color(0.86, 0.60, 0.28), Color(0.96, 0.78, 0.46)]


static func _pastries(c: Object, sign: Dictionary, _h: float) -> void:
	# the bakery's morning trays tipped out: croissants, a golden crescent
	# with its rolled ridges, and the odd ensaimada, a flat sugared coil
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + Vector2(1.5, 2.0), float(pc.r) * 1.05, Color(0, 0, 0, 0.26))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var ax := Vector2.from_angle(float(pc.rot))
		var ay := ax.orthogonal()
		if float(pc["var"]) > 0.72:
			c.draw_circle(p, r * 1.05, Color(0.66, 0.44, 0.20))
			c.draw_circle(p, r * 0.92, Color(0.90, 0.70, 0.40))
			c.draw_arc(p, r * 0.58, 0.0, TAU * 0.85, 10, Color(0.74, 0.52, 0.26), r * 0.16)
			c.draw_circle(p, r * 0.22, Color(0.98, 0.96, 0.92))
			continue
		# the crescent: three lobes along a curve, the middle one fattest
		for layer in range(3):
			var grow := 1.0 - float(layer) * 0.2
			for k: float in PASTRY_LOBES:
				var q: Vector2 = p + ax * k * r * 0.62 + ay * absf(k) * r * 0.34 - Vector2(0.6, 0.6) * float(layer)
				c.draw_circle(q, r * (0.62 if k == 0.0 else 0.44) * grow, PASTRY_COLS[layer])
		c.draw_line(p - ay * r * 0.4, p + ay * r * 0.3, Color(0.62, 0.38, 0.16), r * 0.1)


static func _bagtags(c: Object, sign: Dictionary, _h: float) -> void:
	# airport luggage baggage tags: elongated thermal paper tags with barcodes and neon routing strips
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_box(Vector2.ZERO + Vector2(1.5, 2.0), float(pc.rot), r * 1.5, r * 0.7), Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			# tag body (clean off-white thermal paper)
			on.draw_colored_polygon(_box(p, rot, r * 1.5, r * 0.7), Color(0.95, 0.96, 0.97))
			# neon colored routing stripe at one end
			var stripe_col := Color(0.18, 0.72, 0.90) if float(pc["var"]) > 0.5 else Color(0.96, 0.82, 0.20)
			on.draw_colored_polygon(_box(p + ax * r * 0.55, rot, r * 0.35, r * 0.65), stripe_col)
			# barcode lines in center
			on.draw_colored_polygon(_box(p - ax * r * 0.15, rot, r * 0.08, r * 0.6), Color(0.12, 0.12, 0.14))
			on.draw_colored_polygon(_box(p + ax * r * 0.05, rot, r * 0.05, r * 0.6), Color(0.12, 0.12, 0.14))
			on.draw_colored_polygon(_box(p - ax * r * 0.35, rot, r * 0.10, r * 0.6), Color(0.12, 0.12, 0.14))
			# punch hole at the tag loop end
			on.draw_circle(p + ax * r * 0.62, r * 0.15, Color(0.20, 0.22, 0.25)))


static func _rosemary(c: Object, sign: Dictionary, _h: float) -> void:
	# fragrant wild mountain rosemary sprigs from Montserrat: woody green stems, needle clusters, pale violet blossoms
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			on.draw_line(p - ax * r * 1.2 + Vector2(1.5, 2.0), p + ax * r * 1.2 + Vector2(1.5, 2.0), Color(0, 0, 0, 0.28), 3.0))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			var norm := ax.orthogonal()
			on.draw_line(p - ax * r * 1.2, p + ax * r * 1.2, Color(0.38, 0.32, 0.22), 2.0)
			for s: float in [-0.7, -0.2, 0.3, 0.8]:
				var np: Vector2 = p + ax * r * s
				on.draw_line(np, np + (ax * 0.4 + norm).normalized() * r * 0.65, Color(0.24, 0.40, 0.22), 1.6)
				on.draw_line(np, np + (ax * 0.4 - norm).normalized() * r * 0.65, Color(0.28, 0.44, 0.24), 1.6)
			if float(pc["var"]) > 0.4:
				on.draw_circle(p + ax * r * 0.9 + norm * r * 0.3, r * 0.22, Color(0.72, 0.74, 0.90))
				on.draw_circle(p + ax * r * 0.9 + norm * r * 0.3, r * 0.10, Color(0.95, 0.95, 0.98)))


static func _pebbles(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# river stones from the Besòs bed: worn smooth, grey and ochre and white
	var cols := [Color(0.62, 0.60, 0.56), Color(0.76, 0.66, 0.48), Color(0.88, 0.86, 0.80),
		Color(0.44, 0.44, 0.46), Color(0.70, 0.52, 0.40)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_oval(Vector2.ZERO + light * r * 0.45, float(pc.rot), r * 1.1, r * 0.8), Color(0, 0, 0, 0.30)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var col := _pick(cols, float(pc["var"]))
			on.draw_colored_polygon(_oval(p, float(pc.rot), r * 1.1, r * 0.8), col.darkened(0.3))
			on.draw_colored_polygon(_oval(p, float(pc.rot), r * 0.98, r * 0.68), col)
			on.draw_circle(p - light * r * 0.35, r * 0.28, col.lightened(0.3)))


static func _cactus(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# the Jardí de Cactus: barrel cacti planted in letters, ribbed, spined, and
	# now and then one in flower. Shoved, they spring back upright.
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			on.draw_circle(Vector2.ZERO + light * float(pc.r) * 0.5, float(pc.r) * 1.05, Color(0, 0, 0, 0.30)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var green := Color(0.22, 0.48, 0.30).lerp(Color(0.36, 0.56, 0.26), float(pc["var"]))
			on.draw_circle(p, r, green.darkened(0.35))
			on.draw_circle(p, r * 0.86, green)
			for k in range(8):
				var d := Vector2.from_angle(float(pc.rot) + TAU * float(k) / 8.0)
				on.draw_line(p + d * r * 0.2, p + d * r * 0.84, green.darkened(0.22), 1.2)
				on.draw_circle(p + d * r * 0.9, 0.9, Color(0.96, 0.94, 0.80))
			if float(pc["var"]) > 0.72:
				on.draw_circle(p, r * 0.32, Color(0.96, 0.36, 0.56))
				on.draw_circle(p, r * 0.12, Color(0.98, 0.86, 0.30))
			else:
				on.draw_circle(p - light * r * 0.3, r * 0.22, green.lightened(0.25)))


static func _rope(c: Object, sign: Dictionary, h: float) -> void:
	# a mooring line off the wharf laid along the letters: a fat hemp rope,
	# its twist showing as slanted strands
	for pc: Dictionary in sign.pieces:
		var half := Vector2.from_angle(float(pc.rot)) * float(pc.len) * 0.5
		var p: Vector2 = pc.p
		c.draw_line(p - half + Vector2(2, 2.5), p + half + Vector2(2, 2.5), Color(0, 0, 0, 0.3), h * 0.11)
		c.draw_line(p - half, p + half, Color(0.36, 0.26, 0.14), h * 0.11)
	for pc: Dictionary in sign.pieces:
		var dir := Vector2.from_angle(float(pc.rot))
		var half := dir * float(pc.len) * 0.5
		var p: Vector2 = pc.p
		var side := dir.orthogonal() * h * 0.045
		c.draw_line(p - half * 0.98, p + half * 0.98, Color(0.80, 0.66, 0.42), h * 0.08)
		var n := maxi(2, int(float(pc.len) / (h * 0.07)))
		for k in range(n):
			var q := p - half + dir * float(pc.len) * (float(k) + 0.5) / float(n)
			c.draw_line(q - side - dir * h * 0.02, q + side + dir * h * 0.02, Color(0.56, 0.42, 0.24), 1.6)


static func _fronds(c: Object, sign: Dictionary, h: float) -> void:
	# palm fronds fallen in the square: a pale midrib and the leaflets along it
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var dir := Vector2.from_angle(float(pc.rot))
			var half := dir * float(pc.len) * 0.5
			var p := Vector2.ZERO
			var side := dir.orthogonal()
			var green := Color(0.24, 0.48, 0.22).lerp(Color(0.48, 0.58, 0.22), float(pc["var"]) * 0.6)
			var n := maxi(3, int(float(pc.len) / (h * 0.055)))
			for k in range(n):
				var q := p - half + dir * float(pc.len) * (float(k) + 0.5) / float(n)
				for sd: float in [-1.0, 1.0]:
					var tip := q + side * sd * h * 0.10 + dir * h * 0.05
					on.draw_line(q + Vector2(1.5, 2), tip + Vector2(1.5, 2), Color(0, 0, 0, 0.22), h * 0.04)
					on.draw_line(q, tip, green, h * 0.036)
			on.draw_line(p - half, p + half, Color(0.78, 0.72, 0.46), h * 0.03))


static func _biscuits(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# bone-shaped dog biscuits from the treat jar on the vet's counter
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			_bone(on, Vector2.ZERO + light * float(pc.r) * 0.45, float(pc.rot), float(pc.r) * 0.92, Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var col := Color(0.82, 0.58, 0.30).lerp(Color(0.64, 0.40, 0.22), float(pc["var"]))
			_bone(on, p, float(pc.rot), r * 0.92, col.darkened(0.4))
			_bone(on, p, float(pc.rot), r * 0.82, col)
			on.draw_circle(p - light * r * 0.2, r * 0.16, col.lightened(0.25)))


static func _bone(c: Object, p: Vector2, rot: float, r: float, col: Color) -> void:
	var ax := Vector2.from_angle(rot)
	var ay := ax.orthogonal()
	c.draw_colored_polygon(_box(p, rot, r * 0.8, r * 0.36), col)
	for e: float in [-1.0, 1.0]:
		for s2: float in [-1.0, 1.0]:
			c.draw_circle(p + ax * e * r * 0.8 + ay * s2 * r * 0.32, r * 0.38, col)


static func _pinecones(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# Aleppo pine cones off the hillside: a tapered brown cone, its scales in
	# rows, the tips catching the light
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_oval(Vector2.ZERO + light * r * 0.5, float(pc.rot), r * 1.35, r * 0.8), Color(0, 0, 0, 0.30)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			var ay := ax.orthogonal()
			var brown := Color(0.50, 0.30, 0.14).lerp(Color(0.62, 0.40, 0.18), float(pc["var"]))
			on.draw_colored_polygon(_oval(p, rot, r * 1.35, r * 0.8), Color(0.26, 0.15, 0.07))
			on.draw_colored_polygon(_oval(p, rot, r * 1.22, r * 0.68), brown)
			for k in range(4):
				var q := p + ax * r * (-0.8 + float(k) * 0.52)
				var w := r * 0.62 * (1.0 - absf(float(k) - 1.4) * 0.22)
				on.draw_line(q - ay * w, q + ax * r * 0.22, Color(0.30, 0.17, 0.08), 1.4)
				on.draw_line(q + ay * w, q + ax * r * 0.22, Color(0.30, 0.17, 0.08), 1.4)
				on.draw_circle(q + ax * r * 0.2, r * 0.1, brown.lightened(0.3)))


static func _balls(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# her tennis balls, the whole collection, set out for the first walk: felt
	# yellow, the white seam curling round
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			on.draw_circle(Vector2.ZERO + light * float(pc.r) * 0.5, float(pc.r), Color(0, 0, 0, 0.32)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var felt := Color(0.82, 0.90, 0.20).lerp(Color(0.92, 0.86, 0.22), float(pc["var"]))
			on.draw_circle(p, r, felt.darkened(0.42))
			on.draw_circle(p, r * 0.88, felt)
			var d := Vector2.from_angle(float(pc.rot))
			var o := d.orthogonal()
			var prev := p - d * r * 0.8 + o * r * 0.3
			for k in range(1, 7):
				var u := float(k) / 6.0
				var q := p + d * r * (u * 1.6 - 0.8) + o * r * 0.3 * cos(u * PI)
				on.draw_line(prev, q, Color(0.98, 0.98, 0.94), 1.4)
				prev = q
			on.draw_circle(p - light * r * 0.35, r * 0.24, felt.lightened(0.3)))


static func _bulbs(c: Object, lines: Array, h: float, t: float) -> void:
	# the summit fairground's festoon: a black cable run along the letters and
	# bulbs on it, warm white and coloured, the lights chasing along the name
	_stroke(c, lines, h * 0.035, Color(0.08, 0.08, 0.10), Vector2(1.5, 2.0))
	_stroke(c, lines, h * 0.03, Color(0.16, 0.16, 0.18))
	var pts := Letters.points(lines, h * 0.16)
	var cols := [Color(1.0, 0.86, 0.48), Color(0.98, 0.36, 0.30), Color(1.0, 0.86, 0.48), Color(0.40, 0.70, 1.0)]
	var step := int(floor(t * 5.0))
	for i in range(pts.size()):
		var col: Color = cols[i % cols.size()]
		var lit := (i + step) % 3 != 0
		var glow := h * (0.085 if lit else 0.06)
		c.draw_circle(pts[i], glow, Color(col.r, col.g, col.b, 0.22 if lit else 0.0))
		c.draw_circle(pts[i], h * 0.055, col if lit else col.darkened(0.5))
		c.draw_circle(pts[i] - Vector2(h * 0.015, h * 0.015), h * 0.02, Color(1, 1, 1, 0.9 if lit else 0.3))


static func _studs(c: Object, sign: Dictionary, h: float, t: float) -> void:
	# LED studs set flush in the concourse's terrazzo: a dark steel ring, a lens,
	# and the light pooling round it on the floor. A slow wave of brightness runs
	# along the name; a light someone is standing on is out.
	var pts := stud_points(sign)
	var cover: PackedFloat32Array = sign.cover
	var lens := Color(0.66, 0.92, 1.0)
	# the dark granite inlay the lights are set in, its polished edge catching
	# the hall's light
	_stroke(c, sign.lines, h * 0.15, Color(0.70, 0.72, 0.74), Vector2(-0.8, -0.8))
	_stroke(c, sign.lines, h * 0.135, Color(0.10, 0.11, 0.13))
	for i in range(pts.size()):
		var lit := (1.0 - cover[i]) * (0.72 + 0.28 * (0.5 + 0.5 * sin(t * 2.4 - pts[i].x * 0.018)))
		if lit > 0.02:
			c.draw_circle(pts[i], h * 0.11, Color(lens.r, lens.g, lens.b, 0.10 * lit))
			c.draw_circle(pts[i], h * 0.085, Color(lens.r, lens.g, lens.b, 0.32 * lit))
	for i in range(pts.size()):
		var lit := (1.0 - cover[i]) * (0.72 + 0.28 * (0.5 + 0.5 * sin(t * 2.4 - pts[i].x * 0.018)))
		c.draw_circle(pts[i], h * 0.045, Color(0.30, 0.32, 0.35))
		c.draw_circle(pts[i], h * 0.034, Color(0.06, 0.08, 0.10).lerp(lens, lit))
		c.draw_circle(pts[i] - Vector2(h * 0.01, h * 0.012), h * 0.016, Color(1, 1, 1, 0.25 + 0.7 * lit))


const SCARF_BLUE := Color(0.20, 0.36, 0.72)
const SCARF_CLARET := Color(0.66, 0.16, 0.28)
const SCARF_WHITE := Color(0.97, 0.96, 0.92)


static func _scarf(c: Object, sign: Dictionary, h: float) -> void:
	# a home fan's knitted scarf laid along the letters: blue and claret bars
	# split by white, the knit's rows showing, a white fringe at each end
	var w := h * 0.14
	for pc: Dictionary in sign.pieces:
		var half := Vector2.from_angle(float(pc.rot)) * float(pc.len) * 0.5
		var p: Vector2 = pc.p
		c.draw_line(p - half + Vector2(2, 2.5), p + half + Vector2(2, 2.5), Color(0, 0, 0, 0.32), w)
	for pc: Dictionary in sign.pieces:
		var dir := Vector2.from_angle(float(pc.rot))
		var half := dir * float(pc.len) * 0.5
		var p: Vector2 = pc.p
		var side := dir.orthogonal() * w * 0.5
		var col := SCARF_BLUE if int(float(pc["var"]) * 2.0) % 2 == 0 else SCARF_CLARET
		c.draw_line(p - half, p + half, col, w)
		for e: float in [-0.42, 0.42]:
			var q := p + half * e * 2.0
			c.draw_line(q - side, q + side, SCARF_WHITE, h * 0.035)
		var n := maxi(2, int(float(pc.len) / (h * 0.045)))
		for k in range(n):
			var q := p - half + dir * float(pc.len) * (float(k) + 0.5) / float(n)
			c.draw_line(q - side * 0.85, q + side * 0.85, col.darkened(0.18), 1.0)
		for end: Array in [[bool(pc.get("first", false)), -1.0], [bool(pc.get("last", false)), 1.0]]:
			if not bool(end[0]):
				continue
			var tip := p + half * float(end[1])
			for f in range(5):
				var fq := tip + side * (float(f) / 2.0 - 1.0) * 0.9
				c.draw_line(fq, fq + dir * float(end[1]) * h * 0.09, SCARF_WHITE, 1.4)



static func _setts(c: Object, lines: Array, h: float, key: float, light: Vector2) -> void:
	# the name laid into the alley's paving in dark granite setts, the way old
	# streets carry an inscription: pale mortar along the letters, and in it
	# small squared stones, each a little turned, worn smooth on top
	_stroke(c, lines, h * 0.18, Color(0.84, 0.80, 0.70))
	var pts := Letters.points(lines, h * 0.085)
	for i in range(pts.size()):
		var rot := (_h(i, key, 51.0) - 0.5) * 0.5
		var s := h * (0.036 + _h(i, key, 52.0) * 0.007)
		var col := Color(0.26, 0.25, 0.27).lerp(Color(0.38, 0.35, 0.33), _h(i, key, 53.0))
		c.draw_colored_polygon(_box(pts[i] + light * 1.2, rot, s, s * 0.9), Color(0, 0, 0, 0.30))
		c.draw_colored_polygon(_box(pts[i], rot, s, s * 0.9), col)
		c.draw_colored_polygon(_box(pts[i] - light * s * 0.25, rot, s * 0.55, s * 0.45), col.lightened(0.18))


static func _topiary(c: Object, lines: Array, h: float, key: float, light: Vector2) -> void:
	# the name clipped in box hedging, the way a parterre spells a monogram:
	# its shadow on the gravel, the dark body of the hedge, the clipped top
	# catching the light, and the clumps of the shears' work along it
	var w := h * 0.16
	_stroke(c, lines, w, Color(0.05, 0.08, 0.04, 0.30), light * w * 0.35)
	_stroke(c, lines, w, Color(0.12, 0.25, 0.14))
	_stroke(c, lines, w * 0.7, Color(0.22, 0.40, 0.22), -light * w * 0.08)
	var pts := Letters.points(lines, h * 0.075)
	for i in range(pts.size()):
		var q := pts[i] - light * w * 0.12 + Vector2(_h(i, key, 61.0) - 0.5, _h(i, key, 62.0) - 0.5) * w * 0.2
		c.draw_circle(q, w * (0.16 + _h(i, key, 63.0) * 0.06), Color(0.34, 0.54, 0.30).lerp(Color(0.42, 0.60, 0.32), _h(i, key, 64.0)))

static func _shells(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# seashells washed up on Platja de Llevant: ribbed cockles and scallops in
	# cream, coral and sand-gold, with radiated ridges from the hinge
	var cols := [Color(0.95, 0.88, 0.78), Color(0.92, 0.72, 0.62), Color(0.88, 0.78, 0.62),
		Color(0.96, 0.94, 0.90), Color(0.84, 0.66, 0.58)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_oval(Vector2.ZERO + light * r * 0.45, float(pc.rot), r * 1.15, r * 0.95), Color(0, 0, 0, 0.26)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			var ax := Vector2.from_angle(rot)
			var ay := ax.orthogonal()
			var col := _pick(cols, float(pc["var"]))
			on.draw_colored_polygon(_oval(p, rot, r * 1.15, r * 0.95), col.darkened(0.28))
			on.draw_colored_polygon(_oval(p, rot, r * 1.02, r * 0.84), col)
			var hinge := p - ax * r * 0.65
			for k in range(-2, 3):
				var tip := p + ax * r * 0.75 + ay * float(k) * r * 0.28
				on.draw_line(hinge, tip, col.darkened(0.18), 1.1)
			on.draw_circle(p - light * r * 0.28, r * 0.24, col.lightened(0.22)))

static func _chunk(p: Vector2, rot: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var angles := [0.0, 1.25, 2.5, 3.8, 5.1]
	var radii := [1.15, 0.85, 1.1, 0.9, 1.05]
	for i in range(5):
		var a: float = rot + angles[i]
		pts.append(p + Vector2(cos(a), sin(a)) * (r * radii[i]))
	return pts


static func _rubble(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# concrete chunks from the bunker battery: fractured angular grey stone with warm sunset highlights
	var cols := [Color(0.66, 0.64, 0.60), Color(0.74, 0.70, 0.64), Color(0.58, 0.56, 0.54), Color(0.70, 0.66, 0.58)]
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			on.draw_colored_polygon(_chunk(Vector2.ZERO + light * r * 0.5, float(pc.rot), r), Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var col: Color = _pick(cols, float(pc["var"]))
			on.draw_colored_polygon(_chunk(p, float(pc.rot), r), col.darkened(0.35))
			on.draw_colored_polygon(_chunk(p - light * r * 0.15, float(pc.rot), r * 0.88), col)
			on.draw_circle(p - light * r * 0.35, r * 0.25, Color(0.92, 0.84, 0.74, 0.4)))



static func _pingpong(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# ping-pong balls from the superblock's concrete tables: matte white and tournament orange celluloid
	for pc: Dictionary in sign.pieces:
		c.draw_circle((pc.p as Vector2) + light * float(pc.r) * 0.45, float(pc.r), Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var is_orange: bool = float(pc["var"]) > 0.45
		var col := Color(0.96, 0.54, 0.18) if is_orange else Color(0.94, 0.94, 0.92)
		c.draw_circle(p, r, col.darkened(0.35))
		c.draw_circle(p, r * 0.88, col)
		var d := Vector2.from_angle(float(pc.rot))
		c.draw_line(p - d * r * 0.7, p + d * r * 0.7, col.darkened(0.12), 1.0)
		c.draw_circle(p - light * r * 0.35, r * 0.26, Color(1, 1, 1, 0.45) if is_orange else Color(1, 1, 1, 0.75))


static func _solar(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# photovoltaic solar wafers from the Fòrum pergola: deep navy blue silicon with silver grid lines
	var cols := [Color(0.10, 0.22, 0.42), Color(0.12, 0.26, 0.48), Color(0.08, 0.18, 0.36)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_rect(Rect2((pc.p as Vector2) + light * r * 0.45 - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col: Color = _pick(cols, float(pc["var"]))
		var rect := Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
		c.draw_rect(rect, col.darkened(0.35))
		c.draw_rect(rect.grow(-1.5), col)
		c.draw_line(Vector2(p.x - r * 0.7, p.y), Vector2(p.x + r * 0.7, p.y), Color(0.85, 0.90, 0.98, 0.6), 1.0)
		c.draw_circle(p - light * r * 0.35, r * 0.28, Color(0.30, 0.65, 0.95, 0.4))


static func _planeballs(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# the plane trees' seed balls, the bristly brown pompoms every Eixample
	# sidewalk is strewn with in winter
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			on.draw_circle(Vector2.ZERO + light * float(pc.r) * 0.45, float(pc.r) * 1.05, Color(0, 0, 0, 0.28)))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var col := Color(0.50, 0.36, 0.20).lerp(Color(0.62, 0.48, 0.26), float(pc["var"]))
			on.draw_circle(p, r, col.darkened(0.35))
			on.draw_circle(p, r * 0.84, col)
			for i in range(6):
				var a := float(pc.rot) + TAU * float(i) / 6.0
				on.draw_line(p + Vector2.from_angle(a) * r * 0.4, p + Vector2.from_angle(a) * r * 1.15, col.darkened(0.25), 1.0)
			on.draw_circle(p - light * r * 0.35, r * 0.24, Color(0.92, 0.82, 0.62, 0.45)))


static func _cascade(c: Object, sign: Dictionary, h: float, light: Vector2) -> void:
	# Crystalline water droplets and turquoise glazed tiles from the Magic Fountain cascades
	var cols := [Color(0.20, 0.65, 0.85), Color(0.14, 0.52, 0.78), Color(0.28, 0.78, 0.92)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_circle((pc.p as Vector2) + light * r * 0.45, r * 1.05, Color(0, 0, 0, 0.25))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col: Color = _pick(cols, float(pc["var"]))
		c.draw_circle(p, r, col.darkened(0.25))
		c.draw_circle(p, r * 0.85, col)
		# Specular crystalline droplet highlight
		c.draw_circle(p - light * r * 0.35, r * 0.32, Color(1, 1, 1, 0.80))
		c.draw_circle(p + light * r * 0.25, r * 0.18, Color(0.9, 0.98, 1.0, 0.50))


static func _wheels(c: Object, sign: Dictionary, _h: float, light: Vector2) -> void:
	# Polyurethane skateboard wheels with steel bearings on the plaza stone
	var cols := [Color(0.94, 0.92, 0.84), Color(0.92, 0.34, 0.26), Color(0.24, 0.72, 0.86), Color(0.94, 0.76, 0.22)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_circle((pc.p as Vector2) + light * r * 0.45, r * 1.04, Color(0, 0, 0, 0.28))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col: Color = _pick(cols, float(pc["var"]))
		c.draw_circle(p, r, col.darkened(0.35))
		c.draw_circle(p, r * 0.86, col)
		c.draw_circle(p, r * 0.42, Color(0.68, 0.70, 0.74))
		c.draw_circle(p, r * 0.20, Color(0.22, 0.24, 0.28))
		c.draw_circle(p - light * r * 0.34, r * 0.22, Color(1, 1, 1, 0.65))


static func _azulejos(c: Object, sign: Dictionary, _h: float, light: Vector2) -> void:
	# Hand-painted Spanish glazed ceramic tiles (azulejos) & terracotta potsherds from the village workshops
	var cols := [Color(0.16, 0.44, 0.82), Color(0.92, 0.72, 0.20), Color(0.76, 0.36, 0.22), Color(0.16, 0.58, 0.40)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_circle((pc.p as Vector2) + light * r * 0.45, r * 1.08, Color(0, 0, 0, 0.26))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col: Color = _pick(cols, float(pc["var"]))
		var rect := Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0))
		c.draw_rect(rect, Color(0.96, 0.94, 0.88))
		c.draw_rect(rect.grow(-1.6), col)
		c.draw_circle(p, r * 0.36, Color(0.98, 0.96, 0.90))


static func _snowflakes(c: Object, sign: Dictionary, h: float) -> void:
	# snowflakes from La Molina's piste: six-armed, each arm with its barbs,
	# ice blue with white tips, laid in a trench trodden along the letters, its
	# blue shade what makes the word read on white snow
	_stroke(c, sign.lines, h * 0.26, Color(0.50, 0.60, 0.80, 0.30))
	_stroke(c, sign.lines, h * 0.16, Color(0.42, 0.52, 0.76, 0.30))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 0, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			for k in range(3):
				var ax := Vector2.from_angle(rot + float(k) * PI / 3.0)
				on.draw_line(p - ax * r + Vector2(1.2, 1.6), p + ax * r + Vector2(1.2, 1.6), Color(0.10, 0.16, 0.36, 0.40), 3.0))
	for pc: Dictionary in sign.pieces:
		_lay_piece(c, pc, 1, func(on: Object) -> void:
			var r: float = pc.r
			var p := Vector2.ZERO
			var rot: float = pc.rot
			for k in range(6):
				var ax := Vector2.from_angle(rot + float(k) * PI / 3.0)
				var tip := p + ax * r
				on.draw_line(p, tip, Color(0.22, 0.42, 0.84), 2.6)
				var mid := p + ax * r * 0.6
				on.draw_line(mid, mid + ax.rotated(0.8) * r * 0.32, Color(0.34, 0.56, 0.92), 1.8)
				on.draw_line(mid, mid + ax.rotated(-0.8) * r * 0.32, Color(0.34, 0.56, 0.92), 1.8)
				on.draw_circle(tip, r * 0.10, Color(1.0, 1.0, 1.0))
			on.draw_circle(p, r * 0.18, Color(0.96, 0.98, 1.0)))


static func _seaglass(c: Object, sign: Dictionary, _h: float, light: Vector2) -> void:
	# Tumbled coastal sea glass washed up along Sitges: frosted turquoise, cobalt, seafoam & white shards
	var cols := [Color(0.32, 0.78, 0.76), Color(0.18, 0.46, 0.80), Color(0.58, 0.86, 0.74), Color(0.92, 0.95, 0.96)]
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		c.draw_circle((pc.p as Vector2) + light * r * 0.45, r * 1.02, Color(0, 0, 0, 0.24))
	for pc: Dictionary in sign.pieces:
		var r: float = pc.r
		var p: Vector2 = pc.p
		var col: Color = _pick(cols, float(pc["var"]))
		c.draw_colored_polygon(_box(p, float(pc.rot), r * 1.05, r * 0.72), col.darkened(0.24))
		c.draw_colored_polygon(_box(p, float(pc.rot), r * 0.90, r * 0.58), col)
		c.draw_circle(p - light * r * 0.25, r * 0.24, Color(1.0, 1.0, 1.0, 0.55))


static func _tesserae(c: Object, sign: Dictionary, _h: float, light: Vector2) -> void:
	# Roman mosaic tesserae: small coloured stone squares spelling the name
	var cols: Array[Color] = [
		Color(0.78, 0.62, 0.38), Color(0.22, 0.36, 0.48), Color(0.72, 0.28, 0.24),
		Color(0.86, 0.82, 0.72), Color(0.34, 0.48, 0.36), Color(0.18, 0.18, 0.20),
	]
	for pc: Dictionary in sign.pieces:
		c.draw_colored_polygon(_box((pc.p as Vector2) + Vector2(1.2, 1.6), float(pc.rot), float(pc.r) * 1.1, float(pc.r) * 1.1), Color(0, 0, 0, 0.22))
	for pc: Dictionary in sign.pieces:
		var r: float = float(pc.r)
		var p: Vector2 = pc.p
		var rot: float = float(pc.rot)
		var col: Color = cols[int(float(pc["var"]) * cols.size()) % cols.size()]
		c.draw_colored_polygon(_box(p, rot, r * 1.05, r * 1.05), col.darkened(0.12))
		c.draw_colored_polygon(_box(p - light * r * 0.15, rot, r * 0.85, r * 0.85), col)
