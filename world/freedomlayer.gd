extends Node2D

# The off-leash space at the top of the walk, on its own canvas.
#
# Measuring it (--drawcost) showed the freedom view costing 3.3ms on the park
# and 9.0ms in the woods, against 0.7ms for the corridor - the clearing's ring
# of trees alone was 5.7ms, redrawn thirty times a second to produce an
# identical picture, because trees do not move. Same story as the building
# frontage in v1.17 and v1.49, same fix: world-space canvas items persist, so
# not redrawing them costs nothing visually.
#
# What lives here is everything static: the ground, the fence or the dunes, the
# benches, the trees, the sign, and the park furniture. The animated things -
# the sea's crests, the marks the other dogs leave - stay in the main draw,
# because those genuinely change every frame.
#
# It redraws only when main says the furniture changed (a hole being dug, a
# post sniffed clean). It used to redraw every 110 px of camera travel too,
# but the whole space is drawn every time and none of it depends on the view:
# that was 4-9 ms of the same picture, a hitch every few steps near the gate
# and all through the off-leash space. (A water bowl's ripple, read from the
# clock, now holds still between redraws; it only ever moved on those.)

#
# Two pictures, one over the other. The space itself is recorded once and kept
# on the GPU; its furniture (main._draw_park_props) is what a redraw is for.
# Digging a hole marks the layer dirty every frame, and redrawing the whole
# space for it cost the browser 20-50 ms of each.

var main: Node2D
var dirty := true
var _still: ShapeBatch
var _still_key := []


func setup(m: Node2D) -> void:
	main = m


func mark_dirty() -> void:
	dirty = true


func tick(_cam_pos: Vector2) -> void:
	if dirty:
		dirty = false
		Redraw.later(self)


func _draw() -> void:
	if main == null:
		return
	# through a ShapeBatch: the same pixels in a fraction of the draw calls
	# (systems/shape_batch.gd)
	var key := [Game.weather, Game.hour, main.lvl]
	if _still == null or key != _still_key:
		_still_key = key
		_still = ShapeBatch.new()
		_still.lod = true
		ShapeBatch.world_lod = true
		main.draw_freedom_onto(_still)
		ShapeBatch.world_lod = false
		_still.freeze()
	var b := ShapeBatch.new(self)
	b.lod = true
	_still.append_to(b)
	main.draw_freedom_props_onto(b)
	b.flush()
