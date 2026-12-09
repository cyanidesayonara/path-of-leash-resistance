extends SceneTree

# LEASH CAUGHT (systems/leash_caught.gd): the rope caught on something solid,
# your human not wound there, the leash taut and her pulling but held for two
# seconds: she is told how out, once a walk. Not while she moves, not
# planted, not mid-swing, not in a whirl, not when the rope runs free.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


# The rope's state as the solver would leave it: caught on `snag`, taut (a
# rest length far under the rope's), and her pulling `want` but held still.
func _caught(m: Node2D, snag: Vector2, dog: Vector2, human: Vector2, want: Vector2) -> void:
	m.leash.static_contacts = 1
	m.leash.rest_len = 20.0
	m.leash.contact_pole = snag
	m.dog.global_position = dog
	m.human.global_position = human
	m.human.state = m.human.HState.WALK
	m.dog.input_dir = want
	m.dog.input_active = want.length() > 0.1
	m.dog.planted = false
	m.dog.velocity = Vector2.ZERO
	m.vault_t = 0.0


func _run() -> void:
	var LC: GDScript = load("res://systems/leash_caught.gd")
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "barri"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m.frozen = true
	var post := Vector2.INF
	for p: Vector2 in m.poles:
		if m.leash.is_real_pole(p):
			post = p
			break
	_check(post.x < INF, "El Barri has a post to swing on")

	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 260), Vector2.UP)
	_check(LC.caught_now(m, 0.0), "snagged on the post, your human off it, pulling and held: caught")
	_check(not LC.caught_now(m, 200.0), "moving, she is not held, whatever she wants")
	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 260), Vector2.ZERO)
	_check(not LC.caught_now(m, 0.0), "not pulling, nothing to tell")
	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 260), Vector2.UP)
	m.dog.planted = true
	_check(not LC.caught_now(m, 0.0), "dug in is her choice")
	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 90), Vector2.UP)
	_check(LC.caught_now(m, 0.0), "your human jammed on it too is still a catch")
	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 260), Vector2.UP)
	m.human.state = m.human.HState.WHIRL
	_check(not LC.caught_now(m, 0.0), "not while your human whirls")
	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 260), Vector2.UP)
	m.vault_t = 0.3
	_check(not LC.caught_now(m, 0.0), "not mid-swing")
	_caught(m, post + Vector2(37, 11), post + Vector2(0, -80), post + Vector2(0, 260), Vector2.UP)
	_check(LC.caught_now(m, 0.0), "a bench or a table catches it as well as a post")
	m.leash.static_contacts = 0
	_check(not LC.caught_now(m, 0.0), "running free, nothing is caught")

	# two seconds of it, said once
	_caught(m, post, post + Vector2(0, -80), post + Vector2(0, 260), Vector2.UP)
	for i in range(60):
		LC.tick(m, 1.0 / 60.0)
	_check(not m.caught_said, "a second is not enough")
	for i in range(70):
		LC.tick(m, 1.0 / 60.0)
	_check(m.caught_said, "two seconds and she is told")
	var said_at: float = m.caught_t
	for i in range(200):
		LC.tick(m, 1.0 / 60.0)
	_check(m.caught_t == said_at, "once a walk")

	print("test_leash_caught: %d checks, %d failed" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
