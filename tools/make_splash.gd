extends SceneTree

# Generates boot_splash.png: what is on screen while the game loads, in place
# of Godot's own logo. The desktop build shows it as the window opens; the web
# page (web/shell.html) shows it with a leash paying out along the bottom.
#
# Run it, do not hand-edit the output:
#   godot --rendering-method gl_compatibility --path . --script res://tools/make_splash.gd
#
# The storefront's landscape cover (tools/make_crazygames_covers.gd) at the
# game's own frame, a little higher to leave the hill free for the leash. BG
# is its sky: project.godot's boot_splash/bg_color and web/shell.html hold the
# same colour, for a window of another shape.

const Covers := preload("res://tools/make_crazygames_covers.gd")
const OUT := "res://boot_splash.png"
const SIZE := Vector2i(1280, 720)
const SS := 3


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var c := Covers.CoverCanvas.new()
	c.eye_style = Covers.IconScript.eye_style_arg()
	c.size_px = Vector2(SIZE) * SS
	c.sky_at = c.size_px * Vector2(0.24, 0.28)
	c.sky_reach = c.size_px * Vector2(0.68, 0.85)
	c.wide_hill = true
	c.icon_px = 660.0 * SS
	c.icon_at = Vector2(c.size_px.x * 0.02, c.size_px.y - c.icon_px * 0.96)
	c.title_center = c.size_px * Vector2(0.70, 0.43)
	c.title_measure = c.size_px.x * 0.45
	c.title_tilt = -0.04
	var vp := SubViewport.new()
	vp.size = SIZE * SS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(vp)
	vp.add_child(c)
	await process_frame
	await process_frame
	var img := vp.get_texture().get_image()
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_RGB8)
	var err := img.save_png(OUT)
	print("splash: ", "OK" if err == OK else "FAILED")
	quit(0 if err == OK else 1)
