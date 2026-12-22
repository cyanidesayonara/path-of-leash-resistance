extends Node2D

# The chase threat of Montserrat: the wild goats (cabres salvatges) coming
# down the path line abreast, the big billy in the middle with his curled
# horns, the nannies and the young ones either side, grit flying behind them.
# The same animals are in the walk's film (intro/film_montserrat.gd), side on.
#
# What sets it apart: rolling conglomerate boulders.
# Every few seconds one of them kicks a boulder loose and it bounds down the
# path at the pair. Its landing is marked on the ground from the kick.
# Stepping clear awards the "boulder_dodge" goal; getting hit is a knockback
# and counts toward "montserrat_goat_hits".
#
# Implements the standard chase threat interface (setup, advance, caught,
# gap_to, threat_boundary, sweep_junk) so systems/home_chase drives it.

const ShapeBatch := preload("res://systems/shape_batch.gd")
const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const EventFeed := preload("res://hud/event_feed.gd")
const ChaseSquadScript := preload("res://systems/chase_squad.gd")

# The herd's colours; the film draws the same animals with them.
const GOAT_FUR := Color(0.60, 0.47, 0.36)
const GOAT_DARK := Color(0.34, 0.25, 0.20)
const GOAT_BELLY := Color(0.88, 0.82, 0.72)
const GOAT_HORN := Color(0.50, 0.44, 0.38)
const GOAT_HORN_TIP := Color(0.24, 0.21, 0.20)
const GOAT_HORN_RIDGE := Color(0.20, 0.17, 0.17, 0.75)
const GOAT_EYE := Color(0.98, 0.84, 0.16)
# the rim of a charging goat's eye, film and walk alike
const GOAT_GLARE := Color(0.84, 0.16, 0.10)
# the boulders: the mountain's rock in its shade, so they stand off the paths
const BOULDER := Color(0.52, 0.44, 0.44)
const BOULDER_LIT := Color(0.72, 0.64, 0.60)
const BOULDER_DEEP := Color(0.32, 0.26, 0.29)
const DUST_COL := Color(0.84, 0.78, 0.70)
const INK := Color(0.05, 0.04, 0.06)
# the line, west to east: [place across the catch line (-1..1), scale, how
# far behind the line its nose runs, how dark its coat]. The big billy in the
# middle, a nanny either side of him, a young one on each flank.
const HERD := [[-1.0, 0.72, 10.0, 0.15], [-0.52, 1.0, 4.0, 0.45], [0.0, 1.5, 0.0, 0.8], [0.52, 0.95, 6.0, 0.3], [1.0, 0.76, 12.0, 0.0]]
const LEAD := 2

# Movement and tuning
const SPEED_DEFAULT := 138.0
const SURGE := 0.15
const CATCH_UP := 1.35
const CATCH_UP_GAP := 650.0
const JAM_SECS := 3.0
const GOAT_DEPTH := 90.0
const CATCH_SPAN := 0.70
const GOAT_R := 18.0
const GOAT_REACH := 26.0
const GOAT_BACK := 38.0
const HELD_SOUNDS := ["BLEAT!", "BAA!"]

# Rolling boulder hazards
const BOULDER_FIRST := 1.6
const BOULDER_EVERY := 2.5
const BOULDER_JITTER := 0.4
const BOULDER_WARN := 0.8
const BOULDER_R := 36.0
const BOULDER_DODGE_R := 120.0
const BOULDER_LEAD := 0.5
const BOULDER_MIN_AHEAD := 80.0
const MAX_BOULDERS := 3
const IMPACT_TIME := 0.4

var main: Node2D
var speed := SPEED_DEFAULT
var cur_speed := SPEED_DEFAULT
var front_y := 0.0
var cx := 640.0
var half := 260.0
var kind := "goat"
var rumble := 0.0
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
var squad = ChaseSquadScript.new()

# Rolling boulders in flight: {"from": Vector2, "at": Vector2, "target": Vector2, "t": float, "lead": float}
var boulders: Array[Dictionary] = []
# Dust impact puffs: {"at": Vector2, "t": float}
var dust_puffs: Array[Dictionary] = []
var boulder_t := BOULDER_FIRST
var drop_count := 0
var hits := 0
var dodges := 0


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, goat_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = goat_speed
	cur_speed = goat_speed
	boulders.clear()
	dust_puffs.clear()
	boulder_t = BOULDER_FIRST
	position = Vector2(cx, front_y)
	var slots: Array = []
	var mw := half * CATCH_SPAN - 22.0
	for g: Array in HERD:
		slots.append(float(g[0]) * mw)
	squad.setup(slots, Vector2(cx, front_y), GOAT_R, GOAT_REACH, GOAT_BACK)
	squad.leap_low = true


func advance(delta: float, gap := -1.0, aim := 0.0) -> void:
	rumble += delta
	jammed_now = false
	freed_now = false
	_tick_boulders(delta)

	if jam_t > 0.0:
		jam_t -= delta
		cur_speed = 0.0
		if jam_t <= 0.0:
			freed_now = true
		_run(delta)
		queue_redraw()
		return

	var leap := sin(rumble * 2.2) * 0.5
	var mult := 1.0 + SURGE * leap
	if gap > CATCH_UP_GAP:
		mult = maxf(mult, CATCH_UP)
	cur_speed = speed * mult * squad.pace()
	front_y += cur_speed * delta

	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			cur_speed = 0.0
			jammed_now = true
			if main != null and main.has_node("/root/Sfx"):
				main.get_node("/root/Sfx").play("stone", 1.1)
			break

	var target_x := cx + clampf(aim, -half * 0.55, half * 0.55)
	var steer: float = (target_x - position.x) * 2.2
	position.x = clampf(position.x + steer * delta, cx - half * 0.55, cx + half * 0.55)
	sway = position.x - cx
	position.y = front_y
	_run(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if main != null:
		squad.run(main, delta, Vector2(position.x, front_y), cur_speed if jam_t <= 0.0 else 0.0, false, HELD_SOUNDS, false, "")


func _tick_boulders(delta: float) -> void:
	if jam_t > 0.0 or main == null:
		return

	boulder_t -= delta
	if boulder_t <= 0.0 and boulders.size() < MAX_BOULDERS:
		_spawn_boulder()
		boulder_t = BOULDER_EVERY + randf() * BOULDER_JITTER

	# Advance boulders
	var i := boulders.size() - 1
	while i >= 0:
		var b: Dictionary = boulders[i]
		var t: float = float(b.get("t", 0.0)) + delta
		b["t"] = t
		var progress := clampf(t / float(b.get("lead", 1.0)), 0.0, 1.0)
		var from_pos: Vector2 = b["from"]
		var to_pos: Vector2 = b["target"]
		var cur_pos := from_pos.lerp(to_pos, progress)
		b["at"] = cur_pos

		if progress >= 1.0:
			_resolve_boulder_impact(b)
			boulders.remove_at(i)
		i -= 1

	# Decay dust puffs
	var j := dust_puffs.size() - 1
	while j >= 0:
		var d: Dictionary = dust_puffs[j]
		d["t"] = float(d.get("t", 0.0)) + delta
		if float(d["t"]) > IMPACT_TIME:
			dust_puffs.remove_at(j)
		j -= 1


func _spawn_boulder() -> void:
	if main == null or main.dog == null:
		return
	var target_pos: Vector2
	if drop_count % 2 == 0 or main.human == null:
		target_pos = main.dog.global_position + main.dog.velocity * BOULDER_LEAD
	else:
		target_pos = main.human.global_position + main.human.velocity * BOULDER_LEAD
	target_pos.x = clampf(target_pos.x, cx - half + BOULDER_R, cx + half - BOULDER_R)
	# Don't throw backwards
	if target_pos.y < front_y + BOULDER_MIN_AHEAD:
		target_pos.y = front_y + BOULDER_MIN_AHEAD + 40.0

	var from_pos := Vector2(position.x, front_y + 20.0)
	var travel_dist := from_pos.distance_to(target_pos)
	var lead_time := clampf(travel_dist / 280.0, 0.7, 1.4)

	boulders.append({
		"from": from_pos,
		"at": from_pos,
		"target": target_pos,
		"t": 0.0,
		"lead": lead_time,
	})
	drop_count += 1
	if main.has_node("/root/Sfx"):
		main.get_node("/root/Sfx").play("bleat", 0.95)


func _resolve_boulder_impact(b: Dictionary) -> void:
	if main == null or main.dog == null:
		return
	var impact_pos: Vector2 = b.get("target", Vector2.ZERO)
	dust_puffs.append({"at": impact_pos, "t": 0.0})

	if main.has_node("/root/Sfx"):
		main.get_node("/root/Sfx").play("stone", 1.2)
	if bool(main.get("auto_walk")):
		return

	var dog_pos: Vector2 = main.dog.global_position
	var human_pos: Vector2 = main.human.global_position if main.human != null else Vector2(INF, INF)
	var hit := false

	if impact_pos.distance_to(dog_pos) < BOULDER_R:
		hit = true
		hits += 1
		main.montserrat_goat_hits += 1
		if main.dog.has_method("knocked"):
			var knock_dir := (dog_pos - impact_pos).normalized()
			if knock_dir == Vector2.ZERO:
				knock_dir = Vector2.DOWN
			main.dog.knocked(knock_dir, "boulder")
		if main.feed != null:
			main.feed.say(I18n.t("w_boulder_hit"), EventFeed.Tone.LOUD)

	if main.human != null and impact_pos.distance_to(human_pos) < BOULDER_R:
		hit = true
		hits += 1
		main.montserrat_goat_hits += 1
		var hdir := (human_pos - impact_pos).normalized()
		if hdir == Vector2.ZERO:
			hdir = Vector2.DOWN
		main.human.bumped(hdir)
		main.float_text(human_pos + Vector2(0.0, -30.0), I18n.t("w_whoa_loose_rock"), Color(1.0, 0.5, 0.3))

	if not hit and (impact_pos.distance_to(dog_pos) < BOULDER_DODGE_R or impact_pos.distance_to(human_pos) < BOULDER_DODGE_R):
		dodges += 1
		main.montserrat_boulder_dodges += 1
		main.combo.add("BOULDER DODGE", 2)
		main.award_points(2, I18n.t("w_dodged_2"))
		if main.feed != null:
			main.feed.say(I18n.t("w_stepped_clear_of_the_boulder"), EventFeed.Tone.GOOD)


func boulder_warning() -> bool:
	for b in boulders:
		if float(b.get("t", 0.0)) < BOULDER_WARN:
			return true
	return false


func gap_to(p: Vector2) -> float:
	return p.y - squad.front()


func caught(p: Vector2) -> bool:
	return squad.caught(p)


func jammed() -> bool:
	return jam_t > 0.0


func threat_boundary() -> float:
	return squad.front()


func sweep_junk(_junk: Array) -> int:
	# Bounding goat leaps over loose trash
	return 0


func _draw() -> void:
	# home_chase keeps the node at (walk_cx, front_y) and caught() spans
	# half * CATCH_SPAN either side of it: the herd fills that line, every
	# nose on it, the bodies running back into its depth.
	var b := ShapeBatch.new(self)
	b.lod = true
	var mw := half * CATCH_SPAN
	_draw_boulders(b)
	# the dust and grit they kick up, behind the whole line
	for i in range(14):
		var f := fposmod(rumble * 1.7 + float(i) * 0.31, 1.0)
		var dx := lerpf(-mw, mw, float(i) / 13.0) + sin(float(i) * 2.7) * 16.0
		Look.puff(b, Vector2(dx, -104.0 - f * 74.0), 14.0 + f * 24.0, Color(DUST_COL, 0.46 * (1.0 - f)))
		if i % 3 == 0:
			b.coarse(Vector2(dx + 9.0, -96.0 - f * 120.0), 3.0 * (1.0 - f) + 1.0, Color(Montserrat.PEBBLES[i % 5], 1.0 - f))
	var stuck := jam_t > 0.0
	for i in range(mini(HERD.size(), squad.members.size())):
		var g: Array = HERD[i]
		var lead := i == LEAD
		var nose := (squad.members[i]["pos"] as Vector2) - global_position + Vector2(0.0, -float(g[2]))
		if stuck and lead:
			# horns wedged: he heaves at it and goes nowhere
			nose += Vector2(sin(rumble * 34.0) * 3.0, -8.0 + absf(sin(rumble * 9.0)) * 5.0)
		var hop: float = squad.leap_height(i)
		if hop > 0.01:
			b.circle(nose + Vector2(0.0, -6.0), 14.0 * float(g[1]) * (1.0 - 0.3 * hop), Color(0.06, 0.05, 0.08, 0.28 * (1.0 - 0.35 * hop)))
		_goat(b, nose + Vector2(0.0, -hop * 22.0), float(g[1]) * (1.0 + 0.14 * hop), rumble * (5.0 if stuck else 15.0) + float(i) * 1.7, lead, float(g[3]))
	b.flush()


# the boulders they kick loose: where each will land, marked on the ground
# from the moment it is kicked, and the stone itself bounding down to it
func _draw_boulders(b: ShapeBatch) -> void:
	for bl in boulders:
		var from_p: Vector2 = to_local(bl["from"])
		var target_p: Vector2 = to_local(bl["target"])
		var at_p: Vector2 = to_local(bl["at"])
		var f := clampf(float(bl.get("t", 0.0)) / float(bl.get("lead", 1.0)), 0.0, 1.0)
		# the landing: a shadow that darkens and a broken ring that closes on it
		b.glow(target_p, BOULDER_R * 1.5, Color(0.10, 0.06, 0.08, 0.20 + 0.34 * f), 0.5)
		var ring := BOULDER_R * (1.9 - 0.9 * f)
		for d in range(10):
			var a0 := TAU * float(d) / 10.0 + rumble * 2.0
			b.line(target_p + Vector2.from_angle(a0) * ring, target_p + Vector2.from_angle(a0 + 0.34) * ring,
				Color(0.86, 0.20, 0.14, 0.55 + 0.4 * f), 3.0)
		# its dust back up the path
		for d in range(5):
			var df := f - float(d + 1) * 0.07
			if df > 0.0:
				Look.puff(b, from_p.lerp(target_p, df) + Vector2(0.0, -4.0), 9.0 + float(d) * 3.0, Color(DUST_COL, 0.34 - float(d) * 0.06))
		# the stone: two bounces on the way, turning as it comes
		var hop := absf(sin(f * PI * 2.0)) * (1.0 - f * 0.4)
		var r := BOULDER_R * 0.56 * (1.0 + 0.22 * hop)
		b.circle(at_p + Vector2(5.0, 6.0) * (1.0 + hop * 2.2), r * (1.0 - 0.2 * hop), Color(0.06, 0.05, 0.08, 0.34))
		var c := at_p + Vector2(0.0, -hop * 16.0)
		b.circle(c, r + 2.5, INK)
		Form.lump(b, c, Vector2(r, r), Vector2.UP, BOULDER.lerp(BOULDER_LIT, 0.35), BOULDER_DEEP.lerp(BOULDER, 0.4), 0.26, 0.5)
		var spin := float(bl.get("t", 0.0)) * 7.0
		for d in range(6):
			var pa := spin + float(d) * 1.05
			var pd := r * (0.30 + 0.38 * fposmod(float(d) * 0.37, 1.0))
			b.coarse(c + Vector2.from_angle(pa) * pd, 2.2 + float(d % 3), Montserrat.PEBBLES[d % 5])
	for d in dust_puffs:
		var p: Vector2 = to_local(d["at"])
		var progress: float = float(d.get("t", 0.0)) / IMPACT_TIME
		for k in range(6):
			var dir := Vector2.from_angle(TAU * float(k) / 6.0 + 0.4)
			Look.puff(b, p + dir * (10.0 + progress * 30.0), 12.0 + progress * 10.0, Color(DUST_COL, 0.5 * (1.0 - progress)))
			b.coarse(p + dir * (16.0 + progress * 54.0), 3.0, Color(Montserrat.PEBBLES[k % 5], 1.0 - progress))
		Look.puff(b, p, 14.0 + progress * 16.0, Color(DUST_COL, 0.4 * (1.0 - progress)))


# a wild goat from above, its nose at `nose`, coming south: the shaggy body
# and the dark stripe down its spine, legs at a gallop, ears out, the long
# face down to a pale muzzle and a beard, yellow eyes with a slot of a pupil
# under a scowl, and the horns: ridged, swept out and curled back round
func _goat(b: ShapeBatch, nose: Vector2, k: float, phase: float, lead: bool, tone: float) -> void:
	var fur := GOAT_FUR.lerp(GOAT_DARK, tone)
	# drawn at one size about the nose, then grown to his
	var from := b.size()
	var c := nose + Vector2(0.0, -50.0)
	b.glow(c + Vector2(7.0, 9.0), 42.0, Color(0.05, 0.05, 0.08, 0.36), 0.45)
	# hooves, two pairs, galloping
	var g := sin(phase) * 7.0
	for s: float in [-1.0, 1.0]:
		for pair: Array in [[Vector2(s * 13.0, 12.0), Vector2(s * 17.0, 19.0 + g * s)], [Vector2(s * 11.0, -28.0), Vector2(s * 16.0, -28.0 - g * s)]]:
			b.capsule(c + pair[0], c + pair[1], 4.8, INK)
			b.capsule(c + pair[0], (c + pair[0] as Vector2).lerp(c + pair[1], 0.7), 3.2, fur.darkened(0.3))
	# the scut, up
	var scut := [[c + Vector2(0, -38), 3.6, GOAT_BELLY, GOAT_BELLY], [c + Vector2(sin(phase * 0.6) * 3.0, -49.0), 1.4, GOAT_BELLY, GOAT_BELLY]]
	Form.outline(b, scut, 1.6, INK)
	Form.tube(b, scut)
	# the beard, blown about under the chin
	var bw := sin(phase * 0.5) * 2.0
	var beard := GOAT_DARK.darkened(0.3) if lead else GOAT_BELLY.darkened(0.12)
	Form.lock(b, nose + Vector2(0.0, -4.0), Vector2.DOWN, 20.0, 13.0, INK, bw)
	for s: float in [-1.0, 0.0, 1.0]:
		Form.lock(b, nose + Vector2(s * 2.4, -3.0), Vector2(s * 0.12, 1.0).normalized(), 17.0 - absf(s) * 5.0, 5.6, beard.lightened(0.10 if s < 0.0 else 0.0), bw)
	b.rigid(hash(["goat", lead, fur]), c, Vector2.DOWN, _build_goat.bind(lead, fur))
	# a snort off the nose now and then
	var sn := fposmod(phase * 0.09 + tone, 1.0)
	if sn < 0.55:
		for s: float in [-1.0, 1.0]:
			Look.puff(b, nose + Vector2(s * (4.0 + sn * 18.0), 6.0 + sn * 30.0), 3.5 + sn * 13.0, Color(0.96, 0.96, 0.96, 0.62 * (1.0 - sn / 0.55)))
	b.grow(from, nose, k)


static func _build_goat(b: ShapeBatch, _fwd: Vector2, lead: bool, fur: Color) -> void:
	var edge := fur.darkened(0.16)
	var dark := GOAT_DARK.darkened(0.35)
	# the body: rump, barrel and the heavier shoulders
	var body := Form.smooth([[Vector2(0, -44), 3.0, fur, edge], [Vector2(0, -42), 8.0, fur, edge], [Vector2(0, -36), 14.0, fur, edge], [Vector2(0, -20), 18.5, fur, edge],
		[Vector2(0, -4), 18.0, fur, edge], [Vector2(0, 9), 20.5, fur, edge], [Vector2(0, 21), 13.0, fur, edge]], 3)
	Form.outline(b, body, 2.4, INK)
	Form.tube(b, body, 0.18, 0.48)
	# the coat: shag along the flanks, and a dark stripe down the spine
	for i in range(30):
		var y := 14.0 - float(i % 15) * 3.9
		for s: float in [-1.0, 1.0]:
			var x := (8.5 + 6.5 * float(i / 15)) * clampf((y + 62.0) / 44.0, 0.2, 1.0) + sin(float(i) * 1.9)
			Form.lock(b, Vector2(s * x, y), Vector2(s * (0.5 if y > -26.0 else 0.0), -1.0).normalized(), 7.0 + float(i % 3), 2.4,
				fur.lightened(0.16) if i % 2 == 0 else fur.darkened(0.20), s * 1.4)
	Form.tube(b, Form.smooth([[Vector2(0, -42), 1.0, dark, dark], [Vector2(0, -24), 3.0, dark, dark], [Vector2(0, 14), 3.8, dark, dark]], 2), 0.1, 0.3)
	for i in range(9):
		for s: float in [-1.0, 1.0]:
			Form.lock(b, Vector2(s * 1.0, 13.0 - float(i) * 6.0), Vector2(s * 0.7, -1.0).normalized(), 8.0, 3.0, dark)
	# ears out to the sides
	for s: float in [-1.0, 1.0]:
		var ear := Form.smooth([[Vector2(s * 9, 23), 3.0, fur, edge], [Vector2(s * 17, 20), 4.0, fur, edge], [Vector2(s * 26, 15), 0.5, fur, edge]], 3)
		Form.outline(b, ear, 1.7, INK)
		Form.tube(b, ear, 0.24, 0.36)
		Form.lock(b, Vector2(s * 12, 22.4), Vector2(s * 0.9, -0.42).normalized(), 11.0, 3.0, Color(0.72, 0.48, 0.44))
	# the long face, narrowing to the pale muzzle
	var face := Form.smooth([[Vector2(0, 14), 9.0, fur, edge], [Vector2(0, 21), 12.4, fur, edge], [Vector2(0, 32), 11.0, fur, edge], [Vector2(0, 41), 7.6, fur, edge],
		[Vector2(0, 46), 6.8, GOAT_BELLY, GOAT_BELLY.darkened(0.1)], [Vector2(0, 50), 4.6, GOAT_BELLY, GOAT_BELLY.darkened(0.1)]], 3)
	Form.outline(b, face, 2.1, INK)
	Form.tube(b, face, 0.20, 0.42)
	Form.tube(b, [[Vector2(0, 20), 4.0, dark, dark], [Vector2(0, 32), 3.0, dark, dark], [Vector2(0, 41), 0.8, dark, dark]], 0.12, 0.3)
	for s: float in [-1.0, 1.0]:
		b.ellipse(Vector2(s * 2.7, 47.4), 1.2, 1.7, INK)
		# a pale line from the eye to the muzzle, as they have
		Form.lock(b, Vector2(s * 6.6, 35.0), Vector2(-s * 0.16, 1.0).normalized(), 9.0, 2.4, GOAT_BELLY.lerp(fur, 0.25))
	b.line(Vector2(0, 49.0), Vector2(0, 52.0), INK, 1.0)
	# the eyes: yellow, a black slot across each, the brows down to the nose
	for s: float in [-1.0, 1.0]:
		var e := Vector2(s * 9.0, 33.0)
		b.circle(e, 5.6, INK)
		b.circle(e, 4.5, GOAT_GLARE)
		b.circle(e, 3.6, GOAT_EYE)
		b.circle(e + Vector2(-0.7, -0.8), 2.2, GOAT_EYE.lightened(0.35))
		b.capsule(e + Vector2(-1.8, 0.3), e + Vector2(1.8, 0.3), 1.0, INK)
		b.circle(e + Vector2(-1.4, -1.4), 0.9, Color(1, 1, 1))
		b.polygon(PackedVector2Array([Vector2(s * 16.5, 25.4), Vector2(s * 3.0, 31.0), Vector2(s * 4.0, 33.6), Vector2(s * 15.4, 29.6)]), INK)
	# the horns, over everything
	var hk := 1.25 if lead else 1.0
	for s: float in [-1.0, 1.0]:
		_horn(b, Vector2(s * 6.0, 20.0), s, hk)


# one horn from its root on the brow: out to the side, back along the neck
# and curled round on itself, thick and ridged at the root, down to a point
static func _horn(b: ShapeBatch, root: Vector2, s: float, k: float) -> void:
	var centre := root + Vector2(s * 15.0, -9.0) * k
	var rows: Array = [[root, 4.8 * k, GOAT_HORN, GOAT_HORN]]
	var n := 22
	for i in range(1, n + 1):
		var f := float(i) / float(n)
		# from the root round the outside and back in: most of a turn
		var a := 0.54 - f * PI * 1.55
		var r := (17.5 - f * 9.5) * k
		var col := GOAT_HORN.lerp(GOAT_HORN_TIP, f)
		rows.append([centre + Vector2(-s * cos(a), sin(a)) * r, (4.9 - f * 4.4) * k, col, col.darkened(0.2)])
	Form.outline(b, rows, 1.7 * k, INK)
	Form.tube(b, rows, 0.34, 0.46)
	for i in range(2, n - 3, 2):
		var p: Vector2 = rows[i][0]
		var dir := ((rows[i + 1][0] as Vector2) - p).normalized().orthogonal() * float(rows[i][1])
		b.line(p - dir * 0.94, p + dir * 0.94, GOAT_HORN_RIDGE, 1.3 * k)
		var on := ((rows[i + 1][0] as Vector2) - p).normalized() * 1.2 * k
		b.line(p - dir * 0.8 + on, p + dir * 0.8 + on, Color(GOAT_HORN.lightened(0.4), 0.45), 0.9 * k)
