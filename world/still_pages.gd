extends Node2D

# A layer of the walk that does not move, drawn once from end to end.
#
# World-space canvas items keep their picture, so scenery needs drawing once,
# not every 150 px of walking: that was a dropped frame or two every couple of
# seconds in the browser. The walk is cut into PAGEs, each its own canvas item
# clipped to its stretch, so the renderer skips the ones out of view. The ones
# in view are drawn at once and the rest one a frame, while the menu or the
# first steps are on screen, so no single frame pays for the whole walk.
#
# A page is asked for more than it shows (REACH): a roof, a tree or a long
# shadow standing in the next page still reaches into this one, and the clip
# keeps what they share from being drawn twice.
#
# A turned camera (La Diagonal) would clip the pages to boxes of its own, not
# the walk's, and draw their overlaps twice; there the layer is one page.
#
# A layer extends this and draws in picture(). tick() is called every frame
# and draws the lot again if key() has changed.

const PAGE := 1200.0
const REACH := 320.0
const PAST := 900.0           # drawn this far past the start and the far fence
const NEAR := 1000.0          # pages this close to the camera are drawn at once

var main: Node2D
var _key := []
var _todo: Array[float] = []
var _pages: Array[Page] = []


class Page extends Node2D:
	var layer: Node2D
	var top := 0.0
	var bot := 0.0
	var cut := true

	func _draw() -> void:
		var b := ShapeBatch.new(self)
		# small discs take only the sides they can show
		b.lod = true
		ShapeBatch.world_lod = true
		if cut:
			var ci := get_canvas_item()
			RenderingServer.canvas_item_set_custom_rect(ci, true, Rect2(-4000.0, top, 9280.0, bot - top))
			RenderingServer.canvas_item_set_clip(ci, true)
			layer.picture(b, top - REACH, bot + REACH)
		else:
			layer.picture(b, top, bot)
		ShapeBatch.world_lod = false
		b.flush()


func setup(m: Node2D) -> void:
	main = m


# the layer's drawing between vt and vb
func picture(_b: ShapeBatch, _vt: float, _vb: float) -> void:
	pass


# what the picture depends on besides the walk
func key() -> Array:
	return [Game.weather, Game.hour]


func tick() -> void:
	var turned: bool = main.cam.rotation != 0.0
	var k := key() + [turned]
	if k != _key:
		_key = k
		_start(turned)
	elif not _todo.is_empty():
		_add(_todo.pop_front(), PAGE, true)


# every page drawn, whatever the frame (screenshots, tests)
func finish() -> void:
	while not _todo.is_empty():
		_add(_todo.pop_front(), PAGE, true)


func _start(turned: bool) -> void:
	for p in _pages:
		p.hide()      # gone from this frame, not the next
		p.queue_free()
	_pages.clear()
	_todo.clear()
	var from: float = main.freedom_lo - PAST
	var to: float = main.START_Y + PAST
	if turned:
		_add(from, to - from, false)
		return
	var cy: float = main.cam.position.y
	var y := from
	while y < to:
		_todo.append(y)
		y += PAGE
	var away := func(t: float) -> float: return absf(t + PAGE * 0.5 - cy) - PAGE * 0.5
	_todo.sort_custom(func(a: float, b: float) -> bool: return away.call(a) < away.call(b))
	while not _todo.is_empty() and away.call(_todo[0]) < NEAR:
		_add(_todo.pop_front(), PAGE, true)


func _add(top: float, h: float, cut: bool) -> void:
	var p := Page.new()
	p.layer = self
	p.use_parent_material = true   # snow lying on it (world/snow_cover.gd)
	p.top = top
	p.bot = top + h
	p.cut = cut
	_pages.append(p)
	add_child(p)
