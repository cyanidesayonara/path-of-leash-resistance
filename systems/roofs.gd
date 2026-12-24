extends RefCounted

# The walks with a roof over them. Under it the weather is outside: no rain or
# snow on the screen, none of the sky's grey over the light, and no wet or icy
# floor, no wind and no gust. It snowed in El Veterinari's corridor and a gale
# blew through L'Estació. The hour still tells (a hall is dim after dark).
#
# El Metro and Els Encants put their own light on as she walks in under theirs
# (their tick); only the ground's rules are asked of this file there.

const SkyLook := preload("res://systems/sky.gd")

# How far down the walk the roof reaches, from its street end to its far one.
# INF is a walk that starts indoors; L'Aeroport's plane is under one too.
const SPAN := {
	"station": [INF, -5000.0],
	"vet": [INF, -5000.0],
	"aeroport": [INF, -INF],
	"market": [-700.0, -4650.0],
	"encants": [-700.0, -4300.0],
}
const OWN_LIGHT := ["encants", "metro"]
const FADE := 160.0            # px inside the doors before the weather is quite gone


static func has(lvl: String) -> bool:
	return SPAN.has(lvl)


# whether there is a roof over this spot
static func over(lvl: String, p: Vector2) -> bool:
	if not SPAN.has(lvl):
		return false
	var s: Array = SPAN[lvl]
	return p.y < float(s[0]) and p.y > float(s[1])


# The same for the ground's rules, El Metro's halls among them (it lays its own
# shelters). El Diluvi's awnings keep the rain off, and nothing else.
static func indoors(m: Node2D, p: Vector2) -> bool:
	return over(String(m.lvl), p) or (String(m.lvl) == "metro" and bool(m.sheltered(p)))


# 0 out in the weather, 1 well in under the roof
static func cover_at(lvl: String, y: float) -> float:
	if not SPAN.has(lvl):
		return 0.0
	var s: Array = SPAN[lvl]
	return clampf((float(s[0]) - y) / FADE, 0.0, 1.0) * clampf((y - float(s[1])) / FADE, 0.0, 1.0)


# The light and the weather on the screen follow the pair in and out. `again`
# after the sky itself has changed (main.apply_sky).
static func tick(m: Node2D, again := false) -> void:
	var lvl := String(m.lvl)
	if not has(lvl) or lvl in OWN_LIGHT or m.dog == null or m.human == null:
		return
	var u := cover_at(lvl, (m.dog.global_position.y + m.human.global_position.y) * 0.5)
	var was: float = -1.0 if again else float(m.roof_u)
	if absf(u - was) < 0.01:
		return
	m.roof_u = u
	m.night_cm.color = SkyLook.tint(lvl, Game.sky, Game.time).lerp(SkyLook.tint(lvl, "clear", Game.time), u)
	if m.weather_fx != null:
		m.weather_fx.modulate.a = 1.0 - u
		m.weather_fx.visible = u < 0.98
	if (u > 0.5) != (was > 0.5) or was < 0.0:
		m.sky_mod = SkyLook.grade_mod(lvl, "clear" if u > 0.5 else Game.sky, Game.time)
		if m.grade_rect != null and m.mood != null:
			SkyLook.apply(m.grade_rect.material, SkyLook.compose(m.mood.grade(), m.sky_mod))
