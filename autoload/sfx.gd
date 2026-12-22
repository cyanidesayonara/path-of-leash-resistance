extends Node

# The sound effects and the soundtrack. The effects are made in audio/foley.gd
# and the music in audio/music.gd, both in code: there are no recordings. A
# small pool of players lets sounds overlap. Autoloaded as `Sfx`, so it builds
# its library once and survives scene reloads.
#
# Its RandomNumberGenerator is its own, so a sound never touches the global
# seed (which the deterministic autowalk depends on).

const POOL := 10

var players: Array[AudioStreamPlayer] = []
var next_player := 0
var lib := {}
var rng := RandomNumberGenerator.new()
var muted := false
var music_on := true

# --- the soundtrack (audio/music.gd) ---
# Each loop is synthesised when first wanted: on a thread on desktop, a few
# milliseconds a frame on the web (no threads there). Until it is ready the
# loop before it carries on. main.gd says every frame what should be playing,
# through music_tick(); nothing here knows about walks or menus.
const MUSIC_DB := -17.0          # loops sit under the effects
const MUSIC_FADE := 1.4          # seconds for a crossfade
const DARE_FADE := 0.3           # into and out of a dare's tune: a dare starts on the beat
const MUSIC_KEEP := 6            # loops kept in memory (about 1.6 MB each)
const MUFFLE_HZ := 650.0         # the pause menu hears the music through a door
const BUDGET_PLAY := 2000        # usec of synthesis a frame while walking (web)
const BUDGET_MENU := 7000        # ... and on menus and cards
const BUDGET_HEAVY := 800        # ... on a frame that already ran long
var music_player: AudioStreamPlayer       # the loop playing (or fading in)
var _music_out: AudioStreamPlayer         # the loop fading out
var _jingle: AudioStreamPlayer
var _music_cache := {}                    # name -> AudioStreamWAV
var _music_job: Music.Job
var _music_thread: Thread
var _music_cue := ""
var _music_want := ""                     # the loop that should be playing
var _music_now := ""                      # the loop that is
var _music_next := ""                     # the loop to have ready next
var _music_hold := 0.0                    # seconds a sting keeps the loop away
var _fade_in := 1.0
var _fade_out := 0.0
var _fade_len := MUSIC_FADE
var _handoff_on := false
var _handoff_skip := false
var _handoff_fade := MUSIC_FADE
var _film_t := 0.0
var _muffle_bus := -1
var _muffled := false
var _menu_budget := true
# no synthesis headless (CI, tests, tools) or while photographing
# --no-music: no soundtrack for the run, to tell its cost apart in a perf run
var music_enabled := (DisplayServer.get_name() != "headless" and not "--shot" in OS.get_cmdline_user_args()
	and not "--no-music" in OS.get_cmdline_user_args())
# An exported build plays the tracks tools/bake_music.gd rendered before the
# export, and synthesizes only one that is missing; the editor synthesizes
# every track live, so a change to the music is heard at once and a stale
# bake is never played. --baked-music uses the bake in the editor too.
const BAKED_DIR := "res://music/baked"
# where a track's bake is: the first minutes' tracks in music/early, which
# the web builds keep in their first download (Music.baked_path)
static func baked_path(track: String) -> String:
	return Music.baked_path(track)


var music_baked := OS.has_feature("template") or "--baked-music" in OS.get_cmdline_user_args()

# THE MUSIC PACK: a web export leaves the baked soundtrack (about 22 MB, most
# of the download) out of its main pack, so the game starts on the engine and
# the walks alone. music.pck, beside index.pck (export preset "Web Music"), is
# fetched and mounted: at launch, or on CrazyGames once the first walk has
# begun, since the portal counts what loads before play. While it is on its
# way no track is synthesized; if it fails, they are, as one missing from the
# bake always was.
const MUSIC_PACK := "music.pck"
const MUSIC_PACK_TMP := "/tmp/music.pck"
var _pack_req: HTTPRequest = null
# "", "fetching", "mounted" or "failed"
var music_pack := ""


func fetch_music_pack() -> void:
	if music_pack != "" or not music_enabled or not OS.has_feature("web") or not music_baked:
		return
	# a pack exported with the music in needs nothing
	if ResourceLoader.exists("%s/street.res" % BAKED_DIR):
		music_pack = "mounted"
		return
	var url: Variant = JavaScriptBridge.eval("new URL('%s', document.baseURI).href" % MUSIC_PACK, true)
	if not (url is String) or String(url) == "":
		music_pack = "failed"
		return
	music_pack = "fetching"
	_pack_req = HTTPRequest.new()
	_pack_req.use_threads = false
	# a frame reads one chunk: the default 64 KB would take some 340 frames
	_pack_req.download_chunk_size = 4 * 1024 * 1024
	add_child(_pack_req)
	_pack_req.request_completed.connect(_on_music_pack)
	if _pack_req.request(String(url)) != OK:
		music_pack = "failed"


func _on_music_pack(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_pack_req.queue_free()
	_pack_req = null
	music_pack = "failed"
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 0:
		# the body is written out and mounted from there: a pack loads from a file
		var f := FileAccess.open(MUSIC_PACK_TMP, FileAccess.WRITE)
		if f != null:
			f.store_buffer(body)
			f.close()
			if ProjectSettings.load_resource_pack(MUSIC_PACK_TMP, false):
				music_pack = "mounted"
	print("music pack: %s (%d, %d, %d bytes)" % [music_pack, result, code, body.size()])


func _ready() -> void:
	rng.seed = 0x50FA5EED
	for i in range(POOL):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		players.append(p)
	_build_library()
	if not music_enabled:
		return
	# off the portal the soundtrack downloads from the start; on CrazyGames
	# MenuFlow.start_walk asks for it
	if not PortalSdk.is_crazygames():
		fetch_music_pack.call_deferred()
	var bus := _music_bus()
	music_player = AudioStreamPlayer.new()
	_music_out = AudioStreamPlayer.new()
	_jingle = AudioStreamPlayer.new()
	for pl: AudioStreamPlayer in [music_player, _music_out, _jingle]:
		pl.bus = bus
		add_child(pl)


# the music's own bus, so the pause muffle leaves the effects alone
func _music_bus() -> String:
	var bus_name := "Music"
	_muffle_bus = AudioServer.get_bus_index(bus_name)
	if _muffle_bus < 0:
		# add_bus() appends in the engine but inserts before Master in Godot
		# 4.7's web sample-bus mirror, disconnecting every sample from output.
		AudioServer.bus_count = AudioServer.bus_count + 1
		_muffle_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_muffle_bus, bus_name)
		AudioServer.set_bus_send(_muffle_bus, "Master")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = MUFFLE_HZ
		AudioServer.add_bus_effect(_muffle_bus, lp)
		AudioServer.set_bus_effect_enabled(_muffle_bus, 0, false)
	return bus_name


func start_music() -> void:
	apply_music_volume()


func apply_music_volume() -> void:
	if music_player == null:
		return
	var base := MUSIC_DB + linear_to_db(clampf(Game.vol_music, 0.0001, 1.0)) + 6.0
	music_player.volume_db = base + linear_to_db(maxf(_fade_in, 0.0001))
	_music_out.volume_db = base + linear_to_db(maxf(_fade_out, 0.0001))
	_jingle.volume_db = base + 2.0


func toggle_music() -> void:
	music_on = not music_on
	if music_player == null:
		return
	if not music_on:
		music_player.stop()
		_music_out.stop()
		_jingle.stop()
		_music_now = ""


# Called by main every frame. `cue` is the loop that belongs on screen now:
# "" for silence, or "won" / "lost" for an end-of-walk sting, which then gives
# way to the title theme. `next` is the loop to have ready, `paused` muffles
# the music, and `playing` keeps synthesis to a small slice of the frame.
func music_tick(cue: String, next: String, paused: bool, playing: bool) -> void:
	if music_player == null:
		return
	_menu_budget = not playing
	_music_next = next
	if cue != _music_cue:
		_music_cue = cue
		if cue == "won" or cue == "lost":
			_music_want = "title"
			_play_sting(cue)
		else:
			_music_want = cue
			_music_hold = 0.0
			_jingle.stop()
	if _muffled != paused:
		_muffled = paused
		AudioServer.set_bus_effect_enabled(_muffle_bus, 0, paused)


# A dare's tune speeds up (pitch and tempo together) as its clock runs out;
# every other loop plays as written.
func music_tempo(k: float) -> void:
	if music_player != null and _music_now.begins_with("dare_"):
		music_player.pitch_scale = k


# whether a track can play now: rendered, or there is no music to wait for
func music_ready(track: String) -> bool:
	return music_player == null or not music_on or _music_cache.has(track)


# where the film is, so its phrase starts in step with the picture however
# long it took to render (the music worker builds it like any loop)
func film_clock(t: float) -> void:
	_film_t = t


# the film is over. A skip goes silent now and starts the menus' tune from the
# top once it is ready; a film that played out has dropped into the title
# theme on the bark, and the menus' tune fades in under it from the top.
func handoff(skipped: bool, fade_sec: float) -> void:
	if not music_on:
		return
	_handoff_on = true
	_handoff_skip = skipped
	_handoff_fade = fade_sec
	if skipped and music_player != null:
		music_player.stop()
		_music_out.stop()
		_music_now = ""
		_fade_in = 0.0
		_fade_out = 0.0


func _play_sting(sting: String) -> void:
	# the walk's loop gets out of the way
	_crossfade("")
	_music_hold = 1.5
	if music_on and _music_cache.has(sting):
		_jingle.stream = _music_cache[sting]
		_jingle.play()
		_music_hold = _jingle.stream.get_length() + 1.2


func _process(delta: float) -> void:
	if not _fx_todo.is_empty():
		var next: String = _fx_todo.pop_front()
		_fx_ready(next, Foley.make(next))
	if music_player == null:
		return
	_music_work(delta)
	if _music_hold > 0.0:
		_music_hold -= delta
	elif _music_want != _music_now and music_on:
		# anything but the menus' tune after the film (a walk picked before
		# it finished rendering) is an ordinary change
		if _handoff_on and _music_want != "menu":
			_handoff_on = false
		if _music_want == "" or _music_cache.has(_music_want):
			var from := 0.0
			var fade := -1.0
			if _music_want == "intro":
				from = _film_t
			elif _handoff_on:
				# the film's score has dropped into the title theme on the
				# bark; the menus' own tune fades in under it from the top
				fade = _handoff_fade
				_handoff_on = false
			if _music_want.begins_with("dare_") or _music_now.begins_with("dare_") or _music_want == "":
				fade = DARE_FADE
			var len := (_music_cache[_music_want] as AudioStream).get_length() if _music_want != "" else 0.0
			_crossfade(_music_want, from if from < len else 0.0, fade)
	_fade_in = minf(1.0, _fade_in + delta / _fade_len)
	_fade_out = maxf(0.0, _fade_out - delta / _fade_len)
	if _fade_out <= 0.0 and _music_out.playing:
		_music_out.stop()
	apply_music_volume()


# swap the players: the old loop fades out where it is, the new one fades in.
# Mid-crossfade, the quieter of the two is the one cut.
func _crossfade(loop_name: String, from_sec := 0.0, fade_sec := -1.0) -> void:
	_music_now = loop_name
	if music_player.playing and not (_music_out.playing and _fade_out > _fade_in):
		var t := _music_out
		_music_out = music_player
		music_player = t
		_fade_out = _fade_in
	music_player.stop()
	_fade_in = 0.0
	_fade_len = fade_sec if fade_sec > 0.0 else MUSIC_FADE
	music_player.pitch_scale = 1.0
	if loop_name != "" and music_on:
		music_player.stream = _music_cache[loop_name]
		music_player.play(from_sec)


# Keep one track rendering: the loop wanted now, then the next one, then the
# stings. Finished tracks go in the cache, which keeps the few in use.
func _music_work(delta: float) -> void:
	if _music_job != null:
		if _music_thread != null:
			if _music_job.done():
				_music_thread.wait_to_finish()
				_music_thread = null
				_music_finish()
			return
		var budget := BUDGET_MENU if _menu_budget else BUDGET_PLAY
		if delta > 1.0 / 40.0:
			budget = BUDGET_HEAVY
		if _music_job.step(budget):
			_music_finish()
		return
	for track: String in [_music_want, _music_next, "won", "lost"]:
		if track != "" and not _music_cache.has(track):
			var baked := baked_path(track)
			if music_baked and not ResourceLoader.exists(baked):
				baked = "%s/%s.res" % [BAKED_DIR, track]
			if music_baked and ResourceLoader.exists(baked):
				# a few hundred kilobytes, already compressed: one frame's load
				# instead of seconds of synthesis
				_music_cache[track] = load(baked)
				_trim_cache()
				return
			# the bake is on its way: wait for it rather than synthesize,
			# which is the cost of a frame the bake is there to spare
			if music_pack == "fetching":
				return
			_music_job = Music.job(track)
			if not OS.has_feature("web"):
				_music_thread = Thread.new()
				_music_thread.start(_music_job.run, Thread.PRIORITY_LOW)
			return


func _music_finish() -> void:
	_music_cache[_music_job.name] = _music_job.stream
	_music_job = null
	_trim_cache()


func _trim_cache() -> void:
	if _music_cache.size() > MUSIC_KEEP:
		for k: String in _music_cache.keys():
			if not k in [_music_want, _music_now, _music_next, "won", "lost"]:
				_music_cache.erase(k)
				break


func _exit_tree() -> void:
	if _fx_thread != null:
		_fx_stop = true
		_fx_thread.wait_to_finish()
	if _music_thread != null:
		_music_job.cancel = true
		_music_thread.wait_to_finish()


func play(name: String, pitch := 1.0, vol_db := -6.0) -> void:
	if muted:
		return
	if OS.is_debug_build() and not Foley.RECIPES.has(name):
		push_warning("Sfx: no sound called %s (audio/foley.gd)" % name)
	var n := int(Foley.TAKES.get(name, 1))
	var s: AudioStreamWAV = lib.get(Foley.take(name, rng.randi() % n) if n > 1 else name)
	if s == null:
		return
	var p := players[next_player]
	next_player = (next_player + 1) % players.size()
	p.stream = s
	p.pitch_scale = clampf(pitch * rng.randf_range(0.96, 1.05), 0.5, 2.0)
	# the player's effects volume rides on top of whatever the caller asked
	# for, so a quiet sound stays relatively quiet
	p.volume_db = vol_db + linear_to_db(clampf(Game.vol_sfx, 0.0001, 1.0))
	p.play()


# THE EFFECTS (audio/foley.gd). An export loads the ones tools/bake_music.gd
# baked into music/fx; the editor, or a build without the bake, makes them on a
# thread, or one a frame where there are none. Headless makes none until
# sound() asks for one.
var _fx_todo: Array = []
var _fx_thread: Thread
var _fx_stop := false


func _build_library() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_fx_todo = Foley.names()
	if music_baked:
		for n: String in _fx_todo.duplicate():
			var path := Foley.baked_path(n)
			if ResourceLoader.exists(path):
				lib[n] = load(path)
				_fx_todo.erase(n)
	if _fx_todo.is_empty():
		return
	# what the intro and the menus play first
	_fx_todo.sort_custom(func(a: String, b: String) -> bool:
		return int(a.begins_with("intro_") or a == "ui") > int(b.begins_with("intro_") or b == "ui"))
	if OS.has_feature("threads"):
		_fx_thread = Thread.new()
		_fx_thread.start(_fx_work.bind(_fx_todo), Thread.PRIORITY_LOW)
		_fx_todo = []


func _fx_work(todo: Array) -> void:
	for n: String in todo:
		if _fx_stop:
			return
		_fx_ready.call_deferred(n, Foley.make(n))


func _fx_ready(name: String, s: AudioStreamWAV) -> void:
	lib[name] = s


# one effect's stream, made now if it is not there yet; null for a name no
# recipe has
func sound(name: String) -> AudioStreamWAV:
	if not lib.has(name):
		if not Foley.RECIPES.has(name.get_slice("~", 0)):
			return null
		lib[name] = Foley.make(name)
	return lib[name]


# the walking dog's own bark
func bark(pitch := 1.0, vol_db := -6.0) -> void:
	play(bark_name(), pitch, vol_db)


func bark_name() -> String:
	return Game.dog_bark() if Game != null else "bark"
