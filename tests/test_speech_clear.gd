extends SceneTree
# Speech keeps clear of what comes and goes over the middle of the screen (a
# dare's card, the word she is spelling), and the banner makes room for the goal
# list when that opens by itself.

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
	var pops: Script = load("res://world/pops_layer.gd")
	var vis := Rect2(0.0, 0.0, 1280.0, 720.0)
	var card := Rect2(440.0, 68.0, 400.0, 72.0)
	var strip := Rect2(514.0, 180.0, 252.0, 44.0)
	var goals := Rect2(856.0, 8.0, 416.0, 216.0)
	var all: Array[Rect2] = [card, strip, goals]
	# her human all over the top of the screen: under the card, under the tiles,
	# between them, and by the open goal list
	for tip: Vector2 in [Vector2(620.0, 150.0), Vector2(500.0, 160.0), Vector2(800.0, 170.0), Vector2(640.0, 250.0),
			Vector2(560.0, 340.0), Vector2(700.0, 300.0)]:
		var sz := Vector2(130.0, 34.0)
		var box := Rect2(tip.x - sz.x * 0.5, tip.y - 12.0 - sz.y, sz.x, sz.y)
		if all.any(func(o: Rect2) -> bool: return o.grow(4.0).intersects(box)):
			box = pops._clear_of_overlays(box, tip, all, vis)
		_check(not all.any(func(o: Rect2) -> bool: return o.intersects(box)), "somebody speaking at %s can be read (%s)" % [tip, box])
		_check(vis.encloses(box), "and on the screen (%s)" % box)
		_check(Vector2(box.get_center().x, box.end.y).distance_to(tip) < pops.STRAY, "and near them (%s)" % box)

	var game: Node = root.get_node("Game")
	game.persist = false
	game.quick_start = true
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	await physics_frame
	_check(m.word_strip.strip_rect().size.x == 0.0, "no letters up, nothing to keep clear of")
	m.word_strip.collect(0, m.dog.global_position)
	_check(m.word_strip.strip_rect().size.x > 200.0, "the word she is spelling says where it is")
	_check(m._pops_layer()._overlays().size() >= 1, "and speech is told")

	# the goal list opens under a banner that has not changed
	m.set_physics_process(false)
	var feed: Control = m.feed
	feed.set_process(false)
	feed.toasts.clear()
	feed.lines.clear()
	feed.queued = {}
	feed._process(0.01)
	feed._process(0.01)
	var drawn := [0]
	feed.draw.connect(func() -> void: drawn[0] += 1)
	await process_frame
	await process_frame
	drawn[0] = 0
	m.goals_card.set_process(false)
	m.goals_card.position.x -= 200.0
	feed._process(0.0)
	await process_frame
	await process_frame
	_check(drawn[0] > 0, "the banner is drawn again when the goal list opens or shuts")
	print("test_speech_clear: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
