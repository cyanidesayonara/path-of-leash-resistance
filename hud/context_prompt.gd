extends Node2D

const UiKit := preload("res://hud/ui_kit.gd")
const MoodSign := preload("res://hud/mood_sign.gd")
const FreedomGames := preload("res://systems/freedom_games.gd")

# The button to press, at the thing it works on: a key cap and a word over the
# tug dog's rope, a frisbee or ball lying in the grass, a find she can carry,
# once she is close enough for the press to do something. The banner says the
# same at the top of the screen, which is not where a new player is looking.
#
# One at a time and only in reach (dimmed a little before it), and each kind
# stops showing for the session once she has done it LEARNED times. The
# BUTTON PROMPTS setting (Game.button_prompts, on by default) turns them off.
# Drawn in world space above the pops layer, upright with a turned camera.

const LEARNED := 2         # uses of a kind before it is no longer shown
const NEAR_K := 2.2        # shown, dimmed, out to this many times the reach
const LIFT := 34.0         # how far above the thing the cap floats
const FADE_S := 0.15
const CAP_PX := 15
const CAP_H := 24.0

# kind -> times done this session (static: survives the scene reloads
# between walks, forgotten when the game closes)
static var used := {}

var m: Node2D
var kind := ""
var at := Vector2.ZERO
var in_reach := false
var verb := ""
var alpha := 0.0
var _was_kind := ""
var _was_reach := false


func _ready() -> void:
	z_index = 101
	MoodSign.prompt_box = Rect2()


# where the cap and its word are, in the world, for her thought bubble to
# keep off (hud/mood_sign.gd)
func box() -> Rect2:
	if _was_kind == "":
		return Rect2()
	var key := Prompts.key("pickup")
	var word := I18n.t(verb)
	var w := UiKit.keycap_w(key, CAP_PX)
	if word != key:
		w += UiKit.text_w(UiKit.display(), word, CAP_PX) + 6.0
	return Rect2(at + Vector2(-w * 0.5, -LIFT - CAP_H), Vector2(w, CAP_H)).grow(3.0)


func _process(delta: float) -> void:
	if m == null:
		return
	var pick := choose(m)
	# done what it asked: she has it in her mouth (or the rope) now
	# (a ball taken beside the rope is not a tug learned)
	if _was_reach and _was_kind != "" and String(pick.get("kind", "")) != _was_kind \
			and (m.tug != null if _was_kind == "tug" else bool(m.dog_carrying) and m.tug == null):
		used[_was_kind] = int(used.get(_was_kind, 0)) + 1
	_was_kind = String(pick.get("kind", ""))
	_was_reach = bool(pick.get("reach", false))
	if _was_kind != "":
		kind = _was_kind
		at = pick.at
		in_reach = _was_reach
		verb = String(pick.verb)
	MoodSign.prompt_box = box()
	var want := 0.0 if _was_kind == "" else (1.0 if in_reach else 0.55)
	var was := alpha
	alpha = move_toward(alpha, want, delta / FADE_S)
	if m.cam != null:
		rotation = m.cam.rotation
	if alpha > 0.0 or was > 0.0:
		queue_redraw()


# What there is to press for right now, or {} for nothing. Pure over main's
# state, so a test can ask it directly.
static func choose(m: Node2D) -> Dictionary:
	if not Game.button_prompts or bool(m.auto_walk) or bool(m.finished) or bool(m.paused) \
			or not bool(m.started) or m.tug != null:
		return {}
	var best := {}
	var best_d := INF
	for c: Array in things(m):
		if int(used.get(c[0], 0)) >= LEARNED:
			continue
		var d: float = c[2]
		var reach: float = c[3]
		if d < reach * NEAR_K and d / reach < best_d:
			best_d = d / reach
			best = {"kind": c[0], "at": c[1], "reach": d < reach, "verb": c[4]}
	return best


# Everything her jaws could take hold of now, near or far: [kind, where, how
# far off, the reach it takes, the word]. The touch screen's GRAB button goes
# by the same list (hud/touch_controls.gd).
static func things(m: Node2D) -> Array:
	var dog: Node2D = m.dog
	var cands: Array = []
	var toy := FreedomGames.toy_held(m)
	if m.tug != null or (bool(m.dog_carrying) and toy == null):
		return cands
	# the other dog offering its rope
	var fd: Node2D = m.tug_dog
	if is_instance_valid(fd) and fd.rope and (m.agility == null or not m.agility.running):
		cands.append(["tug", fd.rope_end(), FreedomGames.rope_gap(m, fd),
			FreedomGames.GRAB_R * 1.35, "prompt_tug"])
	# with a ball or the frisbee in her mouth, the rope is all she can swap it for
	if toy != null:
		return cands
	if is_instance_valid(m.frisbee) and m.frisbee.state == m.frisbee.State.LANDED:
		cands.append(["frisbee", m.frisbee.global_position,
			FreedomGames.jaw_gap(m, m.frisbee.global_position), m.frisbee.PICK_R, "prompt_grab"])
	if is_instance_valid(m.ball) and m.ball.state == m.ball.State.RESTING:
		cands.append(["ball", m.ball.global_position,
			FreedomGames.jaw_gap(m, m.ball.global_position), m.ball.PICK_R, "prompt_grab"])
	# and a neighbor's, thrown for any dog who wants it
	if is_instance_valid(m.npc_ball) and m.npc_ball.state == m.npc_ball.State.RESTING:
		cands.append(["ball", m.npc_ball.global_position,
			FreedomGames.jaw_gap(m, m.npc_ball.global_position), m.npc_ball.PICK_R, "prompt_grab"])
	if m.carry_pickup.x < INF and int(m.carry_state) == 0 and m.GrabFinds.held(m) == null:
		cands.append(["carry", m.carry_pickup, m.carry_pickup.distance_to(dog.global_position), 28.0, "prompt_grab"])
	if m.phase != "freedom" and not m.grab_finds.is_empty():
		var f: Node2D = m.GrabFinds.near(m, m.GrabFinds.REACH * NEAR_K)
		if f != null:
			cands.append(["find", f.global_position, f.global_position.distance_to(dog.global_position),
				m.GrabFinds.REACH, "prompt_grab"])
	if m.lvl == "vic":
		var s: Vector2 = Walks.of("vic").sausage_at(m)
		if s.x < INF:
			cands.append(["sausage", s, s.distance_to(dog.global_position), Walks.of("vic").SAUSAGE_CATCH_R, "prompt_grab"])
	return cands


func _draw() -> void:
	if alpha <= 0.0 or kind == "":
		return
	var key := Prompts.key("pickup")
	var word := I18n.t(verb)
	var kw := UiKit.keycap_w(key, CAP_PX)
	var f := UiKit.display()
	var ww := 0.0 if word == key else UiKit.text_w(f, word, CAP_PX) + 6.0
	var bob := sin(AnimClock.msec() / 1000.0 * 4.0) * 2.0 if in_reach else 0.0
	var top := to_local(at) + Vector2(-(kw + ww) * 0.5, -LIFT - CAP_H + bob)
	UiKit.keycap(self, top, key, CAP_PX, CAP_H, alpha)
	if ww > 0.0:
		var base := top + Vector2(kw + 6.0, CAP_H * 0.5 + float(CAP_PX) * 0.36)
		# an ink outline so the word reads on grass, sand and paving alike
		draw_string_outline(f, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, CAP_PX, 5,
			Color(UiKit.NAVY_DEEP.r, UiKit.NAVY_DEEP.g, UiKit.NAVY_DEEP.b, 0.85 * alpha))
		draw_string(f, base, word, HORIZONTAL_ALIGNMENT_LEFT, -1, CAP_PX,
			Color(UiKit.INK.r, UiKit.INK.g, UiKit.INK.b, alpha))
