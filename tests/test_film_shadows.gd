extends SceneTree

# The statues in the films stand on something. On his plinth every foot is over
# the stone (the mammoth stood half off his, October to December), his feet are
# at the height of its top, and a shadow falls on whatever is really under it:
# on the plinth's top where there is plinth and on the ground past its edge,
# never slanting through the air under him.

var checks := 0
var failures := []


# loaded once the autoloads are up: the films' statues are the walks' bosses
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var mamut: GDScript = load("res://intro/film_mamut.gd")
	var mamut_win: GDScript = load("res://intro/film_mamut_win.gd")
	var gat: GDScript = load("res://intro/film_gat.gd")
	var lleons: GDScript = load("res://intro/film_lleons.gd")
	var lleons_win: GDScript = load("res://intro/film_lleons_win.gd")
	var drac: GDScript = load("res://intro/film_drac.gd")
	var drac_win: GDScript = load("res://intro/film_drac_win.gd")
	_shadow()
	_stands("mamut", mamut.mamut_at(0.0), mamut.STANCE * mamut.MAMUT_K, mamut.floors())
	_stands("mamut_win", mamut_win.mamut_at(4.5), mamut.STANCE * mamut_win.MAMUT_K, mamut_win.floors())
	_stands("gat", gat.cat_at(0.0), gat.STANCE * gat.CAT_K, gat.floors())
	for a: bool in [true, false]:
		_stands("lleons", lleons.lion_at(0.0, a), lleons.STANCE * lleons.LION_K, lleons.floors())
		_stands("lleons_win", lleons_win.lion_at(5.0, a), lleons.STANCE * lleons_win.LION_K, lleons.floors(lleons_win.PLINTH_A, lleons_win.PLINTH_B))
	# the Drac's rock slopes as he lies
	_check(absf(tan(drac.REST_TILT) - drac.ROCK_SLOPE) < 0.001, "the Drac's rock slopes as he lies on it")
	_stands("drac", drac.drac_at(0.0), 60.0 * drac.DRAC_K, drac.floors(drac.PLINTH_X, drac.PLINTH_TOP))
	_stands("drac_win", drac_win.drac_at(5.0), 60.0 * drac_win.DRAC_K, drac.floors(drac_win.PLINTH_X, drac_win.PLINTH_TOP))
	# up onto the plinth: he is over its top before he is over it
	for i in range(41):
		var t := lerpf(mamut_win.CLIMB_AT, mamut_win.ON_PLINTH_AT, float(i) / 40.0)
		var at: Vector2 = mamut_win.mamut_at(t)
		if at.x < mamut_win.PLINTH_X + mamut_win.PLINTH_W * 0.5:
			_check(at.y <= mamut_win.STAND + 1.0, "the mammoth clears his plinth's edge (%.2f s)" % t)
	if failures.is_empty():
		print("PASS: test_film_shadows (%d checks)" % checks)
		quit(0)
	else:
		for f: String in failures:
			print("  FAIL: ", f)
		print("FAIL: test_film_shadows, %d of %d checks failed" % [failures.size(), checks])
		quit(1)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)


# at rest: both ends of the stance over the first floor, and at its height
func _stands(who: String, at: Vector2, reach: float, floors: Array) -> void:
	var best: Array = []
	for f: Array in floors:
		if at.x > float(f[0]) and at.x < float(f[1]):
			best = f
			break
	_check(at.x - reach >= float(best[0]) and at.x + reach <= float(best[1]),
		"%s stands wholly on his plinth (%.0f..%.0f on %.0f..%.0f)" % [who, at.x - reach, at.x + reach, best[0], best[1]])
	var y := lerpf(best[2], best[3], (at.x - float(best[0])) / (float(best[1]) - float(best[0])))
	_check(absf(at.y - y) < 1.0, "%s stands at the height of the stone (%.0f, %.0f)" % [who, at.y, y])


func _shadow() -> void:
	var floors := [FilmKit.plinth_floor(0.0, 400.0, 200.0), FilmKit.ground_floor(600.0)]
	var top: float = floors[0][2]
	# half over the edge, in the air: part on the stone, the rest on the ground
	var on := 0.0
	var off := 0.0
	for s: Array in FilmKit.shadow_strips(Vector2(100.0, 380.0), 80.0, floors):
		_check(s[2] == s[3], "a shadow lies level on a level floor")
		if s[2] == top:
			on += float(s[1]) - float(s[0])
			_check(float(s[1]) <= 100.01, "none of it hangs past the plinth's edge")
		else:
			_check(s[2] == 600.0, "past the edge it is on the ground")
			off += float(s[1]) - float(s[0])
	_check(on > 70.0 and off > 70.0, "it is split at the edge (%.0f, %.0f)" % [on, off])
	# standing in front of the plinth it is on the ground alone
	for s: Array in FilmKit.shadow_strips(Vector2(60.0, 600.0), 80.0, floors):
		_check(s[2] == 600.0, "in front of the plinth it is on the ground")
	# higher is fainter
	var low: float = FilmKit.shadow_strips(Vector2(900.0, 600.0), 50.0, floors)[0][5]
	var high: float = FilmKit.shadow_strips(Vector2(900.0, 400.0), 50.0, floors)[0][5]
	_check(high < low, "the higher the feet the fainter")
