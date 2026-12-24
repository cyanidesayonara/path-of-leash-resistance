extends RefCounted

# Things to carry, on every walk: Grab picks up what lies on the walk out (a
# stick, a pine cone or a tennis ball on the green walks, driftwood on the
# seafront, a sock, a tennis ball or a newspaper in town). Grab again, or a
# bark, drops it. Dropped at your human's feet it is a gift: they take it,
# say something about it, and it is worth bones. Taken into the off-leash
# space, your human takes it at the gate.
#
# The finds are placed by their own RNG, seeded by the walk, after the level
# is built: main's RNG and every seeded walk replay as before. Never in the
# First Walk, never picked up by the autowalk.

const TofuRoute := preload("res://systems/tofu_route.gd")
const FindScript := preload("res://entities/grab_find.gd")
const Surfaces := preload("res://world/surfaces.gd")

const COUNT := 3
const CLEAR := 44.0        # how far from a letter, a prize or a cover it lies
const REACH := 26.0        # how close her jaws must be to take one
const HINT := 48.0         # how close for the banner to offer it
const GIVE := 52.0         # dropped this close to your human, it is a gift
const BONES := 3
const GREEN: Array[String] = ["stick", "cone", "ball"]
const SEA: Array[String] = ["driftwood", "ball", "stick"]
const TOWN: Array[String] = ["sock", "ball", "newspaper"]
const SEA_WALKS: Array[String] = ["beach", "sitges", "poblenou", "forum", "llevant", "ronda", "port"]
const NAMES := {
	"stick": "w_find_stick", "cone": "w_find_cone", "ball": "w_find_ball",
	"driftwood": "w_find_driftwood", "sock": "w_find_sock", "newspaper": "w_find_newspaper",
}


static func kinds_for(m: Node2D) -> Array[String]:
	if String(m.lvl) in SEA_WALKS:
		return SEA
	return TOWN if bool(m.built) else GREEN


# Where they lie: a third, a half and two thirds of the way out, on clear,
# walkable ground inside the walk's edges.
static func spots(m: Node2D) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|grab|%d" % [String(m.lvl), int(m.run_seed)])
	var out: Array[Vector2] = []
	var y0 := float(m.START_Y) - 300.0
	var y1 := float(m.GATE_Y) + 400.0
	for i in range(COUNT):
		var fy := lerpf(y0, y1, (float(i) + 1.0) / float(COUNT + 1))
		for _try in range(24):
			var y := fy + rng.randf_range(-160.0, 160.0)
			var e: Vector2 = m.walk_edges(y)
			if e.y - e.x < 80.0:
				continue
			var p := Vector2(rng.randf_range(e.x + 36.0, e.y - 36.0), y)
			if TofuRoute.point_ok(m, p, 18.0) and not TofuRoute.static_hit(m, p) \
					and not TofuRoute.static_hit(m, p + Vector2(12.0, 0.0)) and not TofuRoute.static_hit(m, p - Vector2(12.0, 0.0)) \
					and int(m.surface_at(p)) != Surfaces.S.WATER and _alone(m, p):
				out.append(p)
				break
	return out


# not under a letter of LEASH, the prize or a buried find, nor on a street's
# cover: each of those asks something else of her at that spot
static func _alone(m: Node2D, p: Vector2) -> bool:
	if p.distance_to(m.prize_pos) < CLEAR:
		return false
	for l: Dictionary in m.word_letters:
		if p.distance_to(l.pos) < CLEAR:
			return false
	for f: Dictionary in m.finds:
		if p.distance_to(f.pos) < CLEAR:
			return false
	for h: Vector2 in m.manholes:
		if p.distance_to(h) < CLEAR:
			return false
	return true


static func build(m: Node2D) -> void:
	m.grab_finds.clear()
	if m.tutorial_mode:
		return
	var kinds := kinds_for(m)
	var at := spots(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|grab-kind|%d" % [String(m.lvl), int(m.run_seed)])
	for i in range(at.size()):
		var f := Node2D.new()
		f.set_script(FindScript)
		m.add_child(f)
		f.setup(m, m.dog, kinds[(i + rng.randi_range(0, kinds.size() - 1)) % kinds.size()], at[i], rng.randf_range(0.0, TAU))
		m.grab_finds.append(f)


static func held(m: Node2D) -> Node2D:
	for f: Node2D in m.grab_finds:
		if is_instance_valid(f) and f.held:
			return f
	return null


# the find within reach of her jaws, if she is free to take it
static func near(m: Node2D, reach := REACH) -> Node2D:
	if m.dog_carrying or held(m) != null:
		return null
	var mp: Vector2 = m.dog.mouth_point()
	for f: Node2D in m.grab_finds:
		if is_instance_valid(f) and not f.given and (f.global_position.distance_to(mp) < reach or f.global_position.distance_to(m.dog.global_position) < reach):
			return f
	return null


static func tick(m: Node2D, _delta: float) -> void:
	if m.grab_finds.is_empty():
		return
	act(m, Input.is_action_just_pressed("pickup"), Input.is_action_just_pressed("bark"))


# one frame of it, given this frame's Grab and bark presses
static func act(m: Node2D, grab: bool, bark: bool) -> void:
	var h := held(m)
	if h != null:
		if m.phase == "freedom":
			give(m, h)
		elif grab or bark:
			let_go(m, h)
		return
	if m.auto_walk or m.phase == "freedom":
		return
	var f := near(m)
	if f != null and grab:
		f.carry()
		Sfx.play("pickup", 1.1, -2.0)
		m.float_text(f.global_position, I18n.t("w_got") % I18n.t(NAMES[f.kind]), Color(0.85, 1.0, 0.85))


static func let_go(m: Node2D, f: Node2D) -> void:
	var at: Vector2 = m.dog.mouth_point()
	if at.distance_to(m.human.global_position) < GIVE:
		give(m, f)
		return
	f.drop(at)
	Sfx.play("pickup", 0.7, -8.0)


# your human takes it: a word about it, and bones
static func give(m: Node2D, f: Node2D) -> void:
	f.given = true
	f.let_go()
	f.visible = false
	m.grab_finds.erase(f)
	f.queue_free()
	m.bones += BONES
	m.gifts += 1
	m.combo.add("GIFT", BONES)
	Sfx.play("star", 1.3, -6.0)
	var line := "w_gift_ew" if f.kind in ["sock", "newspaper"] else ("w_gift_thanks" if m.gifts % 2 == 1 else "w_gift_lovely")
	m.float_text(m.human.global_position + Vector2(0.0, -30.0), I18n.t(line), Color(1.0, 0.95, 0.85), m.POP_SAY)
	m.float_text(m.dog.global_position, I18n.t("w_gift") % BONES, Color(0.85, 1.0, 0.85))


# the banner: the find she can take, or, carrying, where to take it
static func status(m: Node2D) -> String:
	if m.grab_finds.is_empty() or m.phase == "freedom":
		return ""
	var h := held(m)
	if h != null:
		if m.dog.global_position.distance_to(m.human.global_position) < GIVE + 30.0:
			return Prompts.fill(I18n.t("hud_give"))
		return ""
	var f := near(m, HINT)
	if f != null:
		return Prompts.fill(I18n.t("hud_pick_up") % I18n.t(NAMES[f.kind]).to_upper())
	return ""
