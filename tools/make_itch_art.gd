extends SceneTree

# The itch.io page's cover and header, from the same vector dog and title
# lettering as the CrazyGames covers (tools/make_crazygames_covers.gd):
#
#   godot --rendering-method gl_compatibility --path . --script res://tools/make_itch_art.gd
#
# Writes into build/itch-art/ (gitignored):
#   cover-630x500.png    the cover itch shows on the game's tile and in search
#   header-960x320.png   the banner across the top of the game page
# Uploaded by hand on itch.io/game/edit (docs/itch-page.md, "Page settings").

const OUT_DIR := "res://build/itch-art"
const Covers := preload("res://tools/make_crazygames_covers.gd")
const SS := Covers.SS
const IconScript := preload("res://tools/make_icon.gd")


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


func _save(img: Image, name: String) -> bool:
	var path := OUT_DIR.path_join(name)
	var err := img.save_png(path)
	print("itch art: %s (%dx%d) err=%d" % [path, img.get_width(), img.get_height(), err])
	return err == OK


# the landscape cover's layout, fitted to another frame
func _wide(px: Vector2, icon_share: float, title_x: float, title_share: float) -> Node2D:
	var c := Covers.CoverCanvas.new()
	c.eye_style = IconScript.eye_style_arg()
	c.size_px = px * SS
	c.sky_at = Vector2(c.size_px.x * 0.24, c.size_px.y * 0.28)
	c.sky_reach = Vector2(c.size_px.x * 0.68, c.size_px.y * 0.85)
	c.wide_hill = true
	c.icon_px = c.size_px.y * icon_share
	c.icon_at = Vector2(c.size_px.x * 0.0, c.size_px.y - c.icon_px * 0.94)
	c.title_center = Vector2(c.size_px.x * title_x, c.size_px.y * 0.47)
	c.title_measure = c.size_px.x * title_share
	c.title_tilt = -0.04
	return c


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	FileAccess.open(OUT_DIR.path_join(".gdignore"), FileAccess.WRITE).close()
	var ok := true
	ok = _save(await _render(_wide(Vector2(630, 500), 0.78, 0.735, 0.46), Vector2i(630, 500)),
		"cover-630x500.png") and ok
	ok = _save(await _render(_wide(Vector2(960, 320), 0.98, 0.64, 0.40), Vector2i(960, 320)),
		"header-960x320.png") and ok
	quit(0 if ok else 1)
