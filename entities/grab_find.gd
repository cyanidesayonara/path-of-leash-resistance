extends Node2D

# One thing lying on the walk that she can pick up with Grab: a stick, a pine
# cone, a tennis ball, a sock, a newspaper, a bit of driftwood. On the ground
# it lies under her; carried, it rides crosswise in her jaws above her head,
# the way a dog carries a stick. systems/grab_finds.gd owns the rules.

const Clay := preload("res://entities/clay.gd")

const Z_GROUND := 1
const Z_HELD := 12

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
	z_index = Z_HELD
	queue_redraw()


func drop(at: Vector2) -> void:
	held = false
	z_index = Z_GROUND
	global_position = at
	spin = dog.facing.angle() + PI * 0.5 if dog != null else spin
	queue_redraw()


func _process(_delta: float) -> void:
	if not held or dog == null:
		return
	global_position = dog.mouth_point()
	# crosswise in the jaws: across the way she faces
	spin = dog.facing.angle() + PI * 0.5
	queue_redraw()


func _draw() -> void:
	if given:
		return
	var b := ShapeBatch.new(self)
	if not held:
		Clay.ground_shadow(b, Vector2.ZERO, 11.0 if kind in ["stick", "driftwood", "newspaper"] else 6.0, 5.0, 2.0, 0.20)
	draw_find(b, Vector2.ZERO, spin, kind)
	b.flush()


# The find itself, its long axis along `rot`.
static func draw_find(c: Object, at: Vector2, rot: float, k: String) -> void:
	var ax := Vector2.from_angle(rot)
	var sd := ax.orthogonal()
	match k:
		"stick", "driftwood":
			var bark := Color(0.46, 0.32, 0.20) if k == "stick" else Color(0.70, 0.64, 0.56)
			var core := Color(0.80, 0.66, 0.46) if k == "stick" else Color(0.86, 0.82, 0.74)
			var pts := PackedVector2Array([at - ax * 13.0 + sd * 0.6, at - ax * 4.0 - sd * 0.5, at + ax * 5.0 + sd * 0.4, at + ax * 13.0])
			Clay.stroke(c, pts, 4.6, 3.6, Clay.rim_of(bark))
			Clay.stroke(c, pts, 3.4, 2.6, bark)
			# a twig off one side, and the pale end grain
			var tw := at + ax * 3.0
			c.line(tw, tw + (ax * 0.6 - sd).normalized() * 6.0, bark, 1.6)
			c.circle(at - ax * 13.0, 1.5, core)
			c.circle(at + ax * 13.0, 1.2, core)
		"cone":
			var brown := Color(0.50, 0.32, 0.18)
			c.ellipse(at, 5.6, 5.6, Clay.rim_of(brown))
			for i in range(4):
				var f := float(i) / 3.0
				c.circle(at + ax * lerpf(-4.0, 4.0, f), lerpf(4.4, 2.8, f), brown.lightened(0.08 * float(i)))
			for i in range(3):
				var p := at + ax * (-2.5 + float(i) * 2.6)
				c.line(p - sd * 2.4, p + sd * 2.4, Color(0.30, 0.18, 0.10), 0.8)
		"ball":
			var felt := Color(0.82, 0.90, 0.24)
			c.circle(at, 5.4, Clay.rim_of(felt))
			c.circle(at, 4.6, felt)
			c.circle(at - Vector2(1.4, 1.6), 1.6, felt.lightened(0.35))
			var seam := PackedVector2Array()
			for i in range(7):
				var a := -1.1 + float(i) * 0.37
				seam.append(at + Vector2.from_angle(a + rot) * 3.2 + sd * 1.6)
			for i in range(seam.size() - 1):
				c.line(seam[i], seam[i + 1], Color(1.0, 1.0, 0.96), 0.9)
		"sock":
			var wool := Color(0.92, 0.90, 0.86)
			var band := Color(0.86, 0.30, 0.28)
			var leg := PackedVector2Array([at - ax * 9.0, at + ax * 2.0])
			Clay.stroke(c, leg, 7.0, 7.0, Clay.rim_of(wool))
			Clay.stroke(c, leg, 5.8, 5.8, wool)
			c.circle(at + ax * 4.0 + sd * 2.4, 3.6, Clay.rim_of(wool))
			c.circle(at + ax * 4.0 + sd * 2.4, 2.9, wool)
			c.line(at - ax * 7.0 - sd * 2.9, at - ax * 7.0 + sd * 2.9, band, 1.6)
			c.line(at - ax * 4.8 - sd * 2.9, at - ax * 4.8 + sd * 2.9, band, 1.2)
		"newspaper":
			var paper := Color(0.90, 0.88, 0.82)
			var corners := PackedVector2Array([at - ax * 9.0 - sd * 6.0, at + ax * 9.0 - sd * 6.0, at + ax * 9.0 + sd * 6.0, at - ax * 9.0 + sd * 6.0])
			c.polygon(PackedVector2Array([corners[0] - ax - sd, corners[1] + ax - sd, corners[2] + ax + sd, corners[3] - ax + sd]), Clay.rim_of(paper))
			c.polygon(corners, paper)
			c.line(at - sd * 6.0, at + sd * 6.0, Color(0.66, 0.64, 0.60), 0.8)
			for i in range(3):
				var y := -3.6 + float(i) * 3.0
				c.line(at - ax * 7.5 + sd * y, at - ax * 1.5 + sd * y, Color(0.42, 0.42, 0.44), 1.0)
				c.line(at + ax * 1.5 + sd * y, at + ax * 7.5 + sd * y, Color(0.42, 0.42, 0.44), 1.0)
