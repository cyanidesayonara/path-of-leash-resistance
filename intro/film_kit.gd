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
const INK := IntroKit.INK
const UiKit := preload("res://hud/ui_kit.gd")


# Your human and her, their feet at `feet`, walking right; returns her
# position (for the threat to aim at and the card to follow).
static func pair(c: CanvasItem, t_real: float, feet: float, stand := false) -> Vector2:
	var t := Anim.twos(t_real)
	var go := Anim.span(t, BOLT_AT, BOLT_AT + 0.1)
	# your human: an oblivious stroll, phone up, then yanked off after her. She
	# goes first and he stays planted until the leash snaps taut, then he is
	# hauled after her a full leash length behind, the leash long and low
	# between them: being dragged, not walking at her heel
	var hx: float = Anim.k(t, [[0.0, 380.0], [BOLT_AT, 560.0], [BOLT_AT + 0.14, 572.0], [TITLE_AT, 1480.0, "in"]])
	# the snap: a lurch, eyes wide; then hauled along in great bounding hops,
	# his legs running in the air, mouth open, still holding the phone up
	var snap := Anim.span(t_real, BOLT_AT + 0.05, BOLT_AT + 0.14)
	var hop := absf(sin((t_real - BOLT_AT) * 11.0)) * snap
	# oblivious: scrolling, and while it bears down on them he chuckles at
	# something on the screen, shoulders shaking
	var laugh := Anim.span(t_real, 2.7, 2.8) * (1.0 - Anim.span(t_real, 3.55, 3.7)) * (1.0 - go)
	# the snap whips his head back and flings the phone arm up overhead, then
	# he is hauled along with it waving there, head craning after her
	var whip := snap * (1.0 - Anim.span(t_real, BOLT_AT + 0.2, BOLT_AT + 0.4))
	var hpose := {
		"scroll": t_real * 1.3,
		"stride": t_real * 8.0 + go * (t_real - BOLT_AT) * 14.0, "stride_amp": 0.6 * (1.0 - go) + 1.3 * go,
		"phone": 1.0, "glow": 0.5 * (1.0 - snap), "reach": 0.4 + 0.6 * go,
		"lean": 0.55 * go + 0.18 * snap * (1.0 - hop), "lift": 0.15 * go + 0.45 * hop,
		"head": 0.3 * go - 0.12 * laugh * absf(sin(t_real * 16.0)) - 0.6 * whip,
		"mouth": maxf(go * (0.7 + 0.3 * absf(sin(t_real * 9.0))), laugh * (0.25 + 0.3 * absf(sin(t_real * 16.0)))),
		"phone_jolt": go * (1.0 - 0.5 * snap),
		"flail": snap * (0.92 + 0.08 * sin((t_real - BOLT_AT) * 9.0)),
	}
	var hsq := Vector2.ONE.lerp(Vector2(1.08, 0.94), go).lerp(Vector2(0.92, 1.08), whip * (1.0 - hop))
	var hop_y := hop * 26.0
	if stand:
		hx = Anim.k(t, [[0.0, 380.0], [BOLT_AT, 560.0], [BOLT_AT + 0.16, 600.0, "snap"], [TITLE_AT, 600.0]])
		hpose = {
			"stride": t_real * 8.0, "stride_amp": 0.6 * (1.0 - go), "phone": 1.0, "glow": 0.5,
			"reach": 0.4 + 0.3 * go, "lean": -0.25 * go, "phone_jolt": go,
		}
		hsq = Vector2.ONE
	var hop_y_used := 0.0 if stand else hop_y
	var hand := IntroKit.human(c, Vector2(hx, feet - hop_y_used), S, 1.0, hsq, hpose, 0.0, feet)
	# her: trotting ahead, stopped by the sound, looking back at it, the
	# stare, and the spin and dig into the bolt
	var mx: float = Anim.k(t, [[0.0, 600.0], [1.35, 720.0, "out"], [BOLT_AT, 720.0], [BOLT_AT + 0.14, 900.0, "out"],
		[TITLE_AT, 2000.0, "in"]])
	if stand:
		mx = Anim.k(t, [[0.0, 600.0], [1.35, 720.0, "out"], [BOLT_AT, 720.0], [BOLT_AT + 0.22, 400.0, "out"],
			[TITLE_AT, 390.0]])
	var trot := 1.0 - Anim.span(t, 1.2, 1.4)
	var look := Anim.span(t, LOOK_AT, LOOK_AT + 0.15) * (1.0 - Anim.span(t, CROUCH_AT - 0.1, CROUCH_AT))
	var crouch := Anim.span(t, CROUCH_AT, CROUCH_AT + 0.35) * (1.0 - go)
	var stare := Anim.span(t, STARE_AT, STARE_AT + 0.2) * (1.0 - Anim.span(t, CROUCH_AT - 0.1, CROUCH_AT))
	var pose := {
		"lean": 0.22 * crouch + 0.12 * go,
		"crouch": crouch,
		"head_up": Anim.k(t, [[HEAR_AT, 0.0], [HEAR_AT + 0.2, 0.7, "out"], [STARE_AT, 0.5], [STARE_AT + 0.2, 0.2, "io"]]),
		# trotting, then at full gallop: forelegs reaching as the hind legs push
		"reach": sin(t_real * 14.0) * 0.6 * trot + go * (0.35 + 0.65 * sin(t_real * 22.0)),
		"push": -sin(t_real * 14.0) * 0.6 * trot + 0.4 * crouch + go * (0.45 - 0.55 * sin(t_real * 22.0)),
		"ear": Anim.k(t, [[HEAR_AT, 0.0], [HEAR_AT + 0.15, 1.1, "snap"], [STARE_AT, 0.9], [STARE_AT + 0.1, 1.3, "snap"],
			[CROUCH_AT, -0.4, "out"], [BOLT_AT, -0.4], [BOLT_AT + 0.1, 1.2, "snap"]]),
		"tail": sin(t_real * 14.0) * 0.4 * (1.0 - Anim.span(t, HEAR_AT, HEAR_AT + 0.2)) - 0.5 * stare,
		"mouth": 0.6 * stare + 0.8 * go,
		"brow": 1.0 * stare - 1.0 * crouch,
	}
	var face := -1.0 if look > 0.5 else 1.0
	# standing her ground she squares up to it through the crouch: turning
	# away there read as fleeing, then spinning back to charge
	if stand and t > LOOK_AT + 0.08:
		face = -1.0
	var barking := stand and t > BOLT_AT
	if barking:
		# planted between him and it, low, hackles and tail up, barking
		face = -1.0
		var yap := absf(sin(t_real * 12.0))
		pose["crouch"] = 0.6
		pose["lean"] = 0.25
		pose["reach"] = 0.3
		pose["push"] = 0.5
		pose["ear"] = 1.2
		pose["brow"] = 1.0
		pose["tail"] = 0.7
		pose["mouth"] = 0.4 + 0.5 * yap
	var sq := Anim.squash(Anim.k(t, [[HEAR_AT, 1.0], [HEAR_AT + 0.15, 1.15, "snap"], [LOOK_AT, 1.0, "io"],
		[CROUCH_AT, 1.0], [CROUCH_AT + 0.35, 0.8, "io"], [BOLT_AT, 0.8], [BOLT_AT + 0.08, 1.35, "snap"]]))
	var bound := 0.0
	if t > BOLT_AT + 0.05:
		# stretched at full reach, bunched as the hind legs come through
		var g := sin(t_real * 22.0)
		sq = Vector2(1.1, 0.92) if stand else Vector2(1.22 + 0.14 * g, 0.86 - 0.08 * g)
		if not stand:
			bound = maxf(0.0, -g) * 18.0
	var mpos := Vector2(mx, feet - bound) + Anim.boil(t_real, 2.0, 0.5)
	var m := IntroKit.millie(c, mpos, S * 0.95, face, sq, pose, feet)
	IntroKit.leash(c, m["ring"], hand, Anim.k(t, [[0.0, 46.0], [BOLT_AT, 40.0], [BOLT_AT + 0.08, 0.0, "snap"]]))
	# the startle: a jolt of lines over her head
	var jolt := Anim.span(t, HEAR_AT, HEAR_AT + 0.3)
	if jolt > 0.0 and jolt < 1.0:
		_jolt(c, mpos + Vector2(10.0 * face, -120.0), jolt)
	if barking:
		# the barks, thrown at it in bursts
		var f := fposmod(t_real * 2.0, 1.0)
		for k in range(3):
			var d := Vector2.from_angle(PI + (float(k) - 1.0) * 0.4)
			var o := mpos + Vector2(-150.0, -110.0)
			c.draw_line(o + d * (10.0 + f * 40.0), o + d * (36.0 + f * 50.0), Color(INK, 1.0 - f), 5.0)
	elif t > BOLT_AT:
		IntroKit.speed_lines(c, mpos + Vector2(-60, -60), Vector2.RIGHT, 170.0)
		IntroKit.speed_lines(c, Vector2(hx, feet - 150.0), Vector2.RIGHT, 120.0, 3)
	return mpos


# a startle: three short strokes fanned over her head
static func _jolt(c: CanvasItem, at: Vector2, f: float) -> void:
	var a := 1.0 - f
	for k in range(3):
		var d := Vector2.from_angle(-PI * 0.5 + (float(k) - 1.0) * 0.55)
		c.draw_line(at + d * (14.0 + f * 10.0), at + d * (34.0 + f * 16.0), Color(INK, a), 4.0)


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
