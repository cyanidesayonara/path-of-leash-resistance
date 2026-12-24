extends SceneTree

# The one-line status ("NATURE CALLS!", "LOOSE LEASH!", "FETCH! ...", "RUN!")
# reaches the screen through the event feed's banner, during a walk only.
# From 2026-08-03 the call that set it sat after a return, so the banner was
# never set and none of those lines were shown anywhere (#29).

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	# deferred so the autoloads are registered before main.gd is compiled
	call_deferred("_run")


func _run() -> void:
	var main: Node2D = load("res://main.tscn").instantiate()
	root.add_child(main)
	if not main.is_node_ready():
		await main.ready
	main.started = true
	main.poop_state = 1
	main._update_hud()
	_check(String(main.hud_status).begins_with("NATURE CALLS"), "the status names the need (got '%s')" % main.hud_status)
	_check(main.feed.banner == main.hud_status, "the banner shows the status (banner '%s')" % main.feed.banner)

	main.poop_state = 0
	main.phase = "freedom"
	main.romp_done = true
	main._update_hud()
	# after fetch the off-leash banner takes turns suggesting what is left to do
	_check(main.feed.banner == main._freedom_hint() and main.feed.banner != "", "the banner follows the status as it changes (banner '%s')" % main.feed.banner)

	# a chore says itself, steps back and comes back; a line with a clock stays
	main.phase = "home"
	main.tofu_quest_active = false
	main._update_hud()
	var home: String = main.feed.banner
	_check(home != "" and main.feed.banner_shown() == home, "the way home is announced ('%s')" % main.feed.banner_shown())
	main.feed.flash_t = 0.0
	main.feed.set_process(false)
	var seen := {}
	var up := 0
	for i in 600:
		main.feed._process(0.1)
		main._update_hud()
		if main.feed.banner_shown() != "":
			up += 1
		seen[main.feed.banner_shown()] = true
	_check(up > 80 and up < 240, "and does not stand there the whole way (%d of 600)" % up)
	_check(main.feed.banner == home, "the status itself never changed")
	main.feed.set_banner("RUN! 5 M")
	for i in 600:
		main.feed._process(0.1)
	_check(main.feed.banner_shown() == "RUN! 5 M", "a danger stays up")

	# on the title the status stays off the screen
	main.started = false
	main._update_hud()
	_check(main.feed.banner == "", "no banner on the title (banner '%s')" % main.feed.banner)

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("STATUS BANNER OK")
		quit(0)
	else:
		print("STATUS BANNER FAIL")
		quit(1)
