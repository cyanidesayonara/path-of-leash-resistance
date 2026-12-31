extends Control

const TutorialSteps := preload("res://systems/tutorial.gd")
const UiScale := preload("res://hud/ui_scale.gd")
const Flow := preload("res://hud/menu_flow.gd")
const Kit := preload("res://hud/ui_kit.gd")
const Ptr := preload("res://hud/menu_pointer.gd")
const ContextPrompt := preload("res://hud/context_prompt.gd")

# Virtual touch controls for phones and tablets. A floating joystick on
# the left half of the screen feeds the move_* input actions with analog
# strength; buttons on the right press the named actions. Gameplay code
# reads Input exactly as it does for keyboard and gamepad - there is no
# second control scheme to maintain. Only visible on touch devices.
#
# Button centres and the stick/button split are computed from the actual
# viewport size, not hardcoded against the 1280x720 reference frame. The
# project stretches with aspect "expand" so a phone's real aspect ratio
# (almost always wider or narrower than 16:9) reveals MORE or LESS canvas
# than 1280x720 rather than letterboxing it - a control cluster anchored to
# literal x=1150..1244 would drift away from the true right edge on a wide
# window, and the "< 620 = left half" stick threshold would stop matching
# the screen's actual midpoint, opening a dead zone between the stick and
# the buttons that responds to neither.

# set by hud_build: which buttons make sense depends on where the walk is
var main: Node2D
# the goals card is a button on touch: tapping it opens and closes the list
var goals_id := -1
var _shown_state := ""
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_vec := Vector2.ZERO
# the stick has been pulled on a walk since the game was opened
static var stick_known := false
var buttons: Array[Dictionary] = []
var split_x := 620.0
# the MENU button's centre: just right of the vitals card (hud_panel.gd,
# 16 + 196 wide), clear of it
const MENU_X := 264.0
const SKIP_X := 344.0
# GRAB appears this close to the carry item, a little before the 28 px the
# grab itself needs, so the button is up before she arrives
const GRAB_REACH := 90.0
# the stick's full reach, in px of drag
const STICK_REACH := 90.0
# In a menu the stick is a d-pad: one direction at a time, the axis it is
# pulled along most, pressed once it is pulled past MENU_PRESS of its reach.
# It lets go under MENU_RELEASE, so the next pull is a new step and a thumb
# wobbling at the line does not step twice.
const MENU_PRESS := 0.5
const MENU_RELEASE := 0.3
# Where the stick rests while no thumb is on it. It comes up under the thumb
# anywhere on the left half, but a screen that shows only the right hand's
# buttons never said so: "Head up the path with the stick", and no stick.
const STICK_REST := Vector2(130.0, 130.0)
const STICK_R := 74.0
const STICK_KNOB_R := 28.0
const STICK_KNOB_REACH := 58.0
# until it has been pulled once, its knob keeps showing the way up
const STICK_SHOW_S := 1.7
const MOVES: Array[String] = ["move_left", "move_right", "move_up", "move_down"]
# the direction the stick holds in a menu (zero: none)
var _menu_dir := Vector2i.ZERO


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_layout()
	get_viewport().size_changed.connect(_layout)


func _exit_tree() -> void:
	# A one-shot action can replace the scene before that finger's touch-up
	# arrives. Release only presses this control owns, or the new scene sees
	# the action held forever and a second tap never becomes just_pressed.
	if goals_id != -1:
		Input.action_release("goals")
		goals_id = -1
	for b: Dictionary in buttons:
		if int(b.id) != -1:
			Input.action_release(String(b.get("pressed", b.action)))
			b.id = -1
	if stick_id != -1:
		stick_id = -1
		stick_vec = Vector2.ZERO
		_feed_move()


func _layout() -> void:
	# button offsets from the bottom-right corner, preserved from the
	# original tuning (authored against a 1280x720 corner at 130,130)
	var sz := get_viewport_rect().size
	var ins := UiScale.safe_insets(get_window() if is_inside_tree() else null)
	var corner := sz - Vector2(130.0 + ins.z, 130.0 + ins.w)
	# "when": always, walking (mid-walk only) or stopped (paused, or the walk
	# over). Touch had no way to pause, open settings or turbo (#62), and R
	# sat on top of the goals card all walk, one tap from restarting it.
	buttons = [
		{"action": "plant", "label": "DIG", "center": corner, "r": 56.0, "id": -1, "when": "primary"},
		# BARK is also "walk select" once a walk has stopped
		{"action": "bark", "label": "BARK", "center": corner + Vector2(5.0, -138.0), "r": 44.0, "id": -1, "when": "bark"},
		{"action": "pee", "label": "PEE", "center": corner + Vector2(-128.0, 62.0), "r": 44.0, "id": -1, "when": "walking"},
		# in a menu it stands off the prompt bar, which runs under its place on
		# a walk
		{"action": "pee", "label": "PEE", "center": corner + Vector2(-130.0, -110.0), "r": 40.0, "id": -1, "when": "menu pee"},
		# turbo is held, like the rest: in reach of the thumb on DIG
		{"action": "turbo", "label": "RUN", "center": corner + Vector2(-130.0, -72.0), "r": 40.0, "id": -1, "when": "walking"},
		# the hop, beside RUN: a thumb rolls from one to the other for a run and jump
		{"action": "hop", "label": "HOP", "center": corner + Vector2(-245.0, -100.0), "r": 40.0, "id": -1, "when": "walking"},
		# pickup has its own action since DIG stopped grabbing: shown only
		# with something in reach to grab
		{"action": "pickup", "label": "GRAB", "center": corner + Vector2(-240.0, 0.0), "r": 40.0, "id": -1, "when": "grab"},
		# pause mid-walk, and resume from the pause menu: small, top left
		# beside the vitals card, well away from the thumbs. The menus need
		# no MENU button: BARK is back on every one of them
		# (hud/menu_flow.gd), and the stick and DIG pick and confirm
		{"action": "pause", "label": "MENU", "center": Vector2(MENU_X + ins.x, 40.0 + ins.y), "r": 26.0, "id": -1, "when": "menu"},
		# C / Y skips a tutorial lesson; kept clear of the results card and
		# the thumbs.
		{"action": "share", "label": "SKIP", "center": Vector2(SKIP_X + ins.x, 40.0 + ins.y), "r": 26.0, "id": -1, "when": "tutorial"},
		# R restarts at once, so it only appears when the walk has stopped.
		# Big, and at the left edge: the results card, the death card and the
		# pause text all sit in the middle, and nothing needs the stick then
		{"action": "restart", "label": "R", "center": Vector2(sz.x * 0.09 + ins.x, sz.y * 0.5), "r": 38.0, "id": -1, "when": "stopped"},
	]
	split_x = sz.x * 0.5 - 20.0
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			var hit := false
			for b in buttons:
				if not _shown(b):
					continue
				if e.position.distance_to(b.center) < float(b.r) + 16.0:
					b.id = e.index
					# during the urge PEE is labelled POOP and presses only poop
					b.pressed = "poop" if b.action == "pee" and main != null and main.poop_state == 1 \
						else String(b.action)
					Input.action_press(b.pressed)
					hit = true
					break
			# after the buttons: an open list reaches down under some of them
			if not hit and _walking() and main.goals_card != null and main.goals_card.visible \
					and main.goals_card.get_global_rect().has_point(e.position):
				goals_id = e.index
				Input.action_press("goals")
				hit = true
			if not hit and main != null and not _walking():
				hit = Ptr.tap_cap(Flow.screen(main), e.position)
			if not hit and e.position.x < split_x:
				stick_id = e.index
				stick_origin = e.position
				stick_vec = Vector2.ZERO
				_feed_move()
		else:
			if e.index == goals_id:
				goals_id = -1
				Input.action_release("goals")
			for b in buttons:
				if int(b.id) == e.index:
					b.id = -1
					Input.action_release(String(b.get("pressed", b.action)))
			if e.index == stick_id:
				stick_id = -1
				stick_vec = Vector2.ZERO
				_feed_move()
		queue_redraw()
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == stick_id:
			stick_vec = ((d.position - stick_origin) / STICK_REACH).limit_length(1.0)
			_feed_move()
			queue_redraw()


# Feeds the move actions from the stick. A direction is pressed only while the
# stick points that way: Input.action_press at strength zero still counts as
# pressed, and pressing all four on touch-down made every tap in a menu step
# the same way (the menus check down before up, right before left) and left
# nothing for a drag to press again.
func _feed_move() -> void:
	if stick_id == -1:
		_menu_dir = Vector2i.ZERO
		for a in MOVES:
			Input.action_release(a)
		return
	if _walking():
		# analog, as a gamepad's stick: the dog applies the deadzone
		_menu_dir = Vector2i.ZERO
		_set_move("move_right", stick_vec.x)
		_set_move("move_left", -stick_vec.x)
		_set_move("move_down", stick_vec.y)
		_set_move("move_up", -stick_vec.y)
		stick_known = stick_known or stick_vec.length() > 0.4
		return
	var dir := _menu_dir
	if dir != Vector2i.ZERO and stick_vec.dot(Vector2(dir)) < MENU_RELEASE:
		dir = Vector2i.ZERO
	if dir == Vector2i.ZERO and stick_vec.length() >= MENU_PRESS:
		if absf(stick_vec.x) >= absf(stick_vec.y):
			dir = Vector2i(int(signf(stick_vec.x)), 0)
		else:
			dir = Vector2i(0, int(signf(stick_vec.y)))
	_menu_dir = dir
	_set_move("move_right", 1.0 if dir.x > 0 else 0.0)
	_set_move("move_left", 1.0 if dir.x < 0 else 0.0)
	_set_move("move_down", 1.0 if dir.y > 0 else 0.0)
	_set_move("move_up", 1.0 if dir.y < 0 else 0.0)


func _set_move(action: String, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, minf(strength, 1.0))
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _walking() -> bool:
	return main != null and bool(main.started) and not bool(main.frozen) and not bool(main.paused)


func _stopped() -> bool:
	return main != null and bool(main.started) and (bool(main.frozen) or bool(main.paused))


func _tutorial_skip() -> bool:
	if not _walking() or not bool(main.tutorial_mode):
		return false
	# every step can be passed: a lesson moved on from, the practice finished
	return String(TutorialSteps.step(int(main.tut_step)).id) != ""


# Whether the screen that is up offers this action in its prompt bar. The round
# buttons follow it, so none stands over a card doing nothing and none the bar
# names is missing (the First Walk's end asked for DIG and showed no DIG).
func _offered(action: String) -> bool:
	if main == null:
		return false
	for p: Array in Flow._prompt_keys(main, ""):
		if String(p[0]) == action:
			return true
	return false


func _menu_button() -> bool:
	# not over the band a boss's name comes up on
	return main != null and ((_walking() and float(main.letterbox_amt) < 0.3) or Flow.screen(main) == "pause")


func _shown(b: Dictionary) -> bool:
	match String(b.get("when", "always")):
		"walking":
			return _walking() and TutorialSteps.button_met(main, String(b.action))
		"stopped":
			return _stopped() and (not bool(main.paused) or Flow.screen(main) == "pause")
		"tutorial":
			return _tutorial_skip()
		"menu":
			return _menu_button()
		"primary":
			return (_walking() and TutorialSteps.button_met(main, "plant")) or _offered("confirm")
		"menu pee":
			return not _walking() and _offered("pee")
		"bark":
			return (_walking() and TutorialSteps.button_met(main, "bark")) or _offered("back") or (_stopped() and not bool(main.paused))
		"grab":
			return _grab_in_reach()
	return true


func _grab_in_reach() -> bool:
	if not _walking() or main.dog == null:
		return false
	# a find in her mouth: the same button puts it down
	if main.GrabFinds.held(main) != null:
		return true
	for c: Array in ContextPrompt.things(main):
		if float(c[2]) < GRAB_REACH:
			return true
	if bool(main.dog_carrying):
		return false
	var at: Vector2 = main.dog.global_position
	# untyped: the walk home frees the balls without clearing main's fields
	for b in [main.ball, main.npc_ball]:
		if is_instance_valid(b) and b.state == b.State.RESTING and at.distance_to(b.global_position) < GRAB_REACH:
			return true
	var f = main.frisbee
	return is_instance_valid(f) and f.state == f.State.LANDED and at.distance_to(f.global_position) < GRAB_REACH


# How much of a round button is left while she, your human or whoever has a dare
# for her stands under it: HOP lay on the dare-giver on most walks.
const SEE_THROUGH := 0.4
const BODY_R := 14.0


func _over_somebody(b: Dictionary) -> bool:
	if not _walking() or main.dog == null or main.human == null:
		return false
	var to_ui := get_global_transform_with_canvas().affine_inverse() * get_viewport().get_canvas_transform()
	var reach := float(b.r) + BODY_R * to_ui.get_scale().x
	var who: Array = [main.dog, main.human]
	if main.challenge != null and main.challenge.showing() and is_instance_valid(main.challenge_giver):
		who.append(main.challenge_giver)
	for n: Node2D in who:
		if (to_ui * n.global_position).distance_to(b.center) < reach:
			return true
	return false


func _process(_delta: float) -> void:
	# Every visibility predicate belongs in the signature. Tutorial progress
	# and opening a menu can change the set without changing walking/stopped
	# state.
	if not visible:
		return
	var state := ""
	for b: Dictionary in buttons:
		state += ("2" if _over_somebody(b) else "1") if _shown(b) else "0"
	state += "o" if _open_list().size.y > 0.0 else ""
	var showing := _stick_resting()
	state += ("2" if _over_somebody(_rest()) else "1") if showing else "0"
	var asked := _asked()
	state += str(asked)
	if state != _shown_state or (showing and not stick_known) or not asked.is_empty():
		_shown_state = state
		queue_redraw()


# the stick is on the screen without a thumb on it: on a walk
func _stick_resting() -> bool:
	return stick_id == -1 and _walking()


func _rest() -> Dictionary:
	var ins := UiScale.safe_insets(get_window() if is_inside_tree() else null)
	return {"center": Vector2(STICK_REST.x + ins.x, get_viewport_rect().size.y - STICK_REST.y - ins.w), "r": STICK_R}


# the buttons the lesson on the card asks for, by action (systems/tutorial.gd)
func _asked() -> Array:
	return TutorialSteps.asks(main) if _walking() and main.tutorial_mode else []


# how far up the resting knob is, 0 to 1: up, a moment there, and back
static func show_pull(t: float) -> float:
	var u := fposmod(t, STICK_SHOW_S) / STICK_SHOW_S
	return smoothstep(0.1, 0.45, u) * (1.0 - smoothstep(0.75, 0.9, u))


static func label_px(f: Font, label: String, r: float) -> int:
	var px := 18
	while px > 11 and f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r * 2.0 - 10.0:
		px -= 1
	return px


# whether a finger here lands on a round button
func touch_wins(p: Vector2) -> bool:
	for b: Dictionary in buttons:
		if _shown(b) and p.distance_to(b.center) < float(b.r) + 16.0:
			return true
	return false


# where the small buttons beside the vitals end, along the top of the screen
func top_row_end() -> float:
	var end := 0.0
	for b: Dictionary in buttons:
		if String(b.action) in ["pause", "share"] and _shown(b):
			end = maxf(end, float(b.center.x) + float(b.r))
	return end


# how far right something lying across y0..y1 can reach before a button
func clear_to(y0: float, y1: float) -> float:
	var x := get_viewport_rect().size.x
	if not visible:
		return x
	for b: Dictionary in buttons:
		var c: Vector2 = b.center
		if c.x > split_x and _shown(b) and c.y + float(b.r) > y0 and c.y - float(b.r) < y1:
			x = minf(x, c.x - float(b.r))
	return x


# A menu card moved left to stand beside the round buttons, as far as the
# screen has room for it.
func beside(r: Rect2) -> Rect2:
	if not visible:
		return r
	var x := get_viewport_rect().size.x
	for b: Dictionary in buttons:
		if String(b.action) in ["bark", "plant"] and _shown(b):
			x = minf(x, float(b.center.x) - float(b.r))
	r.position.x = clampf(x - 12.0 - r.size.x, minf(8.0, r.position.x), r.position.x)
	return r


# The room across the screen (x from, x to) between the buttons that stand at
# its two sides on an ended walk: R on the left, BARK (and DIG) on the right.
func between(span: Vector2) -> Vector2:
	if not visible:
		return span
	for b: Dictionary in buttons:
		if not _shown(b):
			continue
		if String(b.action) == "restart":
			span.x = maxf(span.x, float(b.center.x) + float(b.r) + 12.0)
		elif String(b.action) in ["bark", "plant"]:
			span.y = minf(span.y, float(b.center.x) - float(b.r) - 12.0)
	return span


# the left edge of the column BARK and DIG stand in
func column_x() -> float:
	var x := get_viewport_rect().size.x
	for b: Dictionary in buttons:
		if String(b.action) == "bark":
			x = float(b.center.x) - float(b.r)
	return x


# the goal list's rect while it is open mid-walk, else an empty one
func _open_list() -> Rect2:
	if not _walking() or main.goals_card == null or not main.goals_card.visible or main.goals_card.size.y < 80.0:
		return Rect2()
	return main.goals_card.get_global_rect()


func _draw() -> void:
	var f := ThemeDB.fallback_font
	var open := _open_list()
	var asked := _asked()
	for b in buttons:
		if not _shown(b):
			continue
		var active: bool = int(b.id) != -1
		# somebody she needs to see is under it: the glass clears
		var see: float = SEE_THROUGH if _over_somebody(b) and not active else 1.0
		# over an open goal list the disc is dark enough to read the label on
		var over: bool = open.size.x > 0.0 and open.grow(float(b.r)).has_point(b.center)
		draw_circle(b.center, float(b.r), Color(0, 0, 0, 0.62 if over else (0.35 if active else 0.22 * see)))
		draw_arc(b.center, float(b.r), 0, TAU, 24, Color(1, 1, 1, 0.55 if active else 0.3 * see), 3.0)
		# the one the lesson is about, among the six
		if not active and String(b.action) in asked:
			var beat := 0.5 + 0.5 * sin(AnimClock.msec() * 0.006)
			draw_arc(b.center, float(b.r) + 5.0 + 3.0 * beat, 0, TAU, 32, Color(Kit.SAFFRON, 0.65 + 0.35 * beat), 5.0, true)
		var label: String = b.label
		if b.action == "pee" and main != null and main.poop_state == 1:
			label = "POOP"
		# as big as fits inside its own ring
		var px := label_px(f, label, float(b.r))
		var lw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(f, Vector2(b.center) + Vector2(-lw * 0.5, float(px) * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, 0.7 * see))
	if stick_id != -1:
		_draw_stick(stick_origin, stick_vec, 1.0)
	elif _stick_resting():
		var rest := _rest()
		var up := 0.0 if stick_known else show_pull(AnimClock.msec() * 0.001)
		_draw_stick(rest.center, Vector2(0.0, -up), SEE_THROUGH if _over_somebody(rest) else 1.0, up)


# The stick, its knob pulled this way. `way` lights the chevrons over it that
# say which way to pull.
func _draw_stick(at: Vector2, pull: Vector2, see: float, way := 0.0) -> void:
	draw_circle(at, STICK_R, Color(0, 0, 0, 0.16 * see))
	draw_arc(at, STICK_R, 0, TAU, 28, Color(1, 1, 1, 0.3 * see), 3.0)
	draw_circle(at + pull * STICK_KNOB_REACH, STICK_KNOB_R, Color(1, 1, 1, 0.32 * see))
	if way <= 0.0:
		return
	for i in 2:
		var tip := at - Vector2(0.0, STICK_R + 22.0 + 16.0 * i)
		draw_polyline(PackedVector2Array([tip + Vector2(-13, 10), tip, tip + Vector2(13, 10)]),
			Color(1, 1, 1, 0.75 * way), 4.0, true)
