extends SceneTree

# Wear on the plain corridors (world/ground_wear.gd):
# - every walk it styles is a real walk
# - it draws into the caller's batch only: no draw call of its own
# - the same ground gives the same marks every time (hashed, never the RNG)
# - a walk it does not style gets nothing
# - no mark lands off the walk's own ground: outside the path's edges or on
#   ground that handles as something else (water here)

const GroundWear := preload("res://world/ground_wear.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")
const Surfaces := preload("res://world/surfaces.gd")

var checks := 0
var failures: Array[String] = []


class FakeWalk extends Node:
	var lvl := "scrap"
	var pond := Rect2(560.0, -2000.0, 120.0, 400.0)

	func walkway_col() -> Color:
		return Color(0.62, 0.55, 0.44)

	func walk_edges(_y: float) -> Vector2:
		return Vector2(400.0, 800.0)

	func surface_at(p: Vector2) -> int:
		if pond.has_point(p):
			return Surfaces.S.WATER
		if p.x >= 400.0 and p.x <= 800.0:
			return Surfaces.S.PAVEMENT
		return Surfaces.S.GRASS


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	var levels: Array = load("res://autoload/game.gd").LEVELS
	for k: String in GroundWear.STYLE:
		_check(k in levels, "%s is a walk" % k)

	for lvl: String in GroundWear.STYLE:
		var m := FakeWalk.new()
		m.lvl = lvl
		var b := ShapeBatch.new()
		GroundWear.draw(m, b, -3000.0, -1000.0)
		_check(b._points.size() > 0, "%s gets wear" % lvl)
		_check(b._ops.is_empty(), "%s: wear is all in the one batch" % lvl)
		var again := ShapeBatch.new()
		GroundWear.draw(m, again, -3000.0, -1000.0)
		_check(again._points == b._points and again._colors == b._colors, "%s: the same marks every time" % lvl)
		# whole shapes stay off the pond and inside the path (a mark is
		# placed only where its centre is the walk's own ground; allow its size)
		var off := 0
		for p: Vector2 in b._points:
			if p.x < 400.0 - 24.0 or p.x > 800.0 + 24.0:
				off += 1
			elif m.pond.grow(-30.0).has_point(p):
				off += 1
		_check(off == 0, "%s: no mark off its own ground (%d points)" % [lvl, off])
		m.free()

	var plain := FakeWalk.new()
	plain.lvl = "street"
	var none := ShapeBatch.new()
	GroundWear.draw(plain, none, -3000.0, -1000.0)
	_check(none._points.is_empty(), "a walk it does not style gets nothing")
	plain.free()

	print("test_ground_wear: %d checks, %s" % [checks, "OK" if failures.is_empty() else "%d FAILED" % failures.size()])
	quit(0 if failures.is_empty() else 1)
