extends Node2D

const Things := preload("res://entities/things.gd")

# A sandwich board. Light, proud, and doomed: bodies knock it over and a
# taut leash sweeps it flat. Nobody ever stands it back up.

var main: Node2D
var dog: Node2D
var human: Node2D
var fallen := false
var tip := 0.0
var fall_dir := Vector2.RIGHT


func setup(m: Node2D, d: Node2D, h: Node2D) -> void:
	main = m
	dog = d
	human = h


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	if not fallen:
		if global_position.distance_to(dog.global_position) < 24.0:
			_topple((global_position - dog.global_position).normalized())
		elif global_position.distance_to(human.global_position) < 26.0:
			_topple((global_position - human.global_position).normalized())
		elif main.leash.taut:
			for rp in main.leash.pts:
				if global_position.distance_to(rp) < 14.0:
					_topple((global_position - dog.global_position).normalized())
					break
		if not fallen:
			for b in main.riders_cache:
				if global_position.distance_to(b.global_position) < 26.0:
					_topple((b.vel as Vector2).normalized())
					break
	elif tip < 1.0:
		tip = minf(tip + delta * 4.0, 1.0)
		position += fall_dir * 34.0 * delta * (1.0 - tip)
		Redraw.later(self)
		if tip >= 1.0:
			# flat is forever; stop thinking about it
			set_physics_process(false)


func _topple(dir: Vector2) -> void:
	fallen = true
	fall_dir = dir
	rotation = dir.angle()
	main.float_text(global_position, I18n.t("w_clatter"), Color(0.9, 0.9, 0.9))
	queue_redraw()


const WOOD := Color(0.64, 0.47, 0.30)
const SLATE := Color(0.20, 0.25, 0.23)
const CHALK := Color(0.94, 0.93, 0.88, 0.85)


# Standing, it is an A-frame seen from above: two chalkboards leaning on a
# hinge across the middle, the one facing the light paler than the one
# facing away, a tall shadow. Flat on its face it is one board, scrawled
# with the day's menu. One ShapeBatch, so one draw call.
func _draw() -> void:
	var w := 22.0
	var h := lerpf(28.0, 40.0, tip) * (1.0 - tip * 0.3)
	var b := ShapeBatch.new(self)
	b.polygon(Things.bar(Vector2(4.0, 6.0).lerp(Vector2(1.4, 2.0), tip), Vector2.RIGHT, w + 1.6, h + 1.6), Things.SHADE)
	if tip < 0.5:
		# the south board leans away from the light, the north one into it
		for s: float in [1.0, -1.0]:
			var mid := Vector2(0.0, s * h * 0.25)
			Things.box(b, mid, Vector2.RIGHT, w, h * 0.5, WOOD if s < 0.0 else WOOD.darkened(0.16), 1.6, 0.0)
			Things.card(b, Things.bar(mid, Vector2.RIGHT, w - 5.0, h * 0.5 - 5.0), SLATE.lightened(0.10) if s < 0.0 else SLATE.darkened(0.18), 0.0)
			_chalk(b, mid, h * 0.5 - 5.0, 1.0 if s < 0.0 else 0.5, 2)
		# the ridge where they meet, and its two hinges
		Things.rod(b, Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), 2.4, WOOD.lightened(0.08), 0.6)
		for s: float in [-1.0, 1.0]:
			Things.box(b, Vector2(s * (w * 0.5 - 4.0), 0.0), Vector2.RIGHT, 3.0, 3.8, Color(0.62, 0.62, 0.66), 0.5, 0.0)
	else:
		Things.box(b, Vector2.ZERO, Vector2.RIGHT, w, h, WOOD, 1.8, 0.0)
		Things.card(b, Things.bar(Vector2.ZERO, Vector2.RIGHT, w - 5.0, h - 5.0), SLATE, 0.0)
		_chalk(b, Vector2.ZERO, h - 5.0, 1.0, 4)
	b.flush()


# the day's menu: a heading, a cup of something, and lines with their prices
func _chalk(b: ShapeBatch, mid: Vector2, deep: float, a: float, lines: int) -> void:
	var top := mid.y - deep * 0.5
	b.line(Vector2(-5.0, top + 2.0), Vector2(5.0, top + 2.0), Color(0.98, 0.76, 0.42, a), 1.6)
	for i in range(lines - 1):
		var y := top + 2.0 + deep * 0.8 * float(i + 1) / float(lines)
		b.line(Vector2(-6.0, y), Vector2(1.0 + float(i % 2) * 1.5, y), Color(CHALK, a), 1.1)
		b.line(Vector2(4.6, y), Vector2(6.4, y), Color(CHALK, a), 1.1)
