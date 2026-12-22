extends SceneTree

# Litter and food (entities/junk_art.gd): every name in BUILDERS draws
# something, and every name the game asks for is one of them. An unknown name
# draws nothing and says nothing, so it has to be caught here.

const JunkArt := preload("res://entities/junk_art.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")

var failures := 0


func _initialize() -> void:
	for what: String in JunkArt.BUILDERS:
		var b := ShapeBatch.new()
		JunkArt.draw(b, what, Vector2(40.0, 60.0), Vector2.RIGHT)
		_check(b.size() > 20, "%s draws (%d vertices)" % [what, b.size()])
	var asked := 0
	var re := RegEx.create_from_string("JunkArt\\.(?:draw|snack)\\([^\"\\n]*\"([a-z_]+)\"")
	for dir: String in ["res://entities", "res://systems", "res://world"]:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			for hit: RegExMatch in re.search_all(FileAccess.get_file_as_string(dir + "/" + f)):
				asked += 1
				_check(JunkArt.BUILDERS.has(hit.get_string(1)), "%s asks for %s" % [f, hit.get_string(1)])
	_check(asked >= 20, "the walks' litter was found (%d)" % asked)
	print("junk art: %s" % ("PASSED" if failures == 0 else "%d FAILED" % failures))
	quit(1 if failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: " + what)
