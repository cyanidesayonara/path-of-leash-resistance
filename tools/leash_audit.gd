extends SceneTree

# The leash's pole tricks on every walk, played with real input: at up to
# --poles real posts a walk, she winds the leash round the post one way and
# then the other (--turns turns), then sprints away on the open side, and the
# audit writes one line per try of what a player would see:
#   AUDIT {"walk", "pole", "sense", "whirled", "right_way", "turns",
#          "flung", "bailed", "free", "stuck_s", "fell"}
# right_way: the orbit went the way the leash goes round the post it orbits
# (other_post: not the one she circled, which a blocked circle winds instead);
# wound_on: the leash did get wound on the post; judge whirls on those only;
# free: no rope point lies against the post 4 s after; stuck_s: seconds your
# human stood still afterwards while she pulled.
#   godot --headless --path . --script res://tools/leash_audit.gd -- \
# --let-go=DEG lets go of each whirl by hand, with a tap of plant as the aim
# passes that far round from straight at the dog: flew_way is how far they got
# along it within a second, off_deg how far off it they were at their furthest.
#   godot --headless --path . --script res://tools/leash_audit.gd -- \
#     [--let-go=90]
#     [--levels=park,street] [--poles=3] [--turns=1.6] [--pole=X,Y] [--sense=1]

const FPS := 60.0
const PULL_S := 6.0
const AFTER_S := 4.0

var m: Node2D


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _run() -> void:
	var game = root.get_node("Game")
	game.persist = false
	var levels: Array = []
	var want := _arg("levels", "")
	if want != "":
		levels = Array(want.split(","))
	else:
		levels = Array(game.LEVELS)
	var per := int(_arg("poles", "3"))
	var turns := float(_arg("turns", "1.6"))
	for lv: String in levels:
		game.level_id = lv
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for k in range(3):
			await physics_frame
		if not m.started:
			m._skip_title()
		await physics_frame
		var picked: Array[Vector2] = _poles(per)
		var one := _arg("pole", "")
		if one != "":
			var xy := one.split(",")
			picked = [Vector2(float(xy[0]), float(xy[1]))]
		var senses: Array = [float(_arg("sense", "0"))] if _arg("sense", "") != "" else [1.0, -1.0]
		for pole: Vector2 in picked:
			for sense: float in senses:
				var r := await _try(pole, sense, turns)
				r["walk"] = lv
				print("AUDIT " + JSON.stringify(r))
		_press(Vector2.ZERO, false)
		m.queue_free()
		await physics_frame
		await physics_frame
	quit(0)


# real posts clear of other posts and solids, spread down the walk
func _poles(count: int) -> Array[Vector2]:
	var kinds: PackedInt32Array = m.leash.kinds()
	var ok: Array[Vector2] = []
	for i in range(m.leash.poles.size()):
		if kinds[i] != m.leash.K_POLE:
			continue
		var p: Vector2 = m.leash.poles[i]
		var clear := true
		for q: Vector2 in m.leash.poles:
			if q != p and q.distance_to(p) < 120.0:
				clear = false
				break
		for rr: Rect2 in m.solid_rects:
			if rr.grow(90.0).has_point(p):
				clear = false
				break
		if clear and p.y < -300.0:
			ok.append(p)
	ok.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y > b.y)
	var out: Array[Vector2] = []
	if ok.is_empty():
		return out
	for k in range(count):
		var idx := int(float(k + 1) / float(count + 1) * float(ok.size()))
		var p: Vector2 = ok[clampi(idx, 0, ok.size() - 1)]
		if not out.has(p):
			out.append(p)
	return out


func _try(pole: Vector2, sense: float, turns: float) -> Dictionary:
	var h: Node2D = m.human
	# a clean start: standing, nothing armed, nothing wound
	if h.is_whirling():
		h.bail_whirl()
	for k in range(90):
		_press(Vector2.ZERO, false)
		await physics_frame
		if h.state == h.HState.WALK or h.state == h.HState.STOPPED:
			break
	m.whirl_rearm_t = 0.0
	var open_side: float = signf(float(m._cam_x()) - pole.x)
	if open_side == 0.0:
		open_side = -1.0
	h.global_position = pole + Vector2(-open_side * 44.0, 10.0)
	m.dog.global_position = pole + Vector2(-open_side * 60.0, 50.0)
	m.leash.resnap()
	m.dog.energy = 1.0
	m.phone_hp = maxi(int(m.phone_hp), 3)
	h.halt(8.0)
	for k in range(10):
		await physics_frame
	var flings0 := int(m.flings_done)
	var prev: float = (m.dog.global_position - pole).angle()
	var swept := 0.0
	var t := 0.0
	while absf(swept) < turns * TAU and t < 10.0:
		var r: Vector2 = m.dog.global_position - pole
		var tan: Vector2 = -r.orthogonal().normalized() * sense
		var want := (tan + r.normalized() * clampf((70.0 - r.length()) / 40.0, -1.0, 1.0)).normalized()
		_press(want, false)
		await physics_frame
		var a: float = (m.dog.global_position - pole).angle()
		swept += wrapf(a - prev, -PI, PI)
		prev = a
		t += 1.0 / FPS
	var res := {"pole": [roundi(pole.x), roundi(pole.y)], "sense": sense, "wound": snappedf(swept / TAU, 0.01),
		"whirled": false, "right_way": false, "turns": 0.0, "flung": false, "bailed": false}
	# she sprints straight out from the post, as anyone playing tetherball does
	var away: Vector2 = (m.dog.global_position - pole).normalized()
	t = 0.0
	var whirled := false
	# what arming saw, frame by frame, for a try that never whirls
	var gates := {"excess": 0, "strain": 0, "sweep": 0, "pole": 0, "all": 0, "frames": 0}
	var sweep_max := 0.0
	var aim_deg := _arg("let-go", "")
	var tapped := false
	var aim_from := Vector2.ZERO
	var aim_v := Vector2.ZERO
	while t < PULL_S:
		if not whirled:
			away = (m.dog.global_position - pole).normalized()
		_press(away, true)
		if aim_deg != "" and h.can_let_go() and not tapped:
			var at_dog: Vector2 = m.dog.global_position - h.global_position
			if absf(wrapf(h.whirl_aim().angle() - at_dog.angle() - deg_to_rad(float(aim_deg)), -PI, PI)) < 0.16:
				Input.action_press("plant")
				tapped = true
				aim_from = h.global_position
				res["let_go"] = true
		await physics_frame
		t += 1.0 / FPS
		if tapped:
			Input.action_release("plant")
			if not h.is_whirling():
				aim_v = h.velocity.normalized()
				res["super"] = h.super_whirl
		if not h.is_whirling():
			var L: Node2D = m.leash
			var g_ex: bool = L.used_length() - float(m.leash_len) > m.WHIRL_ARM_EXCESS
			var wp: Vector2 = m._whirl_pole()
			var g_w: bool = m._dog_strains()
			var g_e: bool = wp.x < INF and absf(L.pole_sweep(wp)) > m.WHIRL_ARM_SWEEP * TAU
			var g_p: bool = wp.x < INF
			gates.frames += 1
			gates.excess += int(g_ex)
			gates.strain += int(g_w)
			gates.sweep += int(g_e)
			gates.pole += int(g_p)
			gates.all += int(g_ex and g_w and g_e and g_p)
			sweep_max = maxf(sweep_max, absf(L.pole_sweep(pole)) / TAU)
		if h.is_whirling() and not whirled:
			whirled = true
			res.whirled = true
			# the way the leash goes round the post she orbits, which is not
			# always the one the dog circled: blocked, she winds a neighbour
			var on_wp: float = m.leash.pole_sweep(h.whirl_pole)
			res.right_way = on_wp == 0.0 or signf(float(h.whirl_dir)) == signf(on_wp)
			res["other_post"] = h.whirl_pole.distance_to(pole) > 1.0
			res.turns = snappedf(float(h.whirl_turns) / TAU, 0.01)
			res["whirl_pole"] = [h.whirl_pole.x, h.whirl_pole.y]
			res["whirl_sweep"] = snappedf(m.leash.pole_sweep(h.whirl_pole) / TAU, 0.01)
			res["audit_sweep"] = snappedf(m.leash.pole_sweep(pole) / TAU, 0.01)
		if whirled and not h.is_whirling():
			if OS.get_environment("AUDIT_TRACE") != "":
				print("RELEASE v=%s |v|=%.0f omega=%.1f unwound=%.2f/%.2f r=%.0f hp=%s" % [h.velocity.round(), h.velocity.length(), float(h.whirl_omega), float(h.whirl_unwound) / TAU, float(h.whirl_turns) / TAU, float(h.whirl_r), (h.global_position - pole).round()])
			break
	res.flung = int(m.flings_done) > flings0
	# the stop for the winding is over: from here on your human walks on
	h.halt_t = 0.0
	res.bailed = whirled and not res.flung
	# then she keeps pulling: is your human free and walking?
	var hp: Vector2 = h.global_position
	var still := 0.0
	var fell := false
	t = 0.0
	while t < AFTER_S:
		_press(away, true)
		await physics_frame
		t += 1.0 / FPS
		# stood still pinned by the post (a tug of war out in the open is play)
		if h.global_position.distance_to(hp) < 0.5 and h.global_position.distance_to(pole) < 80.0:
			still += 1.0 / FPS
		hp = h.global_position
		if h.state == h.HState.FALLEN:
			fell = true
		if tapped and t < 1.0:
			var got: Vector2 = h.global_position - aim_from
			if got.length() > float(res.get("flew", 0.0)):
				res["flew"] = roundi(got.length())
				res["flew_way"] = roundi(got.dot(aim_v))
				res["off_deg"] = roundi(rad_to_deg(absf(aim_v.angle_to(got))))
		# PoLR 2's promise: half a second after a fling she is clear of the
		# post (two body widths off it) and the leash off it
		if whirled and absf(t - 0.5) < 0.5 / FPS:
			res["clear_05"] = h.global_position.distance_to(h.whirl_pole) > 70.0 and _on_post(h.whirl_pole) == 0
			res["dist_05"] = roundi(h.global_position.distance_to(h.whirl_pole))
			res["on_05"] = _on_post(h.whirl_pole)
			res["state_05"] = h.HState.keys()[h.state]
		if OS.get_environment("AUDIT_TRACE") != "" and (int(t * FPS) % 15 == 0 or (t < 0.6 and int(t * FPS) % 3 == 0) or t < 0.07):
			var onp := 0
			for p: Vector2 in m.leash.pts:
				if p.distance_to(pole) < 40.0:
					onp += 1
			var col: KinematicCollision2D = h.get_last_slide_collision()
			if col != null:
				var cn: Object = col.get_collider()
				print("  HIT %s at %s n=%s" % [cn.name if cn is Node else str(cn), (col.get_position() - pole).round(), col.get_normal().snapped(Vector2(0.01, 0.01))])
			print("TRACE t=%.2f st=%s hp=%s dp=%s hd=%.0f dd=%.0f on=%d sweep=%.2f used=%.0f len=%.0f hv=%s slip=%.2f static=%d" % [t, h.HState.keys()[h.state], (h.global_position - pole).round(), (m.dog.global_position - pole).round(),
				h.global_position.distance_to(pole), m.dog.global_position.distance_to(pole), onp,
				m.leash.pole_sweep(pole) / TAU, m.leash.used_length(), float(m.leash_len), h.velocity.round(), float(m.leash.free_slip_t), int(m.leash.static_contacts)])
	# still on: rope points lying against the post (a straight leash passing
	# beside it sweeps up to half a turn round it, so the sweep cannot say)
	var left: float = absf(m.leash.pole_sweep(pole)) / TAU
	var on_post := _on_post(pole)
	res["free"] = on_post == 0
	res["left_turns"] = snappedf(left, 0.01)
	res["gates"] = gates
	res["sweep_max"] = snappedf(sweep_max, 0.01)
	# a post she could not wind at all (off the leash, or something in the way)
	# says nothing about the whirl
	res["wound_on"] = whirled or sweep_max > m.WHIRL_ARM_SWEEP
	res["on_post"] = on_post
	res["stuck_s"] = snappedf(still, 0.1)
	res["fell"] = fell
	_press(Vector2.ZERO, false)
	return res


func _press(v: Vector2, turbo: bool) -> void:
	_hold("move_right", maxf(v.x, 0.0))
	_hold("move_left", maxf(-v.x, 0.0))
	_hold("move_down", maxf(v.y, 0.0))
	_hold("move_up", maxf(-v.y, 0.0))
	if turbo:
		Input.action_press("turbo")
	else:
		Input.action_release("turbo")


func _hold(a: String, s: float) -> void:
	if s > 0.05:
		Input.action_press(a, s)
	else:
		Input.action_release(a)


# rope points lying against the post at `p`: within its radius and a rope's
# thickness or two
func _on_post(p: Vector2) -> int:
	var rad := 10.0
	for i in range(m.leash.poles.size()):
		if m.leash.poles[i].distance_to(p) < 1.0 and i < m.leash.pole_radii.size():
			rad = m.leash.pole_radii[i]
	var n := 0
	for q: Vector2 in m.leash.pts:
		if q.distance_to(p) < rad + 8.0:
			n += 1
	return n
