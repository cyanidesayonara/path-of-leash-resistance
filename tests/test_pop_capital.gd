extends SceneTree
# A sound or an exclamation over the world starts with a capital, wherever
# it was written and in whatever language (AGENTS.md, "The game's voice"):
# PopsLayer.capital, applied as a pop of that kind is added. A score keeps
# its lower-case word on its chip, and a multiplier stays as it is.

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	var P: GDScript = load("res://world/pops_layer.gd")
	var cases := {
		"treed!": "Treed!", "quack!": "Quack!", "¡al árbol!": "¡Al árbol!", "¿qué?": "¿Qué?",
		"...well": "...Well", "PLOP": "PLOP", "Already": "Already", "x3": "x3", "%d": "%d", "": "",
	}
	for k: String in cases:
		_check(P.capital(k) == cases[k], "capital('%s') is '%s', got '%s'" % [k, cases[k], P.capital(k)])
	var layer: Node2D = P.new()
	root.add_child(layer)
	var sfx: Dictionary = layer.add(Vector2.ZERO, "splat!", Color.WHITE)
	_check(String(sfx.text) == "Splat!", "a sound pop is drawn with its capital (%s)" % sfx.text)
	var score: Dictionary = layer.add(Vector2.ZERO, "marked! +3", Color.WHITE)
	_check(String(score.get("word", "")) == "marked!", "a score keeps its lower-case word (%s)" % score.get("word", ""))
	# a chip that comes up under a bubble moves clear of it, and one beside
	# it stays where it is
	var bubble: Array[Rect2] = [Rect2(-100.0, -40.0, 200.0, 40.0)]
	P._clear_of_speech(score, bubble)
	_check(not bubble[0].intersects(P._rect_of(score)), "a score is not printed over a bubble")
	var far: Dictionary = layer.add(Vector2(600.0, 0.0), "boop +2", Color.WHITE)
	var was: Vector2 = far.pos
	P._clear_of_speech(far, bubble)
	_check(far.pos == was, "a score clear of the bubbles stays put")
	print("test_pop_capital: %d checks, %d failures" % [checks, failures.size()])
	quit(1 if failures.size() > 0 else 0)
