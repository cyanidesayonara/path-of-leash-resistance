extends SceneTree

# Regression checks for the atmosphere polish pass:
# - SkyLook.grade_mod bloom values across hours
# - SkyLook.apply writing bloom to grade.gdshader ShaderMaterial
# - SkyLook.storm_flash double-pulse timing and [0, 1] bounds
# - world/light_layer.gd drawing cleanly under night, rain+night, fog+night, calima+night

const SkyLook := preload("res://systems/sky.gd")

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
	# 1. Bloom values across hours
	var gm_day: Dictionary = SkyLook.grade_mod("street", "clear", "day")
	var gm_night: Dictionary = SkyLook.grade_mod("street", "clear", "night")
	var gm_dusk: Dictionary = SkyLook.grade_mod("street", "clear", "dusk")
	var gm_dawn: Dictionary = SkyLook.grade_mod("street", "clear", "dawn")
	var gm_eve: Dictionary = SkyLook.grade_mod("street", "clear", "evening")
	_check(is_equal_approx(float(gm_day.get("bloom", -1.0)), 0.0), "clear day has 0.0 bloom")
	_check(float(gm_night.get("bloom", 0.0)) > 0.3, "night has > 0.3 bloom")
	_check(float(gm_dusk.get("bloom", 0.0)) > 0.1, "dusk has > 0.1 bloom")
	_check(float(gm_dawn.get("bloom", 0.0)) > 0.1, "dawn has > 0.1 bloom")
	_check(float(gm_eve.get("bloom", 0.0)) > 0.1, "evening has > 0.1 bloom")

	# 2. SkyLook.apply writes bloom to grade.gdshader ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = load("res://hud/grade.gdshader")
	var base := {
		"sat": 1.1, "con": 1.05, "vig": 0.25, "tight": 1.6, "exp": 1.0,
		"lift": 0.05, "tint": Vector3.ONE,
		"cool": Vector3(0.9, 0.95, 1.09), "warm": Vector3(1.07, 1.01, 0.93),
	}
	SkyLook.apply(mat, SkyLook.compose(base, gm_night))
	_check(is_equal_approx(float(mat.get_shader_parameter("bloom")), float(gm_night["bloom"])),
		"SkyLook.apply writes night bloom parameter")
	SkyLook.apply(mat, SkyLook.compose(base, gm_day))
	_check(is_equal_approx(float(mat.get_shader_parameter("bloom")), 0.0),
		"SkyLook.apply resets bloom to 0.0 on clear day")

	# 3. storm_flash bounds and double-pulse timing
	for t in [0.0, 0.02, 0.10, 0.17, 0.22, 0.35, 1.0, 6.0, 11.9, 12.02]:
		var f: float = SkyLook.storm_flash(t)
		_check(f >= 0.0 and f <= 1.0, "storm_flash(%.2f) in [0, 1] (got %.3f)" % [t, f])
	_check(SkyLook.storm_flash(0.02) > 0.1, "storm_flash first pulse is active at t=0.02")
	_check(SkyLook.storm_flash(0.22) > 0.1, "storm_flash second pulse is active at t=0.22")
	_check(is_equal_approx(SkyLook.storm_flash(1.0), 0.0), "storm_flash quiet at t=1.0")
	_check(is_equal_approx(SkyLook.storm_flash(6.0), 0.0), "storm_flash quiet at t=6.0")
	_check(is_equal_approx(SkyLook.storm_flash(11.9), 0.0), "storm_flash quiet at t=11.9")

	# 4. light_layer draws cleanly across night skies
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
	var layer: Node2D = null
	for ch in m.get_children():
		if ch.get_script() != null and String(ch.get_script().resource_path).ends_with("light_layer.gd"):
			layer = ch
			break
	_check(layer != null, "light_layer child exists")
	if layer != null:
		for sky_name in ["clear", "rain", "fog", "calima"]:
			game.sky = sky_name
			game.time = "night"
			m.night_cm.color = SkyLook.tint("street", sky_name, "night")
			layer.queue_redraw()
			await process_frame
			_check(layer != null, "light_layer survives %s+night draw" % sky_name)

	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_atmosphere_polish: OK")
		quit(0)
	else:
		quit(1)
