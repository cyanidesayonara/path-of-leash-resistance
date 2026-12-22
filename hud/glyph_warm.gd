extends Node2D

# Every letter a walk is likely to show, drawn once where nobody sees it.
#
# The first time a letter is drawn at a size it is rasterised and the font's
# whole texture is sent to the GPU again, once for each new letter. A shout
# in letters the walk had not used yet did that thirty or sixty times in one
# frame, a stumble in the browser each time something funny happened. So the
# letters of the styles below go in a few a frame while the walk comes up.
# Drawn, not asked for through the font: only a draw knows the size letters
# really have on this screen. Again after the window changes that size.

const Kit := preload("res://hud/ui_kit.gd")
const Feed := preload("res://hud/event_feed.gd")
const Pops := preload("res://world/pops_layer.gd")
const Bubble := preload("res://world/speech_bubble.gd")

const PER_FRAME := 12
const CAPS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?.,'+-:/()"
const LOWER := "abcdefghijklmnopqrstuvwxyz"
const ACCENTS := "ÀÈÉÍÏÒÓÚÜÇÑ·àèéíïòóúüçñ¡¿"

# the screen scale the letters were last drawn for; a walk begun again finds
# them still there
static var _warm_for := 0.0

var _doing := 0.0
var _queue: Array = []        # [font, px, outline, text]


# A tree she walks under fades as one sheet (world/canopylayer.gd's
# CanvasGroup), and a group is drawn by a shader of its own, compiled the
# first time one shows: a freeze of a tenth of a second and more under the
# walk's first tree. One faint pixel in a group, for a few frames, has it
# ready.
class Dot extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(2, 2, 1, 1), Color(0.08, 0.13, 0.24, 0.03))


static func styles() -> Array:
	var all := CAPS + LOWER + ACCENTS
	return [
		[Kit.body(), Bubble.PX, 0, all],
		[Kit.body(), 15, 0, all],
		[Kit.display(), Feed.SIZE_SAY, Feed.OUTLINE_SAY, CAPS],
		[Kit.display(), Feed.SIZE_SAY, 0, CAPS],
		[Kit.display(), Pops.SFX_PX, 7, CAPS + LOWER],
		[Kit.display(), Pops.SFX_PX, 0, CAPS + LOWER],
		[Kit.body(), Pops.SCORE_PX, 5, CAPS + LOWER],
		[Kit.display(), Pops.SCORE_PX, 0, CAPS + LOWER],
		# the combo line, and a landmark's name as she comes to it
		[Kit.display(), 26, 8, CAPS],
		[Kit.display(), 26, 0, CAPS],
		[Kit.display(), 18, 6, CAPS + ACCENTS],
		[Kit.display(), 18, 0, CAPS + ACCENTS],
		[Kit.display(), Feed.BANNER_PX, 0, CAPS],
		[Kit.display(), Feed.TAKE_PX, 0, CAPS],
		[Kit.body(), 16, 0, CAPS + LOWER],
		[Kit.body(), 11, 0, CAPS + LOWER],
		[Kit.body(), 12, 0, CAPS + LOWER],
	]


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	var group := CanvasGroup.new()
	group.add_child(Dot.new())
	add_child(group)
	get_tree().create_timer(0.5).timeout.connect(group.queue_free)


func _process(_delta: float) -> void:
	var scale_now := get_viewport().get_oversampling()
	if scale_now != _warm_for and scale_now != _doing:
		_doing = scale_now
		_queue.clear()
		for s: Array in styles():
			var text: String = s[3]
			for i in range(0, text.length(), PER_FRAME):
				_queue.append([s[0], s[1], s[2], text.substr(i, PER_FRAME)])
		queue_redraw()
	elif not _queue.is_empty():
		queue_redraw()
		if _queue.size() == 1:
			_warm_for = _doing


func _draw() -> void:
	if _queue.is_empty():
		return
	var q: Array = _queue.pop_front()
	var f: Font = q[0]
	var clear := Color(1, 1, 1, 0)
	if int(q[2]) > 0:
		f.draw_string_outline(get_canvas_item(), Vector2.ZERO, q[3], HORIZONTAL_ALIGNMENT_LEFT, -1, q[1], q[2], clear)
	else:
		f.draw_string(get_canvas_item(), Vector2.ZERO, q[3], HORIZONTAL_ALIGNMENT_LEFT, -1, q[1], clear)
