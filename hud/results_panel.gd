extends Control

# The end-of-walk card.
#
# It was one centred Label holding the whole summary as a single string, and
# with twelve goals on the boulevard the list ran off the bottom of the
# screen - the tail of the walk you had just finished, unreadable. A card that
# lays itself out cannot do that: the goals go into two columns when there are
# more than six, the panel measures its own height, and the whole thing is
# centred on what it actually contains.
#
# It also gets the icons: ticks, stars, bones and phone pips as shapes rather
# than ASCII, so the browser build looks like the desktop one.

const Icons := preload("res://hud/ui_icons.gd")
const Kit := preload("res://hud/ui_kit.gd")
const Flow := preload("res://hud/menu_flow.gd")

const W := 900.0
const PAD := 34.0
const ROW_H := 25.0
const COL_SPLIT := 6        # more goals than this and it goes two-up
const RATING_GAP := 12.0     # extra space under the rating line, when there is one
# the room kept clear either side of the card when it has to shrink to fit
const SIDE_ROOM := 190.0

var main: Node2D


func setup(m: Node2D) -> void:
	main = m


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if main == null:
		return
	var d: Dictionary = main.results_data()
	if not d.has("rows"):
		return
	var f := ThemeDB.fallback_font
	var rows: Array = d.rows
	var two_col: bool = rows.size() > COL_SPLIT
	var per_col: int = int(ceil(float(rows.size()) / 2.0)) if two_col else rows.size()
	var extras: Array = d.lines
	# derived from the layout below, in the order it draws: title, stars, rows,
	# divider, tally, record lines, prompt. Guessing at this is how the prompt
	# ended up straddling the bottom edge of the card.
	var rating_gap: float = RATING_GAP if String(d.rating) != "" else 0.0
	var h := PAD + 190.0 + rating_gap + float(per_col) * ROW_H + float(extras.size()) * 22.0
	size = Vector2(W, h)
	# centre the card on what it holds, so a twelve-goal walk and a
	# three-goal walk are both framed. Against the actual viewport, not the
	# 1280x720 reference - aspect "expand" reveals more or less than that on
	# most phone shapes, and centring on the reference box left the card
	# noticeably off-centre on a wide window.
	var vs := get_viewport_rect().size
	# a narrow or short viewport (a phone's enlarged interface) shrinks the
	# card to fit, leaving the side margins the touch buttons stand in
	var bar_top := Kit.prompt_bar_top(self, vs, Flow.prompts(main, "results")) - 14.0
	var k := minf(1.0, minf((vs.x - 2.0 * SIDE_ROOM) / W, (bar_top - 16.0) / h))
	scale = Vector2(k, k)
	position = Vector2((vs.x - W * k) * 0.5, clampf((bar_top - h * k) * 0.5, 16.0, maxf(16.0, bar_top - h * k)))
	Kit.mosaic_card(self, Rect2(0, 0, W, h), Kit.accent("results"), 16)

	var y := PAD + 30.0
	Kit.heading(self, Vector2(0, y), String(d.title), 32, Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, W)
	y += 34.0
	# the stars, drawn, with the line that comments on them
	var stars: int = int(d.stars)
	var sx := W * 0.5 - float(maxi(stars, 3)) * 15.0
	for i in range(maxi(stars, 3)):
		Icons.draw_star(self, Vector2(sx + float(i) * 30.0 + 15.0, y), 11.0, i < stars)
	if String(d.rating) != "":
		draw_string(f, Vector2(0, y + 30.0), String(d.rating), HORIZONTAL_ALIGNMENT_CENTER, W,
			17, Kit.INK_SOFT)
	# a rating line needs room under it: without the gap its descenders sat
	# about 4px above the first row's check boxes (#31)
	y += 50.0 + rating_gap

	# the goals, in one or two columns
	var col_w: float = (W - PAD * 2.0) / (2.0 if two_col else 1.0)
	for i in range(rows.size()):
		var row: Dictionary = rows[i]
		var col := 0 if not two_col else (0 if i < per_col else 1)
		var ry := y + float(i - col * per_col) * ROW_H
		var rx := PAD + float(col) * col_w
		Icons.draw_check(self, Vector2(rx, ry - 11.0), 14.0, int(row.state))
		var col_txt := Kit.INK_FAINT
		if int(row.state) == Icons.Check.DONE_NOW:
			col_txt = Kit.LEAF_SOFT
		elif int(row.state) == Icons.Check.DONE_BEFORE:
			col_txt = Kit.INK_MUTE
		elif int(row.state) == Icons.Check.PARTIAL:
			col_txt = Kit.INK
		draw_multiline_string(f, Vector2(rx + 22.0, ry), String(row.text),
			HORIZONTAL_ALIGNMENT_LEFT, col_w - 30.0, 16, 1, col_txt)
	y += float(per_col) * ROW_H + 18.0
	draw_line(Vector2(PAD, y), Vector2(W - PAD, y), Color(1, 1, 1, 0.12), 1.5)
	y += 26.0

	# the tally, with icons instead of labels
	var tally_x := PAD + 6.0
	Icons.draw_bone(self, Vector2(tally_x + 8.0, y - 5.0), 11.0)
	var bones_cnt: int = int(d.bones) if d.has("bones") else 0
	var phone_hp: int = int(d.phone) if d.has("phone") else 3
	var time_sec: int = int(d.time) if d.has("time") else 0
	var g_bones: int = int(d.goal_bones) if d.has("goal_bones") else 0
	draw_string(f, Vector2(tally_x + 26.0, y), str(bones_cnt), HORIZONTAL_ALIGNMENT_LEFT,
		-1, 19, Kit.INK)
	var px := tally_x + 116.0
	for i in range(3):
		Icons.draw_phone_pip(self, Vector2(px + float(i) * 13.0, y - 13.0), 15.0,
			i < phone_hp)
	draw_string(f, Vector2(px + 48.0, y), I18n.t("results_phone"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Kit.INK_DIM)
	draw_string(f, Vector2(0, y), "%ds" % time_sec, HORIZONTAL_ALIGNMENT_CENTER, W, 19,
		Kit.INK)
	draw_string(f, Vector2(-PAD, y), I18n.t("results_goal_bones") % g_bones,
		HORIZONTAL_ALIGNMENT_RIGHT, W, 16, Kit.INK_SOFT)
	y += 28.0
	for line: String in extras:
		draw_string(f, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, W, 16,
			Kit.SAFFRON_SOFT)
		y += 22.0
	# what to do next is on the prompt bar along the bottom of the screen,
	# with every other screen's (menu_screen.gd)
