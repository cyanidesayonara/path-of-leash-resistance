extends SceneTree

# The world pass's cached sections (main._draw_section), the ground's own
# canvas (main._draw_ground, world/ground_layer.gd), and what they lean on:
# a batch with no canvas records its shapes and, in their place, the calls
# only a canvas can make, and a replay makes them again in order; the
# animation clock counts its reads; a cached section replays exactly what a
# live draw of the whole walk makes, and is recorded again only when the
# weather or its own key changes (or, too big to keep whole, once the camera
# has travelled SECTION_BAND); the ground canvas's pages cover the walk and
# are drawn once; a walk whose cross-section reads the clock draws it in the
# world pass.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	create_timer(120.0).timeout.connect(func():
		print("FAIL: test watchdog timeout")
		quit(1)
	)
	call_deferred("_run")


func _load(lvl: String) -> Node2D:
	var game = root.get_node("Game")
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	return m


# the world pass's sections, run outside a draw: everything goes to a
# recording batch
func _furniture(m: Node2D, key: float) -> ShapeBatch:
	var out := ShapeBatch.new()
	m._wc = out
	var y: float = m.cam.position.y
	m._draw_section("furniture", [key], y - 440.0, y + 440.0, m._draw_furniture)
	return out


func _ground(m: Node2D) -> ShapeBatch:
	var out := ShapeBatch.new()
	m._wc = out
	var y: float = m.cam.position.y
	m._draw_ground(m.GATE_Y - 800.0, m.START_Y + 560.0, m.GATE_Y - 40.0, y - 440.0, y + 440.0)
	return out


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true

	# recording
	var rec := ShapeBatch.new()
	rec.circle(Vector2(1, 2), 4.0, Color.RED)
	rec.flush()
	_check(rec._points.size() == ShapeBatch.SEGMENTS * 3, "a recording keeps its shapes through a flush")
	var buf := PackedVector2Array([Vector2(1, 1)])
	rec.draw_arc(Vector2.ZERO, 5.0, 0.0, TAU, 8, Color.RED, 1.0)
	rec.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(4, 0), Vector2(0, 4)]), Color.BLUE, buf)
	buf[0] = Vector2(9, 9)
	rec.rect(Rect2(0, 0, 2, 2), Color.GREEN)
	_check(rec._ops.size() == 2 and rec._ops[0][0] == ShapeBatch.SEGMENTS * 3 and rec._ops[0][1] == "draw_arc", "an arc is recorded in its place among the shapes")
	_check((rec._ops[1][2][2] as PackedVector2Array)[0] == Vector2(1, 1), "a recorded call keeps its arguments as they were, not a refilled buffer")
	var into := ShapeBatch.new()
	rec.append_to(into)
	_check(into._ops.size() == 2 and into._points.size() == rec._points.size(), "a replay into another recording makes the same calls and shapes")
	_check(into._ops[1][0] == ShapeBatch.SEGMENTS * 3, "and keeps the calls in their place")
	var r0 := AnimClock.reads
	AnimClock.msec()
	_check(AnimClock.reads == r0 + 1, "the clock counts a read")
	var batched := ShapeBatch.new()
	batched.arc(Vector2.ZERO, 10.0, 0.0, PI, 6, Color.RED, 2.0)
	batched.ellipse(Vector2(4.0, 5.0), 12.0, 6.0, Color.BLUE)
	_check(batched._ops.is_empty() and batched._points.size() == 5 * 6 + ShapeBatch.SEGMENTS * 3,
		"batched arc and ellipse record triangles without adding canvas ops")

	# a cached section: furniture
	var m := await _load("park")
	var first := _furniture(m, 0.0)
	var sc = m._sections["furniture"]
	_check(not sc.live and sc.rec != null, "park's furniture is cached")
	_check(sc.rec._ops.is_empty(), "park's cached furniture has no batch-breaking ops")
	var live := ShapeBatch.new()
	m._wc = live
	var y: float = sc.cam
	m._draw_furniture(m.freedom_lo - 900.0, m.START_Y + 900.0)
	_check(first._points == live._points and first._colors == live._colors and first._ops.size() == live._ops.size(),
		"the replay is exactly a live draw of the whole walk")
	var kept: ShapeBatch = sc.rec
	m.cam.position.y -= m.SECTION_BAND * 0.5
	_furniture(m, 0.0)
	_check(sc.rec == kept, "a short scroll replays the recording")
	m.cam.position.y -= m.SECTION_BAND
	_furniture(m, 0.0)
	_check(sc.whole and sc.rec == kept, "and so does a long one: the whole walk is recorded")
	sc.whole = false
	m.cam.position.y -= m.SECTION_BAND + 1.0
	_furniture(m, 0.0)
	_check(sc.rec != kept, "a section kept by the band records again past SECTION_BAND")
	kept = sc.rec
	var w: String = game.weather
	game.weather = "snow" if w != "snow" else "clear"
	_furniture(m, 0.0)
	_check(sc.rec != kept, "a change of weather records again")
	game.weather = w
	kept = sc.rec
	_furniture(m, 0.5)
	_check(sc.rec != kept and not sc.live, "a section records again when its own key changes")

	# a cached section: ground_detail
	var gd_out := ShapeBatch.new()
	m._wc = gd_out
	var gdy: float = m.cam.position.y
	m._draw_section("ground_detail", [], gdy - 440.0, gdy + 440.0, m._draw_ground_detail)
	var gd_sc = m._sections.get("ground_detail")
	_check(gd_sc != null and not gd_sc.live and gd_sc.rec != null and gd_sc.rec._ops.is_empty(),
		"ground_detail is cached with no batch-breaking ops")
	var gd_live := ShapeBatch.new()
	m._wc = gd_live
	m._draw_ground_detail(m.freedom_lo - 900.0, m.START_Y + 900.0)
	_check(gd_out._points == gd_live._points and gd_out._colors == gd_live._colors,
		"ground_detail replay matches a live draw of the whole walk")

	# the ground canvas
	var gl: Node2D = m.ground_layer
	var drawn := _ground(m)
	_check(not m._ground_live and gl.on, "park's ground goes on its own canvas")
	_check(drawn._points.is_empty() and drawn._ops.is_empty(), "and the world pass draws nothing for it")
	_check(gl.show_behind_parent and gl.z_index == 0, "the ground canvas sits behind main's, at main's z")
	var pic := ShapeBatch.new()
	m.draw_ground_onto(pic, -3000.0, -1800.0)
	var direct := ShapeBatch.new()
	m._wc = direct
	m._draw_cross_section(m.GATE_Y - 800.0, m.START_Y + 560.0, m.GATE_Y - 40.0, -3000.0, -1800.0)
	_check(pic._points == direct._points and pic._colors == direct._colors, "its picture is the cross-section of its band")
	gl.finish()
	var pages: Array = gl._pages.duplicate()
	var covered := true
	for yy in range(int(m.freedom_lo), int(m.START_Y), 100):
		covered = covered and pages.any(func(p: Node2D) -> bool: return p.top <= float(yy) and p.bot > float(yy))
	_check(covered, "its pages cover the walk from the start to the far fence")
	m.cam.position.y -= m.SECTION_BAND * 3.0
	_ground(m)
	gl.tick()
	_check(gl._pages == pages, "scrolling draws nothing again")
	w = game.weather
	game.weather = "snow" if w != "snow" else "clear"
	gl.tick()
	_check(not gl._pages.is_empty() and gl._pages != pages, "a change of weather does")
	game.weather = w
	m.queue_free()
	await process_frame

	# a walk with water: its ground is kept too, and only what moves is drawn
	# with the world (draw_moving_ground)
	for walk: String in ["llevant", "beach", "besos"]:
		m = await _load(walk)
		var on_main := _ground(m)
		var whole := ShapeBatch.new()
		m._wc = whole
		m._draw_cross_section(m.GATE_Y - 800.0, m.START_Y + 560.0, m.GATE_Y - 40.0, m.view_lo(440.0), m.view_hi(440.0))
		_check(not m._ground_live and m.ground_layer.on, "%s's ground holds still on its own canvas" % walk)
		_check(not on_main._points.is_empty() and on_main._points.size() * 2 < whole._points.size(),
			"%s's world pass draws only its water (%d of %d)" % [walk, on_main._points.size(), whole._points.size()])
		m.queue_free()
		await process_frame

	# what a walk kept of its own places goes when another walk begins (El
	# Parc's trees are 50 MB), and stays for another go at the same one
	m = await _load("besos")
	ShapeBatch.walk_kept("woods")["a row"] = ShapeBatch.new()
	m.queue_free()
	await process_frame
	m = await _load("besos")
	_check(ShapeBatch.walk_kept("woods").has("a row"), "a second go at a walk finds what the first one kept")
	m.queue_free()
	await process_frame
	m = await _load("street")
	_check(not ShapeBatch.walk_kept("woods").has("a row"), "another walk does not carry it along")
	m.queue_free()
	await process_frame

	if failures.is_empty():
		print("test_world_cache: %d checks, OK" % checks)
		quit(0)
	else:
		print("test_world_cache: %d checks, %d FAILURES" % [checks, failures.size()])
		quit(1)
