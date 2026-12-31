extends Control

# ONE PLACE WHERE THE GAME TELLS YOU THINGS.
#
# Before this, a single moment could announce itself three times in three
# different parts of the screen. Taking a call put a speech bubble over the
# owner, a floating line over the dog, and a status line under the vitals card
# in the top-left corner - all saying the same thing, none of them obviously
# the one to read. Meanwhile every other announcement in the game was a world
# float fired at the dog's own position, so two events landing together drew
# straight on top of each other and neither could be read.
#
# The split that fixes it is between two kinds of feedback that were being
# treated as one:
#
#   POINT-OF-IMPACT NUMBERS stay in the world, at the thing they refer to.
#   "boop! +4" belongs on the cat; "snack +1" belongs on the kebab. Its
#   position IS its meaning, and it never collides with anything for long
#   because it is tied to a specific object. Those keep using float_text.
#
#   ANNOUNCEMENTS come here. Anything about the state of the walk - a mood
#   arriving, the owner stopping dead, a trick landing, a chase starting - is
#   about the dog rather than about a place, so it has no business being drawn
#   at a world position at all. Queued, one at a time, always in the same spot.
#
# Two slots, and never more:
#
#   THE BANNER is the one-line answer to "what is going on right now" - the
#   thing that is true until it stops being true. A slack countdown, a chase,
#   what this leg of the walk wants from you. It replaces the old status line.
#
#   THE FEED is one transient line under it: one shout at a time. A newer
#   shout replaces it, except that a warning or a loss holds its place for
#   HOLD_S against a reward, which waits its turn (one waits; a later one
#   takes its place), so a hazard's telegraph is never covered by praise.
#
# Placed centre-screen and a little low, because the camera keeps the dog near
# the middle: close to where the eyes already are, and always the same place,
# so it can be found by glancing rather than by hunting.

# HOW IT LOOKS: Crash and Tony Hawk, which is what this game is aiming at
# everywhere else. Those games shout at you in big blocky capitals with a
# heavy dark outline, and they get away with it over any background precisely
# because of the outline - no panel, no box, no translucent strip, just letters
# thick enough to read at a glance while you are busy doing something else.
#
# So: all caps, big, outlined rather than backed, and each line lands with a
# short scale punch so it registers in peripheral vision. The first version of
# this used 19px text on a faint dark strip and read like a subtitle, which is
# the opposite of the tone.

# WHERE EACH KIND OF MESSAGE GOES (2026-09-30). Every message used to be the
# same outlined capitals in the middle of the screen, so a goal, a mood, the
# owner stopping and a trick all read alike and stacked up in one place. Now
# each kind has a place and a look of its own:
#
#   the BANNER    what is true right now, as a pill at the top centre, and
#                 the owner's news (flash) takes it over for a moment
#   TOASTS        a goal lands by the goal list, top right; a mood arrives by
#                 the vitals, top left, in the mood's own colour
#   CARDS         a tutorial lesson and a bystander's dare are cards under
#                 the banner (their Labels on main hold the text)
#   SHOUTS        only what she just DID, or something that needs her now:
#                 big heavy capitals just under the dog, as before
#
# and the world's own voices (speech, sounds, scores) are drawn where they
# happen, by world/pops_layer.gd.

enum Tone { PLAIN, GOOD, BAD, LOUD }

const Kit := preload("res://hud/ui_kit.gd")
# what counts for the kid's dare, for a player who has not met the word yet
# the dare card's width: it sits between the vitals and the goals card
const DARE_W := 400.0
# how to take a dare on offer: it waits for her bark. The offer is its title
# and one row: the bark button itself, glowing, "to take the dare", and what
# it pays. The giver's bubble pitches it; the live card says what counts.
# the space above the offer's button row: its glowing halo reaches about 10 px
# out from the key, which met the line above it ("Win 38 bones.")
const TAKE_GAP := 12.0
# how long the card shows the button pressed and DARE ON! once she barks
const TOOK_S := 0.9
const TAKE_PX := 16
const TAKE_CAP := 26.0
const Icons := preload("res://hud/ui_icons.gd")

const BANNER_Y := 42.0
const BANNER_PX := 17
const BANNER_PX_MIN := 12
const FLASH_S := 2.6
const TOAST_IN_S := 0.18
const TOAST_S := 3.0
const TOAST_W := 300.0
const TOAST_H := 50.0
const TOAST_H_CAUSE := 68.0
const TOAST_GAP := 8.0
const MAX_TOASTS := 2

const SHOW_S := 2.4          # how long a transient line lives
const FADE_S := 0.55         # ...and how much of that it spends fading
const MAX_LINES := 1         # more than this is a wall of text, not a signal
const HOLD_S := 1.0          # a warning keeps the line this long against a reward
# the shout and the standing instruction, which should not be the same weight:
# a banner is on screen for twenty seconds and must not dominate the picture
const SIZE_SAY := 34
const SIZE_BANNER := 23
const OUTLINE_SAY := 10
const OUTLINE_BANNER := 7
# the punch: a line arrives slightly oversized and settles, over this long
const PUNCH_S := 0.13
const PUNCH := 1.28
# how far a feed line drifts up over its life, in px per second
const RISE := 7.0
# Every line owns a slot tall enough for everything it will ever do - its
# capitals and outline at the biggest punch, and at the top of its rise - so
# a rising or punching line can never climb into the one above (#59: the feed
# used to sit 31px under the banner and rose into it). The text is always
# capitals, so a line's ink reaches CAP_H * size above the baseline and
# DESC_H * size below it (commas, Q, J), plus half its outline either way.
const CAP_H := 0.73
const DESC_H := 0.10
const SLOT_MARGIN := 4.0

const TONE_COL := {
	Tone.PLAIN: Kit.INK,
	Tone.GOOD: Kit.LEAF_SOFT,
	Tone.BAD: Kit.BAD_SOFT,
	Tone.LOUD: Kit.SAFFRON_SOFT,
}

var main: Node2D
var banner := ""
var banner_col := Kit.CREAM
# a chore (head home, find grass) says itself, steps back, and comes back now
# and then: it stood over the top of the picture for a minute and more. A line
# with a clock or a danger in it is never a chore, and stays.
const CHORE_FIRST := 7.0
const CHORE_AGAIN := 4.0
const CHORE_REST := 14.0
var banner_chore := false
var banner_t := 0.0
# newest last; each is {"text": String, "tone": int, "t": float}
var lines: Array[Dictionary] = []
# a reward that arrived while a warning held the line; shown when it lets go
var queued := {}
# every shout this walk, for tools that measure how busy a walk is
var said_total := 0
var said_texts := {}
# the owner's news, holding the banner for a moment
var flash_text := ""
var flash_t := 0.0
# {"side": "goal"|"mood", "title", "text", "col", "t"}
var toasts: Array[Dictionary] = []
# the dare's offer was waiting for her bark last frame; she took it TOOK_S ago
var _dare_waiting := false
var _took_t := 0.0


func setup(m: Node2D) -> void:
	main = m


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func say(text: String, tone: int = Tone.PLAIN) -> void:
	if text == "":
		return
	said_total += 1
	said_texts[text] = int(said_texts.get(text, 0)) + 1
	text = I18n.of_english(text)
	# the same line twice running is a stutter, not news - refresh it instead;
	# and the score for a shout already up ("POLE SWING!" then "POLE SWING!
	# 14") lands in that line rather than stacking a second copy under it
	var head := text.get_slice("!", 0)
	for l: Dictionary in lines:
		var lt := String(l["text"])
		if lt == text or (text.contains("!") and lt.contains("!") and lt.get_slice("!", 0) == head):
			l["text"] = text
			l["tone"] = tone
			l["t"] = 0.0
			queue_redraw()
			return
	var entry := {"text": text, "tone": tone, "t": 0.0}
	if not lines.is_empty():
		var cur: Dictionary = lines[lines.size() - 1]
		if float(cur["t"]) < HOLD_S and rank(int(cur["tone"])) > rank(tone):
			queued = entry
			return
	lines.append(entry)
	while lines.size() > MAX_LINES:
		lines.remove_at(0)
	queue_redraw()


# How hard a shout holds the line: a loss or a warning over news, news over
# a reward.
static func rank(tone: int) -> int:
	match tone:
		Tone.BAD:
			return 2
		Tone.GOOD:
			return 0
	return 1


# The owner's news ("TEXTING! NOT LOOKING") is about the walk
# right now, so it takes the banner for a moment rather than shouting.
func flash(text: String) -> void:
	flash_text = text
	flash_t = FLASH_S
	queue_redraw()


# cause: an optional middle row, why it happened ("A cat on the wall"), drawn
# smaller and dimmer than the title above it and the hint below it
func toast(side: String, title: String, text: String, col: Color, cause := "") -> void:
	# the same thing again while it is still up: the one card stays longer, not
	# two alike one over the other (a chase scared her twice in a row)
	for tst: Dictionary in toasts:
		if tst.side == side and tst.title == title and tst.text == text and tst.cause == cause:
			tst.t = minf(float(tst.t), TOAST_IN_S)
			queue_redraw()
			return
	toasts.append({"side": side, "title": title, "text": text, "col": col, "t": 0.0, "cause": cause})
	var n := 0
	for i in range(toasts.size() - 1, -1, -1):
		if String(toasts[i].side) == side:
			n += 1
			if n > MAX_TOASTS:
				toasts.remove_at(i)
	queue_redraw()


func clear() -> void:
	lines.clear()
	queued = {}
	toasts.clear()
	flash_t = 0.0
	queue_redraw()


func set_banner(text: String, chore := false, col: Color = Kit.CREAM) -> void:
	if text == banner:
		if chore != banner_chore:
			banner_chore = chore
			banner_t = 0.0
			queue_redraw()
		return
	banner = text
	banner_col = col
	banner_chore = chore
	banner_t = 0.0
	queue_redraw()


# What the banner pill says right now: the news for its moment, the standing
# line, or nothing while a chore is resting.
func banner_shown() -> String:
	if flash_t > 0.0:
		return flash_text
	return "" if _chore_resting() else banner


func _chore_resting() -> bool:
	if not banner_chore or banner_t < CHORE_FIRST:
		return false
	return fposmod(banner_t - CHORE_FIRST, CHORE_REST + CHORE_AGAIN) < CHORE_REST


# Continuous fade/rise/halo redraws tick at 30 Hz; new messages, clears and
# expirations redraw immediately so feedback never feels delayed.
const REDRAW_STEP := 1.0 / 30.0
var _redraw_t := REDRAW_STEP
var _had_cards := false


# where the goal list was when this was last drawn: it opens and shuts by
# itself, and the banner makes room for it
var _goals_was := Rect2()


func _process(delta: float) -> void:
	var goals := _goals_rect()
	var dirty := goals != _goals_was
	_goals_was = goals
	var was_flash := flash_t > 0.0
	flash_t = maxf(0.0, flash_t - delta)
	var was_resting := _chore_resting()
	banner_t += delta
	if _chore_resting() != was_resting:
		dirty = true
	if was_flash and flash_t <= 0.0:
		dirty = true
	var was_took := _took_t > 0.0
	_took_t = maxf(0.0, _took_t - delta)
	if was_took and _took_t <= 0.0:
		dirty = true
	var ch: Node = main.challenge if main != null else null
	var waiting_now: bool = ch != null and String(ch.phase) == "offer" and bool(ch.waiting)
	if _dare_waiting and not waiting_now and ch != null and String(ch.phase) == "offer":
		_took_t = TOOK_S
		dirty = true
	if waiting_now != _dare_waiting:
		dirty = true
	_dare_waiting = waiting_now
	for i in range(toasts.size() - 1, -1, -1):
		toasts[i].t = float(toasts[i].t) + delta
		if float(toasts[i].t) > TOAST_S:
			toasts.remove_at(i)
			dirty = true
	var i := lines.size() - 1
	while i >= 0:
		var l: Dictionary = lines[i]
		l["t"] = float(l["t"]) + delta
		if float(l["t"]) >= SHOW_S:
			lines.remove_at(i)
			dirty = true
		i -= 1
	if not queued.is_empty() and (lines.is_empty() or float(lines[lines.size() - 1]["t"]) >= HOLD_S):
		lines.clear()
		lines.append(queued)
		queued = {}
		dirty = true
	var cards := _cards_up()
	if cards != _had_cards:
		_had_cards = cards
		dirty = true
	var animating := not toasts.is_empty() or not lines.is_empty() or _took_t > 0.0 or cards
	if dirty or (animating and AnimClock.frame_clock):
		_redraw_t = 0.0
		queue_redraw()
		return
	if animating:
		_redraw_t += delta
		if _redraw_t >= REDRAW_STEP:
			_redraw_t = 0.0
			queue_redraw()
	else:
		_redraw_t = REDRAW_STEP


func _cards_up() -> bool:
	return main != null and ((main.tut_label != null and main.tut_label.visible)
		or (main.challenge_l != null and main.challenge_l.visible))


func _draw() -> void:
	var vs := get_viewport_rect().size
	_draw_toasts(vs)
	_draw_cards(vs)
	var f := Kit.display()
	for e: Dictionary in layout(vs):
		if bool(e.get("pill", false)):
			_pill(vs, float(e["y"]), String(e["text"]), e["col"])
		else:
			_line(f, vs.x, float(e["y"]), String(e["text"]), int(e["size"]), int(e["outline"]),
				e["col"], float(e["punch"]))


# The banner pill's rect for this text, in the feed's own coordinates.
func _pill_rect(vs: Vector2, y: float, text: String) -> Rect2:
	var tw := Kit.text_w(Kit.display(), text.to_upper(), pill_px(text, vs))
	var r := Rect2(vs.x * 0.5 - tw * 0.5 - 30.0, y - 22.0, tw + 50.0, 32.0)
	if _pill_below(text, vs):
		return Rect2(main.panel.position.x, main.panel.position.y + main.panel.CARD_H + 8.0, r.size.x, r.size.y)
	# on a narrow screen (a small window, or a phone's enlarged interface) the
	# open goal list can reach the middle: the pill moves into the gap between
	# the vitals card and the list instead of running under it
	r.position.x = pill_x(r, vs)
	return r


# Where the banner pill is on screen right now (an empty rect without one),
# so speech bubbles can keep clear of it (world/pops_layer.gd).
func banner_rect() -> Rect2:
	var shown := banner_shown()
	if shown == "" or not is_visible_in_tree():
		return Rect2()
	# measured across the view, as _draw does: this node has no size of its own
	return get_global_transform() * _pill_rect(get_viewport_rect().size, BANNER_Y, shown)


# Where the shouts are now, in the same coordinates, so speech can keep clear.
func shout_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not is_visible_in_tree():
		return out
	var vs := get_viewport_rect().size
	var ink := ink_rects(vs)
	var all := layout(vs)
	for i in range(ink.size()):
		if not bool(all[i].get("pill", false)):
			out.append(get_global_transform() * ink[i])
	return out


func _pill(vs: Vector2, y: float, text: String, col: Color) -> void:
	# the standing instruction: one pill, top centre, the tone as a dot
	var f := Kit.display()
	var up := text.to_upper()
	var r := _pill_rect(vs, y, text)
	draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.25 * col.a))
	draw_rect(r, Color(Kit.NAVY, 0.82 * col.a))
	y = r.position.y + 22.0
	draw_circle(Vector2(r.position.x + 16.0, y - 6.0), 5.0, Color(col.r, col.g, col.b, col.a))
	draw_string(f, Vector2(r.position.x + 30.0, y), up, HORIZONTAL_ALIGNMENT_LEFT, -1, pill_px(text, vs),
		Color(col.r, col.g, col.b, col.a))


# Where the top row is free from: the vitals card, or on a touch screen the
# MENU button beside it (and SKIP, in a lesson).
func _pill_left() -> float:
	if main == null or main.panel == null:
		return 0.0
	var left: float = main.panel.position.x + main.panel.CARD_W
	if main.touch_ui != null and main.touch_ui.visible:
		left = maxf(left, main.touch_ui.top_row_end())
	return left


# Whether the gap between the vitals card and an open goal list is too narrow
# for this banner (large text on a phone): it goes under the vitals instead.
func _pill_below(text: String, vs: Vector2) -> bool:
	if main == null or main.panel == null or not _goals_rect().has_area():
		return false
	return Kit.text_w(Kit.display(), text.to_upper(), BANNER_PX) + 50.0 > _corner_gap(vs).y - _pill_left() - 12.0


# The banner's letters: smaller only when it stands under the vitals and would
# still reach the list.
func pill_px(text: String, vs: Vector2) -> int:
	if not _pill_below(text, vs):
		return BANNER_PX
	var px := BANNER_PX
	var room: float = _goals_rect().position.x - main.panel.position.x - 8.0 - 50.0
	while px > BANNER_PX_MIN and Kit.text_w(Kit.display(), text.to_upper(), px) > room:
		px -= 1
	return px


# The pill's left edge: centred, unless that would meet the goal list, then
# centred in the gap between the vitals card and the list.
func pill_x(r: Rect2, vs: Vector2) -> float:
	var left := _pill_left()
	if main == null or main.goals_card == null or not main.goals_card.visible:
		return maxf(r.position.x, left + 6.0)
	var card: Rect2 = main.goals_card.get_rect()
	r.position.x = maxf(r.position.x, left + 6.0)
	if not card.intersects(r.grow(6.0)):
		return r.position.x
	var gap_mid := (left + card.position.x) * 0.5
	return clampf(gap_mid - r.size.x * 0.5, left + 6.0, maxf(left + 6.0, card.position.x - 6.0 - r.size.x))


# The goal list's rect while it is on screen, else an empty rect.
func _goals_rect() -> Rect2:
	if main == null or main.goals_card == null or not main.goals_card.visible:
		return Rect2()
	return main.goals_card.get_rect()


# The free span between the vitals card and the goal list, as (left, right).
func _corner_gap(vs: Vector2) -> Vector2:
	var left: float = main.panel.position.x + main.panel.CARD_W if main != null and main.panel != null else 0.0
	var goals := _goals_rect()
	return Vector2(left, goals.position.x if goals.has_area() else vs.x)


func _draw_toasts(vs: Vector2) -> void:
	var by_side := {"goal": 0, "mood": 0}
	# each side stacks downward by the heights above it: a toast with a cause
	# row is taller
	var below := {"goal": 0.0, "mood": 0.0}
	for tst: Dictionary in toasts:
		var side := String(tst.side)
		var t: float = tst.t
		var slide: float = clampf(t / TOAST_IN_S, 0.0, 1.0)
		var a: float = clampf((TOAST_S - t) / 0.5, 0.0, 1.0)
		var col: Color = tst.col
		var i: int = by_side[side]
		by_side[side] = i + 1
		var cause := String(tst.get("cause", ""))
		var th: float = TOAST_H_CAUSE if cause != "" else TOAST_H
		var dy: float = below[side]
		below[side] = dy + th + TOAST_GAP
		var x: float
		var y: float
		if side == "goal":
			var gr := Rect2(vs.x - 290.0, 8.0, 280.0, 40.0)
			if main != null and main.goals_card != null:
				gr = main.goals_card.get_rect()
			x = vs.x - 8.0 - TOAST_W + (1.0 - slide) * 60.0
			y = gr.end.y + 8.0 + dy
		else:
			x = 16.0 - (1.0 - slide) * 60.0
			# clear of the vitals at their tallest, with nature calling and a
			# mood both on the card: it lay over those very rows
			y = main.panel.position.y + main.panel.TALLEST + TOAST_GAP + dy if main != null and main.panel != null else 112.0 + dy
		# as wide as its text needs, within reason, so a long goal is not cut
		var tw: float = clampf(maxf(Kit.text_w(Kit.display(), String(tst.title), 15) + 40.0,
			maxf(Kit.text_w(Kit.body(), String(tst.text), 14), Kit.text_w(Kit.body(), cause, 13)) + 32.0), 220.0, 460.0)
		if side == "goal":
			x = vs.x - 8.0 - tw + (1.0 - slide) * 60.0
		var r := Rect2(x, y, tw, th)
		draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.25 * a))
		draw_rect(r, Color(Kit.NAVY, 0.9 * a))
		draw_rect(Rect2(r.position, Vector2(4.0, r.size.y)), Color(col.r, col.g, col.b, a))
		var tx := r.position.x + 16.0
		if side == "goal":
			Icons.draw_check(self, Vector2(tx, r.position.y + 10.0), 14.0, Icons.Check.DONE_NOW)
			tx += 24.0
		draw_string(Kit.display(), Vector2(tx, r.position.y + 22.0), String(tst.title), HORIZONTAL_ALIGNMENT_LEFT,
			-1, 15, Color(col.r, col.g, col.b, a))
		var hint_y := 41.0
		if cause != "":
			draw_string(Kit.body(), Vector2(r.position.x + 16.0, r.position.y + 40.0), cause,
				HORIZONTAL_ALIGNMENT_LEFT, tw - 28.0, 13, Color(Kit.INK_DIM, a))
			hint_y = 59.0
		draw_string(Kit.body(), Vector2(r.position.x + 16.0, r.position.y + hint_y), String(tst.text),
			HORIZONTAL_ALIGNMENT_LEFT, tw - 28.0, 14, Color(Kit.INK, a))


# where a lesson's and a dare's cards were last drawn, on screen: speech keeps
# clear of them (world/pops_layer.gd)
var card_rects: Array[Rect2] = []


# Whether the lesson card's own prompt bar (move on, or finish) is up.
func skip_offered() -> bool:
	return main != null and bool(main.get("tut_skippable")) and main.tut_label != null \
		and main.tut_label.visible and main.MenuFlow.walking(main)


func _draw_cards(vs: Vector2) -> void:
	card_rects.clear()
	# a tutorial lesson and a dare, as cards under the banner. The Labels on
	# main keep the text and whether each is up; they are never drawn.
	if main == null:
		return
	var y := BANNER_Y + 24.0
	if main.tut_label != null and main.tut_label.visible:
		var title := String(main.tut_label.text)
		var hint := String(main.tut_hint.text)
		var w := clampf(maxf(Kit.text_w(Kit.display(), title, 22), Kit.text_w(Kit.body(), hint, 16)) + 60.0, 360.0, vs.x - 80.0)
		# never over the vitals: into the room beside them, and onto a second
		# line where that is narrower than the sentence (large text on a phone)
		var gap := _corner_gap(vs)
		var right := gap.y
		if main.touch_ui != null and main.touch_ui.visible:
			right = minf(right, main.touch_ui.column_x())
		w = minf(w, right - gap.x - 28.0)
		var hint_ls := _wrap(hint, w - 40.0, 16)
		if hint_ls.size() > 1:
			# no wider than its words, off the path under it
			var ink := Kit.text_w(Kit.display(), title, 22)
			for l: String in hint_ls:
				ink = maxf(ink, Kit.text_w(Kit.body(), l, 16))
			w = minf(w, maxf(ink + 60.0, 320.0))
		var r := Rect2(clampf(vs.x * 0.5 - w * 0.5, gap.x + 14.0, maxf(gap.x + 14.0, right - 14.0 - w)), y, w, 70.0 + 20.0 * float(maxi(hint_ls.size() - 1, 0)))
		card_rects.append(get_global_transform() * r)
		var glow: Color = main.tut_label.modulate
		Kit.card(self, r, Kit.TURQUOISE.lerp(Kit.LEAF, 1.0 - glow.b), 12)
		Kit.heading(self, Vector2(r.position.x, r.position.y + 32.0), title, 22, Kit.INK, HORIZONTAL_ALIGNMENT_CENTER, w)
		for li in range(hint_ls.size()):
			draw_string(Kit.body(), Vector2(r.position.x, r.position.y + 56.0 + 20.0 * float(li)), hint_ls[li],
				HORIZONTAL_ALIGNMENT_CENTER, w, 16, Kit.INK_SOFT)
		y += r.size.y + 10.0
		# moving on is a button, so it goes in the prompt bar, as on every
		# menu screen, and never into the lesson's sentence
		# a question over the walk (THAT'S THE BASICS) has the bar to itself,
		# and so does a menu open over it (the pause grid has its own bar).
		# Asked of the flow: menu_screen itself is visible all walk long
		if skip_offered():
			Kit.prompt_bar(self, vs, [["skip", I18n.of_english(String(main.tut_skip_label))]])
	if main.challenge_l != null and main.challenge_l.visible and main.challenge != null:
		_dare_card(vs, y)


# A dare, in its three phases (systems/challenge.gd): the offer says which
# of the giver's dares it is, what to do, how long there is and what counts,
# and fills a bar until the clock starts; the live card counts tricks and
# drains the clock; the end card says how it went and how to get the next
# one (entities/challenger.gd: win, a harder dare; lose, the same again).
func _dare_card(vs: Vector2, y: float) -> void:
	var ch: Node = main.challenge
	var g: Node2D = main.challenge_giver if is_instance_valid(main.challenge_giver) else null
	var col: Color = main.challenge_l.modulate
	var secs := int(round(float(ch.duration)))
	var title := ""
	var lines: Array[String] = []
	match String(ch.phase):
		"offer":
			var which := I18n.t("dare_n_of") % [g.dare_number(), g.dare_count()] if g != null else I18n.t("dare_word")
			title = I18n.t("dare_offer_title") % [which, int(ch.target), secs]
		"live":
			title = I18n.t("dare_live_title") % int(ch.target)
			lines = [I18n.t("dare_seconds_left") % int(ceil(float(ch.timer))), String(main.dare_hint())]
		_:
			var who: String = g.display_name() if g != null else I18n.t("dare_them")
			var more: bool = g != null and g.has_another_go()
			if bool(ch.succeeded):
				title = I18n.t("dare_won_title") % int(ch.reward)
				lines = [I18n.t("dare_won_line") % [int(ch.target), secs]]
				if more:
					lines.append(I18n.t("dare_harder") % who)
				elif g != null:
					lines.append(I18n.t("dare_last") % who)
			else:
				title = I18n.t("dare_lost_title")
				lines = [I18n.t("dare_lost_line") % [int(ch.count), int(ch.target)]]
				if more:
					lines.append(I18n.t("dare_try_again") % who)
	# no wider than the room between the corner cards, the text wrapped to it
	var w := Kit.text_w(Kit.display(), title, 18) + 36.0
	if String(ch.phase) == "live":
		w += 80.0
	var gap := _corner_gap(vs)
	w = clampf(maxf(w, DARE_W), 300.0, maxf(300.0, minf(vs.x - 80.0, gap.y - gap.x - 12.0)))
	var wrapped: Array[String] = []
	for l: String in lines:
		wrapped.append_array(_wrap(l, w - 36.0, 15))
	lines = wrapped
	# the bar fills while she gets set and drains while the clock runs; an
	# offer still waiting for her bark has none
	var bar := String(ch.phase) == "live" or (String(ch.phase) == "offer" and not bool(ch.waiting))
	# the offer's button row: glowing while it waits, pressed once she barks
	var take_row := String(ch.phase) == "offer" and (bool(ch.waiting) or _took_t > 0.0)
	var h := 40.0 + 20.0 * float(lines.size()) + (16.0 if bar else 6.0) + (TAKE_CAP + 12.0 + TAKE_GAP if take_row else 0.0)
	if String(ch.phase) == "offer":
		# title, the row, and the bar once she has taken it
		h = 40.0 + TAKE_CAP + (20.0 if bar else 8.0)
	var r := Rect2(vs.x * 0.5 - w * 0.5, y, w, h)
	# never over the open goal list: into the gap beside it, or, where the gap
	# is too narrow (a phone), below it
	var goals: Rect2 = _goals_rect()
	if goals.has_area() and goals.intersects(r.grow(6.0)):
		if gap.y - gap.x >= w + 12.0:
			r.position.x = (gap.x + gap.y) * 0.5 - w * 0.5
		else:
			r.position.y = goals.end.y + 8.0
	card_rects.append(get_global_transform() * r)
	Kit.card(self, r, col, 12)
	Kit.heading(self, Vector2(r.position.x + 18.0, r.position.y + 28.0), title, 18, col)
	if String(ch.phase) == "live":
		draw_string(Kit.display(), Vector2(r.position.x, r.position.y + 28.0),
			"%d / %d" % [int(ch.count), int(ch.target)], HORIZONTAL_ALIGNMENT_RIGHT, w - 18.0, 18, Kit.INK)
	var ly := r.position.y + 50.0
	for l: String in lines:
		draw_string(Kit.body(), Vector2(r.position.x + 18.0, ly), l, HORIZONTAL_ALIGNMENT_LEFT, w - 36.0, 15,
			Kit.INK_SOFT)
		ly += 20.0
	if String(ch.phase) == "offer":
		var row := Vector2(r.position.x + 18.0, r.position.y + 38.0)
		if take_row:
			_take_row(row, col, bool(ch.waiting))
		# what it pays, at the row's right end
		var pay := "+%d" % int(ch.reward)
		var pf := Kit.display()
		var pw := Kit.text_w(pf, pay, TAKE_PX)
		var base := row.y + TAKE_CAP * 0.5 + float(TAKE_PX) * 0.36
		draw_string(pf, Vector2(r.end.x - 18.0 - pw, base), pay, HORIZONTAL_ALIGNMENT_LEFT, -1, TAKE_PX, Kit.INK)
		Icons.draw_bone(self, Vector2(r.end.x - 18.0 - pw - 16.0, row.y + TAKE_CAP * 0.5), 11.0)
	if bar:
		# the offer fills up to GO; the live clock drains
		var f: float = float(ch.offer_fraction()) if String(ch.phase) == "offer" else float(ch.fraction())
		Icons.draw_meter(self, Vector2(r.position.x + 18.0, r.end.y - 14.0), w - 36.0, 7.0, f, col)


# The bark button on the offer card, for whichever device is in hand: glowing
# and pulsing while the dare waits ("to take the dare"), then pressed in, with
# DARE ON! beside it, for TOOK_S once she barks. `at` is the row's top-left;
# returns the y under the row.
func _take_row(at: Vector2, col: Color, waiting: bool) -> float:
	var label := Prompts.key("bark")
	var w := Kit.keycap_w(label, TAKE_PX)
	var cap := Rect2(at, Vector2(w, TAKE_CAP))
	if waiting:
		var pulse := 0.5 + 0.5 * sin(AnimClock.msec() / 1000.0 * 5.0)
		# a soft halo, then a solid rim in the card's colour, both breathing
		for k in range(3):
			var grow := 5.0 + float(k) * 3.0 + pulse * 2.0
			draw_rect(cap.grow(grow), Color(col.r, col.g, col.b, (0.22 - float(k) * 0.06) * (0.5 + 0.5 * pulse)))
		draw_rect(cap.grow(2.5 + pulse * 1.0), col.lerp(Color.WHITE, 0.15 + 0.35 * pulse))
		Kit.keycap(self, at, label, TAKE_PX, TAKE_CAP)
		draw_string(Kit.body(), Vector2(cap.end.x + 12.0, at.y + TAKE_CAP * 0.5 + 6.0), I18n.t("dare_take"),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Kit.INK)
	else:
		# pressed: the face sits down on its side, lit by the accent
		var k := _took_t / TOOK_S
		draw_rect(cap.grow(4.0 + 8.0 * (1.0 - k)), Color(col.r, col.g, col.b, 0.45 * k))
		var face := Rect2(at + Vector2(0, 3), cap.size)
		draw_rect(face, col.lightened(0.55))
		var f := Kit.display()
		var tw := Kit.text_w(f, label, TAKE_PX)
		draw_string(f, Vector2(face.position.x + (w - tw) * 0.5, face.position.y + TAKE_CAP * 0.5 + float(TAKE_PX) * 0.36),
			label, HORIZONTAL_ALIGNMENT_LEFT, -1, TAKE_PX, Kit.NAVY)
		Kit.heading(self, Vector2(cap.end.x + 12.0, at.y + TAKE_CAP * 0.5 + 7.0), I18n.t("dare_on"), 18, col)
	return at.y + TAKE_CAP + 12.0


# A card's sentence on as few lines as it needs, of about the same length: at
# the full width the last word or two were left on a line of their own. Kept,
# as a card asks for the same one every frame.
var _wrapped := {}


func _wrap(text: String, w: float, px: int) -> Array[String]:
	var key := [text, int(w), px]
	if _wrapped.has(key):
		return _wrapped[key]
	var out := _wrap_at(text, w, px)
	var r := w - 12.0
	while out.size() > 1 and r > w * 0.4:
		var tighter := _wrap_at(text, r, px)
		if tighter.size() > out.size():
			break
		out = tighter
		r -= 12.0
	if _wrapped.size() > 32:
		_wrapped.clear()
	_wrapped[key] = out
	return out


# Words laid into lines no wider than w at px, in the body face.
func _wrap_at(text: String, w: float, px: int) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for word: String in text.split(" "):
		var next := word if cur == "" else cur + " " + word
		if cur != "" and Kit.text_w(Kit.body(), next, px) > w:
			out.append(cur)
			cur = word
		else:
			cur = next
	if cur != "":
		out.append(cur)
	return out


# Where every visible line goes this frame, banner first: text, size, outline,
# colour, baseline y and punch scale. _draw paints exactly this, and
# tests/test_event_feed.gd holds it to never letting two lines' ink meet.
func layout(vs: Vector2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# a little below the middle: the camera holds the dog near the centre, so
	# this sits just under her without covering her
	var y: float = vs.y * 0.63
	# the lowest ink drawn so far; the next slot starts under it
	var floor_y: float = -INF
	var shown := banner_shown()
	if shown != "":
		# at the top, out of the middle: what is true right now, not news.
		# Gently pulsing, so it reads as live rather than painted on.
		var a: float = 0.82 + 0.18 * sin(AnimClock.msec() / 240.0)
		var bc: Color = Kit.SAFFRON if flash_t > 0.0 else banner_col
		out.append({"text": shown, "size": BANNER_PX, "outline": 0,
			"col": Color(bc.r, bc.g, bc.b, a), "y": BANNER_Y, "punch": 1.0,
			"rise": 0.0, "pill": true})
	for l: Dictionary in lines:
		var t := float(l["t"])
		if floor_y > -INF:
			y = floor_y + SLOT_MARGIN + slot_above(SIZE_SAY, OUTLINE_SAY)
		var fade: float = 1.0 if t < SHOW_S - FADE_S else clampf((SHOW_S - t) / FADE_S, 0.0, 1.0)
		# and rising slightly as it goes, which is what makes a queue read as
		# a queue rather than as text swapping in place
		var rise: float = minf(t, SHOW_S) * RISE
		# the punch: oversized for a moment as it lands, then settles
		var punch: float = 1.0
		var _ml := Engine.get_main_loop()
		var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
		if t < PUNCH_S and (_gm == null or bool(_gm.screen_shake)):
			punch = lerpf(PUNCH, 1.0, t / PUNCH_S)
		var col: Color = TONE_COL.get(int(l["tone"]), TONE_COL[Tone.PLAIN])
		out.append({"text": String(l["text"]), "size": SIZE_SAY, "outline": OUTLINE_SAY,
			"col": Color(col.r, col.g, col.b, fade), "y": y - rise, "punch": punch,
			"rise": rise})
		# the slot's floor is the line at rest (no rise) at its biggest punch
		floor_y = y + ink_below(SIZE_SAY, OUTLINE_SAY, PUNCH)
	return out


# how far a line's ink reaches above and below its baseline at a punch scale
func ink_above(size: int, outline: int, punch: float) -> float:
	return (CAP_H * size + outline * 0.5) * punch


func ink_below(size: int, outline: int, punch: float) -> float:
	return (DESC_H * size + outline * 0.5) * punch


# the room a feed line needs above its resting baseline over its whole life:
# the bigger of landing oversized and having risen to the top
func slot_above(size: int, outline: int) -> float:
	return maxf(ink_above(size, outline, PUNCH), ink_above(size, outline, 1.0) + SHOW_S * RISE)


# Where the shouts are centred and how wide one may be: the middle of the
# screen, or on a touch screen the middle of what HOP and RUN leave free.
func _shout_room(vs: Vector2) -> Vector2:
	var room := vs.x * 0.78
	if main == null or main.touch_ui == null or not main.touch_ui.visible:
		return Vector2(vs.x * 0.5, room)
	var y := vs.y * 0.63
	var end: float = main.touch_ui.clear_to(y - slot_above(SIZE_SAY, OUTLINE_SAY), y + 60.0) - 10.0
	if end > vs.x * 0.9:
		return Vector2(vs.x * 0.5, room)
	return Vector2(end, minf(room, end - 16.0))


# how far a line may be over its size as it lands: a long one on a phone began
# off the side of the screen, and swelled over HOP where it stops short of it
func _on_screen(punch: float, cx: float, half: float, at: Vector2, vs: Vector2) -> float:
	var end := vs.x if at.x == vs.x * 0.5 else at.x
	return clampf((minf(cx, end - cx) - 2.0) / maxf(half, 1.0), 1.0, maxf(punch, 1.0))


# the middle of a line this wide: the screen's, or as near as the room lets it
func _shout_cx(at: Vector2, vs: Vector2, half: float) -> float:
	return minf(vs.x * 0.5, at.x - half) if at.x != vs.x * 0.5 else at.x


# Never let a line run the full width of the screen. Big type only shouts if
# it is short; a sentence set at 34px reaches both edges and stops reading as
# a shout at all. Copy should be kept short, and this is the backstop for when
# it is not - shrink to fit rather than spill. Returns [size, outline, width].
func _fit(f: Font, room: float, up: String, size: int, outline: int) -> Array:
	var tw: float = f.get_string_size(up, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	while tw > room and size > 15:
		size -= 2
		outline = maxi(4, outline - 1)
		tw = f.get_string_size(up, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return [size, outline, tw]


# Where the feed's ink is on screen right now, one rect per line: what world
# labels keep clear of (main.float_text, #66). Empty when the feed is empty.
func ink_rects(vs: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var f := Kit.display()
	var shouts := _shout_room(vs)
	for e: Dictionary in layout(vs):
		var room := Vector2(vs.x * 0.5, vs.x * 0.78) if bool(e.get("pill", false)) else shouts
		var fit := _fit(f, room.y, String(e["text"]).to_upper(), int(e["size"]), int(e["outline"]))
		var half := float(fit[2]) * 0.5 + float(fit[1])
		var cx := _shout_cx(room, vs, half)
		var p := _on_screen(float(e["punch"]), cx, half, room, vs)
		var y := float(e["y"])
		var half_w := (float(fit[2]) * 0.5 + int(fit[1]) * 0.5) * p
		var top := y - ink_above(int(fit[0]), int(fit[1]), p)
		var bottom := y + ink_below(int(fit[0]), int(fit[1]), p)
		out.append(Rect2(cx - half_w, top, half_w * 2.0, bottom - top))
	return out


func _line(f: Font, w: float, y: float, text: String, size: int, outline: int,
		col: Color, punch: float) -> void:
	# Capitals with a heavy dark outline and no panel behind them. The outline
	# is what makes this legible over pale paving and black tarmac alike, and
	# it is why none of this needs a box drawn under it.
	var up := text.to_upper()
	var vs := Vector2(w, get_viewport_rect().size.y)
	var room := _shout_room(vs)
	var fit := _fit(f, room.y, up, size, outline)
	size = fit[0]
	outline = fit[1]
	var tw: float = fit[2]
	var cx := _shout_cx(room, vs, tw * 0.5 + float(outline))
	punch = _on_screen(punch, cx, tw * 0.5 + float(outline), room, vs)
	var shade := Color(Kit.NAVY_DEEP, col.a)
	if punch != 1.0:
		# scaled about the middle of the line, so a punch grows outward from
		# the centre rather than shoving the text sideways
		draw_set_transform(Vector2(cx, y), 0.0, Vector2(punch, punch))
		var at := Vector2(-tw * 0.5, 0.0)
		f.draw_string_outline(get_canvas_item(), at, up, HORIZONTAL_ALIGNMENT_LEFT, -1,
			size, outline, shade)
		f.draw_string(get_canvas_item(), at, up, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var pos := Vector2(cx - tw * 0.5, y)
	f.draw_string_outline(get_canvas_item(), pos, up, HORIZONTAL_ALIGNMENT_LEFT, -1,
		size, outline, shade)
	f.draw_string(get_canvas_item(), pos, up, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
