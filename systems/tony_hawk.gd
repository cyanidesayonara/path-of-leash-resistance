extends RefCounted

# Tony Hawk quests:
# 1. Spell L-E-A-S-H on every walk (universal S-K-A-T-E homage)
# 2. Hidden secret pernil leg per walk (Catalan/dog holy grail)
# 3. Optional beat-the-clock completion under par time (walk has its own clock)

const Solids := preload("res://systems/solids.gd")
const UiIcons := preload("res://hud/ui_icons.gd")
const AnimClock := preload("res://systems/anim_clock.gd")

const WORD := "LEASH"
const Kit := preload("res://hud/ui_kit.gd")
# a letter on the ground: the coin's radius and the letter's size on it
const LETTER_R := 15.0
const APART := 38.0            # between any two things to be found, and litter
const POST_R := 13.0           # a lamp post's foot, as drawn
const COLUMN_R := 27.0         # a hall's column, as drawn (Mosaic.draw_column)
const LETTER_PX := 20

const CLOCK_TARGETS := {
	"barri": 165,
	"street": 180,
	"park": 170,
	"beach": 180,
	"rain": 175,
	"market": 175,
	"oldtown": 170,
	"trail": 180,
	"station": 170,
	"besos": 165,
	"site": 170,
	"spook": 175,
	"scrap": 175,
	"guell": 180,
	"neteja": 165,
	"montjuic": 185,
	"partit": 175,
	"port": 175,
	"reial": 170,
	"vet": 165,
	"tibidabo": 185,
	"aigues": 180,
	"horta": 180,
	"llevant": 180,
	"boars": 170,
	"gracia": 175,
	"carmel": 190,
	"superilla": 180,
	"forum": 180,
	"espanya": 180,
	"eixample": 180,
	"diagonal": 180,
	"blai": 185,        # a narrow street, people everywhere
	"santpau": 180,     # calm garden stroll through the modernista grounds
	"ronda": 185,       # cliff-path wind and two headland turns
	"encants": 175,     # flea-market lanes and a spill dodge
	"tarragona": 190,   # amphitheatre rim and old-town pinch
	"vic": 175,         # fog market, cathedral and the Mèder bridge
	"girona": 195,      # Onyar bridge, steps cascade and Sant Feliu plaza
	"poblenou": 180,    # leafy rambla, horchata terraces and Plaça de Prim
	"xemeneies": 185,   # mural walls, three brick chimneys and skate concrete
	"llucia": 180,      # Christmas stalls and Caga Tió by the cathedral
	"santacoloma": 185, # Mercat del Fondo climb and Plaça del Rellotge
	"metro": 185,    # the turnstiles, the surge and one stop on the train
	"sarria": 175,
	"angels": 180,
	"poble": 180,
	"sitges": 180,
	"cremada": 185,     # the walk out and the run home ahead of the Dimoni
	"aeroport": 180,    # concourse sprint and security squad chase
	"montserrat": 185,  # mountain trail climb and goat herd sprint
	"molina": 180,      # up the piste and the run home ahead of the groomer
	"atraccions": 185,  # theme park lands and the flume splash
	"ciutadella": 200,  # the walk plus the fight with El Mamut
	"raval": 210,  # the walk plus the whole fight with El Gat
}

const JAMON_POS := {
	"barri": Vector2(520.0, -1850.0),
	"street": Vector2(880.0, -1650.0),
	"park": Vector2(400.0, -2200.0),
	"beach": Vector2(980.0, -2250.0),
	"rain": Vector2(430.0, -2100.0),
	"market": Vector2(420.0, -2500.0),
	"oldtown": Vector2(820.0, -2300.0),
	"trail": Vector2(680.0, -2100.0),
	"station": Vector2(400.0, -2300.0),
	"besos": Vector2(400.0, -2200.0),
	"site": Vector2(420.0, -2200.0),
	"spook": Vector2(840.0, -2100.0),
	"scrap": Vector2(580.0, -2500.0),
	"guell": Vector2(870.0, -2400.0),
	"neteja": Vector2(560.0, -2000.0),
	"montjuic": Vector2(600.0, -2600.0),
	"partit": Vector2(430.0, -2000.0),
	"port": Vector2(870.0, -2300.0),
	"reial": Vector2(860.0, -2000.0),
	"vet": Vector2(430.0, -2100.0),
	"tibidabo": Vector2(860.0, -2400.0),
	"aigues": Vector2(650.0, -2200.0),
	"horta": Vector2(430.0, -2400.0),
	"llevant": Vector2(860.0, -2200.0),
	"boars": Vector2(680.0, -2200.0),
	"gracia": Vector2(640.0, -2100.0),
	"carmel": Vector2(510.0, -4280.0),
	"superilla": Vector2(510.0, -3200.0),
	"forum": Vector2(480.0, -1820.0),
	"espanya": Vector2(860.0, -3200.0),
	"eixample": Vector2(470.0, -2900.0),
	"diagonal": Vector2(760.0, -1720.0),
	"blai": Vector2(640.0, -3560.0),
	"santpau": Vector2(360.0, -2310.0),
	"ronda": Vector2(490.0, -2450.0),
	"encants": Vector2(500.0, -2550.0),
	"tarragona": Vector2(600.0, -2440.0),
	"vic": Vector2(520.0, -2680.0),
	"girona": Vector2(560.0, -2920.0),
	"poblenou": Vector2(575.0, -2520.0),
	"xemeneies": Vector2(695.0, -2580.0),
	"llucia": Vector2(605.0, -2580.0),
	"santacoloma": Vector2(620.0, -2560.0),
	"metro": Vector2(846.0, -4330.0),   # by the platform edge at Sant Gos, past the last pillar
	"sarria": Vector2(300.0, -3010.0),
	"angels": Vector2(380.0, -2950.0),
	"poble": Vector2(820.0, -2480.0),
	"sitges": Vector2(560.0, -3960.0),
	"cremada": Vector2(800.0, -4200.0),
	"aeroport": Vector2(740.0, -2200.0),
	"montserrat": Vector2(620.0, -2100.0),
	"molina": Vector2(700.0, -2380.0),
	"atraccions": Vector2(560.0, -2050.0),
	"ciutadella": Vector2(560.0, -1300.0),
	"raval": Vector2(640.0, -2200.0),
}


static func word_for(_lvl: String) -> String:
	return WORD


static func clock_target_for(lvl: String) -> int:
	return int(CLOCK_TARGETS.get(lvl, 180))


static func jamon_pos_for(lvl: String) -> Vector2:
	return Vector2(JAMON_POS.get(lvl, Vector2(640.0, -2200.0)))


# The hidden pernil lies along the edge, on the side its spot leans to: on
# half the walks it lay on the line everybody walks, found by not looking.
const HIDDEN_FROM_EDGE := 36.0


static func _off_the_line(m: Node2D, base: Vector2) -> Vector2:
	var e: Vector2 = m.walk_edges(base.y)
	var cx := (e.x + e.y) * 0.5
	var off := base.x - cx
	if absf(off) > (e.y - e.x) * 0.5 - HIDDEN_FROM_EDGE * 2.0 and _is_clear(m, base) and not Solids.blocked(m, base, 18.0):
		return base
	# dead in the middle: a side of its own per walk, the same every time
	var right := off > 0.0 if absf(off) > 1.0 else hash(m.lvl) % 2 == 0
	for k in range(9):
		for up: float in ([0.0] if k == 0 else [40.0, -40.0]):
			var y := base.y + up * float(k)
			var at: Vector2 = m.walk_edges(y)
			for r: bool in [right, not right]:
				var p := Vector2(at.y - HIDDEN_FROM_EDGE if r else at.x + HIDDEN_FROM_EDGE, y)
				if _is_clear(m, p) and not Solids.blocked(m, p, 18.0):
					return p
	return base


static func _is_clear(m: Node2D, cand: Vector2) -> bool:
	for r: Rect2 in m.solid_rects:
		if r.grow(16.0).has_point(cand):
			return false
	# nor under a post: a letter lay half beneath a lamp's foot, and at Park
	# Güell's hall half beneath a column, which is twice as wide
	var post := POST_R
	if m.walk_mod != null and m.walk_mod.has_method("draw_column"):
		post = COLUMN_R
	for p: Vector2 in m.poles:
		if cand.distance_to(p) < post + LETTER_R:
			return false
	# nor under a crown: a letter showed half its face from under a plane tree
	for i in range(m.deco_pole_count):
		var kind: int = m.pole_tree(i)
		if kind != m.TREE_NONE and cand.distance_to(m.poles[i]) < m._crown_r(kind, i) + LETTER_R:
			return false
	# nor under what the walk lays over the way: Festa de Gràcia's E was behind
	# a paper garland
	if m.under_cover(cand, LETTER_R):
		return false
	for w: Rect2 in m.water:
		if m.water_has_point(w, cand):
			return false
	# nor on anything else to be found: Vic's ham lay under its prize
	return _apart(m, cand)


# clear of the prize, the ham, the parcel and where it goes
static func _apart(m: Node2D, at: Vector2) -> bool:
	for p: Vector2 in [m.prize_pos, m.jamon_pos, m.carry_pickup, m.carry_drop]:
		if p.x < INF and at.distance_to(p) < APART:
			return false
	return true


# Whether litter may lie here: not over a letter, the ham or a prize, which it
# is drawn on top of. A bin bag hid the E on La Rambla in the rain.
static func litter_clear(m: Node2D, at: Vector2) -> bool:
	for l: Dictionary in m.word_letters:
		if at.distance_to(l.pos) < APART:
			return false
	return _apart(m, at)


# nor on anybody: PortAventura's E was the balloon seller's face
static func _off_people(m: Node2D, cand: Vector2) -> bool:
	for p: Vector2 in m.standing_people() + m.event_people():
		if cand.distance_to(p) < 40.0:
			return false
	return true


static func _resolve_clear_pos(m: Node2D, base: Vector2) -> Vector2:
	var edges: Vector2 = m.walk_edges(base.y)
	var pad := 35.0
	var min_x := minf(edges.x + pad, edges.y - pad)
	var max_x := maxf(edges.x + pad, edges.y - pad)
	var clamped_x := clampf(base.x, min_x, max_x)
	var pos := Vector2(clamped_x, base.y)

	var candidates: Array[Vector2] = [pos]
	var cx: float = (edges.x + edges.y) * 0.5
	candidates.append(Vector2(cx, base.y))
	for dy in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 110.0, -110.0]:
		var cur_edges: Vector2 = m.walk_edges(base.y + dy)
		var cur_min_x: float = minf(cur_edges.x + pad, cur_edges.y - pad)
		var cur_max_x: float = maxf(cur_edges.x + pad, cur_edges.y - pad)
		var cur_cx: float = (cur_edges.x + cur_edges.y) * 0.5
		var cur_w: float = maxf(cur_max_x - cur_min_x, 40.0)
		for fx in [0.0, -0.32, 0.32, -0.42, 0.42, -0.20, 0.20]:
			var cand_x: float = clampf(cur_cx + cur_w * fx, cur_min_x, cur_max_x)
			candidates.append(Vector2(cand_x, base.y + dy))

	for cand: Vector2 in candidates:
		var cand_edges: Vector2 = m.walk_edges(cand.y)
		if cand.x < cand_edges.x + 20.0 or cand.x > cand_edges.y - 20.0:
			continue
		if _is_clear(m, cand) and not Solids.blocked(m, cand, LETTER_R + 3.0) and _off_people(m, cand):
			return cand

	push_error("Could not find clear position for Tony Hawk item at %s" % base)
	return pos


static func setup_walk(m: Node2D) -> void:
	if m.tutorial_mode:
		m.spell_word = ""
		m.word_letters.clear()
		m.word_letters_collected = 0
		m.jamon_pos = Vector2(INF, INF)
		m.jamon_found = false
		m.clock_target = 180
		return

	m.spell_word = WORD
	m.clock_target = clock_target_for(m.lvl)
	m.jamon_found = false
	m.jamon_pos = Vector2(INF, INF)
	m.word_letters_collected = 0
	m.word_letters.clear()

	var jamon_base: Vector2 = jamon_pos_for(m.lvl)
	m.jamon_pos = _resolve_clear_pos(m, _off_the_line(m, jamon_base))

	var w: String = WORD
	var n: int = w.length()
	var y_start: float = float(m.START_Y) - 450.0
	var y_end: float = float(m.GATE_Y) + 450.0
	var y_span: float = y_end - y_start

	var x_patterns: Array[float] = [0.35, 0.65, 0.45, 0.75, 0.25, 0.55, 0.30, 0.70]

	for i in range(n):
		var frac: float = float(i + 0.5) / float(n)
		var y: float = y_start + y_span * frac
		var edges: Vector2 = m.walk_edges(y)
		var pw: float = maxf(edges.y - edges.x, 80.0)
		var x_frac: float = x_patterns[i % x_patterns.size()]
		var x: float = edges.x + pw * x_frac
		var pos: Vector2 = _resolve_clear_pos(m, Vector2(x, y))
		m.word_letters.append({
			"letter": w.substr(i, 1),
			"index": i,
			"pos": pos,
			"collected": false,
		})


static func tick(m: Node2D, _delta: float) -> void:
	if m.tutorial_mode or m.finished:
		return

	var dog_pos: Vector2 = m.dog.global_position

	# 1. Letter collection (L-E-A-S-H)
	for i in range(m.word_letters.size()):
		var l: Dictionary = m.word_letters[i]
		if not bool(l.collected) and dog_pos.distance_to(l.pos) < 24.0:
			l.collected = true
			m.word_letters_collected += 1
			Sfx.play("pickup")
			# the letter flies up into the word (hud/word_strip.gd)
			if m.word_strip != null:
				m.word_strip.collect(i, l.pos)
			if m.word_letters_collected >= m.word_letters.size():
				m.feed.say(I18n.t("w_spelled_leash"))
				Sfx.play("dare_won")
			m._check_goals()
			m._peek_goals()

	# 2. Secret pernil collection (single payout handled by _credit_goal via _check_goals)
	if not m.jamon_found and m.jamon_pos.x < INF:
		if dog_pos.distance_to(m.jamon_pos) < 26.0:
			m.jamon_found = true
			m.float_text(m.jamon_pos, I18n.t("w_pernil"), Color(1.0, 0.78, 0.28))
			Sfx.play("star")
			m._check_goals()
			m._peek_goals()


static func draw_world(m: Node2D, wc: Object, font: Font, vt: float, vb: float) -> void:
	if m.tutorial_mode:
		return

	# Draw uncollected letters
	for l: Dictionary in m.word_letters:
		if bool(l.collected):
			continue
		var lpos: Vector2 = l.pos
		if lpos.y < vt - 40.0 or lpos.y > vb + 40.0:
			continue
		var bob: float = sin(AnimClock.msec() * 0.005 + float(l.index) * 1.5) * 4.0
		var p: Vector2 = lpos + Vector2(0.0, bob)
		m.contact_shadow(wc, lpos, 13.0, 5.0, 0.22)
		wc.draw_circle(p, LETTER_R, Color(0.62, 0.44, 0.08))
		wc.draw_circle(p, LETTER_R - 1.8, Color(1.0, 0.86, 0.26))
		wc.draw_circle(p + Vector2(-4.0, -4.5), 3.2, Color(1.0, 0.98, 0.72))
	# the letters themselves after every coin: a string flushes the batch
	for l: Dictionary in m.word_letters:
		if bool(l.collected):
			continue
		var lpos: Vector2 = l.pos
		if lpos.y < vt - 40.0 or lpos.y > vb + 40.0:
			continue
		var bob: float = sin(AnimClock.msec() * 0.005 + float(l.index) * 1.5) * 4.0
		var p: Vector2 = lpos + Vector2(0.0, bob)
		m.world_text(wc, Kit.display(), p, Vector2(-20.0, LETTER_PX * 0.36), String(l.letter), 40.0, LETTER_PX, Color(0.22, 0.13, 0.03))

	# Draw secret pernil leg
	if not m.jamon_found and m.jamon_pos.x < INF:
		var jp: Vector2 = m.jamon_pos
		if jp.y >= vt - 40.0 and jp.y <= vb + 40.0:
			var bob_jamon: float = sin(AnimClock.msec() * 0.004) * 3.5
			var cp: Vector2 = jp + Vector2(0.0, bob_jamon)
			m.contact_shadow(wc, jp, 15.0, 6.0, 0.26)
			var glow: float = 0.5 + 0.5 * sin(AnimClock.msec() * 0.006)
			wc.draw_arc(cp, 18.0 + glow * 3.0, 0.0, TAU, 16, Color(1.0, 0.78, 0.25, 0.25 + glow * 0.28), 1.5)

			# Pernil leg: shank tilted at ~30 degrees (hoof up-left, ham bulb down-right)
			var angle: float = -0.52
			var u: Vector2 = Vector2.from_angle(angle)
			var v: Vector2 = Vector2(-u.y, u.x)

			# Bone shank extending to the hoof
			var shank_start: Vector2 = cp - u * 2.0
			var shank_end: Vector2 = cp - u * 13.0
			wc.draw_line(shank_start, shank_end, Color(0.92, 0.90, 0.82), 3.5)

			# Black trotter (peülla negra)
			var hoof_pos: Vector2 = shank_end - u * 2.0
			wc.draw_circle(hoof_pos, 2.5, Color(0.12, 0.12, 0.14))

			# Red butcher ribbon tied around the shank
			var ribbon_pos: Vector2 = cp - u * 7.0
			wc.draw_line(ribbon_pos - v * 2.5, ribbon_pos + v * 2.5, Color(0.85, 0.20, 0.18), 2.0)
			wc.draw_line(ribbon_pos - v * 1.5, ribbon_pos + v * 1.5, Color(0.95, 0.85, 0.25), 1.0)

			# Cured ham meat bulb (teardrop silhouette)
			var bulb_center: Vector2 = cp + u * 4.0
			# Outer cured ham rind (rich deep mahogany)
			var outer_pts: PackedVector2Array = PackedVector2Array([
				shank_start - v * 2.0,
				bulb_center - v * 6.5,
				bulb_center + u * 8.0 - v * 4.0,
				bulb_center + u * 10.0,
				bulb_center + u * 8.0 + v * 4.0,
				bulb_center + v * 6.5,
				shank_start + v * 2.0,
			])
			wc.draw_colored_polygon(outer_pts, Color(0.46, 0.18, 0.12))

			# Inner cured meat slice (ruby red pernil with marbled fat edge)
			var inner_meat: PackedVector2Array = PackedVector2Array([
				bulb_center - u * 2.0 - v * 1.0,
				bulb_center - v * 4.5,
				bulb_center + u * 6.0 - v * 2.5,
				bulb_center + u * 8.0,
				bulb_center + u * 6.0 + v * 2.5,
				bulb_center + v * 4.5,
				bulb_center - u * 2.0 + v * 1.0,
			])
			# Fat layer
			wc.draw_colored_polygon(inner_meat, Color(0.95, 0.92, 0.84))
			# Red meat center
			var meat_pts: PackedVector2Array = PackedVector2Array([
				bulb_center - u * 1.0 - v * 0.8,
				bulb_center - v * 3.5,
				bulb_center + u * 5.0 - v * 1.8,
				bulb_center + u * 6.5,
				bulb_center + u * 5.0 + v * 1.8,
				bulb_center + v * 3.5,
				bulb_center - u * 1.0 + v * 0.8,
			])
			wc.draw_colored_polygon(meat_pts, Color(0.78, 0.22, 0.18))
			# Subtle glossy fat streaks
			wc.draw_line(bulb_center + u * 1.0 - v * 2.0, bulb_center + u * 4.0 - v * 1.0, Color(1.0, 0.96, 0.90, 0.8), 1.0)
			wc.draw_line(bulb_center + u * 2.0 + v * 1.5, bulb_center + u * 5.0 + v * 0.8, Color(1.0, 0.96, 0.90, 0.8), 1.0)
