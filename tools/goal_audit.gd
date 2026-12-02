extends SceneTree
# GOAL AUDIT: whether every goal on every walk can be met, and makes sense.
#
# Static (no walk is played):
#   godot --headless --path . --script res://tools/goal_audit.gd -- --static
# lists, for every walk in Game.LEVELS:
#   NOLIST   the walk has no entry in Goals.LEVEL_GOAL_IDS (it falls back to
#            La Rambla's, pickpockets and all)
#   UNKNOWN  a goal id with no definition in Goals.defs
#   DEAD     a counter the goal reads is never raised anywhere in the code
#            (only declared or reset), so nobody can meet it
#   SAMEAS   two goals on one walk read the same counters (one goal twice)
#   COUNT    a "%d" goal whose target is 1, or a goal with a target but no "%d"
# and exits 1 when any but COUNT turns up.
#
# Played (the autowalk bot drives the whole walk, out, freedom, home):
#   godot --headless --fixed-fps 60 --path . --script res://tools/goal_audit.gd -- --level=park --autowalk [--secs=600] [--out=FILE]
# taps bark every second and a half on the way, and prints each goal's best progress against its target and whether it was
# credited. The bot glides through clutter and plays no tricks, so a goal it
# misses is a lead to look at, not a verdict: "met" proves a goal can be met,
# "0" on a counted goal asks whether the walk has what it counts.
#
# Probed (each thing a counted goal counts, one at a time):
#   godot --headless --fixed-fps 60 --path . --script res://tools/goal_audit.gd -- --probe [--level=vic]
#   godot --headless --fixed-fps 60 --path . --script res://tools/goal_audit.gd -- --probe --staples [--level=park]
# stands the dog at the nearest clear spot within reach of each thing a goal
# in PROBES counts (a stall to sniff, a tree to mark, a cove to bark at), with
# your human held beside her, does the goal's action, and says whether the
# goal's own counter moved. A goal with fewer things that work than its
# target is one nobody can meet; exits 1 if there is one. --staples does the
# same for the goals every walk shares that count things (sniffs at hydrants,
# dropped snacks) on every walk that has them.

var Goals: GDScript

const SOURCE_DIRS := ["res://", "res://systems", "res://entities", "res://world",
	"res://hud", "res://autoload", "res://audio"]

# conditions read through a walk module's helper, not a bare counter on main
const HELPER_RE := "([A-Z][A-Za-z]+)\\.([a-z_]+)\\(m\\)"


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.substr(key.length() + 3)
	return fallback


func _initialize() -> void:
	call_deferred("_main")


func _main() -> void:
	# loaded here, not preloaded: goals.gd needs the autoloads to compile
	Goals = load("res://systems/goals.gd")
	if "--static" in OS.get_cmdline_user_args():
		quit(_static_audit())
		return
	if "--probe" in OS.get_cmdline_user_args():
		await _probe_audit()
		return
	await _played_audit()


# ---------------------------------------------------------------- static

# every goal's fn expression, by id, read from goals.gd's source (an entry
# may run over several lines)
static func _fn_sources() -> Dictionary:
	var out := {}
	var src := FileAccess.get_file_as_string("res://systems/goals.gd")
	var start := RegEx.create_from_string(r'^\t\t"([a-z_]+)": \{(.*)$')
	var fn_re := RegEx.create_from_string(r'"fn": func\(\) -> int: return (.*?)(\},?\s*$|,\s*$|,\s*"readout")')
	var text_re := RegEx.create_from_string(r'"text": "((?:[^"\\]|\\.)*)"')
	var target_re := RegEx.create_from_string(r'"target": (\d+)')
	var id := ""
	var body := ""
	for line in src.split("\n") + PackedStringArray(["\t\t\"end_\": {"]):
		var mt := start.search(line)
		if mt != null or (id != "" and line.begins_with("\t}")):
			if id != "":
				var f := fn_re.search(body)
				var t := text_re.search(body)
				var tg := target_re.search(body)
				out[id] = {
					"fn": f.get_string(1).strip_edges() if f != null else "",
					"text": t.get_string(1) if t != null else "",
					"target": int(tg.get_string(1)) if tg != null else 1,
				}
			id = mt.get_string(1) if mt != null else ""
			body = mt.get_string(2) if mt != null else ""
		elif id != "":
			body += "\n" + line.strip_edges()
	out.erase("end_")
	return out


static func _sources() -> Dictionary:
	var out := {}
	for d: String in SOURCE_DIRS:
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.ends_with(".gd"):
				var p: String = (d as String).path_join(f) if d != "res://" else "res://" + f
				out[p] = FileAccess.get_file_as_string(p)
	return out


# the names on main a condition reads (m.thing, or m.state.field for a walk's
# state object), helpers and finish flags aside
static func _counters(fn: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string(r'm\.([a-z_][a-z0-9_]*)(\.[a-z_][a-z0-9_]*)?(\()?')
	for mt in re.search_all(fn):
		var n := mt.get_string(1)
		if n in ["finished", "get", "dog", "combo", "lvl", "elapsed", "clock_target"]:
			continue
		# a field, not a method call or an enum
		var field := mt.get_string(2)
		if field != "" and mt.get_string(3) == "" and field.substr(1, 1) == field.substr(1, 1).to_lower():
			n += field
		if not out.has(n):
			out.append(n)
	var g := RegEx.create_from_string(r'm\.get\("([a-z_]+)"\)')
	for mt in g.search_all(fn):
		if not out.has(mt.get_string(1)):
			out.append(mt.get_string(1))
	return out


# where a counter is raised: a write whose value is not a reset
static func _raises(name: String, sources: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var w := RegEx.create_from_string(
		"\\b" + name + "\\s*(\\+=|-=|=(?!=)\\s*(.*)|\\.append\\(|\\.push_back\\(|\\[[^\\]]+\\]\\s*=(?!=))")
	var reset := RegEx.create_from_string("^(0|0\\.0|false|null|\\[\\]|\\{\\}|-1|\"\")\\s*(#.*)?$")
	for p: String in sources:
		var lines: PackedStringArray = (sources[p] as String).split("\n")
		for i in range(lines.size()):
			var line := lines[i].strip_edges()
			if line.begins_with("#"):
				continue
			for mt in w.search_all(line):
				var rhs := mt.get_string(2).strip_edges()
				var op := mt.get_string(1)
				if op.begins_with("=") and not op.begins_with("==") and reset.search(rhs) != null:
					continue
				# a declaration with its first value is not a raise either
				if line.begins_with("var ") and line.find(name) < 8 and op.begins_with("="):
					continue
				out.append("%s:%d" % [p.trim_prefix("res://"), i + 1])
				break
	return out


func _static_audit() -> int:
	var res := audit_static(root.get_node("Game").LEVELS, Goals, "--verbose" in OS.get_cmdline_user_args())
	for line: String in res.lines:
		print(line)
	return 1 if int(res.bad) > 0 else 0


# The static audit as data, for tests/test_goal_audit.gd: {"lines", "bad"},
# bad counting the problems that block a goal or repeat one.
static func audit_static(levels: Array, goals: GDScript, verbose := false) -> Dictionary:
	var lines: Array[String] = []
	var fns := _fn_sources()
	lines.append("%d goal definitions read" % fns.size())
	var sources := _sources()
	var bad := 0
	var raised_cache := {}
	var helper := RegEx.create_from_string(HELPER_RE)
	var lists: Dictionary = goals.LEVEL_GOAL_IDS
	for lvl: String in levels:
		var rows: Array[String] = []
		if not lists.has(lvl):
			rows.append("NOLIST   %s has no goal list (falls back to street's)" % lvl)
			bad += 1
		var ids: Array = lists.get(lvl, lists["street"])
		# two goals reading the same counters are one goal twice, whatever
		# else the condition says (being home, a bool() round it)
		var by_reads := {}
		for id: String in ids:
			if not fns.has(id):
				rows.append("UNKNOWN  %s" % id)
				bad += 1
				continue
			var d: Dictionary = fns[id]
			var fn: String = d.fn
			var reads := _counters(fn)
			reads.sort()
			var key := fn if reads.is_empty() else ",".join(reads)
			if by_reads.has(key):
				rows.append("SAMEAS   %s reads the same as %s: %s" % [id, by_reads[key], key])
				bad += 1
			by_reads[key] = id
			var txt: String = d.text
			if id == "spell":
				pass
			elif "%d" in txt and int(d.target) <= 1:
				rows.append("COUNT    %s says %%d of a target of %d" % [id, d.target])
			elif not "%d" in txt and int(d.target) > 1:
				rows.append("COUNT    %s has a target of %d it never states" % [id, d.target])
			if helper.search(fn) != null:
				continue
			for c in reads:
				# a state object's field is raised by its own name, wherever it is held
				var name: String = c.get_slice(".", c.get_slice_count(".") - 1)
				if not raised_cache.has(c):
					raised_cache[c] = _raises(name, sources)
				var at: Array = raised_cache[c]
				if verbose:
					rows.append("RAISED   %s: m.%s at %s" % [id, c, ", ".join(at.slice(0, 3))])
				if at.is_empty():
					rows.append("DEAD     %s: m.%s is never raised" % [id, c])
					bad += 1
		lines.append("%-12s %2d goals  %s" % [lvl, ids.size(), "ok" if rows.is_empty() else ""])
		for r in rows:
			lines.append("  " + r)
	lines.append("GOAL AUDIT static: %d problems that block or repeat a goal" % bad)
	return {"lines": lines, "bad": bad}


# ---------------------------------------------------------------- played

func _played_audit() -> void:
	var level := _arg("level", "park")
	var secs := float(_arg("secs", "600"))
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = level
	root.get_node("Sfx").muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = true
	m.dog.collision_mask = 0
	m.human.collision_mask = 0
	var best := {}
	for q: Dictionary in m.active_quests:
		best[q.id] = 0
	var t := 0.0
	var dt := 1.0 / 60.0
	var legs := {}
	var frame := 0
	while t < secs and not bool(m.finished):
		await physics_frame
		t += dt
		frame += 1
		# a bark every second and a half, as it passes whatever it passes
		if frame % 90 == 0:
			Input.action_press("bark")
		elif frame % 90 == 1:
			Input.action_release("bark")
		legs[String(m.phase)] = true
		for q: Dictionary in m.active_quests:
			var v := int(q.fn.call())
			if v > int(best[q.id]):
				best[q.id] = v
	var rows: Array[String] = []
	var met := 0
	for q: Dictionary in m.active_quests:
		var hit: bool = m.run_goals_hit.has(q.id)
		if hit:
			met += 1
		rows.append("%-20s %-4s best %3d / %-3d  %s" % [q.id, "met" if hit else "-",
			int(best[q.id]), int(q.target), Goals.quest_text(q)])
	print("GOAL AUDIT %s: %d of %d met by the bot, %s in %.0f s (legs %s)" % [
		level, met, m.active_quests.size(), "finished" if bool(m.finished) else "NOT finished",
		t, ",".join(legs.keys())])
	for r in rows:
		print("  " + r)
	var out := _arg("out", "")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("%s\n%s\n" % [level, "\n".join(rows)])
	quit(0)


# ---------------------------------------------------------------- probed

# goal id -> [walk, module, the list of things, how a thing is read, reach, action]
# how: "pt" a Vector2, "pair" an array whose first entry is the Vector2,
# "dict" a Dictionary with "pos", "rect" a Rect2 to stand in (grown by reach),
# "rectc" a Rect2's centre
const PROBES := {
	"vic_market": ["vic", "res://systems/vic.gd", "STALLS", "pt", 42.0, "stand"],
	"vic_columns": ["vic", "res://systems/vic.gd", "ARCADE_COLS", "pt", 36.0, "pee"],
	"girona_houses": ["girona", "res://systems/girona.gd", "HOUSE_SNIFFS", "pt", 52.0, "stand"],
	"poblenou_kiosks": ["poblenou", "res://systems/poblenou.gd", "KIOSKS", "pair", 62.0, "stand"],
	"poblenou_trees": ["poblenou", "res://systems/poblenou.gd", "PLANE_TREES", "pt", 38.0, "pee"],
	"xemeneies_murals": ["xemeneies", "res://systems/xemeneies.gd", "MURAL_WALLS", "rect", 36.0, "stand"],
	"xemeneies_chimneys": ["xemeneies", "res://systems/xemeneies.gd", "CHIMNEY_RECTS", "rectc", 52.0, "pee"],
	"llucia_stalls": ["llucia", "res://systems/llucia.gd", "STALLS", "pair", 62.0, "stand"],
	"llucia_trees": ["llucia", "res://systems/llucia.gd", "TREES", "pt", 38.0, "pee"],
	"santacoloma_spices": ["santacoloma", "res://systems/santacoloma.gd", "SPICE_STALLS", "pair", 62.0, "stand"],
	"santacoloma_poles": ["santacoloma", "res://systems/santacoloma.gd", "BARBER_POLES", "pt", 38.0, "pee"],
	"tarragona_mark": ["tarragona", "res://systems/tarragona.gd", "ROMAN_STONES", "pt", 28.0, "pee"],
	"ronda_coves": ["ronda", "res://systems/ronda.gd", "COVE_OVERLOOKS", "pt", 88.0, "stand"],
	"ronda_boats": ["ronda", "res://systems/ronda.gd", "COVE_OVERLOOKS", "pt", 120.0, "bark"],
	"workshops": ["poble", "res://systems/poble.gd", "WORKSHOPS", "dict", 74.0, "stand"],
	"santpau_lavender": ["santpau", "res://systems/santpau.gd", "GARDEN_BEDS", "rect", 0.0, "stand"],
}

# the staples every walk shares, probed on each walk whose list has them:
# goal id -> [main's list of things (each with .pos), reach, action]
const STAPLES := {
	"sniff": ["hydrants", 55.0, "stand"],
	"snack": ["kebabs", 26.0, "stand"],
}

const DOG_R := 16.0


func _probe_audit() -> void:
	var only := _arg("level", "")
	var bad := 0
	var levels := {}
	if "--staples" in OS.get_cmdline_user_args():
		for lv: String in root.get_node("Game").LEVELS:
			if only != "" and only != lv:
				continue
			for id: String in STAPLES:
				if id in (Goals.LEVEL_GOAL_IDS.get(lv, []) as Array):
					bad += await _probe_goal(lv, id)
		print("GOAL AUDIT staples: %d goals nobody can meet" % bad)
		quit(1 if bad > 0 else 0)
		return
	for id: String in PROBES:
		var lv: String = PROBES[id][0]
		if only == "" or only == lv:
			if not levels.has(lv):
				levels[lv] = []
			(levels[lv] as Array).append(id)
	for lv: String in levels:
		for id: String in levels[lv]:
			bad += await _probe_goal(lv, id)
	print("GOAL AUDIT probe: %d goals nobody can meet" % bad)
	quit(1 if bad > 0 else 0)


func _things(spec: Array) -> Array:
	var script: GDScript = load(String(spec[1]))
	var raw: Array = script.get_script_constant_map()[String(spec[2])]
	var out: Array = []
	for t in raw:
		match String(spec[3]):
			"pt": out.append(t)
			"pair": out.append(t[0])
			"dict": out.append(t["pos"])
			"rect", "rectc": out.append(t)
	return out


func _blocked(m: Node2D, p: Vector2) -> bool:
	var e: Vector2 = m.walk_edges(p.y)
	if p.x < e.x + DOG_R or p.x > e.y - DOG_R:
		return true
	for bl: Dictionary in m.bypasser_blockers:
		if bl.has("rect"):
			if (bl["rect"] as Rect2).grow(DOG_R - 2.0).has_point(p):
				return true
		elif p.distance_to(bl["center"]) < float(bl["radius"]) + DOG_R - 2.0:
			return true
	for r: Rect2 in m.solid_rects:
		if r.grow(DOG_R - 2.0).has_point(p):
			return true
	return false


static func _centre(thing, how: String) -> Vector2:
	if how == "rect" or how == "rectc":
		return (thing as Rect2).get_center()
	return thing


# the nearest clear spot to stand at for this thing, or INF if none
func _spot(m: Node2D, thing, how: String, reach: float) -> Vector2:
	if how == "rect":
		var r: Rect2 = (thing as Rect2).grow(reach - 4.0)
		var c := r.get_center()
		var best := Vector2(INF, INF)
		var step := 8.0
		var x := r.position.x + 4.0
		while x < r.end.x:
			var y := r.position.y + 4.0
			while y < r.end.y:
				var p := Vector2(x, y)
				if not _blocked(m, p) and p.distance_to(c) < best.distance_to(c):
					best = p
				y += step
			x += step
		return best
	var at: Vector2 = (thing as Rect2).get_center() if how == "rectc" else thing
	var rad := 0.0
	while rad <= reach * 0.85:
		var n := 1 if rad == 0.0 else 24
		for k in range(n):
			var p := at + Vector2.from_angle(TAU * float(k) / float(n)) * rad
			if not _blocked(m, p):
				return p
		rad += 4.0
	return Vector2(INF, INF)


func _probe_goal(lv: String, id: String) -> int:
	var staple := not PROBES.has(id)
	var spec: Array = [lv, "", "", "pt", float(STAPLES[id][1]), String(STAPLES[id][2])] if staple else PROBES[id]
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = lv
	root.get_node("Sfx").muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	m.auto_walk = false
	var q: Dictionary = {}
	for qq: Dictionary in m.active_quests:
		if String(qq.id) == id:
			q = qq
	var rows: Array[String] = []
	var works := 0
	var things: Array = []
	if staple:
		for t in m.get(String(STAPLES[id][0])):
			things.append(t.pos)
	else:
		things = _things(spec)
	if q.is_empty():
		rows.append("not on this walk's goal list")
	for i in range(things.size()):
		if q.is_empty():
			break
		var at: Vector2 = _centre(things[i], String(spec[3]))
		var spot := _spot(m, things[i], String(spec[3]), float(spec[4]))
		var walked := false
		if spot.x == INF:
			# nowhere clear within reach by this tool's reckoning: start from
			# further out and let the game's own collision say how close she gets
			spot = _spot(m, at, "pt", 260.0)
			walked = true
			if spot.x == INF:
				rows.append("#%d %s: nowhere clear within 220 px" % [i, str(at)])
				continue
		var before := int(q.fn.call())
		var e: Vector2 = m.walk_edges(spot.y)
		var side := 1.0 if spot.x < (e.x + e.y) * 0.5 else -1.0
		var hp := spot + Vector2(side * 40.0, 0.0)
		m.pee = 1.0
		m.dog.energy = 1.0
		var action := String(spec[5])
		m.dog.global_position = spot
		m.dog.velocity = Vector2.ZERO
		m.human.global_position = hp
		m.leash.resnap()
		if walked:
			m.dog.auto = true
			for f in range(120):
				m.dog.auto_move = (at - m.dog.global_position).normalized() * 0.5
				m.human.global_position = hp
				m.human.velocity = Vector2.ZERO
				await physics_frame
			m.dog.auto_move = Vector2.ZERO
		for f in range(150):
			if not walked:
				m.dog.global_position = spot
			m.dog.velocity = Vector2.ZERO
			m.human.global_position = hp
			m.human.velocity = Vector2.ZERO
			if action == "pee" and f >= 10:
				Input.action_press("pee")
			if action == "bark" and f % 40 == 10:
				Input.action_press("bark")
			elif action == "bark" and f % 40 == 11:
				Input.action_release("bark")
			await physics_frame
		m.dog.auto = false
		Input.action_release("pee")
		Input.action_release("bark")
		await physics_frame
		var after := int(q.fn.call())
		if after > before:
			works += 1
		else:
			rows.append("#%d %s: %s %s, got to %s (%.0f px off), %s did not count" % [i, str(at),
				"walked in from" if walked else "stood at", str(spot), str(m.dog.global_position),
				m.dog.global_position.distance_to(at), action])
	var target := int(q.get("target", 1))
	var ok := works >= target
	print("%-4s %-20s %-12s %d of %d work, target %d" % ["ok" if ok else "FAIL", id, lv, works, things.size(), target])
	for r in rows:
		print("       " + r)
	m.queue_free()
	await process_frame
	return 0 if ok else 1
