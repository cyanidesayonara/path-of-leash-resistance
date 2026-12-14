extends SceneTree

# The build's version sits bottom right on the menus and the pause grid, and
# never over a walk or its results card (the screens players share; the
# website's walk shots all said "dev").

var failures := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "park"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	for k in range(3):
		await process_frame
	# a headless run goes straight into the walk: put the main menu up
	m.started = false
	m.menu_step = 0
	await process_frame
	_check(m.version_l.visible, "the version shows on the main menu (%s)" % m.MenuFlow.screen(m))
	m._skip_title()
	for k in range(3):
		await process_frame
	_check(not m.version_l.visible, "no version over the walk")
	m.paused = true
	await process_frame
	_check(m.version_l.visible, "the version shows on the pause grid")
	m.paused = false
	m.results_card.visible = true
	await process_frame
	_check(not m.version_l.visible, "no version on the results card")
	m.queue_free()
	await process_frame
	print("test_version_corner: %d failures" % failures)
	quit(1 if failures > 0 else 0)
