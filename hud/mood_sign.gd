extends RefCounted

# What is on her mind, as a picture of the thing itself, so nothing has to be
# learnt: a squirrel to chase (barky), your human to hide by (scared), a tree
# to rest under (tired), a bolt (the zoomies). Over her head in a thought
# bubble while a mood is on, and beside the mood's name in the vitals. A mood
# never shows as a colour on the ground: nobody remembers what purple was.

const Mood := preload("res://systems/mood.gd")
const INK := Color(0.05, 0.045, 0.06)
const PAPER := Color(1.0, 0.98, 0.92)
const Z := 14                   # over the characters (z 10)
const AT := Vector2(25.0, -36.0) # the bubble's middle, from hers
const R := 15.0


# the bubble, `u` 0..1 how strong the mood still is: it shrinks as it passes
static func bubble(b: ShapeBatch, mood: int, u: float, t: float) -> void:
	var s := lerpf(0.72, 1.0, clampf(u * 1.6, 0.0, 1.0)) * minf(u * 8.0, 1.0)
	if s <= 0.01:
		return
	var c := AT + Vector2(0.0, sin(t * 2.2) * 1.2)
	var puffs := [[Vector2.ZERO, R], [Vector2(-10.0, 3.0), 9.0], [Vector2(10.0, 3.0), 9.0], [Vector2(-6.0, -8.0), 9.0], [Vector2(7.0, -7.0), 9.5]]
	var dots := [[Vector2(-15.0, 18.0), 4.0], [Vector2(-20.0, 25.0), 2.4]]
	for grow: float in [1.8, 0.0]:
		for p: Array in puffs + dots:
			b.circle(c + (p[0] as Vector2) * s, float(p[1]) * s + grow, INK if grow > 0.0 else PAPER)
	icon(b, mood, c, s)


# the picture, about 20 px across at a scale of 1
static func icon(b: ShapeBatch, mood: int, c: Vector2, s: float) -> void:
	match mood:
		Mood.M.BARKY:
			# a squirrel sat up: a tail curled up behind it, head and ear
			var fur := Color(0.76, 0.36, 0.14)
			var tail := PackedVector2Array([Vector2(3.0, 8.0), Vector2(8.5, 5.0), Vector2(9.0, -2.0), Vector2(5.8, -7.0), Vector2(8.0, -9.0)])
			for i in range(tail.size() - 1):
				b.capsule(c + tail[i] * s, c + tail[i + 1] * s, (3.0 - 0.35 * float(i)) * s, fur.darkened(0.22))
			b.ellipse(c + Vector2(-0.5, 4.0) * s, 4.6 * s, 5.6 * s, fur)
			b.circle(c + Vector2(-4.0, -3.4) * s, 4.0 * s, fur)
			b.circle(c + Vector2(-2.6, -7.2) * s, 1.7 * s, fur)
			b.ellipse(c + Vector2(-2.0, 5.0) * s, 2.3 * s, 3.8 * s, Color(0.98, 0.88, 0.74))
			b.circle(c + Vector2(-5.2, -3.8) * s, 1.0 * s, INK)
		Mood.M.SCARED:
			# your human: head and shoulders
			var body := PackedVector2Array()
			for k in range(9):
				body.append(c + (Vector2(0.0, 10.0) + Vector2(-cos(PI * float(k) / 8.0) * 8.4, -sin(PI * float(k) / 8.0) * 8.0)) * s)
			b.polygon(body, Color(0.17, 0.44, 0.78))
			b.circle(c + Vector2(0.0, -3.0) * s, 5.6 * s, Color(0.36, 0.22, 0.13))
			b.circle(c + Vector2(0.0, -1.6) * s, 4.7 * s, Color(0.94, 0.76, 0.62))
			for sg: float in [-1.0, 1.0]:
				b.circle(c + Vector2(1.8 * sg, -1.8) * s, 0.8 * s, INK)
		Mood.M.TIRED:
			# a tree, and the shade under it
			b.ellipse(c + Vector2(0.0, 9.0) * s, 9.0 * s, 2.6 * s, Color(0.62, 0.60, 0.70))
			b.rect(Rect2(c + Vector2(-1.5, 1.0) * s, Vector2(3.0, 8.5) * s), Color(0.44, 0.28, 0.16))
			for p: Vector2 in [Vector2(-4.5, -1.0), Vector2(4.5, -1.0), Vector2(0.0, -5.0)]:
				b.circle(c + p * s, 5.2 * s, Color(0.18, 0.52, 0.28))
			b.circle(c + Vector2(-2.0, -6.0) * s, 2.4 * s, Color(0.36, 0.68, 0.36))
		Mood.M.ZOOMIES:
			var bolt := PackedVector2Array([Vector2(2.5, -11.0), Vector2(-6.5, 1.5), Vector2(-0.5, 1.5), Vector2(-2.5, 11.0), Vector2(6.5, -2.5), Vector2(0.5, -2.5)])
			for grow: float in [1.18, 1.0]:
				var pts := PackedVector2Array()
				for p: Vector2 in bolt:
					pts.append(c + p * s * grow)
				b.polygon(pts, INK if grow > 1.0 else Color(1.0, 0.76, 0.12))
