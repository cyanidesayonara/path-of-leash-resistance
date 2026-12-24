extends SceneTree

# What there is to find can be seen: on every walk the letters, the ham, the
# prize and the parcel lie apart from each other, clear of posts, columns and
# palm crowns, and with no litter on them. Vic's ham lay under its prize, a bin
# bag hid the E on La Rambla in the rain, and Reial's H was under a palm.
#
#   godot --headless --path . --script res://tests/test_finds_show.gd

const POST := 26.0             # a letter's edge clear of a lamp's foot
const LITTER := 30.0           # and of a bag, as it lies at the start

# (loaded in the run: before the autoloads are up it does not compile)
var TonyHawk: GDScript
var checks := 0
var fails := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		printerr("FAIL: " + what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	TonyHawk = load("res://systems/tony_hawk.gd")
	for id: String in game.LEVELS:
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		_look(id, m)
		m.queue_free()
		await process_frame
	print("test_finds_show: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _look(id: String, m: Node2D) -> void:
	var at := {"ham": m.jamon_pos}
	for l: Dictionary in m.word_letters:
		at[l.letter] = l.pos
	_check(at.size() == 6, "%s: five letters and a ham" % id)
	var others := {"prize": m.prize_pos, "parcel": m.carry_pickup, "drop": m.carry_drop}
	for k: String in at:
		var p: Vector2 = at[k]
		for o: String in others:
			_check(others[o].x == INF or p.distance_to(others[o]) >= TonyHawk.APART, "%s: the %s is clear of the %s" % [id, k, o])
		for o: String in at:
			_check(o == k or p.distance_to(at[o]) >= TonyHawk.APART, "%s: the %s is clear of the %s" % [id, k, o])
		var post := INF
		for q: Vector2 in m.poles:
			post = minf(post, p.distance_to(q))
		_check(post >= POST, "%s: the %s is not under a post (%.0f px)" % [id, k, post])
		var crown := INF
		for c: Vector3 in m.own_crowns():
			crown = minf(crown, p.distance_to(Vector2(c.x, c.y)) - c.z)
		_check(crown >= TonyHawk.LETTER_R, "%s: the %s is not under a crown (%.0f px)" % [id, k, crown])
	at["prize"] = m.prize_pos
	for n: Node in m.get_children():
		var kind: Variant = n.get("kind")
		if n is not Node2D or n.get_script() != load("res://entities/cone.gd") or String(kind) in ["cone", "wetfloor"]:
			continue
		for k: String in at:
			var d: float = (at[k] as Vector2).distance_to((n as Node2D).position)
			_check(d >= LITTER, "%s: no %s on the %s (%.0f px)" % [id, kind, k, d])
