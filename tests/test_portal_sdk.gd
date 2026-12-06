extends SceneTree

# CrazyGames portal SDK bridge (systems/portal_sdk.gd):
# - Pure no-op on desktop / itch / Store (is_crazygames() == false)
# - Idempotent gameplay_start / gameplay_stop
# - happytime fires cleanly
# - midgame_ad always invokes callback and enforces AD_COOLDOWN_S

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
	var SDK: GDScript = load("res://systems/portal_sdk.gd")

	# 1. Disabled by default on desktop/headless
	SDK.reset_for_test(false, 0.0)
	_check(not SDK.is_crazygames(), "desktop/headless is not crazygames")
	var called := [false]
	SDK.midgame_ad(func() -> void: called[0] = true)
	_check(called[0], "midgame_ad calls callback immediately when disabled")
	SDK.gameplay_start()
	SDK.happytime()
	SDK.gameplay_stop()
	_check(SDK._test_events.is_empty(), "disabled SDK emits zero events")

	# 2. Enabled: idempotent gameplay_start / gameplay_stop and happytime
	SDK.reset_for_test(true, 100.0)
	_check(SDK.is_crazygames(), "test mode enables crazygames")
	SDK.gameplay_start()
	SDK.gameplay_start()
	SDK.happytime()
	SDK.gameplay_stop()
	SDK.gameplay_stop()
	_check(SDK._test_events == ["gameplay_start", "happytime", "gameplay_stop"],
		"idempotent lifecycle events (%s)" % str(SDK._test_events))

	# 3. midgame_ad cooldown enforcement
	SDK.reset_for_test(true, 1000.0)
	var count := [0]
	SDK.midgame_ad(func() -> void: count[0] += 1)
	_check(count[0] == 1 and SDK._test_events.size() == 1, "first midgame_ad fires and runs callback")
	SDK._test_clock_s = 1060.0
	SDK.midgame_ad(func() -> void: count[0] += 1)
	_check(count[0] == 2 and SDK._test_events.size() == 1, "within 180s cooldown skips ad but still runs callback")
	SDK._test_clock_s = 1200.0
	SDK.midgame_ad(func() -> void: count[0] += 1)
	_check(count[0] == 3 and SDK._test_events.size() == 2, "after 180s cooldown midgame_ad fires again")

	# 4. Export preset isolation: standard Web has no portal SDK, CrazyGames preset has SDK v3 + Promise init
	var cfg := ConfigFile.new()
	var err := cfg.load("res://export_presets.cfg")
	_check(err == OK, "export_presets.cfg loads cleanly")
	if err == OK:
		_check(String(cfg.get_value("preset.0", "name", "")) == "Web", "preset.0 is standard Web")
		_check(String(cfg.get_value("preset.0", "custom_features", "")) == "", "standard Web has no crazygames feature")
		_check(String(cfg.get_value("preset.0.options", "html/head_include", "")) == "", "standard Web has no ad SDK script")
		_check(String(cfg.get_value("preset.3", "name", "")) == "Web (CrazyGames)", "preset.3 is Web (CrazyGames)")
		_check(String(cfg.get_value("preset.3", "custom_features", "")) == "crazygames", "CrazyGames preset sets crazygames feature")
		var head := String(cfg.get_value("preset.3.options", "html/head_include", ""))
		_check(head.contains("crazygames-sdk-v3.js"), "CrazyGames preset includes SDK v3 script")
		_check(head.contains("SDK.init()") and head.contains("Promise.resolve"), "CrazyGames preset chains async SDK.init() Promise")

	SDK.reset_for_test(false, 0.0)
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_portal_sdk: OK")
		quit(0)
	else:
		quit(1)
