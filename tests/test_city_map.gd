extends SceneTree

# City-map walk select (systems/city_map.gd, hud/menu_flow.gd, hud/menu_screen.gd):
# - Every walk in Game.CAROUSEL has a unique normalized coordinate in [0.05..0.95] x [0.08..0.92]
# - Directional navigation moves cleanly in all 4 cardinal directions
# - Opening and closing the city map switches MenuFlow.screen cleanly and dims the title
# - Prompts on "city_map" use valid Prompts.NAMES actions and show "back" once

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
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true

	var CM: GDScript = load("res://systems/city_map.gd")
	var Flow: GDScript = load("res://hud/menu_flow.gd")
	var Prompts: GDScript = load("res://hud/prompts.gd")

	# 1. Every walk in CAROUSEL has a coordinate inside bounds and distinct from others
	for lv_v in game.CAROUSEL:
		var lv := String(lv_v)
		_check(CM.POS.has(lv), "CityMap.POS has %s" % lv)
		var p: Vector2 = CM.pos_of(lv)
		_check(p.x >= 0.05 and p.x <= 0.95 and p.y >= 0.08 and p.y <= 0.92,
			"%s position %s inside map bounds" % [lv, str(p)])
	var rect := Rect2(0, 0, 800, 400)
	for i in range(game.CAROUSEL.size()):
		for j in range(i + 1, game.CAROUSEL.size()):
			var a := String(game.CAROUSEL[i])
			var b := String(game.CAROUSEL[j])
			var pa: Vector2 = CM.pos_of(a)
			var pb: Vector2 = CM.pos_of(b)
			var d: float = pa.distance_to(pb)
			_check(d >= 0.015, "pins %s and %s do not overlap (dist=%.3f)" % [a, b, d])

	# 2. Directional navigation from central walk ("barri") finds neighbours in all 4 directions
	for pair in [["right", Vector2.RIGHT], ["left", Vector2.LEFT], ["up", Vector2.UP], ["down", Vector2.DOWN]]:
		var nxt: String = CM.nearest("barri", pair[1], game.CAROUSEL)
		_check(nxt != "barri" and game.CAROUSEL.has(nxt), "nearest(%s) from barri moves to %s" % [pair[0], nxt])

	# 3. Hit-testing a pin resolves back to the walk
	var hit: String = CM.hit_pin(rect, CM.pos_in(rect, "girona"), game.CAROUSEL)
	_check(hit == "girona", "hit_pin resolves girona (got %s)" % hit)

	# 4. MenuFlow open/close and prompts integration
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m.started = false
	m.frozen = true
	m.menu_step = 1
	Flow.apply_menu_step(m)
	_check(Flow.screen(m) == "walk", "starts on walk screen")
	Flow.open_city_map(m)
	_check(Flow.screen(m) == "city_map" and m.dim.visible, "open_city_map opens dimmed city_map screen")
	var pr: Array = Flow.prompts(m, "city_map")
	var backs := 0
	for it: Array in pr:
		_check(Prompts.NAMES.has(String(it[0])), "city_map prompt '%s' known by Prompts" % String(it[0]))
		if String(it[0]) == "back":
			backs += 1
	_check(backs == 1, "city_map shows back once (%d)" % backs)
	await process_frame
	Flow.close_city_map(m)
	_check(Flow.screen(m) == "walk", "close_city_map returns to walk screen")

	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_city_map: OK")
		quit(0)
	else:
		quit(1)
