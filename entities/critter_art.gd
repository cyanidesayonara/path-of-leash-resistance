extends RefCounted

# The small animals of a walk, seen from above in the same rounded, inked
# shading as the dogs and the people (entities/form.gd): the pigeons, gulls
# and parakeets, the squirrel, the rat, and the mallard with her ducklings.
# A body and a head keep their shape, so each is drawn once per way it faces
# (ShapeBatch.rigid); what moves (wings, tails, feet) is drawn each frame.
# Drawing only.

const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")

const EYE := Color(0.06, 0.05, 0.05)

# each bird: size, body, back, wing, wingtip, head, bill, eye, feet, tail length
const BIRDS := {
	"pigeon": {"s": 1.25, "body": Color(0.62, 0.65, 0.72), "wing": Color(0.74, 0.76, 0.82), "tip": Color(0.26, 0.27, 0.34),
		"head": Color(0.40, 0.44, 0.54), "bill": Color(0.32, 0.29, 0.31), "eye": Color(0.98, 0.52, 0.16), "feet": Color(0.86, 0.36, 0.36), "tail": 9.4},
	"gull": {"s": 1.6, "body": Color(0.98, 0.98, 0.97), "wing": Color(0.72, 0.77, 0.84), "tip": Color(0.14, 0.14, 0.17),
		"head": Color(0.99, 0.99, 0.98), "bill": Color(0.99, 0.80, 0.18), "eye": Color(0.98, 0.84, 0.30), "feet": Color(0.96, 0.66, 0.42), "tail": 8.6},
	"parakeet": {"s": 1.2, "body": Color(0.44, 0.78, 0.28), "wing": Color(0.30, 0.64, 0.26), "tip": Color(0.18, 0.40, 0.72),
		"head": Color(0.60, 0.84, 0.36), "bill": Color(0.97, 0.66, 0.36), "eye": EYE, "feet": Color(0.60, 0.56, 0.54), "tail": 14.5},
}


# A bird at `at`, facing `fwd`. `step` is its walk in radians, `nod` how far
# the head is forward, `peck` 0..1 with its bill to the ground.
static func bird_stood(b: ShapeBatch, kind: String, at: Vector2, fwd: Vector2, step := 0.0, nod := 0.0) -> void:
	var look: Dictionary = BIRDS[kind]
	var s: float = look.s
	var side := fwd.orthogonal()
	for e: float in [-1.0, 1.0]:
		var foot := at + fwd * (1.4 + sin(step + (PI if e > 0.0 else 0.0)) * 1.4) * s + side * e * 1.8 * s
		for k: float in [-0.5, 0.0, 0.5]:
			b.line(foot, foot + fwd.rotated(k) * 2.5 * s, look.feet, 0.7 * s)
	b.rigid(hash([31, kind]), at, fwd, _build_folded.bind(kind))
	b.rigid(hash([32, kind]), at + fwd * (4.5 * s + nod), fwd, _build_bird_head.bind(kind))


# `flap` -1..1, wings down to up
static func bird_flying(b: ShapeBatch, kind: String, at: Vector2, fwd: Vector2, flap: float) -> void:
	var look: Dictionary = BIRDS[kind]
	var s: float = look.s
	var side := fwd.orthogonal()
	var span := (14.5 + flap * 2.6) * s
	for e: float in [-1.0, 1.0]:
		var o := side * e
		# the wing: a straight leading edge to the wrist, swept back to the tip,
		# the trailing edge in feathers
		var root := at + fwd * 3.0 * s + o * 1.6 * s
		var wrist := at + fwd * (4.0 - flap * 1.2) * s + o * span * 0.52
		var tip := at - fwd * (1.4 + flap * 2.0) * s + o * span
		var hind := at - fwd * 3.2 * s + o * 1.8 * s
		var pts := PackedVector2Array([root, wrist, tip])
		var feathers := 4
		for k in range(1, feathers):
			var u := float(k) / float(feathers)
			var on := tip.lerp(hind, u)
			pts.append(on + fwd * 1.1 * s)
			pts.append(on - fwd * 0.7 * s)
		pts.append(hind)
		for grown: PackedVector2Array in Geometry2D.offset_polygon(pts, 0.8):
			b.polygon(grown, Form.INK)
		var lit := clampf(o.dot(Form.LIGHT) * 0.14 + flap * 0.06, -0.2, 0.2)
		var wing: Color = look.wing
		wing = wing.lightened(lit) if lit > 0.0 else wing.darkened(-lit * 1.4)
		b.polygon(pts, wing)
		var tcol: Color = look.tip
		b.polygon(PackedVector2Array([wrist.lerp(tip, 0.40), tip, tip.lerp(hind, 0.25) + fwd * 1.1 * s]), tcol)
		b.line(root, wrist, wing.lightened(0.22), 1.0 * s)
		b.line(root.lerp(hind, 0.5), wrist.lerp(tip, 0.45).lerp(hind, 0.25), wing.darkened(0.20), 0.6 * s)
	b.rigid(hash([33, kind]), at, fwd, _build_flying_body.bind(kind))
	b.rigid(hash([32, kind]), at + fwd * 5.4 * s, fwd, _build_bird_head.bind(kind))


static func _tail(b: ShapeBatch, fwd: Vector2, look: Dictionary, spread: float) -> void:
	var s: float = look.s
	var side := fwd.orthogonal()
	var ln: float = look.tail * s
	var pts := PackedVector2Array([-fwd * 3.0 * s + side * 1.6 * s, -fwd * ln * 0.94 + side * spread * s, -fwd * ln, -fwd * ln * 0.94 - side * spread * s, -fwd * 3.0 * s - side * 1.6 * s])
	var col: Color = look.body
	Things.card(b, pts, (look.tip as Color) if ln > 15.0 else col.darkened(0.08), 0.8)
	if look.tip != look.body and ln <= 15.0:
		b.quad(-fwd * ln * 0.78 + side * spread * 0.88 * s, -fwd * ln * 0.94 + side * spread * s, -fwd * ln * 0.94 - side * spread * s, -fwd * ln * 0.78 - side * spread * 0.88 * s, look.tip)
	b.line(-fwd * 3.0 * s, -fwd * ln * 0.94, col.darkened(0.35), 0.6)


static func _bird_body(b: ShapeBatch, fwd: Vector2, look: Dictionary) -> void:
	var s: float = look.s
	var col: Color = look.body
	var rim := col.darkened(0.10)
	var rows := Form.smooth([[fwd * 5.0 * s, 1.5 * s, col, rim], [fwd * 2.6 * s, 3.1 * s, col, rim], [-fwd * 0.6 * s, 3.7 * s, col, rim],
		[-fwd * 4.0 * s, 2.2 * s, col, rim], [-fwd * 6.0 * s, 0.9 * s, col, rim]], 3)
	Form.outline(b, rows, 0.9)
	Form.tube(b, rows, 0.16, 0.36)


static func _build_folded(b: ShapeBatch, fwd: Vector2, kind: String) -> void:
	var look: Dictionary = BIRDS[kind]
	var s: float = look.s
	var side := fwd.orthogonal()
	_tail(b, fwd, look, 1.7)
	_bird_body(b, fwd, look)
	# the folded wings, one either side of the back, their tips crossing at the tail
	for e: float in [-1.0, 1.0]:
		var o := side * e
		var wing: Color = look.wing
		var rows := Form.smooth([[fwd * 3.0 * s + o * 2.1 * s, 0.7 * s, wing, wing.darkened(0.1)], [fwd * 0.6 * s + o * 2.5 * s, 1.7 * s, wing, wing.darkened(0.1)],
			[-fwd * 3.2 * s + o * 1.7 * s, 1.4 * s, wing, wing.darkened(0.1)], [-fwd * 7.0 * s + o * 0.4 * s, 0.5 * s, look.tip, look.tip]], 3)
		Form.outline(b, rows, 0.45, Color(Form.INK, 0.75))
		Form.tube(b, rows, 0.18, 0.34)
		if kind == "pigeon":
			# its two dark bars across each wing
			for k in range(2):
				var x := -0.7 - float(k) * 1.9
				b.line((fwd * x + o * 3.8) * s, (fwd * (x - 0.8) + o * 1.0) * s, look.tip, 1.0 * s)
		elif kind == "parakeet":
			b.line((fwd * 0.4 + o * 3.6) * s, (-fwd * 3.6 + o * 2.6) * s, look.tip, 0.9 * s)
	if kind == "pigeon":
		_sheen(b, fwd, s)


# the green and purple of a pigeon's neck
static func _sheen(b: ShapeBatch, fwd: Vector2, s: float) -> void:
	Form.lump(b, fwd * 3.7 * s, Vector2(1.9, 2.5) * s, fwd, Color(0.30, 0.62, 0.52), Color(0.52, 0.34, 0.62), 0.24, 0.3)


static func _build_flying_body(b: ShapeBatch, fwd: Vector2, kind: String) -> void:
	var look: Dictionary = BIRDS[kind]
	_tail(b, fwd, look, 3.4)
	_bird_body(b, fwd, look)
	if kind == "pigeon":
		_sheen(b, fwd, look.s)
	elif kind == "gull":
		var s: float = look.s
		Form.lump(b, -fwd * 0.4 * s, Vector2(3.0, 2.5) * s, fwd, look.wing, look.wing, 0.16, 0.26)


static func _build_bird_head(b: ShapeBatch, fwd: Vector2, kind: String) -> void:
	var look: Dictionary = BIRDS[kind]
	var s: float = look.s
	var side := fwd.orthogonal()
	var bill: Color = look.bill
	var out := 4.5 if kind == "gull" else 3.9
	Things.card(b, PackedVector2Array([fwd * 1.4 * s + side * 1.0 * s, fwd * out * 0.8 * s + side * 0.5 * s, fwd * out * s, fwd * out * 0.8 * s - side * 0.5 * s, fwd * 1.4 * s - side * 1.0 * s]), bill, 0.6)
	if kind == "gull":
		b.circle(fwd * 3.6 * s, 0.55 * s, Color(0.90, 0.20, 0.16))
	b.circle(Vector2.ZERO, 2.45 * s + 0.8, Form.INK)
	Form.lump(b, Vector2.ZERO, Vector2(2.5, 2.4) * s, fwd, look.head, (look.head as Color).darkened(0.08), 0.2, 0.34)
	if kind == "pigeon":
		b.circle(fwd * 2.2 * s, 0.7 * s, Color(0.95, 0.94, 0.92))   # the white cere over its bill
	elif kind == "parakeet":
		b.polygon(Things.oval(fwd * 1.2 * s, Vector2(1.0, 1.7) * s, fwd, 10), Color(0.80, 0.86, 0.82))
	for e: float in [-1.0, 1.0]:
		var eye := (fwd * 0.6 + side * e * 1.5) * s
		if look.eye != EYE:
			b.circle(eye, 0.75 * s, look.eye)
		b.circle(eye, 0.42 * s, EYE)


# --- the squirrel ----------------------------------------------------------------------

const RUSSET := Color(0.80, 0.40, 0.16)
const CREAM := Color(0.98, 0.89, 0.72)


# `run` 0..1, `up` sat up alert, `flick` the tail's twitch, `step` its gallop
static func squirrel(b: ShapeBatch, at: Vector2, fwd: Vector2, run: float, up: bool, flick: float, step: float) -> void:
	var side := fwd.orthogonal()
	# the tail, as big as the rest of it: out behind at a run, curled round
	# beside it stood still
	var curl := 1.0 - run
	var root := at - fwd * 5.0
	var keys: Array = []
	var p := root
	var lens := [0.0, 4.0, 4.4, 4.2, 3.4, 2.0]
	var radii := [1.7, 3.2, 4.4, 4.5, 3.3, 0.9]
	for k in range(6):
		var u := float(k) / 5.0
		p += (-fwd).rotated((1.9 * curl * u + flick * u) if k > 0 else 0.0) * float(lens[k])
		var col := RUSSET.lerp(Color(0.97, 0.66, 0.36), u * 0.8)
		keys.append([p, float(radii[k]) * (1.0 - run * 0.16), col, col.darkened(0.20)])
	var tail := Form.rounded(Form.smooth(keys, 3))
	Form.outline(b, tail, 0.9)
	Form.tube(b, tail, 0.12, 0.34)
	# the fur of it, combed back from the middle
	for k in range(1, 5):
		var q: Vector2 = keys[k][0]
		var d := ((keys[k + 1][0] as Vector2) - (keys[k - 1][0] as Vector2)).normalized()
		for e: float in [-1.0, 1.0]:
			Form.lock(b, q + d.orthogonal() * e * 0.8, d.rotated(e * 0.55), float(radii[k]) * 1.15, 1.0, (keys[k][2] as Color).lightened(0.18), e * 0.8)
	var stride := sin(step) * 2.6 * run
	for e: float in [-1.0, 1.0]:
		# haunches and feet
		_paw(b, at - fwd * (3.0 + stride) + side * e * 4.4, fwd.rotated(-e * 0.2), RUSSET.darkened(0.25), 2.2)
		if not up:
			_paw(b, at + fwd * (4.4 + stride) + side * e * 3.0, fwd, RUSSET.darkened(0.25), 1.6)
	b.rigid(hash([34, up]), at, fwd, _build_squirrel.bind(up))
	b.rigid(35, at + fwd * (7.0 if not up else 6.0) + fwd * run, fwd, _build_squirrel_head)


static func _paw(b: ShapeBatch, at: Vector2, fwd: Vector2, col: Color, r: float) -> void:
	b.polygon(Things.oval(at, Vector2(r + 0.7, r * 0.7 + 0.7), fwd, 10), Form.INK)
	b.polygon(Things.oval(at, Vector2(r, r * 0.7), fwd, 10), col)


static func _build_squirrel(b: ShapeBatch, fwd: Vector2, up: bool) -> void:
	var side := fwd.orthogonal()
	var rim := RUSSET.darkened(0.12)
	var rows := Form.smooth([[-fwd * 5.4, 2.0, RUSSET, rim], [-fwd * 2.4, 4.4, RUSSET, rim], [fwd * 1.6, 3.7, RUSSET, rim], [fwd * 5.4, 2.4, RUSSET, rim]], 3)
	Form.outline(b, rows, 0.9)
	Form.tube(b, rows, 0.14, 0.4)
	b.line(-fwd * 4.0, fwd * 3.0, RUSSET.darkened(0.22), 1.1)
	if up:
		# sat up, its paws together at its chest, a hazelnut in them
		b.polygon(Things.oval(fwd * 5.0, Vector2(2.0, 2.6), fwd, 12), CREAM)
		Things.ball(b, fwd * 8.6, 1.7, Color(0.66, 0.42, 0.20), 0.3, 0.6)
		for e: float in [-1.0, 1.0]:
			_paw(b, fwd * 7.8 + side * e * 1.9, fwd.rotated(-e * 0.6), RUSSET.darkened(0.15), 1.5)


static func _build_squirrel_head(b: ShapeBatch, fwd: Vector2) -> void:
	var side := fwd.orthogonal()
	for e: float in [-1.0, 1.0]:
		# the ears and their long tufts
		var root := -fwd * 0.6 + side * e * 2.2
		Things.card(b, PackedVector2Array([root + side * e * 1.4 + fwd * 0.8, root - fwd * 4.2 + side * e * 1.8, root - fwd * 0.6 - side * e * 1.0]), RUSSET.darkened(0.12), 0.7)
	var rows := Form.smooth([[-fwd * 1.8, 2.3, RUSSET, RUSSET.darkened(0.1)], [fwd * 0.6, 3.0, RUSSET, RUSSET.darkened(0.1)], [fwd * 3.0, 1.8, RUSSET, RUSSET.darkened(0.1)], [fwd * 4.2, 0.9, CREAM, CREAM]], 3)
	Form.outline(b, rows, 0.8)
	Form.tube(b, rows, 0.18, 0.34)
	for e: float in [-1.0, 1.0]:
		b.polygon(Things.oval(fwd * 2.6 + side * e * 1.3, Vector2(1.3, 0.8), fwd, 9), CREAM)
		b.circle(fwd * 0.9 + side * e * 1.9, 1.05, EYE)
		b.circle(fwd * 0.9 + side * e * 1.9 + Vector2(-0.3, -0.4), 0.35, Color.WHITE)
	b.circle(fwd * 4.7, 0.75, Color(0.24, 0.13, 0.12))


# --- the rat ---------------------------------------------------------------------------

const RAT := Color(0.52, 0.49, 0.50)
const PINK := Color(0.93, 0.66, 0.64)


# `sway` moves its tail (radians)
static func rat(b: ShapeBatch, at: Vector2, fwd: Vector2, run: float, sway: float, step: float) -> void:
	var side := fwd.orthogonal()
	var keys: Array = []
	for k in range(6):
		var u := float(k) / 5.0
		keys.append([at - fwd * (4.6 + u * 13.0) + side * sin(sway + u * 3.0) * u * 3.6, lerpf(1.25, 0.35, u), PINK.darkened(0.10), PINK.darkened(0.24)])
	var tail := Form.rounded(Form.smooth(keys, 3))
	Form.outline(b, tail, 0.65)
	Form.tube(b, tail, 0.2, 0.3)
	var stride := sin(step) * 1.8 * run
	for e: float in [-1.0, 1.0]:
		_paw(b, at - fwd * (2.6 + stride * e) + side * e * 3.9, fwd, PINK, 1.3)
		_paw(b, at + fwd * (3.4 + stride * e) + side * e * 2.9, fwd, PINK, 1.1)
	b.rigid(36, at, fwd, _build_rat)


static func _build_rat(b: ShapeBatch, fwd: Vector2) -> void:
	var side := fwd.orthogonal()
	var rim := RAT.darkened(0.14)
	var rows := Form.smooth([[-fwd * 5.4, 1.8, RAT, rim], [-fwd * 2.4, 4.0, RAT, rim], [fwd * 1.8, 3.4, RAT, rim], [fwd * 5.4, 2.5, RAT, rim], [fwd * 8.6, 1.1, RAT.lightened(0.14), rim]], 3)
	Form.outline(b, rows, 0.9)
	Form.tube(b, rows, 0.16, 0.4)
	for k in range(3):
		Form.lock(b, -fwd * (0.4 + float(k) * 1.6) + side * (float(k % 2) * 2.0 - 1.0), -fwd, 2.6, 0.6, RAT.darkened(0.25))
	for e: float in [-1.0, 1.0]:
		for k: float in [-0.35, 0.1]:
			b.line(fwd * 8.0 + side * e * 0.8, fwd * 8.6 + (side * e).rotated(-e * k) * 4.0, Color(0.95, 0.93, 0.90, 0.65), 0.4)
		b.circle(fwd * 3.6 + side * e * 2.7, 2.2, Form.INK)
		b.circle(fwd * 3.6 + side * e * 2.7, 1.55, PINK)
		b.circle(fwd * 3.9 + side * e * 2.6, 0.8, PINK.darkened(0.2))
		b.circle(fwd * 6.2 + side * e * 1.5, 0.8, EYE)
		b.circle(fwd * 6.2 + side * e * 1.5 + Vector2(-0.2, -0.3), 0.28, Color.WHITE)
	b.circle(fwd * 9.7, 0.95, PINK.darkened(0.12))


# --- the ducks -------------------------------------------------------------------------

const BILL := Color(0.99, 0.60, 0.14)
const HEN := Color(0.66, 0.48, 0.29)
const FLUFF := Color(1.0, 0.86, 0.30)


static func hen(b: ShapeBatch, at: Vector2, fwd: Vector2, step: float) -> void:
	_webs(b, at, fwd, step, 1.0)
	b.rigid(37, at, fwd, _build_hen)


static func duckling(b: ShapeBatch, at: Vector2, fwd: Vector2, step: float) -> void:
	_webs(b, at, fwd, step, 0.55)
	b.rigid(38, at, fwd, _build_duckling)


# the webbed feet, one after the other out from under
static func _webs(b: ShapeBatch, at: Vector2, fwd: Vector2, step: float, s: float) -> void:
	var side := fwd.orthogonal()
	for e: float in [-1.0, 1.0]:
		var foot := at + (fwd * (0.5 + sin(step + (PI if e > 0.0 else 0.0)) * 3.0) + side * e * 5.4) * s
		var web := fwd.rotated(-e * 0.25)
		b.polygon(PackedVector2Array([foot - web * 1.4 * s, foot + web.rotated(0.55) * 4.0 * s, foot + web.rotated(-0.55) * 4.0 * s]), BILL.darkened(0.12))


static func _build_hen(b: ShapeBatch, fwd: Vector2) -> void:
	var side := fwd.orthogonal()
	Things.card(b, PackedVector2Array([-fwd * 7.0 + side * 3.6, -fwd * 13.4 + side * 1.8, -fwd * 14.2, -fwd * 13.4 - side * 1.8, -fwd * 7.0 - side * 3.6]), HEN.lightened(0.16), 0.9)
	var rim := HEN.darkened(0.12)
	var rows := Form.smooth([[-fwd * 9.6, 2.2, HEN, rim], [-fwd * 5.0, 5.4, HEN, rim], [fwd * 0.6, 6.2, HEN, rim], [fwd * 5.0, 4.4, HEN, rim], [fwd * 8.0, 2.8, HEN, rim]], 3)
	Form.outline(b, rows, 1.0)
	Form.tube(b, rows, 0.14, 0.4)
	# each feather of the back with its pale edge
	for r in range(4):
		for k in range(3):
			var q := fwd * (3.4 - float(r) * 2.7) + side * ((float(k) - 1.0) * 2.7 + (1.1 if r % 2 == 0 else -1.1) * 0.5)
			Form.lock(b, q, -fwd, 3.2, 1.9, HEN.lightened(0.24))
			Form.lock(b, q + fwd * 0.4, -fwd, 2.7, 1.5, HEN.darkened(0.30))
	for e: float in [-1.0, 1.0]:
		var o := side * e
		var w := HEN.darkened(0.10)
		var wing := Form.smooth([[fwd * 4.0 + o * 4.2, 1.0, w, w], [fwd * 0.6 + o * 5.0, 2.3, w, w], [-fwd * 4.6 + o * 4.0, 2.0, w, w], [-fwd * 10.0 + o * 1.4, 0.7, w.darkened(0.2), w]], 3)
		Form.outline(b, wing, 0.6)
		Form.tube(b, wing, 0.16, 0.36)
		# the blue flash, edged in white
		var flash := (-fwd * 4.2 - o * 1.1).normalized()
		b.polygon(Things.oval(-fwd * 4.3 + o * 4.4, Vector2(2.9, 1.25), flash, 12), Color(0.93, 0.92, 0.88))
		b.polygon(Things.oval(-fwd * 4.3 + o * 4.4, Vector2(2.3, 0.75), flash, 12), Color(0.24, 0.38, 0.72))
	var hc := fwd * 9.4
	_build_bill(b, hc + fwd * 2.4, fwd, 1.0)
	b.polygon(Things.oval(hc, Vector2(4.6, 4.2), fwd, 16), Form.INK)
	Form.lump(b, hc, Vector2(3.8, 3.4), fwd, HEN.lightened(0.20), HEN, 0.16, 0.34)
	b.polygon(Things.oval(hc - fwd * 0.4, Vector2(3.0, 1.2), fwd, 12), HEN.darkened(0.35))
	for e: float in [-1.0, 1.0]:
		b.line(hc + fwd * 2.8 + side * e * 1.2, hc - fwd * 2.0 + side * e * 2.7, HEN.darkened(0.42), 0.8)
		b.circle(hc + fwd * 1.0 + side * e * 2.2, 0.85, EYE)
		b.circle(hc + fwd * 1.0 + side * e * 2.2 + Vector2(-0.2, -0.3), 0.3, Color.WHITE)


static func _build_bill(b: ShapeBatch, at: Vector2, fwd: Vector2, s: float) -> void:
	var rows := Form.smooth([[at, 1.5 * s, BILL, BILL.darkened(0.1)], [at + fwd * 2.6 * s, 1.5 * s, BILL, BILL.darkened(0.1)], [at + fwd * 4.6 * s, 1.7 * s, BILL, BILL.darkened(0.1)]], 2)
	Form.outline(b, rows, 0.7)
	Form.tube(b, rows, 0.24, 0.28)
	for e: float in [-1.0, 1.0]:
		b.circle(at + fwd * 2.2 * s + fwd.orthogonal() * e * 0.55 * s, 0.28 * s, BILL.darkened(0.5))


static func _build_duckling(b: ShapeBatch, fwd: Vector2) -> void:
	var side := fwd.orthogonal()
	var rim := FLUFF.darkened(0.12)
	var rows := Form.smooth([[-fwd * 6.0, 0.8, FLUFF, rim], [-fwd * 3.2, 3.4, FLUFF, rim], [fwd * 0.2, 4.0, FLUFF, rim], [fwd * 3.0, 2.6, FLUFF, rim]], 3)
	Form.outline(b, rows, 0.9)
	Form.tube(b, rows, 0.14, 0.32)
	b.polygon(Things.oval(-fwd * 1.8, Vector2(3.0, 1.7), fwd, 12), Color(0.60, 0.44, 0.18, 0.7))
	for e: float in [-1.0, 1.0]:
		# stubby wings
		b.polygon(Things.oval(-fwd * 0.8 + side * e * 3.3, Vector2(2.5, 1.4), fwd.rotated(-e * 0.25), 10), Form.INK)
		b.polygon(Things.oval(-fwd * 0.8 + side * e * 3.2, Vector2(1.9, 0.9), fwd.rotated(-e * 0.25), 10), FLUFF.darkened(0.08))
	var hc := fwd * 4.4
	_build_bill(b, hc + fwd * 1.8, fwd, 0.6)
	b.circle(hc, 3.5, Form.INK)
	Form.lump(b, hc, Vector2(2.75, 2.75), fwd, FLUFF.lightened(0.1), rim, 0.2, 0.3)
	b.polygon(Things.oval(hc - fwd * 0.7, Vector2(1.7, 0.9), fwd, 9), Color(0.60, 0.44, 0.18, 0.7))
	for e: float in [-1.0, 1.0]:
		b.circle(hc + fwd * 0.8 + side * e * 1.7, 0.75, EYE)
		b.circle(hc + fwd * 0.8 + side * e * 1.7 + Vector2(-0.2, -0.3), 0.26, Color.WHITE)
