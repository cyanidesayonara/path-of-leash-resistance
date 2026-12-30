extends RefCounted

# Which hand holds the leash, and where it is, for your human and the other dog
# walkers alike: the one on the side the leash leaves from, between out in front
# and trailing behind, coming round by the front and changing hands only when
# the leash has gone well over to the other side. Held out in front whatever the
# leash did, it ran back over their own head.

const FRONT := 0.85             # radians round from the way they face, at the least
const BACK := 2.3               # and at the most
const TURN := 7.0               # radians a second it moves round them
const SWAP := 0.45              # radians past the middle before it changes hands
const SWAP_S := 0.2             # and for how long, so slack rope does not juggle it
const SHARP := 0.6              # radians they turn in a frame that the hand does not go round with
const LOOK := 6                 # rope points in from their end that say which way it goes

var angle := -FRONT
var side := -1.0
var swap_t := 0.0
var _was := INF                 # the way they faced last


# the way the hand is from them, for a body facing `fd` and the leash `l`
# leaving toward its points; `want` other than INF puts it there instead
func tick(l: Node2D, from: Vector2, fd: Vector2, delta: float, want := INF) -> Vector2:
	# spun round where they stand (a yank backwards), the hand stays where it
	# was, now on their other side: carried round with them it hauled the leash
	# a body's width further in one frame
	var turned := 0.0 if _was == INF else wrapf(fd.angle() - _was, -PI, PI)
	_was = fd.angle()
	if absf(turned) > SHARP:
		angle = clampf(wrapf(angle - turned, -PI, PI), -BACK, BACK)
		side = 1.0 if angle >= 0.0 else -1.0
		swap_t = 0.0
	var n: int = l.pts.size()
	# on nothing, it leaves for the dog, whatever way its slack lies; round
	# something, for the first of it that is clear of them
	var to := Vector2.ZERO
	if n >= LOOK:
		to = l.pts[n - LOOK if l.contacts > 0 else 0] - from
	var goal := side * clampf(absf(angle), FRONT, BACK)
	if to.length() > 14.0:
		var a := fd.angle_to(to)
		var other := a * side < 0.0 and absf(a) > SWAP and absf(a) < PI - SWAP
		swap_t = swap_t + delta if other else 0.0
		if swap_t > SWAP_S:
			side = -side
			swap_t = 0.0
		if a * side >= 0.0:
			goal = side * clampf(absf(a), FRONT, BACK)
		else:
			goal = side * (FRONT if absf(a) < PI * 0.5 else BACK)
	if want < INF:
		goal = side * want
	# round by the front, never through the back
	angle = move_toward(angle, goal, TURN * delta)
	return Vector2.from_angle(fd.angle() + angle)


func put(fd: Vector2, at: Vector2) -> void:
	angle = fd.angle_to(at)
	side = 1.0 if angle >= 0.0 else -1.0
