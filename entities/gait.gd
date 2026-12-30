extends RefCounted

# How a person walks, seen from above, one answer for everyone on two legs. A
# planted foot goes back under them at one speed, as the ground does, and the
# other comes through quickly; the shoulders turn against the hips, the arms
# swing with the shoulders, and the weight leans over the foot that is down.
# A sine for each, as every walk once had, slides both feet all the time.
#
# `phase` is the walk cycle in radians (two steps to TAU) and `s` a side, 1 or
# -1. The foot on side 1 is furthest forward at a quarter turn, as a plain
# sin(phase) * s has it, so a drawing built on that sine keeps its phase.

const DOWN := 0.58              # of a cycle each foot is on the ground
const TWIST := 0.13             # radians the shoulders turn each way
const PASS_IN := 0.22           # how far the foot coming through passes inward


# how far along its step this foot is, 1 furthest forward to -1 furthest back
static func foot(phase: float, s: float) -> float:
	var u := _at(phase, s)
	if u < DOWN:
		return 1.0 - 2.0 * u / DOWN
	return smoothstep(0.0, 1.0, (u - DOWN) / (1.0 - DOWN)) * 2.0 - 1.0


# 0 with the foot on the ground, 1 as it passes the other in the air
static func lift(phase: float, s: float) -> float:
	var u := _at(phase, s)
	return sin(PI * (u - DOWN) / (1.0 - DOWN)) if u > DOWN else 0.0


# radians to turn the shoulders: the one over the forward foot goes back
static func shoulders(phase: float) -> float:
	return -TWIST * sin(phase)


# how far this side's arm swings, against its foot and a shade behind it
static func arm(phase: float, s: float) -> float:
	return -s * sin(phase - 0.25)


# which side the weight is over, 1 to -1
static func sway(phase: float) -> float:
	return -cos(phase)


static func _at(phase: float, s: float) -> float:
	return fposmod(phase / TAU - (0.25 if s > 0.0 else 0.75), 1.0)
