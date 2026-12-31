extends RefCounted

# Builds a walk: the corridor shape, every level's props and furniture (the
# per-level data), the verge, ground patches and dunes, the park props, the
# ground detail, the bypasser blockers, the collision walls, the entities (dog,
# human, leash, layers), the cones and the loose junk.
#
# Static functions over main's state: everything is still built into the same
# fields on main, which drawing, play, level_check.gd and the tests read.
# main.gd keeps a same-name forwarder for each, so _ready calls them exactly as
# before. Typed-array fields are assigned with Array(literal, TYPE, ...): a
# literal assigned through the untyped m would not be typed, and the typed
# field would reject it.


# Per walk: [left strip, width, right strip, width]. Walks not listed (the
# park, the trail, the seafront) have no building line. See main.frontage.
const Surfaces := preload("res://world/surfaces.gd")
const TUT := preload("res://systems/tutorial.gd")
const Hop := preload("res://systems/hop.gd")
const TonyHawk := preload("res://systems/tony_hawk.gd")
const CableCar := preload("res://systems/cable_car.gd")
const Arrival := preload("res://systems/arrival.gd")
# walks whose camera is turned: degrees clockwise of screen-up their north runs
const CAM_ROT := {"diagonal": 45.0}
const Outdoors := preload("res://systems/outdoors.gd")
# the tutorial's pond for the brink lesson, beside the path at its station
const TUT_POND_W := 150.0
const ROPE_CLEAR := 4.0
const ROPE_SAMPLE_STEP := 12.0


# Packed at build time as Vector3(x, y, radius). Circles sit just inside the
# body, so their union follows its waist-high outline with four pixels of
# strap clearance instead of making a ghost halo round convenient corners.
static func rect_rope_samples(r: Rect2) -> Array:
	var out: Array = []
	var ix := minf(ROPE_CLEAR, r.size.x * 0.5 - 1.0)
	var iy := minf(ROPE_CLEAR, r.size.y * 0.5 - 1.0)
	var x0 := r.position.x + ix
	var x1 := r.end.x - ix
	var y0 := r.position.y + iy
	var y1 := r.end.y - iy
	var nx := maxi(1, int(ceil((x1 - x0) / ROPE_SAMPLE_STEP)))
	var ny := maxi(1, int(ceil((y1 - y0) / ROPE_SAMPLE_STEP)))
	for i in range(nx + 1):
		var x := lerpf(x0, x1, float(i) / float(nx))
		out.append(Vector3(x, y0, iy + ROPE_CLEAR))
		out.append(Vector3(x, y1, iy + ROPE_CLEAR))
	for i in range(1, ny):
		var y := lerpf(y0, y1, float(i) / float(ny))
		out.append(Vector3(x0, y, ix + ROPE_CLEAR))
		out.append(Vector3(x1, y, ix + ROPE_CLEAR))
	# A sparse spine fills the solid interior. It never reaches outside the
	# body, but prevents a rope that starts across the body (teleport/resnap)
	# from being stranded behind the perimeter samples.
	var inner_r := minf(r.size.x, r.size.y) * 0.5 - ROPE_CLEAR
	if inner_r > ROPE_CLEAR:
		if r.size.y >= r.size.x:
			var sy0 := r.position.y + inner_r + ROPE_CLEAR
			var sy1 := r.end.y - inner_r - ROPE_CLEAR
			var sny := maxi(1, int(ceil((sy1 - sy0) / (inner_r * 1.7))))
			for i in range(sny + 1):
				out.append(Vector3(r.get_center().x, lerpf(sy0, sy1, float(i) / float(sny)), inner_r))
		else:
			var sx0 := r.position.x + inner_r + ROPE_CLEAR
			var sx1 := r.end.x - inner_r - ROPE_CLEAR
			var snx := maxi(1, int(ceil((sx1 - sx0) / (inner_r * 1.7))))
			for i in range(snx + 1):
				out.append(Vector3(lerpf(sx0, sx1, float(i) / float(snx)), r.get_center().y, inner_r))
	return out


static func add_rope_rect(m: Node2D, r: Rect2, soft := true) -> void:
	m.rope_rects.append(r)
	for sample: Vector3 in rect_rope_samples(r):
		var p := Vector2(sample.x, sample.y)
		m.poles.append(p)
		m.rope_radii.append(sample.z)
		if soft:
			m.rope_soft.append(p)


# How far a walk's fountains reach, as drawn: what bodies, the leash and
# walkers all go round, and how near she has to stand to drink.
static func fountain_radius(m: Node2D) -> float:
	match String(m.lvl):
		"oldtown":
			return GOTIC_BASIN_R
		"atraccions":
			return Walks.of("atraccions").FOUNTAIN_R
	return m.FOUNTAIN_RADIUS


# El Bosc's fountain is only where she drinks, on the bank of its stream:
# nothing is drawn there, so nothing stands there.
static func stands_a_fountain(m: Node2D) -> bool:
	return m.lvl != "trail"


# A marking spot that is the corner of something already solid (a medicine
# cabinet, a terrace, El Mamut's plinth) has no bollard drawn, so no body.
static func mark_on_solid(m: Node2D, hp: Vector2, solid: Array) -> bool:
	if not m.lvl in ["vet", "reial", "ciutadella"]:
		return false
	for s: Array in solid:
		if (s[1] as Rect2).grow(m.HYDRANT_RADIUS + 1.0).has_point(hp):
			return true
	return false


# The leash goes round what is solid. The rope keeps its own list of obstacles
# (poles, rope_rects), and a solid nobody added to it was one the leash passed
# through: El Mercat's stall blocks, L'Eixample's planters. So after the bodies
# are built, any standing solid on the path the rope does not know is added
# from its own collision shape. Left alone: what is smaller than ROPE_SOLID_MIN
# (a hydrant, a flowerpot: the strap lies over it), ledges she hops up on, the
# side walls, and anything turned at an angle.
const ROPE_SOLID_MIN := 22.0
const ROPE_SOLID_MAX := 460.0
const ROPE_SOLID_LONG := 120.0

static func rope_from_solids(m: Node2D) -> void:
	for b: Node in m.get_children():
		if not (b is StaticBody2D) or (b as StaticBody2D).collision_layer & 1 == 0 or m.ledge_bodies.has(b):
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or cs.disabled:
				continue
			var rect := cs.shape is RectangleShape2D
			if not rect and not (cs.shape is CircleShape2D):
				continue
			var xf: Transform2D = (b as Node2D).transform * (cs as Node2D).transform
			if rect and absf(sin(xf.get_rotation() * 2.0)) > 0.01:
				continue
			var r: Rect2 = xf * cs.shape.get_rect()
			if minf(r.size.x, r.size.y) < ROPE_SOLID_MIN or maxf(r.size.x, r.size.y) > ROPE_SOLID_MAX:
				continue
			var e: Vector2 = m.walk_edges(r.get_center().y)
			if r.get_center().x < e.x or r.get_center().x > e.y:
				continue
			if _by_a_boss(m, r):
				continue
			if _rope_knows(m, r):
				# a long block known by its corners alone let the strap lie
				# across its middle
				if rect and maxf(r.size.x, r.size.y) > ROPE_SOLID_LONG and not _rope_rect_at(m, r):
					m.rope_rects.append(r)
				continue
			if rect:
				add_rope_rect(m, r)
			else:
				add_rope_point(m, r.get_center(), r.size.x * 0.5 + 2.0)


# How far out to either side the leash may lie down the walk, read off the
# walls themselves: the nearest upright piece of a solid line at or past the
# walk's edge, or the view's own edge where a side street or open ground runs
# on. The steps between two houses are smoothed, so the rope slides by them.
const ROPE_WALL_IN := 3.0       # it rests this far inside the wall's line

# how far past HOME_Y the leash may lie: the pavement in front of the door
const ROPE_FLOOR := 2.0


static func rope_walls(m: Node2D) -> void:
	var step: float = m.leash.WALL_STEP
	var top: float = m.GATE_Y
	var n := int((float(m.START_Y) + 130.0 - top) / step)
	var lo := PackedFloat32Array()
	var hi := PackedFloat32Array()
	lo.resize(n)
	hi.resize(n)
	lo.fill(VIEW_L)
	hi.fill(VIEW_R)
	for b: Node in m.get_children():
		if not (b is StaticBody2D) or (b as StaticBody2D).collision_layer & 1 == 0:
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or cs.disabled or not (cs.shape is SegmentShape2D):
				continue
			var xf: Transform2D = (b as Node2D).transform * (cs as Node2D).transform
			var p: Vector2 = xf * (cs.shape as SegmentShape2D).a
			var q: Vector2 = xf * (cs.shape as SegmentShape2D).b
			if p.y > q.y:
				var t := p
				p = q
				q = t
			if q.y - p.y < step * 0.5:
				continue
			for k in range(maxi(0, int(floorf((p.y - top) / step))), mini(n, int(ceilf((q.y - top) / step)) + 1)):
				var y := clampf(top + (float(k) + 0.5) * step, p.y, q.y)
				var x := lerpf(p.x, q.x, (y - p.y) / (q.y - p.y))
				var e: Vector2 = m.walk_edges(y)
				if x <= e.x + 24.0:
					lo[k] = maxf(lo[k], x + ROPE_WALL_IN)
				elif x >= e.y - 24.0:
					hi[k] = minf(hi[k], x - ROPE_WALL_IN)
	m.leash.wall_top = top
	m.leash.wall_lo = _soften(lo)
	m.leash.wall_hi = _soften(hi)


static func _soften(line: PackedFloat32Array) -> PackedFloat32Array:
	var out := line.duplicate()
	for k in range(line.size()):
		var sum := 0.0
		var c := 0
		for j in range(maxi(0, k - 2), mini(line.size(), k + 3)):
			sum += line[j]
			c += 1
		out[k] = sum / float(c)
	return out


# A post 40 px in from the side of a walk leaves a gap exactly as wide as your
# human, and pulled into it they jammed there like a cork, their sidestep with
# no side to go. A round post that leaves such a gap gives up the couple of
# pixels it takes to walk through; it is drawn as it was.
const CORK_FROM := 29.0         # narrower than this they never get in
const CORK_CLEAR := 32.0        # their 30 and a pixel each side

static func ease_corks(m: Node2D) -> void:
	for b: Node in m.get_children():
		if not (b is StaticBody2D) or (b as StaticBody2D).collision_layer & 1 == 0:
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or cs.disabled or not (cs.shape is CircleShape2D):
				continue
			var at: Vector2 = (b as Node2D).transform * (cs as Node2D).position
			var rad: float = cs.shape.radius
			var gap := cork_gap(m, at, rad)
			if gap < CORK_CLEAR:
				var slim := CircleShape2D.new()
				slim.radius = rad - (CORK_CLEAR - gap)
				cs.shape = slim


# the gap beside a round post if your human jams in it, INF if they do not
static func cork_gap(m: Node2D, at: Vector2, rad: float) -> float:
	var e: Vector2 = m.walk_edges(at.y)
	for gap: float in [at.x - rad - e.x, e.y - at.x - rad]:
		if gap > CORK_FROM and gap < CORK_CLEAR - 0.01:
			return gap
	return INF


# Round a statue boss's stand the rope meets his legs and nothing new: the
# last stand is won by winding them. With the plinth he stands on or the
# planters beside him solid to the rope it never reached a leg, and no boss
# could be beaten (tests/test_last_stands.gd).
const BOSS_ROPE_ROOM := 200.0

static func _by_a_boss(m: Node2D, r: Rect2) -> bool:
	for i: int in m.rope_roaming:
		var leg: Vector2 = m.poles[i]
		if leg.distance_to(leg.clamp(r.position, r.end)) < BOSS_ROPE_ROOM:
			return true
	return false


# true when the rope already has an obstacle in this solid
static func _rope_knows(m: Node2D, r: Rect2) -> bool:
	if _rope_rect_at(m, r):
		return true
	for p: Vector2 in m.poles:
		if r.grow(2.0).has_point(p):
			return true
	return false


static func _rope_rect_at(m: Node2D, r: Rect2) -> bool:
	for rr: Rect2 in m.rope_rects:
		if rr.grow(4.0).has_point(r.get_center()) or rr.intersection(r).get_area() > r.get_area() * 0.5:
			return true
	return false


static func add_rope_point(m: Node2D, p: Vector2, radius: float, soft := true) -> void:
	m.poles.append(p)
	m.rope_radii.append(radius)
	if soft:
		m.rope_soft.append(p)

const CROSS_SECTIONS := {
	"street": ["road", 160.0, "sidewalk", 120.0],    # a traffic lane; the bike lane side
	"rain": ["none", 0.0, "none", 0.0],             # a shopping street, shopfronts on the paving
	"market": ["none", 0.0, "none", 0.0],             # a market hall: its walls at the aisles
	"oldtown": ["none", 0.0, "none", 0.0],            # an alley: walls at the paving
	"station": ["none", 0.0, "none", 0.0],          # indoors: the walls are the concourse's
	"site": ["sidewalk", 60.0, "sidewalk", 60.0],
	"spook": ["none", 0.0, "none", 0.0],              # an old-town street and its plaça
	"scrap": ["grass", 70.0, "grass", 70.0],          # weeds up to the chain-link
	"guell": ["none", 0.0, "none", 0.0],              # rubble-stone terrace walls
	"neteja": ["none", 0.0, "none", 0.0],             # a back street
	"partit": ["none", 0.0, "none", 0.0],             # sidewalks drawn inside the path (systems/partit.gd)
	"port": ["none", 0.0, "none", 0.0],
	"reial": ["none", 0.0, "none", 0.0],               # quayside and harbor drawn in systems/port.gd
	"vet": ["none", 0.0, "none", 0.0],
	"tibidabo": ["none", 0.0, "none", 0.0],
	"aigues": ["none", 0.0, "none", 0.0],          # the fence and the cut bank at the track
	"horta": ["none", 0.0, "none", 0.0],           # lawns and the maze drawn in systems/horta.gd
	"superilla": ["none", 0.0, "none", 0.0],       # Poblenou superblock drawn in systems/superilla.gd
	"raval": ["none", 0.0, "none", 0.0],           # promenade and plaza drawn in systems/boss_gat.gd
	"gracia": ["none", 0.0, "none", 0.0],          # a narrow street: the houses at the paving
	"carmel": ["none", 0.0, "none", 0.0],          # sunset panorama and hillside slopes in systems/carmel.gd
	"forum": ["none", 0.0, "none", 0.0],           # coastal concrete plaza and bathing esplanade in systems/forum.gd
	"metro": ["none", 0.0, "none", 0.0],           # underground: tiled walls and tunnels in systems/metro.gd
	"diagonal": ["none", 0.0, "none", 0.0],        # the promenade, the track and the turned grid in systems/diagonal.gd
	"blai": ["none", 0.0, "none", 0.0],            # the bar street, its placeta and the roofs in systems/blai.gd
	"santpau": ["none", 0.0, "none", 0.0],         # the hospital grounds, pavilions and gardens in systems/santpau.gd
	"ronda": ["none", 0.0, "none", 0.0],           # Costa Brava cliff path, headlands and coves in systems/ronda.gd
	"encants": ["none", 0.0, "none", 0.0],         # flea market under the mirrored canopy (systems/encants.gd)
	"tarragona": ["none", 0.0, "none", 0.0],       # Roman city at dusk in systems/tarragona.gd
	"vic": ["none", 0.0, "none", 0.0],             # inland market town, Mercadal and Mèder bridge in systems/vic.gd
	"girona": ["none", 0.0, "none", 0.0],          # Onyar houses, Eiffel bridge, steps and Plaça de Sant Feliu in systems/girona.gd
	"poblenou": ["none", 0.0, "none", 0.0],        # Rambla del Poblenou and Plaça de Prim in systems/poblenou.gd
	"xemeneies": ["none", 0.0, "none", 0.0],       # Les Tres Xemeneies murals, chimneys and skate ledges in systems/xemeneies.gd
	"llucia": ["none", 0.0, "none", 0.0],          # Fira de Santa Llúcia Christmas market and Caga Tió in systems/llucia.gd
	"santacoloma": ["none", 0.0, "none", 0.0],     # Mercat del Fondo and Plaça del Rellotge in systems/santacoloma.gd
	"sarria": ["none", 0.0, "none", 0.0],          # the village houses at the paving, in systems/sarria.gd
	"eixample": ["none", 0.0, "none", 0.0],        # the grid street and its blocks in systems/eixample.gd
	"angels": ["none", 0.0, "none", 0.0],          # skate plaza, museum and convent in systems/angels.gd
	"poble": ["none", 0.0, "none", 0.0],           # walled architectural village in systems/poble.gd
	"sitges": ["none", 0.0, "none", 0.0],          # promenade, sea, La Punta rock and church in systems/sitges.gd
	"ciutadella": ["none", 0.0, "none", 0.0],      # the park and the mammoth's lawn in systems/ciutadella.gd
	"cremada": ["none", 0.0, "none", 0.0],         # Carrer del Mar: the houses at the paving
	"aeroport": ["none", 0.0, "none", 0.0],        # Terminal 1: glass curtain wall and boarding gates
	"montserrat": ["none", 0.0, "none", 0.0],      # Montserrat mountain trail and terrace
	"molina": ["none", 0.0, "none", 0.0],          # La Molina's piste between the snowbanks
	"atraccions": ["none", 0.0, "none", 0.0],      # theme park path, lands in systems/atraccions.gd
	# flood wall on the left, grass then the river on the right
	"besos": ["none", 0.0, "grass", 120.0],
}

# El Besos, the floodable river park. The path sits left of centre so the
# grass, the shallow margin and the deep channel all fit in the frame.
const BESOS_CX := 400.0
const BESOS_HALF := 200.0
const BESOS_SHALLOW_X := 720.0
const BESOS_SHALLOW_W := 190.0
const BESOS_DEEP_X := 910.0
const BESOS_DEEP_W := 320.0
# the inflatable rubber weir (assut inflable) and the raised maintenance apron.
# The deep front holds first at the weir, then at the apron midpoint.
const BESOS_WEIR_JAM_Y := -3112.0
const BESOS_JAM_Y := -2050.0
const BESOS_APRON := Rect2(260.0, BESOS_JAM_Y, 240.0, 220.0)


# the brink lesson's pond, on the grass just off the path's east edge
# the benches the owner waits on at the quiet lessons ("bench" in
# systems/tutorial.gd): a seat under where they stop, the backrest behind them
static func tutorial_benches(m: Node2D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not m.tutorial_mode:
		return out
	for i in range(TUT.step_count()):
		if not bool(TUT.step(i).get("bench", false)):
			continue
		var hp: Vector2 = m.tut_hold_point(i)
		var r := Rect2(hp.x - 26.0, hp.y - 10.0, 52.0, 14.0)
		# the yard's steps share one bench
		if not out.has(r):
			out.append(r)
	return out


static func tutorial_pond(m: Node2D) -> Rect2:
	var y: float = TUT.POND_Y
	var e: Vector2 = m.walk_edges(y)
	return Rect2(e.y + 20.0, y - 90.0, TUT_POND_W, 150.0)


# EL GOTIC, in level space against its own walls
const GOTIC_BRIDGE_Y := -1150.0
const GOTIC_STEPS_Y := -2000.0
const GOTIC_PLACA := Vector2(680.0, -2800.0)
const GOTIC_BASIN_R := 42.0          # its fountain, to the plinth's edge


# a point this far in from the west (east=false) or east wall at height y
static func gotic_wall(m: Node2D, y: float, east: bool, inset: float) -> Vector2:
	var e: Vector2 = m.walk_edges(y)
	return Vector2((e.y - inset) if east else (e.x + inset), y)


static func gotic(m: Node2D) -> void:
	# EL GOTIC: medieval alleys, walls straight onto the paving, laundry
	# overhead, cats on the ledges, bollards where it pinches, steps, the
	# stone bridge between two buildings, flowerpots at the doors, scooters
	# parked against the walls, and the plaça with its fountain. None of the
	# market's stalls.
	m.gate_text = "PLAÇA"
	if not m.tutorial_mode:
		m.scooter = Walks.part("res://systems/scooter.gd").new()
	m.stalls.clear()
	m.stall_kinds.clear()
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	m.poles.clear()
	# bollards in the middle where the alley jinks: wind the owner round one
	for y: float in [-650.0, -1580.0, -3500.0, -4050.0]:
		var e: Vector2 = m.walk_edges(y)
		m.poles.append(Vector2((e.x + e.y) * 0.5, y))
	# the plaça's plane tree
	m.poles.append(GOTIC_PLACA + Vector2(-150.0, -60.0))
	m.deco_pole_count = m.poles.size()
	# flanking stone stanchions for Castellers de Barcelona in the plaça
	m.poles.append(Walks.part("res://systems/gotic_castellers.gd").STANCHION_L)
	m.poles.append(Walks.part("res://systems/gotic_castellers.gd").STANCHION_R)
	# scooters parked against the walls: light props that bodies/the strap tip
	m.scooters = Array([gotic_wall(m, -1300.0, false, 26.0), gotic_wall(m, -2100.0, true, 26.0),
		gotic_wall(m, -3650.0, false, 26.0), gotic_wall(m, -4400.0, true, 26.0)], TYPE_VECTOR2, &"", null)
	m.benches = Array([GOTIC_PLACA + Vector2(-250.0, 80.0), GOTIC_PLACA + Vector2(250.0, -80.0)], TYPE_VECTOR2, &"", null)
	m.bins = Array([gotic_wall(m, -900.0, true, 26.0), gotic_wall(m, -3200.0, false, 26.0)], TYPE_VECTOR2, &"", null)
	# the stone basin itself: she drinks anywhere round its rim (fountain_radius)
	m.fountains = Array([GOTIC_PLACA], TYPE_VECTOR2, &"", null)
	m.performers = Array([GOTIC_PLACA + Vector2(150.0, 110.0)], TYPE_VECTOR2, &"", null)
	m.wallcat_spots = Array([
		gotic_wall(m, -900.0, false, 8.0), gotic_wall(m, -1450.0, true, 8.0),
		gotic_wall(m, -2100.0, false, 8.0), gotic_wall(m, -3350.0, true, 8.0),
		gotic_wall(m, -3950.0, false, 8.0), gotic_wall(m, -4300.0, true, 8.0),
	], TYPE_VECTOR2, &"", null)
	m.laundry_lines = Array([-1000.0, -1850.0, -3450.0, -3900.0, -4400.0], TYPE_FLOAT, &"", null)
	# the owner walks round the fountain, not through it (east side)
	m.islands = Array([{"rect": Rect2(GOTIC_PLACA - Vector2(40.0, 40.0), Vector2(80.0, 80.0)), "side": 1.0}], TYPE_DICTIONARY, &"", null)


# EL MOSAIC: Park Guell's style, walked uphill (docs/LEVEL_DESIGN.md). Sandy
# gravel and rubble stone underfoot; the colour only where Gaudi put it -
# the gatehouse roofs, the salamander, the column medallions and the bench.
const MOSAIC_STAIR_Y0 := -500.0       # the dragon stair, bottom step
const MOSAIC_STAIR_Y1 := -1350.0      # ...and top
const MOSAIC_SALAMANDER := Vector2(640.0, -930.0)
const MOSAIC_SALAMANDER_SIZE := Vector2(110.0, 200.0)
const MOSAIC_HALL_Y0 := -1550.0       # the hypostyle hall
const MOSAIC_HALL_Y1 := -2550.0
# six columns across and nine deep, the owner's lane left down the middle
const MOSAIC_HALL_COLS: Array[float] = [350.0, 460.0, 575.0, 705.0, 820.0, 930.0]
const MOSAIC_HALL_ROWS: Array[float] = [-1660.0, -1760.0, -1860.0, -1960.0, -2060.0, -2160.0, -2260.0, -2360.0, -2460.0]
# Jujol's large trencadis ceiling medallions in the vaults between the Doric columns
const MOSAIC_JUJOL_MEDALLIONS: Array[Vector2] = [
	Vector2(517.5, -1810.0),
	Vector2(762.5, -1810.0),
	Vector2(517.5, -2310.0),
	Vector2(762.5, -2310.0),
]
const MOSAIC_PLAZA_Y0 := -2750.0      # the plaza and its serpentine bench
const MOSAIC_PLAZA_Y1 := -3650.0
const MOSAIC_BAY := 150.0
const MOSAIC_VIADUCT_Y0 := -4100.0    # the viaduct
const MOSAIC_VIADUCT_Y1 := -4650.0
const MOSAIC_VIADUCT_CX := 590.0
# the viaduct's colonnade: the leaning outer row against the hill, the inner
# row this far in from it, columns this far apart along each
const MOSAIC_VIADUCT_OUTER := 30.0
const MOSAIC_VIADUCT_INNER := 130.0
const MOSAIC_VIADUCT_STEP := 80.0
const MOSAIC_CALVARY := Vector2(790.0, -4790.0)


static func mosaic_palms(m: Node2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for pl: Vector2 in [Vector2(-130.0, -3810.0), Vector2(120.0, -3990.0)]:
		var e: Vector2 = m.walk_edges(pl.y)
		out.append(Vector2((e.x + e.y) * 0.5 + pl.x, pl.y))
	return out


static func mosaic(m: Node2D, hyd_list: Array, keb_list: Array) -> void:
	m.gate_text = "EL CALVARI"
	if not m.tutorial_mode:
		m.gardener = Walks.part("res://systems/gardener.gd").new()
	m.pond = Rect2()
	# no pond, so no duck family off it (El Parc's set them before this)
	m.duck_ys.clear()
	m.patches.clear()
	m.stalls.clear()
	m.stall_kinds.clear()
	m.poles.clear()
	# the hypostyle hall: a grid of fat Doric columns, a clear lane between
	# the middle two for the owner, the best pole forest in the game
	for y: float in MOSAIC_HALL_ROWS:
		for x: float in MOSAIC_HALL_COLS:
			m.poles.append(Vector2(x, y))
	# the viaduct's colonnade down its east side: the covered walk between
	# the leaning outer row and the inner row, staggered
	var vy := MOSAIC_VIADUCT_Y0 - 40.0
	while vy > MOSAIC_VIADUCT_Y1 + 20.0:
		m.poles.append(Vector2(m.walk_edges(vy).y - MOSAIC_VIADUCT_OUTER, vy))
		var iy := vy - MOSAIC_VIADUCT_STEP * 0.5
		if iy > MOSAIC_VIADUCT_Y1 + 20.0:
			m.poles.append(Vector2(m.walk_edges(iy).y - MOSAIC_VIADUCT_INNER, iy))
		vy -= MOSAIC_VIADUCT_STEP
	m.deco_pole_count = m.poles.size()
	# two palms in rubble-stone collars where the path climbs from the plaza
	# to the viaduct: something to wind your human round on the way up
	for pp: Vector2 in mosaic_palms(m):
		m.poles.append(pp)
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	m.benches = Array([], TYPE_VECTOR2, &"", null)
	m.bins = Array([Vector2(m.walk_edges(-300.0).x + 30.0, -300.0), Vector2(m.walk_edges(-3700.0).y - 30.0, -3700.0)],
		TYPE_VECTOR2, &"", null)
	# the drink is the water from the salamander's mouth
	m.fountains = Array([MOSAIC_SALAMANDER + Vector2(0.0, MOSAIC_SALAMANDER_SIZE.y * 0.5 + 18.0)], TYPE_VECTOR2, &"", null)
	# a guitarist in the viaduct, a fan seller on the plaza
	m.performers = Array([Vector2(m.walk_edges(-4400.0).x + 60.0, -4400.0),
		Vector2(m.walk_edges(-3200.0).x + 80.0, -3200.0)], TYPE_VECTOR2, &"", null)
	# agave planters of rubble stone: what gets marked here
	hyd_list.clear()
	for hy: Array in [[-300.0, false], [-1450.0, true], [-2650.0, false], [-3850.0, true], [-4550.0, true]]:
		var e: Vector2 = m.walk_edges(float(hy[0]))
		hyd_list.append(Vector2(e.x + 30.0 if bool(hy[1]) else e.y - 30.0, float(hy[0])))
	# tourists' dropped snacks
	keb_list.clear()
	for k: Vector2 in [Vector2(560.0, -1450.0), Vector2(760.0, -3100.0), Vector2(520.0, -3500.0)]:
		keb_list.append(k)
	# the owner walks round the salamander on its east side
	m.islands = Array([{"rect": Rect2(MOSAIC_SALAMANDER - MOSAIC_SALAMANDER_SIZE * 0.5 - Vector2(24.0, 24.0),
		MOSAIC_SALAMANDER_SIZE + Vector2(48.0, 48.0)), "side": 1.0}], TYPE_DICTIONARY, &"", null)
	m.drac_dodges = 0
	m.drac_wound = false
	m.drac_tripped = false
	m.drac_bowled = false
	m.drac_booped = false
	m.drac_slid = false
	m.drac_settled = false
	var drac: RefCounted = Walks.part("res://systems/boss_drac.gd").new()
	drac.setup(m)
	m.drac = drac


# LA NETEJA: a narrow back street at dawn, on the morning the sweeper comes
# through. The home leg is a run, so the street stays runnable: what narrows
# it is what a back street has at that hour - dumpsters out at the kerbs
# scooters parked up, delivery crates stacked by the dumpsters, the
# lampposts, washing overhead, the shops' shutters still down, and the wet
# streaks and puddles the water truck left.
const NETEJA_DUMPSTERS: Array = [[-1000.0, true], [-1900.0, false], [-2800.0, true], [-3600.0, false], [-4300.0, true]]
const NETEJA_DUMPSTER := Vector2(46.0, 90.0)
const NETEJA_SCOOTERS: Array = [[-1450.0, false], [-2350.0, true], [-3200.0, false], [-4000.0, true]]
# the dumpsters the sweeper snags a broom on, by y: the chase's two respites
const NETEJA_JAMS: Array[float] = [-3600.0, -1900.0]
# the street's own bins, by y and kerb: the bag chore needs somewhere to go.
# Each is a solid kerb obstacle, set between the dumpsters and clear of every
# hydrant, snack, crate stack and lamppost.
const NETEJA_BINS: Array = [[-600.0, false], [-3000.0, true]]
# the pee posts and the dropped snacks. Listed here so they are La Neteja's
# own content, not whatever the market skeleton it was cut from leaves behind.
const NETEJA_HYDRANTS: Array[Vector2] = [
	Vector2(345, -600), Vector2(935, -1900), Vector2(345, -3600),
	Vector2(935, -2900), Vector2(345, -4400),
]
const NETEJA_SNACKS: Array[Vector2] = [
	Vector2(500, -900), Vector2(780, -1250), Vector2(620, -1800),
	Vector2(540, -2380), Vector2(760, -3000), Vector2(600, -3650),
	Vector2(820, -4250), Vector2(480, -4550),
]


static func besos_water_rect(m: Node2D) -> Rect2:
	var y0 := float(m.GATE_Y) + 40.0
	var y1 := float(m.START_Y) - 40.0
	return Rect2(BESOS_SHALLOW_X, y0, BESOS_SHALLOW_W, y1 - y0)


static func besos_deep_rect(m: Node2D) -> Rect2:
	var y0 := float(m.GATE_Y) + 40.0
	var y1 := float(m.START_Y) - 40.0
	return Rect2(BESOS_DEEP_X, y0, BESOS_DEEP_W, y1 - y0)


const BESOS_LAMP_OUT := 44.0


static func besos(m: Node2D, hyd_list: Array, keb_list: Array) -> void:
	# A paved path against the flood wall, grass toward the river, lamps
	# where a street would have hydrants. No traffic: the lane is for people.
	# not "El Prat", the meadow: that is a town by the city's other river
	m.gate_text = "PARC FLUVIAL"
	if not m.tutorial_mode:
		m.ornitoleg = Walks.part("res://systems/ornitoleg.gd").new()
	m.lane_ys = Array([], TYPE_FLOAT, &"", null)
	m.stalls.clear()
	m.stall_kinds.clear()
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.poles.clear()
	for yy: float in [-600.0, -1400.0, -2250.0, -2500.0, -3400.0, -3950.0, -4500.0]:
		# out from the flood wall far enough to run all the way round
		m.poles.append(Vector2(m.walk_edges(yy).x + BESOS_LAMP_OUT, yy))
	m.deco_pole_count = m.poles.size()
	m.bins = Array([Vector2(m.sw_l + 120.0, -800.0), Vector2(m.sw_l + 140.0, -3200.0)], TYPE_VECTOR2, &"", null)
	m.benches = Array([
		Vector2(m.sw_r - 36.0, -1200.0),
		Vector2(m.sw_r - 36.0, -2250.0),
		Vector2(m.sw_r - 36.0, -3650.0),
	], TYPE_VECTOR2, &"", null)
	m.fountains = Array([Vector2(m.sw_l + 48.0, -2800.0)], TYPE_VECTOR2, &"", null)
	m.cone_spots = Array([
		Vector2(m.walk_cx, -500.0), Vector2(m.walk_cx + 40.0, -1100.0),
		Vector2(m.walk_cx - 30.0, -2300.0), Vector2(m.walk_cx + 20.0, -3000.0),
		Vector2(m.walk_cx, -3700.0), Vector2(m.walk_cx - 40.0, -4400.0),
	], TYPE_VECTOR2, &"", null)
	m.chase_jams.clear()
	m.chase_kerb_blocks.clear()
	m.chase_jams.append(Vector2(m.walk_cx, BESOS_WEIR_JAM_Y))
	m.chase_jams.append(Vector2(BESOS_APRON.get_center().x, BESOS_JAM_Y))
	hyd_list.assign([
		Vector2(m.sw_l + 80.0, -1000.0), Vector2(m.sw_l + 90.0, -1700.0),
		Vector2(m.sw_l + 70.0, -2900.0), Vector2(m.sw_l + 100.0, -3900.0),
		Vector2(m.sw_l + 80.0, -4700.0),
	])
	keb_list.assign([Vector2(m.walk_cx + 50.0, -1600.0), Vector2(m.walk_cx - 20.0, -4100.0)])


static func neteja_kerb(m: Node2D, y: float, west: bool, inset: float) -> Vector2:
	var e: Vector2 = m.walk_edges(y)
	return Vector2(e.x + inset if west else e.y - inset, y)


static func neteja_dumpsters(m: Node2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for d: Array in NETEJA_DUMPSTERS:
		out.append(neteja_kerb(m, float(d[0]), bool(d[1]), NETEJA_DUMPSTER.x * 0.5 + 6.0))
	return out


static func neteja(m: Node2D, hyd_list: Array, keb_list: Array) -> void:
	m.gate_text = "PLAÇA"
	if not m.tutorial_mode:
		m.escombriaire = Walks.part("res://systems/escombriaire.gd").new()
	hyd_list.assign(NETEJA_HYDRANTS)
	keb_list.assign(NETEJA_SNACKS)
	m.stalls = Array([], TYPE_VECTOR2, &"", null)
	m.stall_kinds.clear()
	m.performers = Array([], TYPE_VECTOR2, &"", null)
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.benches = Array([], TYPE_VECTOR2, &"", null)
	# the market skeleton's open manholes do not belong here: four warning
	# cones round a hole in the middle of the chase
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	# the market skeleton's four bins do not belong to this street. Two of
	# its own, at the kerbs (the fit below leaves them where they are)
	m.bins = Array([], TYPE_VECTOR2, &"", null)
	for bn: Array in NETEJA_BINS:
		m.bins.append(neteja_kerb(m, float(bn[0]), bool(bn[1]), 26.0))
	m.fountains = Array([Vector2(640, -3100)], TYPE_VECTOR2, &"", null)
	m.laundry_lines = Array([-900.0, -1700.0, -2500.0, -3300.0, -4100.0], TYPE_FLOAT, &"", null)
	m.poles.clear()
	# a slalom of lampposts down the middle, far enough apart to run between,
	# close enough that a straight line snags the leash
	for yy in [-1300.0, -2200.0, -3700.0, -4500.0]:
		m.poles.append(Vector2(m.walk_cx + (55.0 if int(yy) % 200 == 0 else -55.0), yy))
	m.deco_pole_count = m.poles.size()
	# scooters parked at the kerbs: light props that bodies/the strap tip
	m.scooters = Array([], TYPE_VECTOR2, &"", null)
	for sc: Array in NETEJA_SCOOTERS:
		var sp := neteja_kerb(m, float(sc[0]), bool(sc[1]), 22.0)
		m.scooters.append(sp)
	# a hydrant a dumpster has been parked over is moved up the kerb
	for hi in range(hyd_list.size()):
		var hp: Vector2 = hyd_list[hi]
		for d: Vector2 in neteja_dumpsters(m):
			if absf(hp.y - d.y) < NETEJA_DUMPSTER.y * 0.5 + 40.0 and (hp.x > m.walk_cx) == (d.x > m.walk_cx):
				hyd_list[hi] = Vector2(hp.x, d.y - 250.0)
	# delivery crates stacked by the dumpsters (spawn_cones lays crates
	# here, not cones)
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	for d: Vector2 in neteja_dumpsters(m):
		# two crates at the street-side corner, so they read as a stack and
		# stay off the hydrant and the bin
		var into := 16.0 if d.x < m.walk_cx else -16.0
		var past := NETEJA_DUMPSTER.y * 0.5
		m.cone_spots.append(d + Vector2(into, past + 22.0))
		m.cone_spots.append(d + Vector2(into, past + 48.0))
	# where the kill line is when a broom reaches a jamming dumpster's end,
	# and what is parked at the kerbs for the brooms to swing in round
	m.chase_jams.clear()
	m.chase_kerb_blocks.clear()
	for d: Vector2 in neteja_dumpsters(m):
		m.chase_kerb_blocks.append(Rect2(d - NETEJA_DUMPSTER * 0.5, NETEJA_DUMPSTER))
		if NETEJA_JAMS.has(d.y):
			m.chase_jams.append(Vector2(d.x, d.y - NETEJA_DUMPSTER.y * 0.5 - 4.0))
	for sp: Vector2 in m.scooters:
		m.chase_kerb_blocks.append(Rect2(sp - Vector2(16.0, 28.0), Vector2(32.0, 56.0)))
	# a bin is a pole-sized body at the kerb: the brooms swing in round it
	for bn: Vector2 in m.bins:
		m.chase_kerb_blocks.append(Rect2(bn - Vector2(m.POLE_RADIUS, m.POLE_RADIUS), Vector2(m.POLE_RADIUS, m.POLE_RADIUS) * 2.0))
	# what the water truck left: puddles in the gutters and down the middle
	for pz: Array in [[-800.0, 0.2], [-1650.0, 0.75], [-2550.0, 0.3], [-3400.0, 0.7], [-4150.0, 0.35]]:
		m.patches.append({"y": float(pz[0]), "at": float(pz[1]), "rx": 60.0, "ry": 34.0,
			"seed": 1.7 + float(pz[1]) * 3.0, "kind": "puddle"})


# LA CASTANYADA: the chestnut festival at night, in an old-town plaça. The
# roaster is the landmark in the middle of the plaça (solid; the owner walks
# round it), a little stage on its west side with the band on it, plane trees
# round it, festival stalls along the street - chestnuts, panellets, roast
# sweet potatoes, sweets - paper-lantern strings overhead, confetti and
# chocolate underfoot (the dog must not eat the chocolate), and hessian sacks
# of chestnuts where a street has hydrants.
const CAST_PLACA := Vector2(640.0, -2700.0)
# the castanyera's cart: the walk's landmark, big enough to read as one
const CAST_ROASTER := Vector2(170.0, 96.0)
# where it stands: a little east of the plaça's middle, so walkers keep their
# lane between it and the stage
const CAST_ROASTER_AT := Vector2(680.0, -2700.0)
const CAST_LANTERN_YS: Array[float] = [-700.0, -1150.0, -1600.0, -2050.0, -3350.0, -3800.0, -4250.0]
# [y, west side?, kind]
const CAST_STALLS: Array = [
	[-850.0, true, "panellets"], [-1200.0, false, "castanyes"], [-1650.0, true, "moniatos"],
	[-2400.0, false, "panellets"], [-2950.0, false, "sweets"],
	[-3700.0, false, "moniatos"], [-4100.0, true, "sweets"], [-4450.0, false, "castanyes"],
]
# more stalls in the gaps between those, so the street between the festival
# points is never bare paving; added after them, so the litter by every other
# stall (cone_spots) stays where it was
const CAST_STALLS_MORE: Array = [
	[-450.0, true, "castanyes"], [-1900.0, false, "sweets"], [-3300.0, true, "moniatos"],
]
# where the roaster's queue stands, from the roaster's middle: down from its
# south-west corner, clear of the owner's way round its east side
const CAST_QUEUE: Array[Vector2] = [Vector2(-50.0, 80.0), Vector2(-60.0, 114.0), Vector2(-54.0, 148.0),
	Vector2(-68.0, 182.0), Vector2(-60.0, 216.0), Vector2(-72.0, 250.0)]


static func castanyada_stage(m: Node2D) -> Rect2:
	var e: Vector2 = m.walk_edges(CAST_PLACA.y)
	return Rect2(e.x + 14.0, CAST_PLACA.y - 190.0, 110.0, 300.0)


static func castanyada(m: Node2D, hyd_list: Array, keb_list: Array) -> void:
	m.gate_text = "PLAÇA"
	if not m.tutorial_mode:
		m.castanyera = Walks.part("res://systems/castanyera.gd").new()
	m.stalls.clear()
	m.stall_kinds.clear()
	for st: Array in CAST_STALLS + CAST_STALLS_MORE:
		var e: Vector2 = m.walk_edges(float(st[0]))
		m.stalls.append(Vector2(e.x + 62.0 if bool(st[1]) else e.y - 62.0, float(st[0])))
		m.stall_kinds.append(String(st[2]))
	m.poles.clear()
	# the plaça's plane trees
	for t: Vector2 in [Vector2(-300.0, -300.0), Vector2(300.0, -330.0), Vector2(310.0, 320.0), Vector2(-180.0, 360.0)]:
		m.poles.append(CAST_PLACA + t)
	m.deco_pole_count = m.poles.size()
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	# the bench stands well off the roaster: walkers and their dogs pass
	# between the two
	m.benches = Array([CAST_PLACA + Vector2(340.0, 60.0)], TYPE_VECTOR2, &"", null)
	var eb: Vector2 = m.walk_edges(-1400.0)
	m.bins = Array([Vector2(eb.y - 26.0, -1400.0), Vector2(m.walk_edges(-3950.0).x + 26.0, -3950.0)], TYPE_VECTOR2, &"", null)
	m.fountains = Array([Vector2(m.walk_edges(-1000.0).y - 30.0, -1000.0)], TYPE_VECTOR2, &"", null)
	# the band on the stage, and a juggler in the street
	var stage := castanyada_stage(m)
	m.performers = Array([stage.get_center() + Vector2(0.0, -60.0), stage.get_center() + Vector2(0.0, 60.0),
		Vector2(m.walk_edges(-3600.0).x + 70.0, -3600.0)], TYPE_VECTOR2, &"", null)
	# litter round the stalls
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	for i in range(0, CAST_STALLS.size(), 2):
		m.cone_spots.append(m.stalls[i] + Vector2(0.0, -60.0))
	# sweets underfoot everywhere, chocolate among them: steer past it
	m.candy_spots = Array([
		Vector2(560, -1000), Vector2(720, -1450), Vector2(590, -1850),
		CAST_PLACA + Vector2(-130.0, 150.0), CAST_PLACA + Vector2(140.0, 120.0), CAST_PLACA + Vector2(60.0, -200.0),
		Vector2(700, -3500), Vector2(570, -3950), Vector2(710, -4350),
	], TYPE_VECTOR2, &"", null)
	# hessian sacks of chestnuts: what gets marked
	hyd_list.clear()
	for hy: Array in [[-600.0, false], [-1450.0, true], [-2300.0, true], [-3550.0, true], [-4300.0, false]]:
		var e2: Vector2 = m.walk_edges(float(hy[0]))
		hyd_list.append(Vector2(e2.x + 30.0 if bool(hy[1]) else e2.y - 30.0, float(hy[0])))
	# a dropped paper cone of chestnuts, and a panellet off a tray
	keb_list.clear()
	for k: Vector2 in [Vector2(700.0, -1300.0), CAST_PLACA + Vector2(200.0, -120.0), Vector2(580.0, -4000.0)]:
		keb_list.append(k)
	# the owner walks round the roaster on its east side
	m.islands = Array([{"rect": Rect2(CAST_ROASTER_AT - CAST_ROASTER * 0.5 - Vector2(20.0, 20.0), CAST_ROASTER + Vector2(40.0, 40.0)),
		"side": 1.0}], TYPE_DICTIONARY, &"", null)


# EL MERCAT: a covered market hall, the Boqueria kind. In under an iron and
# stained-glass arch, then the hall: four blocks of stalls down the middle
# (solid; the owner keeps to one aisle, the dog takes either), an iron column
# at every corner to wind the leash on, stalls along both walls - fruit, the
# fish counter on its ice, jamon, olives, juices, sweets - meltwater and fish
# scales in front of the fish, crates stacked behind the fruit, sawdust, and
# a terrazzo floor, with a floor drain in the middle aisle. Crates, parked
# shopping trolleys and shoppers along the walls between the stalls, and a
# delivery van and shop awnings on the street outside (world/mercat.gd).
# Out through the far door into the plaça.
const MERCAT_ARCH_Y := -700.0
const MERCAT_DOOR_Y := -4650.0
const MERCAT_HALL_HALF := 400.0
const MERCAT_BLOCKS: Array[Rect2] = [
	Rect2(545.0, -1500.0, 190.0, 300.0), Rect2(545.0, -2400.0, 190.0, 300.0),
	Rect2(545.0, -3300.0, 190.0, 300.0), Rect2(545.0, -4200.0, 190.0, 300.0),
]
# [y, west wall?, kind]
const MERCAT_WALL_STALLS: Array = [
	[-1050.0, false, "fruit"], [-1250.0, true, "juice"], [-1750.0, false, "jamon"],
	[-2050.0, true, "fish"], [-2650.0, false, "olives"], [-2950.0, true, "fruit"],
	[-3550.0, false, "sweets"], [-3850.0, true, "jamon"], [-4350.0, false, "fruit"],
	[-4450.0, true, "fish"],
]
const MERCAT_DRAIN := Vector2(640.0, -1920.0)
# how far each column stands out from its block's corner, diagonally; less
# than nothing is in. A pole's radius in, its body is flush with both faces:
# 6 px out it stood 16 px proud of the end face, and a dog held straight into
# the block slid along it into the pocket by the column and stayed there,
# the leash round the column to your human in the aisle. Out far enough to
# leave a gap, your human walked into the slot and wedged (#153)
const MERCAT_COLUMN_SET := -10.0
# how far past each stall block the owner already keeps to its side: the
# whole cross aisle between two blocks (900 apart, 300 long, grown by 20)
const MERCAT_ISLAND_LEAD := 560.0
# and how steeply he cuts across to it: 1.4 sideways for each 1 forward
# (0.8 elsewhere), so 560 forward carries him the 400-odd across
const MERCAT_ISLAND_STEER := 1.4


static func mercat_stall_pos(m: Node2D, i: int) -> Vector2:
	var st: Array = MERCAT_WALL_STALLS[i]
	var e: Vector2 = m.walk_edges(float(st[0]))
	# its back against the hall wall: half the stall's width in from it
	var half: float = m.STALL_BODY_SIZE.x * 0.5
	return Vector2(e.x + half if bool(st[1]) else e.y - half, float(st[0]))


# where a customer (or a dog with a delivery) stands at a wall stall
static func mercat_stall_front(m: Node2D, i: int) -> Vector2:
	var p := mercat_stall_pos(m, i)
	var st: Array = MERCAT_WALL_STALLS[i]
	return p + Vector2(80.0 if bool(st[1]) else -80.0, 0.0)


static func mercat(m: Node2D, hyd_list: Array, keb_list: Array) -> void:
	m.gate_text = "PLAÇA"
	m.stalls.clear()
	m.stall_kinds.clear()
	for i in range(MERCAT_WALL_STALLS.size()):
		m.stalls.append(mercat_stall_pos(m, i))
		m.stall_kinds.append(String(MERCAT_WALL_STALLS[i][2]))
	m.poles.clear()
	# the hall's iron columns, one at each corner of every stall block, set
	# into the corner, so the column and the block are one obstacle with no
	# slot or pocket at it (MERCAT_COLUMN_SET)
	for blk: Rect2 in MERCAT_BLOCKS:
		for c: Vector2 in [blk.position + Vector2(-MERCAT_COLUMN_SET, -MERCAT_COLUMN_SET),
				Vector2(blk.end.x + MERCAT_COLUMN_SET, blk.position.y - MERCAT_COLUMN_SET),
				Vector2(blk.position.x - MERCAT_COLUMN_SET, blk.end.y + MERCAT_COLUMN_SET),
				blk.end + Vector2(MERCAT_COLUMN_SET, MERCAT_COLUMN_SET)]:
			m.poles.append(c)
	m.deco_pole_count = m.poles.size()
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.benches = Array([], TYPE_VECTOR2, &"", null)
	# the floor drain is a grate in the floor (Mercat.draw_floor_drain), not
	# an open manhole: nothing to fall down indoors
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	# the greengrocer's van, unloading at the kerb before the arch
	m.vans = Array([Walks.of("market").VAN], TYPE_VECTOR2, &"", null)
	var ew: Vector2 = m.walk_edges(-2400.0)
	m.bins = Array([Vector2(ew.x + 26.0, -2350.0), Vector2(ew.y - 26.0, -3450.0)], TYPE_VECTOR2, &"", null)
	m.fountains = Array([Vector2(m.walk_edges(-900.0).x + 30.0, -900.0)], TYPE_VECTOR2, &"", null)
	# a busker under the arch, where the acoustics are
	m.performers = Array([Vector2(820.0, MERCAT_ARCH_Y + 60.0)], TYPE_VECTOR2, &"", null)
	# crates stacked out behind the fruit stalls
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	for i in range(MERCAT_WALL_STALLS.size()):
		if String(MERCAT_WALL_STALLS[i][2]) == "fruit":
			m.cone_spots.append(mercat_stall_pos(m, i) + Vector2(0.0, -58.0))
	# crate stacks of oranges at the wall between stalls: what gets marked here
	hyd_list.clear()
	for y: float in [-900.0, -1550.0, -2350.0, -3200.0, -4000.0]:
		var e: Vector2 = m.walk_edges(y)
		hyd_list.append(Vector2(e.x + 30.0 if int(absf(y)) % 2 == 0 else e.y - 30.0, y))
	# dropped produce in the aisles
	keb_list.clear()
	for k: Vector2 in [Vector2(470.0, -1300.0), Vector2(810.0, -2000.0), Vector2(470.0, -2800.0),
			Vector2(810.0, -3500.0), Vector2(470.0, -4100.0)]:
		keb_list.append(k)
	# meltwater off the fish counters' ice, and the scales that come with it
	for i in range(MERCAT_WALL_STALLS.size()):
		if String(MERCAT_WALL_STALLS[i][2]) == "fish":
			var f := mercat_stall_front(m, i)
			# on the floor in front of the counter, past its customers
			var out := 1.0 if bool(MERCAT_WALL_STALLS[i][1]) else -1.0
			m.patches.append({"y": f.y, "at": 0.0, "rx": 58.0, "ry": 40.0, "seed": 2.2 + float(i),
				"kind": "puddle", "spill": true, "ice": true, "pin": f + Vector2(out * 50.0, 24.0)})
			m.patches.append({"y": f.y, "at": 0.0, "rx": 34.0, "ry": 24.0, "seed": 3.1 + float(i),
				"kind": "fish", "pin": f + Vector2(out * 22.0, -26.0)})
	# the owner keeps to one aisle round each block, alternating
	var isl: Array[Dictionary] = []
	for i in range(MERCAT_BLOCKS.size()):
		# the lead fills the cross aisle, so the owner starts over to the next
		# block's side as soon as he is past the last one, and is there before
		# its end face (#153: with the default 400 he met the face still
		# crossing, and wedged against it)
		isl.append({"rect": MERCAT_BLOCKS[i].grow(20.0), "side": 1.0 if i % 2 == 0 else -1.0,
			"lead": MERCAT_ISLAND_LEAD, "steer": MERCAT_ISLAND_STEER, "face": true})
	m.islands = isl
	# the wall stalls and what stands between them stick out into the aisles:
	# the fish and jamon stalls on the west wall sit right at the mouth of a
	# block's west aisle, and he walked into their ends and wedged there
	m.owner_keepouts.clear()
	for st: Vector2 in m.stalls:
		m.owner_keepouts.append(Rect2(st - m.STALL_BODY_SIZE * 0.5, m.STALL_BODY_SIZE))
	for r: Rect2 in Walks.of("market").solids(m):
		m.owner_keepouts.append(r)


# LA FERRALLA. Wreck stacks along both sides of the lane (authored in the
# 300..980 space, fitted to the lane like vans), the crane's base and the
# line of its boom across the yard.
const FERRALLA_STACKS: Array[Vector2] = [
	Vector2(300, -700), Vector2(980, -950), Vector2(300, -1650), Vector2(980, -1800),
	Vector2(300, -2350), Vector2(980, -2900), Vector2(300, -3550), Vector2(980, -3750),
	Vector2(300, -4250), Vector2(980, -4650),
]
const FERRALLA_CRANE := Vector2(1080.0, -2500.0)
const FERRALLA_BOOM_TO := Vector2(420.0, -2380.0)


static func ferralla(m: Node2D) -> void:
	# LA FERRALLA: the scrapyard shortcut. A lane between stacked wrecks,
	# oil pooled behind them, the crane over the yard, the guard dogs asleep
	# by their kennels, cameras and lasers. Slow is silent; getting caught is
	# embarrassing, not fatal. No terrace, no benches, no hydrant grid, no
	# road crossings.
	m.gate_text = "EL PATI"
	if not m.tutorial_mode:
		m.forklift = Walks.part("res://systems/forklift.gd").new()
	m.lane_ys = Array([], TYPE_FLOAT, &"", null)
	m.tables.clear()
	m.chairs.clear()
	m.parasols.clear()
	m.benches.clear()
	m.cellars.clear()
	m.stalls.clear()
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.performers = Array([], TYPE_VECTOR2, &"", null)
	m.poles.clear()
	# floodlight masts, the only upright things that are not scrap
	for y: float in [-450.0, -1450.0, -2600.0, -3900.0]:
		m.poles.append(Vector2(640.0 + (150.0 if int(-y) % 2 == 0 else -150.0), y))
	m.deco_pole_count = m.poles.size()
	m.vans = Array(FERRALLA_STACKS.duplicate(), TYPE_VECTOR2, &"", null)
	m.bins = Array([Vector2(m.sw_l + 30, -900), Vector2(m.sw_r - 30, -3000)], TYPE_VECTOR2, &"", null)
	m.fountains = Array([Vector2(m.sw_r - 40, -2700)], TYPE_VECTOR2, &"", null)   # a rain barrel
	m.cone_spots = Array([Vector2(560, -1950), Vector2(720, -3050), Vector2(600, -3900)], TYPE_VECTOR2, &"", null)
	m.guard_posts = Array([
		Vector2(400, -1350), Vector2(880, -2250),
		Vector2(400, -3150), Vector2(880, -4050),
	], TYPE_VECTOR2, &"", null)
	m.cameras = Array([
		{"pos": Vector2(330, -1900), "base": 0.0, "range": 0.9, "speed": 0.7, "cd": 0.0},
		{"pos": Vector2(950, -3500), "base": PI, "range": 0.9, "speed": 0.55, "cd": 0.0},
	], TYPE_DICTIONARY, &"", null)
	# the lasers run across the lane where it is at their height
	var l1: Vector2 = m.walk_edges(-2650.0)
	var l2: Vector2 = m.walk_edges(-4350.0)
	m.lasers = Array([
		{"x0": l1.x, "x1": l1.y, "y_lo": -2750.0, "y_hi": -2550.0, "speed": 1.1, "cd": 0.0},
		{"x0": l2.x, "x1": l2.y, "y_lo": -4450.0, "y_hi": -4250.0, "speed": 0.8, "cd": 0.0},
	], TYPE_DICTIONARY, &"", null)
	# oil pooled on the lane side of some of the stacks
	m.patches = Array([], TYPE_DICTIONARY, &"", null)
	for i: int in [1, 3, 4, 6, 8]:
		var sv: Vector2 = FERRALLA_STACKS[i]
		m.patches.append({"y": sv.y + 40.0, "at": 0.18 if sv.x < 640.0 else 0.82, "rx": 40.0, "ry": 26.0,
			"seed": float(i) * 0.7, "kind": "oil"})


# L'ESTACIO, in level space (its posts are not fitted to the path)
const ESTACIO_PILLAR_XS: Array[float] = [400.0, 880.0]
const ESTACIO_PILLAR_YS: Array[float] = [-1150.0, -1500.0, -1850.0, -2200.0, -2550.0]
const ESTACIO_WALKWAY := Rect2(550.0, -2750.0, 180.0, 1500.0)
const ESTACIO_BARRIER_Y := -3000.0
# gaps in the barrier line: the owner's in the middle, one either side
const ESTACIO_GAPS: Array[float] = [400.0, 640.0, 880.0]
const ESTACIO_GAP_W := 72.0
const ESTACIO_TRAIN := Rect2(560.0, -4700.0, 160.0, 1450.0)
const ESTACIO_BOARD := Vector2(640.0, -1020.0)
const ESTACIO_PLATFORM_BOARDS: Array[Vector2] = [Vector2(410.0, -3160.0), Vector2(870.0, -3160.0)]
const ESTACIO_CAFE_RECT := Rect2(955.0, -2130.0, 100.0, 160.0)
const ESTACIO_LUGGAGE: Array[Vector2] = [
	Vector2(380.0, -1720.0),
	Vector2(900.0, -2380.0),
	Vector2(590.0, -1080.0),
	Vector2(720.0, -2950.0),
]


static func estacio(m: Node2D) -> void:
	# L'ESTACIO: inside a station. The departures board over the concourse,
	# fat pillars, bench rows, the moving walkway up the middle, rows of
	# nested trolleys, the ticket barriers, and the train standing between two
	# platforms. No terrace, no crossings, no drains, no lawn: it is indoors.
	m.gate_text = "PIPICÀ"
	m.lane_ys = Array([], TYPE_FLOAT, &"", null)
	m.tables.clear()
	m.chairs.clear()
	m.parasols.clear()
	m.cellars.clear()
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	m.poles.clear()
	for y: float in ESTACIO_PILLAR_YS:
		for x: float in ESTACIO_PILLAR_XS:
			m.poles.append(Vector2(x, y))
	# the barrier line: cabinets close enough together that only the gaps pass
	var be: Vector2 = m.walk_edges(ESTACIO_BARRIER_Y)
	var bx := be.x + 14.0
	while bx < be.y - 10.0:
		var in_gap := false
		for g: float in ESTACIO_GAPS:
			in_gap = in_gap or absf(bx - g) < ESTACIO_GAP_W * 0.5
		if not in_gap:
			m.poles.append(Vector2(bx, ESTACIO_BARRIER_Y))
		bx += 34.0
	m.deco_pole_count = m.poles.size()
	m.conveyor_zone = ESTACIO_WALKWAY
	m.conveyor_dir = Vector2(0, -1)
	m.benches = Array([Vector2(336, -1700), Vector2(944, -1700), Vector2(336, -2400), Vector2(944, -2400)], TYPE_VECTOR2, &"", null)
	# and the platforms' own, tucked near the outer walls
	m.benches.append_array(Walks.of("station").PLAT_BENCH_POS)
	m.bins = Array([Vector2(m.sw_l + 30, -800), Vector2(m.sw_r - 30, -1910), Vector2(m.sw_l + 30, -4000)], TYPE_VECTOR2, &"", null)
	# rows of nested trolleys, where a street has parked vans
	m.vans = Array([Vector2(360, -1320), Vector2(920, -2750)], TYPE_VECTOR2, &"", null)
	m.performers = Array([Vector2(880, -1150)], TYPE_VECTOR2, &"", null)   # a busker by the pillars
	m.fountains = Array([Vector2(930, -3300)], TYPE_VECTOR2, &"", null)
	if not m.tutorial_mode:
		m.luggage_trolley = Walks.part("res://systems/luggage_trolley.gd").new()
		m.estacio_crowd = Walks.part("res://systems/estacio_crowd.gd").new()
	# the owner goes through the middle gate, and keeps to the east platform
	m.narrows = Array([{"y0": ESTACIO_BARRIER_Y - 12.0, "y1": ESTACIO_BARRIER_Y + 12.0,
		"x0": ESTACIO_GAPS[1] - ESTACIO_GAP_W * 0.5 + 16.0, "x1": ESTACIO_GAPS[1] + ESTACIO_GAP_W * 0.5 - 16.0}], TYPE_DICTIONARY, &"", null)
	m.islands = Array([{"rect": ESTACIO_TRAIN, "side": 1.0}], TYPE_DICTIONARY, &"", null)


# EL DILUVI. The arcade down the west side: a covered walk behind a row of
# pillars, the one long stretch of dry on the walk.
const DILUVI_ARCADE_Y0 := -3300.0
const DILUVI_ARCADE_Y1 := -1300.0
const DILUVI_ARCADE_W := 84.0          # from the building line to the pillars
# the shop awnings over the east side: [y, length]
const DILUVI_AWNINGS: Array = [[-700.0, 110.0], [-1050.0, 90.0], [-1650.0, 120.0], [-2150.0, 100.0],
	[-2650.0, 110.0], [-3150.0, 90.0], [-3650.0, 120.0], [-4150.0, 100.0], [-4550.0, 90.0]]
const DILUVI_AWNING_D := 56.0
# an open storm drain's cones, one ahead and one behind it the way the street
# walks, and the striped boards along its sides: [half length, offset]
const DILUVI_DRAIN_CONES: Array = [Vector2(3, -44), Vector2(-4, 46)]
const DILUVI_DRAIN_BOARD := Vector2(32.0, 42.0)
# the cafe's terrace in a downpour: its chairs stacked and its tables folded
# by the east kerb, chained to the lamp standard at y -2800, its sandwich
# board out beside them. Solid, like any furniture.
const DILUVI_TERRACE_Y := -2755.0
const DILUVI_TERRACE_SIZE := Vector2(36.0, 58.0)


static func diluvi_terrace(m: Node2D) -> Rect2:
	var e: Vector2 = m.walk_edges(DILUVI_TERRACE_Y)
	return Rect2(Vector2(e.y - 52.0, DILUVI_TERRACE_Y - DILUVI_TERRACE_SIZE.y * 0.5), DILUVI_TERRACE_SIZE)


# Where it is dry on El Diluvi: the arcade and under each awning.
static func diluvi_shelters(m: Node2D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var e: Vector2 = m.walk_edges(DILUVI_ARCADE_Y1)
	out.append(Rect2(e.x - 4.0, DILUVI_ARCADE_Y0, DILUVI_ARCADE_W + 4.0, DILUVI_ARCADE_Y1 - DILUVI_ARCADE_Y0))
	for aw: Array in DILUVI_AWNINGS:
		var ay := float(aw[0])
		var ae: Vector2 = m.walk_edges(ay)
		out.append(Rect2(ae.y - DILUVI_AWNING_D, ay - float(aw[1]) * 0.5, DILUVI_AWNING_D + 4.0, float(aw[1])))
	return out


static func diluvi(m: Node2D) -> void:
	# EL DILUVI: a narrow shopping street in a downpour. Shopfronts straight
	# onto the paving, awnings over the east side, the arcade down the west,
	# puddles everywhere, the gutters running, umbrellas. The terrace is
	# stacked and chained somewhere dry; there is no lawn.
	m.gate_text = "EL PORXO"
	m.lane_ys = Array([-900.0, -3900.0], TYPE_FLOAT, &"", null)
	m.tables.clear()
	m.chairs.clear()
	m.parasols.clear()
	m.benches.clear()
	m.cellars.clear()
	m.stalls.clear()
	m.vans.clear()
	m.astands = Array([Vector2(900, -2680)], TYPE_VECTOR2, &"", null)   # the cafe's board, by its stacked terrace
	# lamp standards down the east side, the arcade's pillars down the west
	m.poles.clear()
	for i in range(8):
		var y := -400.0 - float(i) * 600.0
		var ok := true
		for ly: float in m.lane_ys:
			ok = ok and absf(y - ly) > m.LANE_HALF + 60.0
		# never up through a shop's awning
		for aw: Array in DILUVI_AWNINGS:
			var half := float(aw[1]) * 0.5 + 26.0
			if absf(y - float(aw[0])) < half:
				y = float(aw[0]) + half * (1.0 if y > float(aw[0]) else -1.0)
		if ok:
			m.poles.append(Vector2(980.0, y))
	var e: Vector2 = m.walk_edges(DILUVI_ARCADE_Y1)
	var py := DILUVI_ARCADE_Y1 - 40.0
	while py > DILUVI_ARCADE_Y0 + 30.0:
		m.poles.append(Vector2(e.x + DILUVI_ARCADE_W, py))
		py -= 120.0
	m.deco_pole_count = m.poles.size()
	m.bins = Array([Vector2(m.sw_r - 30, -1500), Vector2(m.sw_r - 30, -3300)], TYPE_VECTOR2, &"", null)
	# storm drains gaping open in the middle of the street
	m.manholes = Array([Vector2(640, -1500), Vector2(600, -2650), Vector2(680, -4300)], TYPE_VECTOR2, &"", null)
	# a huddle of umbrellas clogging the street, gaps left so it is never a wall
	m.performers = Array([Vector2(560, -2250), Vector2(790, -2320), Vector2(600, -3560), Vector2(760, -3520)], TYPE_VECTOR2, &"", null)
	m.fountains = Array([Vector2(860, -2000)], TYPE_VECTOR2, &"", null)
	m.cone_spots = Array([], TYPE_VECTOR2, &"", null)
	# puddles on the paving, in the dips where the street was laid badly
	m.patches = Array([
		{"y": -600.0, "at": 0.55, "rx": 60.0, "ry": 34.0, "seed": 1.2, "kind": "puddle"},
		{"y": -1150.0, "at": 0.30, "rx": 74.0, "ry": 40.0, "seed": 2.7, "kind": "puddle"},
		{"y": -1900.0, "at": 0.62, "rx": 56.0, "ry": 30.0, "seed": 3.9, "kind": "puddle"},
		{"y": -2450.0, "at": 0.66, "rx": 84.0, "ry": 46.0, "seed": 0.8, "kind": "puddle"},
		{"y": -3000.0, "at": 0.66, "rx": 62.0, "ry": 34.0, "seed": 4.4, "kind": "puddle"},
		{"y": -3350.0, "at": 0.40, "rx": 70.0, "ry": 38.0, "seed": 5.1, "kind": "puddle"},
		{"y": -4100.0, "at": 0.55, "rx": 90.0, "ry": 48.0, "seed": 2.2, "kind": "puddle"},
		{"y": -4700.0, "at": 0.35, "rx": 58.0, "ry": 32.0, "seed": 3.3, "kind": "puddle"},
	], TYPE_DICTIONARY, &"", null)
	m.shelters = diluvi_shelters(m)
	# the stacked terrace by the east kerb: the owner aims wide of it
	m.owner_keepouts.clear()
	m.owner_keepouts.append(diluvi_terrace(m))
	m.awning_dump = Walks.part("res://systems/awning_dump.gd").new()


# EL BARRI's pieces, in level space (the path is 400..880). Everything in the
# walk is authored here rather than fitted: the petanca pitch lies on the
# gravel, the playground on the lawn beside it, and the plane trees stand far
# enough in from each edge that their shadows fall on the gravel.
const BARRI_PETANCA := Rect2(412.0, -1985.0, 130.0, 250.0)
const BARRI_PLAYGROUND := Rect2(894.0, -4010.0, 144.0, 300.0)
const BARRI_PINGPONG := Vector2(706.0, -2560.0)
# the drinking fountain: a cast-iron column at the gravel's west edge
const BARRI_FONT := Vector2(448.0, -3150.0)
# the plane trees, two rows at a steady 270 px step, the east row half a step
# on from the west so the two never mirror; a tree is left out where a bench,
# a bin, the fountain or the petanca pitch stands in its place
const BARRI_TREES: Array[Vector2] = [
	Vector2(434.0, -250.0), Vector2(440.0, -520.0), Vector2(434.0, -790.0), Vector2(440.0, -1060.0),
	Vector2(434.0, -1330.0), Vector2(440.0, -1600.0), Vector2(440.0, -2140.0), Vector2(434.0, -2410.0),
	Vector2(440.0, -2680.0), Vector2(434.0, -2950.0), Vector2(440.0, -3220.0), Vector2(434.0, -3490.0),
	Vector2(440.0, -3760.0), Vector2(434.0, -4030.0), Vector2(434.0, -4570.0),
	Vector2(812.0, -385.0), Vector2(806.0, -655.0), Vector2(812.0, -925.0), Vector2(806.0, -1195.0),
	Vector2(806.0, -1735.0), Vector2(812.0, -2005.0), Vector2(806.0, -2275.0), Vector2(812.0, -2545.0),
	Vector2(806.0, -2815.0), Vector2(812.0, -3085.0), Vector2(806.0, -3355.0), Vector2(812.0, -3625.0),
	Vector2(806.0, -3895.0), Vector2(812.0, -4165.0), Vector2(806.0, -4435.0), Vector2(812.0, -4705.0),
]
# the square's lamp posts, between the trees, alternating sides (deco poles
# that are not trees: main.is_lamppost draws them, and the leash wraps them)
const BARRI_LAMPS: Array[Vector2] = [
	Vector2(420.0, -655.0), Vector2(818.0, -1330.0), Vector2(420.0, -2275.0), Vector2(818.0, -2680.0),
	Vector2(420.0, -3895.0),
]


# LES OBRES. Wet cement poured in rectangular formwork, half the footway
# at a time and alternating sides, so there is always a line past; cones at
# the corners and tape between them. Level space, set against the chicane.
const OBRES_SLABS: Array[Rect2] = [
	Rect2(318.0, -1760.0, 170.0, 190.0),
	Rect2(640.0, -3380.0, 186.0, 200.0),
]
# the freshly painted zebra crossing across the footway
const OBRES_ZEBRA_Y := -2230.0
const OBRES_ZEBRA_H := 64.0
# the trench across the footway, and the plank bridge the owner walks over
const OBRES_TRENCH_Y := -2860.0
const OBRES_TRENCH_H := 44.0
const OBRES_PLANK := 110.0
const OBRES_DIGGER := Vector2(900.0, -1400.0)


static func obres(m: Node2D) -> void:
	m.gate_text = "EL SOLAR"
	# a side street at each end of the works, with its traffic
	m.lane_ys = Array([-1100.0, -4000.0], TYPE_FLOAT, &"", null)
	m.poles.clear()
	# lamp standards down the edges, clear of the crossings and the works
	for i in range(8):
		var x := 300.0 if i % 2 == 0 else 980.0
		var y := -350.0 - float(i) * 600.0
		var ok := true
		for ly: float in m.lane_ys:
			ok = ok and absf(y - ly) > m.LANE_HALF + 60.0
		ok = ok and absf(y - OBRES_TRENCH_Y) > 120.0 and absf(y - OBRES_ZEBRA_Y) > 90.0
		for sl: Rect2 in OBRES_SLABS:
			ok = ok and not sl.grow(60.0).has_point(Vector2(x, y))
		if ok:
			m.poles.append(Vector2(x, y))
	m.deco_pole_count = m.poles.size()
	m.tables.clear()
	m.chairs.clear()
	m.parasols.clear()
	m.benches.clear()
	m.stalls.clear()
	m.cellars.clear()
	m.bins = Array([Vector2(330, -600), Vector2(950, -2050), Vector2(330, -4450)], TYPE_VECTOR2, &"", null)
	# DESVIAMENT signs where the footway turns off
	m.astands = Array([Vector2(420, -1320), Vector2(860, -3560)], TYPE_VECTOR2, &"", null)
	# the lads in hi-vis, leaning on their shovels
	m.performers = Array([Vector2(820, -1780), Vector2(440, -3300)], TYPE_VECTOR2, &"", null)
	m.vans = Array([OBRES_DIGGER], TYPE_VECTOR2, &"", null)
	m.manholes = Array([Vector2(700, -700), Vector2(560, -4300)], TYPE_VECTOR2, &"", null)
	m.fountains = Array([Vector2(335, -4200)], TYPE_VECTOR2, &"", null)
	m.patches.clear()
	m.cement_zones = Array(OBRES_SLABS.duplicate(), TYPE_RECT2, &"", null)
	# cones: the corners of every pour, both ends of the zebra, the trench ends
	var cones: Array[Vector2] = []
	for sl: Rect2 in OBRES_SLABS:
		for c: Vector2 in [sl.position, Vector2(sl.end.x, sl.position.y), sl.end, Vector2(sl.position.x, sl.end.y)]:
			cones.append(c + (c - sl.get_center()).normalized() * 16.0)
	var ze: Vector2 = m.walk_edges(OBRES_ZEBRA_Y)
	cones.append(Vector2(ze.x + 18.0, OBRES_ZEBRA_Y + OBRES_ZEBRA_H * 0.5))
	cones.append(Vector2(ze.y - 18.0, OBRES_ZEBRA_Y + OBRES_ZEBRA_H * 0.5))
	var tr: Vector2 = m.walk_edges(OBRES_TRENCH_Y)
	cones.append(Vector2(tr.x + 16.0, OBRES_TRENCH_Y + OBRES_TRENCH_H + 20.0))
	cones.append(Vector2(tr.y - 16.0, OBRES_TRENCH_Y - 20.0))
	m.cone_spots = Array(cones, TYPE_VECTOR2, &"", null)
	# the trench: open ground either side of the plank (a hole, like a cellar)
	var te: Vector2 = m.walk_edges(OBRES_TRENCH_Y)
	var pc: float = (te.x + te.y) * 0.5
	m.cellars = Array([
		Rect2(te.x - 60.0, OBRES_TRENCH_Y, pc - OBRES_PLANK * 0.5 - (te.x - 60.0), OBRES_TRENCH_H),
		Rect2(pc + OBRES_PLANK * 0.5, OBRES_TRENCH_Y, te.y + 60.0 - (pc + OBRES_PLANK * 0.5), OBRES_TRENCH_H),
	], TYPE_RECT2, &"", null)
	# the owner keeps to the plank (human._walk)
	m.narrows = Array([{"y0": OBRES_TRENCH_Y, "y1": OBRES_TRENCH_Y + OBRES_TRENCH_H,
		"x0": pc - OBRES_PLANK * 0.5 + 12.0, "x1": pc + OBRES_PLANK * 0.5 - 12.0}], TYPE_DICTIONARY, &"", null)
	m.jackhammer = Walks.part("res://systems/jackhammer.gd").new()


# LA RAMBLA. The square with the round pavement mosaic, halfway down.
const RAMBLA_MOSAIC := Vector2(640.0, -1650.0)
const RAMBLA_MOSAIC_R := 66.0
# stalls along the promenade, in the 300..980 authored space: [pos, kind]
# Spread down the whole walk, no two alike side by side: the flower stalls
# were three in a huddle, and the end of the walk had a second souvenir stall.
const RAMBLA_STALLS: Array = [
	[Vector2(760.0, -680.0), "kiosk"],
	[Vector2(846.0, -1480.0), "souvenir"],
	[Vector2(470.0, -2440.0), "caricature"],
	[Vector2(800.0, -2380.0), "icecream"],
	[Vector2(446.0, -2980.0), "flowers"],
	[Vector2(560.0, -3200.0), "painter"],
	[Vector2(470.0, -3840.0), "flowers"],
	[Vector2(470.0, -4560.0), "books"],
]
# the plane trees down each edge of the promenade, this far apart (every
# fourth a lamp standard instead)
const RAMBLA_TREE_STEP := 180.0
# sellers' blankets on the paving, goods laid out: [rect, goods]
const RAMBLA_BLANKETS: Array = [
	[Rect2(352.0, -1080.0, 74.0, 52.0), "shades"],
	[Rect2(846.0, -1980.0, 74.0, 52.0), "bags"],
	[Rect2(352.0, -3700.0, 74.0, 52.0), "toys"],
	[Rect2(846.0, -4420.0, 74.0, 52.0), "shades"],
]
# the shell game on its cardboard box, a crowd of shills round it
const RAMBLA_SHELLS := Vector2(806.0, -3300.0)
# the ice cream someone dropped, by the cart
const RAMBLA_ICECREAM := Vector2(744.0, -2318.0)
# the human statues, painted head to foot on their boxes
const RAMBLA_STATUES: Array[Vector2] = [
	Vector2(880.0, -960.0), Vector2(520.0, -2780.0), Vector2(870.0, -4300.0),
]


# La Rambla's own layout on the boulevard base: plane trees in a row down
# both edges of the promenade (the tree grates and the odd lamp standard),
# stalls, sellers' blankets and human statues, the terrace where it is (in
# the middle of the promenade, as the real terraces are), no lawn.
static func rambla(m: Node2D, hyd_list: Array) -> void:
	m.stalls.clear()
	m.stall_kinds.clear()
	for st: Array in RAMBLA_STALLS:
		m.stalls.append(st[0])
		m.stall_kinds.append(String(st[1]))
	m.blankets.clear()
	for bl: Array in RAMBLA_BLANKETS:
		var br: Rect2 = bl[0]
		m.blankets.append({"rect": br, "goods": String(bl[1]), "cd": 0.0,
			"state": "laid", "t": 0.0, "sp": m._seller_pos(br), "to": Vector2.ZERO})
	m.shell_game = {"pos": RAMBLA_SHELLS, "done": false, "t": 0.0}
	# a dropped ice cream by the cart: sticky, and a thief running over it slips
	m.patches.append({"y": RAMBLA_ICECREAM.y, "at": 0.0, "rx": 20.0, "ry": 15.0, "seed": 2.2,
		"kind": "icecream", "pin": RAMBLA_ICECREAM})
	m.statues = RAMBLA_STATUES.duplicate()
	# the poles the boulevard base put up, less the lamp standard that stood
	# where the mosaic is
	var keep: Array[Vector2] = []
	for p: Vector2 in m.poles:
		if p.distance_to(RAMBLA_MOSAIC) > RAMBLA_MOSAIC_R + 40.0 and (p.x > 400.0 and p.x < 880.0):
			keep.append(p)
	# everything the row of trees must keep clear of
	var taken: Array[Vector2] = []
	for arr in [m.bins, m.benches, m.astands, m.vans, m.fountains, m.performers, m.cone_spots,
			m.tables, m.chairs, m.parasols, m.stalls, m.statues, keep]:
		for v: Vector2 in arr:
			taken.append(v)
	for hp: Vector2 in hyd_list:
		taken.append(hp)
	for cl: Rect2 in m.cellars:
		taken.append(cl.get_center())
	for bl: Dictionary in m.blankets:
		taken.append((bl["rect"] as Rect2).get_center())
	taken.append(Vector2(m.sw_l + 66.0, -3560.0))    # the FUR-GONETA
	# the gallery's door and the banner over it (systems/detour.gd)
	taken.append(Vector2(300.0, Walks.of("oldtown").DRAC_DOOR_Y))
	taken.append(Vector2(300.0, Walks.of("oldtown").DRAC_DOOR_Y - 56.0))
	var y := -300.0
	while y > m.GATE_Y + 260.0:
		for x: float in [300.0, 980.0]:
			var tp := Vector2(x, y)
			var ok := true
			for ly: float in m.lane_ys:
				ok = ok and absf(y - ly) > m.LANE_HALF + 60.0
			for tv: Vector2 in taken:
				ok = ok and tv.distance_to(tp) > 78.0
			if ok:
				keep.append(tp)
		y -= RAMBLA_TREE_STEP
	m.poles = Array(keep, TYPE_VECTOR2, &"", null)
	m.deco_pole_count = m.poles.size()


# EL PARC's pieces, all in level space (not fitted to the path: they stand
# on the lawn beside it)
const PARK_LAKE := Rect2(460.0, -2950.0, 360.0, 470.0)
# flowerbeds on the lawns, hedged with box: each long edge is a grind rail
const PARK_BEDS: Array[Rect2] = [
	Rect2(200.0, -1400.0, 78.0, 500.0),
	Rect2(1002.0, -3850.0, 78.0, 500.0),
	Rect2(200.0, -4700.0, 78.0, 450.0),
]
const PARK_BANDSTAND := Vector2(1042.0, -1880.0)
const BANDSTAND_R := 58.0
const BANDSTAND_POSTS := 8
# the bronze dog on his plinth on the west lawn, his nose rubbed gold by every
# passer-by (the mammoth he replaced lives in La Ciutadella now)
const PARK_STATUE := Vector2(240.0, -3480.0)
const STATUE_BODY := Vector2(64.0, 88.0)
const PARK_PLAYGROUND := Rect2(958.0, -4460.0, 166.0, 300.0)
# two big lawn trees on the west lawn with a slackline between them, at knee
# height: she runs under it, the leash catches on it
# (not poles: El Parc's poles are fitted to the corridor; these stand where
# they stand, trunks solid in build_walls, rope points of their own)
const PARK_SLACK_A := Vector2(262.0, -1560.0)
const PARK_SLACK_B := Vector2(262.0, -1960.0)
const PARK_SLACK_TRUNK := 13.0
# the park round the path (systems/parc.gd): green iron lamps on the lawn a
# step out from the edging, the round kiosk by the gate and the bike lane
# behind it, a plane tree with a reader under it, a picnic, a frisbee pair.
# Lamps, kiosk and tree are rope points; they and the people are solid.
const PARK_LAMPS: Array[Vector2] = [
	Vector2(426.0, -700.0), Vector2(854.0, -1000.0), Vector2(426.0, -1900.0),
	Vector2(1062.0, -2700.0), Vector2(218.0, -2760.0), Vector2(854.0, -3700.0),
	Vector2(426.0, -4000.0), Vector2(854.0, -4600.0),
]
const PARK_LAMP_R := 6.0
const PARK_KIOSK := Vector2(1080.0, -700.0)
const PARK_KIOSK_R := 34.0
const PARK_BIKE_LANE := Rect2(1150.0, -1520.0, 46.0, 1960.0)
const PARK_READER_TREE := Vector2(1120.0, -1250.0)
const PARK_TREE_TRUNK := 14.0
const PARK_PICNIC := Rect2(205.0, -690.0, 96.0, 66.0)
const PARK_FRISBEE_A := Vector2(300.0, -3820.0)
const PARK_FRISBEE_B := Vector2(250.0, -4140.0)
const PARK_PERSON_R := 11.0


# where each of El Parc's lawn people stands or sits (solid, as small circles)
# whether El Parc's picnic, frisbee pair and sunbather are out on the lawn
static func park_lawn_out() -> bool:
	return Outdoors.picnics(Game.weather, Game.hour)


static func park_people() -> Array[Vector3]:
	var out: Array[Vector3] = []
	# the picnic, the frisbee pair and the sunbather are out in fair weather
	# by day only (park_lawn_out); the rest are out in any sky
	var fair := park_lawn_out()
	if fair:
		var pc: Vector2 = PARK_PICNIC.get_center()
		out.append(Vector3(pc.x, pc.y, 30.0))
	var rd: Vector2 = PARK_READER_TREE + Vector2(-62.0, 34.0)
	out.append(Vector3(rd.x, rd.y, PARK_PERSON_R))
	if fair:
		out.append(Vector3(PARK_FRISBEE_A.x, PARK_FRISBEE_A.y, PARK_PERSON_R))
		out.append(Vector3(PARK_FRISBEE_B.x, PARK_FRISBEE_B.y, PARK_PERSON_R))
		out.append(Vector3(PARK_SUNBATHER.x, PARK_SUNBATHER.y, 16.0))
	out.append(Vector3(PARK_DOG_WALKER.x, PARK_DOG_WALKER.y, PARK_PERSON_R))
	out.append(Vector3(PARK_PARENT.x, PARK_PARENT.y, PARK_PERSON_R))
	# the benches on the verge: a post at each end
	for bn: Vector3 in PARK_EDGE_BENCHES:
		out.append(Vector3(bn.x, bn.y - 16.0, 8.0))
		out.append(Vector3(bn.x, bn.y + 16.0, 8.0))
	out.append(Vector3(PARK_BOAT_HUT.x, PARK_BOAT_HUT.y, 26.0))
	return out


# The second pass: an avenue of plane trees along both sides of the path on
# the narrow stretches, a step out past the hoop fence so their crowns shade
# the gravel; benches on the verge facing the path; tree groups and shrub beds
# on the lawns; the boat-hire hut by the lake; a sunbather, a dog walker, a
# parent at the playground, a jogger on the bike lane.
const PARK_AVENUE_X := Vector2(380.0, 900.0)
const PARK_AVENUE_STEP := 300.0
const PARK_AVENUE_TRUNK := 12.0
# x, y, and 1 for someone sitting on it (west benches face east, east west)
const PARK_EDGE_BENCHES: Array[Vector3] = [
	Vector3(366.0, -400.0, 1.0), Vector3(914.0, -1500.0, 0.0),
	Vector3(366.0, -1850.0, 2.0), Vector3(914.0, -3420.0, 1.0),
	Vector3(366.0, -4000.0, 0.0),
	# on the lake's west shore, facing the water
	Vector3(336.0, -2570.0, 2.0), Vector3(336.0, -2880.0, 0.0),
]
const PARK_TREE_GROUPS: Array[Vector2] = [
	Vector2(150.0, -2240.0), Vector2(205.0, -2330.0), Vector2(120.0, -2410.0),
	Vector2(110.0, -3060.0), Vector2(170.0, -3170.0),
	Vector2(1170.0, -2230.0), Vector2(1235.0, -2330.0), Vector2(1150.0, -2420.0),
	Vector2(1210.0, -3080.0), Vector2(1150.0, -3200.0),
]
const PARK_SHRUBS: Array[Vector2] = [
	Vector2(120.0, -1700.0), Vector2(1225.0, -1010.0), Vector2(1230.0, -3560.0), Vector2(110.0, -4320.0),
]
const PARK_BOAT_HUT := Vector2(1108.0, -2600.0)
const PARK_SUNBATHER := Vector2(178.0, -2660.0)
const PARK_DOG_WALKER := Vector2(1100.0, -2980.0)
const PARK_PARENT := Vector2(1010.0, -4120.0)


# the avenue's trunks: every PARK_AVENUE_STEP down the narrow stretches, both
# sides, skipping wherever something already stands at the edge
static func park_avenue() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var keep_clear: Array[Vector2] = [Vector2(390.0, -980.0), Vector2(336.0, -1300.0), Vector2(336.0, -3850.0),
		Vector2(944.0, -1650.0), Vector2(944.0, -1900.0)]
	for lp: Vector2 in PARK_LAMPS:
		keep_clear.append(lp)
	for bn: Vector3 in PARK_EDGE_BENCHES:
		keep_clear.append(Vector2(bn.x, bn.y))
	for i in range(7):
		keep_clear.append(Vector2(440.0 if i % 2 == 0 else 840.0, -350.0 - float(i) * 640.0))
	var y := -250.0
	while y > -4900.0:
		if y > -2050.0 or y < -3420.0:
			for x: float in [PARK_AVENUE_X.x, PARK_AVENUE_X.y]:
				var ok := true
				for kc: Vector2 in keep_clear:
					if absf(kc.x - x) < 90.0 and absf(kc.y - y) < 75.0:
						ok = false
				# the flower borders run here
				if x < 640.0 and y < -1110.0 and y > -1470.0:
					ok = false
				if x > 640.0 and ((y < -650.0 and y > -890.0) or (y < -3450.0 and y > -3910.0)):
					ok = false
				if ok:
					out.append(Vector2(x, y))
		y -= PARK_AVENUE_STEP
	return out
static func park_slackline() -> Rect2:
	return Rect2(PARK_SLACK_A.x - 3.0, PARK_SLACK_B.y + 22.0, 6.0, PARK_SLACK_A.y - PARK_SLACK_B.y - 44.0)


static func bandstand_posts() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in range(BANDSTAND_POSTS):
		out.append(PARK_BANDSTAND + Vector2.from_angle(TAU * float(i) / float(BANDSTAND_POSTS) + PI / 8.0) * BANDSTAND_R)
	return out


# El Bosc: trunks along and in the trail, authored in the 300..980 space
# that fit_props_to_corridor maps onto the path at each y (300 = hard
# against the left edge). At the pinch (-2000) they crowd both edges at
# once, a trunk every 80 or so, so the trail narrows between them like a
# gateway and there is a trunk to wind the leash round at every step; none
# on the footbridge.
const TRAIL_TREES: Array[Vector2] = [
	Vector2(300, -380), Vector2(980, -700), Vector2(300, -960),
	Vector2(600, -1150), Vector2(700, -1300), Vector2(600, -1450),
	Vector2(980, -1180), Vector2(300, -1640), Vector2(980, -1780),
	Vector2(300, -1860), Vector2(960, -1900), Vector2(318, -1945), Vector2(980, -1985),
	Vector2(300, -2030), Vector2(966, -2070), Vector2(312, -2115), Vector2(980, -2160),
	Vector2(300, -2210),
	Vector2(300, -2760), Vector2(980, -2960), Vector2(640, -3360),
	Vector2(300, -3160), Vector2(980, -3560), Vector2(300, -3720),
	Vector2(980, -4060), Vector2(300, -4300), Vector2(560, -4460), Vector2(720, -4580),
	Vector2(980, -4760),
]
# the stream crosses the trail here, under a footbridge this many px either
# side of it
const TRAIL_STREAM_Y := -2450.0
const TRAIL_BRIDGE_HALF := 44.0
const TRAIL_STREAM_HALF := 32.0
const TRAIL_HIGH_STREAM_HALF := 52.0
# the wood is solid this far out from the trail's edge: a strip of forest
# floor to nose about in, then trunks and undergrowth you cannot walk into
const TRAIL_WOOD_OUT := 130.0
# the boar family crosses the trail here, west to east
const TRAIL_BOAR_Y := -3250.0
# fallen trunks lying out of the wood across part of the trail: [y, side].
# The owner steps over them (they are on LOW_LAYER, which only the dog
# collides with); the dog has to go round the end, and the rope wraps it.
const TRAIL_LOGS: Array = [[-2640.0, -1.0], [-3440.0, 1.0]]
const LOG_INTO := 110.0        # how far a trunk reaches onto the trail
const LOG_OUT := 70.0          # ...and back into the forest floor
const LOG_THICK := 20.0
const LOW_LAYER := 8           # collision bit for things the owner steps over
const PARK_POST_R := 7.0       # an off-leash post or bollard, as drawn
const PARK_ROCK_R := 13.0      # an off-leash rock, inside its facets
const PARK_TROUGH_BODY := Vector2(30.0, 14.0)  # inside the drawn 46 x 26 rim


static func trail_logs(m: Node2D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for spec: Array in TRAIL_LOGS:
		var y := float(spec[0])
		var e: Vector2 = m.walk_edges(y)
		var x0: float = (e.x - LOG_OUT) if float(spec[1]) < 0.0 else (e.y - LOG_INTO)
		out.append(Rect2(x0, y - LOG_THICK * 0.5, LOG_OUT + LOG_INTO, LOG_THICK))
	return out


# The stream as water either side of the footbridge: she can jump in off the
# bank and swim, and the owner stays on the boards.
static func trail_stream(m: Node2D) -> Array[Rect2]:
	var e: Vector2 = m.walk_edges(TRAIL_STREAM_Y)
	var half := TRAIL_HIGH_STREAM_HALF if bool(m.bosc_high_stream) else TRAIL_STREAM_HALF
	var y0 := TRAIL_STREAM_Y - half
	var h := half * 2.0
	return [Rect2(-400.0, y0, e.x - 12.0 + 400.0, h), Rect2(e.y + 12.0, y0, 1700.0 - e.y - 12.0, h)]


static func apply_corridor(m: Node2D) -> void:
	# ONE width dial per walk. This is what makes the levels stop feeling
	# like the same street redressed: a medieval alley that genuinely
	# pinches, a station concourse that genuinely opens out. It moves the
	# gameplay bounds and the pavement together, and narrow corridors are
	# mechanically harder - less room to thread a distracted owner past a
	# lamppost.
	var half := 340.0
	match m.lvl:
		"street": half = 340.0   # a proper boulevard
		"park": half = 230.0     # a gravel path between lawns
		"barri": half = 240.0    # the little park at the end of the street
		"beach", "llevant": half = 340.0    # bespoke cross-section, left alone
		"rain": half = 230.0     # a narrow shopping street
		"market": half = 270.0   # stalls crowd the aisle
		"oldtown": half = 225.0  # the tightest: a medieval alley
		"trail": half = 200.0    # a single-file woodland trail
		"station": half = 390.0  # the widest: an open concourse
		"site": half = 295.0     # squeezed by the works
		"spook": half = 275.0
		"scrap": half = 250.0    # a lane between the wreck stacks
		"guell": half = 300.0   # terraces, wide enough to carve on
		# The narrowest walk, on purpose: the sweeper chase lives here (#20),
		# and a street sweeper only reads as a machine bearing down on you in a
		# street it fills. Its body is 276 wide and its brush head is the full
		# corridor, so there is no getting round it - only ahead of it.
		"neteja": half = 185.0
		"montjuic": half = 175.0   # a hillside path, winding (Montjuic.edge_nodes)
		"partit": half = 400.0     # the closed avenue, sidewalks included (Partit.edge_nodes)
		"port": half = 290.0
		"reial": half = 290.0       # quayside wharf (Port.edge_nodes)
		"vet": half = 280.0
		"tibidabo": half = 260.0
		"aigues": half = Walks.of("aigues").HALF     # the envelope of its bends (Aigues.edge_nodes)
		"horta": half = Walks.of("horta").HALF       # the maze, wall to wall (Horta.edge_nodes)
		"raval": half = Walks.of("raval").HALF     # wide pedestrian rambla (BossGat.edge_nodes)
		"boars": half = Walks.of("boars").HALF
		"gracia": half = Walks.of("gracia").HALF
		"carmel": half = Walks.of("carmel").HALF
		"superilla": half = Walks.of("superilla").HALF
		"forum": half = Walks.of("forum").HALF
		"espanya": half = Walks.of("espanya").HALF
		"metro": half = Walks.of("metro").HALF         # the ticket hall, wall to wall (Metro.edge_nodes)
		"diagonal": half = Walks.of("diagonal").HALF   # the central promenade and the tram track
		"blai": half = Walks.of("blai").HALF           # facade to facade; the placeta opens it (Blai.edge_nodes)
		"santpau": half = Walks.of("santpau").HALF     # the hospital grounds and pavilions (Santpau.edge_nodes)
		"ronda": half = Walks.of("ronda").HALF         # the headland path and coves (Ronda.edge_nodes)
		"encants": half = Walks.of("encants").HALF     # flea-market lanes under the canopy
		"tarragona": half = Walks.of("tarragona").HALF
		"vic": half = Walks.of("vic").HALF             # the Mercadal and the Mèder bridge (Vic.edge_nodes)
		"girona": half = Walks.of("girona").HALF       # Onyar, Eiffel bridge, steps and Sant Feliu (Girona.edge_nodes)
		"poblenou": half = Walks.of("poblenou").HALF
		"xemeneies": half = Walks.of("xemeneies").HALF
		"llucia": half = Walks.of("llucia").HALF
		"santacoloma": half = Walks.of("santacoloma").HALF
		"sarria": half = Walks.of("sarria").HALF       # the plaça, wall to wall (Sarria.edge_nodes)
		"eixample": half = Walks.of("eixample").HALF   # the octagons at the crossings (Eixample.edge_nodes)
		"angels": half = Walks.of("angels").HALF
		"poble": half = Walks.of("poble").HALF
		"sitges": half = Walks.of("sitges").HALF
		"ciutadella": half = Walks.of("ciutadella").HALF
		"cremada": half = Walks.of("cremada").HALF
		"aeroport": half = Walks.of("aeroport").HALF
		"montserrat": half = Walks.of("montserrat").HALF
		"molina": half = Walks.of("molina").HALF
		"atraccions": half = Walks.of("atraccions").HALF
		"besos": half = BESOS_HALF
	m.walk_cx = BESOS_CX if m.lvl == "besos" else 640.0
	m.walk_half = half
	m.sw_l = m.walk_cx - m.walk_half
	m.sw_r = m.walk_cx + m.walk_half
	# the cross-section either side (#65): [left kind, left width, right kind,
	# right width]. What the real place would have between the path and its
	# buildings - a lawn, a sidewalk, or the wall itself.
	var xs: Array = CROSS_SECTIONS.get(m.lvl, [])
	m.built = not xs.is_empty()
	if m.built:
		m.strip_kind_l = String(xs[0])
		m.strip_l = float(xs[1])
		m.strip_kind_r = String(xs[2])
		m.strip_r = float(xs[3])
	# The SHAPE of the corridor, on top of its width. Empty means a straight
	# pair of vertical lines at exactly sw_l/sw_r, which is what most levels
	# still are. See edge_path.gd; walk_edges(y) is what everything should ask.
	m.edge_nodes = []
	if m.lvl == "guell":
		# EL MOSAIC, walked uphill: the entrance forecourt between the
		# gatehouses, the dragon stair, the hypostyle hall, the plaza edged
		# by the serpentine bench (its edges wave, and the edges are the
		# grind line, so the whole bench can be ground), the viaduct, and the
		# calvary at the top
		var nodes: Array = [
			{"y": m.START_Y, "cx": 640.0, "half": 300.0},
			{"y": MOSAIC_STAIR_Y0 + 60.0, "cx": 640.0, "half": 300.0},
			{"y": MOSAIC_STAIR_Y0 - 60.0, "cx": 640.0, "half": 320.0},
			{"y": MOSAIC_HALL_Y0 + 80.0, "cx": 640.0, "half": 320.0},
			{"y": MOSAIC_HALL_Y0 - 40.0, "cx": 640.0, "half": 360.0},
			{"y": MOSAIC_PLAZA_Y0 + 80.0, "cx": 640.0, "half": 360.0},
		]
		var wy: float = MOSAIC_PLAZA_Y0
		var k := 0
		while wy > MOSAIC_PLAZA_Y1:
			nodes.append({"y": wy, "cx": 640.0, "half": 400.0 if k % 2 == 0 else 370.0})
			wy -= MOSAIC_BAY
			k += 1
		nodes.append({"y": MOSAIC_PLAZA_Y1, "cx": 640.0, "half": 400.0})
		nodes.append({"y": MOSAIC_VIADUCT_Y0, "cx": MOSAIC_VIADUCT_CX, "half": 280.0})
		nodes.append({"y": MOSAIC_VIADUCT_Y1, "cx": MOSAIC_VIADUCT_CX, "half": 280.0})
		nodes.append({"y": m.GATE_Y + 150.0, "cx": 640.0, "half": 300.0})
		nodes.append({"y": m.GATE_Y, "cx": 640.0, "half": 300.0})
		m.edge_nodes = nodes
	elif m.lvl == "oldtown":
		# EL GOTIC: narrow alleys that jink left and right round the old
		# blocks, opening once into the little plaça with its fountain
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 225.0},
			{"y": -400.0, "cx": 640.0, "half": 170.0},
			{"y": -800.0, "cx": 520.0, "half": 170.0},
			{"y": -1400.0, "cx": 520.0, "half": 170.0},
			{"y": -1850.0, "cx": 760.0, "half": 170.0},
			{"y": -2250.0, "cx": 760.0, "half": 170.0},
			{"y": -2650.0, "cx": 680.0, "half": 300.0},
			{"y": -2950.0, "cx": 680.0, "half": 300.0},
			{"y": -3400.0, "cx": 560.0, "half": 170.0},
			{"y": -3800.0, "cx": 560.0, "half": 170.0},
			{"y": -4250.0, "cx": 740.0, "half": 170.0},
			{"y": -4700.0, "cx": 640.0, "half": 225.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 225.0},
		]
	elif m.lvl == "spook":
		# LA CASTANYADA: an old-town street opening into the plaça where the
		# festival is, and narrowing again beyond it
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 250.0},
			{"y": CAST_PLACA.y + 750.0, "cx": 640.0, "half": 250.0},
			{"y": CAST_PLACA.y + 450.0, "cx": 640.0, "half": 440.0},
			{"y": CAST_PLACA.y - 450.0, "cx": 640.0, "half": 440.0},
			{"y": CAST_PLACA.y - 750.0, "cx": 640.0, "half": 250.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 250.0},
		]
	elif m.lvl == "market":
		# EL MERCAT: in off the street under the iron arch, out into the wide
		# hall, and out through the far door into the plaça
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 240.0},
			{"y": MERCAT_ARCH_Y + 180.0, "cx": 640.0, "half": 240.0},
			{"y": MERCAT_ARCH_Y - 120.0, "cx": 640.0, "half": MERCAT_HALL_HALF},
			{"y": MERCAT_DOOR_Y + 160.0, "cx": 640.0, "half": MERCAT_HALL_HALF},
			{"y": MERCAT_DOOR_Y - 160.0, "cx": 640.0, "half": 240.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 240.0},
		]
	elif m.lvl == "scrap":
		# LA FERRALLA: the lane between the wreck stacks shifts one way and
		# the other as the stacks were dumped
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 250.0},
			{"y": -700.0, "cx": 640.0, "half": 250.0},
			{"y": -1400.0, "cx": 570.0, "half": 240.0},
			{"y": -2300.0, "cx": 710.0, "half": 250.0},
			{"y": -3200.0, "cx": 570.0, "half": 240.0},
			{"y": -4100.0, "cx": 700.0, "half": 250.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 250.0},
		]
	elif m.lvl == "station":
		# L'ESTACIO: in off the street through the doors, out into the wide
		# concourse, through the ticket barriers, and down the platforms
		# either side of the train
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 220.0},
			{"y": -650.0, "cx": 640.0, "half": 220.0},
			{"y": -950.0, "cx": 640.0, "half": 420.0},
			{"y": -2900.0, "cx": 640.0, "half": 420.0},
			{"y": -3150.0, "cx": 640.0, "half": 380.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 380.0},
		]
	elif m.lvl == "site":
		# LES OBRES: the footway diverted round the works, a chicane that
		# swings one way past the first pour and back past the second
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 295.0},
			{"y": -1200.0, "cx": 640.0, "half": 295.0},
			{"y": -1700.0, "cx": 590.0, "half": 295.0},
			{"y": -2600.0, "cx": 690.0, "half": 280.0},
			{"y": -3300.0, "cx": 600.0, "half": 295.0},
			{"y": -3900.0, "cx": 640.0, "half": 295.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 295.0},
		]
	elif m.lvl == "street" and not m.tutorial_mode:
		# LA RAMBLA: dead straight, as the real one is, opening out at the
		# square halfway down where the round pavement mosaic is set
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 340.0},
			{"y": RAMBLA_MOSAIC.y + 260.0, "cx": 640.0, "half": 340.0},
			{"y": RAMBLA_MOSAIC.y + 120.0, "cx": 640.0, "half": 400.0},
			{"y": RAMBLA_MOSAIC.y - 120.0, "cx": 640.0, "half": 400.0},
			{"y": RAMBLA_MOSAIC.y - 260.0, "cx": 640.0, "half": 340.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 340.0},
		]
	elif m.lvl == "park":
		# EL PARC OPENS OUT ROUND THE LAKE: the path widens either side of it
		# and the lake sits in the middle as an island (PARK_LAKE), so there is
		# a west shore and an east shore to walk. The owner keeps to the east
		# (main.islands); the dog can take either, which is the game.
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 230.0},
			{"y": -2100.0, "cx": 640.0, "half": 230.0},
			{"y": -2400.0, "cx": 640.0, "half": 400.0},
			{"y": -3030.0, "cx": 640.0, "half": 400.0},
			{"y": -3330.0, "cx": 640.0, "half": 230.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 230.0},
		]
	elif m.lvl == "montjuic":
		m.edge_nodes = Walks.of("montjuic").edge_nodes(m)
	elif m.lvl == "partit":
		m.edge_nodes = Walks.of("partit").edge_nodes(m)
	elif m.lvl == "port":
		m.edge_nodes = Walks.of("port").edge_nodes(m)
	elif m.lvl == "reial":
		m.edge_nodes = Walks.of("reial").edge_nodes(m)
	elif m.lvl == "vet":
		m.edge_nodes = Walks.of("vet").edge_nodes(m)
	elif m.lvl == "metro":
		m.edge_nodes = Walks.of("metro").edge_nodes(m)
	elif m.lvl == "tibidabo":
		m.edge_nodes = Walks.of("tibidabo").edge_nodes(m)
	elif m.lvl == "aigues":
		m.edge_nodes = Walks.of("aigues").edge_nodes(m)
	elif m.lvl == "horta":
		m.edge_nodes = Walks.of("horta").edge_nodes(m)
	elif m.lvl == "raval":
		m.edge_nodes = Walks.of("raval").edge_nodes(m)
	elif m.lvl == "carmel":
		m.edge_nodes = Walks.of("carmel").edge_nodes(m)
	elif m.lvl == "eixample":
		m.edge_nodes = Walks.of("eixample").edge_nodes(m)
	elif m.lvl == "blai":
		m.edge_nodes = Walks.of("blai").edge_nodes(m)
	elif m.lvl == "santpau":
		m.edge_nodes = Walks.of("santpau").edge_nodes(m)
	elif m.lvl == "ronda":
		m.edge_nodes = Walks.of("ronda").edge_nodes(m)
	elif m.lvl == "tarragona":
		m.edge_nodes = Walks.of("tarragona").edge_nodes(m)
	elif m.lvl == "vic":
		m.edge_nodes = Walks.of("vic").edge_nodes(m)
	elif m.lvl == "girona":
		m.edge_nodes = Walks.of("girona").edge_nodes(m)
	elif m.lvl == "poblenou":
		m.edge_nodes = Walks.of("poblenou").edge_nodes(m)
	elif m.lvl == "xemeneies":
		m.edge_nodes = Walks.of("xemeneies").edge_nodes(m)
	elif m.lvl == "llucia":
		m.edge_nodes = Walks.of("llucia").edge_nodes(m)
	elif m.lvl == "santacoloma":
		m.edge_nodes = Walks.of("santacoloma").edge_nodes(m)
	elif m.lvl == "sarria":
		m.edge_nodes = Walks.of("sarria").edge_nodes(m)
	elif m.lvl == "angels":
		m.edge_nodes = Walks.of("angels").edge_nodes(m)
	elif m.lvl == "poble":
		m.edge_nodes = Walks.of("poble").edge_nodes(m)
	elif m.lvl == "sitges":
		m.edge_nodes = Walks.of("sitges").edge_nodes(m)
	elif m.lvl == "ciutadella":
		m.edge_nodes = Walks.of("ciutadella").edge_nodes(m)
	elif m.lvl == "trail":
		# EL BOSC BENDS - the first walk in the game that is not a straight
		# line. A woodland trail has no business being ruler-drawn: it wanders
		# either side of the centre and pinches where the trees close in, which
		# makes the single-file stretch an actual place rather than a number.
		#
		# It went first because it has no building frontage and no wall
		# blockers, so the bend has only the pavement, the props and the mud to
		# agree with - and all three read walk_edges now, the mud as a band
		# (see band_x) rather than as a rectangle that would hang off the
		# outside of every curve. Both ends sit dead centre at the level's
		# nominal width so the start line and the gate still line up.
		m.edge_nodes = [
			{"y": m.START_Y, "cx": 640.0, "half": 200.0},
			{"y": -900.0, "cx": 566.0, "half": 200.0},
			{"y": -2000.0, "cx": 716.0, "half": 150.0},   # the pinch
			{"y": -3100.0, "cx": 578.0, "half": 196.0},
			{"y": -4200.0, "cx": 668.0, "half": 200.0},
			{"y": m.GATE_Y, "cx": 640.0, "half": 200.0},
		]


static func fit_x(m: Node2D, x: float, lo: float, hi: float) -> float:
	var f := clampf((x - 300.0) / 680.0, 0.0, 1.0)
	return lerpf(lo, hi, f)


# Between what a prop may stand at `y`: the walk's edges, but never out on La
# Rambla's bike lane, which the paving runs up to and, round the mosaic, over
static func prop_edges(m: Node2D, y: float) -> Vector2:
	var e: Vector2 = m.walk_edges(y)
	if m.lvl == "street":
		e.y = minf(e.y, float(m.BLANE_L))
	return e


# The draws put trees down one by one without looking at each other, and only
# the walk knows where its sea is: leave out any tree in the water and any
# grown into one already standing or up through what the walk stands there
# (a tree grew out of the cloister's fountain). After the draws too, for the same reason.
const TREE_GAP := 48.0
# past the gate she runs loose among them: room for her between any two, or
# one grown in front of the row along the fence sealed it off
const YARD_TREE_GAP := 88.0

static func thin_grove(m: Node2D) -> void:
	var kept: Array[Vector2] = []
	var stood: Array[Rect2] = []
	for st: Variant in m.walk_stands():
		stood.append((st as Rect2 if st is Rect2 else Rect2(st.x - st.z, st.y - st.z, st.z * 2.0, st.z * 2.0)).grow(28.0))
	# and what is laid in the yard's floor and is not to have a tree on it
	for r: Rect2 in m.laid_in_yard():
		stood.append(r.grow(24.0))
	for t: Vector2 in m.trees:
		var ok: bool = int(m.surface_at(t)) != Surfaces.S.WATER
		for r: Rect2 in stood:
			ok = ok and not r.has_point(t)
		for k: Vector2 in kept:
			ok = ok and k.distance_to(t) >= (YARD_TREE_GAP if t.y < m.GATE_Y and k.y < m.GATE_Y else TREE_GAP)
		if ok:
			kept.append(t)
	m.trees.assign(kept)


# Walks that place everything in level space, by hand or in their own file
# (the First Walk's stations are laid out on El Barri's), and the beaches,
# whose sand and bike path put things outside the walkway on purpose. A walk
# with its own file belongs here unless it draws its props from main's lists:
# left out, its posts are solid off to one side of what is drawn for them
# (tests/test_props_where_drawn.gd).
const KEEPS_ITS_PLACES: Array[String] = [
	"oldtown", "market", "spook", "guell", "partit", "port", "reial", "vet", "tibidabo",
	"aigues", "horta", "raval", "boars", "gracia", "carmel", "superilla", "forum",
	"eixample", "diagonal", "metro", "blai", "santpau", "ronda", "encants", "tarragona",
	"vic", "girona", "poblenou", "xemeneies", "llucia", "santacoloma", "sarria", "angels",
	"poble", "ciutadella", "cremada", "aeroport", "montserrat", "sitges", "molina",
	"atraccions", "espanya", "barri", "beach", "llevant",
]


static func keeps_its_places(lvl: String) -> bool:
	return lvl in KEEPS_ITS_PLACES


static func fit_props_to_corridor(m: Node2D) -> void:
	# Props were all authored for the old fixed 300..980 corridor, so a
	# narrower walk would leave them stranded out on the verge. Pull every
	# placed prop back inside whatever corridor this level declared, keeping
	# its side of the path.
	if keeps_its_places(String(m.lvl)):
		return
	# Fitted at each prop's OWN y, so a bend in the path carries its lampposts
	# and bins around with it. Against the straight sw_l/sw_r a curved street
	# would leave a trail of furniture standing out on the grass where the path
	# used to be.
	var pad := 26.0
	for arr in [m.poles, m.tables, m.chairs, m.parasols, m.astands, m.vans, m.stalls, m.bins,
			m.benches, m.performers, m.cone_spots, m.manholes, m.wallcat_spots,
			m.guard_posts, m.candy_spots, m.fountains, m.statues]:
		# Les Obres sets its cones round its pours, and L'Estacio its pillars
		# and barriers, in level space already
		if m.lvl == "site" and arr == m.cone_spots:
			continue
		if m.lvl == "station" and arr == m.poles:
			continue
		# El Besòs's lamps stand off the flood wall, with room to run round them
		if m.lvl == "besos" and arr == m.poles:
			continue
		# La Neteja's crates are already at the kerb, beside the dumpsters
		if m.lvl == "neteja" and arr == m.cone_spots:
			continue
		# ...and so are its bins: refitting would pull them in off the kerb
		if m.lvl == "neteja" and arr == m.bins:
			continue
		for i in range(arr.size()):
			var p: Vector2 = arr[i]
			var e := prop_edges(m, p.y)
			# remap proportionally so left-side props stay left, right stay right
			arr[i] = Vector2(fit_x(m, p.x, e.x + pad, e.y - pad), p.y)
	# the dictionary-based pickups need the same treatment
	for list in [m.hydrants, m.kebabs, m.candy]:
		for d in list:
			if bool(d.get("off_path", false)):
				continue
			var dp: Vector2 = d.pos
			var de := prop_edges(m, dp.y)
			d.pos = Vector2(fit_x(m, dp.x, de.x + pad, de.y - pad), dp.y)
	# FUR-GONETA is authored against sw_l/sw_r already, so it is not remapped
	# here. Its rope flanks are appended after this fit from that same centre.


# The bins are copied into the body poles (solid, rope-wrapped, markable)
# just before body_pole_count is set, so they are its last entries. The fit
# pulls those copies in with every other pole; every walk then puts them back
# where its bins are drawn.
static func sync_bin_poles(m: Node2D) -> void:
	var first: int = m.body_pole_count - m.bins.size()
	for i in range(m.bins.size()):
		m.poles[first + i] = m.bins[i]


static func build_level_data(m: Node2D) -> void:
	apply_corridor(m)
	var hyd_list: Array[Vector2] = []
	var keb_list: Array[Vector2] = []
	# a couple of walks reuse a proven layout as a base for now (bespoke
	# geometry is a later pass) and re-theme it below: El Aguacero on the
	# boulevard, El Gotic on the stall-lined market channel.
	var geo = m.lvl
	if m.lvl == "spook" or m.lvl == "neteja":
		geo = "market"
	elif m.lvl == "guell":
		geo = "park"
	match geo:
		"montjuic":
			hyd_list.assign(Walks.of("montjuic").build(m))
			if not m.tutorial_mode:
				m.botanic = Walks.part("res://systems/botanic.gd").new()
		"partit":
			var pl: Array = Walks.of("partit").build(m)
			hyd_list.assign(pl[0])
			keb_list.assign(pl[1])
			if not m.tutorial_mode:
				m.banderer = Walks.part("res://systems/banderer.gd").new()
		"port":
			var pl_port: Array = Walks.of("port").build(m)
			hyd_list.assign(pl_port[0])
			keb_list.assign(pl_port[1])
		"reial":
			var pl_reial: Array = Walks.of("reial").build(m)
			hyd_list.assign(pl_reial[0])
			keb_list.assign(pl_reial[1])
		"vet":
			var pl_vet: Array = Walks.of("vet").build(m)
			hyd_list.assign(pl_vet[0])
			keb_list.assign(pl_vet[1])
		"tibidabo":
			var pl_tibidabo: Array = Walks.of("tibidabo").build(m)
			hyd_list.assign(pl_tibidabo[0])
			keb_list.assign(pl_tibidabo[1])
		"aigues":
			var pl_aigues: Array = Walks.of("aigues").build(m)
			hyd_list.assign(pl_aigues[0])
			keb_list.assign(pl_aigues[1])
		"horta":
			var pl_horta: Array = Walks.of("horta").build(m)
			hyd_list.assign(pl_horta[0])
			keb_list.assign(pl_horta[1])
		"carmel":
			var pl_carmel: Array = Walks.of("carmel").build(m)
			hyd_list.assign(pl_carmel[0])
			keb_list.assign(pl_carmel[1])
		"metro":
			var pl_metro: Array = Walks.of("metro").build(m)
			hyd_list.assign(pl_metro[0])
			keb_list.assign(pl_metro[1])
		"diagonal":
			var pl_diagonal: Array = Walks.of("diagonal").build(m)
			hyd_list.assign(pl_diagonal[0])
			keb_list.assign(pl_diagonal[1])
		"blai":
			var pl_blai: Array = Walks.of("blai").build(m)
			hyd_list.assign(pl_blai[0])
			keb_list.assign(pl_blai[1])
		"santpau":
			var pl_santpau: Array = Walks.of("santpau").build(m)
			hyd_list.assign(pl_santpau[0])
			keb_list.assign(pl_santpau[1])
		"tarragona":
			var pl_tar: Array = Walks.of("tarragona").build(m)
			hyd_list.assign(pl_tar[0])
			keb_list.assign(pl_tar[1])
		"ronda":
			var pl_ronda: Array = Walks.of("ronda").build(m)
			hyd_list.assign(pl_ronda[0])
			keb_list.assign(pl_ronda[1])
		"encants":
			var pl_encants: Array = Walks.of("encants").build(m)
			hyd_list.assign(pl_encants[0])
			keb_list.assign(pl_encants[1])
		"vic":
			var ps_vic: Array = Walks.of("vic").build(m)
			hyd_list.assign(ps_vic[0])
			keb_list.assign(ps_vic[1])
		"girona":
			var ps_girona: Array = Walks.of("girona").build(m)
			hyd_list.assign(ps_girona[0])
			keb_list.assign(ps_girona[1])
		"poblenou":
			var pl_poblenou: Array = Walks.of("poblenou").build(m)
			hyd_list.assign(pl_poblenou[0])
			keb_list.assign(pl_poblenou[1])
		"xemeneies":
			var pl_xem: Array = Walks.of("xemeneies").build(m)
			hyd_list.assign(pl_xem[0])
			keb_list.assign(pl_xem[1])
		"llucia":
			var pl_llucia: Array = Walks.of("llucia").build(m)
			hyd_list.assign(pl_llucia[0])
			keb_list.assign(pl_llucia[1])
		"santacoloma":
			var pl_sc: Array = Walks.of("santacoloma").build(m)
			hyd_list.assign(pl_sc[0])
			keb_list.assign(pl_sc[1])
		"sarria":
			var pl_sarria: Array = Walks.of("sarria").build(m)
			hyd_list.assign(pl_sarria[0])
			keb_list.assign(pl_sarria[1])
		"eixample":
			var pl_eixample: Array = Walks.of("eixample").build(m)
			hyd_list.assign(pl_eixample[0])
			keb_list.assign(pl_eixample[1])
		"superilla":
			var pl_superilla: Array = Walks.of("superilla").build(m)
			hyd_list.assign(pl_superilla[0])
			keb_list.assign(pl_superilla[1])
		"forum":
			var pl_forum: Array = Walks.of("forum").build(m)
			hyd_list.assign(pl_forum[0])
			keb_list.assign(pl_forum[1])
		"espanya":
			var pl_espanya: Array = Walks.of("espanya").build(m)
			hyd_list.assign(pl_espanya[0])
			keb_list.assign(pl_espanya[1])
		"angels":
			var pl_angels: Array = Walks.of("angels").build(m)
			hyd_list.assign(pl_angels[0])
			keb_list.assign(pl_angels[1])
		"poble":
			var pl_poble: Array = Walks.of("poble").build(m)
			hyd_list.assign(pl_poble[0])
			keb_list.assign(pl_poble[1])
		"sitges":
			var pl_sitges: Array = Walks.of("sitges").build(m)
			hyd_list.assign(pl_sitges[0])
			keb_list.assign(pl_sitges[1])
		"ciutadella":
			var pl_ciut: Array = Walks.of("ciutadella").build(m)
			hyd_list.assign(pl_ciut[0])
			keb_list.assign(pl_ciut[1])
		"cremada":
			var pl_crem: Array = Walks.of("cremada").build(m)
			hyd_list.assign(pl_crem[0])
			keb_list.assign(pl_crem[1])
		"aeroport":
			var pl_aero: Array = Walks.of("aeroport").build(m)
			hyd_list.assign(pl_aero[0])
			keb_list.assign(pl_aero[1])
		"montserrat":
			var pl_mont: Array = Walks.of("montserrat").build(m)
			hyd_list.assign(pl_mont[0])
			keb_list.assign(pl_mont[1])
		"molina":
			var pl_mol: Array = Walks.of("molina").build(m)
			hyd_list.assign(pl_mol[0])
			keb_list.assign(pl_mol[1])
		"atraccions":
			var pl_at: Array = Walks.of("atraccions").build(m)
			hyd_list.assign(pl_at[0])
			keb_list.assign(pl_at[1])
		"raval":
			var pl_raval: Array = Walks.of("raval").build(m)
			hyd_list.assign(pl_raval[0])
			keb_list.assign(pl_raval[1])
		"boars":
			var pl_boars: Array = Walks.of("boars").build(m)
			hyd_list.assign(pl_boars[0])
			keb_list.assign(pl_boars[1])
		"gracia":
			var pl_gracia: Array = Walks.of("gracia").build(m)
			hyd_list.assign(pl_gracia[0])
			keb_list.assign(pl_gracia[1])
		"street":
			m.lane_ys = Array([-1200.0, -2600.0, -4000.0], TYPE_FLOAT, &"", null)
			m.gate_text = "PIPICÀ"
			if not m.tutorial_mode:
				m.florista = Walks.part("res://systems/florista.gd").new()
			for i in range(7):
				var x = m.sw_l + 30.0 if i % 2 == 0 else m.sw_r - 30.0
				var y := -350.0 - i * 640.0
				var near_lane := false
				for ly in m.lane_ys:
					if absf(y - ly) < m.LANE_HALF + 60.0:
						near_lane = true
				if not near_lane:
					m.poles.append(Vector2(x, y))
			for mp in [Vector2(640, -1750), Vector2(700, -2900), Vector2(580, -4250)]:
				m.poles.append(mp)
			# a slalom line of street trees mid-walkway (in grates)
			for sl in [Vector2(590, -1880), Vector2(710, -2010), Vector2(590, -2140), Vector2(710, -2270)]:
				m.poles.append(sl)
			m.deco_pole_count = m.poles.size()
			# cafe terrace: tables join the poles array so they block
			# bodies and snag the leash, but they are drawn as tables.
			# Chairs and umbrellas make it properly hard to thread a dog
			# through, as in life.
			# cafe terrace: keep wrap/body centres >= FURNITURE_MIN_SEP so
			# chair and parasol colliders cannot nest under tension
			m.tables = Array([Vector2(760, -3560), Vector2(840, -3660), Vector2(700, -3700), Vector2(790, -3780)], TYPE_VECTOR2, &"", null)
			m.chairs = Array([
				Vector2(725, -3535), Vector2(830, -3570), Vector2(872, -3690),
				Vector2(700, -3775), Vector2(670, -3672), Vector2(815, -3820),
			], TYPE_VECTOR2, &"", null)
			m.parasols = Array([Vector2(800, -3610), Vector2(745, -3740)], TYPE_VECTOR2, &"", null)
			# off the crossing lanes, by the shopfronts where they belong
			m.astands = Array([Vector2(365, -1600), Vector2(915, -2850), Vector2(372, -4330)], TYPE_VECTOR2, &"", null)
			# a delivery van parked half on the walkway, as they do
			m.vans = Array([Vector2(890, -3050)], TYPE_VECTOR2, &"", null)
			m.performers = Array([Vector2(400, -1550)], TYPE_VECTOR2, &"", null)
			m.cone_spots = Array([Vector2(858, -2975), Vector2(920, -3130)], TYPE_VECTOR2, &"", null)
			# the second walk a new player sees: three holes, well apart
			m.manholes = Array([
				Vector2(480, -1700), Vector2(820, -3450),
			], TYPE_VECTOR2, &"", null)
			m.cellars = Array([
				# set back from the kerb, as hatches are, and clear of the
				# cross street
				Rect2(m.sw_l + 20, -2800, 62, 88),
			], TYPE_RECT2, &"", null)
			m.bins = Array([
				Vector2(m.sw_l + 30, -600), Vector2(m.sw_r - 30, -1400),
				Vector2(m.sw_l + 30, -2150), Vector2(m.sw_r - 30, -3000),
				Vector2(m.sw_l + 30, -3700), Vector2(m.sw_r - 30, -4700),
			], TYPE_VECTOR2, &"", null)
			m.benches = Array([Vector2(336, -1300), Vector2(944, -2450), Vector2(336, -3850)], TYPE_VECTOR2, &"", null)
			hyd_list = [
				Vector2(m.sw_l + 45, -500), Vector2(m.sw_r - 45, -1500),
				Vector2(m.sw_l + 45, -2300), Vector2(m.sw_r - 45, -3300),
				Vector2(m.sw_l + 45, -4600),
				Vector2(m.SHOULDER_R - 12, -1000), Vector2(m.SHOULDER_R - 12, -3600),
			]
			keb_list = [Vector2(640, -1960), Vector2(700, -4200), Vector2(m.SHOULDER_R - 12, -2400)]
		"park":
			m.gate_text = "PIPICÀ"
			# El Parc's lake stands in the middle of its widened path; El Mosaic
			# still builds on the old pond's footprint (and then drops it)
			m.pond = PARK_LAKE if m.lvl == "park" else Rect2(m.sw_l, -2950, 360, 470)
			m.duck_ys = Array([randf_range(-2200.0, -1400.0), randf_range(-4300.0, -3400.0)], TYPE_FLOAT, &"", null)
			for i in range(7):
				var x = m.sw_l + 30.0 if i % 2 == 0 else m.sw_r - 30.0
				var y := -350.0 - i * 640.0
				if not m.pond.grow(40.0).has_point(Vector2(x, y)):
					m.poles.append(Vector2(x, y))
			for mp in [Vector2(640, -1750), Vector2(700, -2900), Vector2(580, -4250)]:
				if not m.pond.grow(40.0).has_point(mp):
					m.poles.append(mp)
			# a tree slalom on the path, and repair cones by the bridge
			for sl in [Vector2(570, -1150), Vector2(690, -1280), Vector2(570, -1410), Vector2(690, -1540)]:
				m.poles.append(sl)
			m.deco_pole_count = m.poles.size()
			m.astands = Array([Vector2(350, -2050)], TYPE_VECTOR2, &"", null)
			m.cone_spots = Array([Vector2(720, -2500), Vector2(700, -2960)], TYPE_VECTOR2, &"", null)
			m.bins = Array([
				Vector2(m.sw_l + 30, -600), Vector2(m.sw_r - 30, -1400),
				Vector2(m.sw_l + 30, -2150), Vector2(m.sw_r - 30, -3000),
				Vector2(m.sw_l + 30, -3700), Vector2(m.sw_r - 30, -4700),
			], TYPE_VECTOR2, &"", null)
			m.benches = Array([Vector2(336, -1300), Vector2(944, -2450), Vector2(336, -3850), Vector2(944, -1900)], TYPE_VECTOR2, &"", null)
			hyd_list = [
				Vector2(m.sw_l + 45, -500), Vector2(m.sw_r - 45, -1500),
				Vector2(m.sw_l + 45, -2300), Vector2(m.sw_r - 45, -3300),
				Vector2(m.sw_l + 45, -4600),
			]
			keb_list = [Vector2(620, -1900), Vector2(700, -4200)]
		"trail":
			# EL BOSC, its own wood rather than the park with a bent path. No
			# pond, no lampposts, no park benches: trunks crowding both edges,
			# closer together where the trail pinches, a few standing in it,
			# and the stream crossing under a footbridge (build_freedom_area).
			m.gate_text = "LA CLARIANA"
			if not m.tutorial_mode:
				m.boletaire = Walks.part("res://systems/boletaire.gd").new()
			for tp: Vector2 in TRAIL_TREES:
				m.poles.append(tp)
			m.deco_pole_count = m.poles.size()
			# the footbridge's four posts: the rope wraps them like any post
			var bl: float = TRAIL_STREAM_Y + TRAIL_BRIDGE_HALF
			var bt: float = TRAIL_STREAM_Y - TRAIL_BRIDGE_HALF
			for bp: Vector2 in [Vector2(300.0, bl), Vector2(980.0, bl), Vector2(300.0, bt), Vector2(980.0, bt)]:
				m.poles.append(bp)
			# litter someone left: a bottle and a can (spawn_cones)
			m.cone_spots = Array([Vector2(720, -1320), Vector2(420, -3480)], TYPE_VECTOR2, &"", null)
			# a bin at the trailhead and one at the viewpoint, and nowhere else
			m.bins = Array([Vector2(m.sw_l + 30, -560), Vector2(m.sw_r - 30, -3760)], TYPE_VECTOR2, &"", null)
			m.benches = Array([Vector2(944, -3880)], TYPE_VECTOR2, &"", null)
			# waymarker posts (red and white bands), where hydrants stand in town
			hyd_list = [
				Vector2(m.sw_l + 45, -500), Vector2(m.sw_r - 45, -1580),
				Vector2(m.sw_l + 45, -2780), Vector2(m.sw_r - 45, -3300),
				Vector2(m.sw_l + 45, -4600),
			]
			# someone's bocadillo, dropped in its foil
			keb_list = [Vector2(620, -1900), Vector2(700, -4200)]
		"oldtown":
			# flowerpots at the doors: geraniums in terracotta. None by El Somni's
			# (y -2150): one stood in its doorway, hidden under the carpet
			hyd_list = [gotic_wall(m, -600.0, false, 16.0), gotic_wall(m, -1550.0, true, 16.0),
				gotic_wall(m, -2010.0, false, 16.0), gotic_wall(m, -3550.0, true, 16.0),
				gotic_wall(m, -4450.0, false, 16.0)]
			keb_list = [gotic_wall(m, -1250.0, true, 70.0), gotic_wall(m, -3900.0, false, 70.0)]
		"scrap":
			# tyre stacks where a street has hydrants: what gets marked here
			hyd_list = [
				Vector2(m.sw_l + 40, -500), Vector2(m.sw_r - 40, -1200),
				Vector2(m.sw_l + 40, -2000), Vector2(m.sw_r - 40, -3400),
				Vector2(m.sw_l + 40, -4600),
			]
			keb_list = [Vector2(620, -1700), Vector2(700, -3700)]
		"station":
			# planters where a street has hydrants: the station's potted palms
			hyd_list = [
				Vector2(m.sw_l + 40, -400), Vector2(m.sw_r - 40, -1300),
				Vector2(m.sw_l + 40, -2100), Vector2(m.sw_r - 40, -2600),
				Vector2(m.sw_l + 40, -4500),
			]
			keb_list = [Vector2(460, -1650), Vector2(820, -3900)]
		"rain":
			hyd_list = [
				Vector2(m.sw_l + 110, -500), Vector2(m.sw_r - 40, -1300),
				Vector2(m.sw_r - 40, -2300), Vector2(m.sw_l + 110, -3500),
				Vector2(m.sw_r - 40, -4400),
			]
			keb_list = [Vector2(760, -1800), Vector2(700, -3900)]
		"barri":
			# EL BARRI: the neighbourhood park. Plane trees in two rows on a
			# gravel square, benches between them, a ping-pong table, the
			# petanca pitch, the drinking fountain, and the playground on the
			# lawn beside it all. Level space throughout (fit_props_to_corridor
			# leaves the walk alone, the First Walk excepted).
			m.gate_text = "PIPICÀ"
			# the pipicà's gate is the path's width, so its fence can run
			# right up to the gateposts on the line its collider takes
			m.gate_l = 400.0
			m.gate_r = 880.0
			for tp: Vector2 in BARRI_TREES:
				m.poles.append(tp)
			for lp: Vector2 in BARRI_LAMPS:
				m.poles.append(lp)
			m.deco_pole_count = m.poles.size()
			# benches along both edges of the gravel, facing the path
			m.benches = Array([Vector2(452, -880), Vector2(828, -1080), Vector2(452, -2470),
				Vector2(828, -2960), Vector2(828, -3280), Vector2(452, -4320), Vector2(828, -4520),
				Vector2(828, -780), Vector2(452, -1200), Vector2(828, -1860), Vector2(828, -3480),
				Vector2(452, -4140)], TYPE_VECTOR2, &"", null)
			m.bins = Array([Vector2(470, -960), Vector2(800, -2200), Vector2(470, -3620),
				Vector2(800, -4610), Vector2(470, -1460), Vector2(800, -3560)], TYPE_VECTOR2, &"", null)
			m.stalls = Array([BARRI_PINGPONG], TYPE_VECTOR2, &"", null)
			m.stall_kinds = Array(["pingpong"], TYPE_STRING, &"", null)
			# the petanca players, on the pitch: one throwing from his circle at
			# the south end, one waiting his turn beside him, one bent over the
			# jack at the far end to see whose boule is nearer
			var pp: Rect2 = BARRI_PETANCA
			m.performers = Array([Vector2(pp.position.x + 52.0, pp.end.y - 30.0),
				Vector2(pp.position.x + 100.0, pp.end.y - 44.0),
				Vector2(pp.position.x + 76.0, pp.position.y + 58.0)], TYPE_VECTOR2, &"", null)
			m.fountains = Array([BARRI_FONT], TYPE_VECTOR2, &"", null)
			hyd_list = [
				Vector2(517, -500), Vector2(763, -1500), Vector2(517, -2300),
				Vector2(763, -3700), Vector2(517, -4620),
			]
			keb_list = [Vector2(615, -1300), Vector2(678, -4000)]
			# the playground's sandpit is sand
			m.patches.append({"y": BARRI_PLAYGROUND.get_center().y + 40.0, "at": 0.0, "rx": 44.0, "ry": 34.0,
				"seed": 3.1, "kind": "sand", "pin": BARRI_PLAYGROUND.get_center() + Vector2(-28.0, 40.0)})
		"site":
			# hydrants at the kerbs, clear of the works; the lads' dropped lunch
			hyd_list = [
				Vector2(m.sw_l + 45, -500), Vector2(m.sw_r - 45, -1500),
				Vector2(m.sw_l + 45, -2500), Vector2(m.sw_r - 45, -3700),
				Vector2(m.sw_l + 45, -4600),
			]
			keb_list = [Vector2(700, -2000), Vector2(560, -3900)]
		"beach", "llevant":
			# Passeig Maritim & Platja de Llevant: sea | sand | boardwalk | bike path |
			# pavement | palms and cafe terraces. The human walks the
			# pavement; the dog walks wherever a dog walks.
			m.gate_text = "PLAÇA DE L'HOTEL" if m.lvl == "beach" else "PLATJA DELS GOSSOS"
			m.walk_cx = 770.0
			m.walk_half = 210.0
			m.gate_l = 560.0
			m.gate_r = 980.0
			m.tut_l = 110.0
			m.tut_r = 1160.0
			# SAND ON THE PAVING. The most characteristic thing about a seafront
			# walk, and the beach had a ruler-straight sand edge with nothing
			# crossing it. Wind and feet carry it inland in tongues that thin
			# out the further they get from the beach, so these run from the
			# sand side and reach in - never across, because a promenade you
			# cannot get a clean line down is a chore rather than a walk.
			#
			# They are real SAND underfoot (surfaces.gd): heavy going, poor
			# grip, and they mark her paws, which feeds the existing substance
			# chain for free. Weaving to keep off them is the whole point.
			m.patches = Array([
				{"y": -620.0, "at": 0.02, "rx": 104.0, "ry": 58.0, "seed": 1.7, "kind": "sand"},
				{"y": -1340.0, "at": 0.10, "rx": 86.0, "ry": 48.0, "seed": 3.4, "kind": "sand"},
				{"y": -2180.0, "at": 0.04, "rx": 118.0, "ry": 64.0, "seed": 5.1, "kind": "sand"},
				{"y": -2960.0, "at": 0.14, "rx": 78.0, "ry": 44.0, "seed": 0.9, "kind": "sand"},
				{"y": -3720.0, "at": 0.06, "rx": 110.0, "ry": 60.0, "seed": 2.6, "kind": "sand"},
				{"y": -4380.0, "at": 0.12, "rx": 92.0, "ry": 52.0, "seed": 4.3, "kind": "sand"},
			], TYPE_DICTIONARY, &"", null)
			# PALMS IN ORDERLY SECTIONS, cut into the paving - exactly how the
			# promenade is planted, and nothing like the six-per-row scattering
			# this had. Two ranks at the edges of the walk, because that is where
			# street trees go and because a rank down the middle would choke a
			# 420px corridor. Planted in runs between the things on the
			# promenade, not on a ruler (#151): every stretch at one spacing
			# made every stretch the same stretch.
			#
			# Kept in their own list as well as in poles, so the paving cut-outs
			# are placed from the same numbers rather than from a second copy
			# that could drift.
			m.palm_spots.clear()
			for py: float in BEACH_PALMS_SEA:
				m.palm_spots.append(Vector2(462.0, py))
			for py: float in BEACH_PALMS_LAND:
				var pp := Vector2(1012.0, py)
				if m.lvl == "beach":
					if Walks.of("beach").SURF_CLUB_RECT.grow(12.0).has_point(pp) or Walks.of("beach").GYM_RECT.grow(12.0).has_point(pp):
						continue
					if Walks.of("beach").BUS_STOP_RECT.grow(12.0).has_point(pp) or Walks.of("beach").RESTAURANT_RECT.grow(12.0).has_point(pp):
						continue
					if BEACH_BARS[0].grow(12.0).has_point(pp) or BEACH_BARS[1].grow(12.0).has_point(pp):
						continue
				elif m.lvl == "llevant":
					if Walks.of("llevant").PERGOLA_RECT.grow(12.0).has_point(pp) or Walks.of("llevant").DOG_SHOWER_RECT.grow(12.0).has_point(pp):
						continue
				m.palm_spots.append(pp)
			for ps: Vector2 in m.palm_spots:
				m.poles.append(ps)
			# long benches facing the sea, set between the seaward palms on the
			# concrete - the promenade is lined with them
			for i in range(16):
				m.benches.append(Vector2(524.0, -410.0 - i * 300.0))
			m.deco_pole_count = m.poles.size()
			# the showers' columns and the volleyball net's posts are poles:
			# solid, markable, and the rope wraps them
			for sp: Vector2 in BEACH_SHOWERS:
				m.poles.append(sp)
			for np: Vector2 in beach_net_posts():
				m.poles.append(np)
			if m.lvl == "llevant":
				for py: float in [Walks.of("llevant").PERGOLA_RECT.position.y + 70.0, Walks.of("llevant").PERGOLA_RECT.end.y - 70.0]:
					m.poles.append(Vector2(Walks.of("llevant").PERGOLA_RECT.position.x + 28.0, py))
				m.poles.append(Walks.of("llevant").DOG_SHOWER_RECT.get_center())
			# terrace tables under canopies, twice along the route
			if m.lvl == "beach":
				m.tables = Array([
					Vector2(1040, -1500), Vector2(1110, -1560), Vector2(1050, -1620), Vector2(1120, -1680),
					Vector2(1040, -3300), Vector2(1110, -3360), Vector2(1050, -3420), Vector2(1120, -3480),
				], TYPE_VECTOR2, &"", null)
				m.canopies = Array([Rect2(1015, -1710, 135, 240), Rect2(1015, -3510, 135, 240)], TYPE_RECT2, &"", null)
				m.chairs = Array([
					Vector2(1075, -1470), Vector2(1020, -1560), Vector2(1090, -1640),
					Vector2(1075, -3270), Vector2(1020, -3360), Vector2(1090, -3440),
				], TYPE_VECTOR2, &"", null)
			else:
				m.tables.clear()
				m.canopies.clear()
				m.chairs.clear()
			m.astands = Array([Vector2(600, -1450), Vector2(966, -3250)], TYPE_VECTOR2, &"", null)
			m.vans = Array([Vector2(930, -4050)], TYPE_VECTOR2, &"", null)
			m.performers = Array([Vector2(410, -2200)], TYPE_VECTOR2, &"", null)
			m.cone_spots = Array([Vector2(492, -1500), Vector2(548, -3050)], TYPE_VECTOR2, &"", null)
			# parasols are poles too: windable, markable, brilliant
			m.parasols = Array([Vector2(268, -900), Vector2(300, -2300), Vector2(262, -3700), Vector2(330, -4500)], TYPE_VECTOR2, &"", null)
			var towel_cols := [Color(0.85, 0.4, 0.35), Color(0.35, 0.55, 0.8), Color(0.9, 0.75, 0.3), Color(0.5, 0.7, 0.5)]
			var ty := -800.0
			for i in range(5):
				m.towels.append({
					"rect": Rect2(randf_range(248.0, 330.0), ty, 46, 80),
					"col": towel_cols[i % 4], "bather": i % 2 == 0, "cd": 0.0,
				})
				ty -= randf_range(700.0, 1000.0)
			# nobody lays a towel across the volleyball court, under the
			# lifeguard tower or in a shower's puddle: one that lands there
			# moves along the sand past it (no draws, so the sequence holds)
			for tw in m.towels:
				var tr: Rect2 = tw.rect
				for keep: Rect2 in beach_sand_keepouts():
					if tr.intersects(keep):
						tr.position.y = keep.end.y + 14.0
				tw.rect = tr
			# nobody lays a towel out at first light, after dark or in rain or
			# snow: drawn above all the same, so the walk's sequence holds
			if not Outdoors.sunbathers(Game.weather, Game.hour):
				m.towels.clear()
			m.bins = Array([
				Vector2(590, -700), Vector2(950, -1600), Vector2(590, -2500),
				Vector2(950, -3400), Vector2(590, -4300),
			], TYPE_VECTOR2, &"", null)
			m.benches = Array([Vector2(410, -1200), Vector2(410, -2800), Vector2(410, -4200)], TYPE_VECTOR2, &"", null)
			hyd_list = [
				Vector2(578, -1000), Vector2(950, -2200), Vector2(578, -3200), Vector2(950, -4500),
			]
			keb_list = [Vector2(700, -1900), Vector2(860, -4200), Vector2(420, -3000)]
			m.fountains = Array([Vector2(420, -1300), Vector2(1005, -3550)], TYPE_VECTOR2, &"", null)
		"market":
			# El Mercat: stalls line both edges, produce underfoot, the
			# cat is practically guaranteed (fish)
			m.gate_text = "PLAÇA"
			m.stalls = Array([
				Vector2(370, -800), Vector2(910, -1150), Vector2(370, -1750),
				Vector2(910, -2300), Vector2(370, -2900), Vector2(910, -3500),
				Vector2(370, -4150), Vector2(910, -4650),
			], TYPE_VECTOR2, &"", null)
			for i in range(7):
				var x = m.sw_l + 30.0 if i % 2 == 0 else m.sw_r - 30.0
				var lp := Vector2(x, -350.0 - i * 640.0)
				var clear := true
				for st in m.stalls:
					if absf(st.x - lp.x) < 75.0 and absf(st.y - lp.y) < 65.0:
						clear = false
				if clear:
					m.poles.append(lp)
			m.deco_pole_count = m.poles.size()
			m.manholes = Array([Vector2(640, -2050), Vector2(560, -3800)], TYPE_VECTOR2, &"", null)
			m.bins = Array([
				Vector2(330, -1400), Vector2(950, -2700),
				Vector2(330, -3300), Vector2(950, -4400),
			], TYPE_VECTOR2, &"", null)
			m.benches = Array([Vector2(336, -2450), Vector2(944, -3850)], TYPE_VECTOR2, &"", null)
			m.astands = Array([
				Vector2(440, -880), Vector2(840, -1230), Vector2(440, -2980), Vector2(840, -3580),
			], TYPE_VECTOR2, &"", null)
			m.performers = Array([Vector2(640, -2600), Vector2(400, -4400)], TYPE_VECTOR2, &"", null)
			m.cone_spots = Array([Vector2(600, -1990), Vector2(690, -2110)], TYPE_VECTOR2, &"", null)
			m.fountains = Array([Vector2(640, -3100)], TYPE_VECTOR2, &"", null)
			# 5, not 3: the "4 good sniffs" goal on this layout (and on El
			# Gotic / La Castanyada, which inherit it) was impossible to
			# complete with only three hydrants. Caught by --selftest.
			hyd_list = [
				Vector2(345, -600), Vector2(935, -1900), Vector2(345, -3600),
				Vector2(935, -2900), Vector2(345, -4400),
			]
			keb_list = [
				Vector2(500, -900), Vector2(780, -1250), Vector2(620, -1800),
				Vector2(540, -2380), Vector2(760, -3000), Vector2(600, -3650),
				Vector2(820, -4250), Vector2(480, -4550),
			]
	if m.lvl == "street":
		m.fountains = Array([Vector2(335, -3350)], TYPE_VECTOR2, &"", null)
		if not m.tutorial_mode:
			rambla(m, hyd_list)
	elif m.lvl == "park":
		# the drinking fountain on the north shore, and one by the bandstand
		m.fountains = Array([Vector2(640, -2390), Vector2(944, -1650)], TYPE_VECTOR2, &"", null)
		# no street A-board in a park
		m.astands = Array([], TYPE_VECTOR2, &"", null)
		# litter, well away from the lake (spawn_cones)
		m.cone_spots = Array([Vector2(560, -1700), Vector2(720, -4000)], TYPE_VECTOR2, &"", null)
		m.islands = Array([{"rect": PARK_LAKE, "side": 1.0}], TYPE_DICTIONARY, &"", null)
		# the playground's sandpit is real sand: slow, and it takes prints
		m.patches.append({"y": PARK_PLAYGROUND.get_center().y + 40.0, "at": 0.0, "rx": 44.0, "ry": 34.0,
			"seed": 1.3, "kind": "sand", "pin": PARK_PLAYGROUND.get_center() + Vector2(-28.0, 40.0)})
	elif m.lvl == "rain":
		diluvi(m)
	elif m.lvl == "oldtown":
		gotic(m)
	elif m.lvl == "market":
		mercat(m, hyd_list, keb_list)
	elif m.lvl == "trail":
		# El Bosc: a forest trail. No bars out here, so the owner is forever
		# stopping to hunt for a signal (see human.gd); muddy patches slow
		# the going, and a stream to drink from. Calm, stop-start rhythm.
		m.signal_prone = true
		# each patch spans the trail where the trail actually IS. A Rect2 cannot
		# bend, so it is measured at the middle of its own band - close enough
		# for a puddle, and far better than three rectangles pinned to where a
		# straight path used to be
		# PUDDLES, not a band across the whole trail. A full-width strip is a
		# wall you have to cross; puddles are things you weave between, which
		# is both more interesting to walk and more like a wood after rain.
		# Placed in pairs so a stretch reads as boggy rather than as one
		# tidy pool, and offset across the path so a careful line gets through.
		m.patches = Array([
			{"y": -1520.0, "at": 0.28, "rx": 84.0, "ry": 46.0, "seed": 1.10, "kind": "mud"},
			{"y": -1660.0, "at": 0.66, "rx": 70.0, "ry": 40.0, "seed": 2.40, "kind": "mud"},
			{"y": -2860.0, "at": 0.72, "rx": 92.0, "ry": 52.0, "seed": 3.75, "kind": "mud"},
			{"y": -3010.0, "at": 0.34, "rx": 66.0, "ry": 38.0, "seed": 5.02, "kind": "mud"},
			{"y": -4080.0, "at": 0.46, "rx": 100.0, "ry": 54.0, "seed": 0.62, "kind": "mud"},
			{"y": -4220.0, "at": 0.82, "rx": 58.0, "ry": 34.0, "seed": 4.18, "kind": "mud"},
			# churned up where feet come off the footbridge
			{"y": TRAIL_STREAM_Y + 104.0, "at": 0.52, "rx": 96.0, "ry": 40.0, "seed": 2.90, "kind": "mud"},
			{"y": TRAIL_STREAM_Y - 100.0, "at": 0.40, "rx": 74.0, "ry": 34.0, "seed": 3.30, "kind": "mud"},
		], TYPE_DICTIONARY, &"", null)
		# the drink is the stream: stand at the bank beside the bridge
		m.fountains = Array([
			Vector2(300.0, TRAIL_STREAM_Y + TRAIL_BRIDGE_HALF + 34.0),
			Vector2(980.0, TRAIL_STREAM_Y - TRAIL_BRIDGE_HALF - 34.0),
		], TYPE_VECTOR2, &"", null)
	elif m.lvl == "station":
		estacio(m)
	elif m.lvl == "spook":
		castanyada(m, hyd_list, keb_list)
	elif m.lvl == "site":
		obres(m)
	elif m.lvl == "neteja":
		neteja(m, hyd_list, keb_list)
	elif m.lvl == "besos":
		besos(m, hyd_list, keb_list)
	elif m.lvl == "guell":
		mosaic(m, hyd_list, keb_list)
	elif m.lvl == "scrap":
		ferralla(m)
	if m.tutorial_mode:
		# Take away everything that can hurt, keep everything worth learning.
		# This has to run BEFORE the shared setup below consumes hyd_list /
		# keb_list and builds lane_state from lane_ys - doing it later left a
		# populated lane_state indexing an emptied lane_ys, which is exactly
		# the out-of-bounds it produced.
		m.lane_ys = Array([], TYPE_FLOAT, &"", null)
		m.lane_state = []
		m.manholes = Array([], TYPE_VECTOR2, &"", null)
		m.cellars = Array([], TYPE_RECT2, &"", null)
		m.vans = Array([], TYPE_VECTOR2, &"", null)
		m.astands = Array([], TYPE_VECTOR2, &"", null)
		m.performers = Array([], TYPE_VECTOR2, &"", null)
		# THE STATIONS: El Barri emptied out, and each lesson given only what
		# it needs (systems/tutorial.gd has the order and the spacing)
		m.stalls.clear()
		m.stall_kinds.clear()
		m.benches.clear()
		m.patches.clear()
		m.poles.clear()
		m.poles.append(TUT.vault_post())
		m.poles.append(Vector2(640.0, TUT.at("fling")))
		# the practice yard's two lampposts
		m.poles.append_array(TUT.yard_poles(m))
		m.deco_pole_count = m.poles.size()
		hyd_list = [Vector2(560.0, TUT.at("pee") - 40.0), Vector2(720.0, TUT.at("sniff") - 40.0),
			TUT.yard_hydrant(m)]
		keb_list = []
		m.bins = Array([Vector2(m.sw_r - 30.0, TUT.at("poop") - 60.0)], TYPE_VECTOR2, &"", null)
		m.fountains = Array([], TYPE_VECTOR2, &"", null)
	for tb in m.tables:
		m.poles.append(tb)
	for pa in m.parasols:
		m.poles.append(pa)
	for ch in m.chairs:
		m.poles.append(ch)
	# trash bins: bag deposit targets for the owner's chore chain; they
	# also join the poles array, so they block bodies, snag the leash,
	# and can absolutely be marked
	for bn in m.bins:
		m.poles.append(bn)
	# everything past body_pole_count is rope-wrap geometry only: vans
	# and stalls get one solid rectangular body each in _build_walls
	m.body_pole_count = m.poles.size()
	m.urge_y = randf_range(-3200.0, -1500.0)
	# rare visitors: a cat some walks, a pigeon flock or two most walks
	# (seagulls at the beach, obviously)
	var cat_p := 0.3
	if m.lvl == "park":
		cat_p = 0.4
	elif m.lvl == "market":
		cat_p = 0.75
	if randf() < cat_p:
		m.cat_y = randf_range(-4200.0, -1200.0)
	m.flock_ys = Array([randf_range(-1800.0, -800.0), randf_range(-4400.0, -2600.0)], TYPE_FLOAT, &"", null)
	if m.lvl != "street":
		m.flock_ys.insert(1, randf_range(-2600.0, -1900.0))
	if m.lvl == "raval":
		m.flock_ys.clear()
		for sp: Vector2 in Walks.of("raval").PIGEON_SPOTS:
			m.flock_ys.append(sp.y)
	# no pigeons get into the clinic, and no cats out of it
	if m.lvl == "vet":
		m.flock_ys.clear()
		m.cat_y = 1.0e9
	# Sarrià's pigeons live on the plaça, where the bells put them up
	if m.lvl == "sarria":
		m.flock_ys.assign(Walks.of("sarria").flock_ys())
	for hp in hyd_list:
		if m.pond.size.x > 0.0 and m.pond.grow(30.0).has_point(hp):
			continue
		m.hydrants.append({"pos": hp, "done": false, "progress": 0.0})
	for kp in keb_list:
		m.kebabs.append({"pos": kp, "eaten": false})
	if m.tutorial_mode:
		# no pigeons (barking at them is taught on the walks, by their shout);
		# the urge never comes by itself: the poop lesson brings it on
		# (systems/tutorial.gd)
		m.flock_ys = Array([], TYPE_FLOAT, &"", null)
		m.duck_ys = Array([], TYPE_FLOAT, &"", null)
		m.cat_y = 0.0
		m.urge_y = -1.0e9
	for cp in m.candy_spots:
		m.candy.append({"pos": cp, "eaten": false})
	build_ground_detail(m)
	build_freedom_area(m)
	if m.lvl == "besos":
		m.water.append(besos_water_rect(m))
	# the agility course's lane, before anything is placed in the space
	FreedomGames.plan(m)
	lift_props_out_of_water(m)
	# The messes that were painted as translucent rectangles (paint, fish,
	# oil, confetti, El Bosc's big mud) are patches like the rest: an organic
	# shape across the path where it is, not a box with an outline.
	var mw: float = m.walk_half * 2.0
	match m.lvl:
		"trail":
			m.patches.append({"y": -3575.0, "at": 0.28, "rx": mw * 0.20, "ry": 62.0, "seed": 5.55, "kind": "mud"})
	# after the water and the holes are known, so a puddle cannot end up in
	# the pond and cement cannot be poured over a manhole
	settle_patches(m)
	build_dunes(m)
	build_park_props(m)
	for i in range(140):
		var side := -1.0 if randf() < 0.5 else 1.0
		var x := 640.0 + side * randf_range(340.0, 620.0)
		m.tufts.append(Vector2(x, randf_range(m.GATE_Y - 600.0, m.START_Y + 150.0)))
	# The grove in the off-leash space. Fourteen is right for a park; a beach
	# with fourteen palms in it is a plantation, and the woods want more than a
	# park does. These are rope-wrap geometry as well as scenery, so the count
	# changes what the space plays like, not just what it looks like.
	# The clearing is ringed with woodland. Placed here rather than drawn as
	# scenery so it is solid, wraps the rope, and reads as the edge of a wood
	# you cannot simply walk out of.
	if m.freedom_kind == "clearing":
		var fr = m._freedom_rect()
		for i in range(14):
			var f := float(i) / 13.0
			var edge := i % 3
			var tp := Vector2.ZERO
			match edge:
				0: tp = Vector2(lerpf(fr.position.x + 40.0, fr.end.x - 40.0, f), fr.position.y + 34.0)
				1: tp = Vector2(fr.position.x + 46.0, lerpf(fr.position.y + 60.0, fr.end.y - 60.0, f))
				_: tp = Vector2(fr.end.x - 46.0, lerpf(fr.position.y + 60.0, fr.end.y - 60.0, f))
			tp = push_below_freedom_sign(m, tp, 40.0)
			m.trees.append(tp)
	var grove := 14
	# Where they can stand at all. Palms do not grow in the sea or halfway down
	# a beach - they line the back of it - and a clearing is a clearing because
	# the middle of it is empty. The grove is rope-wrap geometry too, so this
	# decides how the space plays as well as how it looks.
	var grove_lo := 200.0
	var grove_hi := 1080.0
	match m.freedom_kind:
		"beach":
			grove = 5
			grove_lo = 800.0     # the back of the beach, inland of the dry sand
			grove_hi = 1060.0
		"clearing":
			grove = 10           # plus the ring the clearing draws
		"lot":
			grove = 6
			grove_lo = 150.0
			grove_hi = 1120.0
		"placa":
			if m.lvl == "beach":
				grove = 5
				grove_lo = 800.0
				grove_hi = 1060.0
			else:
				# plane trees in rows, as a square has them: along the top and
				# down both sides, never in the middle
				grove = 0
				m.trees.append_array(placa_trees(m))
				# and the pigeons that live in every square
				m.flock_ys.append(m.GATE_Y - 330.0)
	# a jet's cabin grows nothing: its solids are the trolleys (FREEDOM_PROPS),
	# and Sant Pau's courtyard draws its own bitter-orange trees in its beds
	if m.lvl == "aeroport" or m.lvl == "santpau":
		grove = 0
	if m.lvl == "ronda":
		grove = 5
		grove_lo = 140.0
		grove_hi = 400.0
	if m.lvl == "vic" or m.lvl == "girona":
		grove = 6
		grove_lo = 200.0
		grove_hi = 1000.0
	for i in range(grove):
		for attempt in range(20):
			var tx := randf_range(grove_lo, grove_hi)
			if m.freedom_kind == "clearing":
				# outer thirds only: the middle is where the fetching happens
				tx = randf_range(150.0, 340.0) if randf() < 0.5 else randf_range(940.0, 1120.0)
			var tree := Vector2(tx, randf_range(Walks.of("beach").HOTEL_RECT.end.y + 40.0, m.GATE_Y - 70.0)) if m.lvl == "beach" else Vector2(tx, m.GATE_Y - randf_range(120.0, 550.0))
			if m.agility != null:
				tree = m.agility.push_out(tree, 34.0)
			var clear := tree.distance_to(m.gate_bench) > 95.0
			if m.lvl == "scrap":
				clear = clear and not Walks.of("scrap").yard_wreck(m._freedom_rect()).grow(30.0).has_point(tree)
			if m.lvl == "cremada":
				clear = clear and not Walks.of("cremada").parked_rect().grow(50.0).has_point(tree)
			if m.lvl == "poble":
				clear = clear and (tree.y < m.GATE_Y - 180.0 or absf(tree.x - 640.0) > 310.0)
			if m.lvl == "beach":
				clear = clear and not Walks.of("beach").HOTEL_RECT.grow(35.0).has_point(tree)
				clear = clear and not Walks.of("beach").HOTEL_SIGN_RECT.grow(35.0).has_point(tree)
			for pp in m.park_props:
				clear = clear and tree.distance_to(pp.pos) > 60.0
			for w: Rect2 in m.water:
				clear = clear and not w.grow(30.0).has_point(tree)
			if m.freedom_kind == "beach":
				# no palm through a parasol
				for pa: Vector2 in m.beach_parasol_spots():
					clear = clear and tree.distance_to(pa) > 84.0
			for si in range(m.PAIR_PARK_SPOTS.size()):
				var spot: Vector2 = m.pair_park_spot(si)
				clear = clear and tree.distance_to(spot) > 85.0
			if clear:
				m.trees.append(tree)
				break
	# no crown over the words at the gate: a tree that grew there is left out,
	# after the draws, so the rest of the grove and the walk replay as seeded
	var band := gate_sign_band(m).grow(GATE_SIGN_CROWN)
	m.trees.assign(m.trees.filter(func(t: Vector2) -> bool: return not band.has_point(t)))
	thin_grove(m)
	# THE FUR-GONETA, where a mobile groomer would actually work: the
	# boulevard (a trade in nervous poodles), the seafront promenade (washing
	# sandy beach dogs), the Poblenou superblock (curbside by the rain gardens),
	# and the park entrance carriage drive (after a good run). Position only
	# here - wrap flanks are appended AFTER the corridor fit so body, draw,
	# blocker, scent and rope contacts share one fitted centre.
	# (not El Mercat any more: a van has no business inside a market hall)
	if m.lvl == "street":
		m.furgoneta = Vector2(m.sw_l + 66.0, -3560.0)
	elif m.lvl == "beach":
		m.furgoneta = Vector2(1045.0, -730.0)
	elif m.lvl == "superilla":
		m.furgoneta = Vector2(405.0, -3350.0)
	elif m.lvl == "park":
		m.furgoneta = Vector2(815.0, -780.0)
	for ly in m.lane_ys:
		m.lane_state.append({"t": randf_range(1.0, 2.5), "phase": 0, "dir": 1})
	build_substance_zones(m)
	fit_props_to_corridor(m)
	# a bin is solid where it is drawn: the fit had pulled L'Estació's copies
	# off two bins (one onto the far side of the wall), leaving them walked
	# through. Every walk now, not only La Neteja, which exempts its bins.
	sync_bin_poles(m)
	# after the fit, deliberately: the verge is the one place whose contents
	# must NOT be pulled onto the pavement
	build_verge(m)
	if m.lvl == "park":
		# (the flowerbeds' edging is grindable: systems/rails.gd)
		# the lake is the biggest pole on the walk: wrap points round its shore
		# (Parc.tick_shore lets go of a leash that lies across the water)
		var lc: Vector2 = PARK_LAKE.get_center()
		m.shore_poles = Vector2i(m.poles.size(), m.poles.size() + 36)
		for i in range(36):
			var a := TAU * float(i) / 36.0
			m.poles.append(lc + Vector2(cos(a) * PARK_LAKE.size.x * 0.49, sin(a) * PARK_LAKE.size.y * 0.49))
		for bp: Vector2 in bandstand_posts():
			m.park_posts.append(bp)
			m.poles.append(bp)
		# the plinth's corners catch the rope, and its corner can be marked
		for lg: Vector2 in [Vector2(-28, -40), Vector2(28, -40), Vector2(-28, 40), Vector2(28, 40)]:
			m.poles.append(PARK_STATUE + lg)
		m.hydrants.append({"pos": PARK_STATUE + Vector2(42.0, -36.0), "done": false, "progress": 0.0, "kind": "statue"})
	# the end of each fallen trunk out on the trail is what the rope catches
	if m.lvl == "trail":
		for i in range(TRAIL_LOGS.size()):
			var lr: Rect2 = trail_logs(m)[i]
			var tip_x: float = lr.end.x if float(TRAIL_LOGS[i][1]) < 0.0 else lr.position.x
			m.poles.append(Vector2(tip_x, lr.get_center().y))
	# The grove is wrap geometry too, so the rope catches on trunks. Appended
	# AFTER the corridor fit on purpose: the trees stand in the open off-leash
	# area, which is full width, so clamping them to the walkway would drag
	# them out of position. They sit past body_pole_count, which is why they
	# get their own collision bodies in _build_walls.
	for t in m.trees:
		m.poles.append(t)
	# Montjuic's cacti stand in their garden off the path, so they too come
	# after the fit (and get their own bodies in _build_walls)
	if m.lvl == "montjuic":
		for c: Vector2 in Walks.of("montjuic").CACTI:
			m.poles.append(c)
	# El Somni's melting lampposts stand in the gallery off El Gotic. They
	# must be in place before the radii fill below: appended after the
	# entities, they left the leash's radii one array short, and the rope
	# fell back to its default pad for every obstacle on the walk.
	if m.lvl in Walks.SOMNI:
		for c: Vector2 in Walks.of("oldtown").lamp_points(m):
			m.poles.append(c)
	# Everything above is a round post/trunk. Wide things use a sampled body
	# outline at the leash plane, and all non-pole contacts use furniture slip
	# so a sustained pull stands in for lifting the strap over them.
	m.rope_radii.resize(m.poles.size())
	m.rope_radii.fill(m.POLE_RADIUS + 2.0)
	m.rope_soft.clear()
	m.rope_rects.clear()
	for v: Vector2 in m.vans:
		add_rope_rect(m, Rect2(v - m.VAN_BODY_SIZE * 0.5, m.VAN_BODY_SIZE))
	if m.furgoneta.x < INF:
		add_rope_rect(m, Rect2(m.furgoneta - m.VAN_BODY_SIZE * 0.5, m.VAN_BODY_SIZE))
	for st: Vector2 in m.stalls:
		add_rope_rect(m, Rect2(st - m.STALL_BODY_SIZE * 0.5, m.STALL_BODY_SIZE))
	for bn: Vector2 in m.benches:
		add_rope_rect(m, Rect2(bn - m.BENCH_BODY_SIZE * 0.5, m.BENCH_BODY_SIZE))
	for tb: Rect2 in tutorial_benches(m):
		add_rope_rect(m, tb)
	if stands_a_fountain(m):
		for f: Vector2 in m.fountains:
			add_rope_point(m, f, fountain_radius(m) + 2.0)
	if m.lvl == "carmel":
		# El Carmel's cannon parapets, at their own radius, and furniture to the
		# rope: wider than a whirl's reach, so a wrap on one must be able to let
		# your human go (systems/leash_caught.gd). The summit's held a beginner
		# at (696, -4501) for over a minute in the second grand review's passes.
		for cn: Vector3 in Walks.of("carmel").cannons():
			add_rope_point(m, Vector2(cn.x, cn.y), cn.z + 2.0)
	if m.lvl == "neteja":
		for d: Vector2 in neteja_dumpsters(m):
			add_rope_rect(m, Rect2(d - NETEJA_DUMPSTER * 0.5, NETEJA_DUMPSTER))
	if m.lvl == "station":
		add_rope_rect(m, ESTACIO_TRAIN)
		add_rope_rect(m, ESTACIO_CAFE_RECT)
	if m.lvl == "park":
		add_rope_rect(m, park_slackline())
		for st: Vector2 in [PARK_SLACK_A, PARK_SLACK_B]:
			add_rope_point(m, st, PARK_SLACK_TRUNK + 2.0, false)
		for lp: Vector2 in PARK_LAMPS:
			add_rope_point(m, lp, PARK_LAMP_R + 2.0, false)
		for at: Vector2 in park_avenue():
			add_rope_point(m, at, PARK_AVENUE_TRUNK + 2.0, false)
		for gt: Vector2 in PARK_TREE_GROUPS:
			add_rope_point(m, gt, PARK_AVENUE_TRUNK + 2.0, false)
		add_rope_point(m, PARK_KIOSK, PARK_KIOSK_R + 2.0, false)
		add_rope_point(m, PARK_READER_TREE, PARK_TREE_TRUNK + 2.0, false)
		if not m.tutorial_mode:
			m.sprinkler = Sprinkler.new()
	if m.lvl == "beach":
		for st: Vector2 in beach_block_stones():
			add_rope_point(m, st, BEACH_BLOCK_W * 0.5 + 2.0)
		if not m.tutorial_mode:
			if Outdoors.beach_games(Game.weather, Game.hour):
				m.volleyball = Volleyball.new()
			m.kite_flyer = Walks.part("res://systems/kite_flyer.gd").new()
	if m.lvl == "barri" and not m.tutorial_mode:
		m.petanca = Petanca.new()
	if m.lvl == "market" and not m.tutorial_mode:
		m.mercat_cart = MercatCart.new()
	if m.lvl == "partit":
		for r: Rect2 in Walks.of("partit").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "port":
		for r: Rect2 in Walks.of("port").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "horta":
		for r: Rect2 in Walks.of("horta").wrap_rects():
			add_rope_rect(m, r)
		# Eros: a real pole as fat as his plinth, to wind your human round
		m.rope_radii[m.poles.find(Walks.of("horta").EROS)] = Walks.of("horta").EROS_R + 4.0
	if m.lvl == "raval":
		for r: Rect2 in Walks.of("raval").wrap_rects():
			add_rope_rect(m, r)
		# El Gat's legs walk, so they come after the bodies and the radii fill:
		# rope contacts with furniture slip, and nothing solid under them
		if m.boss_gat != null:
			m.boss_gat.register_legs(m)
	if m.lvl == "cremada":
		for r: Rect2 in Walks.of("cremada").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "aeroport":
		for r: Rect2 in Walks.of("aeroport").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "diagonal":
		for r: Rect2 in Walks.of("diagonal").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "blai":
		for r: Rect2 in Walks.of("blai").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "santpau":
		for r: Rect2 in Walks.of("santpau").wrap_rects():
			add_rope_rect(m, r, false)
	if m.lvl == "sitges":
		for r: Rect2 in Walks.of("sitges").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "tarragona":
		for r: Rect2 in Walks.of("tarragona").wrap_rects(m):
			add_rope_rect(m, r, false)
	if m.lvl == "ronda":
		for r: Rect2 in Walks.of("ronda").wrap_rects(m):
			add_rope_rect(m, r, false)
		Walks.of("ronda").add_cliff_rope(m)
	if m.lvl == "encants":
		for r: Rect2 in Walks.of("encants").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "vic":
		for r: Rect2 in Walks.of("vic").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "girona":
		for r: Rect2 in Walks.of("girona").wrap_rects(m):
			add_rope_rect(m, r, false)
		# La Lleona's legs walk: after the bodies and the radii, as El Mamut's
		if m.lleona != null:
			m.lleona.register_legs(m)
	if m.lvl == "poblenou":
		for r: Rect2 in Walks.of("poblenou").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "xemeneies":
		for r: Rect2 in Walks.of("xemeneies").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "llucia":
		for r: Rect2 in Walks.of("llucia").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "santacoloma":
		for r: Rect2 in Walks.of("santacoloma").wrap_rects(m):
			add_rope_rect(m, r)
	if m.lvl == "montjuic":
		for hut: Rect2 in CableCar.solids(m):
			add_rope_rect(m, hut)
	if m.lvl == "metro":
		for r: Rect2 in Walks.of("metro").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "sarria":
		for r: Rect2 in Walks.of("sarria").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "montserrat":
		for r: Rect2 in Walks.of("montserrat").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "molina":
		for r: Rect2 in Walks.of("molina").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "atraccions":
		for r: Rect2 in Walks.of("atraccions").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "ciutadella":
		for r: Rect2 in Walks.of("ciutadella").wrap_rects():
			add_rope_rect(m, r)
		# El Mamut's legs walk: after the bodies and the radii, as El Gat's
		if m.mamut != null:
			m.mamut.register_legs(m)
	if m.lvl == "guell" and m.drac != null:
		# El Drac's legs walk: after the bodies and the radii, as El Mamut's
		m.drac.register_legs(m)
	if m.lvl == "boars":
		for r: Rect2 in Walks.of("boars").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "gracia":
		for r: Rect2 in Walks.of("gracia").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "reial":
		for r: Rect2 in Walks.of("reial").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "vet":
		for r: Rect2 in Walks.of("vet").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "angels":
		for r: Rect2 in Walks.of("angels").wrap_rects():
			add_rope_rect(m, r)
	if m.lvl == "horta":
		if not m.tutorial_mode:
			m.lost_tourist = Walks.part("res://systems/lost_tourist.gd").new()
	if m.lvl == "llevant":
		if not m.tutorial_mode:
			m.surfer = Walks.part("res://systems/surfer.gd").new()
	# the hazardous hard-to-reach collectible: one per level, in a spot
	# that costs you something to reach (deliberately outside the corridor
	# on some walks, so it is exempt from the corridor fit)
	match m.lvl:
		"barri":
			m.prize_pos = BARRI_PINGPONG + Vector2(0.0, 44.0)   # under the ping-pong table
			m.prize_text = "get the ball back from under the ping-pong table"
		"street":
			m.prize_pos = Vector2(m.SHOULDER_R - 12.0, -2400.0)  # far shoulder, across the bike lane
			m.prize_text = "fetch the frisbee across the bike lane"
		"park":
			m.prize_pos = m.pond.get_center() if m.pond.size.x > 0.0 else Vector2(640.0, -2700.0)
			m.prize_text = "fetch the ball from the middle of the pond"
		"beach", "llevant":
			# In the sea, so she swims for it - but x=20 was OUTSIDE THE FRAME.
			# The camera is zoomed 1.28 and sits on x=640, so only world x
			# 140..1140 is ever visible: the ball was a goal the player could
			# not see. Placed just inside the visible edge instead, still well
			# out past the shoreline.
			m.prize_pos = Vector2(178.0, -2600.0)
			m.prize_text = "swim out for the ball"
		"market":
			m.prize_pos = MERCAT_DRAIN + Vector2(0.0, -40.0)  # by the drain in the middle aisle
			m.prize_text = "grab the churro off the wet floor"
		"rain":
			m.prize_pos = Vector2(640.0, -1500.0)  # right on a gaping storm drain
			m.prize_text = "snatch the toy off the storm drain"
		"oldtown":
			m.prize_pos = gotic_wall(m, m.wallcat_spots[3].y, m.wallcat_spots[3].x > m.walk_edges(m.wallcat_spots[3].y).x + 100.0, 34.0)  # under a smug wall cat
			m.prize_text = "steal the sardine under the cat's ledge"
		"trail":
			m.prize_pos = Vector2(300.0, -3400.0)  # a pinecone off in the muddy brush
			m.prize_text = "dig the pinecone out of the mud"
		"station":
			m.prize_pos = ESTACIO_WALKWAY.get_center() + Vector2(0.0, -300.0)  # a dropped sandwich mid-walkway
			m.prize_text = "grab the sandwich off the moving walkway"
		"site":
			m.prize_pos = OBRES_SLABS[1].get_center() if OBRES_SLABS.size() > 1 else Vector2(640.0, -3130.0)  # a trowel dropped in the wet cement
			m.prize_text = "fish the trowel out of the wet cement"
		"spook":
			m.prize_pos = CAST_PLACA + Vector2(0.0, 96.0)  # a panellet off the roaster's tray, ringed by sweets
			m.prize_text = "get the panellet without eating the candy"
		"scrap":
			m.prize_pos = m.guard_posts[1] + Vector2(-30.0, 22.0)  # right beside a sleeping guard dog
			m.prize_text = "steal the bone from under the guard's nose"
		"partit":
			m.prize_pos = Walks.of("partit").PRIZE
			m.prize_text = Walks.of("partit").PRIZE_TEXT
		"port":
			m.prize_pos = Walks.of("port").PRIZE
			m.prize_text = Walks.of("port").PRIZE_TEXT
		"reial":
			m.prize_pos = Walks.of("reial").PRIZE
			m.prize_text = Walks.of("reial").PRIZE_TEXT
		"vet":
			m.prize_pos = Walks.of("vet").PRIZE
			m.prize_text = Walks.of("vet").PRIZE_TEXT
		"tibidabo":
			m.prize_pos = Walks.of("tibidabo").PRIZE
			m.prize_text = Walks.of("tibidabo").PRIZE_TEXT
		"aigues":
			m.prize_pos = Walks.of("aigues").PRIZE
			m.prize_text = Walks.of("aigues").PRIZE_TEXT
		"horta":
			m.prize_pos = Walks.of("horta").PRIZE
			m.prize_text = Walks.of("horta").PRIZE_TEXT
		"carmel":
			m.prize_pos = Walks.of("carmel").PRIZE
			m.prize_text = Walks.of("carmel").PRIZE_TEXT
		"metro":
			m.prize_pos = Walks.of("metro").PRIZE
			m.prize_text = Walks.of("metro").PRIZE_TEXT
		"diagonal":
			m.prize_pos = Walks.of("diagonal").PRIZE
			m.prize_text = Walks.of("diagonal").PRIZE_TEXT
		"blai":
			m.prize_pos = Walks.of("blai").PRIZE
			m.prize_text = Walks.of("blai").PRIZE_TEXT
		"santpau":
			m.prize_pos = Walks.of("santpau").PRIZE
			m.prize_text = Walks.of("santpau").PRIZE_TEXT
		"tarragona":
			m.prize_pos = Walks.of("tarragona").PRIZE
			m.prize_text = Walks.of("tarragona").PRIZE_TEXT
		"ronda":
			m.prize_pos = Walks.of("ronda").PRIZE
			m.prize_text = Walks.of("ronda").PRIZE_TEXT
		"encants":
			m.prize_pos = Walks.of("encants").PRIZE
			m.prize_text = Walks.of("encants").PRIZE_TEXT
		"vic":
			m.prize_pos = Walks.of("vic").PRIZE
			m.prize_text = Walks.of("vic").PRIZE_TEXT
		"girona":
			m.prize_pos = Walks.of("girona").PRIZE
			m.prize_text = Walks.of("girona").PRIZE_TEXT
		"poblenou":
			m.prize_pos = Walks.of("poblenou").PRIZE
			m.prize_text = Walks.of("poblenou").PRIZE_TEXT
		"xemeneies":
			m.prize_pos = Walks.of("xemeneies").PRIZE
			m.prize_text = Walks.of("xemeneies").PRIZE_TEXT
		"llucia":
			m.prize_pos = Walks.of("llucia").PRIZE
			m.prize_text = Walks.of("llucia").PRIZE_TEXT
		"santacoloma":
			m.prize_pos = Walks.of("santacoloma").PRIZE
			m.prize_text = Walks.of("santacoloma").PRIZE_TEXT
		"sarria":
			m.prize_pos = Walks.of("sarria").PRIZE
			m.prize_text = Walks.of("sarria").PRIZE_TEXT
		"eixample":
			m.prize_pos = Walks.of("eixample").PRIZE
			m.prize_text = Walks.of("eixample").PRIZE_TEXT
		"superilla":
			m.prize_pos = Walks.of("superilla").PRIZE
			m.prize_text = Walks.of("superilla").PRIZE_TEXT
		"forum":
			m.prize_pos = Walks.of("forum").PRIZE
			m.prize_text = Walks.of("forum").PRIZE_TEXT
		"espanya":
			m.prize_pos = Walks.of("espanya").PRIZE
			m.prize_text = Walks.of("espanya").PRIZE_TEXT
		"angels":
			m.prize_pos = Walks.of("angels").PRIZE
			m.prize_text = Walks.of("angels").PRIZE_TEXT
		"poble":
			m.prize_pos = Walks.of("poble").PRIZE
			m.prize_text = Walks.of("poble").PRIZE_TEXT
		"sitges":
			m.prize_pos = Walks.of("sitges").PRIZE
			m.prize_text = Walks.of("sitges").PRIZE_TEXT
		"cremada":
			m.prize_pos = Walks.of("cremada").PRIZE
			m.prize_text = Walks.of("cremada").PRIZE_TEXT
		"aeroport":
			m.prize_pos = Walks.of("aeroport").PRIZE
			m.prize_text = Walks.of("aeroport").PRIZE_TEXT
		"montserrat":
			m.prize_pos = Walks.of("montserrat").PRIZE
			m.prize_text = Walks.of("montserrat").PRIZE_TEXT
		"molina":
			m.prize_pos = Walks.of("molina").PRIZE
			m.prize_text = Walks.of("molina").PRIZE_TEXT
		"atraccions":
			m.prize_pos = Walks.of("atraccions").PRIZE
			m.prize_text = Walks.of("atraccions").PRIZE_TEXT
		"ciutadella":
			m.prize_pos = Walks.part("res://systems/boss_mamut.gd").PRIZE
			m.prize_text = Walks.part("res://systems/boss_mamut.gd").PRIZE_TEXT
		"raval":
			m.prize_pos = Walks.of("raval").PRIZE
			m.prize_text = Walks.of("raval").PRIZE_TEXT
		"boars":
			m.prize_pos = Walks.of("boars").PRIZE
			m.prize_text = Walks.of("boars").PRIZE_TEXT
		"gracia":
			m.prize_pos = Walks.of("gracia").PRIZE
			m.prize_text = Walks.of("gracia").PRIZE_TEXT
		"besos":
			m.prize_pos = Vector2(BESOS_CX + 40.0, -2700.0)
			m.prize_text = "fetch the ball from beside the path"
		"neteja":
			m.prize_pos = Vector2(832.0, -2430.0)   # by the wall, past the puddle
			m.prize_text = "fetch the frisbee"
		"guell":
			m.prize_pos = Vector2(884.0, -2410.0)   # in behind the hall's last columns
			m.prize_text = "fetch the frisbee"
		"montjuic":
			m.prize_pos = Vector2(1040.0, -2400.0)  # out by the hill's edge
			m.prize_text = "fetch the frisbee"
		_:
			m.prize_pos = Vector2(m.SHOULDER_R - 12.0, -2400.0)
			m.prize_text = "fetch the frisbee"
	# carry / delivery mission on some walks: pick it up here, drop it there
	match m.lvl:
		"street":
			m.carry_pickup = Vector2(360.0, -1150.0)
			m.carry_drop = Vector2(905.0, -2780.0)   # past the shop's board, not under it
			m.carry_item = "the newspaper"
			m.carry_text = "deliver the newspaper to the stoop"
		"market":
			# from the fruit stall by the door to the one at the far end
			m.carry_pickup = mercat_stall_front(m, 0)
			m.carry_drop = mercat_stall_front(m, MERCAT_WALL_STALLS.size() - 2)
			m.carry_item = "the crate of oranges"
			m.carry_text = "run the oranges to the far stall"
		"encants":
			m.carry_pickup = Walks.of("encants").SOCK_PICKUP
			m.carry_drop = Walks.of("encants").SOCK_DROP
			m.carry_item = "the sock"
			m.carry_text = "steal a sock off a stall and put it up for auction"
		_:
			pass


static func build_verge(m: Node2D) -> void:
	# WHAT LIVES ON THE VERGE.
	#
	# The grass either side of the walk was always walkable and always empty,
	# which is why nobody ever went there: it was a different colour and
	# nothing else. Now that grass reads as a surface in its own right (grips
	# better, holds far more smell) it is worth putting the city's own use of
	# it on there - people sitting about on a Sunday, and the things a lawn
	# accumulates.
	#
	# Authored by hand rather than scattered, like every other prop here: a
	# picnic wants to be somewhere that reads as a spot, and hand-placing also
	# keeps it out of the global RNG, which the autowalk determinism depends on.
	m.verge_items = Array([], TYPE_DICTIONARY, &"", null)
	# WHERE THE VERGE ACTUALLY IS ON SCREEN. The camera is zoomed 1.28, so only
	# world x 140..1140 is ever visible - the level is 1200 wide but a fifth of
	# it never appears. The first pass of this put picnics at x=150 and x=1170:
	# one was clipped by the left edge of the frame and the other was
	# completely off screen. So the verge is placed relative to the pavement
	# and then held inside what the camera can see.
	var vl: float = clampf(m.sw_l - 85.0, 195.0, 1085.0)
	var vr: float = clampf(m.sw_r + 85.0, 195.0, 1085.0)
	match m.lvl:
		"street":
			# El Passeig: the boulevard's lawn, all of it on the west side -
			# east of the pavement is the bike lane and the shoulder, and what
			# green is left out there is past the edge of the frame.
			m.verge_items = Array([
				{"pos": Vector2(vl, -520.0), "kind": "picnic"},
				{"pos": Vector2(vl - 22.0, -1180.0), "kind": "stump"},
				{"pos": Vector2(vl + 14.0, -1760.0), "kind": "picnic"},
				{"pos": Vector2(vl - 30.0, -2480.0), "kind": "bush"},
				{"pos": Vector2(vl + 8.0, -3020.0), "kind": "picnic"},
				{"pos": Vector2(vl - 26.0, -3900.0), "kind": "bush"},
				{"pos": Vector2(vl + 12.0, -4420.0), "kind": "picnic"},
			], TYPE_DICTIONARY, &"", null)
		"park":
			# a park has verge on both sides, and the verge is the whole point.
			# Set from the path's edge at each y, so the lake's widening cannot
			# put a picnic on the path, and clear of the beds, the bandstand,
			# the bronze dog and the playground
			var pv: Array[Dictionary] = []
			for spec: Array in [[-760.0, -1.0, "picnic"], [-1250.0, 1.0, "picnic"], [-2260.0, -1.0, "stump"],
					[-3860.0, -1.0, "bush"], [-4040.0, 1.0, "picnic"]]:
				var pe: Vector2 = m.walk_edges(float(spec[0]))
				var px: float = (pe.x - 85.0) if float(spec[1]) < 0.0 else (pe.y + 85.0)
				pv.append({"pos": Vector2(clampf(px, 195.0, 1085.0), float(spec[0])), "kind": String(spec[2])})
			m.verge_items = Array(pv, TYPE_DICTIONARY, &"", null)
		"trail":
			# out here it is fallen wood and undergrowth, not tablecloths. Set
			# from the trail's own edge at each y, so a bend cannot leave one
			# standing on the path or inside the solid wood
			var tv: Array[Dictionary] = []
			for spec: Array in [[-700.0, -1.0, "stump"], [-1450.0, 1.0, "bush"], [-2200.0, -1.0, "bush"],
					[-2950.0, 1.0, "stump"], [-3700.0, -1.0, "bush"], [-4300.0, 1.0, "stump"]]:
				var te: Vector2 = m.walk_edges(float(spec[0]))
				var tx: float = (te.x - 62.0) if float(spec[1]) < 0.0 else (te.y + 62.0)
				tv.append({"pos": Vector2(tx, float(spec[0])), "kind": String(spec[2])})
			m.verge_items = Array(tv, TYPE_DICTIONARY, &"", null)
		"barri":
			# the neighbourhood's lawns either side of the square: people
			# sitting out, and clipped shrubs, clear of the playground
			if not m.tutorial_mode:
				m.verge_items = Array([
					{"pos": Vector2(vl - 10.0, -620.0), "kind": "bush"},
					{"pos": Vector2(vr + 10.0, -1240.0), "kind": "picnic"},
					{"pos": Vector2(vl + 6.0, -2120.0), "kind": "bush"},
					{"pos": Vector2(vr - 6.0, -2600.0), "kind": "bush"},
					{"pos": Vector2(vl - 4.0, -3380.0), "kind": "picnic"},
					{"pos": Vector2(vl + 8.0, -4060.0), "kind": "bush"},
					{"pos": Vector2(vr + 4.0, -4420.0), "kind": "bush"},
				], TYPE_DICTIONARY, &"", null)
	# La Rambla has no lawn any more, so no picnics on it (the First Walk
	# keeps its boulevard as it was)
	if m.lvl == "street" and not m.tutorial_mode:
		m.verge_items.clear()
	# nobody spreads a blanket on wet, dark or frozen grass
	if not Outdoors.picnics(Game.weather, Game.hour):
		var kept: Array = m.verge_items.filter(func(it: Dictionary) -> bool: return String(it["kind"]) != "picnic")
		m.verge_items = Array(kept, TYPE_DICTIONARY, &"", null)
	# Nothing on the verge may sit in a bike lane. They are drawn straight
	# across the level, verge included, so the first pass had a tree stump
	# apparently growing out of the tarmac. Pushed clear here rather than
	# hand-avoided in the lists above, so moving a lane later cannot quietly
	# strand a picnic in the middle of it.
	var clear_by = m.LANE_HALF + 52.0
	for i in range(m.verge_items.size()):
		var it: Dictionary = m.verge_items[i]
		var p: Vector2 = it["pos"]
		for ly: float in m.lane_ys:
			if absf(p.y - ly) < clear_by:
				p.y = (ly - clear_by) if p.y <= ly else (ly + clear_by)
		it["pos"] = p
		m.verge_items[i] = it


static func build_substance_zones(m: Node2D) -> void:
	# Each walk offers whatever it would plausibly have lying about. The two
	# that also SLOW her (mud, wet cement) keep doing so; the rest are purely
	# a mess to carry around, which is the fun of them.
	m.substance_zones.clear()
	for pt: Dictionary in m.patches:
		# glazed tile is a surface, not a substance: it is fast and slippery
		# but it does not come away on her paws the way wet cement does
		if not m.SUBSTANCES.has(String(pt["kind"])):
			continue
		var pk := String(pt["kind"])
		m.substance_zones.append({"rect": m.patch_bounds(pt), "patch": pt,
			"kind": pk, "slow": pk in ["mud", "cement", "sand"]})
	for cz in m.cement_zones:
		m.substance_zones.append({"rect": cz, "kind": "cement", "slow": true})
	var w = m.sw_r - m.sw_l
	if m.lvl == "site":
		var ze: Vector2 = m.walk_edges(OBRES_ZEBRA_Y)
		m.substance_zones.append({"rect": Rect2(ze.x, OBRES_ZEBRA_Y, ze.y - ze.x, OBRES_ZEBRA_H), "kind": "paint", "zebra": true})
	match m.lvl:
		"beach", "llevant":
			# the whole sand side, which is most of the beach. It is the beach's
			# own ground, drawn with the cross-section ("ground"), so it is not
			# washed over again as a tinted box: that box stopped at the gate
			# line in a hard edge, and greyed the shore and all on it (#151)
			m.substance_zones.append({"rect": Rect2(230.0, m.GATE_Y, 150.0, absf(m.GATE_Y) + 400.0), "kind": "sand",
				"ground": true})
	# snow turns the whole walk to slush underfoot, whatever the level. A band
	# that follows the path, not a rectangle: on the walks that bend (El Bosc,
	# El Mosaic) a rectangle between the nominal edges left the path running
	# out from under the snow and laid slush over the ground beside it.
	if Game.weather == "snow":
		var slush := {"lo": 0.0, "hi": 1.0, "y": m.GATE_Y, "h": absf(m.GATE_Y) + 500.0}
		m.substance_zones.append({"band": slush, "rect": m.band_bounds(slush), "kind": "slush"})


static func build_freedom_area(m: Node2D) -> void:
	m.freedom_kind = String(m.FREEDOM_KINDS.get(m.lvl, "yard"))
	m.water.clear()
	if m.pond.size.x > 0.0:
		m.water.append(m.pond)
	if m.lvl == "trail":
		for r: Rect2 in trail_stream(m):
			m.water.append(r)
	if m.tutorial_mode:
		m.water.append(tutorial_pond(m))
	if m.freedom_kind == "placa" and m.lvl != "beach":
		m.water.append(placa_fountain(m))
	if m.lvl == "montjuic":
		m.water.append(Walks.of("montjuic").FONT)
	if m.lvl == "eixample":
		m.water.append(Walks.of("eixample").POND)
	if m.lvl == "horta":
		m.water.append(Walks.of("horta").CANAL)
		m.water.append(Walks.of("horta").POOL)
	if m.freedom_kind == "beach" or m.lvl == "beach":
		# The sea, in two pieces that meet at the gate: a band along the whole
		# passeig (so she can go in ANYWHERE on the walk, which is the first
		# thing anyone tries on a seafront), and the wide bay in the dog beach
		# at the top. The bay uses thin horizontal strips so the diagonal
		# shoreline from beach_shore_x is wet in gameplay, not just on screen.
		var sea := Rect2(-360.0, m.GATE_Y - 40.0, 590.0, absf(m.GATE_Y) + 500.0)
		if m.lvl == "beach":
			var py0 := BEACH_PIER_Y - BEACH_PIER_HALF
			var py1 := BEACH_PIER_Y + BEACH_PIER_HALF
			m.water.append(Rect2(sea.position.x, sea.position.y, sea.size.x, py0 - sea.position.y))
			m.water.append(Rect2(sea.position.x, py1, sea.size.x, sea.end.y - py1))
		else:
			m.water.append(sea)
		var strip_y = m.freedom_lo - 40.0
		var strip_h := 36.0
		var gate_y = m.GATE_Y - 30.0
		while strip_y < gate_y:
			var shore = m.beach_shore_x(strip_y + strip_h * 0.5)
			m.water.append(Rect2(-330.0, strip_y, shore + 330.0, strip_h + 0.5))
			strip_y += strip_h


# the plaça's fountain basin, off to the east of the fetching runway and clear
# of the parked pairs' spots; it is water, so she can drink or get in
static func placa_fountain(m: Node2D) -> Rect2:
	return Rect2(Vector2(825.0, m.GATE_Y - 470.0), Vector2(150.0, 96.0))


static func patch_clear(m: Node2D, pt: Dictionary) -> bool:
	# is this somewhere a patch could sensibly be?
	var b = m.patch_bounds(pt)
	var c = m.patch_centre(pt)
	if m.pond.size.x > 0.0 and m.pond.intersects(b):
		return false
	for w: Rect2 in m.water:
		if w.intersects(b):
			return false
	for mh: Vector2 in m.manholes:
		if b.has_point(mh):
			return false
	for cl: Rect2 in m.cellars:
		if cl.intersects(b):
			return false
	var e = m.walk_edges(c.y)
	return c.x >= e.x and c.x <= e.y


static func settle_patches(m: Node2D) -> void:
	# Patches are authored by eye, and a perfectly plausible y can still land
	# in the pond or on top of an open manhole - which is exactly what the
	# first pass did, and it read as nonsense rather than as a mistake.
	#
	# So each one walks along the path until it finds ground that could hold
	# it, searching outward in both directions from where it was authored. It
	# never invents a position from nothing: the authored spot is the intent
	# and this only moves it as far as it has to. level_check still fails if a
	# patch cannot be placed at all, so nothing is quietly dropped.
	for i in range(m.patches.size()):
		var pt: Dictionary = m.patches[i]
		var y0 := float(pt["y"])
		if patch_clear(m, pt):
			continue
		for step in range(16):
			var off: float = float(step / 2 + 1) * 85.0
			pt["y"] = y0 + (off if step % 2 == 0 else -off)
			if patch_clear(m, pt):
				break
		m.patches[i] = pt


static func lift_props_out_of_water(m: Node2D) -> void:
	# Anything the level data put in a pond or the sea gets pushed to the
	# nearest shore. The walks that reuse another walk's geometry inherit its
	# water but not its prop placement, which is how El Bosc ended up with a
	# roadworks cone standing in the middle of the pond.
	if m.water.is_empty():
		return
	var groups: Array = [m.parasols, m.benches, m.bins, m.tables, m.astands, m.fountains,
		m.cone_spots, m.manholes, m.performers, m.candy_spots, m.wallcat_spots, m.guard_posts]
	for arr: Array in groups:
		for i in range(arr.size()):
			arr[i] = nearest_dry(m, arr[i] as Vector2)
	for k in m.kebabs:
		k.pos = nearest_dry(m, k.pos as Vector2)
	for h in m.hydrants:
		h.pos = nearest_dry(m, h.pos as Vector2)
	for tw in m.towels:
		var tr: Rect2 = tw.rect
		var moved := nearest_dry(m, tr.get_center())
		tw.rect = Rect2(moved - tr.size * 0.5, tr.size)


static func nearest_dry(m: Node2D, at: Vector2) -> Vector2:
	for w: Rect2 in m.water:
		if not w.grow(10.0).has_point(at):
			continue
		# out the closest side, far enough that its footprint is clear too
		var d_left: float = at.x - w.position.x
		var d_right: float = w.end.x - at.x
		var d_top: float = at.y - w.position.y
		var d_bot: float = w.end.y - at.y
		var m_local: float = minf(minf(d_left, d_right), minf(d_top, d_bot))
		if m_local == d_left:
			at.x = w.position.x - 30.0
		elif m_local == d_right:
			at.x = w.end.x + 30.0
		elif m_local == d_top:
			at.y = w.position.y - 30.0
		else:
			at.y = w.end.y + 30.0
	return at


static func build_dunes(m: Node2D) -> void:
	# The dune line is the beach's boundary in place of a fence, so it has to
	# BE one: these get collision below, because a boundary you can stroll
	# through is just a pattern on the floor.
	m.dune_spots.clear()
	if m.freedom_kind != "beach":
		return
	var r = m._freedom_rect()
	for i in range(26):
		var f := float(i) / 25.0
		if i % 2 == 0:
			m.dune_spots.append(Vector2(r.end.x - 70.0,
				lerpf(r.position.y + 60.0, r.end.y - 60.0, f)))
		else:
			var dx := lerpf(r.position.x + 60.0, r.end.x - 60.0, f)
			# on the sand only: a dune does not stand in the sea
			if dx > m.BEACH_SEA_R + 50.0:
				m.dune_spots.append(Vector2(dx, r.position.y + 40.0))


# The two-line name painted beyond the far fence. Placement uses a
# conservative width so crowns and long props cannot cover either line.
static func freedom_sign_rect(m: Node2D) -> Rect2:
	return Rect2(380.0, m.freedom_lo - 74.0, 520.0, 90.0)


static func freedom_sign_clear(m: Node2D, at: Vector2, radius: float) -> bool:
	return not freedom_sign_rect(m).grow(radius).has_point(at)


static func push_below_freedom_sign(m: Node2D, at: Vector2, radius: float) -> Vector2:
	var sign := freedom_sign_rect(m)
	if sign.grow(radius).has_point(at):
		at.y = sign.end.y + radius + 1.0
	return at


# Hand-authored off-leash furniture per walk (offset from GATE_Y). Every walk's
# freedom space has its own layout and mix of dig patches, solid obstacles to
# run round, and sniffable/markable furniture, clear of the agility lane, the
# painted entrance sign, the owner's bench, the water trough, and parked pairs.
const FREEDOM_PROPS := {
	"barri": [
		[Vector2(248.0, -528.0), "dig"], [Vector2(636.0, -278.0), "dig"], [Vector2(1038.0, -308.0), "dig"],
		[Vector2(330.0, -524.0), "planter"], [Vector2(960.0, -250.0), "planter"],
		[Vector2(158.0, -455.0), "post"], [Vector2(172.0, -275.0), "shrub"], [Vector2(305.0, -305.0), "post"],
		[Vector2(510.0, -532.0), "shrub"], [Vector2(825.0, -528.0), "post"], [Vector2(835.0, -312.0), "shrub"],
		[Vector2(1095.0, -445.0), "post"],
	],
	"street": [
		[Vector2(236.0, -534.0), "dig"], [Vector2(654.0, -284.0), "dig"], [Vector2(1052.0, -296.0), "dig"],
		[Vector2(162.0, -395.0), "log"], [Vector2(890.0, -530.0), "log"], [Vector2(1078.0, -460.0), "planter"],
		[Vector2(174.0, -255.0), "shrub"], [Vector2(296.0, -320.0), "post"], [Vector2(455.0, -532.0), "shrub"],
		[Vector2(775.0, -526.0), "post"], [Vector2(812.0, -295.0), "shrub"], [Vector2(945.0, -242.0), "post"],
	],
	"park": [
		[Vector2(264.0, -526.0), "dig"], [Vector2(624.0, -274.0), "dig"], [Vector2(1026.0, -318.0), "dig"],
		[Vector2(156.0, -480.0), "log"], [Vector2(345.0, -532.0), "log"], [Vector2(915.0, -248.0), "log"],
		[Vector2(176.0, -305.0), "shrub"], [Vector2(290.0, -242.0), "post"], [Vector2(545.0, -534.0), "shrub"],
		[Vector2(795.0, -528.0), "rock"], [Vector2(845.0, -322.0), "shrub"], [Vector2(1088.0, -430.0), "post"],
	],
	"beach": [
		[Vector2(490.0, -415.0), "dig"], [Vector2(768.0, -268.0), "dig"], [Vector2(1042.0, -278.0), "dig"],
		[Vector2(815.0, -210.0), "planter"], [Vector2(925.0, -210.0), "planter"], [Vector2(1055.0, -415.0), "planter"],
		[Vector2(1100.0, -200.0), "rock"], [Vector2(755.0, -360.0), "rock"], [Vector2(855.0, -285.0), "rock"],
		[Vector2(955.0, -304.0), "rock"], [Vector2(510.0, -220.0), "post"], [Vector2(900.0, -130.0), "shrub"],
	],
	"llevant": [
		[Vector2(548.0, -518.0), "dig"], [Vector2(768.0, -268.0), "dig"], [Vector2(1042.0, -278.0), "dig"],
		[Vector2(885.0, -516.0), "driftwood"], [Vector2(925.0, -235.0), "driftwood"], [Vector2(1055.0, -505.0), "driftwood"],
		[Vector2(692.0, -522.0), "rock"], [Vector2(795.0, -512.0), "rock"], [Vector2(848.0, -296.0), "rock"],
		[Vector2(980.0, -304.0), "rock"], [Vector2(536.0, -210.0), "post"], [Vector2(890.0, -198.0), "shrub"],
	],
	"rain": [
		[Vector2(242.0, -482.0), "dig"], [Vector2(648.0, -280.0), "dig"], [Vector2(1010.0, -302.0), "dig"],
		[Vector2(330.0, -480.0), "planter"], [Vector2(920.0, -246.0), "planter"], [Vector2(1036.0, -440.0), "planter"],
		[Vector2(212.0, -400.0), "post"], [Vector2(226.0, -262.0), "shrub"], [Vector2(292.0, -318.0), "rock"],
		[Vector2(560.0, -498.0), "shrub"], [Vector2(810.0, -484.0), "post"], [Vector2(832.0, -310.0), "shrub"],
	],
	"market": [
		[Vector2(265.0, -465.0), "dig"], [Vector2(635.0, -430.0), "dig"], [Vector2(905.0, -218.0), "dig"],
		[Vector2(370.0, -470.0), "planter"], [Vector2(1010.0, -230.0), "planter"], [Vector2(245.0, -365.0), "planter"],
		[Vector2(505.0, -455.0), "post"], [Vector2(735.0, -445.0), "post"], [Vector2(1045.0, -482.0), "post"],
		[Vector2(308.0, -252.0), "shrub"], [Vector2(548.0, -230.0), "post"], [Vector2(772.0, -222.0), "shrub"],
	],
	"oldtown": [
		[Vector2(258.0, -458.0), "dig"], [Vector2(622.0, -436.0), "dig"], [Vector2(892.0, -214.0), "dig"],
		[Vector2(366.0, -468.0), "planter"], [Vector2(1006.0, -228.0), "planter"],
		[Vector2(238.0, -358.0), "rock"], [Vector2(498.0, -448.0), "post"], [Vector2(742.0, -438.0), "post"],
		[Vector2(1042.0, -478.0), "rock"], [Vector2(312.0, -248.0), "post"], [Vector2(542.0, -228.0), "post"],
		[Vector2(768.0, -218.0), "rock"],
	],
	# the Font de la Budellera's clearing: holm oaks and rocks, a fallen pine
	"aigues": [
		[Vector2(246.0, -520.0), "dig"], [Vector2(640.0, -262.0), "dig"], [Vector2(1040.0, -300.0), "dig"],
		[Vector2(172.0, -420.0), "rock"], [Vector2(398.0, -540.0), "log"], [Vector2(860.0, -520.0), "rock"],
		[Vector2(1092.0, -440.0), "shrub"], [Vector2(190.0, -270.0), "shrub"], [Vector2(330.0, -320.0), "rock"],
		[Vector2(560.0, -536.0), "shrub"], [Vector2(806.0, -300.0), "log"], [Vector2(950.0, -236.0), "post"],
	],
	# the wood behind the garden's back gate: pines and holm oaks, a fallen
	# trunk, a stone bench someone carried up from the garden long ago
	# Passatge del Vapor: industrial brick factory courtyard flanked by green rain-garden beds
	"superilla": [
		[Vector2(212.0, -496.0), "dig"], [Vector2(232.0, -296.0), "dig"], [Vector2(1058.0, -328.0), "dig"],
		[Vector2(362.0, -478.0), "planter"], [Vector2(918.0, -478.0), "planter"], [Vector2(1062.0, -472.0), "planter"],
		[Vector2(476.0, -464.0), "post"], [Vector2(804.0, -464.0), "post"], [Vector2(328.0, -218.0), "post"],
		[Vector2(938.0, -228.0), "post"], [Vector2(168.0, -396.0), "shrub"], [Vector2(1096.0, -242.0), "shrub"],
	],
	# the garden inside the next block: the water tower's lawns, its plane
	# trees and the play corner
	"eixample": [
		[Vector2(250.0, -480.0), "dig"], [Vector2(1010.0, -300.0), "dig"], [Vector2(560.0, -300.0), "dig"],
		[Vector2(330.0, -470.0), "planter"], [Vector2(950.0, -470.0), "planter"],
		[Vector2(200.0, -330.0), "post"], [Vector2(480.0, -440.0), "post"], [Vector2(800.0, -440.0), "post"],
		[Vector2(1080.0, -330.0), "post"], [Vector2(240.0, -210.0), "shrub"], [Vector2(1100.0, -260.0), "shrub"],
	],
	# Plaça de Sant Gos, at the top of the metro's stairs
	"metro": [
		[Vector2(260.0, -460.0), "dig"], [Vector2(1000.0, -320.0), "dig"], [Vector2(620.0, -300.0), "dig"],
		[Vector2(360.0, -470.0), "planter"], [Vector2(1030.0, -470.0), "planter"],
		[Vector2(220.0, -340.0), "post"], [Vector2(490.0, -455.0), "post"], [Vector2(760.0, -445.0), "post"],
		[Vector2(1060.0, -360.0), "post"], [Vector2(240.0, -235.0), "shrub"], [Vector2(1080.0, -245.0), "shrub"],
	],
	"sarria": [
		[Vector2(290.0, -440.0), "dig"], [Vector2(660.0, -300.0), "dig"], [Vector2(1050.0, -430.0), "dig"],
		[Vector2(420.0, -470.0), "planter"], [Vector2(1010.0, -250.0), "planter"],
		[Vector2(240.0, -330.0), "post"], [Vector2(520.0, -440.0), "post"], [Vector2(790.0, -450.0), "post"],
		[Vector2(1060.0, -340.0), "post"], [Vector2(300.0, -220.0), "planter"], [Vector2(560.0, -240.0), "post"],
		[Vector2(820.0, -210.0), "shrub"],
	],
	"diagonal": [
		[Vector2(270.0, -470.0), "dig"], [Vector2(990.0, -310.0), "dig"], [Vector2(600.0, -290.0), "dig"],
		[Vector2(350.0, -480.0), "planter"], [Vector2(1040.0, -480.0), "planter"],
		[Vector2(210.0, -350.0), "post"], [Vector2(500.0, -450.0), "post"], [Vector2(740.0, -440.0), "post"],
		[Vector2(1070.0, -350.0), "post"], [Vector2(230.0, -230.0), "shrub"], [Vector2(1090.0, -240.0), "shrub"],
	],
	"blai": [
		[Vector2(280.0, -460.0), "dig"], [Vector2(1000.0, -300.0), "dig"], [Vector2(640.0, -300.0), "dig"],
		[Vector2(360.0, -470.0), "planter"], [Vector2(1030.0, -490.0), "planter"],
		[Vector2(220.0, -340.0), "post"], [Vector2(520.0, -460.0), "post"], [Vector2(760.0, -450.0), "post"],
		[Vector2(1060.0, -360.0), "post"], [Vector2(240.0, -220.0), "shrub"], [Vector2(1080.0, -230.0), "shrub"],
	],
	"santpau": [
		[Vector2(280.0, -460.0), "dig"], [Vector2(1000.0, -300.0), "dig"], [Vector2(640.0, -270.0), "dig"],
		[Vector2(320.0, -440.0), "planter"], [Vector2(980.0, -455.0), "planter"],
		[Vector2(220.0, -340.0), "post"], [Vector2(520.0, -455.0), "post"], [Vector2(760.0, -455.0), "post"],
		[Vector2(1060.0, -360.0), "post"], [Vector2(320.0, -190.0), "shrub"], [Vector2(980.0, -190.0), "shrub"],
	],
	"tarragona": [
		[Vector2(280.0, -460.0), "dig"], [Vector2(980.0, -310.0), "dig"], [Vector2(640.0, -300.0), "dig"],
		[Vector2(370.0, -470.0), "planter"], [Vector2(1010.0, -480.0), "planter"],
		[Vector2(270.0, -310.0), "post"], [Vector2(520.0, -455.0), "post"], [Vector2(760.0, -455.0), "post"],
		[Vector2(1050.0, -360.0), "post"], [Vector2(250.0, -220.0), "shrub"], [Vector2(1070.0, -230.0), "shrub"],
	],
	"ronda": [
		[Vector2(275.0, -465.0), "dig"], [Vector2(985.0, -305.0), "dig"], [Vector2(645.0, -295.0), "dig"],
		[Vector2(375.0, -475.0), "driftwood"], [Vector2(1010.0, -485.0), "driftwood"],
		[Vector2(555.0, -485.0), "rock"],
		[Vector2(225.0, -345.0), "post"], [Vector2(525.0, -460.0), "post"], [Vector2(765.0, -460.0), "post"],
		[Vector2(1015.0, -365.0), "post"], [Vector2(245.0, -220.0), "shrub"], [Vector2(1005.0, -225.0), "shrub"],
	],
	"encants": [
		[Vector2(292.0, -458.0), "dig"], [Vector2(968.0, -312.0), "dig"], [Vector2(658.0, -278.0), "dig"],
		[Vector2(388.0, -482.0), "planter"], [Vector2(992.0, -498.0), "planter"],
		[Vector2(600.0, -480.0), "tyre"],
		[Vector2(170.0, -262.0), "post"], [Vector2(538.0, -468.0), "post"], [Vector2(778.0, -452.0), "post"],
		[Vector2(1098.0, -262.0), "post"], [Vector2(258.0, -228.0), "shrub"], [Vector2(998.0, -218.0), "shrub"],
	],
	"vic": [
		[Vector2(280.0, -460.0), "dig"], [Vector2(640.0, -290.0), "dig"], [Vector2(980.0, -310.0), "dig"],
		[Vector2(380.0, -470.0), "planter"], [Vector2(900.0, -470.0), "planter"],
		[Vector2(230.0, -340.0), "post"], [Vector2(520.0, -385.0), "post"], [Vector2(760.0, -385.0), "post"],
		[Vector2(1020.0, -360.0), "post"], [Vector2(250.0, -220.0), "shrub"], [Vector2(1000.0, -230.0), "shrub"],
		# clear of the gate bench (y offset -200 sat inside the 110 px bench radius)
		[Vector2(820.0, -340.0), "log"],
	],
	"girona": [
		[Vector2(280.0, -450.0), "dig"], [Vector2(640.0, -280.0), "dig"], [Vector2(970.0, -310.0), "dig"],
		[Vector2(380.0, -460.0), "planter"], [Vector2(900.0, -460.0), "planter"],
		[Vector2(230.0, -340.0), "post"], [Vector2(520.0, -450.0), "post"], [Vector2(760.0, -450.0), "post"],
		[Vector2(1020.0, -360.0), "post"], [Vector2(250.0, -220.0), "shrub"], [Vector2(1000.0, -230.0), "shrub"],
		[Vector2(820.0, -340.0), "log"],
	],
	"poblenou": [
		[Vector2(280.0, -455.0), "dig"], [Vector2(650.0, -285.0), "dig"], [Vector2(975.0, -310.0), "dig"],
		[Vector2(380.0, -465.0), "planter"], [Vector2(1060.0, -485.0), "planter"],
		[Vector2(230.0, -340.0), "post"], [Vector2(520.0, -455.0), "post"], [Vector2(755.0, -455.0), "post"],
		[Vector2(1040.0, -370.0), "post"], [Vector2(255.0, -225.0), "shrub"], [Vector2(1005.0, -230.0), "shrub"],
		[Vector2(820.0, -315.0), "log"],
	],
	"xemeneies": [
		[Vector2(280.0, -455.0), "dig"], [Vector2(640.0, -285.0), "dig"], [Vector2(970.0, -310.0), "dig"],
		[Vector2(380.0, -465.0), "planter"], [Vector2(900.0, -465.0), "planter"],
		[Vector2(230.0, -340.0), "post"], [Vector2(520.0, -455.0), "post"], [Vector2(760.0, -455.0), "post"],
		[Vector2(1020.0, -360.0), "post"], [Vector2(250.0, -220.0), "shrub"], [Vector2(1000.0, -230.0), "shrub"],
		[Vector2(820.0, -340.0), "log"],
	],
	"llucia": [
		[Vector2(280.0, -455.0), "dig"], [Vector2(655.0, -285.0), "dig"], [Vector2(975.0, -310.0), "dig"],
		[Vector2(380.0, -465.0), "planter"], [Vector2(1065.0, -490.0), "planter"],
		[Vector2(230.0, -340.0), "post"], [Vector2(500.0, -465.0), "post"], [Vector2(765.0, -455.0), "post"],
		[Vector2(1045.0, -375.0), "post"], [Vector2(250.0, -220.0), "shrub"], [Vector2(1000.0, -230.0), "shrub"],
		[Vector2(825.0, -320.0), "log"],
	],
	"santacoloma": [
		[Vector2(280.0, -455.0), "dig"], [Vector2(630.0, -295.0), "dig"], [Vector2(970.0, -310.0), "dig"],
		[Vector2(380.0, -465.0), "planter"], [Vector2(900.0, -465.0), "planter"],
		[Vector2(230.0, -340.0), "post"], [Vector2(520.0, -455.0), "post"], [Vector2(760.0, -455.0), "post"],
		[Vector2(1020.0, -360.0), "post"], [Vector2(250.0, -220.0), "shrub"], [Vector2(1000.0, -230.0), "shrub"],
		[Vector2(805.0, -325.0), "log"],
	],
	"forum": [
		[Vector2(210.0, -480.0), "dig"], [Vector2(620.0, -320.0), "dig"], [Vector2(780.0, -220.0), "dig"],
		[Vector2(320.0, -490.0), "planter"], [Vector2(720.0, -490.0), "planter"],
		[Vector2(160.0, -350.0), "post"], [Vector2(290.0, -240.0), "post"], [Vector2(530.0, -480.0), "post"],
		[Vector2(810.0, -470.0), "post"], [Vector2(180.0, -210.0), "shrub"], [Vector2(740.0, -350.0), "shrub"],
		[Vector2(360.0, -350.0), "rock"],
	],
	"espanya": [
		[Vector2(308.0, -444.0), "dig"], [Vector2(650.0, -418.0), "dig"], [Vector2(894.0, -232.0), "dig"],
		[Vector2(386.0, -472.0), "planter"], [Vector2(1048.0, -242.0), "planter"],
		[Vector2(282.0, -346.0), "post"], [Vector2(534.0, -454.0), "post"], [Vector2(772.0, -440.0), "post"],
		[Vector2(1030.0, -458.0), "post"], [Vector2(332.0, -250.0), "shrub"], [Vector2(548.0, -238.0), "post"],
		[Vector2(762.0, -222.0), "shrub"],
	],
	"angels": [
		[Vector2(392.0, -390.0), "dig"], [Vector2(660.0, -318.0), "dig"], [Vector2(886.0, -236.0), "dig"],
		[Vector2(392.0, -468.0), "planter"], [Vector2(1042.0, -246.0), "planter"],
		[Vector2(276.0, -352.0), "post"], [Vector2(538.0, -450.0), "post"], [Vector2(768.0, -436.0), "post"],
		[Vector2(1034.0, -462.0), "post"], [Vector2(288.0, -222.0), "shrub"], [Vector2(554.0, -242.0), "post"],
		[Vector2(770.0, -218.0), "shrub"],
	],
	"poble": [
		[Vector2(240.0, -460.0), "dig"], [Vector2(260.0, -250.0), "dig"], [Vector2(968.0, -300.0), "dig"],
		[Vector2(375.0, -470.0), "planter"], [Vector2(905.0, -470.0), "planter"],
		[Vector2(495.0, -460.0), "post"], [Vector2(785.0, -460.0), "post"], [Vector2(330.0, -170.0), "post"],
		[Vector2(905.0, -225.0), "post"], [Vector2(175.0, -345.0), "shrub"], [Vector2(1085.0, -235.0), "shrub"],
		[Vector2(290.0, -355.0), "rock"], [Vector2(990.0, -455.0), "log"],
	],
	"sitges": [
		[Vector2(560.0, -300.0), "dig"], [Vector2(768.0, -268.0), "dig"], [Vector2(1042.0, -278.0), "dig"],
		[Vector2(885.0, -516.0), "driftwood"], [Vector2(925.0, -235.0), "driftwood"], [Vector2(1055.0, -505.0), "driftwood"],
		[Vector2(860.0, -420.0), "rock"], [Vector2(990.0, -410.0), "rock"], [Vector2(848.0, -296.0), "rock"],
		[Vector2(980.0, -304.0), "rock"], [Vector2(536.0, -210.0), "post"], [Vector2(890.0, -198.0), "shrub"],
	],
	# the dog area at the park's north gate: plane trees' leaf litter, a
	# drinking post, and a fallen bough
	"cremada": [
		# Llevant's beach, less what the parked Dimoni stands on
		[Vector2(600.0, -300.0), "dig"], [Vector2(768.0, -268.0), "dig"], [Vector2(1042.0, -278.0), "dig"],
		[Vector2(885.0, -516.0), "driftwood"], [Vector2(925.0, -235.0), "driftwood"], [Vector2(1055.0, -505.0), "driftwood"],
		[Vector2(860.0, -420.0), "rock"], [Vector2(990.0, -410.0), "rock"], [Vector2(848.0, -296.0), "rock"],
		[Vector2(980.0, -304.0), "rock"], [Vector2(536.0, -210.0), "post"], [Vector2(890.0, -198.0), "shrub"],
	],
	"ciutadella": [
		[Vector2(250.0, -430.0), "dig"], [Vector2(660.0, -470.0), "dig"], [Vector2(1030.0, -300.0), "dig"],
		[Vector2(380.0, -480.0), "planter"], [Vector2(920.0, -480.0), "planter"],
		[Vector2(500.0, -455.0), "post"], [Vector2(800.0, -440.0), "post"], [Vector2(320.0, -190.0), "post"],
		[Vector2(960.0, -210.0), "post"], [Vector2(170.0, -330.0), "shrub"], [Vector2(1100.0, -250.0), "shrub"],
		[Vector2(275.0, -350.0), "log"], [Vector2(1000.0, -440.0), "rock"],
	],
	"carmel": [
		[Vector2(180.0, -450.0), "dig"], [Vector2(640.0, -340.0), "dig"], [Vector2(1095.0, -440.0), "dig"],
		[Vector2(162.0, -340.0), "log"], [Vector2(905.0, -480.0), "log"],
		[Vector2(345.0, -510.0), "rock"], [Vector2(640.0, -515.0), "rock"], [Vector2(845.0, -310.0), "rock"],
		[Vector2(155.0, -240.0), "shrub"], [Vector2(1110.0, -265.0), "shrub"],
		[Vector2(495.0, -475.0), "post"], [Vector2(925.0, -220.0), "post"],
	],
	"raval": [
		[Vector2(288.0, -442.0), "dig"], [Vector2(642.0, -422.0), "dig"], [Vector2(876.0, -228.0), "dig"],
		[Vector2(388.0, -460.0), "planter"], [Vector2(1028.0, -248.0), "planter"],
		[Vector2(262.0, -350.0), "post"], [Vector2(528.0, -440.0), "post"], [Vector2(762.0, -430.0), "post"],
		[Vector2(1048.0, -462.0), "post"], [Vector2(312.0, -240.0), "shrub"], [Vector2(558.0, -242.0), "post"],
		[Vector2(780.0, -210.0), "shrub"],
	],
	"boars": [
		[Vector2(294.0, -438.0), "dig"], [Vector2(648.0, -418.0), "dig"], [Vector2(870.0, -232.0), "dig"],
		[Vector2(394.0, -456.0), "planter"], [Vector2(1032.0, -252.0), "planter"],
		[Vector2(266.0, -346.0), "rock"], [Vector2(534.0, -436.0), "post"], [Vector2(766.0, -426.0), "rock"],
		[Vector2(1052.0, -458.0), "post"], [Vector2(316.0, -236.0), "shrub"], [Vector2(564.0, -246.0), "post"],
		[Vector2(784.0, -206.0), "shrub"],
	],
	"gracia": [
		[Vector2(300.0, -434.0), "dig"], [Vector2(654.0, -414.0), "dig"], [Vector2(864.0, -236.0), "dig"],
		[Vector2(400.0, -452.0), "planter"], [Vector2(1036.0, -256.0), "planter"],
		[Vector2(270.0, -342.0), "post"], [Vector2(540.0, -432.0), "post"], [Vector2(770.0, -422.0), "post"],
		[Vector2(1056.0, -454.0), "post"], [Vector2(320.0, -232.0), "planter"], [Vector2(570.0, -250.0), "post"],
		[Vector2(788.0, -202.0), "shrub"],
	],
	"horta": [
		[Vector2(262.0, -500.0), "dig"], [Vector2(660.0, -280.0), "dig"], [Vector2(1020.0, -330.0), "dig"],
		[Vector2(180.0, -300.0), "rock"], [Vector2(420.0, -530.0), "log"], [Vector2(880.0, -500.0), "shrub"],
		[Vector2(1100.0, -460.0), "rock"], [Vector2(210.0, -440.0), "shrub"], [Vector2(560.0, -520.0), "shrub"],
		[Vector2(790.0, -260.0), "log"], [Vector2(960.0, -230.0), "post"],
	],
	"trail": [
		[Vector2(228.0, -536.0), "dig"], [Vector2(618.0, -268.0), "dig"], [Vector2(1062.0, -288.0), "dig"],
		[Vector2(154.0, -465.0), "log"], [Vector2(362.0, -528.0), "log"], [Vector2(882.0, -534.0), "log"],
		[Vector2(1086.0, -415.0), "log"], [Vector2(174.0, -285.0), "rock"], [Vector2(298.0, -328.0), "shrub"],
		[Vector2(548.0, -528.0), "shrub"], [Vector2(785.0, -316.0), "rock"], [Vector2(932.0, -244.0), "post"],
	],
	"station": [
		[Vector2(256.0, -532.0), "dig"], [Vector2(662.0, -276.0), "dig"], [Vector2(1034.0, -314.0), "dig"],
		[Vector2(164.0, -440.0), "log"], [Vector2(385.0, -526.0), "log"], [Vector2(905.0, -180.0), "log"],
		[Vector2(1084.0, -465.0), "planter"], [Vector2(176.0, -330.0), "post"], [Vector2(304.0, -312.0), "shrub"],
		[Vector2(562.0, -530.0), "post"], [Vector2(818.0, -532.0), "post"], [Vector2(828.0, -304.0), "shrub"],
	],
	"besos": [
		[Vector2(238.0, -524.0), "dig"], [Vector2(630.0, -282.0), "dig"], [Vector2(1048.0, -294.0), "dig"],
		[Vector2(158.0, -420.0), "driftwood"], [Vector2(420.0, -500.0), "driftwood"], [Vector2(912.0, -252.0), "driftwood"],
		[Vector2(172.0, -258.0), "rock"], [Vector2(294.0, -316.0), "shrub"], [Vector2(518.0, -528.0), "rock"],
		[Vector2(792.0, -532.0), "shrub"], [Vector2(842.0, -318.0), "post"], [Vector2(1092.0, -438.0), "rock"],
	],
	"site": [
		[Vector2(246.0, -534.0), "dig"], [Vector2(644.0, -272.0), "dig"], [Vector2(1056.0, -306.0), "dig"],
		[Vector2(162.0, -450.0), "tyre"], [Vector2(338.0, -524.0), "log"], [Vector2(876.0, -528.0), "tyre"],
		[Vector2(928.0, -246.0), "log"], [Vector2(1080.0, -448.0), "tyre"], [Vector2(178.0, -272.0), "post"],
		[Vector2(302.0, -324.0), "planter"], [Vector2(538.0, -532.0), "post"], [Vector2(816.0, -308.0), "post"],
	],
	"spook": [
		[Vector2(272.0, -462.0), "dig"], [Vector2(642.0, -432.0), "dig"], [Vector2(898.0, -222.0), "dig"],
		[Vector2(374.0, -472.0), "planter"], [Vector2(1012.0, -232.0), "planter"],
		[Vector2(248.0, -362.0), "post"], [Vector2(512.0, -452.0), "rock"], [Vector2(746.0, -442.0), "post"],
		[Vector2(1046.0, -484.0), "post"], [Vector2(304.0, -254.0), "shrub"], [Vector2(552.0, -232.0), "rock"],
		[Vector2(776.0, -224.0), "post"],
	],
	"scrap": [
		[Vector2(342.0, -528.0), "dig"], [Vector2(628.0, -284.0), "dig"], [Vector2(1040.0, -298.0), "dig"],
		[Vector2(164.0, -410.0), "tyre"], [Vector2(458.0, -532.0), "tyre"], [Vector2(868.0, -526.0), "log"],
		[Vector2(918.0, -244.0), "tyre"], [Vector2(1088.0, -452.0), "tyre"], [Vector2(176.0, -264.0), "rock"],
		[Vector2(296.0, -314.0), "post"], [Vector2(692.0, -528.0), "rock"], [Vector2(822.0, -312.0), "post"],
	],
	"guell": [
		[Vector2(234.0, -528.0), "dig"], [Vector2(652.0, -276.0), "dig"], [Vector2(1050.0, -310.0), "dig"],
		[Vector2(158.0, -448.0), "log"], [Vector2(420.0, -500.0), "rock"], [Vector2(896.0, -528.0), "log"],
		[Vector2(174.0, -278.0), "post"], [Vector2(306.0, -322.0), "shrub"], [Vector2(532.0, -530.0), "post"],
		[Vector2(782.0, -526.0), "shrub"], [Vector2(838.0, -306.0), "rock"], [Vector2(936.0, -248.0), "post"],
		[Vector2(1086.0, -432.0), "shrub"],
	],
	"neteja": [
		[Vector2(262.0, -468.0), "dig"], [Vector2(628.0, -434.0), "dig"], [Vector2(912.0, -216.0), "dig"],
		[Vector2(372.0, -466.0), "planter"], [Vector2(1008.0, -226.0), "planter"], [Vector2(242.0, -354.0), "planter"],
		[Vector2(502.0, -456.0), "post"], [Vector2(738.0, -446.0), "post"], [Vector2(1044.0, -480.0), "post"],
		[Vector2(306.0, -246.0), "shrub"], [Vector2(546.0, -226.0), "post"], [Vector2(764.0, -216.0), "shrub"],
	],
	"montjuic": [
		[Vector2(268.0, -460.0), "dig"], [Vector2(638.0, -438.0), "dig"], [Vector2(896.0, -220.0), "dig"],
		[Vector2(368.0, -474.0), "planter"], [Vector2(1014.0, -234.0), "planter"],
		[Vector2(244.0, -366.0), "rock"], [Vector2(508.0, -450.0), "post"], [Vector2(744.0, -440.0), "rock"],
		[Vector2(1048.0, -486.0), "post"], [Vector2(310.0, -250.0), "shrub"], [Vector2(550.0, -234.0), "post"],
		[Vector2(774.0, -220.0), "rock"],
	],
	"partit": [
		[Vector2(256.0, -464.0), "dig"], [Vector2(632.0, -428.0), "dig"], [Vector2(902.0, -212.0), "dig"],
		[Vector2(374.0, -468.0), "planter"], [Vector2(1004.0, -228.0), "planter"], [Vector2(250.0, -360.0), "planter"],
		[Vector2(496.0, -454.0), "post"], [Vector2(732.0, -444.0), "post"], [Vector2(1040.0, -476.0), "post"],
		[Vector2(302.0, -248.0), "post"], [Vector2(544.0, -228.0), "shrub"], [Vector2(770.0, -218.0), "post"],
	],
	"port": [
		[Vector2(264.0, -460.0), "dig"], [Vector2(620.0, -432.0), "dig"], [Vector2(890.0, -216.0), "dig"],
		[Vector2(366.0, -472.0), "planter"], [Vector2(1012.0, -232.0), "planter"],
		[Vector2(246.0, -356.0), "post"], [Vector2(504.0, -450.0), "post"], [Vector2(740.0, -440.0), "post"],
		[Vector2(1032.0, -472.0), "post"], [Vector2(296.0, -252.0), "post"], [Vector2(538.0, -232.0), "shrub"],
		[Vector2(764.0, -222.0), "post"],
	],
	"reial": [
		[Vector2(270.0, -455.0), "dig"], [Vector2(624.0, -436.0), "dig"], [Vector2(894.0, -214.0), "dig"],
		[Vector2(370.0, -470.0), "planter"], [Vector2(1016.0, -236.0), "planter"],
		[Vector2(250.0, -362.0), "post"], [Vector2(510.0, -452.0), "post"], [Vector2(746.0, -442.0), "post"],
		[Vector2(1036.0, -474.0), "post"], [Vector2(300.0, -250.0), "shrub"], [Vector2(542.0, -230.0), "post"],
		[Vector2(768.0, -220.0), "shrub"],
	],
	"vet": [
		[Vector2(276.0, -450.0), "dig"], [Vector2(630.0, -430.0), "dig"], [Vector2(888.0, -220.0), "dig"],
		[Vector2(376.0, -468.0), "planter"], [Vector2(1020.0, -240.0), "planter"],
		[Vector2(254.0, -358.0), "post"], [Vector2(516.0, -448.0), "post"], [Vector2(752.0, -438.0), "post"],
		[Vector2(1040.0, -470.0), "post"], [Vector2(304.0, -248.0), "post"], [Vector2(546.0, -234.0), "shrub"],
		[Vector2(772.0, -218.0), "post"],
	],
	"tibidabo": [
		[Vector2(282.0, -446.0), "dig"], [Vector2(636.0, -426.0), "dig"], [Vector2(882.0, -224.0), "dig"],
		[Vector2(382.0, -464.0), "planter"], [Vector2(1024.0, -244.0), "planter"],
		[Vector2(258.0, -354.0), "post"], [Vector2(522.0, -444.0), "post"], [Vector2(758.0, -434.0), "post"],
		[Vector2(1044.0, -466.0), "post"], [Vector2(308.0, -244.0), "shrub"], [Vector2(552.0, -238.0), "post"],
		[Vector2(776.0, -214.0), "shrub"],
	],
	# the cabin: bags to dig in the aisles, drinks trolleys to go round, roller
	# cases and heaps of blankets to sniff, all clear of the door's mat
	"aeroport": [
		[Vector2(250.0, -480.0), "dig"], [Vector2(1100.0, -250.0), "dig"], [Vector2(720.0, -486.0), "dig"],
		[Vector2(520.0, -300.0), "planter"], [Vector2(880.0, -470.0), "planter"], [Vector2(152.0, -204.0), "planter"],
		[Vector2(168.0, -490.0), "post"], [Vector2(540.0, -500.0), "post"], [Vector2(820.0, -222.0), "post"],
		[Vector2(308.0, -215.0), "post"], [Vector2(1100.0, -480.0), "post"],
		[Vector2(400.0, -476.0), "shrub"], [Vector2(980.0, -458.0), "shrub"], [Vector2(640.0, -300.0), "shrub"],
	],
	"montserrat": [
		[Vector2(244.0, -526.0), "dig"], [Vector2(638.0, -270.0), "dig"], [Vector2(1038.0, -312.0), "dig"],
		[Vector2(420.0, -500.0), "log"], [Vector2(892.0, -524.0), "log"],
		[Vector2(166.0, -432.0), "rock"], [Vector2(182.0, -274.0), "shrub"], [Vector2(314.0, -326.0), "rock"],
		[Vector2(538.0, -536.0), "shrub"], [Vector2(792.0, -522.0), "rock"], [Vector2(842.0, -308.0), "shrub"],
		[Vector2(942.0, -240.0), "post"], [Vector2(1082.0, -442.0), "rock"],
	],
	# the snowfield above the xalet: places to dig in the snow, a fallen log,
	# rocks under their caps of snow, a piste marker
	"molina": [
		[Vector2(226.0, -506.0), "dig"], [Vector2(610.0, -300.0), "dig"], [Vector2(1046.0, -330.0), "dig"],
		[Vector2(444.0, -524.0), "log"], [Vector2(870.0, -500.0), "log"],
		[Vector2(196.0, -350.0), "rock"], [Vector2(300.0, -300.0), "rock"], [Vector2(726.0, -520.0), "rock"],
		[Vector2(1090.0, -460.0), "rock"], [Vector2(950.0, -250.0), "post"],
	],
	# picnic lawn behind the last land: digs, a log, shrubs, a post
	"atraccions": [
		[Vector2(240.0, -480.0), "dig"], [Vector2(640.0, -280.0), "dig"], [Vector2(1020.0, -320.0), "dig"],
		[Vector2(380.0, -520.0), "log"], [Vector2(880.0, -500.0), "log"],
		[Vector2(180.0, -360.0), "shrub"], [Vector2(300.0, -280.0), "rock"], [Vector2(800.0, -520.0), "shrub"],
		[Vector2(1080.0, -440.0), "rock"], [Vector2(940.0, -240.0), "post"],
	],
}


# The three benches in the off-leash area, each moved in toward the middle
# until it is on dry ground and clear of what else stands there (one stood in
# the sea at the Camí de Ronda's cove, others in hedges and dune grass).
static func yard_benches(m: Node2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if m.lvl in ["aeroport", "beach"]:
		return out   # these lay out their own
	var r: Rect2 = m._freedom_rect()
	var x0 := maxf(r.position.x, m._dry_x0())
	# (a dog beach's east side is dune grass)
	var east: float = 130.0 if m.freedom_kind == "beach" else 70.0
	for at: Vector2 in [Vector2(x0 + 70.0, r.position.y + 60.0),
			Vector2(r.end.x - east, r.position.y + 120.0), Vector2(x0 + 90.0, r.end.y - 80.0)]:
		var in_x := signf(r.get_center().x - at.x)
		for i in range(16):
			var p := at + Vector2(in_x * 20.0 * float(i), 0.0)
			if _bench_fits(m, p):
				out.append(p)
				break
	return out


static func _bench_fits(m: Node2D, p: Vector2) -> bool:
	var seat := Rect2(p - Vector2(22.0, 5.0), Vector2(44.0, 12.0))
	for q: Vector2 in [seat.position, seat.end, Vector2(seat.position.x, seat.end.y), Vector2(seat.end.x, seat.position.y)]:
		if int(m.surface_at(q)) == Surfaces.S.WATER:
			return false
	for pp: Dictionary in m.park_props:
		if seat.grow(28.0).has_point(pp.pos):
			return false
	for t: Vector2 in m.trees:
		if seat.grow(26.0).has_point(t):
			return false
	for st: Variant in m.walk_stands():
		if seat.grow(12.0).intersects(st as Rect2 if st is Rect2 else Rect2(st.x - st.z, st.y - st.z, st.z * 2.0, st.z * 2.0)):
			return false
	return true


static func build_park_props(m: Node2D) -> void:
	m.park_props.clear()
	var spec: Array = FREEDOM_PROPS.get(m.lvl, FREEDOM_PROPS["park"])
	for item in spec:
		var off: Vector2 = item[0]
		var kind := String(item[1])
		var at := Vector2(off.x, m.GATE_Y + off.y)
		if m.agility != null:
			at = m.agility.push_out(at, 26.0)
		if kind in ["log", "driftwood"]:
			at = push_below_freedom_sign(m, at, 28.0)
		m.park_props.append({"pos": at, "kind": kind, "done": false, "prog": 0.0})
	# one water trough near the gate, because a romp is thirsty work - by the
	# shower on the beach, where the tap actually is
	var trough_at := trough_spot(m)
	if m.freedom_kind == "beach" or m.lvl == "beach":
		if m.freedom_kind == "beach":
			trough_at = Vector2(m.BEACH_SEA_R + 172.0, m.freedom_lo + 148.0)
		if m.lvl == "cremada":
			trough_at.x = 880.0   # clear of the parked float
	m.park_props.append({"pos": trough_at, "kind": "trough", "done": false, "prog": 0.0})


# where the words over the gate lie (main.build_signs: the name and OFF LEASH
# between the threshold and the bench), across the whole mouth
const GATE_SIGN_CROWN := 60.0
static func gate_sign_band(m: Node2D) -> Rect2:
	return Rect2(m.gate_l, m.GATE_Y - 136.0, m.gate_r - m.gate_l, 92.0)


# the water trough's place: beside the owner's bench, in line with it, so
# both stand clear of the words over the gate in front of them
static func trough_spot(m: Node2D) -> Vector2:
	return Vector2(m.gate_bench.x - 150.0, m.gate_bench.y - 8.0)


# the plaça's plane trees: along the top and down both sides, never in the
# middle
static func placa_trees(m: Node2D) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for tx: float in [200.0, 376.0, 552.0, 728.0, 1080.0]:
		out.append(Vector2(tx, m.GATE_Y - 560.0))
	for ty: float in [-300.0, -450.0]:
		out.append(Vector2(140.0, m.GATE_Y + ty))
		out.append(Vector2(1140.0, m.GATE_Y + ty))
	return out


# room in the plaça's paving for one more thing: clear of everything already
# placed there and of the plane trees' pits
static func placa_clear(m: Node2D, at: Vector2) -> bool:
	for pp: Dictionary in m.park_props:
		if at.distance_to(pp.pos) < 72.0:
			return false
	# the plane trees are planted after the props, so ask where they will be
	for t: Vector2 in placa_trees(m):
		if at.distance_to(t) < 66.0:
			return false
	# the trough goes in after them, by the bench, and the fountain is solid
	if at.distance_to(trough_spot(m)) < 64.0:
		return false
	return not placa_fountain(m).grow(34.0).has_point(at)


# Where a council would put a drain or patch a pothole: asphalt and laid
# paving. Not a park's gravel path, a forest trail, the scrapyard's dirt or
# El Mosaic's terraces, and on the seafront only the promenade, not the brick
# bike path beside it.
const WORKS_FREE := ["park", "barri", "trail", "scrap", "guell", "station", "aigues", "horta", "carmel", "superilla", "angels", "poble", "sitges"]
const BEACH_PROM_X := 560.0

# PASSEIG MARÍTIM's landmarks, on the walk itself so its stretches differ
# (#151): showers at the top of the sand, a volleyball court, a lifeguard
# tower, and a bar hut at the end of each chiringuito's terrace. The palms
# come in runs between them, seaward on the deck and landward on the cafe
# strip, rather than at one spacing all the way.
const BEACH_PALMS_SEA: Array[float] = [-260.0, -500.0, -760.0, -1620.0, -1790.0, -1960.0,
	-2380.0, -2620.0, -3290.0, -3570.0, -3700.0, -3840.0, -4560.0, -4800.0, -5060.0]
const BEACH_PALMS_LAND: Array[float] = [-330.0, -560.0, -900.0, -1150.0, -1380.0, -1860.0,
	-2120.0, -2700.0, -2960.0, -3120.0, -3680.0, -4300.0, -4700.0, -5140.0]
const BEACH_SHOWERS: Array[Vector2] = [Vector2(360.0, -1080.0), Vector2(360.0, -4290.0)]
const BEACH_COURT := Rect2(246.0, -2120.0, 120.0, 240.0)
const BEACH_TOWER := Vector2(300.0, -3050.0)
const BEACH_BARS: Array[Rect2] = [Rect2(1004.0, -1786.0, 176.0, 66.0), Rect2(1004.0, -3262.0, 176.0, 60.0)]
# El Pont del Petroli, Badalona's old oil pier: a wooden wedge of steps from
# the boardwalk's seaward edge, out across the sand, narrowing and climbing
# to the pier, which runs on out to sea. Both are planked and both are walkable.
# Where the wedge stands above the sand its sides are banked with rocks, and
# the pier's rails run down both edges past them; the sand lane ends at its
# rocky foot, as it does there. The bronze monkey sits on a stone block on
# the wedge's far edge, feet on the planks.
const BEACH_PIER_Y := -3420.0
const BEACH_PIER_HALF := 20.0                  # half the pier's width
const BEACH_PIER_FAR_X := -400.0               # its far end, out at sea, where the drawing stops
const BEACH_RAMP_BASE_X := 380.0               # its wide end, on the boardwalk's edge
const BEACH_RAMP_RAISED_X := 380.0             # past here it stands above the sand
const BEACH_RAMP_TIP_X := 290.0                # where the pier carries on
const BEACH_PIER_SAND_END := 230.0             # the sea starts about here
const BEACH_RAMP_BASE_HALF := 72.0
const BEACH_ROCK_R := 8.0
const BEACH_ROCK_STEP := 11.0
const BEACH_RAIL_W := 5.0
# the stone block the monkey sits on: along the wedge's south edge
const BEACH_MONKEY_AT_X := 334.0
const BEACH_MONKEY_INSET := 9.0
const BEACH_BLOCK_LEN := 60.0
const BEACH_BLOCK_W := 15.0


# half the wedge's width at x: the pier's at the tip, widening to the base
static func beach_ramp_half_at(x: float) -> float:
	var t := clampf((x - BEACH_RAMP_TIP_X) / (BEACH_RAMP_BASE_X - BEACH_RAMP_TIP_X), 0.0, 1.0)
	return lerpf(BEACH_PIER_HALF, BEACH_RAMP_BASE_HALF, t)


# on the planks: the wedge or the pier
static func beach_on_pier(p: Vector2) -> bool:
	var dy := absf(p.y - BEACH_PIER_Y)
	if p.x >= BEACH_RAMP_TIP_X and p.x <= BEACH_RAMP_BASE_X:
		return dy <= beach_ramp_half_at(p.x)
	return p.x < BEACH_RAMP_TIP_X and dy <= BEACH_PIER_HALF


# along the wedge's south edge, base to tip, and the way in from it
static func beach_ramp_edge_dir() -> Vector2:
	return Vector2(BEACH_RAMP_BASE_X - BEACH_RAMP_TIP_X, BEACH_RAMP_BASE_HALF - BEACH_PIER_HALF).normalized()


static func beach_ramp_inward() -> Vector2:
	var e := beach_ramp_edge_dir()
	return Vector2(e.y, -e.x)


# where the monkey sits, and which way he faces: in, across the planks
static func beach_monkey() -> Vector2:
	var x := BEACH_MONKEY_AT_X
	return Vector2(x, BEACH_PIER_Y + beach_ramp_half_at(x)) + beach_ramp_inward() * BEACH_MONKEY_INSET


# his block as three round stones, solid, the leash going round
static func beach_block_stones() -> Array[Vector2]:
	var c := beach_monkey()
	var e := beach_ramp_edge_dir()
	var half := BEACH_BLOCK_LEN * 0.5 - BEACH_BLOCK_W * 0.5
	return [c - e * half, c, c + e * half]


# the rocks banked along the raised sides: just outside each slanted edge,
# then either side of the pier over the sand to the water's edge
static func beach_pier_rocks() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x := BEACH_RAMP_RAISED_X
	while x >= BEACH_RAMP_TIP_X:
		var hh := beach_ramp_half_at(x) + BEACH_ROCK_R - 1.0
		out.append(Vector2(x, BEACH_PIER_Y - hh))
		out.append(Vector2(x, BEACH_PIER_Y + hh))
		x -= BEACH_ROCK_STEP
	x = BEACH_RAMP_TIP_X - BEACH_ROCK_STEP
	while x >= BEACH_PIER_SAND_END:
		for side: float in [-1.0, 1.0]:
			out.append(Vector2(x, BEACH_PIER_Y + side * (BEACH_PIER_HALF + BEACH_RAIL_W + BEACH_ROCK_R - 2.0)))
		x -= BEACH_ROCK_STEP
	return out


# the pier's rails, from the wedge's tip to its far end, and the rail across that
static func beach_pier_rails() -> Array[Rect2]:
	var w := BEACH_RAMP_TIP_X - BEACH_PIER_FAR_X
	return [Rect2(BEACH_PIER_FAR_X, BEACH_PIER_Y - BEACH_PIER_HALF - BEACH_RAIL_W, w, BEACH_RAIL_W),
		Rect2(BEACH_PIER_FAR_X, BEACH_PIER_Y + BEACH_PIER_HALF, w, BEACH_RAIL_W),
		Rect2(BEACH_PIER_FAR_X - BEACH_RAIL_W, BEACH_PIER_Y - BEACH_PIER_HALF - BEACH_RAIL_W, BEACH_RAIL_W, (BEACH_PIER_HALF + BEACH_RAIL_W) * 2.0)]


# the net runs across the court's middle, its posts just outside the lines
static func beach_net_posts() -> Array[Vector2]:
	var cy := BEACH_COURT.get_center().y
	return [Vector2(BEACH_COURT.position.x - 10.0, cy), Vector2(BEACH_COURT.end.x + 10.0, cy)]


# the sand a towel keeps off: the court, the tower's footprint, the showers
static func beach_sand_keepouts() -> Array[Rect2]:
	var out: Array[Rect2] = [BEACH_COURT.grow(16.0), Rect2(BEACH_TOWER - Vector2(40.0, 40.0), Vector2(80.0, 90.0)),
		Rect2(150.0, BEACH_PIER_Y - BEACH_RAMP_BASE_HALF - 30.0, 240.0, BEACH_RAMP_BASE_HALF * 2.0 + 60.0)]
	for sp: Vector2 in BEACH_SHOWERS:
		out.append(Rect2(sp - Vector2(36.0, 36.0), Vector2(72.0, 72.0)))
	return out


static func works_ground_at(m: Node2D, p: Vector2) -> bool:
	if m.lvl in WORKS_FREE or m.tutorial_mode:
		return false
	if (m.lvl == "beach" or m.lvl == "llevant") and p.x < BEACH_PROM_X:
		return false
	return true


# a grate or a repair has no business under a cafe table or chair
static func _under_terrace(m: Node2D, p: Vector2) -> bool:
	for arr in [m.tables, m.chairs, m.parasols]:
		for v: Vector2 in arr:
			if v.distance_to(p) < 48.0:
				return true
	return false


static func build_ground_detail(m: Node2D) -> void:
	# a light dusting of wear over the whole walk: hairline cracks, grit,
	# litter, damp stains. Cheap to draw (culled, and the world redraws at
	# 30fps) but it is what stops a paved corridor looking like a colour
	# swatch. Local rng: the global sequence stays byte-identical.
	var r := RandomNumberGenerator.new()
	r.seed = 0x1CEB00DA  # fixed, so a walk wears the same way every visit
	m.ground_detail.clear()
	# stop at the gate: past it the off-leash space draws its own ground, and
	# pavement grit scattered over open water is not wear, it is a bug
	var y = m.START_Y + 200.0
	while y > m.GATE_Y + 20.0:
		y -= r.randf_range(55.0, 130.0)
		var kind := r.randi() % 4
		var x := r.randf_range(m.sw_l + 12.0, m.sw_r - 12.0)
		# now and then a drain grate or an old repair, chosen by position in
		# the list so the RNG sequence (and every other detail) is unchanged.
		# Only in made ground (works_ground_at), and never under the signs at
		# either end, where a grey box beside the walk's name read as a bug.
		var works_ok: bool = works_ground_at(m, Vector2(x, y)) \
			and y < m.START_Y - 420.0 and y > m.GATE_Y + 260.0 \
			and not _under_terrace(m, Vector2(x, y))
		if works_ok and m.ground_detail.size() % 11 == 7:
			kind = 4
		elif works_ok and m.ground_detail.size() % 17 == 3:
			kind = 5
		m.ground_detail.append({
			"pos": Vector2(x, y),
			"kind": kind,
			"rot": r.randf_range(0.0, TAU),
			"len": r.randf_range(14.0, 46.0),
			"sz": r.randf_range(1.4, 3.4),
		})


# [id, Rect2] for every solid rect build_walls makes that is not a stall, a van
# or an El Mercat block (those have blockers of their own): the beach bars, the
# train, the bronze dog, the salamander, the dumpsters, the roaster and the stage.
# Keep in step with the add_rect_body calls in build_walls; the test
# test_npc_clear_of_solids checks every solid rect has a blocker.
static func level_solid_rects(m: Node2D) -> Array:
	var out: Array = []
	match String(m.lvl):
		"beach":
			for i in range(BEACH_BARS.size()):
				out.append(["beach_bar_%d" % i, BEACH_BARS[i]])
			var rails := beach_pier_rails()
			for i in range(rails.size()):
				out.append(["beach_pier_rail_%d" % i, rails[i]])
			out.append(["surf_club", Walks.of("beach").SURF_CLUB_RECT])
			out.append(["gym", Walks.of("beach").GYM_RECT])
			out.append(["restaurant", Walks.of("beach").RESTAURANT_HALL])
			out.append(["hotel_onada", Walks.of("beach").HOTEL_RECT])
			out.append(["badalona_sign", Walks.of("beach").HOTEL_SIGN_RECT])
		"llevant":
			out.append(["pergola", Walks.of("llevant").PERGOLA_RECT])
			out.append(["dog_shower", Walks.of("llevant").DOG_SHOWER_RECT])
			for i in range(Walks.of("llevant").GROIN_YS.size()):
				out.append(["groin_%d" % i, Rect2(-140.0, Walks.of("llevant").GROIN_YS[i] - 18.0, 420.0, 36.0)])
		"street":
			out.append(["drac_pavilion", Walks.of("oldtown").drac_pavilion(m)])
		"station":
			out.append(["estacio_train", ESTACIO_TRAIN])
			out.append(["estacio_cafe", ESTACIO_CAFE_RECT])
		"oldtown":
			out.append(["gotic_castellers", Walks.part("res://systems/gotic_castellers.gd").COLLISION_RECT])
		"park":
			out.append(["park_statue", Rect2(PARK_STATUE - STATUE_BODY * 0.5, STATUE_BODY)])
		"guell":
			out.append(["mosaic_salamander",
				Rect2(MOSAIC_SALAMANDER - MOSAIC_SALAMANDER_SIZE * 0.5, MOSAIC_SALAMANDER_SIZE)])
		"neteja":
			var ds: Array[Vector2] = neteja_dumpsters(m)
			for i in range(ds.size()):
				out.append(["neteja_dumpster_%d" % i, Rect2(ds[i] - NETEJA_DUMPSTER * 0.5, NETEJA_DUMPSTER)])
		"rain":
			out.append(["diluvi_terrace", diluvi_terrace(m)])
		"scrap":
			out.append(["ferralla_yard_wreck", Walks.of("scrap").yard_wreck(m._freedom_rect())])
		"spook":
			out.append(["cast_roaster", Rect2(CAST_ROASTER_AT - CAST_ROASTER * 0.5, CAST_ROASTER)])
			out.append(["cast_stage", castanyada_stage(m)])
		"partit":
			var ps: Array[Rect2] = Walks.of("partit").solids(m)
			for i in range(ps.size()):
				out.append(["partit_%d" % i, ps[i]])
		"horta":
			var ps_horta: Array[Rect2] = Walks.of("horta").solids(m)
			for i in range(ps_horta.size()):
				out.append(["horta_%d" % i, ps_horta[i]])
		"carmel":
			var ps_carmel: Array[Rect2] = Walks.of("carmel").solids(m)
			for i in range(ps_carmel.size()):
				out.append(["carmel_bunker_%d" % i, ps_carmel[i]])
		"montjuic":
			var huts: Array[Rect2] = CableCar.solids(m)
			for i in range(huts.size()):
				out.append(["cable_hut_%d" % i, huts[i]])
		"metro":
			var ps_metro: Array[Rect2] = Walks.of("metro").solids(m)
			for i in range(ps_metro.size()):
				out.append(["metro_solid_%d" % i, ps_metro[i]])
		"diagonal":
			var ps_diagonal: Array[Rect2] = Walks.of("diagonal").solids(m)
			for i in range(ps_diagonal.size()):
				out.append(["diagonal_solid_%d" % i, ps_diagonal[i]])
		"blai":
			var ps_blai: Array[Rect2] = Walks.of("blai").solids(m)
			for i in range(ps_blai.size()):
				out.append(["blai_delivery_%d" % i, ps_blai[i]])
		"santpau":
			var ps_santpau: Array[Rect2] = Walks.of("santpau").solids(m)
			for i in range(ps_santpau.size()):
				out.append(["santpau_pavilion_%d" % i, ps_santpau[i]])
		"tarragona":
			var ps_tar: Array[Rect2] = Walks.of("tarragona").solids(m)
			for i in range(ps_tar.size()):
				out.append(["tarragona_solid_%d" % i, ps_tar[i]])
		"ronda":
			var ps_ronda: Array[Rect2] = Walks.of("ronda").solids(m)
			for i in range(ps_ronda.size()):
				out.append(["ronda_solid_%d" % i, ps_ronda[i]])
		"encants":
			var ps_encants: Array[Rect2] = Walks.of("encants").solids(m)
			for i in range(ps_encants.size()):
				out.append(["encants_solid_%d" % i, ps_encants[i]])
		"vic":
			var ps_vic: Array[Rect2] = Walks.of("vic").solids(m)
			for i in range(ps_vic.size()):
				out.append(["vic_solid_%d" % i, ps_vic[i]])
		"girona":
			var ps_girona: Array[Rect2] = Walks.of("girona").solids(m)
			for i in range(ps_girona.size()):
				out.append(["girona_solid_%d" % i, ps_girona[i]])
		"poblenou":
			var ps_poblenou: Array[Rect2] = Walks.of("poblenou").solids(m)
			for i in range(ps_poblenou.size()):
				out.append(["poblenou_solid_%d" % i, ps_poblenou[i]])
		"xemeneies":
			var ps_xem: Array[Rect2] = Walks.of("xemeneies").solids(m)
			for i in range(ps_xem.size()):
				out.append(["xemeneies_solid_%d" % i, ps_xem[i]])
		"llucia":
			var ps_llucia: Array[Rect2] = Walks.of("llucia").solids(m)
			for i in range(ps_llucia.size()):
				out.append(["llucia_solid_%d" % i, ps_llucia[i]])
		"santacoloma":
			var ps_sc: Array[Rect2] = Walks.of("santacoloma").solids(m)
			for i in range(ps_sc.size()):
				out.append(["santacoloma_solid_%d" % i, ps_sc[i]])
		"sarria":
			var ps_sarria: Array[Rect2] = Walks.of("sarria").solids(m)
			for i in range(ps_sarria.size()):
				out.append(["sarria_%d" % i, ps_sarria[i]])
		"eixample":
			var ps_eixample: Array[Rect2] = Walks.of("eixample").solids(m)
			for i in range(ps_eixample.size()):
				out.append(["eixample_island_%d" % i, ps_eixample[i]])
		"superilla":
			var ps_superilla: Array[Rect2] = Walks.of("superilla").solids(m)
			for i in range(ps_superilla.size()):
				out.append(["superilla_solid_%d" % i, ps_superilla[i]])
		"forum":
			var ps_forum: Array[Rect2] = Walks.of("forum").solids(m)
			for i in range(ps_forum.size()):
				out.append(["forum_solid_%d" % i, ps_forum[i]])
		"espanya":
			var ps_espanya: Array[Rect2] = Walks.of("espanya").solids(m)
			for i in range(ps_espanya.size()):
				out.append(["espanya_solid_%d" % i, ps_espanya[i]])
		"angels":
			var ps_angels: Array[Rect2] = Walks.of("angels").solids(m)
			for i in range(ps_angels.size()):
				out.append(["angels_solid_%d" % i, ps_angels[i]])
		"poble":
			var ps_poble: Array[Rect2] = Walks.of("poble").solids(m)
			for i in range(ps_poble.size()):
				out.append(["poble_solid_%d" % i, ps_poble[i]])
		"sitges":
			var ps_sitges: Array[Rect2] = Walks.of("sitges").solids(m)
			for i in range(ps_sitges.size()):
				out.append(["sitges_solid_%d" % i, ps_sitges[i]])
		"cremada":
			var ps_crem: Array[Rect2] = Walks.of("cremada").solids(m)
			for i in range(ps_crem.size()):
				out.append(["cremada_solid_%d" % i, ps_crem[i]])
		"aeroport":
			var ps_aero: Array[Rect2] = Walks.of("aeroport").solids(m)
			for i in range(ps_aero.size()):
				out.append(["aeroport_solid_%d" % i, ps_aero[i]])
		"montserrat":
			var ps_mont: Array[Rect2] = Walks.of("montserrat").solids(m)
			for i in range(ps_mont.size()):
				out.append(["montserrat_solid_%d" % i, ps_mont[i]])
		"molina":
			var ps_mol: Array[Rect2] = Walks.of("molina").solids(m)
			for i in range(ps_mol.size()):
				out.append(["molina_solid_%d" % i, ps_mol[i]])
		"atraccions":
			var ps_at: Array[Rect2] = Walks.of("atraccions").solids(m)
			for i in range(ps_at.size()):
				out.append(["atraccions_solid_%d" % i, ps_at[i]])
		"ciutadella":
			var ps_ciut: Array[Rect2] = Walks.of("ciutadella").solids(m)
			for i in range(ps_ciut.size()):
				out.append(["ciutadella_solid_%d" % i, ps_ciut[i]])
		"raval":
			var ps_raval: Array[Rect2] = Walks.of("raval").solids(m)
			for i in range(ps_raval.size()):
				out.append(["raval_%d" % i, ps_raval[i]])
		"boars":
			var ps_boars: Array[Rect2] = Walks.of("boars").solids(m)
			for i in range(ps_boars.size()):
				out.append(["boars_%d" % i, ps_boars[i]])
		"gracia":
			var ps_gracia: Array[Rect2] = Walks.of("gracia").solids(m)
			for i in range(ps_gracia.size()):
				out.append(["gracia_%d" % i, ps_gracia[i]])
		"port":
			var ps_port: Array[Rect2] = Walks.of("port").solids(m)
			for i in range(ps_port.size()):
				out.append(["port_%d" % i, ps_port[i]])
		"besos":
			out.append(["besos_channel", besos_deep_rect(m)])
		"barri":
			var ps_barri: Array[Rect2] = Walks.of("barri").solids(m)
			for i in range(ps_barri.size()):
				out.append(["barri_railing_%d" % i, ps_barri[i]])
		"reial":
			var ps_reial: Array[Rect2] = Walks.of("reial").solids(m)
			for i in range(ps_reial.size()):
				out.append(["reial_solid_%d" % i, ps_reial[i]])
		"vet":
			var ps_vet: Array[Rect2] = Walks.of("vet").solids(m)
			for i in range(ps_vet.size()):
				out.append(["vet_solid_%d" % i, ps_vet[i]])
	var st: Array = m.walk_stands()
	for i in range(st.size()):
		var r: Rect2 = st[i] if st[i] is Rect2 else Rect2(st[i].x - st[i].z, st[i].y - st[i].z, st[i].z * 2.0, st[i].z * 2.0)
		out.append(["stand_%d" % i, r])
	return out


static func build_bypasser_blockers(m: Node2D) -> void:
	m.bypasser_blockers.clear()
	for i in range(m.body_pole_count):
		m.bypasser_blockers.append({
			"id": "pole_%d" % i,
			"center": m.poles[i],
			"radius": m.POLE_RADIUS,
		})
	for i in range(m.hydrants.size()):
		m.bypasser_blockers.append({
			"id": "hydrant_%d" % i,
			"center": m.hydrants[i].pos,
			"radius": m.HYDRANT_RADIUS,
		})
	for i in range(m.fountains.size() if stands_a_fountain(m) else 0):
		m.bypasser_blockers.append({
			"id": "fountain_%d" % i,
			"center": m.fountains[i],
			"radius": fountain_radius(m),
		})
	if m.lvl == "oldtown":
		# the delivery vans' runs through the alley's bollards
		for i in range(Walks.part("res://systems/pilones_retractils.gd").GATE_YS.size()):
			m.bypasser_blockers.append({"id": "gate_van_%d" % i, "rect": Walks.part("res://systems/pilones_retractils.gd").lane(m, i)})
	for i in range(m.performers.size()):
		m.bypasser_blockers.append({
			"id": "performer_%d" % i,
			"center": m.performers[i],
			"radius": m.PERFORMER_RADIUS,
		})
	for i in range(m.statues.size()):
		m.bypasser_blockers.append({
			"id": "statue_%d" % i,
			"center": m.statues[i],
			"radius": m.PERFORMER_RADIUS + 4.0,
		})
	for i in range(m.benches.size()):
		m.bypasser_blockers.append({
			"id": "bench_%d" % i,
			"rect": Rect2(m.benches[i] - m.BENCH_BODY_SIZE * 0.5, m.BENCH_BODY_SIZE),
		})
	for i in range(m.vans.size()):
		m.bypasser_blockers.append({
			"id": "van_%d" % i,
			"rect": Rect2(m.vans[i] - m.VAN_BODY_SIZE * 0.5, m.VAN_BODY_SIZE),
		})
	if m.furgoneta.x < INF:
		m.bypasser_blockers.append({
			"id": "furgoneta",
			"rect": Rect2(m.furgoneta - m.VAN_BODY_SIZE * 0.5, m.VAN_BODY_SIZE),
		})
	for i in range(m.stalls.size()):
		m.bypasser_blockers.append({
			"id": "stall_%d" % i,
			"rect": Rect2(m.stalls[i] - m.STALL_BODY_SIZE * 0.5, m.STALL_BODY_SIZE),
		})
	for i in range(m.manholes.size()):
		m.bypasser_blockers.append({
			"id": "manhole_%d" % i,
			"center": m.manholes[i],
			"radius": m.MANHOLE_RADIUS,
		})
	if m.lvl == "market":
		# the stall blocks down the middle of the hall: solid, so walkers
		# and riders go round them like round anything else
		for i in range(MERCAT_BLOCKS.size()):
			m.bypasser_blockers.append({"id": "mercat_block_%d" % i, "rect": MERCAT_BLOCKS[i]})
		var ms: Array[Rect2] = Walks.of("market").solids(m)
		for i in range(ms.size()):
			m.bypasser_blockers.append({"id": "mercat_%d" % i, "rect": ms[i]})
	for i in range(m.cellars.size()):
		m.bypasser_blockers.append({
			"id": "cellar_%d" % i,
			"rect": m.cellars[i],
		})
	# the walks' other solid bodies (add_rect_body in build_walls), so every
	# solid rect a walker could meet is also one their route steers round
	for sr: Array in level_solid_rects(m):
		m.bypasser_blockers.append({"id": String(sr[0]), "rect": Rect2(sr[1])})
	if m.lvl == "carmel":
		# the battery's gun pits
		for i in range(Walks.of("carmel").cannons().size()):
			var pit: Vector3 = Walks.of("carmel").cannons()[i]
			m.bypasser_blockers.append({"id": "gun_pit_%d" % i, "center": Vector2(pit.x, pit.y), "radius": pit.z})
	var rails := balustrade_rects(m)
	for i in range(rails.size()):
		m.bypasser_blockers.append({"id": "balustrade_%d" % i, "rect": rails[i]})
	if m.pond.size.x > 0.0 and m.pond.size.y > 0.0:
		m.bypasser_blockers.append({
			"id": "pond_0",
			"rect": m.pond,
			"forced_side": "right",
		})


# Trees and authored wrap_rects() furniture are built inside build_entities(),
# after build_bypasser_blockers() (and the challenger prop in _spawn_challenger()).
# Append them here so routes, junk placement and chase threats see every solid
# the leash and bodies meet; small furniture is light (bonked) and big furniture
# or trees are heavy. Safe to call more than once.
static func append_entity_blockers(m: Node2D) -> void:
	var existing: Array[Rect2] = []
	var has_trees := false
	var prop_i := 0
	var furn_i := 0
	for bl: Dictionary in m.bypasser_blockers:
		var bid := String(bl.get("id", ""))
		if bid.begins_with("tree_"):
			has_trees = true
		elif bid.begins_with("prop_"):
			prop_i += 1
		elif bid.begins_with("furniture_"):
			furn_i += 1
		if bl.has("rect"):
			existing.append(bl["rect"])
		else:
			var c: Vector2 = bl["center"]
			var rr: float = float(bl["radius"])
			existing.append(Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0))
	if not has_trees:
		for i in range(m.trees.size()):
			var tp: Vector2 = m.trees[i]
			m.bypasser_blockers.append({
				"id": "tree_%d" % i,
				"center": tp,
				"radius": m.TREE_RADIUS,
				"entity": true,
			})
			existing.append(Rect2(tp - Vector2(m.TREE_RADIUS, m.TREE_RADIUS), Vector2(m.TREE_RADIUS, m.TREE_RADIUS) * 2.0))
	for r: Rect2 in m.rope_rects:
		if r.size.x <= 0.0 or r.size.y <= 0.0 or r.size.x >= 700.0 or r.size.y >= 500.0:
			continue
		var covered := false
		for er: Rect2 in existing:
			if er.grow(6.0).encloses(r):
				covered = true
				break
		if covered:
			continue
		var is_light := maxf(r.size.x, r.size.y) <= 64.0 and r.size.x * r.size.y <= 2400.0
		if is_light:
			m.bypasser_blockers.append({"id": "prop_%d" % prop_i, "rect": r, "entity": true})
			prop_i += 1
		else:
			m.bypasser_blockers.append({"id": "furniture_%d" % furn_i, "rect": r, "entity": true})
			furn_i += 1
		existing.append(r)


# The stretches, as (top, bottom) in y, between lo and hi where the building
# line on this side stays at or inside sw_l/sw_r: where the straight wall can
# stand without standing on the path. Sampled every STRAIGHT_STEP px.
const STRAIGHT_STEP := 20.0


static func straight_runs(m: Node2D, side: float, lo: float, hi: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if m.edge_nodes.is_empty():
		out.append(Vector2(lo, hi))
		return out
	var run_top := INF
	var y := lo
	while y <= hi:
		# the building line, not the paving: a step's front yard is walkable too
		var e: Vector2 = m.building_line(y)
		var inside: bool = (e.x >= m.sw_l - 0.5) if side < 0.0 else (e.y <= m.sw_r + 0.5)
		if inside and run_top == INF:
			run_top = y
		elif not inside and run_top != INF:
			out.append(Vector2(run_top, y - STRAIGHT_STEP))
			run_top = INF
		y += STRAIGHT_STEP
	if run_top != INF:
		out.append(Vector2(run_top, hi))
	# a run too short to matter would only be a post in the yard
	return out.filter(func(r: Vector2) -> bool: return r.y - r.x >= 40.0)


# what the camera shows across the walk at 16:9 or narrower (1280 / CAM_ZOOM
# about x = 640); wider screens show more
const VIEW_L := 140.0
const VIEW_R := 1140.0


const GATE_FUNNEL := 60.0


# closes a side wall's end to the off-leash fence either side of the gate
static func _gate_funnel(body: StaticBody2D, l0: Vector2, r0: Vector2, l1: Vector2, r1: Vector2, right := true) -> void:
	# straight on for most of the way, and in over the last stretch
	var lm := Vector2(l0.x, l1.y + GATE_FUNNEL)
	var rm := Vector2(r0.x, r1.y + GATE_FUNNEL)
	for pair: Array in ([[l0, lm], [lm, l1], [r0, rm], [rm, r1]] if right else [[l0, lm], [lm, l1]]):
		var seg := SegmentShape2D.new()
		seg.a = pair[0]
		seg.b = pair[1]
		var cs := CollisionShape2D.new()
		cs.shape = seg
		body.add_child(cs)


static func build_walls(m: Node2D) -> void:
	var walls := StaticBody2D.new()
	walls.collision_layer = 1
	var mid_y: float = (m.START_Y + m.GATE_Y) / 2.0
	var span := absf(m.START_Y - m.GATE_Y) + 1600.0
	# the walls sit at the LEVEL edges, not the path edges: the dog is
	# free to roam grass, sand and shoulders; the human stays on the walk
	# by inclination, not by invisible fences
	# On the beach the west wall moves out into the water, so she can actually
	# get in the sea - the whole point of walking a dog along the seafront.
	# Everywhere else it stays at the level edge.
	# The side walls' inner faces are the view's edges (VIEW_L, VIEW_R): the
	# camera does not follow her sideways on the walk, and at the level edge
	# she could run wholly off screen (Santtu, the First Walk, 2026-12-15).
	var seaside: bool = m.lvl == "beach" or m.lvl == "llevant" or m.lvl == "sitges"
	var west_x: float = m.FREEDOM_WALL_W if seaside else VIEW_L - 50.0
	# In the off-leash space the camera does follow her, out to its fences: the
	# walls stand on those. At the view's edges they stopped her 70 px short of
	# one fence and 40 of the other, on open grass.
	var yard: Rect2 = m._freedom_rect()
	var yard_top := mid_y - span * 0.5
	var walk_h := mid_y + span * 0.5 - yard.end.y
	var yard_h := yard.end.y - yard_top
	var defs := [
		[Vector2(west_x, yard.end.y + walk_h * 0.5), Vector2(100, walk_h)],
		[Vector2(VIEW_R + 50.0, yard.end.y + walk_h * 0.5), Vector2(100, walk_h)],
		[Vector2(west_x if seaside else yard.position.x - 50.0, yard_top + yard_h * 0.5), Vector2(100, yard_h)],
		[Vector2(yard.end.x + 50.0, yard_top + yard_h * 0.5), Vector2(100, yard_h)],
		[Vector2(640, m.START_Y + 160.0), Vector2(1400, 100)],
		# its near face on the far fence's own line: 30 px behind it she walked
		# out over the fence and onto the board
		# (and as wide as the sea wall stands out, or she swims round its end)
		[Vector2((west_x + 1340.0) * 0.5 if seaside else 640.0, m.freedom_lo - 50.0), Vector2(1340.0 - west_x if seaside else 1400.0, 100)],
	]
	if seaside:
		# the sea wall stands out in the bay for the off-leash space, where the
		# camera follows her; along the walk below the breakwater, the view's
		# edge, which still leaves her the sea band to swim in
		var top: float = m.GATE_Y - 30.0
		var bottom: float = m.START_Y + 210.0
		defs.append([Vector2(VIEW_L - 50.0, (top + bottom) * 0.5), Vector2(100, bottom - top)])
	for d in defs:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = d[1]
		cs.shape = sh
		cs.position = d[0]
		walls.add_child(cs)
	# the off-leash space's bottom fence (and, on the beach, the breakwater
	# across the water): solid either side of the gate mouth
	var fy: float = m.GATE_Y - 30.0
	for seg: Array in [[Vector2(west_x, fy), Vector2(m.gate_l - 20.0, fy)], [Vector2(m.gate_r + 20.0, fy), Vector2(1240.0, fy)]]:
		var ss := SegmentShape2D.new()
		ss.a = seg[0]
		ss.b = seg[1]
		var fcs := CollisionShape2D.new()
		fcs.shape = ss
		walls.add_child(fcs)
	m.add_child(walls)
	# the chiringuitos' bar huts are buildings, not decals
	if m.lvl == "beach":
		for r: Rect2 in beach_pier_rails():
			add_rect_body(m, r.get_center(), r.size)
		for rk: Vector2 in beach_pier_rocks():
			add_circle_body(m, rk, BEACH_ROCK_R)
		for st: Vector2 in beach_block_stones():
			add_circle_body(m, st, BEACH_BLOCK_W * 0.5)
		for br: Rect2 in BEACH_BARS:
			add_rect_body(m, br.get_center(), br.size)
		add_rect_body(m, Walks.of("beach").SURF_CLUB_RECT.get_center(), Walks.of("beach").SURF_CLUB_RECT.size)
		add_rect_body(m, Walks.of("beach").GYM_RECT.get_center(), Walks.of("beach").GYM_RECT.size)
		add_rect_body(m, Walks.of("beach").RESTAURANT_HALL.get_center(), Walks.of("beach").RESTAURANT_HALL.size)
		add_rect_body(m, Walks.of("beach").HOTEL_RECT.get_center(), Walks.of("beach").HOTEL_RECT.size)
		add_rect_body(m, Walks.of("beach").HOTEL_SIGN_RECT.get_center(), Walks.of("beach").HOTEL_SIGN_RECT.size)
	# the groins out into the surf, the solar pergola and the dog shower
	if m.lvl == "llevant":
		for sr: Array in level_solid_rects(m):
			var r: Rect2 = sr[1]
			add_rect_body(m, r.get_center(), r.size)
	# THE BUILDING LINE is solid (#65): she used to be able to walk out onto
	# the roofs, because the only walls were at the level edges. Segments
	# follow the path where it bends, with gaps where a road crosses, so a
	# side street still leads somewhere.
	if m.built:
		var line := StaticBody2D.new()
		line.collision_layer = 1
		# stops short of the gate, so the gate mouth is exactly as it was: the
		# off-leash area beyond it is wider than the walk, and a wall end right
		# at the gate line caught a dog coming back through it
		var top := float(m.GATE_Y) + 120.0
		var y := float(m.START_Y) + 200.0
		while y > top:
			var y2 := maxf(y - 100.0, top)
			var crossing := false
			for ly: float in m.lane_ys:
				# (El Diluvi has no straight wall behind this one to close it)
				if absf((y + y2) * 0.5 - ly) < float(m.LANE_HALF) + 50.0 and m.lvl != "rain":
					crossing = true
			if not crossing:
				# the building line, stepped where the street bends (main.building_line):
				# the wall runs along each step and across between them
				var fa: Vector2 = m.building_line(y)
				var fb: Vector2 = m.building_line(y2 + 0.01)
				var pairs: Array = [[Vector2(fa.x - 6.0, y), Vector2(fb.x - 6.0, y2)], [Vector2(fa.y + 6.0, y), Vector2(fb.y + 6.0, y2)]]
				if m._stepped_line():
					pairs = []
					var ya := y
					while ya > y2 + 0.5:
						var yb := maxf(y2, (ceilf(ya / m.EDGE_MOD) - 1.0) * m.EDGE_MOD)
						var bl: Vector2 = m.building_line(ya - 0.01)
						pairs.append([Vector2(bl.x - 6.0, ya), Vector2(bl.x - 6.0, yb)])
						pairs.append([Vector2(bl.y + 6.0, ya), Vector2(bl.y + 6.0, yb)])
						# a step can fall on the end of a piece as well as inside it:
						# left out there, it was a way out onto the roofs
						if yb > top + 0.5 and absf(yb - roundf(yb / m.EDGE_MOD) * m.EDGE_MOD) < 0.5:
							# across the step, set out into the yard from the end of
							# whichever building stands further forward
							var nb: Vector2 = m.building_line(yb - 0.01)
							var ly: float = yb - 10.0 if bl.x > nb.x else yb + 10.0
							var ry: float = yb - 10.0 if bl.y < nb.y else yb + 10.0
							pairs.append([Vector2(bl.x - 6.0, ly), Vector2(nb.x - 6.0, ly)])
							pairs.append([Vector2(bl.y + 6.0, ry), Vector2(nb.y + 6.0, ry)])
						ya = yb
				for pair in pairs:
					# the river side is grass and water, not a roof
					if m.lvl == "besos" and pair[0].x > m.walk_cx:
						continue
					var seg := SegmentShape2D.new()
					seg.a = pair[0]
					seg.b = pair[1]
					var cs := CollisionShape2D.new()
					cs.shape = seg
					line.add_child(cs)
			y = y2
		# then in to the gate's own fence. The front used to stop here, 150 px
		# short, and she could step round its end and walk the roofs behind it
		# all the way back to the start. Slanted, so there is no wall end in
		# the gate mouth to catch a dog coming back through it.
		var bt: Vector2 = m.building_line(top + 0.01)
		_gate_funnel(line, Vector2(bt.x - 6.0, top), Vector2(bt.y + 6.0, top), Vector2(m.gate_l - 20.0, fy), Vector2(m.gate_r + 20.0, fy),
			m.lvl != "besos")
		m.add_child(line)
	# EL BOSC'S WOOD LINE: the same kind of segments, TRAIL_WOOD_OUT out from
	# the trail's edge on both sides, so the forest is a place with an inside
	# rather than a lawn with a path across it
	if m.lvl == "trail":
		var wood := StaticBody2D.new()
		wood.collision_layer = 1
		var wtop := float(m.GATE_Y) + 120.0
		var wy := float(m.START_Y) + 200.0
		while wy > wtop:
			var wy2 := maxf(wy - 100.0, wtop)
			var ea: Vector2 = m.walk_edges(wy)
			var eb: Vector2 = m.walk_edges(wy2)
			for pair in [[Vector2(ea.x - TRAIL_WOOD_OUT, wy), Vector2(eb.x - TRAIL_WOOD_OUT, wy2)],
					[Vector2(ea.y + TRAIL_WOOD_OUT, wy), Vector2(eb.y + TRAIL_WOOD_OUT, wy2)]]:
				var seg := SegmentShape2D.new()
				seg.a = pair[0]
				seg.b = pair[1]
				var cs := CollisionShape2D.new()
				cs.shape = seg
				wood.add_child(cs)
			wy = wy2
		var et: Vector2 = m.walk_edges(wtop)
		_gate_funnel(wood, Vector2(et.x - TRAIL_WOOD_OUT, wtop), Vector2(et.y + TRAIL_WOOD_OUT, wtop), Vector2(m.gate_l - 20.0, fy), Vector2(m.gate_r + 20.0, fy))
		m.add_child(wood)
	# MONTJUÏC'S BROW: the hill narrows to the castle, and past its edge is the
	# drop to the city. She walked off it and over the rooftops below.
	if m.lvl == "montjuic":
		var brow := StaticBody2D.new()
		brow.collision_layer = 1
		var b0 := float(m.START_Y) + 200.0
		var b1 := float(m.GATE_Y) + 120.0
		var h0: float = Walks.of("montjuic").hill_half(m, b0) - 14.0
		var h1: float = Walks.of("montjuic").hill_half(m, b1) - 14.0
		_gate_funnel(brow, Vector2(640.0 - h1, b1), Vector2(640.0 + h1, b1), Vector2(m.gate_l - 20.0, fy), Vector2(m.gate_r + 20.0, fy))
		for side: float in [-1.0, 1.0]:
			var seg := SegmentShape2D.new()
			seg.a = Vector2(640.0 + h0 * side, b0)
			seg.b = Vector2(640.0 + h1 * side, b1)
			var cs := CollisionShape2D.new()
			cs.shape = seg
			brow.add_child(cs)
		m.add_child(brow)
	if m.lvl == "street":
		var pav: Rect2 = Walks.of("oldtown").drac_pavilion(m)
		add_rect_body(m, pav.get_center(), pav.size)
		add_rope_rect(m, pav)
	if m.lvl == "station":
		add_rect_body(m, ESTACIO_TRAIN.get_center(), ESTACIO_TRAIN.size)
		add_rect_body(m, ESTACIO_CAFE_RECT.get_center(), ESTACIO_CAFE_RECT.size)
	# Every moving walkway and escalator has solid sides and open ends
	# (balustrade_rects), so she and your human get on and off where you can,
	# not through the rail.
	for br: Rect2 in balustrade_rects(m):
		add_rect_body(m, br.get_center(), br.size)
	if m.lvl == "oldtown":
		add_rect_body(m, Walks.part("res://systems/gotic_castellers.gd").COLLISION_RECT.get_center(), Walks.part("res://systems/gotic_castellers.gd").COLLISION_RECT.size)
	if m.lvl == "park":
		add_rect_body(m, PARK_STATUE, STATUE_BODY)
		for bp: Vector2 in bandstand_posts():
			var pb := StaticBody2D.new()
			pb.collision_layer = 1
			pb.position = bp
			var pcs := CollisionShape2D.new()
			var psh := CircleShape2D.new()
			psh.radius = m.POLE_RADIUS
			pcs.shape = psh
			pb.add_child(pcs)
			m.add_child(pb)
	for st: Variant in m.walk_stands():
		if st is Rect2:
			add_rect_body(m, st.get_center(), st.size)
		else:
			add_circle_body(m, Vector2(st.x, st.y), st.z)
	# El Mosaic's stair benches: a seat, so she hops up on it
	if m.lvl == "guell":
		for spine: Array in Walks.part("res://systems/boss_drac.gd").STAIR_BENCHES:
			for i in range(spine.size() - 1):
				add_seat_body(m, spine[i], spine[i + 1], 9.0)
	# the tutorial's benches stop the dog; the owner sits on theirs
	for tb: Rect2 in tutorial_benches(m):
		var bb := StaticBody2D.new()
		bb.collision_layer = LOW_LAYER
		bb.position = tb.get_center()
		var bcs := CollisionShape2D.new()
		var bsh := RectangleShape2D.new()
		bsh.size = tb.size
		bcs.shape = bsh
		bb.add_child(bcs)
		m.add_child(bb)
	# Solid hoppable ledges and barriers: stop the dog on the ground, every dog
	# hops up onto them (Hop.LOW) to grind.
	if m.tutorial_mode:
		var gat := TUT.at("grind")
		add_ledge_body(m, Rect2(TUT.LEDGE_X - 9.0, gat - TUT.LEDGE_HALF,
			18.0, TUT.LEDGE_HALF * 2.0))
		var yl: PackedVector2Array = TUT.yard_ledge(m)
		add_ledge_body(m, Rect2(yl[0].x - 9.0, yl[1].y, 18.0, yl[0].y - yl[1].y))
	elif m.lvl == "angels":
		for lr: Rect2 in [
			Rect2(331.0, -2120.0, 18.0, 640.0),
			Rect2(331.0, -3260.0, 18.0, 640.0),
			Rect2(442.0, -2100.0, 16.0, 260.0),
			Rect2(911.0, -2420.0, 18.0, 520.0),
		]:
			add_ledge_body(m, lr)
	elif m.lvl == "partit":
		for run: Array in Walks.of("partit").BARRIERS:
			var y0 := minf(float(run[1]), float(run[2]))
			var y1 := maxf(float(run[1]), float(run[2]))
			add_ledge_body(m, Rect2(float(run[0]) - 8.0, y0, 16.0, y1 - y0))
	if m.lvl == "trail":
		for lr: Rect2 in trail_logs(m):
			var lb := StaticBody2D.new()
			lb.collision_layer = LOW_LAYER
			Hop.mark(lb, Hop.LOW)
			lb.position = lr.get_center()
			var lcs := CollisionShape2D.new()
			var lsh := RectangleShape2D.new()
			lsh.size = lr.size
			lcs.shape = lsh
			lb.add_child(lcs)
			m.add_child(lb)
	for i in range(m.body_pole_count):
		var sb := StaticBody2D.new()
		sb.collision_layer = 1
		sb.position = m.poles[i]
		var cs := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = m.POLE_RADIUS
		cs.shape = sh
		sb.add_child(cs)
		m.add_child(sb)
		m.blocker_bodies["pole_%d" % i] = sb
	# Hydrants, which many walks draw as bollards, stood upright and drawn
	# with a shadow but walked through like paint. Solid now, under the same
	# blocker ids as their routing entries, so a chase wreck takes the body
	# with it (systems/chase_wrecks.gd).
	# A walk that draws its marking spots lying flat says so in its own file
	# (`const FLAT_HYDRANTS := true`): Els Àngels' are skateboards on the stone.
	var consts: Dictionary = m.walk_mod.get_script_constant_map() if m.walk_mod != null else {}
	var flat_spots := bool(consts.get("FLAT_HYDRANTS", false))
	var solid := level_solid_rects(m)
	for hi in range(m.hydrants.size()):
		if flat_spots:
			break
		if mark_on_solid(m, m.hydrants[hi].pos, solid):
			continue
		var hb := StaticBody2D.new()
		hb.collision_layer = 1
		hb.position = m.hydrants[hi].pos
		var hcs := CollisionShape2D.new()
		var hsh := CircleShape2D.new()
		hsh.radius = m.HYDRANT_RADIUS
		hcs.shape = hsh
		hb.add_child(hcs)
		# knee high: a medium or large dog hops it (systems/hop.gd)
		Hop.mark(hb, Hop.MEDIUM)
		m.add_child(hb)
		m.blocker_bodies["hydrant_%d" % hi] = hb
	# The grove in the off-leash area used to be pure decoration you could
	# walk straight through - a flat texture, not an object. A tree is a
	# solid trunk with real heft, so it blocks bodies and the leash wraps
	# on it like any other pole.
	for d in m.dune_spots:
		var db := StaticBody2D.new()
		db.collision_layer = 1
		db.position = d
		var dcs := CollisionShape2D.new()
		var dsh := CircleShape2D.new()
		dsh.radius = 22.0
		dcs.shape = dsh
		db.add_child(dcs)
		m.add_child(db)
	if m.lvl in Walks.SOMNI:
		for c: Vector2 in Walks.of("oldtown").lamp_points(m):
			var lb := StaticBody2D.new()
			lb.collision_layer = 1
			lb.position = c
			var lcs := CollisionShape2D.new()
			var lsh := CircleShape2D.new()
			lsh.radius = m.POLE_RADIUS
			lcs.shape = lsh
			lb.add_child(lcs)
			m.add_child(lb)
	if m.lvl == "montjuic":
		for hut: Rect2 in CableCar.solids(m):
			add_rect_body(m, hut.get_center(), hut.size)
		for c: Vector2 in Walks.of("montjuic").CACTI:
			var kb := StaticBody2D.new()
			kb.collision_layer = 1
			kb.position = c
			var kcs := CollisionShape2D.new()
			var ksh := CircleShape2D.new()
			ksh.radius = 13.0
			kcs.shape = ksh
			kb.add_child(kcs)
			m.add_child(kb)
	for ti in range(m.trees.size()):
		var t: Vector2 = m.trees[ti]
		var tb := StaticBody2D.new()
		tb.collision_layer = 1
		tb.position = t
		var tcs := CollisionShape2D.new()
		var tsh := CircleShape2D.new()
		tsh.radius = m.TREE_RADIUS
		tcs.shape = tsh
		tb.add_child(tcs)
		m.add_child(tb)
		m.blocker_bodies["tree_%d" % ti] = tb
	# Buildings are solid, so you cannot stroll onto a roof. Only on the sides
	# that really ARE buildings, and only along the walking legs - the
	# off-leash area past the gate stays open. The boulevard and El Aguacero
	# keep their right side open because that is the bike lane and the far
	# shoulder, where the frisbee prize deliberately sits; the green walks and
	# the beach have no buildings at all.
	var wall_sides := []
	match m.lvl:
		"street": wall_sides = [-1.0]
		"rain": wall_sides = []      # its frontage walls are the building line
		"park", "trail", "beach", "llevant", "barri", "carmel", "ronda", "sitges", "encants", "tarragona", "vic", "girona", "poblenou", "xemeneies", "llucia", "santacoloma": wall_sides = []
		# a hillside with no buildings, and its path winds right across where
		# the straight building line would stand
		"montjuic": wall_sides = []
		"besos", "forum": wall_sides = [-1.0]   # concrete wall on west; coastal sea side stays open
		_: wall_sides = [-1.0, 1.0]
	# the straight wall runs the whole walk at sw_l/sw_r, START_Y + 200 to
	# the off-leash fence (past it, it stood unseen on open ground either side
	# of the gate). El Mercat's hall is far wider than its sw_l..sw_r, so
	# there the straight wall stood 130 px inside each hall wall (#153): its
	# building line follows the walls, and the straight wall only closes the
	# stretch past the far door where that line stops short of the gate.
	var wall_lo := float(m.GATE_Y) - 30.0
	var wall_hi := float(m.START_Y) + 200.0
	if m.lvl == "market":
		wall_hi = MERCAT_DOOR_Y - 160.0
	# Only where the path keeps to sw_l/sw_r: where it bends or opens out past
	# them (El Gòtic's alleys, El Mosaic's terraces, L'Estació's concourse,
	# L'Eixample's crossings) the straight wall stood across the path itself,
	# and the building line (above) walls those stretches. A straight walk
	# gets the one rect it always had.
	for ws in wall_sides:
		var bx: float = (m.sw_l - 60.0) if ws < 0.0 else (m.sw_r + 60.0)
		for run: Vector2 in straight_runs(m, ws, wall_lo, wall_hi):
			var bb := StaticBody2D.new()
			bb.collision_layer = 1
			bb.position = Vector2(bx, (run.x + run.y) / 2.0)
			var bcs := CollisionShape2D.new()
			var bsh := RectangleShape2D.new()
			bsh.size = Vector2(120.0, run.y - run.x)
			bcs.shape = bsh
			bb.add_child(bcs)
			m.add_child(bb)
		# where a bike lane crosses, the building line has a gap (so a side
		# street leads somewhere) that the straight wall used to close; on a
		# walk that bends, close it at the building line instead
		if not m.edge_nodes.is_empty():
			for ly: float in m.lane_ys:
				var g0: float = ly - float(m.LANE_HALF) - 60.0
				var g1: float = ly + float(m.LANE_HALF) + 60.0
				if g1 < wall_lo or g0 > wall_hi:
					continue
				var gx := INF if ws < 0.0 else -INF
				var gy := g0
				while gy <= g1:
					var gl: Vector2 = m.building_line(gy)
					gx = minf(gx, gl.x) if ws < 0.0 else maxf(gx, gl.y)
					gy += STRAIGHT_STEP
				# a wall like the straight one, not furniture: kept out of
				# solid_rects, which bypassers route round
				var gb := StaticBody2D.new()
				gb.collision_layer = 1
				gb.position = Vector2(gx + ws * 60.0, ly)
				var gcs := CollisionShape2D.new()
				var gsh := RectangleShape2D.new()
				gsh.size = Vector2(120.0, g1 - g0)
				gcs.shape = gsh
				gb.add_child(gcs)
				m.add_child(gb)
	if m.lvl == "besos":
		var channel: Rect2 = besos_deep_rect(m)
		add_rect_body(m, channel.get_center(), channel.size)
	# the park's solid furniture: you go round a log, a post, a rock or the
	# trough, not through them. Digs and shrubs stay walkable so nosing about
	# is never obstructed; the trough's body sits inside its rim, so every dog
	# still reaches the water from any side (main drinks within 34 px).
	for pp in m.park_props:
		var pk := String(pp.kind)
		if not pk in ["log", "driftwood", "tyre", "planter", "post", "rock", "trough"]:
			continue
		var lb := StaticBody2D.new()
		lb.collision_layer = 1
		lb.position = pp.pos
		var lcs := CollisionShape2D.new()
		if pk == "tyre":
			var csh := CircleShape2D.new()
			csh.radius = 16.0
			lcs.shape = csh
		elif pk == "planter":
			var psh := RectangleShape2D.new()
			psh.size = Vector2(34.0, 34.0)
			lcs.shape = psh
		elif pk == "post":
			var ash := CircleShape2D.new()
			ash.radius = PARK_POST_R
			lcs.shape = ash
		elif pk == "rock":
			var ksh := CircleShape2D.new()
			ksh.radius = PARK_ROCK_R
			lcs.shape = ksh
		elif pk == "trough":
			var tsh := RectangleShape2D.new()
			tsh.size = PARK_TROUGH_BODY
			lcs.shape = tsh
		else:
			var rsh := RectangleShape2D.new()
			rsh.size = Vector2(62.0, 18.0)
			lcs.shape = rsh
		lb.add_child(lcs)
		m.add_child(lb)
	# Bench backs reach the leash plane. Their body matches the same narrow
	# top-down seat used by drawing, routing and rope geometry.
	for bn: Vector2 in m.benches:
		add_rect_body(m, bn, m.BENCH_BODY_SIZE)
	# the benches past the gate: she hops up on them, and other people and dogs
	# go round. Not the one your human throws from, which is on her way home.
	for yb: Vector2 in yard_benches(m):
		add_seat_body(m, yb - Vector2(15.0, 0.0), yb + Vector2(15.0, 0.0), 7.0)
	if stands_a_fountain(m):
		for f: Vector2 in m.fountains:
			add_circle_body(m, f, fountain_radius(m))
	# vans and stalls are solid rectangles: no walking over the van roof
	for v in m.vans:
		add_rect_body(m, v, m.VAN_BODY_SIZE)
	if m.furgoneta.x < INF:
		add_rect_body(m, m.furgoneta, m.VAN_BODY_SIZE)
	for st in m.stalls:
		add_rect_body(m, st, m.STALL_BODY_SIZE)
	# El Mosaic's salamander
	if m.lvl == "guell":
		add_rect_body(m, MOSAIC_SALAMANDER, MOSAIC_SALAMANDER_SIZE)
	# La Neteja's dumpsters
	if m.lvl == "neteja":
		for d: Vector2 in neteja_dumpsters(m):
			add_rect_body(m, d, NETEJA_DUMPSTER)
	# El Diluvi's terrace, stacked and chained under the arcade
	if m.lvl == "rain":
		var dt := diluvi_terrace(m)
		add_rect_body(m, dt.get_center(), dt.size)
	# La Ferralla's wreck in the yard's corner
	if m.lvl == "scrap":
		var yw: Rect2 = Walks.of("scrap").yard_wreck(m._freedom_rect())
		add_rect_body(m, yw.get_center(), yw.size)
	# La Castanyada's roaster and stage
	if m.lvl == "spook":
		add_rect_body(m, CAST_ROASTER_AT, CAST_ROASTER)
		add_rect_body(m, castanyada_stage(m).get_center(), castanyada_stage(m).size)
	# Dia de Partit's stalls, parked cars, barrier stubs and the stadium's lanes
	if m.lvl == "partit":
		for r: Rect2 in Walks.of("partit").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "port":
		for r: Rect2 in Walks.of("port").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	# El Parc's two slackline trees on the west lawn
	if m.lvl == "park":
		for st: Vector2 in [PARK_SLACK_A, PARK_SLACK_B]:
			add_circle_body(m, st, PARK_SLACK_TRUNK)
		for lp: Vector2 in PARK_LAMPS:
			add_circle_body(m, lp, PARK_LAMP_R)
		for at: Vector2 in park_avenue():
			add_circle_body(m, at, PARK_AVENUE_TRUNK)
		for gt: Vector2 in PARK_TREE_GROUPS:
			add_circle_body(m, gt, PARK_AVENUE_TRUNK)
		add_circle_body(m, PARK_KIOSK, PARK_KIOSK_R)
		add_circle_body(m, PARK_READER_TREE, PARK_TREE_TRUNK)
		for pp: Vector3 in park_people():
			add_circle_body(m, Vector2(pp.x, pp.y), pp.z)
	# El Barri's railings, with the street past them
	if m.lvl == "barri":
		for r: Rect2 in Walks.of("barri").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	# El Laberint d'Horta's hedges, the maze out to the walls, Eros's plinth
	if m.lvl == "horta":
		for r: Rect2 in Walks.of("horta").solids(m):
			add_rect_body(m, r.get_center(), r.size)
		add_circle_body(m, Walks.of("horta").EROS, Walks.of("horta").EROS_R)
	if m.lvl == "carmel":
		for r: Rect2 in Walks.of("carmel").solids(m):
			add_rect_body(m, r.get_center(), r.size)
		for c: Vector3 in Walks.of("carmel").cannons():
			add_circle_body(m, Vector2(c.x, c.y), c.z)
	if m.lvl == "diagonal":
		for r: Rect2 in Walks.of("diagonal").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "blai":
		for r: Rect2 in Walks.of("blai").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "santpau":
		for r: Rect2 in Walks.of("santpau").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "tarragona":
		for r: Rect2 in Walks.of("tarragona").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "ronda":
		for r: Rect2 in Walks.of("ronda").solids(m):
			add_rect_body(m, r.get_center(), r.size)
		Walks.of("ronda").build_cliff_walls(m)
	if m.lvl == "encants":
		for r: Rect2 in Walks.of("encants").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "vic":
		for r: Rect2 in Walks.of("vic").solids(m):
			add_rect_body(m, r.get_center(), r.size)
		for c: Vector2 in Walks.of("vic").ARCADE_COLS:
			add_circle_body(m, c, Walks.of("vic").COL_R)
		for p: Vector2 in Walks.of("vic").PILONES:
			add_circle_body(m, p, 8.0)
	if m.lvl == "girona":
		for r: Rect2 in Walks.of("girona").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "poblenou":
		for r: Rect2 in Walks.of("poblenou").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "xemeneies":
		for r: Rect2 in Walks.of("xemeneies").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "llucia":
		for r: Rect2 in Walks.of("llucia").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "santacoloma":
		for r: Rect2 in Walks.of("santacoloma").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "metro":
		for r: Rect2 in Walks.of("metro").solids(m):
			add_rect_body(m, r.get_center(), r.size)
		Walks.of("metro").add_doors(m)
	if m.lvl == "sarria":
		for r: Rect2 in Walks.of("sarria").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "eixample":
		for r: Rect2 in Walks.of("eixample").solids(m):
			add_rect_body(m, r.get_center(), r.size)
		var oct := StaticBody2D.new()
		oct.collision_layer = 1
		for seg: Array in Walks.of("eixample").octagon_walls():
			var ss := SegmentShape2D.new()
			ss.a = seg[0]
			ss.b = seg[1]
			var ocs := CollisionShape2D.new()
			ocs.shape = ss
			oct.add_child(ocs)
		m.add_child(oct)
	if m.lvl == "superilla":
		for r: Rect2 in Walks.of("superilla").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "forum":
		for r: Rect2 in Walks.of("forum").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "espanya":
		for r: Rect2 in Walks.of("espanya").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "angels":
		for r: Rect2 in Walks.of("angels").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "poble":
		for r: Rect2 in Walks.of("poble").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "sitges":
		for r: Rect2 in Walks.of("sitges").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "cremada":
		for r: Rect2 in Walks.of("cremada").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "aeroport":
		for r: Rect2 in Walks.of("aeroport").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "montserrat":
		for r: Rect2 in Walks.of("montserrat").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "molina":
		for r: Rect2 in Walks.of("molina").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "atraccions":
		for r: Rect2 in Walks.of("atraccions").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "ciutadella":
		for r: Rect2 in Walks.of("ciutadella").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "raval":
		for r: Rect2 in Walks.of("raval").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "boars":
		for r: Rect2 in Walks.of("boars").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "gracia":
		for r: Rect2 in Walks.of("gracia").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "reial":
		for r: Rect2 in Walks.of("reial").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	if m.lvl == "vet":
		for r: Rect2 in Walks.of("vet").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	# El Mercat's stall blocks down the middle of the hall
	if m.lvl == "market":
		for blk: Rect2 in MERCAT_BLOCKS:
			add_rect_body(m, blk.get_center(), blk.size)
		# the crates, trolleys and shoppers by the walls, the crates outside
		for r: Rect2 in Walks.of("market").solids(m):
			add_rect_body(m, r.get_center(), r.size)
	# La Rambla's statues are people on boxes: solid
	for sp: Vector2 in m.statues:
		var stb := StaticBody2D.new()
		stb.collision_layer = 1
		stb.position = sp
		var scs := CollisionShape2D.new()
		var ssh := CircleShape2D.new()
		ssh.radius = m.PERFORMER_RADIUS + 4.0
		scs.shape = ssh
		stb.add_child(scs)
		m.add_child(stb)
	# performers have mass; you walk around a person, not through them
	for pf in m.performers:
		var pb := StaticBody2D.new()
		pb.collision_layer = 1
		pb.position = pf
		var pcs := CollisionShape2D.new()
		var psh := CircleShape2D.new()
		psh.radius = m.PERFORMER_RADIUS
		pcs.shape = psh
		pb.add_child(pcs)
		m.add_child(pb)


# A walkway's or an escalator's sides: an upright body of `width` at each x,
# along the run but stopping BALUSTRADE_END short of each end, where she and
# your human step on and off. The rope lies over them.
const BALUSTRADE_END := 6.0


# The solid sides of a walk's moving walkways and escalators: one strip per
# x in `xs` down `run`, open at both ends. Built as bodies in build_walls and
# steered round by walkers (build_bypasser_blockers). L'Aeroport and El Metro
# build theirs with their walls (their solids()).
static func balustrade_rects(m: Node2D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	match String(m.lvl):
		"station":
			# the walkway's glass balustrades, under the handrails she grinds
			_balustrades(out, ESTACIO_WALKWAY, [ESTACIO_WALKWAY.position.x + 8.0, ESTACIO_WALKWAY.end.x - 8.0], 8.0)
		"montjuic":
			# the casing either side of the two runs and the strip between them
			var mz := Rect2(640.0 - Walks.of("montjuic").ESC_W * 0.5, Walks.of("montjuic").ESC_TOP, Walks.of("montjuic").ESC_W, Walks.of("montjuic").ESC_BOTTOM - Walks.of("montjuic").ESC_TOP)
			_balustrades(out, mz, [mz.position.x - 5.0, mz.get_center().x, mz.end.x + 5.0], 8.0)
		"carmel":
			var cz: Rect2 = Walks.of("carmel").ESCALATOR_ZONE
			_balustrades(out, cz, [cz.position.x + 3.5, cz.end.x - 3.5], 7.0)
		"espanya":
			for ez: Rect2 in [Walks.of("espanya").ESCALATOR_L, Walks.of("espanya").ESCALATOR_R]:
				_balustrades(out, ez, [ez.position.x + 2.0, ez.end.x - 2.0], 4.0)
	return out


static func _balustrades(out: Array[Rect2], run: Rect2, xs: Array, width: float) -> void:
	var size := Vector2(width, run.size.y - 2.0 * BALUSTRADE_END)
	for bx: float in xs:
		out.append(Rect2(Vector2(bx, run.get_center().y) - size * 0.5, size))


# a low seat from a to z, `half` thick: she hops up on it, and people keep off
# it (systems/solids.gd reads the mark). Round pieces, so it can run at a slant.
static func add_seat_body(m: Node2D, a: Vector2, z: Vector2, half: float) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = LOW_LAYER
	sb.set_meta("seat", true)
	var n := maxi(1, int(ceilf(a.distance_to(z) / half)))
	for k in range(n + 1):
		var cs := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = half
		cs.shape = sh
		cs.position = a.lerp(z, float(k) / float(n))
		sb.add_child(cs)
	m.add_child(sb)


static func add_ledge_body(m: Node2D, r: Rect2) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = LOW_LAYER
	Hop.mark_ledge(sb)
	sb.position = r.get_center()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = r.size
	cs.shape = sh
	sb.add_child(cs)
	m.add_child(sb)
	m.ledge_bodies.append(sb)


static func add_rect_body(m: Node2D, at: Vector2, size: Vector2) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	sb.position = at
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	m.add_child(sb)
	var rect := Rect2(at - size * 0.5, size)
	m.solid_rects.append(rect)
	if String(m.lvl) == "xemeneies" and Walks.of("xemeneies").SKATE_LEDGES.has(rect):
		Hop.mark_ledge(sb)
		m.ledge_bodies.append(sb)


# The column the dog walks round. Routing already keeps people off it with a
# circular blocker, so this does not add a square to solid_rects.
static func add_circle_body(m: Node2D, at: Vector2, radius: float) -> void:
	var sb := StaticBody2D.new()
	sb.collision_layer = 1
	sb.position = at
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = radius
	cs.shape = sh
	sb.add_child(cs)
	m.add_child(sb)


static func build_entities(m: Node2D) -> void:
	# the signs' cached canvas: main's first child at main's own z, so it
	# draws straight after the world pass and under everything else
	m.sign_layer = Node2D.new()
	m.sign_layer.set_script(load("res://world/sign_layer.gd"))
	m.add_child(m.sign_layer)
	m.move_child(m.sign_layer, 0)
	m.sign_layer.setup(m)

	# the cross-section's own canvas, behind main's (world/ground_layer.gd)
	m.ground_layer = Node2D.new()
	m.ground_layer.set_script(load("res://world/ground_layer.gd"))
	m.add_child(m.ground_layer)
	m.ground_layer.setup(m)

	m.leash = Node2D.new()
	m.leash.set_script(load("res://entities/leash.gd"))
	m.leash.z_index = 5
	m.add_child(m.leash)

	m.dog = CharacterBody2D.new()
	m.dog.set_script(load("res://entities/dog.gd"))
	m.dog.position = Vector2(700, m.START_Y)
	m.add_child(m.dog)
	m.dog.setup(m)

	m.human = CharacterBody2D.new()
	m.human.set_script(load("res://entities/human.gd"))
	m.human.position = Vector2(600, m.START_Y - 70.0)
	m.add_child(m.human)
	m.human.setup(m)

	rope_from_solids(m)
	ease_corks(m)
	m.leash.wall_floor = float(m.HOME_Y) + ROPE_FLOOR
	m.leash.setup(m.dog, m.human, m.poles, m.LEASH_LENGTH)
	m.leash.pole_radii = m.rope_radii
	m.leash.roaming = m.rope_roaming
	m.leash.hero = true  # the player's rope draws every frame; NPC ropes at 30fps
	m.leash.furniture_poles = m._furniture_wrap_poles()
	m.leash.rope_rects = m.rope_rects
	rope_walls(m)

	m.edge_layer = Node2D.new()
	m.edge_layer.set_script(load("res://world/edgelayer.gd"))
	m.edge_layer.z_index = -5   # behind everything in the world
	# what hangs over the walk, above everyone (La Castanyada's lantern
	# strings), and whatever a walk module
	# draws overhead: a module with draw_overhead and no layer drew nothing
	var has_over: bool = m.walk_mod != null and m.walk_mod.has_method("draw_overhead")
	if has_over or Arrival.place_of(m) == "station" or m.lvl == "spook" or m.lvl == "beach" or m.lvl == "llevant" or m.lvl == "scrap" or m.lvl == "partit" or m.lvl == "port" or m.lvl == "reial" or m.lvl == "tibidabo" or m.lvl == "raval" or m.lvl == "gracia":
		var ov := Node2D.new()
		ov.set_script(load("res://world/overheadlayer.gd"))
		ov.z_index = 14
		m.add_child(ov)
		ov.setup(m)
	if m.walk_mod != null and m.walk_mod.has_method("draw_boss"):
		var boss_layer := Node2D.new()
		boss_layer.set_script(load("res://world/boss_layer.gd"))
		m.add_child(boss_layer)
		boss_layer.setup(m)
	# the lamps' light at night: on the ground under everyone, and a wash of it
	# with the lanterns over them, under the crowns
	for on_ground: bool in [true, false]:
		var lights := Node2D.new()
		lights.set_script(load("res://world/light_layer.gd"))
		lights.under = on_ground
		lights.z_index = lights.Z_UNDER if on_ground else lights.Z_OVER
		m.add_child(lights)
		lights.setup(m)
	# tree crowns, above everyone on the ground and under what hangs overhead
	var canopy := Node2D.new()
	canopy.set_script(load("res://world/canopylayer.gd"))
	canopy.z_index = 13
	m.add_child(canopy)
	canopy.setup(m)
	m.add_child(m.edge_layer)
	m.edge_layer.setup(m)
	m.verge_layer = Node2D.new()
	m.verge_layer.set_script(load("res://world/vergelayer.gd"))
	# above the ground pass, below the actors and props
	m.verge_layer.z_index = 1
	m.add_child(m.verge_layer)
	m.verge_layer.setup(m)
	# the off-leash space gets the same treatment: it is a fixed scene, so it
	# is drawn once onto its own canvas rather than thirty times a second
	m.freedomlayer = Node2D.new()
	m.freedomlayer.set_script(load("res://world/freedomlayer.gd"))
	# over the edges: a roof or a pavement that reaches past the gate would lie
	# on the off-leash ground, and hide the posts and planters standing on it
	m.freedomlayer.z_index = -4
	m.add_child(m.freedomlayer)
	m.freedomlayer.setup(m)
	m.cam = Camera2D.new()
	m.cam.position_smoothing_enabled = true
	m.cam.position_smoothing_speed = 6.0
	# the walkway is only ~680px of a 1280px frame, so half the screen used
	# to be empty verge and the characters read as specks. Pushing in fills
	# the frame and makes the animation and the rope legible - the single
	# biggest framing win available. Trade-off: less warning time on
	# oncoming hazards, so this is a feel dial (1.0 = the old framing).
	m.cam.zoom = Vector2(m.CAM_ZOOM, m.CAM_ZOOM)
	m.cam.position = Vector2(640, m.START_Y - 120.0)
	# a walk that runs across the screen turns the camera: its north runs
	# CAM_ROT degrees clockwise of screen-up (La Diagonal climbs to the upper
	# right). --cam-rot=DEG tries an angle on any walk.
	var turn: float = float(CAM_ROT.get(m.lvl, 0.0))
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--cam-rot="):
			turn = float(a.substr(10))
	if turn != 0.0:
		m.cam.ignore_rotation = false
		m.cam.rotation = -deg_to_rad(turn)
	m.add_child(m.cam)
	m.cam.make_current()
	# under the leash (z 5) and the pair (z 10), above the verge
	if m.lvl == "partit":
		m.match_crowd = CrowdRiver.new()
		m.match_crowd.setup(20261017, CrowdRiver.CAP)
		m.match_day = MatchDay.new()
		m.march = Walks.part("res://systems/march.gd").new()
		m.kickabout = Walks.part("res://systems/kickabout.gd").new()
		m.lost_scarf = Walks.part("res://systems/lost_scarf.gd").new()
		var fans := Node2D.new()
		fans.set_script(load("res://world/crowd_layer.gd"))
		fans.z_index = 3
		m.add_child(fans)
		fans.setup(m)
		m.match_crowd_layer = fans
	# under the leash (z 5) and the pair (z 10); the canopies are overhead
	if m.lvl == "rain":
		m.match_crowd = CrowdRiver.new()
		m.match_crowd.setup_shuffle(20261019, CrowdRiver.SHOPPERS)
		m.match_crowd.north_end = m.GATE_Y + 90.0
		m.match_crowd.south_end = m.START_Y + 250.0
		var shoppers := Node2D.new()
		shoppers.set_script(load("res://world/crowd_layer.gd"))
		shoppers.z_index = 3
		m.add_child(shoppers)
		shoppers.setup(m)
		m.match_crowd_layer = shoppers
		var lids := Node2D.new()
		lids.set_script(load("res://world/crowd_layer.gd"))
		lids.z_index = 11
		lids.draw_canopies = true
		m.add_child(lids)
		lids.setup(m)
		m.match_canopy_layer = lids


# Cones and loose junk lie on the ground: under the rope (z 5) that crosses
# them, the dog and the owner (z 10) and everyone else. At 11 they drew over
# the leash wherever it lay across a can or a crate.
const JUNK_Z := 4


# What a walk's loose kickable things are, where a traffic cone would not
# belong: cycled through its cone spots. A walk not listed has cones (streets,
# works, the port, the stadium).
const CONE_KINDS := {
	"neteja": ["crate"],                 # the delivery crates by its dumpsters
	"aeroport": ["wetfloor"],
	"vet": ["wetfloor"],                 # beside the mopped spills
	"metro": ["wetfloor"],               # at the foot of the stairs, where the rain comes in
	"park": ["ball"],                    # a lost kids' ball
	"horta": ["ball"],
	"tibidabo": ["ball"],
	"beach": ["ball", "bottle"],
	"llevant": ["ball", "bottle"],
	"sitges": ["bottle", "ball"],
	"tarragona": ["bottle", "can"],
	"vic": ["can", "bottle"],
	"girona": ["can", "bottle"],
	"poblenou": ["can", "bottle"],
	"xemeneies": ["bottle", "can"],
	"llucia": ["can", "bottle"],
	"santacoloma": ["can", "bottle"],
	"trail": ["bottle", "can"],          # litter someone left on the path
	"montjuic": ["bottle", "can"],
	"aigues": ["bottle", "can"],
	"montserrat": ["bottle", "can"],     # a pilgrim's empty water bottle
	"molina": ["can", "bottle"],          # a skier's drink, dropped in the snow
	"atraccions": ["bottle", "ball"],     # park litter by the queues
}


static func cone_kind(lv: String, i: int) -> String:
	var kinds: Array = CONE_KINDS.get(lv, ["cone"])
	return String(kinds[i % kinds.size()])


static func spawn_cones(m: Node2D) -> void:
	# real, kickable cones at every work site plus a few loose ones
	# [where, kind]: cones unless the place calls for something else
	var spots: Array = []
	for i in range(m.cone_spots.size()):
		var kind := cone_kind(String(m.lvl), i)
		var at: Vector2 = m.cone_spots[i]
		if kind not in ["cone", "wetfloor"]:
			# loose litter must lie where litter can (junk_spot_clear); a cone
			# spot at the path's edge slides in toward its middle until it does
			at = _clear_toward_middle(m, at)
			if at.x >= INF:
				continue
		spots.append([at, kind])
	# the market hall's floor drain, just hosed down: wet-floor signs
	if m.lvl == "market":
		spots.append([MERCAT_DRAIN + Vector2(34, -20), "wetfloor"])
		spots.append([MERCAT_DRAIN + Vector2(-32, 22), "wetfloor"])
	for m_local in m.manholes:
		# El Diluvi's storm drains are fenced with striped boards along their
		# sides (main.gd draws them) and a cone at each open end: four cones
		# evenly round a dark disc read as a cafe table and its chairs
		var offs: Array = [Vector2(32, -18), Vector2(-30, 22), Vector2(26, 28), Vector2(-26, -26)]
		if m.lvl == "rain":
			offs = DILUVI_DRAIN_CONES
		for off: Vector2 in offs:
			spots.append([m_local + off, "cone"])
	# a cone each end of a cellar hatch; Les Obres' trench sets its own, and
	# two on its plank would be two cones in the owner's way
	for c in m.cellars:
		if m.lvl == "site":
			break
		for cs: Vector2 in [Vector2(c.end.x + 14, c.position.y + 24), Vector2(c.position.x - 12, c.end.y - 10)]:
			if not on_cross_street(m, cs):
				spots.append([cs, "cone"])
	for sp: Array in spots:
		var cn := Node2D.new()
		cn.set_script(load("res://entities/cone.gd"))
		cn.position = sp[0]
		cn.z_index = JUNK_Z
		m.add_child(cn)
		cn.setup(m, m.dog, m.human, String(sp[1]))
	# Loose junk scattered down the whole walk, because punting things is one
	# of the reliable joys here and there was only ever cones. Mixed kinds so
	# the heft varies: cans rattle away, sacks barely budge. Local rng, so the
	# deterministic autowalk seed is untouched.
	var jr := RandomNumberGenerator.new()
	jr.seed = 0x7A17B0B
	# the First Walk keeps its stations clear of litter (a sack had a way of
	# landing on the benches): one lost ball in the practice yard, to punt
	if m.tutorial_mode:
		spawn_junk(m, TUT.practice_bench(m) + TUT.YARD_BALL, "ball")
	else:
		# the level's background litter, for stretches with nothing else nearby
		var kinds := ["can", "bottle", "sack", "can"]
		match m.lvl:
			"scrap", "site": kinds = ["crate", "sack", "can", "bottle", "crate"]
			"beach", "llevant", "sitges": kinds = ["bottle", "ball", "can"]
			"park", "trail": kinds = ["bottle", "ball", "can"]
			"besos": kinds = ["bottle", "ball", "can"]
			"aigues": kinds = ["bottle", "can", "bottle"]   # what runners drop: no bin bags up here
			"horta": kinds = ["can", "bottle", "ball"]      # picnics on the lawns
			"market", "spook": kinds = ["crate", "bottle", "can"]
			"neteja": kinds = ["crate", "crate", "sack", "bottle"]
			"station", "aeroport", "metro": kinds = ["can", "bottle", "bottle"]
			"montserrat": kinds = ["bottle", "can", "sack"]
			"molina": kinds = ["can", "bottle", "bottle"]
			"oldtown": kinds = ["sack", "bottle", "can"]
			"vet": kinds = ["ball", "ball", "bottle"]       # what patients bring
		# Litter accumulates around whatever produced it, so junk is placed by
		# AREA rather than sprinkled evenly: crates pile up behind market stalls,
		# cans and bottles collect around cafe tables and buskers, sacks slump by
		# the bins, crates and cones litter the works. Feels observed rather than
		# randomised, and it makes each stretch of a walk look like somewhere.
		var zones: Array[Dictionary] = []
		# El Parc's papereras are emptied every morning: a dropped bottle or
		# can by them, never bin bags heaped on the gravel
		var bin_pal: Array = ["ball", "bottle", "ball"] if m.lvl == "vet" else ["bottle", "can", "bottle"] if m.lvl == "park" else ["sack", "sack", "bottle"]
		for b in m.bins:
			zones.append({"at": b, "pal": bin_pal})
		for st in m.stalls:
			zones.append({"at": st, "pal": ["crate", "crate", "bottle"]})
		for tb in m.tables:
			zones.append({"at": tb, "pal": ["can", "bottle", "can"]})
		for pf in m.performers:
			zones.append({"at": pf, "pal": ["can", "can", "bottle"]})
		for v in m.vans:
			zones.append({"at": v, "pal": ["crate", "sack", "can"]})
		for bn in m.benches:
			zones.append({"at": bn, "pal": ["ball", "ball", "bottle"] if m.lvl == "vet" else ["can", "bottle", "ball"]})
		for z in zones:
			var pal: Array = z.pal
			for i in range(jr.randi_range(1, 3)):
				var at: Vector2 = z.at
				# round whatever produced it, never on top of it: a few tries for
				# a clear spot, or it is not dropped at all
				for attempt in range(6):
					var off := Vector2(jr.randf_range(-70.0, 70.0), jr.randf_range(-60.0, 66.0))
					var jp := Vector2(clampf(at.x + off.x, m.sw_l + 16.0, m.sw_r - 16.0), at.y + off.y)
					if junk_spot_clear(m, jp):
						spawn_junk(m, jp, pal[jr.randi() % pal.size()])
						break
		# then a thin background scatter, so the quiet stretches are not bare
		var jy = m.START_Y - 120.0
		while jy > m.GATE_Y + 160.0:
			jy -= jr.randf_range(260.0, 520.0)
			var jx := jr.randf_range(m.sw_l + 30.0, m.sw_r - 30.0)
			# the step can carry the last one past the gate, onto the off-leash
			# space's sign (La Castanyada's crate on its PLAÇA, #157). Only there
			# for now: on the other walks it would move their snapshots
			if m.lvl == "spook" and jy < m.GATE_Y:
				break
			if junk_spot_clear(m, Vector2(jx, jy)):
				spawn_junk(m, Vector2(jx, jy), kinds[jr.randi() % kinds.size()])
	# A-stands are entities too: light, toppleable, never re-stood. Spawned
	# once here with the rest of the kickable furniture; this loop used to sit
	# in on_junk_kicked, so none stood at the start and every kick added a
	# full duplicate set (#30)
	for a in m.astands:
		var sa := Node2D.new()
		sa.set_script(load("res://entities/astand.gd"))
		sa.position = a
		sa.z_index = 11
		m.add_child(sa)
		sa.setup(m, m.dog, m.human)
	for sc: Vector2 in m.scooters:
		var parked := Node2D.new()
		parked.set_script(load("res://entities/parked_scooter.gd"))
		parked.position = sc
		m.add_child(parked)
		parked.setup(m)


# on one of the side streets that cross the walk (the traffic lanes)
static func on_cross_street(m: Node2D, p: Vector2) -> bool:
	for ly: float in m.lane_ys:
		if absf(p.y - ly) < m.LANE_HALF + 14.0:
			return true
	# the road up Montjuïc, where the tourist train crosses
	return m.lvl == "montjuic" and absf(p.y - Walks.of("montjuic").TRAIN_Y) < 40.0


# somewhere loose junk can lie: on the path, off the side streets and not
# inside anything solid (bypasser_blockers: stalls, vans, benches, the pond,
# manholes...)
static func _clear_toward_middle(m: Node2D, p: Vector2) -> Vector2:
	var e: Vector2 = m.walk_edges(p.y)
	var mid := (e.x + e.y) * 0.5
	var dir := signf(mid - p.x)
	for k in range(12):
		var q := Vector2(p.x + dir * 20.0 * float(k), p.y)
		if junk_spot_clear(m, q):
			return q
	return Vector2(INF, INF)


static func junk_spot_clear(m: Node2D, p: Vector2) -> bool:
	if on_cross_street(m, p):
		return false
	# nor on the water: a bin bag sat in L'Eixample's pool
	if m.surface_at(p) == Surfaces.S.WATER:
		return false
	# a walk whose path winds (edge_nodes) has roofs and terrace walls where
	# the old straight corridor was: on the path, or nowhere
	if not m.edge_nodes.is_empty():
		var e: Vector2 = m.walk_edges(p.y)
		if p.x < e.x + 14.0 or p.x > e.y - 14.0:
			return false
	for b: Dictionary in m.bypasser_blockers:
		if b.has("center"):
			if p.distance_to(b["center"]) < float(b["radius"]) + 14.0:
				return false
		elif Rect2(b["rect"]).grow(14.0).has_point(p):
			return false
	for r: Rect2 in m.solid_rects:
		if r.grow(14.0).has_point(p):
			return false
	# nor on El Barri's petanca pitch, which the old men keep raked
	if m.lvl == "barri" and not m.tutorial_mode and BARRI_PETANCA.grow(10.0).has_point(p):
		return false
	# nor on a street seller's blanket of goods
	for bl: Dictionary in m.blankets:
		if Rect2(bl["rect"]).grow(10.0).has_point(p):
			return false
	return TonyHawk.litter_clear(m, p)


static func spawn_junk(m: Node2D, at: Vector2, kind: String) -> void:
	var jn := Node2D.new()
	jn.set_script(load("res://entities/cone.gd"))
	jn.position = at
	jn.z_index = JUNK_Z
	m.add_child(jn)
	jn.setup(m, m.dog, m.human, kind)
