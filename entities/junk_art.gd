extends RefCounted

# What lies about on a walk, seen from above: the loose junk she can punt
# (entities/cone.gd), the food people have dropped (main.gd's snacks and each
# walk's own), and blown paper. Each has to be told at a glance and at the size
# it is played, so the thing itself is big and its paper small: food on a flat
# white square read as a box. Every one is drawn once for each way it lies and
# kept (ShapeBatch.rigid), so a street full of it costs nothing.

const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")

const CRUST := Color(0.86, 0.62, 0.32)
const FOIL := Color(0.80, 0.83, 0.88)
const WAX := Color(0.93, 0.89, 0.79)
const KRAFT := Color(0.78, 0.62, 0.42)


# `what` lying at `at` with its long side along `ax`
static func draw(c: Object, what: String, at: Vector2, ax: Vector2) -> void:
	if not BUILDERS.has(what):
		return
	if c is ShapeBatch:
		(c as ShapeBatch).rigid(hash(["junk", what]), at, ax, _build.bind(what))
		return
	var b := ShapeBatch.new()
	b.rigid(hash(["junk", what]), at, ax, _build.bind(what))
	b.flush(c)


# a dropped snack: always lying the same way for the spot it is on
static func snack(m: Node2D, c: Object, at: Vector2, what: String) -> void:
	m.contact_shadow(c, at, 11.0, 3.5, 0.22)
	draw(c, what, at, Vector2.from_angle(-0.5 + fmod(absf(at.x * 0.37 + at.y * 0.11), 1.0)))


const BUILDERS := ["can", "can_gold", "can_blue", "bottle", "ball", "sack", "crate", "wetfloor", "cone", "bag",
	"durum", "bar", "churros", "popcorn", "churro", "floss", "bocata", "braves", "xuixo", "ensaimada", "torro",
	"carquinyoli", "empanadilla", "farton", "sardine", "coca", "fuet", "empanada", "panellet",
	"sweet_red", "sweet_blue", "sweet_violet", "cup", "programme", "ticket", "parcel", "napkin",
	"pintxo_prawn", "pintxo_tortilla", "pintxo_jamon"]


static func _build(b: ShapeBatch, ax: Vector2, what: String) -> void:
	if what.begins_with("sweet") or what.begins_with("pintxo") or what in ["cup", "programme", "ticket", "parcel", "napkin"]:
		_build_small(b, ax, what)
		return
	var sd := ax.orthogonal()
	match what:
		"can", "can_gold", "can_blue":
			# a drink can on its side, dented: the end with its ring pull, the band
			var red: Color = {"can": Color(0.86, 0.20, 0.18), "can_gold": Color(0.93, 0.70, 0.20), "can_blue": Color(0.20, 0.46, 0.78)}[what]
			Things.turned(b, Vector2.ZERO, ax, [[-7.6, 3.2], [-6.6, 4.2], [-1.5, 4.2], [0.6, 3.5], [2.6, 4.2], [6.4, 4.2], [7.4, 3.3]], red, 0.34)
			for x: float in [-6.9, 6.7]:
				b.line(ax * x - sd * 3.9, ax * x + sd * 3.9, Color(0.80, 0.82, 0.86), 1.5)
			b.quad(ax * -4.6 - sd * 4.0, ax * -2.6 - sd * 4.0, ax * -1.4 + sd * 4.0, ax * -3.4 + sd * 4.0, Color(0.97, 0.94, 0.86, 0.92))
			b.polygon(Things.oval(ax * 7.6, Vector2(1.1, 3.0), ax, 10), Color(0.62, 0.65, 0.70))
			b.circle(ax * 7.8 - sd * 0.8, 0.8, Color(0.24, 0.25, 0.28))
		"bottle":
			# a water bottle: see-through ribs, a label round it, a blue cap
			var pet := Color(0.62, 0.84, 0.90)
			Things.turned(b, Vector2.ZERO, ax, [[-9.6, 3.4], [-8.6, 4.2], [3.0, 4.2], [5.4, 3.0], [7.0, 1.8], [8.0, 1.7]], pet, 0.34)
			for x: float in [-7.4, -5.6, 2.4]:
				b.line(ax * x - sd * 3.8, ax * x + sd * 3.8, pet.darkened(0.24), 0.7)
			b.quad(ax * -4.4 - sd * 4.2, ax * 1.0 - sd * 4.2, ax * 1.0 + sd * 4.2, ax * -4.4 + sd * 4.2, Color(0.16, 0.42, 0.78))
			b.quad(ax * -4.4 - sd * 1.2, ax * 1.0 - sd * 1.2, ax * 1.0 + sd * 1.2, ax * -4.4 + sd * 1.2, Color(0.95, 0.97, 1.0))
			var up := sd if sd.dot(Form.LIGHT) > 0.0 else -sd
			b.line(ax * -8.6 + up * 2.5, ax * 3.6 + up * 2.5, Color(1, 1, 1, 0.6), 1.1)
			Things.box(b, ax * 9.4, sd, 4.0, 2.8, Color(0.18, 0.46, 0.86), 0.6, 0.0)
		"ball":
			# a lost ball in its panels, white with two colours, so the spin reads
			Things.ball(b, Vector2.ZERO, 8.0, Color(0.95, 0.93, 0.87), 0.12)
			var cols: Array[Color] = [Color(0.90, 0.26, 0.28), Color(0.20, 0.46, 0.80), Color(0.97, 0.74, 0.18)]
			for k in range(3):
				var a := ax.angle() + TAU * float(k) / 3.0
				var pts := PackedVector2Array([Vector2.from_angle(a) * 1.6])
				var tint := PackedColorArray([cols[k]])
				for q in range(6):
					var v := Vector2.from_angle(a - 0.52 + 1.04 * float(q) / 5.0)
					pts.append(v * 7.7)
					var lit := v.dot(Form.LIGHT)
					tint.append(cols[k].lightened(lit * 0.14) if lit > 0.0 else cols[k].darkened(-lit * 0.34))
				b.shaded(pts, tint)
			b.circle(ax * 0.2, 1.7, Color(0.95, 0.93, 0.87))
			b.polygon(Things.oval(Form.LIGHT * 4.2, Vector2(1.2, 2.2), Form.LIGHT, 10), Color(1, 1, 1, 0.7))
		"sack":
			# a tied rubbish sack slumped on its side: the gathers run out from
			# the knot, the plastic shines along them
			var black := Color(0.20, 0.21, 0.25)
			for q: Array in [[Vector2(-2.0, 0.5), Vector2(12.4, 10.6)], [Vector2(-6.5, 5.0), Vector2(7.5, 7.0)], [Vector2(-5.0, -6.0), Vector2(7.5, 6.0)]]:
				var at: Vector2 = ax * (q[0] as Vector2).x + sd * (q[0] as Vector2).y
				b.polygon(Things.oval(at, (q[1] as Vector2) + Vector2(0.9, 0.9), ax, 18), Form.INK)
			for q: Array in [[Vector2(-6.5, 5.0), Vector2(7.5, 7.0)], [Vector2(-5.0, -6.0), Vector2(7.5, 6.0)], [Vector2(-2.0, 0.5), Vector2(12.4, 10.6)]]:
				Form.lump(b, ax * (q[0] as Vector2).x + sd * (q[0] as Vector2).y, q[1], ax, black, black.darkened(0.2), 0.22, 0.55)
			for k in range(7):
				var y := (float(k) - 3.0) / 3.0
				var dir := (-ax + sd * y * 1.15).normalized()
				Form.lock(b, ax * 9.0 + sd * y * 1.4, dir, 13.0 - absf(y) * 4.0, 1.7, Color(0.44, 0.47, 0.54) if k % 2 == 0 else Color(0.09, 0.09, 0.12), y * 3.0)
			# the ears of the knot, in the red tape it ties with
			for e: float in [-1.0, 1.0]:
				var ear := [[ax * 9.6, 1.5, black.lightened(0.10), black], [ax * 14.2 + sd * e * 3.6, 2.6, black.lightened(0.10), black]]
				Form.outline(b, ear, 0.8)
				Form.tube(b, ear, 0.2, 0.4)
			b.line(ax * 9.6 - sd * 2.8, ax * 9.6 + sd * 2.8, Form.INK, 3.6)
			b.line(ax * 9.6 - sd * 2.3, ax * 9.6 + sd * 2.3, Color(0.88, 0.24, 0.22), 2.2)
		"crate":
			# a fruit crate, open: slats round it, two oranges left in the bottom
			var wood := Color(0.74, 0.55, 0.33)
			Things.box(b, Vector2.ZERO, sd, 21.0, 24.0, wood.darkened(0.45), 0.6, 0.0)
			for k in range(4):
				Things.card(b, Things.bar(ax * (float(k) * 5.2 - 7.8), sd, 17.5, 4.0), wood.darkened(0.20 + 0.05 * float(k % 2)), 0.0)
			for e: float in [-1.0, 1.0]:
				Things.box(b, ax * e * 10.8, sd, 21.0, 2.8, wood, 0.7, 0.0)
				Things.box(b, sd * e * 9.4, ax, 24.0, 2.6, wood.lightened(0.06), 0.7, 0.0)
				for g: float in [-1.0, 1.0]:
					b.circle(ax * e * 10.6 + sd * g * 9.3, 0.7, Color(0.36, 0.34, 0.34))
			Things.ball(b, ax * 4.4 + sd * 3.0, 3.6, Color(0.97, 0.58, 0.14), 0.24)
			Things.ball(b, ax * -1.6 + sd * 4.8, 3.4, Color(0.95, 0.54, 0.12), 0.24)
			b.circle(ax * 4.8 + sd * 2.8, 0.6, Color(0.30, 0.42, 0.18))
		"wetfloor":
			# the folding wet-floor sign knocked flat: a yellow board with its
			# handle, the warning triangle and the slip
			var yel := Color(0.99, 0.82, 0.14)
			var board := PackedVector2Array([ax * -11.0 - sd * 8.4, ax * -11.0 + sd * 8.4, ax * 9.0 + sd * 5.6, ax * 11.4 + sd * 3.4, ax * 11.4 - sd * 3.4, ax * 9.0 - sd * 5.6])
			Things.card(b, board, yel, 0.9)
			b.capsule(ax * 9.0 - sd * 2.0, ax * 9.0 + sd * 2.0, 0.9, Color(0.22, 0.18, 0.08))
			var tri := PackedVector2Array([ax * 6.6, ax * -4.6 - sd * 5.2, ax * -4.6 + sd * 5.2])
			b.polygon(tri, Color(0.14, 0.12, 0.10))
			b.polygon(PackedVector2Array([ax * 4.4, ax * -3.4 - sd * 3.5, ax * -3.4 + sd * 3.5]), yel.lightened(0.1))
			b.line(ax * 2.4, ax * -0.8, Color(0.14, 0.12, 0.10), 1.4)
			b.circle(ax * -2.2, 0.8, Color(0.14, 0.12, 0.10))
			b.line(ax * -8.2 - sd * 5.0, ax * -8.2 + sd * 5.0, Color(0.14, 0.12, 0.10), 1.6)
		"cone":
			# a traffic cone: the rubber foot, then the cone climbing to its tip
			# with two reflective collars, each ring lit on the same side
			Things.box(b, Vector2.ZERO, sd, 20.0, 20.0, Color(0.92, 0.42, 0.10), 1.4, 0.0)
			for e: float in [-1.0, 1.0]:
				for g: float in [-1.0, 1.0]:
					b.circle(ax * e * 8.2 + sd * g * 8.2, 0.8, Color(0.60, 0.26, 0.06))
			b.circle(Vector2.ZERO, 8.3, Form.INK)
			Form.lump(b, Vector2.ZERO, Vector2(7.6, 7.6), Vector2.UP, Color(0.97, 0.46, 0.10), Color(0.90, 0.38, 0.08), 0.24, 0.46)
			var tip := Vector2(-0.6, -0.8)
			for r: Array in [[6.1, Color(0.97, 0.96, 0.92)], [4.7, Color(0.98, 0.48, 0.11)], [3.6, Color(0.97, 0.96, 0.92)], [2.6, Color(1.0, 0.54, 0.16)]]:
				Form.lump(b, tip * (7.6 - float(r[0])) * 0.16, Vector2(r[0], r[0]), Vector2.UP, r[1], (r[1] as Color).darkened(0.05), 0.20, 0.42)
			b.circle(tip * 0.8, 1.3, Color(0.42, 0.16, 0.05))
		"bag":
			# a paper carrier blown flat: the mouth folded over, the handles, a
			# shop's stamp on it
			var body := PackedVector2Array([ax * -9.5 - sd * 6.6, ax * 8.0 - sd * 7.4, ax * 9.4 + sd * 6.4, ax * -8.6 + sd * 7.4])
			for e: float in [-1.0, 1.0]:
				b.arc(ax * 9.0, 4.2, ax.angle() - 1.35, ax.angle() + 1.35, 9, Form.INK, 2.0)
				b.arc(ax * 9.0, 4.2, ax.angle() - 1.35, ax.angle() + 1.35, 9, KRAFT.darkened(0.1), 0.9)
			Things.card(b, body, Color(0.95, 0.92, 0.85), 0.9)
			b.line(ax * 5.4 - sd * 7.2, ax * 6.4 + sd * 6.5, Color(0.72, 0.68, 0.60), 0.9)
			b.line(ax * -8.0 - sd * 2.4, ax * 5.0 - sd * 3.6, Color(0.78, 0.74, 0.66), 0.7)
			b.line(ax * -7.6 + sd * 3.6, ax * 5.6 + sd * 2.6, Color(1, 1, 1, 0.8), 0.8)
			b.circle(ax * -1.4, 3.4, Color(0.86, 0.24, 0.36))
			b.circle(ax * -1.4, 1.9, Color(0.95, 0.92, 0.85))
		"durum":
			# half a dürüm: the flatbread rolled up, bitten open at one end with
			# the meat and salad hanging out, foil still twisted round the other
			b.circle(ax * 13.5 + sd * 3.0, 1.2, Color(0.60, 0.36, 0.18))
			b.circle(ax * 14.6 - sd * 2.0, 0.9, Color(0.46, 0.66, 0.28))
			Things.turned(b, Vector2.ZERO, ax, [[-3.0, 5.4], [3.0, 5.8], [8.4, 5.6]], Color(0.91, 0.74, 0.48), 0.14)
			b.polygon(Things.oval(ax * 8.6, Vector2(2.9, 5.8), ax), Form.INK)
			b.polygon(Things.oval(ax * 8.6, Vector2(2.2, 5.1), ax), Color(0.86, 0.68, 0.42))
			for q: Array in [[Vector2(9.2, -2.8), 2.1, Color(0.56, 0.30, 0.15)], [Vector2(9.6, 0.4), 2.3, Color(0.66, 0.38, 0.19)], [Vector2(9.0, 3.0), 1.9, Color(0.52, 0.28, 0.14)],
					[Vector2(10.4, -1.2), 1.3, Color(0.50, 0.72, 0.30)], [Vector2(10.6, 2.0), 1.2, Color(0.88, 0.24, 0.18)], [Vector2(8.4, 1.4), 1.0, Color(0.97, 0.96, 0.90)]]:
				Form.lump(b, ax * (q[0] as Vector2).x + sd * (q[0] as Vector2).y, Vector2(q[1], q[1]), ax, q[2], q[2], 0.16, 0.3)
			for q: Array in [[-0.6, -3.0], [2.8, 2.4], [4.4, -1.6]]:
				b.polygon(Things.oval(ax * float(q[0]) + sd * float(q[1]), Vector2(1.7, 0.8), ax, 8), Color(0.70, 0.46, 0.24))
			_foil(b, ax, -12.0, 0.6, 6.4)
		"bar":
			# half an energy bar out of its torn wrapper
			_wrapper(b, ax, Color(0.90, 0.32, 0.20), Color(0.98, 0.84, 0.24))
			Things.box(b, ax * 5.6, sd, 7.6, 10.0, Color(0.62, 0.40, 0.22), 0.9, 0.0)
			for k in range(6):
				b.circle(ax * (2.4 + float(k) * 1.4) + sd * (float(k % 3) * 2.2 - 2.2), 0.8, Color(0.88, 0.70, 0.42) if k % 2 == 0 else Color(0.36, 0.20, 0.12))
		"churros", "churro":
			# churros spilt from their paper cone, ridged and sugared
			if what == "churros":
				Things.card(b, PackedVector2Array([ax * -12.0, ax * 1.0 - sd * 7.4, ax * 3.2, ax * 1.0 + sd * 7.4]), Color(0.90, 0.30, 0.28), 0.8)
				b.line(ax * -9.0, ax * 1.0 - sd * 4.0, Color(0.97, 0.94, 0.88), 1.4)
				b.line(ax * -9.0, ax * 1.0 + sd * 4.0, Color(0.97, 0.94, 0.88), 1.4)
			for k in range(3 if what == "churros" else 2):
				var y := float(k) * 4.4 - 4.4
				var d := ax.rotated(y * 0.05 + 0.08)
				var at := ax * -1.5 + sd * y
				Things.turned(b, at, d, [[-2.0, 2.0], [4.0, 2.2], [10.0 + float(k % 2) * 2.0, 1.9]], Color(0.86, 0.56, 0.24), 0.2)
				b.line(at + d.orthogonal() * 0.6, at + d * 10.0 + d.orthogonal() * 0.6, Color(0.62, 0.36, 0.14), 0.6)
				for g in range(4):
					b.circle(at + d * (1.0 + float(g) * 2.6) - d.orthogonal() * 0.8, 0.5, Color(1.0, 0.98, 0.94))
		"popcorn":
			# a striped box on its side and what fell out of it
			for k in range(7):
				var at := ax * (5.4 + float([1.0, 6.4, 2.6, 8.8, 0.6, 5.0, 11.0][k])) + sd * float([-6.4, -4.2, -1.6, 1.0, 3.0, 6.0, -6.6][k])
				b.circle(at, 2.5, Form.INK)
			for k in range(7):
				var at := ax * (5.4 + float([1.0, 6.4, 2.6, 8.8, 0.6, 5.0, 11.0][k])) + sd * float([-6.4, -4.2, -1.6, 1.0, 3.0, 6.0, -6.6][k])
				Form.lump(b, at, Vector2(1.9, 1.9), ax, Color(0.99, 0.94, 0.74), Color(0.96, 0.80, 0.42), 0.1, 0.3)
			Things.card(b, PackedVector2Array([ax * -10.0 - sd * 5.0, ax * 4.0 - sd * 7.0, ax * 4.0 + sd * 7.0, ax * -10.0 + sd * 5.0]), Color(0.90, 0.22, 0.22), 0.8)
			for e: float in [-0.52, 0.12]:
				b.quad(ax * -10.0 + sd * 5.0 * e, ax * 4.0 + sd * 7.0 * e, ax * 4.0 + sd * 7.0 * (e + 0.36), ax * -10.0 + sd * 5.0 * (e + 0.36), Color(0.98, 0.96, 0.90))
		"floss":
			# candyfloss come off its stick
			Things.rod(b, ax * -12.0, ax * 2.0, 1.6, Color(0.93, 0.86, 0.70))
			var pink := Color(0.98, 0.60, 0.76)
			for q: Vector2 in [Vector2(0.0, -3.4), Vector2(0.6, 3.6), Vector2(6.0, -3.0), Vector2(6.4, 3.0), Vector2(3.0, 0.0)]:
				b.circle(ax * q.x + sd * q.y, 5.0, Form.INK)
			for q: Vector2 in [Vector2(0.0, -3.4), Vector2(0.6, 3.6), Vector2(6.0, -3.0), Vector2(6.4, 3.0), Vector2(3.0, 0.0)]:
				Form.lump(b, ax * q.x + sd * q.y, Vector2(4.2, 4.2), ax, pink, pink.darkened(0.08), 0.22, 0.2)
		"bocata":
			# half a bocadillo: the crust slashed, ham and tomato in the cut
			_foil(b, ax, -12.5, -1.5, 6.6)
			_loaf(b, ax, -4.0, 11.0, 5.4)
			_filling(b, ax, 10.6, 5.2, Color(0.82, 0.30, 0.28), Color(0.95, 0.60, 0.52))
			_foil(b, ax, -12.5, -1.0, 6.4)
		"sardine":
			# the same, with a sardine in it
			_loaf(b, ax, -11.0, 6.0, 5.2)
			Things.turned(b, sd * 0.6, ax, [[-4.0, 1.0], [2.0, 2.7], [8.0, 2.5], [11.6, 1.0]], Color(0.52, 0.64, 0.74), 0.34)
			b.polygon(PackedVector2Array([ax * 11.0 + sd * 0.6, ax * 15.0 + sd * 3.8, ax * 13.6 + sd * 0.6, ax * 15.0 - sd * 2.6]), Color(0.40, 0.50, 0.60))
			b.line(ax * -2.0 + sd * 0.2, ax * 9.0 + sd * 0.2, Color(0.28, 0.38, 0.50), 0.8)
		"braves":
			# a boat of patates braves tipped over, still mostly in it
			Things.card(b, PackedVector2Array([ax * -11.0, ax * -7.0 - sd * 7.4, ax * 7.0 - sd * 7.4, ax * 11.0, ax * 7.0 + sd * 7.4, ax * -7.0 + sd * 7.4]), KRAFT, 0.8)
			b.polygon(PackedVector2Array([ax * -8.6, ax * -5.8 - sd * 5.6, ax * 5.8 - sd * 5.6, ax * 8.6, ax * 5.8 + sd * 5.6, ax * -5.8 + sd * 5.6]), KRAFT.darkened(0.35))
			for q: Vector2 in [Vector2(-5.0, 0.0), Vector2(-2.6, -3.0), Vector2(-1.8, 2.8), Vector2(2.2, -2.6), Vector2(3.0, 2.4), Vector2(6.0, 0.0), Vector2(0.4, 0.0), Vector2(12.5, 5.0)]:
				Things.box(b, ax * q.x + sd * q.y, ax.rotated(q.x * 0.9), 4.2, 3.6, Color(0.95, 0.72, 0.28), 0.7, 0.0)
			for q: Array in [[Vector2(-2.0, -0.6), 2.4, Color(0.86, 0.22, 0.12)], [Vector2(1.6, 0.8), 2.0, Color(0.86, 0.22, 0.12)], [Vector2(3.4, -1.4), 1.6, Color(0.99, 0.96, 0.86)], [Vector2(-3.8, 1.6), 1.3, Color(0.99, 0.96, 0.86)]]:
				Form.lump(b, ax * (q[0] as Vector2).x + sd * (q[0] as Vector2).y, Vector2(q[1], float(q[1]) * 0.8), ax, q[2], q[2], 0.3, 0.2)
		"xuixo":
			# a xuixo: a fried roll of pastry, sugared, the cream coming out
			Things.paper(b, ax * -3.0, Vector2(9.0, 7.6), ax, WAX, 3)
			Things.turned(b, Vector2.ZERO, ax, [[-8.0, 3.4], [-4.0, 5.2], [4.0, 5.4], [9.0, 4.4]], Color(0.82, 0.50, 0.20), 0.22)
			for k in range(3):
				b.line(ax * (-4.0 + float(k) * 4.0) - sd * 4.6, ax * (-1.4 + float(k) * 4.0) + sd * 4.6, Color(0.62, 0.34, 0.12), 0.9)
			Form.lump(b, ax * 10.4, Vector2(1.7, 3.0), ax, Color(0.99, 0.88, 0.50), Color(0.95, 0.78, 0.36), 0.2, 0.2)
			_sugar(b, ax, sd, 8, 7.0, 3.6)
		"ensaimada":
			# an ensaïmada: the coil of it, dusted
			Things.ball(b, Vector2.ZERO, 9.4, Color(0.90, 0.66, 0.34), 0.16)
			for k in range(22):
				var a0 := float(k) * 0.52
				var a1 := a0 + 0.52
				b.line(Vector2.from_angle(ax.angle() + a0) * (1.2 + a0 * 0.62), Vector2.from_angle(ax.angle() + a1) * (1.2 + a1 * 0.62), Color(0.64, 0.38, 0.16), 1.2)
			_sugar(b, ax, sd, 12, 6.4, 5.4)
		"torro":
			# a slab of almond torró in its gold foil
			_wrapper(b, ax, Color(0.92, 0.72, 0.24), Color(0.78, 0.16, 0.18))
			Things.box(b, ax * 5.6, sd, 9.0, 9.4, Color(0.95, 0.87, 0.70), 1.0, 0.0)
			for q: Vector2 in [Vector2(3.0, -2.0), Vector2(5.6, 1.8), Vector2(8.0, -1.4), Vector2(2.6, 2.6)]:
				b.polygon(Things.oval(ax * q.x + sd * q.y, Vector2(1.5, 0.95), ax.rotated(q.x), 9), Color(0.60, 0.36, 0.16))
		"carquinyoli":
			# almond biscuits out of their paper bag
			Things.paper(b, ax * -6.0, Vector2(7.6, 7.0), ax, KRAFT.lightened(0.16), 5)
			b.line(ax * 0.2 - sd * 5.2, ax * 0.6 + sd * 5.0, KRAFT.darkened(0.3), 1.2)
			for k in range(3):
				var d := ax.rotated(-0.9 + float(k) * 0.8)
				var at := ax * (4.6 + float(k % 2) * 4.4) + sd * (float(k) * 5.4 - 5.4)
				Things.turned(b, at, d, [[-4.8, 1.6], [0.0, 2.8], [4.8, 1.6]], Color(0.84, 0.60, 0.32), 0.18)
				b.circle(at - d * 1.4, 1.0, Color(0.98, 0.92, 0.80))
				b.circle(at + d * 1.6, 0.9, Color(0.98, 0.92, 0.80))
		"empanadilla", "empanada":
			# a half moon of pastry, crimped round its edge
			var big := 1.0 if what == "empanada" else 0.86
			if what == "empanadilla":
				Things.paper(b, ax * -1.0 + sd * 1.0, Vector2(9.6, 8.0), ax, WAX, 7)
			var moon := PackedVector2Array()
			for k in range(13):
				moon.append((ax * cos(PI * float(k) / 12.0) * 11.5 + sd * (sin(PI * float(k) / 12.0) * 10.4 - 4.0)) * big)
			Things.card(b, moon, Color(0.88, 0.60, 0.26), 0.9)
			for k in range(1, 12):
				var d := ax * cos(PI * float(k) / 12.0) * 11.0 + sd * (sin(PI * float(k) / 12.0) * 10.0 - 4.0)
				b.line(d * 0.80 * big, d * 0.98 * big, Color(0.62, 0.36, 0.14), 1.0)
			Form.lump(b, sd * 0.6, Vector2(7.0, 3.6) * big, ax, Color(0.95, 0.72, 0.38), Color(0.88, 0.60, 0.26), 0.16, 0.16)
			for k: float in [-2.4, 0.0, 2.4]:
				b.line(ax * k - sd * 0.8, ax * k + sd * 1.8, Color(0.56, 0.30, 0.12), 0.8)
		"farton":
			# two fartons, long and soft, iced
			Things.paper(b, ax * -5.0, Vector2(8.0, 7.0), ax, WAX, 2)
			for e: float in [-1.0, 1.0]:
				var at := sd * e * 3.3 + ax * e * 1.6
				Things.turned(b, at, ax.rotated(e * 0.07), [[-9.0, 2.2], [-5.0, 3.0], [6.0, 3.0], [10.0, 2.0]], Color(0.88, 0.60, 0.28), 0.18)
				Things.turned(b, at + Form.LIGHT * 0.7, ax.rotated(e * 0.07), [[-7.0, 0.8], [-3.0, 1.6], [5.0, 1.5], [8.0, 0.7]], Color(0.99, 0.97, 0.92), 0.1, 0.0)
		"coca":
			# a slice of coca: peppers and aubergine on flat bread
			Things.card(b, PackedVector2Array([ax * -9.0 - sd * 5.6, ax * 8.0 - sd * 6.4, ax * 10.0 + sd * 0.4, ax * 7.4 + sd * 6.2, ax * -9.6 + sd * 5.4]), CRUST, 0.9)
			for q: Array in [[Vector2(-5.0, -1.6), Color(0.86, 0.22, 0.16)], [Vector2(-0.4, 1.6), Color(0.40, 0.24, 0.36)], [Vector2(3.6, -2.0), Color(0.86, 0.22, 0.16)], [Vector2(5.0, 2.6), Color(0.46, 0.60, 0.24)]]:
				Things.turned(b, ax * (q[0] as Vector2).x + sd * (q[0] as Vector2).y, ax.rotated((q[0] as Vector2).x * 0.2), [[-3.0, 0.9], [0.0, 1.4], [3.0, 0.9]], q[1], 0.26, 0.4)
		"fuet":
			# the end of a fuet, white with its mould, sliced, the slices by it
			Things.turned(b, ax * -4.0, ax, [[-8.0, 1.2], [-6.4, 3.4], [6.0, 3.8]], Color(0.86, 0.80, 0.74), 0.16)
			b.line(ax * -12.4, ax * -16.0 + sd * 2.0, Color(0.92, 0.88, 0.78), 1.2)
			for q: Vector2 in [Vector2(3.0, 0.0), Vector2(9.0, 3.6), Vector2(11.6, -3.4)]:
				var at := ax * q.x + sd * q.y
				b.circle(at, 4.6, Form.INK)
				Form.lump(b, at, Vector2(3.9, 3.9), ax, Color(0.68, 0.22, 0.22), Color(0.84, 0.76, 0.70), 0.1, 0.2)
				for g in range(5):
					b.circle(at + Vector2.from_angle(float(g) * 1.26 + q.x) * 2.0, 0.55, Color(0.97, 0.88, 0.84))
		"panellet":
			# three panellets rolled in pine nuts, spilt from a paper case
			Things.paper(b, ax * -5.0, Vector2(8.0, 7.2), ax, Color(0.86, 0.34, 0.30), 4)
			for q: Vector2 in [Vector2(-2.6, -2.6), Vector2(3.6, 3.4), Vector2(8.6, -2.6)]:
				var at := ax * q.x + sd * q.y
				Things.ball(b, at, 4.0, Color(0.93, 0.74, 0.42), 0.14)
				for g in range(7):
					var d := Vector2.from_angle(float(g) * 0.9 + q.x)
					b.polygon(Things.oval(at + d * 2.4, Vector2(1.2, 0.6), d, 7), Color(0.99, 0.92, 0.72) if g % 2 == 0 else Color(0.70, 0.46, 0.22))


# a coffee cup and the matchday's paper, small things that lie in the gutter
static func _build_small(b: ShapeBatch, ax: Vector2, what: String) -> void:
	var sd := ax.orthogonal()
	match what:
		"sweet_red", "sweet_blue", "sweet_violet":
			# a sweet twisted up in its shiny wrapper
			var col: Color = {"sweet_red": Color(0.90, 0.22, 0.34), "sweet_blue": Color(0.24, 0.50, 0.90), "sweet_violet": Color(0.62, 0.34, 0.80)}[what]
			for e: float in [-1.0, 1.0]:
				Things.card(b, PackedVector2Array([ax * e * 4.6, ax * e * 10.6 - sd * 4.0, ax * e * 9.4, ax * e * 10.6 + sd * 4.0]), col.lightened(0.14), 0.8)
				b.line(ax * e * 5.6, ax * e * 9.2, col.darkened(0.3), 0.6)
			b.polygon(Things.oval(Vector2.ZERO, Vector2(6.8, 5.6), ax, 18), Form.INK)
			Form.lump(b, Vector2.ZERO, Vector2(6.0, 4.8), ax, col, col.darkened(0.08), 0.34, 0.44)
			for k: float in [-2.4, 1.2]:
				b.quad(ax * k - sd * 4.4, ax * (k + 1.4) - sd * 4.4, ax * (k + 2.4) + sd * 4.0, ax * (k + 1.0) + sd * 4.0, Color(1, 1, 1, 0.42))
			b.polygon(Things.oval(Form.LIGHT * 2.4, Vector2(0.9, 1.7), Form.LIGHT, 9), Color(1, 1, 1, 0.8))
		"cup":
			# a plastic cup on its side, a mouthful of beer run out of it
			b.polygon(Things.oval(ax * 8.0, Vector2(4.4, 3.4), ax), Color(0.80, 0.62, 0.24, 0.45))
			Things.turned(b, Vector2.ZERO, ax, [[-4.6, 2.7], [4.4, 3.7]], Color(0.90, 0.92, 0.95), 0.2)
			b.polygon(Things.oval(ax * 4.8, Vector2(1.6, 3.8), ax), Form.INK)
			b.polygon(Things.oval(ax * 5.0, Vector2(1.0, 3.1), ax), Color(0.72, 0.74, 0.78))
		"programme":
			# the match programme, folded open
			Things.card(b, Things.bar(ax * -2.8, sd, 8.4, 5.6), Color(0.14, 0.30, 0.66), 0.7)
			Things.card(b, Things.bar(ax * 2.8, sd, 8.4, 5.6), Color(0.66, 0.12, 0.26), 0.7)
			b.circle(ax * 2.8, 1.7, Color(0.98, 0.82, 0.24))
			for k: float in [-2.0, 0.0, 2.0]:
				b.line(ax * -4.6 + sd * k, ax * -1.2 + sd * k, Color(0.95, 0.95, 0.92), 0.8)
		"napkin":
			# a paper napkin opened out, creased in four, the bar's name on it
			Things.card(b, PackedVector2Array([ax * -6.8 - sd * 6.0, ax * 6.2 - sd * 6.8, ax * 7.2 + sd * 5.4, ax * -5.4 + sd * 6.8]), Color(0.97, 0.96, 0.92), 0.7)
			b.line(ax * -6.0, ax * 6.6, Color(0.74, 0.76, 0.80), 0.8)
			b.line(sd * -6.2, sd * 6.2, Color(0.80, 0.81, 0.84), 0.7)
			b.line(ax * 1.6 + sd * 3.0, ax * 5.4 + sd * 2.6, Color(0.20, 0.46, 0.80), 1.3)
		"pintxo_prawn", "pintxo_tortilla", "pintxo_jamon":
			# a slice of baguette with its topping, the stick still through it
			Things.paper(b, ax * -2.0 + sd * 2.0, Vector2(9.4, 8.0), ax, Color(0.96, 0.94, 0.88), 6)
			b.polygon(Things.oval(Vector2.ZERO, Vector2(8.6, 6.4), ax, 18), Form.INK)
			Form.lump(b, Vector2.ZERO, Vector2(7.8, 5.6), ax, CRUST, CRUST.darkened(0.2), 0.1, 0.3)
			b.polygon(Things.oval(Vector2.ZERO, Vector2(6.8, 4.7), ax, 16), Color(0.98, 0.90, 0.70))
			match what:
				"pintxo_prawn":
					for e: float in [-1.0, 1.0]:
						var curl := Form.smooth([[ax * e * 3.4 - sd * 2.4, 1.0, Color(0.98, 0.62, 0.44), Color(0.92, 0.44, 0.30)], [ax * e * 5.0 + sd * 0.6, 1.7, Color(0.98, 0.62, 0.44), Color(0.92, 0.44, 0.30)],
							[ax * e * 2.6 + sd * 2.6, 1.9, Color(0.98, 0.62, 0.44), Color(0.92, 0.44, 0.30)], [ax * e * 0.6 + sd * 0.6, 1.2, Color(0.98, 0.62, 0.44), Color(0.92, 0.44, 0.30)]], 3)
						Form.outline(b, curl, 0.5)
						Form.tube(b, curl, 0.24, 0.3)
				"pintxo_tortilla":
					Things.box(b, Vector2.ZERO, sd, 7.4, 10.0, Color(0.96, 0.76, 0.28), 1.2, 0.0)
					for q: Vector2 in [Vector2(-2.6, -1.4), Vector2(2.0, 1.4), Vector2(3.0, -1.8)]:
						b.polygon(Things.oval(ax * q.x + sd * q.y, Vector2(1.3, 0.9), ax, 8), Color(0.78, 0.50, 0.18))
				_:
					Things.turned(b, sd * -1.4, ax, [[-5.0, 1.2], [0.0, 2.6], [5.0, 1.4]], Color(0.76, 0.20, 0.22), 0.2, 0.5)
					Things.turned(b, sd * 1.6, ax.rotated(-0.2), [[-5.0, 1.0], [0.6, 2.2], [5.0, 1.2]], Color(0.84, 0.32, 0.30), 0.2, 0.5)
					b.line(ax * -4.0 + sd * 0.4, ax * 4.6 - sd * 0.2, Color(0.98, 0.86, 0.80), 0.9)
			Things.rod(b, sd * 3.0 - ax * 1.0, sd * -9.0 + ax * 3.0, 1.0, Color(0.95, 0.84, 0.60), 0.45)
		"ticket":
			Things.card(b, Things.bar(Vector2.ZERO, sd, 4.4, 9.0), Color(0.95, 0.94, 0.90), 0.6)
			b.quad(ax * -4.5 - sd * 2.2, ax * -1.8 - sd * 2.2, ax * -1.8 + sd * 2.2, ax * -4.5 + sd * 2.2, Color(0.66, 0.12, 0.26))
			b.line(ax * -0.4 - sd * 0.8, ax * 3.4 - sd * 0.8, Color(0.24, 0.26, 0.32), 0.7)
			b.line(ax * -0.4 + sd * 0.8, ax * 2.2 + sd * 0.8, Color(0.24, 0.26, 0.32), 0.7)
		"parcel":
			# a parcel: brown card, its tape, the address label
			Things.box(b, Vector2.ZERO, sd, 11.0, 17.0, Color(0.80, 0.62, 0.40), 1.2, 0.0)
			b.quad(ax * -8.4 - sd * 1.2, ax * 8.4 - sd * 1.2, ax * 8.4 + sd * 1.2, ax * -8.4 + sd * 1.2, Color(0.93, 0.84, 0.62))
			Things.card(b, Things.bar(ax * 4.2 - sd * 2.8, sd, 3.4, 5.0), Color(0.97, 0.96, 0.92), 0.0)
			b.line(ax * 2.6 - sd * 3.2, ax * 5.8 - sd * 3.2, Color(0.24, 0.24, 0.28), 0.6)


# crinkled foil round the end of something, from `x0` to `x1` along it
static func _foil(b: ShapeBatch, ax: Vector2, x0: float, x1: float, r: float) -> void:
	var sd := ax.orthogonal()
	var n := 6
	var rim := PackedVector2Array()
	for k in range(n + 1):
		var y := float(k) / float(n) * 2.0 - 1.0
		rim.append(ax * (x1 + (1.4 if k % 2 == 0 else -1.0)) + sd * y * r)
	var edge := PackedVector2Array([ax * x0 - sd * r * 0.30])
	edge.append(ax * lerpf(x0, x1, 0.4) - sd * r * 0.86)
	edge.append_array(rim)
	edge.append(ax * lerpf(x0, x1, 0.4) + sd * r * 0.86)
	edge.append(ax * x0 + sd * r * 0.30)
	for grown: PackedVector2Array in Geometry2D.offset_polygon(edge, 0.8):
		b.polygon(grown, Form.INK)
	var root := ax * x0
	for k in range(n):
		var y := (float(k) + 0.5) / float(n) * 2.0 - 1.0
		var lit := (sd * y).dot(Form.LIGHT)
		var c := FOIL.lightened(clampf(lit, 0.0, 1.0) * 0.6) if k % 2 == 0 else FOIL.darkened(0.16 + clampf(-lit, 0.0, 1.0) * 0.24)
		var a := lerpf(x0, x1, 0.4)
		var y0 := float(k) / float(n) * 2.0 - 1.0
		var y1 := float(k + 1) / float(n) * 2.0 - 1.0
		b.quad(root + sd * y0 * r * 0.30, root + sd * y1 * r * 0.30, ax * a + sd * y1 * r * 0.86, ax * a + sd * y0 * r * 0.86, c)
		b.quad(ax * a + sd * y0 * r * 0.86, ax * a + sd * y1 * r * 0.86, rim[k + 1], rim[k], c.lightened(0.06))


# a torn wrapper: its crimped end, the body in its brand's two colours
static func _wrapper(b: ShapeBatch, ax: Vector2, col: Color, trim: Color) -> void:
	var sd := ax.orthogonal()
	var pts := PackedVector2Array([ax * -13.0 - sd * 5.0, ax * -11.0 - sd * 4.2, ax * 1.0 - sd * 5.6, ax * 3.0 - sd * 2.4, ax * 0.6, ax * 2.8 + sd * 3.0, ax * 0.8 + sd * 5.6,
		ax * -11.0 + sd * 4.2, ax * -13.0 + sd * 5.0])
	Things.card(b, pts, col, 0.8)
	b.quad(ax * -8.0 - sd * 4.4, ax * -4.0 - sd * 4.8, ax * -4.0 + sd * 4.8, ax * -8.0 + sd * 4.4, trim)
	for k in range(4):
		b.line(ax * -12.8 + sd * (float(k) * 2.4 - 3.6), ax * -11.2 + sd * (float(k) * 2.2 - 3.3), Color(1, 1, 1, 0.6), 0.7)
	var up := sd if sd.dot(Form.LIGHT) > 0.0 else -sd
	b.line(ax * -10.4 + up * 2.6, ax * 0.0 + up * 3.4, Color(1, 1, 1, 0.5), 1.0)


static func _loaf(b: ShapeBatch, ax: Vector2, x0: float, x1: float, r: float) -> void:
	var sd := ax.orthogonal()
	Things.turned(b, Vector2.ZERO, ax, [[x0, r * 0.7], [x0 + 3.0, r], [x1 - 2.0, r], [x1, r * 0.92]], CRUST, 0.18)
	var k := x0 + 3.0
	while k < x1 - 3.0:
		b.polygon(Things.oval(ax * k, Vector2(2.6, 1.0), (ax + sd * 0.8).normalized(), 9), Color(0.97, 0.84, 0.58))
		k += 4.2


static func _filling(b: ShapeBatch, ax: Vector2, x: float, r: float, meat: Color, fat: Color) -> void:
	var sd := ax.orthogonal()
	b.polygon(Things.oval(ax * x, Vector2(2.6, r + 0.8), ax), Form.INK)
	b.polygon(Things.oval(ax * x, Vector2(1.9, r), ax), Color(0.98, 0.90, 0.72))
	Things.turned(b, ax * (x + 0.8), sd, [[-r * 0.9, 0.9], [-r * 0.3, 1.8], [r * 0.4, 1.5], [r * 1.05, 1.0]], meat, 0.2, 0.0)
	b.line(ax * (x + 1.0) - sd * r * 0.6, ax * (x + 1.2) + sd * r * 0.6, fat, 0.8)


static func _sugar(b: ShapeBatch, ax: Vector2, sd: Vector2, n: int, w: float, h: float) -> void:
	for k in range(n):
		var q := ax * (Things._h(float(k) * 3.1) * 2.0 - 1.0) * w + sd * (Things._h(float(k) * 5.7 + 1.0) * 2.0 - 1.0) * h
		b.circle(q, 0.6 + 0.4 * Things._h(float(k)), Color(1.0, 0.98, 0.94))
