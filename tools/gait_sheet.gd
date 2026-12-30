extends SceneTree

# One stride of everybody who walks, eight pictures of it a row, to judge how
# they step before and after a change (feet, arms against them, shoulders):
#   godot --rendering-method gl_compatibility --path . --script res://tools/gait_sheet.gd -- OUT.png [ZOOM]
# The rows: three dog walkers (both hands on the phone, on a call, a coffee),
# three passers-by (an adult, one in an apron, a child), one of a crowd.

const Look := preload("res://entities/human_appearance.gd")
const N := 8


class Rows:
	extends Node2D

	func _draw() -> void:
		var b := ShapeBatch.new(self)
		for i in range(N):
			var ph := TAU * float(i) / float(N)
			var x := 40.0 + 62.0 * float(i)
			var ids: PackedStringArray = Look.profile_ids()
			for r in range(3):
				Look.draw_owner(b, Look.get_profile(ids[r * 2]), Vector2(x, 34.0 + 58.0 * float(r)), Vector2.RIGHT, ph, 1.0, 0.6,
					["held", "call", "cup"][r], "clear", "", false, r * 11 + 3)
			NpcFigure.person(b, Vector2(x, 206.0), Vector2.RIGHT, 7, ph, {})
			NpcFigure.person(b, Vector2(x, 250.0), Vector2.RIGHT, 12, ph, {"apron": Color(0.93, 0.92, 0.88)})
			NpcFigure.person(b, Vector2(x, 290.0), Vector2.RIGHT, 21, ph, {"size": 0.62, "step": 1.3})
			NpcFigure.extra(b, Vector2(x, 330.0), Vector2.RIGHT, 5, ph)
		b.flush(self)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var zoom := float(args[1]) if args.size() > 1 else 3.0
	AnimClock.frame_clock = true
	var vp := SubViewport.new()
	vp.size = Vector2i((Vector2(520, 356) * zoom).round())
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.62, 0.60, 0.56)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var rows := Rows.new()
	rows.scale = Vector2(zoom, zoom)
	vp.add_child(rows)
	for i in range(3):
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(args[0] if args.size() > 0 else "user://gait.png")
	quit(0)
