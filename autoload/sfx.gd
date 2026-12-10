extends Node

# Procedural sound effects. Every sample is synthesised at startup from
# tones, sweeps and noise - there are no audio assets. A small pool of
# players lets sounds overlap. Autoloaded as `Sfx`, so it builds its
# library once and survives scene reloads.
#
# Synthesis uses a LOCAL RandomNumberGenerator so noise generation never
# touches the global seed (which the deterministic autowalk depends on).

const RATE := 22050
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
	if _music_thread != null:
		_music_job.cancel = true
		_music_thread.wait_to_finish()


func play(name: String, pitch := 1.0, vol_db := -6.0) -> void:
	if muted:
		return
	var s: AudioStreamWAV = lib.get(name)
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


func _build_library() -> void:
	lib["bark"] = _bark()
	lib["pickup"] = _coin(880.0, 1320.0, 0.10)
	lib["mark"] = _coin(500.0, 680.0, 0.09)
	lib["snack"] = _coin(640.0, 480.0, 0.10)
	lib["fetch"] = _coin(700.0, 1050.0, 0.15)
	lib["fling"] = _whoosh(0.30)
	lib["crack"] = _noiseburst(0.14, 34.0)
	lib["splash"] = _splash(0.28)
	lib["combo"] = _arp([660.0, 880.0, 1100.0, 1320.0], 0.055)
	lib["star"] = _arp([880.0, 1320.0, 1760.0], 0.11)
	lib["save"] = _arp([1046.0, 1568.0], 0.10)
	lib["ui"] = _tone(560.0, 0.05, 40.0, 0.35)
	# a dare: the count-in tick, the start, and how it ended
	lib["count"] = _tone(880.0, 0.09, 30.0, 0.45)
	lib["go"] = _arp([880.0, 1320.0], 0.07)
	lib["dare_won"] = _arp([784.0, 988.0, 1175.0, 1568.0], 0.08)
	lib["dare_lost"] = _arp([622.0, 523.0, 440.0, 330.0], 0.12)
	lib["tangle"] = _wobble(0.26)
	lib["hiss"] = _noiseburst(0.16, 22.0)
	lib["grunt"] = _grunt()
	lib["bell"] = _bell()
	lib["squawk"] = _squawk()
	# a paw going into mud: a short, low, wet suck
	lib["squelch"] = _squelch()
	# grass brushed through, and sand underfoot: short, soft noise
	lib["rustle"] = _noiseburst(0.20, 12.0)
	lib["grit"] = _noiseburst(0.07, 46.0)
	lib["intro_hook"] = _intro_hook()
	lib["intro_paws"] = _intro_paws()
	lib["intro_loop"] = _intro_loop()
	lib["intro_tap"] = _intro_tap()
	lib["intro_sigh"] = _intro_sigh()
	lib["intro_taut"] = _intro_taut()
	lib["intro_door"] = _intro_door()
	lib["whistle"] = _whistle()
	lib["roar"] = _noiseburst(0.5, 5.0)
	lib["ooooh"] = _ooooh()
	lib["groan"] = _noiseburst(0.7, 3.5)
	lib["hiss"] = _noiseburst(0.22, 9.0)
	lib["cracker"] = _noiseburst(0.09, 1.5)
	lib["whoop"] = _whoop()
	lib["drum"] = _noiseburst(0.08, 2.2)
	lib["snort"] = _noiseburst(0.18, 4.0)
	lib["gat_roar"] = _gat_roar()
	lib["gat_clang"] = _gat_clang()
	lib["gat_purr"] = _gat_purr()
	lib["mamut_trumpet"] = _mamut_trumpet()
	lib["van_horn"] = _van_horn()
	lib["chime"] = _chime()
	# El Metro: the doors' three falling notes, and a train in the tunnel
	lib["door_chime"] = _arp([784.0, 659.0, 523.0], 0.17)
	lib["train_rumble"] = _noiseburst(1.4, 1.8)
	lib["bleat"] = _bleat()
	lib["crossing_bell"] = _crossing_bell()
	# Sant Vicenç de Sarrià striking the hour (systems/sarria.gd)
	lib["church_bell"] = _church_bell()
	# La Molina: a snowball bursting, the groomer's diesel, a snow cannon spinning up
	lib["poof"] = _poof()
	lib["diesel"] = _diesel()
	lib["cannon_whir"] = _cannon_whir()
	lib["lion_roar"] = _lion_roar()
	lib["drac_click"] = _drac_click()
	lib["drac_jet"] = _drac_jet()
	lib["head_bump"] = _head_bump()
	# each dog's own bark (Game.DOGS' "bark"); "bark" itself is Millie's.
	# Built last, so the noise every sound above draws from the seeded rng is
	# as it always was.
	var ref := _rms_of(lib["bark"])
	lib["bark_tito"] = _loud_as(_bark_tito(), ref)
	# Pipa thin and short, Bruna fuller and lower than Millie
	lib["bark_pipa"] = _loud_as(_bark_samples(0.11, 600.0, 340.0, 0.10, 0.50, 0.30, 0.10), ref)
	lib["bark_bruna"] = _loud_as(_bark_samples(0.22, 300.0, 140.0, 0.55, 0.60, 0.16, 0.14), ref)
	lib["bark_mochi"] = _loud_as(_bark_mochi(), ref)
	# Perla a sharp terrier's double, Duna a hound's longer, higher yelp
	lib["bark_perla"] = _loud_as(_double_bark(0.075, 820.0, 540.0, 0.06, 0.035), ref)
	lib["bark_duna"] = _loud_as(_bark_samples(0.20, 640.0, 420.0, 0.18, 0.55, 0.18, 0.10), ref)


# the walking dog's own bark
func bark(pitch := 1.0, vol_db := -6.0) -> void:
	play(bark_name(), pitch, vol_db)


func bark_name() -> String:
	return Game.dog_bark() if Game != null else "bark"


func _pack(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s


func _ooooh() -> AudioStreamWAV:
	# the stadium leaning in: a low rise, not a note
	var dur := 0.7
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var f := lerpf(140.0, 280.0, t / dur)
		out[i] = sin(TAU * f * t) * sin(PI * t / dur) * 0.28
	return _pack(out)


func _whoop() -> AudioStreamWAV:
	# a police siren, one rising whoop, heard before the motorbike is
	var dur := 0.42
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var f := lerpf(620.0, 980.0, t / dur)
		out[i] = sin(TAU * f * t) * sin(PI * t / dur) * 0.22
	return _pack(out)


func _whistle() -> AudioStreamWAV:
	# a referee's pea: a high note with a fast wobble, from the stadium
	var dur := 0.34
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var f := 2100.0 + sin(t * 86.0) * 160.0
		out[i] = sin(TAU * f * t) * exp(-t * 2.4) * 0.32
	return _pack(out)


func _tone(freq: float, dur: float, decay: float, amp := 0.5) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var tone := sin(TAU * freq * t) * 0.78 + sin(TAU * freq * 2.0 * t) * 0.16 + sin(TAU * freq * 1.5 * t) * 0.06
		var atk := minf(1.0, float(i) / (0.002 * RATE))
		out[i] = tone * exp(-t * decay) * atk * amp
	return _pack(out)


func _coin(f0: float, f1: float, dur: float) -> AudioStreamWAV:
	# a two-note chime: tactile physical pickup with warm overtones
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var split := int(n * 0.35)
	for i in range(n):
		var t := float(i) / RATE
		var f := f0 if i < split else f1
		var tone := sin(TAU * f * t) * 0.68 + sin(TAU * f * 2.0 * t) * 0.22 + sin(TAU * f * 2.76 * t) * 0.10
		var atk := minf(1.0, float(i) / (0.003 * RATE))
		out[i] = tone * exp(-t * 11.0) * atk * 0.52
	return _pack(out)


func _bell() -> AudioStreamWAV:
	# a bike bell, rung twice: a bright strike with its clangy upper partial
	var per := int(0.13 * RATE)
	var out := PackedFloat32Array()
	out.resize(per * 2 + int(0.25 * RATE))
	for k in range(2):
		for i in range(out.size() - k * per):
			var t := float(i) / RATE
			var v := (sin(TAU * 2350.0 * t) + 0.45 * sin(TAU * 2350.0 * 2.76 * t)) * exp(-t * 14.0) * 0.32
			out[k * per + i] += v
	return _pack(out)


func _arp(freqs: Array, note: float) -> AudioStreamWAV:
	# an ascending arpeggio - musical chime combo with harmonic body
	var per := int(note * RATE)
	var out := PackedFloat32Array()
	out.resize(per * freqs.size())
	for k in range(freqs.size()):
		var f: float = freqs[k]
		for i in range(per):
			var t := float(i) / RATE
			var tone := sin(TAU * f * t) * 0.72 + sin(TAU * f * 2.0 * t) * 0.20 + sin(TAU * f * 3.0 * t) * 0.08
			var atk := minf(1.0, float(i) / (0.003 * RATE))
			out[k * per + i] = tone * exp(-t * 8.5) * atk * 0.52
	return _pack(out)


func _squelch() -> AudioStreamWAV:
	var dur := 0.14
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var noise := 0.0
	for i in range(n):
		var prog := float(i) / float(n)
		ph += TAU * lerpf(260.0, 120.0, prog) / RATE
		# filtered noise for the wet part, a falling tone for the suck
		noise = noise * 0.85 + (fmod(sin(float(i) * 12.9898) * 43758.5453, 1.0) - 0.5) * 0.15
		out[i] = (sin(ph) * 0.5 + noise * 1.6) * sin(PI * prog) * 0.35
	return _pack(out)


func _squawk() -> AudioStreamWAV:
	# a parakeet: a harsh up-and-down screech, clipped so it rasps
	var dur := 0.12
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in range(n):
		var prog := float(i) / float(n)
		ph += TAU * (1700.0 + sin(PI * prog) * 1100.0) / RATE
		out[i] = clampf(sin(ph) * 2.2, -1.0, 1.0) * sin(PI * prog) * 0.3
	return _pack(out)


func _bark() -> AudioStreamWAV:
	# a natural woof: chest resonance, vocal throat formants and breath grit
	var dur := 0.18
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var f := lerpf(380.0, 160.0, prog)
		var env := sin(PI * prog)  # swell in and out
		var chest := sin(TAU * (f * 0.5) * t) * 0.35
		var body := sin(TAU * f * t) * 0.55
		var bite := sin(TAU * f * 2.15 * t) * 0.18
		var grit := rng.randf_range(-0.12, 0.12) * (1.0 - prog * 0.5)
		out[i] = (body + chest + bite + grit) * env * 0.65
	return _pack(out)


# _bark's woof with its size: how long, where the pitch falls from and to,
# and how much chest, body, bite and breath it has
func _bark_samples(dur: float, f0: float, f1: float, chest_a: float, body_a: float, bite_a: float,
		grit_a: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var f := lerpf(f0, f1, prog)
		var env := sin(PI * prog)
		var chest := sin(TAU * (f * 0.5) * t) * chest_a
		var body := sin(TAU * f * t) * body_a
		var bite := sin(TAU * f * 2.15 * t) * bite_a
		var grit := rng.randf_range(-grit_a, grit_a) * (1.0 - prog * 0.5)
		out[i] = (body + chest + bite + grit) * env * 0.65
	return out


func _bark_tito() -> PackedFloat32Array:
	# a quick double yap, the second a touch higher
	var a := _bark_samples(0.065, 1050.0, 720.0, 0.0, 0.55, 0.30, 0.06)
	var b := _bark_samples(0.07, 1150.0, 780.0, 0.0, 0.55, 0.30, 0.06)
	var out := PackedFloat32Array()
	out.resize(a.size() + int(0.045 * RATE) + b.size())
	for i in range(a.size()):
		out[i] = a[i]
	var at := a.size() + int(0.045 * RATE)
	for i in range(b.size()):
		out[at + i] = b[i]
	return out


# two quick barks, the second a touch higher, `gap` seconds apart
func _double_bark(dur: float, f0: float, f1: float, bite: float, gap: float) -> PackedFloat32Array:
	var a := _bark_samples(dur, f0, f1, 0.05, 0.55, 0.30, bite)
	var b := _bark_samples(dur * 1.08, f0 * 1.08, f1 * 1.08, 0.05, 0.55, 0.30, bite)
	var out := PackedFloat32Array()
	out.resize(a.size() + int(gap * RATE) + b.size())
	for i in range(a.size()):
		out[i] = a[i]
	var at := a.size() + int(gap * RATE)
	for i in range(b.size()):
		out[at + i] = b[i]
	return out


func _bark_mochi() -> PackedFloat32Array:
	# a short low boof, rough in the throat, and a snort through the nose after
	var boof := _bark_samples(0.13, 210.0, 105.0, 0.65, 0.55, 0.08, 0.30)
	var gap := int(0.03 * RATE)
	var sn := int(0.09 * RATE)
	var out := PackedFloat32Array()
	out.resize(boof.size() + gap + sn)
	for i in range(boof.size()):
		out[i] = boof[i]
	var prev := 0.0
	for i in range(sn):
		var prog := float(i) / float(sn)
		prev = lerpf(prev, rng.randf_range(-1.0, 1.0), 0.35)
		out[boof.size() + gap + i] = prev * sin(PI * prog) * (0.6 + 0.4 * sin(TAU * 34.0 * prog)) * 0.5
	return out


static func _rms_of(s: AudioStreamWAV) -> float:
	var n := s.data.size() / 2
	var sum := 0.0
	for i in range(n):
		var v := float(s.data.decode_s16(i * 2)) / 32767.0
		sum += v * v
	return sqrt(sum / maxf(1.0, float(n)))


# scaled to the loudness of the reference: every dog barks as loud as Millie
func _loud_as(samples: PackedFloat32Array, ref_rms: float) -> AudioStreamWAV:
	var sum := 0.0
	for v in samples:
		sum += v * v
	var rms := sqrt(sum / maxf(1.0, float(samples.size())))
	var k := ref_rms / maxf(rms, 0.00001)
	for i in range(samples.size()):
		samples[i] *= k
	return _pack(samples)


func _grunt() -> AudioStreamWAV:
	# a boar: a low throaty rasp that pulses, two short snorts
	var dur := 0.34
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var pulse := maxf(0.0, sin(TAU * 2.9 * t)) # two snorts
		var f := lerpf(110.0, 80.0, prog)
		var rasp := rng.randf_range(-0.5, 0.5) * (0.5 + 0.5 * sin(TAU * 38.0 * t))
		out[i] = (sin(TAU * f * t) * 0.6 + rasp) * pulse * (1.0 - prog * 0.5) * 0.6
	return _pack(out)


func _whoosh(dur: float) -> AudioStreamWAV:
	# filtered noise that swells then fades - a fling/whip
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var prog := float(i) / n
		var env := sin(PI * prog)
		var raw := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw, 0.25)  # crude low-pass
		out[i] = prev * env * 0.5
	return _pack(out)


func _splash(dur: float) -> AudioStreamWAV:
	# a soft burst of low-passed noise with a quick decay
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var raw := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw, 0.15)
		out[i] = prev * exp(-t * 14.0) * 0.6
	return _pack(out)


func _noiseburst(dur: float, decay: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		out[i] = rng.randf_range(-1.0, 1.0) * exp(-t * decay) * 0.5
	return _pack(out)


func _wobble(dur: float) -> AudioStreamWAV:
	# a boingy pitch wobble - the tangle
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var f := 300.0 + sin(t * 40.0) * 120.0
		out[i] = sin(TAU * f * t) * exp(-t * 8.0) * 0.5
	return _pack(out)


func _hash_noise(i: int, salt: float) -> float:
	return fmod(sin((float(i) + salt) * 12.9898) * 43758.5453, 1.0) - 0.5


func _intro_hook() -> AudioStreamWAV:
	var dur := 0.12
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var tick := sin(TAU * 1400.0 * t) * exp(-t * 80.0) * 0.4
		ph += TAU * lerpf(420.0, 180.0, clampf(t / dur, 0.0, 1.0)) / RATE
		out[i] = tick + sin(ph) * exp(-t * 14.0) * 0.25
	return _pack(out)


func _intro_paws() -> AudioStreamWAV:
	var dur := 0.18
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var env := exp(-t * 60.0)
		if t >= 0.08:
			env += exp(-(t - 0.08) * 60.0)
		out[i] = _hash_noise(i, 3.0) * env * 0.45
	return _pack(out)


func _intro_loop() -> AudioStreamWAV:
	var dur := 0.16
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		out[i] = (sin(TAU * 180.0 * t) * 0.3 + _hash_noise(i, 9.0) * 0.2) * exp(-t * 18.0)
	return _pack(out)


func _intro_tap() -> AudioStreamWAV:
	var dur := 0.05
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		out[i] = _hash_noise(i, 1.0) * exp(-t * 90.0) * 0.5
	return _pack(out)


func _intro_sigh() -> AudioStreamWAV:
	var dur := 0.45
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var prog := float(i) / float(n)
		prev = lerpf(prev, _hash_noise(i, 5.0), 0.08)
		out[i] = prev * sin(PI * prog) * 0.35
	return _pack(out)


func _intro_taut() -> AudioStreamWAV:
	var dur := 0.28
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		out[i] = (sin(TAU * 110.0 * t) * 0.45 + sin(TAU * 220.0 * t) * 0.15) * exp(-t * 10.0)
	return _pack(out)


func _intro_door() -> AudioStreamWAV:
	var dur := 0.22
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var t := float(i) / RATE
		prev = lerpf(prev, _hash_noise(i, 7.0), 0.35)
		var latch := sin(TAU * 900.0 * t) * exp(-t * 70.0) * 0.35
		out[i] = latch + prev * exp(-t * 12.0) * 0.3
	return _pack(out)


func _gat_roar() -> AudioStreamWAV:
	# El Gat: a colossal bronze feline roar
	var dur := 0.95
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var env := sin(PI * minf(1.0, prog * 1.5)) * (1.0 - prog * 0.4)
		var f_growl := lerpf(95.0, 55.0, prog)
		var growl := (sin(TAU * f_growl * t) + 0.4 * sin(TAU * f_growl * 2.02 * t))
		var nz := rng.randf_range(-0.6, 0.6) * (0.6 + 0.4 * sin(TAU * 45.0 * t))
		prev = lerpf(prev, nz, 0.22)
		out[i] = (growl * 0.55 + prev * 0.45) * env * 0.70
	return _pack(out)


func _mamut_trumpet() -> AudioStreamWAV:
	# El Mamut: a brassy elephant trumpet, a rising blare that cracks at the top
	var dur := 1.05
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var prev := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var f := lerpf(330.0, 620.0, minf(prog * 2.2, 1.0)) - maxf(0.0, prog - 0.6) * 300.0
		f += sin(TAU * 7.0 * t) * 18.0
		ph += TAU * f / RATE
		# a rough, reedy tone: a clipped stack of harmonics
		var v := sin(ph) + 0.6 * sin(ph * 2.0) + 0.4 * sin(ph * 3.0) + 0.25 * sin(ph * 4.0)
		v = clampf(v * 0.9, -1.0, 1.0)
		var nz := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, nz, 0.3)
		var env := minf(1.0, prog * 10.0) * (1.0 - prog * 0.55) * (1.0 - smoothstep(0.85, 1.0, prog))
		out[i] = (v * 0.75 + prev * 0.25) * env * 0.55
	return _pack(out)


func _gat_clang() -> AudioStreamWAV:
	# massive bronze statue impact / clothesline trip
	var dur := 0.85
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var v := sin(TAU * 180.0 * t) * 0.50 + sin(TAU * 432.0 * t) * 0.32 + sin(TAU * 875.0 * t) * 0.18 + sin(TAU * 1420.0 * t) * 0.10
		var atk := minf(1.0, float(i) / (0.002 * RATE))
		out[i] = v * exp(-t * 6.5) * atk * 0.68
	return _pack(out)


func _gat_purr() -> AudioStreamWAV:
	# deep satisfied bronze statue purr engine
	var dur := 1.2
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var mod := sin(TAU * 26.0 * t) * 0.5 + 0.5
		var rumble := sin(TAU * 52.0 * t) * 0.5 + sin(TAU * 104.0 * t) * 0.3
		var breath := rng.randf_range(-0.15, 0.15)
		out[i] = (rumble + breath) * mod * 0.45
	return _pack(out)


func _van_horn() -> AudioStreamWAV:
	# A goofy cartoon van horn: a brassy two-tone "beep-beep!"
	var dur := 0.26
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var env := sin(PI * t / dur)
		var s := 0.5 * sin(TAU * 440.0 * t) + 0.35 * sin(TAU * 554.37 * t) + 0.15 * sin(TAU * 880.0 * t)
		out[i] = s * env * 0.35
	return _pack(out)


func _church_bell() -> AudioStreamWAV:
	# a big bronze bell struck once: the hum, the strike note and its minor
	# third, quint and nominal, each with its own decay, so the strike is
	# bright and the hum is what hangs in the air after it
	var dur := 2.6
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var f0 := 196.0
	var partials := [[0.5, 0.55, 0.9], [1.0, 0.60, 1.6], [1.2, 0.34, 2.2], [1.5, 0.22, 2.8], [2.0, 0.30, 3.4], [2.67, 0.12, 5.0]]
	for i in range(n):
		var t := float(i) / RATE
		var v := 0.0
		for pt: Array in partials:
			v += sin(TAU * f0 * float(pt[0]) * t) * float(pt[1]) * exp(-t * float(pt[2]))
		var atk := minf(1.0, float(i) / (0.002 * RATE))
		out[i] = v * atk * 0.36
	return _pack(out)


func _chime() -> AudioStreamWAV:
	# an airport public announcement chime: three gentle bell notes
	var freqs := [587.33, 440.0, 659.25]
	var per := int(0.18 * RATE)
	var out := PackedFloat32Array()
	out.resize(per * freqs.size() + int(0.35 * RATE))
	for k in range(freqs.size()):
		var f: float = freqs[k]
		var offset := k * per
		for i in range(out.size() - offset):
			var t := float(i) / RATE
			var tone := sin(TAU * f * t) * 0.75 + sin(TAU * f * 2.0 * t) * 0.2 + sin(TAU * f * 3.0 * t) * 0.05
			out[offset + i] += tone * exp(-t * 7.5) * 0.32
	return _pack(out)


func _bleat() -> AudioStreamWAV:
	# a wild goat bleat / snort: raspy nasal fundamental with vibrato
	var n := int(0.35 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var vib := sin(TAU * 14.0 * t) * 18.0
		var f := 290.0 + vib
		var tone := sin(TAU * f * t) * 0.45 + sin(TAU * f * 2.0 * t) * 0.30 + sin(TAU * f * 3.0 * t) * 0.15 + sin(TAU * f * 4.0 * t) * 0.10
		var env := sin(PI * clampf(t / 0.35, 0.0, 1.0))
		out[i] = tone * env * 0.55
	return _pack(out)


func _crossing_bell() -> AudioStreamWAV:
	# funicular railway crossing bell: two resonant clangs (660 Hz & 880 Hz)
	var per := int(0.18 * RATE)
	var out := PackedFloat32Array()
	out.resize(per * 2 + int(0.3 * RATE))
	var freqs := [660.0, 880.0]
	for k in range(2):
		var f: float = freqs[k]
		for i in range(out.size() - k * per):
			var t := float(i) / RATE
			var v := (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.4 * t) + 0.15 * sin(TAU * f * 3.8 * t)) * exp(-t * 10.0) * 0.35
			out[k * per + i] += v
	return _pack(out)


func _lion_roar() -> AudioStreamWAV:
	# Els Lleons: two bronze lions roaring, a resonant bronze feline blast
	var dur := 0.88
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var env := sin(PI * minf(1.0, prog * 1.8)) * (1.0 - prog * 0.35)
		var f := lerpf(120.0, 70.0, prog)
		var tone := sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.01 * t) + 0.2 * sin(TAU * f * 3.03 * t)
		var nz := rng.randf_range(-0.5, 0.5) * (0.7 + 0.3 * sin(TAU * 35.0 * t))
		prev = lerpf(prev, nz, 0.25)
		out[i] = (tone * 0.58 + prev * 0.42) * env * 0.75
	return _pack(out)


func _head_bump() -> AudioStreamWAV:
	# Els Lleons head collision: a massive bronze impact with metallic chime
	var dur := 1.10
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var env := exp(-t * 4.5)
		var clash := rng.randf_range(-0.8, 0.8) * exp(-t * 28.0)
		var gong := (sin(TAU * 180.0 * t) * 0.5 + sin(TAU * 342.0 * t) * 0.3 + sin(TAU * 516.0 * t) * 0.2)
		out[i] = (clash * 0.6 + gong * 0.7) * env * 0.85
	return _pack(out)


func _drac_click() -> AudioStreamWAV:
	# El Drac: sharp ceramic trencadís tile click / chink
	var dur := 0.14
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t := float(i) / RATE
		var v := sin(TAU * 2200.0 * t) * 0.55 + sin(TAU * 3450.0 * t) * 0.30 + sin(TAU * 4800.0 * t) * 0.15
		var nz := rng.randf_range(-1.0, 1.0) * exp(-t * 90.0)
		var atk := minf(1.0, float(i) / (0.001 * RATE))
		out[i] = (v * 0.8 + nz * 0.2) * exp(-t * 32.0) * atk * 0.7
	return _pack(out)


func _drac_jet() -> AudioStreamWAV:
	# El Drac: airy fountain water jet burst
	var dur := 0.65
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var prog := t / dur
		var nz := rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, nz, 0.45)
		var tone := sin(TAU * (380.0 + sin(TAU * 12.0 * t) * 60.0) * t) * 0.2
		var env := minf(1.0, prog * 15.0) * (1.0 - smoothstep(0.6, 1.0, prog))
		out[i] = (prev * 0.8 + tone) * env * 0.6
	return _pack(out)


func _poof() -> AudioStreamWAV:
	# a snowball bursting: a soft low thud of noise, smoothed so it is powder
	# and not grit
	var n := int(0.32 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in range(n):
		var t := float(i) / RATE
		lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.08
		out[i] = (lp * 2.2 + sin(TAU * 70.0 * t) * 0.35) * exp(-t * 11.0) * 0.6
	return _pack(out)


func _diesel() -> AudioStreamWAV:
	# the groomer's engine revving: a chugging low pulse that climbs
	var n := int(0.9 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var f := 34.0 + 30.0 * minf(t / 0.6, 1.0)
		ph += TAU * f / RATE
		var chug := 0.5 + 0.5 * signf(sin(ph))
		var tone := sin(ph * 2.0) * 0.4 + sin(ph * 3.0) * 0.2 + rng.randf_range(-1.0, 1.0) * 0.25 * chug
		var env := minf(t / 0.05, 1.0) * (1.0 - smoothstep(0.7, 0.9, t))
		out[i] = tone * chug * env * 0.5
	return _pack(out)


func _cannon_whir() -> AudioStreamWAV:
	# a snow cannon's fan spinning up: a rising whine over a breathy hiss
	var n := int(0.8 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / RATE
		var f := 180.0 + 520.0 * (t / 0.8)
		ph += TAU * f / RATE
		var env := minf(t / 0.1, 1.0) * (1.0 - smoothstep(0.65, 0.8, t))
		out[i] = (sin(ph) * 0.25 + rng.randf_range(-1.0, 1.0) * 0.18 * (t / 0.8)) * env * 0.5
	return _pack(out)
