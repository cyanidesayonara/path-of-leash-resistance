extends RefCounted

# How the walk feeds the dog's moods, and how her mood reaches the handling and
# the picture. mood.gd is the mood itself (pure logic, tested headless); this is
# the wiring between it and the world: which events and conditions bump or
# soothe which mood, and where the result goes (dog handling, colour grade,
# event feed).
#
# Static functions over main's state, called from main.gd's _tick_mood. All the
# state stays on main, so nothing here changes what the walk does.

const Mood := preload("res://systems/mood.gd")
const EventFeed := preload("res://hud/event_feed.gd")
const HomeChase := preload("res://systems/home_chase.gd")
const SkyLook := preload("res://systems/sky.gd")
const GroundSigns := preload("res://systems/ground_signs.gd")

# Shade: a tree's crown shadow and a parasol's, squashed ellipses (squared
# half-axes) offset along Shade.light, as main draws them; in_shade and the
# tired dog's sign read the same list (shade_spots).
const TREE_SHADE_OFF := 46.0
const TREE_SHADE_RX2 := 1450.0
const TREE_SHADE_RY2 := 365.0
# a walk's own trees (main.pole_tree) throw the same crown shadow at their
# own scale; a palm throws too little to rest in
const POLE_SHADE_SCALE := {1: 1.0, 2: 0.85, 4: 0.72, 5: 0.8, 6: 1.08}
const PARASOL_SHADE_OFF := 30.0
const PARASOL_SHADE_RX2 := 900.0
const PARASOL_SHADE_RY2 := 230.0
# What a mood wants, on the ground (Mood.shows_wants)
const HIDE_R := 80.0           # px round your human's feet where a scared dog hides
const TARGET_REACH := 520.0    # px a barky dog marks critters within
const SHADE_REACH := 1600.0    # px a tired dog looks for shade within
const SHADE_POINT := 150.0     # px of chevrons toward shade that is further off
const SHADE_HERE := 60.0       # px from shade inside which no chevrons point


static func tick(m: Node2D, delta: float) -> void:
	# A mood belongs to the walk. The menu has nothing to react to, and the
	# tutorial teaches one thing at a time - a re-graded screen mid-lesson
	# would read as a fault rather than a feeling.
	if not m.started or m.tutorial_mode or not Game.has_opened("moods"):
		if not Game.has_opened("moods"):
			m.mood.asleep = true
		m.dog.mood_speed = 1.0
		m.dog.mood_accel = 1.0
		m.dog.mood_wobble = 0.0
		return
	_ambient(m, delta)
	m.mood.tick(delta)
	if m._soak_t0 >= 0.0 and m.mood.active != m._soak_last_mood:
		m._soak_last_mood = m.mood.active
		if m.mood.active != Mood.M.HAPPY:
			var mname: String = Mood.M.keys()[m.mood.active]
			m._soak_moods[mname] = int(m._soak_moods.get(mname, 0)) + 1
			print("SOAK mood t=%.2f %s" % [m.elapsed - m._soak_t0, mname])
	# the handling first, the picture second - a mood should reach your hands
	# before it reaches your eyes
	m.dog.mood_speed = m.mood.speed_mult()
	m.dog.mood_accel = m.mood.accel_mult()
	m.dog.mood_wobble = m.mood.wobble()
	if m.grade_rect != null:
		SkyLook.apply(m.grade_rect.material, SkyLook.compose(m.mood.grade(), m.sky_mod))
	var line: String = m.mood.take_onset()
	if line != "":
		# about her, so it arrives by her vitals, in the mood's colour:
		# "TIRED! EAT, REST OR FIND SHADE" as TIRED! over "Eat, rest or find shade"
		var parts := line.split("!", true, 1)
		var rest := parts[1].strip_edges().to_lower() if parts.size() > 1 else ""
		if rest != "":
			rest = rest.substr(0, 1).to_upper() + rest.substr(1)
		# and what set it off, when the walk knows, on its own row ("A cat on
		# the wall") between the mood and what helps
		m.feed.toast("mood", parts[0].strip_edges() + "!", rest, m.mood.tint(), m.mood.take_cause())


static func _ambient(m: Node2D, delta: float) -> void:
	# The two moods a walk GROWS into, as opposed to the ones it gets startled
	# into. Both are fed a little every frame the condition holds rather than
	# landed in one go, so they arrive at the pace the walk does.
	# --mood=scared|barky|zoomies|tired pins one on, so a look can be
	# photographed and tuned without having to provoke it in play. Barky in
	# particular needs a cat and a chase to arrive honestly.
	if m.mood_forced >= 0:
		m.mood.wild_t = 0.0
		m.mood.bump(m.mood_forced, delta * 3.0)
	var spd: float = m.dog.velocity.length()
	# Running yourself empty makes the legs go heavy - but as a one-off
	# reaction to the moment you run out, not a tax on being tired. Fed every
	# frame the tank was low it pinned TIRED on for the whole home leg, and
	# since TIRED is slow AND gives the human an easier tow, a walk could get
	# genuinely stuck in it. An edge trigger with hysteresis: it fires when you
	# hit empty, and cannot fire again until you have got your breath back.
	if m.dog.energy < 0.16 and not m.mood_worn:
		m.mood_worn = true
		m.mood.bump(Mood.M.TIRED, 0.70)
	elif m.dog.energy > 0.35:
		m.mood_worn = false
	# a rested dog let off the leash is a dog with the zoomies
	if m.phase == "freedom" and m.dog.energy > 0.80 and spd > 250.0:
		m.mood.bump(Mood.M.ZOOMIES, delta * 0.65)
	# Acting into a mood feeds it, and this is the whole of the player's
	# influence over their own moods: keep running and the zoomies keep going.
	# Only moods that reward DOING something get this. Feeding TIRED for being
	# slow was the same idea run backwards and it made a trap - standing still
	# is also what being stuck looks like, so it deepened the one mood you
	# most need to be able to come out of.
	if m.mood.active == Mood.M.ZOOMIES and spd > 240.0:
		m.mood.bump(Mood.M.ZOOMIES, delta * 0.30)
	# scared, the answer is your human: hiding at their feet calms her
	if m.mood.active == Mood.M.SCARED and hiding(m):
		m.mood.soothe(Mood.M.SCARED, delta * Mood.HIDE_SOOTHE)
	# ...and the other half of the model: the things that genuinely ANSWER a
	# mood shorten it. Being tired is the mood a dog can actually do something
	# about, and all three answers are real ones rather than a button - stop
	# and get your breath back, get out of the sun, or find something to eat
	# (the eating is handled where the kebab is, since that is a moment).
	if m.mood.active == Mood.M.TIRED:
		if spd < 50.0:
			m.mood.soothe(Mood.M.TIRED, delta * 0.30)
		if in_shade(m, m.dog.global_position):
			# shade is worth more when there is actually a sun to get out of
			m.mood.soothe(Mood.M.TIRED, delta * (0.34 if sunny() else 0.12))
	# Something eating the pavement behind you is not a thing you get used to -
	# and it gets worse the closer it is. A flat rate made the far end of a
	# chase feel exactly like the near end, which wasted the one moment the
	# whole sequence is built around. Squared, so dread is a slow background
	# hum at a corridor's distance and climbs hard over the last stretch.
	# Suppressed under --shot-sweeper only, so the machine's paint can be
	# reviewed in daylight rather than through a frightened dog's eyes.
	# Only while the machine is on the road and moving on her: chase_active is
	# set at level start, and reading it alone kept the dog SCARED the whole
	# way OUT, before there was anything behind her at all. Held (the warning,
	# the head start, a countdown) or stuck on a dumpster, it adds nothing,
	# however close; what she already has fades on its own.
	if HomeChase.advancing(m) \
			and HomeChase.threat_visible(m, HomeChase.threat_boundary(m.chase_sweeper)) \
			and not "--shot-sweeper" in OS.get_cmdline_user_args():
		var near := clampf(1.0 - m.chase_sweeper.gap_to(m.dog.global_position) / 900.0, 0.0, 1.0)
		m.mood.bump(Mood.M.SCARED, delta * (0.16 + 0.90 * near * near))


static func sunny() -> bool:
	return Game.weather == "clear" and (Game.hour == "day" or Game.hour == "dusk")


static func in_shade(m: Node2D, p: Vector2) -> bool:
	# Shade is where the SHADOW is, not where the tree is. Everything in this
	# game throws its shadow along one light (Shade.light), so the cool patch under a
	# plane tree sits clear of the trunk on the far side - standing on the tree
	# does nothing, standing in its shadow is the thing. Costs nothing to agree
	# with the picture, and it is the kind of detail a dog owner would notice.
	for s: Array in shade_spots(m):
		# the same squashed ellipse main lays the shadow on
		var d: Vector2 = p - s[0]
		var h2: Vector2 = s[1]
		if (d.x * d.x) / h2.x + (d.y * d.y) / h2.y <= 1.0:
			return true
	# the terrace awnings are proper roofs: under one is simply under it
	for cn: Rect2 in m.canopies:
		if cn.has_point(p):
			return true
	return false


# Scared, at your human's feet.
static func hiding(m: Node2D) -> bool:
	return m.dog.global_position.distance_to(m.human.global_position) <= HIDE_R


# The nearest shade to p within reach: [kind, centre, half-axes] with kind
# "ellipse" or "rect" (a canopy: centre and half-size), or [] for none.
static func nearest_shade(m: Node2D, p: Vector2, reach: float) -> Array:
	var best: Array = []
	var best_d := reach
	for s: Array in shade_spots(m):
		var c: Vector2 = s[0]
		var d := c.distance_to(p)
		if d < best_d:
			best_d = d
			var h2: Vector2 = s[1]
			best = ["ellipse", c, Vector2(sqrt(h2.x), sqrt(h2.y))]
	for cn: Rect2 in m.canopies:
		var c := cn.get_center()
		var d := c.distance_to(p)
		if d < best_d:
			best_d = d
			best = ["rect", c, cn.size * 0.5]
	return best


# Where what her mood wants is, on the ground, into gb in a frame centred on
# her and not turned with her: arrows pointing in (GroundSigns.here) at every
# critter worth chasing, at your human, or at the nearest shade, with chevrons
# toward shade further off. They go once she is there.
static func draw_wants(m: Node2D, gb: ShapeBatch) -> void:
	if m.mood == null or not m.mood.shows_wants():
		return
	var a := clampf((float(m.mood.intensity) - Mood.WANT_SHOW) / 0.25, 0.0, 1.0)
	var o: Vector2 = m.dog.global_position
	var t := AnimClock.msec() / 1000.0
	match int(m.mood.active):
		Mood.M.BARKY:
			for s in m.critters_cache:
				if not is_instance_valid(s) or int(s.state) == 2:
					continue
				var d: float = o.distance_to(s.global_position)
				if d <= TARGET_REACH:
					GroundSigns.here(gb, s.global_position - o, 17.0 if String(s.kind) == "cat" else 13.0, t, a * clampf((TARGET_REACH - d) / 160.0, 0.0, 1.0))
		Mood.M.SCARED:
			if not hiding(m):
				GroundSigns.here(gb, m.human.global_position - o, 32.0, t, a)
		Mood.M.TIRED:
			var sh := nearest_shade(m, o, SHADE_REACH)
			if sh.is_empty() or in_shade(m, o):
				return
			var to: Vector2 = sh[1] - o
			GroundSigns.here(gb, to, 22.0, t, a)
			if to.length() > SHADE_HERE + SHADE_POINT * 0.5:
				GroundSigns.chevrons(gb, Vector2.ZERO, to.limit_length(SHADE_POINT), 34.0, 1.0, Color(GroundSigns.HERE, a))


# Who threw the ball or the frisbee in her mouth, while they are off the
# screen, or INF: a phone shows less of the park than she runs in.
static func bring_to(m: Node2D) -> Vector2:
	if m.get("phase") != "freedom" or not bool(m.dog_carrying) or not m.is_inside_tree():
		return Vector2.INF
	for toy in [m.ball, m.npc_ball, m.frisbee]:
		if is_instance_valid(toy) and toy.is_carried() and is_instance_valid(toy.thrower):
			var vp := m.get_viewport()
			var at: Vector2 = toy.thrower.global_position
			if Rect2(Vector2.ZERO, vp.get_visible_rect().size).has_point(vp.get_canvas_transform() * at):
				return Vector2.INF
			return at
	return Vector2.INF


# and the way to them: the chevrons that point at shade further off
static func draw_bring(m: Node2D, gb: ShapeBatch) -> void:
	var at := bring_to(m)
	if at.x < INF:
		GroundSigns.chevrons(gb, Vector2.ZERO, (at - m.dog.global_position).limit_length(SHADE_POINT), 34.0, 1.0, GroundSigns.HERE)


# Every shadow on the walk worth resting in, as [centre, squared half-axes],
# built once a walk (rebuilt if its trees, parasols or wrecks change count).
static func shade_spots(m: Node2D) -> Array:
	var key := Vector4i(int(m.deco_pole_count), m.trees.size(), m.parasols.size(), m.wrecked.size())
	if m.has_meta("shade_key") and m.get_meta("shade_key") == key:
		return m.get_meta("shade_spots")
	var light: Vector2 = Shade.light
	var out: Array = []
	for t: Vector2 in m.trees:
		out.append([t + light * TREE_SHADE_OFF, Vector2(TREE_SHADE_RX2, TREE_SHADE_RY2)])
	for u: Vector2 in m.parasols:
		out.append([u + light * PARASOL_SHADE_OFF, Vector2(PARASOL_SHADE_RX2, PARASOL_SHADE_RY2)])
	if m.has_method("pole_tree"):
		# the posts drawn as trees, as main's ground pass picks them
		for i in range(int(m.deco_pole_count)):
			if m.wrecked.has("pole_%d" % i):
				continue
			var kind: int = m.pole_tree(i)
			if not POLE_SHADE_SCALE.has(kind):
				continue
			var sc: float = POLE_SHADE_SCALE[kind]
			out.append([m.poles[i] + light * (TREE_SHADE_OFF * sc),
				Vector2(TREE_SHADE_RX2 * sc * sc, TREE_SHADE_RY2 * sc * sc)])
	m.set_meta("shade_key", key)
	m.set_meta("shade_spots", out)
	return out
