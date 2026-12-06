extends SceneTree

# The mouse in the menus (hud/menu_pointer.gd): hovering a row picks it, a
# click picks and confirms through the same actions the keys press, a right
# click is BACK, a click on a prompt bar key cap presses its action, and the
# mouse a touch screen emulates is ignored. Run with a rendering context:
# the screens register what can be clicked while they draw.
#
# main._process is off, as in test_menu_tree.gd, so each click is routed
# here once, the way main._process would route it.

var Flow: GDScript
var Ptr: GDScript

var checks := 0
var failures: Array[String] = []
var main: Node2D
var quits := 0
var reloads := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _route() -> void:
	if main.in_controls:
		main._tick_controls()
	elif main.in_settings:
		main._tick_settings()
	elif main.started and main.paused:
		Flow.tick_pause(main)
	elif not main.started:
		Flow.tick_title(main)


func _redraw() -> void:
	main.menu_screen.queue_redraw()
	if main.settings_panel != null:
		main.settings_panel.queue_redraw()
	await process_frame
	await process_frame


# The hits the screen up now registered: rows (with a hover) or caps (without).
func _hits(rows: bool) -> Array:
	var out: Array = []
	var screen: String = Flow.screen(main)
	for e: Dictionary in Ptr.entries():
		if String(e.screen) != screen:
			continue
		for h: Array in e.list:
			if (h[1] as Callable).is_valid() == rows:
				out.append(h)
	return out


func _mouse(p: Vector2, button := MOUSE_BUTTON_LEFT, device := 0) -> bool:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = p
	ev.device = device
	var did: bool = Ptr.handle(main, ev, Flow.screen(main))
	_route()
	for i in range(3):
		await process_frame
	await _redraw()
	return did


func _hover(p: Vector2, device := 0) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = p
	ev.device = device
	Ptr.handle(main, ev, Flow.screen(main))


func _run() -> void:
	Flow = load("res://hud/menu_flow.gd")
	Ptr = load("res://hud/menu_pointer.gd")
	var game = root.get_node("Game")
	var keep := [game.menu_step, game.level_id, game.ask_tutorial, game.tutorial_done, game.quick_start, game.language]
	var keep_persist: bool = game.persist
	game.persist = false
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	if not main.is_node_ready():
		await main.ready
	main.set_process(false)
	await process_frame
	await process_frame
	main.started = false
	main.frozen = true
	main.menu_step = 0
	main.main_idx = 0
	main._apply_menu_step()
	Flow.quit_hook = func() -> void: quits += 1
	Flow.reload_hook = func() -> void: reloads += 1
	Flow.exit_hidden = false
	game.ask_tutorial = false
	game.tutorial_done = true
	game.level_id = "barri"
	game.language = "en"
	await _redraw()

	# the main menu: one row a place to go, picked by hovering
	var ids: Array = Flow.main_ids(main)
	var rows := _hits(true)
	_check(rows.size() == ids.size(), "the main menu offers each of its %d rows to the mouse (%d)" % [ids.size(), rows.size()])
	_hover((rows[2][0] as Rect2).get_center())
	_check(int(main.main_idx) == 2, "hovering the third row picks it (%d)" % main.main_idx)
	# a touch screen's emulated mouse picks nothing
	_hover((rows[1][0] as Rect2).get_center(), InputEvent.DEVICE_ID_EMULATION)
	_check(int(main.main_idx) == 2, "a touch screen's emulated mouse is not a hover")

	# a click picks and opens, as confirm does
	var at := ids.find("settings")
	await _mouse((rows[at][0] as Rect2).get_center())
	_check(main.in_settings, "clicking SETTINGS opens the settings")

	# settings: a click on a choice's right half steps it right
	var keys: Array = Flow.settings_keys(main)
	var srows := _hits(true)
	_check(srows.size() == keys.size(), "every settings row is offered to the mouse (%d of %d)" % [srows.size(), keys.size()])
	var li := keys.find("language")
	var lr: Rect2 = srows[li][0]
	await _mouse(Vector2(lr.end.x - 24.0, lr.get_center().y))
	_check(game.language != "en" and int(main.settings_idx) == li,
		"clicking right on LANGUAGE picks the row and the next language (%s)" % game.language)
	await _mouse(Vector2(lr.end.x - 24.0, lr.get_center().y))
	await _mouse(Vector2(lr.end.x - 24.0, lr.get_center().y))
	_check(game.language == "en", "and round again to English (%s)" % game.language)
	# a right click is BACK
	await _mouse(lr.get_center(), MOUSE_BUTTON_RIGHT)
	_check(not main.in_settings and Flow.screen(main) == "title", "a right click leaves the settings")

	# the prompt bar's key caps press their actions: BACK on the main menu asks EXIT GAME
	var caps := _hits(false)
	_check(caps.size() >= 2, "the main menu's prompt bar caps are clickable (%d)" % caps.size())
	var back_cap: Array = caps[caps.size() - 1]
	await _mouse((back_cap[0] as Rect2).get_center())
	_check(String(main.confirm_id) == "exit", "clicking the ESC cap asks EXIT GAME (%s)" % main.confirm_id)
	await _mouse(Vector2(4.0, 4.0), MOUSE_BUTTON_RIGHT)
	_check(String(main.confirm_id) == "" and quits == 0, "a right click cancels the question")

	# the walk select: a click on another walk's token brings it up
	main.main_idx = 0
	Flow._go_step(main, 1)
	await _redraw()
	var tokens := []
	for h: Array in _hits(false):
		if (h[0] as Rect2).size.y == 32.0 and (h[0] as Rect2).size.x <= 41.0:
			tokens.append(h)
	_check(tokens.size() >= 5, "the walk select's chapter tokens are clickable (%d)" % tokens.size())
	var before := reloads
	# token 0 is the tutorial and token 1 El Barri, the walk in view
	if tokens.size() >= 3:
		await _mouse((tokens[2][0] as Rect2).get_center())
	_check(reloads == before + 1 and String(game.level_id) != "barri",
		"clicking the next token brings up that walk (%s)" % game.level_id)

	# nothing is hit while walking
	main.started = true
	main.frozen = false
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = (rows[0][0] as Rect2).get_center()
	_check(not Ptr.handle(main, ev, Flow.screen(main)), "a click mid-walk is not a menu click")

	# the pause grid: hover picks a cell, a click on RESUME resumes
	Flow.open_pause(main)
	await _redraw()
	var cells := _hits(true)
	_check(cells.size() == Flow.pause_ids(main).size(), "every pause cell is offered to the mouse (%d)" % cells.size())
	_hover((cells[1][0] as Rect2).get_center())
	_check(int(main.pause_idx) == 1, "hovering a pause cell picks it")
	await _mouse((cells[0][0] as Rect2).get_center())
	_check(not main.paused, "clicking RESUME resumes the walk")

	game.menu_step = keep[0]
	game.level_id = keep[1]
	game.ask_tutorial = keep[2]
	game.tutorial_done = keep[3]
	game.quick_start = keep[4]
	game.language = keep[5]
	game.persist = keep_persist
	Ptr.set_pointing(false)
	Flow.quit_hook = Callable()
	Flow.reload_hook = Callable()
	if failures.is_empty():
		print("test_menu_pointer: OK (%d checks)" % checks)
		quit(0)
	else:
		print("test_menu_pointer: %d FAILED of %d" % [failures.size(), checks])
		quit(1)
