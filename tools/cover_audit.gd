extends SceneTree

# Where something overhead hides her or your human: each walk's overhead and
# canopy layers alone, over black and over white, so what is opaque shows. For
# every place on the walk where a covering would hide someone, someone is stood
# there and it is measured again: a roof that fades is no trouble, and nor is
# one over something solid. Needs a real rendering context.
#   godot --path . --rendering-method gl_compatibility --script res://tools/cover_audit.gd -- [LEVEL...]
# Prints a line for each stretch of a walk that hides them, and quits 1 if any.

const LAYERS := ["res://world/overheadlayer.gd", "res://world/canopylayer.gd", "res://world/cable_layer.gd"]
const BODY := 15.0        # what of a body has to show, round its middle
const HIDDEN := 0.78      # covered at least this much, everywhere on it
const GRID := 20.0

var found := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var ids: Array = Array(OS.get_cmdline_user_args())
	if ids.is_empty():
		for l: Dictionary in game.LEVELS:
			ids.append(l["id"])
	for id: String in ids:
		await _walk(game, id)
	print("cover_audit: %d hidden stretches" % found)
	quit(1 if found > 0 else 0)


func _walk(game: Node, id: String) -> void:
	var Solids: Script = load("res://systems/solids.gd")
	game.level_id = id
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	m.set_physics_process(false)
	m.set_process(false)
	var layers: Array[CanvasItem] = []
	for c: Node in m.get_children():
		var path: String = (c.get_script() as Script).resource_path if c.get_script() != null else ""
		if c is CanvasItem and LAYERS.has(path):
			layers.append(c)
		elif c is CanvasModulate:
			(c as CanvasModulate).color = Color.WHITE
		elif c is CanvasLayer:
			(c as CanvasLayer).visible = false
		elif c is CanvasItem:
			(c as CanvasItem).self_modulate = Color(1, 1, 1, 0) if c == m.dog or c == m.human else Color.WHITE
			(c as CanvasItem).visible = false
	m.self_modulate = Color(1, 1, 1, 0)
	var far := Vector2(-9000.0, 9000.0)
	var spots: Array[Vector2] = []
	var y: float = m.START_Y
	while y > float(m.GATE_Y):
		_stand(m, far, y)
		var seen: Array = await _cover(m, layers)
		var yy := y - 180.0
		while yy < y + 180.0:
			var e: Vector2 = m.walk_edges(yy)
			var x := e.x + GRID
			while x < e.y:
				if _hidden(m, seen, Vector2(x, yy)) and not Solids.blocked(m, Vector2(x, yy), 8.0):
					spots.append(Vector2(x, yy))
				x += GRID
			yy += GRID
		y -= 360.0
	# someone under each run of them, one place a row
	var rows := {}
	for s: Vector2 in spots:
		if not rows.has(s.y):
			rows[s.y] = []
		(rows[s.y] as Array).append(s.x)
	var still: Array[String] = []
	for ry: float in rows:
		var xs: Array = rows[ry]
		var at := Vector2(float(xs[xs.size() / 2]), ry)
		_stand(m, at, ry)
		var seen: Array = await _cover(m, layers)
		if _hidden(m, seen, at):
			still.append("y %d x %d..%d (%d)" % [int(ry), int(xs[0]), int(xs[-1]), xs.size()])
	found += still.size()
	print("%s: %d covered places, %d rows still hide them%s" % [id, spots.size(), still.size(), "" if still.is_empty() else "\n    " + "\n    ".join(still)])
	m.queue_free()
	await process_frame
	await process_frame


func _stand(m: Node2D, at: Vector2, cam_y: float) -> void:
	m.human.global_position = at
	m.dog.global_position = at
	m.cam.position = Vector2(m.cam.position.x, cam_y)
	m.cam.offset = Vector2.ZERO
	m.cam.reset_smoothing()


func _cover(_m: Node2D, layers: Array[CanvasItem]) -> Array:
	var out: Array = []
	for bg: Color in [Color.BLACK, Color.WHITE]:
		RenderingServer.set_default_clear_color(bg)
		for l: CanvasItem in layers:
			l.queue_redraw()
		for k in range(4):
			await physics_frame
		await RenderingServer.frame_post_draw
		out.append(root.get_texture().get_image())
	return out


func _hidden(m: Node2D, seen: Array, at: Vector2) -> bool:
	var t: Transform2D = m.get_viewport().get_canvas_transform()
	var dark: Image = seen[0]
	var light: Image = seen[1]
	for i in range(9):
		var p := at if i == 8 else at + Vector2.from_angle(float(i) * TAU / 8.0) * BODY
		var s := t * p
		if s.x < 0.0 or s.y < 0.0 or s.x >= dark.get_width() or s.y >= dark.get_height():
			return false
		var d := dark.get_pixelv(Vector2i(s))
		var l := light.get_pixelv(Vector2i(s))
		if 1.0 - (l.g - d.g) < HIDDEN:
			return false
	return true
