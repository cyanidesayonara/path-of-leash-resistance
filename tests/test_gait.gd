extends SceneTree

# How people walk (entities/gait.gd) and how tails end (Form.rounded): a
# planted foot goes back at one speed, the feet take turns, one is always down,
# and nothing jumps as the cycle comes round.

const Gait := preload("res://entities/gait.gd")
const Form := preload("res://entities/form.gd")
const Look := preload("res://entities/chase_look.gd")
const STEPS := 400

var failures := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + what)
		print("FAIL: ", what)


func _initialize() -> void:
	var step := TAU / float(STEPS)
	var jump := 0.0
	var planted: Array[float] = []
	var both_up := 0
	var far := 0.0
	for i in range(STEPS):
		var p := step * float(i)
		for s: float in [-1.0, 1.0]:
			var d := Gait.foot(p + step, s) - Gait.foot(p, s)
			jump = maxf(jump, absf(d))
			far = maxf(far, absf(Gait.foot(p, s)))
			if Gait.lift(p, s) == 0.0 and Gait.lift(p + step, s) == 0.0 and d < 0.0:
				planted.append(d)
		if Gait.lift(p, 1.0) > 0.0 and Gait.lift(p, -1.0) > 0.0:
			both_up += 1
	_check(both_up == 0, "one foot is always on the ground")
	_check(far <= 1.001, "a foot keeps to its step (%.2f)" % far)
	_check(jump < 0.05, "no foot jumps (%.3f)" % jump)
	_check(planted.size() > STEPS, "each foot is down over half the time")
	_check(planted.max() - planted.min() < 0.001, "a planted foot goes back at one speed")
	_check(Gait.foot(PI * 0.5, 1.0) > 0.9 and Gait.foot(PI * 0.5, -1.0) < -0.5, "the feet take turns")
	_check(Gait.arm(PI * 0.5, 1.0) * Gait.foot(PI * 0.5, 1.0) < 0.0, "an arm swings against its own foot")

	var rows: Array = [[Vector2.ZERO, 3.0, Color.WHITE, Color.WHITE], [Vector2(10.0, 0.0), 2.0, Color.WHITE, Color.WHITE]]
	var round_end := Form.rounded(rows)
	_check(rows.size() == 2 and round_end.size() > 2, "the rows it was given are left alone")
	_check(float(round_end[-1][1]) < 0.3, "a tail closes at its end")
	_check(is_equal_approx((round_end[-1][0] as Vector2).x, 12.0), "and no further out than it is round")

	for f: String in ["vet_threat", "aeroport_threat", "correfoc_threat"]:
		var src := FileAccess.get_file_as_string("res://entities/%s.gd" % f)
		_check(src.contains("Look.legs("), f + " has legs under its people")
	_check(Look.STEPS > 5, "a chaser's stride is cut finely enough to read")
	print("test_gait: %s" % ("OK" if failures == 0 else "%d failures" % failures))
	quit(1 if failures > 0 else 0)
