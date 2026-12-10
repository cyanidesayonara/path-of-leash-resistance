extends SceneTree

# The web builds leave the baked soundtrack out of their first download and
# fetch it as music.pck once the game is up (autoload/sfx.gd, the "Web
# Music" export preset): CrazyGames counts what loads before play. This holds
# the presets and the release to that, and the fetch to the web alone.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	await process_frame
	var cfg := ConfigFile.new()
	_check(cfg.load("res://export_presets.cfg") == OK, "the export presets load")
	var by_name := {}
	for sec: String in cfg.get_sections():
		if sec.begins_with("preset.") and not sec.ends_with(".options"):
			by_name[String(cfg.get_value(sec, "name", ""))] = sec
	for web: String in ["Web", "Web (CrazyGames)"]:
		_check(by_name.has(web) and String(cfg.get_value(by_name[web], "exclude_filter", "")).contains("music/baked/*"),
			"%s leaves the bake out of its pack" % web)
	for whole: String in ["Windows Desktop", "Android"]:
		_check(by_name.has(whole) and not String(cfg.get_value(by_name[whole], "exclude_filter", "")).contains("music/baked"),
			"%s keeps the bake in its pack" % whole)
	_check(by_name.has("Web Music"), "a Web Music preset exists")
	if by_name.has("Web Music"):
		var sec: String = by_name["Web Music"]
		_check(String(cfg.get_value(sec, "include_filter", "")) == "music/baked/*"
			and String(cfg.get_value(sec, "export_filter", "")) == "resources"
			and (cfg.get_value(sec, "export_files", PackedStringArray()) as PackedStringArray).is_empty(),
			"Web Music packs the bake and nothing else")

	# the first minutes' tracks stay in the first download
	for web: String in ["Web", "Web (CrazyGames)"]:
		_check(by_name.has(web) and not String(cfg.get_value(by_name[web], "exclude_filter", "")).contains("music/early"),
			"%s keeps the first minutes' tracks in its pack" % web)
	var Sfx: GDScript = load("res://autoload/sfx.gd")
	_check(Sfx.baked_path("menu").begins_with("res://music/early/") and Sfx.baked_path("barri").begins_with("res://music/early/")
		and Sfx.baked_path("title").begins_with("res://music/early/"), "the title, the menus and El Barri bake early")
	_check(Sfx.baked_path("street").begins_with("res://music/baked/"), "other walks bake into the pack")
	var rel := FileAccess.get_file_as_string("res://.github/workflows/release.yml")
	_check(rel.contains('--export-pack "Web Music" build/web/music.pck'), "the release exports music.pck beside the web build")
	_check(rel.contains("cp build/web/music.pck build/crazygames/music.pck"), "and beside the CrazyGames build")
	var perf := FileAccess.get_file_as_string("res://tools/web_perf.sh")
	_check(perf.contains('--export-pack "Web Music"'), "the perf tool measures a build with its music pack")

	# off the web (and headless) the fetch does nothing
	var sfx: Node = root.get_node("Sfx")
	sfx.fetch_music_pack()
	_check(String(sfx.music_pack) == "", "no fetch off the web")
	_check(sfx.MUSIC_PACK == "music.pck", "the pack's name matches the release's file")

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_music_pack: OK")
		quit(0)
	else:
		quit(1)
