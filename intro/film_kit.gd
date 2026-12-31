class_name FilmKit
extends RefCounted

# What every chase film shares (intro/film_*.gd, played by
# intro/film_player.gd): one grammar, so each reads as the telegraph to run.
# The two of them heading home side on, your human on the phone; at HEAR_AT
# she hears it (ears up, a jolt over her head) and stops; at LOOK_AT she
# turns to look back at it; at STARE_AT the camera is on her stare; she
# crouches and at BOLT_AT digs in and goes, the leash snapping taut and your
# human yanked off after her; at TITLE_AT the card slams in. Each film draws
# its own place and threat around pair(), and its own camera on these beats.
# The finale's film stands instead of bolting (pair's `stand`): at BOLT_AT she
# dashes back past your human and plants herself between him and it, barking,
# and he is jerked to a stop, still on the phone.

const HEAR_AT := 1.3
const LOOK_AT := 1.6
const STARE_AT := 3.9
const CROUCH_AT := 4.4
const BOLT_AT := 4.85
const TITLE_AT := 5.55
const LENGTH := 6.6
const S := 1.45                  # the pair's scale
const H_FROM := 300.0            # where each of them is as the film opens
const H_STOP := 510.0            # and where your human stops to read
const M_FROM := 538.0
const H_AMP := 0.7               # the stroll's stride
const STRAP := 262.0             # the leash's length
const HAUL := 392.0              # and how far behind her that has them
const INK := IntroKit.INK
const UiKit := preload("res://hud/ui_kit.gd")


# Your human and her, their feet at `feet`, walking right; returns her
# position (for the threat to aim at and the card to follow). Everything moves
# on every frame and every step is taken by the ground covered: held poses on a
# sliding body read as cut-outs pushed along.
static func pair(c: CanvasItem, t: float, feet: float, stand := false) -> Vector2:
	var go := Anim.span(t, BOLT_AT, BOLT_AT + 0.1)
	var mx: float = Anim.k(t, [[0.0, M_FROM], [HEAR_AT, 708.0, "lin"], [HEAR_AT + 0.15, 720.0, "out"], [BOLT_AT - 0.2, 720.0],
		[BOLT_AT - 0.02, 702.0, "io"], [BOLT_AT + 0.14, 900.0, "in"], [TITLE_AT, 2000.0, "in"]])
	if stand:
		mx = Anim.k(t, [[0.0, M_FROM], [HEAR_AT, 708.0, "lin"], [HEAR_AT + 0.15, 720.0, "out"], [BOLT_AT - 0.2, 720.0],
			[BOLT_AT - 0.02, 736.0, "io"], [BOLT_AT + 0.3, 400.0, "out"], [TITLE_AT, 390.0]])
	# your human: an oblivious stroll, slowing to a stop as the page gets good,
	# then yanked off after her. She goes first and they stay planted until the
	# leash snaps taut, then they are hauled after her a full leash length
	# behind: being dragged, not walking at her heel
	var hx: float = _human_x(t, 0.0)
	# the snap: a lurch, eyes wide; then hauled along in great bounding hops,
	# their legs running in the air, mouth open, still holding the phone up
	var snap := Anim.span(t, BOLT_AT + 0.05, BOLT_AT + 0.14)
	var hop := absf(sin((t - BOLT_AT) * 11.0)) * snap
	# oblivious: scrolling, and while it bears down on them they chuckle at
	# something on the screen, shoulders shaking
	var laugh := Anim.span(t, 2.7, 2.8) * (1.0 - Anim.span(t, 3.55, 3.7)) * (1.0 - go)
	# the snap whips the head back and flings the phone arm up overhead, then
	# they are hauled along with it waving there, head craning after her
	var whip := snap * (1.0 - Anim.span(t, BOLT_AT + 0.2, BOLT_AT + 0.4))
	var strolling := 1.0 - Anim.span(t, 1.35, 1.8)
	# stood reading, the weight goes from one hip to the other
	var sway := sin(t * 1.7) * (1.0 - strolling) * (1.0 - go)
	var hpose := {
		"scroll": t * 1.3,
		"stride": (minf(hx, H_STOP) - H_FROM) / (2.0 * HumanSide.STEP * H_AMP * S) * TAU + go * (t - BOLT_AT) * 22.0,
		"stride_amp": H_AMP * strolling * (1.0 - go) + 1.3 * go,
		"phone": 1.0, "glow": 0.5 * (1.0 - snap), "reach": 0.4 + 0.6 * go,
		"lean": 0.55 * go + 0.18 * snap * (1.0 - hop) + 0.025 * sway - 0.05 * laugh, "lift": 0.15 * go + 0.45 * hop,
		"head": 0.3 * go - 0.12 * laugh * absf(sin(t * 16.0)) - 0.6 * whip + 0.04 * sway,
		"mouth": maxf(go * (0.7 + 0.3 * absf(sin(t * 9.0))), laugh * (0.25 + 0.3 * absf(sin(t * 16.0)))),
		"phone_jolt": go * (1.0 - 0.5 * snap),
		"flail": snap * (0.92 + 0.08 * sin((t - BOLT_AT) * 9.0)),
		"blink": 1.0 if fposmod(t, 2.3) > 2.2 else 0.0,
	}
	var hsq := Vector2.ONE.lerp(Vector2(1.08, 0.94), go).lerp(Vector2(0.92, 1.08), whip * (1.0 - hop))
	var hop_y := hop * 26.0
	if stand:
		hx = _human_x(t, 50.0) + 40.0 * Anim.curve("snap", Anim.span(t, BOLT_AT, BOLT_AT + 0.16))
		# jerked round after her, then rocking back onto the heels
		var rock := Anim.span(t, BOLT_AT + 0.05, BOLT_AT + 0.45)
		hpose["stride_amp"] = H_AMP * strolling
		hpose["stride"] = (_human_x(t, 0.0) - H_FROM) / (2.0 * HumanSide.STEP * H_AMP * S) * TAU
		hpose["glow"] = 0.5
		hpose["reach"] = 0.4 + 0.3 * go
		hpose["lean"] = 0.025 * sway - 0.05 * laugh + go * (-0.25 + 0.12 * sin(rock * TAU) * (1.0 - rock))
		hpose["lift"] = 0.0
		hpose["head"] = -0.12 * laugh * absf(sin(t * 16.0)) + 0.04 * sway
		hpose["mouth"] = laugh * (0.25 + 0.3 * absf(sin(t * 16.0)))
		hpose["phone_jolt"] = go
		hpose["flail"] = 0.0
		hsq = Vector2.ONE
		hop_y = 0.0
	if not stand:
		# hauled: never further behind her than the leash lets them be
		hx = maxf(hx + 14.0 * go, mx - HAUL * Anim.k(t, [[BOLT_AT, 1.0], [TITLE_AT, 1.12]]))
	var hand := IntroKit.human(c, Vector2(hx, feet - hop_y), S, 1.0, hsq, hpose, 0.0, feet)
	# her: trotting ahead, stopped by the sound, looking back at it, the
	# stare, drawn back onto her haunches, and gone
	var ms := S * 0.95
	var wind := Anim.span(t, BOLT_AT - 0.2, BOLT_AT - 0.02)
	var trot := 1.0 - Anim.span(t, HEAR_AT, HEAR_AT + 0.12)
	var crouch := Anim.span(t, CROUCH_AT, CROUCH_AT + 0.3) * (1.0 - go)
	var stare := Anim.span(t, STARE_AT, STARE_AT + 0.2) * (1.0 - Anim.span(t, CROUCH_AT - 0.1, CROUCH_AT))
	var looking := Anim.span(t, LOOK_AT + 0.16, LOOK_AT + 0.3) * (1.0 - Anim.span(t, CROUCH_AT - 0.1, CROUCH_AT))
	var charge := go
	if stand:
		charge = go * (1.0 - Anim.span(t, BOLT_AT + 0.2, BOLT_AT + 0.32))
	var pose := {
		"gait": trot, "gallop": charge, "phase": (mx - M_FROM) / (MillieSide.TROT * ms * _dog_scale(c)) * TAU,
		# her weight comes back off what she sees, then goes down over her paws
		"lean": 0.2 * crouch - 0.1 * looking - 0.05 * stare,
		"crouch": maxf(crouch, 0.35 * stare),
		"head_up": Anim.k(t, [[HEAR_AT, 0.0], [HEAR_AT + 0.2, 0.7, "back"], [STARE_AT, 0.5], [STARE_AT + 0.2, 0.2, "io"],
			[CROUCH_AT, 0.2], [CROUCH_AT + 0.3, 0.1, "io"]]),
		"reach": -0.3 * looking + 0.35 * crouch,
		"push": 0.35 * crouch - 0.25 * looking + 0.3 * wind * (1.0 - go),
		"ear": Anim.k(t, [[HEAR_AT, 0.05 * sin(t * 11.0) * trot], [HEAR_AT + 0.15, 1.1, "snap"], [STARE_AT, 0.9], [STARE_AT + 0.1, 1.3, "snap"],
			[CROUCH_AT, -0.4, "out"], [BOLT_AT, -0.4], [BOLT_AT + 0.1, 0.5, "snap"]]),
		"tail": sin(t * 14.0) * 0.4 * (1.0 - Anim.span(t, HEAR_AT, HEAR_AT + 0.2)) - 0.5 * stare - 0.35 * crouch
			+ 0.05 * sin(t * 3.0),
		"mouth": 0.6 * stare + 0.8 * go,
		"brow": 1.0 * stare - 1.0 * crouch,
		"blink": 1.0 if absf(t - 2.45) < 0.05 or absf(t - 3.3) < 0.05 else 0.0,
	}
	var sq := Anim.squash(Anim.k(t, [[HEAR_AT, 1.0], [HEAR_AT + 0.06, 0.92, "out"], [HEAR_AT + 0.18, 1.15, "snap"], [LOOK_AT, 1.0, "io"],
		[STARE_AT, 1.0], [STARE_AT + 0.08, 1.08, "snap"], [STARE_AT + 0.25, 1.0, "io"], [CROUCH_AT, 1.0],
		[CROUCH_AT + 0.3, 0.9, "io"], [BOLT_AT - 0.02, 0.84, "io"], [BOLT_AT + 0.08, 1.0, "snap"]]))
	# breathing: quick once she has seen it
	sq.y *= 1.0 + sin(t * (5.0 + 13.0 * looking)) * 0.008 * (1.0 - trot) * (1.0 - go)
	# she turns through her own width, not from one frame to the next
	var face := 1.0
	var turned := _turn(t, LOOK_AT)
	if stand:
		# standing her ground she squares up to it through the crouch: turning
		# away there read as fleeing, then spinning back to charge
		face = turned
	else:
		face = turned if t < 3.0 else -_turn(t, CROUCH_AT - 0.14)
	sq.x *= maxf(0.3, absf(face))
	face = -1.0 if face < 0.0 else 1.0
	var bark := Anim.span(t, BOLT_AT + 0.24, BOLT_AT + 0.36) if stand else 0.0
	if bark > 0.0:
		# planted between them and it, low, hackles and tail up, barking
		var yap := absf(sin(t * 12.0)) * bark
		pose["crouch"] = 0.6 * bark
		pose["lean"] = 0.25 * bark - 0.12 * yap
		pose["reach"] = 0.5 * bark
		pose["push"] = 0.5 * bark
		pose["ear"] = 0.6
		pose["brow"] = 1.0
		pose["tail"] = 0.7
		pose["head_up"] = 0.1 + 0.35 * yap
		pose["mouth"] = 0.2 + 0.8 * yap
		sq *= Vector2(1.0 - 0.04 * yap, 1.0 + 0.05 * yap)
	var bound := 0.0
	if charge > 0.0:
		# off the hind legs first, so she leaves the ground stretched right out;
		# the bounds are slower than the ground goes by, or they are a blur
		var ph := (0.18 + (t - BOLT_AT) * 3.3) * TAU
		var b := MillieSide.bound(ph)
		pose["phase"] = ph
		pose["ear"] = 0.35 - 0.35 * b.x
		pose["tail"] = 0.25 - 0.3 * b.x
		sq = sq.lerp(Vector2(1.06 + 0.16 * b.x, 0.98 - 0.1 * b.x), charge)
		bound = b.y * 20.0 * charge
	# trembling at the stare, and a wriggle of the haunches before she goes
	mx += sin(t * 70.0) * 1.3 * stare + sin(t * 34.0) * 2.0 * crouch * (1.0 - wind)
	var mpos := Vector2(mx, feet - bound)
	# the ground she tore up as she went
	if t > BOLT_AT:
		var from := 736.0 if stand else 690.0
		var away := 1.0 if stand else -1.0
		for k in range(4):
			var f := Anim.span(t, BOLT_AT + float(k) * 0.05, BOLT_AT + 0.45 + float(k) * 0.07)
			if f > 0.0 and f < 1.0:
				IntroKit.puff(c, Vector2(from + away * (f * 60.0 + float(k) * -34.0), feet - 8.0 - f * (22.0 + float(k % 2) * 16.0)),
					13.0 + float(k % 3) * 5.0, 1.0 - f)
		if not stand:
			IntroKit.speed_lines(c, mpos + Vector2(-60, -60), Vector2.RIGHT, 170.0)
			IntroKit.speed_lines(c, Vector2(hx, feet - 150.0), Vector2.RIGHT, 120.0, 3)
	var m := IntroKit.millie(c, mpos, ms, face, sq, pose, feet)
	IntroKit.strap(c, m["ring"], hand, STRAP, feet)
	# the startle: a jolt of lines over her head
	var jolt := Anim.span(t, HEAR_AT, HEAR_AT + 0.3)
	if jolt > 0.0 and jolt < 1.0:
		_jolt(c, mpos + Vector2(70.0, -165.0), jolt)
	if bark > 0.5:
		# the barks, thrown at it in bursts
		var f := fposmod(t * 12.0 / PI, 1.0)
		for k in range(3):
			var d := Vector2.from_angle(PI + (float(k) - 1.0) * 0.4)
			var o := mpos + Vector2(-150.0, -110.0)
			c.draw_line(o + d * (10.0 + f * 40.0), o + d * (36.0 + f * 50.0), Color(INK, 1.0 - f), 5.0)
	return mpos


static func _human_x(t: float, on: float) -> float:
	return Anim.k(t, [[0.0, H_FROM], [1.3, H_STOP - 30.0, "lin"], [1.75, H_STOP, "out"]]) + on


# 1 facing right, -1 facing left, through nothing in between: her width as
# she turns away from the right, over a seventh of a second from `at`
static func _turn(t: float, at: float) -> float:
	return cos(Anim.span(t, at, at + 0.14) * PI)


static func _dog_scale(c: CanvasItem) -> float:
	var g: Node = c.get_node_or_null("/root/Game")
	return MillieSide.breed_scale(MillieSide.breed_id_of(str(g.dog) if g != null and g.get("dog") != null else ""))


# a startle: three short strokes fanned over her head
static func _jolt(c: CanvasItem, at: Vector2, f: float) -> void:
	var a := 1.0 - f
	for k in range(3):
		var d := Vector2.from_angle(-PI * 0.5 + (float(k) - 1.0) * 0.55)
		c.draw_line(at + d * (14.0 + f * 10.0), at + d * (34.0 + f * 16.0), Color(INK, a), 4.0)


# The card's backdrop over its own colours: rays turning slowly out of whoever
# is on it (`at`), and printer's dots coming up from the foot and in from the
# top corner, as on a comic's page. A bare gradient behind a word reads as a
# slide with a title on it.
static func rays(c: CanvasItem, t: float, at: Vector2) -> void:
	var turn := (t - TITLE_AT) * 0.10
	c.draw_mesh(IntroScenery._mesh(["rays"], func(b: SceneWalkies.Tris) -> void:
		for i in range(11):
			var a0 := (float(i) - 0.27) / 11.0 * TAU
			var a1 := (float(i) + 0.27) / 11.0 * TAU
			var d0 := Vector2.from_angle(a0)
			var d1 := Vector2.from_angle(a1)
			var near := Color(1.0, 0.98, 0.90, 0.34)
			var far := Color(1.0, 0.98, 0.90, 0.05)
			b.quad4(d0 * 60.0, d1 * 60.0, d1 * 1500.0, d0 * 1500.0, near, near, far, far)), null, Transform2D(turn, at))
	c.draw_mesh(IntroScenery._mesh(["dots"], func(b: SceneWalkies.Tris) -> void:
		for row in range(10):
			for i in range(48):
				var x := -160.0 + float(i) * 36.0 + (18.0 if row % 2 == 1 else 0.0)
				var r := 13.0 - float(row) * 1.25
				b.oval(Vector2(x, 740.0 - float(row) * 31.0), Vector2(r, r), Color(0.10, 0.05, 0.16, 0.13), 12)
		for row in range(7):
			for i in range(16 - row * 2):
				var r := 10.5 - float(row) * 1.0 - float(i) * 0.42
				if r > 1.0:
					b.oval(Vector2(1330.0 - float(i) * 36.0 - (18.0 if row % 2 == 1 else 0.0), -14.0 + float(row) * 31.0), Vector2(r, r), Color(1.0, 0.98, 0.90, 0.20), 12)), null)


# A phone's flash going off, `f` from 0 to 1 through it: light spilling round
# it and a star at the lens, its points shrinking back. With flashes turned
# off in the settings, a small glint.
static func photo_flash(c: CanvasItem, at: Vector2, f: float) -> void:
	var ml := Engine.get_main_loop()
	var gm: Node = ml.root.get_node_or_null("Game") if ml is SceneTree else null
	var full := gm == null or bool(gm.flashes)
	var a := (1.0 - f) * (1.0 - f)
	if full:
		IntroScenery.glow(c, at, 300.0, Color(1.0, 0.98, 0.88, 0.75 * a))
	var r := (130.0 if full else 46.0) * (1.0 - f * 0.7)
	var star := PackedVector2Array()
	for i in range(16):
		var reach := 0.07
		if i % 4 == 0:
			reach = 1.0
		elif i % 4 == 2:
			reach = 0.42
		star.append(at + Vector2.from_angle(TAU * float(i) / 16.0 + 0.2) * r * reach)
	c.draw_colored_polygon(star, Color(1.0, 1.0, 0.96, clampf(a * 2.0, 0.0, 1.0)))


# How high a plinth's top is seen from: its top face is this deep on screen,
# and what stands on it stands in the middle of it.
const TOP_DEEP := 18.0


# A plinth `w` wide about `x`, its top edge at `top`, as a floor (see shadow).
static func plinth_floor(x: float, top: float, w: float) -> Array:
	return [x - w * 0.5, x + w * 0.5, top + TOP_DEEP * 0.5, top + TOP_DEEP * 0.5, TOP_DEEP * 0.45]


static func ground_floor(feet: float) -> Array:
	return [-9000.0, 9000.0, feet, feet, 40.0]


# The shadow of something `half` wide with its feet at `at`, laid on what is
# really under it: each `floors` entry is [left, right, its height at the left,
# at the right, half its depth on screen]. Where a plinth ends the shadow goes
# down to the ground, and the higher the feet the fainter. Everything that can
# stand on or come off a plinth uses this: an ellipse pinned to the feet hung in
# the air past the plinth's edge.
static func shadow(c: CanvasItem, at: Vector2, half: float, floors: Array, dark := 0.55, tall := 17.0) -> void:
	for s: Array in shadow_strips(at, half, floors):
		var u0: float = (float(s[0]) - at.x) / half
		var u1: float = (float(s[1]) - at.x) / half
		var h := minf(tall, float(s[4]))
		var h0 := h * sqrt(maxf(0.0, 1.0 - u0 * u0))
		var h1 := h * sqrt(maxf(0.0, 1.0 - u1 * u1))
		var a: float = dark * float(s[5])
		var mid := Color(0.05, 0.04, 0.08, a)
		var rim := Color(mid, 0.0)
		var m0 := Vector2(s[0], s[2])
		var m1 := Vector2(s[1], s[3])
		var c0 := Color(mid, a * clampf((1.0 - absf(u0)) * 2.6, 0.0, 1.0))
		var c1 := Color(mid, a * clampf((1.0 - absf(u1)) * 2.6, 0.0, 1.0))
		for side: float in [-1.0, 1.0]:
			var pts := PackedVector2Array([m0, m1, m1 + Vector2(0.0, h1 * side), m0 + Vector2(0.0, h0 * side)])
			if h0 > 0.01 and h1 > 0.01:
				c.draw_polygon(pts, PackedColorArray([c0, c1, rim, rim]))


# Where that shadow falls: [left, right, height at the left, at the right, half
# its depth, how strong], one for each piece of it.
static func shadow_strips(at: Vector2, half: float, floors: Array) -> Array:
	var cuts: Array = [at.x - half * 0.999, at.x + half * 0.999]
	for i in range(1, 12):
		cuts.append(at.x + half * cos(PI * float(i) / 12.0))
	for f: Array in floors:
		for e: float in [float(f[0]), float(f[1])]:
			if absf(e - at.x) < half:
				cuts.append(e)
	cuts.sort()
	var out: Array = []
	for i in range(cuts.size() - 1):
		var x0: float = cuts[i]
		var x1: float = cuts[i + 1]
		if x1 - x0 < 0.01:
			continue
		var x := (x0 + x1) * 0.5
		var best: Array = []
		var best_y := INF
		for f: Array in floors:
			if x < float(f[0]) or x > float(f[1]):
				continue
			var y := lerpf(f[2], f[3], (x - float(f[0])) / (float(f[1]) - float(f[0])))
			# the highest thing that is not over the feet; a sloping floor is
			# under them where they are
			var under := lerpf(f[2], f[3], clampf((at.x - float(f[0])) / (float(f[1]) - float(f[0])), 0.0, 1.0))
			if under > at.y - 14.0 and y < best_y:
				best_y = y
				best = f
		if best.is_empty():
			continue
		var w := float(best[1]) - float(best[0])
		out.append([x0, x1, lerpf(best[2], best[3], (x0 - float(best[0])) / w), lerpf(best[2], best[3], (x1 - float(best[0])) / w),
			best[4], clampf(1.0 - (best_y - at.y) / 420.0, 0.22, 1.0)])
	return out


# the card's word, slammed in big and settling, with a ring of dust under it
static func slam(c: CanvasItem, t: float, word: String, centre: Vector2) -> void:
	var px := int(190.0 * (1.0 + 0.4 * (1.0 - Anim.span(t, TITLE_AT, TITLE_AT + 0.18))))
	# a band of trencadis under the word, the menus' own, sliding in with it
	var bw := UiKit.display().get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 190).x + 80.0
	var band := Anim.span(t, TITLE_AT + 0.05, TITLE_AT + 0.3)
	if band > 0.0:
		c.draw_set_transform(centre, -0.06, Vector2.ONE)
		var br := Rect2(-bw * 0.5, 96.0, bw * band, 18.0)
		c.draw_rect(br.grow(4.0), IntroTitle.INK)
		UiKit.mosaic(c, br, 0)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	IntroTitle.word(c, word, centre, px, -0.06)
	for k in range(6):
		var a := float(k) / 5.0 * PI
		var f := Anim.span(t, TITLE_AT + 0.1, TITLE_AT + 0.7)
		if f > 0.0 and f < 1.0:
			IntroKit.puff(c, centre + Vector2(0, 80) + Vector2(cos(a) * (280.0 + f * 120.0), sin(a) * 26.0 + 40.0),
				18.0 * (1.0 - f), 1.0 - f)


# the shake as the card lands
static func card_camera(t: float) -> Array:
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	if _gm != null and not bool(_gm.screen_shake):
		return [Vector2(640, 360), 1.0]
	var k := 1.0 - Anim.span(t, TITLE_AT, TITLE_AT + 0.3)
	return [Vector2(640, 360) + Vector2(sin(t * 91.0), sin(t * 67.0)) * 9.0 * k * k, 1.0]


# the fade in from the walk and the white flash into the card
static func fades(c: CanvasItem, t_real: float) -> void:
	IntroKit.fade(c, 1.0 - Anim.span(t_real, 0.0, 0.35))
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	var card_col := Color(1.0, 0.95, 0.85) if flashes_on else Color(0.06, 0.07, 0.14)
	IntroKit.fade(c, Anim.span(t_real, TITLE_AT - 0.15, TITLE_AT), card_col)
