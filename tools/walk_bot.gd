extends SceneTree

# The walk bot: plays whole walks with real input, as a beginner would - up
# the path, marking the bollards it passes, hopping what blocks it, a while
# off the leash, then home - and writes down what a player would feel: how
# long each leg took, how often she or your human got nowhere, how much text
# was on screen at once, what went wrong (phone cracks, falls, a lost walk).
# For the grand review (docs/BACKLOG.md 1.83 item 7).
#
#   godot --headless --path . --script res://tools/walk_bot.gd -- [--levels=a,b] [--json=PATH]
#   godot --path . --rendering-method gl_compatibility --script res://tools/walk_bot.gd -- --levels=park --out=C:/tmp/bot
#
# Headless for numbers; rendered with --out for a shot every SHOT_EVERY s.
#
# --route=NAME plays an odd route instead of the beginner's, to find what only
# goes wrong off the happy path (the walk is still finished afterwards):
#   back       walks the wrong way from the start line for ROUTE_S
#   turn       turns for home a third of the way out, then thinks better of it
#   retrace    leaves the off-leash space at once, then tries to walk back in
#   idle       stands still at the start, and again on the way home
#   pause      pauses mid-walk and in the off-leash space, then resumes
#   mash       presses random buttons for MASH_S, seeded by the walk
#   grab       goes out of its way for whatever her jaws can take, picks it up
#              and puts it down again; "grabbed" counts them by kind
#   overshoot  walks back up the path from the door before going in
# Each walk also lists the goals it ticked (when, where, and the last things
# said, to see whether a deed was behind each) and what stood on screen longest
# without a change ("lingered": the banner, a bubble, the good-spot arrows).
# --beat-boss settles a statue boss after BOSS_S of the fight, which the bot is
# too simple to win, so the rest of a boss walk is played too.
# --clip adds what moved through something solid (tools/clip_watch.gd).

const BOSS_S := 12.0
const LINGER := 14.0             # one text up this long, or longer, is listed
const OUT_CAP := 160.0          # seconds to reach the gate before giving up
const FREE_S := 10.0            # off the leash, before heading home
const HOME_CAP := 160.0
const AHEAD := 220.0            # how far up the path she aims
const MARK_REACH := 150.0       # a bollard this near and ahead: go mark it
const STUCK_WINDOW := 1.0       # headway is judged over this long
const STUCK_SPEED := 25.0       # less headway than this, wanting to go: stuck
const SHOT_EVERY := 15.0
const BUSY := 4                 # this many texts on screen at once is busy
const ROUTE_S := 8.0            # how long a detour lasts
const IDLE_S := 30.0
const GRAB_WAY := 260.0         # the grab route goes this far for a thing
const GRAB_S := 8.0             # and gives up on it after this long
const GRAB_HOLD := 1.5          # and puts it down after this long
const MASH_S := 40.0
const MASH_ACTS := ["move_up", "move_down", "move_left", "move_right", "plant", "hop",
	"pee", "poop", "bark", "pickup", "turbo"]

var ContextPrompt: GDScript      # loaded once the autoloads are up
var m: Node2D
var game: Node
var out_dir := ""
var held: Array[String] = []
var route := ""
var beat_boss := "--beat-boss" in OS.get_cmdline_user_args()
var boss_t := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _settle_boss(dt: float) -> void:
	for b: RefCounted in [m.mamut, m.drac, m.lleona, m.boss_gat, m.lleons]:
		if b == null:
			continue
		# the port's pair are out of the fight once they sit, and wait there
		# for a boop on each nose
		if not b.in_fight() and not (b == m.lleons and b.state == b.State.SAT):
			continue
		boss_t += dt
		if boss_t < BOSS_S:
			return
		boss_t = BOSS_S - 3.0
		var states: Dictionary = b.get_script().get_script_constant_map()["State"]
		# through his own ending: up on the plinth, wound, sat down
		if b.state == states["WRAPPED"]:
			continue
		if b.state in [states.get("SAT"), states.get("SLIDE"), states.get("TOPPLED")]:
			b.transition_to(states.get("CONTENT", states.get("PURR")))
			continue
		var stand: int = states.get("STAND", states.get("ROAR"))
		b.transition_to(states["WRAPPED"] if b.state == stand else stand)


# --touch plays with fingers on the screen's own stick and buttons
var fingers: RefCounted = load("res://tools/fingers.gd").new()
var touching := "--touch" in OS.get_cmdline_user_args()


func _press(acts: Array) -> void:
	if touching:
		fingers.press(m.touch_ui, acts)
		return
	for a: String in held:
		if not acts.has(a):
			Input.action_release(a)
	for a: String in acts:
		if not held.has(a):
			Input.action_press(a)
	held.assign(acts)


func _dir_acts(v: Vector2) -> Array:
	var acts: Array = []
	if v.length() < 4.0:
		return acts
	var d := v.normalized()
	if d.x > 0.38: acts.append("move_right")
	if d.x < -0.38: acts.append("move_left")
	if d.y > 0.38: acts.append("move_down")
	if d.y < -0.38: acts.append("move_up")
	return acts


# how long each text has stood, and the longest any did
func _linger(up: Dictionary, kind: String, now: String, dt: float) -> void:
	var e: Dictionary = up.get_or_add(kind, {"text": "", "t": 0.0, "best": {}})
	if now != String(e.text):
		e.text = now
		e.t = 0.0
	if now != "":
		e.t = float(e.t) + dt
		e.best[now] = maxf(float(e.best.get(now, 0.0)), float(e.t))


func _lingered(up: Dictionary) -> Array:
	var out: Array = []
	for kind: String in up:
		for s: String in up[kind].best:
			if float(up[kind].best[s]) >= LINGER:
				out.append("%s %.0f s: %s" % [kind, up[kind].best[s], s])
	return out


func _center(y: float) -> Vector2:
	var e: Vector2 = m.walk_edges(y)
	return Vector2((e.x + e.y) * 0.5, y)


# What is on screen, by kind, added into parts when given.
func _texts_on_screen(parts := {}) -> int:
	var f: Node = m.feed
	var c := {"shout": (f.lines as Array).size(), "toast": (f.toasts as Array).size(),
		"banner": 1 if String(f.banner_shown()) != "" else 0, "say": 0, "sound": 0, "score": 0,
		"human": 1 if m.human.bubble != null and m.human.bubble.visible else 0,
		"tip": 1 if float(m.tip_t) > 0.0 else 0}
	if m.pops != null:
		for p: Dictionary in m.pops.pops:
			c[["say", "sound", "score"][int(p.kind)]] += 1
	var n := 0
	for k: String in c:
		n += int(c[k])
		parts[k] = float(parts.get(k, 0.0)) + float(c[k])
	return n


func _top(d: Dictionary, n: int) -> Array:
	var keys := d.keys()
	keys.sort_custom(func(a, b): return int(d[a]) > int(d[b]))
	var out: Array = []
	for k in keys.slice(0, n):
		out.append("%s x%d" % [k, int(d[k])])
	return out


func _note(r: Dictionary, what: String) -> void:
	if not (r["notes"] as Array).has(what):
		(r["notes"] as Array).append(what)


func _shot(name: String) -> void:
	if out_dir == "" or DisplayServer.get_name() == "headless":
		return
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))


func _run() -> void:
	game = root.get_node("Game")
	ContextPrompt = load("res://hud/context_prompt.gd")
	game.persist = false
	game.ask_tutorial = false
	root.get_node("Sfx").muted = true
	var levels: Array = Array(game.LEVELS)
	var json_path := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--levels="):
			levels = Array(a.substr(9).split(","))
		elif a.begins_with("--out="):
			out_dir = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out_dir)
		elif a.begins_with("--json="):
			json_path = a.substr(7)
		elif a.begins_with("--route="):
			route = a.substr(8)
	var all: Array = []
	for lv: String in levels:
		var r: Dictionary = await _play(lv)
		all.append(r)
		print("BOT %s" % JSON.stringify(r))
	if json_path != "":
		var f := FileAccess.open(json_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(all, "  "))
	quit()


func _play(lv: String) -> Dictionary:
	game.level_id = lv
	# straight into the walk, as "try again" does: no title screen over it
	game.quick_start = true
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	fingers.lift()
	m.arriving = false
	m.frozen = false
	var r := {"walk": lv, "route": route, "notes": [], "out_s": -1.0, "free_s": -1.0, "home_s": -1.0, "result": "timeout",
		"dog_stuck_s": 0.0, "human_stuck_s": 0.0, "busy_s": 0.0, "texts_max": 0, "texts_avg": 0.0,
		"shouts": 0, "pops": 0, "phone_lost": 0, "human_falls": 0, "dog_tumbles": 0,
		"tangles": 0, "leash_caught": false, "marks": 0, "hops": 0, "combo_best": 0,
		"stuck_at": []}
	var clip: RefCounted = load("res://tools/clip_watch.gd").new() if "--clip" in OS.get_cmdline_user_args() else null
	var hp0: int = m.phone_hp
	var t := 0.0
	var leg_t := 0.0
	var dt := 1.0 / 60.0
	var visited: Array = []
	var pee_t := 0.0
	var sample_at: Vector2 = m.dog.global_position
	var sample_t := 0.0
	var hum_at: Vector2 = m.human.global_position
	var unstick_t := 0.0
	var unstick_dir := 1.0
	var texts_sum := 0.0
	var parts := {}
	var frames := 0
	var phase0 := String(m.phase)
	var was_fallen := false
	var was_tumbling := false
	var next_shot := 2.0
	var ticked := {}
	var last_said: Array = []
	var up := {}
	r["goals"] = []
	var free_left := FREE_S
	var extra := 0.0 if route == "" else 80.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(lv)
	var mash_acts: Array = []
	var mash_next := 0.0
	var paused_at := -1.0
	var pauses := 0
	var grab_at := Vector2.INF
	var grab_kind := ""
	var grab_t := 0.0
	var hold_t := 0.0
	var carried := Vector2.INF
	var given_up: Array[Vector2] = []
	var retraced := false
	var retrace_t := -1.0
	var home_seen_t := -1.0
	var gate_dist := absf(float(m.GATE_Y) - float(m.dog.global_position.y))
	var turned := false
	while true:
		var ph := String(m.phase)
		if ph != phase0:
			if phase0 == "home" and ph == "freedom":
				_note(r, "back in the off-leash space after leaving it")
			if phase0 == "out":
				r["out_s"] = snappedf(leg_t, 0.1)
			elif phase0 == "freedom":
				r["free_s"] = snappedf(leg_t, 0.1)
			phase0 = ph
			leg_t = 0.0
		if bool(m.finished) or bool(m.arriving):
			r["home_s"] = snappedf(leg_t, 0.1)
			r["result"] = "finished"
			break
		if m.msg_label.visible:
			r["result"] = "lost: " + String(m.msg_label.text).split("\n")[0]
			break
		if (ph == "out" and leg_t > OUT_CAP + extra) or (ph == "home" and leg_t > HOME_CAP + extra) or (ph == "freedom" and leg_t > FREE_S + 50.0 + extra) or t > OUT_CAP + HOME_CAP + 60.0 + extra * 2.0:
			r["result"] = "timeout in " + ph
			break
		if beat_boss:
			_settle_boss(dt)
		var dog: Vector2 = m.dog.global_position
		var acts: Array = []
		var target: Vector2
		if ph == "out":
			target = _center(dog.y - AHEAD)
			for i in range((m.hydrants as Array).size()):
				var hp: Vector2 = m.hydrants[i].pos
				if visited.has(i) or hp.y > dog.y + 20.0 or dog.distance_to(hp) > MARK_REACH:
					continue
				target = hp
				if dog.distance_to(hp) < 40.0:
					pee_t = 1.2
					visited.append(i)
				break
		elif ph == "freedom":
			free_left -= dt
			target = _center(float(m.GATE_Y) - 260.0) if free_left > 0.0 else _center(float(m.GATE_Y) + 200.0)
		else:
			# home: to the door, past the finish line
			var door: Vector2 = m.arrival_at
			target = door + Vector2(0, 60) if door.x < INF and dog.y > door.y - AHEAD else _center(dog.y + AHEAD)
		var forced := false
		var idle := false
		var grab_press := false
		match route:
			"back":
				if ph == "out" and t < ROUTE_S:
					target = _center(dog.y + AHEAD)
			"turn":
				var gone: float = 1.0 - absf(float(m.GATE_Y) - dog.y) / maxf(gate_dist, 1.0)
				if ph == "out" and not turned and gone > 0.33:
					turned = true
					retrace_t = t
				if retrace_t >= 0.0 and t - retrace_t < ROUTE_S * 1.5 and ph == "out":
					target = _center(dog.y + AHEAD)
			"retrace":
				if ph == "freedom":
					free_left = minf(free_left, 1.0)
				elif ph == "home":
					if home_seen_t < 0.0:
						home_seen_t = t
					if not retraced and t - home_seen_t > 2.0 and t - home_seen_t < 2.0 + ROUTE_S:
						target = _center(float(m.GATE_Y) - 260.0)
					elif t - home_seen_t >= 2.0 + ROUTE_S:
						retraced = true
			"idle":
				if (ph == "out" and t < IDLE_S) or (ph == "home" and leg_t > 6.0 and leg_t < 6.0 + IDLE_S):
					idle = true
			"overshoot":
				if ph == "home" and dog.y > float(m.arrival_at.y) - AHEAD * 0.5 and not retraced:
					if retrace_t < 0.0:
						retrace_t = t
					if t - retrace_t < ROUTE_S:
						target = _center(dog.y - AHEAD)
					else:
						retraced = true
			"mash":
				if ph == "out" and t < MASH_S:
					if t >= mash_next:
						mash_acts.clear()
						for a: String in MASH_ACTS:
							if rng.randf() < 0.25:
								mash_acts.append(a)
						mash_next = t + rng.randf_range(0.1, 0.6)
					forced = true
			"grab":
				var full: bool = bool(m.dog_carrying) or m.GrabFinds.held(m) != null \
					or (m.lvl == "vic" and bool((m.vic_sausage as Dictionary).get("carried", false)))
				if full:
					if hold_t <= 0.0:
						var got: Dictionary = r.get_or_add("grabbed", {})
						got[grab_kind] = int(got.get(grab_kind, 0)) + 1
						given_up.append(grab_at)
						grab_at = Vector2.INF
					hold_t += dt
					carried = dog
					grab_press = hold_t > GRAB_HOLD and m.GrabFinds.held(m) != null and frames % 20 < 3
				elif ph != "freedom" or free_left > 0.0:
					# where it was put down it is not gone for again
					if hold_t > 0.0:
						given_up.append(carried)
					hold_t = 0.0
					var near := GRAB_WAY
					var to := Vector2.INF
					for c: Array in ContextPrompt.things(m):
						var at: Vector2 = c[1]
						if float(c[2]) < near and not given_up.any(func(g: Vector2) -> bool: return g.distance_to(at) < 40.0):
							near = float(c[2])
							to = at
							grab_kind = String(c[0])
							grab_press = near < float(c[3]) and frames % 20 < 3
					if to.x < INF:
						target = to
						grab_t = grab_t + dt if grab_at.x < INF and grab_at.distance_to(to) < 40.0 else 0.0
						grab_at = to
						if grab_t > GRAB_S:
							given_up.append(to)
							_note(r, "went for a %s at %s and could not have it" % [grab_kind, to.round()])
			"pause":
				var want_pause := (ph == "out" and leg_t > 12.0 and pauses == 0) \
					or (ph == "freedom" and leg_t > 3.0 and pauses == 1)
				if want_pause and paused_at < 0.0:
					# menus read presses once a drawn frame, not a physics step
					var why := "frozen" if bool(m.frozen) else ""
					Input.action_press("pause")
					await process_frame
					await process_frame
					Input.action_release("pause")
					await process_frame
					paused_at = t
					if not bool(m.paused):
						_note(r, "pause did not open in %s %s" % [ph, why])
				if paused_at >= 0.0:
					# held still under the menu, then resumed with back
					var stood: Vector2 = m.dog.global_position
					for i in 60:
						await physics_frame
					if (m.dog.global_position as Vector2).distance_to(stood) > 2.0:
						_note(r, "the walk ran on under the pause menu in " + ph)
					Input.action_press("bark")
					await process_frame
					await process_frame
					Input.action_release("bark")
					await process_frame
					if bool(m.paused):
						_note(r, "back did not resume in " + ph)
						load("res://hud/menu_flow.gd").resume(m)
					pauses += 1
					paused_at = -1.0
		if forced:
			acts = mash_acts.duplicate()
		elif idle:
			acts = []
		elif pee_t > 0.0:
			pee_t -= dt
			acts = ["pee"]
		else:
			var want := target - dog
			if unstick_t > 0.0:
				unstick_t -= dt
				want = Vector2(unstick_dir, 0.0) * 100.0 + Vector2(0, -40.0 if ph != "home" else 40.0)
			acts = _dir_acts(want)
			if grab_press:
				acts.append("pickup")
		# stuck: wanting to go and getting nowhere, judged over a window
		sample_t += dt
		if sample_t >= STUCK_WINDOW:
			var headway: float = dog.distance_to(sample_at) / sample_t
			var hum_way: float = (m.human.global_position as Vector2).distance_to(hum_at) / sample_t
			if pee_t <= 0.0 and not forced and not acts.is_empty() and headway < STUCK_SPEED and ph != "freedom":
				r["dog_stuck_s"] = float(r["dog_stuck_s"]) + sample_t
				if (r["stuck_at"] as Array).size() < 12:
					(r["stuck_at"] as Array).append([int(dog.x), int(dog.y)])
				unstick_t = 0.6
				unstick_dir = -unstick_dir
				acts.append("hop")
			if m.human.state == m.human.HState.WALK and hum_way < 8.0 and ph != "freedom":
				r["human_stuck_s"] = float(r["human_stuck_s"]) + sample_t
				if float(r["human_stuck_s"]) >= 20.0 and not r.has("trapped_shot"):
					r["trapped_shot"] = "%s_trapped_%d_%d" % [lv, int(m.human.global_position.x), int(m.human.global_position.y)]
					_shot(String(r["trapped_shot"]))
					r["trapped_leash"] = "%d static (%d poles) %d dynamic, human %s, dog at %s" % [int(m.leash.static_contacts), int(m.leash.pole_contacts), int(m.leash.dynamic_contacts), m.human.HState.keys()[m.human.state], m.dog.global_position.round()]
				if not r.has("human_stuck_at"):
					r["human_stuck_at"] = []
				var hpos: Vector2 = m.human.global_position
				var cell := [int(hpos.x) / 40 * 40, int(hpos.y) / 40 * 40, ph]
				if (r["human_stuck_at"] as Array).size() < 12 and not (r["human_stuck_at"] as Array).has(cell):
					(r["human_stuck_at"] as Array).append(cell)
			sample_at = dog
			hum_at = m.human.global_position
			sample_t = 0.0
		_press(acts)
		await physics_frame
		if clip != null:
			clip.look(m)
		t += dt
		leg_t += dt
		frames += 1
		var n := _texts_on_screen(parts)
		texts_sum += n
		r["texts_max"] = maxi(int(r["texts_max"]), n)
		if n >= BUSY:
			r["busy_s"] = float(r["busy_s"]) + dt
		var fallen: bool = m.human.is_fallen()
		for q: Dictionary in m.active_quests:
			if m.run_goals_hit.has(q.id) and not ticked.has(q.id):
				ticked[q.id] = true
				(r["goals"] as Array).append("%s @%ds %s (%d, %d) after %s" % [q.id, int(t), ph, int(dog.x), int(dog.y), ", ".join(last_said)])
		var pops_now: Array = m.pops.pops if m.pops != null else []
		if not pops_now.is_empty():
			var said := String(pops_now[-1].text)
			if last_said.is_empty() or last_said[-1] != said:
				last_said.append(said)
				if last_said.size() > 3:
					last_said.pop_front()
		_linger(up, "banner", String(m.feed.banner_shown()), dt)
		_linger(up, "bubble", String(m.human.bubble.text) if m.human.bubble != null and m.human.bubble.visible else "", dt)
		_linger(up, "tip", "tip" if float(m.tip_t) > 0.0 else "", dt)
		_linger(up, "arrows", "good spot" if int(m.dog.poop_cue) == 2 else "", dt)
		if fallen and not was_fallen:
			r["human_falls"] = int(r["human_falls"]) + 1
		was_fallen = fallen
		var tumbling: bool = m.dog.is_tumbling()
		if tumbling and not was_tumbling:
			r["dog_tumbles"] = int(r["dog_tumbles"]) + 1
		was_tumbling = tumbling
		r["combo_best"] = maxi(int(r["combo_best"]), int(m.combo.mult()))
		if t >= next_shot:
			_shot("%s_%03d" % [lv, int(t)])
			next_shot += SHOT_EVERY
	_press([])
	if touching:
		r["no_button"] = fingers.missing
	r["lingered"] = _lingered(up)
	r["texts_avg"] = snappedf(texts_sum / maxf(frames, 1.0), 0.1)
	var avg := {}
	for k: String in parts:
		avg[k] = snappedf(float(parts[k]) / maxf(frames, 1.0), 0.01)
	r["texts_parts"] = avg
	r["dog_stuck_s"] = snappedf(float(r["dog_stuck_s"]), 0.1)
	r["human_stuck_s"] = snappedf(float(r["human_stuck_s"]), 0.1)
	r["busy_s"] = snappedf(float(r["busy_s"]), 0.1)
	r["total_s"] = snappedf(t, 0.1)
	r["pauses"] = pauses
	r["shouts"] = int(m.feed.said_total)
	r["pops"] = int(m.pops.added_total) if m.pops != null else 0
	r["phone_lost"] = hp0 - int(m.phone_hp)
	r["tangles"] = int(m.tangles)
	r["leash_caught"] = m.get("caught_said") == true
	r["marks"] = (m.marks as Array).size()
	r["hops"] = int(m.hops)
	r["per_min_shouts"] = snappedf(float(r["shouts"]) / maxf(t / 60.0, 0.1), 0.1)
	r["per_min_pops"] = snappedf(float(r["pops"]) / maxf(t / 60.0, 0.1), 0.1)
	r["top_pops"] = _top(m.pops.added_texts if m.pops != null else {}, 6)
	r["top_shouts"] = _top(m.feed.said_texts, 6)
	r["end_state"] = "human %s at %s, dog at %s" % [m.human.HState.keys()[m.human.state], m.human.global_position.round(), m.dog.global_position.round()]
	_shot("%s_end" % lv)
	if clip != null:
		r["clips"] = clip.report()
	m.queue_free()
	await physics_frame
	await physics_frame
	return r
