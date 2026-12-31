extends SceneTree

# The aimed whirl (entities/human.gd): the ground shows the way your human
# would fly, a fresh tap of plant lets go that way, and nothing else does; long
# enough round it is a super whirl. And the First Walk's ghosts show it from
# what was recorded, and make way for her (world/whirl_ghost.gd).
#   godot --headless --path . --script res://tests/test_whirl_aim.gd

const DT := 1.0 / 60.0

var checks := 0
var failures := 0
var m: Node2D
var pole := Vector2.ZERO


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: %s" % what)


func _initialize() -> void:
	call_deferred("_run")


func _main(level: String) -> void:
	var game = root.get_node("Game")
	game.persist = false
	game.ask_tutorial = false
	game.level_id = level
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame


# your human on an orbit `turns` long, `round` of a turn into it, the dog south
func _orbit(turns: float, round_it: float) -> void:
	var h: Node2D = m.human
	h.state = h.HState.WALK
	h.velocity = Vector2.ZERO
	pole = m.dog.global_position + Vector2(0.0, -200.0)
	h.global_position = pole + Vector2(38.0, 0.0)
	h.start_whirl(pole, 1.0, turns)
	while h.is_whirling() and h.whirl_unwound < round_it * TAU:
		h.tick(DT)


func _tap() -> void:
	Input.action_press("plant")


# A tap counts as new for as long as its frame lasts, in or out of physics.
func _next_frame() -> void:
	for k in range(3):
		await physics_frame
		await process_frame


func _run() -> void:
	await _main("park")
	m.set_physics_process(false)
	await physics_frame
	var h: Node2D = m.human

	# too soon to let go of: nothing shown, and a tap does nothing
	_orbit(3.0, 0.1)
	_check(h.is_whirling() and not h.can_let_go() and not h.has_ground_sign(), "no aim as they are swept off their feet")
	_tap()
	h.tick(DT)
	_check(h.is_whirling(), "and a tap that early does not drop them")
	Input.action_release("plant")
	await _next_frame()

	# then the aim is on the ground, and a tap sends them exactly there
	_orbit(3.0, 0.8)
	_check(h.can_let_go() and h.has_ground_sign(), "a turn on, the ground shows where they would fly")
	h.tick(DT)
	_check(h.is_whirling(), "nobody tapping, they go on round")
	_tap()
	var aim: Vector2 = h.whirl_aim()
	var omega: float = h.whirl_omega
	h.tick(DT)
	_check(not h.is_whirling() and h.just_flung and h.let_go, "a tap lets go")
	_check(absf(h.velocity.angle_to(aim)) < (omega + 1.0) * DT + 0.02, "the way the ground showed (%.1f degrees off)"
		% rad_to_deg(absf(h.velocity.angle_to(aim))))
	_check(not h.super_whirl and h.fling_force() == 1.0, "under a turn and a half it is a plain fling")

	# still held from that tap, the next whirl is not let go of
	h.just_flung = false
	await _next_frame()
	_orbit(3.0, 0.8)
	h.tick(DT)
	_check(h.is_whirling(), "holding plant from before is not a tap")
	Input.action_release("plant")
	await _next_frame()

	# far enough round, a super whirl
	_orbit(3.0, 1.6)
	_tap()
	h.tick(DT)
	Input.action_release("plant")
	_check(h.super_whirl and h.super_flying() and h.fling_force() > 1.0, "a turn and a half and it is a super whirl")
	var beside: Vector2 = h.global_position + h.velocity.normalized().orthogonal() * 40.0
	_check(h.sweep_vel(beside).normalized().dot((beside - h.global_position).normalized()) > 0.99
		and h.sweep_reach() > 0.0, "spinning, they bowl over what is beside them too")
	var turned: float = h.super_angle
	for k in range(6):
		h.tick(DT)
	_check(absf(h.super_angle - turned) > 1.0, "and they spin")
	for k in range(120):
		h.tick(DT)
	_check(not h.super_whirl and h.state == h.HState.WALK and h.rotation == 0.0, "and walk it off")
	h.just_flung = false
	await _next_frame()

	# what it pays, and the leash coming off with them
	var bones: int = m.bones
	_orbit(3.0, 0.8)
	m.leash.setup(m.dog, h, [] as Array[Vector2], 260.0)
	_tap()
	h.tick(DT)
	Input.action_release("plant")
	m._apply_leash(DT)
	_check(m.bones == bones + 6 and m.leash.over_head and float(m.leash.furniture_lift_t) > 0.2,
		"a fling pays as it did, and what was left on the post goes with them")
	m.queue_free()
	await process_frame
	await process_frame

	await _ghosts()
	print("test_whirl_aim: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)


func _ghosts() -> void:
	var tut: GDScript = load("res://systems/tutorial.gd")
	await _main("tutorial")
	m.tut_set_off = true
	_check(m.tut_ghost == null, "no ghosts before the lesson they show")
	m.tut_step = tut.index_of("fling")
	m.human.global_position = Vector2(560.0, m.tut_hold_point(m.tut_step).y)
	m.dog.global_position = m.human.global_position + Vector2(-60.0, 100.0)
	m.leash.resnap()
	var whirled := false
	var flew := 0.0
	var shown := 0
	for k in range(420):
		await physics_frame
		var g: Node2D = m.tut_ghost
		if g != null and g.lit > 0.9:
			shown += 1
			whirled = whirled or g.human.state == g.human.HState.WHIRL
			if whirled and g.human.state != g.human.HState.WHIRL:
				flew = maxf(flew, g.human.position.length())
	_check(shown > 200, "two ghosts show the tetherball while she looks on (%d frames)" % shown)
	_check(whirled and flew > 150.0, "round the post, and off it (%.0f px)" % flew)
	_check(m.tut_ghost.global_position == tut.fling_post(), "at the lesson's own post")
	_check(int(m.flings_done) == 0 and int(m.tut_step) == tut.index_of("fling"), "and it is still hers to do")
	# with the leash on the post herself, they make way
	var post: Vector2 = tut.fling_post()
	m.human.global_position = post + Vector2(4.0, 90.0)
	m.dog.global_position = post + Vector2(4.0, -160.0)
	m.leash.setup(m.dog, m.human, m.poles, 250.0, true)
	var on := 0
	for k in range(60):
		Input.action_press("move_up")
		await physics_frame
		on += int(int(m.leash.pole_contacts) > 0)
	Input.action_release("move_up")
	_check(on > 0 and m.tut_ghost.lit <= 0.0, "the leash on the post, they make way for her")
	# and they are gone with the lesson
	tut.advance(m, false)
	for k in range(40):
		await physics_frame
	_check(m.tut_ghost == null, "and go with their lesson")
	m.queue_free()
	await process_frame
