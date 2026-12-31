extends SceneTree

# The films' dogs walk on their feet: while a paw is down it goes back under
# her exactly as fast as the ground does, whoever she is, so no paw slides
# (they did for a year: the legs swung by the clock). At a gallop there is a
# moment with every paw off the ground, or she is only running on the spot.
# And your human's steps in the shared pair come from the ground covered.

var checks := 0
var failures := []


func _initialize() -> void:
	for breed: String in ["millie", "pipa", "mochi", "bruna", "tito", "perla", "duna"]:
		_trot(breed)
		_gallop(breed)
	_pair()
	if failures.is_empty():
		print("PASS: test_film_gait (%d checks)" % checks)
		quit(0)
	else:
		for f: String in failures:
			print("  FAIL: ", f)
		print("FAIL: test_film_gait, %d of %d checks failed" % [failures.size(), checks])
		quit(1)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)


func _feet(breed: String, key: String, ph: float) -> Array:
	return MillieSide.anchors({"breed": breed, key: 1.0, "phase": ph})["_feet"]


func _trot(breed: String) -> void:
	const N := 120
	var want := -MillieSide.TROT / float(N)
	var worst := 0.0
	var down := 0
	var fewest := 4
	for i in range(N):
		var a := _feet(breed, "gait", TAU * float(i) / float(N))
		var b := _feet(breed, "gait", TAU * float(i + 1) / float(N))
		var ground := 0
		for k in range(4):
			var pa: Vector2 = a[k]
			var pb: Vector2 = b[k]
			if absf(pa.y) < 0.01 and absf(pb.y) < 0.01:
				ground += 1
				down += 1
				worst = maxf(worst, absf(pb.x - pa.x - want))
		fewest = mini(fewest, ground)
	_check(down > N, "%s has paws on the ground at a trot (%d)" % [breed, down])
	_check(worst < 0.06, "%s: a planted paw goes back with the ground (off by %.3f a step of %.3f)" % [breed, worst, -want])
	_check(fewest >= 1, "%s never trots on air" % breed)


func _gallop(breed: String) -> void:
	var flying := false
	for i in range(60):
		var up := true
		for p: Vector2 in _feet(breed, "gallop", TAU * float(i) / 60.0):
			if p.y > -1.0:
				up = false
		flying = flying or up
	_check(flying, "%s leaves the ground at a gallop" % breed)


# your human stops to read, never walks backwards, and stays ahead of nobody
func _pair() -> void:
	var last := FilmKit._human_x(0.0, 0.0)
	for i in range(1, 80):
		var x := FilmKit._human_x(float(i) * 0.05, 0.0)
		_check(x >= last - 0.01, "your human never slides back (%.2f s)" % (float(i) * 0.05))
		last = x
	_check(absf(last - FilmKit.H_STOP) < 1.0, "they come to a stop where they read (%.0f)" % last)
