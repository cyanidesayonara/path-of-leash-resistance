extends Node2D

const Fig := preload("res://entities/figure.gd")
const Things := preload("res://entities/things.gd")
const Gait := preload("res://entities/gait.gd")
const Form := preload("res://entities/form.gd")
const Solids := preload("res://systems/solids.gd")
# the dare-givers' figure, as big as the marks he works
const SIZE := 1.2
const HOODIE := Color(0.27, 0.27, 0.33)
const TROUSERS := Color(0.19, 0.19, 0.23)
const SKIN := Color(0.80, 0.62, 0.48)
const SNEAKER := Color(0.88, 0.86, 0.82)
const LEATHER := Color(0.52, 0.32, 0.18)

# A pickpocket working La Rambla's crowd (docs/LEVEL_DESIGN.md, Pickpockets).
#
# Readable before he strikes, by contract: he picks a mark and sidles in
# behind them for at least STALK_MIN, cap pulled low, glancing about, before
# the lift. His marks are the tourists and, above all, the owner, who never
# looks up. He takes wallets, never the phone.
#
# With a wallet he runs for the nearest side street. Every way of stopping
# him is slapstick: the leash across his legs, the dog bowling him over at a
# run, a slip on something on the paving, tripping over a seller's blanket,
# the owner flung into him. He goes down, the wallet pops out, and he slinks
# off. Unless he goes down beside an open manhole: then the wallet drops in
# and nobody gets it back. A bark while he is stalking scares him off before
# the lift.
#
# Self-managing and order-independent, like the other critters.

enum S { LURK, STALK, LIFT, RUN, DOWN, SLINK, GONE }

const LURK_SPEED := 50.0
const STALK_SPEED := 130.0      # faster than the owner walks, so he can close in
const STALK_MIN := 1.6          # the tell is on screen at least this long
const LIFT_T := 0.6
const RUN_SPEED := 190.0        # well under her sprint, so a chase is fair
const DOWN_T := 1.4
const SLINK_SPEED := 70.0
const BUMP_R := 26.0
const BUMP_SPEED := 200.0       # she has to be going properly to bowl him
const ROPE_R := 9.0             # the leash this close to his legs trips him
const MANHOLE_R := 44.0
const BARK_R := 170.0
const BODY_R := 12.0            # what he keeps between himself and a bench
const GIVE_UP_T := 9.0          # a run boxed in this long counts as away
const FADE_T := 0.6             # slipping into a doorway

var main: Node2D
var state := S.LURK
var state_t := 0.0
var mark: Node2D = null
var mark_is_owner := false
var stalked := 0.0
var run_to := Vector2.ZERO
var run_dir := Vector2.UP
var down_why := ""
var slink_dir := 1.0
var wallet_pos := Vector2.ZERO     # the wallet in flight after he goes down
var wallet_t := -1.0
var wallet_lost := false
var weave_seed := 0.0
var fade_t := -1.0


func setup(m: Node2D, at: Vector2, target: Node2D, is_owner: bool, seed_f: float) -> void:
	add_to_group("pickpockets")
	main = m
	global_position = at
	mark = target
	mark_is_owner = is_owner
	weave_seed = seed_f
	state = S.STALK
	stalked = 0.0


func has_wallet() -> bool:
	return state == S.RUN


func scare() -> void:
	# a bark before the lift: he thinks better of it and slips away
	if state == S.STALK or state == S.LURK:
		main.on_pickpocket_busted(global_position)
		_start_slink()


func _start_slink() -> void:
	state = S.SLINK
	var e: Vector2 = main.walk_edges(global_position.y)
	slink_dir = -1.0 if global_position.x < (e.x + e.y) * 0.5 else 1.0


func _behind(target: Node2D) -> Vector2:
	# behind the mark, relative to the way they are facing
	var d := 1.0
	if target == main.human:
		d = -1.0 if main.human.homeward else 1.0
	elif "dir" in target:
		d = -float(target.dir)
	return Solids.push_out(main, target.global_position + Vector2(8.0, 24.0 * d), BODY_R)


# Where he heads now: up or down the pavement to his side street, then out
# along it. Straight for the end of it cut the corner through the houses.
func _way() -> Vector2:
	var e: Vector2 = main.walk_edges(global_position.y)
	if absf(run_to.y - global_position.y) > 24.0 and run_to.x != clampf(run_to.x, e.x, e.y):
		return Vector2(clampf(global_position.x, e.x + 40.0, e.y - 40.0), run_to.y)
	return run_to


# One step at `speed` toward `to`, round what stands on the pavement. Off the
# side of the walk he is in the side street, past the wall that keeps her in.
func _step_out(to: Vector2, speed: float, delta: float) -> void:
	var e: Vector2 = main.walk_edges(global_position.y)
	var there := is_equal_approx(to.y, run_to.y) and absf(to.y - global_position.y) <= 24.0
	if there and (global_position.x < e.x + 40.0 or global_position.x > e.y - 40.0):
		global_position += (to - global_position).limit_length(speed * delta)
	else:
		global_position = Solids.step_to(main, global_position, to, speed * delta, BODY_R)


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	state_t += delta
	match state:
		S.STALK:
			if mark == null or not is_instance_valid(mark):
				_start_slink()
				return
			var to := _behind(mark) - global_position
			var sp: float = STALK_SPEED
			global_position = Solids.step_to(main, global_position, global_position + to, sp * delta, BODY_R)
			stalked += delta
			# charged before the lift: he thinks better of it
			if main.dog.global_position.distance_to(global_position) < BUMP_R and main.dog.velocity.length() > BUMP_SPEED:
				scare()
				return
			if stalked >= STALK_MIN and to.length() < 14.0:
				state = S.LIFT
				state_t = 0.0
		S.LIFT:
			# a tourist culled off screen mid-lift: nothing left to take
			if mark == null or not is_instance_valid(mark):
				_start_slink()
				return
			global_position = _behind(mark)
			if state_t >= LIFT_T:
				if mark_is_owner:
					main.owner_wallet_taken = true
				elif mark.has_method("robbed"):
					mark.robbed()
				main.on_pickpocket_lift(mark.global_position, mark_is_owner)
				_pick_exit()
				state = S.RUN
				state_t = 0.0
		S.RUN:
			var way := _way()
			var weave := Vector2(sin(main.elapsed * 5.0 + weave_seed) * 34.0, 0.0)
			run_dir = (way - global_position).normalized()
			if absf(run_dir.y) > 0.7 and global_position.distance_to(way) > 90.0:
				way += weave
			_step_out(way, RUN_SPEED, delta)
			var to := run_to - global_position
			if _stopped_by():
				return
			if to.length() < 20.0 or absf(global_position.x - 640.0) > 700.0 or state_t > GIVE_UP_T:
				main.on_pickpocket_escaped(mark_is_owner)
				state = S.GONE
				queue_free()
		S.DOWN:
			if wallet_t >= 0.0:
				wallet_t += delta
			if state_t >= DOWN_T:
				_start_slink()
		S.SLINK:
			# to the side of the walk, and into a doorway there
			var e: Vector2 = main.walk_edges(global_position.y)
			var door := Vector2(e.x + 14.0 if slink_dir < 0.0 else e.y - 14.0, global_position.y)
			var was := global_position
			if fade_t < 0.0:
				global_position = Solids.step_to(main, was, door, SLINK_SPEED * delta, BODY_R)
				if absf(global_position.x - door.x) < 6.0 or global_position.is_equal_approx(was) or state_t > 12.0:
					fade_t = 0.0
			else:
				fade_t += delta
				modulate.a = clampf(1.0 - fade_t / FADE_T, 0.0, 1.0)
				if fade_t >= FADE_T:
					queue_free()


func _pick_exit() -> void:
	# the nearest side street ahead of him or behind, out along the crossing;
	# with none near, off the end of the screen up the promenade
	var best := INF
	run_to = global_position + Vector2(0.0, -900.0)
	for ly: float in main.lane_ys:
		var d := absf(ly - global_position.y)
		if d < best and d < 700.0:
			best = d
			var side := -1.0 if global_position.x < 640.0 else 1.0
			run_to = Vector2(640.0 + side * 760.0, ly)


func _stopped_by() -> bool:
	var p := global_position
	var dog: Node2D = main.dog
	# the dog bowling him over at a run
	if dog.global_position.distance_to(p) < BUMP_R and dog.velocity.length() > BUMP_SPEED:
		_go_down("bump", (p - dog.global_position).normalized())
		return true
	# the rope and the owner are right beside him at the lift: give him a
	# moment to get clear before either can trip him
	if state_t < 0.4:
		return false
	# the leash across his legs
	var pts: Array = main.leash.pts
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var f := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if p.distance_to(a + ab * f) < ROPE_R:
			_go_down("tangle", run_dir)
			return true
	# the owner, flung or stumbling into him
	var h: Node2D = main.human
	if h.global_position.distance_to(p) < 30.0 and (h.is_whirling() or h.velocity.length() > 150.0):
		_go_down("owner", (p - h.global_position).normalized())
		return true
	# a seller's blanket underfoot, or a seller running past with the bundle
	for bl: Dictionary in main.blankets:
		var laid := String(bl.get("state", "laid")) == "laid"
		if (laid and (bl["rect"] as Rect2).has_point(p)) or (main.bundle_moving(bl) and main.seller_at(bl).distance_to(p) < 20.0):
			_go_down("blanket", run_dir)
			return true
	# something slippery on the paving
	for pt: Dictionary in main.patches:
		if String(pt["kind"]) in ["oil", "fish", "paint", "mud", "cement", "icecream"] and main.patch_has_point(pt, p):
			_go_down("slip", run_dir)
			return true
	return false


func _go_down(why: String, fling: Vector2) -> void:
	state = S.DOWN
	state_t = 0.0
	down_why = why
	global_position += fling * 14.0
	# the wallet pops out, unless he went down by an open manhole
	for mh: Vector2 in main.manholes:
		if mh.distance_to(global_position) < MANHOLE_R:
			wallet_lost = true
			wallet_pos = mh
			break
	if not wallet_lost:
		wallet_pos = global_position + fling * 30.0
	wallet_t = 0.0
	# the mark may have walked off and been freed mid-chase: a freed object
	# will not pass as a Node2D argument, and main handles no mark
	var who: Node2D = mark if is_instance_valid(mark) else null
	main.on_pickpocket_stopped(global_position, why, wallet_lost, who, mark_is_owner)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var t := AnimClock.msec() / 1000.0
	var b := ShapeBatch.new(self)
	b.lod = true
	b.glow(Form.LIGHT * -5.0, 17.0, Color(0.04, 0.05, 0.07, 0.34), 0.45)
	if state == S.DOWN:
		_draw_down(b, t)
	else:
		_draw_up(b, t)
	b.grow(0, Vector2.ZERO, SIZE)
	if wallet_t >= 0.0 and wallet_t < 0.6 and not wallet_lost:
		# the wallet arcing out of his hand
		var f := wallet_t / 0.6
		_wallet(b, (wallet_pos - global_position) * f + Vector2(0, -40.0 * sin(f * PI)), Vector2.RIGHT.rotated(f * 9.0))
	b.flush(self)
	if state == S.STALK and stalked > 0.4 and fmod(t, 0.8) < 0.5:
		draw_string(ThemeDB.fallback_font, Vector2(-8, -20), "...", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.85, 0.5))


# a dark hoodie, hood up; the head turns side to side while he sizes someone up
func _draw_up(b: ShapeBatch, t: float) -> void:
	var glance := sin(t * 3.0 + weave_seed) * 0.55 if state == S.STALK else 0.0
	var fd := run_dir.normalized() if state == S.RUN and run_dir.length() > 0.01 else Vector2.UP
	var f := Fig.new(b, null, Vector2.ZERO, fd, HOODIE, SKIN, Color(0.12, 0.10, 0.10), "short")
	f.headwear = "hood"
	f.headwear_col = HOODIE.darkened(0.16)
	f.cuff = Fig.COAT_CUFF
	# on his toes when he sidles, flat out when he runs
	var ph := t * (13.0 if state == S.RUN else 6.0)
	var reach := 12.0 if state == S.RUN else 6.0
	for s: float in [-1.0, 1.0]:
		f.leg(f.p(-1.0, s * 5.0), f.p(2.0 + Gait.foot(ph, s) * reach, s * 5.6), TROUSERS, SNEAKER)
	# the hips go straight, the shoulders turn against them
	f.fd = fd.rotated(Gait.shoulders(ph) * (1.6 if state == S.RUN else 0.8))
	f.side = f.fd.orthogonal()
	f.body()
	match state:
		S.LIFT:
			# one hand going in, the other tucked away
			f.arm(-1.0, f.p(6.0, -4.0))
			f.arm(1.0, f.p(21.0 + sin(t * 9.0) * 1.5, 4.0), 1.5)
		S.RUN:
			# the wallet, held out where the player can follow it
			f.arm(-1.0, f.p(5.0 + Gait.arm(ph, -1.0) * 9.0, -12.0), 4.0)
			f.arm(1.0, f.p(13.0, 15.0), 3.0)
			_wallet(b, f.p(16.5, 17.0), fd.rotated(0.5))
		_:
			# both hands in the front pocket
			for s: float in [-1.0, 1.0]:
				f.arm(s, f.p(8.0, s * 3.4), 4.5)
			Things.card(b, Things.bar(f.p(8.4), f.side, 12.0, 6.0), HOODIE.darkened(0.12))
	f.fd = fd
	f.head(glance)


# flat on his back, arms and legs anyhow, seeing stars
func _draw_down(b: ShapeBatch, t: float) -> void:
	var f := Fig.new(b, null, Vector2.ZERO, Vector2.UP, HOODIE, SKIN, Color(0.12, 0.10, 0.10), "short")
	f.cuff = Fig.COAT_CUFF
	f.leg(f.p(-6.0, -4.5), f.p(-23.0, -11.0), TROUSERS, SNEAKER)
	f.leg(f.p(-6.0, 4.5), f.p(-22.0, 12.0 + sin(t * 7.0) * 1.5), TROUSERS, SNEAKER)
	f.arm(-1.0, f.p(12.0, -21.0))
	f.arm(1.0, f.p(-3.0, 22.0))
	Form.outline(b, [[f.p(-9.0), 8.0], [f.p(-2.0), 9.4], [f.p(6.0), 11.0]], 0.9)
	Form.tube(b, Form.smooth([[f.p(-9.0), 8.0, HOODIE, HOODIE], [f.p(-2.0), 9.4, HOODIE, HOODIE], [f.p(6.0), 11.0, HOODIE, HOODIE]], 3), 0.16, 0.4)
	Things.card(b, Things.bar(f.p(-5.0), f.side, 10.0, 5.0), HOODIE.darkened(0.14))
	# the hood fallen open round his face
	var hc := f.p(13.0)
	Things.ball(b, hc, 9.6, HOODIE.darkened(0.18))
	Things.ball(b, hc - f.fd * 0.8, 7.0, SKIN, 0.16, 0.6)
	b.arc(hc + f.fd * 3.4, 4.8, PI + 0.35, TAU - 0.35, 9, Color(0.12, 0.10, 0.10), 3.0)
	for s: float in [-1.0, 1.0]:
		var e := hc + Vector2(s * 2.7, -0.2)
		b.line(e + Vector2(-1.3, -1.3), e + Vector2(1.3, 1.3), Form.INK, 0.9)
		b.line(e + Vector2(-1.3, 1.3), e + Vector2(1.3, -1.3), Form.INK, 0.9)
	b.ellipse(hc + Vector2(0.0, 4.0), 1.7, 1.3, Color(0.42, 0.14, 0.14))
	for k in range(3):
		var a := t * 4.0 + TAU * float(k) / 3.0
		_star(b, hc + Vector2(cos(a) * 15.0, sin(a) * 8.0 - 2.0), 4.0, a)


static func _star(b: ShapeBatch, at: Vector2, r: float, turn: float) -> void:
	for grown: float in [1.1, 0.0]:
		var pts := PackedVector2Array()
		for i in range(10):
			pts.append(at + Vector2.from_angle(turn + TAU * float(i) / 10.0) * ((r if i % 2 == 0 else r * 0.46) + grown))
		b.polygon(pts, Form.INK if grown > 0.0 else Color(1.0, 0.86, 0.36))


# a folded leather wallet, a note sticking out of it
static func _wallet(b: ShapeBatch, at: Vector2, ax: Vector2) -> void:
	var sd := ax.orthogonal()
	Things.card(b, Things.bar(at + sd * 2.6, ax, 7.0, 4.0), Color(0.62, 0.78, 0.56), 0.7)
	Things.box(b, at, ax, 10.0, 7.0, LEATHER, 1.0, 0.8)
	b.line(at - ax * 3.4, at + ax * 3.4, LEATHER.darkened(0.3), 0.7)
	b.circle(at + ax * 3.2 + sd * 1.6, 0.9, Color(0.92, 0.80, 0.46))
