extends RefCounted

const EventFeed := preload("res://hud/event_feed.gd")

# MONTJUÏC's TELEFÈRIC, the hidden way up. A tourist has dropped a ticket out
# on a terrace, off the path; a dog who finds it and takes her human to the
# low station rides a cabin up the cable past the hardest switchbacks, and
# back down again on the way home. Riding it is a goal of its own. The price:
# everything on the stretch it flies over.
#
# Static functions over main's state (cable_*), like the other systems. The
# ride is a short cinematic: the pair sit in the cabin, the walk holds still
# round them, and the leash is laid straight again at the far station.

const RIDE_S := 6.5              # the ride, station to station
const BOARD_R := 84.0            # how near the station she must be to board
# ...and your human: anywhere on the leash. They keep to the path, and hauling
# them out to the hut was the part nobody could work out.
const HUMAN_R := 320.0
const NEAR := 760.0              # the banner points at the hut from this far
# the hut and the cabin in it, round a station's middle: solid, or she walks
# in under the roof and is lost to sight
const HUT := Rect2(-40.0, -28.0, 80.0, 57.0)
const TICKET_R := 28.0           # how near the ticket the dog must get
# where the cable runs: each station on the inside of a big bend, near the
# middle of the view (the camera holds x 640 on the walk), so the cable flies
# straight up over the zigzag between; the ticket out on a terrace
const LOW_Y := -1250.0
const TOP_Y := -3900.0
const TICKET_Y := -820.0
const STATION_OUT := 74.0        # a station's distance off the path's edge
const TICKET_OUT := 120.0


static func is_on(m: Node2D) -> bool:
	return m.lvl == "montjuic"


# The low station and the top one.
static func stations(m: Node2D) -> Array[Vector2]:
	return [Vector2(m.walk_edges(LOW_Y).x - STATION_OUT, LOW_Y), Vector2(m.walk_edges(TOP_Y).y + STATION_OUT, TOP_Y)]


static func solids(m: Node2D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s: Vector2 in stations(m):
		out.append(Rect2(s + HUT.position, HUT.size))
	return out


# The station her ticket is good for now, or INF: up from the low one on the
# way out, down from the top one on the way home.
static func open_station(m: Node2D) -> Vector2:
	if m.cable_ticket and not m.cable_riding:
		if m.phase == "out" and not m.cable_up_done:
			return m.cable_low
		if m.phase == "home" and not m.cable_down_done:
			return m.cable_top
	return Vector2(INF, INF)


# The banner while she holds a ticket and the hut is near enough to go to.
static func status(m: Node2D) -> String:
	var s := open_station(m)
	if s.x == INF or absf(m.dog.global_position.y - s.y) > NEAR:
		return ""
	return I18n.t("cable_go_up" if m.phase == "out" else "cable_go_down")


# The stations and the ticket, laid out against the path once it is built.
static func build(m: Node2D) -> void:
	var st := stations(m)
	var tk: Vector2 = m.walk_edges(TICKET_Y)
	m.cable_low = st[0]
	m.cable_top = st[1]
	m.cable_ticket_pos = Vector2(tk.x - TICKET_OUT, TICKET_Y)
	var layer := Node2D.new()
	layer.set_script(load("res://world/cable_layer.gd"))
	layer.z_index = 30
	m.add_child(layer)
	layer.setup(m)


static func tick(m: Node2D, delta: float) -> void:
	if not is_on(m) or m.frozen or m.auto_walk:
		return
	var dp: Vector2 = m.dog.global_position
	if not m.cable_ticket and not m.cable_ticket_taken and dp.distance_to(m.cable_ticket_pos) < TICKET_R:
		m.cable_ticket = true
		m.cable_ticket_taken = true
		Sfx.play("pickup", 1.1)
		m.feed.say(I18n.t("w_a_teleferic_ticket"), EventFeed.Tone.GOOD)
		m.float_text(dp + Vector2(0, -34), I18n.t("w_the_cable_car_is_up_the_path"), Color(1, 0.92, 0.8), m.POP_SAY)
		return
	if not m.cable_ticket_taken and not m.cable_told and m.phase == "out" and dp.distance_to(m.cable_low) < BOARD_R:
		m.cable_told = true
		m.float_text(dp + Vector2(0, -34), I18n.t("cable_no_ticket"), Color(1, 0.92, 0.8), m.POP_SAY)
	var from := open_station(m)
	if from.x == INF:
		return
	var to: Vector2 = m.cable_top if m.phase == "out" else m.cable_low
	if dp.distance_to(from) < BOARD_R and m.human.global_position.distance_to(from) < HUMAN_R:
		_board(m, from, to)


static func _board(m: Node2D, from: Vector2, to: Vector2) -> void:
	m.cable_from = from
	m.cable_to = to
	m.cable_t = 0.0
	m.cable_riding = true
	if m.phase == "out":
		m.cable_up_done = true
	else:
		m.cable_down_done = true
	m.dog.velocity = Vector2.ZERO
	m.human.velocity = Vector2.ZERO
	m.dog.visible = false
	m.human.visible = false
	m.leash.visible = false
	Sfx.play("ui", 0.8)
	m.feed.say(I18n.t("w_all_aboard"), EventFeed.Tone.LOUD)


# Where the cabin is now: eased out of one station and into the other, the
# cable sagging a little between them.
static func cabin_pos(m: Node2D) -> Vector2:
	var f := smoothstep(0.0, 1.0, clampf(m.cable_t / RIDE_S, 0.0, 1.0))
	var p: Vector2 = m.cable_from.lerp(m.cable_to, f)
	return p + Vector2(0.0, 40.0 * sin(PI * f))


# One frame of the ride, run instead of the walk's physics while it lasts.
static func tick_ride(m: Node2D, delta: float) -> void:
	m.cable_t += delta
	var c := cabin_pos(m)
	m.dog.global_position = c + Vector2(10.0, -4.0)
	m.human.global_position = c + Vector2(-10.0, 4.0)
	if m.cable_t >= RIDE_S:
		_arrive(m)


static func _arrive(m: Node2D) -> void:
	m.cable_riding = false
	m.cable_rides += 1
	# off the cabin and onto the path, the human a step behind
	var e: Vector2 = m.walk_edges(m.cable_to.y)
	var cx := (e.x + e.y) * 0.5
	var ahead := -1.0 if m.phase == "out" else 1.0
	m.dog.global_position = Vector2(lerpf(m.cable_to.x, cx, 0.7), m.cable_to.y + ahead * 30.0)
	m.human.global_position = Vector2(lerpf(m.cable_to.x, cx, 0.55), m.cable_to.y - ahead * 30.0)
	m.dog.velocity = Vector2.ZERO
	m.human.velocity = Vector2.ZERO
	m.dog.visible = true
	m.human.visible = true
	m.leash.visible = true
	m.leash.resnap()
	# Tofu, if she is following you home, rode with you
	if m.tofu_quest_active:
		for tf in m.get_tree().get_nodes_in_group("tofu"):
			tf.global_position = m.human.global_position + Vector2(-26.0, 10.0)
	m.bones += 5
	m.float_text(m.dog.global_position + Vector2(0, -34), I18n.t("w_what_a_view_5"), Color(0.7, 1.0, 0.75))
	if m.phase == "home":
		# one ticket, there and back
		m.cable_ticket = false
	m._update_hud()
