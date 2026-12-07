extends Node2D

# The cartoon iris that closes on the door as the arrival ends: a black ring
# whose hole shrinks onto the doorway, drawn in screen space over the walk.
# The hallway film opens from its own door the same way, so the street never
# cuts hard to the hallway. One draw call.

const Arrival := preload("res://systems/arrival.gd")
# the hole's radius when the iris starts closing, in screen heights
const OPEN_R := 1.25
const SEGS := 72

var main: Node2D


func setup(m: Node2D) -> void:
	main = m


func _process(_delta: float) -> void:
	if main != null and (main.arriving or visible):
		queue_redraw()


func _draw() -> void:
	if main == null:
		return
	var u := Arrival.iris(main)
	if u <= 0.0:
		return
	var vs := get_viewport_rect().size
	var at: Vector2 = main.get_viewport().get_canvas_transform() * Arrival.aperture(main).get_center()
	ring(self, at, vs, u)


# a black frame with a round hole at `at`, shut by `u` (0 open, 1 shut)
static func ring(c: CanvasItem, at: Vector2, vs: Vector2, u: float) -> void:
	var far := maxf(vs.x, vs.y) * OPEN_R + at.distance_to(vs * 0.5)
	var r := far * (1.0 - u)
	var w := far * 2.0 + 64.0
	if r < 0.5:
		c.draw_rect(Rect2(at - Vector2(w, w), Vector2(w, w) * 2.0), Color.BLACK)
		return
	c.draw_arc(at, r + w * 0.5, 0.0, TAU, SEGS, Color.BLACK, w)
