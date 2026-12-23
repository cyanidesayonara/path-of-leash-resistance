extends SceneTree

# Your human gets out from between two things too close to pass between. At
# Els Encants a bench stands beside the fountain, and going home with the dog
# off to that side they pushed at one and then the other and stayed there.

const SECS := 5
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	game.level_id = "encants"
	# where the dog stands, and a seed: the last three held them until a
	# sidestep that gets nowhere gave up at once
	for run: Array in [[Vector2(560, -300), 1], [Vector2(500, -320), 2],
			[Vector2(645, -312), 11], [Vector2(645, -312), 15], [Vector2(600, -310), 24]]:
		var dog: Vector2 = run[0]
		seed(int(run[1]))
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		m._skip_title()
		m.arriving = false
		m.frozen = false
		m.phase = "home"
		m.human.homeward = true
		var bench: Rect2 = Rect2(m.benches[0] - m.BENCH_BODY_SIZE * 0.5, m.BENCH_BODY_SIZE)
		var fountain: Vector2 = m.fountains[0]
		checks += 1
		if fountain.x - bench.end.x > 40.0:
			failures += 1
			print("FAIL: the bench and the fountain no longer stand close: find another nook")
		m.human.global_position = Vector2(bench.end.x + 15.0, fountain.y - 35.0)
		m.dog.global_position = dog
		m.leash.resnap()
		var walked := 0
		while walked < 60 * SECS and m.human.global_position.y < fountain.y + 20.0:
			await physics_frame
			# a call or a selfie on the way is no part of this
			if m.human.state == m.human.HState.WALK:
				walked += 1
			else:
				m.human.state_t = minf(m.human.state_t, 0.0)
		checks += 1
		if m.human.global_position.y < fountain.y + 20.0:
			failures += 1
			print("FAIL: dog at %s: still at %s after %d s of walking" % [dog, m.human.global_position.round(), SECS])
		m.queue_free()
		await process_frame
	print("test_human_crook: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
