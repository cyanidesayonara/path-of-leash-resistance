extends SceneTree
# Every kind of tree (world/woods.gd), a palm and a lamppost by day and by
# night (world/lamp_art.gd) on one sheet, large and at the size they are
# played at:
#   godot --rendering-method gl_compatibility --path . --script res://tools/tree_sheet.gd -- OUT.png [snow]

const Woods := preload("res://world/woods.gd")
const LampArt := preload("res://world/lamp_art.gd")


class Sheet:
	extends Node2D

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1500, 960), Color(0.80, 0.75, 0.64))
		var b := ShapeBatch.new(self)
		b.lod = false
		var i := 0
		for kind: String in Woods.K:
			var at := Vector2(125.0 + 250.0 * float(i % 6), 120.0 + 235.0 * float(i / 6))
			Woods.crown(b, Woods.K[kind], at, 95.0, i)
			Woods.crown(b, Woods.K[kind], at + Vector2(95, 78), 30.0, i + 1)
			b.flush()
			draw_string(ThemeDB.fallback_font, at + Vector2(-110, 112), kind.to_lower(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.BLACK)
			i += 1
		for k in range(4):
			var at := Vector2(125.0 + 250.0 * float(k), 640.0)
			draw_set_transform(at, 0.0, Vector2.ONE * 2.6)
			match k:
				0: Woods.palm(b, Vector2.ZERO, 40.0, 0.3)
				1, 2:
					if k == 1:
						LampArt.ground(b, Vector2.ZERO, 10.0, Color(0.04, 0.05, 0.12))
					LampArt.head(b, Vector2.ZERO, float(k - 1), Color(0.86, 0.92, 0.95) if k == 1 else Color(1.0, 0.96, 0.80), Color(1.0, 0.9, 0.62, 0.5))
				3: LampArt.ground(b, Vector2.ZERO, 10.0, Color(0.04, 0.05, 0.12))
			b.flush()
		draw_set_transform(Vector2(1120, 640))
		Woods.palm(b, Vector2.ZERO, 40.0, 0.3)
		LampArt.ground(b, Vector2(120, 0), 10.0, Color(0.04, 0.05, 0.12))
		LampArt.head(b, Vector2(120, 0), 0.0, Color(0.86, 0.92, 0.95), Color.WHITE)
		b.flush()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	Woods.snowy = args.size() > 1 and args[1] == "snow"
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1500, 800)
	root.add_child(Sheet.new())
	for k in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0] if args.size() > 0 else "user://trees.png")
	quit(0)
