extends SceneTree

# Every dare-giver, every small animal, every chase's threat or every rider on
# one sheet, large, to judge a change to how they are drawn side by side:
#   godot --rendering-method gl_compatibility --path . --script res://tools/cast_sheet.gd -- OUT.png [givers|critters|chasers|riders] [ZOOM]
# Each is the real one, set up as a walk would and frozen.

const ORIGIN := Vector2(-3200.0, -4000.0)   # off the walk: nothing else draws here


class Backdrop:
	extends Node2D
	var rect := Rect2()
	var labels: Array = []

	func _draw() -> void:
		draw_rect(rect, Color(0.62, 0.60, 0.55))
		for l: Array in labels:
			# set large and shrunk, so the zoom does not blur it
			draw_set_transform(l[0], 0.0, Vector2.ONE / 6.0)
			draw_string(ThemeDB.fallback_font, Vector2.ZERO, String(l[1]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(l[2]) * 6, Color(0.12, 0.11, 0.10))
			draw_set_transform(Vector2.ZERO)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	seed(5)
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://cast.png"
	var critters: bool = args.size() > 1 and args[1] == "critters"
	var chasers: bool = args.size() > 1 and args[1] == "chasers"
	var riders: bool = args.size() > 1 and args[1] == "riders"
	var sundry: bool = args.size() > 1 and args[1] == "sundry"
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(10):
		await process_frame
	m.frozen = true
	m.set_process(false)
	m.set_physics_process(false)
	var cell := Vector2(56.0, 44.0) if critters else Vector2(128.0, 112.0)
	var cols := 6 if critters else 10
	if chasers:
		cell = Vector2(660.0, 330.0)
		cols = 2
	if riders:
		cell = Vector2(92.0, 74.0)
		cols = 6
	if sundry:
		cell = Vector2(110.0, 96.0)
		cols = 6
	var bd := Backdrop.new()
	bd.z_index = -40
	var i := 0
	var at := func(k: int) -> Vector2:
		return ORIGIN + Vector2((float(k % cols) + 0.5) * cell.x, (float(k / cols) + 0.5) * cell.y)
	var put := func(script: String, label: String, k: int) -> Node2D:
		var n := Node2D.new()
		n.set_script(load(script))
		n.position = at.call(k)
		n.z_index = 10
		m.add_child(n)
		n.set_physics_process(false)
		bd.labels.append([at.call(k) + Vector2(-cell.x * 0.48, cell.y * 0.47), label, 4 if critters else 10])
		return n
	if chasers:
		for kind: String in ["vet", "boar", "correfoc", "dimoni", "aeroport", "groomer", "mascot", "goat"]:
			var th: Node2D = put.call("res://entities/%s_threat.gd" % kind, kind, i)
			th.setup(m, at.call(i).y, at.call(i).x, 280.0, 138.0)
			th.position = at.call(i)
			i += 1
	elif riders:
		for style: String in ["city", "bicing", "road", "mtb", "courier", "escooter", "kick", "kidbike", "roller", "skate", "pram"]:
			for k in range(2):
				var bk: Node2D = put.call("res://entities/bike.gd", style, i)
				var kind: String = {"kick": "kid", "kidbike": "kid", "pram": "kid", "roller": "roller", "skate": "roller"}.get(style, "bike")
				bk.setup(m, m.dog, m.human, Vector2.RIGHT.rotated([0.0, -1.3][k]) * 200.0, kind)
				bk.style = style
				bk.look = 1337 + i * 7919
				bk.crank = 0.6 + float(i) * 0.9
				bk.lean = 0.0 if k == 0 else 0.4
				i += 1
	elif sundry:
		for st in range(5):
			var pp: Node2D = put.call("res://entities/pickpocket.gd", "pickpocket " + ["stalking", "lifting", "running", "down", "slinking"][st], i)
			pp.setup(m, at.call(i), m.human, false, 0.4)
			pp.state = st + 1
			pp.run_dir = Vector2(0.8, -0.6)
			i += 1
		for kind: String in ["stick", "driftwood", "cone", "ball", "sock", "newspaper"]:
			var gf: Node2D = put.call("res://entities/grab_find.gd", kind, i)
			gf.setup(m, m.dog, kind, at.call(i), -0.5)
			i += 1
		for kind: String in ["ball", "stick"]:
			var sf: Node2D = put.call("res://entities/stream_find.gd", "stream " + kind, i)
			sf.kind = kind
			i += 1
		for tip: float in [0.0, 1.0]:
			var sb: Node2D = put.call("res://entities/astand.gd", "sign", i)
			sb.setup(m, m.dog, m.human)
			sb.tip = tip
			i += 1
		var fr: Node2D = put.call("res://entities/frisbee.gd", "frisbee", i)
		fr.main = m
		i += 2
		for angry: bool in [false, true]:
			var bo: Node2D = put.call("res://entities/boar.gd", "boar", i)
			bo.setup(m, m.dog, m.human, 0.0, 0.0, 400.0)
			bo.position = at.call(i)
			bo.family_x = bo.global_position.x + 10.0
			bo.line_y = bo.global_position.y
			if angry:
				bo.state = 1
				bo.charge_dir = Vector2.RIGHT
			i += 3
		i += 1
		for going: float in [1.0, -1.0]:
			var tr: Node2D = put.call("res://entities/road_train.gd", "trenet", i)
			tr.main = m
			tr.dir = going
			i += 1 if going > 0.0 else 3
	elif critters:
		for state in range(3):
			for kind: String in ["squirrel", "rat", "cat"]:
				var sq: Node2D = put.call("res://entities/squirrel.gd", "%s %s" % [kind, ["idle", "alert", "running"][state]], i)
				sq.setup(m, m.dog, kind)
				sq.seed_o = 0.35
				sq.state = state
				sq.flee_dir = Vector2(1.0, 0.35).normalized()
				i += 1
		for kind: String in ["pigeon", "gull", "parakeet"]:
			for flying: bool in [false, true]:
				var pg: Node2D = put.call("res://entities/pigeon.gd", kind + (" flying" if flying else ""), i)
				pg.setup(m, m.dog, m.human, kind == "gull")
				if kind == "parakeet":
					pg.make_parakeet(1.0)
				pg.seed_o = 0.3
				pg.flying = flying
				pg.fly_dir = Vector2(0.8, -0.6)
				i += 1
		for lead: bool in [true, false]:
			var du: Node2D = put.call("res://entities/duckling.gd", "duck" if lead else "duckling", i)
			du.setup(m, m.dog, 1.0, lead)
			i += 1
		for a: float in [0.0, 1.0]:
			var wc: Node2D = put.call("res://entities/wallcat.gd", "wall cat", i)
			wc.setup(m, m.dog, 1.0)
			wc.arch = a
			i += 1
		for held: String in ["map", "camera", "stick"]:
			for up: bool in [false, true]:
				var tr: Node2D = put.call("res://entities/tourist.gd", "tourist " + held, i)
				tr.setup(m, m.rng if "rng" in m else RandomNumberGenerator.new(), at.call(i), 1.0)
				tr.position = at.call(i)
				tr.look = held
				tr.photo_t = 1.5 if up else 0.0
				i += 1
	else:
		var script: GDScript = load("res://entities/challenger.gd")
		var seen: Array = ["kid"]
		for lv: String in script.WHO:
			if not script.WHO[lv] in seen:
				seen.append(script.WHO[lv])
		for who: String in seen:
			var ch: Node2D = put.call("res://entities/challenger.gd", who, i)
			ch.setup(m, m.dog, who)
			ch.set_physics_process(false)
			i += 1
	var rows := int(ceil(float(i) / float(cols)))
	bd.rect = Rect2(ORIGIN, Vector2(cell.x * cols, cell.y * rows))
	m.add_child(bd)
	for c in m.get_children():
		if c is CanvasLayer:
			c.visible = false
	var zoom := float(args[2]) if args.size() > 2 else (5.0 if critters else (1.5 if chasers else (3.4 if riders else 1.6)))
	var px := Vector2i(bd.rect.size * zoom)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = px
	m.cam.limit_left = -10000000
	m.cam.limit_top = -10000000
	m.cam.position_smoothing_enabled = false
	m.cam.zoom = Vector2.ONE * zoom
	m.cam.offset = Vector2.ZERO
	m.cam.position = bd.rect.get_center()
	for n in m.get_children():
		if n is Node2D:
			n.queue_redraw()
	for k in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("cast: %s (%d)" % [out, i])
	quit(0)
