extends SceneTree

# Neither of them is ever cut off by the side of the screen on a walk
# (main.walk_cam_x): the view stands still until one of them nears its side.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var m: GDScript = load("res://main.gd")
	var hw: float = 1280.0 / (2.0 * float(m.CAM_ZOOM))
	var fails := 0
	for x in range(320, 961, 40):
		if m.walk_cam_x(x, 640.0, hw) != 640.0:
			fails += 1
			print("FAIL: the view moved for a dog at ", x)
	# as far as the side walls let her go, and her human by the same side
	for pair: Array in [[1128.0, 1124.0], [152.0, 156.0], [1128.0, 900.0], [300.0, 152.0]]:
		var cx: float = m.walk_cam_x(pair[0], pair[1], hw)
		for x: float in pair:
			if absf(x - cx) > hw - 50.0:
				fails += 1
				print("FAIL: %.0f is %.0f px from the side of the view" % [x, hw - absf(x - cx)])
	print("test_cam_sides: ", "OK" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)
