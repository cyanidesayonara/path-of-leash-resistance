class_name BossDrac
extends RefCounted

# EL DRAC, El Mosaic's salamander boss: asleep on the fountain stair until
# she wakes him. He climbs off the plinth under a title card; your human will
# not walk past that dragon. Part one: tail whip and fountain jet. Part two:
# enrage, an S-curve slither through the hypostyle hall (mud chips, column
# bind, leash trip). No separate charge — the mammoth owns that.

const LevelBuild := preload("res://world/level_build.gd")
const Form := preload("res://entities/form.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")
const EventFeed := preload("res://hud/event_feed.gd")
const Kit := preload("res://hud/ui_kit.gd")
const Surfaces := preload("res://world/surfaces.gd")
const Ach := preload("res://systems/achievements.gd")

const PLINTH := LevelBuild.MOSAIC_SALAMANDER
# a short step down the stair off the fountain toward the pair
const LANDING := Vector2(640.0, -850.0)
const HOLD_Y := -780.0
const WAKE_Y := -860.0
const MAX_HP := 100.0
const FILM := "res://intro/film_drac.gd"
const FILM_WIN := "res://intro/film_drac_win.gd"
const LEG_OFFSETS: Array[Vector2] = [
	Vector2(-28.0, -36.0), Vector2(28.0, -36.0),
	Vector2(-28.0, 36.0), Vector2(28.0, 36.0),
]
const LEG_RADIUS := 16.0
const LEG_MEMORY := 1.5
const LEGS_TO_TIE := 3
const AWAKEN_TIME := 2.6
const CARD_TIME := 3.4
const CARD_FROM := 0.3
# part one: the tail whip (Mamut swipe, rear sector)
const TAIL_WARN := 0.8
const TAIL_STRIKE := 0.25
const TAIL_HALF := 0.9
const TAIL_REACH := 160.0
const TAIL_TRIGGER := 180.0
const TAIL_COOLDOWN := 2.4
const REAR_CONE := 1.15
const DODGE_DAMAGE := 12.0
# fountain jet (Mamut spray lane, along face_dir)
const JET_WARN := 0.8
const JET_TIME := 0.55
const JET_LEN := 360.0
const JET_W := 42.0
const JET_COOLDOWN := 2.8
const FRONT_CONE := 1.15
const PUDDLE_LIFE := 4.0
# part two: enrage, slither, column bind, leash trip
const ENRAGE_TIME := 1.7
const SLITHER_TIME := 2.2
const SLITHER_SPEED := 220.0
const SLITHER_COOLDOWN := 3.0
const SLITHER_WAVE := 5.5
const SLITHER_AMP := 70.0
const SLITHER_CATCH := 2.5      # how much faster than the S he moves to catch it up
# the hall's columns as he meets them: their drawn radius, and his body's half width
const COLUMN_R := 25.0
const BODY_HALF := 30.0
const SPINE: Array[float] = [56.0, 0.0, -56.0]   # head, middle, hips along face_dir
const CHIP_EVERY := 0.18
const CHIP_LIFE := 3.0
const CHIP_HALF := 18.0
const COLUMN_DAMAGE := 25.0
const TRIP_DAMAGE := 25.0
const STUN_TIME := 2.6
const CLOTHESLINE_END_PTS := 3
const HIT_BOX_R := 48.0
# last stand: retreat, wrap legs, belly slide, settling boop
const RETREAT_SPEED := 200.0
const TURN_RATE := 1.6
const BOOP_REACH := 80.0
const WOBBLE_TIME := 1.2
const SLIDE_TIME := 1.4
const LAST_JET_EVERY := 3.6
# The arena's fountain spouts (docs/BOSSES.md, the arenas): two stone masks in
# the stair walls and the serpent's head above his plinth, each with a
# pressure tile on the paving. A paw (or your human's shoe) on a tile clicks
# it; SPOUT_WARN later its spout fires a jet down a fixed lane across the
# landing where he fights. A jet that catches him in the fight pays damage and
# a daze; at his last stand it chokes his own jet. Her water never hurts her.
const SPOUT_WARN := 0.8
const SPOUT_FIRE := 0.6
const SPOUT_REST := 3.5
const SPOUT_W := 40.0
const SPOUT_HIT_R := 34.0
const SPOUT_DAMAGE := 14.0
const SPOUT_STUN := 2.2
const SPOUT_PAY := 6
const CHOKE_PAY := 4
const TILE_R := 26.0
# each spout: which wall (-1 west, 1 east, 0 the serpent above the plinth),
# the lane's y (wall spouts) and its tile, from the landing
const SPOUT_WALL: Array[int] = [-1, 1, 0]
const SPOUT_LANE_Y: Array[float] = [-870.0, -826.0, 0.0]
# (a wall spout's tile: x in from its wall, y from the landing)
const SPOUT_TILE_OFF: Array[Vector2] = [Vector2(78.0, 108.0), Vector2(78.0, 104.0), Vector2(150.0, -196.0)]
const SERPENT := Vector2(640.0, -1112.0)
const SPOUT_COLS: Array[Color] = [Color(0.12, 0.34, 0.74), Color(0.26, 0.64, 0.34), Color(0.94, 0.48, 0.14)]
# Loose trencadis (docs/BOSSES.md, the arenas): every hit knocks a few big
# glazed shards off him, and the slither sheds one now and then. Run onto
# one and she rides it, skating on for RIDE_TIME; his tail and his jet pass
# over a dog on a tile, and that counts as a dodge.
const LOOSE_PER_HIT := 2
const LOOSE_EVERY := 0.7
const LOOSE_MAX := 8
const LOOSE_LIFE := 9.0
const LOOSE_THROW := Vector2(70.0, 130.0)
const LOOSE_R := 22.0
const RIDE_FROM := 110.0
const RIDE_SPEED := 520.0
const RIDE_TIME := 0.6
# Serpentine benches flanking the stair terraces (docs/BOSSES.md, the arenas):
# chase El Drac along a curve and he panics onto the glazed seat (BENCH_WARN),
# then grinds to a stop in its tight end bend for damage, sparks, and a daze.
const BENCH_CHASE_R := 185.0
const BENCH_NEAR_R := 145.0
const BENCH_WARN := 0.8
const BENCH_RUN_TIME := 0.65
const BENCH_DAMAGE := 16.0
const BENCH_STUN := 2.4
const BENCH_COOLDOWN := 2.0
const BENCH_PAY := 6
const BENCH_HERD_SPEED := 90.0
# Each stair serpentine bench is an ordered spine of control points: both ends
# curl sharply inward from the terrace grotto walls into tight U-bends, clear
# of the three spout mouths/tiles and the salamander plinth.
const STAIR_BENCHES: Array = [
	[Vector2(422.0, -918.0), Vector2(368.0, -960.0), Vector2(392.0, -1025.0), Vector2(368.0, -1090.0), Vector2(422.0, -1132.0)],
	[Vector2(868.0, -905.0), Vector2(918.0, -952.0), Vector2(892.0, -1018.0), Vector2(918.0, -1084.0), Vector2(868.0, -1132.0)],
	[Vector2(424.0, -578.0), Vector2(374.0, -602.0), Vector2(356.0, -632.0), Vector2(374.0, -662.0), Vector2(424.0, -686.0)],
	[Vector2(856.0, -578.0), Vector2(906.0, -602.0), Vector2(924.0, -632.0), Vector2(906.0, -662.0), Vector2(856.0, -686.0)],
]
const STONE := Color(0.72, 0.64, 0.50)
const STONE_DARK := Color(0.50, 0.43, 0.33)

const DRAC_BLUE := Color(0.18, 0.58, 0.76)
const DRAC_CYAN := Color(0.24, 0.74, 0.82)
const DRAC_GREEN := Color(0.24, 0.70, 0.44)
const DRAC_YELLOW := Color(0.96, 0.84, 0.22)
const DRAC_ORANGE := Color(0.94, 0.52, 0.18)
const DRAC_WHITE := Color(0.94, 0.94, 0.90)
const EYE_AMBER := Color(1.0, 0.78, 0.22)
const EYE_RED := Color(0.96, 0.28, 0.20)
const SHADOW := Color(0.12, 0.10, 0.08, 0.28)
# the trencadis: glazed shards on white mortar, in the colours of the one
# on the Park Guell stair
const INK := Color(0.10, 0.08, 0.06)
const GROUT := Color(0.80, 0.78, 0.72)
const TILE_BLUE := Color(0.12, 0.34, 0.74)
const TILE_CYAN := Color(0.16, 0.62, 0.78)
const TILE_GREEN := Color(0.26, 0.64, 0.34)
const TILE_YELLOW := Color(0.98, 0.80, 0.20)
const TILE_ORANGE := Color(0.94, 0.48, 0.14)
const TILE_WHITE := Color(0.98, 0.97, 0.93)
const TILES: Array[Color] = [TILE_BLUE, TILE_YELLOW, TILE_CYAN, TILE_ORANGE, TILE_GREEN, TILE_WHITE]
# his spine: joints from nose to hips, then down the tail
const BODY_N := 13
const TAIL_N := 11
# asleep his tail lies curled this far round (radians over its length)
const CURL := 2.3

enum State {
	IDLE, AWAKEN, ENRAGE, PROWL, TAIL_WHIP, JET, SLITHER,
	BENCH_WARN, BENCH_RUN, STUNNED, RETREAT, STAND, WRAPPED, SLIDE, CONTENT,
}

var state: State = State.IDLE
var state_t := 0.0
var act_t := 0.0
var hp := MAX_HP
var max_hp := MAX_HP
var phase := 1
var main: Node2D = null
var pos := PLINTH
var face_dir := Vector2.DOWN
var leg_poles: Array[Vector2] = []
var leg_indices: Array[int] = []
var leg_soft_indices: Array[int] = []
var leg_furniture_indices: Array[int] = []
var leg_touch_t: Array[float] = [-INF, -INF, -INF, -INF]
var legs_tied := 0
var lean := 0.0
var card_t := -1.0
var card: Control = null
var film_shown := false
var win_film_shown := false
var enraged := false
var hold_noticed := false
var tail_cd := 1.0
var jet_cd := 1.0
var ls_jet_cd := LAST_JET_EVERY
var whip_dir := Vector2.UP
var whip_side := 1.0
var whip_struck := false
var jet_struck := false
var slither_cd := 1.0
var slither_from := Vector2.ZERO
var slither_dir := Vector2.RIGHT
var chip_t := 0.0
var fountain_t := -1.0
var flash := 0.0
# puddles / chips: [{ "rect": Rect2, "kind": int, "until": float }]
var surface_zones: Array[Dictionary] = []
# the spouts: mouth, lane direction and length, tile; and each one's state
# (0 resting, 1 gurgling after a click, 2 firing, 3 refilling) and clock
var spout_at: Array[Vector2] = []
var spout_dir: Array[Vector2] = []
var spout_len: Array[float] = []
var spout_tile: Array[Vector2] = []
var spout_phase: Array[int] = [0, 0, 0]
var spout_t: Array[float] = [0.0, 0.0, 0.0]
var spout_caught: Array[bool] = [false, false, false]
var spout_hits := 0
# loose shards: [{ "p": Vector2, "a": float, "col": int, "until": float }];
# the one she is riding travels with her
var loose: Array[Dictionary] = []
var loose_n := 0
var loose_t := 0.0
var loose_taught := false
var riding: Dictionary = {}
var rides := 0
var ride_dodges := 0
var bench_pts: Array[Vector2] = []
var bench_from := Vector2.ZERO
var bench_entry := Vector2.ZERO
var bench_bend := Vector2.ZERO
var bench_cd := 0.0
var bench_stops := 0
var bench_spark_t := 0.0


func setup(m: Node2D) -> void:
	main = m
	# its films are compiled with the walk, not in the frame they start
	for film: String in [FILM, FILM_WIN]:
		load(film)
	state = State.IDLE
	state_t = 0.0
	act_t = 0.0
	hp = MAX_HP
	max_hp = MAX_HP
	phase = 1
	pos = PLINTH
	face_dir = Vector2.DOWN
	enraged = false
	card_t = -1.0
	lean = 0.0
	film_shown = false
	win_film_shown = false
	hold_noticed = false
	tail_cd = 1.0
	jet_cd = 1.0
	ls_jet_cd = LAST_JET_EVERY
	slither_cd = 1.0
	chip_t = 0.0
	fountain_t = -1.0
	flash = 0.0
	whip_struck = false
	jet_struck = false
	legs_tied = 0
	leg_touch_t = [-INF, -INF, -INF, -INF]
	surface_zones.clear()
	leg_poles.clear()
	for off: Vector2 in LEG_OFFSETS:
		leg_poles.append(pos + off)
	spout_phase = [0, 0, 0]
	spout_t = [0.0, 0.0, 0.0]
	spout_caught = [false, false, false]
	spout_hits = 0
	loose.clear()
	loose_n = 0
	loose_t = 0.0
	loose_taught = false
	riding = {}
	rides = 0
	ride_dodges = 0
	bench_pts.clear()
	bench_from = Vector2.ZERO
	bench_entry = Vector2.ZERO
	bench_bend = Vector2.ZERO
	bench_cd = 0.0
	bench_stops = 0
	bench_spark_t = 0.0
	place_spouts(Vector2(LANDING.x - 410.0, LANDING.x + 410.0))


# The wall spouts sit in the stair's walls, so they follow the walk's edges
# (`edges` is walk_edges at the landing, x left and right).
func place_spouts(edges: Vector2) -> void:
	spout_at.clear()
	spout_dir.clear()
	spout_len.clear()
	spout_tile.clear()
	for k in range(SPOUT_WALL.size()):
		var w: int = SPOUT_WALL[k]
		var at := SERPENT
		var dir := Vector2.DOWN
		if w != 0:
			at = Vector2((edges.x - 2.0) if w < 0 else (edges.y + 2.0), SPOUT_LANE_Y[k])
			dir = Vector2.RIGHT if w < 0 else Vector2.LEFT
		var tile := LANDING + SPOUT_TILE_OFF[k]
		if w != 0:
			tile.x = at.x + dir.x * SPOUT_TILE_OFF[k].x
		spout_at.append(at)
		spout_dir.append(dir)
		# across the landing to a little short of the far wall; the serpent's
		# down past the landing's foot
		spout_len.append((edges.y - edges.x - 30.0) if w != 0 else (LANDING.y + 90.0 - SERPENT.y))
		spout_tile.append(tile)


# Called by LevelBuild after the rope radii are filled: the legs are rope
# points with furniture slip, kept out of the static bodies.
func register_legs(m: Node2D) -> void:
	leg_indices.clear()
	leg_soft_indices.clear()
	leg_furniture_indices.clear()
	leg_poles.clear()
	for k in range(LEG_OFFSETS.size()):
		var lp: Vector2 = _leg_at(k)
		leg_indices.append(m.poles.size())
		m.rope_roaming.append(m.poles.size())
		leg_soft_indices.append(m.rope_soft.size())
		m.poles.append(lp)
		m.rope_radii.append(LEG_RADIUS + 2.0)
		m.rope_soft.append(lp)
		leg_poles.append(lp)
	place_spouts(m.walk_edges(LANDING.y))


func is_leg_index(i: int) -> bool:
	return not leg_indices.is_empty() and i >= leg_indices[0] and i <= leg_indices[leg_indices.size() - 1]


# his legs turn with him: offsets are in his frame, face pointing down
func _leg_at(k: int) -> Vector2:
	var ang := face_dir.angle() - PI * 0.5
	return pos + LEG_OFFSETS[k].rotated(ang)


func update_leg_positions() -> void:
	if leg_poles.size() != 4:
		return
	var leash_furn: Array = main.leash.furniture_poles if main.leash != null else []
	if leg_furniture_indices.size() != leg_indices.size():
		leg_furniture_indices.clear()
		for k in range(leg_indices.size()):
			leg_furniture_indices.append(leash_furn.find(leg_poles[k]))
	for k in range(4):
		var target := _leg_at(k)
		leg_poles[k] = target
		if k < leg_indices.size():
			var idx: int = leg_indices[k]
			if idx >= 0 and idx < main.poles.size():
				main.poles[idx] = target
			var si: int = leg_soft_indices[k]
			if si >= 0 and si < main.rope_soft.size():
				main.rope_soft[si] = target
			var fi: int = leg_furniture_indices[k]
			if fi >= 0 and fi < leash_furn.size():
				leash_furn[fi] = target


func beaten() -> bool:
	return state == State.CONTENT


# his trunk as she and your human meet it: [distance ahead of his middle,
# radius]. He prowled down onto the landing where your human waits and stood
# on them for a minute (the boss bot, 2026-12-15). The thin tail stays a
# thing to step over.
const TRUNK := [[50.0, 28.0], [10.0, 30.0], [-25.0, 24.0]]
const HUMAN_CLEAR := 14.0      # they wait a step off him, not on his foot


# her and your human out of his trunk, after the leash solve (Mosaic.keep_out)
func keep_out() -> void:
	if main.auto_walk or not state in [State.PROWL, State.TAIL_WHIP, State.JET, State.SLITHER,
			State.STUNNED, State.ENRAGE, State.BENCH_WARN, State.RETREAT]:
		return
	for c: Array in TRUNK:
		var at: Vector2 = pos + face_dir * float(c[0])
		_shove_out_of(main.dog, at, float(c[1]))
		if not main.human.is_whirling():
			_shove_out_of(main.human, at, float(c[1]) + HUMAN_CLEAR)


func _shove_out_of(body: Node2D, centre: Vector2, radius: float) -> void:
	var d: Vector2 = body.global_position - centre
	var l := d.length()
	if l >= radius:
		return
	var n: Vector2 = d / l if l > 0.5 else Vector2.DOWN
	# straight out if that is clear, else the nearest clear way round him
	for k in range(9):
		var turn := float((k + 1) / 2) * 0.4 * (1.0 if k % 2 == 1 else -1.0)
		var to: Vector2 = centre + n.rotated(turn) * radius
		if _clear_for_shove(to):
			body.global_position = to
			return


func _clear_for_shove(to: Vector2) -> bool:
	for r: Rect2 in main.solid_rects:
		if r.grow(14.0).has_point(to):
			return false
	for p: Vector2 in main.poles:
		if to.distance_squared_to(p) < 26.0 * 26.0:
			return false
	var e: Vector2 = main.walk_edges(to.y)
	return to.x >= e.x + 8.0 and to.x <= e.y - 8.0


func in_fight() -> bool:
	return state != State.IDLE and not beaten()


func nose_tip() -> Vector2:
	return pos + face_dir * 70.0


# Between his attacks on the landing, until she has soaked him once: what
# the tiles are for.
func spout_hint() -> String:
	if state != State.PROWL or phase != 1 or spout_hits > 0 or hush_banner():
		return ""
	if main.dog.global_position.distance_to(pos) > 600.0:
		return ""
	return I18n.t("boss_drac_spout")


func status() -> String:
	var near: bool = main != null and main.dog.global_position.distance_to(pos) < 600.0
	match state:
		State.TAIL_WHIP:
			return I18n.t("boss_drac_tail") if near else ""
		State.JET:
			return I18n.t("boss_drac_jet") if near else ""
		State.SLITHER:
			return I18n.t("boss_drac_wind") if near else ""
		State.BENCH_WARN:
			return I18n.t("boss_drac_bench")
		State.BENCH_RUN:
			return I18n.t("boss_drac_grind")
		State.RETREAT:
			return I18n.t("boss_drac_retreat")
		State.STAND:
			if last_jet_warning():
				return I18n.t("boss_drac_jet")
			return I18n.t("boss_wrap_legs") % [legs_tied, LEGS_TO_TIE]
		State.WRAPPED:
			# his wobble is the fight's end coming, not a wall in your human's way
			return I18n.t("boss_gat_wrapped")
		State.SLIDE:
			return Prompts.fill(I18n.t("boss_drac_down"))
		State.ENRAGE:
			return I18n.t("boss_drac_furious") if near else ""
		State.STUNNED:
			return I18n.t("boss_drac_dizzy") if near else ""
	# between attacks the fight is still on: say what it asks, over the bladder
	if in_fight() and not hush_banner():
		var hint := spout_hint()
		return hint if hint != "" else I18n.t("boss_drac_block")
	return ""


func hush_banner() -> bool:
	return card_t >= 0.0 and card_t < CARD_FROM + CARD_TIME


func damage(amt: float) -> void:
	var was := hp
	flash = 0.4
	hp = maxf(0.0, hp - amt)
	if hp <= MAX_HP * 0.5 and phase == 1:
		phase = 2
		main.feed.say(I18n.t("w_el_drac_is_furious"), EventFeed.Tone.LOUD)
	if hp <= 0.0 and was > 0.0:
		main.feed.say(I18n.t("w_he_s_had_enough_after_him"), EventFeed.Tone.GOOD)
	if amt > 0.0:
		for i in range(LOOSE_PER_HIT):
			shed_loose()


func in_sector(p: Vector2, dir: Vector2, reach: float, half: float) -> bool:
	var d := p - pos
	if d.length() > reach or d.length() < 1.0:
		return d.length() < 1.0
	return absf(dir.angle_to(d)) <= half


func transition_to(s: State) -> void:
	if s == State.PROWL and hp <= 0.0:
		s = State.RETREAT
	elif s == State.PROWL and phase == 2 and not enraged:
		s = State.ENRAGE
	state = s
	state_t = 0.0
	act_t = 0.0
	match s:
		State.AWAKEN:
			Sfx.play("drac_click", 1.0, -6.0)
			card_t = 0.0
			_ensure_card()
		State.ENRAGE:
			enraged = true
			Sfx.play("stone", 1.05, -4.0)
			main.shake_t = maxf(float(main.shake_t), 0.7)
		State.TAIL_WHIP:
			state_t = TAIL_WARN
			whip_dir = -face_dir
			whip_side = -whip_side
			whip_struck = false
		State.JET:
			state_t = JET_WARN
			jet_struck = false
		State.SLITHER:
			slither_from = pos
			slither_dir = face_dir.normalized() if face_dir.length_squared() > 0.01 else Vector2.RIGHT
			chip_t = 0.0
			_shed_chip()
		State.BENCH_WARN:
			state_t = BENCH_WARN
			Sfx.play("drac_click", 1.35, -3.0)
			if main != null and main.feed != null:
				main.feed.say(I18n.t("boss_drac_bench"), EventFeed.Tone.GOOD)
		State.BENCH_RUN:
			state_t = BENCH_RUN_TIME
			Sfx.play("grit", 1.15, -2.0)
			Sfx.play("whoop", 1.15, -6.0)
		State.STUNNED:
			state_t = STUN_TIME
		State.RETREAT:
			pass
		State.STAND:
			pos = PLINTH
			face_dir = Vector2.DOWN
			update_leg_positions()
			legs_tied = 0
			leg_touch_t = [-INF, -INF, -INF, -INF]
			ls_jet_cd = LAST_JET_EVERY
			Sfx.play("stone", 1.15, -3.0)
			main.shake_t = maxf(float(main.shake_t), 0.6)
			main.feed.say(I18n.t("w_tie_up_his_legs"), EventFeed.Tone.LOUD)
		State.WRAPPED:
			state_t = WOBBLE_TIME
			Sfx.play("intro_taut", 0.8, -5.0)
			Sfx.play("strain", 0.9, -5.0)
			main.shake_t = maxf(float(main.shake_t), 0.8)
		State.SLIDE:
			state_t = SLIDE_TIME
			main.drac_slid = true
			Sfx.play("stone", 0.85, -3.0)
			Sfx.play("whoop", 1.0, -6.0)
			main.shake_t = 1.2
			main.feed.say(I18n.t("w_el_drac_slides"), EventFeed.Tone.LOUD)
		State.CONTENT:
			hold_noticed = false
			Sfx.play("star", 1.1)
			Sfx.play("whoop", 1.1, -4.0)
			main.drac_settled = true
			Ach.on_boss_settled(main, "boss_drac")
			main.combo.add("BOOP", 10)
			main.award_points(10, I18n.t("w_booped_10"))
			main.feed.say(I18n.t("w_el_mosaic_is_yours"), EventFeed.Tone.GOOD)
			main.human.say_line(I18n.t("w_good_dragon"))
			fountain_t = 0.0
			if not win_film_shown and FilmPlayer.should_play(main) and ResourceLoader.exists(FILM_WIN):
				win_film_shown = true
				FilmPlayer.play(main, load(FILM_WIN))


func _hold_human() -> void:
	# Nobody walks past that dragon. The autowalk bot cannot fight, so passes.
	var h = main.human
	var want: bool = in_fight() and not main.auto_walk \
		and not h.homeward and h.global_position.y < HOLD_Y + 300.0
	if want:
		h.tut_hold_y = HOLD_Y
		# in the last stand they wait on his line: off to one side they would
		# hold the leash short of going round him
		h.tut_hold_x = PLINTH.x if state in [State.RETREAT, State.STAND, State.WRAPPED] else INF
		if main.leash_target < main.LEASH_LENGTH:
			main.set_leash_target(main.LEASH_LENGTH)
		if not hold_noticed and h.global_position.y < HOLD_Y + 20.0:
			hold_noticed = true
			h.notice(I18n.t("w_not_past_that_dragon"), 1.8)
	elif h.tut_hold_y == HOLD_Y:
		h.tut_hold_y = -INF
		h.tut_hold_x = INF


func _tick_card(delta: float) -> void:
	if card_t >= 0.0:
		card_t += delta
		if card_t > CARD_TIME + CARD_FROM:
			card_t = -1.0
	if card != null and is_instance_valid(card):
		card.queue_redraw()


func _strike_tail() -> void:
	whip_struck = true
	Sfx.play("fling", 0.8, -3.0)
	Sfx.play("stone", 1.3, -8.0)
	var dog_p: Vector2 = main.dog.global_position
	var push := whip_dir.orthogonal() * whip_side
	if in_sector(dog_p, whip_dir, TAIL_REACH + 12.0, TAIL_HALF) and _riding_clear():
		_dodge(dog_p, true)
	elif in_sector(dog_p, whip_dir, TAIL_REACH + 12.0, TAIL_HALF):
		main.dog.knocked((push + whip_dir * 0.4).normalized(), "tail")
	elif dog_p.distance_to(pos) < TAIL_REACH + 130.0 and hp > 0.0:
		_dodge(dog_p)
	if in_sector(main.human.global_position, whip_dir, TAIL_REACH + 12.0, TAIL_HALF):
		main.human.bumped(push)


func _dodge(at: Vector2, slid := false) -> void:
	main.drac_dodges += 1
	main.combo.add("DODGE", 2)
	if slid:
		ride_dodges += 1
		main.award_points(2, I18n.t("w_slid_clear_2"))
	else:
		main.award_points(2, I18n.t("w_dodged_2"))
	damage(DODGE_DAMAGE)


# she is on a tile, and he has a dodge in him to give
func _riding_clear() -> bool:
	return main.dog.is_riding() and hp > 0.0


func _lane_hit(p: Vector2, dir: Vector2, half_w: float) -> bool:
	var end := pos + dir * JET_LEN
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, pos, end)) < half_w


func _jet_puddle_rect(dir: Vector2) -> Rect2:
	var end := pos + dir * JET_LEN
	var hw := JET_W * 0.5
	var min_v := Vector2(minf(pos.x, end.x), minf(pos.y, end.y)) - Vector2(hw, hw)
	var max_v := Vector2(maxf(pos.x, end.x), maxf(pos.y, end.y)) + Vector2(hw, hw)
	return Rect2(min_v, max_v - min_v)


func _strike_jet() -> void:
	jet_struck = true
	Sfx.play("splash", 1.1, -4.0)
	var dir := face_dir.normalized()
	var dog_p: Vector2 = main.dog.global_position
	if _lane_hit(dog_p, dir, JET_W * 0.5 + 10.0):
		if _riding_clear():
			_dodge(dog_p, true)
		else:
			main.dog.knocked(dir, "jet")
	if _lane_hit(main.human.global_position, dir, JET_W * 0.5 + 12.0):
		main.human.bumped(dir)
	surface_zones.append({
		"rect": _jet_puddle_rect(dir),
		"kind": Surfaces.S.WATER,
		"until": main.elapsed + PUDDLE_LIFE,
	})


func _expire_zones() -> void:
	var i := surface_zones.size() - 1
	while i >= 0:
		if float(surface_zones[i].get("until", 0.0)) <= main.elapsed:
			surface_zones.remove_at(i)
		i -= 1


func _shed_chip() -> void:
	var h := CHIP_HALF
	surface_zones.append({
		"rect": Rect2(pos - Vector2(h, h), Vector2(h * 2.0, h * 2.0)),
		"kind": Surfaces.S.MUD,
		"until": main.elapsed + CHIP_LIFE,
	})


func _rope_taut_across() -> bool:
	var l = main.leash
	if l == null or l.detached:
		return false
	var rest: float = maxf(float(l.rest_len), 1.0)
	if l.taut_amount(l.used_length() / rest) < 0.15:
		return false
	var hit_sq := HIT_BOX_R * HIT_BOX_R
	var n: int = l.pts.size()
	for i in range(CLOTHESLINE_END_PTS, n - 1 - CLOTHESLINE_END_PTS):
		var cp: Vector2 = Geometry2D.get_closest_point_to_segment(pos, l.pts[i], l.pts[i + 1])
		if pos.distance_squared_to(cp) <= hit_sq:
			return true
	return false


func check_trip() -> bool:
	return _rope_taut_across()


func check_column_bind() -> bool:
	if main.leash == null or main.leash.detached:
		return false
	if not _rope_taut_across():
		return false
	for y: float in LevelBuild.MOSAIC_HALL_ROWS:
		for x: float in LevelBuild.MOSAIC_HALL_COLS:
			if main.leash.touches(Vector2(x, y)):
				return true
	return false


func _hit(kind: String) -> void:
	flash = 0.5
	match kind:
		"column":
			main.drac_wound = true
			damage(COLUMN_DAMAGE)
			Sfx.play("intro_taut", 0.9, -4.0)
			Sfx.play("stone", 1.0, -2.0)
			main.feed.say(I18n.t("w_wound_round_a_column"), EventFeed.Tone.LOUD)
			main.combo.add("COLUMN", 8)
			main.award_points(8, I18n.t("w_wound_8"))
		"trip":
			main.drac_tripped = true
			damage(TRIP_DAMAGE)
			Sfx.play("intro_taut", 0.9, -4.0)
			Sfx.play("stone", 0.9, -1.0)
			main.feed.say(I18n.t("w_tripped"), EventFeed.Tone.LOUD)
			main.combo.add("TRIP", 8)
			main.award_points(8, I18n.t("w_tripped_8"))
	main.shake_t = maxf(float(main.shake_t), 1.0)
	transition_to(State.STUNNED)


# A big shard knocked off him, skittering out to land on the ground nearby;
# its direction and colour by a hash of the count, so a seeded walk replays.
func shed_loose() -> void:
	loose_n += 1
	var h := _hash(float(loose_n), 4.2)
	var a := h * TAU
	var p := pos + Vector2.from_angle(a) * lerpf(LOOSE_THROW.x, LOOSE_THROW.y, _hash(float(loose_n), 9.7))
	if main != null and main.has_method("walk_edges"):
		var e: Vector2 = main.walk_edges(p.y)
		p.x = clampf(p.x, e.x + 30.0, e.y - 30.0)
	loose.append({"p": p, "a": a * 1.7, "col": loose_n % TILES.size(), "until": main.elapsed + LOOSE_LIFE})
	while loose.size() > LOOSE_MAX:
		loose.remove_at(0)
	if not loose_taught and in_fight():
		loose_taught = true
		main.feed.say(I18n.t("w_loose_tiles_run_onto_one_to_slide"), EventFeed.Tone.PLAIN)


# A dog running onto a shard rides it; the shard goes with her and breaks up
# where she stops.
func _tick_loose() -> void:
	var dog = main.dog
	if not riding.is_empty():
		riding["p"] = dog.global_position
		if not dog.is_riding():
			riding = {}
	var i := loose.size() - 1
	while i >= 0:
		if float(loose[i]["until"]) <= main.elapsed:
			loose.remove_at(i)
		i -= 1
	if not riding.is_empty() or dog.is_riding() or dog.is_tumbling():
		return
	var v: Vector2 = dog.velocity
	if v.length() < RIDE_FROM:
		return
	for k in range(loose.size()):
		if (loose[k]["p"] as Vector2).distance_to(dog.global_position) < LOOSE_R:
			riding = loose[k]
			loose.remove_at(k)
			rides += 1
			dog.ride(v.normalized() * RIDE_SPEED, RIDE_TIME)
			Sfx.play("drac_click", 1.5, -4.0)
			Sfx.play("whoop", 1.3, -8.0)
			return


func spout_lane_hit(k: int, p: Vector2, half_w: float) -> bool:
	var end: Vector2 = spout_at[k] + spout_dir[k] * spout_len[k]
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, spout_at[k], end)) < half_w


func spout_warning(k: int) -> bool:
	return spout_phase[k] == 1


func _on_tile(k: int) -> bool:
	var tp: Vector2 = spout_tile[k]
	return main.dog.global_position.distance_to(tp) < TILE_R \
		or main.human.global_position.distance_to(tp) < TILE_R


# Spouts work while he is up and about; asleep or settled, the tiles are
# only paving.
func _tick_spouts(delta: float) -> void:
	var live := in_fight() and state != State.AWAKEN
	for k in range(spout_at.size()):
		match spout_phase[k]:
			0:
				if live and _on_tile(k):
					spout_phase[k] = 1
					spout_t[k] = SPOUT_WARN
					spout_caught[k] = false
					Sfx.play("drac_click", 0.8, -4.0)
					Sfx.play("squelch", 0.8, -6.0)
			1:
				spout_t[k] -= delta
				if spout_t[k] <= 0.0:
					spout_phase[k] = 2
					spout_t[k] = SPOUT_FIRE
					Sfx.play("drac_jet", 1.15, -3.0)
					var end: Vector2 = spout_at[k] + spout_dir[k] * spout_len[k]
					var hw := SPOUT_W * 0.5
					surface_zones.append({
						"rect": Rect2(Vector2(minf(spout_at[k].x, end.x), minf(spout_at[k].y, end.y)) - Vector2(hw, hw),
							(spout_at[k] - end).abs() + Vector2(hw, hw) * 2.0),
						"kind": Surfaces.S.WATER,
						"until": main.elapsed + PUDDLE_LIFE,
					})
			2:
				if not spout_caught[k] and spout_lane_hit(k, pos, SPOUT_W * 0.5 + SPOUT_HIT_R):
					spout_caught[k] = _soak(k)
				spout_t[k] -= delta
				if spout_t[k] <= 0.0:
					spout_phase[k] = 3
					spout_t[k] = SPOUT_REST
			3:
				spout_t[k] -= delta
				# refilled, and only once she has stepped off
				if spout_t[k] <= 0.0 and not _on_tile(k):
					spout_phase[k] = 0


# A jet from spout k catches him. In the fight it hurts and dazes him; at his
# last stand it chokes his own jet. Returns whether it counted.
func _soak(k: int) -> bool:
	match state:
		State.PROWL, State.TAIL_WHIP, State.JET, State.SLITHER, State.BENCH_WARN:
			spout_hits += 1
			damage(SPOUT_DAMAGE)
			Sfx.play("splash", 0.8, -2.0)
			Sfx.play("strain", 1.1, -6.0)
			main.feed.say(I18n.t("w_soaked_with_his_own_fountain"), EventFeed.Tone.LOUD)
			main.combo.add("SOAK", SPOUT_PAY)
			main.award_points(SPOUT_PAY, I18n.t("w_soaked") % SPOUT_PAY)
			main.shake_t = maxf(float(main.shake_t), 0.6)
			transition_to(State.STUNNED)
			state_t = SPOUT_STUN
			return true
		State.STAND:
			spout_hits += 1
			flash = 0.4
			ls_jet_cd = LAST_JET_EVERY + JET_WARN
			Sfx.play("splash", 0.9, -3.0)
			main.feed.say(I18n.t("w_choked_his_jet"), EventFeed.Tone.GOOD)
			main.award_points(CHOKE_PAY, I18n.t("w_choked") % CHOKE_PAY)
			return true
	return false


func _clamp_hall() -> void:
	if slither_from.y >= LevelBuild.MOSAIC_STAIR_Y1:
		var e: Vector2 = main.walk_edges(pos.y) if main != null and main.has_method("walk_edges") else Vector2(320.0, 960.0)
		pos.x = clampf(pos.x, e.x + 42.0, e.y - 42.0)
		pos.y = clampf(pos.y, LevelBuild.MOSAIC_STAIR_Y1 + 60.0, LevelBuild.MOSAIC_STAIR_Y0 - 40.0)
		return
	pos.x = clampf(pos.x, LevelBuild.MOSAIC_HALL_COLS[0], LevelBuild.MOSAIC_HALL_COLS[LevelBuild.MOSAIC_HALL_COLS.size() - 1])
	pos.y = clampf(pos.y, LevelBuild.MOSAIC_HALL_Y1 + 40.0, LevelBuild.MOSAIC_HALL_Y0 - 40.0)


# his body out of the hall's columns: he goes round them, never through
func _push_from_columns() -> void:
	if pos.y > LevelBuild.MOSAIC_HALL_Y0 + 80.0 or pos.y < LevelBuild.MOSAIC_HALL_Y1 - 80.0:
		return
	# his whole length, not just his middle: the head, the body and the
	# tail each shove him clear, a few passes so one push cannot undo another
	var f := face_dir.normalized() if face_dir.length_squared() > 0.01 else Vector2.DOWN
	for _pass in range(3):
		var moved := false
		for along: float in SPINE:
			var reach := COLUMN_R + (BODY_HALF if along == 0.0 else BODY_HALF * 0.75)
			var p := pos + f * along
			for y: float in LevelBuild.MOSAIC_HALL_ROWS:
				if absf(y - p.y) > reach:
					continue
				for x: float in LevelBuild.MOSAIC_HALL_COLS:
					var c := Vector2(x, y)
					var d := p - c
					if d.length_squared() >= reach * reach:
						continue
					if d.length() < 0.5:
						d = f.orthogonal()
					var push := d.normalized() * (reach - d.length())
					pos += push
					p += push
					moved = true
		if not moved:
			break


func _smooth_bench(raw: Array, sub: int = 4) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := raw.size()
	if n < 2:
		for q in raw:
			out.append(q as Vector2)
		return out
	for i in range(n - 1):
		var p0: Vector2 = raw[maxi(i - 1, 0)]
		var p1: Vector2 = raw[i]
		var p2: Vector2 = raw[i + 1]
		var p3: Vector2 = raw[mini(i + 2, n - 1)]
		for s in range(sub):
			var u := float(s) / float(sub)
			out.append(p1.cubic_interpolate(p2, p0, p3, u))
	out.append(raw[n - 1] as Vector2)
	return out


# Order a serpentine bench spine so index 0 is the entry closest to `at` and
# the far end (`bench_bend`) is farther from `dog_p`.
func _bench_run_for(at: Vector2, dog_p: Vector2) -> Dictionary:
	var best_dist := INF
	var best_pts: Array[Vector2] = []
	for raw in STAIR_BENCHES:
		var pts := _smooth_bench(raw as Array, 4)
		for i in range(pts.size() - 1):
			var cp := Geometry2D.get_closest_point_to_segment(at, pts[i], pts[i + 1])
			var d := at.distance_to(cp)
			if d < best_dist:
				best_dist = d
				best_pts = pts
	if main != null and main.lvl == "guell" and at.y < LevelBuild.MOSAIC_HALL_Y1:
		for by: float in [-2850.0, -3150.0, -3450.0]:
			var e0: Vector2 = main.walk_edges(by + 110.0)
			var e1: Vector2 = main.walk_edges(by)
			var e2: Vector2 = main.walk_edges(by - 110.0)
			for side_l: bool in [true, false]:
				var x0: float = e0.x + 36.0 if side_l else e0.y - 36.0
				var x1: float = e1.x + 28.0 if side_l else e1.y - 28.0
				var x2: float = e2.x + 36.0 if side_l else e2.y - 36.0
				var cand: Array[Vector2] = [Vector2(x0, by + 110.0), Vector2(x1, by), Vector2(x2, by - 110.0)]
				for i in range(cand.size() - 1):
					var cp := Geometry2D.get_closest_point_to_segment(at, cand[i], cand[i + 1])
					var d := at.distance_to(cp)
					if d < best_dist:
						best_dist = d
						best_pts = cand
	if best_pts.is_empty() or best_dist > BENCH_NEAR_R:
		return {}
	# Chase him away from the dog along the bench toward the far bend.
	if dog_p.distance_to(best_pts[0]) > dog_p.distance_to(best_pts[best_pts.size() - 1]):
		best_pts.reverse()
	return {"pts": best_pts, "dist": best_dist}


func _sample_bench(pts: Array[Vector2], u: float) -> Vector2:
	if pts.is_empty():
		return pos
	if pts.size() == 1 or u <= 0.0:
		return pts[0]
	if u >= 1.0:
		return pts[pts.size() - 1]
	var total := 0.0
	var lens: Array[float] = []
	for i in range(pts.size() - 1):
		var seg := pts[i].distance_to(pts[i + 1])
		lens.append(seg)
		total += seg
	if total < 0.01:
		return pts[pts.size() - 1]
	var want := u * total
	var acc := 0.0
	for i in range(lens.size()):
		if acc + lens[i] >= want or i == lens.size() - 1:
			var f := clampf((want - acc) / maxf(lens[i], 0.001), 0.0, 1.0)
			return pts[i].lerp(pts[i + 1], f)
		acc += lens[i]
	return pts[pts.size() - 1]


func check_bench_chase() -> bool:
	if main == null or (state != State.PROWL and state != State.SLITHER):
		return false
	if bench_cd > 0.0 or hp <= 0.0:
		return false
	var dog_p: Vector2 = main.dog.global_position
	var dog_v: Vector2 = main.dog.velocity
	var dist := dog_p.distance_to(pos)
	if dist > BENCH_CHASE_R:
		return false
	var chasing := dog_v.length() > 60.0 and dog_v.normalized().dot((pos - dog_p).normalized()) > 0.25
	if not chasing and dist > 95.0:
		return false
	var run := _bench_run_for(pos, dog_p)
	if run.is_empty():
		return false
	bench_pts = run["pts"]
	bench_from = pos
	bench_entry = bench_pts[0]
	bench_bend = bench_pts[bench_pts.size() - 1]
	transition_to(State.BENCH_WARN)
	return true


func _grind_stop_at_bend() -> void:
	pos = bench_bend
	if bench_pts.size() >= 2:
		face_dir = (bench_bend - bench_pts[bench_pts.size() - 2]).normalized()
	update_leg_positions()
	bench_stops += 1
	bench_spark_t = 0.6
	bench_cd = BENCH_COOLDOWN
	flash = 0.5
	damage(BENCH_DAMAGE)
	Sfx.play("stone", 1.05, -1.0)
	Sfx.play("head_bump", 1.15, -3.0)
	main.combo.add("BENCH", BENCH_PAY)
	main.award_points(BENCH_PAY, I18n.t("w_ground_to_a_stop") % BENCH_PAY)
	main.feed.say(I18n.t("w_ground_to_a_stop_in_the_bend"), EventFeed.Tone.LOUD)
	main.shake_t = maxf(float(main.shake_t), 0.85)
	transition_to(State.STUNNED)
	state_t = BENCH_STUN


func _skitter_from_dog(dog_p: Vector2, delta: float) -> void:
	var away := pos - dog_p
	if away.length_squared() < 1.0:
		away = Vector2.RIGHT
	away = away.normalized()
	pos += away * BENCH_HERD_SPEED * delta
	var e: Vector2 = main.walk_edges(pos.y) if main != null and main.has_method("walk_edges") else Vector2(320.0, 960.0)
	pos.x = clampf(pos.x, e.x + 42.0, e.y - 42.0)
	pos.y = clampf(pos.y, LevelBuild.MOSAIC_STAIR_Y1 + 70.0, LevelBuild.MOSAIC_STAIR_Y0 - 40.0)
	# Keep clear of the salamander island center so herding flows round it.
	var isl := Rect2(LevelBuild.MOSAIC_SALAMANDER - LevelBuild.MOSAIC_SALAMANDER_SIZE * 0.5 - Vector2(28.0, 28.0),
		LevelBuild.MOSAIC_SALAMANDER_SIZE + Vector2(56.0, 56.0))
	if isl.has_point(pos):
		var c := isl.get_center()
		var out := pos - c
		if absf(out.x) >= absf(out.y) * 0.6:
			pos.x = isl.position.x if out.x < 0.0 else isl.end.x
		else:
			pos.y = isl.position.y if out.y < 0.0 else isl.end.y
	face_dir = away
	update_leg_positions()


func update_leg_tangle() -> void:
	var now: float = main.elapsed
	legs_tied = 0
	for k in range(leg_poles.size()):
		if main.leash != null and main.leash.touches(leg_poles[k]):
			leg_touch_t[k] = now
		if now - leg_touch_t[k] <= LEG_MEMORY:
			legs_tied += 1
	if legs_tied >= LEGS_TO_TIE:
		transition_to(State.WRAPPED)


func _turn_to(p: Vector2, delta: float) -> void:
	var want := p - pos
	if want.length() < 1.0:
		return
	var a := face_dir.angle()
	var b := want.angle()
	var d := wrapf(b - a, -PI, PI)
	face_dir = Vector2.from_angle(a + clampf(d, -TURN_RATE * delta, TURN_RATE * delta))


func _tick_last_stand(delta: float, dog_p: Vector2) -> void:
	_turn_to(dog_p, delta)
	update_leg_positions()
	if act_t < 0.2:
		return
	ls_jet_cd -= delta
	# defensive jet from the steps, same telegraph as the fight's jet
	if ls_jet_cd <= JET_WARN and ls_jet_cd + delta > JET_WARN:
		if dog_p.distance_to(pos) < JET_LEN + 80.0:
			jet_struck = false
		else:
			ls_jet_cd = LAST_JET_EVERY
	if ls_jet_cd <= 0.0:
		_strike_jet()
		ls_jet_cd = LAST_JET_EVERY


func last_jet_warning() -> bool:
	return state == State.STAND and ls_jet_cd <= JET_WARN and ls_jet_cd > 0.0


func tick_state(delta: float) -> void:
	if main == null or main.frozen:
		return
	_tick_card(delta)
	_hold_human()
	_expire_zones()
	flash = maxf(0.0, flash - delta * 3.0)
	bench_cd = maxf(0.0, bench_cd - delta)
	bench_spark_t = maxf(0.0, bench_spark_t - delta)
	if fountain_t >= 0.0:
		fountain_t += delta
	var dog_p: Vector2 = main.dog.global_position
	act_t += delta
	_tick_spouts(delta)
	_tick_loose()
	match state:
		State.IDLE:
			# your human still short of him: a pair already past (a shot taken
			# further up the walk) leaves him asleep
			# whichever of them gets that far first: a dog held up behind while
			# your human walked on let them both by, and the walk had no boss
			if minf(dog_p.y, main.human.global_position.y) <= WAKE_Y \
					and main.human.global_position.y > HOLD_Y - 120.0 \
					and not bool(main.get("film_playing")):
				if not film_shown and FilmPlayer.should_play(main) and ResourceLoader.exists(FILM):
					film_shown = true
					FilmPlayer.play(main, load(FILM))
				else:
					transition_to(State.AWAKEN)
		State.AWAKEN:
			state_t += delta
			var k := clampf(state_t / AWAKEN_TIME, 0.0, 1.0)
			pos = PLINTH.lerp(LANDING, k)
			face_dir = Vector2.DOWN
			update_leg_positions()
			if state_t >= AWAKEN_TIME:
				pos = LANDING
				update_leg_positions()
				transition_to(State.PROWL)
		State.ENRAGE:
			state_t += delta
			if state_t >= ENRAGE_TIME:
				transition_to(State.PROWL)
		State.PROWL:
			# a hit that crossed half or emptied him lands between attacks too
			if hp <= 0.0 or (phase == 2 and not enraged):
				transition_to(State.PROWL)
				return
			tail_cd -= delta
			jet_cd -= delta
			slither_cd -= delta
			# no attack while his title card is up: the banner under it is hushed
			if hush_banner():
				return
			var d := dog_p.distance_to(pos)
			var behind := absf((-face_dir).angle_to(dog_p - pos)) < REAR_CONE
			var front := absf(face_dir.angle_to(dog_p - pos)) < FRONT_CONE
			var dog_v: Vector2 = main.dog.velocity
			var chasing := dog_v.length() > 60.0 and dog_v.normalized().dot((pos - dog_p).normalized()) > 0.25
			if check_bench_chase():
				return
			elif phase == 2 and slither_cd <= 0.0:
				slither_cd = SLITHER_COOLDOWN
				transition_to(State.SLITHER)
			elif d < TAIL_TRIGGER and behind and tail_cd <= 0.0:
				tail_cd = TAIL_COOLDOWN
				transition_to(State.TAIL_WHIP)
			elif d < JET_LEN and front and jet_cd <= 0.0:
				jet_cd = JET_COOLDOWN
				transition_to(State.JET)
			elif chasing and d < 170.0:
				_skitter_from_dog(dog_p, delta)
		State.TAIL_WHIP:
			state_t -= delta
			if state_t <= 0.0:
				if not whip_struck:
					_strike_tail()
				var k := clampf(-state_t / TAIL_STRIKE, 0.0, 1.0)
				if k >= 1.0:
					transition_to(State.PROWL)
		State.JET:
			state_t -= delta
			if state_t <= 0.0:
				if not jet_struck:
					_strike_jet()
				var k := clampf(-state_t / JET_TIME, 0.0, 1.0)
				if k >= 1.0:
					transition_to(State.PROWL)
		State.SLITHER:
			state_t += delta
			var side := slither_dir.orthogonal()
			# the S is where he means to go; the hall's columns are in the way,
			# so he squeezes round them and catches the S up past each one
			var was := pos
			pos = slither_from + slither_dir * (state_t * SLITHER_SPEED) \
				+ side * sin(state_t * SLITHER_WAVE) * SLITHER_AMP
			_clamp_hall()
			pos = was.move_toward(pos, SLITHER_SPEED * SLITHER_CATCH * delta)
			_push_from_columns()
			face_dir = slither_dir
			update_leg_positions()
			chip_t += delta
			if chip_t >= CHIP_EVERY:
				chip_t = 0.0
				_shed_chip()
			loose_t += delta
			if loose_t >= LOOSE_EVERY:
				loose_t = 0.0
				shed_loose()
			if check_column_bind():
				_hit("column")
				return
			if check_trip():
				_hit("trip")
				return
			if check_bench_chase():
				return
			if state_t >= SLITHER_TIME:
				transition_to(State.PROWL)
		State.BENCH_WARN:
			state_t -= delta
			pos = pos.lerp(bench_entry, clampf(delta * 9.0, 0.0, 1.0))
			if bench_pts.size() >= 2:
				_turn_to(bench_pts[1], delta * 6.0)
			update_leg_positions()
			if state_t <= 0.0:
				transition_to(State.BENCH_RUN)
		State.BENCH_RUN:
			state_t -= delta
			var k := clampf(1.0 - state_t / BENCH_RUN_TIME, 0.0, 1.0)
			var next_p := _sample_bench(bench_pts, pow(k, 0.85))
			var seg := next_p - pos
			if seg.length_squared() > 0.25:
				face_dir = seg.normalized()
			pos = next_p
			update_leg_positions()
			loose_t += delta
			if loose_t >= LOOSE_EVERY * 0.6:
				loose_t = 0.0
				shed_loose()
			if state_t <= 0.0:
				_grind_stop_at_bend()
		State.STUNNED:
			# empty HP: leave the daze for the retreat remap through PROWL
			if hp <= 0.0:
				transition_to(State.PROWL)
				return
			state_t -= delta
			if state_t <= 0.0:
				transition_to(State.PROWL)
		State.RETREAT:
			pos = pos.move_toward(PLINTH, RETREAT_SPEED * delta)
			_turn_to(PLINTH + (PLINTH - pos), delta)
			update_leg_positions()
			if pos.distance_to(PLINTH) < 1.0:
				transition_to(State.STAND)
		State.STAND:
			_tick_last_stand(delta, dog_p)
			update_leg_tangle()
		State.WRAPPED:
			state_t -= delta
			if state_t <= 0.0:
				transition_to(State.SLIDE)
		State.SLIDE:
			# belly down the stair toward the landing, then wait for a nose boop
			if state_t > 0.0:
				state_t = maxf(0.0, state_t - delta)
				var k := 1.0 - clampf(state_t / SLIDE_TIME, 0.0, 1.0)
				pos.x = PLINTH.x
				pos.y = lerpf(PLINTH.y, LANDING.y, k)
				face_dir = Vector2.DOWN
				update_leg_positions()
		State.CONTENT:
			pass
		_:
			pass


func on_bark_action(bark_pos: Vector2) -> bool:
	var dog_p: Vector2 = main.dog.global_position
	var tip := nose_tip()
	var near := bark_pos.distance_to(tip) < BOOP_REACH or dog_p.distance_to(tip) < BOOP_REACH \
		or dog_p.distance_to(pos + face_dir * 60.0) < BOOP_REACH
	if state == State.SLIDE and near:
		Sfx.bark(1.25)
		main.drac_booped = true
		transition_to(State.CONTENT)
		return true
	return false


func surface_at(p: Vector2) -> int:
	for z: Dictionary in surface_zones:
		if float(z.get("until", 0.0)) > main.elapsed and (z["rect"] as Rect2).has_point(p):
			return int(z["kind"])
	return -1  # -1 = no override


func awake_for_draw() -> bool:
	# beaten: hand the static salamander draw back to mosaic
	return state != State.IDLE and state != State.CONTENT


func _ensure_card() -> void:
	if card != null or main.hud == null:
		return
	card = Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.add_child(card)
	if main.dim != null:
		main.hud.move_child(card, main.dim.get_index())
	card.draw.connect(_draw_card)


func _draw_card() -> void:
	if card_t < CARD_FROM:
		return
	var vs: Vector2 = card.size
	var k := card_t - CARD_FROM
	var slide := 0.0
	if k < 0.35:
		slide = -(1.0 - ease(k / 0.35, 0.4)) * vs.x
	elif k > CARD_TIME - 0.35:
		slide = ease((k - CARD_TIME + 0.35) / 0.35, 2.5) * vs.x
	var u := clampf(vs.y / 720.0, 0.5, 1.0)
	var cy := 64.0 * u
	var band := Rect2(Vector2(slide, cy - 58.0 * u), Vector2(vs.x, 116.0 * u))
	card.draw_rect(band, Color(0.06, 0.06, 0.06, 0.82))
	var accent := Color(0.18, 0.62, 0.70)
	card.draw_rect(Rect2(band.position, Vector2(vs.x, 5.0 * u)), accent)
	card.draw_rect(Rect2(band.position + Vector2(0.0, band.size.y - 5.0 * u), Vector2(vs.x, 5.0 * u)), accent)
	Kit.heading(card, Vector2(slide, cy - 34.0 * u), "EL MOSAIC", int(18.0 * u), Color(0.80, 0.78, 0.72),
		HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	Kit.heading(card, Vector2(slide, cy + 18.0 * u), "EL DRAC", int(52.0 * u), accent,
		HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	var gloss := I18n.t("w_the_salamander_and_he_is_awake")
	var gs := int(20.0 * u)
	var gw: float = Kit.text_w(Kit.body(), gloss, gs)
	card.draw_string(Kit.body(), Vector2(slide + (vs.x - gw) * 0.5, cy + 46.0 * u), gloss,
		HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color(0.92, 0.88, 0.80))


func draw_ground(b: ShapeBatch, vt: float, vb: float) -> void:
	for z in surface_zones:
		var r: Rect2 = z["rect"]
		if r.end.y < vt - 40.0 or r.position.y > vb + 40.0:
			continue
		var kind: int = z["kind"]
		var remaining: float = float(z["until"]) - main.elapsed
		if kind == Surfaces.S.WATER:
			# the jet's puddle: the wet it is, a paler sheet on it, a glint
			var a := clampf(remaining / 0.5, 0.0, 1.0)
			var rad := minf(r.size.x, r.size.y) * 0.5
			b.polygon(_rounded(r, rad), Color(0.24, 0.50, 0.70, 0.40 * a))
			b.polygon(_rounded(r.grow(-5.0), rad - 5.0), Color(0.46, 0.72, 0.88, 0.30 * a))
			var c := r.get_center()
			var along := Vector2(1.0, 0.0) if r.size.x > r.size.y else Vector2(0.0, 1.0)
			var half := maxf(r.size.x, r.size.y) * 0.5
			for k in range(3):
				var gp := c + along * (float(k) - 1.0) * half * 0.55 - Shade.light * rad * 0.3
				b.line(gp - along * 12.0, gp + along * 12.0, Color(0.92, 0.98, 1.0, 0.55 * a), 2.0)
		elif kind == Surfaces.S.MUD:
			# what he sheds in the slither: grit and chips of his own tile
			var a := clampf(remaining / 0.4, 0.0, 1.0)
			b.polygon(_rounded(r, 12.0), Color(0.86, 0.80, 0.66, 0.42 * a))
			for k in range(7):
				var h := _hash(r.position.x + float(k) * 3.1, r.position.y)
				var cp := r.position + Vector2(4.0 + fmod(float(k) * 17.0 + h * 9.0, r.size.x - 8.0), 4.0 + fmod(float(k) * 23.0 + h * 13.0, r.size.y - 8.0))
				var d := Vector2.from_angle(h * TAU) * 3.6
				var e := d.orthogonal() * (0.6 + h * 0.5)
				var col: Color = TILES[k % TILES.size()]
				b.quad(cp - d, cp + e, cp + d, cp - e, Color(col.r, col.g, col.b, a))


	var t: float = AnimClock.msec() / 1000.0
	for lt: Dictionary in loose:
		var lp: Vector2 = lt["p"]
		if lp.y < vt - 40.0 or lp.y > vb + 40.0:
			continue
		var left: float = float(lt["until"]) - float(main.elapsed)
		_draw_loose(b, lp, float(lt["a"]), int(lt["col"]), clampf(left / 1.2, 0.0, 1.0), t, false)
	if not riding.is_empty():
		var rv: Vector2 = main.dog.velocity
		_draw_loose(b, riding["p"], rv.angle() if rv.length() > 1.0 else float(riding["a"]), int(riding["col"]), 1.0, t, true)


# One loose shard: a big glazed piece of him, odd-shaped, ink round it and a
# glint that comes and goes so it reads as loose on the paving. Ridden, it
# throws grit off its back edge.
func _draw_loose(b: ShapeBatch, p: Vector2, a: float, ci: int, alpha: float, t: float, ridden: bool) -> void:
	var col: Color = TILES[ci]
	var d := Vector2.from_angle(a)
	var n := d.orthogonal()
	# five jagged corners, no two alike: a broken piece, not a slab
	var pts := PackedVector2Array()
	for k in range(5):
		var ang := a + float(k) * TAU / 5.0 + (_hash(a, float(k)) - 0.5) * 0.7
		pts.append(p + Vector2.from_angle(ang) * (10.0 + _hash(a + 1.0, float(k)) * 9.0))
	var sh := PackedVector2Array()
	var ink := PackedVector2Array()
	for q: Vector2 in pts:
		sh.append(q + Shade.light * (3.0 if not ridden else 5.0))
		ink.append(p + (q - p) * 1.16)
	b.polygon(sh, Color(SHADOW.r, SHADOW.g, SHADOW.b, SHADOW.a * alpha))
	b.polygon(ink, Color(INK.r, INK.g, INK.b, alpha))
	b.polygon(pts, Color(col.r, col.g, col.b, alpha))
	# the mortar still stuck to one broken edge, and a crack across the glaze
	b.line(pts[2], pts[3], Color(GROUT.r, GROUT.g, GROUT.b, alpha), 2.4)
	b.line(p.lerp(pts[0], 0.7), p.lerp(pts[3], 0.5), Color(col.darkened(0.4).r, col.darkened(0.4).g, col.darkened(0.4).b, alpha), 1.2)
	var tw := pow(maxf(0.0, sin(t * 3.0 + a * 5.0)), 8.0)
	b.line(p - d * 9.0 - n * 5.0 - Shade.light * 2.0, p + d * 5.0 - n * 6.0 - Shade.light * 2.0,
		Color(1.0, 1.0, 1.0, (0.35 + 0.55 * tw) * alpha), 2.0)
	if ridden:
		for k in range(5):
			var u := fposmod(t * 6.0 + float(k) * 0.2, 1.0)
			b.circle(p - d * (20.0 + u * 34.0) + n * sin(float(k) * 2.4) * 10.0, 2.6 * (1.0 - u) + 0.8,
				Color(0.92, 0.88, 0.76, 0.8 * (1.0 - u)))


func draw_warnings(b: ShapeBatch, t: float) -> void:
	var pulse := sin(t * 16.0) * 0.5 + 0.5
	if state == State.TAIL_WHIP and not whip_struck:
		# the sector his tail will sweep, filling as the warning runs out
		var fill := 1.0 - clampf(state_t / TAIL_WARN, 0.0, 1.0)
		var a0 := whip_dir.angle() - TAIL_HALF
		var pts := PackedVector2Array([pos])
		var inner := PackedVector2Array([pos])
		for i in range(13):
			var d := Vector2.from_angle(a0 + TAIL_HALF * 2.0 * float(i) / 12.0)
			pts.append(pos + d * TAIL_REACH)
			inner.append(pos + d * TAIL_REACH * maxf(fill, 0.05))
		b.polygon(pts, Color(1.0, 0.36, 0.20, 0.10 + 0.08 * pulse))
		b.polygon(inner, Color(1.0, 0.36, 0.20, 0.20))
		for i in range(12):
			b.line(pts[i + 1], pts[i + 2], Color(1.0, 0.45, 0.28, 0.8), 3.0)
		b.line(pos, pts[1], Color(1.0, 0.45, 0.28, 0.6), 2.0)
		b.line(pos, pts[13], Color(1.0, 0.45, 0.28, 0.6), 2.0)
	elif (state == State.JET and not jet_struck) or last_jet_warning():
		var from := pos + face_dir * 30.0
		var to := from + face_dir * JET_LEN
		var side := face_dir.orthogonal() * JET_W * 0.5
		var k := 1.0 - clampf(state_t / JET_WARN, 0.0, 1.0) if state == State.JET else \
			1.0 - clampf(ls_jet_cd / JET_WARN, 0.0, 1.0)
		b.line(from, to, Color(0.35, 0.75, 1.0, 0.16 + 0.10 * pulse), JET_W)
		b.line(from, from.lerp(to, clampf(k, 0.0, 1.0)), Color(0.50, 0.85, 1.0, 0.35), JET_W * 0.5)
		b.line(from + side, to + side, Color(0.62, 0.90, 1.0, 0.65), 2.0)
		b.line(from - side, to - side, Color(0.62, 0.90, 1.0, 0.65), 2.0)
		var d := 40.0 + fmod(t * 260.0, 60.0)
		while d < JET_LEN - 10.0:
			var cp := from + face_dir * d
			var cc := Color(0.90, 0.98, 1.0, 0.7 * (1.0 - d / JET_LEN))
			b.line(cp - side * 0.6 - face_dir * 9.0, cp, cc, 2.5)
			b.line(cp + side * 0.6 - face_dir * 9.0, cp, cc, 2.5)
			d += 60.0
	elif state == State.BENCH_WARN and bench_pts.size() >= 2:
		var fill := 1.0 - clampf(state_t / BENCH_WARN, 0.0, 1.0)
		for i in range(bench_pts.size() - 1):
			b.capsule(bench_pts[i], bench_pts[i + 1], 11.0, Color(1.0, 0.72, 0.16, 0.22 + 0.14 * pulse))
			b.capsule(bench_pts[i], bench_pts[i + 1], 2.0, Color(1.0, 0.86, 0.34, 0.75))
		for k in range(1, 5):
			var u := fmod(float(k) * 0.22 + t * 1.4, 0.92)
			var p := _sample_bench(bench_pts, u)
			var fw := (_sample_bench(bench_pts, minf(1.0, u + 0.05)) - p).normalized()
			var sd := fw.orthogonal()
			b.line(p - fw * 8.0 - sd * 7.0, p, Color(1.0, 0.96, 0.62, 0.85), 2.5)
			b.line(p - fw * 8.0 + sd * 7.0, p, Color(1.0, 0.96, 0.62, 0.85), 2.5)
		_ring(b, bench_bend, 28.0 * maxf(0.25, fill), Color(1.0, 0.84, 0.24, 0.85), 3.0)
		_ring(b, bench_bend, 32.0 + pulse * 4.0, Color(1.0, 0.56, 0.16, 0.75), 2.5)
	elif state == State.BENCH_RUN and bench_pts.size() >= 2:
		var prog := clampf(1.0 - state_t / BENCH_RUN_TIME, 0.0, 1.0)
		var prev := bench_pts[0]
		for k in range(1, 7):
			var cur := _sample_bench(bench_pts, prog * float(k) / 6.0)
			b.line(prev, cur, Color(1.0, 0.84, 0.36, 0.45 * float(k) / 6.0), 10.0)
			prev = cur


func _draw_stair_benches(b: ShapeBatch, vt: float, vb: float) -> void:
	for b_idx in range(STAIR_BENCHES.size()):
		var pts := _smooth_bench(STAIR_BENCHES[b_idx] as Array, 4)
		var y0 := float(pts[0].y)
		var y1 := float(pts[pts.size() - 1].y)
		if maxf(y0, y1) < vt - 40.0 or minf(y0, y1) > vb + 40.0:
			continue
		var wall_side := -1.0 if pts[pts.size() / 2].x < 640.0 else 1.0
		var n := pts.size()
		var norms: Array[Vector2] = []
		for i in range(n):
			var d := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var nrm := d.orthogonal()
			if nrm.x * wall_side < 0.0:
				nrm = -nrm
			norms.append(nrm)
		for i in range(n - 1):
			b.capsule(pts[i] + Shade.light * 6.0, pts[i + 1] + Shade.light * 6.0, 11.5, SHADOW)
		for i in range(n - 1):
			b.capsule(pts[i], pts[i + 1], 10.5, INK)
		for i in range(n - 1):
			b.capsule(pts[i], pts[i + 1], 8.6, GROUT)
		for i in range(n - 1):
			var n0: Vector2 = norms[i]
			var n1: Vector2 = norms[i + 1]
			var q0 := pts[i] - n0 * 7.2
			var q1 := pts[i + 1] - n1 * 7.2
			var q2 := pts[i + 1] + n1 * 2.4
			var q3 := pts[i] + n0 * 2.4
			var tc: Color = TILES[(b_idx * 5 + i) % TILES.size()]
			b.quad(q0, q1, q2, q3, tc)
			# crisp ink seam every third shard so it reads as glazed trencadis courses
			if i % 2 == 0:
				b.line(q0.lerp(q1, 0.5), q3.lerp(q2, 0.5), GROUT, 1.4)
		for i in range(n - 1):
			b.capsule(pts[i] + norms[i] * 5.2, pts[i + 1] + norms[i + 1] * 5.2, 3.0, TILE_WHITE)
		for ep: Vector2 in [pts[0], pts[n - 1]]:
			b.circle(ep + Shade.light * 4.0, 13.0, SHADOW)
			b.circle(ep, 13.0, INK)
			b.circle(ep, 11.0, GROUT)
			b.circle(ep, 6.8, TILE_YELLOW)
			b.circle(ep - Shade.light * 1.5, 3.2, TILE_WHITE)


# The spouts and their tiles, under him: each tile a square of trencadis in
# its spout's colour round a round pressure plate, lit while its spout fills;
# each spout a stone mask in the wall, or the serpent's head over his plinth;
# a filling spout gurgles at the mouth and marks its lane, filling as the
# warning runs out, the way his own jet does.
func draw_spouts(b: ShapeBatch, t: float, vt: float, vb: float) -> void:
	_draw_stair_benches(b, vt, vb)
	var pulse := sin(t * 16.0) * 0.5 + 0.5
	var live := in_fight() and state != State.AWAKEN
	for k in range(spout_at.size()):
		var col: Color = SPOUT_COLS[k]
		var tp: Vector2 = spout_tile[k]
		var ph: int = spout_phase[k]
		if tp.y > vt - 60.0 and tp.y < vb + 60.0:
			if ph == 1:
				b.glow(tp, TILE_R * 2.4, Color(col.r, col.g, col.b, 0.35 + 0.25 * pulse), 0.3)
			elif live and ph == 0:
				# ready: a slow breath of its colour, so the tiles read as live
				b.glow(tp, TILE_R * 1.9, Color(col.r, col.g, col.b, 0.10 + 0.08 * sin(t * 3.0 + float(k) * 2.1)), 0.2)
			var h := TILE_R
			b.rect(Rect2(tp - Vector2(h, h) + Shade.light * 3.0, Vector2(h, h) * 2.0), SHADOW)
			b.rect(Rect2(tp - Vector2(h, h), Vector2(h, h) * 2.0), STONE_DARK)
			b.rect(Rect2(tp - Vector2(h - 3.0, h - 3.0), Vector2(h - 3.0, h - 3.0) * 2.0), GROUT)
			var dim := 0.0 if ph != 3 else 0.25
			for i in range(8):
				var a := float(i) * TAU / 8.0 + 0.4
				var sp := tp + Vector2.from_angle(a) * (h - 9.0) * Vector2(1.0, 1.0)
				var tc: Color = col if i % 2 == 0 else (TILE_WHITE if i % 4 == 1 else TILE_YELLOW)
				_shard(b, sp, Vector2.from_angle(a + 1.2), 5.2, 4.2, tc.darkened(dim), float(k * 8 + i))
			for cc: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				_shard(b, tp + cc * (h - 7.0), Vector2(cc.x, -cc.y).normalized(), 3.6, 3.0, col.darkened(0.2 + dim), float(k * 4) + cc.x)
			# the plate: pressed down (darker, no rim light) while it is held
			var down := ph == 1 or ph == 2
			b.circle(tp, 11.0, INK)
			b.circle(tp, 9.0, col.darkened(0.35) if down else col.lerp(TILE_WHITE, 0.15).darkened(dim))
			if not down:
				b.circle(tp - Shade.light * 2.5, 4.0, col.lerp(TILE_WHITE, 0.5).darkened(dim))
		var at: Vector2 = spout_at[k]
		var dir: Vector2 = spout_dir[k]
		if at.y < vt - 80.0 or at.y > vb + 80.0:
			continue
		_draw_spout_head(b, k, at, dir, col)
		if ph == 1:
			# the gurgle: bubbles at the mouth, and the lane it will fire down
			var mouth := at + dir * 14.0
			for i in range(4):
				var u := fposmod(t * 3.2 + float(i) * 0.25, 1.0)
				b.circle(mouth + dir * u * 10.0 + dir.orthogonal() * sin(float(i) * 2.7 + t * 9.0) * 6.0, 2.0 + u * 3.0,
					Color(0.86, 0.96, 1.0, 0.85 * (1.0 - u)))
			var fill := 1.0 - clampf(spout_t[k] / SPOUT_WARN, 0.0, 1.0)
			var to := at + dir * spout_len[k]
			var side := dir.orthogonal() * SPOUT_W * 0.5
			b.line(mouth, to, Color(0.35, 0.75, 1.0, 0.14 + 0.10 * pulse), SPOUT_W)
			b.line(mouth, mouth.lerp(to, fill), Color(0.50, 0.85, 1.0, 0.32), SPOUT_W * 0.5)
			b.line(mouth + side, to + side, Color(0.62, 0.90, 1.0, 0.6), 2.0)
			b.line(mouth - side, to - side, Color(0.62, 0.90, 1.0, 0.6), 2.0)


# a spout's head: a stone mask set in the wall with a ring of its tile round
# the mouth, or (k's wall 0) the serpent's head in green trencadis coming
# down out of its medallion over the plinth
func _draw_spout_head(b: ShapeBatch, k: int, at: Vector2, dir: Vector2, col: Color) -> void:
	if SPOUT_WALL[k] != 0:
		# a knob of rough rock out of the wall, a few shards of its tile set
		# in it, and a bronze pipe through it pointing across the stair
		var c := at - dir * 6.0
		var rock := PackedVector2Array()
		var sh := PackedVector2Array()
		for i in range(10):
			var a := TAU * float(i) / 10.0
			var r := 20.0 + _hash(float(k), float(i)) * 7.0
			rock.append(c + Vector2.from_angle(a) * Vector2(r, r * 1.25))
			sh.append(rock[i] + Shade.light * 4.0)
		b.polygon(sh, SHADOW)
		b.polygon(rock, STONE_DARK)
		var top := PackedVector2Array()
		for p: Vector2 in rock:
			top.append(c - Shade.light * 2.0 + (p - c) * 0.8)
		b.polygon(top, STONE)
		for i in range(4):
			var sp := c + Vector2(-dir.x * 7.0, -18.0 + float(i) * 12.0)
			_shard(b, sp, Vector2.from_angle(float(i) * 1.3), 3.8, 3.0, col if i % 2 == 0 else TILE_WHITE, float(k * 7 + i))
		var bronze := Color(0.56, 0.40, 0.20)
		b.capsule(c, at + dir * 14.0, 5.6, INK)
		b.capsule(c, at + dir * 14.0, 4.0, bronze)
		b.line(c - dir.orthogonal() * 1.5, at + dir * 13.0 - dir.orthogonal() * 1.5, bronze.lightened(0.35), 1.4)
		b.circle(at + dir * 14.0, 5.6, INK)
		b.circle(at + dir * 14.0, 3.0, Color(0.20, 0.36, 0.46))
		return
	# the medallion behind, the head over it
	var m := at - dir * 30.0
	b.circle(m + Shade.light * 5.0, 30.0, SHADOW)
	b.circle(m, 30.0, INK)
	b.circle(m, 28.0, STONE)
	for i in range(5):
		b.rect(Rect2(m + Vector2(-20.0 + float(i) * 8.4, -20.0), Vector2(4.6, 26.0)),
			TILE_YELLOW if i % 2 == 0 else Color(0.82, 0.20, 0.16))
	var s := dir.orthogonal()
	var head := PackedVector2Array()
	for i in range(14):
		var a := TAU * float(i) / 14.0
		head.append(at - dir * 8.0 + dir * cos(a) * 22.0 + s * sin(a) * (13.0 if cos(a) > 0.0 else 16.0))
	b.polygon(head, INK)
	var inner := PackedVector2Array()
	for p: Vector2 in head:
		inner.append(at - dir * 8.0 + (p - (at - dir * 8.0)) * 0.86)
	b.polygon(inner, TILE_GREEN)
	for i in range(5):
		var sp := at - dir * (18.0 - float(i) * 6.0) + s * (float(i % 3) - 1.0) * 5.0
		_shard(b, sp, dir, 3.2, 2.6, TILE_CYAN if i % 2 == 0 else TILE_YELLOW, float(30 + i))
	for sd: float in [-1.0, 1.0]:
		b.circle(at - dir * 12.0 + s * sd * 8.0, 3.6, INK)
		b.circle(at - dir * 12.0 + s * sd * 8.0, 2.4, EYE_AMBER)
	b.circle(at + dir * 11.0, 4.5, INK)


# the spouts' jets, over him
func draw_spout_jets(b: ShapeBatch, t: float) -> void:
	for k in range(spout_at.size()):
		if spout_phase[k] != 2:
			continue
		var kk := 1.0 - clampf(spout_t[k] / SPOUT_FIRE, 0.0, 1.0)
		_draw_jet(b, spout_at[k] + spout_dir[k] * 12.0, spout_dir[k], t, kk, spout_len[k] - 12.0)


# How he holds himself in each state, for draw_salamander.
func _pose(t: float) -> Dictionary:
	var o := {
		"eye": 1.0, "eye_col": EYE_RED if (enraged and hp > 0.0) else EYE_AMBER,
		"wave": 2.0, "phase": t * 2.0, "tail_wag": 0.5, "tail_phase": t * 4.0,
		"flash": flash, "feet": leg_poles, "bristle": 1.0,
	}
	match state:
		State.AWAKEN:
			var k := clampf(state_t / AWAKEN_TIME, 0.0, 1.0)
			o["eye"] = clampf(state_t / 0.35, 0.0, 1.0)
			o["bristle"] = clampf(state_t / 0.8, 0.0, 1.0)
			o["tail_bend"] = CURL * (1.0 - clampf(k * 2.0, 0.0, 1.0))
			o["wave"] = 7.0 * k
			o["phase"] = t * 7.0
			o["step"] = t * 9.0
		State.PROWL, State.RETREAT:
			o["wave"] = 5.0
			o["phase"] = t * 5.0
			o["step"] = t * 8.0
		State.ENRAGE:
			o["wave"] = 9.0
			o["phase"] = t * 24.0
			o["mouth"] = 1.0
			o["bristle"] = 1.4
			o["tail_wag"] = 1.6
			o["tail_phase"] = t * 22.0
			var _ml := Engine.get_main_loop()
			var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
			var flashes_on := true if _gm == null else bool(_gm.flashes)
			o["flash"] = maxf(flash, 0.35 + 0.35 * sin(t * 30.0)) if flashes_on else 0.0
		State.TAIL_WHIP:
			# cocked to one side through the warning, then across in a blink
			var cock := 1.0 - clampf(state_t / TAIL_WARN, 0.0, 1.0)
			var bend := -1.5 * cock
			var reach := 1.0 + 0.25 * cock
			if state_t <= 0.0:
				var k := clampf(-state_t / TAIL_STRIKE, 0.0, 1.0)
				bend = lerpf(-1.5, 1.6, k * k * (3.0 - 2.0 * k))
				reach = 1.45
			o["tail_bend"] = bend * whip_side
			o["tail_len"] = reach
			o["tail_wag"] = 0.15
		State.JET:
			o["mouth"] = 1.0 - clampf(state_t / JET_WARN, 0.0, 1.0) if state_t > 0.0 else 1.0
			o["tail_wag"] = 0.2
		State.SLITHER:
			o["wave"] = 15.0
			o["phase"] = state_t * SLITHER_WAVE * 2.0
			o["tail_wag"] = 1.5
			o["tail_phase"] = state_t * SLITHER_WAVE * 2.0
			o["step"] = t * 16.0
		State.BENCH_WARN:
			o["wave"] = 7.0
			o["phase"] = t * 22.0
			o["tail_wag"] = 1.3
			o["tail_phase"] = t * 18.0
			o["step"] = t * 18.0
		State.BENCH_RUN:
			o["wave"] = 11.0
			o["phase"] = t * 28.0
			o["tail_wag"] = 1.6
			o["tail_phase"] = t * 24.0
			o["step"] = t * 24.0
		State.STUNNED:
			o["dazed"] = true
			o["bristle"] = 0.0
			o["wave"] = 0.0
			o["tail_bend"] = 0.7
			o["tail_wag"] = 0.1
		State.STAND:
			o["mouth"] = 1.0 - clampf(ls_jet_cd / JET_WARN, 0.0, 1.0) if last_jet_warning() else 0.0
		State.WRAPPED:
			o["mouth"] = 0.7
			o["bristle"] = 1.3
			o["wave"] = 6.0
			o["phase"] = t * 26.0
		State.SLIDE:
			o["dazed"] = true
			o["bristle"] = 0.0
			o["wave"] = 4.0 if state_t > 0.0 else 0.0
			o["phase"] = t * 18.0
			o["tail_bend"] = 0.5
	return o


func draw_drac(b: ShapeBatch, t: float) -> void:
	var at := pos
	if state == State.WRAPPED:
		at.x += sin(act_t * 16.0) * 4.0
	elif state == State.STUNNED:
		at.x += sin(t * 10.0) * 2.5
	var f := face_dir
	var s := f.orthogonal()
	var o := _pose(t)
	if state == State.SLIDE and state_t > 0.0:
		# the belly slide: a wake of spray off either shoulder
		for sd: float in [-1.0, 1.0]:
			for k in range(4):
				var u := fposmod(t * 3.0 + float(k) * 0.25, 1.0)
				var sp := at + f * (30.0 - u * 70.0) + s * sd * (26.0 + u * 34.0)
				b.circle(sp, 7.0 * (1.0 - u) + 2.0, Color(0.86, 0.95, 1.0, 0.7 * (1.0 - u)))
	draw_salamander(b, at, f, t, o)

	if state == State.TAIL_WHIP and state_t <= 0.0:
		# the swish it leaves
		var k := clampf(-state_t / TAIL_STRIKE, 0.0, 1.0)
		var a0 := whip_dir.angle() - TAIL_HALF * whip_side
		var prev := Vector2.ZERO
		for i in range(11):
			var a := a0 + whip_side * TAIL_HALF * 2.0 * k * float(i) / 10.0
			var cur := at + Vector2.from_angle(a) * (TAIL_REACH - 14.0)
			if i > 0:
				b.line(prev, cur, Color(1.0, 0.97, 0.86, 0.75 * (1.0 - k) * float(i) / 10.0), 7.0 * float(i) / 10.0 + 1.0)
			prev = cur
	if state == State.JET and jet_struck:
		_draw_jet(b, at + f * 76.0, f, t, clampf(-state_t / JET_TIME, 0.0, 1.0))
	if state == State.STUNNED or (state == State.SLIDE and state_t <= 0.0):
		var head := at + f * 56.0
		for k in range(3):
			var sa := t * 6.0 + float(k) * TAU / 3.0
			var sp := head + Vector2(cos(sa) * 28.0, sin(sa) * 12.0 - 14.0)
			b.circle(sp, 4.4, Color(1.0, 0.92, 0.42))
			b.line(sp - Vector2(6.0, 0.0), sp + Vector2(6.0, 0.0), Color(1.0, 0.98, 0.80), 1.6)
			b.line(sp - Vector2(0.0, 6.0), sp + Vector2(0.0, 6.0), Color(1.0, 0.98, 0.80), 1.6)
	if bench_spark_t > 0.0:
		var sa := clampf(bench_spark_t / 0.6, 0.0, 1.0)
		for k in range(8):
			var ang := float(k) * TAU / 8.0 + (1.0 - sa) * 1.4
			var r0 := 14.0 + (1.0 - sa) * 26.0
			var p0 := bench_bend + Vector2.from_angle(ang) * r0
			var p1 := bench_bend + Vector2.from_angle(ang) * (r0 + 14.0 * sa)
			b.line(p0, p1, Color(1.0, 0.82, 0.24, sa), 3.0)
			b.circle(p1, 2.5 * sa, Color(1.0, 0.96, 0.72, sa))


# the fountain jet: a hard rope of water down the lane, breaking up as it
# goes, and where it lands
func _draw_jet(b: ShapeBatch, mouth: Vector2, f: Vector2, t: float, k: float, reach := JET_LEN - 46.0) -> void:
	var s := f.orthogonal()
	var fade := 1.0 - k * k
	var n := 9
	var prev := mouth
	for i in range(1, n + 1):
		var u := float(i) / float(n)
		var cur := mouth + f * reach * u + s * sin(t * 30.0 + u * 9.0) * 5.0 * u
		var w := lerpf(13.0, JET_W * 0.8, u)
		b.line(prev, cur, Color(0.42, 0.74, 0.94, 0.55 * fade), w)
		b.line(prev, cur, Color(0.90, 0.97, 1.0, 0.85 * fade), w * 0.4)
		prev = cur
	for i in range(8):
		var u := fposmod(t * 2.4 + float(i) * 0.125, 1.0)
		var dp := mouth + f * (reach + 6.0) * u + s * sin(float(i) * 2.3) * (6.0 + u * 20.0)
		b.circle(dp, 3.0 + u * 2.0, Color(0.92, 0.98, 1.0, 0.8 * fade))
	var end := mouth + f * reach
	_ring(b, end, 16.0 + k * 30.0, Color(0.86, 0.96, 1.0, 0.7 * fade), 3.0)
	_ring(b, end, 6.0 + k * 18.0, Color(1.0, 1.0, 1.0, 0.6 * fade), 2.0)


# Asleep on the stair, as the park has him: head down the steps, tail
# curled up behind. `content` is him after the fight, eyes shut in a smile.
static func draw_asleep(b: ShapeBatch, at: Vector2, f: Vector2, t: float, content: bool) -> void:
	draw_salamander(b, at, f, t, {"eye": 0.0, "happy": content, "tail_bend": CURL, "tail_wag": 0.0, "wave": 3.0,
		"phase": 0.6})


# The salamander from above, his middle at `at`, nose along `f`: a spine
# from snout to tail tip with a girth at every joint, skinned in broken tile
# on white mortar the way Gaudi's is, four splayed legs, bulging eyes.
# The pose `o`: `wave` and `phase` bend the body, `tail_bend` curls the tail
# (radians over its length), `tail_wag`/`tail_phase` swing it, `tail_len`
# stretches it, `eye` opens the eyes (`eye_col`), `happy`, `dazed`, `mouth`
# opens the mouth, `feet` are where the four feet are planted (his own legs'
# places when empty), `step` walks them, `flash` whitens him when hit,
# `bristle` raises the crest into spikes, his threat display in the film
# (intro/film_drac.gd): orange spines fanned out either side of his back.
static func draw_salamander(b: ShapeBatch, at: Vector2, f: Vector2, t: float, o: Dictionary) -> void:
	if f.length_squared() < 0.01:
		f = Vector2.DOWN
	var wave: float = o.get("wave", 0.0)
	var phase: float = o.get("phase", 0.0)
	var bend: float = o.get("tail_bend", 0.0)
	var wag: float = o.get("tail_wag", 0.0)
	var tphase: float = o.get("tail_phase", 0.0)
	var tail_len: float = o.get("tail_len", 1.0)
	var eye: float = o.get("eye", 1.0)
	var eye_col: Color = o.get("eye_col", EYE_AMBER)
	var happy: bool = o.get("happy", false)
	var dazed: bool = o.get("dazed", false)
	var mouth: float = o.get("mouth", 0.0)
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	var white: float = float(o.get("flash", 0.0)) if flashes_on else 0.0
	var step: float = o.get("step", -1.0)
	var bristle: float = o.get("bristle", 0.0)
	var x := Transform2D(f, f.orthogonal(), at)

	# the spine, in his frame: head and trunk laid out along it, the tail
	# walked out behind joint by joint so a bend curls it
	var sp := PackedVector2Array()
	var rad := PackedFloat32Array()
	for i in range(BODY_N):
		var bx := lerpf(74.0, -36.0, float(i) / float(BODY_N - 1))
		var env := 1.0 - clampf((bx - 20.0) / 54.0, 0.0, 1.0) * 0.75
		sp.append(Vector2(bx, wave * sin(phase - bx * 0.05) * env))
		rad.append(_girth(bx))
	var heading := (sp[BODY_N - 1] - sp[BODY_N - 2]).angle()
	var ds := 9.6 * tail_len
	var p := sp[BODY_N - 1]
	for j in range(1, TAIL_N + 1):
		var v := float(j) / float(TAIL_N)
		var h := heading + bend * v + wag * sin(tphase - v * 4.0) * v * 0.7
		p += Vector2.from_angle(h) * ds
		sp.append(p)
		rad.append(lerpf(15.0, 3.2, pow(v, 0.8)))
	var n := sp.size()
	var pts := PackedVector2Array()
	var nrm := PackedVector2Array()
	for i in range(n):
		pts.append(x * sp[i])
	for i in range(n):
		var tan := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		nrm.append(tan.orthogonal())

	_strip(b, pts, nrm, rad, 3.0, Shade.light * 9.0, SHADOW)

	# legs under the body: shoulder to elbow to a splayed five-toed foot
	var feet: Array = o.get("feet", [])
	for k in range(4):
		var foot: Vector2 = feet[k] if feet.size() == 4 else x * Vector2(LEG_OFFSETS[k].y, LEG_OFFSETS[k].x)
		var loc: Vector2 = x.affine_inverse() * foot
		var front := loc.x > 0.0
		var sd := signf(loc.y)
		if step >= 0.0:
			foot += f * sin(step + float(k) * 1.7) * 6.0
		var hip: Vector2 = x * Vector2(24.0 if front else -22.0, sd * 14.0 + wave * sin(phase - (24.0 if front else -22.0) * 0.05))
		var out: Vector2 = (foot - hip).normalized()
		var elbow := hip.lerp(foot, 0.55) + out.orthogonal() * sd * (-5.0 if front else 5.0)
		var limb := [[hip, 10.6, GROUT, GROUT], [hip.lerp(elbow, 0.6), 9.6, GROUT, GROUT], [elbow, 8.4, GROUT, GROUT], [foot, 7.4, GROUT, GROUT]]
		limb = Form.smooth(limb, 2)
		# the foot is drawn once for each way it points, and its ink goes under
		var splay := snappedf(out.angle_to((out + f * 0.8).normalized()), 0.1)
		var hot := snappedf(white, 0.25)
		Form.outline(b, limb, 2.2)
		Form.tube(b, limb, 0.1, 0.4)
		# broken tile down the limb, two across, and a flower of it on the foot
		for m in range(limb.size() - 1):
			var c0: Vector2 = limb[m][0]
			var c1: Vector2 = limb[m + 1][0]
			var w0 := (c1 - c0).normalized().orthogonal()
			for lr: float in [-1.0, 1.0]:
				var hk := _hash(float(m) + float(k) * 9.0, lr)
				var tc := TILE_BLUE if hk < 0.4 else (TILE_CYAN if hk < 0.7 else (TILE_YELLOW if hk < 0.88 else TILE_GREEN))
				var sun := w0.dot(Form.LIGHT) * lr
				tc = tc.lightened(0.14 * sun) if sun > 0.0 else tc.darkened(-0.34 * sun)
				b.quad(c0.lerp(c1, 0.07) + w0 * lr * 0.8, c0.lerp(c1, 0.93) + w0 * lr * 0.8, c0.lerp(c1, 0.93) + w0 * lr * float(limb[m + 1][1]) * 0.92,
					c0.lerp(c1, 0.07) + w0 * lr * float(limb[m][1]) * 0.92, tc.lerp(Color.WHITE, white * 0.5))
		b.rigid(hash(["drac foot", splay, front, hot]), foot, out, _build_foot.bind(splay, front, hot), true)

	# the skin: ink round it, mortar, then the tile
	_strip(b, pts, nrm, rad, 2.8, Vector2.ZERO, INK)
	b.circle(pts[0], rad[0] + 2.8, INK)
	b.circle(pts[n - 1], rad[n - 1] + 2.8, INK)
	_strip(b, pts, nrm, rad, 0.0, Vector2.ZERO, GROUT)
	b.circle(pts[0], rad[0], TILE_YELLOW.darkened(0.08).lerp(Color.WHITE, white * 0.55))
	b.circle(pts[n - 1], rad[n - 1], TILE_CYAN)
	for i in range(n - 1):
		var r0 := rad[i]
		var r1 := rad[i + 1]
		var cols := clampi(int((r0 + r1) / 13.0), 1, 4)
		for c in range(cols):
			var a0 := -1.0 + 2.0 * float(c) / float(cols)
			var a1 := -1.0 + 2.0 * float(c + 1) / float(cols)
			var h := _hash(float(i), float(c))
			# every shard its own odd shape, the mortar showing between
			var g0 := 0.03 + h * 0.05
			var g1 := 0.03 + fmod(h * 7.0, 1.0) * 0.05
			var pa := pts[i].lerp(pts[i + 1], g0)
			var pb := pts[i].lerp(pts[i + 1], 1.0 - g1)
			var la0 := a0 + (0.03 + 0.08 / float(cols) * h)
			var la1 := a1 - (0.03 + 0.08 / float(cols) * fmod(h * 3.0, 1.0))
			var edge := 0.98
			var q0 := pa + nrm[i] * r0 * la0 * edge
			var q1 := pb + nrm[i + 1] * r1 * la0 * edge
			var q2 := pb + nrm[i + 1] * r1 * la1 * edge
			var q3 := pa + nrm[i] * r0 * la1 * edge
			var col := _tile(i, c, cols, h)
			# the far side of him from the light sits a shade down
			var mid := (a0 + a1) * 0.5
			var lit := nrm[i].dot(-Shade.light) * mid
			col = col.lightened(0.16 * lit) if lit > 0.0 else col.darkened(-0.22 * lit)
			b.quad(q0, q1, q2, q3, col.lerp(Color.WHITE, white * 0.55))
	# the round of him: the flank away from the light in shade, and the glaze
	# shining along the other
	_round(b, pts, nrm, rad)
	# the crest: a bright boss on every other joint of his back, and raised,
	# a spine either side of it, swept back, quivering
	if bristle > 0.0:
		for i in range(5, BODY_N + 4, 2):
			var tn := (pts[i - 1] - pts[i + 1]).normalized()
			var reach := (7.0 + 11.0 * bristle) * clampf(rad[i] / 20.0, 0.55, 1.0)
			reach += sin(t * 31.0 + float(i)) * 1.2 * bristle
			for sd: float in [-1.0, 1.0]:
				var base := pts[i] + nrm[i] * sd * 3.0
				var tip := pts[i] + nrm[i] * sd * reach - tn * reach * 0.55
				b.polygon(PackedVector2Array([base + tn * 6.4, tip - tn * 1.6 + nrm[i] * sd * 1.6, base - tn * 4.4]), INK)
				b.polygon(PackedVector2Array([base + tn * 4.6, tip, base - tn * 2.8]), TILE_ORANGE.lerp(Color.WHITE, white * 0.5))
				b.line(base + tn * 1.0, tip.lerp(base, 0.3), TILE_YELLOW, 1.4)
	for i in range(3, BODY_N + 4, 2):
		Form.dome(b, pts[i], Vector2(3.6, 3.6), Vector2.UP, TILE_WHITE, TILE_WHITE.darkened(0.2), 1.3, 0.1, 0.4)
	# the glaze catches the sun here and there
	for k in range(5):
		var gi := 2 + k * 4
		if gi >= n:
			break
		var tw := pow(maxf(0.0, sin(t * 2.1 + float(k) * 1.9)), 6.0)
		b.circle(pts[gi] - nrm[gi] * rad[gi] * 0.4 - Shade.light * rad[gi] * 0.25, 1.4 + tw * 2.2, Color(1.0, 1.0, 1.0, 0.45 + 0.5 * tw))

	# the head: nostrils, the mouth when it opens, and the eyes up on top
	var tan0 := (pts[0] - pts[1]).normalized()
	if mouth > 0.03:
		var mc := pts[0] + tan0 * 2.0
		var mr := 1.5 + 5.6 * mouth
		b.circle(mc, mr + 1.8, INK)
		b.circle(mc, mr, Color(0.62, 0.16, 0.14))
		# teeth round the gape, pointing in
		if mouth > 0.3:
			var tl := (mr * 0.55) * clampf((mouth - 0.3) / 0.4, 0.0, 1.0)
			for k in range(7):
				var a := tan0.angle() + (float(k) / 6.0 - 0.5) * 3.6
				var rim := mc + Vector2.from_angle(a) * mr
				var sw := Vector2.from_angle(a).orthogonal() * 1.5
				b.polygon(PackedVector2Array([rim + sw, rim - Vector2.from_angle(a) * tl, rim - sw]), TILE_WHITE)
	for sd: float in [-1.0, 1.0]:
		b.circle(pts[0] - tan0 * 3.0 + nrm[0] * sd * 4.6, 1.5, INK)
	var hi := 2
	for sd: float in [-1.0, 1.0]:
		var ep: Vector2 = pts[hi] + nrm[hi] * sd * 12.5
		if eye > 0.05 and not (happy or dazed):
			b.glow(ep, (16.0 + 8.0 * bristle) * eye, Color(eye_col.r, eye_col.g * 0.85, eye_col.b, 0.42 + 0.12 * bristle), 0.15)
		b.circle(ep, 8.4, INK)
		if dazed:
			b.circle(ep, 6.6, TILE_WHITE)
			for cr: float in [-1.0, 1.0]:
				b.line(ep - tan0 * 3.6 - nrm[hi] * 3.6 * cr, ep + tan0 * 3.6 + nrm[hi] * 3.6 * cr, INK, 2.0)
		elif eye <= 0.05 or happy:
			b.circle(ep, 6.6, TILE_BLUE)
			b.circle(ep - Shade.light * 1.6, 3.4, TILE_CYAN)
			if happy:
				b.line(ep - nrm[hi] * 4.6 - tan0 * 1.5, ep + tan0 * 1.5, INK, 2.0)
				b.line(ep + tan0 * 1.5, ep + nrm[hi] * 4.6 - tan0 * 1.5, INK, 2.0)
			else:
				b.line(ep - nrm[hi] * 5.0, ep + nrm[hi] * 5.0, INK, 2.2)
		else:
			b.circle(ep, 6.6, TILE_WHITE)
			b.circle(ep + tan0 * 1.2, 4.6 * eye, eye_col)
			b.line(ep + tan0 * (1.2 - 3.4 * eye), ep + tan0 * (1.2 + 3.4 * eye), INK, 2.2)
			b.circle(ep - Shade.light * 2.4, 1.3, Color.WHITE)
			# a lid of tile over the back of each eye: a glare
			b.line(ep - tan0 * 5.4 - nrm[hi] * 5.0, ep - tan0 * 5.4 + nrm[hi] * 5.0, TILE_ORANGE, 3.0)


# his girth at a point along his body, nose (74) to hips (-36)
static func _girth(bx: float) -> float:
	var keys := [[74.0, 9.0], [66.0, 15.0], [54.0, 19.0], [42.0, 15.5], [28.0, 23.0], [8.0, 27.0], [-12.0, 26.0],
		[-28.0, 21.0], [-36.0, 17.0]]
	for i in range(keys.size() - 1):
		if bx >= float(keys[i + 1][0]):
			var u := (float(keys[i][0]) - bx) / (float(keys[i][0]) - float(keys[i + 1][0]))
			return lerpf(float(keys[i][1]), float(keys[i + 1][1]), smoothstep(0.0, 1.0, u))
	return 17.0


# The tile at joint i, column c of `cols` across him: blues down his flanks,
# a yellow and orange stripe down his back, a band of gold round him every
# few joints, greens on the tail, a yellow snout.
static func _tile(i: int, c: int, cols: int, h: float) -> Color:
	var centre := cols >= 3 and (c == cols / 2 or (cols % 2 == 0 and c == cols / 2 - 1))
	if i < 2:
		return TILE_YELLOW if h < 0.7 else TILE_ORANGE
	if i >= BODY_N:
		var ring := (i - BODY_N) % 4
		if ring == 0:
			return TILE_YELLOW
		if ring == 2:
			return TILE_GREEN if h < 0.6 else TILE_CYAN
		return TILE_BLUE if h < 0.7 else TILE_CYAN
	if centre:
		return TILE_ORANGE if (i / 2) % 2 == 0 else TILE_YELLOW
	if i % 5 == 4:
		return TILE_YELLOW
	if h < 0.50:
		return TILE_BLUE
	if h < 0.74:
		return TILE_CYAN
	if h < 0.94:
		return TILE_GREEN
	return TILE_WHITE


static func _hash(a: float, c: float) -> float:
	return fposmod(sin(a * 12.9898 + c * 78.233) * 43758.5453, 1.0)


# one odd four-sided shard, `along` its long way
static func _shard(b: ShapeBatch, at: Vector2, along: Vector2, hl: float, hw: float, col: Color, key: float) -> void:
	var h := _hash(key, 1.7)
	var a := along.rotated((h - 0.5) * 0.7) * hl
	var w := along.orthogonal().rotated((h - 0.5) * 0.5) * hw
	b.quad(at - a - w * 0.8, at + a - w, at + a * 0.8 + w, at - a + w * 0.9, col)


static func _build_foot(b: ShapeBatch, out: Vector2, splay: float, front: bool, white: float) -> void:
	b.circle(Vector2.ZERO, 12.4, INK)
	for pass_i in range(2):
		for k in range(4):
			var td := out.rotated(splay + (float(k) - 1.5) * 0.5)
			if pass_i == 0:
				b.capsule(td * 9.0, td * 17.0, 4.6, INK)
				continue
			var tc := (TILE_BLUE if k % 2 == 0 else TILE_CYAN).lerp(Color.WHITE, white * 0.5)
			Form.tube(b, [[td * 5.0, 3.0, tc, tc], [td * 17.0, 3.2, tc, tc], [td * 20.0, 0.6, tc, tc]], 0.25, 0.4)
	Form.dome(b, Vector2.ZERO, Vector2(10.4, 10.4), out, TILE_BLUE.lerp(Color.WHITE, white * 0.5), TILE_BLUE.darkened(0.2), 0.0, 0.2, 0.4)
	for k in range(5):
		var pd := out.rotated(TAU * float(k) / 5.0)
		_shard(b, pd * 5.4, pd, 2.9, 2.4, (TILE_ORANGE if front else TILE_GREEN).lerp(Color.WHITE, white * 0.5), float(k))
	b.circle(Vector2.ZERO, 2.0, TILE_YELLOW)


# light and shade laid over the tile, so his back is a barrel and not a mat
static func _round(b: ShapeBatch, pts: PackedVector2Array, nrm: PackedVector2Array, rad: PackedFloat32Array) -> void:
	const ACROSS := [-1.0, -0.84, -0.5, 0.0, 0.5, 0.84, 1.0]
	var out := PackedVector2Array()
	var cols := PackedColorArray()
	for i in range(pts.size()):
		var toward := nrm[i].dot(Form.LIGHT) * 0.75
		for x: float in ACROSS:
			out.append(pts[i] + nrm[i] * rad[i] * x)
			var lit := x * toward + sqrt(maxf(0.0, 1.0 - x * x)) * 0.8
			cols.append(Color(1.0, 0.98, 0.90, minf(0.34, (lit - 0.86) * 1.5)) if lit > 0.86 else Color(0.03, 0.05, 0.16, minf(0.52, (0.86 - lit) * 0.62)))
	b.grid(out, ACROSS.size(), cols)


# a ribbon along the spine, `grow` wider than his girth, moved by `off`
static func _strip(b: ShapeBatch, pts: PackedVector2Array, nrm: PackedVector2Array, rad: PackedFloat32Array,
		grow: float, off: Vector2, col: Color) -> void:
	for i in range(pts.size() - 1):
		var r0 := rad[i] + grow
		var r1 := rad[i + 1] + grow
		b.quad(pts[i] + nrm[i] * r0 + off, pts[i + 1] + nrm[i + 1] * r1 + off,
			pts[i + 1] - nrm[i + 1] * r1 + off, pts[i] - nrm[i] * r0 + off, col)


static func _rounded(r: Rect2, rad: float) -> PackedVector2Array:
	rad = clampf(rad, 1.0, minf(r.size.x, r.size.y) * 0.5)
	var out := PackedVector2Array()
	var cs := [Vector2(r.end.x - rad, r.position.y + rad), Vector2(r.end.x - rad, r.end.y - rad),
		Vector2(r.position.x + rad, r.end.y - rad), Vector2(r.position.x + rad, r.position.y + rad)]
	for k in range(4):
		for i in range(5):
			out.append(cs[k] + Vector2.from_angle(-PI * 0.5 + float(k) * PI * 0.5 + float(i) / 4.0 * PI * 0.5) * rad)
	return out


func draw_rings(b: ShapeBatch, t: float) -> void:
	if state == State.STAND or state == State.WRAPPED:
		_ring(b, pos, 96.0, Color(0.98, 0.85, 0.30, 0.30 + sin(t * 8.0) * 0.15), 3.0)
		for k in range(leg_poles.size()):
			if main.elapsed - leg_touch_t[k] <= LEG_MEMORY or state == State.WRAPPED:
				_ring(b, leg_poles[k], LEG_RADIUS + 8.0, Color(1.0, 0.90, 0.20, 0.9), 3.5)
			else:
				_ring(b, leg_poles[k], LEG_RADIUS + 4.0, Color(0.98, 0.85, 0.30, 0.35), 2.0)
	elif state == State.SLIDE and state_t <= 0.0:
		var tip := nose_tip()
		var p_pulse := sin(t * 10.0) * 0.5 + 0.5
		_ring(b, tip, 28.0 + p_pulse * 8.0, Color(1.0, 0.88, 0.25, 0.7 + 0.3 * p_pulse), 3.0)
	if fountain_t >= 0.0 and fountain_t < 8.0:
		var a := clampf(fountain_t / 1.0, 0.0, 1.0) * clampf((8.0 - fountain_t) / 2.0, 0.0, 1.0)
		var top := nose_tip() - Vector2(0.0, 40.0)
		var r_colors: Array[Color] = [
			Color(0.96, 0.30, 0.30), Color(0.96, 0.62, 0.22), Color(0.96, 0.90, 0.24),
			Color(0.28, 0.82, 0.40), Color(0.22, 0.68, 0.96), Color(0.62, 0.32, 0.92)
		]
		for i in range(r_colors.size()):
			var rc: Color = r_colors[i]
			var rr := 90.0 - float(i) * 6.0
			var pts := PackedVector2Array()
			for k in range(17):
				var ang := PI + PI * float(k) / 16.0
				pts.append(top + Vector2(cos(ang) * rr, sin(ang) * rr * 0.6))
			for k in range(16):
				b.line(pts[k], pts[k + 1], Color(rc.r, rc.g, rc.b, 0.40 * a), 5.0)


func _below_banner(bp: Vector2, above: float) -> Vector2:
	if main == null or main.feed == null:
		return bp
	var r: Rect2 = main.feed.banner_rect()
	if r.size == Vector2.ZERO:
		return bp
	var screen_bottom: Vector2 = main.feed.get_canvas_transform() * Vector2(r.get_center().x, r.end.y + 6.0)
	var world: Vector2 = main.get_global_transform_with_canvas().affine_inverse() * screen_bottom
	bp.y = maxf(bp.y, world.y + above)
	return bp


func draw_health_bar(c: Object) -> void:
	if state == State.IDLE or state == State.AWAKEN or hp <= 0.0 or state == State.CONTENT:
		return
	var at := pos
	var bar_w := 170.0
	var bar_h := 10.0
	var bp := _below_banner(at + Vector2(-bar_w * 0.5, -96.0), 24.0)
	c.draw_rect(Rect2(bp + Vector2(3.0, 3.0), Vector2(bar_w, bar_h)), SHADOW)
	c.draw_rect(Rect2(bp - Vector2(2.0, 2.0), Vector2(bar_w + 4.0, bar_h + 4.0)), Color(0.18, 0.16, 0.14))
	c.draw_rect(Rect2(bp - Vector2(1.0, 1.0), Vector2(bar_w + 2.0, bar_h + 2.0)), DRAC_CYAN.darkened(0.2))
	c.draw_rect(Rect2(bp, Vector2(bar_w, bar_h)), Color(0.10, 0.09, 0.08))
	var hf := clampf(hp / max_hp, 0.0, 1.0)
	if hf > 0.0:
		var _ml := Engine.get_main_loop()
		var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
		var flashes_on := true if _gm == null else bool(_gm.flashes)
		var hit_f := flash if flashes_on else 0.0
		var fc := Color(0.96, 0.32, 0.22) if phase == 2 else Color(0.96, 0.74, 0.18)
		fc = fc.lerp(Color.WHITE, hit_f * 0.7)
		var fill := Rect2(bp + Vector2(1, 1), Vector2((bar_w - 2.0) * hf, bar_h - 2.0))
		c.draw_rect(fill, fc)
		c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2.0)), fc.lightened(0.35))
	c.draw_rect(Rect2(bp + Vector2(bar_w * 0.5 - 1.0, -2.0), Vector2(2.0, bar_h + 4.0)), Color(0.18, 0.16, 0.14))
	var fnt: Font = Kit.display()
	var label := "EL DRAC"
	var tw: float = Kit.text_w(fnt, label, 14)
	var tp := bp + Vector2((bar_w - tw) * 0.5, -5.0)
	c.draw_string_outline(fnt, tp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.05, 0.04, 0.04, 0.85))
	c.draw_string(fnt, tp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DRAC_YELLOW)


static func _ring(b: ShapeBatch, c: Vector2, r: float, col: Color, w: float) -> void:
	var n := 24
	var prev := c + Vector2(r, 0.0)
	for i in range(1, n + 1):
		var cur := c + Vector2.from_angle(TAU * float(i) / float(n)) * r
		b.line(prev, cur, col, w)
		prev = cur


static func _ellipse(c: Vector2, f: Vector2, rf: float, rs: float, n: int) -> PackedVector2Array:
	var s := f.orthogonal()
	var out := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		out.append(c + f * cos(a) * rf + s * sin(a) * rs)
	return out
