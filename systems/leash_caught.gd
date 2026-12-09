extends RefCounted
# LEASH CAUGHT. A swing round a post, or a run past a bench, leaves the real
# rope wound on it: she has a short leash until she goes back round, and a
# player who does not know why just feels held. The rope is never faked; she
# is told what it is doing. Once a walk: the rope caught on something solid
# (a post or furniture), no whirl going, the leash taut and her
# pulling but held for CAUGHT_S, the shout says how out (docs/trick-review.md).
# The First Walk has its own (systems/tutorial.gd).
#
# Static functions over main's state, like the other systems.

const CAUGHT_S := 2.0          # held this long before she is told
const HELD_SPEED := 60.0       # slower than this, pulling, she is held
const TAUT := 0.2              # the leash at least this taut (Leash.taut_amount)
const WINDOW_S := 0.5          # the headway is measured over about this long
const EASE := 1.0              # how fast the count falls while she is free


# What the player feels: she pulls and goes nowhere, the rope caught on
# something solid (a post or furniture). Your human may be jammed on it too;
# a whirl (your human orbiting a post) is its own thing and excluded.
# `moved`: how fast she is actually getting anywhere, px/s. Her velocity is
# what she wants; held by the rope she can want 300 and go nowhere.
static func caught_now(m: Node2D, moved: float) -> bool:
	return why_not(m, moved) == ""


# Why she is not caught right now, or "" when she is: for caught_now, and for
# a probe to see which condition a real catch slips through.
static func why_not(m: Node2D, moved: float) -> String:
	var lsh: Node2D = m.leash
	if int(lsh.static_contacts) <= 0:
		return "free"
	var snag: Vector2 = lsh.contact_pole
	if not (is_finite(snag.x) and is_finite(snag.y)):
		return "free"
	if float(m.vault_t) > 0.0:
		return "swinging"
	if m.human.state == m.human.HState.WHIRL:
		return "whirl"
	var dog: CharacterBody2D = m.dog
	if not bool(dog.input_active):
		return "not pulling"
	if bool(dog.planted):
		return "dug in"
	if moved > HELD_SPEED:
		return "getting somewhere"
	var stretch: float = lsh.used_length() / maxf(float(lsh.rest_len), 1.0)
	if lsh.taut_amount(stretch) < TAUT:
		return "slack"
	return ""


static func tick(m: Node2D, delta: float) -> void:
	if bool(m.caught_said) or m.tutorial_mode or m.auto_walk:
		return
	# eased down, not reset: a taut leash flickers at the end of its length
	# frame to frame, and a flicker is not her getting free
	# her headway over the last half second or so, not this frame's: held by
	# the rope she jitters back and forth and gets nowhere
	var at: Vector2 = m.dog.global_position
	var avg: Vector2 = m.caught_last
	avg = at if avg.x >= INF else avg.lerp(at, minf(delta / WINDOW_S, 1.0))
	m.caught_last = avg
	var moved := at.distance_to(avg) / WINDOW_S
	if caught_now(m, moved):
		m.caught_t = float(m.caught_t) + delta
	else:
		m.caught_t = maxf(0.0, float(m.caught_t) - delta * EASE)
	if float(m.caught_t) >= CAUGHT_S:
		m.caught_said = true
		m.feed.say(I18n.t("w_leash_caught"), m.EventFeed.Tone.LOUD)
