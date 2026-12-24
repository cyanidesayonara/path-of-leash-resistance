extends SceneTree

# The cards a walk ends on, on a phone, at both text sizes, in all three
# languages: whatever lost the walk, its card is whole on the screen, above
# the prompt bar and between R and BARK; no word is left alone on a line; the
# banner goes with the walk it was about; and R and BARK do what the bar says.

var _checks := 0
var _failures := 0
var m: Node2D
var flow: Script
var i18n: Script


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


# Every card a lost walk can open with: a title in capitals, a gap and the
# joke, as the translation table keeps them (the chases' catches included).
func _losses(dog: String) -> Array:
	var out: Array = [
		[i18n.t("death_phone"), "phone"], [i18n.t("death_edge"), "edge"],
		[i18n.t("death_human_manhole"), "manhole"], [i18n.t("death_human_trench"), "trench"],
		[i18n.t("death_human_cellar"), "cellar"], [i18n.t("death_dog_manhole") % dog, "dog_hole"],
		[i18n.t("death_dog_trench") % dog, "dog_hole"], [i18n.t("death_dog_cellar") % dog, "dog_hole"],
	]
	for k: String in i18n.T:
		var en: PackedStringArray = String(i18n.T[k].en).split("\n\n")
		if en.size() == 2 and en[0] == en[0].to_upper() and not k.begins_with("death_"):
			out.append([String(i18n.t(k)).replace("%s", dog), "chase"])
	return out


func _tap(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = at
	e.pressed = down
	m.touch_ui._input(e)


func _button(action: String) -> Dictionary:
	for b: Dictionary in m.touch_ui.buttons:
		if String(b.action) == action and m.touch_ui._shown(b):
			return b
	return {}


# A card clear of the buttons, the bar and the top of the screen.
func _clear(r: Rect2, vs: Vector2, bar: float, what: String) -> void:
	_check(r.position.y >= 8.0 and r.end.y <= bar - 4.0, "%s: on the screen and above the bar (%s, bar %.0f)" % [what, r, bar])
	for b: Dictionary in m.touch_ui.buttons:
		if m.touch_ui._shown(b):
			var c: Vector2 = b.center
			var near := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
			_check(near.distance_to(c) >= float(b.r) + 4.0, "%s: clear of %s" % [what, b.label])


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	root.size = Vector2i(844, 390)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	flow = load("res://hud/menu_flow.gd")
	i18n = load("res://hud/i18n.gd")
	var kit: Script = load("res://hud/ui_kit.gd")
	var losses: Script = load("res://systems/losses.gd")
	var scale: Script = load("res://hud/ui_scale.gd")
	load("res://hud/prompts.gd").device = load("res://hud/prompts.gd").TOUCH

	# a real loss with a full tank: the banner goes with the walk
	m._skip_title()
	m.pee = 1.0
	for i in 60:
		await physics_frame
	_check(m.feed.banner_shown() != "", "the banner is up on the walk")
	m._death(i18n.t("death_phone"), "phone")
	for i in 30:
		await physics_frame
	_check(flow.screen(m) == "notice", "the walk is lost (%s)" % flow.screen(m))
	_check(m.feed.banner_shown() == "", "and its banner is gone (%s)" % m.feed.banner_shown())

	m.set_physics_process(false)
	m.touch_ui.visible = true
	var ms: Control = m.menu_screen
	var f: Font = kit.body()
	var seen := 0
	for size: String in ["normal", "large"]:
		game.text_size = size
		root.content_scale_factor = scale.factor_for(Vector2(844.0, 390.0), size)
		await process_frame
		await process_frame
		m.touch_ui._layout()
		var vs: Vector2 = ms.get_viewport_rect().size
		for lang: String in ["en", "ca", "es"]:
			game.language = lang
			for l: Array in _losses("MILLIE"):
				# the longest it gets: the comfort of a first loss and new goals
				game.walks_lost = 0
				m.run_goals_new = 3
				flow.show_notice(m, losses.card(m, l[0], l[1]))
				var lay: Dictionary = ms.notice_layout(vs)
				var what := "%s, %s, %s" % [size, lang, lay.title]
				var bar: float = kit.prompt_bar_top(ms, vs, flow.prompts(m, "notice"))
				_clear(lay.rect, vs, bar, what)
				_check(float(lay.scale) >= 0.75, "%s: still big enough to read (%.2f)" % [what, lay.scale])
				var w: float = lay.rect.size.x / float(lay.scale)
				_check(kit.text_w(kit.display(), lay.title, 30) <= w - 24.0, "%s: the title fits" % what)
				for line: String in lay.body:
					_check(f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x <= w - 64.0, "%s: '%s' fits" % [what, line])
				var raw := " ".join(PackedStringArray(flow.notice(m).body))
				_check(" ".join(PackedStringArray(lay.body)) == raw, "%s: no word is lost" % what)
				for line: String in flow.notice(m).body:
					var parts: Array = ms._wrap_even(line, f, 18, w - 64.0)
					if parts.size() > 1:
						_check(String(parts[-1]).contains(" "), "%s: '%s' is not alone on its line" % [what, parts[-1]])
				seen += 1
		# the results card, as full as it gets
		m.msg_label.visible = false
		m.finished = true
		var rows: Array = []
		for i in 15:
			rows.append({"text": "Mark 5 spots", "state": i % 4})
		m.results = {"title": "GOOD DOG.", "stars": 2, "rating": "good", "rows": rows, "bones": 10,
			"phone": 3, "time": 60, "goal_bones": 0, "lines": ["a", "b", "c", "d"], "prompt": ""}
		m.results_card.visible = true
		m.results_card.queue_redraw()
		await process_frame
		await process_frame
		_clear(m.results_card.get_global_rect(), vs, kit.prompt_bar_top(ms, vs, flow.prompts(m, "results")), "%s: the results" % size)
		m.results_card.visible = false
		m.finished = false
		m.msg_label.visible = true
	_check(seen >= 100, "every way to lose a walk was looked at (%d)" % seen)

	# R tries again and BARK goes to the walk select, by finger
	for a: Array in [["restart", 0], ["bark", 1]]:
		var went := [0]
		flow.reload_hook = func() -> void: went[0] += 1
		game.menu_step = 0
		var b := _button(a[0])
		_check(not b.is_empty(), "%s is on the lost walk's screen" % a[0])
		await process_frame
		_tap(b.center, true)
		flow.tick_end(m)
		_tap(b.center, false)
		_check(went[0] == 1, "a tap on %s leaves the card (%d)" % [a[0], went[0]])
		if int(a[1]) == 1:
			_check(int(game.menu_step) == 1, "BARK to the walk select")
		await process_frame
		await process_frame
	flow.reload_hook = Callable()
	print("test_end_cards: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
