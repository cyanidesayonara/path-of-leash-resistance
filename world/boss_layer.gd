extends Node2D

# A statue boss, drawn over what lies on the ground and under the leash and
# everyone who walks (Z). In the walk's own picture he lay under the litter,
# the benches and the lamplight: a can and a park bench stood on El Gat's
# back. Walks with one answer the draw_boss hook; the ground's part of a
# fight (warnings, cracks, plinths, the crowd) stays in their draw_live.

const Z := 3

var main: Node2D
var _shown := false


func setup(m: Node2D) -> void:
	main = m
	z_index = Z


func _process(_delta: float) -> void:
	var show_now: bool = not main.detour_active
	if show_now or _shown:
		queue_redraw()
	_shown = show_now


func _draw() -> void:
	if main == null or not _shown:
		return
	var b := ShapeBatch.new(self)
	main.draw_boss_onto(b)
	b.flush()
