extends SceneTree

# What a player sees go wrong with the leash, watched while a seeded pair of
# hands wanders each walk with real input (pulls, circles, sprints, digs in):
# per walk, how many seconds the rope lay across a post or through a solid,
# folded into a spike, shook with both of them still, jumped, or lay out past
# a wall, and how long she pulled and got nowhere; and where the worst were.
#   godot --headless --path . --fixed-fps 60 --script res://tools/leash_watch.gd -- \
#     [--levels=park,street] [--secs=60] [--seed=1] [--list=3]
# --dump=FILE appends the first few faults of each kind (--shots=4 of each,
# --kinds=fold for one kind) as JSON, the rope, its posts and the two ends;
# tools/leash_plot.py draws them on a sheet.

const FPS := 60.0
const FOLD := 1.95              # radians between two drawn segments: a spike
const FOLD_LEG := 4.0           # px each side of it, or it is lost in the strap's width
const SHAKE := 14.0             # px a second a point moves with nobody moving
const JUMP := 46.0              # px a point moves in a frame, more than the ends
const DEEP := 5.0               # px into a post or a solid before it counts

var m: Node2D
var dump := ""
var shot_n := {}
var shot_next := 0


func _initialize() -> void:
	call_deferred("_run")


func _arg(n: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + n + "="):
			return a.substr(n.length() + 3)
	return def


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	dump = _arg("dump", "")
	for lv: String in _arg("levels", "street,park,eixample,market").split(","):
		await _walk(game, lv)
	quit()


func _walk(game: Node, lv: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_arg("seed", "1")) * 7919 + hash(lv)
	seed(rng.seed)
	game.level_id = lv
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	m._skip_title()
	for k in range(5):
		await physics_frame
	shot_n.clear()
	var l: Node2D = m.leash
	var sums := {"post": 0.0, "solid": 0.0, "fold": 0.0, "shake": 0.0, "jump": 0, "stuck": 0.0, "wall": 0.0, "taut": 0.0}
	var worst: Array = []
	var held: Array[String] = []
	var next := 0.0
	var was := PackedVector2Array()
	var still_t := 0.0
	var stuck_t := 0.0
	var secs := float(_arg("secs", "60"))
	var spin := 0.0
	for f in range(int(secs * FPS)):
		var t := float(f) / FPS
		if t >= next:
			for a in held:
				Input.action_release(a)
			held.clear()
			next = t + rng.randf_range(0.5, 1.8)
			var roll := rng.randf()
			spin = 0.0
			if roll < 0.38:
				held = ["move_up"]
				if rng.randf() < 0.4:
					held.append("move_left" if rng.randf() < 0.5 else "move_right")
			elif roll < 0.6:
				spin = 1.0 if rng.randf() < 0.5 else -1.0
				next = t + 2.4
			elif roll < 0.72:
				held = ["move_left" if rng.randf() < 0.5 else "move_right"]
			elif roll < 0.82:
				held = ["move_down"]
			elif roll < 0.9:
				held = ["plant"]
			if rng.randf() < 0.3 and not held.is_empty() and held[0] != "plant":
				held.append("turbo")
			for a in held:
				Input.action_press(a)
		if spin != 0.0:
			# round and round: a post in the way winds the leash on it
			var d := Vector2.from_angle(t * 2.6 * spin)
			for a: Array in [["move_left", d.x < -0.38], ["move_right", d.x > 0.38], ["move_up", d.y < -0.38], ["move_down", d.y > 0.38]]:
				if a[1]:
					if not a[0] in held:
						Input.action_press(a[0])
						held.append(a[0])
				elif a[0] in held:
					Input.action_release(a[0])
					held.erase(a[0])
		var dog_was: Vector2 = m.dog.global_position
		await physics_frame
		if m.paused or String(m.phase) != "out" or bool(l.detached) or int(m.human.state) == m.human.HState.WHIRL:
			was = PackedVector2Array()
			continue
		if m.dead if "dead" in m else false:
			break
		var p: PackedVector2Array = l.strap_path()
		var lifted: bool = float(l.furniture_lift_t) > 0.0 or bool(l.over_head)
		var bad: Array = []
		if not lifted:
			var deep := _posts(l, p)
			if deep.z > DEEP:
				bad.append(["post", deep.z, Vector2(deep.x, deep.y)])
			var into := _rects(l, p)
			if into.z > DEEP:
				bad.append(["solid", into.z, Vector2(into.x, into.y)])
		var fold := 0.0
		var fold_at := Vector2.ZERO
		for i in range(1, p.size() - 1):
			var a := p[i] - p[i - 1]
			var b := p[i + 1] - p[i]
			if a.length() > FOLD_LEG and b.length() > FOLD_LEG and absf(a.angle_to(b)) > fold:
				fold = absf(a.angle_to(b))
				fold_at = p[i]
		if fold > FOLD:
			bad.append(["fold", fold, fold_at])
		if was.size() == p.size():
			var ends := maxf(p[0].distance_to(was[0]), p[p.size() - 1].distance_to(was[p.size() - 1]))
			var most := 0.0
			var at := Vector2.ZERO
			for i in range(1, p.size() - 1):
				if p[i].distance_to(was[i]) > most:
					most = p[i].distance_to(was[i])
					at = p[i]
			still_t = still_t + 1.0 / FPS if ends < 0.08 else 0.0
			if still_t > 1.0 and most * FPS > SHAKE:
				bad.append(["shake", most * FPS, at])
			if most > JUMP + ends:
				bad.append(["jump", most, at])
		was = p
		var wants: bool = m.dog.input_dir.length() > 0.5 and not m.dog.planted
		stuck_t = stuck_t + 1.0 / FPS if wants and m.dog.global_position.distance_to(dog_was) * FPS < 8.0 else 0.0
		if stuck_t > 1.0:
			bad.append(["stuck", stuck_t, m.dog.global_position])
		if l.taut:
			sums.taut += 1.0 / FPS
		if dump != "":
			_dump(lv, bad, p, t)
		for x: Array in bad:
			sums[x[0]] += 1 if x[0] == "jump" else 1.0 / FPS
			worst.append([x[0], snappedf(x[1], 0.1), (x[2] as Vector2).round(), snappedf(t, 0.1), m.human.HState.keys()[m.human.state], int(l.pole_contacts), int(l.static_contacts), int(l.dynamic_contacts)])
	for a in held:
		Input.action_release(a)
	var out := []
	for k: String in sums:
		out.append("%s %.1f" % [k, sums[k]])
	print("LEASH %-11s %s" % [lv, "  ".join(out)])
	var seen := {}
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for w: Array in worst:
		seen[w[0]] = int(seen.get(w[0], 0)) + 1
		if seen[w[0]] <= int(_arg("list", "2")):
			print("   ", w)
	m.queue_free()
	await process_frame


func _dump(lv: String, bad: Array, p: PackedVector2Array, t: float) -> void:
	for x: Array in bad:
		var kind := String(x[0])
		var only := _arg("kinds", "")
		if (only != "" and kind != only) or int(shot_n.get(kind, 0)) >= int(_arg("shots", "4")) or Engine.get_physics_frames() < shot_next:
			continue
		shot_n[kind] = int(shot_n.get(kind, 0)) + 1
		shot_next = Engine.get_physics_frames() + 40
		var l: Node2D = m.leash
		var box := Rect2(p[0], Vector2.ZERO)
		var rope := []
		for q in p:
			box = box.expand(q)
			rope.append([q.x, q.y])
		box = box.grow(40.0)
		var posts := []
		for i in range(l.poles.size()):
			if box.has_point(l.poles[i]):
				posts.append([l.poles[i].x, l.poles[i].y, l.pole_radii[i] if l.pole_radii.size() == l.poles.size() else l.POLE_PAD])
		for d: Vector2 in l.dynamic_obstacles:
			if box.has_point(d):
				posts.append([d.x, d.y, -4.0])
		var f := FileAccess.open(dump, FileAccess.READ_WRITE if FileAccess.file_exists(dump) else FileAccess.WRITE)
		f.seek_end()
		f.store_line(JSON.stringify({"walk": lv, "t": snappedf(t, 0.1), "kind": kind, "at": [x[2].x, x[2].y], "rope": rope, "posts": posts,
			"stretch": l.used_length() / l.rest_len, "touch": Array(l._touch), "state": m.human.HState.keys()[m.human.state]}))
		f.close()


# the deepest the rope is drawn into a post or a piece of furniture: x, y, how deep
func _posts(l: Node2D, p: PackedVector2Array) -> Vector3:
	var box := Rect2(p[0], Vector2.ZERO)
	for q in p:
		box = box.expand(q)
	box = box.grow(30.0)
	var out := Vector3.ZERO
	var radii: bool = l.pole_radii.size() == l.poles.size()
	for i in range(l.poles.size()):
		var c: Vector2 = l.poles[i]
		if not box.has_point(c) or (i >= l.let_go.x and i < l.let_go.y):
			continue
		var r: float = l.pole_radii[i] if radii else l.POLE_PAD
		for k in range(p.size() - 1):
			var q := Geometry2D.get_closest_point_to_segment(c, p[k], p[k + 1])
			var deep := r - q.distance_to(c)
			if deep > out.z:
				out = Vector3(c.x, c.y, deep)
	return out


func _rects(l: Node2D, p: PackedVector2Array) -> Vector3:
	var out := Vector3.ZERO
	for r: Rect2 in l.rope_rects:
		if not r.has_area():
			continue
		for k in range(p.size() - 1):
			if not r.intersects(Rect2(p[k], Vector2.ZERO).expand(p[k + 1]).grow(0.1)):
				continue
			for u: float in [0.0, 0.25, 0.5, 0.75]:
				var q := p[k].lerp(p[k + 1], u)
				if r.has_point(q):
					var deep := minf(minf(q.x - r.position.x, r.end.x - q.x), minf(q.y - r.position.y, r.end.y - q.y))
					if deep > out.z:
						out = Vector3(q.x, q.y, deep)
	return out
