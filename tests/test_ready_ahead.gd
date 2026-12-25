extends SceneTree

# What a walk shows later on is compiled while the walk loads. A chase's
# threat and film, and a boss's films, used to be compiled in the frame they
# began: up to 170 ms on a computer, and a freeze on a phone.

const WALKS := {
	"montserrat": ["res://entities/goat_threat.gd", "res://intro/film_montserrat.gd"],
	"gracia": ["res://entities/correfoc_threat.gd", "res://intro/film_gracia.gd"],
	"guell": ["res://intro/film_drac.gd", "res://intro/film_drac_win.gd"],
	"port": ["res://intro/film_lleons.gd", "res://intro/film_lleons_win.gd"],
	"raval": ["res://intro/film_gat.gd", "res://intro/film_plinth.gd", "res://intro/film_player.gd"],
}

var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", what)


func _run() -> void:
	var game: Node = root.get_node("Game")
	game.persist = false
	root.get_node("Sfx").muted = true
	for walk: String in WALKS:
		for path: String in WALKS[walk]:
			if path != "res://intro/film_player.gd":
				_check(not ResourceLoader.has_cached(path), "%s: %s waits for its walk" % [walk, path])
		game.level_id = walk
		var m: Node2D = load("res://main.tscn").instantiate()
		root.add_child(m)
		if not m.is_node_ready():
			await m.ready
		for path: String in WALKS[walk]:
			_check(ResourceLoader.has_cached(path), "%s: %s is ready before it is needed" % [walk, path])
		m.queue_free()
		await process_frame
	print("test_ready_ahead: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
