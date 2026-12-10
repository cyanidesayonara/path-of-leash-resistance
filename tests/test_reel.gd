extends SceneTree

# The owner's retractable reel (entities/human.gd, main._tick_reel_length).
# Like every owner event it is telegraphed: the "Click!" comes first and the
# new length REEL_WARN later, never on the same frame. And a reel winds in
# slack only: a click that shortens the leash against a taut rope holds
# gently rather than yanking the dog, while the owner's deliberate haul (the nag)
# does pull a taut rope in, also after its warning.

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
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	var h: CharacterBody2D = m.human
	var dt := 1.0 / 60.0

	# the click is said before it happens
	h.telegraph_t = 0.0
	h.reel_timer = 0.0
	var before: float = m.leash_target
	h._fiddle_with_reel(dt)
	_check(h.bubble.visible and h.bubble.text == "Click!", "the reel says click! first")
	_check(is_equal_approx(m.leash_target, before), "and the length does not change on that frame")
	var t := 0.0
	var changed_at := -1.0
	while t < 1.5:
		h._fiddle_with_reel(dt)
		t += dt
		if changed_at < 0.0 and not is_equal_approx(m.leash_target, before):
			changed_at = t
	_check(changed_at >= h.REEL_WARN - dt * 1.5, "the new length lands at least the warning later (%.2f s)" % changed_at)

	# the click follows patience, never chance
	h.bubble.visible = false
	h.reel_pending_t = 0.0
	m.set_leash_target(300.0)
	h.patience = 0.75
	for i in range(5):
		h.reel_timer = 0.0
		h._fiddle_with_reel(dt)
	_check(h.reel_pending_t <= 0.0 and is_equal_approx(m.leash_target, 300.0), "a human neither cross nor pleased leaves the reel alone")
	h.patience = 0.3
	h.reel_timer = 0.0
	h._fiddle_with_reel(dt)
	_check(h.reel_pending_t > 0.0 and h.reel_pending_len < 300.0 - h.REEL_STEP, "a cross human reels her in (%.0f)" % h.reel_pending_len)
	h.reel_pending_t = 0.0
	h.patience = 1.0
	m.set_leash_target(h.REEL_MAX)
	h.reel_timer = 0.0
	h._fiddle_with_reel(dt)
	_check(h.reel_pending_t <= 0.0, "a pleased human with the reel all the way out has nothing to give")
	m.set_leash_target(250.0)
	h.reel_timer = 0.0
	h._fiddle_with_reel(dt)
	_check(h.reel_pending_t > 0.0 and h.reel_pending_len > 250.0, "a pleased human lets some out")
	# mid-swing: no new click, and one already said waits for her to land
	m.vault_t = 1.0
	var due: float = h.reel_pending_len
	m.set_leash_target(250.0)
	for i in range(int(h.REEL_WARN / dt) + 10):
		h._fiddle_with_reel(dt)
	_check(is_equal_approx(m.leash_target, 250.0), "a click due mid-swing does not land while she swings")
	h.reel_timer = 0.0
	m.vault_t = 0.0
	for i in range(3):
		h._fiddle_with_reel(dt)
	_check(is_equal_approx(m.leash_target, due), "it lands once she is off the post (%.0f)" % m.leash_target)
	h.patience = 1.0
	h.reel_pending_t = 0.0

	# a click that shortens a taut leash holds instead of dragging the dog
	var hp: Vector2 = h.global_position
	m.dog.global_position = hp + Vector2(0, -420.0)
	m.leash_len = 400.0
	m.leash.rest_len = 400.0
	m.leash.resnap()
	m.set_leash_target(170.0)
	for i in range(60):
		m._tick_reel_length(dt)
	# one second of reeling against a taut rope: the spring's gentle rate, not
	# the brisk one
	_check(m.leash_len >= 400.0 - m.REEL_TAUT_RATE - 1.0, "a click only draws a taut leash in gently (%.0f after 1 s)" % m.leash_len)
	_check(m.leash_len < 400.0, "but it does draw it in, or a towed dog trails ever further out")

	# with slack it winds in, down to what is actually out
	m.dog.global_position = hp + Vector2(0, -200.0)
	m.leash.resnap()
	for i in range(120):
		m._tick_reel_length(dt)
	_check(m.leash_len < 390.0, "with slack the reel winds in (%.0f)" % m.leash_len)

	# the nag hauls a taut rope in
	m.dog.global_position = hp + Vector2(0, -420.0)
	m.leash_len = 400.0
	m.leash.rest_len = 400.0
	m.leash.resnap()
	m.set_leash_target(180.0, true)
	for i in range(60):
		m._tick_reel_length(dt)
	_check(m.leash_len < 360.0, "the owner's deliberate haul does pull a taut leash in (%.0f)" % m.leash_len)

	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_reel: OK")
		quit(0)
	else:
		quit(1)
