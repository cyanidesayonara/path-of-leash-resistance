extends SceneTree

# The off-leash space, played badly: MASH_S of random buttons in it (never the
# same way on two walks), then home. Written down is what a player would call
# broken: somebody inside something solid, your human away from the bench and
# going nowhere, a stick in two places, a bubble, a banner or the good-spot
# arrows that never go, a goal ticked without its deed, a walk home that
# starts with any of the yard still about her.
#
#   godot --headless --fixed-fps 60 --path . --script res://tools/yard_mash.gd -- [WALK...] [--part=K/N] [--seed=N]

const Solids := preload("res://systems/solids.gd")
const MASH_S := 60.0
const HOME_S := 12.0
const ACTS := ["move_up", "move_down", "move_left", "move_right", "plant", "hop",
	"pee", "poop", "bark", "pickup", "turbo"]
const LONG := 20.0

var held: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	var walks: Array = []
	var part := [0, 1]
	var salt := 0
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			part = [int(a.substr(7).get_slice("/", 0)), int(a.substr(7).get_slice("/", 1))]
		elif a.begins_with("--seed="):
			salt = int(a.substr(7))
		else:
			walks.append(a)
	if walks.is_empty():
		walks = game.LEVELS
	for i in range(walks.size()):
		if i % part[1] == part[0] % part[1]:
			await _walk(game, String(walks[i]), salt)
	quit()


func _press(acts: Array) -> void:
	for a: String in held:
		if not acts.has(a):
			Input.action_release(a)
	for a: String in acts:
		if not held.has(a):
			Input.action_press(a)
	held.assign(acts)


func _walk(game: Node, lvl: String, salt: int) -> void:
	game.level_id = lvl
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m._skip_title()
	m.arriving = false
	m.frozen = false
	var gx: float = (float(m.gate_l) + float(m.gate_r)) * 0.5
	m.human.global_position = Vector2(gx, float(m.GATE_Y) + 60.0)
	m.dog.global_position = Vector2(gx + 20.0, float(m.GATE_Y) - 20.0)
	m.leash.resnap()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lvl) + salt
	var notes := {}
	var up := {}
	var next := 0.0
	var acts: Array = []
	var t := 0.0
	var free_t := 0.0
	var home_t := 0.0
	var dt := 1.0 / 60.0
	var hum_still := 0.0
	var hum_was := ""
	var hum_at: Vector2 = m.human.global_position
	var in_solid := {"dog": 0.0, "human": 0.0}
	while t < 30.0 + MASH_S + 40.0 + HOME_S:
		t += dt
		var ph := String(m.phase)
		var dog: Vector2 = m.dog.global_position
		if m.msg_label.visible or bool(m.finished):
			break
		if ph == "out":
			acts = ["move_up"]
		elif ph == "freedom" and free_t < MASH_S:
			free_t += dt
			if t >= next:
				acts = []
				for a: String in ACTS:
					if rng.randf() < 0.28:
						acts.append(a)
				next = t + rng.randf_range(0.1, 1.2)
				# keep her in there
				if dog.y > float(m.GATE_Y) - 90.0:
					acts.erase("move_down")
		elif ph == "freedom":
			acts = []
			if absf(dog.x - gx) > 14.0:
				acts.append("move_right" if dog.x < gx else "move_left")
			if absf(dog.x - gx) < 60.0 or dog.y < float(m.GATE_Y) - 160.0:
				acts.append("move_down")
		else:
			home_t += dt
			acts = ["move_down"]
			if home_t > HOME_S:
				break
		_press(acts)
		await physics_frame
		for who: String in in_solid:
			var p: Vector2 = m.get(who).global_position
			in_solid[who] = float(in_solid[who]) + dt if Solids.blocked(m, p, 1.0) else 0.0
			if float(in_solid[who]) > 0.5:
				notes["%s inside something solid at (%d, %d)" % [who, int(p.x) / 20 * 20, int(p.y) / 20 * 20]] = t
		var h: Node2D = m.human
		var hs: String = h.HState.keys()[h.state]
		if h.global_position.distance_to(hum_at) > 12.0 or hs != hum_was:
			hum_at = h.global_position
			hum_was = hs
			hum_still = 0.0
		else:
			hum_still += dt
		if ph == "freedom" and String(m.phase) == "freedom" and hum_still > 8.0 and hs in ["GO_POOP", "GO_BIN", "BAG", "TOSS", "WALK"]:
			var benched: bool = h.parked and hs == "WALK"
			if not benched:
				notes["human going nowhere in %s at (%d, %d)" % [hs, int(h.global_position.x), int(h.global_position.y)]] = t
		_stand(up, "arrows", "good spot" if int(m.dog.poop_cue) == 2 else "", dt, notes, 25.0)
		_stand(up, "bubble", String(h.bubble.text) if h.bubble != null and h.bubble.visible and not h.parked else "", dt, notes, LONG)
		_stand(up, "tip", "tip" if float(m.tip_t) > 0.0 else "", dt, notes, LONG)
		_stand(up, "tumble", "tumbling" if m.dog.is_tumbling() else "", dt, notes, 4.0)
		_stand(up, "fallen", "human down" if h.is_fallen() else "", dt, notes, 8.0)
		if ph == "home" and home_t > 1.0:
			if m.dog.held != null and String(m.carry_text) == "":
				notes["still holding something from the yard on the way home"] = t
			if h.parked:
				notes["human still parked on the way home"] = t
			if not bool(m.leash.visible) or bool(m.leash.detached):
				notes["no leash on the way home"] = t
		if m.run_goals_hit.has("bag") and not bool(m.business_bagged):
			notes["bag ticked with nothing bagged"] = t
	_press([])
	if String(m.phase) == "freedom":
		notes["never got out of the yard, dog (%d, %d)" % [int(m.dog.global_position.x), int(m.dog.global_position.y)]] = t
	elif String(m.phase) == "out":
		notes["never got into the yard, dog (%d, %d) human (%d, %d)" % [int(m.dog.global_position.x), int(m.dog.global_position.y), int(m.human.global_position.x), int(m.human.global_position.y)]] = t
	print("YARD %s: %d notes, %s, goals %s" % [lvl, notes.size(), m.phase, ",".join(m.run_goals_hit.keys())])
	for n: String in notes:
		print("  %s at %.0f s: %s" % [lvl, notes[n], n])
	m.queue_free()
	await process_frame
	await process_frame


func _stand(up: Dictionary, kind: String, now: String, dt: float, notes: Dictionary, most: float) -> void:
	var e: Dictionary = up.get_or_add(kind, {"text": "", "t": 0.0})
	if now != String(e.text):
		e.text = now
		e.t = 0.0
	if now != "":
		e.t = float(e.t) + dt
		if float(e.t) > most:
			notes["%s up over %d s: %s" % [kind, int(most), now]] = e.t
