extends SceneTree

# The text budget (grand review, item 8): one shout at a time, a warning
# holding its line against a reward, one passer-by line at a time, small
# scores adding onto one chip, and a cap on what floats over the world that
# drops chatter before sounds and sounds before scores.

const EventFeed := preload("res://hud/event_feed.gd")
const PopsLayer := preload("res://world/pops_layer.gd")

var checks := 0
var failures: Array[String] = []


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)
		print("FAIL: " + what)


func _initialize() -> void:
	call_deferred("_run")


func _texts(arr: Array) -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in arr:
		out.append(String(d.text))
	return out


func _run() -> void:
	var feed: Control = EventFeed.new()
	root.add_child(feed)
	feed.say("PIGEONS!", EventFeed.Tone.PLAIN)
	feed.say("VAULT!", EventFeed.Tone.GOOD)
	_check(feed.lines.size() == 1, "one shout on screen at a time")
	_check(String(feed.lines[0].text) == "PIGEONS!", "a reward does not cover a fresh warning")
	_check(String(feed.queued.get("text", "")) == "VAULT!", "the reward waits its turn")
	feed._process(EventFeed.HOLD_S + 0.01)
	_check(feed.lines.size() == 1 and String(feed.lines[0].text) == "VAULT!", "the reward shows once the warning lets go")
	_check(feed.queued.is_empty(), "nothing left waiting")
	feed.say("WATCH OUT!", EventFeed.Tone.LOUD)
	_check(String(feed.lines[0].text) == "WATCH OUT!", "a warning replaces a reward at once")
	feed.say("PHONE SMASHED!", EventFeed.Tone.BAD)
	_check(String(feed.lines[0].text) == "PHONE SMASHED!", "a loss replaces a warning at once")
	feed.clear()
	_check(feed.lines.is_empty() and feed.queued.is_empty(), "clear empties the line and the wait")

	var pops: Node2D = PopsLayer.new()
	root.add_child(pops)
	var at := Vector2(100, 100)
	pops.add(at, "Lovely day!", Color.WHITE, PopsLayer.Kind.SAY)
	pops.add(at + Vector2(300, 0), "Is that free?", Color.WHITE, PopsLayer.Kind.SAY)
	var says := 0
	for p: Dictionary in pops.pops:
		if int(p.kind) == PopsLayer.Kind.SAY:
			says += 1
	_check(says == 1, "one passer-by line at a time (%d)" % says)
	pops.pops.clear()

	pops.add(at, "good sniff +2", Color.WHITE)
	pops.add(at + Vector2(20, 0), "marked! +3", Color.WHITE)
	_check(pops.pops.size() == 1, "a score next to a young chip merges into it")
	_check(String(pops.pops[0].word) == "marked!" and String(pops.pops[0].amount) == "+5",
		"the chip reads the newest word and the sum (%s %s)" % [pops.pops[0].word, pops.pops[0].amount])
	pops.pops[0].t = PopsLayer.MERGE_S + 0.01
	pops.add(at, "snack +1", Color.WHITE)
	_check(pops.pops.size() == 2, "an older chip is left alone")
	pops.add(at + Vector2(600, 0), "dodged! +2", Color.WHITE)
	_check(pops.pops.size() == 3, "a score far away gets its own chip")
	pops.pops.clear()

	pops.add(at, "Hello!", Color.WHITE, PopsLayer.Kind.SAY)
	pops.add(at + Vector2(0, 400), "Woof!", Color.WHITE, PopsLayer.Kind.SFX)
	pops.add(at + Vector2(400, 0), "good sniff +2", Color.WHITE)
	pops.add(at + Vector2(800, 0), "marked! +3", Color.WHITE)
	pops.add(at + Vector2(1200, 0), "dodged! +2", Color.WHITE)
	_check(pops.pops.size() == PopsLayer.MAX_POPS, "no more than %d pops at once" % PopsLayer.MAX_POPS)
	_check(not _texts(pops.pops).has("Hello!"), "chatter goes first")
	_check(_texts(pops.pops).has("Woof!"), "a sound outlasts chatter")
	pops.add(at + Vector2(1600, 0), "snack +1", Color.WHITE)
	_check(not _texts(pops.pops).has("Woof!"), "then a sound goes before a score")

	print("\n%d checks, %d failures" % [checks, failures.size()])
	if failures.is_empty():
		print("test_text_budget: OK")
		quit(0)
	else:
		quit(1)
