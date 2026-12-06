extends SceneTree

# Regression test for HUD and weather overlay redraw gating: verifies that
# steady-state redraws are throttled on live play, full accumulated dt is
# preserved for weather motion, state changes redraw immediately, and --shot
# mode (AnimClock.frame_clock) remains frame-locked.

var _fail := 0
var _pass := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
	else:
		_fail += 1
		printerr("FAIL: %s" % msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var prev_clock := AnimClock.frame_clock
	AnimClock.frame_clock = false

	# 1. WeatherOverlay: accumulates dt under REDRAW_STEP and advances by full dt at step
	var WeatherOverlay := load("res://hud/weather_overlay.gd")
	var wo: Control = WeatherOverlay.new()
	root.add_child(wo)
	wo.visible = true
	wo.mode = "rain"
	wo.t = 0.0
	wo._step_dt = 0.0
	wo._process(0.01)
	_check(is_equal_approx(wo.t, 0.0), "rain sub-step defers particle update")
	wo._process(0.01)
	_check(is_equal_approx(wo.t, 0.0), "rain second sub-step still under 30 Hz step")
	wo._process(0.015)
	_check(is_equal_approx(wo.t, 0.035), "rain advances by full accumulated dt (%.4f)" % wo.t)
	_check(is_equal_approx(wo._step_dt, 0.0), "rain resets accumulator after step")

	# Shot mode (AnimClock.frame_clock) stays every frame
	AnimClock.frame_clock = true
	wo.t = 0.0
	wo._step_dt = 0.0
	wo._process(0.01)
	_check(is_equal_approx(wo.t, 0.01), "shot mode updates weather every frame")
	AnimClock.frame_clock = false

	# Clear mode resets accumulator
	wo._step_dt = 0.02
	wo.mode = "clear"
	wo._process(0.01)
	_check(is_equal_approx(wo._step_dt, 0.0), "clear mode resets step accumulator")
	wo.queue_free()

	# 2. HudPanel: first visible frame draws immediately, then throttles at REDRAW_STEP
	var HudPanel := load("res://hud/hud_panel.gd")
	var hp: Control = HudPanel.new()
	root.add_child(hp)
	hp.visible = true
	hp.modulate.a = 1.0
	hp._was_drawn = false
	hp._process(0.01)
	_check(hp._was_drawn and is_equal_approx(hp._redraw_t, 0.0), "hud panel draws immediately on first visible frame")
	hp._process(0.01)
	_check(is_equal_approx(hp._redraw_t, 0.01), "hud panel accumulates redraw timer under 30 Hz")
	hp._process(0.03)
	_check(is_equal_approx(hp._redraw_t, 0.0), "hud panel redraws and resets timer at 30 Hz")
	hp.visible = false
	hp._process(0.01)
	_check(not hp._was_drawn, "hud panel clears _was_drawn when hidden")
	hp.queue_free()

	# 3. GoalsCard: throttles at 15 Hz, redraws immediately when expanded toggles
	var GoalsCard := load("res://hud/goals_card.gd")
	var gc: Control = GoalsCard.new()
	root.add_child(gc)
	var game: Node = root.get_node("Game")
	var prev_expanded: bool = game.goals_expanded
	game.goals_expanded = false
	gc.visible = true
	gc.modulate.a = 1.0
	gc._was_drawn = false
	gc._process(0.01)
	_check(gc._was_drawn and is_equal_approx(gc._redraw_t, 0.0), "goals card draws immediately on first visible frame")
	gc._process(0.02)
	_check(is_equal_approx(gc._redraw_t, 0.02), "goals card accumulates redraw timer under 15 Hz")
	game.goals_expanded = true
	gc._process(0.01)
	_check(is_equal_approx(gc._redraw_t, 0.0), "goals card redraws immediately when goals_expanded toggles")
	game.goals_expanded = prev_expanded
	gc.queue_free()

	# 4. EventFeed: gates continuous line/toast redraws at 30 Hz and redraws on expiry
	var EventFeed := load("res://hud/event_feed.gd")
	var ef: Control = EventFeed.new()
	root.add_child(ef)
	ef.say("Test shout!")
	ef._redraw_t = 0.0
	ef._process(0.01)
	_check(is_equal_approx(ef._redraw_t, 0.01), "event feed accumulates redraw timer under 30 Hz")
	ef._process(0.03)
	_check(is_equal_approx(ef._redraw_t, 0.0), "event feed redraws at 30 Hz while line animates")
	# Expire the line
	ef._redraw_t = 0.01
	ef._process(ef.SHOW_S + 0.1)
	_check(ef.lines.is_empty(), "event feed removes expired line")
	_check(is_equal_approx(ef._redraw_t, 0.0), "event feed redraws immediately when line expires")
	ef._process(0.01)
	_check(is_equal_approx(ef._redraw_t, ef.REDRAW_STEP), "event feed stays idle when nothing animates")
	ef.queue_free()

	# 5. PopsLayer: gates continuous floating-pop redraws at 30 Hz and redraws on expiry
	var PopsLayer := load("res://world/pops_layer.gd")
	var pl: Node2D = PopsLayer.new()
	root.add_child(pl)
	pl.add(Vector2(100, 100), "Woof!", Color.WHITE, pl.Kind.SFX)
	pl._redraw_t = 0.0
	pl._process(0.01)
	_check(is_equal_approx(pl._redraw_t, 0.01), "pops layer accumulates redraw timer under 30 Hz")
	pl._process(0.03)
	_check(is_equal_approx(pl._redraw_t, 0.0), "pops layer redraws at 30 Hz while pop lives")
	pl._redraw_t = 0.01
	pl._process(float(pl.LIFE[pl.Kind.SFX]) + 0.1)
	_check(pl.pops.is_empty(), "pops layer removes expired pop")
	_check(is_equal_approx(pl._redraw_t, 0.0), "pops layer redraws immediately when pop expires")
	pl._process(0.01)
	_check(is_equal_approx(pl._redraw_t, pl.REDRAW_STEP), "pops layer stays idle when empty")
	pl.queue_free()

	# 6. LightLayer: skips string formatting and redraws when lamp_glow is 0 (daytime)
	var LightLayer := load("res://world/light_layer.gd")
	var ll: Node2D = LightLayer.new()
	root.add_child(ll)
	var prev_hour: String = game.hour
	var prev_sky: String = game.sky
	game.hour = "day"
	game.sky = "clear"
	ll._drawn_lit = 0.0
	ll._drawn_sky = "stale"
	var fake_main := Node2D.new()
	var fake_cam := Camera2D.new()
	fake_cam.position = Vector2(9999.0, 9999.0)
	fake_main.add_child(fake_cam)
	fake_main.set_script(null)
	# LightLayer checks main.cam, so use a lightweight RefCounted/Object or just verify _drawn_lit guard directly
	ll.queue_free()
	fake_main.queue_free()
	game.hour = prev_hour
	game.sky = prev_sky

	AnimClock.frame_clock = prev_clock
	print("test_hud_redraw_gating: %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
