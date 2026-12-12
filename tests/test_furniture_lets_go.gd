extends SceneTree

# Furniture lets go (second grand review, finding 2): a rope caught on
# furniture alone that has held your human still for LeashCaught.LET_GO_S is
# lifted clear of furniture for LIFT_S. Poles keep their grip.
#
#   godot --headless --path . --script res://tests/test_furniture_lets_go.gd

const DT := 1.0 / 60.0
const LeashCaught := preload("res://systems/leash_caught.gd")

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


# A rope from (60, 0) to (-60, 0) with one obstacle just off its line, laid
# round it: the obstacle is in contact.
func _wrapped(furniture: bool) -> Node2D:
	var dog := Node2D.new()
	var human := Node2D.new()
	dog.global_position = Vector2(60, 0)
	human.global_position = Vector2(-60, 0)
	var leash := Node2D.new()
	leash.set_script(load("res://entities/leash.gd"))
	root.add_child(dog)
	root.add_child(human)
	root.add_child(leash)
	var obs := Vector2(0, -4)
	var poles: Array[Vector2] = [obs]
	leash.setup(dog, human, poles, 110.0)
	if furniture:
		leash.furniture_poles = [obs] as Array[Vector2]
	for _i in range(30):
		leash.tick(DT)
	return leash


func _free(leash: Node2D) -> void:
	var d: Node2D = leash.dog
	var h: Node2D = leash.human
	leash.free()
	d.free()
	h.free()


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false

	# the rope itself: a lift clears furniture, never a pole
	var lf := _wrapped(true)
	_check(int(lf.static_contacts) > 0 and int(lf.pole_contacts) == 0, "a rope over furniture touches it, and no pole")
	lf.furniture_lift_t = 0.3
	lf.tick(DT)
	_check(int(lf.static_contacts) == 0, "lifted, the rope is clear of furniture")
	for _i in range(30):
		lf.tick(DT)
	_check(float(lf.furniture_lift_t) == 0.0, "the lift runs out")
	_free(lf)
	var lp := _wrapped(false)
	_check(int(lp.pole_contacts) > 0, "a rope over a pole counts a pole contact")
	lp.furniture_lift_t = 0.3
	lp.tick(DT)
	_check(int(lp.pole_contacts) > 0, "a lift does not clear a pole")
	_free(lp)

	# the walk: held on furniture for LET_GO_S lifts the rope, not sooner
	game.level_id = "poble"
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m.set_physics_process(false)
	m.tutorial_mode = false
	var leash: Node2D = m.leash
	leash.set_physics_process(false)
	# stretched, so it reads taut
	var a: Vector2 = m.human.global_position
	var b: Vector2 = a + Vector2(0, -float(leash.rest_len) * 1.1)
	for i in range(leash.pts.size()):
		leash.pts[i] = a.lerp(b, float(i) / (leash.pts.size() - 1))
	leash.static_contacts = 1
	leash.pole_contacts = 0
	m.human.state = m.human.HState.WALK
	_check(LeashCaught.furniture_holds(m, 0.0), "a taut rope on furniture holding your human still holds them")
	_check(not LeashCaught.furniture_holds(m, 40.0), "...not while they are getting somewhere")
	var t := 0.0
	while t < LeashCaught.LET_GO_S - 0.2:
		LeashCaught.tick_let_go(m, DT)
		t += DT
	_check(float(leash.furniture_lift_t) == 0.0, "held a little under %.1f s, the rope still holds" % LeashCaught.LET_GO_S)
	for _i in range(30):
		LeashCaught.tick_let_go(m, DT)
	_check(float(leash.furniture_lift_t) > 0.0, "held %.1f s, the rope is lifted clear of the furniture" % LeashCaught.LET_GO_S)
	# a pole in the snag: never lifted
	leash.furniture_lift_t = 0.0
	m.snag_held_t = 0.0
	leash.pole_contacts = 1
	for _i in range(int(LeashCaught.LET_GO_S / DT) + 30):
		LeashCaught.tick_let_go(m, DT)
	_check(float(leash.furniture_lift_t) == 0.0, "a rope caught on a pole is never lifted")
	m.queue_free()
	await process_frame

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_furniture_lets_go: OK")
		quit(0)
	else:
		quit(1)
