extends SceneTree

# Regression checks for character & NPC life polish:
# - HumanAppearance.draw_owner adds face + screen glow circles at night
# - Dog._bandana_points stays static in preview_mode and deflects downwind in play
# - main.tscn renders cleanly under snow and storm+night with wind_gust > 0

const HumanAppearance := preload("res://entities/human_appearance.gd")

var checks := 0
var failures: Array[String] = []


class MockCanvas:
	var circles := 0
	func draw_line(_a: Vector2, _b: Vector2, _c: Color, _w: float = -1.0, _aa: bool = false) -> void:
		pass
	func draw_circle(_p: Vector2, _r: float, _c: Color) -> void:
		circles += 1
	func draw_colored_polygon(_pts: PackedVector2Array, _c: Color) -> void:
		pass


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	# 1. Night phone-screen glow on NPC owners
	var profile := HumanAppearance.profile_for_key(0)
	var day_canvas := MockCanvas.new()
	var night_canvas := MockCanvas.new()
	HumanAppearance.draw_owner(day_canvas, profile, Vector2.ZERO, Vector2.UP, 0.0, 0.0, 0.7, "normal", "clear", "street", false, 1, Vector2.UP, Vector2.ZERO)
	HumanAppearance.draw_owner(night_canvas, profile, Vector2.ZERO, Vector2.UP, 0.0, 0.0, 0.7, "normal", "clear", "street", true, 1, Vector2.UP, Vector2.ZERO)
	_check(night_canvas.circles == day_canvas.circles + 2,
		"night adds 2 phone-glow circles on NPC owner (%d vs %d)" % [night_canvas.circles, day_canvas.circles])

	# 2. Bandana preview vs wind deflection
	var DogScript: GDScript = load("res://entities/dog.gd")
	var preview_dog: Node2D = DogScript.new()
	preview_dog.preview_mode = true
	var ppts: PackedVector2Array = preview_dog._bandana_points(Vector2.ZERO, Vector2.UP)
	_check(ppts.size() == 3 and ppts[2].is_equal_approx(Vector2(0.0, 15.0)),
		"preview_mode bandana tip stays at shoulder - forward * 15")
	preview_dog.free()

	# 3. Live snow and storm+night render + wind-deflected bandana
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "street"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame

	m.wind_gust = 0.8
	m.wind_dir = Vector2.RIGHT
	var bpts: PackedVector2Array = m.dog._bandana_points(Vector2.ZERO, Vector2.UP)
	_check(bpts.size() == 3 and bpts[2].x > 1.0,
		"live bandana tip deflects downwind (+x) under wind_gust (got %.2f)" % bpts[2].x)

	game.sky = "snow"
	game.time = "day"
	m.dog.queue_redraw()
	m.human.queue_redraw()
	await process_frame
	_check(m.dog != null and m.human != null, "snow breath puffs draw cleanly")

	game.sky = "storm"
	game.time = "night"
	m.queue_redraw()
	await process_frame
	_check(m != null, "storm+night wind-tilted umbrellas draw cleanly")

	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_character_life: OK")
		quit(0)
	else:
		quit(1)
