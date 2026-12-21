extends SceneTree

# The pair from above, up close, as they are played: real input from a script
# of steps, the camera zoomed in on the two of them, every --every'th frame
# saved, to judge the dog's and your human's walk cycle, tug, plant and
# zoomies in sequence (tools/frames_to_gif.py joins them). Deterministic at a
# fixed frame rate.
#
#   godot --path . --rendering-method gl_compatibility --fixed-fps 60 \
#     --resolution 960x600 --script res://tools/pair_capture.gd -- \
#     --level=park --steps="up:1.5;down:1.5;plant:1.5;turbo+right:1" \
#     [--out=DIR] [--every=3] [--zoom=2.5] [--y=N] [--dog=pipa] [--follow=mid|dog|human] [--log=N]
#
# Steps are actions joined with + and held for :SECONDS (up, down, left,
# right, turbo, plant, bark, pee), wait:SECONDS, fall:SECONDS (your human
# falls where they stand, then the step waits that long) or stumble:SECONDS
# (shoved sideways, as a scooter kid does). Each step's name and frame
# range are printed so a sheet can be labelled.

var m: Node2D
var out := ""
var every := 3
var log_every := 0
var frame := 0
var shots := 0
const MOVES := {"up": "move_up", "down": "move_down", "left": "move_left", "right": "move_right"}


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _run() -> void:
	out = _arg("out", "")
	every = int(_arg("every", "3"))
	log_every = int(_arg("log", "0"))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var game = root.get_node("Game")
	game.persist = false
	game.level_id = _arg("level", "park")
	if _arg("dog", "") != "":
		game.dog = _arg("dog", "")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	var y := float(_arg("y", "0"))
	if y != 0.0:
		m.dog.global_position.y = y + 40.0
		m.human.global_position.y = y
		m.leash.resnap()
	if m.cam != null:
		m.cam.zoom = Vector2.ONE * float(_arg("zoom", "2.5"))
	for step: String in _arg("steps", "up:2").split(";"):
		var parts := step.split(":")
		var secs := float(parts[1]) if parts.size() > 1 else 1.0
		var keys := parts[0].split("+")
		var first := shots
		for k in keys:
			if MOVES.has(k):
				Input.action_press(MOVES[k])
			elif not (k in ["wait", "fall", "stumble"]):
				Input.action_press(k)
		var t := 0.0
		if keys[0] == "fall":
			# fall:S knocks your human down where they stand (no phone crack)
			m.human.fall("capture", false)
		elif keys[0] == "stumble":
			# stumble:S shoves your human sideways, as a scooter kid does
			m.human.bumped(Vector2.RIGHT)
		while t < secs:
			match _arg("follow", "mid"):
				"dog": m.shot_cam = m.dog.global_position
				"human": m.shot_cam = m.human.global_position
				_: m.shot_cam = (m.dog.global_position + m.human.global_position) * 0.5
			await _frame()
			t += 1.0 / 60.0
		for k in keys:
			if MOVES.has(k):
				Input.action_release(MOVES[k])
			elif not (k in ["wait", "fall", "stumble"]):
				Input.action_release(k)
		print("STEP %s frames %d-%d" % [step, first, shots - 1])
	quit(0)


func _frame() -> void:
	await physics_frame
	frame += 1
	if log_every > 0 and frame % log_every == 0:
		print("POS %d dog %.1f,%.1f human %.1f,%.1f rope %.1f" % [frame, m.dog.global_position.x,
			m.dog.global_position.y, m.human.global_position.x, m.human.global_position.y,
			m.leash.used_length()])
	if out != "" and frame % every == 0 and DisplayServer.get_name() != "headless":
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/f%04d.png" % [out, shots])
		shots += 1
