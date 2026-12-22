extends SceneTree

# The sound effects (audio/foley.gd): every sound the game asks for exists,
# and none of them is harsh, clipped or clicks. "bump", "creak", "pop" and
# "prize" were played for months and had no sound, and a dozen others were
# plain white noise.

var fails := 0
var checks := 0

# where a sound is named: played, handed to a module's own helper, a film's cue
# ([time, "name", pitch, dB]), a chase's, or a walk's moment
const NAMED := [
	'\\.play\\(\\s*"([a-z_]+)"', '\\.play\\("[a-z_]+" if [^"]*else "([a-z_]+)"', '_sfx\\((?:m, )?"([a-z_]+)"', '(?:freed|jammed)_sfx": "([a-z_]+)"', '(?:freed|jammed)_sfx", "([a-z_]+)"',
	'\\[[A-Z0-9_.+* ]+, "([a-z_]+)", [0-9.]+, -?[0-9.]+\\]',
]
const HARSH_HZ := 3000.0
# how much of a sound may lie above it; a hiss is a hiss
const HARSH := {"hiss": 0.65}
const HARSH_MOST := 0.36


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
		print("FAIL: ", what)


func _run() -> void:
	var named := {}
	for dir: String in ["res://", "res://autoload", "res://entities", "res://systems", "res://hud", "res://intro", "res://world"]:
		for f: String in DirAccess.get_files_at(dir):
			if f.ends_with(".gd"):
				_scan(dir.path_join(f), named)
	var moods: Dictionary = load("res://systems/walk_moods.gd").MOMENTS
	for lv: String in moods:
		if String(moods[lv][2]) != "":
			named[String(moods[lv][2])] = "systems/walk_moods.gd (%s)" % lv
	for d: String in root.get_node("Game").DOG_KEYS:
		named[root.get_node("Game").dog_bark(d)] = "Game.DOGS (%s)" % d
	_check(named.size() > 50, "the scan finds the sounds (%d)" % named.size())
	for n: String in named:
		_check(Foley.RECIPES.has(n), "%s, played in %s, has a recipe" % [n, named[n]])
	for n: String in Foley.RECIPES:
		_check(named.has(n), "%s is played somewhere" % n)

	for n: String in Foley.names():
		_listen(n)
	_check(Foley.make("bump").data == Foley.make("bump").data, "a sound is the same every time")
	_check(Foley.make("bark").data != Foley.make("bark~1").data, "and its takes are not each other")
	print("foley: %d checks, %d failures" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _scan(path: String, named: Dictionary) -> void:
	var src := FileAccess.get_file_as_string(path)
	for pat: String in NAMED:
		var re := RegEx.create_from_string(pat)
		for hit: RegExMatch in re.search_all(src):
			named[hit.get_string(1)] = path.trim_prefix("res://")


func _listen(n: String) -> void:
	var s: AudioStreamWAV = Foley.make(n)
	var x := PackedFloat32Array()
	x.resize(s.data.size() / 2)
	var peak := 0.0
	var all := 0.0
	for i in range(x.size()):
		x[i] = float(s.data.decode_s16(i * 2)) / 32767.0
		peak = maxf(peak, absf(x[i]))
		all += x[i] * x[i]
	var sec := float(x.size()) / Foley.RATE
	_check(sec > 0.05 and sec < 3.4, "%s lasts %.2f s" % [n, sec])
	_check(peak > 0.12 and peak < 0.995, "%s peaks at %.2f: heard, and not clipped" % [n, peak])
	_check(absf(x[0]) < 0.05 and absf(x[-1]) < 0.01, "%s starts and ends quiet, without a click" % n)
	var top := 0.0
	for v in Foley._high(x, HARSH_HZ):
		top += v * v
	var share := top / maxf(all, 0.00001)
	_check(share < float(HARSH.get(n, HARSH_MOST)), "%s is not harsh (%.2f of it above %d Hz)" % [n, share, HARSH_HZ])
