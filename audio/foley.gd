class_name Foley
extends RefCounted

# THE SOUND EFFECTS, made from what makes them.
#
# Every bump used to be the same burst of white noise, played at up to twice
# its speed, and a bark was a falling tone. A noise source and a sine on their
# own read as a broken radio. So here a sound is a source going through a
# body:
#   - a thing that is struck rings at its own partials, the high ones dying
#     first (_modes), and the blow itself is a short dull thump (_thump);
#   - a throat is a buzz and a breath through the resonances of a mouth that
#     opens and shuts (_voice): barks, bleats, roars and crowds;
#   - air, water, cloth and gravel are noise with its band chosen (_band), in
#     grains where the real thing is grains (_grains).
# Raw noise never leaves this file unfiltered: tests/test_foley.gd measures how
# much of each sound lies in the band that hurts.
#
# Each recipe is seeded by its name, so a sound is the same every time. They
# take a second or two to make, so an export plays the ones tools/bake_music.gd
# baked into music/fx; the editor makes them on a thread (autoload/sfx.gd).

const RATE := 32000
const BAKED_DIR := "res://music/fx"

# name -> [recipe, how loud its loudest 50 ms is]
const RECIPES := {
	# her and the other dogs
	"bark": ["bark", 0.30], "bark_pipa": ["bark_pipa", 0.30], "bark_bruna": ["bark_bruna", 0.30],
	"bark_mochi": ["bark_mochi", 0.30], "bark_tito": ["bark_tito", 0.30], "bark_perla": ["bark_perla", 0.30],
	"bark_duna": ["bark_duna", 0.30], "snort": ["snort", 0.20], "grunt": ["grunt", 0.26],
	# good things
	"pickup": ["pickup", 0.17], "mark": ["mark", 0.17], "snack": ["snack", 0.22], "fetch": ["fetch", 0.17],
	"prize": ["prize", 0.17],
	"boop": ["boop", 0.19], "combo": ["combo", 0.16], "star": ["star", 0.17], "save": ["save", 0.17],
	"ui": ["ui", 0.13], "count": ["count", 0.17], "go": ["go", 0.17],
	"dare_won": ["dare_won", 0.17], "dare_lost": ["dare_lost", 0.16],
	# blows, from a shoulder to a statue
	"bump": ["bump", 0.27], "thud": ["thud", 0.30], "stone": ["stone", 0.30], "crash": ["crash", 0.27],
	"drum": ["drum", 0.32], "slap": ["slap", 0.24], "clatter": ["clatter", 0.20], "clink": ["clink", 0.16],
	"clack": ["clack", 0.20], "crack": ["crack", 0.22], "drill": ["drill", 0.24], "pop": ["pop", 0.20],
	"creak": ["creak", 0.17], "gat_clang": ["gat_clang", 0.28], "head_bump": ["head_bump", 0.30],
	"drac_click": ["drac_click", 0.18], "poof": ["poof", 0.24], "cracker": ["cracker", 0.27],
	# the leash, air, water and what is underfoot
	"tangle": ["tangle", 0.20], "fling": ["fling", 0.20], "splash": ["splash", 0.22], "squelch": ["squelch", 0.20],
	"hiss": ["hiss", 0.14], "rustle": ["rustle", 0.13], "grit": ["grit", 0.12], "wind": ["wind", 0.17], "drac_jet": ["drac_jet", 0.20],
	# the street
	"bell": ["bell", 0.16], "squawk": ["squawk", 0.14], "whistle": ["whistle", 0.14], "whoop": ["whoop", 0.17], "whoa": ["whoa", 0.22],
	"van_horn": ["van_horn", 0.18], "chime": ["chime", 0.17], "door_chime": ["door_chime", 0.17],
	"crossing_bell": ["crossing_bell", 0.18], "church_bell": ["church_bell", 0.22], "bleat": ["bleat", 0.22],
	"train_rumble": ["train_rumble", 0.24], "rumble": ["rumble", 0.24], "diesel": ["diesel", 0.24], "cannon_whir": ["cannon_whir", 0.18],
	"ooooh": ["ooooh", 0.20], "groan": ["groan", 0.20], "roar": ["roar", 0.22],
	# statues that move
	"gat_roar": ["gat_roar", 0.32], "gat_purr": ["gat_purr", 0.22], "lion_roar": ["lion_roar", 0.32],
	"mamut_trumpet": ["mamut_trumpet", 0.28], "strain": ["strain", 0.22],
	# the films
	"intro_hook": ["intro_hook", 0.18], "intro_paws": ["intro_paws", 0.16], "intro_loop": ["intro_loop", 0.20],
	"intro_tap": ["intro_tap", 0.18], "intro_sigh": ["intro_sigh", 0.14], "intro_taut": ["intro_taut", 0.20],
	"intro_door": ["intro_door", 0.22],
}


# The sounds heard most come in a few takes, no two the same: the first is the
# plain name, the others "bark~1", "bark~2".
const TAKES := {"bark": 3, "bark_pipa": 3, "bark_bruna": 3, "bark_mochi": 3, "bark_tito": 3, "bark_perla": 3,
	"bark_duna": 3, "bump": 3, "thud": 2, "stone": 2}


static func names() -> Array:
	var out: Array = []
	for n: String in RECIPES:
		out.append(n)
		for k in range(1, int(TAKES.get(n, 1))):
			out.append("%s~%d" % [n, k])
	return out


static func take(name: String, k: int) -> String:
	return name if k == 0 else "%s~%d" % [name, k]


static func baked_path(name: String) -> String:
	return "%s/%s.res" % [BAKED_DIR, name.replace("~", "_take")]


static func make(name: String) -> AudioStreamWAV:
	var f := Foley.new()
	f._rng.seed = name.hash()
	var recipe: Array = RECIPES[name.get_slice("~", 0)]
	var out: PackedFloat32Array = f.call("_" + String(recipe[0]))
	return _pack(_settle(out, float(recipe[1])))


# --- the bench: buffers, filters and bodies ------------------------------------

var _rng := RandomNumberGenerator.new()


static func _buf(sec: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(sec * RATE))
	return b


# `x` mixed into `out` from `at` seconds
static func _add(out: PackedFloat32Array, x: PackedFloat32Array, at := 0.0, gain := 1.0) -> PackedFloat32Array:
	var o := int(at * RATE)
	var n := mini(x.size(), out.size() - o)
	# its last four milliseconds fade, or a tail cut short ticks
	var tail := float(RATE) * 0.004
	for i in range(n):
		out[o + i] += x[i] * gain * minf(1.0, float(n - i) / tail)
	return out


func _noise(sec: float) -> PackedFloat32Array:
	var b := _buf(sec)
	for i in range(b.size()):
		b[i] = _rng.randf_range(-1.0, 1.0)
	return b


# A state-variable filter over `x`, its centre sliding from f0 to f1: mode 0
# low-pass, 1 band-pass, 2 high-pass.
static func _filter(x: PackedFloat32Array, f0: float, f1: float, q: float, mode: int) -> PackedFloat32Array:
	var n := x.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var ic1 := 0.0
	var ic2 := 0.0
	var k := 1.0 / q
	var g := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var a3 := 0.0
	for i in range(n):
		if i % 32 == 0:
			var f := f0 * pow(f1 / f0, float(i) / float(n))
			g = tan(PI * minf(f, RATE * 0.45) / RATE)
			a1 = 1.0 / (1.0 + g * (g + k))
			a2 = g * a1
			a3 = g * a2
		var v3 := x[i] - ic2
		var v1 := a1 * ic1 + a2 * v3
		var v2 := ic2 + a2 * ic1 + a3 * v3
		ic1 = 2.0 * v1 - ic1
		ic2 = 2.0 * v2 - ic2
		match mode:
			0: out[i] = v2
			1: out[i] = v1 * k
			_: out[i] = x[i] - k * v1 - v2
	return out


static func _low(x: PackedFloat32Array, f0: float, f1 := 0.0, q := 0.7) -> PackedFloat32Array:
	return _filter(x, f0, f1 if f1 > 0.0 else f0, q, 0)


static func _band(x: PackedFloat32Array, f0: float, f1 := 0.0, q := 1.0) -> PackedFloat32Array:
	return _filter(x, f0, f1 if f1 > 0.0 else f0, q, 1)


static func _high(x: PackedFloat32Array, f0: float) -> PackedFloat32Array:
	return _filter(x, f0, f0, 0.7, 2)


# A blow's shape: up in `rise` seconds, down by e every 1/`fall`.
static func _hit(x: PackedFloat32Array, fall: float, rise := 0.002) -> PackedFloat32Array:
	for i in range(x.size()):
		var t := float(i) / RATE
		x[i] *= minf(1.0, t / rise) * exp(-t * fall)
	return x


# A breath's shape: a rounded swell, its top at `peak` of the way through.
static func _swell(x: PackedFloat32Array, peak := 0.4) -> PackedFloat32Array:
	var n := float(x.size())
	for i in range(x.size()):
		var u := float(i) / n
		var v := u / peak if u < peak else (1.0 - u) / (1.0 - peak)
		x[i] *= v * v * (3.0 - 2.0 * v)
	return x


# A struck thing: each partial [frequency, how strong, how fast it dies]. The
# blow takes a millisecond or two, or the start is a click.
static func _modes(sec: float, partials: Array, rise := 0.0015) -> PackedFloat32Array:
	var out := _buf(sec)
	for p: Array in partials:
		var w := TAU * float(p[0]) / RATE
		var amp := float(p[1])
		var fall := float(p[2])
		# a rotating pair instead of a sine a sample: the same tone, cheaper
		var c := cos(w)
		var s := sin(w)
		var re := 1.0
		var im := 0.0
		var damp := exp(-fall / RATE)
		var e := amp
		for i in range(out.size()):
			var t := float(i) / RATE
			out[i] += im * e * minf(1.0, t / rise)
			var nr := re * c - im * s
			im = re * s + im * c
			re = nr
			e *= damp
	return out


# Something with weight landing: a low note that drops as it gives.
static func _thump(sec: float, f0: float, f1: float, fall: float) -> PackedFloat32Array:
	var out := _buf(sec)
	var ph := 0.0
	for i in range(out.size()):
		var t := float(i) / RATE
		ph += TAU * (f1 + (f0 - f1) * exp(-t * 34.0)) / RATE
		out[i] = sin(ph) * minf(1.0, t / 0.003) * exp(-t * fall)
	return out


# Many small knocks at random, thinning out: gravel, leaves, crumbs, embers.
func _grains(sec: float, count: int, f_lo: float, f_hi: float, len_ms: float, thin := 1.6) -> PackedFloat32Array:
	var out := _buf(sec)
	for k in range(count):
		var at := pow(_rng.randf(), thin) * maxf(0.0, sec - len_ms * 0.004)
		var f := f_lo * pow(f_hi / f_lo, _rng.randf())
		var g := _hit(_noise(len_ms * 0.004), 1000.0 / len_ms, 0.0008)
		_add(out, _band(g, f, 0.0, 1.6), at, _rng.randf_range(0.35, 1.0))
	return out


# Rounded off at the top, the way a loud thing is.
static func _drive(x: PackedFloat32Array, k: float) -> PackedFloat32Array:
	for i in range(x.size()):
		x[i] = tanh(x[i] * k)
	return x


# The street round a sound: a few dull echoes off the walls. Nothing outdoors
# stops dead.
static func _room(x: PackedFloat32Array, wet := 0.22, size := 1.0) -> PackedFloat32Array:
	var out := x.duplicate()
	out.resize(x.size() + int(0.16 * size * RATE))
	var dull := _low(x, 1800.0)
	for tap: Array in [[0.013, 0.55], [0.021, -0.45], [0.034, 0.38], [0.049, -0.28], [0.067, 0.2], [0.094, -0.13], [0.125, 0.08]]:
		_add(out, dull, float(tap[0]) * size, float(tap[1]) * wet)
	return out


# A throat. `pitch` and the three formants are read off keys: [[u, value], ...]
# with u from 0 to 1 through the sound. `breath` is how much air is in it,
# `rough` how much the pitch wavers, `growl` how much every other pulse drops
# out, which is what makes a big throat rattle.
func _voice(sec: float, pitch: Array, formants: Array, breath: float, rough: float, growl := 0.0) -> PackedFloat32Array:
	var n := int(sec * RATE)
	var src := _buf(sec)
	var ph := 0.0
	var wob := 0.0
	var air := 0.0
	var pulse := 0
	var lean := 1.0
	for i in range(n):
		var u := float(i) / float(n)
		wob = lerpf(wob, _rng.randf_range(-1.0, 1.0), 0.012)
		ph += _key(pitch, u) * (1.0 + wob * rough * 9.0) / RATE
		if ph >= 1.0:
			ph -= 1.0
			pulse += 1
			lean = 1.0 - (growl if pulse % 2 == 1 else 0.0) - _rng.randf() * rough * 1.5
		# the cords: open slowly, snap shut
		var open := ph / 0.62
		var glot := (open * open * (3.0 - 2.0 * open) if open < 1.0 else maxf(0.0, 1.0 - (ph - 0.62) / 0.10)) * lean
		air = lerpf(air, _rng.randf_range(-1.0, 1.0), 0.55)
		src[i] = (glot - 0.42) + air * breath * (0.35 + 0.65 * glot)
	# the lips throw the high end forward
	var prev := 0.0
	for i in range(n):
		var s := src[i]
		src[i] = s - prev * 0.93
		prev = s
	var out := _buf(sec)
	for f: Array in formants:
		_add(out, _formant(src, f[0], float(f[1])), 0.0, float(f[2]))
	return out


# one resonance of a mouth, following its keys
static func _formant(x: PackedFloat32Array, keys: Array, width: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(x.size())
	var y1 := 0.0
	var y2 := 0.0
	var r := exp(-PI * width / RATE)
	var c := 0.0
	var g := 0.0
	for i in range(x.size()):
		if i % 32 == 0:
			var f := _key(keys, float(i) / float(x.size()))
			c = 2.0 * r * cos(TAU * f / RATE)
			g = (1.0 - r) * 2.0
		var y := x[i] * g + c * y1 - r * r * y2
		y2 = y1
		y1 = y
		out[i] = y
	return out


static func _key(keys: Array, u: float) -> float:
	for k in range(1, keys.size()):
		if u <= float(keys[k][0]):
			var a: Array = keys[k - 1]
			var b: Array = keys[k]
			return lerpf(float(a[1]), float(b[1]), smoothstep(float(a[0]), float(b[0]), u))
	return float(keys[-1][1])


# as loud as asked (its loudest 50 ms), nothing below hearing, and no click at
# either end
static func _settle(x: PackedFloat32Array, loud: float) -> PackedFloat32Array:
	x = _high(x, 45.0)
	var win := int(0.05 * RATE)
	var sum := 0.0
	var most := 0.0
	for i in range(x.size()):
		sum += x[i] * x[i]
		if i >= win:
			sum -= x[i - win] * x[i - win]
		most = maxf(most, sum)
	var k := loud / maxf(sqrt(most / float(win)), 0.00001)
	var fade := int(0.012 * RATE)
	for i in range(x.size()):
		# peaks bend instead of clipping
		var v := x[i] * k
		if absf(v) > 0.7:
			v = signf(v) * (0.7 + 0.28 * tanh((absf(v) - 0.7) / 0.28))
		x[i] = v * minf(1.0, float(x.size() - 1 - i) / float(fade))
	return x


static func _pack(x: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(x.size() * 2)
	for i in range(x.size()):
		bytes.encode_s16(i * 2, int(clampf(x[i], -1.0, 1.0) * 32767.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	return s


# --- dogs ----------------------------------------------------------------------

# One woof, "rr-WOFF". The jaw is nearly shut on a short growl, the pitch jumps
# as it opens into the loud part, and it shuts again as the pitch falls, with a
# puff of air left over, all in about a fifth of a second. `f` is the top of
# the pitch, `mouth` the size of the head (1 is Millie; smaller is a bigger
# dog), `breath` how much air.
func _woof(f: float, sec: float, mouth: float, breath: float, rough := 0.05, growl := 0.12) -> PackedFloat32Array:
	var v := _voice(sec,
		[[0.0, f * 0.45], [0.10, f * 0.62], [0.24, f], [0.48, f * 0.92], [1.0, f * 0.45]],
		[
			[[[0.0, 430.0 * mouth], [0.26, 1020.0 * mouth], [0.55, 900.0 * mouth], [1.0, 430.0 * mouth]], 170.0, 0.80],
			[[[0.0, 1050.0 * mouth], [0.28, 1780.0 * mouth], [0.6, 1540.0 * mouth], [1.0, 1000.0 * mouth]], 230.0, 1.15],
			[[[0.0, 2500.0 * mouth], [0.3, 2950.0 * mouth], [1.0, 2500.0 * mouth]], 340.0, 0.75],
			[[[0.0, 3900.0 * mouth], [1.0, 3700.0 * mouth]], 520.0, 0.32],
		], breath, rough, growl)
	for i in range(v.size()):
		var u := float(i) / float(v.size())
		var open := smoothstep(0.08, 0.20, u)
		v[i] *= smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.42, 1.0, u)) * lerpf(0.30, 1.0, open)
	v = _drive(v, 2.0)
	var out := _buf(sec + 0.07)
	_add(out, v)
	# a little chest, and the "ff"
	_add(out, _thump(sec * 0.7, f * 0.40, f * 0.26, 14.0), sec * 0.12, 0.10 / maxf(mouth, 0.6))
	_add(out, _swell(_band(_noise(0.13), 1700.0 * mouth, 900.0 * mouth, 0.8), 0.25), sec * 0.72, 0.28 * breath)
	return out


func _barks(list: Array) -> PackedFloat32Array:
	var sec := 0.0
	for b: Array in list:
		sec = maxf(sec, float(b[0]) + float(b[2]) + 0.07)
	var out := _buf(sec)
	# each take at its own pitch and length, as a dog's are
	var mood := _rng.randf_range(0.94, 1.06)
	for b: Array in list:
		_add(out, _woof(float(b[1]) * mood, float(b[2]) * _rng.randf_range(0.92, 1.0), b[3], b[4], b[5] if b.size() > 5 else 0.05, b[6] if b.size() > 6 else 0.12), b[0])
	return _room(out, 0.30)


# [when, top of the pitch, seconds, head, breath, rough, growl]
func _bark() -> PackedFloat32Array:
	return _barks([[0.0, 560.0, 0.21, 1.0, 0.34]])


func _bark_pipa() -> PackedFloat32Array:
	return _barks([[0.0, 900.0, 0.14, 1.28, 0.26, 0.04, 0.05]])


func _bark_bruna() -> PackedFloat32Array:
	return _barks([[0.0, 330.0, 0.27, 0.78, 0.42, 0.06, 0.26]])


# a boof through a flat nose, and the snuffle after it
func _bark_mochi() -> PackedFloat32Array:
	var out := _barks([[0.0, 300.0, 0.17, 0.90, 0.62, 0.10, 0.30]])
	out.resize(maxi(out.size(), int(0.36 * RATE)))
	return _add(out, _snuffle(0.13), 0.20, 0.45)


func _bark_tito() -> PackedFloat32Array:
	return _barks([[0.0, 1080.0, 0.10, 1.42, 0.22, 0.04, 0.0], [0.15, 1160.0, 0.11, 1.42, 0.22, 0.04, 0.0]])


func _bark_perla() -> PackedFloat32Array:
	return _barks([[0.0, 820.0, 0.115, 1.22, 0.30, 0.05, 0.08], [0.165, 880.0, 0.125, 1.22, 0.30, 0.05, 0.08]])


func _bark_duna() -> PackedFloat32Array:
	return _barks([[0.0, 640.0, 0.30, 0.98, 0.28, 0.04, 0.05]])


# air through a wet nose
func _snuffle(sec: float) -> PackedFloat32Array:
	var x := _noise(sec)
	for i in range(x.size()):
		var t := float(i) / RATE
		x[i] *= 0.35 + 0.65 * absf(sin(TAU * 21.0 * t + 1.6 * sin(TAU * 7.0 * t)))
	var out := _band(x, 520.0, 400.0, 1.4)
	_add(out, _band(x, 1500.0, 1150.0, 2.0), 0.0, 0.5)
	return _swell(out, 0.3)


func _snort() -> PackedFloat32Array:
	return _room(_snuffle(0.20), 0.15)


# a boar: two grunts from low in the throat
func _grunt() -> PackedFloat32Array:
	var out := _buf(0.44)
	for g: Array in [[0.0, 118.0, 0.17], [0.21, 104.0, 0.20]]:
		var v := _voice(g[2], [[0.0, g[1] * 0.8], [0.3, g[1]], [1.0, g[1] * 0.7]],
			[[[[0.0, 380.0], [0.4, 560.0], [1.0, 360.0]], 120.0, 1.0], [[[0.0, 980.0], [1.0, 820.0]], 200.0, 0.5],
			[[[0.0, 2100.0], [1.0, 1900.0]], 420.0, 0.12]], 0.75, 0.10, 0.4)
		_add(out, _swell(v, 0.3), g[0])
		_add(out, _snuffle(g[2]), g[0], 0.20)
	return _room(out, 0.2)


# --- good things: small wooden bars, struck soft --------------------------------

# a note on a kalimba: the bar, its octave, and the knock of the thumb
func _pluck(f: float, sec: float, bright := 1.0) -> PackedFloat32Array:
	var ring := clampf(f / 150.0, 3.5, 9.0)
	var out := _modes(sec, [
		[f, 1.0, ring], [f * 2.003, 0.20 * bright, ring * 1.7], [f * 3.93, 0.10 * bright, ring * 5.0],
		[f * 6.2, 0.035 * bright, ring * 9.0],
	], 0.0025)
	return _add(out, _hit(_band(_noise(0.02), minf(f * 1.4, 2200.0), 0.0, 0.9), 220.0), 0.0, 0.22)


func _tune(notes: Array, step: float, tail: float, bright := 1.0) -> PackedFloat32Array:
	var out := _buf(step * float(notes.size() - 1) + tail)
	for i in range(notes.size()):
		_add(out, _pluck(notes[i], tail, bright), step * float(i))
	return _room(out, 0.18)


func _pickup() -> PackedFloat32Array:
	return _tune([659.3, 987.8], 0.055, 0.30)


func _mark() -> PackedFloat32Array:
	return _tune([440.0, 587.3], 0.055, 0.28)


func _fetch() -> PackedFloat32Array:
	return _tune([523.3, 784.0], 0.07, 0.34)


func _boop() -> PackedFloat32Array:
	var out := _tune([523.3], 0.0, 0.24, 0.6)
	return _add(out, _thump(0.12, 420.0, 230.0, 30.0), 0.0, 0.6)


func _combo() -> PackedFloat32Array:
	return _tune([523.3, 659.3, 784.0, 1046.5], 0.055, 0.32)


func _star() -> PackedFloat32Array:
	return _tune([784.0, 1046.5, 1318.5], 0.085, 0.50)


func _save() -> PackedFloat32Array:
	return _tune([784.0, 1174.7], 0.08, 0.40)


func _prize() -> PackedFloat32Array:
	return _tune([587.3, 784.0, 987.8, 1174.7], 0.075, 0.55)


func _dare_won() -> PackedFloat32Array:
	return _tune([523.3, 659.3, 784.0, 1046.5, 1318.5], 0.08, 0.55)


func _dare_lost() -> PackedFloat32Array:
	return _tune([523.3, 466.2, 392.0, 311.1], 0.13, 0.45, 0.6)


func _go() -> PackedFloat32Array:
	return _tune([784.0, 1174.7], 0.06, 0.36)


func _count() -> PackedFloat32Array:
	return _tune([784.0], 0.0, 0.22)


func _ui() -> PackedFloat32Array:
	var out := _modes(0.09, [[640.0, 1.0, 55.0], [1510.0, 0.28, 95.0]], 0.002)
	return _add(out, _hit(_low(_noise(0.02), 1600.0), 260.0), 0.0, 0.25)


# a bite: teeth through a crust twice, and the jaw
func _snack() -> PackedFloat32Array:
	var out := _buf(0.30)
	for c: Array in [[0.0, 1.0], [0.125, 0.75]]:
		_add(out, _grains(0.10, 16, 700.0, 2600.0, 7.0, 1.4), c[0], c[1])
		_add(out, _thump(0.08, 260.0, 130.0, 45.0), c[0], 0.55 * float(c[1]))
	_add(out, _pluck(587.3, 0.26, 0.5), 0.03, 0.42)
	return _room(out, 0.12)


# --- blows ---------------------------------------------------------------------

# a shoulder into a coat: no click, hardly any top
func _bump() -> PackedFloat32Array:
	var out := _thump(0.24, 190.0 * _rng.randf_range(0.9, 1.1), 82.0, 19.0)
	_add(out, _hit(_low(_noise(0.09), 700.0, 260.0), 46.0, 0.004), 0.0, 1.5)
	_add(out, _hit(_band(_noise(0.10), 1100.0, 700.0, 0.8), 40.0, 0.012), 0.01, 0.16)
	return _room(out, 0.18)


# a suitcase, a sack, a crate
func _thud() -> PackedFloat32Array:
	var out := _thump(0.34, 150.0, 58.0, 13.0)
	_add(out, _hit(_low(_noise(0.12), 520.0, 180.0), 34.0, 0.003), 0.0, 1.8)
	_add(out, _modes(0.16, [[238.0, 0.5, 30.0], [391.0, 0.25, 42.0]]), 0.0, 0.7)
	return _room(out, 0.26)


# masonry: the blow, the block's dull ring, and what comes off it
func _stone() -> PackedFloat32Array:
	var out := _buf(0.62)
	_add(out, _thump(0.34, 128.0, 48.0, 11.0))
	_add(out, _hit(_low(_noise(0.16), 900.0, 260.0), 26.0, 0.002), 0.0, 1.5)
	_add(out, _modes(0.12, [[412.0, 0.5, 42.0], [768.0, 0.35, 55.0], [1310.0, 0.16, 80.0]]), 0.0, 0.6)
	_add(out, _grains(0.55, 26, 380.0, 1700.0, 11.0, 1.3), 0.05, 0.42)
	return _room(out, 0.30, 1.4)


# luggage, trays and bins going over
func _crash() -> PackedFloat32Array:
	var out := _buf(0.62)
	_add(out, _thump(0.30, 170.0, 70.0, 14.0), 0.0, 0.9)
	for k in range(6):
		var f := _rng.randf_range(260.0, 780.0)
		var at := 0.0 if k == 0 else _rng.randf_range(0.02, 0.36)
		_add(out, _modes(0.22, [[f, 0.6, 22.0], [f * 2.32, 0.3, 32.0], [f * 3.87, 0.12, 48.0]]), at, _rng.randf_range(0.3, 0.6))
		_add(out, _hit(_low(_noise(0.06), 1500.0, 500.0), 60.0), at, 0.5)
	return _room(out, 0.28)


# a can or a bottle knocked along, or a trolley's load shifting
func _clatter() -> PackedFloat32Array:
	var out := _buf(0.42)
	var at := 0.0
	for k in range(5):
		var f := _rng.randf_range(620.0, 980.0)
		_add(out, _modes(0.12, [[f, 0.7, 40.0], [f * 1.78, 0.35, 52.0], [f * 2.9, 0.14, 75.0]]), at, 1.0 / (1.0 + 0.55 * float(k)))
		_add(out, _hit(_band(_noise(0.02), 1200.0), 180.0), at, 0.25)
		at += 0.045 + 0.022 * float(k)
	return _room(out, 0.2)


# two glasses touching
func _clink() -> PackedFloat32Array:
	var out := _buf(0.40)
	for h: Array in [[0.0, 1.0, 1.0], [0.07, 1.09, 0.5]]:
		var f := 1480.0 * float(h[1])
		_add(out, _modes(0.32, [[f, 0.8, 13.0], [f * 1.58, 0.4, 18.0], [f * 2.41, 0.16, 30.0]], 0.002), h[0], h[2])
	return _room(out, 0.2)


# two hard balls, or a stick on a rock
func _clack() -> PackedFloat32Array:
	var out := _modes(0.16, [[890.0, 0.8, 48.0], [1430.0, 0.5, 60.0], [2250.0, 0.2, 90.0], [430.0, 0.3, 40.0]], 0.001)
	_add(out, _hit(_low(_noise(0.02), 2000.0), 190.0, 0.001), 0.0, 0.5)
	return _room(out, 0.25)


# a phone's screen: a tick through the glass, and splinters
func _crack() -> PackedFloat32Array:
	var out := _buf(0.44)
	_add(out, _hit(_band(_noise(0.05), 1500.0, 900.0, 0.7), 85.0, 0.0008), 0.0, 1.2)
	_add(out, _thump(0.10, 300.0, 140.0, 38.0), 0.0, 0.7)
	for k in range(9):
		var f := _rng.randf_range(1500.0, 3000.0)
		_add(out, _modes(0.10, [[f, 0.5, 46.0], [f * 1.41, 0.2, 60.0]], 0.001), 0.012 + 0.24 * pow(_rng.randf(), 1.5), _rng.randf_range(0.12, 0.38))
	return _room(out, 0.2)


# a hand on a volleyball
func _slap() -> PackedFloat32Array:
	var out := _modes(0.20, [[196.0, 0.9, 24.0], [318.0, 0.45, 30.0], [540.0, 0.18, 44.0]], 0.002)
	_add(out, _hit(_band(_noise(0.04), 950.0, 600.0, 0.8), 95.0, 0.001), 0.0, 1.0)
	return _room(out, 0.24)


# the jackhammer, a wall away
func _drill() -> PackedFloat32Array:
	var out := _buf(0.62)
	var at := 0.0
	while at < 0.54:
		_add(out, _thump(0.05, 170.0, 80.0, 60.0), at, 0.9)
		_add(out, _hit(_low(_noise(0.04), 1300.0, 500.0), 80.0), at, 0.8)
		_add(out, _modes(0.04, [[610.0, 0.3, 80.0], [1090.0, 0.16, 95.0]]), at, 0.6)
		at += 0.052 + _rng.randf_range(-0.004, 0.004)
	return _room(out, 0.25)


# a cork
func _pop() -> PackedFloat32Array:
	var out := _buf(0.14)
	var ph := 0.0
	for i in range(out.size()):
		var t := float(i) / RATE
		ph += TAU * lerpf(330.0, 880.0, minf(1.0, t / 0.035)) / RATE
		out[i] = sin(ph) * minf(1.0, t / 0.004) * exp(-t * 48.0)
	return _room(out, 0.18)


# wood under strain: it sticks and lets go, faster as it gives
func _creak() -> PackedFloat32Array:
	var out := _buf(0.46)
	var at := 0.0
	while at < 0.38:
		var u := at / 0.38
		_add(out, _modes(0.05, [[470.0 + 130.0 * u, 0.6, 75.0], [930.0 + 210.0 * u, 0.4, 90.0], [1620.0, 0.12, 120.0]], 0.001), at,
			sin(PI * minf(1.0, 0.12 + u)) * _rng.randf_range(0.55, 1.0))
		at += lerpf(0.022, 0.0085, u) * _rng.randf_range(0.85, 1.15)
	return _room(out, 0.2)


# a bass drum: the skin gives, and a felt beater
func _drum() -> PackedFloat32Array:
	var out := _thump(0.50, 135.0, 62.0, 8.5)
	_add(out, _modes(0.24, [[99.0, 0.35, 15.0], [148.0, 0.18, 22.0]]))
	_add(out, _hit(_low(_noise(0.05), 1100.0, 400.0), 80.0, 0.002), 0.0, 0.7)
	return _room(out, 0.3, 1.3)


# a banger: a hard, short bang and its echo down the street
func _cracker() -> PackedFloat32Array:
	var out := _hit(_low(_noise(0.16), 2600.0, 420.0), 38.0, 0.0008)
	_add(out, _thump(0.16, 230.0, 80.0, 24.0), 0.0, 1.0)
	return _room(out, 0.7, 1.9)


func _poof() -> PackedFloat32Array:
	var out := _hit(_low(_noise(0.32), 900.0, 240.0), 13.0, 0.006)
	_add(out, _thump(0.26, 120.0, 62.0, 15.0), 0.0, 0.5)
	return _room(out, 0.15)


# bronze: its partials are not a chord, and the low ones hang on
func _bronze(f: float, sec: float, fall: float) -> PackedFloat32Array:
	return _modes(sec, [
		[f, 0.8, fall], [f * 1.003, 0.4, fall * 1.1], [f * 1.51, 0.45, fall * 1.5], [f * 2.27, 0.40, fall * 2.0],
		[f * 3.18, 0.22, fall * 3.0], [f * 4.35, 0.12, fall * 4.6], [f * 5.9, 0.05, fall * 7.0],
	], 0.002)


func _gat_clang() -> PackedFloat32Array:
	var out := _bronze(164.0, 1.0, 4.6)
	_add(out, _thump(0.26, 150.0, 60.0, 16.0), 0.0, 0.8)
	_add(out, _hit(_low(_noise(0.05), 1700.0, 600.0), 70.0), 0.0, 0.6)
	return _room(out, 0.25, 1.5)


func _head_bump() -> PackedFloat32Array:
	var out := _bronze(121.0, 1.25, 3.4)
	_add(out, _bronze(134.0, 1.0, 4.4), 0.012, 0.6)
	_add(out, _thump(0.34, 120.0, 46.0, 11.0), 0.0, 1.3)
	_add(out, _hit(_low(_noise(0.08), 1400.0, 380.0), 45.0), 0.0, 1.0)
	return _room(out, 0.3, 1.8)


# a tile tapped
func _drac_click() -> PackedFloat32Array:
	var out := _modes(0.15, [[1240.0, 0.8, 46.0], [2010.0, 0.35, 60.0], [2950.0, 0.10, 95.0]], 0.0015)
	return _room(_add(out, _hit(_low(_noise(0.015), 1800.0), 240.0), 0.0, 0.3), 0.25)


# --- the leash, air, water, and underfoot ----------------------------------------

# the strap going tight round something: a rope's twang that sags as it settles
func _tangle() -> PackedFloat32Array:
	var out := _buf(0.36)
	var ph := 0.0
	for i in range(out.size()):
		var t := float(i) / RATE
		var f := 176.0 * (1.0 + 0.16 * sin(TAU * 9.0 * t) * exp(-t * 7.0) + 0.35 * exp(-t * 40.0))
		ph += TAU * f / RATE
		out[i] = (sin(ph) + 0.45 * sin(ph * 2.0) * exp(-t * 9.0) + 0.22 * sin(ph * 3.0) * exp(-t * 16.0)) \
			* minf(1.0, t / 0.004) * exp(-t * 10.0)
	_add(out, _hit(_band(_noise(0.05), 900.0, 0.0, 0.8), 70.0), 0.0, 0.35)
	return _room(out, 0.15)


func _fling() -> PackedFloat32Array:
	var x := _noise(0.40)
	var out := _band(x, 420.0, 1300.0, 1.3)
	_add(out, _band(x, 900.0, 2100.0, 1.6), 0.0, 0.35)
	return _swell(out, 0.45)


# a drop falling in: a small bubble that rises as it closes
func _bubble(f: float, sec: float) -> PackedFloat32Array:
	var out := _buf(sec)
	var ph := 0.0
	for i in range(out.size()):
		var t := float(i) / RATE
		ph += TAU * f * (1.0 + 0.9 * t / sec) / RATE
		out[i] = sin(ph) * minf(1.0, t / 0.003) * exp(-t * 4.6 / sec)
	return out


func _splash() -> PackedFloat32Array:
	var out := _buf(0.52)
	_add(out, _hit(_band(_noise(0.36), 1500.0, 520.0, 0.7), 13.0, 0.006), 0.0, 1.2)
	_add(out, _thump(0.12, 210.0, 95.0, 30.0), 0.0, 0.45)
	for k in range(11):
		_add(out, _bubble(_rng.randf_range(360.0, 1150.0), _rng.randf_range(0.03, 0.07)), 0.03 + 0.36 * _rng.randf(), _rng.randf_range(0.08, 0.26))
	return _room(out, 0.12)


func _squelch() -> PackedFloat32Array:
	var out := _buf(0.24)
	_add(out, _swell(_low(_noise(0.15), 420.0, 900.0, 2.2), 0.6), 0.0, 1.3)
	_add(out, _bubble(170.0, 0.10), 0.03, 0.6)
	_add(out, _bubble(290.0, 0.05), 0.12, 0.45)
	return out


# a cat, a skid, a hose: air, below where it cuts
func _hiss() -> PackedFloat32Array:
	var x := _noise(0.34)
	var out := _band(x, 2500.0, 1900.0, 0.8)
	_add(out, _band(x, 1100.0, 800.0, 0.9), 0.0, 0.4)
	return _swell(out, 0.18)


func _rustle() -> PackedFloat32Array:
	return _swell(_grains(0.30, 42, 900.0, 2700.0, 9.0, 1.0), 0.35)


func _grit() -> PackedFloat32Array:
	return _grains(0.10, 10, 900.0, 2400.0, 6.0, 1.3)


# a gust down a street: it leans, and leans harder
func _wind() -> PackedFloat32Array:
	var x := _noise(1.3)
	var out := _band(x, 330.0, 560.0, 1.8)
	_add(out, _band(x, 760.0, 1150.0, 3.0), 0.0, 0.35)
	return _swell(out, 0.55)


func _drac_jet() -> PackedFloat32Array:
	var out := _buf(0.80)
	_add(out, _swell(_band(_noise(0.72), 700.0, 1400.0, 0.7), 0.25))
	for k in range(16):
		_add(out, _bubble(_rng.randf_range(420.0, 1000.0), 0.05), 0.08 + 0.6 * _rng.randf(), _rng.randf_range(0.05, 0.16))
	return _room(out, 0.15)


# --- the street ----------------------------------------------------------------

func _bell() -> PackedFloat32Array:
	var out := _buf(0.62)
	for k in range(2):
		_add(out, _modes(0.46, [[1760.0, 0.8, 9.0], [1772.0, 0.4, 9.0], [2830.0, 0.22, 16.0], [3950.0, 0.06, 26.0]], 0.002), 0.14 * float(k))
	return _room(out, 0.15)


# a monk parakeet: a short chatter, scraped rather than sung
func _squawk() -> PackedFloat32Array:
	var out := _buf(0.26)
	for c: Array in [[0.0, 0.085, 1.0], [0.10, 0.11, 0.8]]:
		var v := _voice(c[1], [[0.0, 520.0], [0.35, 760.0], [1.0, 560.0]],
			[[[[0.0, 1500.0], [0.4, 2050.0], [1.0, 1600.0]], 260.0, 1.0], [[[0.0, 2900.0], [1.0, 2700.0]], 420.0, 0.35]], 0.5, 0.09, 0.3)
		_add(out, _swell(v, 0.3), c[0], c[2])
	return _room(out, 0.2)


# a referee's, with the pea rolling in it
func _whistle() -> PackedFloat32Array:
	var out := _buf(0.44)
	var ph := 0.0
	for i in range(out.size()):
		var t := float(i) / RATE
		var pea := sin(TAU * 38.0 * t)
		ph += TAU * (1960.0 + pea * 70.0) / RATE
		out[i] = (sin(ph) + 0.12 * sin(ph * 2.0)) * (0.72 + 0.28 * pea) * smoothstep(0.0, 0.02, t) * (1.0 - smoothstep(0.30, 0.44, t))
	_add(out, _swell(_band(_noise(0.40), 2100.0, 0.0, 2.0), 0.3), 0.0, 0.16)
	return _room(out, 0.25, 1.4)


# a few people, delighted: "wooo!"
func _whoop() -> PackedFloat32Array:
	return _crowd(0.62, 7, [[0.0, 210.0], [0.45, 330.0], [1.0, 285.0]], [[360.0, 430.0, 90.0, 1.0], [820.0, 980.0, 130.0, 0.6], [2400.0, 2500.0, 300.0, 0.10]], 0.12)


# one person, losing their footing: "whoa-a!"
func _whoa() -> PackedFloat32Array:
	var v := _voice(0.62, [[0.0, 150.0], [0.25, 265.0], [0.5, 235.0], [1.0, 135.0]],
		[[[[0.0, 330.0], [0.3, 640.0], [1.0, 560.0]], 95.0, 1.0], [[[0.0, 720.0], [0.3, 1080.0], [1.0, 960.0]], 130.0, 0.7],
		[[[0.0, 2300.0], [1.0, 2450.0]], 280.0, 0.18]], 0.14, 0.03)
	return _room(_swell(v, 0.3), 0.3)


func _van_horn() -> PackedFloat32Array:
	var out := _buf(0.40)
	for k in range(2):
		var x := _buf(0.13)
		for i in range(x.size()):
			var t := float(i) / RATE
			# two reeds, buzzing
			var a := fmod(t * 392.0, 1.0) * 2.0 - 1.0
			var b := fmod(t * 494.0, 1.0) * 2.0 - 1.0
			x[i] = (a + b) * smoothstep(0.0, 0.012, t) * (1.0 - smoothstep(0.10, 0.13, t))
		_add(out, _low(x, 1500.0, 0.0, 1.2), 0.18 * float(k))
	return _room(out, 0.2)


func _chime() -> PackedFloat32Array:
	return _bells([587.3, 440.0, 659.3], 0.19, 0.60)


func _door_chime() -> PackedFloat32Array:
	return _bells([784.0, 659.3, 523.3], 0.18, 0.50)


# a loudspeaker's soft bells
func _bells(notes: Array, step: float, tail: float) -> PackedFloat32Array:
	var out := _buf(step * float(notes.size() - 1) + tail)
	for i in range(notes.size()):
		var f: float = notes[i]
		_add(out, _modes(tail, [[f, 0.9, 5.5], [f * 2.0, 0.22, 9.0], [f * 2.99, 0.07, 14.0]], 0.006), step * float(i))
	return _room(out, 0.25, 1.4)


func _crossing_bell() -> PackedFloat32Array:
	var out := _buf(0.74)
	for k in range(2):
		var f: float = [622.0, 740.0][k]
		_add(out, _modes(0.52, [[f, 0.8, 7.0], [f * 1.49, 0.35, 10.0], [f * 2.41, 0.22, 16.0], [f * 3.6, 0.07, 28.0]], 0.002), 0.20 * float(k))
	return _room(out, 0.2)


# a big bell: the hum under the note, a minor third, and a long goodbye
func _church_bell() -> PackedFloat32Array:
	var f := 196.0
	return _room(_modes(2.8, [[f * 0.5, 0.55, 0.9], [f, 0.60, 1.5], [f * 1.003, 0.25, 1.6], [f * 1.19, 0.34, 2.1],
		[f * 1.5, 0.22, 2.8], [f * 2.0, 0.30, 3.4], [f * 2.67, 0.12, 5.0], [f * 3.98, 0.05, 9.0]], 0.003), 0.25, 1.8)


# a goat: one note, shaken, down its nose
func _bleat() -> PackedFloat32Array:
	var v := _voice(0.52, [[0.0, 300.0], [0.15, 345.0], [0.7, 330.0], [1.0, 270.0]],
		[[[[0.0, 520.0], [0.2, 780.0], [1.0, 620.0]], 110.0, 1.0], [[[0.0, 1500.0], [0.2, 1820.0], [1.0, 1600.0]], 190.0, 0.7],
		[[[0.0, 2700.0], [1.0, 2600.0]], 320.0, 0.2]], 0.22, 0.03, 0.06)
	for i in range(v.size()):
		var t := float(i) / RATE
		v[i] *= 0.52 + 0.48 * sin(TAU * 9.5 * t - 1.0)
	return _room(_swell(v, 0.25), 0.25)


# a train in the next tunnel: weight, and the joints going by
func _train_rumble() -> PackedFloat32Array:
	var out := _buf(1.6)
	_add(out, _swell(_low(_noise(1.6), 130.0, 190.0, 1.1), 0.45), 0.0, 3.0)
	_add(out, _swell(_band(_noise(1.6), 420.0, 520.0, 0.8), 0.45), 0.0, 0.35)
	var at := 0.22
	while at < 1.3:
		for d: float in [0.0, 0.075]:
			_add(out, _thump(0.10, 150.0, 85.0, 32.0), at + d, 0.35)
		at += 0.36
	return out


# thunder, a landslide, a machine a street away
func _rumble() -> PackedFloat32Array:
	var out := _buf(1.7)
	_add(out, _swell(_low(_noise(1.7), 95.0, 150.0, 1.3), 0.22), 0.0, 3.2)
	for k in range(9):
		var at := 1.2 * _rng.randf()
		_add(out, _hit(_low(_noise(0.34), 340.0, 120.0, 0.9), 9.0, 0.03), at, _rng.randf_range(0.3, 0.9))
	return _room(out, 0.4, 2.2)


func _diesel() -> PackedFloat32Array:
	var out := _buf(1.0)
	var at := 0.0
	while at < 0.86:
		var u := at / 0.86
		_add(out, _thump(0.07, 130.0, 62.0, 42.0), at, 0.9 * minf(1.0, 0.4 + u))
		_add(out, _hit(_low(_noise(0.03), 700.0), 95.0), at, 0.6)
		at += 1.0 / lerpf(17.0, 34.0, minf(1.0, u * 1.5))
	return _room(out, 0.2)


func _cannon_whir() -> PackedFloat32Array:
	var out := _buf(0.90)
	var ph := 0.0
	for i in range(out.size()):
		var u := float(i) / float(out.size())
		ph += TAU * lerpf(140.0, 430.0, u) / RATE
		out[i] = (sin(ph) + 0.4 * sin(ph * 2.0) + 0.2 * sin(ph * 3.0)) * 0.35
	_add(out, _band(_noise(0.90), 500.0, 1500.0, 0.8), 0.0, 0.7)
	return _swell(out, 0.7)


# A crowd is people: two dozen throats, none quite together, one vowel.
func _crowd(sec: float, voices: int, pitch: Array, vowel: Array, breath: float) -> PackedFloat32Array:
	var out := _buf(sec)
	for k in range(voices):
		var size := _rng.randf_range(0.88, 1.16)
		var octave := 1.75 if k % 3 == 0 else 1.0
		var keys: Array = []
		for p: Array in pitch:
			keys.append([p[0], float(p[1]) * octave * _rng.randf_range(0.86, 1.16)])
		var fs: Array = []
		for f: Array in vowel:
			fs.append([[[0.0, float(f[0]) * size], [1.0, float(f[1]) * size]], f[2], f[3]])
		var late := _rng.randf() * sec * 0.22
		_add(out, _swell(_voice(sec - late, keys, fs, breath, 0.025), _rng.randf_range(0.3, 0.55)), late, _rng.randf_range(0.5, 1.0))
	# the far stand, all of them at once
	_add(out, _swell(_band(_noise(sec), 520.0, 640.0, 0.7), 0.45), 0.0, 0.10 * float(voices))
	return _room(_low(out, 2600.0), 0.4, 2.0)


func _ooooh() -> PackedFloat32Array:
	return _crowd(0.95, 14, [[0.0, 130.0], [0.5, 190.0], [1.0, 165.0]], [[330.0, 380.0, 90.0, 1.0], [780.0, 860.0, 130.0, 0.6], [2300.0, 2300.0, 300.0, 0.08]], 0.10)


func _groan() -> PackedFloat32Array:
	return _crowd(1.0, 14, [[0.0, 180.0], [0.25, 175.0], [1.0, 105.0]], [[520.0, 420.0, 100.0, 1.0], [980.0, 820.0, 140.0, 0.6], [2400.0, 2300.0, 300.0, 0.08]], 0.12)


func _roar() -> PackedFloat32Array:
	return _crowd(1.25, 18, [[0.0, 190.0], [0.3, 260.0], [1.0, 215.0]], [[640.0, 760.0, 120.0, 1.0], [1150.0, 1250.0, 160.0, 0.7], [2500.0, 2500.0, 300.0, 0.14]], 0.30)


# --- statues that move -----------------------------------------------------------

# A big cat: a slow, torn-up buzz through a long throat, with metal in its chest.
func _beast(sec: float, f: float, throat: float, ring: float) -> PackedFloat32Array:
	var v := _voice(sec, [[0.0, f * 0.7], [0.2, f], [0.55, f * 0.9], [1.0, f * 0.5]],
		[[[[0.0, 300.0 * throat], [0.28, 620.0 * throat], [1.0, 320.0 * throat]], 110.0, 1.0],
		[[[0.0, 820.0 * throat], [0.28, 1250.0 * throat], [1.0, 800.0 * throat]], 170.0, 0.65],
		[[[0.0, 2200.0 * throat], [1.0, 2000.0 * throat]], 360.0, 0.14]], 0.85, 0.12, 0.45)
	for i in range(v.size()):
		var t := float(i) / RATE
		v[i] *= 0.62 + 0.38 * sin(TAU * 27.0 * t + 2.0 * sin(TAU * 5.0 * t))
	v = _drive(_swell(v, 0.28), 1.6)
	_add(v, _swell(_low(_noise(sec), 190.0, 120.0, 1.2), 0.3), 0.0, 1.0)
	_add(v, _swell(_bronze(ring, sec, 0.6), 0.35), 0.0, 0.10)
	return _room(v, 0.35, 1.8)


func _gat_roar() -> PackedFloat32Array:
	return _beast(1.10, 96.0, 0.92, 164.0)


func _lion_roar() -> PackedFloat32Array:
	return _beast(1.15, 118.0, 1.05, 190.0)


# bronze and stone under strain, about to go: it sticks and slips, low
func _strain() -> PackedFloat32Array:
	var out := _buf(0.95)
	var at := 0.0
	while at < 0.82:
		var u := at / 0.82
		_add(out, _modes(0.11, [[148.0 - 34.0 * u, 0.9, 34.0], [311.0 - 60.0 * u, 0.5, 44.0], [612.0 - 90.0 * u, 0.2, 60.0]], 0.002), at,
			sin(PI * minf(1.0, 0.1 + u)) * _rng.randf_range(0.6, 1.0))
		at += lerpf(0.017, 0.030, u) * _rng.randf_range(0.85, 1.15)
	return _room(out, 0.35, 1.6)


# purring: a breath in and a breath out, each a string of soft knocks
func _gat_purr() -> PackedFloat32Array:
	var out := _buf(1.3)
	var at := 0.0
	while at < 1.2:
		var u := fmod(at / 0.62, 1.0)
		var amp := pow(sin(PI * u), 0.6)
		_add(out, _thump(0.05, 120.0 if at < 0.62 else 104.0, 72.0, 48.0), at, amp)
		_add(out, _hit(_band(_noise(0.025), 420.0, 0.0, 0.9), 110.0), at, amp * 0.35)
		at += 1.0 / (26.0 if at < 0.62 else 23.0)
	return _room(out, 0.15)


# brass lips on a long nose: it climbs, holds, and cracks at the top
func _mamut_trumpet() -> PackedFloat32Array:
	var v := _voice(1.15, [[0.0, 210.0], [0.18, 400.0], [0.6, 465.0], [0.72, 520.0], [1.0, 330.0]],
		[[[[0.0, 600.0], [0.2, 900.0], [1.0, 700.0]], 150.0, 1.0], [[[0.0, 1250.0], [0.2, 1650.0], [1.0, 1400.0]], 220.0, 0.75],
		[[[0.0, 2500.0], [1.0, 2300.0]], 380.0, 0.22]], 0.30, 0.05, 0.10)
	v = _drive(v, 2.6)
	for i in range(v.size()):
		var u := float(i) / float(v.size())
		v[i] *= smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.72, 1.0, u))
	return _room(_low(v, 3000.0), 0.35, 1.8)


# --- the films -------------------------------------------------------------------

# the clip on the harness
func _intro_hook() -> PackedFloat32Array:
	var out := _buf(0.20)
	_add(out, _modes(0.07, [[1180.0, 0.7, 70.0], [1890.0, 0.35, 90.0]], 0.001))
	_add(out, _modes(0.12, [[1420.0, 0.8, 55.0], [2260.0, 0.30, 75.0], [520.0, 0.4, 60.0]], 0.001), 0.052)
	return _room(out, 0.15)


# four paws, two pats
func _intro_paws() -> PackedFloat32Array:
	var out := _buf(0.24)
	for at: float in [0.0, 0.085]:
		_add(out, _hit(_low(_noise(0.05), 620.0, 300.0), 75.0, 0.003), at, 1.0)
		_add(out, _hit(_band(_noise(0.015), 1500.0), 260.0), at, 0.12)
	return out


func _intro_loop() -> PackedFloat32Array:
	var out := _buf(0.24)
	_add(out, _swell(_band(_noise(0.16), 520.0, 900.0, 0.9), 0.4), 0.0, 0.8)
	_add(out, _thump(0.14, 210.0, 120.0, 26.0), 0.05, 0.5)
	return out


# a shoe, or a knuckle on wood
func _intro_tap() -> PackedFloat32Array:
	var out := _modes(0.09, [[285.0, 0.8, 55.0], [610.0, 0.35, 75.0]], 0.0015)
	_add(out, _hit(_low(_noise(0.03), 1300.0, 700.0), 120.0), 0.0, 0.7)
	return _room(out, 0.2)


func _intro_sigh() -> PackedFloat32Array:
	var x := _noise(0.62)
	var out := _band(x, 620.0, 380.0, 1.6)
	_add(out, _band(x, 1250.0, 900.0, 2.2), 0.0, 0.5)
	return _swell(out, 0.28)


# the strap taking weight
func _intro_taut() -> PackedFloat32Array:
	var out := _thump(0.34, 170.0, 104.0, 11.0)
	var at := 0.01
	while at < 0.14:
		_add(out, _modes(0.03, [[640.0, 0.4, 110.0], [1130.0, 0.2, 130.0]], 0.001), at, _rng.randf_range(0.2, 0.5))
		at += _rng.randf_range(0.011, 0.019)
	return _room(out, 0.12)


func _intro_door() -> PackedFloat32Array:
	var out := _buf(0.44)
	_add(out, _modes(0.05, [[980.0, 0.5, 95.0], [1520.0, 0.25, 120.0]], 0.001))
	_add(out, _thump(0.26, 140.0, 70.0, 17.0), 0.07, 1.0)
	_add(out, _hit(_low(_noise(0.12), 800.0, 300.0), 32.0), 0.07, 1.1)
	return _room(out, 0.35, 1.3)
