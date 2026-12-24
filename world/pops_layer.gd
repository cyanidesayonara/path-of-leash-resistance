extends Node2D

# Everything the world says out loud, at the thing that said it, in three
# looks that cannot be mistaken for each other or for the HUD:
#
#   SAY    a speech bubble: somebody in the world talking ("Excuse me, go
#          ahead.", "My wallet?!"), in world/speech_bubble.gd's look. A
#          passing line holds still and is read, then goes; a speaker that
#          keeps talking (your human, a dare-giver) registers with
#          add_speaker and its bubble stays as long as it has a line.
#   SFX    a sound: "plop", "THUMP", "SNORT!", "quack!". Heavy comic
#          lettering, tilted, outlined, punching in and gone quickly.
#   SCORE  something earned or lost right there: "snack +1", "marked! +3".
#          A small word and a gold chip with a bone on it (red when it is a
#          loss), rising as it fades.
#
# These used to be one Label each in one style, so a stranger's apology, a
# splash and a +3 all looked alike and piled on each other. They are drawn
# here in one pass, newest on top, and a new pop that would land on a live
# one moves up clear of it. Bubbles are laid out together every frame: one
# that would cover another moves up, its tail stretching back to the
# speaker, and none leaves the screen sideways. The layer sits above every
# world layer (canopies are z 13), so nothing in the world hides a line.

const Kit := preload("res://hud/ui_kit.gd")
const Icons := preload("res://hud/ui_icons.gd")
const Bubble := preload("res://world/speech_bubble.gd")

enum Kind { SAY, SFX, SCORE }

const LIFE := {Kind.SAY: 2.0, Kind.SFX: 0.85, Kind.SCORE: 1.1}
const RISE := {Kind.SAY: 0.0, Kind.SFX: 14.0, Kind.SCORE: 34.0}
const SFX_PX := 22
const SCORE_PX := 15
# pops closer than this to a live one stack above it
const STACK_GAP := 26.0
# How much text floats over the world at once. Past it the lowest kind goes
# first, oldest first: a passer-by's line, then a sound, then a score.
const MAX_POPS := 4
const EVICT := [Kind.SAY, Kind.SFX, Kind.SCORE]
# A passer-by line while another is still fresh is dropped: one at a time.
const SAY_FRESH := 1.5
# A score this close to a young score chip adds onto it rather than stacking.
const MERGE_PX := 160.0
const MERGE_S := 0.6

var pops: Array[Dictionary] = []
# every pop this walk, for tools that measure how busy a walk is
var added_total := 0
var added_texts := {}
# speakers that hold a bubble while they have something to say:
# {"node": Node, "fn": Callable}. fn returns {} for nothing, or "tip" (the
# speaker's head, in this layer's space), "text", and optionally "split" (a
# suffix that takes the second line) and "paper" (the bubble's colour).
var speakers: Array[Dictionary] = []
# per speaker: the line it is showing and for how long
var _held := {}
var _t := 0.0


func _ready() -> void:
	z_index = 100


# A score is anything ending in "+N" or "-N"; the caller says when it is
# speech; everything else is a sound.
static func classify(text: String) -> int:
	var parts := text.strip_edges().rsplit(" ", true, 1)
	var tail: String = parts[parts.size() - 1]
	if tail.length() > 1 and (tail.begins_with("+") or tail.begins_with("-")) and tail.substr(1).is_valid_int():
		return Kind.SCORE
	return Kind.SFX


# A sound or an exclamation over the world starts with a capital, wherever it
# was written ("treed!" reads "Treed!"), past an opening ¡ or ¿. A score keeps
# its lower-case word on its chip ("marked! +3").
static func capital(text: String) -> String:
	for i in range(text.length()):
		var ch := text[i]
		if ch == "¡" or ch == "¿" or ch == "." or ch == " " or ch == "\"":
			continue
		# a multiplier ("x3") or a number stays as it is
		if ch.to_upper() == ch or (i + 1 < text.length() and text[i + 1].is_valid_int()):
			return text
		return text.substr(0, i) + ch.to_upper() + text.substr(i + 1)
	return text


func add_speaker(node: Node, fn: Callable) -> void:
	speakers.append({"node": node, "fn": fn})


func add(pos: Vector2, text: String, col: Color, kind := -1) -> Dictionary:
	added_total += 1
	added_texts[text] = int(added_texts.get(text, 0)) + 1
	if kind < 0:
		kind = classify(text)
	# the layer may be turned with the camera (to stay upright on screen):
	# its own frame, not the world's
	pos = to_local(pos)
	if kind == Kind.SFX:
		text = capital(text)
	var p := {"pos": pos, "text": text, "col": col, "kind": kind, "t": 0.0,
		"tilt": (fmod(absf(sin(float(pops.size()) * 7.31 + pos.x * 0.13)) * 10.0, 1.0) - 0.5) * 0.24}
	if kind == Kind.SAY:
		for q: Dictionary in pops:
			if int(q.kind) == Kind.SAY and float(q.t) < SAY_FRESH:
				return q
	if kind == Kind.SCORE:
		var parts := text.strip_edges().rsplit(" ", true, 1)
		p["word"] = parts[0] if parts.size() > 1 else ""
		p["amount"] = parts[parts.size() - 1]
		var merged := _merge_score(p)
		if not merged.is_empty():
			queue_redraw()
			return merged
	# stack clear of whatever is already there (speech is laid out as it is
	# drawn, in _draw)
	for _pass in range(4 if kind != Kind.SAY else 0):
		var moved := false
		for q: Dictionary in pops:
			if int(q.kind) == Kind.SAY:
				continue
			var qp: Vector2 = q.pos
			if absf(qp.x - float(p.pos.x)) < 90.0 and absf(qp.y - float(p.pos.y)) < STACK_GAP:
				p.pos = Vector2(float(p.pos.x), qp.y - STACK_GAP)
				moved = true
		if not moved:
			break
	pops.append(p)
	while pops.size() > MAX_POPS:
		pops.remove_at(_evict_index())
	queue_redraw()
	return p


# A line goes with whoever said it. `by` is a Node2D, or a thing with a `pos`;
# `at` is where the line's tail points now, in the world.
func follow(p: Dictionary, by: Object, at: Vector2) -> void:
	p["by"] = by
	p["off"] = at - _place(by)


static func _place(by: Object) -> Vector2:
	return (by as Node2D).global_position if by is Node2D else by.get("pos")


# A young score chip near this one takes it: the newest word, the amounts
# added ("good sniff +2" then "marked! +3" reads "marked! +5").
func _merge_score(p: Dictionary) -> Dictionary:
	var amt := String(p.amount)
	if not amt.begins_with("+"):
		return {}
	for i in range(pops.size() - 1, -1, -1):
		var q: Dictionary = pops[i]
		if int(q.kind) != Kind.SCORE or float(q.t) >= MERGE_S:
			continue
		var qa := String(q.amount)
		if not qa.begins_with("+") or (q.pos as Vector2).distance_to(p.pos) > MERGE_PX:
			continue
		q["amount"] = "+%d" % (int(qa.substr(1)) + int(amt.substr(1)))
		q["word"] = p.word
		q["col"] = p.col
		q["text"] = "%s %s" % [String(p.word), String(q.amount)]
		q["t"] = 0.0
		return q
	return {}


# The oldest pop of the lowest kind on screen.
func _evict_index() -> int:
	for k: int in EVICT:
		for i in range(pops.size()):
			if int(pops[i].kind) == k:
				return i
	return 0


const REDRAW_STEP := 1.0 / 30.0
var _redraw_t := REDRAW_STEP


func _process(delta: float) -> void:
	var dirty := false
	var i_s := speakers.size() - 1
	while i_s >= 0:
		var sp: Dictionary = speakers[i_s]
		var n: Node = sp.node
		if not is_instance_valid(n) or not n.is_inside_tree():
			if _held.erase(sp.get("id", 0)):
				dirty = true
			speakers.remove_at(i_s)
			i_s -= 1
			continue
		var id := n.get_instance_id()
		sp["id"] = id
		var d: Dictionary = (sp.fn as Callable).call()
		if d.is_empty() or String(d.get("text", "")) == "":
			if _held.erase(id):
				dirty = true
		else:
			var h: Dictionary = _held.get(id, {})
			if String(h.get("text", "")) != String(d.text):
				h = {"text": String(d.text), "t": 0.0}
				dirty = true
			h["t"] = float(h.get("t", 0.0)) + delta
			h["d"] = d
			_held[id] = h
		i_s -= 1
	var i := pops.size() - 1
	while i >= 0:
		var p: Dictionary = pops[i]
		p.t = float(p.t) + delta
		if p.has("by"):
			# whoever said it has gone, and the line with them
			if not is_instance_valid(p.by):
				p.t = LIFE[int(p.kind)]
			else:
				var now := to_local(_place(p.by) + (p.off as Vector2))
				dirty = dirty or not now.is_equal_approx(p.pos)
				p.pos = now
		if float(p.t) >= float(LIFE[int(p.kind)]):
			pops.remove_at(i)
			dirty = true
		i -= 1
	var active := not pops.is_empty() or not _held.is_empty()
	if dirty or (active and AnimClock.frame_clock):
		_redraw_t = 0.0
		queue_redraw()
		return
	if active:
		_redraw_t += delta
		if _redraw_t >= REDRAW_STEP:
			_redraw_t = 0.0
			queue_redraw()
	else:
		_redraw_t = REDRAW_STEP


func _draw() -> void:
	var said := _draw_speech()
	for p: Dictionary in pops:
		if int(p.kind) != Kind.SAY:
			_clear_of_speech(p, said)
		var life: float = LIFE[int(p.kind)]
		var t: float = p.t
		var fade: float = clampf((life - t) / (life * 0.35), 0.0, 1.0)
		var at: Vector2 = (p.pos as Vector2) - Vector2(0, float(RISE[int(p.kind)]) * t / life)
		match int(p.kind):
			Kind.SAY:
				pass
			Kind.SFX:
				_sfx(at, String(p.text), p.col, fade, t, float(p.tilt))
			Kind.SCORE:
				_score(at, String(p.word), String(p.amount), p.col, fade, t)


# Every bubble on screen, laid out together: speakers holding a line first
# (they were there first), then passing lines oldest first. Each sits over
# its speaker, inside the screen's sides; one that would cover a bubble
# already placed moves up above it.
func _draw_speech() -> Array[Rect2]:
	var placed: Array[Rect2] = []
	var vis := get_global_transform_with_canvas().affine_inverse() * get_viewport_rect()
	var items := _heard(vis)
	if items.is_empty():
		return placed
	var cards := _hud_cards()
	var banner := _banner_rect()
	var overlays := _overlays()
	if banner.size.x > 0.0:
		overlays.append(banner)
	overlays.append_array(cards)
	for it: Dictionary in items:
		var ls: Array[String] = Bubble.lines(String(it.text), String(it.split))
		var sz := Bubble.size_of(ls)
		var tip: Vector2 = it.tip
		var box := Rect2(tip.x - sz.x * 0.5, tip.y - Bubble.TAIL_H - sz.y, sz.x, sz.y)
		box.position.x = clampf(box.position.x, vis.position.x + 6.0, maxf(vis.position.x + 6.0, vis.end.x - 6.0 - sz.x))
		# clear of the HUD's cards: a bubble under the goal list was read
		# through its glass as text running off the end of the bubble
		for card: Rect2 in cards:
			if not card.grow(4.0).intersects(box):
				continue
			if card.get_center().x > vis.get_center().x:
				box.position.x = maxf(vis.position.x + 6.0, card.position.x - CARD_GAP - sz.x)
			else:
				box.position.x = minf(vis.end.x - 6.0 - sz.x, card.end.x + CARD_GAP)
		# and clear of the banner across the top: down under it, while that
		# still leaves the bubble above whoever is speaking
		if banner.size.x > 0.0 and banner.grow(4.0).intersects(box):
			var under := banner.end.y + CARD_GAP
			if under + sz.y <= tip.y - Bubble.TAIL_H * 0.5:
				box.position.y = under
		if overlays.any(func(o: Rect2) -> bool: return o.grow(4.0).intersects(box)):
			box = _clear_of_overlays(box, tip, overlays, vis)
		for _pass in range(6):
			var moved := false
			for q: Rect2 in placed:
				if q.grow(3.0).intersects(box):
					box.position.y = q.position.y - 4.0 - sz.y
					moved = true
			if not moved:
				break
		placed.append(box)
		it["box"] = box
		it["ls"] = ls
	# drawn last-placed first: a bubble lifted clear of another has a long
	# tail down past it, and the lower bubble covers that tail
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]
		Bubble.draw(self, it.box, it.tip, it.ls, float(it.t), float(it.a), it.paper)
	return placed


# What is being said within earshot of the screen (`vis`), held lines first.
func _heard(vis: Rect2) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for h: Dictionary in _held.values():
		var d: Dictionary = h.d
		items.append({"tip": d.tip, "text": h.text, "split": String(d.get("split", "")),
			"paper": d.get("paper", Bubble.PAPER), "t": float(h.t), "a": 1.0})
	for p: Dictionary in pops:
		if int(p.kind) != Kind.SAY:
			continue
		var life: float = LIFE[Kind.SAY]
		items.append({"tip": p.pos, "text": String(p.text), "split": "", "paper": Bubble.PAPER, "by": p.has("by"),
			"t": float(p.t), "a": clampf((life - float(p.t)) / (life * 0.35), 0.0, 1.0)})
	# somebody nowhere near (a dare-giver out in the street, while she is in a
	# gallery) is not heard at all: held at the screen's side, their line hung
	# on the gallery's wall. And a passing line whose speaker has left the
	# screen goes with them, not to its edge.
	var earshot := vis.grow(EARSHOT)
	return items.filter(func(it: Dictionary) -> bool:
		return vis.has_point(it.tip) if it.get("by", false) else earshot.has_point(it.tip))


# A chip or a sound that would print over a bubble goes up above it, and stays
# there (its place moves, so it does not fall back as the bubble goes).
static func _clear_of_speech(p: Dictionary, said: Array[Rect2]) -> void:
	for _pass in range(4):
		var r := _rect_of(p)
		var moved := false
		for q: Rect2 in said:
			if q.intersects(r):
				p.pos = Vector2(p.pos.x, p.pos.y - (r.end.y - q.position.y) - 4.0)
				moved = true
				break
		if not moved:
			return


# where a chip or a sound is drawn now
static func _rect_of(p: Dictionary) -> Rect2:
	var k := int(p.kind)
	var at: Vector2 = (p.pos as Vector2) - Vector2(0.0, float(RISE[k]) * float(p.t) / float(LIFE[k]))
	if k == Kind.SFX:
		var w := Kit.text_w(Kit.display(), String(p.text), SFX_PX)
		return Rect2(at.x - w * 0.5, at.y - SFX_PX, w, SFX_PX + 6.0)
	var word := String(p.word)
	var total := Kit.text_w(Kit.display(), String(p.amount), SCORE_PX) + 30.0 \
		+ (Kit.text_w(Kit.body(), word, SCORE_PX) + 6.0 if word != "" else 0.0)
	return Rect2(at.x - total * 0.5, at.y - 16.0, total, 22.0)


# The vitals card and the goal list, where they are on screen, in this
# layer's (world) coordinates. Both live on the HUD layer, which draws over
# the world unscaled by the camera.
# A bubble stands this far off a HUD card or the banner, never touching it.
const CARD_GAP := 12.0
const EARSHOT := 500.0         # a speaker this far past the screen is not heard


func _banner_rect() -> Rect2:
	var m := get_parent()
	if m == null:
		return Rect2()
	var feed = m.get("feed")
	if feed == null or not feed.has_method("banner_rect"):
		return Rect2()
	var r: Rect2 = feed.banner_rect()
	if r.size.x <= 0.0:
		return r
	return get_global_transform_with_canvas().affine_inverse() * r


# What comes and goes over the middle of the screen: a lesson's card, a dare's,
# and the word she is spelling (hud/word_strip.gd).
func _overlays() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var m := get_parent()
	if m == null:
		return out
	var to_world := get_global_transform_with_canvas().affine_inverse()
	var feed = m.get("feed")
	if feed != null and feed.get("card_rects") is Array and (feed as Control).is_visible_in_tree():
		for r: Rect2 in feed.card_rects:
			out.append(to_world * r)
	if feed != null and feed.has_method("shout_rects"):
		for r: Rect2 in feed.shout_rects():
			out.append(to_world * r)
	var strip = m.get("word_strip")
	if strip != null and strip.has_method("strip_rect"):
		var r: Rect2 = strip.strip_rect()
		if r.size.x > 0.0:
			out.append(to_world * r)
	return out


# A bubble that would lie under one of `all`: to the free place nearest whoever
# is speaking, below, beside or above any of them. Where nothing is free within
# STRAY it stays put: a line with a tail across the screen is nobody's.
const STRAY := 300.0
# At their shoulder: this far from the middle of whoever speaks, and no lower
# than this past the top of their head.
const SHOULDER := 24.0
const SHOULDER_DROP := 30.0


static func _clear_of_overlays(box: Rect2, tip: Vector2, all: Array[Rect2], vis: Rect2) -> Rect2:
	var sz := box.size
	var best := box
	var best_d := STRAY
	var over := Vector2(tip.x - sz.x * 0.5, tip.y - Bubble.TAIL_H - sz.y)
	var xs: Array[float] = [over.x, box.position.x]
	var ys: Array[float] = [over.y, box.position.y]
	for o: Rect2 in all:
		xs.append_array([o.position.x - CARD_GAP - sz.x, o.end.x + CARD_GAP])
		ys.append_array([o.position.y - CARD_GAP - sz.y, o.end.y + CARD_GAP])
	xs.append_array([tip.x + SHOULDER, tip.x - SHOULDER - sz.x])
	for y: float in ys:
		if y > tip.y + SHOULDER_DROP - sz.y * 0.5:
			continue
		for x: float in xs:
			# lower than over their head, only beside them
			if y > over.y + Bubble.TAIL_H * 0.5 and x < tip.x + SHOULDER and x + sz.x > tip.x - SHOULDER:
				continue
			var r := Rect2(Vector2(x, y), sz)
			var d := Vector2(r.get_center().x, r.end.y).distance_to(tip)
			if d < best_d and vis.encloses(r) and not all.any(func(q: Rect2) -> bool: return q.grow(4.0).intersects(r)):
				best = r
				best_d = d
	return best


func _hud_cards() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var m := get_parent()
	if m == null:
		return out
	var to_world := get_global_transform_with_canvas().affine_inverse()
	for key: String in ["panel", "goals_card"]:
		var c = m.get(key)
		if c is Control and (c as Control).is_visible_in_tree():
			var cc := c as Control
			var r := Rect2(cc.get_global_rect().position, cc.size)
			if key == "panel" and cc.has_method("card_h"):
				r.size = Vector2(cc.CARD_W, cc.card_h())
			out.append(to_world * r)
	return out


func _sfx(at: Vector2, text: String, col: Color, a: float, t: float, tilt: float) -> void:
	var f := Kit.display()
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var shake_on := true if _gm == null else bool(_gm.screen_shake)
	var punch := lerpf(1.45, 1.0, clampf(t / 0.12, 0.0, 1.0)) if shake_on else 1.0
	var w := Kit.text_w(f, text, SFX_PX)
	draw_set_transform(at, tilt, Vector2(punch, punch))
	var pos := Vector2(-w * 0.5, 0.0)
	f.draw_string_outline(get_canvas_item(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SFX_PX, 7,
		Color(0.06, 0.05, 0.08, 0.85 * a))
	f.draw_string(get_canvas_item(), pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, SFX_PX,
		Color(col.r, col.g, col.b, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _score(at: Vector2, word: String, amount: String, col: Color, a: float, t: float) -> void:
	var f := Kit.body()
	var fd := Kit.display()
	var loss := amount.begins_with("-")
	var chip_col := Color(0.86, 0.34, 0.28, a) if loss else Color(0.96, 0.76, 0.30, a)
	var aw := Kit.text_w(fd, amount, SCORE_PX)
	var ww := Kit.text_w(f, word, SCORE_PX) if word != "" else 0.0
	var chip_w := aw + 30.0
	var total := chip_w + (ww + 6.0 if word != "" else 0.0)
	var x := at.x - total * 0.5
	if word != "":
		f.draw_string_outline(get_canvas_item(), Vector2(x, at.y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, SCORE_PX, 5,
			Color(0.05, 0.04, 0.06, 0.8 * a))
		f.draw_string(get_canvas_item(), Vector2(x, at.y), word, HORIZONTAL_ALIGNMENT_LEFT, -1, SCORE_PX,
			Color(col.r, col.g, col.b, a))
		x += ww + 6.0
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var shake_on := true if _gm == null else bool(_gm.screen_shake)
	var punch := lerpf(1.3, 1.0, clampf(t / 0.12, 0.0, 1.0)) if shake_on else 1.0
	var r := Rect2(x, at.y - 15.0, chip_w, 20.0)
	draw_set_transform(r.get_center(), 0.0, Vector2(punch, punch))
	var rr := Rect2(-r.size * 0.5, r.size)
	draw_rect(Rect2(rr.position + Vector2(1.5, 1.5), rr.size), Color(0, 0, 0, 0.25 * a))
	draw_rect(rr, chip_col)
	Icons.draw_bone(self, Vector2(rr.position.x + 11.0, 0.0), 7.0, Color(0.20, 0.14, 0.08, a))
	draw_string(fd, Vector2(rr.position.x + 21.0, 5.5), amount, HORIZONTAL_ALIGNMENT_LEFT, -1, SCORE_PX,
		Color(0.16, 0.10, 0.06, a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
