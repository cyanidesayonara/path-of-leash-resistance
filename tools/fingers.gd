extends RefCounted

# Plays with fingers: turns the actions a bot wants held into touches on the
# touch screen's own stick and round buttons (hud/touch_controls.gd), one thumb
# on the stick and one finger to a button. A button it wants that is not on the
# screen is counted in `missing`: a phone player would have nothing to press.
# Used by tools/walk_bot.gd and tools/tutorial_play.gd with --touch.

const STICK := 0
const PULL := 90.0

var missing := {}
var _stick_down := false
var _down := {}          # action -> [finger, where]


static func wanted() -> bool:
	return "--touch" in OS.get_cmdline_user_args()


func _finger(ui: Control, index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	ui._input(e)


# where the button for an action is, or INF. The urge turns PEE into POOP
static func button(ui: Control, action: String) -> Vector2:
	var urge: bool = ui.main != null and int(ui.main.poop_state) == 1
	var want := "pee" if action == "poop" and urge else action
	for b: Dictionary in ui.buttons:
		if String(b.action) == want and ui._shown(b):
			return b.center
	return Vector2.INF


func press(ui: Control, acts: Array) -> void:
	ui.visible = true
	var pull := Vector2.ZERO
	for a: String in acts:
		match a:
			"move_left": pull.x -= 1.0
			"move_right": pull.x += 1.0
			"move_up": pull.y -= 1.0
			"move_down": pull.y += 1.0
	var vs: Vector2 = ui.get_viewport_rect().size
	var thumb := Vector2(vs.x * 0.18, vs.y * 0.68)
	if _stick_down != (pull != Vector2.ZERO):
		_stick_down = pull != Vector2.ZERO
		_finger(ui, STICK, thumb, _stick_down)
	if _stick_down:
		var d := InputEventScreenDrag.new()
		d.index = STICK
		d.position = thumb + pull.normalized() * PULL
		ui._input(d)
	for a: String in _down.keys():
		if not acts.has(a):
			_finger(ui, int(_down[a][0]), _down[a][1], false)
			_down.erase(a)
	for a: String in acts:
		if a.begins_with("move_") or _down.has(a):
			continue
		var at := button(ui, a)
		if at == Vector2.INF:
			missing[a] = int(missing.get(a, 0)) + 1
			continue
		_down[a] = [1 + absi(hash(a)) % 1000, at]
		_finger(ui, int(_down[a][0]), at, true)


# the next walk is another scene, and its screen has no fingers on it yet
func lift() -> void:
	missing = {}
	_stick_down = false
	_down = {}
