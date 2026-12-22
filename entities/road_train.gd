extends Node2D

# El trenet: Montjuïc's little tourist road train, a loco and two open
# carriages trundling across the hill on the road at Montjuic.TRAIN_Y. Slow,
# long, and it rings its bell before it reaches the path (main.gd's Montjuic
# tick does the ringing), so a dog who digs in at the crossing lets it by.
# Catching your human bowls them over like a bike would; catching the dog is
# a tumble.

const Things := preload("res://entities/things.gd")
const HumanLook := preload("res://entities/human_appearance.gd")
const GameScript := preload("res://autoload/game.gd")

const SPEED := 72.0
const CAR_L := 46.0
const CAR_GAP := 8.0
const CARS := 3                 # the loco and two carriages
const HALF_W := 17.0
const LOCO := Color(0.20, 0.52, 0.36)
const CARRIAGE := Color(0.92, 0.88, 0.76)
const AWNING := Color(0.84, 0.30, 0.26)

var main: Node2D
var dir := 1.0
var hit_done := false


func setup(m: Node2D, going: float) -> void:
	main = m
	dir = going
	z_index = 12


func length() -> float:
	return float(CARS) * CAR_L + float(CARS - 1) * CAR_GAP


# The train's body: from its nose back along its length.
func rect() -> Rect2:
	var l := length()
	var x0 := global_position.x - (l if dir > 0.0 else 0.0)
	return Rect2(x0, global_position.y - HALF_W, l, HALF_W * 2.0)


func nose_x() -> float:
	return global_position.x


func _physics_process(delta: float) -> void:
	if main == null or main.frozen:
		return
	global_position.x += dir * SPEED * delta
	var body := rect()
	if not hit_done and body.grow(10.0).has_point(main.human.global_position):
		if main.human.fall("train"):
			hit_done = true
			main.float_text(main.human.global_position + Vector2(0, -30), I18n.t("w_ding_sorry"), Color(1, 1, 1, 0.9), main.POP_SAY)
	if body.grow(8.0).has_point(main.dog.global_position):
		main.dog.knocked(Vector2(dir, 0.0), "train")
	if (dir > 0.0 and body.position.x > 1600.0) or (dir < 0.0 and body.end.x < -320.0):
		queue_free()
	Redraw.later(self)


func _draw() -> void:
	var t := AnimClock.msec() / 1000.0
	var b := ShapeBatch.new(self)
	b.lod = true
	var fwd := Vector2(dir, 0.0)
	var step := CAR_L + CAR_GAP
	for i in range(CARS):
		var c := fwd * -(float(i) * step + CAR_L * 0.5)
		b.polygon(Things.bar(c + Vector2(5.0, 7.0), fwd, CAR_L + 2.0, HALF_W * 2.0 + 2.0), Things.SHADE)
	for i in range(CARS - 1):
		var g := fwd * -(float(i + 1) * step - CAR_GAP * 0.5)
		Things.rod(b, g - fwd * 6.0, g + fwd * 6.0, 2.6, Color(0.34, 0.34, 0.38))
	for i in range(CARS):
		# car i's centre, counting back from the nose
		var c := fwd * -(float(i) * step + CAR_L * 0.5)
		if i == 0:
			b.rigid(hash("trenet loco"), c, fwd, _build_loco)
			# a wisp out of the chimney
			for k in range(3):
				var f := fposmod(t * 0.7 + float(k) / 3.0, 1.0)
				b.glow(c + fwd * (13.0 - f * 26.0) + Vector2(sin(f * 5.0 + float(k)) * 3.0, -f * 6.0), 4.0 + f * 9.0,
					Color(0.96, 0.96, 0.94, 0.55 * (1.0 - f)), 0.4)
			continue
		b.rigid(hash("trenet carriage"), c, fwd, _build_carriage)
		for j in range(6):
			# the trippers, two to a bench, swaying with the road
			var seat := c + fwd * (13.0 - float(j / 2) * 14.0) + Vector2(sin(t * 3.0 + float(i * 3 + j)) * 0.7, -7.2 if j % 2 == 0 else 7.2)
			b.rigid(hash(["tripper", (i * 5 + j) % 7]), seat, fwd, _build_tripper.bind((i * 5 + j) % 7), true)
	b.flush()


static func _wheels(b: ShapeBatch, fwd: Vector2) -> void:
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			Things.box(b, fwd * e * 14.0 + fwd.orthogonal() * s * (HALF_W - 0.5), fwd, 10.0, 5.0, Color(0.17, 0.17, 0.19), 0.8, 0.0)


# a little steam engine that never was one: a boiler with brass bands, a
# chimney, a lamp, and the driver's cab behind under its roof
static func _build_loco(b: ShapeBatch, fwd: Vector2) -> void:
	var sd := fwd.orthogonal()
	_wheels(b, fwd)
	var brass := Color(0.92, 0.74, 0.34)
	Things.box(b, Vector2.ZERO, fwd, CAR_L, HALF_W * 2.0 - 4.0, LOCO.darkened(0.30), 1.6, 0.0)
	# the buffer beam and the lamp on its nose
	Things.box(b, fwd * (CAR_L * 0.5 - 1.5), sd, HALF_W * 2.0 - 2.0, 4.0, AWNING, 0.9, 0.0)
	Things.turned(b, fwd * 8.0, fwd, [[-12.0, 9.4], [0.0, 9.8], [11.0, 9.2]], LOCO.lightened(0.06), 0.26, 1.0)
	for q: float in [0.0, 9.0]:
		b.line(fwd * q - sd * 9.7, fwd * q + sd * 9.7, brass.darkened(0.25), 2.2)
		b.line(fwd * q - sd * 9.2, fwd * q + sd * 9.2, brass, 1.2)
	Things.tub(b, fwd * 13.5, 4.4, Color(0.26, 0.27, 0.30), Color(0.08, 0.08, 0.09), 1.4)
	Things.ball(b, fwd * 4.5, 3.4, brass, 0.3)
	Things.ball(b, fwd * (CAR_L * 0.5 + 0.5), 3.4, Color(1.0, 0.93, 0.66), 0.3)
	# the cab roof, its ribs and a pale border
	var cab := -fwd * 13.0
	Things.box(b, cab, fwd, 19.0, HALF_W * 2.0, LOCO, 1.6, 0.8)
	b.polygon(Things.bar(cab, fwd, 14.0, HALF_W * 2.0 - 5.0), CARRIAGE)
	b.polygon(Things.bar(cab, fwd, 12.4, HALF_W * 2.0 - 6.6), LOCO.lightened(0.05))
	for q: float in [-3.4, 0.0, 3.4]:
		b.line(cab + fwd * q - sd * 11.0, cab + fwd * q + sd * 11.0, LOCO.darkened(0.16), 0.9)


# an open carriage: a cream body with a red coaming, three slatted benches
static func _build_carriage(b: ShapeBatch, fwd: Vector2) -> void:
	var sd := fwd.orthogonal()
	_wheels(b, fwd)
	Things.box(b, Vector2.ZERO, fwd, CAR_L, HALF_W * 2.0, CARRIAGE, 2.0, 0.0)
	b.polygon(Things.bar(Vector2.ZERO, fwd, CAR_L - 4.0, HALF_W * 2.0 - 4.0), AWNING)
	b.polygon(Things.bar(Vector2.ZERO, fwd, CAR_L - 7.0, HALF_W * 2.0 - 7.0), Color(0.40, 0.29, 0.20))
	for k in range(3):
		var q := fwd * (10.5 - float(k) * 14.0)
		Things.planks(b, q, sd, HALF_W * 2.0 - 8.0, 8.0, Color(0.74, 0.52, 0.30), 2, 0.8)
		Things.rod(b, q - fwd * 4.6 - sd * 12.6, q - fwd * 4.6 + sd * 12.6, 1.8, LOCO)


static func _build_tripper(b: ShapeBatch, fwd: Vector2, who: int) -> void:
	var tops: Array[Color] = [Color(0.90, 0.72, 0.30), Color(0.34, 0.56, 0.66), Color(0.80, 0.42, 0.40), Color(0.93, 0.91, 0.86),
		Color(0.46, 0.58, 0.40), Color(0.60, 0.42, 0.60), Color(0.28, 0.34, 0.48)]
	var skin: Color = GameScript.HUMAN_SKINS[who % GameScript.HUMAN_SKINS.size()]
	var hair: Color = GameScript.HUMAN_HAIRS[(who * 3 + 1) % GameScript.HUMAN_HAIRS.size()]
	HumanLook._build_torso(b, fwd, Vector2(4.4, 6.0), tops[who], false, Color(0, 0, 0, 0))
	var from := b.size()
	HumanLook._build_head(b, fwd, 4.2, skin, hair, ["short", "long", "bun", "short", "curly", "short", "long"][who],
		"sunhat" if who == 3 else ("cap" if who == 5 else "none"), Color(0.93, 0.84, 0.62) if who == 3 else Color(0.84, 0.34, 0.30))
	b._move(from, Transform2D(0.0, fwd * 1.6))
