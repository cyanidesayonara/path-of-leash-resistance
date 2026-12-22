extends SceneTree

# Everything that lies about on a walk (entities/junk_art.gd), large, and
# underneath each at the size it is played:
#   godot --rendering-method gl_compatibility --path . --script res://tools/junk_sheet.gd -- OUT.png

const Art := preload("res://entities/junk_art.gd")
const CELL := Vector2(180.0, 190.0)
const COLS := 9


class Sheet:
	extends Node2D

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 4000, 4000), Color(0.74, 0.67, 0.53))
		for i in range(Art.BUILDERS.size()):
			var at := Vector2((float(i % COLS) + 0.5) * CELL.x, (float(i / COLS) + 0.42) * CELL.y)
			draw_set_transform(at, 0.0, Vector2.ONE * 4.6)
			Art.draw(self, Art.BUILDERS[i], Vector2.ZERO, Vector2.from_angle(-0.4))
			draw_set_transform(at + Vector2(62.0, 72.0), 0.0, Vector2.ONE * 1.25)
			Art.draw(self, Art.BUILDERS[i], Vector2.ZERO, Vector2.from_angle(0.5))
			draw_set_transform(Vector2.ZERO)
			draw_string(ThemeDB.fallback_font, at + Vector2(-84.0, 92.0), Art.BUILDERS[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, Color(0.15, 0.12, 0.1))


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(int(CELL.x) * COLS, int(CELL.y) * int(ceil(float(Art.BUILDERS.size()) / float(COLS))))
	root.add_child(Sheet.new())
	for k in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit(0)
