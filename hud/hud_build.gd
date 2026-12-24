extends RefCounted

# Builds the HUD: the colour-grade layer, the HUD canvas layer and every card,
# label and bar on it, plus the logic nodes created alongside (combo,
# challenge, mood, teeter, grind). Draw order is creation order, so the body is
# kept in exactly the order it had in main.gd; the results card is lifted
# above the dim explicitly (see the note by the dim).
#
# Static functions over main's state: every node is still assigned to the same
# field on main, which the rest of the game and the tests read. main.gd's
# _build_hud calls build() and then connects the joypad signal itself (a lambda
# created in a static function would never be disconnected on scene reload).

const Mood := preload("res://systems/mood.gd")
const Kit := preload("res://hud/ui_kit.gd")

# the frame the HUD was composed against; see pin_wide / pin_box
const REF_W := 1280.0
const REF_H := 720.0


static func build(m: Node2D) -> void:
	# the colour grade sits over the world but UNDER the HUD, so the
	# interface stays crisp and unvignetted while the world gets graded
	var grade_layer := CanvasLayer.new()
	grade_layer.layer = 1
	m.add_child(grade_layer)
	m.grade_rect = ColorRect.new()
	# the whole viewport, not the reference frame: a fixed 1280x720 rect left
	# the strip that aspect "expand" reveals on a wide window completely
	# ungraded - no vignette, no grain, and visibly brighter than the picture
	# beside it
	m.grade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.grade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gmat := ShaderMaterial.new()
	gmat.shader = load("res://hud/grade.gdshader")
	m.grade_rect.material = gmat
	grade_layer.add_child(m.grade_rect)
	m.hud = CanvasLayer.new()
	m.hud.layer = 2
	m.add_child(m.hud)
	# weather sits behind the HUD text but over the world
	m.weather_fx = Control.new()
	m.weather_fx.set_script(load("res://hud/weather_overlay.gd"))
	m.weather_fx.set_sky(Game.weather, Game.rain_amount(), Game.wind_amount(), Game.dust_amount())
	m.hud.add_child(m.weather_fx)
	for side: String in ["letterbox_top", "letterbox_bot"]:
		var bar := ColorRect.new()
		bar.color = Color(Kit.NAVY_DEEP, 0.94)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.visible = false
		m.hud.add_child(bar)
		m.set(side, bar)
	# one quiet card for the vitals, one quiet card for the quests -
	# the world is busy on purpose, the overlay is not
	m.panel = Control.new()
	m.panel.set_script(load("res://hud/hud_panel.gd"))
	m.panel.position = Vector2(16, 12)
	m.hud.add_child(m.panel)
	m.panel.setup(m)
	# the goal list draws itself: real ticks and meters instead of ASCII, and
	# a height that follows its contents
	m.goals_card = Control.new()
	m.goals_card.set_script(load("res://hud/goals_card.gd"))
	m.goals_card.position = Vector2(m.GOALS_X, 8)
	m.hud.add_child(m.goals_card)
	m.goals_card.setup(m)
	# the end-of-walk card lays itself out: a twelve-goal walk used to run
	# straight off the bottom of the screen
	m.results_card = Control.new()
	m.results_card.set_script(load("res://hud/results_panel.gd"))
	m.results_card.visible = false
	m.hud.add_child(m.results_card)
	m.results_card.setup(m)
	var version_l: Label = hud_label(m, Vector2(1150, 686), 13)
	pin_box(version_l, 0.0, 0.0, 1.0, 1.0)
	version_l.text = build_label()
	version_l.modulate.a = 0.5
	m.version_l = version_l
	# the wardrobe's model of Millie: menu_screen.gd parks it on the
	# wardrobe's spotlight while that screen is up
	var preview := CharacterBody2D.new()
	preview.set_script(load("res://entities/dog.gd"))
	preview.preview_mode = true
	# the preview never ticks, but it draws its contact shadow through main
	# like the real dog; without this every draw errored and stopped short (#33)
	preview.setup(m)
	preview.position = Vector2(280.0, 365.0)
	preview.scale = Vector2(3.0, 3.0)
	preview.visible = false
	m.hud.add_child(preview)
	# above the dim and the wardrobe card, which are drawn after it
	preview.z_index = 1
	m.shop_preview = preview
	for k in Game.COLLARS:
		m.shop_items.append({"kind": "collar", "key": k})
	# "none" is first in its catalogue, so it heads the bandana list
	for k in Game.BANDANAS:
		m.shop_items.append({"kind": "bandana", "key": k})
	# coats last: the biggest change to how Millie looks, and the first
	# working piece of the dog creator
	for k in Game.COATS:
		m.shop_items.append({"kind": "coat", "key": k})
	for stat in Game.STAT_NAMES:
		m.shop_items.append({"kind": "stats", "key": stat})
	var touch := Control.new()
	touch.set_script(load("res://hud/touch_controls.gd"))
	touch.main = m
	m.touch_ui = touch
	# pause and end-state controls sit over the dim, beside the card that asks
	# for them; dead gameplay buttons hide while a result/death card is up
	touch.z_index = 20
	m.hud.add_child(touch)
	# the combo meter: trick string + score/multiplier over a draining
	# window bar, bottom-centre, only visible while a chain is live
	m.combo = Node.new()
	m.combo.set_script(load("res://systems/combo.gd"))
	m.add_child(m.combo)
	m.combo.setup(m)
	m.combo_bar_bg = ColorRect.new()
	m.combo_bar_bg.position = Vector2(440, 662)
	pin_box(m.combo_bar_bg, 400.0, 8.0, 0.5, 1.0)
	m.combo_bar_bg.color = Color(Kit.NAVY, 0.6)
	m.combo_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.combo_bar_bg.visible = false
	m.hud.add_child(m.combo_bar_bg)
	m.combo_bar = ColorRect.new()
	m.combo_bar.position = Vector2(440, 662)
	pin_box(m.combo_bar, 400.0, 8.0, 0.5, 1.0)
	m.combo_bar.color = Kit.SAFFRON
	m.combo_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.combo_bar.visible = false
	m.hud.add_child(m.combo_bar)
	m.combo_l = hud_label(m, Vector2(0, 624), 26)
	# the trick string in the heavy face, outlined like the shouts
	m.combo_l.add_theme_font_override("font", Kit.display())
	m.combo_l.add_theme_constant_override("outline_size", 8)
	m.combo_l.add_theme_color_override("font_outline_color", Color(Kit.NAVY_DEEP, 0.85))
	pin_wide(m.combo_l, 34.0, 1.0)
	m.combo_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.combo_l.visible = false
	# the combo challenge (Phase B): a bounded trick dare from a bystander
	m.challenge = Node.new()
	m.challenge.set_script(load("res://systems/challenge.gd"))
	m.add_child(m.challenge)
	m.challenge.setup(m)
	m.mood = Node.new()
	m.mood.set_script(load("res://systems/mood.gd"))
	m.add_child(m.mood)
	m.mood.setup(m)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mood="):
			var want := a.substr(7).to_upper()
			var names := {"SCARED": Mood.M.SCARED, "BARKY": Mood.M.BARKY,
				"ZOOMIES": Mood.M.ZOOMIES, "TIRED": Mood.M.TIRED}
			m.mood_forced = int(names.get(want, -1))
	m.teeter = Node.new()
	m.teeter.set_script(load("res://systems/teeter.gd"))
	m.add_child(m.teeter)
	m.grind = Node.new()
	m.grind.set_script(load("res://systems/grind.gd"))
	m.add_child(m.grind)
	m.challenge_l = hud_label(m, Vector2(0, 70), 24)
	pin_wide(m.challenge_l, 30.0)
	m.challenge_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.challenge_l.visible = false
	# the dare's card is drawn by the feed; this holds whether it is up
	m.challenge_l.self_modulate.a = 0.0
	# under the dim, the epilogue and the card: the arrival's iris on the door
	var iris := Node2D.new()
	iris.set_script(load("res://hud/door_iris.gd"))
	m.hud.add_child(iris)
	iris.setup(m)
	m.dim = ColorRect.new()
	m.dim.color = Color(0, 0, 0, 0.55)
	m.dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.dim.visible = false
	m.hud.add_child(m.dim)
	m.epilogue_stage = Node2D.new()
	m.epilogue_stage.set_script(load("res://hud/epilogue_stage.gd"))
	m.hud.add_child(m.epilogue_stage)
	m.epilogue_stage.setup(m)
	# the results card is built earlier but sits above dim and epilogue_stage
	m.hud.move_child(m.results_card, m.epilogue_stage.get_index() + 1)
	# The notice a walk can end on. The label holds its text (the soak tool
	# reads it, and Prompts re-fills it when the device changes); the menu
	# screen draws it as a card, so the label itself never shows.
	m.msg_label = hud_label(m, Vector2(0, 200), 22)
	pin_wide(m.msg_label, 400.0, 0.5)
	m.msg_label.visible = false
	m.msg_label.self_modulate.a = 0.0
	# every menu screen and the prompt bar; above the dim, which is what it
	# sits on
	m.menu_screen = Control.new()
	m.menu_screen.set_script(load("res://hud/menu_screen.gd"))
	m.hud.add_child(m.menu_screen)
	m.menu_screen.setup(m)
	m.tut_label = hud_label(m, Vector2(0, 96), 30)
	pin_wide(m.tut_label, 40.0)
	m.tut_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.tut_label.visible = false
	# the lesson card is drawn by the feed; these hold its text
	m.tut_label.self_modulate.a = 0.0
	m.tut_hint = hud_label(m, Vector2(0, 136), 19)
	pin_wide(m.tut_hint, 60.0)
	m.tut_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	m.tut_hint.visible = false
	m.tut_hint.self_modulate.a = 0.0
	# the word she is spelling, its letters flying in as she finds them
	m.word_strip = Control.new()
	m.word_strip.set_script(load("res://hud/word_strip.gd"))
	m.hud.add_child(m.word_strip)
	m.word_strip.setup(m)
	# The single announcement channel. Added late so it draws over the other
	# HUD cards, and anchored to the live viewport like everything else.
	m.feed = Control.new()
	m.feed.set_script(load("res://hud/event_feed.gd"))
	m.hud.add_child(m.feed)
	m.feed.setup(m)
	m.hud.add_child(preload("res://hud/glyph_warm.gd").new())
	m.settings_panel = Control.new()
	m.settings_panel.set_script(load("res://hud/settings_panel.gd"))
	m.settings_panel.visible = false
	m.hud.add_child(m.settings_panel)
	m.settings_panel.setup(m)
	# a portrait window gets a "turn your phone" prompt and a paused game (#5).
	# Its own layer, not under the HUD, so it covers everything
	m.rotate_prompt = CanvasLayer.new()
	m.rotate_prompt.set_script(load("res://hud/rotate_prompt.gd"))
	m.add_child(m.rotate_prompt)
	m._update_hud()


# The version shown on the title. tools/stamp_version.sh writes the build's
# tag and short commit into res://build_label.txt right before an export (the
# file is gitignored, and each preset's include_filter packs it). A plain
# editor or source run has no stamp and says "dev", so a screenshot can never
# claim a release it did not come from.
static func build_label() -> String:
	if FileAccess.file_exists("res://build_label.txt"):
		var s := FileAccess.get_file_as_string("res://build_label.txt").strip_edges()
		if s != "":
			return s
	return "dev"


static func hud_label(m: Node2D, pos: Vector2, size_px: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size_px)
	m.hud.add_child(l)
	return l


# The HUD was composed against the 1280x720 reference frame, and stretch
# aspect "expand" makes the real viewport that frame grown along one axis:
# wider than 1280 on a landscape phone, taller than 720 in portrait. A label
# holding size.x = 1280 therefore centres its text on x=640 instead of on the
# middle of the screen, and a line placed at y=686 floats up the picture
# instead of sitting on the bottom edge.
#
# These pin an element to the live viewport with anchors, which re-solve on
# rotation with nothing listening for a resize. Anchors and then offsets are
# both written outright, in that order: assigning an anchor rewrites the
# offsets to preserve the current rect, so setting offsets afterwards is what
# makes the result independent of wherever the node was first placed.

static func pin_wide(c: Control, h: float, v_rule: float = 0.0) -> void:
	# full screen width, so CENTER-aligned text centres on the middle of the
	# screen instead of on x=640. v_rule picks which horizontal rule the
	# authored y is measured from: 0 the top edge, 0.5 the middle, 1 the
	# bottom. Everything sharing a rule shifts together, so a stack of lines
	# keeps the spacing it was composed with.
	var y := c.position.y - REF_H * v_rule
	c.anchor_left = 0.0
	c.anchor_right = 1.0
	c.anchor_top = v_rule
	c.anchor_bottom = v_rule
	c.offset_left = 0.0
	c.offset_right = 0.0
	c.offset_top = y
	c.offset_bottom = y + h


static func pin_box(c: Control, w: float, h: float, h_rule: float, v_rule: float) -> void:
	# a fixed-size element measured in from a chosen corner or rule: (0, 1) the
	# bottom-left, (1, 1) the bottom-right, (0.5, 0.5) the middle of the
	# screen. Elements composed as one cluster share a rule so they travel
	# together rather than each hugging a different edge and pulling apart.
	#
	# Pass w or h as 0 to leave that axis to the node: a Control never shrinks
	# below its own minimum size, so an auto-sized Label still fits its text.
	# Anchoring both sides to the same rule also keeps the rect offset-driven,
	# which is what lets the combo bar write size.x every frame as it drains.
	var p := c.position - Vector2(REF_W * h_rule, REF_H * v_rule)
	c.anchor_left = h_rule
	c.anchor_right = h_rule
	c.anchor_top = v_rule
	c.anchor_bottom = v_rule
	c.offset_left = p.x
	c.offset_right = p.x + w
	c.offset_top = p.y
	c.offset_bottom = p.y + h
