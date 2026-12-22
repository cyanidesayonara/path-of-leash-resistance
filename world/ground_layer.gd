extends "res://world/still_pages.gd"

# The cross-section - the ground, the strips, the walkway and its paving - on
# its own canvas, behind main's, drawn once (world/still_pages.gd).
#
# It is the first thing the world pass drew, so drawn behind main at main's
# own z it lands exactly where it was: over the edge layer (z -5), under
# everything main draws. A walk whose cross-section animates keeps drawing it
# in the world pass instead, and this canvas stays empty (main._draw_ground
# turns it on).

var on := false


func setup(m: Node2D) -> void:
	super(m)
	show_behind_parent = true


func key() -> Array:
	return [Game.weather, Game.hour, main.detour_active, main.tutorial_mode]


func tick() -> void:
	if on:
		super()


func picture(b: ShapeBatch, vt: float, vb: float) -> void:
	main.draw_ground_onto(b, vt, vb)
