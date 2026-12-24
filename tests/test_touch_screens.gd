extends SceneTree

# Every screen on a phone, by touch: whatever the prompt bar offers can be
# pressed with a finger, no round button that does something else stands there,
# the cards keep out from under them, and GRAB is there for everything her
# jaws can take. The walk select offered GRAB and "tap map" with nothing to
# press for either, and THIS WALK's card had five buttons lying on its goals.
# Needs a rendering context: the prompt bar's caps are where they were drawn.

const ROUND := {"confirm": "plant", "back": "bark", "pee": "pee", "pickup": "pickup", "restart": "restart"}

var checks := 0
var failures: Array[String] = []
var m: Node2D
var t: Control
var Flow: Script
var Ptr: Script


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in range(n):
		await process_frame


func _shown() -> Dictionary:
	var out := {}
	for b: Dictionary in t.buttons:
		if t._shown(b):
			out[String(b.action)] = b
	return out


func _screen(which: String, card := Callable()) -> void:
	await _frames(4)
	_check(Flow.screen(m) == which, "%s is up (%s)" % [which, Flow.screen(m)])
	var shown := _shown()
	var offered := {}
	for p: Array in Flow.prompts(m):
		var act := String(p[0])
		offered[ROUND.get(act, act)] = true
		if act in ["up_down", "left_right", "move"]:
			continue
		if ROUND.has(act) and shown.has(ROUND[act]):
			continue
		# no round button for it: its cap on the bar has to take the finger
		var got := false
		for e: Dictionary in Ptr.entries():
			for h: Array in e.list:
				if String(e.screen) == which and h.size() > 3 and String(h[4]) == act:
					got = true
		_check(got, "%s: a finger can press %s" % [which, act])
	for act: String in shown:
		if act in ["pause", "restart"] and which == "pause":
			continue
		_check(offered.has(act), "%s: %s stands there and does something" % [which, act])
	if card.is_valid():
		var r: Rect2 = card.call()
		for act: String in ["bark", "plant"]:
			if not shown.has(act):
				continue
			var b: Dictionary = shown[act]
			var c := Vector2(b.center)
			var near := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
			_check(c.distance_to(near) >= float(b.r) - 14.0, "%s: the card keeps out from under %s (%s, %s)" % [which, act, r, c])


func _tap(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 4
	e.position = at
	e.pressed = down
	t._input(e)


func _grabs(on: bool, what: String) -> void:
	_check(_shown().has("pickup") == on, what)


func _run() -> void:
	Flow = load("res://hud/menu_flow.gd")
	Ptr = load("res://hud/menu_pointer.gd")
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	root.size = Vector2i(844, 390)
	game.level_id = "vic"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	# a plain launch plays the opening film, which holds the menus' input
	await _frames(2)
	for c: Node in root.find_children("*", "", true, false):
		if c.get_script() != null and String(c.get_script().resource_path).ends_with("intro_player.gd"):
			c.queue_free()
	m.intro_playing = false
	t = m.touch_ui
	_check(t != null, "main knows its touch controls")
	t.visible = true
	await _frames(3)
	t._layout()
	var ms: Control = m.menu_screen
	var vs := func() -> Vector2: return ms.get_viewport_rect().size

	m.started = false
	m.confirm_id = ""
	m.menu_step = 0
	await _screen("title")
	m.menu_step = 1
	await _screen("walk")
	# the map's own cap, pressed
	var map_at := Vector2.INF
	for e: Dictionary in Ptr.entries():
		for h: Array in e.list:
			if String(e.screen) == "walk" and h.size() > 3 and String(h[4]) == "goals":
				map_at = (h[0] as Rect2).get_center()
	_check(map_at.x < INF and t.touch_wins(map_at) == false, "the map's cap is not under a round button")
	if map_at.x < INF:
		_tap(map_at, true)
		_tap(map_at, false)
		await _frames(6)
		await _screen("city_map")
		m.in_city_map = false
	m.menu_step = 2
	await _screen("details")
	m.menu_step = 0
	m.in_shop = true
	await _screen("shop", ms.shop_rect)
	m.in_shop = false
	m.in_progress_view = true
	await _screen("progress", func() -> Rect2: return ms._beside(ms.progress_rect(vs.call(), Flow.progress_rows(m).size())))
	m.in_progress_view = false
	m.in_settings = true
	m.settings_panel.visible = true
	await _screen("settings", func() -> Rect2: return m.settings_panel._layout(vs.call()).rect)
	m.in_settings = false
	m.settings_panel.visible = false

	# mid-walk
	m._skip_title()
	await _frames(4)
	m.set_physics_process(false)
	m.paused = true
	m.pause_view = ""
	await _screen("pause")
	m.pause_view = "walk"
	await _screen("walkcard")
	m.pause_view = ""
	m.paused = false

	# every label inside its own ring
	for b: Dictionary in t.buttons:
		var f := ThemeDB.fallback_font
		var px: int = t.label_px(f, String(b.label), float(b.r))
		_check(px >= 11 and f.get_string_size(String(b.label), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= float(b.r) * 2.0 - 6.0,
			"%s fits its ring" % b.label)

	# GRAB, for each thing her jaws take
	var away := Vector2(640.0, 90000.0)
	m.dog.global_position = away
	_grabs(false, "nothing in reach, no GRAB")
	m.vic_sausage = {"state": "fly", "pos": away + Vector2(10.0, 0.0), "eaten": false, "returned": false, "carried": false}
	_grabs(true, "GRAB for Vic's sausage")
	m.vic_sausage = {}
	_grabs(false, "and gone with it")
	m.phase = "out"
	var find: Node2D = null
	for f: Node2D in m.grab_finds:
		find = f
	_check(find != null, "Vic has something lying about to grab")
	if find != null:
		m.dog.global_position = find.global_position
		_grabs(true, "GRAB for something lying about")
		find.held = true
		m.dog_carrying = true
		m.dog.global_position = away
		_grabs(true, "GRAB to put it down again")
		find.held = false
		m.dog_carrying = false

	# an open goal list lies under RUN and BARK: the button wins
	m.goals_card.visible = true
	await _frames(3)
	var bark: Dictionary = _shown()["bark"]
	m.goals_card.size = Vector2(320.0, 300.0)
	if m.goals_card.get_global_rect().has_point(bark.center):
		_tap(bark.center, true)
		_check(Input.is_action_pressed("bark") and not Input.is_action_pressed("goals"), "BARK over the open list barks")
		_tap(bark.center, false)
	else:
		_check(false, "the open list reaches under BARK (%s, %s)" % [m.goals_card.get_global_rect(), bark.center])

	# the banner starts clear of MENU
	m.goals_card.size = Vector2(320.0, 60.0)
	await _frames(2)
	for line: String in ["RUN!", "BURSTING! GO MARK A SPOT", "THE TRAIN IS COMING! GET OFF THE TRACKS"]:
		var pill: Rect2 = m.feed._pill_rect(vs.call(), m.feed.BANNER_Y, line)
		var menu: Dictionary = _shown()["pause"]
		var beside := pill.position.x >= float(menu.center.x) + float(menu.r)
		var below := pill.position.y >= float(menu.center.y) + float(menu.r)
		_check(beside or below, "the banner '%s' keeps off MENU (%s)" % [line, pill])
	# a shout stops short of HOP and RUN, in any language, large text and all
	var i18n: Script = load("res://hud/i18n.gd")
	for lang: String in ["en", "ca", "es"]:
		game.language = lang
		for key: String in ["w_street_sweeper_run", "w_off_the_leash_go_fetch"]:
			m.feed.lines.clear()
			_check(i18n.language == lang, "%s is set" % lang)
			m.feed.say(i18n.t(key), 0)
			for r: Rect2 in m.feed.ink_rects(vs.call()):
				if r.position.y < vs.call().y * 0.4:
					continue
				_check(r.position.x >= 0.0, "%s: the shout starts on the screen (%s)" % [lang, r])
				for b: Dictionary in _shown().values():
					if b.action in ["hop", "turbo"]:
						var c := Vector2(b.center)
						var near := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
						_check(c.distance_to(near) >= float(b.r), "%s: the shout keeps off %s (%s)" % [lang, b.label, r])
	game.language = "en"
	# whoever stands under a button can be seen through it
	var hop: Dictionary = _shown()["hop"]
	var to_world: Transform2D = root.get_canvas_transform().affine_inverse() * t.get_global_transform_with_canvas()
	var was: Vector2 = m.human.global_position
	var dog_was: Vector2 = m.dog.global_position
	m.dog.global_position = to_world * Vector2(vs.call().x * 0.4, vs.call().y * 0.5)
	m.human.global_position = m.dog.global_position
	_check(not t._over_somebody(hop), "HOP is itself with nobody under it")
	m.human.global_position = to_world * Vector2(hop.center)
	_check(t._over_somebody(hop), "and clears over your human")
	m.human.global_position = was
	m.dog.global_position = dog_was
	m.letterbox_amt = 1.0
	_check(not _shown().has("pause"), "MENU is not over a boss's name")
	m.letterbox_amt = 0.0
	print("test_touch_screens: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
