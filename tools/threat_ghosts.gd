extends SceneTree

# THREAT GHOSTS: plays a chase walk's home leg with the autowalk bot and logs
# every solid thing a chase threat's body passes over without it mattering:
#   GHOST    its body overlaps a blocker it never reacted to
#   STANDING a machine ran it over (bonk) or slammed it, and it is still drawn
#            standing, as if it were not there
#   UNLISTED its body overlaps something the walk draws as solid (a post, a
#            tree, a bench, a stall, a solid rect) that is not among the
#            walk's bypasser blockers, so no threat can know it is there
# Each thing is reported once per run, with where and when.
#   godot --headless --path . --script res://tools/threat_ghosts.gd -- --level=neteja [--secs=90] [--out=FILE]
# Levels: any chase walk (HomeChase.profile_for has a profile). The report is
# a list to look at, not a verdict: a thing flat on the ground is fine to
# pass over.

var m: Node2D
var seen := {}
var rows: Array[String] = []
var counts := {"GHOST": 0, "STANDING": 0, "UNLISTED": 0}
var pending := {}                 # blocker id -> when its overlap began
const GRACE := 0.3                # a reaction this soon after touching counts


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var level := _arg("level", "neteja")
	var secs := float(_arg("secs", "120"))
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = level
	root.get_node("Sfx").muted = true
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = true
	await physics_frame
	if not bool(m.chase_active):
		var boss := _boss_of(m)
		if boss != null:
			await _run_boss(level, boss, secs)
			return
		print("THREAT GHOSTS %s: no chase on this walk" % level)
		quit(0)
		return
	# straight to the home leg, from just inside the gate
	var gy: float = float(m.GATE_Y) + 120.0
	m.dog.global_position = Vector2(m.walk_cx, gy + 60.0)
	m.human.global_position = Vector2(m.walk_cx, gy)
	m.leash.resnap()
	m._enter_home()
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < secs:
		await physics_frame
		t += dt
		if m.phase != "home":
			break
		if String(m.chase_phase) != "chase":
			continue
		var th: Node2D = m.chase_sweeper
		if th == null or not is_instance_valid(th):
			continue
		_audit(th, t)
	print("THREAT GHOSTS %s: %d ghost, %d standing, %d unlisted (%.0f s played)" % [
		level, counts["GHOST"], counts["STANDING"], counts["UNLISTED"], t])
	for r in rows:
		print("  " + r)
	var out := _arg("out", "")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("%s\n%s\n" % [level, "\n".join(rows)])
	quit(0)


# what the threat's body is this frame: circles {"c", "r"} and rects
func _bodies(th: Node2D) -> Array:
	var out: Array = []
	var sq = th.get("squad")
	if sq != null and sq.get("members") != null:
		for mb: Dictionary in sq.members:
			out.append({"c": mb["pos"], "r": float(sq.radius)})
		return out
	var cx: float = float(th.get("cx")) + float(th.get("sway"))
	var fy: float = float(th.get("front_y"))
	var path := String(th.get_script().resource_path)
	if path.ends_with("sweeper.gd"):
		out.append({"rect": Rect2(cx - 80.0, fy - 176.0 - 128.0, 160.0, 256.0)})
	elif th.get("half") != null and th.get("drive") != null:
		var w: float = float(th.get("half")) * float(th.get("CATCH_SPAN"))
		var depth: float = float(th.get("FLOAT_DEPTH")) if th.get("FLOAT_DEPTH") != null else float(th.get("DEPTH"))
		out.append({"rect": Rect2(cx - w, fy - depth, w * 2.0, depth)})
	else:
		# a front across the walk (the flood, the goats): its leading band
		var e: Vector2 = m.walk_edges(fy)
		var half := float(th.get("half")) if th.get("half") != null else (e.y - e.x) * 0.5
		out.append({"rect": Rect2(cx - half, fy - 90.0, half * 2.0, 90.0)})
	return out


static func _bl_rect(bl: Dictionary) -> Rect2:
	if bl.has("rect"):
		return bl["rect"]
	var c: Vector2 = bl["center"]
	var rr: float = float(bl["radius"])
	return Rect2(c - Vector2(rr, rr), Vector2(rr, rr) * 2.0)


static func _hits(body: Dictionary, r: Rect2) -> bool:
	if body.has("rect"):
		return (body["rect"] as Rect2).grow(-6.0).intersects(r)
	var c: Vector2 = body["c"]
	var rr: float = float(body["r"]) - 4.0
	var q := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
	return c.distance_squared_to(q) < rr * rr


func _log(kind: String, key: String, what: String, at: Vector2, t: float) -> void:
	if seen.has(key):
		return
	seen[key] = true
	counts[kind] += 1
	rows.append("%-8s %-22s at (%.0f, %.0f)  t=%.1f" % [kind, what, at.x, at.y, t])


func _boss_of(mm: Node2D) -> RefCounted:
	for k: String in ["mamut", "lleons", "drac", "lleona", "boss_gat"]:
		var b = mm.get(k)
		if b != null:
			return b
	return null


func _boss_bodies(boss: RefCounted) -> Array:
	var out: Array = []
	var br: float = float(boss.get("BODY_R")) if boss.get("BODY_R") != null else 44.0
	if boss.get("lion_a") != null and boss.get("lion_b") != null:
		out.append({"c": boss.lion_a.pos, "r": br})
		out.append({"c": boss.lion_b.pos, "r": br})
	elif boss.get("pos") != null:
		out.append({"c": boss.pos, "r": br})
	return out


func _run_boss(level: String, boss: RefCounted, secs: float) -> void:
	var wy: float = float(boss.get("WAKE_Y")) if boss.get("WAKE_Y") != null else float(m.GATE_Y) + 400.0
	m.dog.global_position = Vector2(m.walk_cx, wy - 40.0)
	m.human.global_position = Vector2(m.walk_cx, wy + 20.0)
	m.leash.resnap()
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < secs:
		await physics_frame
		t += dt
		if boss.in_fight() and int(boss.get("state")) != 1:
			_audit_bodies(_boss_bodies(boss), null, null, null, t, boss)
	print("THREAT GHOSTS %s (boss): %d ghost, %d standing, %d unlisted (%.0f s played)" % [
		level, counts["GHOST"], counts["STANDING"], counts["UNLISTED"], t])
	for r in rows:
		print("  " + r)
	var out := _arg("out", "")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("%s\n%s\n" % [level, "\n".join(rows)])
	quit(0)


static func _hits_blocker(body: Dictionary, bl: Dictionary) -> bool:
	if body.has("c") and bl.has("center"):
		var rr := float(body["r"]) + float(bl["radius"]) - 4.0
		return (body["c"] as Vector2).distance_squared_to(bl["center"] as Vector2) < rr * rr
	return _hits(body, _bl_rect(bl))


func _audit(th: Node2D, t: float) -> void:
	_audit_bodies(_bodies(th), th.get("drive"), th.get("squad"), th.get("_plowed"), t)


func _audit_bodies(bodies: Array, drive, sq, plowed, t: float, boss: RefCounted = null) -> void:
	if bodies.is_empty():
		return
	var lo := INF
	var hi := -INF
	for bd: Dictionary in bodies:
		var r: Rect2 = bd["rect"] if bd.has("rect") else Rect2(bd["c"] - Vector2(bd["r"], bd["r"]), Vector2(bd["r"], bd["r"]) * 2.0)
		lo = minf(lo, r.position.y)
		hi = maxf(hi, r.end.y)
	var listed: Array[Rect2] = []
	for bl: Dictionary in m.bypasser_blockers:
		var r := _bl_rect(bl)
		if r.end.y < lo - 80.0 or r.position.y > hi + 80.0:
			listed.append(r)
			continue
		listed.append(r)
		var id := String(bl.get("id", "?"))
		if id.begins_with("manhole_") or id.begins_with("cellar_"):
			continue
		if m.wrecked.has(id) or (plowed != null and plowed.has(id)):
			continue
		if sq != null and bool(sq.get("leap_low")) and ChaseSquad.is_low(id):
			continue
		for bi in range(bodies.size()):
			var bd: Dictionary = bodies[bi]
			if not _hits_blocker(bd, bl):
				continue
			if sq != null and bi < sq.members.size() and float(sq.members[bi].get("clamber_t", 0.0)) > 0.0:
				continue
			if drive != null and (drive._bonked.has(id) or drive._slammed.has(id)):
				_log("STANDING", "s" + id, id, r.get_center(), t)
			elif drive == null or not ChaseVehicle._is(id, ChaseVehicle.LIGHT):
				if not pending.has(id):
					pending[id] = t
				elif t - float(pending[id]) >= GRACE:
					_log("GHOST", "g" + id, id, r.get_center(), t)
			break
	# drawn as solid but not listed for anyone to steer round
	var drawn: Array = []
	var leg_pts: Array = []
	if boss != null and boss.get("leg_poles") != null:
		leg_pts = boss.get("leg_poles")
	for i in range(m.poles.size()):
		if boss != null and m.poles[i] in leg_pts:
			continue
		drawn.append(["post %d" % i, Rect2(m.poles[i] - Vector2(8, 8), Vector2(16, 16))])
	for i in range(m.trees.size()):
		drawn.append(["tree %d" % i, Rect2(m.trees[i] - Vector2(14, 14), Vector2(28, 28))])
	for i in range(m.benches.size()):
		drawn.append(["bench %d" % i, Rect2(m.benches[i] - Vector2(30, 10), Vector2(60, 20))])
	for i in range(m.stalls.size()):
		drawn.append(["stall %d" % i, Rect2(m.stalls[i] - Vector2(40, 25), Vector2(80, 50))])
	for i in range(m.tables.size()):
		drawn.append(["table %d" % i, Rect2(m.tables[i] - Vector2(16, 16), Vector2(32, 32))])
	for i in range(m.solid_rects.size()):
		var sr: Rect2 = m.solid_rects[i]
		if sr.size.x < 700.0 and sr.size.y < 500.0:
			drawn.append(["solid %d" % i, sr])
	for d: Array in drawn:
		var r: Rect2 = d[1]
		if r.end.y < lo or r.position.y > hi:
			continue
		var hit := false
		for bd: Dictionary in bodies:
			if _hits(bd, r):
				hit = true
				break
		if not hit:
			continue
		var covered := false
		for lr: Rect2 in listed:
			if lr.grow(6.0).intersects(r):
				covered = true
				break
		if not covered:
			_log("UNLISTED", "u" + String(d[0]), String(d[0]), r.get_center(), t)
