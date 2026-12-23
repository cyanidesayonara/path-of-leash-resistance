extends Node2D

# One thing lying on the walk that she can pick up with Grab: a stick, a pine
# cone, a tennis ball, a sock, a newspaper, a bit of driftwood. On the ground
# it lies under her; carried, it is held crosswise in her jaws, drawn by her
# between her head and the muzzle that closes over it (dog.held, draw_held).
# systems/grab_finds.gd owns the rules.

const Clay := preload("res://entities/clay.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")

const Z_GROUND := 1
# how far past the middle of her jaws a thing's middle sits: a round one
# bulges out past her nose, a long one lies across under it
const BITE_FWD := {"stick": 1.0, "driftwood": 1.0, "newspaper": 2.5, "sock": 1.5, "cone": 5.0, "ball": 6.0}

var kind := "stick"
var held := false
var given := false
var dog: Node2D
var main: Node2D
var spin := 0.0


func setup(m: Node2D, d: Node2D, k: String, at: Vector2, rot: float) -> void:
	main = m
	dog = d
	kind = k
	global_position = at
	spin = rot
	z_index = Z_GROUND
	add_to_group("grab_finds")


func carry() -> void:
	held = true
	dog.held = self
	queue_redraw()


func drop(at: Vector2) -> void:
	let_go()
	global_position = at
	spin = dog.facing.angle() + PI * 0.5 if dog != null else spin
	queue_redraw()


# out of her mouth, dropped or given
func let_go() -> void:
	held = false
	if dog != null and dog.held == self:
		dog.held = null


# in her jaws (entities/dog.gd calls this)
func draw_held(c: ShapeBatch, bite: Vector2, fwd: Vector2, side: Vector2, _jaw: float) -> void:
	draw_find(c, bite + fwd * float(BITE_FWD.get(kind, 1.0)), side.angle(), kind)


func _process(_delta: float) -> void:
	if not held or dog == null:
		return
	global_position = dog.mouth_point()


func _draw() -> void:
	if given or held:
		return
	var b := ShapeBatch.new(self)
	Clay.ground_shadow(b, Vector2.ZERO, 11.0 if kind in ["stick", "driftwood", "newspaper"] else 6.0, 5.0, 2.0, 0.20)
	draw_find(b, Vector2.ZERO, spin, kind)
	b.flush()


# The find itself, its long axis along `rot`.
static func draw_find(c: ShapeBatch, at: Vector2, rot: float, k: String) -> void:
	c.rigid(hash(["find", k]), at, Vector2.from_angle(rot), _build_find.bind(k), true)


static func _build_find(c: ShapeBatch, ax: Vector2, k: String) -> void:
	var sd := ax.orthogonal()
	match k:
		"stick", "driftwood":
			var bark := Color(0.52, 0.36, 0.22) if k == "stick" else Color(0.76, 0.70, 0.62)
			var core := Color(0.90, 0.76, 0.54) if k == "stick" else Color(0.92, 0.88, 0.80)
			var edge := bark.darkened(0.14)
			var rows := Form.smooth([[-ax * 14.0 + sd * 1.2, 2.5, bark, edge], [-ax * 5.0 - sd * 1.0, 2.1, bark, edge],
				[ax * 4.0 + sd * 0.8, 2.3, bark, edge], [ax * 14.0 - sd * 0.4, 1.7, bark, edge]], 3)
			var twig := [[ax * 3.0, 1.5, bark, edge], [ax * 8.6 - sd * 6.6, 0.9, bark, edge]]
			Form.outline(c, twig, 0.8)
			Form.outline(c, rows, 0.9)
			Form.tube(c, twig, 0.2, 0.4)
			Form.tube(c, rows, 0.22, 0.42)
			# the grain, a knot and the pale sawn ends
			for q: float in [-9.0, -2.0, 7.0]:
				c.line(ax * q + sd * 0.5, ax * (q + 4.0) + sd * 0.9, bark.darkened(0.32), 0.6)
			c.ellipse(-ax * 4.6 - sd * 0.6, 1.1, 0.9, bark.darkened(0.4))
			c.polygon(Things.oval(-ax * 14.2 + sd * 1.2, Vector2(0.9, 2.1), ax, 10), core)
			c.polygon(Things.oval(ax * 14.2 - sd * 0.4, Vector2(0.7, 1.4), ax, 10), core)
			c.polygon(Things.oval(ax * 8.8 - sd * 6.8, Vector2(0.8, 0.8), ax, 8), core)
		"cone":
			# scales in rows, each row a little smaller, overlapping to the tip
			var brown := Color(0.58, 0.38, 0.22)
			Form.outline(c, [[-ax * 6.0, 3.6], [-ax * 2.0, 5.4], [ax * 3.0, 4.4], [ax * 7.4, 1.4]], 1.0)
			for i in range(6):
				var f := float(i) / 5.0
				var w := [3.4, 5.2, 5.2, 4.4, 3.2, 1.6][i] as float
				var y := lerpf(-5.6, 6.6, f)
				for j in range(5):
					var u := float(j) / 4.0 * 2.0 - 1.0
					var q := ax * (y - absf(u) * 1.4) + sd * u * w * 0.82
					c.ellipse(q, 1.9, 1.9, Color(0.26, 0.15, 0.09))
					var lit := (sd * u).dot(Form.LIGHT)
					c.ellipse(q + ax * 0.7, 1.4, 1.4, brown.lightened(maxf(lit, 0.0) * 0.3 + 0.04 * float(i)).darkened(maxf(-lit, 0.0) * 0.35))
		"ball":
			var felt := Color(0.82, 0.92, 0.26)
			Things.ball(c, Vector2.ZERO, 5.6, felt, 0.2, 0.9)
			for s: float in [-1.0, 1.0]:
				c.arc(sd * s * 6.4, 4.4, (-sd * s).angle() - 0.95, (-sd * s).angle() + 0.95, 8, Color(1.0, 1.0, 0.95), 1.0)
		"sock":
			var wool := Color(0.94, 0.92, 0.88)
			var edge := wool.darkened(0.08)
			var rows := Form.smooth([[-ax * 10.0, 3.6, wool, edge], [-ax * 3.0, 3.3, wool, edge], [ax * 3.0 + sd * 0.6, 3.7, wool, edge],
				[ax * 5.6 + sd * 4.4, 3.3, wool, edge], [ax * 5.6 + sd * 8.6, 2.6, wool, edge], [ax * 5.4 + sd * 10.4, 1.2, wool, edge]], 3)
			Form.outline(c, rows, 0.9)
			Form.tube(c, rows, 0.14, 0.34)
			for q: Array in [[-8.4, 1.6, Color(0.86, 0.30, 0.28)], [-5.6, 1.2, Color(0.24, 0.48, 0.66)]]:
				c.line(ax * float(q[0]) - sd * 3.3, ax * float(q[0]) + sd * 3.3, q[2], float(q[1]))
			c.arc(ax * 4.6 + sd * 1.0, 2.6, ax.angle() - 0.9, ax.angle() + 0.9, 7, Color(0.86, 0.30, 0.28), 1.3)
		"newspaper":
			# folded once, the top sheet a little off the one under it
			var paper := Color(0.93, 0.91, 0.85)
			Things.card(c, Things.bar(ax * 0.8 + sd * 0.9, ax.rotated(0.07), 19.0, 12.6), paper.darkened(0.16))
			Things.card(c, Things.bar(Vector2.ZERO, ax, 18.6, 12.4), paper)
			c.line(-ax * 8.0 - sd * 4.4, ax * 8.0 - sd * 4.4, Color(0.20, 0.20, 0.24), 1.8)
			c.polygon(Things.bar(-ax * 4.6 + sd * 0.8, ax, 6.4, 5.0), Color(0.52, 0.58, 0.62))
			for i in range(4):
				var y := -1.8 + float(i) * 1.8
				c.line(ax * 0.6 + sd * y, ax * (8.0 if i < 3 else 5.0) + sd * y, Color(0.50, 0.50, 0.54), 0.7)
			c.line(-ax * 8.0 + sd * 5.0, -ax * 1.6 + sd * 5.0, Color(0.50, 0.50, 0.54), 0.7)
