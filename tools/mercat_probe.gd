extends SceneTree

# MERCAT PROBE: walk El Mercat with real input, holding straight up (the walk
# out) or straight down (the walk home from the gate), or steering one way
# round every stall block, and time how long the pair spend at each block.
#
#   godot --headless --path . --script res://tools/mercat_probe.gd -- --mode=out|home --steer=none|left|right
#
# Prints one line per block (seconds the dog and your human spent within
# 300 px of its ends) and the total time to the gate or the line home.

const LIMIT := 200.0
const NEAR := 300.0
const STEER_NEAR := 220.0

var m: Node2D


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _press(actions: Array[String], now: Array[String]) -> void:
	for a in now:
		if not actions.has(a):
			Input.action_release(a)
	for a in actions:
		if not now.has(a):
			Input.action_press(a)


func _run() -> void:
	var mode := _arg("mode", "out")
	var steer := _arg("steer", "none")
	var game = root.get_node("Game")
	game.persist = false
	game.level_id = "market"
	m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	var blocks: Array[Rect2] = load("res://world/level_build.gd").MERCAT_BLOCKS
	if mode == "home":
		m.dog.global_position = Vector2(640.0, m.GATE_Y + 60.0)
		m.human.global_position = Vector2(640.0, m.GATE_Y)
		m.leash.resnap()
		m._enter_home()
	var fwd := "move_down" if mode == "home" else "move_up"
	var dog_t: Array[float] = []
	var hum_t: Array[float] = []
	for b in blocks:
		dog_t.append(0.0)
		hum_t.append(0.0)
	var held: Array[String] = []
	var t0: float = m.elapsed
	var done := false
	var dt := 1.0 / 60.0
	while float(m.elapsed) - t0 < LIMIT:
		var want: Array[String] = [fwd]
		var dp: Vector2 = m.dog.global_position
		if steer != "none":
			for b in blocks:
				var clear: bool = dp.x < b.position.x - 24.0 if steer == "left" else dp.x > b.end.x + 24.0
				if not clear and dp.y > b.position.y - STEER_NEAR and dp.y < b.end.y + STEER_NEAR:
					want.append("move_left" if steer == "left" else "move_right")
					break
		_press(want, held)
		held = want
		await physics_frame
		for i in range(blocks.size()):
			var b: Rect2 = blocks[i]
			if m.dog.global_position.y > b.position.y - NEAR and m.dog.global_position.y < b.end.y + NEAR:
				dog_t[i] += dt
			if m.human.global_position.y > b.position.y - NEAR and m.human.global_position.y < b.end.y + NEAR:
				hum_t[i] += dt
		if Engine.get_physics_frames() % 300 == 0:
			print("PROBE t=%.0f dog (%d, %d) human (%d, %d) leash %.2f %s" % [float(m.elapsed) - t0,
				int(m.dog.global_position.x), int(m.dog.global_position.y),
				int(m.human.global_position.x), int(m.human.global_position.y),
				m.leash.used_length() / m.leash.rest_len, m.human.HState.keys()[m.human.state]])
		if mode == "out" and m.phase != "out":
			done = true
			break
		if mode == "home" and (m.finished or (m.dog.global_position.y > -400.0 and m.human.global_position.y > -400.0)):
			done = true
			break
	_press([], held)
	var parts: Array[String] = []
	for i in range(blocks.size()):
		parts.append("b%d dog %.0f human %.0f" % [i, dog_t[i], hum_t[i]])
	print("PROBE RESULT %s %s %s in %.1f s | %s" % [mode, steer, "DONE" if done else "STUCK",
		float(m.elapsed) - t0, ", ".join(parts)])
	m.free()
	quit(0)
