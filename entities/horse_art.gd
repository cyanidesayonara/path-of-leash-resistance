extends RefCounted

# A police horse and its rider from above, in the same outline and light as
# everybody else (entities/form.gd). About sixty long: small for a horse, as
# its body on the ground is (systems/march.gd HORSE_R). `f` is where it faces.

const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")
const HumanLook := preload("res://entities/human_appearance.gd")

const COATS: Array[Color] = [Color(0.50, 0.32, 0.19), Color(0.36, 0.23, 0.15), Color(0.62, 0.42, 0.26), Color(0.27, 0.22, 0.21)]
const MANE := Color(0.17, 0.12, 0.10)
const NAVY := Color(0.17, 0.22, 0.38)
const HIVIS := Color(0.85, 0.90, 0.28)
const STEPS := 6


static func _p(f: Vector2, x: float, y := 0.0) -> Vector2:
	return f * x - f.orthogonal() * y


# `stride` is a walk phase in radians, under zero when it stands; `swish` has
# the tail flicked to one side
static func mounted(b: ShapeBatch, at: Vector2, f: Vector2, k: int, stride := -1.0, swish := false) -> void:
	var step := posmod(int(stride / TAU * float(STEPS)), STEPS) if stride >= 0.0 else -1
	b.rigid(hash(["police horse", k % COATS.size(), step, swish, Shade.light]), at, f, _build.bind(k % COATS.size(), step, swish))


static func _build(b: ShapeBatch, f: Vector2, k: int, step: int, swish: bool) -> void:
	var coat := COATS[k]
	var rim := coat.darkened(0.12)
	var sw := sin(TAU * (float(step) + 0.5) / float(STEPS)) if step >= 0 else 0.0
	for q: Array in [[1.0, 2.0, 0.10], [0.8, 0.0, 0.14]]:
		b.polygon(Things.oval(Shade.light * 13.0 * float(q[0]) + f * 1.0, Vector2(31.0 + float(q[1]), 12.0 + float(q[1])), f, 18), Color(0.05, 0.04, 0.08, float(q[2])))
	# hooves, showing at the edge of the body as it steps
	for leg: Array in [[12.0, 1.0, 1.0], [12.0, -1.0, -1.0], [-17.0, 1.0, -1.0], [-17.0, -1.0, 1.0]]:
		var hoof := _p(f, float(leg[0]) + sw * float(leg[2]) * 6.0, float(leg[1]) * 8.4)
		Things.rod(b, _p(f, float(leg[0]), float(leg[1]) * 6.6), hoof, 4.6, rim, 0.8)
		Things.ball(b, hoof + f * 1.6, 2.7, Color(0.24, 0.20, 0.18), 0.1)
	# the tail
	var root := _p(f, -25.0)
	var hang := _p(f, -39.0, 9.0 if swish else sw * 2.0)
	var tail := Form.smooth([[root, 2.2, MANE, MANE], [root.lerp(hang, 0.5) - f * (3.0 if swish else 0.0), 3.6, MANE.lightened(0.10), MANE], [hang, 1.2, MANE, MANE]], 3)
	Form.outline(b, tail, 0.8)
	Form.tube(b, tail, 0.2, 0.3)
	# rump, barrel, shoulders, neck
	var body := Form.smooth([[_p(f, -26.0), 4.0, coat, rim], [_p(f, -19.0), 10.6, coat, rim], [_p(f, -6.0), 10.2, coat, rim],
		[_p(f, 8.0), 9.8, coat, rim], [_p(f, 15.0), 6.8, coat, rim], [_p(f, 22.0, sw * 0.6), 4.8, coat, rim]], 3)
	Form.outline(b, body, 1.0)
	Form.tube(b, body, 0.24, 0.42)
	for s: float in [-1.0, 1.0]:
		Things.turned(b, _p(f, 23.0, s * 3.6 + sw * 0.6), _p(f, 0.4, s).normalized(), [[-1.0, 1.4], [2.6, 0.5]], coat, 0.2, 0.7)
	var head := Form.smooth([[_p(f, 21.0, sw * 0.6), 4.2, coat, rim], [_p(f, 26.0, sw), 4.4, coat, rim], [_p(f, 32.0, sw), 2.8, coat, rim], [_p(f, 35.0, sw), 2.6, coat.darkened(0.35), rim]], 3)
	Form.outline(b, head, 0.9)
	Form.tube(b, head, 0.22, 0.42)
	# the blaze, the mane down the neck, the bridle and the reins
	b.line(_p(f, 26.0, sw), _p(f, 32.0, sw), Color(0.94, 0.90, 0.84), 1.8)
	b.line(_p(f, 29.0, sw - 3.8), _p(f, 29.0, sw + 3.8), Form.INK, 1.1)
	b.capsule(_p(f, 9.0), _p(f, 23.0, sw * 0.6), 1.7, MANE)
	for s: float in [-1.0, 1.0]:
		b.line(_p(f, 29.0, sw + s * 3.6), _p(f, 7.0, s * 3.4), Color(0.16, 0.12, 0.10), 1.0)
	# the saddle cloth, reflective at its edge, and the rider
	Things.box(b, _p(f, -5.0), -f.orthogonal(), 21.0, 19.0, NAVY.darkened(0.12), 1.4, 0.0)
	b.line(_p(f, -13.0, -9.6), _p(f, -13.0, 9.6), HIVIS, 1.6)
	for s: float in [-1.0, 1.0]:
		Things.rod(b, _p(f, -3.0, s * 5.0), _p(f, 4.0, s * 11.4), 5.0, NAVY.darkened(0.2), 0.8)
		Things.ball(b, _p(f, 6.6, s * 12.0), 2.9, Color(0.14, 0.13, 0.14), 0.24)
		Things.rod(b, _p(f, -3.0, s * 9.0), _p(f, 6.0, s * 4.0), 4.2, NAVY, 0.8)
		Things.ball(b, _p(f, 7.2, s * 3.6), 2.2, Color(0.90, 0.88, 0.84), 0.2, 0.7)
	HumanLook.draw_torso(b, _p(f, -4.0), f, Vector2(6.6, 11.0), NAVY)
	b.line(_p(f, -7.4, -8.6), _p(f, -7.4, 8.6), HIVIS, 2.0)
	Things.ball(b, _p(f, -2.4), 6.4, Color(0.93, 0.93, 0.90), 0.3, 1.0)
	b.line(_p(f, -8.0), _p(f, 3.0), NAVY, 1.8)
