class_name HumanAppearance
extends RefCounted

const Form := preload("res://entities/form.gd")
const Gait := preload("res://entities/gait.gd")

const MAX_LOCAL_RADIUS := 48.0
const MAX_SWAY := 1.5
const PHONE_HELD_FORWARD := 24.0
const PHONE_RAISED_FORWARD := 30.0
# how far a head turns from the shoulders to look at something
const HEAD_TURN_MAX := 1.1
# the free arm's swing, forward and back, at a full walk
const ARM_SWING := 6.0
# what an owner's hands are busy with: both on the phone (held, raised), the
# phone at one ear (call), nothing but the leash (free), or a coffee (cup)
const HABITS := ["held", "raised", "call", "free", "cup"]
const DRAW_MARGIN := 3.0
const PROFILE_IDS := [
	"compact_short_cap",
	"tall_long_glasses",
	"broad_bun_sunglasses",
	"medium_bald_spot_glasses",
	"narrow_short_beanie",
	"rounded_long_cap",
]
const REQUIRED_FIELDS := [
	"id",
	"name",
	"size_scale",
	"body_size",
	"head_radius",
	"head_forward_offset",
	"foot_radius",
	"foot_spread",
	"step_distance",
	"arm_width",
	"skin_color",
	"shirt_color",
	"pants_color",
	"hair_color",
	"hair_style",
	"headwear_style",
	"headwear_color",
	"eyewear_style",
	"eyewear_color",
	"phone_size",
	"phone_body_color",
	"phone_screen_color",
	"phone_accent_color",
	"phone_treatment",
]
const POSITIVE_FLOAT_FIELDS := [
	"size_scale",
	"head_radius",
	"head_forward_offset",
	"foot_radius",
	"foot_spread",
	"step_distance",
	"arm_width",
]
const POSITIVE_VECTOR_FIELDS := ["body_size", "phone_size"]
const COLOR_FIELDS := [
	"skin_color",
	"shirt_color",
	"pants_color",
	"hair_color",
	"headwear_color",
	"eyewear_color",
	"phone_body_color",
	"phone_screen_color",
	"phone_accent_color",
]
const HAIR_STYLES := ["short", "long", "bun", "bald_spot"]
const HEADWEAR_STYLES := ["none", "cap", "beanie"]
const EYEWEAR_STYLES := ["none", "glasses", "sunglasses"]
const PHONE_TREATMENTS := ["plain", "bumper", "sticker"]

const PROFILES := {
	"compact_short_cap": {
		"id": "compact_short_cap",
		"name": "Compact Short-Hair Cap",
		"size_scale": 0.94,
		"body_size": Vector2(13.0, 14.0),
		"head_radius": 8.5,
		"head_forward_offset": 5.0,
		"foot_radius": 4.5,
		"foot_spread": 6.5,
		"step_distance": 13.0,
		"arm_width": 4.5,
		"skin_color": Color(0.78, 0.59, 0.45),
		"shirt_color": Color(0.38, 0.49, 0.66),
		"pants_color": Color(0.22, 0.25, 0.31),
		"hair_color": Color(0.25, 0.18, 0.12),
		"hair_style": "short",
		"headwear_style": "cap",
		"headwear_color": Color(0.72, 0.30, 0.25),
		"eyewear_style": "none",
		"eyewear_color": Color(0.10, 0.10, 0.12),
		"phone_size": Vector2(12.0, 18.0),
		"phone_body_color": Color(0.08, 0.09, 0.12),
		"phone_screen_color": Color(0.63, 0.82, 1.0),
		"phone_accent_color": Color(0.72, 0.30, 0.25),
		"phone_treatment": "plain",
	},
	"tall_long_glasses": {
		"id": "tall_long_glasses",
		"name": "Tall Long-Hair Glasses",
		"size_scale": 1.05,
		"body_size": Vector2(15.0, 13.0),
		"head_radius": 8.0,
		"head_forward_offset": 5.5,
		"foot_radius": 4.2,
		"foot_spread": 7.0,
		"step_distance": 14.2,
		"arm_width": 4.0,
		"skin_color": Color(0.52, 0.34, 0.25),
		"shirt_color": Color(0.24, 0.56, 0.55),
		"pants_color": Color(0.20, 0.24, 0.29),
		"hair_color": Color(0.12, 0.09, 0.08),
		"hair_style": "long",
		"headwear_style": "none",
		"headwear_color": Color(0.24, 0.56, 0.55),
		"eyewear_style": "glasses",
		"eyewear_color": Color(0.12, 0.12, 0.14),
		"phone_size": Vector2(11.0, 18.0),
		"phone_body_color": Color(0.12, 0.13, 0.16),
		"phone_screen_color": Color(0.72, 0.88, 0.96),
		"phone_accent_color": Color(0.90, 0.70, 0.26),
		"phone_treatment": "bumper",
	},
	"broad_bun_sunglasses": {
		"id": "broad_bun_sunglasses",
		"name": "Broad Bun Sunglasses",
		"size_scale": 1.08,
		"body_size": Vector2(13.5, 17.0),
		"head_radius": 9.2,
		"head_forward_offset": 4.8,
		"foot_radius": 4.8,
		"foot_spread": 7.5,
		"step_distance": 12.2,
		"arm_width": 5.0,
		"skin_color": Color(0.88, 0.72, 0.58),
		"shirt_color": Color(0.64, 0.38, 0.55),
		"pants_color": Color(0.29, 0.25, 0.34),
		"hair_color": Color(0.40, 0.25, 0.15),
		"hair_style": "bun",
		"headwear_style": "none",
		"headwear_color": Color(0.64, 0.38, 0.55),
		"eyewear_style": "sunglasses",
		"eyewear_color": Color(0.06, 0.07, 0.09),
		"phone_size": Vector2(13.0, 18.0),
		"phone_body_color": Color(0.15, 0.10, 0.16),
		"phone_screen_color": Color(0.76, 0.82, 1.0),
		"phone_accent_color": Color(0.96, 0.76, 0.30),
		"phone_treatment": "sticker",
	},
	"medium_bald_spot_glasses": {
		"id": "medium_bald_spot_glasses",
		"name": "Medium Bald-Spot Glasses",
		"size_scale": 1.0,
		"body_size": Vector2(14.5, 15.0),
		"head_radius": 9.4,
		"head_forward_offset": 4.5,
		"foot_radius": 4.6,
		"foot_spread": 7.0,
		"step_distance": 11.9,
		"arm_width": 4.8,
		"skin_color": Color(0.68, 0.47, 0.34),
		"shirt_color": Color(0.48, 0.55, 0.34),
		"pants_color": Color(0.28, 0.29, 0.25),
		"hair_color": Color(0.20, 0.15, 0.11),
		"hair_style": "bald_spot",
		"headwear_style": "none",
		"headwear_color": Color(0.48, 0.55, 0.34),
		"eyewear_style": "glasses",
		"eyewear_color": Color(0.18, 0.14, 0.12),
		"phone_size": Vector2(12.0, 17.0),
		"phone_body_color": Color(0.09, 0.11, 0.10),
		"phone_screen_color": Color(0.66, 0.86, 0.78),
		"phone_accent_color": Color(0.48, 0.55, 0.34),
		"phone_treatment": "plain",
	},
	"narrow_short_beanie": {
		"id": "narrow_short_beanie",
		"name": "Narrow Short-Hair Beanie",
		"size_scale": 0.98,
		"body_size": Vector2(15.5, 12.0),
		"head_radius": 8.3,
		"head_forward_offset": 5.5,
		"foot_radius": 4.2,
		"foot_spread": 6.2,
		"step_distance": 14.2,
		"arm_width": 4.0,
		"skin_color": Color(0.39, 0.27, 0.21),
		"shirt_color": Color(0.72, 0.48, 0.24),
		"pants_color": Color(0.18, 0.22, 0.28),
		"hair_color": Color(0.08, 0.07, 0.07),
		"hair_style": "short",
		"headwear_style": "beanie",
		"headwear_color": Color(0.26, 0.38, 0.58),
		"eyewear_style": "sunglasses",
		"eyewear_color": Color(0.05, 0.06, 0.08),
		"phone_size": Vector2(11.0, 18.0),
		"phone_body_color": Color(0.08, 0.09, 0.13),
		"phone_screen_color": Color(0.70, 0.84, 1.0),
		"phone_accent_color": Color(0.26, 0.38, 0.58),
		"phone_treatment": "bumper",
	},
	"rounded_long_cap": {
		"id": "rounded_long_cap",
		"name": "Rounded Long-Hair Cap",
		"size_scale": 1.03,
		"body_size": Vector2(13.0, 16.0),
		"head_radius": 8.8,
		"head_forward_offset": 5.0,
		"foot_radius": 4.7,
		"foot_spread": 7.2,
		"step_distance": 12.8,
		"arm_width": 4.6,
		"skin_color": Color(0.93, 0.79, 0.66),
		"shirt_color": Color(0.38, 0.43, 0.62),
		"pants_color": Color(0.25, 0.23, 0.31),
		"hair_color": Color(0.58, 0.39, 0.20),
		"hair_style": "long",
		"headwear_style": "cap",
		"headwear_color": Color(0.34, 0.62, 0.48),
		"eyewear_style": "none",
		"eyewear_color": Color(0.12, 0.12, 0.14),
		"phone_size": Vector2(12.0, 18.0),
		"phone_body_color": Color(0.13, 0.12, 0.16),
		"phone_screen_color": Color(0.78, 0.88, 1.0),
		"phone_accent_color": Color(0.34, 0.62, 0.48),
		"phone_treatment": "sticker",
	},
}


static func profile_ids() -> PackedStringArray:
	return PackedStringArray(PROFILE_IDS)


static func get_profile(profile_id: String) -> Dictionary:
	var resolved_id := profile_id if PROFILES.has(profile_id) else String(PROFILE_IDS[0])
	var canonical: Dictionary = PROFILES[resolved_id]
	return canonical.duplicate(true)


static func profile_id_for_key(key: int) -> String:
	var count := PROFILE_IDS.size()
	var index := ((key % count) + count) % count
	return String(PROFILE_IDS[index])


static func profile_for_key(key: int) -> Dictionary:
	return get_profile(profile_id_for_key(key))


static func _is_finite_vector(value: Vector2) -> bool:
	return is_finite(value.x) and is_finite(value.y)


static func _is_valid_color(value: Variant) -> bool:
	if typeof(value) != TYPE_COLOR:
		return false
	var color: Color = value
	return (
		is_finite(color.r)
		and is_finite(color.g)
		and is_finite(color.b)
		and is_finite(color.a)
		and color.r >= 0.0
		and color.r <= 1.0
		and color.g >= 0.0
		and color.g <= 1.0
		and color.b >= 0.0
		and color.b <= 1.0
		and color.a >= 0.0
		and color.a <= 1.0
	)


static func _geometry_radius(profile: Dictionary) -> float:
	var body_size: Vector2 = profile["body_size"]
	var phone_size: Vector2 = profile["phone_size"]
	var body_extent := body_size.length() + MAX_SWAY
	var head_extent := (
		float(profile["head_forward_offset"])
		+ float(profile["head_radius"]) * 2.35
		+ DRAW_MARGIN
	)
	var feet_extent := Vector2(
		float(profile["step_distance"]) + float(profile["foot_radius"]),
		float(profile["foot_spread"]) + float(profile["foot_radius"])
	).length()
	var phone_extent := (
		Vector2(
			PHONE_RAISED_FORWARD + phone_size.y * 0.5,
			phone_size.x * 0.5
		).length()
		+ DRAW_MARGIN
	)
	return maxf(body_extent, maxf(head_extent, maxf(feet_extent, phone_extent))) * float(
		profile["size_scale"]
	)


static func validation_errors(profile: Dictionary) -> PackedStringArray:
	var errors := PackedStringArray()
	var has_missing_field := false
	for field: String in REQUIRED_FIELDS:
		if not profile.has(field):
			errors.append("missing field: " + field)
			has_missing_field = true
	for field: Variant in profile.keys():
		if typeof(field) != TYPE_STRING or not REQUIRED_FIELDS.has(String(field)):
			errors.append("unexpected field: " + String(field))
	if has_missing_field:
		return errors

	for field: String in ["id", "name"]:
		var value: Variant = profile[field]
		if typeof(value) != TYPE_STRING or String(value).strip_edges().is_empty():
			errors.append(field + " must be a non-empty String")
	for field: String in POSITIVE_FLOAT_FIELDS:
		var value: Variant = profile[field]
		if typeof(value) != TYPE_FLOAT or not is_finite(float(value)) or float(value) <= 0.0:
			errors.append(field + " must be a finite float greater than zero")
	for field: String in POSITIVE_VECTOR_FIELDS:
		var value: Variant = profile[field]
		if (
			typeof(value) != TYPE_VECTOR2
			or not _is_finite_vector(value)
			or (value as Vector2).x <= 0.0
			or (value as Vector2).y <= 0.0
		):
			errors.append(field + " must have finite positive components")
	for field: String in COLOR_FIELDS:
		if not _is_valid_color(profile[field]):
			errors.append(field + " must be a finite Color in [0.0, 1.0]")
	if typeof(profile["hair_style"]) != TYPE_STRING or not HAIR_STYLES.has(profile["hair_style"]):
		errors.append("hair_style must be one of: short, long, bun, bald_spot")
	if (
		typeof(profile["headwear_style"]) != TYPE_STRING
		or not HEADWEAR_STYLES.has(profile["headwear_style"])
	):
		errors.append("headwear_style must be one of: none, cap, beanie")
	if (
		typeof(profile["eyewear_style"]) != TYPE_STRING
		or not EYEWEAR_STYLES.has(profile["eyewear_style"])
	):
		errors.append("eyewear_style must be one of: none, glasses, sunglasses")
	if (
		typeof(profile["phone_treatment"]) != TYPE_STRING
		or not PHONE_TREATMENTS.has(profile["phone_treatment"])
	):
		errors.append("phone_treatment must be one of: plain, bumper, sticker")
	if errors.is_empty():
		var radius := _geometry_radius(profile)
		if not is_finite(radius):
			errors.append("generated geometry must be finite")
		elif radius > MAX_LOCAL_RADIUS:
			errors.append("generated geometry exceeds MAX_LOCAL_RADIUS")
	return errors


static func _to_canvas(
	local_point: Vector2,
	origin: Vector2,
	forward: Vector2,
	side: Vector2
) -> Vector2:
	return origin + forward * local_point.x + side * local_point.y


static func _ellipse_points(
	center: Vector2,
	half_extents: Vector2,
	origin: Vector2,
	forward: Vector2,
	side: Vector2
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(20):
		var angle := TAU * float(index) / 20.0
		points.append(
			_to_canvas(
				center + Vector2(cos(angle) * half_extents.x, sin(angle) * half_extents.y),
				origin,
				forward,
				side
			)
		)
	return points


static func _rect_points(
	center: Vector2,
	half_extents: Vector2,
	origin: Vector2,
	forward: Vector2,
	side: Vector2
) -> PackedVector2Array:
	return PackedVector2Array([
		_to_canvas(center + Vector2(-half_extents.x, -half_extents.y), origin, forward, side),
		_to_canvas(center + Vector2(half_extents.x, -half_extents.y), origin, forward, side),
		_to_canvas(center + Vector2(half_extents.x, half_extents.y), origin, forward, side),
		_to_canvas(center + Vector2(-half_extents.x, half_extents.y), origin, forward, side),
	])


static func _arc_points(
	center: Vector2,
	radius: float,
	start_angle: float,
	end_angle: float,
	point_count: int,
	origin: Vector2,
	forward: Vector2,
	side: Vector2
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(point_count):
		var weight := float(index) / float(point_count - 1)
		var angle := lerpf(start_angle, end_angle, weight)
		points.append(
			_to_canvas(
				center + Vector2(cos(angle), sin(angle)) * radius,
				origin,
				forward,
				side
			)
		)
	return points


# Seen from above you see the top of a head, so hair covers the crown and
# only a crescent of face shows toward where they are looking, with ears at
# the sides. A thin arc of hair round the back of a skin circle read as bald.
# Light comes from the upper left, as everywhere in the game.
const LIGHT_DIR := Vector2(-0.6, -0.8)


static func _disc_points(c: Vector2, r: Vector2, facing: Vector2, n := 18) -> PackedVector2Array:
	var side := facing.orthogonal()
	var pts := PackedVector2Array()
	for k in range(n):
		var a := TAU * float(k) / float(n)
		pts.append(c + facing * cos(a) * r.x + side * sin(a) * r.y)
	return pts


# What the weather puts people in: a raincoat with the hood up in the rain, a
# winter coat, a scarf and a woolly hat in the snow, sunglasses (and now and
# then a sunhat) on a sunny seafront; a scarf in the wind. `key` is the
# person's own stable number, so the same person dresses the same way.
const RAINCOATS := [Color(0.96, 0.80, 0.20), Color(0.20, 0.30, 0.52), Color(0.80, 0.24, 0.22), Color(0.26, 0.52, 0.40)]
const WOOLS := [Color(0.42, 0.22, 0.20), Color(0.24, 0.28, 0.36), Color(0.36, 0.34, 0.30), Color(0.20, 0.36, 0.32)]
const SCARVES := [Color(0.86, 0.24, 0.26), Color(0.94, 0.80, 0.30), Color(0.30, 0.56, 0.80), Color(0.92, 0.92, 0.88)]


# the walk's [weather, level, night], read from the Game autoload when there is
# one: scripts that tests load before the autoload exists cannot name Game
static func env(node: Node) -> Array:
	var g: Node = node.get_node_or_null("/root/Game") if node != null and node.is_inside_tree() else null
	if g == null:
		return ["clear", "", false]
	return [String(g.get("weather")), String(g.get("level_id")), bool(g.get("night"))]


static func outfit(weather: String, level: String, night: bool, key: int, shirt: Color, headwear: String,
		headwear_col: Color, eyewear: String) -> Dictionary:
	var o := {"shirt": shirt, "headwear": headwear, "headwear_col": headwear_col, "eyewear": eyewear,
		"scarf": Color(0, 0, 0, 0), "coat": false}
	var k := absi(key)
	match weather:
		"rain":
			o["shirt"] = RAINCOATS[k % RAINCOATS.size()]
			o["headwear"] = "hood"
			o["headwear_col"] = o["shirt"]
			o["coat"] = true
		"snow":
			o["shirt"] = WOOLS[k % WOOLS.size()]
			o["coat"] = true
			o["scarf"] = SCARVES[(k / 4) % SCARVES.size()]
			if headwear == "none" or headwear == "cap":
				o["headwear"] = "beanie"
				o["headwear_col"] = SCARVES[(k / 4 + 1) % SCARVES.size()]
		"wind":
			if k % 2 == 0:
				o["scarf"] = SCARVES[(k / 2) % SCARVES.size()]
		_:
			if level == "beach" and not night:
				if eyewear == "none" and k % 2 == 0:
					o["eyewear"] = "sunglasses"
				if headwear == "none" and k % 3 == 0:
					o["headwear"] = "sunhat"
					o["headwear_col"] = Color(0.92, 0.84, 0.62)
	return o


# The rounded forms need a batch. A canvas item gets one of its own for the
# length of one drawing; a batch is used as it is.
static func _batch(canvas: Object) -> ShapeBatch:
	if canvas is ShapeBatch:
		return canvas
	return ShapeBatch.new(canvas) if canvas is CanvasItem else null


# long hair falling down the back, over the shoulders: drawn before the body
static func draw_hair_fall(canvas: Object, center: Vector2, facing: Vector2, r: float, hair: Color) -> void:
	var b := _batch(canvas)
	if b == null:
		canvas.draw_colored_polygon(_disc_points(center - facing * r * 1.05, Vector2(r * 1.15, r * 1.05), facing), hair.darkened(0.12))
		return
	b.rigid(hash([1, r, hair]), center, facing, _build_hair_fall.bind(r, hair))
	if b != canvas:
		b.flush()


static func _build_hair_fall(b: ShapeBatch, facing: Vector2, r: float, hair: Color) -> void:
	var center := Vector2.ZERO
	var side := facing.orthogonal()
	var dark := hair.darkened(0.14)
	var rows := Form.smooth([
		[center, r * 0.95, hair, dark], [center - facing * r * 1.0, r * 1.04, hair, dark],
		[center - facing * r * 1.7, r * 0.86, hair, dark], [center - facing * r * 2.15, r * 0.42, hair, dark]])
	Form.outline(b, rows, 0.8)
	Form.tube(b, rows, 0.12, 0.4)
	for k in range(5):
		var x := (float(k) - 2.0) * 0.38
		Form.lock(b, center - facing * r * 0.7 + side * r * x, -facing, r * 1.35, r * 0.16,
			hair.lightened(0.12) if k % 2 == 0 else dark, -x * r * 0.3)


# An arm: a sleeve from the shoulder to `cuff`, the bare forearm after it and
# the hand, one shaded form with its ink line. `sleeve_to` is how far down the
# forearm the sleeve comes, 0 the elbow and 1 the hand.
static func _draw_arm(b: ShapeBatch, shoulder: Vector2, elbow: Vector2, hand: Vector2, w: float, sleeve: Color, skin: Color,
		sleeve_to := 0.12) -> void:
	var cuff := elbow.lerp(hand, sleeve_to)
	var upper := Form.smooth([[shoulder, w * 0.62, sleeve, sleeve.darkened(0.08)], [elbow, w * 0.55, sleeve, sleeve.darkened(0.08)],
		[cuff, w * 0.52, sleeve, sleeve.darkened(0.08)]], 2)
	var lower := [[elbow, w * 0.40, skin, skin.darkened(0.08)], [elbow.lerp(hand, 0.6), w * 0.36, skin, skin.darkened(0.08)],
		[hand, w * 0.30, skin, skin.darkened(0.08)]]
	Form.outline(b, lower, 0.7)
	b.circle(hand, w * 0.52 + 0.7, Form.INK)
	Form.outline(b, upper, 0.7)
	Form.tube(b, lower, 0.12, 0.36)
	Form.tube(b, upper, 0.12, 0.40)
	var fwd := (hand - elbow).normalized()
	Form.lump(b, hand, Vector2(w * 0.56, w * 0.50), fwd if fwd != Vector2.ZERO else Vector2.RIGHT, skin, skin.darkened(0.06), 0.12, 0.34)


# The same arm, drawn once for each pose: put down by the hand, the elbow kept
# to half a pixel and the shoulder, under the head, to one, in the frame of
# whoever faces `facing`.
static func _draw_arm_kept(b: ShapeBatch, facing: Vector2, shoulder: Vector2, elbow: Vector2, hand: Vector2, w: float,
		sleeve: Color, skin: Color, sleeve_to := 0.12) -> void:
	var side := facing.orthogonal()
	var up := shoulder - hand
	var mid := elbow - hand
	var pose := [roundf(up.dot(facing)), roundf(up.dot(side)), snappedf(mid.dot(facing), 0.5), snappedf(mid.dot(side), 0.5)]
	b.rigid(hash(["arm", pose, w, sleeve, skin, sleeve_to]), hand, facing, _build_arm.bind(pose, w, sleeve, skin, sleeve_to), true, Form.THIN_TURNS)


static func _build_arm(b: ShapeBatch, facing: Vector2, pose: Array, w: float, sleeve: Color, skin: Color, sleeve_to: float) -> void:
	var side := facing.orthogonal()
	_draw_arm(b, facing * pose[0] + side * pose[1], facing * pose[2] + side * pose[3], Vector2.ZERO, w, sleeve, skin, sleeve_to)


static func _build_held_arms(b: ShapeBatch, facing: Vector2, from: Vector2, to: Vector2, out: float, w: float, sleeve: Color, skin: Color) -> void:
	var side := facing.orthogonal()
	for sg: float in [-1.0, 1.0]:
		var elbow := from.lerp(to, 0.45) + Vector2(0.0, out)
		_draw_arm(b, facing * from.x + side * from.y * sg, facing * elbow.x + side * elbow.y * sg, facing * to.x + side * to.y * sg, w, sleeve, skin)


# A shoe seen from above: the toe rounder than the heel, a pale sole showing
static func _draw_shoe(b: ShapeBatch, at: Vector2, facing: Vector2, length: float, w: float, col: Color) -> void:
	b.rigid(hash([2, length, w, col]), at, facing, _build_shoe.bind(length, w, col))


static func _build_shoe(b: ShapeBatch, facing: Vector2, length: float, w: float, col: Color) -> void:
	var at := Vector2.ZERO
	var rows := Form.smooth([[at - facing * length * 0.95, w * 0.35, col, col], [at - facing * length * 0.55, w * 0.78, col, col],
		[at + facing * length * 0.30, w, col, col], [at + facing * length * 0.80, w * 0.72, col, col], [at + facing * length, w * 0.25, col, col]], 2)
	Form.outline(b, rows, 1.3)
	Form.outline(b, rows, 0.55, Color(0.90, 0.88, 0.83))
	Form.tube(b, rows, 0.16, 0.36)
	for k in range(2):
		var c := at + facing * length * (0.12 - 0.34 * float(k))
		b.line(c - facing.orthogonal() * w * 0.4, c + facing.orthogonal() * w * 0.4, Color(0.92, 0.90, 0.86), 0.7)


# shoulders: wider than deep, rounded over, lit from the upper left
static func draw_torso(canvas: Object, center: Vector2, facing: Vector2, half: Vector2, col: Color,
		coat := false, scarf := Color(0, 0, 0, 0)) -> void:
	var h := half * (1.08 if coat else 1.0)
	var b := _batch(canvas)
	if b == null:
		canvas.draw_colored_polygon(_disc_points(center, h, facing), col)
		return
	b.rigid(hash([3, h, col, coat, scarf]), center, facing, _build_torso.bind(h, col, coat, scarf))
	if b != canvas:
		b.flush()


static func _build_torso(b: ShapeBatch, facing: Vector2, h: Vector2, col: Color, coat: bool, scarf: Color) -> void:
	var center := Vector2.ZERO
	var side := facing.orthogonal()
	var dark := col.darkened(0.10)
	# from one shoulder to the other: the round of each arm, the back between
	var rows: Array = []
	for i in range(15):
		var a := PI * (float(i) / 14.0 - 0.5)
		rows.append([center + side * h.y * sin(a), h.x * pow(maxf(cos(a), 0.0), 0.72), col, dark])
	Form.outline(b, rows, 0.9)
	Form.tube(b, rows, 0.14, 0.42)
	# where the sleeves are sewn on, and a crease or two down the back
	var seam := col.darkened(0.24)
	for sg: float in [-1.0, 1.0]:
		var q := center + side * h.y * 0.66 * sg
		b.line(q - facing * h.x * 0.62, q - side * h.y * 0.06 * sg, seam, 0.7)
		b.line(q - side * h.y * 0.06 * sg, q + facing * h.x * 0.62, seam, 0.7)
		b.line(center - facing * h.x * 0.86 + side * h.y * 0.16 * sg, center - facing * h.x * 0.50 + side * h.y * 0.24 * sg, seam, 0.6)
	if coat:
		# the coat's collar standing up round the neck, and its front seam
		b.polygon(_disc_points(center + facing * h.x * 0.25, Vector2(h.x * 0.42, h.y * 0.62) + Vector2(0.8, 0.8), facing), Form.INK)
		Form.lump(b, center + facing * h.x * 0.25, Vector2(h.x * 0.42, h.y * 0.62), facing, col.darkened(0.10), col.darkened(0.2), 0.12, 0.3)
		b.line(center + facing * h.x * 0.45, center + facing * h.x * 0.98, col.darkened(0.4), 1.2)
	else:
		b.polygon(_disc_points(center + facing * h.x * 0.20, Vector2(h.x * 0.46, h.y * 0.44), facing), col.darkened(0.26))
	if scarf.a > 0.0:
		_draw_scarf(b, center, facing, h, scarf)


static func _draw_scarf(b: ShapeBatch, center: Vector2, facing: Vector2, h: Vector2, scarf: Color) -> void:
	var side := facing.orthogonal()
	# wrapped round the neck, one end hanging down the front
	var tail := [[center + facing * h.x * 0.5 + side * h.y * 0.3, h.y * 0.12, scarf, scarf.darkened(0.1)],
		[center + facing * h.x * 1.12 + side * h.y * 0.42, h.y * 0.12, scarf, scarf.darkened(0.1)]]
	Form.outline(b, tail, 0.7)
	b.polygon(_disc_points(center + facing * h.x * 0.32, Vector2(h.x * 0.34, h.y * 0.56) + Vector2(0.8, 0.8), facing), Form.INK)
	Form.tube(b, tail, 0.12, 0.4)
	Form.lump(b, center + facing * h.x * 0.32, Vector2(h.x * 0.34, h.y * 0.56), facing, scarf, scarf.darkened(0.12), 0.14, 0.4)


static func draw_head(canvas: Object, center: Vector2, facing: Vector2, r: float, skin: Color, hair: Color,
		hair_style: String, headwear := "none", headwear_col := Color.BLACK) -> void:
	var b := _batch(canvas)
	if b == null:
		canvas.draw_circle(center, r, skin)
		return
	b.rigid(hash([4, r, skin, hair, hair_style, headwear, headwear_col]), center, facing,
		_build_head.bind(r, skin, hair, hair_style, headwear, headwear_col))
	if b != canvas:
		b.flush()


static func _build_head(b: ShapeBatch, facing: Vector2, r: float, skin: Color, hair: Color, hair_style: String,
		headwear: String, headwear_col: Color) -> void:
	var center := Vector2.ZERO
	var side := facing.orthogonal()
	var ink := clampf(r * 0.09, 0.5, 0.9)
	var skin_dark := skin.darkened(0.08)
	for s2: float in [-1.0, 1.0]:
		var ear := center + side * s2 * r * 0.95 + facing * r * 0.10
		b.circle(ear, r * 0.27 + ink, Form.INK)
		b.circle(ear, r * 0.27, skin.darkened(0.08))
		b.circle(ear + facing * r * 0.04, r * 0.13, skin.darkened(0.24))
	# the nose, poking out ahead of the brow: which way they face, at a glance
	var nose := center + facing * r * 1.02
	b.circle(nose, r * 0.20 + ink, Form.INK)
	b.circle(center, r + ink, Form.INK)
	Form.lump(b, center, Vector2(r, r), facing, skin, skin_dark, 0.12, 0.36)
	b.circle(nose - facing * r * 0.04, r * 0.20, skin.lightened(0.04))
	var crown := center - facing * r * 0.30
	var hair_dark := hair.darkened(0.12)
	var lit := hair.lightened(0.16)
	match hair_style:
		"bald":
			b.circle(crown + LIGHT_DIR * r * 0.30, r * 0.16, skin.lightened(0.3))
		"bald_spot":
			# the hair a ring round a shiny crown: the joke is meant to show
			_draw_hair_cap(b, crown, facing, r * 0.98, hair, hair_dark, lit, ink, 0)
			var spot := crown - facing * r * 0.06
			Form.lump(b, spot, Vector2(r * 0.54, r * 0.52), facing, skin, skin_dark, 0.14, 0.3)
			b.circle(spot + LIGHT_DIR * r * 0.20, r * 0.14, skin.lightened(0.4))
		"curly":
			var curls: Array[Vector2] = []
			for k in range(9):
				var a := PI * 0.42 + PI * 1.16 * float(k) / 8.0
				curls.append(crown + (facing * cos(a) + side * sin(a)) * r * 0.74)
			for q: Vector2 in curls:
				b.circle(q, r * 0.36 + ink, Form.INK)
			for q: Vector2 in curls:
				Form.lump(b, q, Vector2(r * 0.36, r * 0.36), facing, hair, hair_dark, 0.16, 0.36)
			Form.lump(b, crown, Vector2(r * 0.80, r * 0.80), facing, hair, hair, 0.14, 0.2)
			for k in range(6):
				var a := TAU * float(k) / 6.0 + 0.4
				var q := crown + Vector2.from_angle(a) * r * 0.42
				b.arc(q, r * 0.17, a, a + 4.0, 6, lit if k % 2 == 0 else hair_dark, r * 0.07)
		_:
			if hair_style == "bun":
				b.circle(center - facing * r * 1.12, r * 0.50 + ink, Form.INK)
			_draw_hair_cap(b, crown, facing, r * (1.04 if hair_style == "long" else 0.98), hair, hair_dark, lit, ink, 1)
			if hair_style == "bun":
				var bun := center - facing * r * 1.12
				Form.lump(b, bun, Vector2(r * 0.50, r * 0.50), facing, hair, hair_dark, 0.16, 0.4)
				b.arc(bun, r * 0.28, 0.4, 4.6, 8, hair_dark, r * 0.08)
	match headwear:
		"cap":
			# a cap from above: the crown dome, its seams and button, the peak
			var dome := center - facing * r * 0.12
			b.polygon(_disc_points(center + facing * r * 1.0, Vector2(r * 0.62, r * 0.82) + Vector2(ink, ink), facing), Form.INK)
			Form.lump(b, center + facing * r * 1.0, Vector2(r * 0.62, r * 0.82), facing, headwear_col.darkened(0.14), headwear_col.darkened(0.2), 0.12, 0.3)
			b.circle(dome, r * 1.02 + ink, Form.INK)
			Form.lump(b, dome, Vector2(r * 1.02, r * 1.02), facing, headwear_col, headwear_col.darkened(0.1), 0.16, 0.42)
			for k in range(3):
				var d := facing.rotated(PI * float(k) / 3.0) * r * 0.92
				b.line(dome - d, dome + d, headwear_col.darkened(0.22), 0.6)
			b.circle(dome, r * 0.15, headwear_col.darkened(0.32))
		"hood":
			# a raincoat's hood up: it covers the hair, the face peers out the front
			var hc := center - facing * r * 0.18
			b.circle(hc, r * 1.16 + ink, Form.INK)
			Form.lump(b, hc, Vector2(r * 1.16, r * 1.16), facing, headwear_col, headwear_col.darkened(0.12), 0.16, 0.42)
			b.line(hc - facing * r * 1.05, hc + facing * r * 0.3, headwear_col.darkened(0.2), 0.7)
			b.polygon(_disc_points(center + facing * r * 0.56, Vector2(r * 0.52, r * 0.70), facing), headwear_col.darkened(0.42))
			b.polygon(_disc_points(center + facing * r * 0.60, Vector2(r * 0.42, r * 0.58), facing), skin)
			b.circle(nose - facing * r * 0.04, r * 0.18, skin.lightened(0.04))
		"helmet":
			# a hard hat, or a rider's: a shell with its ridge, a short peak
			var sc := center - facing * r * 0.08
			b.polygon(_disc_points(center + facing * r * 0.86, Vector2(r * 0.44, r * 0.80) + Vector2(ink, ink), facing), Form.INK)
			b.polygon(_disc_points(center + facing * r * 0.86, Vector2(r * 0.44, r * 0.80), facing), headwear_col.darkened(0.2))
			b.circle(sc, r * 1.12 + ink, Form.INK)
			Form.lump(b, sc, Vector2(r * 1.12, r * 1.12), facing, headwear_col, headwear_col.darkened(0.1), 0.28, 0.42)
			for x: float in [-0.34, 0.0, 0.34]:
				b.line(sc - facing * r * 0.86 + side * r * x, sc + facing * r * 0.86 + side * r * x, headwear_col.darkened(0.18), r * (0.16 if x == 0.0 else 0.09))
		"beret":
			# pulled over to one side, its stalk in the middle
			var bt := center - facing * r * 0.18 + side * r * 0.16
			b.circle(bt, r * 1.14 + ink, Form.INK)
			Form.lump(b, bt, Vector2(r * 1.14, r * 1.14), facing, headwear_col, headwear_col.darkened(0.14), 0.16, 0.42)
			b.circle(bt, r * 0.14, headwear_col.darkened(0.36))
		"sunhat":
			# a straw sunhat: a wide brim, woven round, with the crown and its band
			b.circle(center + Vector2(1.5, 2.0), r * 1.66, Color(0.05, 0.04, 0.06, 0.22))
			b.circle(center, r * 1.6 + ink, Form.INK)
			Form.lump(b, center, Vector2(r * 1.6, r * 1.6), facing, headwear_col, headwear_col.darkened(0.08), 0.10, 0.26)
			for k in range(2):
				b.arc(center, r * (1.22 + 0.2 * float(k)), 0.0, TAU, 24, headwear_col.darkened(0.14), 0.6)
			b.circle(center + Vector2(0.6, 0.9), r * 1.02, headwear_col.darkened(0.35))
			b.circle(center, r * 0.98, Color(0.70, 0.30, 0.24))
			Form.lump(b, center, Vector2(r * 0.84, r * 0.84), facing, headwear_col, headwear_col.darkened(0.08), 0.18, 0.36)
		"beanie":
			var bc := center - facing * r * 0.2
			b.circle(bc, r * 1.04 + ink, Form.INK)
			Form.lump(b, bc, Vector2(r * 1.04, r * 1.04), facing, headwear_col, headwear_col.darkened(0.1), 0.14, 0.42)
			for k in range(8):
				var d := Vector2.from_angle(TAU * float(k) / 8.0 + facing.angle())
				b.line(bc + d * r * 0.34, bc + d * r * 0.92, headwear_col.darkened(0.18), 0.6)
			var brow := center + facing * r * 0.62
			b.line(brow + side * r * 0.82, brow - side * r * 0.82, Form.INK, r * 0.34 + ink * 2.0)
			b.line(brow + side * r * 0.82, brow - side * r * 0.82, headwear_col.lightened(0.18), r * 0.34)
			b.circle(bc, r * 0.36 + ink, Form.INK)
			Form.lump(b, bc, Vector2(r * 0.36, r * 0.36), facing, headwear_col.lightened(0.34), headwear_col.lightened(0.2), 0.12, 0.3)


# A head of short or long hair from above: a rounded cap, a jagged fringe over
# the brow, and strands combed out from the whorl at the back.
static func _draw_hair_cap(b: ShapeBatch, crown: Vector2, facing: Vector2, r: float, hair: Color, dark: Color, lit: Color,
		ink: float, fringe: int) -> void:
	var side := facing.orthogonal()
	b.circle(crown, r + ink, Form.INK)
	if fringe > 0:
		for k in range(5):
			var x := (float(k) - 2.0) * 0.36
			Form.lock(b, crown + facing * r * 0.62 + side * r * x, (facing + side * (x * 0.6 + 0.12)).normalized(), r * (0.52 - absf(x) * 0.34) + ink, r * 0.52,
				Form.INK, r * 0.08)
	Form.lump(b, crown, Vector2(r, r), facing, hair, dark, 0.18, 0.42)
	if fringe > 0:
		for k in range(5):
			var x := (float(k) - 2.0) * 0.36
			Form.lock(b, crown + facing * r * 0.58 + side * r * x, (facing + side * (x * 0.6 + 0.12)).normalized(), r * (0.50 - absf(x) * 0.34), r * 0.44,
				hair if k % 2 == 0 else dark, r * 0.08)
	var whorl := crown - facing * r * 0.30 + side * r * 0.10
	for k in range(9):
		var d := facing.rotated(TAU * float(k) / 9.0 + 0.2)
		var reach := r * (0.95 if d.dot(facing) > 0.2 else 0.58)
		Form.lock(b, whorl + d * r * 0.14, d, reach, r * 0.10, lit if d.dot(LIGHT_DIR) > 0.35 else dark, r * 0.16)


static func draw_owner(
	canvas: Object,
	profile: Dictionary,
	origin: Vector2,
	forward: Vector2,
	gait_phase: float,
	gait_amount: float,
	phone_glow: float,
	phone_state: String,
	weather := "clear",
	level := "",
	night := false,
	key := 0,
	look := Vector2.ZERO,
	hand := Vector2(INF, INF)
) -> void:
	if (
		not _is_finite_vector(origin)
		or not is_finite(gait_phase)
		or not is_finite(gait_amount)
		or not is_finite(phone_glow)
	):
		return
	var active_profile := profile
	if not validation_errors(active_profile).is_empty():
		active_profile = get_profile(String(PROFILE_IDS[0]))
	var facing := forward
	if not _is_finite_vector(facing) or facing.is_zero_approx():
		facing = Vector2.UP
	else:
		facing = facing.normalized()
	var side := facing.orthogonal()
	var scale: float = active_profile["size_scale"]
	var amount := clampf(gait_amount, 0.0, 1.0)
	var glow := clampf(phone_glow, 0.0, 1.0)
	var body_size: Vector2 = active_profile["body_size"] * scale
	var head_radius: float = active_profile["head_radius"] * scale
	var head_center := Vector2(float(active_profile["head_forward_offset"]) * scale, 0.0)
	var foot_radius: float = active_profile["foot_radius"] * scale
	var foot_spread: float = active_profile["foot_spread"] * scale
	var step_distance: float = active_profile["step_distance"] * scale
	var arm_width: float = active_profile["arm_width"] * scale
	var skin_color: Color = active_profile["skin_color"]
	var shirt_color: Color = active_profile["shirt_color"]
	var pants_color: Color = active_profile["pants_color"]
	var hair_color: Color = active_profile["hair_color"]
	var headwear_color: Color = active_profile["headwear_color"]
	var eyewear_color: Color = active_profile["eyewear_color"]
	var phone_size: Vector2 = active_profile["phone_size"] * scale
	var phone_body_color: Color = active_profile["phone_body_color"]
	var phone_screen_base: Color = active_profile["phone_screen_color"]
	var phone_screen_color := Color(
		phone_screen_base.r,
		phone_screen_base.g,
		phone_screen_base.b,
		phone_screen_base.a * glow
	)
	var phone_accent_color: Color = active_profile["phone_accent_color"]
	var dress := outfit(weather, level, night, key, shirt_color, String(active_profile["headwear_style"]),
		headwear_color, String(active_profile["eyewear_style"]))
	shirt_color = dress["shirt"]
	headwear_color = dress["headwear_col"]
	# the foot on their left leads the phase here, so the sides are turned about
	var sway := -Gait.sway(gait_phase) * MAX_SWAY * amount * scale
	var turned := facing.rotated(-Gait.shoulders(gait_phase) * amount)
	var body_center := Vector2(0.0, sway)
	var left_foot := Vector2(Gait.foot(gait_phase, 1.0) * step_distance * amount,
		-foot_spread * (1.0 - Gait.PASS_IN * Gait.lift(gait_phase, 1.0) * amount))
	var right_foot := Vector2(Gait.foot(gait_phase, -1.0) * step_distance * amount,
		foot_spread * (1.0 - Gait.PASS_IN * Gait.lift(gait_phase, -1.0) * amount))
	var resolved_phone_state := phone_state if phone_state in HABITS else "held"
	var two_hands := resolved_phone_state == "held" or resolved_phone_state == "raised"
	# the head turns toward what they are looking at, as far as a neck goes
	var head_facing := facing
	if _is_finite_vector(look) and not look.is_zero_approx():
		head_facing = facing.rotated(clampf(facing.angle_to(look), -HEAD_TURN_MAX, HEAD_TURN_MAX))
	var phone_forward := (
		PHONE_RAISED_FORWARD if resolved_phone_state == "raised" else PHONE_HELD_FORWARD
	)
	var phone_center := Vector2(phone_forward * scale, 0.0)

	# shoes, the toes showing in front of the body
	var shoe := pants_color.darkened(0.35)
	var fb: ShapeBatch = canvas if canvas is ShapeBatch else null
	for foot: Vector2 in [left_foot, right_foot]:
		if fb != null:
			_draw_shoe(fb, _to_canvas(foot + Vector2(foot_radius * 0.35, 0.0), origin, facing, side), facing, foot_radius * 1.3, foot_radius * 0.86, shoe)
			if amount > 0.05:
				# the leg to it, seen past the coat as they step
				var hip := _to_canvas(Vector2(0.0, foot.y * 0.8), origin, facing, side)
				var ankle := _to_canvas(foot - Vector2(foot_radius * 0.2, 0.0), origin, facing, side)
				fb.line(hip, ankle, Form.INK, foot_radius * 1.45 + 1.4)
				fb.line(hip, ankle, pants_color, foot_radius * 1.45)
			continue
		canvas.draw_colored_polygon(_ellipse_points(foot + Vector2(foot_radius * 0.35, 0.0),
			Vector2(foot_radius * 1.25, foot_radius * 0.85), origin, facing, side), shoe)
	if String(active_profile["hair_style"]) == "long" and String(dress["headwear"]) != "hood":
		draw_hair_fall(canvas, _to_canvas(head_center, origin, facing, side), facing, head_radius, hair_color)
	draw_torso(canvas, _to_canvas(body_center, origin, facing, side), turned,
		Vector2(body_size.x * 0.88, body_size.y * 1.12), shirt_color, bool(dress["coat"]), dress["scarf"])
	# Hands and phone are at the chest: the head, its hair and its brim go over
	# them. Only a call is held up beside the head.
	var calling := resolved_phone_state == "call"
	if calling:
		_draw_owner_head(canvas, dress, String(active_profile["hair_style"]), head_center, origin, facing, side, head_facing,
			head_radius, scale, skin_color, hair_color, headwear_color, eyewear_color)
	if not two_hands:
		_draw_busy_hands(canvas, resolved_phone_state, origin, facing, side, hand, body_center, body_size,
			head_center, head_radius, scale, arm_width, skin_color, phone_body_color, phone_screen_color,
			gait_phase, amount, shirt_color)
		if not calling:
			_draw_owner_head(canvas, dress, String(active_profile["hair_style"]), head_center, origin, facing, side, head_facing,
				head_radius, scale, skin_color, hair_color, headwear_color, eyewear_color)
		return
	var one_each := fb != null and _is_finite_vector(hand)
	if one_each:
		# the leash in one hand, the phone in the other
		var grip := Vector2(hand.dot(facing), hand.dot(side)).limit_length(22.0 * scale)
		var ls := 1.0 if grip.y >= 0.0 else -1.0
		var by_phone := phone_center + Vector2(-phone_size.y * 0.45, -ls * phone_size.x * 0.36)
		for arm: Array in [[ls, grip], [-ls, by_phone]]:
			var from := body_center + Vector2(body_size.x * 0.32, body_size.y * 0.74 * float(arm[0]))
			var end_at: Vector2 = arm[1]
			_draw_arm(fb, _to_canvas(from, origin, facing, side),
				_to_canvas(from.lerp(end_at, 0.45) + Vector2(0.0, body_size.y * 0.18 * float(arm[0])), origin, facing, side),
				_to_canvas(end_at, origin, facing, side), arm_width * 1.25, shirt_color, skin_color)
	elif fb != null:
		# both arms out to the phone: they only ever move with the shoulders
		var from := body_center + Vector2(body_size.x * 0.45, body_size.y * 0.72)
		var to := phone_center + Vector2(-phone_size.y * 0.45, phone_size.x * 0.36)
		from.y -= sway
		fb.rigid(hash([7, from, to, arm_width, shirt_color, skin_color]), _to_canvas(Vector2(0.0, sway * 0.5), origin, facing, side), facing,
			_build_held_arms.bind(from, to, body_size.y * 0.16, arm_width * 1.25, shirt_color, skin_color))
	for arm_side in [-1.0, 1.0]:
		if fb != null:
			break
		var arm_start := body_center + Vector2(body_size.x * 0.45, body_size.y * 0.72 * arm_side)
		var arm_end := phone_center + Vector2(-phone_size.y * 0.45, phone_size.x * 0.36 * arm_side)
		canvas.draw_line(
			_to_canvas(arm_start, origin, facing, side),
			_to_canvas(arm_end, origin, facing, side),
			skin_color,
			arm_width,
			true
		)
		canvas.draw_circle(_to_canvas(arm_end, origin, facing, side), arm_width * 0.75, skin_color)

	var phone_half := Vector2(phone_size.y * 0.5, phone_size.x * 0.5)
	if String(active_profile["phone_treatment"]) == "bumper":
		canvas.draw_colored_polygon(
			_rect_points(
				phone_center,
				phone_half + Vector2(1.5, 1.5) * scale,
				origin,
				facing,
				side
			),
			phone_accent_color
		)
	canvas.draw_colored_polygon(
		_rect_points(phone_center, phone_half, origin, facing, side),
		phone_body_color
	)
	var screen_center := phone_center + Vector2(phone_size.y * 0.08, 0.0)
	var screen_half := Vector2(phone_size.y * 0.27, phone_size.x * 0.32)
	canvas.draw_colored_polygon(
		_rect_points(screen_center, screen_half, origin, facing, side),
		phone_screen_color
	)
	if String(active_profile["phone_treatment"]) == "sticker":
		canvas.draw_circle(
			_to_canvas(
				phone_center - Vector2(phone_size.y * 0.32, 0.0),
				origin,
				facing,
				side
			),
			maxf(1.0, phone_size.x * 0.12),
			phone_accent_color
		)
	_draw_owner_head(canvas, dress, String(active_profile["hair_style"]), head_center, origin, facing, side, head_facing,
		head_radius, scale, skin_color, hair_color, headwear_color, eyewear_color)
	if night:
		canvas.draw_circle(
			_to_canvas(head_center + Vector2(head_radius * 0.48, 0.0), origin, facing, side),
			head_radius * 0.46,
			Color(phone_screen_color.r, phone_screen_color.g, phone_screen_color.b, 0.22 * glow)
		)
		canvas.draw_circle(
			_to_canvas(screen_center, origin, facing, side),
			phone_size.y * 0.72,
			Color(phone_screen_color.r, phone_screen_color.g, phone_screen_color.b, 0.14 * glow)
		)


# One hand on the leash, the other on the phone at their ear, swinging free,
# or holding a coffee. hand is the leash hand's offset from origin on the
# canvas; without one it is out front on their right.
static func _draw_busy_hands(canvas: Object, habit: String, origin: Vector2, facing: Vector2, side: Vector2,
		hand: Vector2, body_center: Vector2, body_size: Vector2, head_center: Vector2, head_radius: float,
		scale: float, arm_width: float, skin: Color, phone_body: Color, phone_screen: Color,
		gait_phase: float, amount: float, sleeve: Color) -> void:
	var grip := Vector2(16.0 * scale, 7.0 * scale)
	if _is_finite_vector(hand):
		grip = Vector2(hand.dot(facing), hand.dot(side))
	var reach := 22.0 * scale
	if grip.length() > reach:
		grip = grip.normalized() * reach
	var ls := 1.0 if grip.y >= 0.0 else -1.0
	var other_end: Vector2
	match habit:
		"call":
			other_end = head_center + Vector2(-head_radius * 0.1, -ls * head_radius * 0.95)
		"cup":
			other_end = Vector2(head_center.x + head_radius + 5.0 * scale, -ls * body_size.y * 0.55)
		_:
			other_end = body_center + Vector2(2.0 * scale + Gait.arm(gait_phase, ls) * ARM_SWING * scale * amount,
				-ls * body_size.y * 0.92)
	for arm in [[ls, grip], [-ls, other_end]]:
		var start := body_center + Vector2(body_size.x * 0.45, body_size.y * 0.72 * float(arm[0]))
		var end_at: Vector2 = arm[1]
		if canvas is ShapeBatch:
			var elbow := start.lerp(end_at, 0.45) + Vector2(0.0, body_size.y * 0.18 * float(arm[0]))
			_draw_arm(canvas, _to_canvas(start, origin, facing, side), _to_canvas(elbow, origin, facing, side),
				_to_canvas(end_at, origin, facing, side), arm_width * 1.25, sleeve, skin)
			continue
		canvas.draw_line(_to_canvas(start, origin, facing, side), _to_canvas(end_at, origin, facing, side),
			skin, arm_width, true)
		canvas.draw_circle(_to_canvas(end_at, origin, facing, side), arm_width * 0.75, skin)
	match habit:
		"call":
			# the phone pressed to the ear, the screen dark against the cheek
			var at := other_end + Vector2(head_radius * 0.15, -ls * head_radius * 0.12)
			canvas.draw_colored_polygon(_rect_points(at, Vector2(4.2, 2.2) * scale, origin, facing, side), phone_body)
			canvas.draw_colored_polygon(_rect_points(at, Vector2(3.0, 1.3) * scale, origin, facing, side),
				Color(phone_screen.r, phone_screen.g, phone_screen.b, phone_screen.a * 0.4))
		"cup":
			# a takeaway coffee from above: the lid, its sip hole, a sleeve
			var cup := _to_canvas(other_end + Vector2(2.5 * scale, 0.0), origin, facing, side)
			canvas.draw_circle(cup + Vector2(0.6, 0.8), 3.6 * scale, Color(0.05, 0.04, 0.06, 0.25))
			canvas.draw_circle(cup, 3.6 * scale, Color(0.72, 0.55, 0.36))
			canvas.draw_circle(cup, 2.9 * scale, Color(0.95, 0.94, 0.9))
			canvas.draw_circle(cup + facing * 1.4 * scale, 0.7 * scale, Color(0.3, 0.26, 0.24))


# the head, what is on it and the glasses
static func _draw_owner_head(canvas: Object, dress: Dictionary, hair_style: String, head_center: Vector2, origin: Vector2,
		facing: Vector2, side: Vector2, head_facing: Vector2, head_radius: float, scale: float, skin_color: Color,
		hair_color: Color, headwear_color: Color, eyewear_color: Color) -> void:
	var head_side := head_facing.orthogonal()
	var head_at := _to_canvas(head_center, origin, facing, side)
	draw_head(canvas, head_at, head_facing, head_radius, skin_color,
		hair_color, hair_style, String(dress["headwear"]), headwear_color)

	var eyewear := String(dress["eyewear"])
	if String(dress["headwear"]) in ["hood", "beanie"]:
		eyewear = "none"        # pulled down over where they would sit
	match eyewear:
		"glasses":
			for eye_side in [-1.0, 1.0]:
				canvas.draw_arc(
					_to_canvas(Vector2(head_radius * 0.66, head_radius * 0.36 * eye_side), head_at, head_facing, head_side),
					head_radius * 0.24, 0.0, TAU, 10, eyewear_color, maxf(1.0, scale), true)
			canvas.draw_line(
				_to_canvas(Vector2(head_radius * 0.66, -head_radius * 0.12), head_at, head_facing, head_side),
				_to_canvas(Vector2(head_radius * 0.66, head_radius * 0.12), head_at, head_facing, head_side),
				eyewear_color, maxf(1.0, scale), true)
		"sunglasses":
			for eye_side in [-1.0, 1.0]:
				canvas.draw_circle(
					_to_canvas(Vector2(head_radius * 0.66, head_radius * 0.36 * eye_side), head_at, head_facing, head_side),
					head_radius * 0.26, eyewear_color)
			canvas.draw_line(
				_to_canvas(Vector2(head_radius * 0.66, -head_radius * 0.12), head_at, head_facing, head_side),
				_to_canvas(Vector2(head_radius * 0.66, head_radius * 0.12), head_at, head_facing, head_side),
				eyewear_color, maxf(1.0, scale), true)
