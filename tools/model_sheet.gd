extends SceneTree

# A model sheet: the walk's own drawings of a dog and of Tofu, large, turned
# every way the game turns them, with a row at the size they are played at
# and the films' side-on dog, to judge a change to their looks against photos.
#   godot --rendering-method gl_compatibility --path . --script res://tools/model_sheet.gd -- OUT.png [dog]
# and the passers-by, with every hair style and hat: -- OUT.png millie --people

const SIZE := Vector2i(1600, 1200)


class Cats:
	extends Node2D
	# loaded late: the entities name the Game autoload, which a script run
	# with --script is compiled before
	var tofu: GDScript = load("res://entities/tofu.gd")

	func _draw() -> void:
		var b := ShapeBatch.new(self)
		var poses := [[Vector2.DOWN, 0.0, 0.3], [Vector2(1, 0.6), 0.0, -0.3], [Vector2.RIGHT, 1.0, 0.4], [Vector2(-1, 0.4), 1.0, 0.0]]
		for i in range(poses.size()):
			var p: Array = poses[i]
			tofu.draw_cat(b, Vector2(27.0 + 50.0 * float(i), 24.0), (p[0] as Vector2).normalized(), tofu.TOFU_COAT, p[1], 0.0, p[2], i == 2, 1.1)
		b.flush()


# everybody else's dogs (entities/dog_appearance.gd), one of each
class Others:
	extends Node2D
	var look: GDScript = load("res://entities/dog_appearance.gd")

	func _draw() -> void:
		var b := ShapeBatch.new(self)
		var ids: Array = Array(look.PROFILE_IDS) + ["brutus", "guard"]
		for i in range(ids.size()):
			look.draw_dog(b, look.PROFILES[ids[i]], Vector2(26.0 + 46.0 * float(i % 5), 24.0 + 44.0 * float(i / 5)), Vector2(1.0, 0.35 - 0.2 * float(i % 4)),
				0.6, float(i), 0.0)
		b.flush()


# the passers-by (entities/human_appearance.gd) and every hat and hair style
class People:
	extends Node2D
	var look: GDScript = load("res://entities/human_appearance.gd")

	func _draw() -> void:
		var b := ShapeBatch.new(self)
		var habits := ["held", "call", "cup", "free", "held", "raised"]
		var skies := ["clear", "clear", "rain", "snow", "clear", "wind"]
		for i in range(6):
			look.draw_owner(b, look.PROFILES[look.PROFILE_IDS[i]], Vector2(40.0 + 62.0 * float(i % 6), 40.0),
				Vector2(1.0, 0.3 - 0.35 * float(i % 3)), 1.2 + float(i), 1.0, 0.8, habits[i], skies[i], "street", false, i)
		var styles := ["short", "long", "bun", "curly", "bald_spot", "bald", "short", "short", "short", "short"]
		var hats := ["none", "none", "none", "none", "none", "none", "cap", "hood", "sunhat", "beanie"]
		var hairs := [Color(0.30, 0.19, 0.11), Color(0.80, 0.58, 0.28), Color(0.12, 0.09, 0.08), Color(0.42, 0.16, 0.10), Color(0.5, 0.48, 0.46)]
		for i in range(10):
			var at := Vector2(24.0 + 37.0 * float(i), 100.0)
			var f := Vector2.RIGHT.rotated(0.5 - 0.35 * float(i % 4))
			if styles[i] == "long":
				look.draw_hair_fall(b, at + f * 4.0, f, 8.0, hairs[i % 5])
			look.draw_torso(b, at, f, Vector2(9.5, 13.0), [Color(0.24, 0.52, 0.58), Color(0.86, 0.42, 0.30), Color(0.93, 0.76, 0.32), Color(0.45, 0.36, 0.60)][i % 4], i == 7)
			look.draw_head(b, at + f * 4.0, f, 8.0, [Color(0.93, 0.75, 0.62), Color(0.55, 0.36, 0.25), Color(0.80, 0.60, 0.45)][i % 3], hairs[i % 5], styles[i], hats[i],
				Color(0.92, 0.84, 0.62) if hats[i] == "sunhat" else Color(0.80, 0.26, 0.24))
		b.flush()


class Side:
	extends Node2D

	func _draw() -> void:
		IntroKit.millie(self, Vector2(0, 0), 1.7, 1.0, Vector2.ONE, {"head_up": 0.35, "ear": 0.4, "tail": 0.45, "mouth": 0.25}, 0.0)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://model_sheet.png"
	(root.get_node("Game") as Node).set("dog", args[1] if args.size() > 1 else "millie")
	AnimClock.frame_clock = true
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.62, 0.60, 0.56)
	bg.size = Vector2(SIZE)
	vp.add_child(bg)
	# [where, scale, facing, how the hips trail, gait, speed]
	var dogs := [
		[Vector2(230, 200), 7.0, Vector2.RIGHT, 0.0, 0.0, 0.0],
		[Vector2(600, 170), 7.0, Vector2.DOWN, 0.0, 0.0, 0.0],
		[Vector2(960, 230), 7.0, Vector2(1, -1), 0.5, 1.1, 150.0],
		[Vector2(1330, 200), 7.0, Vector2(-1, 0.3), -0.4, 2.0, 260.0],
		[Vector2(120, 1140), 1.6, Vector2.RIGHT, 0.0, 0.0, 0.0],
		[Vector2(220, 1140), 1.6, Vector2.UP, 0.2, 1.0, 160.0],
		[Vector2(320, 1140), 1.6, Vector2(-1, 1), -0.3, 2.0, 160.0]]
	for d: Array in dogs:
		var dog := CharacterBody2D.new()
		dog.set_script(load("res://entities/dog.gd"))
		dog.preview_mode = true
		vp.add_child(dog)
		dog.position = d[0]
		dog.scale = Vector2.ONE * float(d[1])
		dog.facing = (d[2] as Vector2).normalized()
		dog.hip_dir = (-dog.facing).rotated(float(d[3]))
		dog.gait = d[4]
		dog.velocity = dog.facing * float(d[5])
		dog.queue_redraw()
	var cats := Cats.new()
	cats.position = Vector2(30, 400)
	cats.scale = Vector2(6.5, 6.5)
	vp.add_child(cats)
	if args.has("--people"):
		for n: Node in vp.get_children():
			if n != bg:
				n.free()
		var people := People.new()
		people.scale = Vector2(4.0, 4.0)
		vp.add_child(people)
		var far := People.new()
		far.position = Vector2(20, 620)
		far.scale = Vector2(1.6, 1.6)
		vp.add_child(far)
		for i in range(3):
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(out)
		quit(0)
		return
	var others := Others.new()
	others.position = Vector2(0, 640)
	others.scale = Vector2(5.0, 5.0)
	vp.add_child(others)
	var small := Cats.new()
	small.position = Vector2(420, 1100)
	small.scale = Vector2(1.6, 1.6)
	vp.add_child(small)
	var side := Side.new()
	side.position = Vector2(1400, 1100)
	vp.add_child(side)
	for i in range(3):
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out)
	quit(0)
