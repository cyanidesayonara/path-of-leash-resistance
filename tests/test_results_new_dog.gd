extends SceneTree

# The results card names a dog the walk's stars opened: once, only when its
# gate was crossed on this walk, never in free play or without GET READY's
# snapshot (systems/goals.gd/finish_walk, "results_new_dog").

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


func _set_total(game: Node, total: int) -> void:
	# spread the stars over the walks, three a walk, the rest on the last
	game.records.clear()
	var left := total
	for lv: String in game.LEVELS:
		if left <= 0:
			break
		var rec: Dictionary = game._ensure_level_record(lv)
		rec["stars"] = mini(3, left)
		left -= int(rec["stars"])


func _finish(main: Node2D, game: Node, pre_total: int, snapshot := true) -> Array:
	main.lvl = "barri"
	main.tutorial_mode = false
	main.auto_walk = false
	main.finished = false
	main.frozen = false
	main.elapsed = 18.0
	main.bones = 20
	main.run_pre_total_stars = pre_total
	main.run_pre_level_stars = game.stars("barri")
	main.run_pre_unlocked.clear()
	if snapshot:
		main.run_pre_unlocked.append("barri")
	main.run_goals_hit.clear()
	var q := {"id": "mark", "text": "mark", "target": 1, "fn": func() -> int: return 0}
	main.active_quests.assign([q])
	main.dog.global_position = Vector2(main.walk_cx, main.HOME_Y + 40.0)
	main.human.global_position = Vector2(main.walk_cx, main.HOME_Y + 40.0)
	Goals.finish_walk(main)
	var lines: Array = main.results.get("lines", [])
	main.results_card.visible = false
	main.dim.visible = false
	main.finished = false
	main.frozen = false
	return lines


func _dog_lines(lines: Array) -> Array:
	var prefix := I18n.t("results_new_dog").split("%")[0]
	return lines.filter(func(l: Variant) -> bool: return String(l).begins_with(prefix))


func _run() -> void:
	Goals = load("res://systems/goals.gd")
	var game: Node = root.get_node("Game")
	var prev_persist: bool = game.persist
	game.persist = false
	game._reset_persisted_state()
	var main: Node2D = load("res://main.tscn").instantiate()
	root.add_child(main)
	if not main.is_node_ready():
		await main.ready
	main.started = true

	var pipa_gate := int(game.DOGS["pipa"]["stars"])
	_set_total(game, pipa_gate)
	_check(game.total_stars() == pipa_gate, "fixture holds %d stars (%d)" % [pipa_gate, game.total_stars()])
	var lines := _dog_lines(_finish(main, game, pipa_gate - 1))
	_check(lines.size() == 1, "crossing Pipa's gate names one dog (%s)" % [lines])
	_check(lines.size() == 1 and String(lines[0]).contains("PIPA"), "the dog named is Pipa (%s)" % [lines])

	lines = _dog_lines(_finish(main, game, pipa_gate))
	_check(lines.is_empty(), "a walk that crossed no gate names no dog (%s)" % [lines])

	lines = _dog_lines(_finish(main, game, pipa_gate - 1, false))
	_check(lines.is_empty(), "no snapshot (a walk begun without GET READY) names no dog (%s)" % [lines])

	game.free_play = true
	lines = _dog_lines(_finish(main, game, pipa_gate - 1))
	_check(lines.is_empty(), "free play names no dog (%s)" % [lines])
	game.free_play = false

	# two gates crossed at once name both, in the wardrobe's order
	var gates: Array[int] = []
	for k: String in game.DOG_KEYS:
		var g := int(game.DOGS[k].get("stars", 0))
		if g > 0:
			gates.append(g)
	gates.sort()
	if gates.size() >= 2:
		_set_total(game, gates[1])
		lines = _dog_lines(_finish(main, game, gates[0] - 1))
		_check(lines.size() == 2, "two gates crossed name two dogs (%s)" % [lines])

	_check(I18n.has("results_new_dog"), "the line is translated")

	game._reset_persisted_state()
	game.persist = prev_persist
	main.queue_free()
	if failures.is_empty():
		print("test_results_new_dog: %d checks, OK" % checks)
		quit(0)
	else:
		print("test_results_new_dog: %d checks, %d FAILED" % [checks, failures.size()])
		quit(1)
