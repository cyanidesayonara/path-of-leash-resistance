extends SceneTree

# The chase's rubber band (systems/home_chase.gd loom_pull): a threat left
# far behind is pulled back in until it looms at the top of the screen, a
# threat within the band runs at its own speed (the band never brings it
# closer), and a jammed threat is never pulled. The pure rule first, then on
# a real chase walk: the sweeper dropped far up the street comes back into
# view within a few seconds while the pair stands still.

var HomeChase: GDScript
var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


class Threat extends Node2D:
	var jam_t := 0.0


func _run() -> void:
	HomeChase = load("res://systems/home_chase.gd")
	var t := Threat.new()
	var band: float = HomeChase.loom_band(720.0, 1.0)
	_check(absf(band - 720.0 * HomeChase.LOOM_SHARE) < 0.01, "the band is a share of the screen")
	_check(HomeChase.loom_pull(t, band - 10.0, 720.0, 1.0) == 0.0, "within the band: its own speed")
	_check(HomeChase.loom_pull(t, band + 50.0, 720.0, 1.0) > 0.0, "beyond the band: pulled in")
	_check(HomeChase.loom_pull(t, band + 5000.0, 720.0, 1.0) == HomeChase.LOOM_PULL, "the pull is capped")
	_check(HomeChase.loom_pull(t, band * 0.5, 720.0, 2.0) == 0.0, "zoomed in, the band shrinks with the view")
	t.jam_t = 1.0
	_check(HomeChase.loom_pull(t, band + 900.0, 720.0, 1.0) == 0.0, "a jammed threat is never pulled")
	t.free()

	# live, on La Neteja's chase
	var game: Node = root.get_node("Game")
	game.persist = false
	game.level_id = "neteja"
	root.get_node("Sfx").muted = true
	var m: Node2D = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	m._skip_title()
	await physics_frame
	_check(bool(m.chase_active), "La Neteja rolls its chase")
	var gy: float = float(m.GATE_Y) + 400.0
	m.dog.global_position = Vector2(m.walk_cx, gy + 60.0)
	m.human.global_position = Vector2(m.walk_cx, gy)
	m.leash.resnap()
	m._enter_home()
	var waited := 0
	while String(m.chase_phase) != "chase" and waited < 600:
		await physics_frame
		waited += 1
	_check(String(m.chase_phase) == "chase", "the chase is on")
	var th: Node2D = m.chase_sweeper
	# dropped a long way back up the street, past every jam
	th.jams.clear()
	th.jam_t = 0.0
	th.front_y = m.human.global_position.y - 2200.0
	var view_h: float = float(m.get_viewport_rect().size.y)
	var band_live: float = HomeChase.loom_band(view_h, float(m.cam.zoom.y))
	for k in range(240):
		m.dog.global_position = Vector2(m.walk_cx, gy + 60.0)
		m.human.global_position = Vector2(m.walk_cx, gy)
		m.dog.velocity = Vector2.ZERO
		m.human.velocity = Vector2.ZERO
		await physics_frame
		if String(m.chase_phase) != "chase":
			break
	var rear: float = minf(th.gap_to(m.dog.global_position), th.gap_to(m.human.global_position))
	_check(rear <= band_live + 60.0, "four seconds later it looms at the top of the screen (gap %.0f, band %.0f)" % [rear, band_live])
	_check(rear > HomeChase.OUTRUN_GAP, "and the band alone never brought it onto them (gap %.0f)" % rear)

	print("test_chase_loom: %d checks, %d failures" % [checks, failures.size()])
	for f in failures:
		print("  " + f)
	quit(1 if failures.size() > 0 else 0)
