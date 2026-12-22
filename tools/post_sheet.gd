extends SceneTree
# Where every lamppost and tree of a walk stands, a crop of each on one sheet
# per walk, sixteen to a row, its foot marked with a cross: a post out on a
# road, in a bike lane, inside a stall or half in a wall shows at a glance.
#   godot --rendering-method gl_compatibility --path . --fixed-fps 60 --script res://tools/post_sheet.gd -- OUTDIR LEVEL...
# Prints each post's number on its sheet, what it is and where.

const CELL := 150
const COLS := 12


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for lv: String in args.slice(1):
		game.level_id = lv
		await _walk(lv, args[0])
	quit(0)


func _walk(lv: String, out: String) -> void:
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	for layer in m.find_children("*", "CanvasLayer", true, false):
		if layer.layer > 0:
			layer.visible = false
	m.shot_zoom_set = true
	m.cam.zoom = Vector2.ONE
	var posts: Array = []
	for i in range(m.deco_pole_count):
		var kind: int = m.pole_tree(i)
		if kind != m.TREE_NONE:
			posts.append([m.poles[i], "tree %d" % kind])
		elif m.is_lamppost(i):
			posts.append([m.poles[i], "lamp"])
	for t: Vector2 in m.trees:
		posts.append([t, "grove"])
	posts.sort_custom(func(a: Array, z: Array) -> bool: return a[0].y > z[0].y)
	if posts.is_empty():
		print("%s: none" % lv)
		m.free()
		return
	var sheet := Image.create(CELL * COLS, CELL * ceili(float(posts.size()) / COLS), false, Image.FORMAT_RGB8)
	var img: Image
	var at := Vector2.INF
	for i in range(posts.size()):
		var p: Vector2 = posts[i][0]
		if at == Vector2.INF or absf(p.y - at.y) > 280.0:
			at = Vector2(640.0, p.y - 270.0)
			m.shot_cam = at
			for k in range(6):
				await process_frame
			await RenderingServer.frame_post_draw
			img = root.get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
		var s := (p - at) + Vector2(640.0, 360.0)
		var from := Rect2i(Vector2i(s) - Vector2i(CELL, CELL) / 2, Vector2i(CELL - 4, CELL - 4))
		var to := Vector2i((i % COLS) * CELL, (i / COLS) * CELL)
		var seen := from.intersection(Rect2i(0, 0, 1280, 720))
		if seen.has_area():
			sheet.blit_rect(img, seen, to + seen.position - from.position)
		var c := to + Vector2i(CELL, CELL) / 2
		sheet.fill_rect(Rect2i(c - Vector2i(4, 0), Vector2i(9, 1)), Color.RED)
		sheet.fill_rect(Rect2i(c - Vector2i(0, 4), Vector2i(1, 9)), Color.RED)
		print("%s %d,%d %s (%.0f, %.0f)" % [lv, i / COLS + 1, i % COLS + 1, posts[i][1], p.x, p.y])
	sheet.save_png("%s/%s.png" % [out, lv])
	m.free()
	await process_frame
