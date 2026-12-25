extends CanvasLayer

# The card over the wait for the next walk on a touch screen. Reloading the
# scene holds a phone still for seconds, on the screen she just left, as if
# the tap had not landed. This is drawn first, then the scene is reloaded
# under it, and it goes once the new walk has drawn a few frames.
# MenuFlow.reload puts it up when a walk starts straight after.

const Kit := preload("res://hud/ui_kit.gd")
const FADE_S := 0.25
# frames drawn before the reload, and by the new scene before the card goes
const FRAMES := 3

# one at a time: a second press while it is up asks for nothing
static var up := false

var level := ""
var go := Callable()
var frames := 0
var gone := false
var face: Control


static func show_for(tree: SceneTree, lv: String, then: Callable) -> void:
	if up:
		return
	up = true
	# by path: a script cannot preload itself
	var card: CanvasLayer = load("res://hud/on_the_way.gd").new()
	card.level = lv
	card.go = then
	tree.root.add_child(card)


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	face = Control.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.draw.connect(_draw_face)
	add_child(face)


func _exit_tree() -> void:
	up = false


func _process(delta: float) -> void:
	frames += 1
	if not gone:
		if frames >= FRAMES:
			gone = true
			frames = 0
			go.call()
		return
	if frames > FRAMES:
		face.modulate.a -= minf(delta, 0.05) / FADE_S
		if face.modulate.a <= 0.0:
			queue_free()


# The leash laid across the card under the walk's name, with one loop in it,
# as it falls when it is dropped (a trochoid, flat where it meets the rest).
static func leash_line(w: float, y: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(-20.0, y)])
	for i in 65:
		var a := lerpf(-PI, PI, i / 64.0)
		pts.append(Vector2(w * 0.5 + a * r * 1.5 - sin(a) * r * 2.6, y - (1.0 + cos(a)) * r))
	pts.append(Vector2(w + 20.0, y))
	return pts


func _draw_face() -> void:
	var vs := face.get_viewport_rect().size
	face.draw_rect(Rect2(Vector2.ZERO, vs), Kit.NAVY)
	var mid := vs.y * 0.44
	Kit.heading(face, Vector2(0.0, mid), String(Game.LEVEL_NAMES.get(level, "")), 46, Kit.CREAM, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	face.draw_string(Kit.body(), Vector2(0.0, mid + 30.0), Game.gloss(level), HORIZONTAL_ALIGNMENT_CENTER, vs.x, 17, Kit.INK_SOFT)
	var line := leash_line(vs.x, mid + 108.0, 25.0)
	face.draw_polyline(line, Color("8f3020"), 7.0, true)
	face.draw_polyline(line, Color("c0452f"), 4.0, true)
