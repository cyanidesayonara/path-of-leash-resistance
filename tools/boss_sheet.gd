extends SceneTree

# The five statue bosses up close, each in four poses, on plain ground: to judge
# a change to how one is drawn before looking at it in its walk
# (tools/boss_shots*.gd photograph the fights).
#   godot --rendering-method gl_compatibility --path . --script res://tools/boss_sheet.gd -- OUT.png [mamut|drac|lleons|lleona|gat]
# With one boss named, that one only and larger. Prints what each pose costs.

const NAMES := ["mamut", "drac", "lleons", "lleona", "gat"]
const CELL := Vector2(400.0, 330.0)


class Pose:
	extends Node2D
	var who := ""
	var k := 0

	func _draw() -> void:
		var batch: GDScript = load("res://systems/shape_batch.gd")
		var b: RefCounted = null
		var us := 1 << 30
		for i in range(12):
			b = batch.new(self)
			var t0 := Time.get_ticks_usec()
			paint(b)
			us = mini(us, Time.get_ticks_usec() - t0)
		print("%-7s pose %d  %5d us  %6d points" % [who, k, us, b._points.size()])
		b.flush()

	func paint(b: RefCounted) -> void:
		var boss: RefCounted = load("res://systems/boss_%s.gd" % who).new()
		var st: Dictionary = boss.State
		var face: Vector2 = [Vector2.DOWN, Vector2(1.0, 0.35), Vector2(-1.0, 0.8), Vector2.DOWN][k]
		face = face.normalized()
		if who != "lleons":
			boss.pos = Vector2.ZERO
			boss.face_dir = face
		match who:
			"mamut":
				boss.state = [st.IDLE, st.PROWL, st.SWIPE, st.SAT][k]
				boss.enraged = k == 2
				boss.trunk_sweep = 0.8 if k == 2 else 0.0
				boss.draw_mamut(b, 1.3)
			"drac":
				if k == 3:
					load("res://systems/boss_drac.gd").draw_asleep(b, Vector2.ZERO, face, 1.3, true)
				else:
					boss.draw_salamander(b, Vector2.ZERO, face, 1.3, [{"eye": 1.0, "wave": 3.0}, {"wave": 8.0, "phase": 1.0, "step": 1.0, "tail_wag": 0.5},
						{"wave": 4.0, "mouth": 1.0, "bristle": 1.0, "eye_col": Color(1.0, 0.25, 0.15), "tail_bend": 1.2}][k])
			"lleons":
				boss.state = [st.IDLE, st.PROWL, st.ROAR_BLAST, st.SAT][k]
				boss.phase = 2 if k == 2 else 1
				var lion: Dictionary = boss.lion_a
				lion.pos = Vector2.ZERO
				lion.face_dir = face
				lion.eye = 0.0 if k == 0 else 1.0
				lion.booped = k == 3
				lion.stride = 24.0
				boss.roaring_lion = lion
				boss._draw_lion(b, lion, 1.3)
			"lleona":
				boss.pos = boss.COLUMN
				boss.state = [st.CONTENT, st.STALK, st.RAKE, st.SPENT][k]
				boss.enraged = k == 2
				boss.rake_swing = 0.6 if k == 2 else 0.0
				boss._draw_lioness(b, 1.3)
			"gat":
				boss.state = [st.IDLE, st.PROWL, st.POUNCE_WARN, st.STUNNED][k]
				boss.look_dir = face
				for off: Vector2 in boss.LEG_OFFSETS:
					boss.leg_poles.append(off.rotated(face.angle() - PI * 0.5))
				boss.draw_upright_gat(b, Vector2.ZERO, 1.3)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := "boss_sheet.png"
	var one := ""
	for a in OS.get_cmdline_user_args():
		if a in NAMES:
			one = a
		elif a.ends_with(".png"):
			out = a
	var who: Array = [one] if one != "" else NAMES
	var zoom := 1.9 if one != "" else 1.0
	var cols := 2 if one != "" else 4
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CELL.x * zoom) * cols, int(CELL.y * zoom) * (4 / cols) * who.size())
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.size = Vector2(vp.size)
	bg.color = Color(0.66, 0.62, 0.55)
	vp.add_child(bg)
	for r in range(who.size()):
		for k in range(4):
			var p := Pose.new()
			p.who = who[r]
			p.k = k
			p.scale = Vector2.ONE * zoom
			p.position = (Vector2(float(k % cols), float(r + k / cols)) + Vector2(0.5, 0.42)) * CELL * zoom
			if who[r] == "lleona":
				p.position -= (load("res://systems/boss_lleona.gd").COLUMN as Vector2) * zoom
			vp.add_child(p)
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
