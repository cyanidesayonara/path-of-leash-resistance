extends SceneTree

# The off-leash games' rules (systems/agility.gd, systems/rope_tug.gd), run
# without a level: a clean agility run, faults for a missed pole and a skipped
# tunnel, an abandoned run; tug-of-war won by pulling away, lost by standing
# about, held longer dug in; and every space's lane clear of its fixed things.
#   godot --headless --path . --script res://tests/test_freedom_games.gd

var failures := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)


# run a dog along waypoints at `speed`, feeding the course each 1/60 s; a
# float in the list is that many seconds standing dug in where she is
func _run(ag: AgilityCourse, pts: Array, speed := 300.0) -> Array:
	var ev: Array = []
	var pos: Vector2 = pts[0]
	for i in range(1, pts.size()):
		if pts[i] is float:
			var held := 0.0
			while held < float(pts[i]):
				ev.append_array(ag.step(pos, pos, 1.0 / 60.0, true))
				held += 1.0 / 60.0
			continue
		var to: Vector2 = pts[i]
		while pos.distance_to(to) > 0.5:
			var nxt := pos.move_toward(to, speed / 60.0)
			ev.append_array(ag.step(pos, nxt, 1.0 / 60.0))
			pos = nxt
	return ev


func _part(ag: AgilityCourse, kind: int) -> Dictionary:
	for p: Dictionary in ag.parts:
		if int(p["kind"]) == kind:
			return p
	return {}


func _weave_path(ag: AgilityCourse, wrong_at := -1, sit := true) -> Array:
	var pts: Array = [Vector2(ag.x0 - 60.0, ag.ly)]
	var k := 0
	for p: Dictionary in ag.parts:
		var px: float = p["x"]
		if int(p["kind"]) == AgilityCourse.E.TABLE:
			pts.append(Vector2(px, ag.ly))
			if sit:
				pts.append(AgilityCourse.TABLE_S + 0.1)
			continue
		if int(p["kind"]) == AgilityCourse.E.WEAVE:
			var side: float = p["side"]
			if k == wrong_at:
				side = -side
			pts.append(Vector2(px - 12.0, ag.ly + side * 18.0))
			pts.append(Vector2(px + 12.0, ag.ly + side * 18.0))
			k += 1
		else:
			pts.append(Vector2(px - 10.0, ag.ly))
			pts.append(Vector2(px + 10.0 + (AgilityCourse.TUNNEL_LEN if int(p["kind"]) == AgilityCourse.E.TUNNEL else 0.0), ag.ly))
	pts.append(Vector2(ag.x1 + 40.0, ag.ly))
	return pts


func _finish(ev: Array) -> Array:
	for e: Array in ev:
		if String(e[0]) == "finish":
			return e
	return []


func _initialize() -> void:
	# a clean run
	var ag := AgilityCourse.new(-500.0, 260.0, 960.0)
	var ev := _run(ag, _weave_path(ag))
	var fin := _finish(ev)
	_check(not fin.is_empty(), "a clean run finishes")
	if not fin.is_empty():
		_check(int(fin[2]) == 0, "a clean run has no faults (%d)" % int(fin[2]))
		_check(float(fin[1]) > 1.5 and float(fin[1]) < 6.0, "a clean run's time is plausible (%.2f)" % float(fin[1]))
	var jumps := 0
	for e: Array in ev:
		if String(e[0]) == "jump":
			jumps += 1
	_check(jumps == 2, "both jumps are cleared (%d)" % jumps)
	_check(not ag.running, "the run is over at the finish")
	# one pole on the wrong side: one fault, two seconds
	var ag2 := AgilityCourse.new(-500.0, 260.0, 960.0)
	var fin2 := _finish(_run(ag2, _weave_path(ag2, 2)))
	_check(not fin2.is_empty() and int(fin2[2]) == 1, "a pole on the wrong side is one fault")
	# running over the table without sitting: a fault
	var agt := AgilityCourse.new(-500.0, 260.0, 960.0)
	var fint := _finish(_run(agt, _weave_path(agt, -1, false)))
	_check(not fint.is_empty() and int(fint[2]) == 1, "running over the table without sitting is a fault")
	# sitting on it counts three
	var agc := AgilityCourse.new(-500.0, 260.0, 960.0)
	var counts := 0
	var sat := false
	for e: Array in _run(agc, _weave_path(agc)):
		if String(e[0]) == "table_count":
			counts += 1
		sat = sat or String(e[0]) == "table_done"
	_check(counts == 2 and sat, "the table counts one, two, then three (%d, %s)" % [counts, sat])
	# the chalk racing line passes every pole on its own side
	var agl := AgilityCourse.new(-500.0, 260.0, 960.0)
	var line_ok := true
	for p: Dictionary in agl.parts:
		if int(p["kind"]) == AgilityCourse.E.WEAVE:
			line_ok = line_ok and (agl.line_y(float(p["x"])) - agl.ly) * float(p["side"]) > 10.0
	_check(line_ok, "the racing line passes each pole on its side")
	# following the line exactly is a clean weave
	var agf := AgilityCourse.new(-500.0, 260.0, 960.0)
	var follow: Array = [Vector2(agf.x0 - 60.0, agf.ly)]
	var fx := agf.x0
	while fx < agf.x1 + 40.0:
		follow.append(Vector2(fx, agf.line_y(fx)))
		var tp := _part(agf, AgilityCourse.E.TABLE)
		if absf(fx - float(tp["x"])) < 2.5:
			follow.append(AgilityCourse.TABLE_S + 0.1)
		fx += 5.0
	var finf := _finish(_run(agf, follow, 260.0))
	_check(not finf.is_empty() and int(finf[2]) == 0, "running the chalk line is clean (%s)" % [finf])
	# medals by time
	_check(AgilityCourse.medal_for(5.0) == "GOLD" and AgilityCourse.medal_for(8.0) == "SILVER"
		and AgilityCourse.medal_for(12.0) == "BRONZE" and AgilityCourse.medal_for(40.0) == "", "medals by time")
	if not finf.is_empty():
		_check(String(finf[3]) != "", "a clean run at a trot wins a medal (%.1f s)" % float(finf[1]))
	# round the tunnel instead of through it: a fault
	var ag3 := AgilityCourse.new(-500.0, 260.0, 960.0)
	var pts3 := _weave_path(ag3)
	var tun: Dictionary = _part(ag3, AgilityCourse.E.TUNNEL)
	var path3: Array = []
	for p in pts3:
		if p is Vector2 and (p as Vector2).x > float(tun["x"]) - 20.0 and (p as Vector2).x < float(tun["x_end"]) + 20.0:
			continue
		path3.append(p)
	var i3 := 0
	while i3 < path3.size() and (path3[i3] is float or (path3[i3] as Vector2).x < float(tun["x"])):
		i3 += 1
	path3.insert(i3, Vector2(float(tun["x"]) - 30.0, ag3.ly + 60.0))
	path3.insert(i3 + 1, Vector2(float(tun["x_end"]) + 30.0, ag3.ly + 60.0))
	var fin3 := _finish(_run(ag3, path3))
	_check(not fin3.is_empty() and int(fin3[2]) >= 1, "going round the tunnel is a fault")
	# wandering off abandons the run
	var ag4 := AgilityCourse.new(-500.0, 260.0, 960.0)
	var ev4 := _run(ag4, [Vector2(200, -500), Vector2(330, -500), Vector2(330, -260)])
	var quit := false
	for e: Array in ev4:
		quit = quit or String(e[0]) == "quit"
	_check(quit and not ag4.running, "wandering off the lane abandons the run")
	# no start from outside the lane
	var ag5 := AgilityCourse.new(-500.0, 260.0, 960.0)
	_run(ag5, [Vector2(200, -400), Vector2(400, -400)])
	_check(not ag5.running, "crossing the start line off the lane does not start a run")

	# tug-of-war: pulling away wins, standing loses, digging in holds longer,
	# and reading its rhythm (dig in through the heave, pull in its rest) wins
	# far sooner than hauling blind
	_check(_tug("away") == "won", "pulling away wins the tug")
	_check(_tug("stand") == "lost", "standing about loses the tug")
	_check(_tug("plant") == "lost", "only digging in loses in the end")
	var t_stand := _tug_time("stand")
	var t_plant := _tug_time("plant")
	_check(t_plant > t_stand * 2.0, "digging in holds much longer (%.1f vs %.1f s)" % [t_plant, t_stand])
	var t_away := _tug_time("away")
	_check(t_away > 2.5 and t_away < RopeTug.TIME_OUT, "a pulled-away win takes a while (%.1f)" % t_away)
	_check(_tug("timed") == "won", "timing the pulls wins the tug")
	_check(_tug("slant") == "won" and _tug_time("slant") < 11.0, "so does pulling well off the straight line")
	# ahead when the time runs out is a win, not a stalemate
	var late := RopeTug.new(Vector2.ZERO, Vector2(-84, 0))
	late.t = RopeTug.TIME_OUT
	late.origin -= Vector2(30, 0)
	_check(String(late.step(Vector2.ZERO, Vector2(-84, 0), Vector2.ZERO, true, 1.0 / 60.0)[2]) == "won", "ahead at the end wins")
	var t_timed := _tug_time("timed")
	_check(t_timed > 2.5 and t_timed < t_away * 0.75, "timing wins far sooner (%.1f vs %.1f s)" % [t_timed, t_away])
	# the rhythm: every heave is telegraphed by a wind-up first
	var rt := RopeTug.new(Vector2.ZERO, Vector2(-84, 0))
	var last := rt.phase
	var heaves := 0
	var told := 0
	for i in range(60 * 10):
		rt.step(Vector2.ZERO, Vector2(-84, 0), Vector2.ZERO, true, 1.0 / 60.0)
		if rt.phase != last:
			if rt.phase == RopeTug.P.HEAVE:
				heaves += 1
				if last == RopeTug.P.WIND:
					told += 1
			last = rt.phase
	_check(heaves >= 3 and told == heaves, "every heave comes after a wind-up (%d of %d)" % [told, heaves])
	# the toy bends and springs back: bowed in a heave, never past its stiffness
	var bt := RopeTug.new(Vector2.ZERO, Vector2(-84, 0))
	var max_bend := 0.0
	for i in range(60 * 6):
		bt.step(Vector2.ZERO, Vector2(-84, 0), Vector2.ZERO, true, 1.0 / 60.0)
		max_bend = maxf(max_bend, absf(bt.bend))
	_check(max_bend > 2.0 and max_bend <= RopeTug.BEND_MAX, "the rope toy bows and springs (%.1f px)" % max_bend)

	# every space's lane: inside the space, and props pushed out of it
	for kind: String in ["yard", "lot", "clearing", "placa", "beach"]:
		var c := AgilityCourse.for_space(kind, -5000.0)
		var r := c.lane_rect()
		_check(r.position.x >= 70.0 and r.end.x <= 1180.0, "%s lane inside the space" % kind)
		_check(r.position.y >= -5620.0 and r.end.y <= -5030.0, "%s lane inside the space vertically" % kind)
		var pushed := c.push_out(Vector2((c.x0 + c.x1) * 0.5, c.ly + 5.0), 20.0)
		_check(not c.lane_rect(20.0).has_point(pushed), "%s pushes a prop off the lane" % kind)
	print("test_freedom_games: %s" % ("OK" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)


func _tug_sim(style: String) -> Array:
	var me := Vector2(0, 0)
	var them := Vector2(-RopeTug.ROPE, 0)
	var tug := RopeTug.new(me, them)
	var t := 0.0
	while t < 30.0:
		var pull := Vector2.ZERO
		var planted := style == "plant" or (style == "timed" and tug.phase != RopeTug.P.REST)
		if style == "away" or (style == "timed" and not planted):
			pull = Vector2.RIGHT
		elif style == "slant":
			pull = Vector2(1.0, 1.0).normalized()
		var out := tug.step(me, them, pull, planted, 1.0 / 60.0)
		me = out[0]
		them = out[1]
		t += 1.0 / 60.0
		if String(out[2]) != "":
			return [String(out[2]), t]
	return ["", t]


func _tug(style: String) -> String:
	return _tug_sim(style)[0]


func _tug_time(style: String) -> float:
	return _tug_sim(style)[1]
