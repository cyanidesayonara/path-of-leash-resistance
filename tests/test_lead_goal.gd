extends SceneTree

# One walk a chapter asks her to lead your human ("lead" in
# systems/goals.gd), and only leading counts: a steady pull across the path
# that costs no patience. Walking ahead pulls along the path; hauling costs
# patience; neither counts.

var Goals: GDScript

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _feel(h: Node, pull: Vector2, secs: float) -> void:
	var n := int(secs * 60.0)
	for i in range(n):
		h.felt_pull = pull
		h._pull_now = pull
		h._converse(1.0 / 60.0)


func _run() -> void:
	Goals = load("res://systems/goals.gd")
	var game: Node = root.get_node("Game")
	var chapters: Array = game.chapters()
	var per := {}
	for lv: String in Goals.LEVEL_GOAL_IDS:
		if "lead" in (Goals.LEVEL_GOAL_IDS[lv] as Array):
			for i in range(chapters.size()):
				if lv in (chapters[i] as Array):
					per[i] = int(per.get(i, 0)) + 1
	for i in range(chapters.size()):
		_check(int(per.get(i, 0)) == 1, "chapter %d has one walk that asks her to lead (%d)" % [i + 1, int(per.get(i, 0))])
	_check("lead" in (Goals.LEVEL_GOAL_IDS["barri"] as Array), "El Barri, the first walk after the lesson, asks for it")

	game.persist = false
	game.ask_tutorial = false
	game.quick_start = true
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	var h: Node = m.human
	var give: float = h.GIVE_FULL
	h.state = h.HState.WALK
	h.patience = 1.0
	h.led_s = 0.0
	m.dog.planted = false
	_feel(h, Vector2(0.0, -give * 0.9), 3.0)
	_check(h.led_s < 0.01, "walking straight ahead, pulling along the path, is not leading (%.2f)" % h.led_s)
	_feel(h, Vector2(give * 0.6, -give * 0.3), 3.0)
	_check(absf(h.led_s - 3.0) < 0.1, "a steady pull across the path is (%.2f of 3 s)" % h.led_s)
	var before: float = h.led_s
	_feel(h, Vector2(-h.PATIENCE_HARD * 1.2, 0.0), 1.0)
	_check(absf(h.led_s - before) < 0.01, "hauling hard enough to cost patience is not")
	h.patience = 1.0
	h.correct_t = 0.0
	before = h.led_s
	m.dog.planted = true
	_feel(h, Vector2(give * 0.6, 0.0), 1.0)
	_check(absf(h.led_s - before) < 0.01, "a planted dog is holding him, not leading him")
	m.dog.planted = false
	var q := {}
	for d: Dictionary in m.active_quests:
		if String(d.id) == "lead":
			q = d
	_check(not q.is_empty(), "the goal is on El Barri's list")
	h.led_s = 10.2
	_check(int(Goals.defs(m)["lead"].fn.call()) >= int(Goals.defs(m)["lead"].target), "ten seconds of it meets the goal")
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_lead_goal: OK")
		quit(0)
	else:
		quit(1)
