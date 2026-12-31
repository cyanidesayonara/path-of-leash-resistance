extends Node

# The combo / multiplier meter (Tony Hawk style). A chain starts with
# anything that scores, inside WINDOW of the last. A TRICK - a grind, a pole
# swing, a fling, a save, a dodge, an air catch (TRICKS, plus every dodge and
# every grindable's name) - always adds a link. Dog business (a sniff, a
# mark, a hello) adds one too, but each kind only once a chain and only up to
# BUSINESS_CAP: a sniff then a mark is x2 on any walk, a bark spammed is
# nothing, and the tricks are what push it high. When the window lapses a
# chain of x2 or more BANKS a style score of points x links, plus a bones
# bonus that scales with the multiplier. A bail drops it all.

const WINDOW := 4.0
# the tricks: everything else that scores is business
const TRICKS := ["POLE SWING", "FLING", "SUPER WHIRL", "SLINGSHOT", "SAVE", "BRACED", "BALANCE", "CLOSE", "AIR CATCH",
	"AGILITY", "CLOSE SHAVE", "WALKWAY", "BENCH LEAP",
	"LEDGE RUN", "LEDGE GRIND", "HEDGE RUN", "BENCH GRIND", "WALL WALK", "HANDRAIL",
	"BARRIER RUN", "SCAFFOLD RUN", "BALUSTRADE RUN", "PARAPET RUN",
	"FIGURE EIGHT", "THREAD THE NEEDLE"]
const MAX_LABELS := 4  # trick names kept in the display string
const BONUS_CAP := 40
# business alone takes a chain this far; past it only tricks add links
const BUSINESS_CAP := 3

var main: Node2D
var links := 0
# the tricks in this chain (the tutorial's chain lesson counts these)
var tricks := 0
# the kinds of business that have already linked this chain
var kinds: Array[String] = []
var points := 0
var timer := 0.0
var names: Array[String] = []
# run totals, read by the results screen
var best_mult := 0
var run_style := 0


func setup(m: Node2D) -> void:
	main = m


# A dodge is a trick too: the walks' own skill moments (a balcony's drips,
# a suitcase, the superilla's bikes, a wave), so a chain grows on every walk,
# not only the dozen with a ledge (docs/trick-review.md). Any label that is
# DODGE, ends in DODGE or ends in DODGED.
static func is_trick(label: String) -> bool:
	return label in TRICKS or label == "DODGE" or label.ends_with(" DODGE") or label.ends_with(" DODGED")


func add(label: String, pts: int) -> void:
	var trick := is_trick(label)
	# the main game hears about everything (the phone call counts it all) and
	# tricks feed the zoomies and the dare; golden zoomies double a trick
	if main != null and main.has_method("on_scored"):
		pts = int(main.on_scored(label, pts, trick))
	if timer <= 0.0:
		_reset()
	if trick:
		links += 1
		tricks += 1
	elif links < BUSINESS_CAP and not kinds.has(label):
		kinds.append(label)
		links += 1
	points += pts
	if names.is_empty() or names[names.size() - 1] != label:
		names.append(label)
	timer = WINDOW


func bail() -> void:
	# a mishap (the dog gets hit) drops the chain with nothing banked
	_reset()


func tick(delta: float) -> void:
	if timer <= 0.0:
		return
	timer -= delta
	if timer <= 0.0:
		_bank()


func active() -> bool:
	return timer > 0.0 and links > 0


func mult() -> int:
	return links


func fraction() -> float:
	return clampf(timer / WINDOW, 0.0, 1.0)


func label_text() -> String:
	var shown := names
	var prefix := ""
	if names.size() > MAX_LABELS:
		shown = names.slice(names.size() - MAX_LABELS)
		prefix = "... "
	var said: Array[String] = []
	for n: String in shown:
		said.append(I18n.of_english(n))
	return prefix + " + ".join(said)


static func bonus_for(m: int) -> int:
	# only multi-trick chains pay; scales with the multiplier, capped
	return 0 if m < 2 else mini(m * (m - 1), BONUS_CAP)


func _bank() -> void:
	var m := links
	if m >= 2:
		var score := points * m
		run_style += score
		best_mult = maxi(best_mult, m)
		if main != null:
			main.on_combo_banked(score, m, bonus_for(m))
	_reset()


func _reset() -> void:
	links = 0
	tricks = 0
	kinds.clear()
	points = 0
	timer = 0.0
	names.clear()
