extends SceneTree

# A passing line's bubble goes with whoever said it (main._speaker_at,
# PopsLayer.follow): a rider's call moves with the rider, goes when the rider
# does, and a line from a fixed place stays where it was put.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	for k in range(3):
		await process_frame
	m.set_process(false)
	m.set_physics_process(false)
	m._pops_layer()
	var pops: Node2D = m.pops
	pops.set_process(false)

	var b := Node2D.new()
	b.set_script(load("res://entities/bike.gd"))
	m.add_child(b)
	b.set_physics_process(false)
	b.setup(m, m.dog, m.human, Vector2.UP * 200.0, "bike")
	b.global_position = m.human.global_position + Vector2(137.0, 40.0)
	b.style = "roller"
	b.rang = false
	b.remove_meta("rang")
	pops.pops.clear()
	b._ring()
	_check(pops.pops.size() == 1, "the rider calls out")
	var p: Dictionary = pops.pops[0]
	var before: Vector2 = p.pos
	b.global_position += Vector2(0.0, -150.0)
	pops._process(0.1)
	_check(((p.pos as Vector2) - before).distance_to(Vector2(0.0, -150.0)) < 0.5, "and the bubble goes with them")
	b.free()
	pops._process(0.1)
	_check(pops.pops.is_empty(), "and goes when they do")

	m.float_text(Vector2(611.5, m.human.global_position.y - 300.0), "Hello", Color.WHITE, m.POP_SAY)
	_check(pops.pops.size() == 1 and not pops.pops[0].has("by"), "a line from a fixed place belongs to nobody who moves")

	print("test_bubble_follows: %d checks, %s" % [checks, "OK" if failures.is_empty() else "%d FAILED" % failures.size()])
	quit(1 if not failures.is_empty() else 0)
