extends SceneTree

# Records the tetherball the First Walk's two ghosts show (world/whirl_ghost.gd):
# the real lesson, played with real input and no zoomies, twice round the post
# and away, written as numbers to world/whirl_demo.gd. The ghosts can then never
# show anything the game does not do. Run it again after a change to the whirl:
#   godot --headless --path . --fixed-fps 60 --script res://tools/whirl_ghost_record.gd

const EVERY := 3                # physics frames a kept frame
const ROPE := 16                # points kept of the strap
const LAPS := 2.0
const AFTER_S := 0.9
const OUT := "res://world/whirl_demo.gd"

var m: Node2D
var post := Vector2.ZERO
var rows: Array[PackedFloat32Array] = []
var n := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	seed(7)
	var game = root.get_node("Game")
	game.persist = false
	game.level_id = "tutorial"
	game.ask_tutorial = false
	var tut: GDScript = load("res://systems/tutorial.gd")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	post = tut.fling_post()
	m.tut_step = tut.index_of("fling")
	m.tut_set_off = true
	m.human.global_position = Vector2(post.x, m.tut_hold_point(m.tut_step).y)
	m.dog.global_position = m.human.global_position + Vector2(-70.0, 40.0)
	m.leash.resnap()
	for k in range(30):
		await physics_frame
	var prev: float = (m.dog.global_position - post).angle()
	var swept := 0.0
	var t := 0.0
	while swept < LAPS * TAU and t < 12.0:
		var r: Vector2 = m.dog.global_position - post
		_press((r.orthogonal().normalized() * -1.0 + r.normalized() * clampf((72.0 - r.length()) / 40.0, -1.0, 1.0)).normalized())
		await _step()
		var a: float = (m.dog.global_position - post).angle()
		swept += absf(wrapf(a - prev, -PI, PI))
		prev = a
		t += 1.0 / 60.0
	var flung := -1.0
	var flings := int(m.flings_done)
	while t < 20.0:
		_press((m.dog.global_position - post).normalized())
		await _step()
		t += 1.0 / 60.0
		if flung < 0.0 and int(m.flings_done) > flings:
			flung = t
		if flung >= 0.0 and t - flung > AFTER_S:
			break
	_press(Vector2.ZERO)
	if flung < 0.0:
		print("no fling: nothing written")
		quit(1)
		return
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string("extends RefCounted\n\n# Written by tools/whirl_ghost_record.gd: never by hand.\n"
		+ "# One row a frame: the dog, then your human, then the strap, from the post.\n"
		+ "const FPS := %.1f\nconst ROW := %d\nconst ROPE := %d\nconst DATA: Array[float] = [\n" % [60.0 / EVERY, rows[0].size(), ROPE])
	for r in rows:
		var parts := PackedStringArray()
		for v in r:
			parts.append(str(snappedf(v, 0.01)) if absf(v) < 20.0 else str(roundi(v)))
		f.store_string("\t" + ", ".join(parts) + ",\n")
	f.store_string("]\n")
	print("GHOST %d frames, %.1f s, flung at %.1f s" % [rows.size(), rows.size() * EVERY / 60.0, flung])
	quit(0)


func _step() -> void:
	await physics_frame
	n += 1
	if n % EVERY != 0:
		return
	var d: Node2D = m.dog
	var h: Node2D = m.human
	var dp: Vector2 = d.global_position - post
	var hp: Vector2 = h.global_position - post
	var row := PackedFloat32Array([dp.x, dp.y, d.velocity.x, d.velocity.y, d.facing.angle(),
		hp.x, hp.y, h.velocity.x, h.velocity.y, h.facing_drawn().angle(), float(h.state),
		h.whirl_angle, h.whirl_r, h.whirl_omega, h.whirl_dir, float(h.super_whirl)])
	var path: PackedVector2Array = m.leash.strap_path()
	for k in range(ROPE):
		var p := path[roundi(float(k) * float(path.size() - 1) / float(ROPE - 1))] - post
		row.append(p.x)
		row.append(p.y)
	rows.append(row)


func _press(v: Vector2) -> void:
	for a: Array in [["move_right", v.x], ["move_left", -v.x], ["move_down", v.y], ["move_up", -v.y]]:
		if float(a[1]) > 0.05:
			Input.action_press(a[0], a[1])
		else:
			Input.action_release(a[0])
