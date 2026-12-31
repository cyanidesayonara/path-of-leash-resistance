extends SceneTree

# Loose things have weight: what she runs into rolls or slides a way and stops,
# in the picture. A lost ball rolled for several screens, a tin beside a dog
# standing still shot off, and the tennis balls a walk's name is chalked in
# flew over the lawn. Every kind of junk and every material a name is laid in
# is run through at her plain run and at full turbo.
#
#   --table prints how far each went.

const RUN := 330.0
const TURBO := 561.0
const DT := 1.0 / 60.0
# the farthest it may end up from where it lay, px, at a run and at turbo. The
# picture is 720 tall.
const JUNK_MAX := {
	"cone": [90.0, 170.0], "can": [190.0, 300.0], "bottle": [150.0, 260.0], "ball": [280.0, 420.0],
	"sack": [60.0, 80.0], "crate": [60.0, 90.0], "wetfloor": [90.0, 170.0],
}
const JUNK_MIN := 12.0          # and it does move, at a run
const NAME_MAX := [100.0, 115.0]
const STILL_MAX := 30.0         # shoved clear of somebody standing on it

var checks := 0
var failures := 0
var table := false
var m: Node2D


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	table = "--table" in OS.get_cmdline_user_args()
	call_deferred("_run")


# A body goes straight through a thing lying `off` to the side of its line.
func _junk(kind: String, speed: float, off: float) -> float:
	var c := Node2D.new()
	c.set_script(load("res://entities/cone.gd"))
	var at := Vector2(640.0, -700.0)
	c.position = at
	m.add_child(c)
	c.setup(m, m.dog, m.human, kind)
	c.set_physics_process(false)
	m.human.global_position = Vector2(640.0, 200.0)
	var dir := Vector2.UP
	m.dog.velocity = dir * speed
	for f in range(400):
		m.dog.global_position = at + Vector2(off, 0.0) - dir * 60.0 + dir * speed * DT * f if speed > 0.0 else at + Vector2(off, 0.0)
		c._physics_process(DT)
	var went: float = c.global_position.distance_to(at)
	c.free()
	return went


func _name(mat: String, speed: float) -> float:
	var sign: Dictionary = load("res://world/world_sign.gd").build("LEASH", Vector2(640.0, -700.0), 44.0, mat, 1.0, 400.0)
	var worst := 0.0
	for f in range(360):
		var p := Vector2(640.0, -600.0 - speed * DT * f)
		load("res://world/world_sign.gd").tick(sign, [[p, Vector2.UP * speed, 14.0]], [], DT, f * DT, m)
	for pc: Dictionary in sign.pieces:
		if bool(pc.alive):
			worst = maxf(worst, (pc.p as Vector2).distance_to(pc.home))
	return worst


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "tutorial"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m.set_process(false)
	m.set_physics_process(false)
	m.frozen = false
	m.riders_cache = []
	m.pairs_cache = []
	seed(5)
	for kind: String in load("res://entities/cone.gd").KINDS:
		_check(JUNK_MAX.has(kind), "%s has a weight here" % kind)
		var line := ""
		for i in 2:
			var worst := 0.0
			for off: float in [0.0, 6.0, -12.0]:
				var went := _junk(kind, [RUN, TURBO][i], off)
				worst = maxf(worst, went)
			line += " %4.0f" % worst
			_check(worst <= float(JUNK_MAX[kind][i]), "%s goes %.0f px at %.0f" % [kind, worst, [RUN, TURBO][i]])
			_check(worst >= JUNK_MIN, "%s moves when she runs into it (%.0f px)" % [kind, worst])
		var still := _junk(kind, 0.0, 6.0)
		_check(still <= STILL_MAX, "%s goes %.0f px from a dog standing still" % [kind, still])
		if table:
			print("junk %-10s%s  still %.0f" % [kind, line, still])
	var sign_script: Script = load("res://world/world_sign.gd")
	for mat: String in sign_script.FEEL:
		if bool((sign_script.FEEL[mat] as Dictionary).get("fixed", false)):
			continue
		var a := _name(mat, RUN)
		var b := _name(mat, TURBO)
		_check(a <= NAME_MAX[0] and b <= NAME_MAX[1], "a name in %s: a piece goes %.0f px at a run, %.0f at turbo" % [mat, a, b])
		if table:
			print("name %-10s %4.0f %4.0f" % [mat, a, b])
	m.queue_free()
	await process_frame
	print("\n%d checks, %d failures" % [checks, failures])
	print("KICK WEIGHT OK" if failures == 0 else "KICK WEIGHT FAIL")
	quit(1 if failures > 0 else 0)
