class_name CityMap
extends RefCounted

# Stylized Barcelona & Catalonia city map for walk select (1.8 finishing pass).
# Normalized coordinates in [0.06..0.94] x [0.10..0.88] mirror real geography:
# Mediterranean sea along the bottom-right, Collserola hills along the top-left,
# Ciutat Vella & Eixample in the heart, Besos & Badalona to the northeast, and
# Catalonia's outlying day-trips (Sitges, Tarragona, Montserrat, Vic, La Molina,
# Girona, Cami de Ronda) along the outer ring.

const Kit := preload("res://hud/ui_kit.gd")
const Icons := preload("res://hud/ui_icons.gd")

const POS: Dictionary = {
	# Outlying Catalonia (SW -> NW -> N -> NE)
	"tarragona": Vector2(0.08, 0.84),
	"sitges": Vector2(0.16, 0.80),
	"aeroport": Vector2(0.24, 0.77),
	"montserrat": Vector2(0.11, 0.24),
	"molina": Vector2(0.32, 0.10),
	"vic": Vector2(0.54, 0.11),
	"girona": Vector2(0.77, 0.13),
	"ronda": Vector2(0.91, 0.22),

	# Collserola, Sarria & upper hills (NW -> N)
	"trail": Vector2(0.22, 0.30),
	"tibidabo": Vector2(0.30, 0.22),
	"aigues": Vector2(0.38, 0.25),
	"boars": Vector2(0.24, 0.39),
	"sarria": Vector2(0.28, 0.48),
	"horta": Vector2(0.49, 0.24),
	"carmel": Vector2(0.45, 0.31),
	"guell": Vector2(0.41, 0.37),
	"gracia": Vector2(0.45, 0.44),

	# Diagonal, Eixample & inner north
	"partit": Vector2(0.22, 0.56),
	"diagonal": Vector2(0.35, 0.50),
	"eixample": Vector2(0.47, 0.52),
	"superilla": Vector2(0.53, 0.48),
	"santpau": Vector2(0.57, 0.36),
	"encants": Vector2(0.62, 0.45),
	"vet": Vector2(0.39, 0.45),
	"site": Vector2(0.55, 0.41),
	"metro": Vector2(0.42, 0.56),
	"station": Vector2(0.31, 0.61),

	# Montjuic, Poble-sec & SW urban
	"espanya": Vector2(0.36, 0.66),
	"poble": Vector2(0.30, 0.70),
	"montjuic": Vector2(0.38, 0.74),
	"atraccions": Vector2(0.33, 0.78),
	"blai": Vector2(0.42, 0.68),

	# Ciutat Vella heart (tightly spaced around the old town)
	"tutorial": Vector2(0.45, 0.61),
	"barri": Vector2(0.49, 0.59),
	"raval": Vector2(0.46, 0.65),
	"angels": Vector2(0.48, 0.62),
	"market": Vector2(0.50, 0.66),
	"street": Vector2(0.52, 0.69),
	"reial": Vector2(0.54, 0.65),
	"oldtown": Vector2(0.56, 0.62),
	"llucia": Vector2(0.58, 0.58),
	"rain": Vector2(0.52, 0.57),
	"spook": Vector2(0.55, 0.54),
	"neteja": Vector2(0.59, 0.66),
	"port": Vector2(0.51, 0.76),

	# Ciutadella, seafront & Poblenou
	"ciutadella": Vector2(0.62, 0.61),
	"park": Vector2(0.65, 0.56),
	"beach": Vector2(0.63, 0.71),
	"poblenou": Vector2(0.68, 0.52),
	"forum": Vector2(0.75, 0.58),
	"llevant": Vector2(0.79, 0.53),

	# Besos, Sant Adria, Santa Coloma & Badalona (NE)
	"besos": Vector2(0.72, 0.42),
	"santacoloma": Vector2(0.67, 0.33),
	"scrap": Vector2(0.75, 0.34),
	"xemeneies": Vector2(0.81, 0.44),
	"cremada": Vector2(0.85, 0.37),
}


static func pos_of(id: String) -> Vector2:
	return POS.get(id, Vector2(0.5, 0.5))


static func pos_in(rect: Rect2, id: String) -> Vector2:
	var n := pos_of(id)
	return Vector2(rect.position.x + n.x * rect.size.x, rect.position.y + n.y * rect.size.y)


# Directional navigation on the map: pick the closest pin in the requested
# direction, weighting sideways offset so pressing right/left/up/down feels
# natural across the city.
static func nearest(cur_id: String, dir: Vector2, ids: Array) -> String:
	if dir.length_squared() < 0.01 or ids.is_empty():
		return cur_id
	var nd := dir.normalized()
	var origin := pos_of(cur_id)
	var best := ""
	var best_score := INF
	for lv_v in ids:
		var lv := String(lv_v)
		if lv == cur_id:
			continue
		var d := pos_of(lv) - origin
		var along := d.dot(nd)
		if along <= 0.015:
			continue
		var perp := absf(d.cross(nd))
		if perp > along * 1.85:
			continue
		var score := along + perp * 2.1
		if score < best_score:
			best_score = score
			best = lv
	return best if best != "" else cur_id


static func hit_pin(rect: Rect2, p: Vector2, ids: Array, max_r := 18.0) -> String:
	var best := ""
	var best_d2 := max_r * max_r
	for lv_v in ids:
		var lv := String(lv_v)
		var d2 := pos_in(rect, lv).distance_squared_to(p)
		if d2 < best_d2:
			best_d2 = d2
			best = lv
	return best


static func draw_map(canvas: CanvasItem, rect: Rect2, selected: String, t: float) -> void:
	# Land base in deep navy-slate
	canvas.draw_rect(rect, Color(0.09, 0.13, 0.21))

	# Mediterranean Sea polygon along the bottom-right diagonal
	var coast := PackedVector2Array([
		Vector2(rect.position.x + rect.size.x * 0.00, rect.position.y + rect.size.y * 0.94),
		Vector2(rect.position.x + rect.size.x * 0.14, rect.position.y + rect.size.y * 0.87),
		Vector2(rect.position.x + rect.size.x * 0.28, rect.position.y + rect.size.y * 0.84),
		Vector2(rect.position.x + rect.size.x * 0.44, rect.position.y + rect.size.y * 0.82),
		Vector2(rect.position.x + rect.size.x * 0.56, rect.position.y + rect.size.y * 0.78),
		Vector2(rect.position.x + rect.size.x * 0.68, rect.position.y + rect.size.y * 0.70),
		Vector2(rect.position.x + rect.size.x * 0.80, rect.position.y + rect.size.y * 0.58),
		Vector2(rect.position.x + rect.size.x * 0.90, rect.position.y + rect.size.y * 0.40),
		Vector2(rect.position.x + rect.size.x * 0.98, rect.position.y + rect.size.y * 0.22),
		Vector2(rect.end.x, rect.position.y + rect.size.y * 0.18),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	canvas.draw_colored_polygon(coast, Color(0.05, 0.16, 0.26))
	# Soft turquoise coastline line
	var shore := PackedVector2Array()
	for i in range(10):
		shore.append(coast[i])
	canvas.draw_polyline(shore, Color(Kit.TURQUOISE, 0.42), 2.2, true)

	# Subtle Collserola ridge contours in the NW
	var ridge := PackedVector2Array([
		Vector2(rect.position.x + rect.size.x * 0.15, rect.position.y + rect.size.y * 0.44),
		Vector2(rect.position.x + rect.size.x * 0.26, rect.position.y + rect.size.y * 0.27),
		Vector2(rect.position.x + rect.size.x * 0.42, rect.position.y + rect.size.y * 0.19),
		Vector2(rect.position.x + rect.size.x * 0.56, rect.position.y + rect.size.y * 0.25),
	])
	canvas.draw_polyline(ridge, Color(0.32, 0.50, 0.40, 0.22), 3.0, true)

	# Subtle Diagonal & Besos river cues
	canvas.draw_line(
		Vector2(rect.position.x + rect.size.x * 0.20, rect.position.y + rect.size.y * 0.55),
		Vector2(rect.position.x + rect.size.x * 0.75, rect.position.y + rect.size.y * 0.55),
		Color(1.0, 1.0, 1.0, 0.06), 1.5, true)
	canvas.draw_line(
		Vector2(rect.position.x + rect.size.x * 0.69, rect.position.y + rect.size.y * 0.24),
		Vector2(rect.position.x + rect.size.x * 0.77, rect.position.y + rect.size.y * 0.59),
		Color(Kit.TURQUOISE, 0.22), 2.4, true)

	# Chapter route trail for the active chapter
	var chs := Game.chapters()
	var ci := Game.chapter_index(selected)
	var active_walks: Array = chs[ci] if ci >= 0 and ci < chs.size() else []
	if active_walks.size() >= 2:
		var pts := PackedVector2Array()
		for lv in active_walks:
			pts.append(pos_in(rect, String(lv)))
		canvas.draw_polyline(pts, Color(Kit.SAFFRON, 0.24), 1.8, true)

	# All walk pins (draw selected last so it sits on top)
	for lv_v in Game.CAROUSEL:
		var lv := String(lv_v)
		if lv == selected:
			continue
		_draw_pin(canvas, rect, lv, false, lv in active_walks, t)
	_draw_pin(canvas, rect, selected, true, true, t)

	# Crisp frame border
	canvas.draw_rect(rect, Color(1.0, 1.0, 1.0, 0.12), false, 1.5)


static func _draw_pin(canvas: CanvasItem, rect: Rect2, lv: String, is_sel: bool, in_ch: bool, t: float) -> void:
	var p := pos_in(rect, lv)
	var open := Game.is_unlocked(lv)
	var is_boss := lv in Game.BOSS_WALKS
	var is_chase := lv in Game.CHASE_WALKS
	var col: Color = Kit.INK
	if is_boss:
		col = Kit.TURQUOISE
	elif is_chase:
		col = Kit.MAGENTA
	if is_sel:
		col = Kit.SAFFRON
	elif not in_ch:
		col = Color(col, 0.52)

	var rad := 7.5 if is_sel else (5.0 if in_ch else 3.8)
	if is_chase:
		var dia := PackedVector2Array([
			p + Vector2(0, -rad - 1.2), p + Vector2(rad + 1.2, 0),
			p + Vector2(0, rad + 1.2), p + Vector2(-rad - 1.2, 0),
		])
		if open or is_sel:
			canvas.draw_colored_polygon(dia, col)
		else:
			dia.append(dia[0])
			canvas.draw_polyline(dia, Color(col, 0.55), 1.4)
	else:
		if open or is_sel:
			canvas.draw_circle(p, rad, col)
		else:
			canvas.draw_arc(p, rad, 0.0, TAU, 14, Color(col, 0.5), 1.4)
		if is_boss:
			canvas.draw_arc(p, rad + 3.2, 0.0, TAU, 18, Color(col, 0.9 if (open or is_sel) else 0.45), 1.8)

	if is_sel:
		var pulse := 1.0 + 0.16 * sin(t * 5.0)
		canvas.draw_arc(p, (rad + 4.5) * pulse, 0.0, TAU, 24, Color(Kit.SAFFRON, 0.72), 2.0)
	elif open and Game.stars(lv) >= 3:
		canvas.draw_circle(p + Vector2(0.0, -rad - 4.0), 1.8, Kit.SAFFRON)
