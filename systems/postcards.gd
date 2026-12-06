class_name Postcards
extends RefCounted

# Collectible Barcelona & Catalonia postcards earned by winning at least one
# star on a walk (1.8 finishing pass). Drawn procedurally in Trencadis style
# using each walk's real campaign sky, theme motif, postage stamp and postmark.

const Kit := preload("res://hud/ui_kit.gd")
const Icons := preload("res://hud/ui_icons.gd")
const SkyLook := preload("res://systems/sky.gd")

const COASTAL := ["beach", "port", "forum", "llevant", "sitges", "ronda", "tarragona", "xemeneies", "cremada"]
const HILLS := ["montjuic", "tibidabo", "aigues", "trail", "boars", "carmel", "guell", "montserrat", "molina", "horta", "sarria", "vic"]
const GREEN := ["park", "ciutadella", "besos", "barri", "poblenou", "superilla", "santacoloma"]
const TRANSIT := ["metro", "station", "aeroport", "diagonal", "site", "scrap"]


static func is_collected(lv: String) -> bool:
	return Game.stars(lv) >= 1


static func collected_count() -> int:
	var n := 0
	for lv_v in Game.LEVELS:
		if is_collected(String(lv_v)):
			n += 1
	return n


static func theme_of(lv: String) -> String:
	if lv in COASTAL:
		return "coast"
	if lv in HILLS:
		return "hills"
	if lv in GREEN:
		return "green"
	if lv in TRANSIT:
		return "transit"
	return "town"


static func draw_card(canvas: CanvasItem, rect: Rect2, lv: String) -> void:
	var got := is_collected(lv)
	var disp := Kit.display()
	var body := Kit.body()
	var nm: String = Game.LEVEL_NAMES.get(lv, lv)
	var st := Game.stars(lv)

	# Cream postcard border when collected, muted navy frame when uncollected
	var paper := Color(0.96, 0.93, 0.86) if got else Color(0.11, 0.15, 0.23)
	canvas.draw_rect(rect, paper)
	canvas.draw_rect(rect, Kit.SAFFRON if st >= 3 else Color(1.0, 1.0, 1.0, 0.16), false, 1.8 if st >= 3 else 1.2)

	var art := rect.grow_individual(-6.0, -6.0, -6.0, -34.0)
	if not got:
		canvas.draw_rect(art, Color(0.08, 0.11, 0.18))
		# Dashed stamp placeholder in top-right
		var stamp := Rect2(art.end.x - 28.0, art.position.y + 6.0, 22.0, 26.0)
		canvas.draw_rect(stamp, Color(1.0, 1.0, 1.0, 0.12), false, 1.2)
		Kit.lock(canvas, art.get_center(), 14.0, Kit.INK_FAINT)
		canvas.draw_string(disp, Vector2(rect.position.x + 8.0, rect.end.y - 12.0), nm,
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 16.0, 13, Kit.INK_FAINT)
		return

	# Sky backdrop tinted by the walk's campaign sky
	var sky_arr: Array = Game.CAMPAIGN_SKY.get(lv, ["clear", "day"])
	var w_id := String(sky_arr[0]) if sky_arr.size() > 0 else "clear"
	var h_id := String(sky_arr[1]) if sky_arr.size() > 1 else "day"
	var sky_tint := SkyLook.tint(lv, w_id, h_id)
	var base_sky := Color(0.32, 0.62, 0.84)
	if h_id == "dusk":
		base_sky = Color(0.86, 0.46, 0.34)
	elif h_id == "dawn":
		base_sky = Color(0.76, 0.56, 0.68)
	elif h_id == "night" or h_id == "evening":
		base_sky = Color(0.12, 0.18, 0.34)
	var top_col := Color(base_sky.r * sky_tint.r, base_sky.g * sky_tint.g, base_sky.b * sky_tint.b)
	canvas.draw_rect(art, top_col)

	# Sun or moon disc
	var orb_col := Color(0.98, 0.94, 0.78) if (h_id == "night" or h_id == "evening") else Kit.SAFFRON
	canvas.draw_circle(Vector2(art.position.x + art.size.x * 0.22, art.position.y + art.size.y * 0.28),
		9.0, Color(orb_col, 0.85))

	# Theme silhouette band
	_draw_motif(canvas, art, theme_of(lv), h_id == "night" or h_id == "evening")

	# Postage stamp in top-right corner
	var st_r := Rect2(art.end.x - 30.0, art.position.y + 6.0, 24.0, 28.0)
	canvas.draw_rect(st_r, Color(0.98, 0.96, 0.90))
	canvas.draw_rect(st_r.grow(-2.5), Kit.TURQUOISE if lv in Game.BOSS_WALKS else (Kit.MAGENTA if lv in Game.CHASE_WALKS else Kit.NAVY))
	Icons.draw_star(canvas, st_r.get_center(), 6.5, true)

	# Postmark rings
	canvas.draw_arc(st_r.position + Vector2(-4.0, 14.0), 11.0, 0.0, TAU, 16, Color(0.12, 0.14, 0.20, 0.45), 1.1)

	# Footer: walk name + star pips
	canvas.draw_string(disp, Vector2(rect.position.x + 8.0, rect.end.y - 12.0), nm,
		HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 74.0, 13, Color(0.12, 0.14, 0.22))
	for i in range(3):
		Icons.draw_star(canvas, Vector2(rect.end.x - 48.0 + float(i) * 16.0, rect.end.y - 17.0), 5.5, i < st)
	# Subtle postmark label
	canvas.draw_string(body, Vector2(art.position.x + 6.0, art.end.y - 6.0), "BARCELONA",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 1.0, 1.0, 0.65))


static func _draw_motif(canvas: CanvasItem, art: Rect2, theme: String, dark: bool) -> void:
	var x0 := art.position.x
	var y0 := art.position.y
	var w := art.size.x
	var h := art.size.y
	match theme:
		"coast":
			canvas.draw_rect(Rect2(x0, y0 + h * 0.56, w, h * 0.44), Color(0.08, 0.34, 0.48) if not dark else Color(0.05, 0.16, 0.26))
			canvas.draw_line(Vector2(x0, y0 + h * 0.68), Vector2(x0 + w, y0 + h * 0.68), Color(Kit.TURQUOISE, 0.55), 1.8)
			canvas.draw_rect(Rect2(x0, y0 + h * 0.80, w, h * 0.20), Color(0.82, 0.72, 0.52) if not dark else Color(0.28, 0.26, 0.28))
		"hills":
			var mtn := PackedVector2Array([
				Vector2(x0, y0 + h), Vector2(x0, y0 + h * 0.66),
				Vector2(x0 + w * 0.28, y0 + h * 0.36), Vector2(x0 + w * 0.54, y0 + h * 0.58),
				Vector2(x0 + w * 0.78, y0 + h * 0.30), Vector2(x0 + w, y0 + h * 0.60),
				Vector2(x0 + w, y0 + h),
			])
			canvas.draw_colored_polygon(mtn, Color(0.20, 0.34, 0.28) if not dark else Color(0.10, 0.15, 0.20))
		"green":
			canvas.draw_rect(Rect2(x0, y0 + h * 0.66, w, h * 0.34), Color(0.24, 0.48, 0.28) if not dark else Color(0.10, 0.22, 0.16))
			for k in range(3):
				var cx := x0 + w * (0.24 + float(k) * 0.26)
				canvas.draw_circle(Vector2(cx, y0 + h * 0.58), 11.0, Color(0.16, 0.38, 0.22) if not dark else Color(0.08, 0.18, 0.14))
		"transit":
			canvas.draw_rect(Rect2(x0, y0 + h * 0.64, w, h * 0.36), Color(0.22, 0.24, 0.30))
			canvas.draw_line(Vector2(x0, y0 + h * 0.78), Vector2(x0 + w, y0 + h * 0.78), Color(Kit.SAFFRON, 0.75), 2.0)
			canvas.draw_line(Vector2(x0, y0 + h * 0.86), Vector2(x0 + w, y0 + h * 0.86), Color(1.0, 1.0, 1.0, 0.4), 1.2)
		_:
			# Barcelona skyline blocks
			var bcol := Color(0.20, 0.22, 0.32) if not dark else Color(0.09, 0.11, 0.18)
			var heights := [0.48, 0.36, 0.55, 0.42, 0.50]
			var bw := w / float(heights.size())
			for k in range(heights.size()):
				var bh := h * float(heights[k])
				canvas.draw_rect(Rect2(x0 + float(k) * bw, y0 + h - bh, bw + 0.5, bh), bcol)
				if dark:
					canvas.draw_rect(Rect2(x0 + float(k) * bw + 6.0, y0 + h - bh + 8.0, 5.0, 5.0), Color(Kit.SAFFRON, 0.75))
