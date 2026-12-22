extends "res://world/still_pages.gd"

# The buildings, roofs and verge foliage flanking the corridor, behind
# everything in the world (z -5), drawn once (world/still_pages.gd).


func picture(b: ShapeBatch, vt: float, vb: float) -> void:
	main.draw_edges_onto(b, vt, vb)
