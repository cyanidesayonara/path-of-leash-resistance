extends SceneTree

# Grab's finds (systems/grab_finds.gd): every walk lays three things to carry
# on its walk out, each on ground she can reach (on the path, clear of solid
# rects, water and bodies), laid the same for the same seed and none in the
# First Walk. Then, on El Barri: Grab picks one up, Grab again drops it,
# dropped at your human's feet it is a gift worth bones and it is gone, and
# one carried into the off-leash space your human takes at the gate.

const DOG_MASK := 1 | 8
const BODY_R := 10.0
# Loaded at run time: preloaded, it compiles before the autoloads exist.
var GrabFinds: GDScript = null

var _failures := 0
var _level: Node2D = null


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   %s" % what)
	else:
		print("  FAIL %s" % what)
		_failures += 1


func _free_node(n: Node) -> void:
	if n == null:
		return
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.free()


func _load_level(level_id: String) -> Node2D:
	if _level != null:
		_free_node(_level)
		_level = null
	GrabFinds = load("res://systems/grab_finds.gd")
	var game = root.get_node("Game")
	game.persist = false
	game.free_play = false
	game.level_id = level_id
	game.weather = "clear"
	game.night = false
	game.menu_step = 2
	game.records = {}
	var sfx = root.get_node_or_null("Sfx")
	if sfx != null:
		sfx.muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	_level = m
	return m


# why a point is no place for Tofu, or "" when it is fine
func _bad_at(m: Node2D, p: Vector2, margin: float) -> String:
	var e: Vector2 = m.walk_edges(p.y)
	if p.x < e.x + margin or p.x > e.y - margin:
		return "off the path (%.0f..%.0f)" % [e.x, e.y]
	for r: Rect2 in m.solid_rects:
		if r.grow(BODY_R).has_point(p):
			return "in a solid rect %s" % r
	for w: Rect2 in m.water:
		if w.has_point(p):
			return "in water %s" % w
	if m.pond.size.x > 0.0 and m.pond.has_point(p):
		return "in the pond"
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = BODY_R
	q.shape = c
	q.transform = Transform2D(0.0, p)
	q.collision_mask = DOG_MASK
	q.exclude = [m.dog.get_rid(), m.human.get_rid()]
	for hit: Dictionary in m.get_world_2d().direct_space_state.intersect_shape(q, 8):
		if hit.get("collider") is StaticBody2D:
			return "inside a body (%s)" % str(hit.get("collider"))
	return ""


func _press(m: Node2D, action: String) -> void:
	GrabFinds.act(m, action == "pickup", action == "bark")


# forty other layouts of the same walk: never in shallow water, nor on top of a
# letter of LEASH, the prize, a buried find or a manhole's cover
func _layouts(lv: String, m: Node2D) -> void:
	var water: int = load("res://world/surfaces.gd").S.WATER
	var taken: Array[Vector2] = [m.prize_pos]
	for l: Dictionary in m.word_letters + m.finds:
		taken.append(l.pos)
	taken.append_array(m.manholes)
	var bad := ""
	for k in range(40):
		m.run_seed = k * 7919 + 13
		var at: Array = GrabFinds.spots(m)
		if at.size() != GrabFinds.COUNT:
			bad = "only %d laid with seed %d" % [at.size(), m.run_seed]
		for p: Vector2 in at:
			if int(m.surface_at(p)) == water:
				bad = "%s in the water" % p
			for t: Vector2 in taken:
				if p.distance_to(t) < 40.0:
					bad = "%s on what lies at %s" % [p, t]
	_check(bad == "", "%s: every layout keeps them clear of the rest %s" % [lv, bad])


func _run() -> void:
	var game = root.get_node("Game")
	var keep_persist: bool = game.persist
	var keep_records: Dictionary = game.records.duplicate(true)
	var keep_level: String = game.level_id
	for lv: String in game.LEVELS:
		var m := await _load_level(lv)
		GrabFinds.build(m)
		var finds: Array = m.grab_finds.duplicate()
		_check(finds.size() == GrabFinds.COUNT, "%s: %d finds laid" % [lv, finds.size()])
		var ok := true
		for f: Node2D in finds:
			var why := _bad_at(m, f.global_position, 14.0)
			if why != "":
				print("    %s %s at %s: %s" % [lv, f.kind, f.global_position, why])
				ok = false
			if f.global_position.y > float(m.START_Y) or f.global_position.y < float(m.GATE_Y):
				print("    %s %s at %s: not on the walk out" % [lv, f.kind, f.global_position])
				ok = false
		_check(ok, "%s: every find lies on ground she can reach" % lv)
		_check(GrabFinds.spots(m) == GrabFinds.spots(m), "%s: the same seed lays them in the same places" % lv)
		_layouts(lv, m)

	var m := await _load_level("barri")
	GrabFinds.build(m)
	var f: Node2D = m.grab_finds[0]
	m.dog.global_position = f.global_position + Vector2(0.0, 6.0)
	m.human.global_position = f.global_position + Vector2(0.0, 200.0)
	_check(GrabFinds.near(m) == f, "a find under her nose is within reach")
	_check(GrabFinds.status(m) != "", "and the banner offers it")
	_press(m, "pickup")
	_check(f.held and GrabFinds.held(m) == f, "Grab picks it up")
	_check(m.dog.held == f, "it is in her mouth, drawn by her under her muzzle, not over her nose")
	_check(GrabFinds.near(m) == null, "carrying one, she cannot take another")
	m.dog.global_position += Vector2(0.0, 40.0)
	_press(m, "pickup")
	_check(not f.held and is_instance_valid(f) and not f.given, "Grab again drops it, away from your human")
	_check(m.dog.held == null, "and it is out of her mouth")
	m.dog.global_position = f.global_position + Vector2(0.0, 6.0)
	_press(m, "pickup")
	_press(m, "bark")
	_check(not f.held and not f.given, "a bark drops it too")
	m.dog.global_position = f.global_position + Vector2(0.0, 6.0)
	_press(m, "pickup")
	m.human.global_position = m.dog.mouth_point() + Vector2(0.0, 20.0)
	_check(GrabFinds.status(m) != "", "carrying it beside your human, the banner says to give it")
	var bones: int = m.bones
	_press(m, "pickup")
	if m.bones != bones + GrabFinds.BONES or m.gifts != 1:
		print("    bones %d -> %d, gifts %d" % [bones, m.bones, m.gifts])
	_check(m.bones == bones + GrabFinds.BONES and m.gifts == 1, "dropped at your human's feet it is a gift worth bones")
	_check(not m.grab_finds.has(f), "and it is gone")
	var g: Node2D = m.grab_finds[0]
	m.dog.global_position = g.global_position + Vector2(0.0, 6.0)
	m.human.global_position = g.global_position + Vector2(0.0, 200.0)
	_press(m, "pickup")
	m.phase = "freedom"
	GrabFinds.act(m, false, false)
	_check(m.gifts == 2 and not m.grab_finds.has(g), "carried into the off-leash space, your human takes it")
	m.phase = "out"
	m.auto_walk = true
	var h: Node2D = m.grab_finds[0]
	m.dog.global_position = h.global_position
	_press(m, "pickup")
	_check(not h.held, "the autowalk never picks one up")
	m.auto_walk = false

	_free_node(_level)
	_level = null
	game.persist = keep_persist
	game.records = keep_records
	game.level_id = keep_level
	print("
%d failures" % _failures)
	if _failures == 0:
		print("test_grab_finds: OK")
	quit(0 if _failures == 0 else 1)
