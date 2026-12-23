extends SceneTree

# Your human against every nook on a walk: two solid things too close to pass
# between (a bench and the fountain beside it) in the way they are going, the
# dog a little past it on one side, walking on by fits and starts. Any nook
# that keeps them on one spot for SECS of wanting to walk is printed.
#
#   godot --headless --fixed-fps 60 --path . --script res://tools/crook_walk.gd -- [WALK...] [--part=K/N]

const Solids := preload("res://systems/solids.gd")
const SECS := 6
const GAP := 26.0          # narrower than your human
const LEAST := 40.0        # headway that counts as past it
const MOVED := 30.0        # going anywhere at all: not held


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var walks: Array = []
	var part := [0, 1]
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
		else:
			walks.append(a)
	if walks.is_empty():
		walks = game.LEVELS
	for i in range(walks.size()):
		if i % part[1] == part[0] % part[1]:
			await _walk(game, String(walks[i]))
	quit()


# nooks on the path: [middle, left x, right x]
func _nooks(m: Node2D) -> Array:
	var out: Array = []
	var y := float(m.GATE_Y) + 300.0
	var seen := {}
	while y < float(m.START_Y) - 300.0:
		var here: Array[Rect2] = []
		for r: Rect2 in Solids.near(m, y):
			var e: Vector2 = m.walk_edges(r.get_center().y)
			if r.get_center().x > e.x + 20.0 and r.get_center().x < e.y - 20.0 and r.size.x < 300.0:
				here.append(r)
		for i in range(here.size()):
			for j in range(i + 1, here.size()):
				var a := here[i]
				var b := here[j]
				var dx := maxf(a.position.x, b.position.x) - minf(a.end.x, b.end.x)
				var dy := maxf(a.position.y, b.position.y) - minf(a.end.y, b.end.y)
				if maxf(dx, 0.0) < GAP and maxf(dy, 0.0) < GAP and a.get_center().distance_to(b.get_center()) > 8.0:
					var box := a.merge(b)
					var key := Vector2i(box.get_center() / 16.0)
					if not seen.has(key):
						seen[key] = true
						out.append(box)
		y += 240.0
	return out


# The leash as it would lie had she walked round: past the box on her side.
# Laid straight from her to them it went through gaps no dog fits.
func _lay_round(m: Node2D, box: Rect2, side: float) -> void:
	var x := box.end.x if side > 0.0 else box.position.x
	var a: Vector2 = m.dog.global_position + m.leash.dog_offset
	var b: Vector2 = m.leash._hand_pos()
	var near := box.position.y if a.y < b.y else box.end.y
	var far := box.end.y if a.y < b.y else box.position.y
	var way: Array[Vector2] = [a, Vector2(x + side * 8.0, near), Vector2(x + side * 8.0, far), b]
	var total := 0.0
	for i in range(3):
		total += way[i].distance_to(way[i + 1])
	for k in range(m.leash.N):
		var left := total * float(k) / float(m.leash.N - 1)
		var at := b
		for i in range(3):
			var d := way[i].distance_to(way[i + 1])
			if left <= d:
				at = way[i].lerp(way[i + 1], left / maxf(d, 0.001))
				break
			left -= d
		m.leash.pts[k] = at
		m.leash.prev[k] = at


func _walk(game: Node, lvl: String) -> void:
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	var nooks := _nooks(m)
	m.queue_free()
	await process_frame
	await process_frame
	print("  %s: %d nooks" % [lvl, nooks.size()])
	var held := 0
	for i in range(nooks.size()):
		var box: Rect2 = nooks[i]
		for home: bool in [true, false]:
			# a fresh walk each time: what happened at the last nook stays there
			m = load("res://main.tscn").instantiate()
			root.add_child(m)
			if not m.is_node_ready():
				await m.ready
			await physics_frame
			m._skip_title()
			m.arriving = false
			m.frozen = false
			var way := 1.0 if home else -1.0
			if home:
				m.phase = "home"
				m.human.homeward = true
			var from := Vector2(box.get_center().x, box.position.y - 70.0 if home else box.end.y + 70.0)
			m.human.global_position = Solids.push_out(m, from, 13.0)
			# round the side with the most path left
			var e: Vector2 = m.walk_edges(box.get_center().y)
			var side := 1.0 if e.y - box.end.x > box.position.x - e.x else -1.0
			m.dog.global_position = Solids.push_out(m, Vector2((box.end.x if side > 0.0 else box.position.x) + side * 20.0, (box.end.y if home else box.position.y) + way * 110.0), 14.0)
			_lay_round(m, box, side)
			var y0: float = m.human.global_position.y
			var best := 0.0
			var walked := 0
			var at: Vector2 = m.human.global_position
			# she walks on, as a player would, and stops for them now and then
			var act := "move_down" if home else "move_up"
			for t in range(60 * SECS * 2):
				await physics_frame
				if m.human.state == m.human.HState.WALK:
					walked += 1
				if t % 90 == 0:
					Input.action_press(act)
				elif t % 90 == 45:
					Input.action_release(act)
				if m.human.global_position.distance_to(at) > MOVED:
					at = m.human.global_position
					walked = 0
				best = maxf(best, (float(m.human.global_position.y) - y0) * way)
				if best > box.size.y + 70.0 + LEAST or walked > 60 * SECS or bool(m.frozen):
					break
			Input.action_release(act)
			if walked > 60 * SECS:
				held += 1
				print("  %s %s held at (%.0f, %.0f) by %s, dog (%.0f, %.0f), headway %.0f" % [lvl, "home" if home else "out",
					m.human.global_position.x, m.human.global_position.y, box, m.dog.global_position.x, m.dog.global_position.y, best])
			m.queue_free()
			await process_frame
			await process_frame
	print("CROOKS %s: %d nooks, %d hold them" % [lvl, nooks.size(), held])
