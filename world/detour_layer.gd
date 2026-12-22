extends Node2D

const DetourScript := preload("res://systems/detour.gd")
const Panot := preload("res://world/panot.gd")

var main: Node2D

# Shared & Dalí ("El Somni") palette
const C_SAND := Color(0.90, 0.80, 0.58)
const C_DUNE := Color(0.84, 0.72, 0.50)
const C_SHADOW := Color(0.18, 0.14, 0.32, 0.38)
const C_BRONZE := Color(0.38, 0.28, 0.20)
const C_BRONZE_HI := Color(0.62, 0.48, 0.32)
const C_CLOCK := Color(0.96, 0.94, 0.88)
const C_CLOCK_GOLD := Color(0.85, 0.70, 0.25)
const C_PLINTH := Color(0.20, 0.20, 0.24)
const C_VELVET := Color(0.14, 0.22, 0.45)
const C_GOLD := Color(1.0, 0.88, 0.25)
const C_CARPET := Color(0.72, 0.12, 0.18)
const C_CARPET_GOLD := Color(0.92, 0.78, 0.25)
const C_BANNER := Color(0.55, 0.10, 0.16)
const C_BRASS := Color(0.88, 0.74, 0.32)

# L'Estel primary palette (after Miró's general style)
const C_WHITE := Color(0.97, 0.97, 0.95)
const C_BLACK := Color(0.10, 0.10, 0.12)
const C_RED := Color(0.88, 0.18, 0.14)
const C_BLUE := Color(0.10, 0.30, 0.76)
const C_YELLOW := Color(0.98, 0.82, 0.12)

# El Colom analytical cubist palette (after Picasso's general style)
const C_OCHRE := Color(0.82, 0.64, 0.38)
const C_SLATE := Color(0.36, 0.40, 0.44)
const C_TERRACOTTA := Color(0.72, 0.34, 0.22)
const C_UMBER := Color(0.38, 0.26, 0.18)
const C_CREAM := Color(0.92, 0.88, 0.80)
const C_CHARCOAL := Color(0.18, 0.18, 0.20)

# Gaudí ("El Drac") Modernisme & Trencadís palette
const C_TRENCADIS_WHITE := Color(0.96, 0.95, 0.92)
const C_TRENCADIS_BLUE := Color(0.12, 0.32, 0.72)
const C_TRENCADIS_GREEN := Color(0.24, 0.58, 0.32)
const C_TRENCADIS_GOLD := Color(0.95, 0.78, 0.22)
const C_TRENCADIS_ORANGE := Color(0.92, 0.48, 0.18)
const C_TRENCADIS_RED := Color(0.82, 0.20, 0.22)
const C_WROUGHT_IRON := Color(0.16, 0.18, 0.18)
const C_SANDSTONE := Color(0.84, 0.78, 0.68)
const C_ROOF_TILE := Color(0.68, 0.42, 0.32)


const REDRAW_STEP := 1.0 / 30.0
var _redraw_t := REDRAW_STEP
var _was_visible := false


func setup(m: Node2D) -> void:
	main = m


func _process(delta: float) -> void:
	if main == null:
		return
	var cy: float = main.cam.position.y
	var door_y: float = main.detour_door_pos.y if main.detour_door_pos != Vector2.ZERO else DetourScript.STREET_DOOR_Y
	var near_door := absf(cy - door_y) < 650.0
	var o: Vector2 = DetourScript.origin_for(main)
	var near_room := absf(cy - (o.y + DetourScript.ROOM_H * 0.5)) < 700.0
	if main.detour_active or near_door or near_room:
		if not _was_visible or AnimClock.frame_clock:
			_was_visible = true
			_redraw_t = 0.0
			queue_redraw()
			return
		_redraw_t += delta
		if _redraw_t >= REDRAW_STEP:
			_redraw_t = 0.0
			queue_redraw()
	else:
		_was_visible = false
		_redraw_t = REDRAW_STEP


func _draw() -> void:
	if main == null:
		return
	var b := ShapeBatch.new(self)
	b.lod = true
	var t: float = AnimClock.msec() / 1000.0

	# 1. STREET ENTRANCE (El Gòtic or Montjuïc)
	_draw_street_doorway(b, t)

	# 2. INSIDE THE DETOUR GALLERY
	var o: Vector2 = DetourScript.origin_for(main)
	if main.detour_active or absf(main.cam.position.y - (o.y + DetourScript.ROOM_H * 0.5)) < 700.0:
		if main.detour_kind == "drac":
			_draw_drac_gallery(b, t)
		elif main.detour_kind == "colom":
			_draw_colom_gallery(b, t)
		elif main.detour_kind == "estel":
			_draw_estel_gallery(b, t)
		else:
			_draw_somni_gallery(b, t)

	b.flush()
	_draw_labels()


# El Drac's banner: where it hangs from the door, and how wide
const DRAC_BANNER_AT := Vector2(52.0, -56.0)
const DRAC_BANNER_W := 140.0


func _draw_street_doorway(b: ShapeBatch, _t: float) -> void:
	var dp: Vector2 = main.detour_door_pos
	if dp == Vector2.ZERO:
		return

	var is_drac: bool = main.detour_kind == "drac" or main.lvl == "street"
	var is_colom: bool = main.detour_kind == "colom" or main.lvl == "reial"
	var is_estel: bool = main.detour_kind == "estel" or main.lvl == "montjuic"

	if is_drac:
		# Parabolic catenary stone archway on La Rambla building wall
		var door_rect := Rect2(dp.x - 34.0, dp.y - 48.0, 48.0, 96.0)
		b.rect(door_rect, C_SANDSTONE)
		# Modernisme undulating curved sandstone trim
		b.rect(Rect2(dp.x - 34.0, dp.y - 48.0, 6.0, 96.0), C_TRENCADIS_GOLD)
		b.rect(Rect2(dp.x - 28.0, dp.y - 48.0, 4.0, 96.0), C_TRENCADIS_GREEN)
		b.rect(Rect2(dp.x - 24.0, dp.y - 48.0, 4.0, 96.0), C_TRENCADIS_BLUE)
		b.rect(Rect2(dp.x - 20.0, dp.y - 46.0, 32.0, 92.0), Color(0.12, 0.12, 0.14))

		# Wrought-iron serpentine gate scrolls
		for gy: float in [-32.0, -12.0, 8.0, 28.0]:
			b.line(dp + Vector2(-18.0, gy), dp + Vector2(10.0, gy + 4.0), C_WROUGHT_IRON, 1.8)
			b.circle(dp + Vector2(-4.0, gy + 2.0), 3.0, C_WROUGHT_IRON)

		# Warm amber lantern light spill
		var glow := PackedVector2Array([
			dp + Vector2(10.0, -44.0),
			dp + Vector2(62.0, -32.0),
			dp + Vector2(62.0, 32.0),
			dp + Vector2(10.0, 44.0),
		])
		b.polygon(glow, Color(1.0, 0.90, 0.65, 0.28))

		# Trencadís mosaic tiled carpet runner with diamond mosaic shards
		var carpet_rect := Rect2(dp.x + 8.0, dp.y - 18.0, 48.0, 36.0)
		b.rect(carpet_rect, C_SANDSTONE)
		b.line(carpet_rect.position, carpet_rect.position + Vector2(carpet_rect.size.x, 0.0), C_TRENCADIS_BLUE, 2.2)
		b.line(carpet_rect.position + Vector2(0.0, carpet_rect.size.y), carpet_rect.end, C_TRENCADIS_BLUE, 2.2)
		for mx in range(3):
			var cx := carpet_rect.position.x + 10.0 + float(mx) * 14.0
			b.circle(Vector2(cx, carpet_rect.position.y + 10.0), 3.2, C_TRENCADIS_GOLD)
			b.circle(Vector2(cx, carpet_rect.position.y + 26.0), 3.2, C_TRENCADIS_GREEN)

		# Brass stanchions and emerald/gold cord
		for sy: float in [-24.0, 24.0]:
			var sp := dp + Vector2(50.0, sy)
			b.rect(Rect2(sp + Vector2(-3.0, -1.0), Vector2(7.0, 4.0)), Color(0.0, 0.0, 0.0, 0.25))
			b.circle(sp + Vector2(0.0, -12.0), 3.5, C_BRASS)
			b.line(sp + Vector2(0.0, -12.0), sp + Vector2(0.0, 2.0), C_BRASS, 2.4)
		b.line(dp + Vector2(50.0, -22.0), dp + Vector2(54.0, 0.0), C_TRENCADIS_GREEN, 2.4)
		b.line(dp + Vector2(54.0, 0.0), dp + Vector2(50.0, 22.0), C_TRENCADIS_GREEN, 2.4)

		# Easel displaying mosaic dragon study artwork
		var easel_p := dp + Vector2(64.0, 38.0)
		b.rect(Rect2(easel_p + Vector2(-8.0, -12.0), Vector2(16.0, 24.0)), C_SANDSTONE)
		b.rect(Rect2(easel_p + Vector2(-7.0, -11.0), Vector2(14.0, 22.0)), C_TRENCADIS_BLUE)
		_draw_dragon_icon(b, easel_p + Vector2(0.0, 1.0), 5.5)

		# Gallery host in 1900s newsboy cap & brown modernisme vest
		var gp := dp + Vector2(40.0, -38.0)
		b.circle(gp + Vector2(1.0, 2.0), 7.0, Color(0.0, 0.0, 0.0, 0.20))
		b.rect(Rect2(gp + Vector2(-5.0, -10.0), Vector2(10.0, 16.0)), C_CREAM)
		b.rect(Rect2(gp + Vector2(-4.0, -9.0), Vector2(8.0, 14.0)), Color(0.38, 0.26, 0.18)) # Brown vest
		b.circle(gp + Vector2(0.0, -16.0), 5.5, Color(0.92, 0.78, 0.65)) # Face
		b.circle(gp + Vector2(0.0, -19.0), 6.5, Color(0.24, 0.22, 0.20)) # Newsboy cap
		b.rect(Rect2(gp + Vector2(4.0, -6.0), Vector2(6.0, 8.0)), C_TRENCADIS_GOLD) # Exhibition brochure

		# Overhead modernisme curved banner, wide enough for its words and
		# reaching over the promenade, not the road
		var bp := dp + DRAC_BANNER_AT
		var hw := DRAC_BANNER_W * 0.5
		b.rect(Rect2(bp + Vector2(-hw, -14.0), Vector2(hw * 2.0, 28.0)), C_SANDSTONE)
		b.rect(Rect2(bp + Vector2(-hw - 2.0, -15.0), Vector2(hw * 2.0 + 4.0, 2.2)), C_TRENCADIS_GOLD)
		b.rect(Rect2(bp + Vector2(-hw - 2.0, 13.0), Vector2(hw * 2.0 + 4.0, 2.2)), C_WROUGHT_IRON)
	elif is_colom:
		# Neoclassical portico archway in Plaça Reial arcade
		var door_rect := Rect2(dp.x - 34.0, dp.y - 48.0, 48.0, 96.0)
		b.rect(door_rect, C_CREAM)
		# Cubist fragmented frame accents
		b.rect(Rect2(dp.x - 34.0, dp.y - 48.0, 6.0, 96.0), C_TERRACOTTA)
		b.rect(Rect2(dp.x - 28.0, dp.y - 48.0, 4.0, 96.0), C_OCHRE)
		b.rect(Rect2(dp.x - 24.0, dp.y - 48.0, 4.0, 96.0), C_SLATE)
		b.rect(Rect2(dp.x - 20.0, dp.y - 46.0, 32.0, 92.0), Color(0.14, 0.12, 0.12))

		# Warm golden interior light spill
		var glow := PackedVector2Array([
			dp + Vector2(10.0, -44.0),
			dp + Vector2(62.0, -32.0),
			dp + Vector2(62.0, 32.0),
			dp + Vector2(10.0, 44.0),
		])
		b.polygon(glow, Color(1.0, 0.92, 0.75, 0.26))

		# Terracotta runner with charcoal borders
		var carpet_rect := Rect2(dp.x + 8.0, dp.y - 18.0, 48.0, 36.0)
		b.rect(carpet_rect, C_TERRACOTTA)
		b.line(carpet_rect.position, carpet_rect.position + Vector2(carpet_rect.size.x, 0.0), C_CHARCOAL, 2.2)
		b.line(carpet_rect.position + Vector2(0.0, carpet_rect.size.y), carpet_rect.end, C_CHARCOAL, 2.2)

		# Brass stanchions and blue cord
		for sy: float in [-24.0, 24.0]:
			var sp := dp + Vector2(50.0, sy)
			b.rect(Rect2(sp + Vector2(-3.0, -1.0), Vector2(7.0, 4.0)), Color(0.0, 0.0, 0.0, 0.25))
			b.circle(sp + Vector2(0.0, -12.0), 3.5, C_BRASS)
			b.line(sp + Vector2(0.0, -12.0), sp + Vector2(0.0, 2.0), C_BRASS, 2.4)
		b.line(dp + Vector2(50.0, -22.0), dp + Vector2(54.0, 0.0), C_BLUE, 2.4)
		b.line(dp + Vector2(54.0, 0.0), dp + Vector2(50.0, 22.0), C_BLUE, 2.4)

		# Easel displaying a faceted pigeon
		var easel_p := dp + Vector2(64.0, 38.0)
		b.rect(Rect2(easel_p + Vector2(-8.0, -12.0), Vector2(16.0, 24.0)), C_CREAM)
		b.rect(Rect2(easel_p + Vector2(-7.0, -11.0), Vector2(14.0, 22.0)), C_TERRACOTTA)
		_draw_dove_icon(b, easel_p + Vector2(0.0, 1.0), 5.5)

		# Greeter in striped blue/white Breton sailor shirt (marinière) & dark beret
		var gp := dp + Vector2(40.0, -38.0)
		b.circle(gp + Vector2(1.0, 2.0), 7.0, Color(0.0, 0.0, 0.0, 0.20))
		b.rect(Rect2(gp + Vector2(-5.0, -10.0), Vector2(10.0, 16.0)), C_WHITE)
		for si in range(4):
			b.line(gp + Vector2(-5.0, -9.0 + float(si) * 4.0), gp + Vector2(5.0, -9.0 + float(si) * 4.0), C_BLUE, 1.6)
		b.circle(gp + Vector2(0.0, -16.0), 5.5, Color(0.92, 0.78, 0.65)) # Face
		b.circle(gp + Vector2(0.0, -19.0), 6.5, C_CHARCOAL) # Dark artist beret
		b.rect(Rect2(gp + Vector2(4.0, -6.0), Vector2(6.0, 8.0)), C_OCHRE) # Catalogue

		# Overhead banner
		var bp := dp + Vector2(26.0, -56.0)
		b.rect(Rect2(bp + Vector2(-44.0, -14.0), Vector2(88.0, 28.0)), C_CREAM)
		b.rect(Rect2(bp + Vector2(-46.0, -15.0), Vector2(92.0, 2.2)), C_TERRACOTTA)
		b.rect(Rect2(bp + Vector2(-46.0, 13.0), Vector2(92.0, 2.2)), C_CHARCOAL)
	elif is_estel:
		# Crisp white modernist pavilion gateway on Montjuïc terrace
		var door_rect := Rect2(dp.x - 34.0, dp.y - 48.0, 48.0, 96.0)
		b.rect(door_rect, C_WHITE)
		b.rect(Rect2(dp.x - 34.0, dp.y - 48.0, 4.0, 96.0), C_RED)
		b.rect(Rect2(dp.x - 30.0, dp.y - 48.0, 4.0, 96.0), C_YELLOW)
		b.rect(Rect2(dp.x - 26.0, dp.y - 48.0, 4.0, 96.0), C_BLUE)
		b.rect(Rect2(dp.x - 22.0, dp.y - 46.0, 34.0, 92.0), Color(0.12, 0.12, 0.14))

		# Warm golden interior light spill
		var glow := PackedVector2Array([
			dp + Vector2(10.0, -44.0),
			dp + Vector2(62.0, -32.0),
			dp + Vector2(62.0, 32.0),
			dp + Vector2(10.0, 44.0),
		])
		b.polygon(glow, Color(1.0, 0.95, 0.80, 0.26))

		# Red carpet runner with black border
		var carpet_rect := Rect2(dp.x + 8.0, dp.y - 18.0, 48.0, 36.0)
		b.rect(carpet_rect, C_RED)
		b.line(carpet_rect.position, carpet_rect.position + Vector2(carpet_rect.size.x, 0.0), C_BLACK, 2.2)
		b.line(carpet_rect.position + Vector2(0.0, carpet_rect.size.y), carpet_rect.end, C_BLACK, 2.2)

		# Brass stanchions and ultramarine blue velvet rope
		for sy: float in [-24.0, 24.0]:
			var sp := dp + Vector2(50.0, sy)
			b.rect(Rect2(sp + Vector2(-3.0, -1.0), Vector2(7.0, 4.0)), Color(0.0, 0.0, 0.0, 0.25))
			b.circle(sp + Vector2(0.0, -12.0), 3.5, C_BRASS)
			b.line(sp + Vector2(0.0, -12.0), sp + Vector2(0.0, 2.0), C_BRASS, 2.4)
		b.line(dp + Vector2(50.0, -22.0), dp + Vector2(54.0, 0.0), C_BLUE, 2.4)
		b.line(dp + Vector2(54.0, 0.0), dp + Vector2(50.0, 22.0), C_BLUE, 2.4)

		# Sandwich board easel
		var easel_p := dp + Vector2(64.0, 38.0)
		b.rect(Rect2(easel_p + Vector2(-8.0, -12.0), Vector2(16.0, 24.0)), C_WHITE)
		b.rect(Rect2(easel_p + Vector2(-7.0, -11.0), Vector2(14.0, 22.0)), C_BLACK)

		# Gallery Greeter in stylish black coat & white artist beret
		var gp := dp + Vector2(40.0, -38.0)
		b.circle(gp + Vector2(1.0, 2.0), 7.0, Color(0.0, 0.0, 0.0, 0.20))
		b.rect(Rect2(gp + Vector2(-5.0, -10.0), Vector2(10.0, 16.0)), C_BLACK)
		b.circle(gp + Vector2(0.0, -16.0), 5.5, Color(0.92, 0.78, 0.65)) # Face
		b.circle(gp + Vector2(0.0, -19.0), 6.5, C_WHITE) # White artist beret
		b.rect(Rect2(gp + Vector2(4.0, -6.0), Vector2(6.0, 8.0)), C_YELLOW) # Catalogue

		# Overhead hanging banner
		var bp := dp + Vector2(26.0, -56.0)
		b.rect(Rect2(bp + Vector2(-44.0, -14.0), Vector2(88.0, 28.0)), C_WHITE)
		b.rect(Rect2(bp + Vector2(-46.0, -15.0), Vector2(92.0, 2.2)), C_RED)
		b.rect(Rect2(bp + Vector2(-46.0, 13.0), Vector2(92.0, 2.2)), C_BLUE)
	else:
		# Carved Gothic sandstone portal set cleanly into the alley wall (clearing the wallcat ledge below)
		var stone_outer := Color(0.56, 0.51, 0.44)
		var stone_inner := Color(0.68, 0.62, 0.54)
		var stone_trim := Color(0.76, 0.70, 0.62)
		b.rect(Rect2(dp.x - 14.0, dp.y - 38.0, 28.0, 76.0), stone_outer)
		b.rect(Rect2(dp.x - 11.0, dp.y - 35.0, 25.0, 70.0), stone_inner)
		b.line(Vector2(dp.x + 14.0, dp.y - 38.0), Vector2(dp.x + 14.0, dp.y + 38.0), stone_trim, 2.0)
		b.rect(Rect2(dp.x - 8.0, dp.y - 30.0, 22.0, 60.0), Color(0.12, 0.10, 0.11))
		# Stone threshold step projecting under the carpet runner
		b.rect(Rect2(dp.x + 14.0, dp.y - 24.0, 8.0, 48.0), stone_inner)
		b.line(Vector2(dp.x + 22.0, dp.y - 24.0), Vector2(dp.x + 22.0, dp.y + 24.0), stone_trim, 1.8)
		# Warm golden interior light spill
		var glow := PackedVector2Array([
			dp + Vector2(14.0, -30.0),
			dp + Vector2(58.0, -24.0),
			dp + Vector2(58.0, 24.0),
			dp + Vector2(14.0, 30.0),
		])
		b.polygon(glow, Color(1.0, 0.88, 0.55, 0.22))

		# Red carpet runner leading out onto pavement
		var carpet_rect := Rect2(dp.x + 12.0, dp.y - 18.0, 42.0, 36.0)
		b.rect(carpet_rect, C_CARPET)
		b.line(carpet_rect.position, carpet_rect.position + Vector2(carpet_rect.size.x, 0.0), C_CARPET_GOLD, 2.0)
		b.line(carpet_rect.position + Vector2(0.0, carpet_rect.size.y), carpet_rect.end, C_CARPET_GOLD, 2.0)

		# Brass stanchions and velvet rope
		for sy: float in [-24.0, 24.0]:
			var sp := dp + Vector2(48.0, sy)
			b.rect(Rect2(sp + Vector2(-3.0, -1.0), Vector2(7.0, 4.0)), Color(0.0, 0.0, 0.0, 0.25))
			b.circle(sp + Vector2(0.0, -12.0), 3.5, C_BRASS)
			b.line(sp + Vector2(0.0, -12.0), sp + Vector2(0.0, 2.0), C_BRASS, 2.4)
		b.line(dp + Vector2(48.0, -22.0), dp + Vector2(52.0, 0.0), C_CARPET, 2.2)
		b.line(dp + Vector2(52.0, 0.0), dp + Vector2(48.0, 22.0), C_CARPET, 2.2)

		# Sandwich board easel
		var easel_p := dp + Vector2(62.0, 38.0)
		b.rect(Rect2(easel_p + Vector2(-19.0, -12.0), Vector2(38.0, 24.0)), Color(0.24, 0.18, 0.12))
		b.rect(Rect2(easel_p + Vector2(-17.0, -10.0), Vector2(34.0, 20.0)), Color(0.10, 0.10, 0.12))

		# Gallery Greeter in stylish beret
		var gp := dp + Vector2(38.0, -38.0)
		b.circle(gp + Vector2(1.0, 2.0), 7.0, Color(0.0, 0.0, 0.0, 0.20))
		b.rect(Rect2(gp + Vector2(-5.0, -10.0), Vector2(10.0, 16.0)), Color(0.18, 0.22, 0.32)) # Navy blazer
		b.circle(gp + Vector2(0.0, -16.0), 5.5, Color(0.92, 0.78, 0.65)) # Face
		b.circle(gp + Vector2(0.0, -19.0), 6.5, Color(0.48, 0.12, 0.18)) # Burgundy beret
		b.rect(Rect2(gp + Vector2(4.0, -6.0), Vector2(6.0, 8.0)), Color(0.98, 0.96, 0.90))

		# Overhead hanging banner
		var bp := dp + Vector2(26.0, -56.0)
		b.rect(Rect2(bp + Vector2(-64.0, -14.0), Vector2(128.0, 28.0)), C_BANNER)
		b.rect(Rect2(bp + Vector2(-66.0, -15.0), Vector2(132.0, 2.0)), C_CARPET_GOLD)
		b.rect(Rect2(bp + Vector2(-66.0, 13.0), Vector2(132.0, 2.0)), C_CARPET_GOLD)


# --- INSIDE L'ESTEL GALLERY (Joan Miró Homage) ---
# L'Estel's building: white walls with a hand-drawn black line along them,
# a faint grid of floor tiles, and beyond the walls Montjuic's night full of
# small stars, so no garden shows round the room. The doorway out has its
# leaves painted red and blue and the night through it. Built once and
# replayed (_estel_static); the room's art is drawn over it each frame.
const ESTEL_BEYOND := Color(0.06, 0.10, 0.26)
const ESTEL_WALL_T := 40.0
const ESTEL_SURROUND := 320.0

var _estel_static: ShapeBatch = null


func _build_estel_static(b: ShapeBatch, o: Vector2) -> void:
	var rw: float = DetourScript.ROOM_W
	var rh: float = DetourScript.ROOM_H
	var s := ESTEL_SURROUND
	var wt := ESTEL_WALL_T
	var exit_lo := rw * 0.4
	var exit_hi := rw * 0.6
	b.rect(Rect2(o.x - s, o.y - s, rw + s * 2.0, s), ESTEL_BEYOND)
	b.rect(Rect2(o.x - s, o.y + rh, rw + s * 2.0, s), ESTEL_BEYOND)
	b.rect(Rect2(o.x - s, o.y, s, rh), ESTEL_BEYOND)
	b.rect(Rect2(o.x + rw, o.y, s, rh), ESTEL_BEYOND)
	for k in range(60):
		var a := float(k) * 2.39996
		var d := 60.0 + fmod(float(k) * 37.7, s - 70.0)
		var sp := o + Vector2(rw, rh) * 0.5 + Vector2(cos(a) * (rw * 0.5 + d), sin(a) * (rh * 0.5 + d))
		b.circle(sp, 1.0 + float(k % 3) * 0.5, Color(1.0, 0.97, 0.85, 0.65))

	# the floor, and its tiles, barely there
	b.rect(Rect2(o, Vector2(rw, rh)), C_WHITE)
	var tile := 66.0
	var x := tile
	while x < rw:
		b.line(o + Vector2(x, 0.0), o + Vector2(x, rh), Color(0.0, 0.0, 0.0, 0.045), 1.5)
		x += tile
	var y := tile
	while y < rh:
		b.line(o + Vector2(0.0, y), o + Vector2(rw, y), Color(0.0, 0.0, 0.0, 0.045), 1.5)
		y += tile

	# the walls, white, their shadow on the floor
	for r: Rect2 in [Rect2(o.x - wt, o.y - wt, exit_lo + wt, wt), Rect2(o.x + exit_hi, o.y - wt, rw - exit_hi + wt, wt),
			Rect2(o.x - wt, o.y, wt, rh), Rect2(o.x + rw, o.y, wt, rh), Rect2(o.x - wt, o.y + rh, rw + wt * 2.0, wt)]:
		b.rect(r, Color(0.86, 0.85, 0.82))
		b.rect(r.grow(-5.0), Color(0.97, 0.96, 0.93))
	b.rect(Rect2(o.x, o.y, rw, 9.0), Color(0.0, 0.0, 0.0, 0.10))
	b.rect(Rect2(o.x, o.y, 9.0, rh), Color(0.0, 0.0, 0.0, 0.10))
	# one black line drawn by hand round the room, never quite straight
	var ring: Array[Vector2] = [Vector2(o.x + exit_lo, o.y), Vector2(o.x, o.y), Vector2(o.x, o.y + rh),
		Vector2(o.x + rw, o.y + rh), Vector2(o.x + rw, o.y), Vector2(o.x + exit_hi, o.y)]
	for k in range(ring.size() - 1):
		var a: Vector2 = ring[k]
		var z: Vector2 = ring[k + 1]
		var n := maxi(3, int(a.distance_to(z) / 40.0))
		var nrm := (z - a).normalized().orthogonal()
		var prev := a
		for j in range(1, n + 1):
			var u := float(j) / float(n)
			var q := a.lerp(z, u) - nrm * (4.0 + sin(u * 9.0 + float(k)) * 2.5)
			b.line(prev, q, C_BLACK, 2.4 + sin(u * 5.0 + float(k)) * 0.8)
			prev = q

	# the doorway: the night through it, its leaves painted red and blue
	var ep: Vector2 = o + DetourScript.ROOM_EXIT
	b.rect(Rect2(o.x + exit_lo, o.y - wt - 30.0, exit_hi - exit_lo, wt + 30.0), ESTEL_BEYOND)
	_draw_miro_star(b, Vector2(ep.x + 26.0, o.y - 30.0), 8.0, C_YELLOW)
	b.glow(Vector2(ep.x, o.y + 6.0), 110.0, Color(1.0, 0.92, 0.55, 0.22))
	b.quad(Vector2(o.x + exit_lo, o.y - 2.0), Vector2(o.x + exit_lo + 12.0, o.y - 2.0),
		Vector2(o.x + exit_lo + 12.0, o.y + 36.0), Vector2(o.x + exit_lo, o.y + 32.0), C_RED)
	b.quad(Vector2(o.x + exit_hi, o.y - 2.0), Vector2(o.x + exit_hi - 12.0, o.y - 2.0),
		Vector2(o.x + exit_hi - 12.0, o.y + 36.0), Vector2(o.x + exit_hi, o.y + 32.0), C_BLUE)
	b.line(Vector2(o.x + exit_lo - 4.0, o.y - 4.0), Vector2(o.x + exit_hi + 4.0, o.y - 4.0), C_BLACK, 3.0)
	b.circle(Vector2(o.x + exit_lo, o.y - 4.0), 6.0, C_YELLOW)
	b.circle(Vector2(o.x + exit_hi, o.y - 4.0), 6.0, C_YELLOW)


func _draw_estel_gallery(b: ShapeBatch, t: float) -> void:
	var o: Vector2 = DetourScript.ESTEL_ORIGIN
	if _estel_static == null:
		_estel_static = ShapeBatch.new()
		_estel_static.lod = true
		_build_estel_static(_estel_static, o)
	_estel_static.append_to(b)

	# 2. Geometric primary field insets
	# Cadmium yellow rectangular field
	b.rect(Rect2(o + Vector2(60.0, 150.0), Vector2(210.0, 190.0)), C_YELLOW)
	# Ultramarine blue organic trapezoid field
	var blue_pts := PackedVector2Array([
		o + Vector2(490.0, 130.0),
		o + Vector2(710.0, 160.0),
		o + Vector2(670.0, 390.0),
		o + Vector2(460.0, 330.0),
	])
	b.polygon(blue_pts, C_BLUE)
	# Vermilion red curved band
	b.rect(Rect2(o + Vector2(220.0, 450.0), Vector2(320.0, 110.0)), C_RED)

	# Bold calligraphic black dividing lines
	b.line(o + Vector2(60.0, 150.0), o + Vector2(270.0, 150.0), C_BLACK, 3.5)
	b.line(o + Vector2(270.0, 150.0), o + Vector2(270.0, 340.0), C_BLACK, 3.5)
	b.line(o + Vector2(490.0, 130.0), o + Vector2(460.0, 330.0), C_BLACK, 3.5)
	b.line(o + Vector2(220.0, 450.0), o + Vector2(540.0, 450.0), C_BLACK, 3.5)

	# 3. Perimeter Calligraphic Murals & Constellations
	# Asterisks / Stars
	_draw_miro_star(b, o + Vector2(130.0, 80.0), 16.0, C_RED)
	_draw_miro_star(b, o + Vector2(640.0, 85.0), 18.0, C_YELLOW)
	_draw_miro_star(b, o + Vector2(100.0, 480.0), 14.0, C_BLUE)
	_draw_miro_star(b, o + Vector2(660.0, 490.0), 15.0, C_RED)

	# Biomorphic Eyes
	_draw_miro_eye(b, o + Vector2(280.0, 85.0), 22.0, t)
	_draw_miro_eye(b, o + Vector2(480.0, 80.0), 20.0, t + 1.2)
	_draw_miro_eye(b, o + Vector2(140.0, 260.0), 18.0, t * 0.8)

	# Crescent Moon
	var moon_p := o + Vector2(650.0, 270.0)
	b.circle(moon_p, 16.0, C_YELLOW)
	b.circle(moon_p + Vector2(6.0, -3.0), 14.0, C_BLUE)

	# 4. 4 Biomorphic Sculptures (wrapped as rope poles)
	for i in range(DetourScript.SCULPTURE_OFFSETS.size()):
		var sp: Vector2 = o + DetourScript.SCULPTURE_OFFSETS[i]
		_draw_miro_sculpture(b, sp, i, t)

	# 5. 3 Hop Trails (chimes)
	for i in range(DetourScript.LADDER_OFFSETS.size()):
		var lp: Vector2 = o + DetourScript.LADDER_OFFSETS[i]
		_draw_starry_ladder(b, lp, i, t)

	# 6. Central Modernist Cube Pedestal & Golden Star Bone
	var bp: Vector2 = o + DetourScript.BONE_POS
	# a white cube with its shadow, one face in shade, three primaries let in
	b.quad(bp + Vector2(-22.0, 18.0), bp + Vector2(22.0, 18.0), bp + Vector2(22.0, 18.0) + Shade.light * 30.0,
		bp + Vector2(-22.0, 18.0) + Shade.light * 30.0, Color(0.0, 0.0, 0.0, 0.14))
	b.rect(Rect2(bp + Vector2(-22.0, -18.0), Vector2(44.0, 36.0)), Color(0.98, 0.98, 0.96))
	b.rect(Rect2(bp + Vector2(-22.0, 10.0), Vector2(44.0, 8.0)), Color(0.84, 0.84, 0.82))
	for e: Array in [[Vector2(-22.0, -18.0), Vector2(22.0, -18.0)], [Vector2(22.0, -18.0), Vector2(22.0, 18.0)],
			[Vector2(22.0, 18.0), Vector2(-22.0, 18.0)], [Vector2(-22.0, 18.0), Vector2(-22.0, -18.0)]]:
		b.line(bp + (e[0] as Vector2), bp + (e[1] as Vector2), C_BLACK, 2.5)
	b.rect(Rect2(bp + Vector2(-16.0, -10.0), Vector2(8.0, 16.0)), C_RED)
	b.rect(Rect2(bp + Vector2(-4.0, -10.0), Vector2(8.0, 16.0)), C_YELLOW)
	b.rect(Rect2(bp + Vector2(8.0, -10.0), Vector2(8.0, 16.0)), C_BLUE)

	# Golden Star Bone
	if not main.estel_bone_taken:
		var bob: float = sin(t * 3.2) * 5.0
		var bone_y: float = bp.y - 30.0 + bob
		# Celestial aura
		b.circle(Vector2(bp.x, bone_y), 19.0, Color(1.0, 0.88, 0.25, 0.28))
		b.circle(Vector2(bp.x, bone_y), 12.0, Color(1.0, 0.96, 0.60, 0.45))
		# Star bone shaft and knobby ends
		b.line(Vector2(bp.x - 12.0, bone_y), Vector2(bp.x + 12.0, bone_y), C_GOLD, 4.5)
		b.circle(Vector2(bp.x - 13.0, bone_y - 4.0), 3.8, C_GOLD)
		b.circle(Vector2(bp.x - 13.0, bone_y + 4.0), 3.8, C_GOLD)
		b.circle(Vector2(bp.x + 13.0, bone_y - 4.0), 3.8, C_GOLD)
		b.circle(Vector2(bp.x + 13.0, bone_y + 4.0), 3.8, C_GOLD)
		# Surrounding starlets
		_draw_miro_star(b, Vector2(bp.x - 22.0, bone_y - 8.0), 7.0, C_RED)
		_draw_miro_star(b, Vector2(bp.x + 22.0, bone_y + 6.0), 7.0, C_BLUE)



func _draw_miro_star(b: ShapeBatch, p: Vector2, r: float, dot_col: Color) -> void:
	# an original lopsided five-point star: a filled primary blob with a thick
	# off-centre black outline. Deliberately NOT an asterisk with a coloured
	# hub (that reads as a specific foundation logo).
	var pts := PackedVector2Array()
	for k in range(10):
		var ang: float = -PI * 0.5 + float(k) * PI * 0.2 + 0.18
		var rad: float = r * (1.0 if k % 2 == 0 else 0.46) * (1.0 + 0.12 * sin(float(k) * 2.3))
		pts.append(p + Vector2(cos(ang), sin(ang)) * rad)
	b.polygon(pts, dot_col)
	for k in range(10):
		b.line(pts[k], pts[(k + 1) % 10], C_BLACK, 1.8)


func _draw_miro_eye(b: ShapeBatch, p: Vector2, w: float, t: float) -> void:
	var h := w * 0.52
	# Almond eye contour
	var pts := PackedVector2Array([
		p + Vector2(-w, 0.0),
		p + Vector2(0.0, -h),
		p + Vector2(w, 0.0),
		p + Vector2(0.0, h),
	])
	b.polygon(pts, C_WHITE)
	b.line(pts[0], pts[1], C_BLACK, 2.2)
	b.line(pts[1], pts[2], C_BLACK, 2.2)
	b.line(pts[2], pts[3], C_BLACK, 2.2)
	b.line(pts[3], pts[0], C_BLACK, 2.2)

	# Pupil looking subtly
	var px: float = sin(t * 1.5) * (w * 0.25)
	b.circle(p + Vector2(px, 0.0), h * 0.45, C_BLACK)

	# Radiating eyelashes
	for i in range(-2, 3):
		var ex: float = float(i) * (w * 0.35)
		b.line(p + Vector2(ex, -h), p + Vector2(ex * 1.2, -h - 8.0), C_BLACK, 1.8)


func _draw_miro_sculpture(b: ShapeBatch, sp: Vector2, idx: int, t: float) -> void:
	# Cast round ground shadow
	b.circle(sp + Vector2(2.0, 2.0), 16.0, Color(0.0, 0.0, 0.0, 0.22))
	# Base pole anchor (LevelBuild.POST_R = 14.0)
	b.circle(sp, 14.0, C_BLACK)

	match idx:
		0:
			# Solar Disc: Vermilion red circular body, black crescent horn
			b.circle(sp, 20.0, C_RED)
			b.circle(sp, 20.0, C_BLACK)
			b.circle(sp, 17.0, C_RED)
			# Black crescent horn curving overhead
			b.line(sp + Vector2(-16.0, -10.0), sp + Vector2(-22.0, -28.0), C_BLACK, 3.5)
			b.line(sp + Vector2(-22.0, -28.0), sp + Vector2(-8.0, -36.0), C_BLACK, 3.0)
			# Center eye
			b.circle(sp + Vector2(2.0, -2.0), 5.5, C_YELLOW)
			b.circle(sp + Vector2(2.0, -2.0), 2.5, C_BLACK)
		1:
			# Celestial Droplet: Ultramarine blue droplet with yellow star finial
			var drop := PackedVector2Array([
				sp + Vector2(0.0, -32.0),
				sp + Vector2(18.0, 8.0),
				sp + Vector2(0.0, 20.0),
				sp + Vector2(-18.0, 8.0),
			])
			b.polygon(drop, C_BLUE)
			b.line(drop[0], drop[1], C_BLACK, 2.5)
			b.line(drop[1], drop[2], C_BLACK, 2.5)
			b.line(drop[2], drop[3], C_BLACK, 2.5)
			b.line(drop[3], drop[0], C_BLACK, 2.5)
			_draw_miro_star(b, sp + Vector2(0.0, -32.0), 10.0, C_YELLOW)
		2:
			# Orbital Cylinder: Cadmium yellow column with black ring
			b.circle(sp, 16.0, C_YELLOW)
			b.circle(sp, 16.0, C_BLACK)
			b.circle(sp, 13.5, C_YELLOW)
			# Tilted elliptical Saturnian ring
			b.line(sp + Vector2(-26.0, 8.0), sp + Vector2(26.0, -8.0), C_BLACK, 3.2)
			# Red satellite sphere on stem
			var sat_p := sp + Vector2(cos(t * 1.8) * 28.0, sin(t * 1.8) * 16.0)
			b.line(sp, sat_p, C_BLACK, 1.6)
			b.circle(sat_p, 4.5, C_RED)
		3:
			# Calligraphic Totem: Deep black totem with eye motif
			b.circle(sp, 16.0, C_BLACK)
			b.line(sp + Vector2(0.0, -14.0), sp + Vector2(0.0, -38.0), C_BLACK, 4.0)
			b.circle(sp + Vector2(0.0, -38.0), 10.0, C_BLACK)
			b.circle(sp + Vector2(0.0, -38.0), 6.0, C_WHITE)
			b.circle(sp + Vector2(0.0, -38.0), 3.0, C_BLACK)
			# Vermilion teardrop on right
			b.circle(sp + Vector2(14.0, -22.0), 5.0, C_RED)


func _draw_starry_ladder(b: ShapeBatch, lp: Vector2, idx: int, t: float) -> void:
	# "Hop Trail" (original): a wavy black line with five primary stepping blobs
	# and a bobbing yellow bead. Same spot and role as the old ladders (a
	# proximity chime), but not a ladder and not a star ladder.
	var dir := -1.0 if idx == 1 else 1.0
	var prev := lp + Vector2(-30.0 * dir, 30.0)
	for k in range(5):
		var f: float = float(k) / 4.0
		var pos := lp + Vector2((-30.0 + 60.0 * f) * dir, 30.0 - 60.0 * f + sin(f * TAU + float(idx)) * 9.0)
		b.line(prev, pos, C_BLACK, 2.2)
		prev = pos
		var col: Color = [C_RED, C_YELLOW, C_BLUE][(k + idx) % 3]
		var rad: float = 6.5 - 0.7 * float(k % 3)
		b.circle(pos + Vector2(1.5, 2.0), rad, Color(0.0, 0.0, 0.0, 0.16))
		b.circle(pos, rad + 1.4, C_BLACK)
		b.circle(pos, rad, col)
	var spk := lp + Vector2(sin(t * 3.5 + float(idx)) * 14.0, -38.0 + cos(t * 2.5 + float(idx)) * 6.0)
	b.circle(spk, 2.4, C_YELLOW)


# El Somni's gallery, after Dalí's general manner: the room is a painting,
# and she walks into it. A gilt frame holds it, studded with loaves of bread
# and an egg on each corner as on his museum in Figueres; inside, a twilight
# Empordà horizon with Cap de Creus' rocks and the sea, sand that runs to it,
# and a sun so low that everything throws a long shadow at you. Elephants on
# stilt legs cross the horizon, the lampposts melt when she leans on them,
# the bone waits over a plinth with a drawer open, and the way out is a door
# standing on its own in the sand. What never moves is built once and
# replayed (_somni_static); the sun, the elephants, the lamps and the bone
# are drawn each frame.
const SOMNI_SURROUND := 320.0
const SOMNI_FRAME_T := 34.0
const SOMNI_HORIZON := 64.0
const SOMNI_SUN := Vector2(250.0, 47.0)
const SOMNI_WALL := Color(0.22, 0.10, 0.15)
const SOMNI_SKY_TOP := Color(0.16, 0.12, 0.30)
const SOMNI_SKY_LOW := Color(0.94, 0.56, 0.40)
const SOMNI_SEA := Color(0.20, 0.30, 0.48)
const SOMNI_ROCK := Color(0.24, 0.16, 0.28)
const SOMNI_SAND := Color(0.91, 0.78, 0.55)
const SOMNI_SAND_FAR := Color(0.97, 0.84, 0.64)
const SOMNI_SAND_NEAR := Color(0.78, 0.60, 0.40)
const SOMNI_SHADOW := Color(0.26, 0.14, 0.34, 0.34)
const SOMNI_GILT := Color(0.80, 0.62, 0.24)
const SOMNI_GILT_HI := Color(0.98, 0.86, 0.48)
const SOMNI_GILT_LO := Color(0.46, 0.32, 0.12)
const SOMNI_BREAD := Color(0.84, 0.60, 0.30)
const SOMNI_EGG := Color(0.97, 0.94, 0.86)

var _somni_static: ShapeBatch = null


# where a thing at p throws its shadow: straight away from the low sun
func _somni_shadow_dir(o: Vector2, p: Vector2) -> Vector2:
	return (p - (o + SOMNI_SUN)).normalized()


func _draw_somni_gallery(b: ShapeBatch, t: float) -> void:
	var o: Vector2 = DetourScript.DETOUR_ORIGIN
	if _somni_static == null:
		_somni_static = ShapeBatch.new()
		_somni_static.lod = true
		_build_somni_static(_somni_static, o)
	_somni_static.append_to(b)

	# the sun, breathing on the horizon
	var sun: Vector2 = o + SOMNI_SUN
	b.glow(sun, 150.0 + sin(t * 0.7) * 10.0, Color(1.0, 0.70, 0.42, 0.34))
	b.circle(sun, 15.0, Color(1.0, 0.90, 0.66))

	# elephants on stilt legs crossing the horizon, slow as a dream
	var w: float = DetourScript.ROOM_W
	for ei in range(2):
		var span := w - 160.0
		var u := fmod(t * 0.012 + float(ei) * 0.5, 1.0)
		var ex: float = o.x + 80.0 + (u * span if ei == 0 else (1.0 - u) * span)
		_draw_stilt_creature(b, ex, o.y + SOMNI_HORIZON + 2.0, t * 0.6 + float(ei) * 1.5, ei == 1)

	# the bone, floating over the open drawer
	var bp: Vector2 = o + DetourScript.BONE_POS
	if not main.somni_bone_taken:
		var bc := Vector2(bp.x, bp.y - 30.0 + sin(t * 2.6) * 5.0)
		b.glow(bc, 34.0 + sin(t * 5.0) * 4.0, Color(1.0, 0.86, 0.30, 0.45))
		b.line(bc + Vector2(-10.0, 0.0), bc + Vector2(10.0, 0.0), C_GOLD, 5.5)
		for c: Vector2 in [Vector2(-10.0, -3.5), Vector2(-10.0, 3.5), Vector2(10.0, -3.5), Vector2(10.0, 3.5)]:
			b.circle(bc + c, 3.8, C_GOLD)
		b.line(bc + Vector2(-8.0, -1.5), bc + Vector2(8.0, -1.5), Color(1.0, 0.97, 0.80), 1.4)
		var sa := fmod(t * 2.8, 1.0) * PI
		b.line(bc + Vector2(cos(sa), sin(sa)) * 7.0, bc - Vector2(cos(sa), sin(sa)) * 7.0, Color.WHITE, 1.8)
		# its shadow on the sand, long like everything's here
		var sd := _somni_shadow_dir(o, bp)
		b.capsule(bp + sd * 30.0, bp + sd * 70.0, 4.0, SOMNI_SHADOW)

	# the lampposts, melting where she leans
	for i in range(DetourScript.LAMP_OFFSETS.size()):
		var lp: Vector2 = o + DetourScript.LAMP_OFFSETS[i]
		_draw_melting_lamppost(b, lp, DetourScript.droop_t[i], t, _somni_shadow_dir(o, lp), i)


func _build_somni_static(b: ShapeBatch, o: Vector2) -> void:
	var rw: float = DetourScript.ROOM_W
	var rh: float = DetourScript.ROOM_H
	var s := SOMNI_SURROUND
	var ft := SOMNI_FRAME_T
	var hz := SOMNI_HORIZON

	# the gallery wall the painting hangs on, lit from above the frame
	b.rect(Rect2(o.x - s, o.y - s, rw + s * 2.0, s), SOMNI_WALL)
	b.rect(Rect2(o.x - s, o.y + rh, rw + s * 2.0, s), SOMNI_WALL)
	b.rect(Rect2(o.x - s, o.y, s, rh), SOMNI_WALL)
	b.rect(Rect2(o.x + rw, o.y, s, rh), SOMNI_WALL)
	b.glow(Vector2(o.x + rw * 0.5, o.y - ft - 30.0), 360.0, Color(1.0, 0.80, 0.55, 0.12))

	# the sky, violet overhead to coral at the horizon
	b.rect(Rect2(o, Vector2(rw, hz)), SOMNI_SKY_TOP)
	var sky := PackedVector2Array()
	var sky_a := PackedFloat32Array()
	for r in range(5):
		var y := o.y + hz * float(r) / 4.0
		sky.append(Vector2(o.x, y))
		sky.append(Vector2(o.x + rw, y))
		sky_a.append(pow(float(r) / 4.0, 1.6))
	b.band(sky, 2, SOMNI_SKY_LOW, sky_a)
	for k in range(14):
		var sp := Vector2(o.x + 30.0 + fmod(float(k) * 211.7, rw - 60.0), o.y + 6.0 + fmod(float(k) * 37.3, hz * 0.45))
		b.circle(sp, 1.1 + float(k % 3) * 0.4, Color(1.0, 0.95, 0.85, 0.55))

	# the sea, a strip of it under the sky, the sun's road across it
	b.rect(Rect2(o.x, o.y + hz - 12.0, rw, 12.0), SOMNI_SEA)
	b.rect(Rect2(o.x, o.y + hz - 12.0, rw, 1.5), Color(1.0, 0.80, 0.62, 0.55))
	for k in range(4):
		var rx := o.x + SOMNI_SUN.x - 30.0 + float(k) * 8.0
		b.rect(Rect2(rx - float(k) * 6.0, o.y + hz - 9.0 + float(k) * 2.2, 44.0 + float(k) * 10.0, 1.4), Color(1.0, 0.85, 0.60, 0.6 - float(k) * 0.12))

	# Cap de Creus: worn rocks at both ends of the bay
	for side: int in [0, 1]:
		var base_x := o.x if side == 0 else o.x + rw
		var dir := 1.0 if side == 0 else -1.0
		var pts := PackedVector2Array([Vector2(base_x, o.y + hz + 2.0), Vector2(base_x, o.y + hz - 40.0)])
		var heights := [40.0, 44.0, 30.0, 36.0, 22.0, 26.0, 14.0, 9.0, 0.0]
		for k in range(heights.size()):
			var hx := base_x + dir * (16.0 + float(k) * 20.0)
			pts.append(Vector2(hx, o.y + hz - float(heights[k]) - (4.0 if k % 2 == 0 else 0.0)))
		pts.append(Vector2(base_x + dir * 190.0, o.y + hz + 2.0))
		b.polygon(pts, SOMNI_ROCK)
		# the last of the sun on their seaward faces
		for k in range(3):
			var cx := base_x + dir * (40.0 + float(k) * 44.0)
			b.line(Vector2(cx, o.y + hz - 30.0 + float(k) * 8.0), Vector2(cx + dir * 14.0, o.y + hz - 6.0), Color(0.96, 0.58, 0.46, 0.45), 2.0)

	# the sand, pale far off and warm near, ridged by the wind
	b.rect(Rect2(o.x, o.y + hz, rw, rh - hz), SOMNI_SAND)
	var sand := PackedVector2Array()
	var far_a := PackedFloat32Array()
	var near_a := PackedFloat32Array()
	for r in range(6):
		var u := float(r) / 5.0
		var y := o.y + hz + (rh - hz) * u
		sand.append(Vector2(o.x, y))
		sand.append(Vector2(o.x + rw, y))
		far_a.append(pow(1.0 - u, 2.0))
		near_a.append(pow(u, 1.8))
	b.band(sand, 2, SOMNI_SAND_FAR, far_a)
	b.band(sand, 2, SOMNI_SAND_NEAR, near_a)
	for k in range(7):
		var y0 := o.y + hz + 40.0 + float(k) * 82.0
		var prev := Vector2(o.x, y0)
		for j in range(1, 17):
			var x := o.x + rw * float(j) / 16.0
			var p := Vector2(x, y0 + sin(float(j) * 0.7 + float(k) * 1.3) * 9.0)
			b.line(prev, p, Color(1.0, 0.95, 0.82, 0.30), 2.0)
			b.line(prev + Vector2(0.0, 3.0), p + Vector2(0.0, 3.0), Color(0.55, 0.36, 0.24, 0.16), 2.5)
			prev = p

	# the sun's light lying across the sand toward her
	var sun: Vector2 = o + SOMNI_SUN
	b.glow(sun + Vector2(0.0, 60.0), 220.0, Color(1.0, 0.82, 0.55, 0.16))

	# the exit: a door standing on its own in the sand, open, the day through it
	_somni_door(b, o)

	# the plinth with its drawer open, under the bone
	var bp: Vector2 = o + DetourScript.BONE_POS
	var sd := _somni_shadow_dir(o, bp)
	b.quad(bp + Vector2(-22.0, 10.0), bp + Vector2(22.0, 10.0), bp + Vector2(22.0, 10.0) + sd * 110.0, bp + Vector2(-22.0, 10.0) + sd * 110.0, SOMNI_SHADOW)
	b.rect(Rect2(bp + Vector2(-24.0, -18.0), Vector2(48.0, 30.0)), Color(0.34, 0.24, 0.30))
	b.rect(Rect2(bp + Vector2(-24.0, -24.0), Vector2(48.0, 8.0)), Color(0.52, 0.40, 0.44))
	b.rect(Rect2(bp + Vector2(-24.0, -24.0), Vector2(48.0, 2.0)), Color(0.72, 0.60, 0.60))
	b.rect(Rect2(bp + Vector2(-16.0, -6.0), Vector2(32.0, 18.0)), Color(0.12, 0.08, 0.12))
	b.rect(Rect2(bp + Vector2(-18.0, 2.0), Vector2(36.0, 14.0)), Color(0.62, 0.44, 0.40))
	b.rect(Rect2(bp + Vector2(-18.0, 14.0), Vector2(36.0, 2.0)), Color(0.40, 0.26, 0.26))
	b.circle(bp + Vector2(0.0, 9.0), 2.6, C_CLOCK_GOLD)

	# the frame, gilt, with its bread and its eggs
	_somni_frame(b, o, rw, rh, ft)


func _somni_door(b: ShapeBatch, o: Vector2) -> void:
	var ep: Vector2 = o + DetourScript.ROOM_EXIT
	var base := ep + Vector2(0.0, 18.0)
	var sd := _somni_shadow_dir(o, base)
	# the frame's long shadow, and the daylight it lets through
	b.quad(base + Vector2(-30.0, 0.0), base + Vector2(30.0, 0.0), base + Vector2(30.0, 0.0) + sd * 150.0, base + Vector2(-30.0, 0.0) + sd * 150.0, SOMNI_SHADOW)
	b.quad(base + Vector2(-22.0, 0.0), base + Vector2(22.0, 0.0), base + Vector2(64.0, 120.0), base + Vector2(-64.0, 120.0), Color(1.0, 0.96, 0.80, 0.26))
	b.glow(base + Vector2(0.0, 30.0), 90.0, Color(1.0, 0.95, 0.78, 0.30))
	# frame posts and lintel in dark wood, the opening full of light
	b.rect(Rect2(ep + Vector2(-30.0, -34.0), Vector2(60.0, 54.0)), Color(0.30, 0.18, 0.12))
	b.rect(Rect2(ep + Vector2(-24.0, -28.0), Vector2(48.0, 48.0)), Color(1.0, 0.95, 0.80))
	b.glow(ep + Vector2(0.0, -4.0), 30.0, Color(1.0, 1.0, 0.95, 0.65))
	b.rect(Rect2(ep + Vector2(-30.0, -34.0), Vector2(60.0, 3.0)), Color(0.50, 0.32, 0.20))
	# the door itself, swung open on its hinge
	b.quad(ep + Vector2(-24.0, -28.0), ep + Vector2(-42.0, -20.0), ep + Vector2(-42.0, 26.0), ep + Vector2(-24.0, 20.0), Color(0.44, 0.26, 0.18))
	b.quad(ep + Vector2(-27.0, -22.0), ep + Vector2(-39.0, -17.0), ep + Vector2(-39.0, -2.0), ep + Vector2(-27.0, -6.0), Color(0.36, 0.20, 0.14))
	b.circle(ep + Vector2(-38.0, 4.0), 2.2, C_CLOCK_GOLD)


func _somni_frame(b: ShapeBatch, o: Vector2, rw: float, rh: float, ft: float) -> void:
	var outer := Rect2(o.x - ft, o.y - ft, rw + ft * 2.0, rh + ft * 2.0)
	# four sides as mitred quads: dark gilt base, a bright moulding, an inner lip
	var oc: Array[Vector2] = [outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)]
	var ic: Array[Vector2] = [o, Vector2(o.x + rw, o.y), o + Vector2(rw, rh), Vector2(o.x, o.y + rh)]
	for k in range(4):
		var a: Vector2 = oc[k]
		var z: Vector2 = oc[(k + 1) % 4]
		var ai: Vector2 = ic[k]
		var zi: Vector2 = ic[(k + 1) % 4]
		var lit := k == 0 or k == 3
		b.quad(a, z, zi, ai, SOMNI_GILT if lit else SOMNI_GILT.darkened(0.18))
		b.quad(a.lerp(ai, 0.30), z.lerp(zi, 0.30), z.lerp(zi, 0.48), a.lerp(ai, 0.48), SOMNI_GILT_HI if lit else SOMNI_GILT)
		b.quad(a.lerp(ai, 0.82), z.lerp(zi, 0.82), zi, ai, SOMNI_GILT_LO)
	# the inner shadow the frame throws on the canvas
	b.rect(Rect2(o.x, o.y, rw, 6.0), Color(0.0, 0.0, 0.0, 0.16))
	b.rect(Rect2(o.x, o.y, 6.0, rh), Color(0.0, 0.0, 0.0, 0.16))
	# loaves of bread along it, as on the museum's walls
	for side in range(4):
		var a: Vector2 = oc[side].lerp(ic[side], 0.5)
		var z: Vector2 = oc[(side + 1) % 4].lerp(ic[(side + 1) % 4], 0.5)
		var ln := a.distance_to(z)
		var along := (z - a) / ln
		var n := int(ln / 74.0)
		for k in range(1, n):
			var c := a + along * (ln * float(k) / float(n))
			var q := along * 9.0
			var w := along.orthogonal() * 5.5
			b.capsule(c - q + Vector2(1.5, 2.0), c + q + Vector2(1.5, 2.0), 6.5, Color(0.0, 0.0, 0.0, 0.25))
			b.capsule(c - q, c + q, 6.5, SOMNI_BREAD)
			b.capsule(c - q * 0.7 - w * 0.3, c + q * 0.7 - w * 0.3, 3.0, Color(0.96, 0.78, 0.46))
			b.line(c - q * 0.3 + w, c - q * 0.1 - w, Color(0.56, 0.36, 0.18), 1.4)
			b.line(c + q * 0.2 + w, c + q * 0.4 - w, Color(0.56, 0.36, 0.18), 1.4)
	# an egg on each corner, big as on the roof in Figueres
	for k in range(4):
		var c: Vector2 = oc[k].lerp(ic[k], 0.5)
		b.ellipse(c + Vector2(10.0, 12.0), 24.0, 20.0, Color(0.0, 0.0, 0.0, 0.28))
		b.ellipse(c, 22.0, 28.0, SOMNI_EGG)
		b.ellipse(c + Vector2(5.0, 6.0), 15.0, 20.0, Color(0.86, 0.80, 0.70))
		b.ellipse(c + Vector2(-7.0, -10.0), 7.0, 9.0, Color(1.0, 1.0, 0.98))


func _draw_stilt_creature(b: ShapeBatch, x: float, y: float, t: float, flip: bool) -> void:
	# y is where its feet meet the horizon; the body rides high on the legs
	# far off, so small: the whole of it, obelisk and all, fits in the sky
	var col := Color(0.20, 0.12, 0.26)
	var dir := -1.0 if flip else 1.0
	var body := Vector2(x, y - 34.0)
	for li in range(4):
		var phase: float = t * 1.6 + float(li) * 1.57
		var hip := body + Vector2((-6.0 + float(li) * 4.0) * dir, 4.0)
		var foot := Vector2(hip.x + sin(phase) * 3.0, y - maxf(0.0, sin(phase)) * 1.5)
		var knee := hip.lerp(foot, 0.5) + Vector2(sin(phase * 0.5) * 1.2 * dir, 0.0)
		b.line(hip, knee, col, 1.0)
		b.line(knee, foot, col, 0.9)
	b.ellipse(body, 9.0, 6.0, col)
	b.circle(body + Vector2(8.0 * dir, -2.0), 4.5, col)
	# the trunk, curling down, and the obelisk it carries on its back
	b.line(body + Vector2(11.0 * dir, 0.0), body + Vector2(13.0 * dir, 5.0), col, 1.6)
	b.line(body + Vector2(13.0 * dir, 5.0), body + Vector2(11.0 * dir, 8.0), col, 1.2)
	b.rect(Rect2(body + Vector2(-5.0, -8.0), Vector2(10.0, 3.0)), Color(0.86, 0.44, 0.34))
	b.polygon(PackedVector2Array([body + Vector2(-2.0, -8.0), body + Vector2(0.0, -22.0), body + Vector2(2.0, -8.0)]), col)


func _draw_melting_lamppost(b: ShapeBatch, p: Vector2, droop: float, t: float, sd: Vector2, idx: int) -> void:
	# a long shadow away from the sun, bending with the post
	var head_h: float = 58.0 - droop * 20.0
	var lean: float = droop * 22.0 + sin(t * 0.8 + float(idx)) * 1.5
	b.capsule(p, p + sd * (96.0 + droop * 10.0) + sd.orthogonal() * lean * 0.6, 3.5, SOMNI_SHADOW)
	b.ellipse(p + Vector2(2.0, 2.0), 12.0, 7.0, Color(0.0, 0.0, 0.0, 0.25))
	b.circle(p, 9.0, C_BRONZE)
	b.circle(p, 5.5, C_BRONZE_HI)
	# the post, soft in the middle when she leans on it
	var mid := p + Vector2(lean * 0.35, -head_h * 0.55)
	var top := p + Vector2(lean, -head_h)
	b.line(p, mid, C_BRONZE, 4.2)
	b.line(mid, top, C_BRONZE, 3.6)
	b.line(p + Vector2(-1.2, 0.0), mid + Vector2(-1.2, 0.0), C_BRONZE_HI, 1.2)
	# the lantern, lit at dusk
	b.glow(top, 34.0, Color(1.0, 0.82, 0.50, 0.30))
	b.circle(top, 5.0, Color(1.0, 0.92, 0.70))
	# the arm, and the clock draped over it, running off the end
	var arm := top + Vector2(18.0, 4.0 + droop * 8.0)
	b.line(top, arm, C_BRONZE_HI, 2.6)
	var drip: float = 10.0 + droop * 16.0
	var clock := PackedVector2Array([
		arm + Vector2(-14.0, -6.0), arm + Vector2(2.0, -8.0), arm + Vector2(10.0, -2.0),
		arm + Vector2(12.0, 8.0 + drip * 0.5), arm + Vector2(8.0, 10.0 + drip),
		arm + Vector2(4.0, 6.0 + drip * 0.6), arm + Vector2(-6.0, 8.0), arm + Vector2(-15.0, 2.0),
	])
	b.polygon(clock, C_CLOCK)
	for k in range(clock.size()):
		b.line(clock[k], clock[(k + 1) % clock.size()], C_CLOCK_GOLD, 1.6)
	var face := arm + Vector2(-3.0, 0.0)
	b.line(face, face + Vector2(0.0, -5.0), C_CHARCOAL, 1.6)
	b.line(face, face + Vector2(5.0, 2.0 + droop * 3.0), C_CHARCOAL, 1.4)
	b.circle(face, 1.4, C_CLOCK_GOLD)


func _draw_dragon_icon(b: ShapeBatch, p: Vector2, s: float) -> void:
	# Stylized trencadís mosaic dragon silhouette
	b.circle(p + Vector2(-s * 0.4, 0.0), s * 0.6, C_TRENCADIS_GREEN)
	b.circle(p + Vector2(s * 0.2, -s * 0.2), s * 0.5, C_TRENCADIS_BLUE)
	b.circle(p + Vector2(s * 0.7, s * 0.3), s * 0.4, C_TRENCADIS_GOLD)
	b.circle(p + Vector2(-s * 0.8, -s * 0.3), s * 0.35, C_TRENCADIS_GREEN)
	b.circle(p + Vector2(-s * 0.7, -s * 0.4), s * 0.15, C_TRENCADIS_GOLD)


# El Drac's gallery, after Gaudí: a room of his hexagonal floor tiles under
# three skylights, its walls waving like a Passeig de Gràcia facade and
# capped in broken tile, a serpentine trencadís bench down the east wall, the
# salamander from Park Güell's stair (the boss's own drawing, awake and
# friendly) on its own little stair with the basin at his mouth, four roof
# chimneys of La Pedrera to wind the leash round, and the bone on a mosaic
# medallion. The walls run on past the room so no grey shows round it. What
# never moves is built once and replayed (_drac_static); only the salamander's
# breath, the chimneys' glints and the bone are drawn each frame.
const DRAC_MORTAR := Color(0.93, 0.91, 0.85)
const DRAC_FLOOR := Color(0.50, 0.58, 0.57)
const DRAC_FLOOR_INK := Color(0.04, 0.10, 0.10, 0.26)
const DRAC_FLOOR_SHINE := Color(0.84, 0.95, 0.92, 0.20)
const DRAC_WALL := Color(0.80, 0.70, 0.56)
const DRAC_WALL_SHADE := Color(0.62, 0.52, 0.40)
const DRAC_BEYOND := Color(0.30, 0.23, 0.19)
const DRAC_WALL_T := 40.0
const DRAC_SURROUND := 320.0
const DRAC_GREENS := [Color(0.20, 0.52, 0.34), Color(0.36, 0.66, 0.40), Color(0.18, 0.46, 0.52), Color(0.97, 0.96, 0.92)]
const DRAC_WARM := [Color(0.95, 0.78, 0.22), Color(0.92, 0.48, 0.18), Color(0.82, 0.24, 0.26), Color(0.97, 0.96, 0.92)]
const DRAC_BLUES := [Color(0.12, 0.30, 0.70), Color(0.18, 0.62, 0.70), Color(0.97, 0.96, 0.92), Color(0.95, 0.78, 0.22)]
const DRAC_EARTH := [Color(0.72, 0.38, 0.24), Color(0.88, 0.80, 0.64), Color(0.97, 0.96, 0.92), Color(0.55, 0.36, 0.26)]

var _drac_static: ShapeBatch = null


func _draw_drac_gallery(b: ShapeBatch, t: float) -> void:
	var o: Vector2 = DetourScript.origin_for(main)
	if _drac_static == null:
		_drac_static = ShapeBatch.new()
		_drac_static.lod = true
		_build_drac_static(_drac_static, o)
	_drac_static.append_to(b)

	# the salamander, awake and pleased to have visitors, breathing slowly
	var sp: Vector2 = o + DetourScript.DRAC_SALAMANDER_POS
	var f: Vector2 = DetourScript.DRAC_SALAMANDER_DIR
	BossDrac.draw_salamander(b, sp, f, t, {"eye": 1.0, "wave": 0.35 + sin(t * 0.9) * 0.12, "phase": t * 0.25,
		"tail_bend": BossDrac.CURL * 0.8, "tail_wag": sin(t * 1.3) * 0.08, "happy": main.drac_dragon_greeted > 0})
	# the water from his mouth into the basin, a ripple where it lands
	var mouth: Vector2 = sp + f * 96.0
	var basin: Vector2 = sp + f * 128.0
	b.line(mouth, basin, Color(0.62, 0.80, 0.88, 0.75), 3.0)
	var rp := fmod(t * 0.9, 1.0)
	b.arc(basin, 4.0 + rp * 11.0, 0.0, TAU, 20, Color(0.85, 0.95, 1.0, 0.5 * (1.0 - rp)), 1.4)

	# the chimneys' glazed caps catch the skylights in turn
	for i in range(DetourScript.DRAC_SCULPTURE_OFFSETS.size()):
		var cp: Vector2 = o + DetourScript.DRAC_SCULPTURE_OFFSETS[i]
		var g := 0.5 + 0.5 * sin(t * 1.4 + float(i) * 1.7)
		b.circle(cp - Shade.light * 6.0, 2.0 + g * 1.5, Color(1.0, 1.0, 0.95, 0.35 + g * 0.45))

	# the bone, over its medallion
	var bp: Vector2 = o + DetourScript.BONE_POS
	if not main.drac_bone_taken:
		var bc := Vector2(bp.x, bp.y - 20.0 + sin(t * 3.4) * 4.5)
		b.glow(bc, 34.0 + sin(t * 5.0) * 4.0, Color(1.0, 0.86, 0.30, 0.45))
		b.circle(bc + Shade.light * 14.0, 9.0, Color(0.0, 0.0, 0.0, 0.16))
		b.line(bc + Vector2(-10.0, 0.0), bc + Vector2(10.0, 0.0), C_GOLD, 5.5)
		for c: Vector2 in [Vector2(-10.0, -3.5), Vector2(-10.0, 3.5), Vector2(10.0, -3.5), Vector2(10.0, 3.5)]:
			b.circle(bc + c, 3.8, C_GOLD)
		b.line(bc + Vector2(-8.0, -1.5), bc + Vector2(8.0, -1.5), Color(1.0, 0.97, 0.80), 1.4)
		var sa := fmod(t * 2.8, 1.0) * PI
		b.line(bc + Vector2(cos(sa), sin(sa)) * 7.0, bc - Vector2(cos(sa), sin(sa)) * 7.0, Color.WHITE, 1.8)


func _build_drac_static(b: ShapeBatch, o: Vector2) -> void:
	var rw: float = DetourScript.ROOM_W
	var rh: float = DetourScript.ROOM_H
	var s := DRAC_SURROUND
	# beyond the walls: the building's dark stone, far enough out that the
	# camera never finds the edge of the world
	b.rect(Rect2(o.x - s, o.y - s, rw + s * 2.0, s), DRAC_BEYOND)
	b.rect(Rect2(o.x - s, o.y + rh, rw + s * 2.0, s), DRAC_BEYOND)
	b.rect(Rect2(o.x - s, o.y, s, rh), DRAC_BEYOND)
	b.rect(Rect2(o.x + rw, o.y, s, rh), DRAC_BEYOND)

	# the floor: Gaudí's hexagon from Passeig de Gràcia, in its sea green
	b.rect(Rect2(o, Vector2(rw, rh)), DRAC_FLOOR)
	Panot.gaudi(b, func(_y: float) -> Vector2: return Vector2(o.x + 2.0, o.x + rw - 2.0),
		o.y + 14.0, o.y + rh - 14.0, DRAC_FLOOR_INK, DRAC_FLOOR_SHINE)
	# daylight from three skylights, pooled on the tiles
	for lp: Vector2 in [Vector2(200.0, 170.0), Vector2(560.0, 300.0), Vector2(330.0, 520.0)]:
		b.glow(o + lp, 190.0, Color(1.0, 0.93, 0.74, 0.16))

	# the walls, their faces waving in and out, the shadow they throw on the
	# floor, and a cap of broken tile along the top
	var exit_lo := rw * 0.4
	var exit_hi := rw * 0.6
	_drac_wall(b, o, Vector2(0.0, 0.0), Vector2(exit_lo, 0.0), Vector2.DOWN, 1)
	_drac_wall(b, o, Vector2(exit_hi, 0.0), Vector2(rw, 0.0), Vector2.DOWN, 2)
	_drac_wall(b, o, Vector2(rw, 0.0), Vector2(rw, rh), Vector2.LEFT, 3)
	_drac_wall(b, o, Vector2(0.0, rh), Vector2(rw, rh), Vector2.UP, 4)
	_drac_wall(b, o, Vector2(0.0, 0.0), Vector2(0.0, rh), Vector2.RIGHT, 5)

	# the way out: a gap in the north wall between two mosaic-capped piers,
	# its iron gate folded back, daylight from the street on the threshold
	var ep: Vector2 = o + DetourScript.ROOM_EXIT
	b.rect(Rect2(o.x + exit_lo, o.y - DRAC_WALL_T - 30.0, exit_hi - exit_lo, DRAC_WALL_T + 30.0), Color(0.16, 0.13, 0.12))
	b.glow(Vector2(ep.x, o.y + 6.0), 120.0, Color(1.0, 0.95, 0.82, 0.30))
	for px: float in [exit_lo, exit_hi]:
		var pc := Vector2(o.x + px, o.y - DRAC_WALL_T * 0.5)
		b.circle(pc + Shade.light * 6.0, 26.0, Color(0.0, 0.0, 0.0, 0.22))
		b.circle(pc, 25.0, DRAC_WALL_SHADE)
		b.circle(pc - Shade.light * 2.0, 22.0, DRAC_WALL)
		_drac_shards(b, pc, 16.0, DRAC_BLUES, int(px))
	for k in range(5):
		var gx := o.x + exit_lo + 22.0 + float(k) * 5.0
		b.line(Vector2(gx, o.y - 30.0), Vector2(gx + 10.0, o.y + 4.0), C_WROUGHT_IRON, 2.0)
		var hx := o.x + exit_hi - 22.0 - float(k) * 5.0
		b.line(Vector2(hx, o.y - 30.0), Vector2(hx - 10.0, o.y + 4.0), C_WROUGHT_IRON, 2.0)
	b.arc(Vector2(o.x + exit_lo + 30.0, o.y - 14.0), 9.0, -PI * 0.5, PI * 0.9, 10, C_WROUGHT_IRON, 2.0)
	b.arc(Vector2(o.x + exit_hi - 30.0, o.y - 14.0), 9.0, PI * 0.1, PI * 1.5, 10, C_WROUGHT_IRON, 2.0)

	# where you came in: the doorway in the south wall, a mat of broken tile
	var dn := Vector2(o.x + rw * 0.5, o.y + rh)
	b.rect(Rect2(dn.x - 46.0, dn.y - 2.0, 92.0, DRAC_WALL_T + 2.0), Color(0.16, 0.13, 0.12))
	b.rect(Rect2(dn.x - 40.0, dn.y - 30.0, 80.0, 26.0), DRAC_MORTAR)
	for k in range(6):
		_drac_shards(b, Vector2(dn.x - 33.0 + float(k) * 13.2, dn.y - 17.0), 7.0, DRAC_WARM, k * 3, 4)

	# the serpentine bench down the east wall, seat of broken tile on a
	# sandstone back, bellying out into the room and back
	var prev := Vector2.ZERO
	for k in range(41):
		var u := float(k) / 40.0
		var y := o.y + 120.0 + u * (rh - 220.0)
		var x := o.x + rw - 24.0 - (0.5 - 0.5 * cos(u * TAU * 1.5)) * 16.0
		var p := Vector2(x, y)
		if k > 0:
			b.line(prev + Shade.light * 6.0, p + Shade.light * 6.0, Color(0.0, 0.0, 0.0, 0.18), 26.0)
			b.line(prev, p, DRAC_WALL_SHADE, 26.0)
			Mosaic.trencadis_band(main, b, prev, p, 18.0, k)
		prev = p

	# the salamander's stair: two broad steps of stone and tile under him and
	# the basin he fills, the steps' lips in broken tile
	var sp: Vector2 = o + DetourScript.DRAC_SALAMANDER_POS
	var f: Vector2 = DetourScript.DRAC_SALAMANDER_DIR
	var side := f.orthogonal()
	# the upper step first, the lower one over its foot: each lip a riser's
	# shadow and a course of tile, so they read as steps going down to him
	for step in range(2):
		var c := sp + f * (30.0 + float(step) * 62.0)
		var hw := 84.0 - float(step) * 14.0
		var a := c - side * hw
		var z := c + side * hw
		b.line(a + Shade.light * 8.0, z + Shade.light * 8.0, Color(0.0, 0.0, 0.0, 0.16), 62.0)
		b.line(a, z, DRAC_WALL.lerp(DRAC_WALL_SHADE, 0.15 + float(step) * 0.35), 60.0)
		b.line(a + f * 28.0, z + f * 28.0, Color(0.0, 0.0, 0.0, 0.22), 5.0)
		Mosaic.trencadis_band(main, b, a + f * 22.0, z + f * 22.0, 9.0, 40 + step)
	var basin: Vector2 = sp + f * 128.0
	b.circle(basin + Shade.light * 5.0, 26.0, Color(0.0, 0.0, 0.0, 0.2))
	_drac_shards(b, basin, 25.0, DRAC_BLUES, 7, 14)
	b.circle(basin, 16.0, Color(0.36, 0.58, 0.66))
	b.circle(basin - Vector2(4.0, 4.0), 9.0, Color(0.56, 0.76, 0.84))

	# the chimneys: La Pedrera's roof brought indoors, each its own shape
	for i in range(DetourScript.DRAC_SCULPTURE_OFFSETS.size()):
		_drac_chimney(b, o + DetourScript.DRAC_SCULPTURE_OFFSETS[i], i)

	# the bone's medallion: a round plinth faced in gold and white tile
	var bp: Vector2 = o + DetourScript.BONE_POS
	b.circle(bp + Shade.light * 7.0, 30.0, Color(0.0, 0.0, 0.0, 0.24))
	b.circle(bp, 30.0, DRAC_WALL_SHADE)
	b.circle(bp - Shade.light * 2.0, 27.0, DRAC_WALL)
	_drac_shards(b, bp, 21.0, DRAC_WARM, 11, 14)
	b.circle(bp, 8.0, DRAC_MORTAR)


# One wall from a to z (room-local), its face toward `inward`: a band of
# sandstone out to the world's dark beyond, its inner edge waving, the shadow
# it casts on the floor along that edge and a tile cap where it is thickest.
func _drac_wall(b: ShapeBatch, o: Vector2, a: Vector2, z: Vector2, inward: Vector2, key: int) -> void:
	var ln := a.distance_to(z)
	var along := (z - a) / ln
	var n := maxi(4, int(ln / 22.0))
	var prev_in := Vector2.ZERO
	var prev_out := Vector2.ZERO
	for k in range(n + 1):
		var u := float(k) / float(n)
		var wave := sin(u * ln / 70.0 + float(key)) * 5.0 + 5.0
		var p_in := o + a + along * (u * ln) + inward * (wave - 2.0)
		var p_out := o + a + along * (u * ln) - inward * DRAC_WALL_T
		if k > 0:
			# shadow first, on the floor, then the wall over it
			b.quad(prev_in, p_in, p_in + inward * 10.0, prev_in + inward * 10.0, Color(0.0, 0.0, 0.0, 0.14))
			b.quad(prev_out, p_out, p_in, prev_in, DRAC_WALL)
			b.quad(prev_in - inward * 6.0, p_in - inward * 6.0, p_in, prev_in, DRAC_WALL_SHADE)
			Mosaic.trencadis_band(main, b, prev_out.lerp(prev_in, 0.45), p_out.lerp(p_in, 0.45), 12.0, key * 31 + k)
		prev_in = p_in
		prev_out = p_out


# broken tile on white mortar, as a disc, in a palette of its own
func _drac_shards(b: ShapeBatch, at: Vector2, r: float, pal: Array, key: int, n := 9) -> void:
	b.circle(at, r, DRAC_MORTAR)
	for k in range(n):
		var a := float(k) * 2.39996 + float(key % 7)
		var d := r * sqrt(fmod(float(k) * 0.37 + 0.13, 1.0)) * 0.78
		var q := at + Vector2(cos(a), sin(a)) * d
		var poly := PackedVector2Array()
		for v in range(4):
			var va := a + float(v) * 1.57 + float((key + k + v) % 5) * 0.2
			poly.append(q + Vector2(cos(va), sin(va)) * r * (0.2 + 0.07 * float((k + v) % 3)))
		b.polygon(poly, pal[(k + key) % pal.size()])


# A roof chimney from above, a rope pole (DetourScript.DRAC_SCULPTURE_OFFSETS):
# its shadow, a stone collar, then the top that makes it itself.
func _drac_chimney(b: ShapeBatch, p: Vector2, i: int) -> void:
	b.circle(p + Shade.light * 12.0, 22.0, Color(0.0, 0.0, 0.0, 0.16))
	b.circle(p + Shade.light * 6.0, 21.0, Color(0.0, 0.0, 0.0, 0.18))
	b.circle(p, 20.0, DRAC_WALL_SHADE)
	b.circle(p - Shade.light * 2.0, 18.0, DRAC_WALL)
	match i:
		0:
			# the twisted stack: green tile in a spiral of white mortar
			_drac_shards(b, p, 15.0, DRAC_GREENS, 3, 12)
			var prev := p
			for k in range(1, 19):
				var u := float(k) / 18.0
				var q := p + Vector2.from_angle(u * TAU * 2.0) * (u * 14.0)
				b.line(prev, q, DRAC_MORTAR, 2.2)
				prev = q
		1:
			# the mushroom: a wide cap spotted in blue and gold
			b.circle(p + Shade.light * 3.0, 21.0, Color(0.0, 0.0, 0.0, 0.18))
			_drac_shards(b, p, 20.0, DRAC_BLUES, 5, 14)
			b.circle(p, 5.0, Color(0.95, 0.78, 0.22))
		2:
			# the warrior: a helmet in the shape of a cross, a slit in each arm
			for k in range(4):
				var d := Vector2.from_angle(float(k) * PI * 0.5 + 0.4)
				var sd := d.orthogonal()
				var a := p + d * 4.0
				var z := p + d * 19.0
				b.quad(a - sd * 7.0, z - sd * 5.0, z + sd * 5.0, a + sd * 7.0, DRAC_EARTH[1])
				b.line(p + d * 9.0, p + d * 16.0, Color(0.20, 0.14, 0.12), 2.0)
			_drac_shards(b, p, 8.0, DRAC_EARTH, 9, 6)
		_:
			# the dragon's spine: red and gold tile under a fan of crest spikes
			for k in range(8):
				var d := Vector2.from_angle(float(k) * TAU / 8.0)
				b.polygon(PackedVector2Array([p + d.rotated(-0.22) * 13.0, p + d * 22.0, p + d.rotated(0.22) * 13.0]),
					Color(0.92, 0.48, 0.18) if k % 2 == 0 else Color(0.95, 0.78, 0.22))
			_drac_shards(b, p, 14.0, DRAC_WARM, 13, 12)


func _draw_dove_icon(b: ShapeBatch, p: Vector2, s: float) -> void:
	# tiny faceted street pigeon (original): slate wing facet, ochre breast, no
	# olive sprig and no white dove silhouette
	b.polygon(PackedVector2Array([p + Vector2(-s * 0.9, s * 0.3), p + Vector2(s * 0.5, -s * 0.7), p + Vector2(s * 0.9, s * 0.5)]), C_SLATE)
	b.polygon(PackedVector2Array([p + Vector2(-s * 0.9, s * 0.3), p + Vector2(s * 0.9, s * 0.5), p + Vector2(-s * 0.2, s * 0.9)]), C_OCHRE)
	b.circle(p + Vector2(-s * 0.7, -s * 0.2), s * 0.4, C_CHARCOAL)


# El Colom's gallery: a Gothic palace courtyard off Carrer de Montcada made
# over to cubism, after the style's general manner (no particular work).
# Plain stone flags underfoot so the art and the leash read against them;
# thick stone walls with the arcade's half-columns; faceted canvases hung
# round the walls, each under its own lamp; four faceted sculptures to wind
# the leash round; a faceted rosette let into the floor under a pedestal seen
# from two sides at once; Plaça Reial's pigeons, who flap when greeted; and
# a pointed Gothic doorway out, lamplight from the square through it. What
# never moves is built once and replayed (_colom_static).
const COLOM_BEYOND := Color(0.17, 0.14, 0.13)
const COLOM_WALL := Color(0.58, 0.50, 0.42)
const COLOM_WALL_SHADE := Color(0.42, 0.35, 0.29)
const COLOM_WALL_T := 40.0
const COLOM_SURROUND := 320.0
const COLOM_FLAG := Color(0.74, 0.66, 0.55)
const COLOM_MORTAR := Color(0.46, 0.39, 0.32)
const COLOM_FACETS := [Color(0.82, 0.64, 0.38), Color(0.46, 0.32, 0.22), Color(0.36, 0.42, 0.46), Color(0.30, 0.50, 0.50),
	Color(0.92, 0.88, 0.78), Color(0.72, 0.36, 0.24), Color(0.60, 0.56, 0.48)]
const COLOM_LAMP := Color(1.0, 0.86, 0.62)

var _colom_static: ShapeBatch = null


func _draw_colom_gallery(b: ShapeBatch, t: float) -> void:
	var o: Vector2 = DetourScript.origin_for(main)
	if _colom_static == null:
		_colom_static = ShapeBatch.new()
		_colom_static.lod = true
		_build_colom_static(_colom_static, o)
	_colom_static.append_to(b)

	# the pigeons, pecking about until she says hello
	for i in range(DetourScript.COLOM_DOVE_OFFSETS.size()):
		var dp: Vector2 = o + DetourScript.COLOM_DOVE_OFFSETS[i]
		_draw_peace_dove(b, dp, i, t)

	# the bone over the pedestal, its facets turning in the light
	var bp: Vector2 = o + DetourScript.BONE_POS
	if not main.colom_bone_taken:
		var bc := Vector2(bp.x, bp.y - 34.0 + sin(t * 3.0) * 4.5)
		b.glow(bc, 34.0 + sin(t * 5.0) * 4.0, Color(1.0, 0.86, 0.30, 0.45))
		b.circle(bc + Shade.light * 18.0, 9.0, Color(0.0, 0.0, 0.0, 0.14))
		var turn := sin(t * 1.6)
		var shaft := PackedVector2Array([bc + Vector2(-11.0, -3.5), bc + Vector2(0.0, -5.0 * turn), bc + Vector2(11.0, -3.5),
			bc + Vector2(11.0, 3.5), bc + Vector2(0.0, 5.0), bc + Vector2(-11.0, 3.5)])
		b.polygon(shaft, C_GOLD)
		b.polygon(PackedVector2Array([bc + Vector2(-11.0, -3.5), bc + Vector2(0.0, -5.0 * turn), bc + Vector2(0.0, 5.0), bc + Vector2(-11.0, 3.5)]), Color(1.0, 0.96, 0.66))
		for c: Vector2 in [Vector2(-14.0, -4.0), Vector2(-14.0, 4.0), Vector2(14.0, -4.0), Vector2(14.0, 4.0)]:
			b.polygon(PackedVector2Array([bc + c + Vector2(-4.0, 0.0), bc + c + Vector2(0.0, -4.0), bc + c + Vector2(4.0, 0.0), bc + c + Vector2(0.0, 4.0)]), C_GOLD)
		var sa := fmod(t * 2.8, 1.0) * PI
		b.line(bc + Vector2(cos(sa), sin(sa)) * 7.0, bc - Vector2(cos(sa), sin(sa)) * 7.0, Color.WHITE, 1.8)


func _build_colom_static(b: ShapeBatch, o: Vector2) -> void:
	var rw: float = DetourScript.ROOM_W
	var rh: float = DetourScript.ROOM_H
	var s := COLOM_SURROUND
	var wt := COLOM_WALL_T
	var exit_lo := rw * 0.4
	var exit_hi := rw * 0.6

	# the palace's dark stone, far enough out that no grey shows
	b.rect(Rect2(o.x - s, o.y - s, rw + s * 2.0, s), COLOM_BEYOND)
	b.rect(Rect2(o.x - s, o.y + rh, rw + s * 2.0, s), COLOM_BEYOND)
	b.rect(Rect2(o.x - s, o.y, s, rh), COLOM_BEYOND)
	b.rect(Rect2(o.x + rw, o.y, s, rh), COLOM_BEYOND)

	# the courtyard floor: big stone flags in courses, each a shade of its own
	b.rect(Rect2(o, Vector2(rw, rh)), COLOM_MORTAR)
	var course_h := 66.0
	var ry := 0
	var y := 0.0
	while y < rh - 1.0:
		var x := -fmod(float(ry) * 47.0, 90.0)
		var k := 0
		while x < rw - 1.0:
			var fw := 86.0 + fmod(float(ry * 7 + k * 13) * 9.7, 60.0)
			var x0 := maxf(x, 0.0)
			var x1 := minf(x + fw, rw)
			if x1 - x0 > 4.0:
				var shade := fmod(float(ry * 5 + k * 3) * 0.137, 1.0)
				var col := COLOM_FLAG.darkened(0.04 + shade * 0.10)
				var r := Rect2(o + Vector2(x0 + 1.5, y + 1.5), Vector2(x1 - x0 - 3.0, minf(course_h, rh - y) - 3.0))
				b.rect(r, col)
				b.rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(1.0, 0.97, 0.90, 0.16))
				b.rect(Rect2(r.position + Vector2(0.0, r.size.y - 2.0), Vector2(r.size.x, 2.0)), Color(0.0, 0.0, 0.0, 0.10))
			x += fw
			k += 1
		y += course_h
		ry += 1

	# a faceted rosette let into the floor under the pedestal
	var bp: Vector2 = o + DetourScript.BONE_POS
	var petals := 16
	for k in range(petals):
		var a0 := TAU * float(k) / float(petals)
		var a1 := TAU * float(k + 1) / float(petals)
		var r_out := 92.0 if k % 2 == 0 else 80.0
		var mid := bp + Vector2.from_angle((a0 + a1) * 0.5) * 46.0
		var col: Color = COLOM_FACETS[(k * 3) % COLOM_FACETS.size()]
		b.polygon(PackedVector2Array([bp, bp + Vector2.from_angle(a0) * r_out, mid]), col.lerp(COLOM_FLAG, 0.55))
		b.polygon(PackedVector2Array([bp, mid, bp + Vector2.from_angle(a1) * (172.0 - r_out)]), col.lerp(COLOM_FLAG, 0.35))
	b.arc(bp, 94.0, 0.0, TAU, 48, COLOM_MORTAR, 2.5)

	# warm lamplight pooled on the floor
	for lp: Vector2 in [Vector2(190.0, 330.0), Vector2(570.0, 330.0), Vector2(380.0, 520.0), Vector2(380.0, 200.0)]:
		b.glow(o + lp, 200.0, Color(1.0, 0.86, 0.62, 0.12))

	# the walls, their shadow on the flags, a lighter coping along the top
	for r: Rect2 in [Rect2(o.x - wt, o.y - wt, exit_lo + wt, wt), Rect2(o.x + exit_hi, o.y - wt, rw - exit_hi + wt, wt),
			Rect2(o.x - wt, o.y, wt, rh), Rect2(o.x + rw, o.y, wt, rh), Rect2(o.x - wt, o.y + rh, rw + wt * 2.0, wt)]:
		b.rect(r, COLOM_WALL)
		b.rect(r.grow(-6.0), COLOM_WALL.lightened(0.08))
	b.rect(Rect2(o.x, o.y, rw, 10.0), Color(0.0, 0.0, 0.0, 0.18))
	b.rect(Rect2(o.x, o.y, 10.0, rh), Color(0.0, 0.0, 0.0, 0.18))
	b.rect(Rect2(o.x + rw - 4.0, o.y, 4.0, rh), Color(0.0, 0.0, 0.0, 0.10))

	# the arcade's half-columns, standing out of the side walls
	for k in range(5):
		var cy := o.y + 70.0 + float(k) * 130.0
		for cx: float in [o.x, o.x + rw]:
			var c := Vector2(cx, cy)
			b.circle(c + Shade.light * 5.0, 15.0, Color(0.0, 0.0, 0.0, 0.20))
			b.circle(c, 14.0, COLOM_WALL_SHADE)
			b.circle(c - Shade.light * 2.0, 11.0, COLOM_WALL.lightened(0.12))

	# the way out: a pointed doorway, its leaves folded back, the square's
	# lamplight on the threshold
	var ep: Vector2 = o + DetourScript.ROOM_EXIT
	b.rect(Rect2(o.x + exit_lo, o.y - wt - 30.0, exit_hi - exit_lo, wt + 30.0), Color(0.10, 0.08, 0.07))
	b.glow(Vector2(ep.x, o.y + 8.0), 130.0, Color(1.0, 0.82, 0.52, 0.32))
	var arch := PackedVector2Array()
	for k in range(13):
		var u := float(k) / 12.0
		var ax := lerpf(o.x + exit_lo - 8.0, o.x + exit_hi + 8.0, u)
		var ay := o.y - wt - 4.0 - sin(u * PI) * 18.0 - (1.0 - absf(u - 0.5) * 2.0) * 12.0
		arch.append(Vector2(ax, ay))
	for k in range(arch.size() - 1):
		b.line(arch[k], arch[k + 1], COLOM_WALL.lightened(0.2), 5.0)
	for side: int in [0, 1]:
		var hx := o.x + (exit_lo if side == 0 else exit_hi)
		var dir := 1.0 if side == 0 else -1.0
		b.quad(Vector2(hx, o.y - 2.0), Vector2(hx + dir * 10.0, o.y - 2.0), Vector2(hx + dir * 10.0, o.y + 34.0), Vector2(hx, o.y + 30.0), Color(0.40, 0.24, 0.14))
		for k in range(3):
			b.line(Vector2(hx + dir * 2.0, o.y + 4.0 + float(k) * 10.0), Vector2(hx + dir * 8.0, o.y + 4.0 + float(k) * 10.0), Color(0.22, 0.13, 0.08), 1.5)
		b.circle(Vector2(hx, o.y - 4.0), 9.0, COLOM_WALL_SHADE)

	# the canvases round the walls, each under a lamp
	var hangs := [
		[Rect2(70.0, 8.0, 130.0, 70.0), 0], [Rect2(560.0, 8.0, 130.0, 70.0), 1],
		[Rect2(8.0, 150.0, 72.0, 120.0), 2], [Rect2(8.0, 410.0, 72.0, 120.0), 3],
		[Rect2(680.0, 150.0, 72.0, 120.0), 4], [Rect2(680.0, 410.0, 72.0, 120.0), 5],
		[Rect2(210.0, 582.0, 120.0, 70.0), 6], [Rect2(430.0, 582.0, 120.0, 70.0), 7],
	]
	for h: Array in hangs:
		var r: Rect2 = h[0]
		_colom_canvas(b, Rect2(o + r.position, r.size), int(h[1]))

	# the pedestal, seen from the front and the side at once
	b.polygon(PackedVector2Array([bp + Vector2(-22.0, 22.0), bp + Vector2(22.0, 22.0), bp + Vector2(22.0, 22.0) + Shade.light * 40.0,
		bp + Vector2(-22.0, 22.0) + Shade.light * 40.0]), Color(0.0, 0.0, 0.0, 0.20))
	b.rect(Rect2(bp + Vector2(-22.0, -22.0), Vector2(44.0, 44.0)), Color(0.92, 0.88, 0.78))
	b.polygon(PackedVector2Array([bp + Vector2(-22.0, 22.0), bp + Vector2(22.0, 22.0), bp + Vector2(16.0, 34.0), bp + Vector2(-28.0, 34.0)]), Color(0.82, 0.64, 0.38))
	b.polygon(PackedVector2Array([bp + Vector2(22.0, -22.0), bp + Vector2(32.0, -14.0), bp + Vector2(26.0, 28.0), bp + Vector2(22.0, 22.0)]), Color(0.36, 0.42, 0.46))
	b.line(bp + Vector2(-22.0, -22.0), bp + Vector2(22.0, 22.0), Color(0.0, 0.0, 0.0, 0.18), 1.5)
	for e: Array in [[Vector2(-22.0, -22.0), Vector2(22.0, -22.0)], [Vector2(22.0, -22.0), Vector2(22.0, 22.0)],
			[Vector2(22.0, 22.0), Vector2(-22.0, 22.0)], [Vector2(-22.0, 22.0), Vector2(-22.0, -22.0)]]:
		b.line(bp + (e[0] as Vector2), bp + (e[1] as Vector2), C_CHARCOAL, 1.6)

	# the sculptures, each on its plinth under a lamp
	for i in range(DetourScript.COLOM_SCULPTURE_OFFSETS.size()):
		var sp: Vector2 = o + DetourScript.COLOM_SCULPTURE_OFFSETS[i]
		b.glow(sp + Vector2(0.0, -10.0), 70.0, Color(1.0, 0.86, 0.62, 0.16))
		_draw_colom_sculpture(b, sp, i, 0.0)


# a cubist canvas: the picture cut into facets of a few earth colours, with
# one thing to find in it (a sound hole, an eye seen two ways, a bottle, a
# fan of strings), in a dark frame with the lamp's light on it
func _colom_canvas(b: ShapeBatch, r: Rect2, key: int) -> void:
	b.glow(r.get_center(), maxf(r.size.x, r.size.y) * 0.9, Color(1.0, 0.86, 0.62, 0.14))
	b.rect(Rect2(r.position + Vector2(3.0, 4.0), r.size), Color(0.0, 0.0, 0.0, 0.30))
	b.rect(r, Color(0.20, 0.13, 0.09))
	var c := r.grow(-5.0)
	b.rect(c, Color(0.90, 0.86, 0.76))
	# a jittered grid, each cell split corner to corner: the facets
	var nx := 4 if c.size.x > c.size.y else 3
	var ny := 3 if c.size.x > c.size.y else 4
	var pts: Array[Vector2] = []
	for j in range(ny + 1):
		for i in range(nx + 1):
			var u := float(i) / float(nx)
			var v := float(j) / float(ny)
			var jx := 0.0 if i == 0 or i == nx else (fmod(float(key * 31 + i * 7 + j * 13) * 0.618, 1.0) - 0.5) * c.size.x / float(nx) * 0.7
			var jy := 0.0 if j == 0 or j == ny else (fmod(float(key * 17 + i * 11 + j * 5) * 0.618, 1.0) - 0.5) * c.size.y / float(ny) * 0.7
			pts.append(c.position + Vector2(u * c.size.x + jx, v * c.size.y + jy))
	for j in range(ny):
		for i in range(nx):
			var a := pts[j * (nx + 1) + i]
			var bq := pts[j * (nx + 1) + i + 1]
			var cq := pts[(j + 1) * (nx + 1) + i + 1]
			var d := pts[(j + 1) * (nx + 1) + i]
			var ci := (key * 3 + i * 2 + j * 5) % COLOM_FACETS.size()
			var c1: Color = COLOM_FACETS[ci]
			var c2: Color = COLOM_FACETS[(ci + 2) % COLOM_FACETS.size()]
			if (i + j + key) % 2 == 0:
				b.polygon(PackedVector2Array([a, bq, cq]), c1)
				b.polygon(PackedVector2Array([a, cq, d]), c2)
				b.line(a, cq, Color(0.12, 0.10, 0.08, 0.7), 1.2)
			else:
				b.polygon(PackedVector2Array([a, bq, d]), c1)
				b.polygon(PackedVector2Array([bq, cq, d]), c2)
				b.line(bq, d, Color(0.12, 0.10, 0.08, 0.7), 1.2)
	var mid := c.get_center()
	var s := minf(c.size.x, c.size.y)
	match key % 4:
		0:
			b.circle(mid, s * 0.16, Color(0.12, 0.10, 0.08))
			for k in range(4):
				var sx := mid.x - s * 0.12 + float(k) * s * 0.08
				b.line(Vector2(sx, c.position.y + 4.0), Vector2(sx, c.end.y - 4.0), Color(0.96, 0.92, 0.84, 0.8), 1.0)
		1:
			b.polygon(PackedVector2Array([mid + Vector2(-s * 0.30, 0.0), mid + Vector2(0.0, -s * 0.16), mid + Vector2(s * 0.30, 0.0), mid + Vector2(0.0, s * 0.16)]), Color(0.96, 0.92, 0.84))
			b.circle(mid + Vector2(-s * 0.05, 0.0), s * 0.09, Color(0.30, 0.50, 0.50))
			b.circle(mid + Vector2(-s * 0.05, 0.0), s * 0.04, Color(0.10, 0.08, 0.06))
			b.line(mid + Vector2(s * 0.06, -s * 0.24), mid + Vector2(s * 0.14, s * 0.26), Color(0.10, 0.08, 0.06), 1.6)
		2:
			b.rect(Rect2(mid + Vector2(-s * 0.10, -s * 0.10), Vector2(s * 0.20, s * 0.42)), Color(0.30, 0.50, 0.50))
			b.rect(Rect2(mid + Vector2(-s * 0.05, -s * 0.30), Vector2(s * 0.10, s * 0.20)), Color(0.30, 0.50, 0.50).darkened(0.25))
			b.line(mid + Vector2(s * 0.10, -s * 0.10), mid + Vector2(s * 0.10, s * 0.32), Color(0.96, 0.92, 0.84), 1.4)
		3:
			for k in range(5):
				var aa := -PI * 0.5 + (float(k) - 2.0) * 0.28
				b.line(mid + Vector2(0.0, s * 0.30), mid + Vector2(0.0, s * 0.30) + Vector2.from_angle(aa) * s * 0.55, Color(0.10, 0.08, 0.06), 1.3)
	b.rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(0.55, 0.40, 0.26))


func _draw_peace_dove(b: ShapeBatch, p: Vector2, i: int, t: float) -> void:
	# one of Plaça Reial's pigeons (an ordinary street pigeon, never a white
	# dove, no olive branch), cut into facets: slate back, paler wing with its
	# two dark bars, a neck that shines green and violet, pink feet. It pecks
	# about, and when she greets it, it flaps.
	var flap: float = DetourScript.dove_cooldown[i] if i < DetourScript.dove_cooldown.size() else 0.0
	var dir := -1.0 if i % 2 == 0 else 1.0
	var peck := maxf(0.0, sin(t * 2.2 + float(i) * 2.1)) if flap <= 0.0 else 0.0
	var hop := sin(flap * TAU * 3.0) * 4.0 * flap
	var c := p + Vector2(0.0, -absf(hop))
	b.ellipse(p + Vector2(3.0, 9.0), 15.0, 6.0, Color(0.0, 0.0, 0.0, 0.22))
	b.line(p + Vector2(-3.0, 6.0), p + Vector2(-4.0, 12.0), Color(0.86, 0.46, 0.50), 1.8)
	b.line(p + Vector2(3.0, 6.0), p + Vector2(4.0, 12.0), Color(0.86, 0.46, 0.50), 1.8)
	if flap > 0.0:
		var w := 0.6 + 0.4 * sin(t * 30.0)
		for side: float in [-1.0, 1.0]:
			b.polygon(PackedVector2Array([c + Vector2(side * 4.0, -4.0), c + Vector2(side * 26.0 * w, -14.0), c + Vector2(side * 22.0 * w, 2.0)]), Color(0.62, 0.66, 0.72))
			b.line(c + Vector2(side * 10.0 * w, -6.0), c + Vector2(side * 18.0 * w, -2.0), Color(0.22, 0.22, 0.26), 1.4)
	# body: back and breast facets, the tail behind
	b.polygon(PackedVector2Array([c + Vector2(-12.0 * dir, -2.0), c + Vector2(2.0 * dir, -8.0), c + Vector2(14.0 * dir, -2.0), c + Vector2(2.0 * dir, 8.0)]), Color(0.46, 0.50, 0.58))
	b.polygon(PackedVector2Array([c + Vector2(-12.0 * dir, -2.0), c + Vector2(2.0 * dir, 8.0), c + Vector2(-8.0 * dir, 7.0)]), Color(0.60, 0.62, 0.68))
	b.polygon(PackedVector2Array([c + Vector2(12.0 * dir, -3.0), c + Vector2(22.0 * dir, -1.0), c + Vector2(22.0 * dir, 4.0), c + Vector2(12.0 * dir, 3.0)]), Color(0.30, 0.32, 0.38))
	if flap <= 0.0:
		b.polygon(PackedVector2Array([c + Vector2(-2.0 * dir, -6.0), c + Vector2(12.0 * dir, -3.0), c + Vector2(4.0 * dir, 5.0)]), Color(0.70, 0.73, 0.78))
		b.line(c + Vector2(3.0 * dir, -4.0), c + Vector2(7.0 * dir, 2.0), Color(0.18, 0.18, 0.22), 1.6)
		b.line(c + Vector2(6.0 * dir, -4.0), c + Vector2(10.0 * dir, 1.0), Color(0.18, 0.18, 0.22), 1.6)
	# neck and head, dipping to peck
	var hp := c + Vector2(-14.0 * dir, -4.0 + peck * 7.0)
	b.polygon(PackedVector2Array([c + Vector2(-8.0 * dir, -5.0), hp + Vector2(2.0 * dir, -3.0), hp + Vector2(2.0 * dir, 4.0), c + Vector2(-8.0 * dir, 3.0)]), Color(0.28, 0.56, 0.46))
	b.polygon(PackedVector2Array([c + Vector2(-8.0 * dir, 3.0), hp + Vector2(2.0 * dir, 4.0), c + Vector2(-11.0 * dir, 5.0)]), Color(0.52, 0.34, 0.60))
	b.circle(hp, 5.0, Color(0.44, 0.48, 0.56))
	b.circle(hp + Vector2(-1.5 * dir, -1.5), 1.4, Color(0.92, 0.50, 0.20))
	b.polygon(PackedVector2Array([hp + Vector2(-4.0 * dir, -1.0), hp + Vector2(-9.0 * dir, 1.0), hp + Vector2(-4.0 * dir, 2.0)]), Color(0.24, 0.22, 0.24))


func _draw_colom_sculpture(b: ShapeBatch, p: Vector2, idx: int, _t: float) -> void:
	# lit from the upper left like the rest of the world: a light facet and a
	# shade facet on every form, and a shadow thrown down and to the right
	b.polygon(PackedVector2Array([p + Vector2(-14.0, 6.0), p + Vector2(14.0, 6.0), p + Vector2(40.0, 30.0), p + Vector2(12.0, 30.0)]), Color(0.0, 0.0, 0.0, 0.20))
	b.rect(Rect2(p + Vector2(-16.0, -6.0), Vector2(32.0, 16.0)), Color(0.36, 0.30, 0.26))
	b.rect(Rect2(p + Vector2(-16.0, -10.0), Vector2(32.0, 6.0)), Color(0.56, 0.48, 0.40))
	match idx:
		0:
			# a guitar taken apart and put back in planes
			b.polygon(PackedVector2Array([p + Vector2(-22.0, -14.0), p + Vector2(-10.0, -52.0), p + Vector2(4.0, -40.0), p + Vector2(0.0, -10.0)]), Color(0.86, 0.68, 0.40))
			b.polygon(PackedVector2Array([p + Vector2(0.0, -10.0), p + Vector2(4.0, -40.0), p + Vector2(22.0, -34.0), p + Vector2(20.0, -8.0)]), Color(0.62, 0.44, 0.26))
			b.circle(p + Vector2(0.0, -26.0), 7.0, Color(0.12, 0.10, 0.08))
			b.rect(Rect2(p + Vector2(-3.0, -72.0), Vector2(6.0, 26.0)), Color(0.36, 0.24, 0.16))
			for k in range(3):
				var sx := -3.0 + float(k) * 3.0
				b.line(p + Vector2(sx, -70.0), p + Vector2(sx, -14.0), Color(0.96, 0.94, 0.88, 0.85), 1.0)
		1:
			# a harlequin in lozenges
			var top := p + Vector2(0.0, -60.0)
			b.polygon(PackedVector2Array([top, p + Vector2(18.0, -32.0), p + Vector2(0.0, -8.0)]), Color(0.62, 0.30, 0.20))
			b.polygon(PackedVector2Array([top, p + Vector2(0.0, -8.0), p + Vector2(-18.0, -32.0)]), Color(0.84, 0.44, 0.30))
			b.polygon(PackedVector2Array([p + Vector2(0.0, -46.0), p + Vector2(8.0, -32.0), p + Vector2(0.0, -20.0), p + Vector2(-8.0, -32.0)]), Color(0.30, 0.50, 0.50))
			b.polygon(PackedVector2Array([p + Vector2(-14.0, -62.0), p + Vector2(14.0, -62.0), p + Vector2(0.0, -70.0)]), Color(0.14, 0.12, 0.12))
			b.line(p + Vector2(-18.0, -32.0), p + Vector2(18.0, -32.0), Color(0.12, 0.10, 0.08), 1.6)
		2:
			# a hound, its face seen from the front and the side at once
			b.polygon(PackedVector2Array([p + Vector2(-18.0, -24.0), p + Vector2(-4.0, -56.0), p + Vector2(-2.0, -10.0), p + Vector2(-14.0, -12.0)]), Color(0.58, 0.64, 0.68))
			b.polygon(PackedVector2Array([p + Vector2(-4.0, -56.0), p + Vector2(18.0, -40.0), p + Vector2(26.0, -20.0), p + Vector2(-2.0, -10.0)]), Color(0.36, 0.42, 0.46))
			b.polygon(PackedVector2Array([p + Vector2(-18.0, -24.0), p + Vector2(-30.0, -14.0), p + Vector2(-14.0, -10.0)]), Color(0.46, 0.32, 0.22))
			b.polygon(PackedVector2Array([p + Vector2(-4.0, -56.0), p + Vector2(4.0, -66.0), p + Vector2(8.0, -48.0)]), Color(0.46, 0.32, 0.22))
			b.rect(Rect2(p + Vector2(18.0, -24.0), Vector2(10.0, 8.0)), Color(0.12, 0.10, 0.08))
			b.circle(p + Vector2(-9.0, -34.0), 3.0, Color(0.94, 0.90, 0.80))
			b.circle(p + Vector2(-9.0, -34.0), 1.4, Color(0.10, 0.08, 0.06))
			b.circle(p + Vector2(10.0, -34.0), 2.6, Color(0.30, 0.50, 0.50))
		3:
			# a jug and a palette cutting through each other
			b.polygon(PackedVector2Array([p + Vector2(-12.0, -56.0), p + Vector2(10.0, -56.0), p + Vector2(16.0, -24.0), p + Vector2(-16.0, -24.0)]), Color(0.78, 0.40, 0.26))
			b.polygon(PackedVector2Array([p + Vector2(0.0, -56.0), p + Vector2(10.0, -56.0), p + Vector2(16.0, -24.0), p + Vector2(2.0, -24.0)]), Color(0.58, 0.28, 0.18))
			b.arc(p + Vector2(16.0, -44.0), 7.0, -PI * 0.5, PI * 0.5, 8, Color(0.58, 0.28, 0.18), 3.0)
			b.polygon(PackedVector2Array([p + Vector2(-22.0, -22.0), p + Vector2(18.0, -30.0), p + Vector2(22.0, -10.0), p + Vector2(-16.0, -8.0)]), Color(0.92, 0.88, 0.78))
			b.circle(p + Vector2(12.0, -18.0), 3.4, Color(0.36, 0.30, 0.26))
			b.circle(p + Vector2(-10.0, -16.0), 2.6, Color(0.82, 0.24, 0.18))
			b.circle(p + Vector2(-3.0, -19.0), 2.6, Color(0.92, 0.74, 0.20))
			b.circle(p + Vector2(4.0, -21.0), 2.6, Color(0.22, 0.38, 0.64))
	# the base the leash winds round
	b.circle(p + Shade.light * 2.0, 9.0, Color(0.0, 0.0, 0.0, 0.25))
	b.circle(p, 8.0, Color(0.30, 0.25, 0.22))
	b.circle(p - Shade.light * 1.5, 5.5, Color(0.56, 0.48, 0.40))


# The way-out sign: a small plaque sized to its words, set clear of the
# doorway (below the gates and leaves, which reach 36 px into the room; below
# El Somni's door, which stands in the sand), so nothing is drawn over it.
const EXIT_SIGN_Y := 60.0
const SOMNI_SIGN_BELOW := 42.0
const EXIT_SIGN_PX := 11


func _exit_sign(f: Font, at: Vector2, text: String, plate: Color, ink: Color) -> void:
	var sz := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, EXIT_SIGN_PX)
	var r := Rect2(at - Vector2(sz.x * 0.5 + 8.0, 10.0), Vector2(sz.x + 16.0, 20.0))
	draw_rect(Rect2(r.position + Vector2(2.0, 2.0), r.size), Color(0.0, 0.0, 0.0, 0.22))
	draw_rect(r, plate)
	draw_rect(r, ink, false, 1.2)
	draw_string(f, Vector2(r.position.x + 8.0, at.y + float(EXIT_SIGN_PX) * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, EXIT_SIGN_PX, ink)


func _draw_labels() -> void:
	var f := ThemeDB.fallback_font
	var is_drac: bool = main.detour_kind == "drac" or main.lvl == "street"
	var is_estel: bool = main.detour_kind == "estel" or main.lvl == "montjuic"
	var is_colom: bool = main.detour_kind == "colom" or main.lvl == "reial"

	# Street entrance banner labels
	var dp: Vector2 = main.detour_door_pos
	if dp != Vector2.ZERO:
		var bp := dp + Vector2(26.0, -56.0)
		if is_drac:
			var dbp := dp + DRAC_BANNER_AT
			var tw := DRAC_BANNER_W - 8.0
			draw_string(f, dbp + Vector2(-tw * 0.5, -1.0), "EXPOSICIÓ - ENTRADA LLIURE", HORIZONTAL_ALIGNMENT_CENTER, tw, 8, C_WROUGHT_IRON)
			draw_string(f, dbp + Vector2(-tw * 0.5, 9.0), "«EL DRAC»", HORIZONTAL_ALIGNMENT_CENTER, tw, 9, C_TRENCADIS_GOLD)
			var easel_p := dp + Vector2(64.0, 38.0)
			draw_string(f, easel_p + Vector2(-8.0, 0.0), "«EL DRAC»", HORIZONTAL_ALIGNMENT_CENTER, 16, 7, C_WHITE)
		elif is_colom:
			draw_string(f, bp + Vector2(-40.0, -1.0), "EXPOSICIÓ - ENTRADA LLIURE", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, C_CHARCOAL)
			draw_string(f, bp + Vector2(-40.0, 9.0), "«EL COLOM»", HORIZONTAL_ALIGNMENT_CENTER, 80, 9, C_TERRACOTTA)
			var easel_p := dp + Vector2(64.0, 38.0)
			draw_string(f, easel_p + Vector2(-8.0, 0.0), "«EL COLOM»", HORIZONTAL_ALIGNMENT_CENTER, 16, 7, C_WHITE)
		elif is_estel:
			draw_string(f, bp + Vector2(-40.0, -1.0), "EXPOSICIÓ - ENTRADA LLIURE", HORIZONTAL_ALIGNMENT_CENTER, 80, 8, C_BLACK)
			draw_string(f, bp + Vector2(-40.0, 9.0), "«L'ESTEL»", HORIZONTAL_ALIGNMENT_CENTER, 80, 9, C_RED)
			var easel_p := dp + Vector2(64.0, 38.0)
			draw_string(f, easel_p + Vector2(-8.0, 0.0), "«L'ESTEL»", HORIZONTAL_ALIGNMENT_CENTER, 16, 7, C_WHITE)
		else:
			draw_string(f, bp + Vector2(-62.0, -1.0), "EXPOSICIÓ - ENTRADA LLIURE", HORIZONTAL_ALIGNMENT_CENTER, 124, 8, Color.WHITE)
			draw_string(f, bp + Vector2(-62.0, 9.0), "«EL SOMNI»", HORIZONTAL_ALIGNMENT_CENTER, 124, 9, C_CARPET_GOLD)
			var easel_p := dp + Vector2(62.0, 38.0)
			draw_string(f, easel_p + Vector2(-17.0, 2.0), "GALERIA", HORIZONTAL_ALIGNMENT_CENTER, 34, 7, Color.WHITE)

	# Detour gallery labels
	var o: Vector2 = DetourScript.origin_for(main)
	if main.detour_active or absf(main.cam.position.y - (o.y + DetourScript.ROOM_H * 0.5)) < 700.0:
		var ep: Vector2 = o + DetourScript.ROOM_EXIT
		var bp: Vector2 = o + DetourScript.BONE_POS
		if is_drac:
			_exit_sign(f, Vector2(ep.x, o.y + EXIT_SIGN_Y), "SORTIDA - A LA RAMBLA", DRAC_MORTAR, C_WROUGHT_IRON)
			if main.drac_bone_taken:
				draw_string(f, bp + Vector2(-30.0, 2.0), "COL·LECCIONAT", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, C_TRENCADIS_GOLD)
		elif is_colom:
			_exit_sign(f, Vector2(ep.x, o.y + EXIT_SIGN_Y), "SORTIDA - A PLAÇA REIAL", Color(0.24, 0.15, 0.10), Color(0.98, 0.90, 0.74))
			if main.colom_bone_taken:
				draw_string(f, bp + Vector2(-30.0, 2.0), "COL·LECCIONAT", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, C_TERRACOTTA)
		elif is_estel:
			_exit_sign(f, Vector2(ep.x, o.y + EXIT_SIGN_Y), "SORTIDA - A MONTJUÏC", C_WHITE, C_BLACK)
			if main.estel_bone_taken:
				draw_string(f, bp + Vector2(-30.0, 2.0), "COL·LECCIONAT", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, C_RED)
		else:
			_exit_sign(f, ep + Vector2(0.0, SOMNI_SIGN_BELOW), "SORTIDA - AL GÒTIC", SOMNI_WALL, SOMNI_GILT_HI)
			if main.somni_bone_taken:
				draw_string(f, bp + Vector2(-30.0, 2.0), "COL·LECCIONAT", HORIZONTAL_ALIGNMENT_CENTER, 60, 8, C_CLOCK_GOLD)
