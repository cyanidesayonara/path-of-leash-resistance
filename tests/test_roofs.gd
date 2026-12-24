extends SceneTree
# The weather stays outside a walk with a roof (systems/roofs.gd): it rained,
# snowed and blew in the vet's corridor, the station, the terminal and the
# market hall. And a storm after dark leaves light enough to see her by.

var _checks := 0
var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error("FAIL: " + what)


func _at(m: Node2D, y: float) -> void:
	m.human.global_position = Vector2(m.walk_edges(y).x * 0.5 + m.walk_edges(y).y * 0.5, y)
	m.dog.global_position = m.human.global_position + Vector2(60.0, 40.0)
	m.leash.resnap()
	for k in range(3):
		await physics_frame


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game.quick_start = true
	game.sky_from_args = true
	root.get_node("Sfx").muted = true
	var sky: Script = load("res://systems/sky.gd")
	var gusts: Script = load("res://systems/gusts.gd")
	# walk, a place under its roof, a place out from under it (0 for none)
	for c: Array in [["vet", -1500.0, 0.0], ["station", -1500.0, 0.0], ["aeroport", -2400.0, 0.0], ["market", -1700.0, -200.0],
			["encants", -2400.0, -300.0], ["metro", -2400.0, 0.0], ["street", 0.0, -1500.0]]:
		var lv: String = c[0]
		game.level_id = lv
		game.sky = "snow"
		game.time = "day"
		seed(3)
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		m._skip_title()
		await physics_frame
		if float(c[1]) != 0.0:
			await _at(m, c[1])
			_check(not m.dog.ice and not m.human.ice, "%s: no ice underfoot indoors" % lv)
			_check(not m._takes_prints(m.dog.global_position), "%s: and no prints in snow that is not there" % lv)
			_check(not m.weather_fx.visible, "%s: no snow falls inside" % lv)
			if lv != "encants" and lv != "metro":
				_check(m.night_cm.color.is_equal_approx(sky.tint(lv, "clear", "day")), "%s: and the light is a clear day's" % lv)
			# the sky changes while she is in there: still none of it
			game.sky = "wind"
			m.apply_sky()
			await physics_frame
			await physics_frame
			if lv != "encants" and lv != "metro":
				_check(not m.weather_fx.visible, "%s: nor any gale" % lv)
			m.wind_warn = 0.0
			m.wind_gust = 1.0
			m.dog.velocity = Vector2.ZERO
			gusts.tick(m, 1.0 / 60.0)
			_check(m.dog.velocity == Vector2.ZERO, "%s: and a gust shoves nobody" % lv)
			game.sky = "snow"
			m.apply_sky()
		if float(c[2]) != 0.0:
			await _at(m, c[2])
			_check(m.dog.ice and m.human.ice, "%s: outside, it is icy" % lv)
			_check(m.weather_fx.visible, "%s: and snowing" % lv)
		m.queue_free()
		await process_frame
	for lv: String in ["street", "besos", "carmel"]:
		for h: String in ["night", "evening"]:
			var clear: float = sky.tint(lv, "clear", h).get_luminance()
			var rain: float = sky.tint(lv, "rain", h).get_luminance() * float(sky.grade_mod(lv, "rain", h).k_exp)
			var storm: float = sky.tint(lv, "storm", h).get_luminance() * float(sky.grade_mod(lv, "storm", h).k_exp)
			_check(storm > clear * 0.7, "%s: a storm by %s leaves enough light (%.2f of %.2f)" % [lv, h, storm, clear])
			_check(storm < rain and rain < clear, "%s: a storm is still darker than rain, and rain than a clear %s" % [lv, h])
	print("test_roofs: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)
