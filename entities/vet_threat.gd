extends Node2D

# The clinic pursuers for Walk 20: El Veterinari.
# A line of clinic staff in scrubs and masks, shoulder to shoulder across the
# corridor, each holding out something a dog dreads: a cone of shame, a
# giant syringe, the nail clippers, a catch net. The same line is in the
# walk's film (intro/film_vet.gd).
# They are on foot (systems/chase_squad.gd): each runs for their place in the
# line and goes round anything solid, kicks litter aside, skids in what she
# left lying, and the line waits for whoever is held up. The catch is theirs:
# a body and what it holds out, and the line while it holds together.
# Implements the standard chase threat interface (setup, advance, caught,
# gap_to, threat_boundary, sweep_junk) so systems/home_chase drives it.

const ShapeBatch := preload("res://systems/shape_batch.gd")
const Squad := preload("res://systems/chase_squad.gd")
const Look := preload("res://entities/chase_look.gd")
const Form := preload("res://entities/form.gd")
const Things := preload("res://entities/things.gd")

const SCRUBS_TEAL := Color(0.20, 0.65, 0.60)
const GLOVES_BLUE := Color(0.30, 0.55, 0.90)
const MASK_CYAN := Color(0.60, 0.85, 0.90)
const HAIR_BROWN := Color(0.35, 0.22, 0.15)
const HAIR_BLONDE := Color(0.85, 0.72, 0.35)
const SKIN_TONE := Color(0.92, 0.76, 0.65)

const CONE_INSIDE := Color(0.40, 0.55, 0.72, 0.9)
const CONE_RIM := Color(0.25, 0.45, 0.75)
const NET_MESH := Color(0.80, 0.82, 0.85, 0.55)
const POLE_ALUMINUM := Color(0.70, 0.72, 0.75)
const STETH_GREY := Color(0.2, 0.22, 0.25)
const SYRINGE_DOSE := Color(0.45, 0.85, 0.40)
const CLIPPER_GRIP := Color(0.85, 0.20, 0.22)
const STAFF_BACK := 70.0         # the line, a stride behind the catch line
# the line, west to east: [what they hold, cap or hair, top]. All in teal
# scrubs, as the film (intro/film_vet.gd) dresses them, so the line that
# comes down the corridor is the one she saw come through the door.
const STAFF := [
	["clippers", Color(0.62, 0.30, 0.16), SCRUBS_TEAL],
	["syringe", Color(0.13, 0.46, 0.43), SCRUBS_TEAL],
	["cone", HAIR_BROWN, SCRUBS_TEAL],
	["syringe", HAIR_BLONDE, SCRUBS_TEAL],
	["net", Color(0.16, 0.24, 0.42), SCRUBS_TEAL],
]

# who wears a theater cap: the rest have their hair out
const CAPPED := [1, 4]

# the shadow thrown ahead of each, and the glare over the masks
const SHADOW_REACH := 120.0
const LONG_SHADOW := Color(0.04, 0.06, 0.10, 0.26)
const EYE_WHITE := Color(0.98, 0.98, 0.96)
const EYE_INK := Color(0.10, 0.08, 0.10)
const STAFF_R := 24.0
const STAFF_REACH := 54.0         # the cone's mouth, the needle, the net, ahead of the body
const HELD_LINES := ["Excuse us!", "Mind the cone!", "Coming through!", "Hold still, pup!"]
const SURGE := 0.24
const CATCH_UP := 1.35
const JAM_SECS := 3.0

var main: Node2D
var speed := 138.0
var cur_speed := 138.0
var front_y := 0.0
var cx := 640.0
var half := 280.0
var rumble := 0.0
var kind := "vet"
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


func setup(m: Node2D, start_front_y: float, corridor_cx: float, corridor_half: float, vet_speed: float) -> void:
	main = m
	front_y = start_front_y
	cx = corridor_cx
	half = corridor_half
	speed = vet_speed
	cur_speed = vet_speed
	var slots: Array = []
	var mw := half * 0.75
	for i in range(STAFF.size()):
		slots.append(lerpf(-mw + 30.0, mw - 30.0, float(i) / float(STAFF.size() - 1)))
	squad.setup(slots, Vector2(cx, front_y), STAFF_R, STAFF_REACH, STAFF_BACK)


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

	var lurch := sin(rumble * 1.1) * 0.5 + sin(rumble * 2.5) * 0.3
	var mult := 1.0 + SURGE * lurch
	# Catch up if the pair is far ahead
	if gap > 680.0:
		mult = maxf(mult, CATCH_UP)
	cur_speed = speed * mult * squad.pace()
	front_y += cur_speed * delta

	# Check for jams (the cat carrier, the scale: a patient needs them)
	for i in range(jams.size()):
		if front_y >= jams[i].y:
			jam_side = signf(jams[i].x - cx)
			jam_at = jams[i]
			jams.remove_at(i)
			jam_t = JAM_SECS
			jammed_now = true
			break

	# Steer towards dog's x position
	var target_sway: float = clampf(aim, -half * 0.5, half * 0.5)
	sway_v += (target_sway - sway) * 5.0 * delta
	sway_v *= exp(-3.0 * delta)
	sway += sway_v * delta
	position = Vector2(cx + sway, front_y)
	_run(delta)
	queue_redraw()


func _run(delta: float) -> void:
	if main != null:
		squad.run(main, delta, Vector2(cx + sway, front_y), cur_speed if jam_t <= 0.0 else 0.0, true, HELD_LINES, true, "Eww!")


func jammed() -> bool:
	return jam_t > 0.0


func threat_boundary() -> float:
	return squad.front()


func caught(p: Vector2) -> bool:
	return squad.caught(p)


func gap_to(p: Vector2) -> float:
	return p.y - squad.front()


func sweep_junk(junk: Array) -> int:
	return squad.sweep_junk(junk)


func _draw() -> void:
	# home_chase keeps the node at (walk_cx, front_y); caught() reads the sway.
	# The line spans what caught() catches (half * 0.75 either side), the
	# staff a stride behind the catch line and what they hold out reaching it.
	# each where they really are (systems/chase_squad.gd): held up, they strain
	var b := ShapeBatch.new(self)
	for i in range(mini(STAFF.size(), squad.members.size())):
		var held: bool = float(squad.members[i]["stuck_t"]) > 0.4
		var bob := sin(rumble * (31.0 if held else 13.0) + float(i) * 1.7) * 3.0
		var at: Vector2 = (squad.members[i]["pos"] as Vector2) - global_position + Vector2(0.0, bob)
		b.circle(at + Vector2(4.0, 8.0), 24.0, Color(0.04, 0.05, 0.08, 0.20))
		# the shadow each throws ahead down the corridor, reaching for you
		# before they do (the film's long shadows across the floor)
		b.shaded(PackedVector2Array([at + Vector2(-20.0, 6.0), at + Vector2(20.0, 6.0), at + Vector2(28.0, SHADOW_REACH),
			at + Vector2(-28.0, SHADOW_REACH)]), PackedColorArray([LONG_SHADOW, LONG_SHADOW, Color(LONG_SHADOW, 0.0),
			Color(LONG_SHADOW, 0.0)]))
		var st: Array = STAFF[i]
		_draw_item(b, at + Vector2(0.0, 20.0), String(st[0]), float(i))
		_draw_staff(b, at, st[1], st[2], i in CAPPED)
	b.flush()


# one of the staff from above: scrubs with the darker V at the neck, gloved
# hands out ahead on the thing, the head with its cap or hair, and the eyes
# over the mask, fixed on you
func _draw_staff(b: ShapeBatch, pos: Vector2, cap: Color, coat: Color, capped: bool) -> void:
	Look.legs(b, pos, rumble * Look.CADENCE + pos.x * 0.05, coat.darkened(0.18), Color(0.92, 0.93, 0.92))
	Look.person(b, pos, coat, SKIN_TONE, GLOVES_BLUE, cap, "short", [Vector2(-8.0, 22.0), Vector2(8.0, 22.0)],
		"baker" if capped else "", cap, Color.WHITE, _scrubs.bind(coat))
	b.rigid(hash("vet's mask"), pos + Vector2(0.0, 18.5), Vector2.DOWN, _build_mask, true)


static func _build_mask(b: ShapeBatch, _fwd: Vector2) -> void:
	var face := Vector2.ZERO
	Look.glare(b, face + Vector2(0.0, -4.5), 10.0, 3.1, EYE_WHITE, EYE_INK)
	# the mask, pleated, its loops back to the ears
	for s: float in [-1.0, 1.0]:
		b.line(face + Vector2(s * 7.5, -0.5), face + Vector2(s * 12.5, -7.0), Color(0.95, 0.97, 0.98), 1.2)
	b.polygon(Things.oval(face + Vector2(0.0, 2.6), Vector2(5.4, 9.6), Vector2.DOWN), Form.INK)
	Form.lump(b, face + Vector2(0.0, 2.6), Vector2(4.5, 8.7), Vector2.DOWN, MASK_CYAN, MASK_CYAN.darkened(0.06), 0.16, 0.30)
	for k: float in [0.6, 3.2]:
		b.line(face + Vector2(-6.6, k), face + Vector2(6.6, k), MASK_CYAN.darkened(0.22), 0.8)


static func _scrubs(f: Object, coat: Color) -> void:
	var b: ShapeBatch = f.b
	b.polygon(PackedVector2Array([f.p(8.0, -5.0), f.p(8.0, 5.0), f.p(-9.0, 0.0)]), coat.darkened(0.34))
	for e: float in [-1.0, 1.0]:
		b.line(f.p(8.0, e * 5.4), f.p(-9.4, 0.0), coat.lightened(0.26), 1.0)


# what one of them holds out ahead, from `at` (their hands) toward you
func _draw_item(b: ShapeBatch, at: Vector2, item: String, seed: float) -> void:
	match item:
		"cone":
			# the mouth breathes wider and back, as if about to drop over you
			var pose := roundi(sin(rumble * 4.0 + seed) * 6.0)
			b.rigid(hash(["cone", pose]), at, Vector2.DOWN, _build_cone.bind(32.0 + float(pose) * 0.5), true)
		"syringe":
			b.rigid(hash("syringe"), at, Vector2.DOWN, _build_syringe, true)
			# a glint running down the needle to its point
			var glint := fposmod(rumble * 1.4 + seed * 0.5, 1.0)
			b.glow(at + Vector2(0.0, 47.0 + glint * 17.0), 5.0, Color(1, 1, 1, 0.9 * (1.0 - glint * 0.5)), 0.3)
			var drip := fposmod(rumble * 0.8 + seed * 0.3, 1.0)
			b.circle(at + Vector2(0.0, 67.0 + drip * 8.0), 2.4, Color(SYRINGE_DOSE, 1.0 - drip))
		"clippers":
			# pliers for claws: red grips, steel jaws, snipping
			var pose := roundi(absf(sin(rumble * 9.0 + seed)) * 6.0)
			b.rigid(hash(["clippers", pose]), at, Vector2.DOWN, _build_clippers.bind(0.10 + float(pose) * 0.07), true)
		"net":
			# swung side to side, sweeping for her
			var hoop := at + Vector2(sin(rumble * 4.5 + seed) * 22.0, 48.0)
			var rim := hoop + (at - hoop).normalized() * 12.0
			Things.rod(b, at, rim, 4.2, POLE_ALUMINUM, 1.0)
			Things.rod(b, at, at.lerp(rim, 0.3), 6.0, Color(0.20, 0.22, 0.27), 1.0)
			b.rigid(hash("the vets' net"), hoop, Vector2.DOWN, _build_net, true)


static func _build_cone(b: ShapeBatch, _fwd: Vector2, gape: float) -> void:
	var at := Vector2.ZERO
	var m := at + Vector2(0.0, 36.0)
	b.quad(at + Vector2(-11.0, -2.0), at + Vector2(11.0, -2.0), m + Vector2(gape + 1.6, 0.0), m + Vector2(-gape - 1.6, 0.0), Form.INK)
	# clear plastic: bright down the near side, a shine along it
	b.shaded(PackedVector2Array([at + Vector2(-9.5, 0.0), at + Vector2(9.5, 0.0), m + Vector2(gape, 0.0), m + Vector2(-gape, 0.0)]),
		PackedColorArray([Color(0.86, 0.94, 1.0), Color(0.58, 0.72, 0.86), Color(0.50, 0.66, 0.82), Color(0.80, 0.91, 0.99)]))
	for k: float in [-0.62, 0.55]:
		b.line(at + Vector2(9.0 * k, 1.0), m + Vector2(gape * k, -6.0), Color(1, 1, 1, 0.75 if k < 0.0 else 0.35), 3.0 if k < 0.0 else 1.4)
	# the tabs and the seam it is done up with
	for k in range(3):
		b.circle(at.lerp(m, 0.24 + 0.24 * float(k)) + Vector2(5.0 + 4.0 * float(k), 0.0), 1.5, CONE_RIM.darkened(0.2))
	b.polygon(Things.oval(m, Vector2(10.4, gape), Vector2.DOWN, 24), CONE_INSIDE.darkened(0.35))
	b.polygon(Things.oval(m + Vector2(0.0, 2.0), Vector2(7.6, gape - 4.0), Vector2.DOWN, 24), CONE_INSIDE)
	Look.hoop(b, m, Vector2(gape, 10.4), 3.4, CONE_RIM)


static func _build_syringe(b: ShapeBatch, _fwd: Vector2) -> void:
	var at := Vector2.ZERO
	var steel := Color(0.82, 0.85, 0.89)
	Things.rod(b, at + Vector2(0.0, -12.0), at + Vector2(0.0, 6.0), 5.0, steel)
	Things.box(b, at + Vector2(0.0, -1.0), Vector2.RIGHT, 24.0, 4.0, steel, 0.8, 0.6)
	# the barrel, the dose showing green through it
	var barrel := Rect2(at.x - 9.5, at.y + 1.0, 19.0, 40.0)
	b.rect(barrel.grow(1.2), Form.INK)
	b.shaded(PackedVector2Array([barrel.position, Vector2(barrel.end.x, barrel.position.y), barrel.end, Vector2(barrel.position.x, barrel.end.y)]),
		PackedColorArray([Color(0.98, 1.0, 1.0), Color(0.74, 0.82, 0.89), Color(0.70, 0.79, 0.87), Color(0.94, 0.98, 1.0)]))
	b.shaded(PackedVector2Array([at + Vector2(-7.8, 17.0), at + Vector2(7.8, 17.0), at + Vector2(7.8, 39.4), at + Vector2(-7.8, 39.4)]),
		PackedColorArray([SYRINGE_DOSE.lightened(0.3), SYRINGE_DOSE.darkened(0.12), SYRINGE_DOSE.darkened(0.24), SYRINGE_DOSE.lightened(0.12)]))
	b.rect(Rect2(at.x - 7.8, at.y + 14.0, 15.6, 3.4), Color(0.16, 0.17, 0.20))
	b.line(at + Vector2(-5.4, 4.0), at + Vector2(-5.4, 37.0), Color(1, 1, 1, 0.75), 2.0)
	for k in range(5):
		b.line(at + Vector2(3.0 if k % 2 == 0 else 5.0, 8.0 + float(k) * 7.0), at + Vector2(8.6, 8.0 + float(k) * 7.0), STETH_GREY, 1.1)
	Things.rod(b, at + Vector2(0.0, 42.0), at + Vector2(0.0, 46.0), 6.0, Color(0.36, 0.60, 0.86))
	b.line(at + Vector2(0.0, 47.0), at + Vector2(0.0, 65.0), Form.INK, 3.0)
	b.line(at + Vector2(0.0, 47.0), at + Vector2(0.0, 64.0), steel.lightened(0.2), 1.5)


static func _build_clippers(b: ShapeBatch, _fwd: Vector2, snip: float) -> void:
	var at := Vector2.ZERO
	var pin := at + Vector2(0.0, 16.0)
	for s: float in [-1.0, 1.0]:
		var grip := Form.smooth([[at + Vector2(s * 9.0, -7.0), 3.2, CLIPPER_GRIP, CLIPPER_GRIP.darkened(0.1)],
			[at + Vector2(s * (7.0 + snip * 6.0), 4.0), 3.4, CLIPPER_GRIP, CLIPPER_GRIP.darkened(0.1)], [pin, 2.4, CLIPPER_GRIP, CLIPPER_GRIP.darkened(0.1)]], 3)
		Form.outline(b, grip, 1.0)
		Form.tube(b, grip, 0.24, 0.4)
	for s: float in [-1.0, 1.0]:
		var ax := Vector2.DOWN.rotated(-s * snip)
		var sd := ax.orthogonal() * -s
		Things.card(b, PackedVector2Array([pin - sd * 2.0, pin + sd * 4.5, pin + ax * 16.0 + sd * 6.0, pin + ax * 29.0 + sd * 1.0, pin + ax * 18.0 - sd * 0.5]),
			Color(0.80, 0.83, 0.88), 1.1)
	Things.ball(b, pin, 3.6, STETH_GREY.lightened(0.25), 0.4, 1.0)


static func _build_net(b: ShapeBatch, _fwd: Vector2) -> void:
	var hoop := Vector2.ZERO
	b.polygon(Things.oval(hoop + Vector2(0.0, 5.0), Vector2(17.0, 21.0), Vector2.DOWN, 20), Color(NET_MESH, 0.28))
	Look.mesh(b, hoop, Vector2(21.0, 13.0), 9.0, Color(0.95, 0.96, 0.98, 0.85))
	Look.hoop(b, hoop, Vector2(22.0, 14.0), 3.2, POLE_ALUMINUM)
