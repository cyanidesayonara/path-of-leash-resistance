extends SceneTree

# A statue boss is drawn on a layer of its own (world/boss_layer.gd): over the
# litter, the benches and the lamplight on the ground, which stood on El Gat's
# back, and under the leash and everyone who walks. And your human is kept
# clear of his bronze as it is drawn: they stood on his haunches.

const WALKS := {"ciutadella": "mamut", "guell": "drac", "port": "lleons", "girona": "lleona", "raval": "boss_gat"}

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for id: String in WALKS:
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		_check(m.get(WALKS[id]) != null and m.walk_mod.has_method("draw_boss"), "%s has its boss and draws him" % id)
		var layer: Node2D = null
		var ground := -100
		for ch in m.get_children():
			var p: String = "" if ch.get_script() == null else String(ch.get_script().resource_path)
			if p.ends_with("boss_layer.gd"):
				layer = ch
			elif p.ends_with("light_layer.gd") and ch.under:
				ground = maxi(ground, ch.z_index)
			elif p.ends_with("litter.gd") or p.ends_with("vergelayer.gd"):
				ground = maxi(ground, ch.z_index)
		_check(layer != null, "%s: on a layer of his own" % id)
		if layer != null:
			_check(layer.z_index > ground, "%s: over the litter, the verge and the lamplight (%d > %d)" % [id, layer.z_index, ground])
			_check(layer.z_index < m.leash.z_index and layer.z_index < m.dog.z_index, "%s: under the leash and the pair" % id)
			var b := ShapeBatch.new()
			m.cam.position.y = m.get(WALKS[id]).pos.y if id != "port" else m.get(WALKS[id]).lion_a.pos.y
			m.cam.reset_smoothing()
			m.walk_mod.draw_boss(m, b, m.cam.position.y - 500.0, m.cam.position.y + 500.0)
			_check(not b._points.is_empty(), "%s: and there is something to see" % id)
		if id == "raval":
			_clear_of_the_cat(m)
		m.queue_free()
		await process_frame
	print("\n%d checks, %d failures" % [checks, failures])
	print("BOSS LAYER OK" if failures == 0 else "BOSS LAYER FAIL")
	quit(1 if failures > 0 else 0)


func _clear_of_the_cat(m: Node2D) -> void:
	var g: Object = m.boss_gat
	g.pos = Vector2(640.0, -3000.0)
	g.state = g.State.PROWL
	m.human.velocity = Vector2.ZERO
	m.human.whirl_flung_t = 0.0
	for turn in range(8):
		g.face_dir = Vector2.from_angle(TAU * float(turn) / 8.0)
		g.look_dir = g.face_dir
		var worst := INF
		for k in range(16):
			for r: float in [10.0, 50.0]:
				m.human.global_position = g.pos + Vector2.from_angle(TAU * float(k) / 16.0) * r
				for f in range(3):
					g._shove_out(m.human)
				# out of the oval he is drawn as (78 by 60, bronze_cat.gd)
				var d: Vector2 = (m.human.global_position - g.pos).rotated(-g.face_dir.angle())
				worst = minf(worst, Vector2(d.x / 78.0, d.y / 60.0).length())
		_check(worst >= 1.0, "your human is off his back whichever way he faces (%.2f)" % worst)
