extends SceneTree

# Your human's temper shows on their head (entities/human.gd annoyance_tint):
# nothing while patience is high, yellow as it runs down, red near empty, and
# a red flash through the "Hey!" telegraph, so the yank is seen coming.

var Human: GDScript

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _redness(c: Color) -> float:
	return c.r - c.g


func _initialize() -> void:
	Human = load("res://entities/human.gd")
	_check(Human.annoyance_tint(1.0, 0.0, 0.0).a == 0.0, "full patience shows nothing")
	_check(Human.annoyance_tint(Human.ANNOY_SHOW + 0.01, 0.0, 0.0).a == 0.0, "above the threshold shows nothing")
	var mild: Color = Human.annoyance_tint(0.6, 0.0, 0.0)
	_check(mild.a > 0.2, "a patience of 0.6 shows")
	_check(mild.g > 0.5, "a mild temper is yellow, not red (g %.2f)" % mild.g)
	var hot: Color = Human.annoyance_tint(0.1, 0.0, 0.0)
	_check(hot.a > 0.95, "near empty it is at full strength")
	_check(hot.g < 0.3, "near empty it is red (g %.2f)" % hot.g)
	# the colour only ever reddens and strengthens as patience falls
	var prev: Color = Human.annoyance_tint(1.0, 0.0, 0.0)
	var p := 1.0
	while p >= 0.0:
		var c: Color = Human.annoyance_tint(p, 0.0, 0.0)
		_check(c.a >= prev.a - 0.0001, "strength never falls as patience falls (%.2f)" % p)
		if c.a > 0.0 and prev.a > 0.0:
			_check(_redness(c) >= _redness(prev) - 0.0001, "colour never yellows as patience falls (%.2f)" % p)
		prev = c
		p -= 0.02
	# the "Hey!" is red and flashing, whatever patience says
	var lo := 1.0
	var hi := 0.0
	for k in range(40):
		var f: Color = Human.annoyance_tint(0.5, 0.4, float(k) / 160.0)
		_check(f.g < 0.3, "the Hey! flash is red")
		lo = minf(lo, f.a)
		hi = maxf(hi, f.a)
	_check(lo >= 0.45, "the flash never goes out (%.2f)" % lo)
	_check(hi - lo > 0.3, "the flash visibly pulses (%.2f..%.2f)" % [lo, hi])
	if failures.is_empty():
		print("test_annoyance_tint: %d checks, OK" % checks)
		quit(0)
	else:
		print("test_annoyance_tint: %d of %d checks FAILED" % [failures.size(), checks])
		quit(1)
