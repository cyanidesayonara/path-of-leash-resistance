extends SceneTree
# At a phone's size, in all three languages: the prompt bar covers neither the
# main menu's list nor the results card, and every line the wardrobe says about
# training is on the card whole.

var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	root.size = Vector2i(844, 390)
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	# headless starts on the walk and leaves the interface at its desk size
	var k: float = load("res://hud/ui_scale.gd").factor_for(Vector2(844.0, 390.0))
	_check(k > 1.2, "a phone enlarges the interface (%.2f)" % k)
	root.content_scale_factor = k
	m.cam.zoom /= k
	m.set_physics_process(false)
	m.started = false
	var kit: Script = load("res://hud/ui_kit.gd")
	var flow: Script = load("res://hud/menu_flow.gd")
	var i18n: Script = load("res://hud/i18n.gd")
	var ms: Control = m.menu_screen
	var results := {
		"title": "GOOD DOG.", "stars": 2, "rating": "good", "rows": [], "bones": 10, "phone": 3, "time": 60,
		"goal_bones": 0, "lines": ["a", "b", "c", "d"], "prompt": "press {restart}",
	}
	for i in 15:
		results.rows.append({"text": "Mark 5 spots", "state": 0})
	for lang: String in ["en", "ca", "es"]:
		game.language = lang
		m.menu_step = 0
		_check(flow.screen(m) == "title", "%s: the main menu is up (%s)" % [lang, flow.screen(m)])
		ms.queue_redraw()
		await process_frame
		await process_frame
		var vs: Vector2 = ms.get_viewport_rect().size
		var items: Array = flow.prompts(m, "title")
		var pr: Dictionary = kit._prompt_rows(vs.x - 48.0, items)
		var w := 0.0
		for rw in pr.widths:
			w = maxf(w, float(rw))
		var over: float = kit.prompt_bar_shift(vs, w, ms._bar_clear)
		var left := (vs.x - w) * 0.5 - 18.0 + over
		_check(ms._bar_clear > 0.0, "%s: the list reaches down beside the bar" % lang)
		_check(left >= ms._bar_clear - 0.5, "%s: the bar starts clear of the list (%.0f, list to %.0f)" % [lang, left, ms._bar_clear])
		_check(left + w + 36.0 <= vs.x, "%s: and ends on the screen" % lang)

		# the largest text on the same phone: the whole list is on the screen,
		# THIS WALK's card stops above its bar, and the banner and the open goal
		# list share the top of the screen
		var big := Vector2(844.0, 390.0) / (390.0 / 720.0 * 1.71)
		var card: Rect2 = ms.walk_card_rect(big, 16)
		_check(card.end.y <= kit.prompt_bar_top(ms, big, flow.prompts(m, "walkcard")), "%s: THIS WALK ends above the bar" % lang)
		var goals_x: float = m.goals_card.position.x
		m.goals_card.visible = true
		m.goals_card.size = Vector2(416.0, 320.0)
		m.goals_card.position.x = big.x - 424.0
		for line: String in ["BURSTING! GO MARK A SPOT", i18n.t("tip_swing"), "RUN!"]:
			var pill: Rect2 = m.feed._pill_rect(big, m.feed.BANNER_Y, line)
			var vitals := Rect2(m.panel.position, Vector2(m.panel.CARD_W, m.panel.CARD_H))
			_check(not pill.intersects(m.goals_card.get_rect()) and not pill.intersects(vitals),
				"%s: the banner '%s' is clear of both cards (%s)" % [lang, line, pill])
		m.goals_card.position.x = goals_x
		_check(not i18n.t(load("res://hud/prompts.gd").WORDS["the stick"]).begins_with("ctl_"), "%s: the stick has a name" % lang)

		# one thing said once, and every dog in the credits
		var prompts: Script = load("res://hud/prompts.gd")
		var was: int = prompts.device
		prompts.device = prompts.TOUCH
		_check(kit._distinct(flow.prompts(m, "city_map")).size() == flow.prompts(m, "city_map").size() - 1, "%s: the map names the stick once" % lang)
		prompts.device = prompts.KEYS
		_check(kit._distinct(flow.prompts(m, "city_map")).size() == flow.prompts(m, "city_map").size(), "%s: and a keyboard's two pairs of keys both" % lang)
		prompts.device = was
		for d: String in game.DOGS:
			_check(i18n.t("credits_dogs_list").contains(String(game.DOGS[d].name)), "%s: %s is in the credits" % [lang, d])

		for dog: String in game.OWN_COATS:
			game.dog = dog
			var note: String = i18n.t("shop_train_short_note") % [3, game.dog_name()]
			var ls: Array = ms._wrap_lines([note], kit.body(), 16, ms.SHOP_NOTE_W)
			_check(ls.size() <= 2, "%s, %s: the training note takes two lines at most" % [lang, dog])
			_check(ls.all(func(l: String) -> bool: return kit.text_w(kit.body(), l, 16) <= ms.SHOP_NOTE_W), "%s, %s: and none is cut" % [lang, dog])
			_check(" ".join(PackedStringArray(ls)) == note, "%s, %s: and no word is lost" % [lang, dog])
		game.dog = "millie"

		m.results = results
		m.results_card.visible = true
		m.results_card.queue_redraw()
		await process_frame
		await process_frame
		var bar: float = kit.prompt_bar_top(ms, vs, flow.prompts(m, "results"))
		_check(m.results_card.get_global_rect().end.y <= bar, "%s: the results card ends above the bar (%.0f, bar %.0f)" % [lang, m.results_card.get_global_rect().end.y, bar])
		m.results_card.visible = false
	print("test_phone_layout: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
