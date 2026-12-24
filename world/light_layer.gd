extends Node2D

# The walk's lamps after dark (and dimmer at dawn and dusk, Game.lamp_glow), and
# the light out of the street's doorways, shopfronts and windows
# (world/night_fronts.gd). In two layers: the light on the paving lies UNDER the
# dog, your human and everyone else, and only a faint wash of it (OVER_K), the
# lanterns and the haze in the air go over them. All of it over them turned
# whoever stood under a lamp into a pale ghost, a black dog most of all. Both
# are under the tree crowns, which a street lamp does not light from below. The pools are
# drawn through SkyLook.light() so they stay warm under the night's blue tint. In
# the rain each lamp also lies in the wet paving as a long reflection.
#
# The lamps never move: this redraws only when the camera has gone far enough
# that a lamp near the edge would come into view, or when the sky changes.

const SkyLook := preload("res://systems/sky.gd")
const NightFronts := preload("res://world/night_fronts.gd")
const REDRAW_STEP := 160.0
const MARGIN := 420.0
# a pool's strength under the lamp, falling smoothly to nothing at its radius
const POOL_A := 0.36
const POOL_CORE := 0.06
const REFLECT_BITS := 7
# how much of a pool lies over whoever stands in it
const OVER_K := 0.3
const Z_UNDER := 2
const Z_OVER := 12
const WARM := Color(1.0, 0.84, 0.56)
const BULB := Color(1.0, 0.96, 0.84)

var main: Node2D
var under := false      # the light on the ground, or what goes over everyone
var _drawn_at := Vector2(INF, INF)
var _drawn_sky := ""
var _drawn_lit := -1.0


func setup(m: Node2D) -> void:
	main = m


func _process(_delta: float) -> void:
	if main == null or main.cam == null:
		return
	var lit: float = Game.lamp_glow()
	if lit <= 0.0 and _drawn_lit <= 0.0:
		return
	var sky := "%s|%s|%s|%d" % [Game.sky, Game.weather, Game.hour, main.wrecked.size()]
	if not is_equal_approx(lit, _drawn_lit) or sky != _drawn_sky \
		or main.cam.position.distance_to(_drawn_at) > REDRAW_STEP:
		_drawn_lit = lit
		_drawn_sky = sky
		_drawn_at = main.cam.position
		queue_redraw()


func _draw() -> void:
	var lit: float = Game.lamp_glow()
	if main == null or lit <= 0.0:
		return
	var tint: Color = main.night_cm.color
	var wet: bool = Game.weather == "rain"
	var fog_k: float = Game.fog_amount()
	var dust_k: float = Game.dust_amount()
	var c: Vector2 = _drawn_at
	var half: Vector2 = get_viewport_rect().size * 0.5 / maxf(main.cam.zoom.x, 0.01) + Vector2(MARGIN, MARGIN)
	var b := ShapeBatch.new(self)
	# the street's own light first, the lamps' pools over it
	if under:
		NightFronts.draw(b, main.night_fronts(), c, half, lit, tint, wet)
	for l: Vector3 in main.night_lights():
		if absf(l.x - c.x) > half.x or absf(l.y - c.y) > half.y:
			continue
		var at := Vector2(l.x, l.y)
		var r := l.z
		# one smooth falloff: stacked discs showed their edges as rings
		b.glow(at, r, SkyLook.light(Color(WARM.r, WARM.g, WARM.b, POOL_A * lit * (1.0 if under else OVER_K)), tint), POOL_CORE)
		if under:
			_on_the_ground(b, at, r, lit, wet, tint)
			continue
		if fog_k > 0.0 or dust_k > 0.0:
			# wide hazy corona when fog or calima dust scatters lamp light
			var corona_col := Color(1.0, 0.78, 0.50) if dust_k > fog_k else Color(1.0, 0.88, 0.70)
			b.glow(at, r * 1.42, SkyLook.light(Color(corona_col.r, corona_col.g, corona_col.b, 0.14 * lit * maxf(fog_k, dust_k)), tint), 0.04)
		if r == main.NIGHT_POST_R:
			_post(b, at, -1.0 if at.x < main.walk_cx else 1.0)
		if r < main.NIGHT_LAMP_R:
			# a wall lamp: the bracket and the lit glass
			b.circle(at, 5.0, Color(0.16, 0.15, 0.17))
			b.circle(at, 3.4, SkyLook.light(BULB, tint))
			b.glow(at, 14.0, SkyLook.light(Color(BULB.r, BULB.g, BULB.b, 0.45 * lit), tint), 0.3)
	b.flush()


func _on_the_ground(b: ShapeBatch, at: Vector2, r: float, lit: float, wet: bool, tint: Color) -> void:
	# warmer inner core for natural inverse-square falloff under the lamp
	b.glow(at, r * 0.44, SkyLook.light(Color(1.0, 0.90, 0.66, 0.20 * lit), tint), 0.16)
	if not wet:
		return
	# soft sheen column behind the broken specular streaks on wet paving
	b.rect(Rect2(at.x - 7.0, at.y + 4.0, 14.0, r * 0.88),
		SkyLook.light(Color(1.0, 0.86, 0.58, 0.07 * lit), tint))
	# the lamp in the wet paving: a long soft streak toward the viewer
	# that breaks up and fades as it comes away from the lamp
	for k in range(REFLECT_BITS):
		var f := float(k) / float(REFLECT_BITS)
		var w := lerpf(9.0, 3.0, f) * (0.8 + 0.4 * absf(sin(float(k) * 2.3 + at.x)))
		var y0 := at.y + 6.0 + f * r * 0.9
		b.rect(Rect2(at.x - w * 0.5, y0, w, r * 0.9 / float(REFLECT_BITS) - 2.0),
			SkyLook.light(Color(1.0, 0.88, 0.62, 0.16 * lit * (1.0 - f)), tint))


# The post an edge lamp stands on where there is no wall: its foot on the
# walk's edge, `side` of the lantern, and an arm out over the path.
func _post(b: ShapeBatch, at: Vector2, side: float) -> void:
	var foot := at + Vector2(side * 15.0, 4.0)
	b.circle(foot + Vector2(2.0, 3.0), 6.4, Color(0.02, 0.03, 0.05, 0.30))
	b.circle(foot, 5.6, Color(0.08, 0.09, 0.11))
	b.circle(foot + Vector2(-0.8, -1.0), 3.6, Color(0.27, 0.30, 0.34))
	b.line(foot, at, Color(0.08, 0.09, 0.11), 4.6)
	b.line(foot, at, Color(0.27, 0.30, 0.34), 2.2)
	b.rect(Rect2(at.x - 6.5, at.y - 6.5, 13.0, 13.0), Color(0.08, 0.09, 0.11))
