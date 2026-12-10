class_name WalkMoods
extends RefCounted

# EVERY WALK HAS ITS MOMENT. Moods arrive from something that happened
# (systems/mood.gd), and outside the chases little happened often enough to
# set one off. So each walk without a chase or a boss has one thing of its
# own, once, part way out: a sound from the place that startles her or sets
# her off barking, room to run, or a climb that wears her out. The sound is
# drawn where it came from, the mood's own toast says what she feels, and
# what she does about it is hers, as with every mood.
#
# Static functions over main's state, like the other systems. Sarrià's bells
# are its own (systems/sarria.gd); chases and bosses bring their own fear.

const Mood := preload("res://systems/mood.gd")
const PopsLayer := preload("res://world/pops_layer.gd")

# how far out (0 the start line, 1 the gate), the mood, the sound's word
# (I18n "wm_" + word) and the sound it makes ("" for none)
const MOMENTS := {
	"barri": [0.45, Mood.M.BARKY, "hiss", "hiss"],          # a cat on the park wall
	"street": [0.40, Mood.M.SCARED, "boo", "cracker"],      # a living statue moves
	"park": [0.50, Mood.M.ZOOMIES, "boing", "fetch"],       # a ball bounces past
	"beach": [0.40, Mood.M.BARKY, "squawk", "squawk"],      # the gulls
	"rain": [0.35, Mood.M.SCARED, "boom", "roar"],          # thunder
	"market": [0.45, Mood.M.BARKY, "hiss", "hiss"],         # the market cat
	"oldtown": [0.50, Mood.M.SCARED, "dong", "bell"],       # the cathedral bell
	"trail": [0.45, Mood.M.BARKY, "rustle", "rustle"],      # a squirrel
	"station": [0.45, Mood.M.SCARED, "honk", "roar"],       # a train's horn
	"site": [0.40, Mood.M.SCARED, "ratatat", "groan"],      # a jackhammer
	"spook": [0.55, Mood.M.SCARED, "boo", "cracker"],       # a costume jumps out
	"scrap": [0.45, Mood.M.SCARED, "crunch", "groan"],      # the crusher
	"montjuic": [0.65, Mood.M.TIRED, "phew", ""],           # the climb to the castle
	"partit": [0.50, Mood.M.SCARED, "gol", "roar"],         # the stadium roars
	"reial": [0.45, Mood.M.BARKY, "coo", "squawk"],         # pigeons in the arcades
	"tibidabo": [0.60, Mood.M.TIRED, "phew", ""],           # the hill
	"aigues": [0.40, Mood.M.ZOOMIES, "wheee", "whistle"],   # the long flat water road
	"horta": [0.45, Mood.M.BARKY, "rustle", "rustle"],      # something in the hedges
	"llevant": [0.35, Mood.M.ZOOMIES, "splash", "splash"],  # the dog beach's waves
	"carmel": [0.55, Mood.M.TIRED, "phew", ""],             # the bunkers' steps
	"superilla": [0.45, Mood.M.ZOOMIES, "wheee", "whistle"],  # no cars at all
	"metro": [0.45, Mood.M.SCARED, "screech", "hiss"],      # a train brakes
	"forum": [0.40, Mood.M.ZOOMIES, "wheee", "whistle"],    # the open esplanade
	"espanya": [0.55, Mood.M.SCARED, "whoosh", "splash"],   # the fountain bursts up
	"eixample": [0.45, Mood.M.BARKY, "woof", "bark"],       # a dog on a balcony
	"angels": [0.45, Mood.M.SCARED, "clack", "cracker"],    # a skateboard slams
	"poble": [0.50, Mood.M.BARKY, "hiss", "hiss"],          # a village cat
	"diagonal": [0.45, Mood.M.SCARED, "honk", "roar"],      # a bus's horn
	"blai": [0.40, Mood.M.BARKY, "coo", "squawk"],          # pigeons after the crumbs
	"santpau": [0.45, Mood.M.ZOOMIES, "wheee", "whistle"],  # the hospital lawns
	"sitges": [0.45, Mood.M.BARKY, "squawk", "squawk"],     # gulls on the seafront
	"ronda": [0.55, Mood.M.TIRED, "phew", ""],              # the cliff path's steps
	"encants": [0.45, Mood.M.SCARED, "crash", "cracker"],   # a crate of plates goes down
	"tarragona": [0.50, Mood.M.TIRED, "phew", ""],          # up the Roman walls
	"vic": [0.45, Mood.M.BARKY, "woof", "bark"],            # a farm dog behind a gate
	"poblenou": [0.45, Mood.M.ZOOMIES, "wheee", "whistle"], # the long rambla
	"xemeneies": [0.40, Mood.M.SCARED, "clack", "cracker"], # a skater lands hard
	"llucia": [0.50, Mood.M.SCARED, "thwack", "cracker"],   # the Caga Tió gets beaten
	"santacoloma": [0.55, Mood.M.TIRED, "phew", ""],        # the steep market street
}
# a moment never comes before this far into a walk, nor while a mood is on
const EARLIEST_S := 20.0
const STRENGTH := 0.6
# where a sound comes from: off to one side, a little ahead of her
const SOURCE_OFF := Vector2(190.0, -150.0)


static func has_moment(lvl: String) -> bool:
	return MOMENTS.has(lvl)


# The y down the walk where this walk's moment comes, or -INF for none.
static func at_y(m: Node2D) -> float:
	if not MOMENTS.has(String(m.lvl)):
		return -INF
	var f: float = float(MOMENTS[m.lvl][0])
	return float(m.START_Y) + (float(m.GATE_Y) - float(m.START_Y)) * f


static func tick(m: Node2D) -> void:
	if bool(m.walk_mood_done) or m.tutorial_mode or not m.started or m.frozen or m.auto_walk:
		return
	if String(m.phase) != "out" or m.under_pressure() or float(m.elapsed) < EARLIEST_S:
		return
	var y := at_y(m)
	if y == -INF or m.dog.global_position.y > y:
		return
	# she is in a mood already: the moment waits for it to pass
	if m.mood.active != Mood.M.HAPPY:
		return
	fire(m)


static func fire(m: Node2D) -> void:
	m.walk_mood_done = true
	var mo: Array = MOMENTS[m.lvl]
	var mood_kind: int = int(mo[1])
	var word := I18n.t("wm_" + String(mo[2]))
	var at: Vector2 = m.dog.global_position
	# a climb or open ground is felt where she is; a sound comes from somewhere
	if mood_kind == Mood.M.SCARED or mood_kind == Mood.M.BARKY:
		var side := -1.0 if at.x > float(m.walk_cx) else 1.0
		at += Vector2(SOURCE_OFF.x * side, SOURCE_OFF.y)
	m.float_text(at, word, Color(1, 0.92, 0.7), PopsLayer.Kind.SFX)
	if String(mo[3]) != "":
		Sfx.play(String(mo[3]))
	m.mood.bump(mood_kind, STRENGTH)
