extends SceneTree

# Generates the three CrazyGames storefront covers from the same vector dog and
# title lettering as tools/make_icon.gd and tools/make_store_art.gd:
#
#   godot --rendering-method gl_compatibility --path . --script res://tools/make_crazygames_covers.gd
#
# Writes into build/crazygames-covers/ (gitignored):
#   cover-landscape-1920x1080.png   16:9 landscape cover
#   cover-portrait-800x1200.png     2:3 portrait cover
#   cover-square-800x800.png        1:1 square cover
#
# CrazyGames cover rules (docs/crazygames.md): no borders, no text except the
# game's title, no icons or store logos, full-bleed art readable at thumbnail
# scale. Drawn at 2x and Lanczos-downsampled for crisp edges.
#
# The portal lays its badges ("New", "Hot", "Updated") over the top-left of
# every cover; its dashboard marks that zone on each upload. BADGE_* is that
# zone as a fraction of the cover, read off the dashboard on 2026-12-13, and
# the script fails if a title reaches into it.

const OUT_DIR := "res://build/crazygames-covers"
const SS := 2
const IconScript := preload("res://tools/make_icon.gd")

const CREAM := Color(1.0, 0.97, 0.88)
const INK := Color(0.27, 0.15, 0.09)
const SHADOW := Color(0.45, 0.25, 0.14)
const BADGE_LANDSCAPE := Rect2(0.0, 0.0, 0.40, 0.20)
const BADGE_PORTRAIT := Rect2(0.0, 0.0, 0.40, 0.11)
const BADGE_SQUARE := Rect2(0.0, 0.0, 0.36, 0.30)


class CoverCanvas:
	extends IconScript.IconCanvas

	var size_px := Vector2(1920.0, 1080.0)
	var icon_px := 1080.0
	var icon_at := Vector2.ZERO
	var sky_at := Vector2.ZERO
	var sky_reach := Vector2.ZERO
	var title_center := Vector2.ZERO
	var title_measure := 700.0
	var title_tilt := -0.05
	var wide_hill := false
	# The title's corners in cover pixels, set when it is drawn
	var title_corners := PackedVector2Array()

	func _face(px: int, track: float) -> FontVariation:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 1.1
		f.set_spacing(TextServer.SPACING_GLYPH, int(round(px * track)))
		return f

	func _fit(text: String, measure: float, track: float) -> int:
		var probe := 200
		var w := _face(probe, track).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, probe).x
		w -= probe * track
		return int(floor(probe * measure / w))

	func _line(text: String, centre_x: float, baseline: float, px: int, track: float,
			fill: Color) -> void:
		var f := _face(px, track)
		var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x - px * track
		var p := Vector2(centre_x - w * 0.5, baseline)
		var sh := Vector2(0.0, px * 0.07)
		draw_string_outline(f, p + sh, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
			int(px * 0.22), SHADOW)
		draw_string(f, p + sh, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, SHADOW)
		draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(px * 0.20), CREAM)
		draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, fill)

	func _draw() -> void:
		paint_sky_glow(Rect2(Vector2.ZERO, size_px), sky_at, sky_reach)
		if wide_hill:
			# Full-bleed rolling green hill across the whole 16:9 width
			_ellipse(Vector2(size_px.x * 0.42, size_px.y * 1.24),
				Vector2(size_px.x * 0.92, size_px.y * 0.54), HILL)
			_ellipse(Vector2(size_px.x * 0.72, size_px.y * 1.28),
				Vector2(size_px.x * 0.62, size_px.y * 0.46), Color(HILL_DARK, 0.5))
			_ellipse(Vector2(size_px.x * 0.24, size_px.y * 0.75),
				Vector2(size_px.x * 0.36, size_px.y * 0.06), Color(HILL_LIT, 0.65), -0.07)

		var k := icon_px / 256.0
		draw_set_transform(icon_at)
		s = k
		paint_sky = false
		paint_ground = not wide_hill
		leash_reach = maxf(size_px.x, size_px.y) * 1.2 / k
		super._draw()

		# Title alone: no subtitle, no tagline, no icons
		var small_track := 0.30
		var big_track := 0.04
		var fs_path := int(_fit("PATH OF", title_measure * 0.62, small_track))
		var fs_leash := mini(_fit("LEASH", title_measure, big_track), int(title_measure * 0.30))
		var fs_res := _fit("RESISTANCE", title_measure, big_track)
		var total_h := fs_path * 0.9 + fs_leash * 0.98 + fs_res * 1.12
		draw_set_transform(title_center, title_tilt)
		var y := -total_h * 0.5 + fs_path * 0.85
		var widest := 0.0
		for row: Array in [["PATH OF", fs_path, small_track], ["LEASH", fs_leash, big_track],
				["RESISTANCE", fs_res, big_track]]:
			var px: int = row[1]
			var tr: float = row[2]
			widest = maxf(widest, _face(px, tr).get_string_size(row[0],
				HORIZONTAL_ALIGNMENT_LEFT, -1, px).x - px * tr + px * 0.22)
		var top := y - fs_path * 0.85
		var bottom := -total_h * 0.5 + fs_path * 0.85 + fs_leash * 0.98 + fs_res * 1.12 \
			+ fs_res * 0.3
		title_corners.clear()
		var xf := Transform2D(title_tilt, title_center)
		for c: Vector2 in [Vector2(-widest * 0.5, top), Vector2(widest * 0.5, top),
				Vector2(widest * 0.5, bottom), Vector2(-widest * 0.5, bottom)]:
			title_corners.append(xf * c)
		_line("PATH OF", 0.0, y, fs_path, small_track, INK)
		y += fs_leash * 0.98
		_line("LEASH", 0.0, y, fs_leash, big_track, LEASH)
		y += fs_res * 1.12
		_line("RESISTANCE", 0.0, y, fs_res, big_track, INK)
		draw_set_transform(Vector2.ZERO)


func _initialize() -> void:
	call_deferred("_run")


func _render(canvas: Node2D, px: Vector2i) -> Image:
	var vp := SubViewport.new()
	vp.size = px * SS
	vp.transparent_bg = false
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(vp)
	vp.add_child(canvas)
	canvas.queue_redraw()
	await process_frame
	await process_frame
	var img := vp.get_texture().get_image()
	img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
	vp.queue_free()
	return img


# The title's tilted box against the badge zone (both in cover pixels)
func _clear_of_badges(canvas: CoverCanvas, badge: Rect2, name: String) -> bool:
	var zone := Rect2(badge.position * canvas.size_px, badge.size * canvas.size_px)
	var hit := Geometry2D.intersect_polygons(canvas.title_corners, PackedVector2Array([
		zone.position, Vector2(zone.end.x, zone.position.y), zone.end,
		Vector2(zone.position.x, zone.end.y)]))
	if not hit.is_empty():
		push_error("crazygames cover: %s title reaches into the badge zone: %s" % [name, canvas.title_corners])
		return false
	return true


func _save(img: Image, name: String) -> bool:
	var path := OUT_DIR.path_join(name)
	var err := img.save_png(path)
	print("crazygames cover: %s (%dx%d) err=%d" % [path, img.get_width(), img.get_height(), err])
	return err == OK


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	FileAccess.open(OUT_DIR.path_join(".gdignore"), FileAccess.WRITE).close()
	var ok := true
	var eyes := IconScript.eye_style_arg()

	# 1. Landscape 16:9 (1920x1080): Millie on the left, leash whipping up-right, title on the right
	var land := CoverCanvas.new()
	land.eye_style = eyes
	land.size_px = Vector2(1920.0, 1080.0) * SS
	land.sky_at = Vector2(land.size_px.x * 0.24, land.size_px.y * 0.28)
	land.sky_reach = Vector2(land.size_px.x * 0.68, land.size_px.y * 0.85)
	land.wide_hill = true
	land.icon_px = 1020.0 * SS
	land.icon_at = Vector2(land.size_px.x * 0.01, land.size_px.y - land.icon_px * 0.94)
	land.title_center = Vector2(land.size_px.x * 0.70, land.size_px.y * 0.47)
	land.title_measure = land.size_px.x * 0.45
	land.title_tilt = -0.04
	ok = _save(await _render(land, Vector2i(1920, 1080)), "cover-landscape-1920x1080.png") and ok
	ok = _clear_of_badges(land, BADGE_LANDSCAPE, "landscape") and ok

	# 2. Portrait 2:3 (800x1200): title bold at the top, Millie anchored at the bottom
	var port := CoverCanvas.new()
	port.eye_style = eyes
	port.size_px = Vector2(800.0, 1200.0) * SS
	port.sky_at = Vector2(port.size_px.x * 0.27, port.size_px.y * 0.36)
	port.sky_reach = Vector2(port.size_px.x * 0.9, port.size_px.y * 0.6)
	port.icon_px = 866.0 * SS
	port.icon_at = Vector2((port.size_px.x - port.icon_px) * 0.5 + 20.0 * SS,
		port.size_px.y - port.icon_px * 0.90)
	port.title_center = Vector2(port.size_px.x * 0.5, port.size_px.y * 0.27)
	port.title_measure = port.size_px.x * 0.82
	port.title_tilt = -0.05
	ok = _save(await _render(port, Vector2i(800, 1200)), "cover-portrait-800x1200.png") and ok
	ok = _clear_of_badges(port, BADGE_PORTRAIT, "portrait") and ok

	# 3. Square 1:1 (800x800): title in the top right, clear of the badges; Millie below
	var sq := CoverCanvas.new()
	sq.eye_style = eyes
	sq.size_px = Vector2(800.0, 800.0) * SS
	sq.sky_at = Vector2(sq.size_px.x * 0.26, sq.size_px.y * 0.30)
	sq.sky_reach = Vector2(sq.size_px.x * 0.85, sq.size_px.y * 0.72)
	sq.icon_px = 620.0 * SS
	sq.icon_at = Vector2((sq.size_px.x - sq.icon_px) * 0.5 - 10.0 * SS,
		sq.size_px.y - sq.icon_px * 0.82)
	sq.title_center = Vector2(sq.size_px.x * 0.65, sq.size_px.y * 0.21)
	sq.title_measure = sq.size_px.x * 0.52
	sq.title_tilt = -0.04
	ok = _save(await _render(sq, Vector2i(800, 800)), "cover-square-800x800.png") and ok
	ok = _clear_of_badges(sq, BADGE_SQUARE, "square") and ok

	quit(0 if ok else 1)
