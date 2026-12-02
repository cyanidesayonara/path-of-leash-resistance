extends SceneTree
# Every walk's goals can be met as far as the code can say without playing:
# each walk has its own list, every goal on it is defined, every counter a
# goal reads is raised somewhere, and no walk asks for one goal twice
# (tools/goal_audit.gd --static, which also says where each problem is).

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var audit: GDScript = load("res://tools/goal_audit.gd")
	var goals: GDScript = load("res://systems/goals.gd")
	var levels: Array = root.get_node("Game").LEVELS
	var res: Dictionary = audit.audit_static(levels, goals)
	var fails := 0
	for line: String in res.lines:
		for kind in ["NOLIST", "UNKNOWN", "DEAD", "SAMEAS"]:
			if line.strip_edges().begins_with(kind):
				print("FAIL: " + line.strip_edges())
				fails += 1
	# the audit must have read the goals, not passed for want of them
	var read_line: String = res.lines[0]
	if int(read_line.get_slice(" ", 0)) < 100:
		print("FAIL: goal definitions not read (%s)" % read_line)
		fails += 1
	# and it must still catch a repeated goal
	var fake := GDScript.new()
	fake.source_code = "extends RefCounted\nconst LEVEL_GOAL_IDS := {\"street\": [], \"x\": [\"paws\", \"paws\"]}\n"
	fake.reload()
	var twice: Dictionary = audit.audit_static(["x"], fake)
	if int(twice.bad) < 1:
		print("FAIL: a walk asking for one goal twice was not caught")
		fails += 1
	print("test_goal_audit: %d failures" % fails)
	quit(1 if fails > 0 else 0)
