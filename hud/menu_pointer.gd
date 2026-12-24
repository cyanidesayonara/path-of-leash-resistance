extends RefCounted

# The mouse in the menus. A screen that draws something you can pick says so
# with add() while it draws (begin() first, once a draw); menu_screen.gd
# hands every mouse event here. Hovering picks, a left click picks and
# confirms, a right click is BACK, the wheel steps the cursor, and a click on
# a key cap in the prompt bar presses that cap's action. Everything a click
# does goes through the same input actions and flow functions the keys use,
# so a locked walk still shakes and a question still asks.
#
# A finger has the stick and the round buttons (hud/touch_controls.gd), and the
# mouse events a touch screen emulates are ignored so a tap on DIG cannot also
# click whatever menu row lies under it. What a finger can press here is the
# prompt bar's caps (tap_cap): the bar offers things no round button does.

const Flow := preload("res://hud/menu_flow.gd")

# owner instance id -> the screen it draws. The owner keeps its own list of
# [Rect2, hover, click] in a meta, so no Callable lives in a static: the
# handlers are lambdas bound to the owner, and a static holding them is freed
# again after the owner at shutdown, which aborts the engine on exit.
const META := &"menu_pointer_hits"
static var _hits := {}
# [action, the process frame to let go of it on]
static var _held: Array = []
static var _pointing := false


static func begin(owner: CanvasItem, screen: String) -> void:
	_hits[owner.get_instance_id()] = screen
	owner.set_meta(META, [])


# Owners call this as they leave the tree.
static func forget(owner: CanvasItem) -> void:
	_hits.erase(owner.get_instance_id())
	if owner.has_meta(META):
		owner.remove_meta(META)
	if _hits.is_empty():
		_held.clear()


# r is in the owner's local drawing coordinates, under the extra transform xf
# when the owner draws scaled (the wardrobe). hover() takes nothing; click()
# takes the click's position in the same viewport coordinates as the rects.
static func add(owner: CanvasItem, r: Rect2, hover: Callable, click: Callable,
		xf := Transform2D.IDENTITY) -> void:
	if not _hits.has(owner.get_instance_id()) or not owner.has_meta(META):
		return
	(owner.get_meta(META) as Array).append([(owner.get_global_transform_with_canvas() * xf) * r, hover, click])


# A rect in viewport coordinates, as add() stores it: for a click handler
# that needs to know where in a row the click fell.
static func to_view(owner: CanvasItem, r: Rect2, xf := Transform2D.IDENTITY) -> Rect2:
	return (owner.get_global_transform_with_canvas() * xf) * r


# The prompt bar's key caps (hud/ui_kit.gd prompt_bar fills `caps` with
# [Rect2, action]) as clickable hits.
static func add_caps(owner: CanvasItem, caps: Array) -> void:
	for c: Array in caps:
		var act := String(c[1])
		if _cap_action(act) == "":
			continue
		add(owner, c[0], Callable(), func(_p: Vector2) -> void: press_cap(act))
		(owner.get_meta(META) as Array)[-1].append_array([true, act])


static func _cap_action(act: String) -> String:
	match act:
		"back":
			return "back"
		"confirm":
			return "ui_accept"
		"up_down":
			return "move_down"
		"left_right":
			return "move_right"
		"move":
			return ""
	return act if InputMap.has_action(act) else ""


static func press_cap(act: String) -> void:
	var a := _cap_action(act)
	if a == "back":
		Flow.back_requested = true
	elif a != "":
		press(a)


# Press an action as a key would, and let go of it two frames later: the
# menus read is_action_just_pressed in the frame it lands in.
static func press(act: String) -> void:
	if not InputMap.has_action(act):
		return
	Input.action_press(act)
	_held.append([act, Engine.get_process_frames() + 2])


static func confirm() -> void:
	press("ui_accept")


# Called every frame by menu_screen.gd.
static func tick() -> void:
	if _held.is_empty():
		return
	var now := Engine.get_process_frames()
	var keep: Array = []
	for h: Array in _held:
		if now >= int(h[1]):
			Input.action_release(String(h[0]))
		else:
			keep.append(h)
	_held = keep


# Every live owner's screen and hit list: [{"screen", "list"}].
static func entries() -> Array:
	var out: Array = []
	for id: int in _hits:
		var o := instance_from_id(id) as CanvasItem
		if o == null or not o.has_meta(META):
			continue
		out.append({"screen": String(_hits[id]), "list": o.get_meta(META), "visible": o.is_visible_in_tree()})
	return out


static func _hit_at(screen: String, p: Vector2) -> Array:
	var found: Array = []
	for e: Dictionary in entries():
		if String(e.screen) != screen or not bool(e.visible):
			continue
		# later adds are drawn over earlier ones: the last one under the
		# pointer is the one it is on
		for h: Array in e.list:
			if (h[0] as Rect2).has_point(p):
				found = h
	return found


# A finger on the prompt bar. A cap is smaller than a thumb, so near is on.
const CAP_SLOP := 10.0


static func tap_cap(screen: String, p: Vector2) -> bool:
	for e: Dictionary in entries():
		if String(e.screen) != screen or not bool(e.visible):
			continue
		for h: Array in e.list:
			if h.size() > 3 and (h[0] as Rect2).grow_individual(4.0, CAP_SLOP, 4.0, CAP_SLOP).has_point(p):
				(h[2] as Callable).call(p)
				return true
	return false


static func set_pointing(on: bool) -> void:
	if on == _pointing:
		return
	_pointing = on
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if on else Input.CURSOR_ARROW)


# One mouse event on a menu screen. Returns true when it did something.
static func handle(m: Node2D, ev: InputEvent, screen: String) -> bool:
	if not (ev is InputEventMouse) or ev.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if screen == "walking" or screen == "":
		set_pointing(false)
		return false
	var p: Vector2 = (ev as InputEventMouse).position
	if ev is InputEventMouseMotion:
		var h := _hit_at(screen, p)
		set_pointing(not h.is_empty())
		if not h.is_empty() and (h[1] as Callable).is_valid():
			(h[1] as Callable).call()
			return true
		return false
	var mb := ev as InputEventMouseButton
	if mb == null or not mb.pressed:
		return false
	match mb.button_index:
		MOUSE_BUTTON_RIGHT:
			Flow.back_requested = true
			return true
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			var down := mb.button_index == MOUSE_BUTTON_WHEEL_DOWN
			if screen == "credits":
				m.credits_scroll = maxf(0.0, float(m.credits_scroll) + (60.0 if down else -60.0))
				return true
			# the walk select's up/down is a chapter and a reload: not on a wheel
			if screen in ["title", "details", "shop", "settings", "controls", "confirm"]:
				press("move_down" if down else "move_up")
				return true
			return false
		MOUSE_BUTTON_LEFT:
			var h := _hit_at(screen, p)
			if h.is_empty():
				return false
			if (h[1] as Callable).is_valid():
				(h[1] as Callable).call()
			if (h[2] as Callable).is_valid():
				(h[2] as Callable).call(p)
			return true
	return false
