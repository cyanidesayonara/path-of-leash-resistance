class_name Prompts
extends RefCounted

# Every on-screen button prompt names its button through here, for whichever
# device the player last touched: keyboard, controller or touch screen (#9).
# It used to be chosen by whether a controller was PLUGGED IN, so a pad left
# on the desk put pad names in front of a keyboard player, and phones got
# keyboard keys they do not have.
#
# Prompts name ACTIONS, not keys: key("plant") is SPACE, A or DIG. Text with
# several prompts in it uses tokens: fill("{plant} dig in   {bark} bark").
# A label set with set_text() keeps its template, and refresh() re-fills it
# when the device changes, so one-shot text (the pause menu, "press R to try
# again") follows the player's hands too. main.gd feeds note() every input
# event. A class rather than a node, so tests and panels can call it.

enum { KEYS, PAD, TOUCH }
enum PadStyle { XBOX, PLAYSTATION }

const PS_NAMES := {"LB": "L1", "RB": "R1", "LT": "L2", "RT": "R2", "Start": "Options", "Back": "Share"}

# per action: [keyboard, controller, touch]. The touch names are the labels
# on hud/touch_controls.gd's buttons; an action with no touch button falls
# back to its keyboard name.
const NAMES := {
	"move": ["WASD", "stick", "stick"],
	"move_with": ["WASD", "the left stick", "the stick"],
	"move_up": ["W", "stick", "stick"],
	"move_down": ["S", "stick", "stick"],
	"move_left": ["A", "stick", "stick"],
	"move_right": ["D", "stick", "stick"],
	"plant": ["SPACE", "A", "DIG"],
	"confirm": ["ENTER", "A", "DIG"],
	"bark": ["E", "B", "BARK"],
	"hop": ["V", "X", "HOP"],
	"pee": ["Q", "Y", "PEE"],
	"poop": ["X", "RB", "POOP"],
	"pickup": ["F", "LB", "GRAB"],
	"turbo": ["SHIFT", "RT", "RUN"],
	"restart": ["R", "Start", "R"],
	"share": ["C", "right", "SHARE"],
	# same physical action as share, but the tutorial needs to describe what
	# the context-sensitive touch button does rather than call it SHARE
	"skip": ["C", "right", "SKIP"],
	"pause": ["ESC", "Back", "MENU"],
	"mute_music": ["M", "down", ""],
	"goals": ["TAB", "up", "tap"],
	"left": ["A", "<", "stick"],
	"right": ["D", ">", "stick"],
	"up_down": ["W / S", "stick", "stick"],
	"left_right": ["A / D", "left/right", "stick"],
	"back": ["ESC", "B", "BARK"],
	# the intro's skip hint: any press skips, this is the one it names
	"intro_skip": ["SPACE", "A", "TAP"],
}
# a stick has to be pushed this far to count as picking up the controller,
# so a drifting stick on a pad nobody holds never takes the prompts over
const STICK_WAKE := 0.5

static var device: int = _initial()
static var pad_style: int = _initial_pad_style()
# labels whose text came from set_text: [WeakRef, template, text last set]
static var _bound: Array = []


static var _layout_key_overrides: Dictionary = {}
# Keys are bound by position (physical keycodes), so an AZERTY player's
# "move up" is the key labelled Z. The prompts name the label: the default
# binds by position, and physical -> label as the keyboard says it is laid
# out (the OS on desktop, the browser's layout map or the keys pressed so
# far on the web).
const DEFAULT_KEYS := {
	"move_up": KEY_W, "move_down": KEY_S, "move_left": KEY_A, "move_right": KEY_D,
	"bark": KEY_E, "hop": KEY_V, "pee": KEY_Q, "poop": KEY_X, "pickup": KEY_F,
	"restart": KEY_R, "share": KEY_C, "mute_music": KEY_M,
}
static var _learned: Dictionary = {}
static var _last_keys: Dictionary = {}
static var _last_pads: Dictionary = {}
static var _custom_pad_binds: Dictionary = {}


static func _style_for_name(joy_name: String) -> int:
	var s := joy_name.to_lower()
	for k: String in ["dualsense", "dualshock", "playstation", "sony", "ps3", "ps4", "ps5"]:
		if s.contains(k):
			return PadStyle.PLAYSTATION
	return PadStyle.XBOX


static func _initial() -> int:
	# --prompts=pad, --prompts=ps or --prompts=touch starts on that device, for screenshots
	for a in OS.get_cmdline_user_args():
		if a == "--prompts=pad" or a == "--prompts=ps":
			return PAD
		if a == "--prompts=touch":
			return TOUCH
		if a == "--prompts=keys":
			return KEYS
	if Input.get_connected_joypads().size() > 0:
		return PAD
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return TOUCH
	# an iPad's browser says it is a Mac, and a tablet asking for desktop
	# sites says it is a PC: go by whether the browser's pointer is a finger
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches", true)):
		return TOUCH
	return KEYS


static func _initial_pad_style() -> int:
	for a in OS.get_cmdline_user_args():
		if a == "--prompts=ps":
			return PadStyle.PLAYSTATION
		if a == "--prompts=pad":
			return PadStyle.XBOX
	for id: int in Input.get_connected_joypads():
		if _style_for_name(Input.get_joy_name(id)) == PadStyle.PLAYSTATION:
			return PadStyle.PLAYSTATION
	return PadStyle.XBOX


static func _pad_uses_right_stick() -> bool:
	for act: String in ["move_up", "move_down", "move_left", "move_right"]:
		var b: Variant = _custom_pad_binds.get(act)
		if b is Dictionary:
			var ax := int((b as Dictionary).get("axis", -1))
			if ax == JOY_AXIS_RIGHT_X or ax == JOY_AXIS_RIGHT_Y:
				return true
	return false


static func key(action: String) -> String:
	if device == KEYS and _layout_key_overrides.has(action):
		return String(_layout_key_overrides[action])
	if device == PAD:
		if _custom_pad_binds.has(action):
			return pad_bind_label(_custom_pad_binds[action])
		if action == "skip" and _custom_pad_binds.has("share"):
			return pad_bind_label(_custom_pad_binds["share"])
		if action == "back" and _custom_pad_binds.has("bark"):
			return pad_bind_label(_custom_pad_binds["bark"])
		if (action == "move" or action == "move_with") and _pad_uses_right_stick():
			return _word("the right stick") if action == "move_with" else "right stick"
		if (action == "left" or action == "right") and _custom_pad_binds.has("move_" + action):
			return pad_bind_label(_custom_pad_binds["move_" + action])
		if (action == "up_down" or action == "left_right") and _pad_uses_right_stick():
			return "R stick"
	var names: Array = NAMES.get(action, [action, action, ""])
	var n := String(names[device])
	if device == PAD and pad_style == PadStyle.PLAYSTATION and PS_NAMES.has(n):
		return String(PS_NAMES[n])
	return _word(n if n != "" else String(names[KEYS]))


# The names that are words in a sentence, not letters on a button, in the
# game's language ("con the stick").
const WORDS := {
	"the stick": "ctl_name_the_stick", "the left stick": "ctl_name_the_left_stick", "the right stick": "ctl_name_the_right_stick",
	"left/right": "ctl_name_left_right", "tap": "ctl_name_tap",
	"up": "ctl_name_up", "down": "ctl_name_down", "left": "ctl_name_left", "right": "ctl_name_right",
}


static func _word(n: String) -> String:
	return I18n.t(String(WORDS[n])) if WORDS.has(n) else n


static func pad() -> bool:
	return device == PAD


# "{plant} dig in" -> "SPACE dig in" on a keyboard
static func fill(template: String) -> String:
	var out := template
	for action: String in NAMES.keys():
		var token := "{%s}" % action
		if out.contains(token):
			var k := key(action)
			# a touch button is called what it does: "{plant} DIG IN" is
			# "DIG IN" there, not "DIG DIG IN"
			if k != "":
				out = out.replace("%s %s " % [token, k], "%s " % token)
			out = out.replace(token, k)
	return out


static func set_text(label: Object, template: String) -> void:
	var text := fill(template)
	label.text = text
	for entry: Array in _bound:
		if (entry[0] as WeakRef).get_ref() == label:
			entry[1] = template
			entry[2] = text
			return
	_bound.append([weakref(label), template, text])


# Re-fill every label set_text wrote, unless something else has written to it
# since: a label now showing other text keeps it.
static func refresh() -> void:
	var keep: Array = []
	for entry: Array in _bound:
		var label: Object = (entry[0] as WeakRef).get_ref()
		if label == null:
			continue
		if String(label.text) == String(entry[2]):
			entry[2] = fill(String(entry[1]))
			label.text = entry[2]
		keep.append(entry)
	_bound = keep


# Which device an input event came from. Returns true when that changes the
# device. Mouse events are ignored: touch screens also emit emulated mouse
# clicks, and nothing in the game is played with a mouse.
static func note(event: InputEvent) -> bool:
	var was := device
	var was_style := pad_style
	if event is InputEventKey and event.pressed:
		device = KEYS
		learn_key(event as InputEventKey)
	elif event is InputEventJoypadButton and event.pressed:
		device = PAD
		var jname := Input.get_joy_name(event.device)
		if jname != "":
			pad_style = _style_for_name(jname)
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_WAKE:
		device = PAD
		var jname := Input.get_joy_name(event.device)
		if jname != "":
			pad_style = _style_for_name(jname)
	elif event is InputEventScreenTouch and event.pressed:
		device = TOUCH
	return device != was or pad_style != was_style


static func _printable(code: int) -> bool:
	return (code >= KEY_A and code <= KEY_Z) or (code >= KEY_0 and code <= KEY_9)


# the label on the key at this position on the player's keyboard
static func layout_code(code: int) -> int:
	if not _printable(code):
		return code
	if _learned.has(code):
		return int(_learned[code])
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return code
	var lab := int(DisplayServer.keyboard_get_label_from_physical(code as Key))
	return lab if _printable(lab) else code


# What a pressed key says about the layout. True when it taught a new label.
static func learn_key(event: InputEventKey) -> bool:
	var phys := int(event.physical_keycode)
	var lab := int(event.key_label)
	if not _printable(phys) or not _printable(lab) or int(_learned.get(phys, phys)) == lab:
		return false
	_learned[phys] = lab
	update_binds(_last_keys, _last_pads)
	return true


# The browser's layout map (Chromium): KeyQ -> "a" on AZERTY. Fills the
# labels before any key is pressed; other browsers learn from presses.
static var _layout_cb: JavaScriptObject = null


static func read_web_layout() -> void:
	if not OS.has_feature("web"):
		return
	_layout_cb = JavaScriptBridge.create_callback(_on_web_layout)
	JavaScriptBridge.get_interface("window").polrLayout = _layout_cb
	# "AQ" pairs: the physical letter, then its label (single letters only)
	JavaScriptBridge.eval("""(function () {
		if (!navigator.keyboard || !navigator.keyboard.getLayoutMap) return;
		navigator.keyboard.getLayoutMap().then(function (m) {
			var out = '';
			m.forEach(function (v, k) {
				if (k.length == 4 && k.indexOf('Key') == 0 && v.length == 1) out += k.charAt(3) + v;
			});
			window.polrLayout(out);
		}).catch(function () {});
	})();""", true)


static func _on_web_layout(args: Array) -> void:
	if args.is_empty():
		return
	learn_layout(String(args[0]))


# pairs of physical letter and label ("QAAQ..." on AZERTY); true if any changed
static func learn_layout(pairs: String) -> bool:
	var changed := false
	for i in range(0, pairs.length() - 1, 2):
		var phys := pairs.substr(i, 1).to_upper().unicode_at(0)
		var lab := pairs.substr(i + 1, 1).to_upper().unicode_at(0)
		if _printable(phys) and _printable(lab) and int(_learned.get(phys, phys)) != lab:
			_learned[phys] = lab
			changed = true
	if changed:
		update_binds(_last_keys, _last_pads)
	return changed


static func key_label(code: int) -> String:
	match code:
		KEY_ESCAPE: return "ESC"
		KEY_SPACE: return "SPACE"
		KEY_SHIFT: return "SHIFT"
		KEY_CTRL: return "CTRL"
		KEY_ALT: return "ALT"
		KEY_TAB: return "TAB"
		KEY_ENTER: return "ENTER"
		KEY_BACKSPACE: return "BKSP"
		KEY_DELETE: return "DEL"
		KEY_INSERT: return "INS"
		KEY_HOME: return "HOME"
		KEY_END: return "END"
		KEY_PAGEUP: return "PGUP"
		KEY_PAGEDOWN: return "PGDN"
		KEY_UP: return "UP"
		KEY_DOWN: return "DOWN"
		KEY_LEFT: return "LEFT"
		KEY_RIGHT: return "RIGHT"
		KEY_SEMICOLON: return ";"
		KEY_APOSTROPHE: return "'"
		KEY_COMMA: return ","
		KEY_PERIOD: return "."
		KEY_SLASH: return "/"
		KEY_BACKSLASH: return "\\"
		KEY_BRACKETLEFT: return "["
		KEY_BRACKETRIGHT: return "]"
	var s := OS.get_keycode_string(layout_code(code) as Key).to_upper()
	return s if s != "" else "?"


static func pad_label(btn: int) -> String:
	var ps := pad_style == PadStyle.PLAYSTATION
	match btn:
		JOY_BUTTON_A: return "A"
		JOY_BUTTON_B: return "B"
		JOY_BUTTON_X: return "X"
		JOY_BUTTON_Y: return "Y"
		JOY_BUTTON_LEFT_SHOULDER: return "L1" if ps else "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "R1" if ps else "RB"
		JOY_BUTTON_LEFT_STICK: return "L3"
		JOY_BUTTON_RIGHT_STICK: return "R3"
		JOY_BUTTON_DPAD_UP: return _word("up")
		JOY_BUTTON_DPAD_DOWN: return _word("down")
		JOY_BUTTON_DPAD_LEFT: return _word("left")
		JOY_BUTTON_DPAD_RIGHT: return _word("right")
		JOY_BUTTON_START: return "Options" if ps else "Start"
		JOY_BUTTON_BACK: return "Share" if ps else "Back"
	return "B%d" % btn


static func pad_axis_label(axis: int, axis_sign: int = 1) -> String:
	var ps := pad_style == PadStyle.PLAYSTATION
	match axis:
		JOY_AXIS_TRIGGER_LEFT: return "L2" if ps else "LT"
		JOY_AXIS_TRIGGER_RIGHT: return "R2" if ps else "RT"
		JOY_AXIS_LEFT_X: return "L stick <" if axis_sign < 0 else "L stick >"
		JOY_AXIS_LEFT_Y: return "L stick ^" if axis_sign < 0 else "L stick v"
		JOY_AXIS_RIGHT_X: return "R stick <" if axis_sign < 0 else "R stick >"
		JOY_AXIS_RIGHT_Y: return "R stick ^" if axis_sign < 0 else "R stick v"
	return "AX%d" % axis


static func pad_bind_label(bind: Variant) -> String:
	if bind is Dictionary and (bind as Dictionary).has("axis"):
		var d := bind as Dictionary
		return pad_axis_label(int(d["axis"]), int(d.get("sign", 1)))
	return pad_label(int(bind))


static func update_binds(custom_keys_in: Dictionary = {}, custom_pads: Dictionary = {}) -> void:
	_last_keys = custom_keys_in.duplicate()
	_last_pads = custom_pads.duplicate(true)
	# the default binds whose key is labelled otherwise on this layout are
	# named as if bound there
	var custom_keys := custom_keys_in.duplicate()
	for act: String in DEFAULT_KEYS.keys():
		if not custom_keys.has(act) and key_label(int(DEFAULT_KEYS[act])) != String(NAMES[act][KEYS]):
			custom_keys[act] = DEFAULT_KEYS[act]
	_layout_key_overrides.clear()
	_custom_pad_binds = custom_pads.duplicate(true)
	for act: String in custom_keys.keys():
		_layout_key_overrides[act] = key_label(int(custom_keys[act]))
	if custom_keys.has("move_left"):
		_layout_key_overrides["left"] = _layout_key_overrides["move_left"]
	if custom_keys.has("move_right"):
		_layout_key_overrides["right"] = _layout_key_overrides["move_right"]
	if custom_keys.has("move_up") or custom_keys.has("move_down"):
		var mu := String(_layout_key_overrides.get("move_up", NAMES["move_up"][KEYS]))
		var md := String(_layout_key_overrides.get("move_down", NAMES["move_down"][KEYS]))
		_layout_key_overrides["up_down"] = "%s / %s" % [mu, md]
	if custom_keys.has("move_left") or custom_keys.has("move_right"):
		var ml := String(_layout_key_overrides.get("move_left", NAMES["move_left"][KEYS]))
		var mr := String(_layout_key_overrides.get("move_right", NAMES["move_right"][KEYS]))
		_layout_key_overrides["left_right"] = "%s / %s" % [ml, mr]
	if custom_keys.has("move_up") or custom_keys.has("move_down") \
			or custom_keys.has("move_left") or custom_keys.has("move_right"):
		var mu := String(_layout_key_overrides.get("move_up", NAMES["move_up"][KEYS]))
		var ml := String(_layout_key_overrides.get("move_left", NAMES["move_left"][KEYS]))
		var md := String(_layout_key_overrides.get("move_down", NAMES["move_down"][KEYS]))
		var mr := String(_layout_key_overrides.get("move_right", NAMES["move_right"][KEYS]))
		var mv := "%s/%s/%s/%s" % [mu, ml, md, mr] \
			if (mu.length() > 1 or ml.length() > 1 or md.length() > 1 or mr.length() > 1) \
			else "%s%s%s%s" % [mu, ml, md, mr]
		_layout_key_overrides["move"] = mv
		_layout_key_overrides["move_with"] = mv
	if custom_keys.has("share"):
		_layout_key_overrides["skip"] = _layout_key_overrides["share"]
	if custom_keys.has("pause"):
		_layout_key_overrides["back"] = _layout_key_overrides["pause"]
	refresh()


static func bound_key_label(action: String, custom_keys: Dictionary = {}) -> String:
	if custom_keys.has(action):
		return key_label(int(custom_keys[action]))
	if InputMap.has_action(action):
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var kev := ev as InputEventKey
				var code := kev.physical_keycode if kev.physical_keycode != 0 else kev.keycode
				if code != 0:
					return key_label(code)
	if _layout_key_overrides.has(action):
		return String(_layout_key_overrides[action])
	var names: Array = NAMES.get(action, [action.to_upper(), "", ""])
	return String(names[KEYS])


static func bound_pad_label(action: String, custom_pads: Dictionary = {}) -> String:
	if custom_pads.has(action):
		return pad_bind_label(custom_pads[action])
	if InputMap.has_action(action):
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton:
				return pad_label((ev as InputEventJoypadButton).button_index)
		for ev: InputEvent in InputMap.action_get_events(action):
			if ev is InputEventJoypadMotion:
				var mev := ev as InputEventJoypadMotion
				var ax := int(mev.axis)
				if ax == JOY_AXIS_TRIGGER_LEFT or ax == JOY_AXIS_TRIGGER_RIGHT:
					return pad_axis_label(ax, 1)
				if action.begins_with("move_"):
					return "R stick" if (ax == JOY_AXIS_RIGHT_X or ax == JOY_AXIS_RIGHT_Y) else "L stick"
				return pad_axis_label(ax, 1 if mev.axis_value >= 0.0 else -1)
	var names: Array = NAMES.get(action, ["", "stick", ""])
	var p := String(names[PAD])
	if pad_style == PadStyle.PLAYSTATION and PS_NAMES.has(p):
		return String(PS_NAMES[p])
	return p if p != "" else "-"
