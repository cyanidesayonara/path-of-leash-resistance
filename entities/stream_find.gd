extends Node2D

const Finds := preload("res://entities/grab_find.gd")

const CurrentFlow := preload("res://systems/current_flow.gd")

enum State { LOOSE, CARRIED, RETURNED, MISSED }

const FLOW_SPEED := 54.0
const GRAB_R := 22.0
const BANK_CLEAR := 12.0
const WAKE_DIST := 520.0

var main: Node2D
var kind := "branch"
var state := State.LOOSE
var footbridge_x := 0.0
var stream_y := 0.0
var stream_half := 0.0
var spin := 0.0
var armed := false


func setup(
	m: Node2D,
	item_kind: String,
	start: Vector2,
	under_footbridge_x: float,
	water_y: float,
	water_half: float,
) -> void:
	main = m
	kind = item_kind
	global_position = start
	footbridge_x = under_footbridge_x
	stream_y = water_y
	stream_half = water_half
	visible = false


# in her jaws: a ball bulging out round her muzzle, or a branch crosswise
# the way every dog carries a stick, wider than her head
func draw_held(c: ShapeBatch, bite: Vector2, fwd: Vector2, side: Vector2, _jaw: float) -> void:
	if kind == "ball":
		var at := bite + fwd * 7.0
		c.circle(at, 7.0, Color(0.42, 0.34, 0.10, 0.9))
		c.circle(at, 6.3, Color(0.90, 0.76, 0.24))
		c.line(at + fwd.rotated(1.2) * 5.6, at + fwd.rotated(2.0) * 5.6, Color(0.95, 0.94, 0.86), 1.3)
		return
	var tilt := side.rotated(0.18)
	var a := bite - fwd * 1.0 + tilt * 13.0
	var b := bite - fwd * 1.0 - tilt * 11.0
	c.capsule(a, b, 2.9, Color(0.20, 0.13, 0.07))
	c.capsule(a, b, 2.2, Color(0.40, 0.27, 0.15))
	c.line(a.lerp(b, 0.25), a.lerp(b, 0.25) + fwd * 4.5, Color(0.30, 0.20, 0.12), 1.8)


func is_carried() -> bool:
	return state == State.CARRIED


func tick(delta: float) -> void:
	if main == null or main.frozen or state == State.RETURNED or state == State.MISSED:
		return
	if not armed:
		if absf(main.dog.global_position.y - stream_y) > WAKE_DIST:
			return
		armed = true
		visible = true
	if state == State.LOOSE:
		CurrentFlow.drift_loose(self, true, Vector2.RIGHT, FLOW_SPEED, delta, false)
		spin += delta * (2.4 if kind == "branch" else 5.2)
		if global_position.x >= footbridge_x:
			state = State.MISSED
			visible = false
			return
		if not bool(main.dog_carrying) \
				and global_position.distance_to(main.dog.global_position) < GRAB_R:
			state = State.CARRIED
			main.dog_carrying = true
			main.on_stream_find_grabbed(global_position)
	elif state == State.CARRIED:
		global_position = main.dog.global_position + main.dog.facing * 22.0
		main.dog.held = self
		if absf(global_position.y - stream_y) > stream_half + BANK_CLEAR:
			state = State.RETURNED
			main.dog_carrying = false
			if main.dog.held == self:
				main.dog.held = null
			main.on_stream_find_returned(kind, global_position)
			visible = false
	Redraw.later(self)


func _draw() -> void:
	if state == State.RETURNED or state == State.MISSED or state == State.CARRIED:
		return
	var b := ShapeBatch.new(self)
	# the wake it leaves, and the water lapping round it
	for y: float in [-1.0, 1.0]:
		b.line(Vector2(-24.0, y * 8.0), Vector2(-7.0, y * 3.4), Color(0.90, 0.96, 0.96, 0.60), 1.4)
		b.line(Vector2(-18.0, y * 3.6), Vector2(-9.0, y * 1.4), Color(0.90, 0.96, 0.96, 0.40), 1.0)
	b.arc(Vector2.ZERO, 11.0 if kind == "ball" else 15.0, -1.1, 1.1, 10, Color(0.90, 0.96, 0.96, 0.55), 1.2)
	var from := b.size()
	Finds.draw_find(b, Vector2.ZERO, spin, "ball" if kind == "ball" else "stick")
	b.grow(from, Vector2.ZERO, 1.3 if kind == "ball" else 1.0)
	b.flush()
