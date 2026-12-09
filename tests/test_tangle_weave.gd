extends SceneTree

# A tangle pays only when her own path made it (grand review, item 8): she
# crossed the other pair's leash line, between owner and dog, in the last
# WEAVE_S. Walking past beside them, or crossing the line out past either
# end, does not count; a tangle that just happens to her gets no apology.

var failures := 0
var checks := 0


class FakeMain:
	extends Node2D

	func contact_shadow(_c: Object, _at: Vector2, _r: float, _h: float, _a := 0.24) -> void:
		pass

	func cast_shadow(_c: Object, _at: Vector2, _w: float, _h: float, _a := 0.20) -> void:
		pass

	var apologies := 0

	const POP_SAY := 0

	func float_text(_pos: Vector2, text: String, _color: Color, _kind := -1) -> void:
		if text == "Oh, sorry!":
			apologies += 1


class FakeLeash:
	extends Node2D

	var dynamic_obstacles: Array = []
	var free_slip_t := 0.0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		print("FAIL: " + msg)
		failures += 1


# Owner at the origin, their dog 80 px up: the leash line runs along x = 0.
func _make_pair(main: Node2D) -> Node2D:
	var pair := Node2D.new()
	pair.set_script(load("res://entities/otherpair.gd"))
	pair.main = main
	pair.npc_owner = Node2D.new()
	pair.npc_dog = Node2D.new()
	pair.leash = FakeLeash.new()
	pair.add_child(pair.npc_owner)
	pair.add_child(pair.npc_dog)
	pair.add_child(pair.leash)
	main.add_child(pair)
	pair.npc_owner.position = Vector2.ZERO
	pair.npc_dog.position = Vector2(0, -80)
	return pair


func _walk(pair: Node2D, from: Vector2, to: Vector2, steps := 30) -> void:
	for i in range(steps + 1):
		pair.track_weave(from.lerp(to, float(i) / steps), 0.016)


func _initialize() -> void:
	var main := FakeMain.new()
	root.add_child(main)
	var pair := _make_pair(main)

	_walk(pair, Vector2(-120, -40), Vector2(-50, -40))
	_check(pair.weave_t == 0.0, "coming up beside their leash is not a weave")
	_walk(pair, Vector2(-30, 40), Vector2(-30, -140))
	_check(pair.weave_t == 0.0, "walking past alongside their leash is not a weave")
	_walk(pair, Vector2(-120, 80), Vector2(120, 80))
	_check(pair.weave_t == 0.0, "crossing out past the owner's end is not a weave")
	_walk(pair, Vector2(-30, -40), Vector2(30, -40))
	_check(pair.weave_t > 0.0, "going between owner and dog is a weave")
	pair.track_weave(Vector2(200, 200), pair.WEAVE_S + 0.1)
	_check(pair.weave_t == 0.0, "a weave is forgotten after WEAVE_S")

	_check(pair.update_tangle_state(true, 0.016), "a tangle that just happened is still an event (it roots them)")
	_check(main.apologies == 0, "...but nobody apologises for it")
	_check(not pair.claim_weave(), "an unwoven tangle does not pay")
	# her leash touched theirs on the way in; she finishes going through
	_walk(pair, Vector2(-30, -40), Vector2(30, -40))
	_check(pair.claim_weave(), "finishing the weave pays the tangle already on")
	_check(main.apologies == 1, "...with their owner's apology")
	_check(not pair.claim_weave(), "a tangle pays once")
	pair.update_tangle_state(false, 0.6)
	_walk(pair, Vector2(30, -40), Vector2(-30, -40))
	_check(pair.update_tangle_state(true, 0.016), "a woven tangle is an event")
	_check(pair.tangle_paid and main.apologies == 2, "...paid at once, and their owner apologises")

	pair.leash.visible = false
	pair.track_weave(Vector2(200, 200), pair.WEAVE_S + 0.1)
	_walk(pair, Vector2(-30, -40), Vector2(30, -40))
	_check(pair.weave_t == 0.0, "no weave through a leash that is not out")

	main.free()
	print("%d checks, %d failures" % [checks, failures])
	if failures > 0:
		print("test_tangle_weave: %d FAILURES" % failures)
		quit(1)
	else:
		print("test_tangle_weave: OK")
		quit(0)
