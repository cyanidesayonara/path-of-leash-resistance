class_name LostScarf
extends RefCounted

const Things := preload("res://entities/things.gd")

# A kid on her dad's shoulders loses her scarf before kick-off. Wind takes
# it in a gust; a calm day it slips off. Either way it fetches up at the
# edge of the river, and the two of them wait by a lamppost.

const START := Vector2(740.0, -1680.0)
const LAMP := Vector2(700.0, -1940.0)
const PICK_R := 22.0
const GIVE_R := 44.0
const WALK := 70.0
const WIND_V := 320.0
const SLIP_V := 110.0
const EDGE_IN := 50.0

enum St { WORN, FLYING, REST, CARRIED, BACK, MISSED }

var state: int = St.WORN
var at := START
var scarf := START
var vel := Vector2.ZERO
var wind := false
var back := false
var _said := false
var _land := START


func tick(dt: float, dog: Vector2, facing: Vector2, tumbling: bool, kickoff: bool, edges: Callable) -> Dictionary:
	var cue := {"scarf": false, "good": false}
	if state == St.WORN and kickoff:
		state = St.MISSED
		return cue
	if state == St.WORN and dog.distance_to(at) < 520.0:
		_lose(edges)
		cue["scarf"] = true
	elif state == St.FLYING:
		at = at.move_toward(LAMP, WALK * dt)
		scarf += vel * dt
		if scarf.distance_to(_land) < 12.0 or vel.length() < 18.0:
			scarf = _land
			vel = Vector2.ZERO
			state = St.REST
	elif state == St.REST:
		at = at.move_toward(LAMP, WALK * dt)
		if not _said and at.distance_to(LAMP) < 10.0:
			_said = true
			cue["scarf"] = true
		if not tumbling and dog.distance_to(scarf) < PICK_R:
			state = St.CARRIED
	elif state == St.CARRIED:
		var face := facing
		if face.length() < 0.1:
			face = Vector2.DOWN
		scarf = dog + face.normalized() * 20.0
		at = at.move_toward(LAMP, WALK * dt)
		if not _said and at.distance_to(LAMP) < 10.0:
			_said = true
			cue["scarf"] = true
		if dog.distance_to(at) < GIVE_R:
			state = St.BACK
			back = true
			scarf = at
			cue["good"] = true
	return cue


func _lose(edges: Callable) -> void:
	var e: Vector2 = edges.call(at.y)
	var land_x := e.x + EDGE_IN
	if land_x >= e.y - EDGE_IN:
		land_x = (e.x + e.y) * 0.5
	_land = Vector2(land_x, at.y + 30.0)
	var speed := WIND_V if wind else SLIP_V
	vel = (_land - at).normalized() * speed
	scarf = at
	state = St.FLYING


func waiting() -> bool:
	return _said


func draws_them() -> bool:
	return state != St.MISSED and state != St.BACK


func draw(wc: ShapeBatch, vt: float, vb: float) -> void:
	if not draws_them():
		return
	if at.y < vt - 80.0 or at.y > vb + 120.0:
		return
	# the kid up on dad's shoulders, his hands round her shins
	var bob := sin(AnimClock.msec() / 320.0) * 0.6
	var dad := at + Vector2(0.0, 2.0)
	var kid := dad + Vector2(0.0, -5.0 + bob)
	var knit := Color(0.20, 0.36, 0.70)
	var shins: Array[Vector2] = [dad + Vector2(-5.6, 10.0), dad + Vector2(5.6, 10.0)]
	NpcFigure.person(wc, dad, Vector2.DOWN, 3, -1.0, {"top": Color(0.20, 0.32, 0.58), "skin": Color(0.84, 0.68, 0.52), "size": 1.1, "hands": shins})
	for p: Vector2 in shins:
		Things.rod(wc, Vector2(p.x, kid.y + 2.0), p + Vector2(0.0, 1.0), 4.0, Color(0.26, 0.30, 0.44))
		Things.ball(wc, p + Vector2(0.0, 3.4), 2.6, Color(0.92, 0.90, 0.86), 0.2, 0.6)
	var o := {"top": Color(0.60, 0.16, 0.28), "skin": Color(0.90, 0.74, 0.58), "hair": Color(0.42, 0.27, 0.16), "hair_style": "bun", "size": 0.72, "step": 0.0,
		"hands": [kid + Vector2(-9.0, 5.0), kid + Vector2(9.0, 5.0)]}
	if state == St.WORN:
		o["scarf"] = knit
		# its long ends down her front
		for e: float in [-1.0, 1.0]:
			var tail := kid + Vector2(e * 2.6, 7.0)
			Things.rod(wc, tail, tail + Vector2(e * 2.0, 13.0), 4.2, knit if e < 0.0 else Color(0.62, 0.16, 0.28))
	NpcFigure.person(wc, kid, Vector2.DOWN, 12, -1.0, o)
	if state != St.WORN:
		draw_scarf(wc, scarf, Vector2.RIGHT, knit)


# the scarf on the ground: blue and claret bars, a fringe at both ends
static func draw_scarf(wc: ShapeBatch, p: Vector2, ax: Vector2, knit: Color) -> void:
	var sd := ax.orthogonal()
	for e: float in [-1.0, 1.0]:
		for k in range(3):
			wc.line(p + ax * e * 12.0 + sd * (float(k) - 1.0) * 2.2, p + ax * e * 15.0 + sd * (float(k) - 1.0) * 2.6, knit.lightened(0.2), 1.0)
	Things.rod(wc, p - ax * 10.0 + sd * 1.0, p + ax * 10.0 - sd * 1.0, 6.0, knit)
	for x: float in [-8.0, -2.5, 3.0, 8.5]:
		wc.line(p + ax * x - sd * (3.0 + x * 0.1), p + ax * x + sd * (3.0 - x * 0.1), Color(0.62, 0.16, 0.28), 2.4)
