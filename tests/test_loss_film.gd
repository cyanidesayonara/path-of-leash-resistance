extends SceneTree

# Tests the lost walk's film (intro/film_loss.gd) and how a loss plays it
# (systems/losses.gd, main.gd _death): a film for every loss cause, cues and
# camera that follow the cause, every frame drawable, a film only where films
# play, a loss not started twice, and a continued walk lost again.

var checks := 0
var failures: Array[String] = []


class FakeMain:
	extends Node2D
	var auto_walk := false


class Canvas:
	extends Node2D
	var t := 0.0
	var scene: GDScript

	func _draw() -> void:
		scene.draw(self, t)


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func():
		print("FAIL: test watchdog timeout")
		quit(1)
	)
	call_deferred("_run")


func _run() -> void:
	root.get_node("Sfx").muted = true
	var film: GDScript = load("res://intro/film_loss.gd")
	var losses: GDScript = load("res://systems/losses.gd")

	# every cause a loss card names has its film
	for cause: String in losses.HINT:
		_check(film.has_film(cause), "a film for the loss cause %s" % cause)
	_check(not film.has_film(""), "no film for a loss without a cause")

	var canvas := Canvas.new()
	root.add_child(canvas)
	for cause: String in film.CAUSES:
		var s: GDScript = film.for_cause(cause)
		_check(s == film, "for_cause gives the film itself (%s)" % cause)
		_check(String(film.cause) == cause, "for_cause sets the cause (%s)" % cause)
		var cues: Array = film.CUES
		_check(cues == film.CUES_BY[cause], "the cues follow the cause (%s)" % cause)
		var last := -1.0
		for q: Array in cues:
			_check(float(q[0]) >= last and float(q[0]) < float(film.LENGTH), "%s's cues in order inside the film" % cause)
			last = float(q[0])
		# the camera is defined and finite over the whole film, and every frame draws
		canvas.scene = film
		var t := 0.0
		while t <= float(film.LENGTH) + 0.001:
			var cam: Array = film.camera(t)
			var at: Vector2 = cam[0]
			var z: float = cam[1]
			_check(is_finite(at.x) and is_finite(at.y) and z > 0.3 and z < 4.0,
				"%s's camera is sane at %.2f s" % [cause, t])
			canvas.t = t
			canvas.queue_redraw()
			await process_frame
			t += 0.1
	_check(float(film.IRIS_END) <= float(film.LENGTH), "the iris is shut by the film's end")
	film.for_cause("nonsense")
	_check(String(film.cause) == "phone", "an unknown cause falls back to the phone's film")

	# where films play: never headless, for the autowalk, in a shot run or with --no-films
	var m := FakeMain.new()
	root.add_child(m)
	var headless := DisplayServer.get_name() == "headless"
	if headless:
		_check(not losses.film_plays(m, "phone", PackedStringArray()), "no loss film headless")
	_check(not losses.film_plays(m, "phone", PackedStringArray(["--no-films"])), "no loss film with --no-films")
	_check(not losses.film_plays(m, "phone", PackedStringArray(["--shot"])), "no loss film in a shot run")
	_check(losses.film_plays(m, "phone", PackedStringArray(["--films"])), "a loss film with --films")
	_check(not losses.film_plays(m, "", PackedStringArray(["--films"])), "no loss film without a cause")
	m.auto_walk = true
	_check(not losses.film_plays(m, "phone", PackedStringArray()), "no loss film for the autowalk")

	# a real walk: a loss plays its film where films play (straight to its card
	# headless), is counted once, and a second loss in the same walk is ignored
	var main: Node2D = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	main._death("TEST LOSS\n\nA line.", "phone")
	if headless:
		_check(bool(main.msg_label.visible), "headless, the loss card shows at once")
		_check(not bool(main.film_playing), "headless, no film plays")
	else:
		_check(bool(main.film_playing) and bool(main.loss_film), "with a display, the loss film plays")
		main._death("TEST LOSS\n\nUnder the film.", "manhole")
		_check(String(FilmLoss.cause) == "phone", "a loss under the film starts no second film")
		_check(not bool(main.msg_label.visible), "the card waits for the film")
		_check(bool(main.frozen), "the walk is frozen under the film")
		var waited := 0.0
		while bool(main.film_playing) and waited < float(film.LENGTH) + 2.0:
			await process_frame
			waited += 1.0 / 60.0
		_check(bool(main.msg_label.visible), "the card shows once the film ends")
		_check(bool(main.frozen), "the walk stays frozen under the card")
	var counted := int(root.get_node("Game").walks_lost)
	main._death("TEST LOSS\n\nAgain.", "phone")
	_check(int(root.get_node("Game").walks_lost) == counted, "a second loss in the same walk is ignored")
	_check(String(main.msg_label.text).begins_with("TEST LOSS"), "the first loss's card stays")
	_check(not String(main.msg_label.text).contains("Again."), "the second loss's card never shows")
	# a chase continue takes the card down and unfreezes the walk: it can be lost again
	main.msg_label.visible = false
	main.frozen = false
	main._death("SECOND LOSS\n\nAfter a continue.", "chase")
	if headless:
		_check(String(main.msg_label.text).begins_with("SECOND LOSS"), "a walk continued can be lost again")

	if failures.is_empty():
		print("PASS: test_loss_film (%d checks)" % checks)
		quit(0)
	else:
		print("FAIL: test_loss_film, %d of %d checks failed" % [failures.size(), checks])
		quit(1)
