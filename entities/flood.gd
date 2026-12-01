extends Node2D

# The river, on the way home from El Besos. The same threat interface as the
# sweeper (setup, advance, caught, gap_to, the jam fields the checkpoint
# copies) so the chase, the camera and the continue all stay one system.
# front_y is the deep front, the loss. The shallow edge is a fixed lead
# south of it: it pushes, wets and loosens the dog's steering, and it is
# not a loss. The swell is the river reaching sideways into the path. It
# narrows the lane; it does not close it.

const LevelBuild := preload("res://world/level_build.gd")
const HumanScript := preload("res://entities/human.gd")
const CurrentFlow := preload("res://systems/current_flow.gd")
const ChaseVehicle := preload("res://systems/chase_vehicle.gd")
const ChaseWrecks := preload("res://systems/chase_wrecks.gd")

const SHALLOW_LEAD := 110.0
const PUSH := 220.0
const PLANT_PUSH := 28.0
# standing in the shallow the whole way home fails "mostly dry"
const SOAK_SECS := 36.0
const SWELL_MAX := 90.0
const JAM_SECS := 3.0
const DEBRIS_SPAN := 560.0
# the same beat as every other owner event: the bubble, then the stumble
const BRANCH_WARN := 0.8
const BRANCH_HIT := 22.0
# the look, as in the film (intro/film_flood.gd): the front is a wall of
# water WALL_H tall seen from above, its lit face toward you and a curling
# foam lip along the top. It is drawn back over the deep; the loss line is
# its foot, front_y.
const WALL_H := 100.0
const DEEP := Color(0.08, 0.20, 0.28, 0.96)
const FACE := Color(0.16, 0.34, 0.40)
const PALE := Color(0.62, 0.80, 0.78)
const PALE_DEEP := Color(0.62, 0.80, 0.78, 0.35)
const SHALLOW := Color(0.62, 0.80, 0.78, 0.55)
const FOAM := Color(0.93, 0.97, 0.96)
const CONE_ORANGE := Color(0.98, 0.50, 0.10)
const DUCK_BODY := Color(0.50, 0.40, 0.30)
const DUCK_HEAD := Color(0.16, 0.36, 0.22)
const DUCK_BILL := Color(0.96, 0.74, 0.20)
const BRANCH_BROWN := Color(0.32, 0.22, 0.12)
const LEAF := Color(0.36, 0.50, 0.24)
const BENCH_WOOD := Color(0.52, 0.36, 0.20)
const BENCH_IRON := Color(0.12, 0.14, 0.16)
const BIN_GREEN := Color(0.24, 0.40, 0.30)
# the shade the wall throws ahead of itself, as in the film: this far past the
# wash, dark at the wash and gone at the end
const SHADE_REACH := 320.0
const SHADE := Color(0.02, 0.06, 0.09, 0.55)
# the face, from the light through its crest to the dark at its foot, and the
# river behind it darkening further back (as the film's surge)
const GLOW := Color(0.24, 0.52, 0.54)
const FACE_FOOT := Color(0.09, 0.24, 0.30)
const DEEP_BACK := Color(0.04, 0.12, 0.17, 0.98)
# how far behind the foot the river is drawn: past anything the camera shows
const DEEP_REACH := 1100.0
# the wash: churned white at the wall's foot, clearer at its edge
const WASH_FOOT := Color(0.78, 0.90, 0.89, 0.78)
const WASH_EDGE := Color(0.52, 0.72, 0.72, 0.5)
const WASH_STEP := 20.0
# how far forward of the foot the lip's spray lands at most: out over the
# wash, which is what the chase camera shows of the wall
const SPRAY_REACH := 210.0

var main: Node2D
var speed := 128.0
var cur_speed := 128.0
var front_y := 0.0
var cx := 400.0
var half := 200.0
var rumble := 0.0
var kind := "flood"
var sway := 0.0
var sway_v := 0.0
var heading := 0.0
var jams: Array[Vector2] = []
var jam_t := 0.0
var jam_side := 0.0
var jam_at := Vector2(INF, INF)
var kerb_blocks: Array[Rect2] = []
var jammed_now := false
var freed_now := false
var apron := Rect2()
# a branch already committed to a body. Empty until the warning beat ends.
var branch_who := ""
var branch_warn := 0.0
var _plowed := {}
var _splash: Array[Dictionary] = []


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, flood_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = flood_speed
	cur_speed = flood_speed
	apron = LevelBuild.BESOS_APRON


func advance(delta: float, _gap := -1.0, _aim := 0.0) -> void:
	rumble += delta
	jammed_now = false
	freed_now = false
	sway = swell()
	if jam_t > 0.0:
		jam_t -= delta
		cur_speed = 0.0
		if jam_t <= 0.0:
			freed_now = true
		return
	var lurch := sin(rumble * 0.7) * 0.12
	cur_speed = speed * (1.0 + lurch)
	front_y += cur_speed * delta
	heading = fmod(heading + cur_speed * delta, DEBRIS_SPAN)
	if main != null:
		for si in range(_splash.size() - 1, -1, -1):
			var sp: Dictionary = _splash[si]
			sp["t"] = float(sp["t"]) - delta
			sp["p"] = (sp["p"] as Vector2) + (sp["v"] as Vector2) * delta
			sp["v"] = (sp["v"] as Vector2) * exp(-4.0 * delta)
			if float(sp["t"]) <= 0.0:
				_splash.remove_at(si)
		var band := Rect2(cx - half - 30.0, front_y - 90.0, half * 2.0 + 60.0, 90.0)
		for bl: Dictionary in main.bypasser_blockers:
			var bid := String(bl.get("id", ""))
			if ChaseVehicle._is(bid, ChaseVehicle.FLAT) or main.wrecked.has(bid) or _plowed.has(bid):
				continue
			var r := ChaseVehicle._rect(bl)
			if not band.intersects(r):
				continue
			if ChaseVehicle._is(bid, ChaseVehicle.LIGHT) or bid.begins_with("fountain_"):
				if ChaseWrecks.wreck(main, bl, Vector2(0.15, 1.0)):
					var c := r.get_center()
					for k in range(6):
						var a := -PI * 0.5 + (float(k) / 5.0 - 0.5) * 2.2
						_splash.append({"p": c, "v": Vector2.from_angle(a) * (110.0 + float(k % 3) * 45.0) + Vector2(0.0, 80.0), "t": 0.45})
			elif bid.begins_with("tree_"):
				_plowed[bid] = true
	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			break


func jammed() -> bool:
	return jam_t > 0.0


# How far the river has reached in from the path's river edge. Zero on the
# ebb, SWELL_MAX at most, so the lane always keeps a gap.
func swell() -> float:
	return maxf(0.0, sin(rumble * 0.55)) * SWELL_MAX


func threat_boundary() -> float:
	return front_y + SHALLOW_LEAD


func _on_apron(p: Vector2) -> bool:
	var is_held: bool = jam_t > 0.0 or (main != null and String(main.chase_phase) == "hold")
	return is_held and apron.has_point(p)


func in_deep(p: Vector2) -> bool:
	if _on_apron(p):
		return false
	var deep_end := LevelBuild.BESOS_DEEP_X + LevelBuild.BESOS_DEEP_W
	if p.y <= front_y and p.x >= cx - half - 30.0 and p.x <= deep_end:
		return true
	var reach := swell()
	if reach < 8.0:
		return false
	var edge := cx + half - reach
	return p.x >= edge and p.y > front_y and p.y <= front_y + SHALLOW_LEAD


func in_shallow(p: Vector2) -> bool:
	if _on_apron(p) or in_deep(p):
		return false
	if p.y > front_y + SHALLOW_LEAD or p.y <= front_y:
		return false
	return p.x >= cx - half - 30.0 and p.x < LevelBuild.BESOS_DEEP_X


func caught(p: Vector2) -> bool:
	return in_deep(p)


func gap_to(p: Vector2) -> float:
	return p.y - front_y


func sweep_junk(_junk: Array) -> int:
	return 0


# Wet anyone in the shallow. Push only while the flood is actually running:
# a warning, a head start and a countdown hold the water where it is.
func touch(m: Node2D, delta: float, do_push: bool) -> void:
	var dog: CharacterBody2D = m.dog
	var human: CharacterBody2D = m.human
	if in_shallow(human.global_position):
		m.human_soak = minf(1.0, float(m.human_soak) + delta / SOAK_SECS)
	if do_push:
		push_bodies(m, delta)


# The shove and the branch, without the soaking. Main calls this after the
# bodies tick and before the leash, so the rope constrains the push the
# same frame. touch() still soaks on the later chase pass.
func push_bodies(m: Node2D, delta: float) -> void:
	var dog: CharacterBody2D = m.dog
	var human: CharacterBody2D = m.human
	_shove(dog, delta, bool(dog.planted))
	_shove(human, delta, false)
	_branch(dog, human, delta)


func _shove(body: CharacterBody2D, delta: float, planted: bool) -> void:
	CurrentFlow.shove_body(body, in_shallow(body.global_position), Vector2.DOWN,
		PUSH, PLANT_PUSH, planted, delta)


func _branch_pos() -> Vector2:
	var along := fmod(maxf(heading, 0.0), DEBRIS_SPAN)
	var p := Vector2(cx - half * 0.2, front_y + SHALLOW_LEAD + 24.0 + along * 0.45)
	if main == null:
		return p
	var dog_p: Vector2 = main.dog.global_position
	var hum_p: Vector2 = main.human.global_position
	if along < 24.0 and (p.distance_to(dog_p) < 56.0 or p.distance_to(hum_p) < 56.0):
		p.x += half * 0.7
	return p


func _branch(dog: CharacterBody2D, human: CharacterBody2D, delta: float) -> void:
	var at := _branch_pos()
	if branch_warn > 0.0:
		branch_warn = maxf(0.0, branch_warn - delta)
		if branch_warn > 0.0:
			return
		# the beat was the warning. It lands once, the way a correction does,
		# and it is not armed again until this one has finished.
		if branch_who == "dog":
			dog.stumble()
		elif branch_who == "human":
			# Release the reservation even if an orbit or fall refuses the
			# stumble. Otherwise every later owner event stays suppressed.
			human.clear_external_warning("Watch out!")
			if int(human.state) != HumanScript.HState.STUMBLE:
				human.bumped(Vector2(0.0, 1.0))
		branch_who = ""
		return
	var who := ""
	if dog.global_position.distance_to(at) < BRANCH_HIT:
		who = "dog"
	elif human.global_position.distance_to(at) < BRANCH_HIT \
			and int(human.state) != HumanScript.HState.STUMBLE \
			and human.warn_external(I18n.t("w_watch_out"), BRANCH_WARN):
		who = "human"
	if who == "":
		return
	branch_who = who
	branch_warn = BRANCH_WARN


func cancel_branch_warning() -> void:
	branch_who = ""
	branch_warn = 0.0
	if main != null:
		main.human.clear_external_warning("Watch out!")


func _draw() -> void:
	var b := ShapeBatch.new(self)
	var left := -half
	var right := LevelBuild.BESOS_DEEP_X + LevelBuild.BESOS_DEEP_W - cx
	var w := right - left
	# the river behind the wall, darkest furthest back, rollers coming on with it
	b.shaded(PackedVector2Array([Vector2(left, -DEEP_REACH), Vector2(right, -DEEP_REACH), Vector2(right, -WALL_H + 10.0),
		Vector2(left, -WALL_H + 10.0)]), PackedColorArray([DEEP_BACK, DEEP_BACK, DEEP, DEEP]))
	for r in range(9):
		var ry := -WALL_H - 40.0 - fposmod(heading * 0.6 + float(r) * 70.0, 630.0)
		_wavy(b, left, right, ry, 5.0, PALE_DEEP, 3.0)
	# the wash out ahead of the wall: an uneven tongue of water that surges and
	# draws back, the paving wet and the light gone a long way past it
	var edge := PackedVector2Array()
	var x := left
	while x <= right + 0.1:
		edge.append(Vector2(x, _wash(x)))
		x += WASH_STEP
	var shade := PackedVector2Array()
	var shade_c := PackedColorArray()
	for p in edge:
		shade.append(p)
		shade_c.append(SHADE)
	for i in range(edge.size() - 1, -1, -1):
		shade.append(Vector2(edge[i].x, edge[i].y + SHADE_REACH))
		shade_c.append(Color(SHADE, 0.0))
	b.shaded(shade, shade_c)
	var wash := PackedVector2Array([Vector2(right, 0.0), Vector2(left, 0.0)])
	var wash_c := PackedColorArray([WASH_FOOT, WASH_FOOT])
	for p in edge:
		wash.append(p)
		wash_c.append(WASH_EDGE)
	b.shaded(wash, wash_c)
	# streaks of foam drawn back toward the wall as the wash runs out
	for i in range(int(w / 46.0)):
		var h := _hash(float(i))
		var sx := left + (float(i) + h) * 46.0
		var f := fposmod(rumble * 0.8 + h, 1.0)
		var ey := _wash(sx)
		var sy := ey * (0.2 + 0.5 * h)
		b.line(Vector2(sx, sy), Vector2(sx + 4.0, sy + (ey - sy) * (0.5 + 0.4 * f)), Color(1, 1, 1, 0.28 * (1.0 - f) + 0.08), 2.0)
	# the leading edge: a band of foam riding the tongue, lace clumped along it
	for i in range(edge.size() - 1):
		b.line(edge[i] + Vector2(0, -3), edge[i + 1] + Vector2(0, -3), FOAM, 6.0)
		b.line(edge[i] + Vector2(0, -12), edge[i + 1] + Vector2(0, -12), Color(FOAM, 0.4), 3.0)
	for i in range(int(w / 38.0)):
		var h := _hash(float(i) + 31.0)
		var fx := left + (float(i) + h) * 38.0
		var fy := _wash(fx) - 6.0
		var r := 5.0 + 7.0 * h + sin(rumble * 6.0 + float(i)) * 1.5
		b.circle(Vector2(fx, fy + 2.0), r, Color(PALE, 0.9))
		b.circle(Vector2(fx, fy), r, FOAM)
		if h > 0.55:
			b.circle(Vector2(fx + r, fy - r * 0.5), r * 0.6, FOAM)
	# the river reaching in sideways off the channel into the path
	var reach := swell()
	if reach > 8.0:
		# deep water with a churning edge, the light through it at that edge
		var side := half - reach
		var tongue := PackedVector2Array([Vector2(right, SHALLOW_LEAD), Vector2(right, 0.0)])
		var tongue_c := PackedColorArray([DEEP, DEEP])
		var rim := PackedVector2Array()
		var ty := 0.0
		while ty <= SHALLOW_LEAD + 0.1:
			var p := Vector2(side + sin(ty * 0.09 + rumble * 4.0) * 6.0 + sin(ty * 0.23 - rumble * 7.0) * 3.0, ty)
			rim.append(p)
			tongue.append(p)
			tongue_c.append(GLOW)
			ty += 11.0
		b.shaded(tongue, tongue_c)
		for i in range(rim.size() - 1):
			b.line(rim[i], rim[i + 1], FOAM, 5.0)
		for i in range(rim.size()):
			var h := _hash(float(i) + 77.0)
			if h > 0.45:
				var r := 4.0 + 6.0 * h
				b.circle(rim[i] + Vector2(r * 0.4, 0.0), r, FOAM)
	_wall(b, left, right)
	# the hold keeps the apron dry. This batch is drawn after the world's
	# concrete, so paint that slab back over whatever water landed on it.
	if (jam_t > 0.0 or (main != null and String(main.chase_phase) == "hold")) and apron.size.x > 1.0:
		var local := Rect2(apron.position - global_position, apron.size)
		var painted := Rect2(left, -DEEP_REACH, right - left, DEEP_REACH + SHALLOW_LEAD + 30.0)
		var cover := local.intersection(painted)
		if cover.size.x > 1.0 and cover.size.y > 1.0:
			b.rect(cover.grow(6.0), Color(0.62, 0.60, 0.56))
			b.rect(cover, Color(0.78, 0.74, 0.66))
	# while held at the inflatable weir, render churning foam and water pressure
	if jam_t > 0.0 and absf(jam_at.y - LevelBuild.BESOS_WEIR_JAM_Y) < 60.0:
		b.rect(Rect2(left, -14.0, right - left, 26.0), Color(0.94, 0.97, 0.98, 0.75))
		for k in range(10):
			var fx := left + float(k) * (right - left) / 9.0 + sin(rumble * 10.0 + float(k) * 1.5) * 12.0
			b.circle(Vector2(fx, 2.0), 8.0 + sin(rumble * 7.0 + float(k)) * 3.0, Color(1.0, 1.0, 1.0, 0.85))
	# what the river carries, as in the film: a traffic cone, a duck, sticks,
	# and a park bench and a litter bin it took off the plain, turning over
	for i in range(6):
		var along := fmod(heading + float(i) * DEBRIS_SPAN / 6.0, DEBRIS_SPAN)
		var dx := sin(heading * 0.02 + float(i) * 1.7) * half * 0.45
		# in the wash, where the water is carrying it, never out on the dry
		var at := Vector2(dx, SHALLOW_LEAD * (0.15 + 0.6 * along / DEBRIS_SPAN))
		# churned white round whatever it is carrying
		b.circle(at + Vector2(-10.0, 4.0), 6.0, Color(FOAM, 0.5))
		match i:
			0:
				b.polygon(PackedVector2Array([at + Vector2(-12, -6), at + Vector2(12, 0), at + Vector2(-12, 6)]), CONE_ORANGE)
				b.rect(Rect2(at.x - 5.0, at.y - 4.0, 3.0, 8.0), FOAM)
			1:
				b.circle(at, 7.0, DUCK_BODY)
				b.circle(at - Vector2(5, 0), 5.5, DUCK_BODY)
				b.circle(at + Vector2(7, -3), 4.5, DUCK_HEAD)
				b.polygon(PackedVector2Array([at + Vector2(10, -4), at + Vector2(15, -3), at + Vector2(10, -1)]), DUCK_BILL)
			3:
				var turn := rumble * 1.8 + float(i)
				for k in range(3):
					_turned_rect(b, at, Vector2(0.0, -7.0 + float(k) * 6.0), Vector2(32.0, 4.0), turn, BENCH_WOOD)
				_turned_rect(b, at, Vector2(-13.0, 0.0), Vector2(3.0, 20.0), turn, BENCH_IRON)
				_turned_rect(b, at, Vector2(13.0, 0.0), Vector2(3.0, 20.0), turn, BENCH_IRON)
			5:
				var roll := -rumble * 2.4 + float(i)
				_turned_rect(b, at, Vector2.ZERO, Vector2(10.0, 16.0), roll, BIN_GREEN)
				_turned_rect(b, at, Vector2(0.0, -8.0), Vector2(12.0, 3.0), roll, BENCH_IRON)
			_:
				b.line(at - Vector2(9, 2), at + Vector2(9, 2), BRANCH_BROWN, 4.0)
	# the branch that can trip either of them, leaves and all
	var branch := _branch_pos() - global_position
	b.line(branch + Vector2(-16, 4), branch + Vector2(16, -4), BRANCH_BROWN, 6.0)
	b.line(branch + Vector2(2, -1), branch + Vector2(10, -12), BRANCH_BROWN, 3.0)
	b.circle(branch + Vector2(11, -14), 6.0, LEAF)
	b.circle(branch + Vector2(-12, 0), 4.0, LEAF)
	if main != null and String(main.chase_phase) in ["warning", "head_start"]:
		var pulse := 0.35 + 0.65 * absf(sin(rumble * 10.0))
		var n: int = mini(main.poles.size(), int(main.deco_pole_count))
		for i in range(n):
			var wp: Vector2 = main.poles[i]
			if wp.y < float(main.GATE_Y):
				continue
			b.circle(wp - global_position, 8.0, Color(1.0, 0.82, 0.28, pulse))
		var ride := clampf(1.0 - float(main.chase_phase_t) / 1.2, 0.0, 1.0)
		b.rect(Rect2(-18.0, 220.0 - ride * 180.0, 22.0, 10.0), Color(0.95, 0.78, 0.15))
	for sp: Dictionary in _splash:
		var a := clampf(float(sp["t"]) / 0.45, 0.0, 1.0)
		b.circle((sp["p"] as Vector2) - global_position, 4.5 * a + 1.5, Color(FOAM, a * 0.85))
	b.flush()


# The wall, seen from above and in front as in the film: its face shading
# from the light through the crest down to the dark at its foot, streaked as
# it falls; the barrel's shadow under the curl; the lip a rough band of foam
# heaped unevenly, spray thrown forward off it over the wash; and the boil
# where the foot meets the wash
func _wall(b: ShapeBatch, left: float, right: float) -> void:
	var face := PackedVector2Array([Vector2(right, 0.0), Vector2(left, 0.0)])
	var face_c := PackedColorArray([FACE_FOOT, FACE_FOOT])
	var x := left
	while x <= right + 0.1:
		face.append(Vector2(x, _crest(x)))
		face_c.append(GLOW)
		x += 20.0
	b.shaded(face, face_c)
	var n := int((right - left) / 34.0) + 1
	for i in range(n):
		var sx := left + float(i) * 34.0 + fposmod(heading * 0.3, 34.0)
		var top := _crest(sx) + 22.0
		var drop := fposmod(rumble * 1.6 + float(i) * 0.37, 1.0)
		b.line(Vector2(sx, top), Vector2(sx - 6.0, top + (-top) * (0.4 + 0.6 * drop)), Color(PALE, 0.45), 2.5)
	# the barrel's shadow under the curl, fading down the face
	var barrel := PackedVector2Array()
	var barrel_c := PackedColorArray()
	x = left
	while x <= right + 0.1:
		barrel.append(Vector2(x, _crest(x) + 8.0))
		barrel_c.append(Color(0.02, 0.07, 0.10, 0.85))
		x += 20.0
	for i in range(barrel.size() - 1, -1, -1):
		barrel.append(barrel[i] + Vector2(0.0, 30.0))
		barrel_c.append(Color(0.02, 0.07, 0.10, 0.0))
	b.shaded(barrel, barrel_c)
	# the lip: one rough band riding the crest, then heaps on it, never a row
	# of beads; each heap shaded pale underneath
	var lip := PackedVector2Array()
	var under := PackedVector2Array()
	x = left
	while x <= right + 0.1:
		lip.append(Vector2(x, _crest(x) - 6.0 + sin(x * 0.07 + rumble * 5.0) * 3.0))
		under.append(Vector2(x, _crest(x) + 12.0 + sin(x * 0.05 - rumble * 4.0) * 4.0))
		x += 20.0
	under.reverse()
	lip.append_array(under)
	b.polygon(lip, FOAM)
	for i in range(int((right - left) / 22.0) + 1):
		var h := _hash(float(i) + 11.0)
		var fx := left + (float(i) + h * 0.8) * 22.0
		var bob := sin(rumble * 7.0 + float(i) * 0.9) * 3.0
		var r := 6.0 + 11.0 * h * h
		var at := Vector2(fx, _crest(fx) + bob - r * 0.3)
		b.circle(at + Vector2(0.0, r * 0.35), r, PALE)
		b.circle(at, r, FOAM)
	# spray flung forward off the lip, arcing out over the wash and gone
	for p in range(int((right - left) / 30.0)):
		var h := _hash(float(p) + 53.0)
		var f := fposmod(rumble * 1.3 + h, 1.0)
		var px := left + (float(p) + h) * 30.0
		var from := _crest(px)
		var at := Vector2(px + sin(h * 9.0) * 8.0, from + f * (-from + SPRAY_REACH * h))
		b.circle(at, 4.5 * (1.0 - f) + 1.0, Color(FOAM, 0.9 * (1.0 - f)))
	# the mist blown off it, a haze over the wall's foot and the wash
	b.band(PackedVector2Array([Vector2(left, -30.0), Vector2(right, -30.0), Vector2(left, 20.0),
		Vector2(right, 20.0), Vector2(left, SHALLOW_LEAD + 20.0), Vector2(right, SHALLOW_LEAD + 20.0)]), 2,
		Color(0.92, 0.96, 0.97), PackedFloat32Array([0.0, 0.26, 0.0]))
	# foam boiling at the foot, where it meets the wash
	# in clumps that ride up and down the foot, not a row
	for i in range(int((right - left) / 30.0) + 1):
		var h := _hash(float(i) + 97.0)
		var fx := left + (float(i) + h) * 30.0
		var fy := (h - 0.5) * 14.0 + sin(rumble * 6.0 + float(i)) * 3.0
		b.circle(Vector2(fx, fy), 3.0 + 8.0 * h * h, Color(FOAM, 0.6 + 0.3 * h))


# how far ahead of the foot the wash's leading edge is at x: an uneven tongue
# that rolls along, and the whole of it running out and drawing back
func _wash(x: float) -> float:
	return SHALLOW_LEAD - 8.0 + sin(rumble * 3.0) * 6.0 + sin(x * 0.013 + rumble * 1.3) * 10.0 \
		+ sin(x * 0.041 - rumble * 2.6) * 5.0


# a fixed fraction for the i'th of something, so heaps and lace stay put
# between frames rather than shimmering
func _hash(i: float) -> float:
	return fposmod(sin(i * 12.9898) * 43758.5453, 1.0)


# the crest's height over the foot at x: lumps that roll along as it comes
func _crest(x: float) -> float:
	return -WALL_H + sin(x * 0.011 + rumble * 0.9) * 18.0 + sin(x * 0.033 - rumble * 1.7) * 7.0


# a rect of `size` centred `off` from `at`, the whole turned by `angle` about `at`
func _turned_rect(b: ShapeBatch, at: Vector2, off: Vector2, size: Vector2, angle: float, col: Color) -> void:
	var h := size * 0.5
	var pts := PackedVector2Array()
	for q: Vector2 in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
		pts.append(at + (off + q).rotated(angle))
	b.polygon(pts, col)


# a wavy stroke across the water at y
func _wavy(b: ShapeBatch, left: float, right: float, y: float, amp: float, col: Color, width: float) -> void:
	var x := left
	while x < right:
		var x2 := minf(x + 24.0, right)
		b.line(Vector2(x, y + sin(x * 0.05 + rumble * 2.0) * amp), Vector2(x2, y + sin(x2 * 0.05 + rumble * 2.0) * amp),
			col, width)
		x = x2
