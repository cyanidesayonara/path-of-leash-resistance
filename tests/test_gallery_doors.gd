extends SceneTree
# The four galleries' doors: she walks straight in at each (a flowerpot stood
# in El Somni's, under its carpet, for her to snag on); what is
# written over each fits what it is written on; and nobody out in the street
# is heard from inside.

const Detour := "res://systems/detour.gd"
var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


func _keys(on: Array) -> void:
	for a: String in ["move_left", "move_right", "move_up", "move_down"]:
		if a in on:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.quick_start = true
	root.get_node("Sfx").muted = true
	var solids: Script = load("res://systems/solids.gd")
	for lv: String in ["oldtown", "montjuic", "reial", "street"]:
		game.level_id = lv
		seed(7)
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		m._skip_title()
		await physics_frame
		var door: Vector2 = m.detour_door_pos
		# nothing solid stands on the carpet
		var carpet := Rect2(door.x + 16.0, door.y - 18.0, 60.0, 36.0)
		var barred: Array = solids.near(m, door.y).filter(func(r: Rect2) -> bool: return r.intersects(carpet))
		_check(barred.is_empty(), "%s: the way in at the gallery's door is clear (%s)" % [lv, barred])
		m.dog.global_position = door + Vector2(120.0, 0.0)
		m.human.global_position = door + Vector2(160.0, 20.0)
		m.leash.resnap()
		m.cam.position = m.dog.global_position
		_keys(["move_left"])
		for k in range(150):
			await physics_frame
			if m.detour_active:
				break
		_keys([])
		_check(m.detour_active, "%s: she walks straight in at the gallery's door (stopped %.0f from it, at %s)" % [
			lv, m.dog.global_position.distance_to(door), m.dog.global_position.round()])
		# the dare-giver outside, and somebody in the room with her
		m.cam.force_update_scroll()
		await physics_frame
		var pops: Node2D = m._pops_layer()
		pops.speakers.clear()
		pops._held.clear()
		pops.pops.clear()
		pops.add_speaker(m.human, func() -> Dictionary: return {"tip": m.dog.global_position, "text": "Hello!"})
		pops.add_speaker(m.dog, func() -> Dictionary: return {"tip": door + Vector2(60.0, 0.0), "text": "Want a dare?"})
		pops._process(0.02)
		var vis: Rect2 = pops.get_global_transform_with_canvas().affine_inverse() * pops.get_viewport_rect()
		var said: Array = pops._heard(vis).map(func(it: Dictionary) -> String: return it.text)
		_check(said == ["Hello!"], "%s: only who is in the room is heard there (%s)" % [lv, said])
		m.queue_free()
		await process_frame
	var layer: Script = load("res://world/detour_layer.gd")
	var f := ThemeDB.fallback_font
	var words := "EXPOSICIÓ - ENTRADA LLIURE"
	for w: float in [layer.BANNER_W, layer.DRAC_BANNER_W]:
		_check(f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x <= w - 4.0, "the banner is as wide as its words")
	for title: String in ["«EL DRAC»", "«EL COLOM»", "«L'ESTEL»"]:
		_check(f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x <= layer.BOARD.size.x, "%s fits its board" % title)
	print("test_gallery_doors: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
