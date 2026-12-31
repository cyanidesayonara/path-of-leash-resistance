extends RefCounted

# The menus: the main menu (the title screen), the walk select, getting ready
# (who walks, day or night, the weather), the wardrobe, the progress screen,
# settings, the pause menu, and the notice cards a walk can end on.
#
# This file is the MODEL: which screen is up, what it holds, and what the
# player can press on it. hud/menu_screen.gd draws it and hud/ui_kit.gd holds
# the shared look. Static functions over main's state; main.gd keeps a
# same-name forwarder for each one another script or a test calls.
#
# The tree, and the one rule for getting about it:
#
#   main menu   PLAY, TUTORIAL, WARDROBE, YOUR WALKS, SETTINGS, EXIT GAME
#     walk select   (PLAY)  -> getting ready -> the walk
#     wardrobe, your walks, settings: opened over whatever screen opened
#     them, and closed back to it
#   pause menu  (mid-walk) RESUME, THIS WALK, START AGAIN, SETTINGS,
#               WALK SELECT, EXIT GAME
#
# Confirm is always the plant action. BACK is the bark action or the pause
# action, on every screen: it closes the screen on top, steps back one screen
# (getting ready -> walk select -> main menu), cancels a question, resumes
# from the pause menu, and on the main menu asks EXIT GAME (desktop only;
# on the web it does nothing). Nothing else closes a screen.

const TutorialSteps := preload("res://systems/tutorial.gd")
const UiIcons := preload("res://hud/ui_icons.gd")
const HomeChase := preload("res://systems/home_chase.gd")
const ChaseCheckpoint := preload("res://systems/chase_checkpoint.gd")
const UiScale := preload("res://hud/ui_scale.gd")
const Ach := preload("res://systems/achievements.gd")

const MAIN_ITEMS := ["play", "tutorial", "shop", "progress", "settings", "credits", "exit"]
# every name below is an I18n key; I18n.t gives the words
const MAIN_LABELS := {"continue": "menu_continue", "play": "menu_play", "tutorial": "menu_tutorial", "shop": "menu_shop",
	"progress": "menu_progress", "settings": "menu_settings", "credits": "menu_credits",
	"exit": "menu_exit"}
# the first-time question's two answers, in list order
const FIRST_OPTIONS := ["first_learn", "first_skip"]
const DETAIL_ROWS := ["dog", "walker", "time", "weather"]
const PAUSE_CELLS := ["resume", "walk", "restart", "settings", "select", "exit"]
const PAUSE_LABELS := {"resume": "pause_resume", "walk": "pause_walk", "restart": "pause_restart",
	"settings": "pause_settings", "select": "pause_select", "exit": "pause_exit"}
const PAUSE_COLS := 2
const SHOP_TABS := ["collar", "bandana", "coat", "stats"]
const SHOP_TAB_NAMES := {"collar": "shop_tab_collar", "bandana": "shop_tab_bandana", "coat": "shop_tab_coat",
	"stats": "shop_tab_stats"}
const STEP_NAMES := ["step_walk", "step_details"]
const SETTING_KEYS := {
	"master": "setting_master", "sfx": "setting_sfx", "music": "setting_music",
	"fullscreen": "setting_fullscreen", "goals": "setting_goals", "language": "setting_language",
	"controls": "setting_controls", "screen_shake": "setting_screen_shake",
	"flashes": "setting_flashes", "text_size": "setting_text_size",
	"prompts": "setting_prompts",
	"free_play": "setting_free_play",
}
const STAT_KEYS := {"speed": "stat_speed", "plant": "stat_plant", "herd": "stat_herd", "agility": "stat_agility", "nose": "stat_nose"}

# Leaving the application is a desktop thing: a browser tab is closed by
# the browser. `--no-exit` and tests set this to see the web layout anywhere.
static var exit_hidden := false
static var back_requested := false
static var _rebind_consumed_frame := -1
static var _rebind_wait_axis := -1


# --- which screen is up ---------------------------------------------------

# Out on the walk, with no menu, card or question of its own screen up.
static func walking(m: Node2D) -> bool:
	return screen(m) == "walking"


static func screen(m: Node2D) -> String:
	if m.in_controls:
		return "controls"
	if m.in_settings:
		return "settings"
	if m.confirm_id != "":
		return "confirm"
	if m.msg_label != null and m.msg_label.visible:
		return "notice"
	if m.results_card != null and m.results_card.visible:
		return "results"
	if m.paused:
		return "walkcard" if m.pause_view == "walk" else "pause"
	if m.started:
		return "walking"
	if m.in_shop:
		return "shop"
	if m.in_postcards:
		return "postcards"
	if m.in_progress_view:
		return "progress"
	if m.in_credits:
		return "credits"
	if m.in_city_map:
		return "city_map"
	return ["title", "walk", "details"][clampi(m.menu_step, 0, 2)]


# What the player can press on this screen, as [action, verb] pairs for the
# prompt bar (ui_kit.gd). An optional third entry of false dims the item.
static func prompts(m: Node2D, which := "") -> Array:
	var out := _prompt_keys(m, which)
	for p: Array in out:
		p[1] = I18n.t("verb_" + String(p[1]))
	return out


static func _prompt_keys(m: Node2D, which: String) -> Array:
	match which if which != "" else screen(m):
		"title":
			var out := [["up_down", "pick"], ["confirm", "select"]]
			if can_exit():
				out.append(["back", "exit_game"])
			return out
		"confirm":
			if String(m.confirm_id) == "basics":
				return [["confirm", "to_barri"], ["back", "teach_tricks"]]
			if String(m.confirm_id) == "first":
				return [["up_down", "pick"], ["confirm", "choose"], ["pee", "dont_ask"],
					["back", "back"]]
			return [["confirm", "yes"], ["back", "cancel"]]
		"walkcard":
			return [["back", "back"]]
		"walk":
			var open := Game.is_unlocked(Game.level_id)
			return [["left_right", "browse"], ["up_down", "chapter"], ["confirm", "lets_go", open],
				["pickup", "customize", open], ["pee", "wardrobe"],
				["goals", "city_map"], ["back", "main_menu"]]
		"city_map":
			var sel: String = String(m.city_map_sel) if String(m.city_map_sel) != "" else Game.level_id
			var open := Game.is_unlocked(sel)
			return [["left_right", "browse"], ["up_down", "browse"], ["confirm", "choose_walk", open], ["back", "back"]]
		"details":
			var out := [["up_down", "pick"], ["left_right", "change"]]
			if DETAIL_ROWS[clampi(int(m.details_idx), 0, DETAIL_ROWS.size() - 1)] == "walker":
				out.append(["pee", "new_look"])
			out.append_array([["confirm", "lets_go"], ["back", "back"]])
			return out
		"shop":
			var it: Dictionary = m.shop_items[m.shop_idx]
			var st := shop_state(String(it.kind), String(it.key))
			var verb := "wear"
			if st == "wearing":
				verb = "wearing"
			elif st != "owned":
				verb = "buy"
			return [["left_right", "tab"], ["up_down", "browse_list"],
				["confirm", verb, st == "owned" or st == "afford"], ["back", "back"]]
		"progress":
			return [["left_right", "page"], ["goals", "postcards"], ["back", "back"]]
		"postcards":
			return [["left_right", "page"], ["back", "back"]]
		"credits":
			return [["up_down", "scroll"], ["back", "back"]]
		"settings":
			var keys := settings_keys(m)
			if m.settings_idx >= 0 and m.settings_idx < keys.size() and String(keys[m.settings_idx]) == "controls":
				return [["up_down", "pick"], ["confirm", "rebind"], ["back", "back"]]
			return [["up_down", "pick"], ["left_right", "change"], ["back", "back"]]
		"controls":
			if Game.rebind_step >= 0:
				return [["back", "cancel"]]
			if int(m.controls_idx) >= Game.REBIND_ACTIONS.size():
				return [["up_down", "pick"], ["confirm", "reset"], ["back", "back"]]
			return [["up_down", "pick"], ["left_right", "pick"], ["confirm", "rebind"], ["back", "back"]]
		"pause":
			return [["move", "pick"], ["confirm", "select"], ["back", "resume"]]
		"results":
			return _end_prompt_keys(m)
		"notice":
			return _end_prompt_keys(m)
	return []


static func _end_prompt_keys(m: Node2D) -> Array:
	if m.tutorial_mode:
		return [["confirm", "to_barri"], ["back", "walk_select"], ["restart", "practice_again"]]
	if m.finished:
		return [["restart", "walk_again"], ["back", "walk_select"]]
	# lost on the walk home with a checkpoint held: retry picks up from it
	if HomeChase.can_continue(m):
		return [["restart", "continue"], ["back", "walk_select"]]
	return [["restart", "try_again"], ["back", "walk_select"]]


# CONFIRM in menus: Enter (ui_accept) or Space/A (plant).
static func confirm_pressed() -> bool:
	return Input.is_action_just_pressed("plant") or Input.is_action_just_pressed("ui_accept")


# BACK, the same on every screen: Esc/pause, B/bark, or ui_cancel.
static func back_pressed() -> bool:
	if back_requested:
		back_requested = false
		return true
	return Input.is_action_just_pressed("bark") or Input.is_action_just_pressed("pause") \
		or Input.is_action_just_pressed("ui_cancel")


# --- the main menu ------------------------------------------------------------

static func has_continue() -> bool:
	return Game.tutorial_done or Game.total_stars() > 0


static func main_ids(m: Node2D = null) -> Array:
	var out := MAIN_ITEMS.duplicate()
	if has_continue():
		out.push_front("continue")
	if not can_exit():
		out.erase("exit")
	return out


static func main_labels(m: Node2D = null) -> Array:
	var out := []
	for id: String in main_ids(m):
		out.append(I18n.t(MAIN_LABELS[id]))
	return out


static func first_options() -> Array:
	return FIRST_OPTIONS.map(func(k: String) -> String: return I18n.t(k))


static func step_names() -> Array:
	return STEP_NAMES.map(func(k: String) -> String: return I18n.t(k))


static func main_move(m: Node2D, dir: int) -> void:
	m.main_idx = wrapi(int(m.main_idx) + dir, 0, main_ids(m).size())
	Sfx.play("ui")


static func main_activate(m: Node2D) -> void:
	var ids := main_ids(m)
	m.main_idx = clampi(int(m.main_idx), 0, ids.size() - 1)
	match String(ids[m.main_idx]):
		"continue":
			Sfx.play("ui")
			if not Game.is_unlocked(Game.level_id):
				Game.level_id = Game.DEFAULT_LEVEL
			if not Game.is_dog_unlocked(Game.dog):
				Game.dog = Game.DEFAULT_DOG
			start_walk(m)
		"play":
			if Game.ask_tutorial and not Game.tutorial_done:
				open_first(m)
				return
			Sfx.play("ui")
			_go_step(m, 1)
		"tutorial":
			Sfx.play("ui")
			start_tutorial(m)
		"shop":
			open_shop(m)
		"progress":
			open_progress(m)
		"settings":
			open_settings_from_menu(m)
		"credits":
			open_credits(m)
		"exit":
			open_confirm(m, "exit")


# Returns true when the press opened something, as tick_title does.
static func tick_main(m: Node2D) -> bool:
	if Input.is_action_just_pressed("move_down"):
		main_move(m, 1)
	elif Input.is_action_just_pressed("move_up"):
		main_move(m, -1)
	elif confirm_pressed():
		main_activate(m)
		return true
	elif back_pressed() and can_exit():
		# back from the top of the tree is leaving; the browser has its own
		open_confirm(m, "exit")
		return true
	return false


# --- the title's steps ------------------------------------------------------

static func apply_menu_step(m: Node2D) -> void:
	# one screen, one choice: the walk HUD stays down until the walk begins
	m.panel.visible = m.started
	m.goals_card.visible = m.started and not m.tutorial_mode
	m.dim.visible = (not m.started) and (m.in_shop or m.in_progress_view or m.in_credits or m.in_city_map or m.in_postcards)
	# the name is part of the world, so the world redraws to add or drop it,
	# and its pieces are laid for what this step says
	m.build_signs()
	m.queue_redraw()


static func refresh_menu_text(m: Node2D) -> void:
	# everything on the menus is drawn from the model each frame, and follows
	# the device in hand by itself; nothing to re-fill
	pass


# The walk-select plaque: what the player has done on the walk in view.
static func walk_info(m: Node2D) -> Dictionary:
	var sel: String = Game.level_id
	var chs := Game.chapters()
	var ci := Game.chapter_index(sel)
	var info := {"id": sel, "locked": not Game.is_unlocked(sel), "index": Game.CAROUSEL.find(sel),
		"count": Game.CAROUSEL.size(), "lines": [], "chapter": ci, "chapters": chs.size(),
		"chapter_walks": chs[ci]}
	if sel == "tutorial":
		# the gloss on the ground already says what it is for
		info.lines = [I18n.t("walk_tutorial_line")]
		return info
	if info.locked:
		var ch := Game.chase_gate_needed(sel)
		if ch != "":
			info["chase_gate"] = ch
			info["gate"] = int(Game.STAR_GATE.get(sel, 0))
			info["have"] = Game.total_stars()
			var ch_name: String = Game.LEVEL_NAMES.get(ch, ch)
			info.lines = [I18n.t("walk_chase_gate") % ch_name]
			return info
		var gate := int(Game.STAR_GATE.get(sel, 0))
		info["gate"] = gate
		info["have"] = Game.total_stars()
		var short := gate - Game.total_stars()
		info.lines = [I18n.t("walk_star_gate_one" if short == 1 else "walk_star_gate_other") % short]
		return info
	info["stars"] = Game.stars(sel)
	info["goals"] = Game.goals_count(sel)
	info["goals_total"] = (m.LEVEL_GOAL_IDS.get(sel, []) as Array).size()
	if Game.free_play:
		info["free_play"] = true
	info["sky"] = sky_line(sel)
	if Game.records.has(sel) and int(Game.records[sel].bones) > 0:
		info["best"] = I18n.t("walk_best") % [int(Game.records[sel].bones), clock(float(Game.records[sel].time))]
	else:
		info["best"] = I18n.t("walk_not_walked")
	return info


# how the campaign walks this walk: "day, clear", "dawn, wind", "night, rain"
static func sky_line(lv: String) -> String:
	var sky: Array = Game.CAMPAIGN_SKY.get(lv, [])
	if sky.is_empty():
		return ""
	var w := String(Game.WALK_WEATHER.get(lv, sky[0]))
	var h := String(Game.WALK_HOUR.get(lv, sky[1]))
	return "%s, %s" % [I18n.t("hour_" + h).to_lower(), I18n.t("weather_" + w).to_lower()]


static func clock(secs: float) -> String:
	var s := int(round(secs))
	return "%d:%02d" % [s / 60, s % 60]


# The getting-ready rows. `fixed` rows are set by the walk itself (El Diluvi's
# rain, La Castanyada's dark, the first walk's clear day).
static func details_rows(m: Node2D) -> Array:
	var d_name: String = Game.dog_name().to_upper()
	var d_unlocked: bool = Game.is_dog_unlocked(Game.dog)
	if not d_unlocked:
		var req := int(Game.dog_data().get("stars", 0))
		d_name += " (%d*)" % req
	var trait_key := "dog_trait_" + Game.dog
	var d_trait: String = I18n.t(trait_key) if I18n.has(trait_key) else Game.dog_trait()
	return [
		{"id": "dog", "name": I18n.t("details_dog"), "value": d_name, "fixed": false,
			"trait": d_trait.to_upper(), "unlocked": d_unlocked},
		{"id": "walker", "name": I18n.t("details_walker"),
			"value": I18n.t("details_him" if Game.owner_id == "him" else "details_her"), "fixed": false},
		{"id": "time", "name": I18n.t("details_time"), "value": I18n.t("hour_" + Game.time),
			"fixed": Game.walk_sets_hour(Game.level_id)},
		{"id": "weather", "name": I18n.t("details_weather"), "value": I18n.t("weather_" + Game.sky),
			"fixed": Game.walk_sets_weather(Game.level_id)},
		# the campaign walks a walk in its own sky; a finished one can be
		# walked free, at any time and in any weather, for no stars
		{"id": "mode", "name": I18n.t("details_mode"),
			"value": I18n.t("details_free_walk" if Game.is_free_walk(Game.level_id) else "details_campaign"),
			"fixed": not Game.can_free_walk(Game.level_id), "hint": I18n.t("details_finish_first")},
	]


static func details_change(m: Node2D, dir: int) -> void:
	var row: Dictionary = details_rows(m)[m.details_idx]
	if bool(row.fixed):
		return
	match String(row.id):
		"dog":
			Game.cycle_dog(dir)
			m.dog.queue_redraw()
		"walker":
			Game.toggle_owner()
			Game.save_records()
			m.human.queue_redraw()
		"time":
			Game.cycle_hour(dir)
			m.apply_sky()
		"weather":
			Game.cycle_weather(dir)
			m.apply_sky()
			# snow writes the name in paw prints
			m.build_signs()
		"mode":
			Game.free_walk = not Game.free_walk
			Game.apply_walk_sky(Game.level_id)
			m.apply_sky()
			m.build_signs()
	Sfx.play("ui")


# NEW LOOK: a different-looking human, him or her, in the walk and the films
static func new_look(m: Node2D) -> void:
	Game.randomize_human()
	Game.save_records()
	m.human.queue_redraw()
	Sfx.play("ui")


# The controls, for the getting-ready card: [action, what it does].
static func controls() -> Array:
	var out := []
	for a: String in ["move", "plant", "hop", "pee", "poop", "bark", "pickup", "turbo", "pause"]:
		out.append([a, I18n.t("ctl_" + a)])
	return out


static func start_walk(m: Node2D) -> void:
	# GET READY refuses a locked dog itself; any other way in (the tutorial,
	# a quick start, a command line) walks with the default dog rather than
	# leaving a frozen title behind
	if not Game.is_dog_unlocked(Game.dog):
		Game.dog = Game.DEFAULT_DOG
		m.dog.apply_breed_shape()
		m.dog.queue_redraw()
	m.started = true
	PortalSdk.gameplay_start()
	# the soundtrack's own download, once play has begun (Sfx.fetch_music_pack)
	Sfx.fetch_music_pack()
	m.begin_departure()
	# the very first real walk, for a player who skipped the tutorial: the
	# two buttons nobody would guess
	if not Game.tutorial_done:
		Tips.show(m, "start")
	m.frozen = false
	# snapshot progress so the results can report stars and unlocks
	m.run_pre_total_stars = Game.total_stars()
	m.run_pre_level_stars = Game.stars(m.lvl)
	m.run_pre_unlocked.clear()
	for lv: String in Game.LEVELS:
		if Game.is_unlocked(lv):
			m.run_pre_unlocked.append(lv)
	Game.menu_step = 1
	m.panel.visible = true
	m.goals_card.visible = not m.tutorial_mode
	m.dim.visible = false
	# the name stays on the ground; the line under it is menu text, and main
	# fades it once the walk has started (main.GLOSS_FADE)
	m.queue_redraw()


# Title input. Returns true when _process should stop for this frame.
static func tick_title(m: Node2D) -> bool:
	if m.confirm_id != "":
		tick_confirm(m)
		return true
	if m.in_shop:
		tick_shop(m)
		return true
	if m.in_credits:
		if back_pressed():
			close_credits(m)
		return true
	if m.in_city_map:
		return tick_city_map(m)
	if m.in_postcards:
		return tick_postcards(m)
	if m.in_progress_view:
		if back_pressed():
			close_progress(m)
		elif Input.is_action_just_pressed("goals"):
			open_postcards(m)
		elif Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
			# a chapter a page, then the achievements page
			var dir := 1 if Input.is_action_just_pressed("move_right") else -1
			m.progress_chapter = wrapi(int(m.progress_chapter) + dir, 0, progress_page_count())
			Sfx.play("ui")
		return true
	match m.menu_step:
		0:
			return tick_main(m)
		1:
			if back_pressed():
				Sfx.play("ui")
				_go_step(m, 0)
				return true
			if Input.is_action_just_pressed("pee"):
				open_shop(m)
				return true
			if Input.is_action_just_pressed("goals"):
				open_city_map(m)
				return true
			if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
				Game.cycle_level(1 if Input.is_action_just_pressed("move_right") else -1)
				Game.menu_step = 1
				reload(m)
				return true
			if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("move_down"):
				# a chapter at a time: down goes on through the campaign
				Game.cycle_chapter(1 if Input.is_action_just_pressed("move_down") else -1)
				Game.menu_step = 1
				reload(m)
				return true
			if Input.is_action_just_pressed("pickup"):
				if not Game.is_unlocked(Game.level_id):
					m.locked_nudge = 0.35
					return false
				Sfx.play("ui")
				m.details_idx = 0
				_go_step(m, 2)
				return true
			if confirm_pressed():
				if not Game.is_unlocked(Game.level_id):
					# a locked walk shakes its plaque instead of opening
					m.locked_nudge = 0.35
					return false
				if not Game.is_dog_unlocked(Game.dog):
					Game.dog = Game.DEFAULT_DOG
				Sfx.play("ui")
				start_walk(m)
				return true
		2:
			if Input.is_action_just_pressed("move_down"):
				m.details_idx = wrapi(m.details_idx + 1, 0, DETAIL_ROWS.size())
				Sfx.play("ui")
			elif Input.is_action_just_pressed("move_up"):
				m.details_idx = wrapi(m.details_idx - 1, 0, DETAIL_ROWS.size())
				Sfx.play("ui")
			elif Input.is_action_just_pressed("move_right"):
				details_change(m, 1)
			elif Input.is_action_just_pressed("move_left"):
				details_change(m, -1)
			elif Input.is_action_just_pressed("pee") and DETAIL_ROWS[m.details_idx] == "walker":
				new_look(m)
			elif back_pressed():
				if not Game.is_dog_unlocked(Game.dog):
					Game.dog = Game.DEFAULT_DOG
					m.dog.queue_redraw()
				Sfx.play("ui")
				_go_step(m, 1)
			elif confirm_pressed():
				if not Game.is_dog_unlocked(Game.dog):
					m.locked_nudge = 0.35
					return false
				Sfx.play("ui")
				start_walk(m)
	return false


static func _go_step(m: Node2D, step: int) -> void:
	m.menu_step = step
	Game.menu_step = step
	apply_menu_step(m)


# --- the pause menu ---------------------------------------------------------

static func open_pause(m: Node2D) -> void:
	m.paused = true
	m.frozen = true
	m.pause_idx = 0
	m.pause_view = ""
	m.confirm_id = ""
	m.dim.visible = true
	PortalSdk.gameplay_stop()
	Sfx.play("ui")


static func resume(m: Node2D) -> void:
	m.paused = false
	m.frozen = false
	m.pause_view = ""
	m.confirm_id = ""
	m.dim.visible = false
	PortalSdk.gameplay_start()
	Sfx.play("ui")


static func tick_pause(m: Node2D) -> void:
	if m.confirm_id != "":
		tick_confirm(m)
		return
	if m.pause_view == "walk":
		tick_walk_card(m)
		return
	if back_pressed():
		resume(m)
	elif Input.is_action_just_pressed("move_down"):
		pause_move(m, 0, 1)
	elif Input.is_action_just_pressed("move_up"):
		pause_move(m, 0, -1)
	elif Input.is_action_just_pressed("move_right"):
		pause_move(m, 1, 0)
	elif Input.is_action_just_pressed("move_left"):
		pause_move(m, -1, 0)
	elif confirm_pressed():
		pause_activate(m)


static func pause_activate(m: Node2D) -> void:
	match String(pause_ids(m)[m.pause_idx]):
		"resume":
			resume(m)
		"walk":
			open_walk_card(m)
		"restart":
			open_confirm(m, "restart")
		"settings":
			open_settings(m)
		"select":
			to_walk_select(m)
		"exit":
			open_confirm(m, "exit")


static func can_exit() -> bool:
	return not exit_hidden and not OS.has_feature("web")


static func pause_ids(m: Node2D) -> Array:
	var out := PAUSE_CELLS.duplicate()
	if not can_exit():
		out.erase("exit")
	return out


static func pause_labels(m: Node2D) -> Array:
	var out := []
	for id: String in pause_ids(m):
		out.append(I18n.t(PAUSE_LABELS[id]))
	return out


# One step across the grid. Rows wrap; a short last row (the web's five
# cells) only has its left cell, so landing on the gap takes that instead.
static func pause_move(m: Node2D, dx: int, dy: int) -> void:
	var n := pause_ids(m).size()
	var rows := (n + PAUSE_COLS - 1) / PAUSE_COLS
	var col: int = int(m.pause_idx) % PAUSE_COLS
	var row: int = int(m.pause_idx) / PAUSE_COLS
	if dx != 0:
		col = wrapi(col + dx, 0, PAUSE_COLS)
	if dy != 0:
		row = wrapi(row + dy, 0, rows)
	var i := row * PAUSE_COLS + col
	if i >= n:
		i = row * PAUSE_COLS
	m.pause_idx = i
	Sfx.play("ui")


static func open_walk_card(m: Node2D) -> void:
	m.pause_view = "walk"
	Sfx.play("ui")


static func close_walk_card(m: Node2D) -> void:
	m.pause_view = ""
	Sfx.play("ui")


# The walk you are on, from what the game already knows: its name and gloss,
# then each goal with how far along it is, or the lesson in the tutorial.
static func walk_card(m: Node2D) -> Dictionary:
	var key := "tutorial" if m.tutorial_mode else String(m.lvl)
	var out := {"name": m._walk_name(), "gloss": Game.gloss(key),
		"time": clock(float(m.elapsed)), "goals": [], "lesson": ""}
	if m.tutorial_mode:
		var st: Dictionary = TutorialSteps.step(m.tut_step)
		# the free practice at the end is not a lesson
		if String(st.id) != "" and not TutorialSteps.is_free(int(m.tut_step)):
			out.lesson = I18n.t("walkcard_lesson") % [int(m.tut_step) + 1, TutorialSteps.lesson_count(),
				I18n.of_english(String(st.title))]
		elif String(st.id) != "":
			out.lesson = I18n.t("walkcard_free_practice") % I18n.of_english(String(st.title))
		return out
	for q: Dictionary in m.active_quests:
		var target := int(q.target)
		var hit: bool = m.run_goals_hit.has(q.id)
		var done: bool = hit or Game.goal_done(m.lvl, q.id)
		var got := target if done else mini(int(q.fn.call()), target)
		var state: int
		if hit:
			state = UiIcons.Check.DONE_NOW
		elif done:
			state = UiIcons.Check.DONE_BEFORE
		else:
			state = UiIcons.Check.PARTIAL if got > 0 else UiIcons.Check.OPEN
		out.goals.append({"text": m._quest_text(q), "got": got, "target": target, "done": done,
			"state": state})
	return out


static func tick_walk_card(m: Node2D) -> void:
	if back_pressed():
		close_walk_card(m)


# --- questions: START AGAIN and EXIT GAME ask first --------------------------

# tests swap this in so a confirmed exit can be checked without ending the run
static var quit_hook := Callable()
# and this, so a menu that reloads the scene (a walk, the tutorial, the next
# walk on the walk select) can be checked without the reload
static var reload_hook := Callable()

const CONFIRMS := ["restart", "exit", "first", "basics"]


static func open_confirm(m: Node2D, which: String) -> void:
	m.confirm_id = which
	Sfx.play("ui")


static func confirm_card(m: Node2D) -> Dictionary:
	var id := String(m.confirm_id)
	if not id in CONFIRMS:
		return {"title": "", "body": ""}
	return {"title": I18n.t("confirm_%s_title" % id), "body": I18n.t("confirm_%s_body" % id)}


static func confirm_cancel(m: Node2D) -> void:
	m.confirm_id = ""
	Sfx.play("ui")


static func confirm_accept(m: Node2D) -> void:
	var which := String(m.confirm_id)
	m.confirm_id = ""
	match which:
		"restart":
			restart_walk(m)
		"exit":
			quit_game(m)


static func quit_game(m: Node2D) -> void:
	if quit_hook.is_valid():
		quit_hook.call()
		return
	m.get_tree().quit()


static func tick_confirm(m: Node2D) -> void:
	if String(m.confirm_id) == "first":
		tick_first(m)
		return
	if String(m.confirm_id) == "basics":
		tick_basics(m)
		return
	if confirm_pressed():
		confirm_accept(m)
	elif back_pressed():
		confirm_cancel(m)


# PLAY's first-walk question: a list of two answers, the tutorial (the
# default, on top) or straight to the walks, and a box ticked so it never
# asks again. BACK returns to the main menu.
static func open_first(m: Node2D) -> void:
	m.first_idx = 0
	open_confirm(m, "first")


static func first_choose(m: Node2D) -> void:
	m.confirm_id = ""
	Sfx.play("ui")
	if int(m.first_idx) == 0:
		start_tutorial(m)
	else:
		_go_step(m, 1)


# the rows up and down pick from: the two answers, then the box
const FIRST_ROWS := 3


static func tick_first(m: Node2D) -> void:
	if Input.is_action_just_pressed("move_down"):
		m.first_idx = (clampi(int(m.first_idx), 0, FIRST_ROWS - 1) + 1) % FIRST_ROWS
		Sfx.play("ui")
	elif Input.is_action_just_pressed("move_up"):
		m.first_idx = (clampi(int(m.first_idx), 0, FIRST_ROWS - 1) + FIRST_ROWS - 1) % FIRST_ROWS
		Sfx.play("ui")
	elif confirm_pressed() and int(m.first_idx) == FIRST_ROWS - 1:
		_toggle_ask()
	elif confirm_pressed():
		first_choose(m)
	elif Input.is_action_just_pressed("pee"):
		_toggle_ask()
	elif back_pressed():
		confirm_cancel(m)


static func _toggle_ask() -> void:
	Game.ask_tutorial = not Game.ask_tutorial
	Game.save_records()
	Sfx.play("ui")


# The tutorial's checkpoint, halfway: the first real walk now (the tutorial
# counts as done), or on to the tricks.
static func open_basics(m: Node2D) -> void:
	m.paused = true
	m.frozen = true
	m.dim.visible = true
	open_confirm(m, "basics")


static func tick_basics(m: Node2D) -> void:
	if confirm_pressed():
		m.confirm_id = ""
		Sfx.play("ui")
		m.complete_tutorial()
		to_first_walk(m)
	elif back_pressed():
		resume(m)
		m.tut_basics_seen = true


static func start_tutorial(m: Node2D) -> void:
	Game.level_id = "tutorial"
	Game.quick_start = true
	reload(m)


# Every menu that leaves for another walk or screen state reloads the scene
# through here, and none of them keeps a chase checkpoint.
# reload() by another name for scripts that hold this one as a preloaded
# const: there `Flow.reload(m)` is GDScript's own reload(keep_state) and fails.
static func reload_scene(m: Node2D) -> void:
	reload(m)


static func reload(m: Node2D) -> void:
	ChaseCheckpoint.clear(m)
	if reload_hook.is_valid():
		reload_hook.call()
		return
	# straight into a walk on a phone: a card says so while it loads
	if Game.quick_start and Prompts.device == Prompts.TOUCH:
		m.process_mode = Node.PROCESS_MODE_DISABLED
		var tree := m.get_tree()
		Walks.part("res://hud/on_the_way.gd").show_for(tree, Game.level_id, func() -> void: tree.reload_current_scene())
		return
	m.get_tree().reload_current_scene()


# Straight from the first walk into the first real one: no menu between.
static func to_first_walk(m: Node2D) -> void:
	PortalSdk.gameplay_stop()
	Game.level_id = "barri"
	Game.quick_start = true
	reload(m)


# Straight back into the same walk, skipping the menus: what "try again"
# means. main._ready starts the walk when it finds this set.
static func restart_walk(m: Node2D) -> void:
	PortalSdk.gameplay_stop()
	Game.quick_start = true
	if (m.finished or m.phone_hp <= 0) and not m.tutorial_mode:
		PortalSdk.midgame_ad(func() -> void: reload(m))
		return
	reload(m)


static func to_walk_select(m: Node2D) -> void:
	PortalSdk.gameplay_stop()
	Game.menu_step = 1
	# out of the tutorial, the walk select opens on the first real walk
	if m.tutorial_mode:
		Game.level_id = "barri"
	if (m.finished or m.phone_hp <= 0) and not m.tutorial_mode:
		PortalSdk.midgame_ad(func() -> void: reload(m))
		return
	reload(m)


# Input on a stopped walk: a result or a game-over.
static func tick_end(m: Node2D) -> bool:
	if m.epilogue_stage != null and m.epilogue_stage.visible and not m.epilogue_stage.skipped:
		# keys and pad buttons through their actions; a click or a tap is the
		# epilogue's own _unhandled_input. "intro_skip" is a prompt label in
		# hud/prompts.gd, not an input action.
		if (confirm_pressed() or Input.is_action_just_pressed("restart") or
				back_pressed() or Input.is_action_just_pressed("pee")):
			m.epilogue_stage.skip()
			return true
	if m.tutorial_mode and m.finished and confirm_pressed():
		to_first_walk(m)
		return true
	if Input.is_action_just_pressed("restart"):
		m._restart_consume_frame = Engine.get_process_frames() + 1
		if HomeChase.can_continue(m):
			Sfx.play("ui")
			HomeChase.continue_run(m)
		else:
			restart_walk(m)
		return true
	if back_pressed():
		to_walk_select(m)
		return true
	return false


# --- the wardrobe -----------------------------------------------------------

static func open_shop(m: Node2D) -> void:
	m.in_shop = true
	m.shop_preview.visible = true
	apply_menu_step(m)
	refresh_shop(m)
	Sfx.play("ui")


static func close_shop(m: Node2D) -> void:
	m.in_shop = false
	m.shop_preview.visible = false
	apply_menu_step(m)
	Sfx.play("ui")


static func tick_shop(m: Node2D) -> void:
	if back_pressed():
		close_shop(m)
	elif Input.is_action_just_pressed("move_down"):
		shop_step(m, 1)
	elif Input.is_action_just_pressed("move_up"):
		shop_step(m, -1)
	elif Input.is_action_just_pressed("move_right"):
		shop_tab(m, 1)
	elif Input.is_action_just_pressed("move_left"):
		shop_tab(m, -1)
	elif confirm_pressed():
		shop_select(m)


static func shop_data(m: Node2D, kind: String, key: String) -> Dictionary:
	var d: Dictionary
	match kind:
		"collar": d = Game.COLLARS[key]
		"coat": d = Game.COATS[key]
		"stats":
			var nm: String = I18n.t(STAT_KEYS[key]) if STAT_KEYS.has(key) else key.capitalize()
			return {"name": nm, "cost": Game.stat_cost(Game.dog, key)}
		_: d = Game.BANDANAS[key]
	var name_key := "%s_%s" % [kind if kind != "" else "bandana", key]
	if not I18n.has(name_key):
		return d
	d = d.duplicate()
	d.name = I18n.t(name_key)
	return d


static func equip(m: Node2D, kind: String, key: String) -> void:
	Game.equip(kind, key)


static func wearing(kind: String, key: String) -> bool:
	return ((kind == "collar" and Game.collar == key) or (kind == "bandana" and Game.bandana == key)
		or (kind == "coat" and Game.coat == key))


# "wearing", "owned", "afford" (not owned, enough bones) or "short"
static func shop_state(kind: String, key: String) -> String:
	if kind == "stats":
		if Game.get_dog_stat(Game.dog, key) >= Game.MAX_STAT_POINTS:
			return "maxed"
		return "afford" if Game.training_points() >= Game.stat_cost(Game.dog, key) else "short"
	if wearing(kind, key):
		return "wearing"
	if Game.is_owned(kind, key):
		return "owned"
	var cost := int(shop_data(null, kind, key).cost)
	return "afford" if Game.total_bones >= cost else "short"


static func shop_tab_of(m: Node2D) -> String:
	return String(m.shop_items[m.shop_idx].kind)


# the item indices on one tab, in list order
static func shop_tab_items(m: Node2D, kind: String) -> Array:
	var out := []
	for i in range(m.shop_items.size()):
		if String(m.shop_items[i].kind) == kind:
			out.append(i)
	return out


static func shop_step(m: Node2D, dir: int) -> void:
	var items := shop_tab_items(m, shop_tab_of(m))
	var at := items.find(m.shop_idx)
	m.shop_idx = int(items[wrapi(at + dir, 0, items.size())])
	refresh_shop(m)
	Sfx.play("ui")


static func shop_tab(m: Node2D, dir: int) -> void:
	var t := SHOP_TABS.find(shop_tab_of(m))
	var kind: String = SHOP_TABS[wrapi(t + dir, 0, SHOP_TABS.size())]
	var items := shop_tab_items(m, kind)
	# land on what she is wearing from that tab, so the cursor starts on
	# something that means something
	m.shop_idx = int(items[0])
	for i: int in items:
		if wearing(kind, String(m.shop_items[i].key)):
			m.shop_idx = i
	refresh_shop(m)
	Sfx.play("ui")


static func shop_select(m: Node2D) -> void:
	var it: Dictionary = m.shop_items[m.shop_idx]
	var kind: String = it.kind
	var key: String = it.key
	if kind == "stats":
		if Game.upgrade_dog_stat(Game.dog, key):
			if m.shop_preview != null:
				m.shop_preview.hop = 9.0
				m.shop_preview.bark_anim = 0.28
			Sfx.play("ui")
		else:
			m.locked_nudge = 0.35
		refresh_shop(m)
		return
	var was_owned := Game.is_owned(kind, key)
	if was_owned or Game.buy(kind, key):
		equip(m, kind, key)
		Game.save_records()
		if not was_owned:
			Ach.on_wardrobe_bought(m)
		if m.shop_preview != null:
			m.shop_preview.hop = 9.0
			m.shop_preview.bark_anim = 0.28
		Sfx.play("ui")
	else:
		m.locked_nudge = 0.35
	refresh_shop(m)


static func refresh_shop(m: Node2D) -> void:
	# the preview wears what is highlighted, over what she has on
	var highlighted: Dictionary = m.shop_items[m.shop_idx]
	var preview_collar: String = Game.collar
	var preview_bandana: String = Game.bandana
	var preview_coat: String = Game.coat
	match String(highlighted.kind):
		"collar": preview_collar = highlighted.key
		"coat": preview_coat = highlighted.key
		_: preview_bandana = highlighted.key
	m.shop_preview.set_cosmetic_preview(preview_collar, preview_bandana, preview_coat)


# --- the progress screen ------------------------------------------------------

static func open_progress(m: Node2D) -> void:
	m.in_progress_view = true
	m.progress_chapter = Game.chapter_index(Game.level_id)
	apply_menu_step(m)
	Sfx.play("ui")


static func close_progress(m: Node2D) -> void:
	m.in_progress_view = false
	apply_menu_step(m)
	Sfx.play("ui")


static func progress_page_count() -> int:
	return Game.chapters().size() + 1


static func progress_is_achievements(m: Node2D) -> bool:
	return int(m.progress_chapter) >= Game.chapters().size()


static func open_credits(m: Node2D) -> void:
	m.in_credits = true
	m.credits_scroll = 0.0
	apply_menu_step(m)
	Sfx.play("ui")


static func close_credits(m: Node2D) -> void:
	m.in_credits = false
	apply_menu_step(m)
	Sfx.play("ui")


static func open_city_map(m: Node2D) -> void:
	m.in_city_map = true
	m.city_map_sel = Game.level_id
	apply_menu_step(m)
	Sfx.play("ui")


static func close_city_map(m: Node2D) -> void:
	var sel: String = String(m.city_map_sel)
	m.in_city_map = false
	Sfx.play("ui")
	if sel != "" and sel != Game.level_id and Game.CAROUSEL.has(sel):
		Game.level_id = sel
		Game.menu_step = 1
		reload(m)
		return
	apply_menu_step(m)


static func tick_city_map(m: Node2D) -> bool:
	if back_pressed() or Input.is_action_just_pressed("goals"):
		close_city_map(m)
		return true
	var sel: String = String(m.city_map_sel) if String(m.city_map_sel) != "" else Game.level_id
	var dir := Vector2.ZERO
	if Input.is_action_just_pressed("move_left"):
		dir = Vector2.LEFT
	elif Input.is_action_just_pressed("move_right"):
		dir = Vector2.RIGHT
	elif Input.is_action_just_pressed("move_up"):
		dir = Vector2.UP
	elif Input.is_action_just_pressed("move_down"):
		dir = Vector2.DOWN
	if dir != Vector2.ZERO:
		var nxt: String = Walks.part("res://systems/city_map.gd").nearest(sel, dir, Game.CAROUSEL)
		if nxt != sel:
			m.city_map_sel = nxt
			Sfx.play("ui")
		return true
	if confirm_pressed():
		if not Game.is_unlocked(sel):
			m.locked_nudge = 0.35
			return true
		m.in_city_map = false
		Sfx.play("ui")
		if sel != Game.level_id:
			Game.level_id = sel
			Game.menu_step = 2
			reload(m)
			return true
		m.details_idx = 0
		_go_step(m, 2)
		return true
	return true


static func postcards_page_count() -> int:
	return maxi(1, int(ceil(float(Game.LEVELS.size()) / 6.0)))


static func open_postcards(m: Node2D) -> void:
	m.in_postcards = true
	m.postcards_page = clampi(int(m.postcards_page), 0, postcards_page_count() - 1)
	apply_menu_step(m)
	Sfx.play("ui")


static func close_postcards(m: Node2D) -> void:
	m.in_postcards = false
	apply_menu_step(m)
	Sfx.play("ui")


static func tick_postcards(m: Node2D) -> bool:
	if back_pressed() or Input.is_action_just_pressed("goals"):
		close_postcards(m)
		return true
	if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("move_right"):
		var dir := 1 if Input.is_action_just_pressed("move_right") else -1
		m.postcards_page = wrapi(int(m.postcards_page) + dir, 0, postcards_page_count())
		Sfx.play("ui")
	return true


static func progress_rows(m: Node2D) -> Array:
	# one chapter at a time, in the order they are played
	var out := []
	var chs := Game.chapters()
	for lv: String in chs[clampi(int(m.progress_chapter), 0, chs.size() - 1)]:
		if not Game.LEVEL_NAMES.has(lv) or not lv in Game.LEVELS:
			continue
		var ch := Game.chase_gate_needed(lv)
		var row := {"id": lv, "name": Game.LEVEL_NAMES[lv], "gloss": Game.gloss(lv),
			"locked": not Game.is_unlocked(lv), "gate": int(Game.STAR_GATE.get(lv, 0)),
			"chase_gate": ch}
		row["stars"] = Game.stars(lv)
		row["goals"] = Game.goals_count(lv)
		row["goals_total"] = (m.LEVEL_GOAL_IDS.get(lv, []) as Array).size()
		row["best"] = ""
		if Game.records.has(lv) and int(Game.records[lv].get("bones", 0)) > 0:
			row["best"] = I18n.t("progress_best") % [int(Game.records[lv].bones), clock(float(Game.records[lv].time))]
		out.append(row)
	return out


# --- notices: the cards a walk can end on ---------------------------------

static func show_notice(m: Node2D, template: String) -> void:
	# the first line is the card's title, the rest its body. The label holds
	# the text (the soak tool reads it) and menu_screen.gd draws the card.
	m.frozen = true
	m.dim.visible = true
	m.msg_label.visible = true
	# nothing shouted a moment ago is drawn across the card, nor the banner:
	# the walk it was about is over
	m.feed.clear()
	m.feed.set_banner("")
	Prompts.set_text(m.msg_label, template)


static func notice(m: Node2D) -> Dictionary:
	var parts := String(m.msg_label.text).split("\n")
	var title := parts[0] if parts.size() > 0 else ""
	var body: Array[String] = []
	for i in range(1, parts.size()):
		body.append(parts[i])
	# no blank lines at either end of the body
	while not body.is_empty() and body[0].strip_edges() == "":
		body.remove_at(0)
	while not body.is_empty() and body[body.size() - 1].strip_edges() == "":
		body.remove_at(body.size() - 1)
	return {"title": title, "body": body}


# --- settings ---------------------------------------------------------------

static func settings_keys(m: Node2D) -> Array:
	# the browser owns the window, so offering a fullscreen toggle there
	# would be a button that lies
	if OS.has_feature("web"):
		return ["master", "sfx", "music", "language", "controls", "screen_shake", "flashes", "text_size", "prompts", "goals", "free_play"]
	return ["master", "sfx", "music", "language", "controls", "screen_shake", "flashes", "text_size", "prompts", "fullscreen", "goals", "free_play"]


static func settings_rows(m: Node2D) -> Array:
	# the panel draws whatever this returns, so a new setting is one entry
	var out := []
	for k in settings_keys(m):
		var v: float = 0.0
		var kind := "slider"
		match k:
			"master": v = Game.vol_master
			"sfx": v = Game.vol_sfx
			"music": v = Game.vol_music
			"fullscreen":
				v = 1.0 if Game.fullscreen else 0.0
				kind = "toggle"
			"screen_shake":
				v = 1.0 if Game.screen_shake else 0.0
				kind = "toggle"
			"flashes":
				v = 1.0 if Game.flashes else 0.0
				kind = "toggle"
			"prompts":
				v = 1.0 if Game.button_prompts else 0.0
				kind = "toggle"
			"goals":
				v = 1.0 if Game.goals_expanded else 0.0
				kind = "toggle"
			"free_play":
				v = 1.0 if Game.free_play else 0.0
				kind = "toggle"
			"text_size":
				v = float(Game.TEXT_SIZES.find(Game.text_size))
				kind = "choice"
			"language":
				v = float(Game.LANGUAGES.find(Game.language))
				kind = "choice"
			"controls":
				kind = "submenu"
		var row := {"name": I18n.t(SETTING_KEYS[k]) if SETTING_KEYS.has(k) else String(m.SETTING_NAMES[k]),
			"kind": kind, "v": v}
		if k == "language":
			row.text = String(Game.LANGUAGE_NAMES[Game.language])
		elif k == "text_size":
			row.text = I18n.t("text_" + Game.text_size)
		elif k == "controls":
			row.text = I18n.t("controls_default" if (Game.key_binds.is_empty() and Game.pad_binds.is_empty()) else "controls_custom")
		out.append(row)
	return out


static func controls_rows(m: Node2D) -> Array:
	var out := []
	for i in range(Game.REBIND_ACTIONS.size()):
		var act := String(Game.REBIND_ACTIONS[i])
		var act_name: String = I18n.t("rebind_" + act) if I18n.has("rebind_" + act) else String(Game.REBIND_NAMES.get(act, act.to_upper()))
		out.append({
			"kind": "action",
			"action": act,
			"name": act_name,
			"key_txt": Prompts.bound_key_label(act, Game.key_binds),
			"pad_txt": Prompts.bound_pad_label(act, Game.pad_binds),
			"listening": Game.rebind_step == i,
		})
	out.append({
		"kind": "reset",
		"action": "reset",
		"name": I18n.t("controls_reset"),
		"key_txt": "",
		"pad_txt": "",
		"listening": false,
	})
	return out


static func pad_hints(m: Node2D) -> bool:
	return Prompts.pad()


static func check_settings_roundtrip(m: Node2D) -> Array:
	# The settings are only worth having if they survive a restart, and a
	# typo in a ConfigFile key fails silently - the value simply reverts to
	# its default the next time you launch. So write odd values, read them
	# back, and put the player's own settings back afterwards.
	var p: Array = []
	var was_persist := Game.persist
	Game.persist = true
	var keep := [Game.vol_master, Game.vol_sfx, Game.vol_music, Game.fullscreen, Game.free_play,
		Game.screen_shake, Game.flashes, Game.text_size,
		Game.key_binds.duplicate(), Game.pad_binds.duplicate(true)]
	Game.vol_master = 0.3
	Game.vol_sfx = 0.1
	Game.vol_music = 0.7
	Game.fullscreen = true
	Game.free_play = true
	Game.screen_shake = false
	Game.flashes = false
	Game.text_size = "large"
	Game.key_binds = {"poop": KEY_V, "pause": KEY_P}
	Game.pad_binds = {"pickup": JOY_BUTTON_Y, "turbo": {"axis": JOY_AXIS_TRIGGER_LEFT, "sign": 1}}
	Game.save_records()
	Game.vol_master = 0.0
	Game.vol_sfx = 0.0
	Game.vol_music = 0.0
	Game.fullscreen = false
	Game.free_play = false
	Game.screen_shake = true
	Game.flashes = true
	Game.text_size = "normal"
	Game.key_binds = {}
	Game.pad_binds = {}
	Game.load_records()
	var pb_turbo: Variant = Game.pad_binds.get("turbo")
	var turbo_ok: bool = pb_turbo is Dictionary and int((pb_turbo as Dictionary).get("axis", -1)) == JOY_AXIS_TRIGGER_LEFT
	if not (is_equal_approx(Game.vol_master, 0.3) and is_equal_approx(Game.vol_sfx, 0.1)
			and is_equal_approx(Game.vol_music, 0.7) and Game.fullscreen and Game.free_play
			and not Game.screen_shake and not Game.flashes
			and Game.text_size == "large" and int(Game.key_binds.get("poop", 0)) == KEY_V
			and int(Game.key_binds.get("pause", 0)) == KEY_P and int(Game.pad_binds.get("pickup", -1)) == JOY_BUTTON_Y
			and turbo_ok):
		p.append("settings did not survive a save/load round trip (%.2f %.2f %.2f %s %s %s %s)"
			% [Game.vol_master, Game.vol_sfx, Game.vol_music, Game.fullscreen,
				Game.screen_shake, Game.flashes, Game.text_size])
	Game.vol_master = keep[0]
	Game.vol_sfx = keep[1]
	Game.vol_music = keep[2]
	Game.fullscreen = keep[3]
	Game.free_play = keep[4]
	Game.screen_shake = keep[5]
	Game.flashes = keep[6]
	Game.text_size = keep[7]
	Game.key_binds = (keep[8] as Dictionary).duplicate()
	Game.pad_binds = (keep[9] as Dictionary).duplicate(true)
	Game.apply_control_layout()
	Game.save_records()
	# and the slider steps must stay inside 0..1 however hard you lean on them
	m.settings_idx = 0
	for i in range(20):
		settings_adjust(m, -1)
	if Game.vol_master < 0.0:
		p.append("master volume ran below zero (%.2f)" % Game.vol_master)
	for i in range(30):
		settings_adjust(m, 1)
	if Game.vol_master > 1.0:
		p.append("master volume ran above one (%.2f)" % Game.vol_master)
	Game.vol_master = keep[0]
	Game.apply_settings()
	Game.save_records()
	Game.persist = was_persist
	return p


static func open_settings_from_menu(m: Node2D) -> void:
	open_settings(m)


static func open_settings(m: Node2D) -> void:
	m.in_controls = false
	Game.rebind_step = -1
	Game.rebind_wait_release = false
	_rebind_wait_axis = -1
	m.in_settings = true
	m.settings_idx = 0
	m.settings_panel.visible = true
	if m.settings_panel.has_method("_recentre"):
		m.settings_panel._recentre()
	m.dim.visible = true
	# the world stops redrawing while settings are open (_process returns
	# early), so redraw once now to drop the chalked title from behind the panel
	m.queue_redraw()
	Sfx.play("ui")


static func close_settings(m: Node2D) -> void:
	m.in_settings = false
	m.in_controls = false
	Game.rebind_step = -1
	Game.rebind_wait_release = false
	_rebind_wait_axis = -1
	_rebind_consumed_frame = -1
	m.settings_panel.visible = false
	m.queue_redraw()
	Game.save_records()
	Sfx.play("ui")
	if m.paused:
		# back to the pause menu we came from
		m.dim.visible = true
	else:
		apply_menu_step(m)


static func open_controls(m: Node2D) -> void:
	m.in_settings = false
	m.in_controls = true
	m.controls_idx = 0
	Game.rebind_step = -1
	Game.rebind_wait_release = false
	_rebind_wait_axis = -1
	_rebind_consumed_frame = -1
	m.settings_panel.visible = false
	m.dim.visible = true
	m.queue_redraw()
	Sfx.play("ui")


static func close_controls(m: Node2D) -> void:
	m.in_controls = false
	Game.rebind_step = -1
	Game.rebind_wait_release = false
	_rebind_wait_axis = -1
	_rebind_consumed_frame = -1
	Game.save_records()
	m.in_settings = true
	m.settings_panel.visible = true
	if m.settings_panel.has_method("_recentre"):
		m.settings_panel._recentre()
	m.dim.visible = true
	m.queue_redraw()
	Sfx.play("ui")


static func settings_adjust(m: Node2D, dir: int) -> void:
	var keys := settings_keys(m)
	var key: String = keys[m.settings_idx]
	match key:
		"master":
			Game.vol_master = clampf(Game.vol_master + 0.1 * dir, 0.0, 1.0)
			Game.apply_settings()
			Sfx.play("ui")
		"sfx":
			Game.vol_sfx = clampf(Game.vol_sfx + 0.1 * dir, 0.0, 1.0)
			Sfx.play("ui")  # so you hear what you just set
		"music":
			Game.vol_music = clampf(Game.vol_music + 0.1 * dir, 0.0, 1.0)
			Sfx.apply_music_volume()
		"fullscreen":
			Game.fullscreen = not Game.fullscreen
			Game.apply_settings()
			Sfx.play("ui")
		"screen_shake":
			Game.screen_shake = not Game.screen_shake
			Sfx.play("ui")
			m.queue_redraw()
		"flashes":
			Game.flashes = not Game.flashes
			Sfx.play("ui")
			m.queue_redraw()
		"prompts":
			Game.button_prompts = not Game.button_prompts
			Sfx.play("ui")
		"text_size":
			var ti := Game.TEXT_SIZES.find(Game.text_size)
			Game.text_size = Game.TEXT_SIZES[wrapi(ti + dir, 0, Game.TEXT_SIZES.size())]
			UiScale.apply(m)
			if m.settings_panel != null and m.settings_panel.has_method("_recentre"):
				m.settings_panel._recentre()
			Sfx.play("ui")
			m.queue_redraw()
		"goals":
			Game.goals_expanded = not Game.goals_expanded
			Sfx.play("ui")
		"free_play":
			Game.free_play = not Game.free_play
			Sfx.play("ui")
		"language":
			var i := Game.LANGUAGES.find(Game.language)
			Game.language = Game.LANGUAGES[wrapi(i + dir, 0, Game.LANGUAGES.size())]
			Sfx.play("ui")
			# the menus read the table every frame; the labels set once, the
			# banner and the sign glosses are re-filled here
			Tips.refill(m)
			if m.started:
				m._update_hud()
			m.build_signs()
			m.queue_redraw()


static func _finish_rebind(m: Node2D, act: String, kind: String, code: int, axis_sign: int = 1) -> void:
	_rebind_consumed_frame = Engine.get_process_frames()
	var cancel := (kind == "key" and code == KEY_ESCAPE) or (kind == "pad_btn" and code == JOY_BUTTON_BACK)
	if not cancel:
		match kind:
			"key":
				Game.bind_key(act, code)
			"pad_btn":
				Game.bind_pad(act, code)
			"pad_axis":
				Game.bind_pad_axis(act, code, axis_sign)
	Game.rebind_step = -1
	Game.rebind_wait_release = false
	_rebind_wait_axis = -1
	Sfx.play("ui")
	m.queue_redraw()
	m.get_viewport().set_input_as_handled()


static func rebind_input(m: Node2D, event: InputEvent) -> void:
	if Game.rebind_step < 0 or Game.rebind_step >= Game.REBIND_ACTIONS.size():
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	if Game.rebind_wait_release:
		if _rebind_wait_axis >= 0:
			if event is InputEventJoypadMotion and int((event as InputEventJoypadMotion).axis) == _rebind_wait_axis:
				if absf((event as InputEventJoypadMotion).axis_value) < 0.25:
					Game.rebind_wait_release = false
					_rebind_wait_axis = -1
				_rebind_consumed_frame = Engine.get_process_frames()
				m.get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadMotion:
			return
		if not event.pressed:
			Game.rebind_wait_release = false
		_rebind_consumed_frame = Engine.get_process_frames()
		m.get_viewport().set_input_as_handled()
		return
	var act := String(Game.REBIND_ACTIONS[Game.rebind_step])
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		_finish_rebind(m, act, "key", code)
	elif event is InputEventJoypadButton and event.pressed:
		_finish_rebind(m, act, "pad_btn", int((event as InputEventJoypadButton).button_index))
	elif event is InputEventJoypadMotion:
		var mev := event as InputEventJoypadMotion
		if absf(mev.axis_value) < 0.65:
			return
		var ax := int(mev.axis)
		if (ax == JOY_AXIS_TRIGGER_LEFT or ax == JOY_AXIS_TRIGGER_RIGHT) and mev.axis_value >= 0.65:
			_finish_rebind(m, act, "pad_axis", ax, 1)
		elif act.begins_with("move_") and ax in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
			_finish_rebind(m, act, "pad_axis", ax, 1 if mev.axis_value > 0.0 else -1)


static func tick_settings(m: Node2D) -> void:
	var n: int = settings_keys(m).size()
	if Input.is_action_just_pressed("move_down"):
		m.settings_idx = wrapi(m.settings_idx + 1, 0, n)
		Sfx.play("ui")
	elif Input.is_action_just_pressed("move_up"):
		m.settings_idx = wrapi(m.settings_idx - 1, 0, n)
		Sfx.play("ui")
	elif Input.is_action_just_pressed("move_right"):
		settings_adjust(m, 1)
	elif Input.is_action_just_pressed("move_left"):
		settings_adjust(m, -1)
	elif confirm_pressed():
		# confirm flips a switch; on controls it opens the controls screen
		var keys := settings_keys(m)
		if m.settings_idx >= 0 and m.settings_idx < keys.size() and String(keys[m.settings_idx]) == "controls":
			open_controls(m)
			return
		var row: Dictionary = settings_rows(m)[m.settings_idx]
		if String(row.kind) == "toggle" or String(row.kind) == "choice":
			settings_adjust(m, 1)
	elif back_pressed():
		close_settings(m)


static func tick_controls(m: Node2D) -> void:
	if _rebind_consumed_frame == Engine.get_process_frames():
		return
	if Game.rebind_step >= 0:
		if back_pressed():
			Game.rebind_step = -1
			Game.rebind_wait_release = false
			_rebind_wait_axis = -1
			Sfx.play("ui")
			m.queue_redraw()
		return
	var acts := Game.REBIND_ACTIONS.size()
	var n := acts + 1
	var per_col := (acts + 1) / 2
	if Input.is_action_just_pressed("move_down"):
		m.controls_idx = wrapi(m.controls_idx + 1, 0, n)
		Sfx.play("ui")
	elif Input.is_action_just_pressed("move_up"):
		m.controls_idx = wrapi(m.controls_idx - 1, 0, n)
		Sfx.play("ui")
	elif Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("move_left"):
		if int(m.controls_idx) < acts:
			var col := int(m.controls_idx) / per_col
			var row := int(m.controls_idx) % per_col
			var target: int = (per_col + row) if col == 0 else row
			if target >= acts:
				target = acts - 1
			m.controls_idx = target
			Sfx.play("ui")
	elif confirm_pressed():
		if m.controls_idx >= acts:
			Game.clear_rebinds()
			Sfx.play("ui")
			m.queue_redraw()
		else:
			Game.rebind_step = m.controls_idx
			Game.rebind_wait_release = true
			_rebind_wait_axis = -1
			var pb: Variant = Game.pad_binds.get("plant")
			if pb is Dictionary and (pb as Dictionary).has("axis"):
				var ax := int((pb as Dictionary)["axis"])
				var sg := 1.0 if int((pb as Dictionary).get("sign", 1)) >= 0 else -1.0
				for id: int in Input.get_connected_joypads():
					if Input.get_joy_axis(id, ax) * sg >= 0.25:
						_rebind_wait_axis = ax
						break
			Sfx.play("ui")
			m.queue_redraw()
	elif back_pressed():
		close_controls(m)
