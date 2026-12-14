class_name ChairTopple
extends RefCounted

# Terrace chairs are light. She runs into one, your human is hauled into one,
# or the leash hauls on one and it goes over: a clatter, the chair on its side,
# no longer solid and no longer holding the rope. Tables, parasols and bins
# stay where they are; a chair somebody is sitting on (m.chairs_taken) stays
# too. Nobody stands a chair back up. Its pole leaves the rope's world as
# Les Atraccions' stanchions do (FALLEN_AWAY), and the wreck is drawn by
# ChaseWrecks as kind "chair".
#
# Static functions over main's state, like the other systems.

const FALLEN_AWAY := Vector2(-100000.0, -100000.0)
const DOG_BODY_R := 14.0
const HUMAN_BODY_R := 15.0
const REACH := 3.0              # past touching, how close counts as running into it
# her recent speed, px/s, to knock one over, for a dog of barge 1: above every
# dog's plain run (dog.SPEED 330, Pipa's 396), so it takes turbo. Divided by
# Game.dog_barge_mult: Mochi bowls one over at her plain run (182 against her
# 277), Tito only at full turbo (597 against his 617).
const DOG_SPEED := 400.0
# your human's: more than a walk (WALK_SPEED 92), so hauled, flung or stumbling
const HUMAN_SPEED := 125.0
# recent speed decays this fast, px/s per second, so the frame she meets the
# chair (when the body already stops her) still counts the run that brought her
const SPEED_DECAY := 1400.0
# a body that moves further than this in one frame was put there, not run
# there (turbo is about 11 px a frame at 60 fps)
const TELEPORT_PX := 30.0
# the leash hauling on a chair: this taut (Leash.taut_amount), this long
const ROPE_TAUT := 0.45
const ROPE_S := 0.3
const ROPE_REACH := 26.0        # a rope point this close to the chair's centre is on it
const CHAIR_PTS := 2
# how bent the rope must be round a chair to be hauling on it (the length of
# the two runs' unit vectors added; a rope sliding straight past is 0)
const BEND_MIN := 0.35
const SAY_CD := 4.0             # your human's "Oops! Sorry!", at most this often


# main.poles' index of each chair (-1 where it has no body), found once:
# build appends the chairs to the body poles after the corridor fit
static func pole_index(m: Node2D) -> Array:
	if m.has_meta("chair_pole_idx"):
		var cached: Array = m.get_meta("chair_pole_idx")
		if cached.size() == m.chairs.size():
			return cached
	var idx: Array[int] = []
	for ch: Vector2 in m.chairs:
		var i: int = m.poles.find(ch)
		idx.append(i if i >= 0 and i < int(m.body_pole_count) else -1)
	m.set_meta("chair_pole_idx", idx)
	return idx


static func is_down(m: Node2D, ci: int) -> bool:
	var i := int(pole_index(m)[ci])
	return i >= 0 and m.wrecked.has("pole_%d" % i)


# whether pole i is a terrace chair (ChaseWrecks draws a chair, not a post)
static func is_chair_pole(m: Node2D, i: int) -> bool:
	return not m.chairs.is_empty() and pole_index(m).has(i)


static func taken(m: Node2D, ch: Vector2) -> bool:
	for p: Vector2 in m.chairs_taken:
		if p.distance_squared_to(ch) < 16.0:
			return true
	return false


static func tick(m: Node2D, delta: float) -> void:
	if m.chairs.is_empty() or m.tutorial_mode:
		return
	_tick_falls(m, delta)
	m.chair_say_cd = maxf(0.0, float(m.chair_say_cd) - delta)
	var dog: Node2D = m.dog
	var hum: Node2D = m.human
	m.chair_dog_run = _recent(dog, float(m.chair_dog_run), m.chair_dog_last, delta)
	m.chair_dog_last = dog.global_position
	m.chair_hum_run = _recent(hum, float(m.chair_hum_run), m.chair_hum_last, delta)
	m.chair_hum_last = hum.global_position
	var lsh: Node2D = m.leash
	var stretch: float = lsh.used_length() / maxf(float(lsh.rest_len), 1.0)
	var taut: float = lsh.taut_amount(stretch)
	var lo := minf(dog.global_position.y, hum.global_position.y) - 400.0
	var hi := maxf(dog.global_position.y, hum.global_position.y) + 400.0
	var idx := pole_index(m)
	var held: Dictionary = m.chair_rope_t
	var dog_speed := DOG_SPEED / maxf(Game.dog_barge_mult(), 0.1)
	for ci in range(m.chairs.size()):
		var ch: Vector2 = m.chairs[ci]
		if ch.y < lo or ch.y > hi or int(idx[ci]) < 0 or is_down(m, ci):
			continue
		if taken(m, ch):
			continue
		var d_dog := dog.global_position.distance_to(ch)
		if d_dog <= DOG_BODY_R + m.POLE_RADIUS + REACH and float(m.chair_dog_run) >= dog_speed \
				and not bool(dog.get("planted")):
			topple(m, ci, ch - dog.global_position, "dog")
			continue
		var d_hum := hum.global_position.distance_to(ch)
		if d_hum <= HUMAN_BODY_R + m.POLE_RADIUS + REACH and float(m.chair_hum_run) >= HUMAN_SPEED:
			topple(m, ci, ch - hum.global_position, "human_hauled" if taut > 0.1 else "human")
			continue
		var pull := _rope_pull(lsh, ch) if taut >= ROPE_TAUT else Vector2.ZERO
		if pull != Vector2.ZERO:
			var t := float(held.get(ci, 0.0)) + delta
			held[ci] = t
			if t >= ROPE_S:
				held.erase(ci)
				topple(m, ci, pull, "rope")
		elif held.has(ci):
			held.erase(ci)


# the most recent run of a body, px/s: its movement this frame, or what is left
# of a faster one a moment ago
static func _recent(b: Node2D, run: float, last: Vector2, delta: float) -> float:
	if last.x >= INF or delta <= 0.0:
		return 0.0
	var step := b.global_position.distance_to(last)
	if step > TELEPORT_PX:
		return 0.0      # put there (a checkpoint, a scripted move), not run there
	return maxf(step / delta, maxf(run - SPEED_DECAY * delta, 0.0))


# Which way the rope hauls a chair it is on: the two runs of rope leaving it,
# added. Zero when no rope is bent round it.
static func _rope_pull(lsh: Node2D, ch: Vector2) -> Vector2:
	var pts: Array[Vector2] = lsh.pts
	var n := pts.size()
	var best := -1
	var best_d := ROPE_REACH * ROPE_REACH
	for k in range(1, n - 1):
		var dd := pts[k].distance_squared_to(ch)
		if dd < best_d:
			best_d = dd
			best = k
	if best < 0:
		return Vector2.ZERO
	var a: Vector2 = pts[maxi(best - CHAIR_PTS, 0)] - pts[best]
	var z: Vector2 = pts[mini(best + CHAIR_PTS, n - 1)] - pts[best]
	var pull := a.normalized() + z.normalized()
	if pull.length() < BEND_MIN:
		return Vector2.ZERO
	return pull.normalized()


# `by`: "dog", "rope", "human_hauled" (she had him on a taut leash), "human"
# (he walked into it himself) or "chase". Only what she did scores.
static func topple(m: Node2D, ci: int, dir: Vector2, by: String) -> bool:
	var i := int(pole_index(m)[ci])
	if i < 0 or m.wrecked.has("pole_%d" % i):
		return false
	var at: Vector2 = m.chairs[ci]
	var bl := {"id": "pole_%d" % i, "center": at, "radius": m.POLE_RADIUS}
	if not ChaseWrecks.wreck(m, bl, dir):
		return false
	var w: Dictionary = m.wrecked["pole_%d" % i]
	w["kind"] = "chair"
	w["self_tick"] = true
	m.poles[i] = FALLEN_AWAY
	m.chair_rope_t.erase(ci)
	Sfx.play("gat_clang", 2.1, -10.0)
	Sfx.play("bump", 0.8, -6.0)
	m.float_text(at + Vector2(0.0, -14.0), I18n.t("w_clatter"), Color(0.92, 0.9, 0.86))
	m.chairs_toppled += 1
	if by != "human":
		m.combo.add("TOPPLE", 2)
	if by.begins_with("human") and float(m.chair_say_cd) <= 0.0:
		m.chair_say_cd = SAY_CD
		m.float_text(m.human.global_position + Vector2(0.0, -32.0), I18n.t("w_oops_sorry"),
			Color(0.96, 0.94, 0.88), m.POP_SAY)
	return true


# chairs fall on their own clock; a chase's ChaseWrecks.tick skips them
static func _tick_falls(m: Node2D, delta: float) -> void:
	if m.wrecked.is_empty():
		return
	for w: Dictionary in m.wrecked.values():
		if not bool(w.get("self_tick", false)):
			continue
		var t := float(w["t"])
		if t < 1.0:
			w["t"] = minf(1.0, t + delta * ChaseWrecks.FALL_RATE)
