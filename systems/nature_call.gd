extends RefCounted

# Nature calls (main._bodily has the rules): what the player is shown of it.
# What she needs is a picture in the thought bubble over her head, as a mood's
# is (hud/mood_sign.gd), trembling as the time runs out; where to go is the
# arrows every "go here" uses (systems/ground_signs.gd), round the nearest
# good spot. They were round her own paws once she stood on one, which only
# ever pointed at the dog.

const GroundSigns := preload("res://systems/ground_signs.gd")
const Solids := preload("res://systems/solids.gd")

const REACH := 300.0           # px, how far off a good spot is pointed out
const WALL_STEP: float = preload("res://entities/leash.gd").WALL_STEP
const RING := 40.0             # px between the rings the search looks round
const LOOKS := 12              # directions a ring looks in
const PIT_IN := 6.0           # px inside a tree's good ground the arrows stand
const LOOK_EVERY := 0.4        # s between searches
const INSIDE := 14.0           # px she needs clear round the spot
const HURRY := 12.0            # s left when the bubble starts to tremble in earnest
const FRET := 0.17             # and how much it does before that


# How badly she needs to go: -1 not at all, else 0 to 1, one when it is now.
static func need(m: Node2D) -> float:
	if m == null or not bool(m.started) or bool(m.under_pressure()):
		return -1.0
	match int(m.poop_state):
		1:
			return clampf(1.0 - float(m.urge_timer) / HURRY, FRET, 1.0)
		3, 4:
			return 1.0
	return -1.0


# The nearest good spot she can stand on, or INF: kept while it still serves,
# so the arrows do not hop about as she walks.
static func spot(m: Node2D) -> Vector2:
	var at: Vector2 = m.dog.global_position
	if int(m.poop_state) != 1 or bool(m.tutorial_mode) or int(m.dog.poop_cue) != 1 \
			or not m.walk_has_good_spots():
		m.nature_spot = Vector2.INF
		return Vector2.INF
	if m.nature_spot.x < INF and at.distance_to(m.nature_spot) < REACH + RING:
		return m.nature_spot
	if float(m.elapsed) < float(m.nature_look_at):
		return Vector2.INF
	m.nature_look_at = float(m.elapsed) + LOOK_EVERY
	m.nature_spot = _find(m, at)
	return m.nature_spot


static func _find(m: Node2D, at: Vector2) -> Vector2:
	var best := Vector2.INF
	var best_d := REACH
	# a tree's pit is too small for the rings to find: her side of each trunk
	var trunks: Array = m.trees.duplicate()
	for i in range(int(m.deco_pole_count)):
		if m.pole_tree(i) != m.TREE_NONE:
			trunks.append(m.poles[i])
	for t: Vector2 in trunks:
		if absf(t.y - at.y) > REACH + float(m.POOP_TREE_R):
			continue
		var p := t + (at - t).normalized() * (float(m.POOP_TREE_R) - PIT_IN)
		if at.distance_to(p) < best_d and _good(m, p):
			best = p
			best_d = at.distance_to(p)
	# and grass or earth, ring by ring, no further off than that
	var r := RING
	while r < best_d:
		for k in range(LOOKS):
			# ahead first, then round to either side
			var turn := TAU / float(LOOKS) * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0)
			var p := at + Vector2.UP.rotated(turn) * r
			if _good(m, p):
				return p
		r += RING
	return best


static func _good(m: Node2D, p: Vector2) -> bool:
	if p.y < float(m.GATE_Y) + 40.0 or p.y > float(m.START_Y):
		return false
	# between the walls (the lawn beside the path is good ground, and hers), as
	# the leash knows them, or the path's own edges where it has none
	var e: Vector2 = m.walk_edges(p.y)
	var k := int((p.y - float(m.leash.wall_top)) / WALL_STEP)
	if k >= 0 and k < m.leash.wall_lo.size():
		e = Vector2(m.leash.wall_lo[k], m.leash.wall_hi[k])
	if p.x < e.x + INSIDE or p.x > e.y - INSIDE:
		return false
	return m.poop_spot_good(p) and not Solids.blocked(m, p, INSIDE)


# into gb, in a frame centred on her and not turned with her
static func draw_spot(m: Node2D, gb: ShapeBatch) -> void:
	var to := spot(m)
	if to.x < INF:
		GroundSigns.here(gb, to - m.dog.global_position, 20.0, AnimClock.msec() / 1000.0)
