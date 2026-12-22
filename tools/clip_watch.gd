extends RefCounted
# Watches everything that moves through a walk for bodies passing through each
# other, the way a player sees it: run by tools/walk_bot.gd with --clip.
# Looks at whatever node is on screen, so a new kind of passer-by is watched
# without being listed here. Reports, per kind and place, a mover's middle
# inside a wall, stall, van, bench..., and which.

const EVERY := 6            # physics frames between looks
const HOLD := 2             # looks in a row before it counts: a graze is not a bug
# what flies, floats, or is drawn over or in things on purpose
const SKIP := ["pigeon", "wallcat", "squirrel", "litter", "sunhat", "frisbee", "ball",
	"grab_find", "stream_find", "dare_marks", "cone", "leash", "flood", "human", "dog",
	"astand", "duckling", "parked_scooter", "human_appearance", "clay",
	"challenger", "road_train"]

var seen := {}              # "kind|cell" -> {n, at, what}
var run := {}               # instance id -> looks in a row
var frame := 0


static func solid_at(space: PhysicsDirectSpaceState2D, p: Vector2, mask: int, skip: Node = null) -> Node:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = mask
	for hit: Dictionary in space.intersect_point(q, 8):
		var b: Node = hit.collider
		if b is CharacterBody2D or b == skip or (skip != null and (skip.is_ancestor_of(b) or b.is_ancestor_of(skip))):
			continue
		return b
	return null


# every enabled static shape as {name, rect}
static func solids(m: Node2D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Node in m.find_children("*", "StaticBody2D", true, false):
		if (b as StaticBody2D).collision_layer & 1 == 0:
			continue
		for cs: Node in b.get_children():
			if not (cs is CollisionShape2D) or cs.disabled or cs.shape == null:
				continue
			var r: Rect2 = cs.global_transform * cs.shape.get_rect()
			out.append({"name": (cs.shape as Object).get_class().replace("Shape2D", ""), "rect": r})
	return out


static func kind_of(n: Node) -> String:
	var s: Script = n.get_script()
	return "" if s == null else s.resource_path.get_file().get_basename()


static func box_of(b: Node) -> String:
	for cs: Node in b.get_children():
		if cs is CollisionShape2D and cs.shape != null:
			var r: Rect2 = cs.global_transform * cs.shape.get_rect()
			return "%dx%d at %d,%d" % [r.size.x, r.size.y, r.get_center().x, r.get_center().y]
	return "?"


func look(m: Node2D) -> void:
	frame += 1
	if frame % EVERY != 0:
		return
	var space: PhysicsDirectSpaceState2D = m.get_world_2d().direct_space_state
	var cam: Vector2 = m.cam.global_position
	var movers: Array = []
	_collect(m, movers, 0)
	for e: Array in movers:
		var n: Node2D = e[0]
		var kind: String = e[1]
		var key := "%d:%d" % [n.get_instance_id(), int(e[3]) if e.size() > 3 else 0]
		var p: Vector2 = e[2] if e.size() > 2 else n.global_position
		if absf(p.y - cam.y) > 420.0 or absf(p.x - cam.x) > 660.0:
			run.erase(key)
			continue
		var hit := solid_at(space, p, 1, n)
		# a rider crossing by a side street comes and goes through the walls
		# that keep her out of it
		if hit != null and kind == "bike" and absf(n.vel.x) > absf(n.vel.y):
			hit = null
		if hit == null:
			run.erase(key)
			continue
		var k: int = int(run.get(key, 0)) + 1
		run[key] = k
		if k >= HOLD:
			_note(box_of(hit), kind, p, m)


func _collect(n: Node, out: Array, depth: int) -> void:
	for c: Node in n.get_children():
		if not (c is Node2D) or not (c as Node2D).visible:
			continue
		var k := kind_of(c)
		if k == "otherpair":
			out.append([c.npc_owner, "pair owner"])
			out.append([c.npc_dog, "pair dog"])
			continue
		# a line of chasers is its members, not the point they run after
		if c.get("squad") != null:
			for i in range(c.squad.members.size()):
				var mb: Dictionary = c.squad.members[i]
				if float(mb["clamber_t"]) <= 0.0 and float(mb["leap_t"]) <= 0.0:
					out.append([c, k, mb["pos"], i])
			continue
		if k != "" and String((c.get_script() as Script).resource_path).begins_with("res://entities/") and not SKIP.has(k):
			out.append([c, k])
		elif depth < 2:
			_collect(c, out, depth + 1)


func _note(what: String, kind: String, p: Vector2, m: Node2D) -> void:
	var key := "%s|%s|%d|%d" % [what, kind, int(p.x / 60.0), int(p.y / 60.0)]
	if not seen.has(key):
		seen[key] = {"what": what, "kind": kind, "at": [int(p.x), int(p.y)], "n": 0, "phase": String(m.phase)}
	seen[key].n += 1


func report() -> Array:
	return seen.values()
