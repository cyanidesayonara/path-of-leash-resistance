extends Node2D

# The wild boar stampede pursuers for Walk 20: Els Senglars (Collserola).
# The sounder charging down the trail line abreast: the mama in the middle,
# a big boar on each flank and the striped piglets between, dust kicked up
# behind them. The same animals are in the walk's film (intro/film_boars.gd),
# seen side on.
# They run as a herd of bodies (systems/chase_squad.gd): each boar charges for
# its place in the line and goes round anything solid, scattering litter, and
# the line slows for whoever is held up. Muck does not bother a boar: they
# run straight through what she left. The catch is theirs: a snout and the
# line while it holds together.
# Implements the standard chase threat interface (setup, advance, caught,
# gap_to, threat_boundary, sweep_junk) so systems/home_chase drives it.

const ShapeBatch := preload("res://systems/shape_batch.gd")

const FUR_DARK := Color(0.18, 0.16, 0.15)
const FUR_BRISTLE := Color(0.28, 0.24, 0.22)
const SNOUT_PINK := Color(0.72, 0.52, 0.50)
const TUSK_WHITE := Color(0.95, 0.94, 0.88)
const EYE_RED := Color(0.85, 0.20, 0.15)
const HOOF_DARK := Color(0.12, 0.10, 0.09)

# Piglet colours (striped rayones)
const PIG_BASE := Color(0.48, 0.38, 0.28)
const PIG_STRIPE := Color(0.75, 0.65, 0.48)
# the sow's coat, as the film has it (intro/film_boars.gd)
const SOW_FUR := Color(0.23, 0.18, 0.15)
const SOW_GRIZZLE := Color(0.44, 0.37, 0.31)
const SOW_BELLY := Color(0.13, 0.10, 0.09)
const SOW_CREST := Color(0.52, 0.44, 0.36)
# half the body's width down its length, rump (top) to shoulders and neck
const BODY_W: Array[Vector2] = [Vector2(3, -50), Vector2(9, -47), Vector2(13, -40), Vector2(16, -28),
	Vector2(20, -12), Vector2(25, 2), Vector2(29, 14), Vector2(27, 22), Vector2(18, 29)]
const SOW_HAIR: Array[Vector2] = [Vector2(12, -30), Vector2(16, -16), Vector2(19, -2), Vector2(21, 10),
	Vector2(9, -20), Vector2(13, 4)]

const INK := Color(0.05, 0.04, 0.06)
const DUST := Color(0.62, 0.50, 0.36)
# the line, west to east: [scale, piglet, how far ahead of the line it runs]
const SOUNDER := [[0.95, false, 0.0], [0.55, true, 6.0], [1.2, false, 10.0], [0.55, true, 4.0], [0.95, false, 0.0]]

const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const Squad := preload("res://systems/chase_squad.gd")
const BOAR_R := 22.0
const BOAR_REACH := 46.0          # the snout and tusks, ahead of the body
const BOAR_BACK := 50.0
const HELD_SOUNDS := ["SNORT", "squeal", "GRUNT"]
const SURGE := 0.26
const CATCH_UP := 1.35
const JAM_SECS := 3.0

var main: Node2D
var speed := 142.0
var cur_speed := 142.0
var front_y := 0.0
var cx := 640.0
var half := 280.0
var rumble := 0.0
var kind := "boars"
var sway := 0.0
var sway_v := 0.0
var heading := 0.0
var jams: Array[Vector2] = []
var jam_t := 0.0
var jam_side := 0.0
var jam_at := Vector2(INF, INF)
var kerb_blocks: Array[Rect2] = []
var jammed_now := false
var freed_now := false
var squad = Squad.new()


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, boar_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = boar_speed
	cur_speed = boar_speed
	var slots: Array = []
	var mw := half * 0.72
	for i in range(SOUNDER.size()):
		slots.append(lerpf(-mw + 26.0, mw - 26.0, float(i) / float(SOUNDER.size() - 1)))
	squad.setup(slots, Vector2(cx, front_y), BOAR_R, BOAR_REACH, BOAR_BACK)


func advance(delta: float, gap := -1.0, aim := 0.0) -> void:
	rumble += delta
	jammed_now = false
	freed_now = false
	if jam_t > 0.0:
		jam_t -= delta
		cur_speed = 0.0
		if jam_t <= 0.0:
			freed_now = true
		_run(delta)
		return

	var lurch := sin(rumble * 1.3) * 0.5 + sin(rumble * 3.1) * 0.3
	var mult := 1.0 + SURGE * lurch
	if gap > 680.0:
		mult = maxf(mult, CATCH_UP)
	cur_speed = speed * mult * squad.pace()
	front_y += cur_speed * delta

	# Check for jams (acorn piles, picnic benches)
	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			break

	# Steer towards dog's x position with heavier inertia
	var target_sway: float = clampf(aim, -half * 0.55, half * 0.55)
	sway_v += (target_sway - sway) * 4.2 * delta
	sway_v *= exp(-2.8 * delta)
	sway += sway_v * delta
	position = Vector2(cx + sway, front_y)
	_run(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if main != null:
		squad.run(main, delta, Vector2(cx + sway, front_y), cur_speed if jam_t <= 0.0 else 0.0, false, HELD_SOUNDS, false, "")


func jammed() -> bool:
	return jam_t > 0.0


func threat_boundary() -> float:
	return squad.front()


# a snout, the line while it holds, or behind the whole herd (whoever slipped
# by went under it, rather than the boars running on home without them)
func caught(p: Vector2) -> bool:
	return squad.caught(p)


func gap_to(p: Vector2) -> float:
	return p.y - squad.front()


func sweep_junk(junk: Array) -> int:
	return squad.sweep_junk(junk)


func _draw() -> void:
	# home_chase keeps the node at (walk_cx, front_y); caught() reads the sway.
	# The line spans what caught() catches (half * 0.72 either side), every
	# snout at the catch line and the bodies running back into its depth.
	var b := ShapeBatch.new(self)
	# the dust they raise, behind each of them
	for i in range(mini(SOUNDER.size(), squad.members.size())):
		var at: Vector2 = (squad.members[i]["pos"] as Vector2) - global_position
		for k in range(3):
			var f := fposmod(rumble * 1.6 + float(i * 3 + k) * 0.31, 1.0)
			Look.puff(b, at + Vector2(sin(float(i * 3 + k) * 2.7) * 18.0, -60.0 - f * 70.0), 14.0 + f * 24.0, Color(DUST, 0.50 * (1.0 - f)))
	# each where it really is (systems/chase_squad.gd); held up, it scrabbles
	for i in range(mini(SOUNDER.size(), squad.members.size())):
		var st: Array = SOUNDER[i]
		var held: bool = float(squad.members[i]["stuck_t"]) > 0.4
		var at: Vector2 = (squad.members[i]["pos"] as Vector2) - global_position
		boar(b, at + Vector2(0.0, BOAR_BACK - 14.0 + float(st[2])), float(st[0]),
			rumble * (30.0 if held else 16.0) + float(i) * 1.3, bool(st[1]))
	b.flush()


# one of the sounder from above, its snout at `snout`, running along `fwd`
# (south, for the stampede), the way
# the film draws the sow side on (intro/film_boars.gd): a heavy wedge, all
# shoulders, the hackles up in a ragged crest down the spine, grizzled flanks,
# ears flat back, the long head ending in the pink snout disc. An adult has
# curved tusks hooking out of the jaw and red eyes glowing under a scowl; a
# piglet has stripes and a piglet's eyes. Not `angry`, she is a mother out with
# her young (entities/boar.gd): dark eyes and no steam.
static func boar(b: ShapeBatch, snout: Vector2, k: float, phase: float, piglet: bool, fwd := Vector2.DOWN, angry := true) -> void:
	# drawn at one size about the snout, then grown to hers: x across her, y
	# along her toward the snout
	var from := b.size()
	var c := snout - fwd * 50.0
	var X := Transform2D(fwd.orthogonal(), fwd, c)
	b.glow(c + Vector2(6.0, 8.0), 44.0, Color(0.05, 0.06, 0.08, 0.34), 0.45)
	# legs, two pairs, galloping
	var g := sin(phase) * 6.0
	for s: float in [-1.0, 1.0]:
		for pair: Array in [[Vector2(s * 18.0, 14.0), Vector2(s * 21.0, 20.0 + g * s)], [Vector2(s * 12.0, -30.0), Vector2(s * 16.0, -28.0 - g * s)]]:
			b.capsule(X * (pair[0] as Vector2), X * (pair[1] as Vector2), 5.6, INK)
			b.circle(X * ((pair[1] as Vector2) + Vector2(-1.2, 1.4)), 2.2, HOOF_DARK.lightened(0.25))
	# the tail, flicking, a tassel at its end
	var te := X * Vector2(sin(phase * 0.7) * 5.0, -58.0)
	b.line(X * Vector2(0, -47), te, INK, 2.6)
	for s: float in [-1.0, 0.0, 1.0]:
		b.line(te, te + X.basis_xform(Vector2(s * 3.0, -5.0)), INK, 1.8)
	b.rigid(hash(["boar", piglet]), c, fwd, _build_piglet if piglet else _build_sow)
	if not piglet and not angry:
		for s: float in [-1.0, 1.0]:
			var e := X * Vector2(s * 8.2, 33.6)
			b.circle(e, 2.6, Color(0.40, 0.27, 0.16))
			b.circle(e, 1.6, INK)
			b.circle(e + Vector2(-0.7, -0.7), 0.7, Color.WHITE)
	elif not piglet:
		# her small red eyes, burning under the scowl
		for s: float in [-1.0, 1.0]:
			b.glow(X * Vector2(s * 8.4, 33.4), 11.0, Color(EYE_RED, 0.60), 0.2)
			b.circle(X * Vector2(s * 8.2, 33.6), 2.9, EYE_RED)
			b.circle(X * Vector2(s * 8.2 - 0.8, 34.2), 1.1, Color(1.0, 0.88, 0.62))
		# a snort of steam off the snout now and then
		var puff := fposmod(phase * 0.08, 1.0)
		if puff < 0.4:
			for s: float in [-1.0, 1.0]:
				Look.puff(b, X * Vector2(s * (4.0 + puff * 16.0), 60.0 + puff * 30.0), 5.0 + puff * 16.0, Color(0.95, 0.95, 0.95, 0.6 * (1.0 - puff / 0.4)))
	b.grow(from, snout, k)


static func _build_sow(b: ShapeBatch, fwd: Vector2) -> void:
	var X := Transform2D(fwd.orthogonal(), fwd, Vector2.ZERO)
	var back := -fwd
	_body(b, X, SOW_FUR, SOW_FUR.lerp(SOW_BELLY, 0.7))
	# grizzled hair swept back over the flanks, shorter toward the rump
	for i in range(26):
		var y := 24.0 - float(i % 13) * 5.4
		for s: float in [-1.0, 1.0]:
			var x := (9.0 + 7.0 * float(i / 13)) * clampf((y + 62.0) / 74.0, 0.3, 1.0) + sin(float(i) * 2.3) * 1.6
			Form.lock(b, X * Vector2(s * x, y), (back + X.x * s * 0.42).normalized(), 7.0 + float(i % 3) * 1.4, 1.7,
				SOW_GRIZZLE if i % 3 != 0 else SOW_CREST, s * 1.2)
	# the hackles: a dark ridge down the spine, bristling, its tips pale
	Form.tube(b, Form.smooth([[X * Vector2(0, 27), 2.0, SOW_BELLY, SOW_BELLY], [X * Vector2(0, 14), 6.0, SOW_BELLY, SOW_BELLY],
		[X * Vector2(0, -16), 4.4, SOW_BELLY, SOW_BELLY], [X * Vector2(0, -44), 1.2, SOW_BELLY, SOW_BELLY]], 3), 0.10, 0.3)
	for i in range(11):
		var y := 25.0 - float(i) * 6.2
		var reach := 13.0 - float(i) * 0.85
		for s: float in [-1.0, 1.0]:
			var root := X * Vector2(s * 1.0, y + (0.0 if s > 0.0 else 3.0))
			var dir := (X.x * s * 0.9 + back * 0.75).normalized()
			Form.lock(b, root, dir, reach, 4.6, SOW_BELLY.darkened(0.2), s * 1.5)
			Form.lock(b, root + dir * reach * 0.42, dir, reach * 0.66, 1.9, SOW_CREST, s * 1.0)
	_ears(b, X, SOW_FUR)
	_head(b, X, SOW_FUR, SOW_FUR.lerp(SOW_BELLY, 0.5))
	# the scruff over the brow
	for i in range(7):
		var u := float(i) / 6.0 * 2.0 - 1.0
		Form.lock(b, X * Vector2(u * 9.0, 25.0), (back + X.x * u * 0.8).normalized(), 9.0 - absf(u) * 2.0, 3.2, SOW_CREST if i % 2 == 0 else SOW_BELLY, u)
	# the tusks: curved, hooking out of the jaw and back, pointed
	for s: float in [-1.0, 1.0]:
		_tusk(b, X, Vector2(s * 7.0, 42.0), s)
	_snout(b, X)
	# sockets and the brows over them, down toward the snout
	for s: float in [-1.0, 1.0]:
		b.circle(X * Vector2(s * 8.2, 33.0), 4.4, INK)
		b.polygon(PackedVector2Array([X * Vector2(s * 16.5, 24.5), X * Vector2(s * 2.6, 31.0),
			X * Vector2(s * 3.8, 34.2), X * Vector2(s * 15.0, 30.0)]), INK)
		b.line(X * Vector2(s * 15.0, 25.6), X * Vector2(s * 4.0, 30.9), SOW_GRIZZLE, 1.2)


static func _build_piglet(b: ShapeBatch, fwd: Vector2) -> void:
	var X := Transform2D(fwd.orthogonal(), fwd, Vector2.ZERO)
	_body(b, X, PIG_BASE, PIG_BASE.darkened(0.14))
	# the stripes they grow out of
	for sx: float in [-15.0, -7.6, 0.0, 7.6, 15.0]:
		var bend := 0.62
		var rows := Form.smooth([[X * Vector2(sx * bend, -42 + absf(sx) * 0.5), 0.8, PIG_STRIPE, PIG_STRIPE], [X * Vector2(sx * 0.9, -14), 2.3, PIG_STRIPE, PIG_STRIPE],
			[X * Vector2(sx, 10), 2.1, PIG_STRIPE, PIG_STRIPE], [X * Vector2(sx * 0.8, 21), 0.8, PIG_STRIPE, PIG_STRIPE]], 2)
		Form.tube(b, rows, 0.2, 0.25)
	_ears(b, X, PIG_BASE)
	_head(b, X, PIG_BASE, PIG_BASE.darkened(0.10))
	b.line(X * Vector2(0, 24), X * Vector2(0, 38), PIG_BASE.darkened(0.34), 4.0)
	_snout(b, X)
	for s: float in [-1.0, 1.0]:
		var e := X * Vector2(s * 7.4, 33.0)
		b.circle(e, 4.2, INK)
		b.circle(e, 3.3, Color(0.99, 0.98, 0.94))
		b.circle(e + fwd * 0.9, 2.0, INK)
		b.circle(e + Vector2(-0.6, -0.6), 0.7, Color.WHITE)


# the wedge of her: all shoulders, tapering to the rump
static func _body(b: ShapeBatch, X: Transform2D, fur: Color, edge: Color) -> void:
	var rows: Array = []
	for v: Vector2 in BODY_W:
		rows.append([X * Vector2(0.0, v.y), v.x, fur, edge])
	rows = Form.smooth(rows, 2)
	Form.outline(b, rows, 2.4, INK)
	Form.tube(b, rows, 0.20, 0.50)


# ears flat back, pointed: she means it
static func _ears(b: ShapeBatch, X: Transform2D, fur: Color) -> void:
	for s: float in [-1.0, 1.0]:
		var rows := Form.smooth([[X * Vector2(s * 11.0, 28.0), 4.6, fur, fur], [X * Vector2(s * 17.0, 20.0), 5.0, fur, fur], [X * Vector2(s * 25.0, 9.0), 0.6, fur, fur]], 3)
		Form.outline(b, rows, 1.8, INK)
		Form.tube(b, rows, 0.22, 0.4)
		Form.lock(b, X * Vector2(s * 13.0, 25.5), X.basis_xform(Vector2(s * 0.62, -0.78)), 12.0, 4.0, SNOUT_PINK.darkened(0.45))


# the long head down to the snout
static func _head(b: ShapeBatch, X: Transform2D, fur: Color, edge: Color) -> void:
	var rows := Form.smooth([[X * Vector2(0, 13), 12.0, fur, edge], [X * Vector2(0, 21), 16.4, fur, edge], [X * Vector2(0, 31), 14.0, fur, edge],
		[X * Vector2(0, 40), 9.6, fur, edge], [X * Vector2(0, 47), 7.8, fur, edge]], 3)
	Form.outline(b, rows, 2.2, INK)
	Form.tube(b, rows, 0.22, 0.44)
	# the length of the muzzle, wrinkled over the nose
	for k in range(3):
		var y := 37.0 + float(k) * 2.7
		b.line(X * Vector2(-4.4 + float(k) * 0.4, y), X * Vector2(4.4 - float(k) * 0.4, y), fur.darkened(0.42), 1.0)


static func _snout(b: ShapeBatch, X: Transform2D) -> void:
	var at := X * Vector2(0, 48)
	b.circle(at, 9.4, INK)
	Form.lump(b, at, Vector2(7.2, 7.8), X.y, SNOUT_PINK, SNOUT_PINK.darkened(0.16), 0.24, 0.36)
	for s: float in [-1.0, 1.0]:
		b.ellipse(X * Vector2(s * 3.1, 48.4), 1.7, 2.1, INK)


# a tusk from its root at the jaw, in the boar's frame X: out to the side and
# hooking back toward the shoulders, tapering to a point (side on in the
# film, this is the curve seen from above)
static func _tusk(b: ShapeBatch, X: Transform2D, root: Vector2, s: float) -> void:
	var rows: Array = []
	for i in range(8):
		var u := float(i) / 7.0
		var col := TUSK_WHITE.darkened(0.24 * (1.0 - u))
		rows.append([X * (root + Vector2(s * u * 14.0, u * 4.0 - u * u * 17.0)), (1.0 - u) * 3.0 + 0.2, col, col.darkened(0.1)])
	Form.outline(b, rows, 1.5, INK)
	Form.tube(b, rows, 0.3, 0.4)
