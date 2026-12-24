class_name SnowCover
extends RefCounted

# Snow lying round the walk: the roofs, lawns, roads and pavements of the
# still layers (world/still_pages.gd and the off-leash ground) whitened in
# drifts by world/snow.gdshader. It is a material on layers that are already
# drawn, so it adds no draw call and redraws nothing, and it is there only
# when the sky is snow. La Molina is drawn as snow already, and the walks under a
# roof have none.

const BARE := ["molina", "station", "metro", "vet", "market", "aeroport"]

static var _drifts: NoiseTexture2D


static func lies(m: Node2D) -> bool:
	return Game.weather == "snow" and not (m.lvl in BARE)


# What lies outside the still layers and is snowed on too (El Barri's roofs, on
# canvases of their own): a node in this group.
const GROUP := "snow_lies"


# on, or off again, as the sky changes (main.apply_sky)
static func lay(m: Node2D, layers: Array) -> void:
	var mat: ShaderMaterial = null
	if lies(m):
		mat = ShaderMaterial.new()
		mat.shader = load("res://world/snow.gdshader")
		mat.set_shader_parameter("drifts", drifts())
	if m.is_inside_tree():
		for n: Node in m.get_tree().get_nodes_in_group(GROUP):
			if m.is_ancestor_of(n):
				layers.append(n)
	for l: Node2D in layers:
		if l != null:
			l.material = mat


# snow on a roof the world pass draws, which has no layer to take the material:
# a coat over the tiles
static func on_roof(b: ShapeBatch, r: Rect2) -> void:
	if Game.weather != "snow":
		return
	b.rect(r, Color(0.90, 0.93, 0.98, 0.70))


static func drifts() -> NoiseTexture2D:
	if _drifts == null:
		var n := FastNoiseLite.new()
		n.seed = 7
		n.frequency = 0.022
		n.fractal_octaves = 3
		_drifts = NoiseTexture2D.new()
		_drifts.width = 256
		_drifts.height = 256
		_drifts.seamless = true
		_drifts.noise = n
	return _drifts
