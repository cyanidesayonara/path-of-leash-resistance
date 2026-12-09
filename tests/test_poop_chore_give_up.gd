extends SceneTree

# Your human fetching her poop (entities/human.gd GO_POOP): a poop they can
# reach is bagged; one they cannot get any closer to (wedged, or held off by
# the leash) is let lie after POOP_GIVE_UP seconds, and the chore is
# dropped so they are not sent straight back at it. Before this they walked
# at an unreachable poop forever and the walk could not be finished.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m.frozen = true
	var h: Node = m.human
	var dt := 1.0 / 60.0
	var start := Vector2(640.0, -1500.0)

	# reachable: open ground a few steps ahead
	h.global_position = start
	m.bag_pending = true
	m.business_spot = start + Vector2(0, -60)
	h.state = h.HState.WALK
	h.fetch_poop(m.business_spot)
	_check(h.state == h.HState.GO_POOP, "sent for the poop")
	var bagged := false
	for i in range(240):
		h.tick(dt)
		if h.state == h.HState.BAG:
			bagged = true
			break
	_check(bagged, "a poop in reach is bagged")
	_check(m.bag_pending, "bagging it keeps the chore going (on to a bin)")

	# unreachable: held where they stand, as a taut leash would
	h.global_position = start
	h.velocity = Vector2.ZERO
	m.bag_pending = true
	m.business_spot = start + Vector2(0, -400)
	h.state = h.HState.WALK
	h.fetch_poop(m.business_spot)
	var gave_up_at := -1.0
	for i in range(600):
		h.tick(dt)
		h.global_position = start
		if h.state != h.HState.GO_POOP:
			gave_up_at = i * dt
			break
	_check(gave_up_at > 0.0, "held off it, they stop heading for it")
	_check(gave_up_at >= h.POOP_GIVE_UP - 0.1 and gave_up_at <= h.POOP_GIVE_UP + 0.5,
		"after about POOP_GIVE_UP seconds (%.2f)" % gave_up_at)
	_check(h.state == h.HState.WALK, "and walk on")
	_check(not m.bag_pending, "the chore is dropped")
	_check(m.business_spot.x < INF, "the poop stays where it lies")
	_check(h.bubble.visible, "they say so")
	# the chore dispatch would send them straight back if it were not dropped
	_check(not (m.bag_pending and h.is_available_for_chore()), "nothing sends them back at it")

	# slow but closing in counts as progress: no give-up
	h.global_position = start
	m.bag_pending = true
	m.business_spot = start + Vector2(0, -400)
	h.state = h.HState.WALK
	h.fetch_poop(m.business_spot)
	var last := start
	var still_going := true
	for i in range(int(4.0 / dt)):
		h.tick(dt)
		# a dragging leash lets them creep forward a little each frame
		last = last + Vector2(0, -0.5)
		h.global_position = last
		if h.state != h.HState.GO_POOP:
			still_going = false
			break
	_check(still_going, "creeping toward it, they keep going")

	print("test_poop_chore_give_up: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
