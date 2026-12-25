class_name Walks
extends RefCounted

# The walks' own code, loaded when a walk is walked. main.gd used to preload
# every module, so the game compiled all 55 walks and their bosses before its
# first frame: on a phone, most of the wait behind a full progress bar. A walk
# is reached through here, by its id, from anything that is not its own code:
#   Walks.of("vic").HALF      not Vic.HALF, which would load it at the start
# and what only some walks or some moments have (a boss, a forklift, a film)
# through Walks.part(path). Main keeps such a thing in a RefCounted variable
# with its class in the comment beside it.
# tests/test_boot_load.gd holds the start of the game to that.
const CODE := {
	"street": "res://world/rambla.gd",
	"montjuic": "res://systems/montjuic.gd",
	"guell": "res://systems/mosaic.gd",
	"scrap": "res://world/ferralla.gd",
	"trail": "res://systems/bosc.gd",
	"station": "res://systems/estacio.gd",
	"barri": "res://systems/barri.gd",
	"oldtown": "res://systems/detour.gd",
	"partit": "res://systems/partit.gd",
	"port": "res://systems/port.gd",
	"reial": "res://systems/reial.gd",
	"vet": "res://systems/vet.gd",
	"tibidabo": "res://systems/tibidabo.gd",
	"aigues": "res://systems/aigues.gd",
	"horta": "res://systems/horta.gd",
	"llevant": "res://systems/llevant.gd",
	"boars": "res://systems/boars.gd",
	"gracia": "res://systems/gracia.gd",
	"carmel": "res://systems/carmel.gd",
	"superilla": "res://systems/superilla.gd",
	"forum": "res://systems/forum.gd",
	"espanya": "res://systems/espanya.gd",
	"eixample": "res://systems/eixample.gd",
	"diagonal": "res://systems/diagonal.gd",
	"blai": "res://systems/blai.gd",
	"santpau": "res://systems/santpau.gd",
	"sitges": "res://systems/sitges.gd",
	"ronda": "res://systems/ronda.gd",
	"encants": "res://systems/encants.gd",
	"tarragona": "res://systems/tarragona.gd",
	"vic": "res://systems/vic.gd",
	"girona": "res://systems/girona.gd",
	"poblenou": "res://systems/poblenou.gd",
	"xemeneies": "res://systems/xemeneies.gd",
	"llucia": "res://systems/llucia.gd",
	"santacoloma": "res://systems/santacoloma.gd",
	"metro": "res://systems/metro.gd",
	"sarria": "res://systems/sarria.gd",
	"angels": "res://systems/angels.gd",
	"poble": "res://systems/poble.gd",
	"raval": "res://systems/boss_gat.gd",
	"ciutadella": "res://systems/ciutadella.gd",
	"cremada": "res://systems/cremada.gd",
	"aeroport": "res://systems/aeroport.gd",
	"montserrat": "res://systems/montserrat.gd",
	"molina": "res://systems/molina.gd",
	"atraccions": "res://systems/atraccions.gd",
	"beach": "res://systems/passeig.gd",
	"rain": "res://systems/diluvi.gd",
	"market": "res://world/mercat.gd",
	"site": "res://world/obres.gd",
	"besos": "res://systems/besos.gd",
	"park": "res://systems/parc.gd",
	"neteja": "res://systems/neteja.gd",
	"spook": "res://systems/castanyada.gd",
}

# the walks with El Somni's gallery off them (systems/detour.gd)
const SOMNI: Array[String] = ["oldtown", "montjuic", "reial", "street"]

# loaded once and kept, so what a module keeps in its statics stays
static var _loaded := {}


static func of(id: String) -> GDScript:
	return part(CODE[id]) if CODE.has(id) else null


# any script only some walks need: a boss, one walk's animal, a film
static func part(path: String) -> GDScript:
	if not _loaded.has(path):
		_loaded[path] = load(path)
	return _loaded[path]
