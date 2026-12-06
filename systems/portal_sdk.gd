class_name PortalSdk
extends RefCounted

# Optional CrazyGames SDK v3 bridge for the separate "Web (CrazyGames)" export
# preset (custom feature tag "crazygames"). On desktop, itch.io Web, Microsoft
# Store and Android this is a complete no-op: zero network calls, zero ads.

const AD_COOLDOWN_S := 180.0

static var _playing := false
static var _last_ad_s := -9999.0
static var _ad_callback: Variant = null
static var _ad_pending := false

# Test hooks (used by tests/test_portal_sdk.gd; never enabled in production)
static var _test_enabled := false
static var _test_clock_s := -1.0
static var _test_events: Array[String] = []


static func is_crazygames() -> bool:
	return _test_enabled or (OS.has_feature("web") and OS.has_feature("crazygames"))


static func _now_s() -> float:
	if _test_clock_s >= 0.0:
		return _test_clock_s
	return float(Time.get_ticks_msec()) / 1000.0


static func gameplay_start() -> void:
	if not is_crazygames() or _playing:
		return
	_playing = true
	if _test_enabled:
		_test_events.append("gameplay_start")
		return
	JavaScriptBridge.eval("window.__polrCG && window.__polrCG.gameplayStart()", true)


static func gameplay_stop() -> void:
	if not is_crazygames() or not _playing:
		return
	_playing = false
	if _test_enabled:
		_test_events.append("gameplay_stop")
		return
	JavaScriptBridge.eval("window.__polrCG && window.__polrCG.gameplayStop()", true)


static func happytime() -> void:
	if not is_crazygames():
		return
	if _test_enabled:
		_test_events.append("happytime")
		return
	JavaScriptBridge.eval("window.__polrCG && window.__polrCG.happytime()", true)


# Request a CrazyGames midgame ad break between walks, subject to AD_COOLDOWN_S.
# Always invokes `on_done` — immediately when not on CrazyGames, during
# cooldown, or on any SDK error — so gameplay can never softlock.
static func midgame_ad(on_done: Callable) -> void:
	if not is_crazygames() or _ad_pending:
		on_done.call()
		return
	var now := _now_s()
	if now - _last_ad_s < AD_COOLDOWN_S:
		on_done.call()
		return
	_last_ad_s = now
	if _test_enabled:
		_test_events.append("midgame_ad")
		on_done.call()
		return
	_ad_pending = true
	var prev_mute := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	_ad_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		_ad_pending = false
		AudioServer.set_bus_mute(0, prev_mute)
		_ad_callback = null
		on_done.call()
	)
	var win: Variant = JavaScriptBridge.get_interface("window")
	if win != null and win.__polrCG != null:
		win.__polrCG.requestMidgameAd(_ad_callback)
	else:
		_ad_pending = false
		AudioServer.set_bus_mute(0, prev_mute)
		_ad_callback = null
		on_done.call()


static func reset_for_test(enabled: bool, clock_s := 0.0) -> void:
	_test_enabled = enabled
	_test_clock_s = clock_s
	_test_events.clear()
	_playing = false
	_last_ad_s = -9999.0
	_ad_pending = false
	_ad_callback = null
