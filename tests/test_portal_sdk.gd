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
		_check(head.contains(".init()") and head.contains("Promise.resolve"), "CrazyGames preset chains async SDK init Promise")
		_check(head.contains("data.getItem") and head.contains("data.setItem"), "CrazyGames preset reaches the Data module")
		_check(head.contains("settings.muteAudio") and head.contains("addSettingsChangeListener"),
			"CrazyGames preset follows the portal's mute setting")
		_check(head.contains("adStarted:function(){try{if(startCb)"), "an ad mutes the game only once it starts")

	# 5. The Data module: CrazyGames' save, and nothing on other builds
	SDK.reset_for_test(false, 0.0)
	_check(not SDK.data_ready() and SDK.data_get("records") == "" and not SDK.data_set("records", "x"),
		"no Data module off CrazyGames")
	SDK.reset_for_test(true, 0.0)
	SDK._test_data_ready = false
	_check(SDK.data_get("records") == "" and not SDK.data_set("records", "x"), "nothing read or written before the SDK is up")
	SDK._test_data_ready = true
	_check(SDK.data_set("records", "[global]\nsave_version=2\n") and SDK.data_get("records").contains("save_version"),
		"the records round-trip through the Data module")
	_check(not SDK.data_set("big", "x".repeat(SDK.DATA_MAX_BYTES + 1)), "nothing over the Data module's limit is written")

	# 6. Saves: the Data module wins over the browser's file, and every save writes it
	var game: Node = root.get_node("Game")
	var prev_persist: bool = game.persist
	var prev_save_path: String = game.save_path
	var prev_vol: float = game.vol_master
	var tmp_path := "user://test_portal_records.cfg"
	game.persist = true
	game.save_path = tmp_path
	game._reset_persisted_state()
	game.records["barri"].stars = 3
	game.save_records()
	var saved: String = SDK.data_get("records")
	_check(saved.contains("barri") and saved.contains("stars=3"), "a save writes the records to the Data module")
	game.records["barri"].stars = 1
	game.save_records()
	SDK._test_data["records"] = saved
	game.load_records()
	_check(int(game.records["barri"].stars) == 3, "the Data module's records win over the browser's file")
	SDK._test_data.clear()
	game.load_records()
	_check(int(game.records["barri"].stars) == 1, "with nothing in the Data module the browser's file is read")
	SDK._test_data["records"] = saved
	game._saved_this_session = false
	game.portal_records_arrived()
	_check(int(game.records["barri"].stars) == 3, "records arriving after the title are taken")
	game.records["barri"].stars = 2
	game.save_records()
	SDK._test_data["records"] = saved
	game.portal_records_arrived()
	_check(int(game.records["barri"].stars) == 2, "...but never over a save made this session")

	# 6b. Returning player on a fresh browser: portal_first_launch before SDK.init()
	# must not block cloud records from loading when data_ready() flips true
	game._reset_persisted_state()
	game._saved_this_session = false
	SDK._test_data_ready = false
	SDK._test_data["records"] = saved
	_check(game.portal_first_launch(true, true), "first launch sets quick_start before data is ready")
	_check(not game._saved_this_session, "...without marking the session saved before cloud data arrives")
	SDK._test_data_ready = true
	game.portal_records_arrived()
	_check(int(game.records["barri"].stars) == 3, "...so cloud records still load when SDK.init() finishes")
	# And for a genuinely new player (empty cloud), portal_landed is persisted once ready
	game._reset_persisted_state()
	game._saved_this_session = false
	SDK._test_data.clear()
	SDK._test_data_ready = false
	game.portal_first_launch(true, true)
	SDK._test_data_ready = true
	game.portal_records_arrived()
	_check(SDK.data_get("records").contains("portal_landed=true"), "new player's portal_landed is saved once Data is ready")

	# 7. Mute: the portal's setting and an ad both mute, over the game's volume
	game.vol_master = 0.8
	game.apply_settings()
	_check(not AudioServer.is_bus_mute(0), "the game plays at its own volume")
	SDK.portal_muted = true
	game.apply_settings()
	_check(AudioServer.is_bus_mute(0), "CrazyGames' mute wins over the game's volume, through apply_settings too")
	SDK.portal_muted = false
	SDK.ad_muted = true
	SDK.apply_mute()
	_check(AudioServer.is_bus_mute(0), "an ad on screen mutes the game")
	SDK.ad_muted = false
	SDK.apply_mute()
	_check(not AudioServer.is_bus_mute(0), "the sound comes back after")
	game.vol_master = 0.0
	game.apply_settings()
	_check(AudioServer.is_bus_mute(0), "the game's own zero volume still mutes")

	game.vol_master = prev_vol
	game.persist = prev_persist
	game.save_path = prev_save_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	game._saved_this_session = false
	game.load_records()
	game.apply_settings()

	SDK.reset_for_test(false, 0.0)
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_portal_sdk: OK")
		quit(0)
	else:
		quit(1)
