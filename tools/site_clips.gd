extends SceneTree

# The website's gameplay clips: a walk played through the real input actions,
# the interface off, the camera following the pair, every --every'th frame
# saved for tools/frames_to_gif.py. One scene a run, deterministic at a fixed
# frame rate (tools/site_media.sh films them all).
#
#   godot --path . --rendering-method gl_compatibility --fixed-fps 60 \
#     --resolution 1280x720 --script res://tools/site_clips.gd -- \
#     --scene=whirl|mark|tug|save --out=DIR [--level=park] [--every=4] [--zoom=2.4]
#
#   whirl  she winds the leash round a lamppost and pulls away until your
#          human whirls off it and is flung
#   mark   she leads your human off his line to a post and marks it
#   save   (--level=street) your human, heading for one of La Rambla's bike
#          crossings, says "Ooh!" and dashes into it as a bike comes along
#          the lane; she digs in and yanks him back out of its way. His dash
#          is put on cue (the same event, telegraph and dash a walk rolls) and
#          the bike sent along on time; her part is real input
#   tug    off the leash, a tug-of-war over a rope toy: dug in through the
#          other dog's heave, pulling away while it rests (needs --at-freedom
#          --shot-tug after the scene's own arguments)

const FPS := 60.0
# how fast the camera eases onto the pair, per second
const CAM_EASE := 3.0

var m: Node2D
var out := ""
var every := 2
var frame := 0
var shots := 0
var cam_at := Vector2(INF, INF)
# frames are saved only while rolling; a scene may hold it for its lead-in
var rolling := true
# how much the camera favours your human over her (0 is all dog)
var cam_human := 0.5
# world px the camera looks above that point (a score rises off a post)
var cam_lift := 0.0


func _initialize() -> void:
	call_deferred("_run")


func _arg(name: String, def: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name + "="):
			return a.substr(name.length() + 3)
	return def


func _run() -> void:
	out = _arg("out", "")
	every = int(_arg("every", "4"))
	var scene := _arg("scene", "whirl")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var game = root.get_node("Game")
	game.persist = false
	game.level_id = _arg("level", "park")
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	if not m.is_node_ready():
		await m.ready
	for k in range(3):
		await physics_frame
	if not m.started:
		m._skip_title()
	await physics_frame
	for layer in root.find_children("*", "CanvasLayer", true, false):
		if not String(layer.name).to_lower().contains("grade") and layer.layer > 0:
			layer.visible = false
	if m.hud is CanvasItem or m.hud is CanvasLayer:
		m.hud.visible = false
	# on top of the walk's own zoom; under 1280x720 the small-screen
	# interface factor changes it too (hud/ui_scale.gd), so film at 1280x720
	m.shot_zoom_set = true
	m.cam.zoom *= float(_arg("zoom", "2.4"))
	var ok := false
	match scene:
		"whirl":
			ok = await _whirl()
		"mark":
			ok = await _mark()
		"tug":
			ok = await _tug()
		"save":
			ok = await _save()
	_press(Vector2.ZERO, false)
	print("CLIP %s %s frames=%d" % [scene, "ok" if ok else "FAILED", shots])
	quit(0 if ok else 1)


# --- whirl -----------------------------------------------------------------

func _whirl() -> bool:
	var pole := _open_pole(m.dog.global_position + Vector2(0.0, -400.0))
	if pole.x == INF:
		print("CLIP no open pole")
		return false
	m.human.global_position = pole + Vector2(-44.0, 10.0)
	m.dog.global_position = pole + Vector2(-60.0, 50.0)
	m.leash.resnap()
	m.dog.energy = 1.0
	m.human.halt(8.0)
	cam_human = 0.7
	# she pulls away on the open side of the post, toward the middle of the
	# walk, never out into the road
	var open_side := signf(float(m._cam_x()) - pole.x)
	if open_side == 0.0:
		open_side = -1.0
	# a beat to see them before she starts
	for k in range(30):
		await _frame()
	var a0: float = (m.dog.global_position - pole).angle()
	var swept := 0.0
	var prev := a0
	var t := 0.0
	while (swept < 1.6 * TAU or signf(m.dog.global_position.x - pole.x) != open_side
			or absf(m.dog.global_position.y - pole.y) > 30.0) and t < 8.0:
		var r: Vector2 = m.dog.global_position - pole
		var tan := r.orthogonal().normalized()
		var want := (tan + r.normalized() * clampf((70.0 - r.length()) / 40.0, -1.0, 1.0)).normalized()
		_press(want, false)
		await _frame()
		var a: float = (m.dog.global_position - pole).angle()
		swept += absf(wrapf(a - prev, -PI, PI))
		prev = a
		t += 1.0 / FPS
	var flung := false
	var after := 0.0
	while t < 14.0:
		_press((m.dog.global_position - pole).normalized(), true)
		await _frame()
		t += 1.0 / FPS
		if m.human.is_whirling():
			flung = true
		elif flung:
			after += 1.0 / FPS
			if after > 0.5:
				_press(Vector2.ZERO, false)
			if after > 1.6:
				break
	return int(m.flings_done) > 0


func _open_pole(near: Vector2) -> Vector2:
	var best := Vector2(INF, INF)
	var kinds: PackedInt32Array = m.leash.kinds()
	for i in range(m.leash.poles.size()):
		if kinds[i] != m.leash.K_POLE:
			continue
		var p: Vector2 = m.leash.poles[i]
		var clear := true
		for q: Vector2 in m.leash.poles:
			if q != p and q.distance_to(p) < 150.0:
				clear = false
				break
		for r: Rect2 in m.solid_rects:
			if r.grow(120.0).has_point(p):
				clear = false
				break
		if clear and (best.x == INF or p.distance_to(near) < best.distance_to(near)):
			best = p
	return best


# --- mark ------------------------------------------------------------------

func _mark() -> bool:
	# walk a few seconds first, so it is a walk under way
	cam_human = 0.4
	cam_lift = 70.0
	rolling = false
	# the reel at its shortest, so a pull toward the post leads him there
	# rather than paying out slack
	m.leash_len = 150.0
	m.set_leash_target(150.0)
	# walk at his pace, a little ahead of him, so the reel stays short
	var post := Vector2(INF, INF)
	for k in range(900):
		await _heel()
		if k >= 120:
			post = _post_ahead()
			if post.x < INF:
				break
	if post.x == INF:
		print("CLIP no post ahead")
		return false
	m.pee = 1.0
	rolling = true
	# she turns for the post from here; a beat of the walk first
	for k in range(20):
		await _heel()
	var t := 0.0
	var spot := post + Vector2(0.0, 26.0)
	while m.dog.global_position.distance_to(spot) > 12.0 and t < 8.0:
		_press((spot - m.dog.global_position).normalized(), false)
		await _frame()
		t += 1.0 / FPS
	var before: int = m.marks.size()
	_press(Vector2.ZERO, false)
	Input.action_press("pee")
	t = 0.0
	while m.marks.size() == before and t < 3.0:
		await _frame()
		t += 1.0 / FPS
	Input.action_release("pee")
	var marked: bool = m.marks.size() > before
	for k in range(90):
		await _heel()
	return marked


# one frame of walking at heel: toward a spot by your human (ahead of him
# unless told otherwise)
func _heel(at := Vector2(0.0, -50.0)) -> void:
	var spot: Vector2 = m.human.global_position + at
	var d: Vector2 = spot - m.dog.global_position
	_press(d.normalized() * clampf(d.length() / 40.0, 0.0, 1.0), false)
	await _frame()


# the nearest pole ahead of her, off to one side, that she can stand beside
func _post_ahead() -> Vector2:
	var at: Vector2 = m.dog.global_position
	var best := Vector2(INF, INF)
	for p: Vector2 in m.poles:
		var ahead := at.y - p.y
		var side := absf(p.x - at.x)
		if ahead < 50.0 or ahead > 170.0 or side < 40.0 or side > 150.0:
			continue
		if m.marks.has(p) or m._nearest_markable(p + Vector2(0.0, 26.0)) != p:
			continue
		if best.x == INF or ahead < at.y - best.y:
			best = p
	return best


# --- save ------------------------------------------------------------------

const SAVE_LEAD := 185.0      # px short of the crossing your human starts: near
# enough that she catches him with the bike really coming at him (systems/saves.gd)
const SAVE_BIKE := 560.0      # px/s along the lane
const SAVE_DASH := 260.0      # how far ahead he dashes, into the lane
const SAVE_REEL := 230.0      # slack enough for his dash to get up to speed
# where she trots, behind him, so the rope is slack when he goes
const SAVE_HEEL := Vector2(18.0, 60.0)
# the bike sets off when he dashes, this far along its lane short of him:
# it reaches his line a moment after she has yanked him back
const SAVE_BIKE_LEAD := 620.0
const SAVE_REACT := 0.15     # s from his dash to her dig-in


func _save() -> bool:
	if m.lane_ys.is_empty():
		print("CLIP no bike crossing on this walk")
		return false
	# the nearest crossing ahead of the start
	var lane := -INF
	for ly: float in m.lane_ys:
		if ly < m.human.global_position.y and ly > lane:
			lane = ly
	if lane == -INF:
		return false
	# the lanes ride on cue for this scene, nothing else crossing
	for ls: Dictionary in m.lane_state:
		ls.t = 999.0
		ls.phase = 0
	for b in m.get_tree().get_nodes_in_group("bikes"):
		b.queue_free()
	var x: float = m._cam_x()
	m.human.global_position = Vector2(x, lane + SAVE_LEAD)
	m.dog.global_position = m.human.global_position + SAVE_HEEL
	m.leash_len = SAVE_REEL
	m.set_leash_target(SAVE_REEL)
	m.leash.resnap()
	m.human.event_timer = 999.0
	# on him and the lane he is heading into, where the bike comes along
	cam_human = 0.85
	cam_lift = 55.0
	# she trots at his heel, behind him
	for k in range(50):
		await _heel(SAVE_HEEL)
	# "Ooh!": the walk's own dash event, 0.8 s telegraphed
	m.human.pending_event = m.human.HState.DASH
	m.human.pending_bench = false
	m.human._show_bubble(I18n.t("w_ooh"))
	m.human.telegraph_t = 0.8
	var bike_sent := false
	var react_t := 0.0
	var dashed := false
	var t := 0.0
	while t < 3.0:
		if not dashed and m.human.state == m.human.HState.DASH:
			dashed = true
			m.human.dash_target = m.human.global_position + Vector2(0.0, -SAVE_DASH)
		if dashed and not bike_sent:
			bike_sent = true
			var b := Node2D.new()
			b.set_script(load("res://entities/bike.gd"))
			b.position = Vector2(m.human.global_position.x - SAVE_BIKE_LEAD, lane - 6.0)
			b.z_index = 12
			b.setup(m, m.dog, m.human, Vector2(SAVE_BIKE, 0.0), "bike")
			m.add_child(b)
		if dashed:
			# she bolts the other way, and digs in as the rope comes tight:
			# the snap is what yanks him back
			# she digs in as he goes, a beat after the "Ooh!" fires
			react_t += 1.0 / FPS
			_press(Vector2.ZERO, false)
			if react_t >= SAVE_REACT:
				Input.action_press("plant")
			if int(m.saves_done) > 0 or m.human.state == m.human.HState.FALLEN:
				break
		else:
			await _heel(SAVE_HEEL)
			t += 1.0 / FPS
			continue
		await _frame()
		t += 1.0 / FPS
	var saved: bool = int(m.saves_done) > 0 and m.human.state != m.human.HState.FALLEN
	for k in range(40):
		await _frame()
	Input.action_release("plant")
	for k in range(50):
		await _heel(SAVE_HEEL)
	return saved


# --- tug -------------------------------------------------------------------

func _tug() -> bool:
	if m.tug == null:
		print("CLIP no tug (run with --at-freedom --shot-tug)")
		return false
	var fd: Node2D = m.tug_dog
	# what was said on the way in (a rival's line pinned to the screen's edge)
	m.pops.pops.clear()
	var t := 0.0
	while m.tug != null and t < 14.0:
		var away: Vector2 = (m.dog.global_position - fd.global_position).normalized()
		var phase: int = m.tug.phase
		if phase == RopeTug.P.REST:
			Input.action_release("plant")
			_press(away, true)
		else:
			_press(Vector2.ZERO, false)
			Input.action_press("plant")
		await _frame()
		t += 1.0 / FPS
	Input.action_release("plant")
	# end on her win, before the next thing happens
	for k in range(24):
		_press(Vector2.ZERO, false)
		await _frame()
	return t < 14.0


# --- frames and input ------------------------------------------------------

func _frame() -> void:
	# a run filmed on a desktop can lose the window's focus, and a laptop with
	# a touch screen pauses then (main.on_app_paused); the take plays on
	if m.paused:
		print("CLIP resumed from a pause at frame %d" % frame)
		load("res://hud/menu_flow.gd").resume(m)
	elif not m.started or (m.frozen and not m.finished):
		print("CLIP back into the walk at frame %d" % frame)
		m._skip_title()
	await physics_frame
	var mid: Vector2 = m.dog.global_position.lerp(m.human.global_position, cam_human)
	if m.tug != null and is_instance_valid(m.tug_dog):
		mid = (m.dog.global_position + m.tug_dog.global_position) * 0.5
	mid.y -= cam_lift
	if cam_at.x == INF:
		cam_at = mid
	cam_at = cam_at.lerp(mid, 1.0 - exp(-CAM_EASE / FPS))
	m.shot_cam = cam_at
	frame += 1
	if rolling and out != "" and frame % every == 0 and DisplayServer.get_name() != "headless":
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/f%04d.png" % [out, shots])
		shots += 1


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
