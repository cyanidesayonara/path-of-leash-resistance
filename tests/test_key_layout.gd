extends SceneTree

# Keys are bound by position; the prompts name the label on the player's own
# keyboard (hud/prompts.gd), learned from the layout or from keys pressed.
# And in a browser P pauses, since Escape leaves fullscreen there
# (Game.pause_key).

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	await process_frame
	var game: Node = root.get_node("Game")
	Prompts.device = Prompts.KEYS
	Prompts.update_binds({}, {})
	_check(Prompts.key("move") == "WASD" and Prompts.key("pee") == "Q", "QWERTY names the default keys")

	# AZERTY: Q and A swap, W and Z swap
	_check(Prompts.learn_layout("QAAQWZZW"), "a layout map teaches new labels")
	_check(Prompts.key("pee") == "A", "pee's key is labelled A on AZERTY (%s)" % Prompts.key("pee"))
	_check(Prompts.key("move_up") == "Z" and Prompts.key("move_left") == "Q", "up is Z, left is Q")
	_check(Prompts.key("move") == "ZQSD", "move reads ZQSD (%s)" % Prompts.key("move"))
	_check(Prompts.key("bark") == "E", "a key that stays put keeps its name")
	_check(Prompts.fill("{pee} to mark").begins_with("A"), "filled text uses the label")
	_check(not Prompts.learn_layout("QAAQWZZW"), "the same layout again changes nothing")

	# a player's own bind is named by its label too
	Prompts.update_binds({"poop": KEY_Q}, {})
	_check(Prompts.key("poop") == "A", "a custom bind on physical Q reads A")
	_check(Prompts.key("pee") == "A", "and the defaults keep their labels after a rebind")

	# learned from a press: physical M labelled , is not a letter, ignored;
	# physical Y labelled Z (QWERTZ) is
	Prompts._learned.clear()
	Prompts.update_binds({}, {})
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.physical_keycode = KEY_Y
	ev.key_label = KEY_Z
	_check(Prompts.learn_key(ev), "a pressed key teaches its label")
	_check(Prompts.key_label(KEY_Y) == "Z", "Y's position reads Z on QWERTZ")
	var ev2 := InputEventKey.new()
	ev2.pressed = true
	ev2.physical_keycode = KEY_M
	ev2.key_label = KEY_COMMA
	_check(not Prompts.learn_key(ev2), "punctuation labels are not learned")
	Prompts._learned.clear()
	Prompts.update_binds({}, {})

	# pause: P on the web, Escape elsewhere
	_check(game.pause_key(true) == KEY_P and game.pause_key(false) == KEY_ESCAPE, "P pauses on the web, Escape on desktop")
	Prompts.update_binds({"pause": KEY_P}, {})
	_check(Prompts.key("pause") == "P" and Prompts.key("back") == "P", "with pause on P the prompts say P for pause and back")
	Prompts.update_binds({}, {})
	_check(Prompts.key("pause") == "ESC", "and ESC again on desktop")

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_key_layout: OK")
		quit(0)
	else:
		quit(1)
