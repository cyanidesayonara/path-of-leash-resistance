extends SceneTree

# Every statue boss's last stand is won as a player wins it: running round him
# with the arrow keys, your human held where the fight holds them, until the
# real leash is on enough of his legs. Nobody passes a boss, so one who cannot
# be tied ends the walk there. The other tie tests put the dog on her circle
# by hand, where no leash could hold her back, and missed the plinths turning
# solid to the rope (LevelBuild._by_a_boss).

# walk, main's boss, its script, its last stand, how far out she runs,
# how far to one side your human starts
const STANDS := [
	["ciutadella", "mamut", "res://systems/boss_mamut.gd", "STAND", 120.0, -170.0],
	["guell", "drac", "res://systems/boss_drac.gd", "STAND", 120.0, -120.0],
	["port", "lleons", "res://systems/boss_lleons.gd", "STAND", 110.0, 90.0],
	["girona", "lleona", "res://systems/boss_lleona.gd", "STAND", 110.0, 120.0],
	["raval", "boss_gat", "res://systems/boss_gat.gd", "ROAR", 110.0, 120.0],
]
# the two lions are tied one after the other: round one plinth, back out, and
# round the other
const LIONS_LOOP := [Vector2(400.0, -4290.0), Vector2(404.0, -4400.0), Vector2(400.0, -4290.0),
	Vector2(640.0, -4250.0), Vector2(858.0, -4250.0), Vector2(864.0, -4400.0), Vector2(858.0, -4250.0),
	Vector2(640.0, -4250.0)]
const DEADLINE := 20.0
const KEYS := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _press(want: Vector2) -> void:
	for a: String in KEYS:
		if want.normalized().dot(KEYS[a]) > 0.38:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	game._reset_persisted_state()
	game.quick_start = true
	root.get_node("Sfx").muted = true
	for st: Array in STANDS:
		if OS.get_cmdline_user_args().size() > 0 and not st[0] in OS.get_cmdline_user_args():
			continue
		for sense: float in [1.0, -1.0]:
			await _stand(game, st, sense)
	_press(Vector2.ZERO)
	print("test_last_stands: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if not failures.is_empty() else 0)


func _stand(game: Node, st: Array, sense: float) -> void:
	seed(7)
	game.level_id = st[0]
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	await physics_frame
	m.arriving = false
	m.frozen = false
	var b: Object = m.get(st[1])
	var names: Dictionary = b.State
	if st[1] == "boss_gat":
		b.pos = load(st[2]).PEDESTAL_POS
		b.update_leg_positions()
	# he is on his stand as the walk is built: its legs are where he makes it
	var c := Vector2.ZERO
	for leg: Vector2 in b.leg_poles:
		c += leg / float(b.leg_poles.size())
	var hold: float = load(st[2]).HOLD_Y
	for a: Node in m.get_tree().get_nodes_in_group("pairs"):
		a.queue_free()
	# your human has wandered off to one side: they come back to his line
	m.human.global_position = Vector2(c.x + float(st[5]) * (-sense if st[1] == "lleons" else 1.0), hold + 30.0)
	m.dog.global_position = Vector2(c.x, minf(hold - 20.0, c.y + 190.0))
	m.leash.resnap()
	b.hp = 0.0
	b.transition_to(names[st[3]])
	_no_call(m, st[1])
	# a cross human has just reeled her in: the stand gives the leash back
	m.set_leash_target(180.0, true)
	m.leash_len = 180.0
	var want: int = names[st[3]]
	var t := 0.0
	var at := 0 if sense > 0.0 else 4
	while t < DEADLINE and b.state == want:
		var off: Vector2 = m.dog.global_position - c
		var n := off.normalized()
		if st[1] == "lleons":
			if m.dog.global_position.distance_to(LIONS_LOOP[at]) < 26.0:
				at = posmod(at + int(sense), LIONS_LOOP.size())
			_press(LIONS_LOOP[at] - m.dog.global_position)
		else:
			_press(n.orthogonal() * sense * 120.0 + n * (float(st[4]) - off.length()))
		await physics_frame
		t += 1.0 / 60.0
	_check(b.state == names.WRAPPED, "%s: running round him %s ties him (%s after %.1f s)" % [
		st[1], "one way" if sense > 0.0 else "the other way", names.keys()[b.state], t])
	if st[1] == "lleons":
		b.transition_to(names.SAT)
		b.tick_state(1.0 / 60.0)
		_check(m.human.tut_hold_y == b.HOLD_Y and m.leash_target >= m.LEASH_LENGTH, "sat, they still wait for the boops with the leash out")
		_check(not m.poles.has(b.NET_POST), "the net's cleat lets the leash slide in the last stand")
		b.transition_to(names.CONTENT)
		_check(m.poles.has(b.NET_POST), "and holds it again after")
		_check(m.human.tut_hold_y == -INF and m.human.tut_hold_x == INF, "once they are content, your human is let go")
	print("%s %+.0f: %s in %.1f s" % [st[1], sense, names.keys()[b.state], t])
	m.queue_free()
	await process_frame
	await process_frame


# the long phone call does not come while a boss is up
func _no_call(m: Node2D, who: String) -> void:
	var h = m.human
	var at: Vector2 = h.global_position
	h.global_position.y += 60.0
	var rings := 0
	var calls := 0
	for i in range(300):
		h.event_timer = 0.0
		h.telegraph_t = 0.0
		h._events(0.001)
		rings += 1 if h.telegraph_t > 0.0 else 0
		calls += 1 if h.telegraph_t > 0.0 and h.pending_event == h.HState.CALL else 0
	_check(m.boss_up() and rings > 100 and calls == 0, "%s: no long call in the fight (%d of %d)" % [who, calls, rings])
	h.telegraph_t = 0.0
	h.bubble.visible = false
	h.global_position = at
