extends SceneTree

# The leash went through a gap neither of them fits (two cafe chairs on Blai,
# ten pixels apart; a ride's post and its booth at the fair), and while she
# pulled your human stood against the gap for good. They lift the leash over
# and walk round. Dug in, she holds them: that is her move, and nothing lifts.

const LeashCaught := preload("res://systems/leash_caught.gd")
const SECS := 13.0
# walk, your human, her, a seed
const SPOTS := [
	["blai", Vector2(489, -3371), Vector2(499, -3678), 7],
	["blai", Vector2(448, -4092), Vector2(449, -4283), 7],
	["partit", Vector2(361, -1985), Vector2(373, -1609), 7],
	["atraccions", Vector2(745, -4534), Vector2(754, -4887), 7],
]
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _start(lvl: String, human: Vector2, dog: Vector2, s: int) -> Node2D:
	seed(s)
	root.get_node("Game").level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m._skip_title()
	m.arriving = false
	m.frozen = false
	m.human.global_position = human
	m.dog.global_position = dog
	m.leash.resnap()
	if m.dog.global_position.y > m.human.global_position.y:
		m.phase = "home"
		m.human.homeward = true
	return m


func _run() -> void:
	root.get_node("Game").persist = false
	root.get_node("Sfx").muted = true
	var lifted := false
	for s: Array in SPOTS:
		var m: Node2D = await _start(s[0], s[1], s[2], s[3])
		var t := 0
		var act := "move_down" if m.human.homeward else "move_up"
		while t < int(60 * SECS) and m.human.global_position.distance_to(s[1]) < 110.0:
			# she walks on, by fits and starts
			if t % 90 == 0:
				Input.action_press(act)
			elif t % 90 == 45:
				Input.action_release(act)
			await physics_frame
			t += 1
			lifted = lifted or bool(m.leash.over_head)
			# a call or a selfie on the way is no part of this
			if m.human.state not in [m.human.HState.WALK, m.human.HState.STUMBLE, m.human.HState.FALLEN]:
				m.human.state_t = minf(m.human.state_t, 0.0)
		Input.action_release(act)
		_check(m.human.global_position.distance_to(s[1]) >= 110.0,
			"%s: your human is still at %s after %d s, held at %s" % [s[0], m.human.global_position.round(), int(SECS), s[1]])
		for k in range(60):
			await physics_frame
		_check(not bool(m.leash.over_head) or m.human.going_round(), "%s: past it, the leash comes down again" % s[0])
		m.queue_free()
		await process_frame

	_check(lifted, "they lifted the leash over somewhere to get round")

	var m: Node2D = await _start("blai", SPOTS[0][1], SPOTS[0][2], 7)
	m.dog.planted = true
	_check(not LeashCaught.threaded(m), "dug in, she holds them: nothing is lifted")
	m.queue_free()
	await process_frame
	print("test_leash_over_chairs: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
