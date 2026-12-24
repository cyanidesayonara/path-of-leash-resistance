extends RefCounted

# the hooks main calls on this walk, held to it by tests/test_walk_hooks.gd
const HOOKS := ["covers", "draw_cover", "build_layer", "draw_column", "draw_cross_section", "draw_edge_layer", "draw_fountain", "draw_freedom", "draw_live", "night_fronts", "on_bark", "surface", "tick"]


const EventFeed := preload("res://hud/event_feed.gd")
const Gotic := preload("res://world/gotic.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")
const LevelBuild := preload("res://world/level_build.gd")
const GoticCastellers := preload("res://systems/gotic_castellers.gd")
const PilonesRetractils := preload("res://systems/pilones_retractils.gd")
const Surfaces := preload("res://world/surfaces.gd")
const Ach := preload("res://systems/achievements.gd")

# ARTSY DETOURS ("EXPOSICIÓ - ENTRADA LLIURE"):
# Hidden-in-plain-sight side rooms off major Barcelona walks.
# 1. "EL SOMNI" (Homage to Salvador Dalí's surrealist dreamscapes)
#    located off Carrer del Gòtic (Walk 7: El Gòtic / "oldtown").
# 2. "L'ESTEL" (after Joan Miró's general style: primary colours, biomorphic shapes, stars and eyes.
#    No specific work, title or logo of his is copied; his name never appears in player-facing text)
#    located off Montjuïc (Walk 16: Montjuïc / "montjuic").
# 3. "EL COLOM" (after Pablo Picasso's general style: cubist faceting. No specific work is copied
#    (no peace dove, no bull, nothing from Guernica); his name never appears in player-facing text)
#    located off Plaça Reial (Walk 19: Plaça Reial / "reial").
#
# Features:
# - Inviting street doorway on the walk's wall:
#   - El Gòtic: carved stone arch, red carpet runner, wrought-iron overhead banner
#     ("EXPOSICIÓ - ENTRADA LLIURE" / "«EL SOMNI»"), brass stanchions, velvet rope, and greeter.
#   - Montjuïc: crisp white modernist pavilion arch, primary red/blue/yellow accents,
#     banner ("EXPOSICIÓ - ENTRADA LLIURE" / "«L'ESTEL»"), brass stanchions, and greeter.
# - Pocket gallery spaces at isolated level coordinates:
#   - El Somni (DETOUR_ORIGIN): desert sand floor, twilight horizon, stilt-legged silhouettes,
#     4 surreal melting lampposts with droop elasticity and melting clocks, and Golden Dream Bone.
#   - L'Estel (ESTEL_ORIGIN): white modernist floor with primary yellow/blue/red field insets,
#     thick black calligraphic wall murals (asterisks, crescent moons, eyes), 4 biomorphic
#     primary-shape sculptures wrapped by the leash, 3 Hop Trails (original stepping-blob chimes),
#     and the secret Golden Star Bone ("L'Os de l'Estel") on a modernist cube pedestal.
# - Exit portal arch marked "SORTIDA" returning pair smoothly back to the walk.
# - The walk's timer and outside goals wait outside while inside the gallery.

const DETOUR_ORIGIN := Vector2(3600.0, -2200.0)
const ESTEL_ORIGIN := Vector2(5400.0, -3400.0)
const COLOM_ORIGIN := Vector2(7200.0, -2000.0)
const DRAC_ORIGIN := Vector2(9000.0, -2200.0)
const ROOM_W := 760.0
const ROOM_H := 660.0
const ROOM_RECT := Rect2(DETOUR_ORIGIN, Vector2(ROOM_W, ROOM_H))
const ESTEL_RECT := Rect2(ESTEL_ORIGIN, Vector2(ROOM_W, ROOM_H))
const COLOM_RECT := Rect2(COLOM_ORIGIN, Vector2(ROOM_W, ROOM_H))
const DRAC_RECT := Rect2(DRAC_ORIGIN, Vector2(ROOM_W, ROOM_H))

# Street entrances
const STREET_DOOR_Y := -2150.0
const ESTEL_DOOR_Y := -3350.0
const COLOM_DOOR_Y := -2050.0
# La Rambla's gallery is a pavilion standing on the promenade's west edge, on
# a straight stretch past the bend round the plaça, its door facing the walk:
# there is no building wall at the promenade's edge, only the road
const DRAC_DOOR_Y := -2000.0
const DRAC_DOOR_IN := 40.0


# The pavilion's footprint (world/detour_layer.gd draws its arch here): solid,
# and a rope rect, now that it stands where people walk. The door trigger
# reaches past its face, so she still goes in.
static func drac_pavilion(m: Node2D) -> Rect2:
	var e: Vector2 = m.walk_edges(DRAC_DOOR_Y)
	return Rect2(e.x + DRAC_DOOR_IN - 34.0, DRAC_DOOR_Y - 48.0, 48.0, 96.0)
const DOOR_TRIGGER_R := 46.0
const EXIT_TRIGGER_R := 44.0
# how far into the room the doorway itself counts as the way out
const EXIT_GAP_DEPTH := 50.0

# Room local coordinates (offset from room origin)
const ROOM_ENTRY := Vector2(380.0, 530.0)
const ROOM_EXIT := Vector2(380.0, 95.0)
const BONE_POS := Vector2(380.0, 310.0)
# El Somni: the painted sky and sea she cannot walk onto, the plinth's solid
# core (local to BONE_POS), and how near the bone she must get over it
const SOMNI_SKY_DEPTH := 60.0
const SOMNI_PLINTH := Rect2(-22.0, -20.0, 44.0, 28.0)
const SOMNI_BONE_R := 44.0

# 4 Melting Lamppost offsets inside El Somni gallery
const LAMP_OFFSETS: Array[Vector2] = [
	Vector2(230.0, 420.0),
	Vector2(530.0, 410.0),
	Vector2(270.0, 240.0),
	Vector2(490.0, 220.0),
]

# 4 Biomorphic Sculpture offsets inside L'Estel gallery (rope poles)
const SCULPTURE_OFFSETS: Array[Vector2] = [
	Vector2(240.0, 420.0), # Solar Disc: Vermilion red disc with black horn
	Vector2(520.0, 410.0), # Celestial Droplet: Ultramarine blue droplet with yellow star
	Vector2(260.0, 240.0), # Orbital Cylinder: Cadmium yellow column with black ring
	Vector2(500.0, 220.0), # Calligraphic Totem: Deep black totem with eye motif
]

# L'Estel's white cube is solid (local to BONE_POS); the bone is hers from
# its foot
const ESTEL_PLINTH := Rect2(-22.0, -18.0, 44.0, 36.0)
const ESTEL_BONE_R := 44.0

# 3 Hop Trails (original stepping-blob chimes) inside L'Estel gallery
const LADDER_OFFSETS: Array[Vector2] = [
	Vector2(170.0, 320.0),
	Vector2(590.0, 320.0),
	Vector2(380.0, 180.0),
]

# 4 Cubist Sculpture offsets inside El Colom gallery (rope poles)
const COLOM_SCULPTURE_OFFSETS: Array[Vector2] = [
	Vector2(240.0, 420.0), # Cubist Guitar & Mandolin
	Vector2(520.0, 410.0), # Harlequin
	Vector2(260.0, 240.0), # Cubist Hound
	Vector2(500.0, 220.0), # Pitcher & Palette
]

# El Colom's pedestal is stone (its solid core, local to BONE_POS), and the
# bone over it is hers from its foot
const COLOM_PLINTH := Rect2(-22.0, -22.0, 44.0, 44.0)
const COLOM_BONE_R := 44.0

# 3 faceted Barcelona pigeons ("Els Coloms") inside El Colom gallery
const COLOM_DOVE_OFFSETS: Array[Vector2] = [
	Vector2(180.0, 320.0),
	Vector2(580.0, 320.0),
	Vector2(380.0, 180.0),
]

# 4 Fantastical Chimney-Pot Sculpture offsets inside El Drac gallery (rope poles)
const DRAC_SCULPTURE_OFFSETS: Array[Vector2] = [
	Vector2(300.0, 455.0), # Spiral Helix Chimney with glazed emerald mosaic
	Vector2(520.0, 410.0), # Mushroom-Cap Chimney with sunflower yellow & cobalt mosaic
	Vector2(260.0, 240.0), # Conical Pyramid Chimney with terracotta & cream mosaic
	Vector2(500.0, 220.0), # Dragon-Spine Totem Chimney with crimson & gold crest
]

# The salamander on his stair in the west of the room, nose toward the middle:
# solid, as a statue is (build_layer gives him a body), and greeted by
# coming nose to nose with him at DRAC_GREET_POS
const DRAC_SALAMANDER_POS := Vector2(140.0, 270.0)
const DRAC_SALAMANDER_DIR := Vector2(0.3, 0.954)
const DRAC_GREET_POS := DRAC_SALAMANDER_POS + DRAC_SALAMANDER_DIR * 165.0
const DRAC_BODY_R := 40.0
const DRAC_BODY_LEN := 210.0
const DRAC_GREET_R := 46.0

static var droop_t: Array[float] = [0.0, 0.0, 0.0, 0.0]
static var ladder_cooldown: Array[float] = [0.0, 0.0, 0.0]
static var dove_cooldown: Array[float] = [0.0, 0.0, 0.0]
static var drac_cooldown := 0.0


static func _play_sfx(m: Node2D, sound: String, pitch := 1.0) -> void:
	if m != null and m.has_node("/root/Sfx"):
		m.get_node("/root/Sfx").play(sound, pitch)


static func origin_for(m: Node2D) -> Vector2:
	if m != null:
		if m.detour_kind == "drac" or m.lvl == "street":
			return DRAC_ORIGIN
		if m.detour_kind == "colom" or m.lvl == "reial":
			return COLOM_ORIGIN
		if m.detour_kind == "estel" or m.lvl == "montjuic":
			return ESTEL_ORIGIN
	return DETOUR_ORIGIN


static func room_rect_for(m: Node2D) -> Rect2:
	return Rect2(origin_for(m), Vector2(ROOM_W, ROOM_H))


# the poles in level space; world/level_build.gd registers them
# as rope poles with bodies, with the rest of the level's round posts
static func lamp_points(m: Node2D = null) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if m != null:
		if m.lvl == "street":
			for off: Vector2 in DRAC_SCULPTURE_OFFSETS:
				out.append(DRAC_ORIGIN + off)
			return out
		if m.lvl == "reial":
			for off: Vector2 in COLOM_SCULPTURE_OFFSETS:
				out.append(COLOM_ORIGIN + off)
			return out
		if m.lvl == "montjuic":
			for off: Vector2 in SCULPTURE_OFFSETS:
				out.append(ESTEL_ORIGIN + off)
			return out
	for off: Vector2 in LAMP_OFFSETS:
		out.append(DETOUR_ORIGIN + off)
	return out


static func is_on(m: Node2D) -> bool:
	return m.lvl == "oldtown" or m.lvl == "montjuic" or m.lvl == "reial" or m.lvl == "street"


static func build_layer(m: Node2D) -> void:
	if not is_on(m):
		return
	var is_drac: bool = m.lvl == "street"
	var is_colom: bool = m.lvl == "reial"
	var is_estel: bool = m.lvl == "montjuic"
	var door_y: float = DRAC_DOOR_Y if is_drac else (COLOM_DOOR_Y if is_colom else (ESTEL_DOOR_Y if is_estel else STREET_DOOR_Y))
	var o: Vector2 = DRAC_ORIGIN if is_drac else (COLOM_ORIGIN if is_colom else (ESTEL_ORIGIN if is_estel else DETOUR_ORIGIN))
	var e: Vector2 = m.walk_edges(door_y)

	m.detour_door_pos = Vector2(e.x - 14.0, door_y)
	m.detour_return_pos = Vector2(e.x + 45.0, door_y - 70.0)
	if is_drac:
		m.detour_door_pos = Vector2(e.x + DRAC_DOOR_IN, door_y)
		m.detour_return_pos = Vector2(e.x + DRAC_DOOR_IN + 60.0, door_y - 70.0)
	m.detour_active = false
	m.detour_kind = "drac" if is_drac else ("colom" if is_colom else ("estel" if is_estel else "somni"))
	m.detour_entered = false
	if is_drac:
		m.drac_bone_taken = false
		m.drac_dragon_greeted = 0
		drac_cooldown = 0.0
	elif is_colom:
		m.colom_bone_taken = false
		m.colom_doves_greeted = 0
		dove_cooldown = [0.0, 0.0, 0.0]
	elif is_estel:
		m.estel_bone_taken = false
		m.estel_ladders_climbed = 0
		ladder_cooldown = [0.0, 0.0, 0.0]
	else:
		m.somni_bone_taken = false
		droop_t = [0.0, 0.0, 0.0, 0.0]

	# Build solid boundary walls for the detour gallery
	var walls := StaticBody2D.new()
	walls.name = "DetourWalls"
	walls.collision_layer = 1
	var defs := [
		# West wall
		Rect2(o.x - 30.0, o.y - 30.0, 30.0, ROOM_H + 60.0),
		# East wall
		Rect2(o.x + ROOM_W, o.y - 30.0, 30.0, ROOM_H + 60.0),
		# South wall
		Rect2(o.x - 30.0, o.y + ROOM_H, ROOM_W + 60.0, 30.0),
		# North wall (with opening for exit portal)
		Rect2(o.x - 30.0, o.y - 30.0, ROOM_W * 0.4, 30.0),
		Rect2(o.x + ROOM_W * 0.6, o.y - 30.0, ROOM_W * 0.4 + 30.0, 30.0),
	]
	for r: Rect2 in defs:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = r.size
		cs.shape = sh
		cs.position = r.position + r.size * 0.5
		walls.add_child(cs)
	if is_drac:
		# the salamander is stone: nobody walks through him
		var body := CollisionShape2D.new()
		var cap := CapsuleShape2D.new()
		cap.radius = DRAC_BODY_R
		cap.height = DRAC_BODY_LEN
		body.shape = cap
		body.position = o + DRAC_SALAMANDER_POS + DRAC_SALAMANDER_DIR * 10.0
		body.rotation = DRAC_SALAMANDER_DIR.angle() - PI * 0.5
		walls.add_child(body)
		# and the curl of his tail, off to the side of the body
		var tail := CollisionShape2D.new()
		var tc := CircleShape2D.new()
		tc.radius = 30.0
		tail.shape = tc
		tail.position = o + DRAC_SALAMANDER_POS - DRAC_SALAMANDER_DIR * 105.0 - DRAC_SALAMANDER_DIR.orthogonal() * 45.0
		walls.add_child(tail)
	elif is_colom:
		var ped := CollisionShape2D.new()
		var psh := RectangleShape2D.new()
		psh.size = COLOM_PLINTH.size
		ped.shape = psh
		ped.position = o + BONE_POS + COLOM_PLINTH.get_center()
		walls.add_child(ped)
	elif is_estel:
		var cube := CollisionShape2D.new()
		var csh := RectangleShape2D.new()
		csh.size = ESTEL_PLINTH.size
		cube.shape = csh
		cube.position = o + BONE_POS + ESTEL_PLINTH.get_center()
		walls.add_child(cube)
	elif not is_colom and not is_estel:
		# El Somni is a painting: its sky and sea are not for walking on (the
		# door's trigger still reaches over the strip), and its plinth is stone
		var plinth := SOMNI_PLINTH
		plinth.position += o + BONE_POS
		for r: Rect2 in [Rect2(o.x, o.y, ROOM_W, SOMNI_SKY_DEPTH), plinth]:
			var cs := CollisionShape2D.new()
			var sh := RectangleShape2D.new()
			sh.size = r.size
			cs.shape = sh
			cs.position = r.position + r.size * 0.5
			walls.add_child(cs)
	m.add_child(walls)

	# Add visual DetourLayer
	var layer := Node2D.new()
	layer.name = "DetourLayer"
	layer.set_script(load("res://world/detour_layer.gd"))
	# the gallery's floor and its props, under the pair (z 10) and under the
	# rope too (z 5, world/level_build.gd): at 9 every room's floor covered it
	layer.z_index = 4
	m.add_child(layer)
	layer.setup(m)
	m.detour_layer = layer


static func tick(m: Node2D, delta: float) -> void:
	if not is_on(m) or m.frozen or m.auto_walk:
		return
	var dp: Vector2 = m.dog.global_position
	var is_drac: bool = m.detour_kind == "drac" or (not m.detour_active and m.lvl == "street")
	var is_colom: bool = m.detour_kind == "colom" or (not m.detour_active and m.lvl == "reial")
	var is_estel: bool = m.detour_kind == "estel" or (not m.detour_active and m.lvl == "montjuic")

	# Check doorway on street
	if not m.detour_active:
		if m.lvl == "oldtown":
			GoticCastellers.tick(m, delta)
			PilonesRetractils.tick(m, delta)
		if dp.distance_to(m.detour_door_pos) < DOOR_TRIGGER_R:
			enter(m)
		return

	var o: Vector2 = origin_for(m)

	if is_drac:
		# El Drac gallery tick
		# 1. Update The Mosaic Dragon ("El Drac")
		if drac_cooldown > 0.0:
			drac_cooldown = maxf(0.0, drac_cooldown - delta)
		var drac_p: Vector2 = o + DRAC_GREET_POS
		if dp.distance_to(drac_p) < DRAC_GREET_R and drac_cooldown <= 0.0:
			drac_cooldown = 1.0
			m.drac_dragon_greeted += 1
			_play_sfx(m, "star", 1.35)
			m.float_text(dp + Vector2(0.0, -22.0), I18n.t("w_visca_el_drac"), Color(0.95, 0.82, 0.3))

		# 2. Check secret Golden Dragon Bone collection
		var bp: Vector2 = o + BONE_POS
		if not m.drac_bone_taken and dp.distance_to(bp) < 34.0:
			m.drac_bone_taken = true
			_play_sfx(m, "pickup", 1.25)
			m.float_text(bp + Vector2(0.0, -32.0), I18n.t("w_dragon_bone"), Color(1.0, 0.88, 0.2))
			m.feed.say(I18n.t("w_el_drac_the_dragon_bone_masterpiece"), EventFeed.Tone.GOOD)
			Ach.on_gallery_bone(m, "drac")

		# 3. Check exit portal
		if at_exit(o, dp) or at_way_in(o, dp):
			exit(m)
	elif is_colom:
		# El Colom gallery tick
		# 1. Update the pigeons ("Els Coloms")
		for i in range(COLOM_DOVE_OFFSETS.size()):
			if dove_cooldown[i] > 0.0:
				dove_cooldown[i] = maxf(0.0, dove_cooldown[i] - delta)
			var dove_p: Vector2 = o + COLOM_DOVE_OFFSETS[i]
			if dp.distance_to(dove_p) < 36.0 and dove_cooldown[i] <= 0.0:
				dove_cooldown[i] = 1.0
				m.colom_doves_greeted += 1
				_play_sfx(m, "boop", 1.0 + i * 0.1)
				m.float_text(dp + Vector2(0.0, -22.0), I18n.t("w_coo_pigeon"), Color(0.9, 0.95, 1.0))

		# 2. Check secret Golden Cubist Bone collection
		var bp: Vector2 = o + BONE_POS
		if not m.colom_bone_taken and dp.distance_to(bp) < COLOM_BONE_R:
			m.colom_bone_taken = true
			_play_sfx(m, "pickup", 1.25)
			m.float_text(bp + Vector2(0.0, -32.0), I18n.t("w_cubist_bone"), Color(1.0, 0.88, 0.2))
			m.feed.say(I18n.t("w_el_colom_the_cubist_bone_masterpiece"), EventFeed.Tone.GOOD)
			Ach.on_gallery_bone(m, "colom")

		# 3. Check exit portal
		if at_exit(o, dp):
			exit(m)
	elif is_estel:
		# L'Estel gallery tick
		# 1. Update the Hop Trails
		for i in range(LADDER_OFFSETS.size()):
			if ladder_cooldown[i] > 0.0:
				ladder_cooldown[i] = maxf(0.0, ladder_cooldown[i] - delta)
			var lp: Vector2 = o + LADDER_OFFSETS[i]
			if dp.distance_to(lp) < 36.0 and ladder_cooldown[i] <= 0.0:
				ladder_cooldown[i] = 1.0
				m.estel_ladders_climbed += 1
				_play_sfx(m, "star", 1.25 + i * 0.15)
				m.float_text(dp + Vector2(0.0, -22.0), I18n.t("w_hop_hop_hop"), Color(1.0, 0.9, 0.3))

		# 2. Check secret Golden Star Bone collection
		var bp: Vector2 = o + BONE_POS
		if not m.estel_bone_taken and dp.distance_to(bp) < ESTEL_BONE_R:
			m.estel_bone_taken = true
			_play_sfx(m, "pickup", 1.30)
			m.float_text(bp + Vector2(0.0, -32.0), I18n.t("w_star_bone"), Color(1.0, 0.88, 0.2))
			m.feed.say(I18n.t("w_l_estel_the_star_bone_to_the_stars"), EventFeed.Tone.GOOD)
			Ach.on_gallery_bone(m, "estel")

		# 3. Check exit portal
		if at_exit(o, dp):
			exit(m)
	else:
		# El Somni gallery tick
		# 1. Update melting lampposts droop physics
		var leash_pts: Array[Vector2] = m.leash.pts if m.leash != null else []
		for i in range(LAMP_OFFSETS.size()):
			var lp: Vector2 = o + LAMP_OFFSETS[i]
			var near := false
			if dp.distance_to(lp) < 40.0:
				near = true
			elif m.human != null and m.human.global_position.distance_to(lp) < 45.0:
				near = true
			else:
				for p: Vector2 in leash_pts:
					if p.distance_to(lp) < 28.0:
						near = true
						break
			if near:
				droop_t[i] = minf(1.0, droop_t[i] + delta * 6.0)
			else:
				droop_t[i] = maxf(0.0, droop_t[i] - delta * 2.5)

		# 2. Check secret Golden Dream Bone collection
		var bp: Vector2 = o + BONE_POS
		if not m.somni_bone_taken and dp.distance_to(bp) < SOMNI_BONE_R:
			m.somni_bone_taken = true
			_play_sfx(m, "pickup", 1.25)
			m.float_text(bp + Vector2(0.0, -32.0), I18n.t("w_dream_bone"), Color(1.0, 0.88, 0.2))
			m.feed.say(I18n.t("w_the_dream_bone_finders_keepers"), EventFeed.Tone.GOOD)
			Ach.on_gallery_bone(m, "somni")

		# 3. Check exit portal
		if at_exit(o, dp):
			exit(m)


# A gallery is indoors and lit: in here the walk's sky (the night's blue, a
# storm's grey) gives way to warm lamplight and the weather stays outside,
# as under the metro's roof (systems/metro.gd). Leaving puts the sky back.
const INDOOR_TINT := Color(1.0, 0.97, 0.90)


# The way out is the gap in the north wall, not just a circle in front of it:
# she used to be able to walk up the gap's sides past the circle and stand in
# the doorway, or on through it into nothing.
# El Drac's has the door she came in by as well, drawn open in the south wall:
# she stood in it and nothing happened.
const DRAC_WAY_IN_HALF := 46.0
const DRAC_WAY_IN_DEPTH := 26.0


static func at_way_in(o: Vector2, dp: Vector2) -> bool:
	return dp.y > o.y + ROOM_H - DRAC_WAY_IN_DEPTH and absf(dp.x - o.x - ROOM_W * 0.5) < DRAC_WAY_IN_HALF


static func at_exit(o: Vector2, dp: Vector2) -> bool:
	if dp.distance_to(o + ROOM_EXIT) < EXIT_TRIGGER_R:
		return true
	return dp.y < o.y + EXIT_GAP_DEPTH and dp.x > o.x + ROOM_W * 0.4 - 20.0 and dp.x < o.x + ROOM_W * 0.6 + 20.0


static func light_indoors(m: Node2D) -> void:
	if m.night_cm != null:
		m.night_cm.color = INDOOR_TINT
	if m.weather_fx != null:
		m.weather_fx.visible = false


static func light_outdoors(m: Node2D) -> void:
	if m.weather_fx != null:
		m.weather_fx.visible = true
		m.weather_fx.modulate.a = 1.0
	m.apply_sky()


static func enter(m: Node2D) -> void:
	m.detour_active = true
	m.detour_entered = true
	light_indoors(m)
	m.dog.velocity = Vector2.ZERO
	m.human.velocity = Vector2.ZERO

	var o: Vector2 = origin_for(m)
	var is_estel: bool = m.detour_kind == "estel"

	# La Rambla's crowd steers by the walk's edges, which in here are the
	# room's walls: left alone it would walk in after her. It stays out on
	# the street (main skips the crowd while a room is open, and fills it in
	# again round the camera once she is back out).
	for g: String in ["tourists", "pickpockets"]:
		for n: Node in m.get_tree().get_nodes_in_group(g):
			n.queue_free()

	# Move pair inside gallery
	m.dog.global_position = o + ROOM_ENTRY
	m.human.global_position = o + ROOM_ENTRY + Vector2(0.0, 56.0)
	if m.leash != null:
		m.leash.resnap()

	m.cam_x_now = o.x + ROOM_W * 0.5
	m.cam.position = Vector2(m.cam_x_now, o.y + ROOM_H * 0.5)
	m.cam.reset_smoothing()

	_play_sfx(m, "ui", 0.95)
	if m.detour_kind == "drac":
		m.feed.say(I18n.t("w_el_drac_the_modernisme_gallery"), EventFeed.Tone.LOUD)
		m.float_text(m.dog.global_position + Vector2(0.0, -36.0), I18n.t("w_welcome_to_el_drac"), Color(1.0, 0.92, 0.7), m.POP_SAY)
	elif m.detour_kind == "colom":
		m.feed.say(I18n.t("w_el_colom_the_cubist_gallery"), EventFeed.Tone.LOUD)
		m.float_text(m.dog.global_position + Vector2(0.0, -36.0), I18n.t("w_welcome_to_el_colom"), Color(1.0, 0.92, 0.7), m.POP_SAY)
	elif is_estel:
		m.feed.say(I18n.t("w_l_estel_the_star_gallery"), EventFeed.Tone.LOUD)
		m.float_text(m.dog.global_position + Vector2(0.0, -36.0), I18n.t("w_welcome_to_l_estel"), Color(1.0, 0.92, 0.7), m.POP_SAY)
	else:
		m.feed.say(I18n.t("w_el_somni_the_dream_gallery"), EventFeed.Tone.LOUD)
		m.float_text(m.dog.global_position + Vector2(0.0, -36.0), I18n.t("w_welcome_to_el_somni"), Color(1.0, 0.92, 0.7), m.POP_SAY)


static func exit(m: Node2D) -> void:
	m.detour_active = false
	light_outdoors(m)
	m.dog.velocity = Vector2.ZERO
	m.human.velocity = Vector2.ZERO

	# Return to street outside gallery
	m.dog.global_position = m.detour_return_pos
	m.human.global_position = m.detour_return_pos + Vector2(0.0, 48.0)
	if m.leash != null:
		m.leash.resnap()

	m.cam_x_now = 640.0
	m.cam.position = m.dog.global_position
	m.cam.reset_smoothing()

	_play_sfx(m, "ui", 1.05)
	if m.detour_kind == "drac":
		m.feed.say(I18n.t("w_back_out_on_la_rambla"), EventFeed.Tone.PLAIN)
	elif m.detour_kind == "colom":
		m.feed.say(I18n.t("w_back_out_on_placa_reial"), EventFeed.Tone.PLAIN)
	elif m.detour_kind == "estel":
		m.feed.say(I18n.t("w_back_out_on_montjuic"), EventFeed.Tone.PLAIN)
	else:
		m.feed.say(I18n.t("w_back_out_on_el_gotic"), EventFeed.Tone.PLAIN)


static func cam_x(m: Node2D) -> float:
	var o: Vector2 = origin_for(m)
	var hw: float = m.get_viewport_rect().size.x / (2.0 * m.cam.zoom.x)
	var lo: float = o.x + 40.0
	var hi: float = o.x + ROOM_W - 40.0
	if hi - lo <= hw * 2.0:
		return (lo + hi) * 0.5
	return clampf(m.dog.global_position.x, lo + hw, hi - hw)


static func walk_edges(m: Node2D, _y: float) -> Vector2:
	var o: Vector2 = origin_for(m)
	return Vector2(o.x + 60.0, o.x + ROOM_W - 60.0)


# --- main's walk hooks (main.WALK_MODULES): El Gòtic's picture, in world/gotic.gd

# the alley, up to the gate
# The plaça past the gate is paved stone from wall to wall, not the lawn a
# park's dog run would be: only the earth of its tree pits, planters and
# shrubs is soft. The street and the galleries fall through to main.
static func surface(m: Node2D, p: Vector2) -> int:
	return Surfaces.paved_past_gate(m, p, LevelBuild.placa_trees(m))


static func draw_cross_section(m: Node2D, wc: Object, top: float, bottom: float, ctop: float, vt: float, vb: float) -> void:
	if m.detour_active:
		return
	Gotic.draw_cross_section(m, wc, top, bottom, ctop, vt, vb)


static func draw_edge_layer(m: Node2D, c: Object, vt: float, vb: float) -> void:
	if m.detour_active:
		return
	Gotic.draw_edge_layer(m, c, vt, vb)


static func draw_live(m: Node2D, wc: ShapeBatch, vt: float, vb: float) -> void:
	if m.detour_active:
		return
	if m.scooter:
		m.scooter.draw(m, wc, vt, vb)
	Gotic.draw_live(m, wc, maxf(vt, m.GATE_Y - 30.0), vb)
	PilonesRetractils.draw(m, wc, vt, vb)


static func night_fronts(m: Node2D) -> Array[Dictionary]:
	return Gotic.night_fronts(m)


# the Pont del Bisbe over the alley, above everyone
static func covers(m: Node2D) -> Array:
	if m.lvl != "oldtown":
		return []
	var e: Vector2 = m.walk_edges(LevelBuild.GOTIC_BRIDGE_Y)
	return [Rect2(e.x - 30.0, LevelBuild.GOTIC_BRIDGE_Y - 40.0, e.y - e.x + 60.0, 80.0)]


static func draw_cover(m: Node2D, b: ShapeBatch, _i: int) -> void:
	Gotic.draw_bridge(b, LevelBuild.GOTIC_BRIDGE_Y, m.walk_edges(LevelBuild.GOTIC_BRIDGE_Y))


# El Gòtic's plaça sits in the same roofscape as the alleys
static func draw_freedom(m: Node2D, c: Object) -> void:
	m._draw_freedom_beyond(c)
	Gotic.draw_roofs_round_placa(m, c)
	m._draw_placa(c)


# the posts down the alley are the old town's cast-iron bollards
static func draw_column(m: Node2D, _wc: ShapeBatch, p: Vector2) -> void:
	m._draw_bollard(p)


# the plaça's fountain draws with the plaça
static func draw_fountain(_m: Node2D, _f: Vector2) -> void:
	pass


static func on_bark(m: Node2D, pos: Vector2 = Vector2.ZERO) -> void:
	if not is_on(m) or m.frozen:
		return
	if not m.detour_active and m.lvl == "oldtown":
		GoticCastellers.on_bark(m, pos)
		PilonesRetractils.on_bark(m, pos)

