extends SceneTree

# Collectible postcards (systems/postcards.gd, hud/menu_flow.gd, hud/menu_screen.gd):
# - Every walk in Game.LEVELS maps to a known postcard theme
# - is_collected reflects Game.stars(lv) >= 1 and collected_count tracks earned walks
# - MenuFlow opens/closes the postcards album cleanly with valid prompts

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true

	var PC: GDScript = load("res://systems/postcards.gd")
	var Flow: GDScript = load("res://hud/menu_flow.gd")
	var Prompts: GDScript = load("res://hud/prompts.gd")

	var valid_themes := ["coast", "hills", "green", "transit", "town"]
	for lv_v in game.LEVELS:
		var lv := String(lv_v)
		_check(PC.theme_of(lv) in valid_themes, "theme_of(%s) is valid" % lv)

	var keep_records: Dictionary = game.records.duplicate(true)
	game.records.clear()
	_check(PC.collected_count() == 0, "fresh save has 0 collected postcards")
	_check(not PC.is_collected("barri"), "unplayed barri postcard is locked")

	game.records["barri"] = {"stars": 2, "bones": 40, "time": 95.0, "goals": []}
	_check(PC.is_collected("barri"), "barri postcard unlocks at 1+ star")
	_check(PC.collected_count() == 1, "collected_count increments to 1")

	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m.started = false
	m.frozen = true
	Flow.open_progress(m)
	_check(Flow.screen(m) == "progress", "opens on progress screen")
	Flow.open_postcards(m)
	_check(Flow.screen(m) == "postcards" and m.dim.visible, "open_postcards shows dimmed postcards screen")
	var pr: Array = Flow.prompts(m, "postcards")
	var backs := 0
	for it: Array in pr:
		_check(Prompts.NAMES.has(String(it[0])), "postcards prompt '%s' known" % String(it[0]))
		if String(it[0]) == "back":
			backs += 1
	_check(backs == 1, "postcards shows back once (%d)" % backs)
	await process_frame
	Flow.close_postcards(m)
	_check(Flow.screen(m) == "progress", "close_postcards returns to progress screen")

	game.records = keep_records
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_postcards: OK")
		quit(0)
	else:
		quit(1)
