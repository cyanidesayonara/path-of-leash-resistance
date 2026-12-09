extends SceneTree

# THE FIRST WALK, PLAYED: a beginner's run of every lesson through the real
# input actions (8-way keys, never a teleport), steering for what each card
# points at the way a player reading it would. It logs how long each lesson
# took to land, or that it ran out of patience and skipped, and photographs
# each card as it comes up and as it lands.
#
#   godot --path . --rendering-method gl_compatibility --script res://tools/tutorial_play.gd -- --out=C:/tmp/tut
#
# --only=ID stops after that lesson. --give=S is how long a lesson is tried
# before the bot skips it (default 45). Headless it plays and logs only.


var m: Node2D
var TUT: GDScript
var out_dir := ""
var shots := 0
var held: Array[String] = []
var t_lesson := 0.0
var lesson := -1
var phase := 0
var phase_t := 0.0
var report: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _shot(tag: String) -> void:
	shots += 1
	if DisplayServer.get_name() == "headless" or out_dir == "":
		return
	await process_frame
	await process_frame
	var path := "%s/%02d_%s.png" % [out_dir, shots, tag]
	root.get_viewport().get_texture().get_image().save_png(path)


func _release() -> void:
	for a in held:
		Input.action_release(a)
	held.clear()


func _hold(actions: Array) -> void:
	for a in held.duplicate():
		if not a in actions:
			Input.action_release(a)
			held.erase(a)
	for a in actions:
		if not a in held:
			Input.action_press(a)
			held.append(a)


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)


# 8-way keys toward a point, as a keyboard player steers; [] once there
func _toward(p: Vector2, near := 14.0) -> Array:
	var d: Vector2 = p - m.dog.global_position
	var out := []
	if d.length() < near:
		return out
	var n := d.normalized()
	if n.x < -0.38:
		out.append("move_left")
	elif n.x > 0.38:
		out.append("move_right")
	if n.y < -0.38:
		out.append("move_up")
	elif n.y > 0.38:
		out.append("move_down")
	return out


func _dog() -> Vector2:
	return m.dog.global_position


func _hum() -> Vector2:
	return m.human.global_position


# what a player holds this frame for lesson id
func _policy(id: String) -> Array:
	var bench: Vector2 = m.tut_hold_point(lesson)
	match id:
		"walk", "pull":
			return ["move_up"]
		"lead":
			var r: Vector2 = m.tut_ring
			# out to the far side of the ring, and lean on the leash there
			if m.human.tut_holding():
				return ["move_left"]
			var kl: Array = _toward(Vector2(r.x - 220.0, r.y - 20.0), 30.0)
			# there, lean on it: keep pulling the way the ring is
			return kl if not kl.is_empty() else ["move_left"]
		"plant":
			return ["plant"]
		"hold":
			var hh: Node2D = m.human
			# a beginner digs in when the bubble goes up, not before
			if float(hh.telegraph_t) > 0.0 or int(hh.state) == hh.HState.DASH:
				return ["plant"]
			return _toward(_hum() + Vector2(-60.0, 200.0), 40.0)
		"patience":
			if phase == 0:
				if bool(m.tut_clouded):
					phase = 1
				# haul back hard, away from your human, as a cheeky dog does
				return ["move_down"] if _dog().y < _hum().y + 40.0 else ["move_down", "move_left"]
			return _toward(_hum() + Vector2(0, -60), 40.0)
		"pee", "sniff":
			var h: Vector2 = _nearest_hydrant()
			var stand: Vector2 = h + Vector2(-26.0 if id == "pee" else 26.0, 18.0)
			var k: Array = _toward(stand, 12.0)
			if k.is_empty() and id == "pee":
				return ["pee"]
			return k
		"nose":
			for kb in m.kebabs:
				if not kb.eaten:
					return _toward(kb.pos, 6.0)
			return []
		"bark":
			var p: Vector2 = Vector2(640.0, float(TUT.at("bark")) - 20.0)
			if _dog().distance_to(p) < 60.0:
				return ["bark"]
			return _toward(p)
		"turbo":
			return ["turbo", "move_up"]
		"poop":
			# gone: stand by while your human bags it
			if int(m.poop_state) == 2:
				return []
			var g: Vector2 = TUT.poop_grass(m)
			var k2: Array = _toward(g, 14.0)
			return ["poop"] if k2.is_empty() else k2
		"vault":
			var post: Vector2 = TUT.vault_post()
			var ang: float = (_dog() - post).angle()
			# after a swing the leash is round the post: back round it the way
			# she came, until the rope comes free
			if phase == 3:
				if int(m.leash.static_contacts) == 0 or phase_t > 8.0:
					phase = 0
				return _toward(post + Vector2.from_angle(ang - 0.7) * 100.0, 4.0)
			# back off the post (a swing needs her to have left it), then the
			# ghost's arc: in from the south-west, round the far side
			if phase == 0:
				var k0: Array = _toward(post + Vector2(-170.0, 190.0), 30.0)
				if k0.is_empty():
					phase = 1
				return k0
			if phase == 1:
				var k3: Array = _toward(post + Vector2.from_angle(PI * 0.75) * 110.0, 24.0)
				if k3.is_empty():
					phase = 2
					phase_t = 0.0
				return k3
			var k8: Array = _toward(post + Vector2.from_angle(ang + 0.8) * 90.0, 4.0)
			if int(TUT.done_count(m)) > int(get_meta("vault_seen", 0)) and float(m.vault_t) <= 0.0:
				set_meta("vault_seen", int(TUT.done_count(m)))
				phase = 3
				phase_t = 0.0
			elif phase_t > 4.0:
				phase = 3
				phase_t = 0.0
			return k8 + ["turbo"]
		"fling":
			var pole: Vector2 = Vector2(640.0, float(TUT.at("fling")))
			if phase < 2:
				var a: float = (_dog() - pole).angle() - 0.9
				var k4: Array = _toward(pole + Vector2.from_angle(a) * 85.0, 4.0)
				if phase_t > 6.0:
					phase = 2
					phase_t = 0.0
				return k4 + ["turbo"]
			if phase_t > 3.0:
				phase = 0
				phase_t = 0.0
			return _toward(pole + Vector2(0, -400), 10.0) + ["turbo"]
		"grind":
			var x: float = float(TUT.LEDGE_X)
			var y0: float = TUT.at("grind")
			if phase == 0:
				var k5: Array = _toward(Vector2(x - 30.0, y0 + 160.0), 20.0)
				if k5.is_empty():
					phase = 1
				return k5
			if _dog().y < y0 - 170.0:
				phase = 0
			return ["move_up"] + (["move_right"] if _dog().x < x - 6.0 else []) + _hop_at(x)
		"teeter":
			var pond := Rect2()
			for w: Rect2 in m.water:
				if absf(w.get_center().y - float(TUT.at("teeter"))) < 300.0:
					pond = w
			if m.teeter.active:
				return ["move_left"]
			# saved one: step back from the bank and run at it again
			if int(TUT.done_count(m)) > int(get_meta("brinks", 0)):
				set_meta("brinks", int(TUT.done_count(m)))
				phase = 1
				phase_t = 0.0
			if phase == 1:
				var kb: Array = _toward(Vector2(pond.position.x - 160.0, pond.get_center().y), 20.0)
				if kb.is_empty() or phase_t > 3.0:
					phase = 0
				return kb
			return _toward(Vector2(pond.position.x - 4.0, pond.get_center().y), 2.0) + ["turbo"]
		"combo":
			var ps: Array = TUT.yard_poles(m)
			var post2: Vector2 = ps[0]
			if phase == 0:
				var k6: Array = _toward(post2 + Vector2(70.0, 120.0), 30.0)
				if k6.is_empty():
					phase = 1
				return k6
			if phase == 1:
				if _dog().y < post2.y - 200.0 or int(m.vaults_landed) > 0 and phase_t > 1.0:
					phase = 2
				return ["turbo", "move_up"]
			var l: PackedVector2Array = TUT.yard_ledge(m)
			if phase == 2:
				var k7: Array = _toward(l[0] + Vector2(-30.0, 60.0), 20.0)
				if k7.is_empty():
					phase = 3
				return k7 + ["turbo"]
			if _dog().y < l[1].y:
				phase = 0
			return ["move_up"] + (["move_right"] if _dog().x < l[0].x - 6.0 else []) + _hop_at(l[0].x)
		"dare":
			var kid: Vector2 = TUT.yard_kid(m)
			if _dog().distance_to(kid) < 120.0:
				return ["bark"] if int(Engine.get_physics_frames()) % 30 == 0 else []
			return _toward(kid + Vector2(60, 40), 30.0)
		"practice":
			return _toward(Vector2(640.0, m.GATE_Y - 200.0), 30.0)
	return []


# A beginner's hop at a ledge at x: tapped (pressed every other frame, so
# the press is new) once she is beside it and not up yet.
func _hop_at(x: float) -> Array:
	if m.grind.active or m.dog.is_airborne() or absf(_dog().x - x) > 40.0:
		return []
	return ["hop"] if int(Engine.get_physics_frames()) % 2 == 0 else []


func _nearest_hydrant() -> Vector2:
	var best := Vector2(INF, INF)
	for h in m.hydrants:
		if not h.done and _dog().distance_to(h.pos) < _dog().distance_to(best):
			best = h.pos
	return best


func _run() -> void:
	out_dir = _arg("out", "")
	if out_dir != "":
		DirAccess.make_dir_recursive_absolute(out_dir)
	var give := float(_arg("give", "45"))
	var only := _arg("only", "")
	var game = root.get_node("Game")
	game.persist = false
	game.level_id = "tutorial"
	# the run starts in the walk, as _skip_title does: no PLAY question over it
	game.ask_tutorial = false
	TUT = load("res://systems/tutorial.gd")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	var total := 0.0
	while true:
		await physics_frame
		if not is_instance_valid(m) or m.dog == null:
			print("TUT the walk went away")
			break
		var dt := 1.0 / 60.0
		total += dt
		# a menu card (THAT'S THE BASICS) stands between parts: take the tricks
		if String(m.confirm_id) == "basics":
			_release()
			await _shot("basics")
			await _tap("bark")
			continue
		var i := int(m.tut_step)
		if i != lesson:
			if lesson >= 0:
				var was := String(TUT.step(lesson).id)
				report.append("%-9s %5.1f s" % [was, t_lesson])
				print("TUT %s landed in %.1f s" % [was, t_lesson])
				await _shot(was + "_done")
			lesson = i
			t_lesson = 0.0
			phase = 0
			phase_t = 0.0
			_release()
			if i >= TUT.step_count() or String(TUT.step(i).id) in ["park", ""]:
				break
			if only != "" and String(TUT.step(i - 1).id) == only:
				break
			print("TUT card %d %s: %s / %s" % [i, TUT.step(i).id, m.tut_label.text, m.tut_hint.text])
		t_lesson += dt
		phase_t += dt
		if OS.get_cmdline_user_args().has("--debug") and int(round(total * 60.0)) % 30 == 0:
			print("DBG t%.0f step %d dog %s human %s held %s taut %s used %.0f len %.0f pull %s holdx %.0f holding %s st %d poop %d mood %d %.2f urge %s" % [total, i, _dog(), _hum(), held, m.leash.taut, m.leash.used_length(), float(m.leash_len), m.human.felt_pull, float(m.human.tut_hold_x), m.human.tut_holding(), int(m.human.state), int(m.poop_state), int(m.mood.active), float(m.mood.intensity), str(m.get("poop_urge"))])
		var id := String(TUT.step(i).id)
		# --from=ID: skip straight to that lesson, your human put at its spot
		var from := _arg("from", "")
		if from != "" and i < TUT.index_of(from):
			_release()
			await _tap("share")
			t_lesson = 0.0
			continue
		if from != "" and id == from and t_lesson < 0.02:
			var hp: Vector2 = m.tut_hold_point(i)
			var y: float = hp.y if hp.y > -1.0e9 else float(TUT.at(from)) + 150.0
			m.human.global_position = Vector2(640.0 if hp.x == INF else hp.x, y)
			m.dog.global_position = m.human.global_position + Vector2(0, -80)
			m.leash.resnap()
		var reps_now := int(TUT.done_count(m))
		if reps_now != int(get_meta("reps", 0)):
			set_meta("reps", reps_now)
			print("TUT %s rep %d at %.1f s" % [id, reps_now, t_lesson])
		# the hold lesson: a shot of each "Ooh!" as it is telegraphed
		if id == "hold" and float(m.human.telegraph_t) > 0.0 and float(m.human.telegraph_t) < 0.45 				and not has_meta("ooh_shot_%d" % TUT.done_count(m)):
			set_meta("ooh_shot_%d" % TUT.done_count(m), true)
			await _shot("hold_ooh")
		if abs(t_lesson - 1.5) < dt * 0.5:
			await _shot(id)
		if t_lesson > give:
			print("TUT %s NOT LANDED in %.0f s: skipping (dog %s, human %s)" % [id, give, _dog(), _hum()])
			report.append("%-9s SKIPPED" % id)
			await _shot(id + "_stuck")
			_release()
			await _tap("share")
			if TUT.is_free(i):
				break
			continue
		_hold(_policy(id))
	_release()
	print("TUT REPORT (%.0f s)\n  %s" % [total, "\n  ".join(report)])
	quit()
