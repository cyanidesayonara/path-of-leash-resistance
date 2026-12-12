class_name PortalSdk
extends RefCounted

# Optional CrazyGames SDK v3 bridge for the separate "Web (CrazyGames)" export
# preset (custom feature tag "crazygames"). On desktop, itch.io Web, Microsoft
# Store and Android this is a complete no-op: zero network calls, zero ads.

const AD_COOLDOWN_S := 180.0
# the Data module keeps at most 1 MB per player; the records are a few KB
const DATA_MAX_BYTES := 900000
const RECORDS_KEY := "records"

static var _playing := false
static var _last_ad_s := -9999.0
static var _ad_callback: Variant = null
static var _ad_pending := false
# CrazyGames' own mute (settings.muteAudio) and an ad on screen: either one
# mutes the game over its own volume setting
static var portal_muted := false
static var ad_muted := false
# the game's own volume at zero, as Game.apply_settings last said
static var own_muted := false
static var _mute_callback: Variant = null
static var _ad_start_callback: Variant = null

# Test hooks (used by tests/test_portal_sdk.gd; never enabled in production)
static var _test_enabled := false
static var _test_clock_s := -1.0
static var _test_events: Array[String] = []
static var _test_data := {}
static var _test_data_ready := true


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


# The bus is muted by the player's own volume, by CrazyGames' mute setting
# or by an ad on screen; this is the one place that decides it. `own` is the
# game's volume at zero, given by Game.apply_settings (no reference to the
# Game autoload here: scripts load this without it); left out, the last one.
static func apply_mute(own: Variant = null) -> void:
	if own != null:
		own_muted = bool(own)
	AudioServer.set_bus_mute(0, own_muted or portal_muted or ad_muted)


# Follow CrazyGames' mute setting for the rest of the session. The SDK tells
# the helper on init and on every change.
static func listen_mute() -> void:
	if not is_crazygames() or _test_enabled or _mute_callback != null:
		return
	_mute_callback = JavaScriptBridge.create_callback(func(args: Array) -> void:
		portal_muted = not args.is_empty() and bool(args[0])
		apply_mute()
	)
	var win: Variant = JavaScriptBridge.get_interface("window")
	if win != null and win.__polrCG != null:
		win.__polrCG.onMute(_mute_callback)


# The Data module is CrazyGames' save, kept with the player's account; it
# answers only once the SDK is initialized.
static func data_ready() -> bool:
	if not is_crazygames():
		return false
	if _test_enabled:
		return _test_data_ready
	return bool(JavaScriptBridge.eval("!!(window.__polrCG && window.__polrCG.dataReady)", true))


# The stored text for `key`, or "" when there is none or the SDK is not ready.
static func data_get(key: String) -> String:
	if not data_ready():
		return ""
	if _test_enabled:
		return String(_test_data.get(key, ""))
	var v: Variant = JavaScriptBridge.eval("(window.__polrCG.dataGet(%s) || '')" % JSON.stringify(key), true)
	return "" if v == null else String(v)


static func data_set(key: String, text: String) -> bool:
	if not data_ready() or text.to_utf8_buffer().size() > DATA_MAX_BYTES:
		return false
	if _test_enabled:
		_test_data[key] = text
		return true
	return bool(JavaScriptBridge.eval("window.__polrCG.dataSet(%s, %s)" % [JSON.stringify(key), JSON.stringify(text)], true))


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
	# muted only once an ad actually starts (CrazyGames' rule), and unmuted
	# however it ends
	_ad_start_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		ad_muted = true
		apply_mute()
	)
	_ad_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void:
		_ad_pending = false
		ad_muted = false
		apply_mute()
		_ad_callback = null
		_ad_start_callback = null
		on_done.call()
	)
	var win: Variant = JavaScriptBridge.get_interface("window")
	if win != null and win.__polrCG != null:
		win.__polrCG.requestMidgameAd(_ad_callback, _ad_start_callback)
	else:
		_ad_pending = false
		_ad_callback = null
		_ad_start_callback = null
		on_done.call()


static func reset_for_test(enabled: bool, clock_s := 0.0) -> void:
	_test_enabled = enabled
	_test_clock_s = clock_s
	_test_events.clear()
	_playing = false
	_last_ad_s = -9999.0
	_ad_pending = false
	_ad_callback = null
	_test_data.clear()
	_test_data_ready = true
	portal_muted = false
	ad_muted = false
	own_muted = false
