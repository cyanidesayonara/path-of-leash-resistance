class_name SceneHome
extends RefCounted

# Epilogue short: "Back on the Sofa".
# The narrative bookend to the opening film ("Walkies?", intro/scene_walkies.gd).
# Returning home from a walk: the door opens, Millie and her human come in,
# Millie hops up and hangs the leash loop back on the hook, human collapses
# onto the sofa with a sigh and puts the phone away, and Millie hops up to
# curl up asleep next to them in the afternoon sun.
#
# Reuses the living room, sofa, window light, and puppet rigs from SceneWalkies.

const LENGTH := 8.5
const S := 1.6                 # character scale
const MS := 1.52               # Millie's scale
const FLOOR := 610.0
const SOFA_X := 380.0
const DOOR := Rect2(1060, 250, 150, 360)
const HOOK := Vector2(1010, 320)
const LEASH_LEN := 300.0
const CARRY_LEN := 120.0
const HUNG_AT := 2.4           # she lets go of it on the hook
const WALK_AMP := 0.75         # your human's stride walking in
const DoorIris := preload("res://hud/door_iris.gd")
# the film opens from its own door, as the street closed on the walk's door
const IRIS_OPEN := 0.7
# Tofu, when you brought her home: she beat you in and is curled along the
# top of the sofa's back, at the characters' scale, facing the room
const TOFU_AT := Vector2(SOFA_X - 84.0, FLOOR - 226.0)
const TOFU_S := 1.55
# the walk's own Tofu (TOFU_COAT in entities/tofu.gd): a dilute calico
const TOFU_BASE := Color(0.95, 0.93, 0.90)
const TOFU_PATCH := Color(0.80, 0.56, 0.36)
const TOFU_STRIPE := Color(0.43, 0.41, 0.41)
const TOFU_EYE := Color(0.74, 0.82, 0.34)

static var tofu := false


static func camera(t: float) -> Array:
	var cx: float = Anim.k(t, [[0.0, 800.0], [2.0, 760.0, "io"], [4.0, 530.0, "io"], [6.5, 490.0, "io"]])
	var cy: float = Anim.k(t, [[0.0, 435.0], [4.5, 450.0, "io"]])
	var z: float = Anim.k(t, [[0.0, 1.15], [2.5, 1.18, "io"], [5.0, 1.32, "io"]])
	return [Vector2(cx, cy), z]


static func draw(c: CanvasItem, t: float) -> void:
	# 1. Door opening and closing as they enter
	var door_open: float = Anim.k(t, [
		[0.0, 0.0], [0.35, 1.05, "out"], [0.8, 0.95, "io"],
		[1.4, 0.95], [2.2, 0.0, "io"]
	])
	SceneWalkies._room(c, t, door_open)
	SceneWalkies._dressing(c)

	# ---------------------------------------------------------------- Millie
	# Positions & timings
	# 0.0..1.8: Trot in from doorway (1160 -> 840), mouth holding leash loop
	# 1.8..2.2: Turn to face hook (face: -1 -> 1)
	# 2.2..2.8: Jump up to hook, hang loop, land with dust puffs
	# 2.8..3.4: Turn towards sofa (face: 1 -> -1)
	# 3.4..5.0: Trot across floorboards toward sofa (840 -> 520)
	# 5.0..5.6: Jump onto sofa cushion (520, FLOOR -> SOFA_X + 90, FLOOR - 108)
	# 5.6..8.5: Turn, curl up, rest chin, sleep
	var mx: float = Anim.k(t, [
		[0.0, 1160.0], [1.7, 860.0, "io"], [2.1, 980.0, "io"],
		[2.2, 980.0], [2.7, 980.0], [3.2, 940.0, "io"],
		[3.4, 940.0], [4.9, 520.0, "io"], [5.5, SOFA_X + 90.0, "io"]
	])

	var face_raw: float = Anim.k(t, [
		[0.0, -1.0], [1.75, -1.0], [2.05, 1.0, "io"],
		[2.8, 1.0], [3.1, -1.0, "io"],
		[5.7, -1.0], [6.0, 1.0, "io"], [6.3, -1.0, "io"]
	])
	var face := signf(face_raw) * maxf(absf(face_raw), 0.75) if face_raw != 0.0 else -0.75
	var turn_dip := maxf(1.0 - absf(face_raw), 0.0)

	var trot: float = Anim.span(t, 0.1, 0.3) * (1.0 - Anim.span(t, 1.5, 1.7)) \
		+ Anim.span(t, 3.4, 3.6) * (1.0 - Anim.span(t, 4.7, 4.9))

	var air_hook: float = Anim.span(t, 2.25, 2.45) * (1.0 - Anim.span(t, 2.45, 2.68))
	var air_sofa: float = Anim.span(t, 5.0, 5.25) * (1.0 - Anim.span(t, 5.25, 5.55))
	var on_sofa: float = Anim.span(t, 5.5, 5.8)
	var curled: float = Anim.span(t, 6.3, 7.0)

	var pose := {
		"sit": clampf(on_sofa * 0.5 + curled * 0.5, 0.0, 1.0),
		"gait": trot,
		"phase": mx * TAU / (56.0 * MS),
		"crouch": maxf(curled * 0.65, 0.3 * turn_dip),
		"lean": float(Anim.k(t, [
			[2.2, 0.0], [2.4, -0.45, "out"], [2.65, 0.25, "io"], [2.8, 0.0, "io"],
			[5.0, -0.3], [5.3, 0.2], [5.6, 0.0]
		])) - 0.15 * curled,
		"push": air_hook * 0.7 + air_sofa * 0.8,
		"reach": air_hook * 0.7 + air_sofa * 0.8,
		"head_up": float(Anim.k(t, [
			[0.0, 0.2], [1.7, 0.35], [2.35, 0.85, "out"], [2.7, 0.1, "io"],
			[3.5, 0.2], [4.8, 0.1], [5.8, -0.1], [6.5, -0.38, "io"]
		])),
		"ear": 0.25 * trot * sin(t * 14.0) + (0.35 if air_hook > 0.0 else 0.0) - 0.3 * curled,
		"tail": (0.42 * sin(t * 15.0) if t < 2.3 else (0.35 * sin(t * 12.0) if t < 5.2 else (0.22 * sin(t * 6.0) * (1.0 - curled)))),
		"mouth": (0.42 if t < 2.4 else 0.0),
		"brow": (0.6 if t < 2.4 else (-0.4 * curled)),
		"blink": (1.0 if t >= 6.8 or (t > 1.1 and t < 1.18) else 0.0),
	}

	var stretch: float = Anim.k(t, [
		[2.2, 1.0], [2.25, 0.72, "io"], [2.35, 1.22, "snap"], [2.48, 1.05, "out"],
		[2.65, 0.82, "snap"], [2.8, 1.0, "back"],
		[5.0, 0.8], [5.2, 1.15], [5.5, 0.88], [5.8, 1.0]
	])
	var sq: Vector2 = Anim.squash(stretch)

	var ground_y := FLOOR if on_sofa <= 0.0 else lerpf(FLOOR, FLOOR - 108.0, Anim.curve("io", on_sofa))
	var mpos := Vector2(mx, ground_y)
	if air_hook > 0.0:
		var probe := IntroKit.millie_points(Vector2.ZERO, MS, face, sq, pose)
		var peak: Vector2 = HOOK + Vector2(0, 10) - (probe["mouth"] as Vector2)
		var up: float = Anim.curve("out", Anim.span(t, 2.25, 2.45)) * (1.0 - Anim.curve("in", Anim.span(t, 2.45, 2.68)))
		mpos = Vector2(mx, FLOOR).lerp(peak, up)
	elif air_sofa > 0.0:
		var jump_up := sin(Anim.span(t, 5.0, 5.55) * PI) * 55.0
		mpos.y -= jump_up

	var mp := IntroKit.millie_points(mpos, MS, face, sq, pose)

	# --------------------------------------------------------------- Human
	# 0.0..1.8: Walk through door (1300 -> 980)
	# 1.8..3.4: Walk to sofa (980 -> 480)
	# 3.4..4.2: Flop into sofa seat (sit: 0 -> 1, lean, sigh)
	# 4.2..8.5: Sitting comfortably on sofa, phone lowered/away
	var hx: float = Anim.k(t, [
		[0.0, 1300.0], [1.8, 980.0, "io"], [3.4, 460.0, "io"], [3.8, SOFA_X + 20.0, "out"]
	])
	var off_sofa := 1.0 - Anim.span(t, 3.4, 4.0)
	var hy := FLOOR if off_sofa > 0.0 else FLOOR - 18.0
	# the stride follows the ground covered, so each foot stays planted while
	# the body passes over it; the swing starts with the first step and settles
	# as they turn to sit
	var walk_amp := WALK_AMP * Anim.span(t, 0.0, 0.2) * (1.0 - Anim.span(t, 3.3, 3.7))
	var stride := (1300.0 - hx) * PI / (HumanSide.STEP * S * WALK_AMP)

	var hpose := {
		"sit": 1.0 - off_sofa,
		"lean": lerpf(0.12, -0.06, 1.0 - off_sofa) + (0.02 * sin(t * 1.8) if off_sofa <= 0.0 else 0.0),
		"stride": stride,
		"stride_amp": walk_amp,
		"phone": lerpf(0.7, 0.0, 1.0 - off_sofa),
		"glow": lerpf(0.6, 0.0, 1.0 - off_sofa),
		"reach": 0.0,
		"blink": (1.0 if fposmod(t, 2.9) < 0.12 else 0.0),
		"mouth": (0.2 if t > 3.8 and t < 4.8 else 0.0),
	}
	var hsq := Vector2.ONE

	# ------------------------------------------------------------------ Draw layers
	SceneWalkies._light(c)
	SceneWalkies._sofa(c)
	SceneWalkies._window_light(c)

	# Human (drawn on sofa or walking in)
	var hand := IntroKit.human(c, Vector2(hx, hy), S, -1.0 if off_sofa > 0.0 else 1.0, hsq, hpose, 0.0, FLOOR)

	# Leash rope
	var hook_pt := HOOK + Vector2(0, 8)
	if t < HUNG_AT:
		# Held in mouth
		IntroKit.rope(c, t, mp["ring"], mp["mouth"], true, CARRY_LEN, FLOOR - 4.0)
	else:
		# Hung on the hook as a short loop that runs out to its full length.
		# Let go at full length from the bunch in her mouth, it sprang up over
		# the hook and tied itself in a bow for a second.
		if IntroKit.rope_t < HUNG_AT:
			IntroKit.rope_t = -1.0
		var paid := lerpf(CARRY_LEN, LEASH_LEN, Anim.span(t, HUNG_AT, HUNG_AT + 0.5))
		IntroKit.rope(c, t, hook_pt, hook_pt + Vector2(5, 0), true, paid, FLOOR - 4.0)

	if tofu:
		c.draw_set_transform(TOFU_AT, 0.0, Vector2(-TOFU_S, TOFU_S))
		_tofu(c, t, Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Millie puppet
	IntroKit.millie(c, mpos, MS, face, sq, pose, FLOOR if on_sofa <= 0.0 else FLOOR - 108.0)

	# Dust puffs on landing
	if t > 2.65 and t < 3.0:
		IntroKit.puff(c, Vector2(980, FLOOR - 6), 9.0, 1.0 - Anim.span(t, 2.65, 3.0))
		IntroKit.puff(c, Vector2(955, FLOOR - 6), 7.0, 1.0 - Anim.span(t, 2.65, 3.0))
	if t > 5.45 and t < 5.8:
		IntroKit.puff(c, Vector2(SOFA_X + 90, FLOOR - 106), 7.0, 1.0 - Anim.span(t, 5.45, 5.8))

	# Human breath sigh as they collapse into sofa
	if t > 3.8 and t < 4.8:
		IntroKit.breath(c, Vector2(hx + 12, hy - 170), Anim.span(t, 3.8, 4.8), 1.0)

	# Sleeping "Zzz" after curled up
	if t > 7.0:
		var z_t := t - 7.0
		var z_alpha := clampf(z_t * 0.8, 0.0, 0.85)
		var f := ThemeDB.fallback_font
		for zi in range(3):
			var z_age := fmod(z_t * 0.75 + float(zi) * 0.33, 1.0)
			var zp := Vector2(SOFA_X + 60.0 + z_age * 18.0, FLOOR - 130.0 - z_age * 36.0)
			var z_sz := 14 + zi * 3
			c.draw_string(f, zp, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, z_sz, Color(1, 1, 1, z_alpha * (1.0 - z_age)))

	SceneWalkies._sunbeam(c, t)

	# Front door frame jamb when passing through
	if door_open > 0.05:
		SceneWalkies._door_front(c)

	# the iris opens from the door they come in by
	var shut := 1.0 - smoothstep(0.0, 1.0, Anim.span(t, 0.0, IRIS_OPEN))
	if shut > 0.0:
		DoorIris.ring(c, DOOR.get_center(), Vector2(1280.0, 720.0), shut)


static func _oval(at: Vector2, r: Vector2, a0 := 0.0, a1 := TAU, n := 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / float(n))
		pts.append(at + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


# Tofu side on, curled into a loaf, facing -x (drawn mirrored onto the sofa).
# She breathes, flicks an ear and opens one eye when the dog lands, and sleeps on.
static func _tofu(c: CanvasItem, t: float, at: Vector2) -> void:
	var line := SceneWalkies.LINE
	var breathe := 1.0 + 0.035 * sin(t * 2.2)
	var body_c := at + Vector2(3.0, -12.0 * breathe)
	var body_r := Vector2(21.0, 13.0 * breathe)
	var head_c := at + Vector2(-17.0, -13.0)
	var hr := 10.0
	var flick := Anim.span(t, 5.5, 5.62) * (1.0 - Anim.span(t, 5.7, 5.9))
	var peek := Anim.span(t, 5.6, 5.75) * (1.0 - Anim.span(t, 6.6, 6.9))
	# the tail hangs down behind her over the sofa's back, its tip curling
	var tail := PackedVector2Array()
	var lift := maxf(0.0, sin(t * 0.9)) * 5.0
	for i in 9:
		var f := float(i) / 8.0
		tail.append(at + Vector2(22.0 + sin(f * PI * 0.8) * 7.0 - f * f * f * lift, -8.0 + f * 40.0))
	c.draw_polyline(tail, line, 8.5)
	c.draw_polyline(tail, TOFU_PATCH, 5.0)
	for i in [2, 4, 6]:
		c.draw_circle(tail[i], 2.2, TOFU_STRIPE)
	c.draw_circle(tail[8], 2.6, TOFU_STRIPE)
	# the body, then her saddle and its stripes
	c.draw_colored_polygon(_oval(body_c, body_r + Vector2(2.5, 2.5), 0.0, TAU, 24), line)
	c.draw_colored_polygon(_oval(body_c, body_r, 0.0, TAU, 24), TOFU_BASE)
	c.draw_colored_polygon(_oval(body_c + Vector2(3.0, 0.0), body_r * Vector2(0.78, 0.92), PI * 1.08, PI * 1.92, 14), TOFU_PATCH)
	# smoky patches along her back, no two alike
	for m: Array in [[-7.0, -8.0, 4.5, 3.0], [3.0, -9.6, 5.5, 2.6], [12.0, -5.5, 3.6, 3.6]]:
		c.draw_colored_polygon(_oval(body_c + Vector2(m[0], float(m[1]) * breathe), Vector2(m[2], m[3]), 0.0, TAU, 12), TOFU_STRIPE)
	# the head tucked low at the front: ears first, so the skull sits over them
	for sd: float in [-1.0, 1.0]:
		var base_x := head_c.x + sd * 5.5
		var tip := Vector2(base_x + sd * 2.0 - flick * (6.0 if sd > 0.0 else 0.0), head_c.y - hr - 6.0 + flick * (3.0 if sd > 0.0 else 0.0))
		var ear := PackedVector2Array([Vector2(base_x - 4.5, head_c.y - hr + 3.0), tip, Vector2(base_x + 4.5, head_c.y - hr + 3.0)])
		c.draw_colored_polygon(ear, TOFU_STRIPE if sd < 0.0 else TOFU_PATCH)
		c.draw_polyline(PackedVector2Array([ear[0], ear[1], ear[2]]), line, 2.0)
		c.draw_colored_polygon(PackedVector2Array([ear[0].lerp(ear[1], 0.25) + Vector2(1.5, 0.0), ear[1].lerp(Vector2(base_x, head_c.y - hr + 3.0), 0.25), ear[2].lerp(ear[1], 0.25) - Vector2(1.5, 0.0)]), Color(0.90, 0.62, 0.62))
	c.draw_circle(head_c, hr + 2.5, line)
	c.draw_circle(head_c, hr, TOFU_BASE)
	# the grey cap, split by her blaze, ginger creeping in on one side
	c.draw_colored_polygon(_oval(head_c, Vector2(hr * 0.9, hr * 0.9), PI * 1.08, PI * 1.42, 8), TOFU_STRIPE)
	c.draw_colored_polygon(_oval(head_c, Vector2(hr * 0.9, hr * 0.9), PI * 1.56, PI * 1.92, 8), TOFU_STRIPE)
	c.draw_colored_polygon(_oval(head_c + Vector2(hr * 0.55, hr * 0.05), Vector2(hr * 0.3, hr * 0.35), 0.0, TAU, 10), TOFU_PATCH)
	# eyes shut in two soft curves, one opening when Millie lands
	for sd: float in [-1.0, 1.0]:
		var ep := head_c + Vector2(sd * 4.0, 1.5)
		if sd > 0.0 and peek > 0.2:
			c.draw_circle(ep, 2.0 * peek, TOFU_EYE)
			c.draw_line(ep - Vector2(0.0, 1.6 * peek), ep + Vector2(0.0, 1.6 * peek), line, 0.9)
		else:
			c.draw_polyline(_oval(ep, Vector2(2.4, 1.4), 0.15, PI - 0.15, 6), line, 1.3)
	c.draw_circle(head_c + Vector2(0.0, 5.0), 1.2, Color(0.88, 0.50, 0.55))
