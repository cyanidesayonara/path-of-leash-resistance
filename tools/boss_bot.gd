extends SceneTree
# The boss bot: fights each statue boss with real input, as a player who knows
# the rules but not the boss would - up the path to wake him, round him at a
# safe distance, out of reach while he winds up, to his face with a bark while
# he is dazed, round and round him close in his last stand to wind the leash -
# and writes down what a player would see go wrong:
#   inside      the dog or your human drawn inside him (El Mamut's face, 2026-12-15)
#   solid       him standing in something solid (a tree, a column, a wall)
#   offscreen   him out of the camera's view while the fight is on
#   banner      every banner line shown during the fight (chores do not belong)
#   hits        what hurt her or your human, and his state through the second before
#   stalls      a state held far longer than any beat should take
#   result      beaten, lost, or still going when the time ran out
#
#   godot --headless --path . --script res://tools/boss_bot.gd -- [--bosses=mamut,drac] [--runs=N] [--json=PATH]
#   godot --path . --rendering-method gl_compatibility --script res://tools/boss_bot.gd -- --bosses=mamut --out=C:/tmp/bb
#
# Rendered with --out, a shot when each kind of fault first shows, and one
# every SHOT_EVERY seconds of the fight.

const FIGHT_CAP := 240.0        # seconds of fight before giving up
const APPROACH_CAP := 120.0
const STALL_S := 25.0           # one state this long is a stall
const SHOT_EVERY := 10.0
const DEEP := 6.0               # this far inside his outline counts as inside him
const WARN_WORDS := ["WARN", "SWIPE", "STOMP", "RAKE", "SWAT", "ROAR", "GAZE", "JET", "TAIL", "PINCER", "RUSH", "POUNCE", "BENCH", "CHARGE", "RIPPLE", "BOUND", "SPRAY"]
const DAZED_WORDS := ["STUNNED", "SPENT", "SAT", "TOPPLED", "WRAPPED", "SLIDE", "SKID"]
const LAST_WORDS := ["STAND", "RETREAT"]
# each boss's last stand, wound round on his plinth (El Gat's is his ROAR)
const BAIT_AT := 55.0          # px outside him she circles to draw an attack
const LIONS_LOOP := [Vector2(400.0, -4290.0), Vector2(404.0, -4400.0), Vector2(400.0, -4290.0),
	Vector2(640.0, -4250.0), Vector2(858.0, -4250.0), Vector2(864.0, -4400.0), Vector2(858.0, -4250.0),
	Vector2(640.0, -4250.0)]
const LAST_STAND := {"mamut": "STAND", "drac": "STAND", "lleons": "STAND", "lleona": "STAND", "gat": "ROAR"}
const DONE_WORDS := ["CONTENT", "PURR"]
const ON_PLINTH := ["IDLE", "AWAKEN", "STAND", "WRAPPED", "SAT", "CONTENT", "RETREAT", "PURR"]

const BOSSES := {
	"mamut": "ciutadella", "drac": "guell", "lleons": "port", "lleona": "girona", "gat": "raval",
}

var m: Node2D
var game: Node
var out_dir := ""
var held: Array[String] = []
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	call_deferred("_run")


func _press(acts: Array) -> void:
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


func _shot(name: String) -> void:
	if out_dir == "" or DisplayServer.get_name() == "headless":
		return
	root.get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


func _boss(id: String) -> Object:
	match id:
		"mamut": return m.get("mamut")
		"drac": return m.get("drac")
		"lleons": return m.get("lleons")
		"lleona": return m.get("lleona")
		"gat": return m.get("boss_gat")
	return null


func _state_name(b: Object) -> String:
	return String(b.State.keys()[int(b.state)])


# His outline as circles [centre, radius], from how each is drawn
func _circles(id: String, b: Object) -> Array:
	var f: Vector2 = b.get("face_dir") if b.get("face_dir") != null else Vector2.DOWN
	match id:
		"mamut":
			return [[b.pos, b.BODY_R], [b.pos + f * 62.0, 46.0]]
		"drac":
			return [[b.pos + f * 50.0, 28.0], [b.pos + f * 10.0, 30.0], [b.pos - f * 25.0, 24.0]]
		"lleons":
			var out: Array = []
			for lion: Dictionary in [b.lion_a, b.lion_b]:
				var lf: Vector2 = lion.get("face_dir", Vector2.DOWN)
				out.append([lion.pos, b.BODY_R])
				out.append([(lion.pos as Vector2) + lf * 34.0, 22.0])
			return out
		"lleona":
			return [[b.pos, b.BODY_R], [b.pos + f * 50.0, 26.0]]
		"gat":
			return [[b.pos, b.BODY_R], [b.pos + f * 52.0, 26.0]]
	return []


func _centre(id: String, b: Object) -> Vector2:
	var c := _circles(id, b)
	return c[0][0] if not c.is_empty() else Vector2.ZERO


func _has(words: Array, s: String) -> bool:
	for w: String in words:
		if s.contains(w):
			return true
	return false


func _run() -> void:
	game = root.get_node("Game")
	game.persist = false
	game.ask_tutorial = false
	root.get_node("Sfx").muted = true
	var ids: Array = BOSSES.keys()
	var runs := 1
	var json_path := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--bosses="):
			ids = Array(a.substr(9).split(","))
		elif a.begins_with("--runs="):
			runs = int(a.substr(7))
		elif a.begins_with("--out="):
			out_dir = a.substr(6)
			DirAccess.make_dir_recursive_absolute(out_dir)
		elif a.begins_with("--json="):
			json_path = a.substr(7)
	var all: Array = []
	for id: String in ids:
		for k in runs:
			rng.seed = hash("%s%d" % [id, k])
			var r: Dictionary = await _fight(id, k)
			all.append(r)
			print("BOSS %s" % JSON.stringify(r))
	if json_path != "":
		FileAccess.open(json_path, FileAccess.WRITE).store_string(JSON.stringify(all, "  "))
	quit()


func _fight(id: String, run: int) -> Dictionary:
	game.level_id = BOSSES[id]
	game.quick_start = true
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m.arriving = false
	m.frozen = false
	var r := {"boss": id, "run": run, "result": "timeout before he woke", "fight_s": 0.0,
		"states": {}, "inside_dog_s": 0.0, "inside_human_s": 0.0, "inside_at": [],
		"solid_s": 0.0, "solid_at": [], "offscreen_s": 0.0, "banners": {}, "hits": [],
		"stalls": [], "hp_end": -1.0, "phases_seen": []}
	var dt := 1.0 / 60.0
	var t := 0.0
	var fight_t := -1.0
	var b: Object = null
	var orbit_sense := 1.0 if rng.randf() < 0.5 else -1.0
	var orbit_flip := rng.randf_range(4.0, 8.0)
	var last_state := ""
	var state_since := 0.0
	var recent: Array = []
	var shot_kinds := {}
	var next_shot := 0.0
	var hp0: int = m.phone_hp
	var was_fallen := false
	var was_tumbling := false
	var bark_cd := 0.0
	var lions_at := 0
	# caught on a post in the last stand, she turns back the other way
	var wound_from := Vector2.INF
	var wound_t := 0.0
	var space := (m as Node2D).get_world_2d().direct_space_state
	while true:
		b = _boss(id)
		if b == null:
			await physics_frame
			t += dt
			if t > APPROACH_CAP:
				r["result"] = "no boss on the walk"
				break
			continue
		var st := _state_name(b)
		var dog: Vector2 = m.dog.global_position
		var hum: Vector2 = m.human.global_position
		if fight_t < 0.0 and st != "IDLE":
			fight_t = 0.0
		if fight_t < 0.0 and t > APPROACH_CAP:
			break
		if _has(DONE_WORDS, st):
			r["result"] = "beaten"
			break
		if m.msg_label.visible:
			r["result"] = "lost: " + String(m.msg_label.text).split("\n")[0]
			break
		if fight_t > FIGHT_CAP:
			r["result"] = "still fighting at %d s, in %s" % [int(FIGHT_CAP), st]
			break
		# --- the policy ---------------------------------------------------
		var acts: Array = []
		var c := _centre(id, b)
		var circles := _circles(id, b)
		var reach := 0.0
		for cc: Array in circles:
			reach = maxf(reach, (cc[0] as Vector2).distance_to(c) + float(cc[1]))
		bark_cd -= dt
		if fight_t < 0.0:
			# up the path until he wakes
			var e: Vector2 = m.walk_edges(dog.y - 200.0)
			acts = _dir_acts(Vector2((e.x + e.y) * 0.5, dog.y - 200.0) - dog)
		else:
			var away := dog - c
			var dist := away.length()
			var n := away / maxf(dist, 1.0)
			var last: bool = st == LAST_STAND[id] or st == "RETREAT"
			# winding a leash means going round one way
			orbit_flip -= 0.0 if last else dt
			if orbit_flip <= 0.0:
				orbit_flip = rng.randf_range(4.0, 8.0)
				orbit_sense = -orbit_sense
			var want: Vector2
			if _has(DAZED_WORDS, st) and not st.contains("WRAPPED"):
				# to his face, and bark
				var face: Vector2 = circles[1][0] if circles.size() > 1 else c
				if id == "drac":
					# round to his nose, not up against his side
					face = b.nose_tip()
					if dog.y < b.pos.y + 40.0:
						face = Vector2(b.pos.x + (130.0 if dog.x > b.pos.x else -130.0), b.pos.y + 90.0)
				if b.get("snout_pos") != null and st == "TOPPLED":
					face = b.snout_pos
				if id == "lleons":
					# both noses: the left one's first, then his twin's
					face = b.lion_a.pos if not b.lion_a.booped else b.lion_b.pos
					# behind a plinth, back out the way she came first
					if dog.y < -4330.0:
						face = Vector2(400.0 if dog.x < 640.0 else 864.0, -4290.0)
						if absf(dog.x - face.x) > 30.0:
							face.y = -4440.0
					c = face - Vector2(0.0, 40.0)
				want = face + (face - c).normalized() * 30.0 - dog
				if dog.distance_to(face) < 90.0 and bark_cd <= 0.0:
					acts.append("bark")
					bark_cd = 0.5
			elif last:
				wound_t += dt
				if dog.distance_to(wound_from) > 40.0:
					wound_from = dog
					wound_t = 0.0
				elif wound_t > 1.5:
					wound_t = 0.0
					orbit_sense = -orbit_sense
					# off to the other lion, which takes the leash back off the post
					lions_at = posmod(lions_at + 2 * int(orbit_sense), LIONS_LOOP.size())
				# close round him, winding the leash
				want = n.orthogonal() * orbit_sense * 120.0 + n * (reach + 30.0 - dist)
				# the leash is round a post away from him: go back round it first
				var post := _caught_on(c, reach + 90.0)
				if post < Vector2.INF and id != "lleons":
					var bend := (post - hum).cross(dog - post)
					var arm := dog - post
					want = arm.normalized().orthogonal() * 120.0 * signf(bend) + arm.normalized() * (70.0 - arm.length())
				if id == "lleons":
					# never both plinths at once: round one, then the other
					if dog.distance_to(LIONS_LOOP[lions_at]) < 26.0:
						lions_at = posmod(lions_at + int(orbit_sense), LIONS_LOOP.size())
					want = LIONS_LOOP[lions_at] - dog
			elif _has(WARN_WORDS, st):
				# out of reach, sideways and away
				want = n * 160.0 + n.orthogonal() * orbit_sense * 80.0
				acts.append("turbo")
			else:
				# close enough to be swiped at, or he never tires
				want = n.orthogonal() * orbit_sense * 120.0 + n * (reach + BAIT_AT - dist)
			acts.append_array(_dir_acts(want))
		_press(acts)
		await physics_frame
		t += dt
		if fight_t < 0.0:
			continue
		fight_t += dt
		# --- the watching ------------------------------------------------
		r["states"][st] = float(r["states"].get(st, 0.0)) + dt
		if st != last_state:
			last_state = st
			state_since = 0.0
		state_since += dt
		if state_since > STALL_S and not (r["stalls"] as Array).has(st):
			(r["stalls"] as Array).append(st)
		recent.append(st)
		if recent.size() > 60:
			recent.pop_front()
		var ph = b.get("phase")
		if ph != null and not (r["phases_seen"] as Array).has(ph):
			(r["phases_seen"] as Array).append(ph)
		# inside him
		for who: Array in [["dog", dog], ["human", hum]]:
			for cc: Array in circles:
				if (who[1] as Vector2).distance_to(cc[0]) < float(cc[1]) - DEEP:
					r["inside_%s_s" % who[0]] = float(r["inside_%s_s" % who[0]]) + dt
					if (r["inside_at"] as Array).size() < 8:
						(r["inside_at"] as Array).append("%s in %s at %s, him at %s" % [who[0], st, (who[1] as Vector2).round(), c.round()])
					if not shot_kinds.has("inside"):
						shot_kinds["inside"] = true
						_shot("%s%d_inside_%s" % [id, run, who[0]])
					break
		# him in something solid
		var q := PhysicsShapeQueryParameters2D.new()
		var sh := CircleShape2D.new()
		sh.radius = float(circles[0][1]) * 0.35
		q.shape = sh
		q.transform = Transform2D(0.0, c)
		q.collision_mask = 1
		# on his own plinth, or going back to it, he stands in it by design
		var hits_solid: Array = [] if st in ON_PLINTH else space.intersect_shape(q, 4)
		for hs: Dictionary in hits_solid:
			var o: Object = hs.collider
			if o == m.dog or o == m.human:
				continue
			r["solid_s"] = float(r["solid_s"]) + dt
			if (r["solid_at"] as Array).size() < 6:
				var where: String = str((o as Node2D).global_position.round()) if o is Node2D else "?"
				var item := "%s at %s, solid %s at %s" % [st, c.round(), o.name if o is Node else str(o), where]
				if not (r["solid_at"] as Array).has(item):
					(r["solid_at"] as Array).append(item)
			if not shot_kinds.has("solid"):
				shot_kinds["solid"] = true
				_shot("%s%d_solid" % [id, run])
			break
		# in the camera's view
		var cam: Camera2D = m.get_viewport().get_camera_2d()
		if cam != null:
			var half: Vector2 = m.get_viewport().get_visible_rect().size / cam.zoom * 0.5
			var cv := cam.get_screen_center_position()
			if absf(c.x - cv.x) > half.x or absf(c.y - cv.y) > half.y:
				r["offscreen_s"] = float(r["offscreen_s"]) + dt
				if not shot_kinds.has("offscreen"):
					shot_kinds["offscreen"] = true
					_shot("%s%d_offscreen" % [id, run])
		# the banner
		var ban := String(m.feed.banner)
		if ban != "":
			var bk := "%s [%s]" % [ban, st]
			r["banners"][bk] = int(r["banners"].get(bk, 0)) + 1
		# what hurt
		var fallen: bool = m.human.is_fallen()
		var tumbling: bool = m.dog.is_tumbling()
		var hurt := ""
		if fallen and not was_fallen:
			hurt = "your human fell"
		elif tumbling and not was_tumbling:
			hurt = "she tumbled"
		elif int(m.phone_hp) < hp0:
			hurt = "phone cracked"
			hp0 = int(m.phone_hp)
		was_fallen = fallen
		was_tumbling = tumbling
		if hurt != "" and (r["hits"] as Array).size() < 20:
			var seen: Array = []
			for s0: String in recent:
				if not seen.has(s0):
					seen.append(s0)
			(r["hits"] as Array).append("%s at %d s after %s" % [hurt, int(fight_t), "/".join(seen)])
		if fight_t >= next_shot:
			_shot("%s%d_%03d" % [id, run, int(fight_t)])
			next_shot += SHOT_EVERY
	_press([])
	r["fight_s"] = snappedf(maxf(fight_t, 0.0), 0.1)
	r["hp_end"] = float(b.hp) if b != null else -1.0
	for k: String in r["states"]:
		r["states"][k] = snappedf(float(r["states"][k]), 0.1)
	for k: String in ["inside_dog_s", "inside_human_s", "solid_s", "offscreen_s"]:
		r[k] = snappedf(float(r[k]), 0.1)
	_shot("%s%d_end" % [id, run])
	m.queue_free()
	await physics_frame
	await physics_frame
	return r


# a post the leash rests on, further than `far` from the boss; INF if none
func _caught_on(c: Vector2, far: float) -> Vector2:
	var lsh = m.leash
	for i in range(mini(lsh.N, lsh._touch.size())):
		var k: int = lsh._touch[i]
		if k >= 0 and k < lsh._obs_pos.size() and lsh._obs_pos[k].distance_to(c) > far:
			return lsh._obs_pos[k]
	return Vector2.INF
