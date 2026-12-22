extends "res://world/still_pages.gd"

# What sits on the grass either side of the walk, drawn once
# (world/still_pages.gd).
#
# It cannot share the edge layer's canvas, because that sits at z_index -5,
# BEHIND the world, and main's ground pass paints its grass slab straight over
# anything drawn there. A picnic has to be on top of the lawn it is on.
#
# So: above the ground, below the actors.


func picture(b: ShapeBatch, vt: float, vb: float) -> void:
	main.draw_verge_onto(b, vt, vb)


func key() -> Array:
	return super() + main._grass_ground_key()
