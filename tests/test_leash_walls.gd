extends SceneTree

# A slack leash stays on the street: on a walk that bends it lay out over the
# roofs, because the rope knew posts and furniture and no walls. The pair is
# stood either side of a bend, close to the wall on its inside and then its
# outside, with slack out, and the rope is let settle.

const WALKS := ["tutorial", "oldtown", "trail", "street", "market", "gracia", "besos"]
const OVER := 14.0      # its own thickness, and the smoothing at a step

var checks := 0
var failures := 0


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for id: String in WALKS:
		game.level_id = id
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		await physics_frame
		m.set_process(false)
		m.set_physics_process(false)
		var lsh: Node2D = m.leash
		# at the start it lies on the pavement, not up the front of the way home
		lsh.resnap()
		for f in range(60):
			for p: Vector2 in lsh.pts:
				if p.y > lsh.wall_floor + 1.0:
					_check(false, "%s: the leash starts %.0f px up the way home" % [id, p.y - lsh.wall_floor])
					break
			lsh.tick(1.0 / 60.0)
		_check(is_finite(lsh.wall_floor), "%s: it knows where the pavement ends" % id)
		_check(lsh.wall_lo.size() > 300 and lsh.wall_hi.size() == lsh.wall_lo.size(), "%s: the leash knows its walls" % id)
		var worst := 0.0
		var where := Vector2.ZERO
		var y := -300.0
		while y > -4600.0:
			for side: float in [-1.0, 1.0]:
				var at: Array = []
				for yy: float in [y, y + 150.0]:
					var e: Vector2 = m.walk_edges(yy)
					at.append(Vector2(e.x + 24.0 if side < 0.0 else e.y - 24.0, yy))
				m.dog.global_position = at[0]
				m.human.global_position = at[1]
				lsh.resnap()
				for f in range(50):
					lsh.tick(1.0 / 60.0)
				for i in range(1, lsh.pts.size() - 1):
					var p: Vector2 = lsh.pts[i]
					var k := int((p.y - lsh.wall_top) / lsh.WALL_STEP)
					if k < 0 or k >= lsh.wall_lo.size() or lsh._touch[i] >= 0:
						continue
					var over := maxf(lsh.wall_lo[k] - p.x, p.x - lsh.wall_hi[k])
					if over > worst:
						worst = over
						where = p
			y -= 230.0
		_check(worst < OVER, "%s: a slack leash lies %.0f px past the wall at %s" % [id, worst, where])
		m.queue_free()
		await process_frame
	print("\n%d checks, %d failures" % [checks, failures])
	print("LEASH WALLS OK" if failures == 0 else "LEASH WALLS FAIL")
	quit(1 if failures > 0 else 0)
