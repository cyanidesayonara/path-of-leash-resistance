extends SceneTree

# Over the gate into the off-leash area, a walk with a material spells where
# it goes and OFF LEASH in the same loose pieces as its name (main.build_signs),
# on the far side of the gate, inside the gate's width; a walk without one
# keeps the gate's painted name.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _gate_signs(lvl: String) -> Array:
	root.get_node("Game").level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	var out := []
	for sg: Dictionary in m.signs:
		if float(sg.bottom) < m.GATE_Y:
			out.append({"txt": String(sg.txt), "sign": sg, "gate_text": m.gate_text,
				"l": m.gate_l, "r": m.gate_r, "mat": String(sg.mat)})
	m.queue_free()
	await process_frame
	return out


func _run() -> void:
	for lvl: String in ["street", "site", "guell", "beach"]:
		var gs: Array = await _gate_signs(lvl)
		var txts: Array = gs.map(func(g: Dictionary) -> String: return g.txt)
		_check(gs.size() == 2, "%s: two signs over the gate (%s)" % [lvl, txts])
		if gs.size() != 2:
			continue
		_check(txts.has("OFF LEASH") and txts.has(gs[0].gate_text), "%s: where it goes, and OFF LEASH" % lvl)
		var inside := true
		for g: Dictionary in gs:
			for ln: Array in g.sign.lines:
				for p: Vector2 in ln:
					inside = inside and p.x > float(g.l) - 20.0 and p.x < float(g.r) + 20.0
		_check(inside, "%s: within the gate's width" % lvl)
	# every walk has its own material now: El Gòtic spells its gate in setts
	var setts: Array = await _gate_signs("oldtown")
	_check(setts.size() == 2, "El Gòtic spells its gate in its own stuff too")
	# drawn, and drawn again: what lies under the letters is recorded the first
	# time (WorldSign._under), and is still there the second
	var world_sign: GDScript = load("res://world/world_sign.gd")
	var batch: GDScript = load("res://systems/shape_batch.gd")
	for g: Dictionary in setts:
		var sizes: Array[int] = []
		for i in range(2):
			var b: RefCounted = batch.new()
			world_sign.draw(b, g.sign, 0.0, Vector2(-0.6, -0.8))
			sizes.append(b.size())
		var bare: Dictionary = g.sign.duplicate()
		bare.erase("backing_drawn")
		bare.bed_shared = true
		var letters: RefCounted = batch.new()
		world_sign.draw(letters, bare, 0.0, Vector2(-0.6, -0.8))
		_check(sizes[0] > 0 and sizes[0] == sizes[1], "%s: the same picture twice (%s)" % [g.txt, sizes])
		if world_sign.backing_of(g.sign) != "" and not bool(g.sign.get("bed_shared", false)):
			_check(sizes[1] > letters.size(), "%s: with its panel under it (%d, letters alone %d)" % [g.txt, sizes[1], letters.size()])
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_gate_sign: OK")
		quit(0)
	else:
		quit(1)
