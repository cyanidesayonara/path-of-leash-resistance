extends SceneTree

# Everything that stands parked (entities/parked.gd), at three angles, large:
#   godot --rendering-method gl_compatibility --path . --script res://tools/parked_sheet.gd -- OUT.png [ZOOM]

const Parked := preload("res://entities/parked.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")
const CELL := Vector2(150.0, 130.0)
const ANGLES := [0.0, -PI * 0.5, 0.6]


class Sheet:
	extends Node2D

	func _draw() -> void:
		var b := ShapeBatch.new(self)
		var row := 0
		for angle: float in ANGLES:
			var f := Vector2.from_angle(angle)
			for k in range(9):
				var at := Vector2((float(k) + 0.5) * CELL.x, (float(row) + 0.5) * CELL.y)
				match k:
					0: Parked.bike(b, at, f, Color(0.20, 0.52, 0.56), true)
					1: Parked.bicing(b, at, f)
					2: Parked.moped(b, at, f, Color(0.86, 0.30, 0.24), 0)
					3: Parked.moped(b, at, f, Color(0.90, 0.88, 0.80), 1)
					4: Parked.car(b, at, f, Vector2(52.0, 24.0), Color(0.30, 0.46, 0.66), 0)
					5: Parked.car(b, at, f, Vector2(52.0, 24.0), Color(0.80, 0.78, 0.72), 1)
					6: Parked.car(b, at, f, Vector2(52.0, 24.0), Color(0.72, 0.24, 0.22), 2)
					7: Parked.van(b, at, f, Vector2(58.0, 27.0), Color(0.92, 0.91, 0.87), Color(0.20, 0.50, 0.52))
					8: Parked.van(b, at, f, Vector2(58.0, 27.0), Color(0.34, 0.40, 0.44))
			row += 1
		b.flush()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://parked.png"
	var zoom := float(args[1]) if args.size() > 1 else 1.4
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL * Vector2(9.0, float(ANGLES.size())) * zoom)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.62, 0.60, 0.55)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var sheet := Sheet.new()
	sheet.scale = Vector2.ONE * zoom
	vp.add_child(sheet)
	for k in range(6):
		await process_frame
	vp.get_texture().get_image().save_png(out)
	quit()
