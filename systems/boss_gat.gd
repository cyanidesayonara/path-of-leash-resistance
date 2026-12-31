class_name BossGat
extends RefCounted

# WALK 27: RAMBLA DEL RAVAL, the finale. The Raval's fat bronze cat climbs off
# his plinth at the foot of the rambla and walks it ahead of you, and your
# human will not cross his plaça until he is dealt with.
#
# - The wake: the dog past WAKE_Y, he opens his eyes, cracks his plinth, roars
#   and hops down (AWAKEN_TIME), under a title card, with the camera leaning
#   his way. The rambla's onlookers (the terrace diners and the crowd at the
#   plaça) gasp and cheer through the whole fight.
# - The prowl: El Gat keeps LEAD ahead of your human (CATCH_SPEED when the
#   pair gets past him) and swats at the dog when she comes close. Every swat
#   is telegraphed by a ring that fills where the paw will land; a near miss
#   staggers him. His body is solid to both of you (BODY_R) off his plinths.
# - The yarn stalls (YARN_BASKETS): a basket she tips spills balls of yarn,
#   and loose yarn near him on the prowl beats any swat or pounce. He chases
#   a ball with his back to her (YARN), and a bark on his tail is a tail tug.
# - Below half: he rears and roars (ENRAGE_TIME, eyes red, steam), then he
#   pounces, the way a cat does (docs/BOSSES.md: the mammoth is the one who
#   charges). He crouches and wiggles his rear while a landing ring fills
#   where she stood (POUNCE_WARN), then leaps (POUNCE_TIME). A taut leash
#   across him in the air catches him (clothesline); coming down on a terrace
#   table or a palm crashes him (smash); a miss leaves him skidding, worn
#   down. Your human flung into him knocks him silly (pummel). Stunned, a bark
#   on the nose is a boop. The big hits get a beat of slow motion.
# - Out of fight, he walks back to his plinth in the plaça for a last stand,
#   still swatting at her (telegraphed) every LAST_SWAT_EVERY. The rope resting
#   on three of his four legs within LEG_MEMORY ties him up; he teeters
#   (WOBBLE_TIME) and topples, and a bark on the snout settles him for good,
#   to fireworks. Your human, who has waited at HOLD_Y all this time, walks on
#   into the plaça.

# the hooks main calls on this walk, held to it by tests/test_walk_hooks.gd
const NpcFigure := preload("res://entities/npc_figure.gd")
const CityRoofs := preload("res://world/city_roofs.gd")
const HOOKS := ["covers", "draw_cover", "edge_lamp", "cam_lean", "draw_edge_layer", "draw_live", "draw_overhead", "hush_banner", "idle_status", "keep_out", "night_fronts", "night_lights", "on_bark", "surface", "tick", "urgent_status", "draw_boss"]


const NightFronts := preload("res://world/night_fronts.gd")
const BronzeCat := preload("res://entities/bronze_cat.gd")
const Clay := preload("res://entities/clay.gd")
const ShapeBatch := preload("res://systems/shape_batch.gd")
const Surfaces := preload("res://world/surfaces.gd")
const EventFeed := preload("res://hud/event_feed.gd")
const Kit := preload("res://hud/ui_kit.gd")
const Ach := preload("res://systems/achievements.gd")

const SHADOW := Color(0.04, 0.05, 0.08, 0.24)

# --- Colors ------------------------------------------------------------------
const BRONZE_DARK := Color(0.17, 0.13, 0.11)
const BRONZE_LIT := Color(0.46, 0.37, 0.27)
const EYE_AMBER := Color(0.96, 0.78, 0.18)

const STONE_PLAZA := Color(0.74, 0.72, 0.68)
const STONE_DARK := Color(0.56, 0.54, 0.50)
const BAND_TERRACOTTA := Color(0.68, 0.38, 0.28)
const BAND_CREAM := Color(0.86, 0.84, 0.78)
const PANOT_TILE := Color(0.66, 0.64, 0.60)
const PANOT_LINE := Color(0.48, 0.46, 0.42)
const PALM_TRUNK := Color(0.46, 0.35, 0.25)
const PALM_BARK := Color(0.36, 0.26, 0.18)
const PALM_LEAF := Color(0.20, 0.48, 0.24)
const PALM_LEAF_LIGHT := Color(0.34, 0.64, 0.30)
const DUST_COLOR := Color(0.85, 0.78, 0.65, 0.50)
const STAR_GOLD := Color(1.00, 0.90, 0.25)

# --- Dimensions & Layout -----------------------------------------------------
const HALF := 320.0
const CORRIDOR_L := 320.0
const CORRIDOR_R := 960.0
const PEDESTAL_POS := Vector2(640.0, -4600.0)
# the plinth he climbs down from, at the foot of the rambla
const START_PLINTH := Vector2(640.0, -480.0)
const PLINTH_HALF := Vector2(55.0, 40.0)
const PLAZA_R := 220.0
# your human waits here, short of the plaça, until El Gat is settled
const HOLD_Y := PEDESTAL_POS.y + 150.0

const LEG_OFFSETS: Array[Vector2] = [
	Vector2(-36.0, -32.0), Vector2(36.0, -32.0),
	Vector2(-36.0, 32.0), Vector2(36.0, 32.0),
]
const LEG_RADIUS := 18.0
const SWAT_RADIUS := 42.0
const HIT_BOX_RADIUS := 46.0

const PRIZE := Vector2(730.0, -4520.0)
const PRIZE_TEXT := "snatch the yarn from the overturned kiosk"

# --- Tuning ------------------------------------------------------------------
const MAX_HP := 100.0
const WAKE_Y := -250.0          # the dog past this, he climbs down
# the finale's film (intro/film_gat.gd), played the first time she passes
# WAKE_Y; the walk's own wake follows it
const FILM := "res://intro/film_gat.gd"
# the victory scene on the plinth (intro/film_plinth.gd), played when El Gat is settled
const FILM_PLINTH := "res://intro/film_plinth.gd"
const LEAD := 260.0             # how far ahead of your human he prowls
const TURN := 2.2                # how fast his bulk comes round, radians a second
const TURN_ANGRY := 3.2
const TURN_STRIKE := 5.0         # squaring up to a swat or a pounce he has announced
const HEAD_TURN := 7.0           # his head leads, as far as his neck lets it
const NECK := 1.15
const FACING := 0.35             # he strikes only what is in front of him (a dot product)
const NEAR := 300.0              # this close, or winding up, he faces her; else where he walks
const PROWL_SPEED := 110.0
const CATCH_SPEED := 220.0      # the pair got past him: he hurries ahead again
const DRIFT_SPEED := 70.0       # sideways, to face the dog
const SWAT_REACH := 150.0       # she is this close: he swats
const SWAT_WARN := 0.85         # dust ring to paw: every owner-scale event is ~0.8 s
const SWAT_COOLDOWN := 3.0
const DODGE_DAMAGE := 15.0
const POUNCE_MIN := 150.0
const POUNCE_MAX := 420.0
const POUNCE_WARN := 1.0       # the crouch and the wiggle, the ring filling
const POUNCE_TIME := 0.6       # in the air
const POUNCE_HEIGHT := 110.0
const POUNCE_R := 64.0         # the landing ring: inside it at touchdown is a hit
const POUNCE_COOLDOWN := 3.2
const SKID_TIME := 0.5
const SKID_SPEED := 260.0
const MISS_DAMAGE := 9.0
const CLOTHESLINE_DAMAGE := 25.0
const SMASH_DAMAGE := 20.0
const PUMMEL_DAMAGE := 30.0
const BOOP_DAMAGE := 10.0
const STUN_TIME := 2.6
const BOUNCE_TIME := 0.65
const BOUNCE_HEIGHT := 130.0
const AWNING_DAMAGE := 22.0
const AWNING_STUN := 3.2
const AWNING_PAY := 8
const AWNING_BOUNCE_FX := 0.75
const RETREAT_SPEED := 200.0
# the rope on three legs inside this window ties him up
const LEG_MEMORY := 1.5
const LEGS_TO_TIE := 3
# rope this near either end is the dog's collar or your human's hand, not a
# line across his path
const CLOTHESLINE_END_PTS := 3
const BOOP_REACH := 75.0
# the wake, from eyes open to landing off the plinth
const AWAKEN_TIME := 2.4
const AWAKEN_CRACK := 0.9
const AWAKEN_ROAR := 1.25
const AWAKEN_HOP := 1.6
# the roar at half health before the first pounce
const ENRAGE_TIME := 1.6
const ENRAGE_BLAST := 0.55
# walkers are kept this far from his middle while he is off his plinths
const BODY_R := 56.0
const HEAD_R := 38.0
const HUMAN_CLEAR := 72.0
const STEP_WIDE := 62.0         # he keeps his bulk this far off a bench or a palm
# the last stand on his plinth: a swat at her this often, this far out
const LAST_SWAT_EVERY := 2.4
const LAST_SWAT_REACH := 210.0
# tied up, he teeters this long before he goes over
const WOBBLE_TIME := 1.1
const CARD_TIME := 3.4
const CARD_FROM := 0.3
# the camera leans toward him by this share of the gap, never past LEAN_MAX
const LEAN_MAX := 220.0
const LEAN_EASE := 3.0
const CRACKS_MAX := 12
const CRACK_LIFE := 9.0
const SHOUT_GAP := 2.6
const FIREWORKS := 7
const FIREWORK_GAP := 0.45

# --- State Machine -----------------------------------------------------------
enum State {
	IDLE,
	AWAKEN,
	ENRAGE,
	PROWL,
	SWAT,
	POUNCE_WARN,
	POUNCE,
	SKID,
	STUNNED,
	RETREAT,
	ROAR,
	WRAPPED,
	TOPPLED,
	PURR,
	YARN,
	BOUNCE,
}

var state: State = State.IDLE
var state_t: float = 0.0

var hp: float = MAX_HP
var max_hp: float = MAX_HP
var phase: int = 1

var main: Node2D = null
var pos: Vector2 = START_PLINTH
var face_dir := Vector2.DOWN
var stance := Vector2.DOWN      # which way his feet are planted
# going home: the bollards, kiosk and hydrant round his plinth wedged a
# straight line home for minutes (the boss bot, 2026-12-15), so a stalled
# retreat backs straight down clear of them, crosses to the lane in front of
# the plinth and walks up it
const RETREAT_CLEAR_Y := -4350.0
const RETREAT_LANE_X := 608.0
const RETREAT_STALL_S := 0.5
var retreat_path: Array[Vector2] = []
var retreat_seen := Vector2.ZERO
var retreat_check := 0.0
var look_dir := Vector2.DOWN    # which way his head is
var gait := 0.0                 # how far he has walked, for his paws
var gait_from := Vector2.ZERO
var moved := 0.0                # px/s, eased

var leg_poles: Array[Vector2] = []
var leg_indices: Array[int] = []
var leg_soft_indices: Array[int] = []
var leg_furniture_indices: Array[int] = []
var leg_touch_t: Array[float] = [-INF, -INF, -INF, -INF]
var legs_tied := 0

var swat_pos := Vector2.ZERO
var swat_cooldown := SWAT_COOLDOWN
var swat_paw_active := 0 # 0 left, 1 right

var pounce_dir := Vector2.DOWN
var pounce_from := Vector2.ZERO
var pounce_to := Vector2.ZERO
var pounce_cooldown := POUNCE_COOLDOWN
var bounce_from := Vector2.ZERO
var bounce_to := Vector2.ZERO
var bounce_awning_idx := -1
var awnings_bounced := 0
var awning_bounce_t: Array[float] = []
var stun_booped := false
var stun_pummeled := false
var hold_noticed := false

var snout_pos := Vector2.ZERO
var purr_vibe := 0.0

var dust_rings: Array[Dictionary] = []
var confetti: Array[Dictionary] = []

# the show: none of it touches the fight's rules
var act_t := 0.0                # seconds into AWAKEN, ENRAGE or WRAPPED
var enraged := false
var flash := 0.0                # his bronze lit white by a hit
var screen_flash := 0.0
var spin_t := 0.0               # the tumble at the start of a stun
var hop_z := 0.0                # how high off the ground he is drawn
var plinth_cracked := false
var ls_swat_t := 0.0            # last stand: the paw's telegraph clock
var ls_swat_cd := LAST_SWAT_EVERY
var ghost_t := 0.0
var steam_t := 0.0
var lean := 0.0
var card_t := -1.0
var film_shown := false
var plinth_film_shown := false
var card: Control = null
var cheer := 0.0
var gasp := 0.0
var shout_cd := 0.0
var fireworks_left := 0
var firework_t := 0.0
var heart_t := 0.0
var ghosts: Array[Dictionary] = []
var bits: Array[Dictionary] = []
var cracks: Array[Dictionary] = []
var crowd: Array[Dictionary] = []
# the yarn stalls: each basket's rocking clock (-1 still, then counting up to
# YARN_WARN) and whether it has tipped; the loose balls {p, v, col, spin, from};
# the unravelled wool he leaves behind {p, col, a}
var basket_t: Array[float] = [-1.0, -1.0]
var basket_tipped: Array[bool] = [false, false]
var yarn: Array[Dictionary] = []
var yarn_tangles: Array[Dictionary] = []
var yarn_ball := -1             # the ball he is after
var yarn_cd := 0.0
var bat_cd := 0.0
var tail_tugged := false
# sparks, crowd shouts and fireworks draw from their own generator, so the
# show never shifts the walk's shared random sequence
var fx := RandomNumberGenerator.new()

const SHIRTS: Array[Color] = [
	Color(0.85, 0.30, 0.28), Color(0.25, 0.45, 0.75), Color(0.95, 0.78, 0.30),
	Color(0.30, 0.62, 0.42), Color(0.62, 0.38, 0.70), Color(0.92, 0.92, 0.88),
	Color(0.22, 0.24, 0.30), Color(0.95, 0.55, 0.25),
]
const SKINS: Array[Color] = [
	Color(0.96, 0.80, 0.66), Color(0.82, 0.62, 0.46), Color(0.62, 0.42, 0.30),
	Color(0.45, 0.30, 0.22),
]
const HAIRS: Array[Color] = [
	Color(0.12, 0.09, 0.07), Color(0.35, 0.22, 0.12), Color(0.70, 0.55, 0.30),
	Color(0.55, 0.55, 0.55),
]
const CHEERS: Array[String] = ["Olé!", "Bravo!", "Get him, pup!", "Again!", "What a dog!"]
const GASPS: Array[String] = ["Look out!", "Oh no!", "Watch out, pup!", "Run!"]
const WINS: Array[String] = ["Bravo!", "Olé!", "Good dog!", "Nice kitty!"]
const FIRE_COLS: Array[Color] = [
	Color(1.0, 0.45, 0.35), Color(1.0, 0.85, 0.30), Color(0.45, 0.80, 1.0),
	Color(0.55, 1.0, 0.55), Color(1.0, 0.55, 0.95),
]

# --- Authoring Data ----------------------------------------------------------
# the first pair stands down by the start, clear of the walk's name
const PALM_R := 64.0          # their crowns
const PALMS: Array[Vector2] = [
	Vector2(400.0, 220.0), Vector2(880.0, 220.0),
	Vector2(400.0, -300.0), Vector2(880.0, -300.0),
	Vector2(400.0, -700.0), Vector2(880.0, -700.0),
	Vector2(400.0, -1100.0), Vector2(880.0, -1100.0),
	Vector2(400.0, -1500.0), Vector2(880.0, -1500.0),
	Vector2(400.0, -1900.0), Vector2(880.0, -1900.0),
	Vector2(400.0, -2300.0), Vector2(880.0, -2300.0),
	Vector2(400.0, -2700.0), Vector2(880.0, -2700.0),
	Vector2(400.0, -3100.0), Vector2(880.0, -3100.0),
	Vector2(400.0, -3500.0), Vector2(880.0, -3500.0),
	Vector2(400.0, -3900.0), Vector2(880.0, -3900.0),
	Vector2(400.0, -4300.0), Vector2(880.0, -4300.0),
	# Ring of palms around the circular plaza
	Vector2(440.0, -4600.0), Vector2(840.0, -4600.0),
	Vector2(500.0, -4740.0), Vector2(780.0, -4740.0),
	Vector2(500.0, -4460.0), Vector2(780.0, -4460.0),
]

const TERRACES: Array[Rect2] = [
	Rect2(340.0, -1250.0, 75.0, 150.0),
	Rect2(865.0, -1250.0, 75.0, 150.0),
	Rect2(340.0, -2450.0, 75.0, 150.0),
	Rect2(865.0, -2450.0, 75.0, 150.0),
	Rect2(340.0, -3650.0, 75.0, 150.0),
	Rect2(865.0, -3650.0, 75.0, 150.0),
]

const BENCHES: Array[Vector2] = [
	Vector2(530.0, -900.0), Vector2(750.0, -900.0),
	Vector2(530.0, -2100.0), Vector2(750.0, -2100.0),
	Vector2(530.0, -3300.0), Vector2(750.0, -3300.0),
]

# where the walk's pigeon flocks feed (LevelBuild sets main.flock_ys from these)
const PIGEON_SPOTS: Array[Vector2] = [
	Vector2(640.0, -800.0),
	Vector2(540.0, -1600.0),
	Vector2(740.0, -2500.0),
	Vector2(580.0, -3400.0),
	Vector2(640.0, -4300.0),
]

const KIOSK := Rect2(705.0, -4490.0, 50.0, 44.0)
const FOUNTAIN := Vector2(450.0, -1800.0)

# The arena's own piece (docs/BOSSES.md, the arenas): the rambla's weekend
# market. A yarn stall on each side, its basket of wool in front of the table.
# Bump the basket or drag the leash through it and it rocks (YARN_WARN, a ball
# peeking over the rim), then tips, and its balls roll out across the paving.
# Loose yarn near him and he cannot help it: he chases a ball, batting it on
# away from her, his back turned (YARN_CHASE). A bark on his tail then is a
# tail tug, which stuns him. Each basket tips once.
const YARN_BASKETS: Array[Vector2] = [Vector2(888.0, -1700.0), Vector2(392.0, -2900.0)]
const STALL_SIZE := Vector2(42.0, 92.0)    # the table, behind its basket toward the edge
const BASKET_R := 20.0
const YARN_WARN := 0.8          # the basket rocks this long before it tips
const YARN_BALLS := 3
const YARN_ROLL := 300.0        # how fast a ball leaves the basket
const YARN_DRAG := 1.4          # how quickly a rolling ball slows
const BALL_R := 9.0
const YARN_NOTICE := 420.0      # a ball this close and he goes after it
const YARN_CHASE := 3.4         # how long one ball holds him
const YARN_SPEED := 150.0       # his stalk after a ball: she can catch him
const YARN_BAT := 230.0         # how hard he bats it on
const YARN_PAW := 68.0          # he bats a ball this far in front of him
const YARN_COOLDOWN := 2.5      # back on the prowl this long before the next ball tempts him
const TAIL_DAMAGE := 15.0
const TAIL_REACH := 70.0
const YARN_COLS: Array[Color] = [Color(0.86, 0.26, 0.30), Color(0.96, 0.78, 0.22), Color(0.30, 0.56, 0.90),
	Color(0.44, 0.76, 0.36), Color(0.82, 0.46, 0.80), Color(0.96, 0.58, 0.26)]
const WICKER := Color(0.62, 0.46, 0.26)
const WICKER_DARK := Color(0.42, 0.30, 0.17)
const TABLE_WOOD := Color(0.50, 0.36, 0.24)
const AWNING_A := Color(0.80, 0.24, 0.22)
const AWNING_B := Color(0.94, 0.90, 0.82)
const AWNING_GREEN_A := Color(0.22, 0.48, 0.34)
const AWNING_GREEN_B := Color(0.94, 0.91, 0.84)
# Café awnings jutting out from the shopfronts into the open bays between palm
# rows and terraces: baiting a pounce onto one bounces El Gat back off balance.
const AWNINGS: Array[Rect2] = [
	Rect2(320.0, -965.0, 104.0, 130.0),
	Rect2(856.0, -2165.0, 104.0, 130.0),
	Rect2(320.0, -3385.0, 104.0, 130.0),
	Rect2(856.0, -4165.0, 104.0, 130.0),
]
const AWNING_CATCH_GROW := 10.0

# --- Static Level Building API -----------------------------------------------

static func edge_nodes(m: Node2D) -> Array:
	return [
		{"y": m.START_Y, "cx": 640.0, "half": 320.0},
		{"y": -800.0, "cx": 640.0, "half": 320.0},
		{"y": -1800.0, "cx": 640.0, "half": 320.0},
		{"y": -3000.0, "cx": 640.0, "half": 320.0},
		{"y": -4200.0, "cx": 640.0, "half": 320.0},
		{"y": -4600.0, "cx": 640.0, "half": 360.0}, # circular arena plaza
		{"y": -4800.0, "cx": 640.0, "half": 340.0},
		{"y": m.GATE_Y + 120.0, "cx": 640.0, "half": 320.0},
		{"y": m.GATE_Y, "cx": 640.0, "half": 320.0},
	]


static func wrap_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for t in TERRACES:
		out.append(t)
	out.append(KIOSK)
	out.append_array(stall_rects())
	return out


static func solids(_m: Node2D) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for t in TERRACES:
		out.append(t)
	# both plinths: the empty one he left and the one he goes back to
	out.append(Rect2(START_PLINTH - PLINTH_HALF, PLINTH_HALF * 2.0))
	out.append(Rect2(PEDESTAL_POS - PLINTH_HALF, PLINTH_HALF * 2.0))
	out.append(KIOSK)
	out.append_array(stall_rects())
	return out


# Each yarn stall's table: behind its basket, toward the rambla's edge.
static func stall_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for bp: Vector2 in YARN_BASKETS:
		out.append(_stall_rect(bp))
	return out


static func _stall_rect(bp: Vector2) -> Rect2:
	var side := signf(bp.x - 640.0)
	var c := bp + Vector2(side * (BASKET_R + 6.0 + STALL_SIZE.x * 0.5), 0.0)
	return Rect2(c - STALL_SIZE * 0.5, STALL_SIZE)


static func setup_poles(m: Node2D) -> void:
	for p in PALMS:
		m.poles.append(p)


static func build(m: Node2D) -> Array:
	m.gate_text = "RAMBLA DEL RAVAL"
	m.stalls.clear()
	m.stall_kinds.clear()
	m.astands = Array([], TYPE_VECTOR2, &"", null)
	m.manholes = Array([], TYPE_VECTOR2, &"", null)
	m.fountains = Array([FOUNTAIN], TYPE_VECTOR2, &"", null)
	m.benches = Array(BENCHES, TYPE_VECTOR2, &"", null)
	m.bins = Array([
		Vector2(360.0, -1400.0),
		Vector2(920.0, -1400.0),
		Vector2(360.0, -3200.0),
		Vector2(920.0, -3200.0),
	], TYPE_VECTOR2, &"", null)

	# your human walks round both plinths
	m.islands = Array([
		{"rect": Rect2(START_PLINTH - PLINTH_HALF - Vector2(15, 10), PLINTH_HALF * 2.0 + Vector2(30, 20)), "side": 1.0, "lead": 160.0},
		{"rect": Rect2(PEDESTAL_POS - PLINTH_HALF - Vector2(15, 10), PLINTH_HALF * 2.0 + Vector2(30, 20)), "side": 1.0, "lead": 160.0},
	], TYPE_DICTIONARY, &"", null)

	setup_poles(m)

	var gat := BossGat.new()
	gat.setup(m)
	m.boss_gat = gat
	m.gat_toppled = false
	m.gat_booped = false
	m.gat_swats_dodged = 0
	m.raval_pigeons_scattered = 0
	m.gat_clotheslined = false
	m.gat_human_pummeled = false
	m.gat_tree_smashed = false

	var marks: Array[Vector2] = [
		START_PLINTH + Vector2(PLINTH_HALF.x + 14.0, PLINTH_HALF.y - 4.0), # the empty plinth, at its corner clear of his face
		FOUNTAIN,
		KIOSK.get_center() + Vector2(0.0, KIOSK.size.y * 0.5 + 8.0),
		Vector2(400.0, -1100.0), # palm grate
		Vector2(880.0, -3100.0), # palm grate
	]

	# dropped tapas off the terraces
	var snacks: Array[Vector2] = [
		Vector2(430.0, -1280.0),
		Vector2(850.0, -2480.0),
		Vector2(440.0, -3680.0),
		Vector2(680.0, -4420.0),
	]

	return [marks, snacks]


# Called by LevelBuild after the rope radii are filled: the legs are rope
# points with furniture slip (so the human never whirls round a walking cat),
# kept out of the static bodies, which only the poles before them get.
func register_legs(m: Node2D) -> void:
	leg_indices.clear()
	leg_soft_indices.clear()
	leg_furniture_indices.clear()
	leg_poles.clear()
	for off: Vector2 in LEG_OFFSETS:
		var lp: Vector2 = pos + off
		leg_indices.append(m.poles.size())
		m.rope_roaming.append(m.poles.size())
		leg_soft_indices.append(m.rope_soft.size())
		m.poles.append(lp)
		m.rope_radii.append(LEG_RADIUS + 2.0)
		m.rope_soft.append(lp)
		leg_poles.append(lp)


func is_leg_index(i: int) -> bool:
	return not leg_indices.is_empty() and i >= leg_indices[0] and i <= leg_indices[leg_indices.size() - 1]


# --- Instance Boss Methods ---------------------------------------------------

func setup(m_ref: Node2D) -> void:
	main = m_ref
	# its films are compiled with the walk, not in the frame they start
	for film: String in [FILM, FILM_PLINTH]:
		load(film)
	state = State.IDLE
	state_t = 0.0
	hp = MAX_HP
	max_hp = MAX_HP
	phase = 1
	pos = START_PLINTH
	face_dir = Vector2.DOWN
	stance = Vector2.DOWN
	look_dir = Vector2.DOWN
	gait_from = pos
	legs_tied = 0
	leg_touch_t = [-INF, -INF, -INF, -INF]
	hold_noticed = false
	dust_rings.clear()
	confetti.clear()
	ghosts.clear()
	bits.clear()
	cracks.clear()
	enraged = false
	plinth_cracked = false
	card_t = -1.0
	lean = 0.0
	leg_poles.clear()
	for off: Vector2 in LEG_OFFSETS:
		leg_poles.append(pos + off)
	basket_t = [-1.0, -1.0]
	basket_tipped = [false, false]
	yarn.clear()
	yarn_tangles.clear()
	yarn_ball = -1
	yarn_cd = 0.0
	bounce_from = Vector2.ZERO
	bounce_to = Vector2.ZERO
	bounce_awning_idx = -1
	awnings_bounced = 0
	awning_bounce_t.clear()
	for _i in range(AWNINGS.size()):
		awning_bounce_t.append(0.0)
	fx.seed = 1907
	_build_crowd()


# The onlookers: a diner at each terrace table, and people lining the rambla
# by the start plinth and round the plaça, outside the walls. Drawn only.
func _build_crowd() -> void:
	crowd.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2701
	for tr: Rect2 in TERRACES:
		for r in range(3):
			for c in range(2):
				var tp := tr.position + Vector2(16.0 + float(c) * 44.0, 24.0 + float(r) * 48.0)
				_add_onlooker(rng, tp + Vector2(0.0, -15.0), true)
	for side: float in [-1.0, 1.0]:
		var x: float = 640.0 + side * (HALF + 22.0)
		var y := -260.0
		while y > -700.0:
			_add_onlooker(rng, Vector2(x + rng.randf_range(-7.0, 7.0), y), false)
			y -= rng.randf_range(34.0, 48.0)
		y = -4180.0
		while y > -4900.0:
			_add_onlooker(rng, Vector2(x + side * 40.0 + rng.randf_range(-8.0, 8.0), y), false)
			if rng.randf() < 0.5:
				_add_onlooker(rng, Vector2(x + side * 68.0 + rng.randf_range(-6.0, 6.0), y - 18.0), false)
			y -= rng.randf_range(30.0, 42.0)


func _add_onlooker(rng: RandomNumberGenerator, at: Vector2, seated: bool) -> void:
	crowd.append({
		"p": at,
		"shirt": SHIRTS[rng.randi() % SHIRTS.size()],
		"skin": SKINS[rng.randi() % SKINS.size()],
		"hair": HAIRS[rng.randi() % HAIRS.size()],
		"ph": rng.randf() * TAU,
		"seated": seated,
	})


func update_leg_positions() -> void:
	if leg_poles.size() != 4:
		return
	var leash_furn: Array = main.leash.furniture_poles if main.leash != null else []
	if leg_furniture_indices.size() != leg_indices.size():
		# the leash's furniture list is a copy: find the legs in it once
		leg_furniture_indices.clear()
		for k in range(leg_indices.size()):
			leg_furniture_indices.append(leash_furn.find(leg_poles[k]))
	for k in range(4):
		var target: Vector2 = pos + LEG_OFFSETS[k].rotated(stance.angle() - PI * 0.5)
		leg_poles[k] = target
		if k < leg_indices.size():
			var idx: int = leg_indices[k]
			if idx >= 0 and idx < main.poles.size():
				main.poles[idx] = target
			var si: int = leg_soft_indices[k]
			if si >= 0 and si < main.rope_soft.size():
				main.rope_soft[si] = target
			var fi: int = leg_furniture_indices[k]
			if fi >= 0 and fi < leash_furn.size():
				leash_furn[fi] = target


func beaten() -> bool:
	return state == State.PURR


# awake and not yet purring: the fight is on
func in_fight() -> bool:
	return state != State.IDLE and not beaten()


func damage_boss(amt: float) -> void:
	var was := hp
	hp = maxf(0.0, hp - amt)
	if hp < was:
		flash = 1.0
		_cheer_up()
	if hp <= MAX_HP * 0.5 and phase == 1:
		phase = 2
		main.feed.say(I18n.t("w_el_gat_is_furious"), EventFeed.Tone.LOUD)
		main.human.notice(I18n.t("w_is_that_cat_running_at_us"), 2.2)
	if hp <= 0.0 and was > 0.0:
		main.feed.say(I18n.t("w_el_gat_has_had_enough_after_him"), EventFeed.Tone.GOOD)


func transition_to(new_state: State) -> void:
	# whatever he was doing, out of fight he goes home to his plinth, and the
	# first time he is back on his feet below half he rears up first
	if new_state == State.PROWL and hp <= 0.0:
		new_state = State.RETREAT
	elif new_state == State.PROWL and phase == 2 and not enraged:
		new_state = State.ENRAGE
	state = new_state
	state_t = 0.0
	act_t = 0.0
	match new_state:
		State.AWAKEN:
			gasp = 1.0
			Sfx.play("drum", 0.95, -4.0)
			Sfx.play("ooooh", 0.9, -10.0)
			card_t = 0.0
			_ensure_card()
		State.ENRAGE:
			enraged = true
			Sfx.play("gat_roar", 0.8, -2.0)
			main.shake_t = maxf(float(main.shake_t), 0.7)
			gasp = 1.0
			_crowd_shout(GASPS)
		State.SWAT:
			state_t = SWAT_WARN
			swat_paw_active = 1 - swat_paw_active
			var to_dog: Vector2 = main.dog.global_position - pos
			swat_pos = pos + to_dog.limit_length(110.0)
			dust_rings.append({"pos": swat_pos, "r": SWAT_RADIUS, "life": SWAT_WARN, "max_life": SWAT_WARN, "warn": true})
		State.POUNCE_WARN:
			state_t = POUNCE_WARN
			Sfx.play("gat_purr", 1.4, -8.0)
			pounce_from = pos
			# where she is now, inside the rambla: he commits to it
			var tgt: Vector2 = main.dog.global_position
			pounce_to = Vector2(clampf(tgt.x, CORRIDOR_L + 60.0, CORRIDOR_R - 60.0),
				clampf(tgt.y, PEDESTAL_POS.y - 160.0, float(main.START_Y)))
			pounce_dir = (pounce_to - pos).normalized() if pounce_to.distance_to(pos) > 1.0 else Vector2.DOWN
			dust_rings.append({"pos": pounce_to, "r": POUNCE_R, "life": POUNCE_WARN, "max_life": POUNCE_WARN, "warn": true})
			gasp = 1.0
			_crowd_shout(GASPS)
		State.POUNCE:
			state_t = POUNCE_TIME
			ghost_t = 0.0
			Sfx.play("gat_roar", 1.2, -4.0)
			Sfx.play("fling", 0.85, -4.0)
		State.BOUNCE:
			state_t = BOUNCE_TIME
			ghost_t = 0.0
		State.SKID:
			state_t = SKID_TIME
		State.YARN:
			state_t = YARN_CHASE
			bat_cd = 0.0
			tail_tugged = false
			Sfx.play("gat_purr", 1.6, -6.0)
			main.feed.say(I18n.t("w_yarn_his_back_is_turned"), EventFeed.Tone.GOOD)
		State.STUNNED:
			state_t = STUN_TIME
			stun_booped = false
			stun_pummeled = false
			spin_t = 0.5
			Sfx.play("strain", 1.0, -5.0)
			main.shake_t = maxf(float(main.shake_t), 0.6)
			_burst(pos + face_dir * 40.0, 14, Color(1.0, 0.9, 0.45), 180.0, 380.0, 2.5, 0.35, true)
		State.RETREAT:
			_crowd_shout(CHEERS)
			retreat_path.clear()
			retreat_seen = pos
			retreat_check = RETREAT_STALL_S
		State.ROAR:
			pos = PEDESTAL_POS
			face_dir = Vector2.DOWN
			stance = Vector2.DOWN
			update_leg_positions()
			legs_tied = 0
			leg_touch_t = [-INF, -INF, -INF, -INF]
			ls_swat_t = 0.0
			ls_swat_cd = LAST_SWAT_EVERY
			Sfx.play("gat_roar", 0.95, -3.0)
			main.shake_t = maxf(float(main.shake_t), 0.6)
			main.feed.say(I18n.t("w_tie_up_his_legs"), EventFeed.Tone.LOUD)
			# back up on his plinth with a thump
			for d_rad in [70.0, 130.0]:
				dust_rings.append({"pos": pos, "r": d_rad, "life": 0.7, "max_life": 0.7})
			_burst(pos, 16, STONE_DARK, 90.0, 260.0, 3.5, 0.6, false, 260.0)
			_scatter_pigeons(pos, 240.0)
		State.WRAPPED:
			state_t = WOBBLE_TIME
			ls_swat_t = 0.0
			Sfx.play("intro_taut", 0.9, -5.0)
			Sfx.play("strain", 1.1, -5.0)
			Sfx.play("ooooh", 1.0, -8.0)
			main.shake_t = maxf(float(main.shake_t), 0.8)
			gasp = 1.0
		State.TOPPLED:
			snout_pos = pos + Vector2(-54.0, -18.0)
			Sfx.play("stone", 0.9, -3.0)
			Sfx.play("gat_clang", 0.8, -2.0)
			Sfx.play("whoop", 1.0, -6.0)
			main.gat_toppled = true
			main.shake_t = 1.4
			main.feed.say(I18n.t("w_el_gat_is_down"), EventFeed.Tone.LOUD)
			for d_rad in [40.0, 90.0, 150.0, 230.0]:
				dust_rings.append({"pos": pos, "r": d_rad, "life": 0.8, "max_life": 0.8})
			_burst(pos, 26, STONE_DARK, 120.0, 340.0, 4.0, 0.8, false, 300.0)
			_burst(pos + Vector2(-40.0, 0.0), 18, Color(1.0, 0.9, 0.45), 200.0, 460.0, 2.5, 0.4, true)
			_scatter_pigeons(pos, 900.0)
			screen_flash = 0.7
			_big_hit()
			_cheer_up()
			_crowd_shout(CHEERS)
		State.PURR:
			pos = PEDESTAL_POS
			update_leg_positions()
			Sfx.play("gat_purr", 1.0, -4.0)
			Sfx.play("star", 1.1)
			Sfx.play("whoop", 1.1, -4.0)
			main.gat_booped = true
			Ach.on_boss_settled(main, "boss_gat")
			main.combo.add("BOOP", 10)
			main.float_text(snout_pos, I18n.t("w_booped_10"), Color(1.0, 0.88, 0.25))
			main.feed.say(I18n.t("w_the_rambla_is_yours"), EventFeed.Tone.GOOD)
			main.human.say_line(I18n.t("w_nice_kitty"))
			cheer = 1.0
			fireworks_left = FIREWORKS
			firework_t = 0.15
			heart_t = 0.0
			shout_cd = 0.0
			_crowd_shout(WINS)
			var cols: Array[Color] = [Color(0.96, 0.35, 0.30), Color(0.95, 0.80, 0.25), Color(0.25, 0.65, 0.95), Color(0.35, 0.85, 0.40)]
			for i in range(48):
				var ang := TAU * float(i) / 48.0
				var spd := fx.randf_range(80.0, 240.0)
				confetti.append({"pos": pos, "vel": Vector2(cos(ang), sin(ang)) * spd, "col": cols[i % 4], "life": 3.0})
			if not plinth_film_shown and FilmPlayer.should_play(main):
				plinth_film_shown = true
				FilmPlayer.play(main, load(FILM_PLINTH))


func execute_swat() -> void:
	Sfx.play("stone", 1.1, -5.0)
	main.shake_t = maxf(float(main.shake_t), 0.4)
	var dog_p: Vector2 = main.dog.global_position
	var d_dist: float = dog_p.distance_to(swat_pos)
	if d_dist <= SWAT_RADIUS:
		var dir: Vector2 = (dog_p - swat_pos).normalized() if d_dist > 1.0 else Vector2.DOWN
		main.dog.knocked(dir, "paw")
	elif d_dist < SWAT_REACH and hp > 0.0:
		# the last stand's swats are only to dodge: out of fight they pay nothing
		main.gat_swats_dodged += 1
		main.combo.add("DODGE", 2)
		main.float_text(swat_pos, I18n.t("w_dodged_2"), Color(0.8, 1.0, 0.7))
		damage_boss(DODGE_DAMAGE)
	if main.human.global_position.distance_to(swat_pos) <= SWAT_RADIUS:
		main.human.bumped((main.human.global_position - swat_pos).normalized())
	_scatter_pigeons(swat_pos, 180.0)
	# the paw leaves the paving cracked
	cracks.append({"p": swat_pos, "a": fx.randf() * TAU, "life": CRACK_LIFE})
	if cracks.size() > CRACKS_MAX:
		cracks.remove_at(0)
	dust_rings.append({"pos": swat_pos, "r": SWAT_RADIUS * 1.6, "life": 0.45, "max_life": 0.45})
	_burst(swat_pos, 10, STONE_DARK, 80.0, 220.0, 3.0, 0.5, false, 240.0)
	_burst(swat_pos, 8, Color(1.0, 0.85, 0.4), 160.0, 320.0, 2.0, 0.25, true)


# He goes round a bench, the kiosk or a palm, never through it.
func _step_wide(delta: float) -> void:
	var off := Vector2.ZERO
	for r: Rect2 in main.solid_rects:
		# not his own two plinths: he lives on them
		if r.has_point(PEDESTAL_POS) or r.has_point(START_PLINTH):
			continue
		var near := pos.clamp(r.position, r.end)
		var d := pos - near
		if d.length_squared() < STEP_WIDE * STEP_WIDE:
			var n := d.normalized() if d.length() > 1.0 else Vector2(signf(640.0 - r.get_center().x), 0.0)
			off += n * (STEP_WIDE - d.length())
	for palm: Vector2 in PALMS:
		var d := pos - palm
		if d.length_squared() < STEP_WIDE * STEP_WIDE:
			off += d.normalized() * (STEP_WIDE - d.length())
	if off != Vector2.ZERO:
		pos += off.limit_length(PROWL_SPEED * 1.4 * delta)
		pos.x = clampf(pos.x, CORRIDOR_L + 60.0, CORRIDOR_R - 60.0)
		pos.y = maxf(pos.y, PEDESTAL_POS.y)


# Keep El Gat clear of benches, terraces, palms, kiosk and plinths while on the ground.
func _push_from_solids(skip_pedestal: bool = true) -> void:
	if main == null:
		return
	for _pass in range(3):
		var moved := false
		for bl: Dictionary in main.bypasser_blockers:
			var bid := String(bl.get("id", ""))
			if bid.begins_with("manhole_") or bid.begins_with("cellar_"):
				continue
			if bl.has("rect"):
				var raw: Rect2 = bl["rect"]
				if skip_pedestal and raw.has_point(PEDESTAL_POS):
					continue
				var r: Rect2 = raw.grow(BODY_R)
				if r.has_point(pos):
					var dl := pos.x - r.position.x
					var dr := r.end.x - pos.x
					var dt := pos.y - r.position.y
					var db := r.end.y - pos.y
					var mn := minf(minf(dl, dr), minf(dt, db))
					if mn == dl:
						pos.x = r.position.x
					elif mn == dr:
						pos.x = r.end.x
					elif mn == dt:
						pos.y = r.position.y
					else:
						pos.y = r.end.y
					moved = true
			else:
				var c: Vector2 = bl["center"]
				var rr: float = float(bl["radius"]) + BODY_R
				var d := pos - c
				var l := d.length()
				if l < rr:
					pos = c + (d / l if l > 0.5 else Vector2.RIGHT) * rr
					moved = true
		if not moved:
			break
	pos.x = clampf(pos.x, CORRIDOR_L + 60.0, CORRIDOR_R - 60.0)
	pos.y = maxf(pos.y, PEDESTAL_POS.y)


# where a retreat is heading this frame: the lane first once he has stalled
func retreat_goal() -> Vector2:
	while not retreat_path.is_empty() and pos.distance_to(retreat_path[0]) < 14.0:
		retreat_path.pop_front()
	return PEDESTAL_POS if retreat_path.is_empty() else retreat_path[0]


func _watch_retreat(delta: float) -> void:
	retreat_check -= delta
	if retreat_check > 0.0:
		return
	retreat_check = RETREAT_STALL_S
	if pos.distance_to(retreat_seen) < RETREAT_SPEED * RETREAT_STALL_S * 0.25:
		# stalled: the way round, or (stalled on that) straight home again
		if retreat_path.is_empty():
			retreat_path = [Vector2(pos.x, maxf(pos.y, RETREAT_CLEAR_Y)),
				Vector2(RETREAT_LANE_X, RETREAT_CLEAR_Y)]
		else:
			retreat_path.clear()
	retreat_seen = pos


# His bulk comes round at `rate`; his feet come with it.
func _turn(want: Vector2, rate: float, delta: float) -> void:
	if want.length_squared() < 1.0e-6:
		return
	var a := face_dir.angle_to(want)
	face_dir = face_dir.rotated(clampf(a, -rate * delta, rate * delta)).normalized()
	if state != State.ROAR:
		stance = face_dir


# His head finds her before the rest of him does.
func _tick_head(delta: float) -> void:
	var want := face_dir
	if state in [State.PROWL, State.ENRAGE, State.ROAR, State.AWAKEN]:
		want = face_dir.rotated(clampf(face_dir.angle_to(_to_dog_dir()), -NECK, NECK))
	var a := look_dir.angle_to(want)
	look_dir = look_dir.rotated(clampf(a, -HEAD_TURN * delta, HEAD_TURN * delta)).normalized()
	var step := pos.distance_to(gait_from)
	gait_from = pos
	if step < 30.0 and hop_z < 8.0:
		gait += step
		moved = lerpf(moved, step / maxf(delta, 0.001), minf(delta * 8.0, 1.0))
	else:
		moved = 0.0


func _to_dog_dir() -> Vector2:
	var to_dog: Vector2 = main.dog.global_position - pos
	return to_dog.normalized() if to_dog.length() > 1.0 else Vector2.DOWN


# Bits thrown from a point: stone chips and dust (lob > 0 throws them up and
# they fall back), sparks (drawn as streaks), leaves, steam.
func _burst(at: Vector2, n: int, col: Color, spd_lo: float, spd_hi: float,
		r: float, life: float, spark := false, lob := 0.0) -> void:
	for i in range(n):
		var ang := fx.randf() * TAU
		var spd := fx.randf_range(spd_lo, spd_hi)
		bits.append({
			"p": at, "v": Vector2(cos(ang), sin(ang)) * spd * (0.55 if lob > 0.0 else 1.0),
			"z": 0.0, "vz": fx.randf_range(0.5, 1.0) * lob,
			"life": life * fx.randf_range(0.7, 1.0), "max": life,
			"col": col, "r": r, "spark": spark,
		})


# A beat of slow motion for the hits that matter. The bot playing the soak
# never fights him.
func _big_hit() -> void:
	if main.auto_walk:
		return
	main._slowmo()


func _cheer_up() -> void:
	cheer = 1.0
	gasp = 0.0
	Sfx.play("whoop", fx.randf_range(0.9, 1.15), -12.0)
	_crowd_shout(CHEERS)


# One of the onlookers near the dog calls out, now and then.
func _crowd_shout(lines: Array[String]) -> void:
	if shout_cd > 0.0 or crowd.is_empty():
		return
	var dog_p: Vector2 = main.dog.global_position
	var best := -1
	var best_d := 560.0
	var start := fx.randi() % crowd.size()
	for k in range(crowd.size()):
		var i := (start + k) % crowd.size()
		var d: float = (crowd[i].p as Vector2).distance_to(dog_p)
		if d < best_d and d > 90.0:
			best_d = d
			best = i
			if d < 420.0:
				break
	if best < 0:
		return
	shout_cd = SHOUT_GAP
	main.float_text(crowd[best].p + Vector2(0.0, -14.0), lines[fx.randi() % lines.size()],
			Color(1.0, 1.0, 1.0), main.POP_SAY)


# Keeps a walker out of his body while he is down on the paving. Your human
# keeps right clear of the bronze as it is drawn, haunches and all: they stood
# on his back. She may lean in, to boop him and to get at his legs, and a
# human flung at him has to reach him.
func _shove_out(body: Node2D) -> void:
	if body == main.human and body.whirl_flung_t <= 0.0 and body.velocity.length() < 200.0:
		_shove_from(body, pos - face_dir * 22.0, HUMAN_CLEAR)
		_shove_from(body, pos + face_dir * 18.0, HUMAN_CLEAR)
		_shove_from(body, pos + face_dir * 30.0 + look_dir * 22.0, HEAD_R + 12.0)
		return
	# his bulk, then his head, which stands out of the front of it
	_shove_from(body, pos, BODY_R)
	_shove_from(body, pos + face_dir * 30.0 + look_dir * 22.0, HEAD_R)


func _shove_from(body: Node2D, c: Vector2, r_out: float) -> void:
	var d: Vector2 = body.global_position - c
	var l := d.length()
	if l >= r_out:
		return
	var n: Vector2 = d / l if l > 0.5 else face_dir
	var to: Vector2 = c + n * r_out
	# never into a bench, a terrace or a palm trunk: pinned there, she would be stuck
	for r: Rect2 in main.solid_rects:
		if r.grow(14.0).has_point(to):
			return
	for palm: Vector2 in PALMS:
		if to.distance_squared_to(palm) < (main.POLE_RADIUS + 14.0) * (main.POLE_RADIUS + 14.0):
			return
	body.global_position = to


func _scatter_pigeons(at: Vector2, r: float) -> void:
	for p in main.get_tree().get_nodes_in_group("pigeons"):
		if p.global_position.distance_to(at) < r:
			p.scare()


# --- Counters ----------------------------------------------------------------

# A taut leash across his path: the middle of the rope, not the dog's collar
# or your human's hand, within his body.
func check_clothesline() -> bool:
	var l = main.leash
	if l == null or l.detached:
		return false
	var rest: float = maxf(float(l.rest_len), 1.0)
	if l.taut_amount(l.used_length() / rest) < 0.15:
		return false
	var hit_sq := HIT_BOX_RADIUS * HIT_BOX_RADIUS
	var n: int = l.pts.size()
	for i in range(CLOTHESLINE_END_PTS, n - 1 - CLOTHESLINE_END_PTS):
		var cp: Vector2 = Geometry2D.get_closest_point_to_segment(pos, l.pts[i], l.pts[i + 1])
		if pos.distance_squared_to(cp) <= hit_sq:
			return true
	return false


func check_obstacle_collision() -> bool:
	for palm: Vector2 in PALMS:
		if pos.distance_squared_to(palm) < 42.0 * 42.0:
			return true
	for tr: Rect2 in TERRACES:
		if tr.grow(32.0).has_point(pos):
			return true
	return false


func check_human_pummel() -> bool:
	if main.human.global_position.distance_to(pos) > 68.0:
		return false
	return main.human.whirl_flung_t > 0.0 or main.human.velocity.length() > 200.0


func _pummel() -> void:
	main.gat_human_pummeled = true
	damage_boss(PUMMEL_DAMAGE * main.human.fling_force())
	Sfx.play("thud", 1.0, -3.0)
	Sfx.play("gat_clang", 1.2, -5.0)
	main.shake_t = 1.2
	main.human.bumped((main.human.global_position - pos).normalized())
	main.feed.say(I18n.t("w_human_bowling"), EventFeed.Tone.LOUD)
	main.combo.add("PUMMEL", 12)
	main.float_text(pos, I18n.t("w_bowled_12"), Color(1.0, 0.6, 0.4))
	main.human.notice(I18n.t("w_ow_solid_bronze"), 2.2)
	for d_rad in [45.0, 90.0]:
		dust_rings.append({"pos": pos, "r": d_rad, "life": 0.7, "max_life": 0.7})
	_burst(pos, 16, Color(1.0, 0.9, 0.45), 200.0, 420.0, 2.5, 0.4, true)
	screen_flash = 0.35
	_big_hit()


# --- The tangle --------------------------------------------------------------

func update_leg_tangle() -> void:
	var now: float = main.elapsed
	legs_tied = 0
	for k in range(leg_poles.size()):
		if main.leash != null and main.leash.touches(leg_poles[k]):
			leg_touch_t[k] = now
		if now - leg_touch_t[k] <= LEG_MEMORY:
			legs_tied += 1
	if legs_tied >= LEGS_TO_TIE:
		transition_to(State.WRAPPED)


func _hold_human() -> void:
	# He will not walk into the plaça past a cat the size of a car. auto_walk
	# (the CI soak and the autowalk smoke) passes, as it cannot fight.
	var h = main.human
	var want: bool = not beaten() and not main.auto_walk and not h.homeward \
		and h.global_position.y < HOLD_Y + 260.0
	if want:
		h.tut_hold_y = HOLD_Y
		# in the last stand they wait on his line: off to one side they would
		# hold the leash short of going round him
		h.tut_hold_x = PEDESTAL_POS.x if state in [State.ROAR, State.WRAPPED] else INF
		# the hold stops the reel's fiddling, and the tangle round his plinth
		# needs the whole leash, as the tutorial's holds do
		if main.leash_target < main.LEASH_LENGTH:
			main.set_leash_target(main.LEASH_LENGTH)
		if not hold_noticed and h.global_position.y < HOLD_Y + 20.0:
			hold_noticed = true
			h.notice(I18n.t("w_not_past_that_cat"), 1.8)
	elif h.tut_hold_y == HOLD_Y:
		h.tut_hold_y = -INF
		h.tut_hold_x = INF


# --- State Machine Tick ------------------------------------------------------

func tick_state(delta: float) -> void:
	if main.frozen:
		return

	for i in range(dust_rings.size() - 1, -1, -1):
		var dr: Dictionary = dust_rings[i]
		dr.life -= delta
		if dr.life <= 0.0:
			dust_rings.remove_at(i)
	for i in range(confetti.size() - 1, -1, -1):
		var cf: Dictionary = confetti[i]
		cf.life -= delta
		cf.pos += cf.vel * delta
		cf.vel.y += 120.0 * delta
		if cf.life <= 0.0:
			confetti.remove_at(i)
	_tick_show(delta)

	_hold_human()
	var dog_p: Vector2 = main.dog.global_position
	act_t += delta
	_tick_market(delta, dog_p)
	_tick_head(delta)

	match state:
		State.IDLE:
			# the film first, once; the wake when it has handed the walk back
			if dog_p.y < WAKE_Y and not bool(main.get("film_playing")):
				if not film_shown and FilmPlayer.should_play(main):
					film_shown = true
					FilmPlayer.play(main, load(FILM))
				else:
					transition_to(State.AWAKEN)

		State.AWAKEN:
			var was := act_t - delta
			if was < AWAKEN_CRACK and act_t >= AWAKEN_CRACK:
				plinth_cracked = true
				Sfx.play("stone", 1.2, -3.0)
				main.shake_t = maxf(float(main.shake_t), 0.5)
				_burst(START_PLINTH, 18, STONE_DARK, 90.0, 260.0, 4.0, 0.7, false, 280.0)
			if was < AWAKEN_ROAR and act_t >= AWAKEN_ROAR:
				Sfx.play("gat_roar", 0.9, -1.0)
				main.shake_t = maxf(float(main.shake_t), 0.9)
				for d_rad in [90.0, 180.0, 300.0]:
					dust_rings.append({"pos": pos, "r": d_rad, "life": 0.9, "max_life": 0.9})
				_scatter_pigeons(pos, 260.0)
				main.human.notice(I18n.t("w_huh_big_cat_today"), 2.2)
			# rears up, then hops down off the front of his plinth
			var from := START_PLINTH
			var to := START_PLINTH + Vector2(0.0, -PLINTH_HALF.y - BODY_R - 4.0)
			if act_t < AWAKEN_HOP:
				hop_z = minf(act_t / AWAKEN_ROAR, 1.0) * 12.0
			else:
				var k := clampf((act_t - AWAKEN_HOP) / (AWAKEN_TIME - AWAKEN_HOP - 0.2), 0.0, 1.0)
				pos = from.lerp(to, k)
				hop_z = 12.0 * (1.0 - k) + sin(k * PI) * 46.0
				if k >= 1.0 and was < AWAKEN_TIME - 0.2:
					Sfx.play("gat_clang", 0.7, -4.0)
					main.shake_t = maxf(float(main.shake_t), 0.5)
					dust_rings.append({"pos": pos, "r": 80.0, "life": 0.6, "max_life": 0.6})
					_burst(pos, 12, DUST_COLOR, 60.0, 180.0, 4.0, 0.6, false, 120.0)
				update_leg_positions()
			if act_t >= AWAKEN_TIME:
				hop_z = 0.0
				transition_to(State.PROWL)

		State.ENRAGE:
			_turn(_to_dog_dir(), TURN_STRIKE, delta)
			hop_z = sin(clampf(act_t / ENRAGE_TIME, 0.0, 1.0) * PI) * 16.0
			if act_t - delta < ENRAGE_BLAST and act_t >= ENRAGE_BLAST:
				main.shake_t = maxf(float(main.shake_t), 1.0)
				for d_rad in [80.0, 160.0, 260.0]:
					dust_rings.append({"pos": pos, "r": d_rad, "life": 0.8, "max_life": 0.8})
				_burst(pos, 24, Color(1.0, 0.55, 0.3), 260.0, 420.0, 3.0, 0.4, true)
				_scatter_pigeons(pos, 500.0)
				screen_flash = 0.25
			if act_t >= ENRAGE_TIME:
				hop_z = 0.0
				# the first pounce comes soon after
				pounce_cooldown = 0.6
				transition_to(State.PROWL)

		State.PROWL:
			swat_cooldown -= delta
			pounce_cooldown -= delta
			# north only, LEAD ahead of your human, never past his plinth
			var want_y := maxf(minf(pos.y, main.human.global_position.y - LEAD), PEDESTAL_POS.y)
			# she is right against him: he does not walk into her
			var against := dog_p.distance_to(pos) < BODY_R + 24.0
			if against and dog_p.y < pos.y:
				want_y = pos.y
			var spd := CATCH_SPEED if pos.y - want_y > 120.0 else PROWL_SPEED
			pos.y = move_toward(pos.y, want_y, spd * delta)
			# between the palm rows, clear of the terraces
			var want_x := clampf(dog_p.x, CORRIDOR_L + 130.0, CORRIDOR_R - 130.0)
			if not against:
				pos.x = move_toward(pos.x, want_x, DRIFT_SPEED * delta)
			_step_wide(delta)
			_push_from_solids(false)
			# near, or winding up to spring, he squares up to her; otherwise
			# he walks the way he is facing
			var d := dog_p.distance_to(pos)
			var want := _to_dog_dir()
			var winding := phase == 2 and pounce_cooldown < 0.7 and d > POUNCE_MIN and d < POUNCE_MAX
			if d > NEAR and not winding and absf(pos.y - want_y) > 2.0:
				want = Vector2(clampf((want_x - pos.x) / 160.0, -0.6, 0.6), signf(want_y - pos.y))
			_turn(want, TURN_ANGRY if phase == 2 else TURN, delta)
			var faces := face_dir.dot(_to_dog_dir()) > FACING
			update_leg_positions()
			yarn_cd -= delta
			var ball := _yarn_in_reach()
			if ball >= 0 and hp > 0.0:
				# a cat is a cat: loose yarn beats a swat or a pounce
				yarn_ball = ball
				transition_to(State.YARN)
				return
			if d < SWAT_REACH and swat_cooldown <= 0.0 and faces:
				swat_cooldown = SWAT_COOLDOWN
				transition_to(State.SWAT)
			elif phase == 2 and pounce_cooldown <= 0.0 and faces and d > POUNCE_MIN and d < POUNCE_MAX:
				pounce_cooldown = POUNCE_COOLDOWN
				transition_to(State.POUNCE_WARN)

		State.SWAT:
			_turn(swat_pos - pos, TURN_STRIKE, delta)
			update_leg_positions()
			state_t -= delta
			if state_t <= 0.0:
				execute_swat()
				transition_to(State.PROWL)

		State.POUNCE_WARN:
			_turn(pounce_dir, TURN_STRIKE, delta)
			update_leg_positions()
			state_t -= delta
			if state_t <= 0.0:
				transition_to(State.POUNCE)

		State.POUNCE:
			state_t -= delta
			var k := 1.0 - clampf(state_t / POUNCE_TIME, 0.0, 1.0)
			pos = pounce_from.lerp(pounce_to, k)
			hop_z = sin(k * PI) * POUNCE_HEIGHT
			update_leg_positions()
			ghost_t -= delta
			if ghost_t <= 0.0:
				ghost_t = 0.05
				ghosts.append({"p": pos - Vector2(0.0, hop_z), "f": face_dir, "life": 0.3})
			# a taut leash across him in the air catches him
			if k > 0.15 and k < 0.9 and check_clothesline():
				hop_z = 0.0
				main.gat_clotheslined = true
				damage_boss(CLOTHESLINE_DAMAGE)
				Sfx.play("intro_taut", 1.0, -4.0)
				Sfx.play("gat_clang", 1.1, -3.0)
				main.shake_t = 1.1
				main.feed.say(I18n.t("w_caught_in_the_leash"), EventFeed.Tone.LOUD)
				main.combo.add("CLOTHESLINE", 8)
				main.float_text(pos, I18n.t("w_caught_8"), Color(1.0, 0.85, 0.2))
				for d_rad in [35.0, 70.0]:
					dust_rings.append({"pos": pos, "r": d_rad, "life": 0.6, "max_life": 0.6})
				screen_flash = 0.35
				_big_hit()
				transition_to(State.STUNNED)
				return
			if state_t <= 0.0:
				_land()
				return

		State.BOUNCE:
			state_t -= delta
			var k := 1.0 - clampf(state_t / BOUNCE_TIME, 0.0, 1.0)
			pos = bounce_from.lerp(bounce_to, k)
			hop_z = sin(k * PI) * BOUNCE_HEIGHT
			update_leg_positions()
			ghost_t -= delta
			if ghost_t <= 0.0:
				ghost_t = 0.05
				ghosts.append({"p": pos - Vector2(0.0, hop_z), "f": face_dir, "life": 0.3})
			if state_t <= 0.0:
				_finish_awning_bounce()
				return

		State.SKID:
			state_t -= delta
			pos += pounce_dir * SKID_SPEED * (state_t / SKID_TIME) * delta
			pos.x = clampf(pos.x, CORRIDOR_L + 60.0, CORRIDOR_R - 60.0)
			_push_from_solids(false)
			update_leg_positions()
			if fmod(state_t, 0.06) < delta:
				_burst(pos - pounce_dir * 40.0, 2, DUST_COLOR, 30.0, 90.0, 5.0, 0.5)
			if check_human_pummel():
				_pummel()
				transition_to(State.STUNNED)
				stun_pummeled = true
				return
			if state_t <= 0.0:
				transition_to(State.PROWL)

		State.YARN:
			_tick_yarn_chase(delta, dog_p)

		State.STUNNED:
			state_t -= delta
			if not stun_pummeled and check_human_pummel():
				stun_pummeled = true
				_pummel()
			if state_t <= 0.0:
				transition_to(State.PROWL)

		State.RETREAT:
			var goal: Vector2 = retreat_goal()
			if pos.distance_to(PEDESTAL_POS) > 80.0:
				_turn(goal - pos, TURN_STRIKE, delta)
			else:
				_turn(Vector2.DOWN, TURN_STRIKE, delta)
			pos = pos.move_toward(goal, RETREAT_SPEED * delta)
			_push_from_solids(true)
			_watch_retreat(delta)
			update_leg_positions()
			if pos.distance_to(PEDESTAL_POS) < 1.0:
				transition_to(State.ROAR)

		State.ROAR:
			_tick_last_stand(delta, dog_p)
			update_leg_tangle()

		State.WRAPPED:
			state_t -= delta
			if state_t <= 0.0:
				transition_to(State.TOPPLED)

		State.PURR:
			purr_vibe = sin(AnimClock.msec() * 0.035) * 1.5
			firework_t -= delta
			if fireworks_left > 0 and firework_t <= 0.0:
				fireworks_left -= 1
				firework_t = FIREWORK_GAP
				_firework()
			heart_t -= delta
			if heart_t <= 0.0 and act_t < 5.0:
				heart_t = 0.45
				bits.append({"p": pos + Vector2(fx.randf_range(-30.0, 30.0), -40.0),
					"v": Vector2(fx.randf_range(-15.0, 15.0), -55.0), "z": 0.0, "vz": 0.0,
					"life": 1.6, "max": 1.6, "col": Color(1.0, 0.45, 0.55), "r": 7.0,
					"spark": false, "heart": true})

	# solid off his plinths, where the plinth itself keeps walkers off. The
	# autowalk bot cannot fight him and is not held, so he would stand in
	# its way in the plaça for ever: to the bot he is a ghost.
	push_clear()


# Also called after the leash solve (the keep_out hook), which has the last
# word: shoved only before it, a taut leash pulled them back into him.
func push_clear() -> void:
	if not main.auto_walk and state in [State.PROWL, State.SWAT, State.POUNCE_WARN, State.SKID,
			State.STUNNED, State.RETREAT, State.ENRAGE, State.YARN] \
			or (not main.auto_walk and state == State.AWAKEN and act_t >= AWAKEN_TIME - 0.2):
		_shove_out(main.dog)
		if not main.human.is_whirling():
			_shove_out(main.human)


# The yarn stalls: a basket she bumps or drags the leash through rocks for
# YARN_WARN, then tips its balls out across the paving, where they roll and
# slow. Each basket tips once.
func _tick_market(delta: float, dog_p: Vector2) -> void:
	for i in range(YARN_BASKETS.size()):
		if basket_tipped[i]:
			continue
		var bp: Vector2 = YARN_BASKETS[i]
		if basket_t[i] < 0.0:
			if not beaten() and _basket_bumped(bp, dog_p):
				basket_t[i] = 0.0
				Sfx.play("creak", 1.3, -4.0)
			continue
		basket_t[i] += delta
		if basket_t[i] >= YARN_WARN:
			_tip_basket(i)
	for k in range(yarn.size()):
		var yb: Dictionary = yarn[k]
		var v: Vector2 = yb.v
		if v.length_squared() < 4.0:
			continue
		var p: Vector2 = yb.p + v * delta
		# off the rambla's sides, back toward the middle
		if p.x < CORRIDOR_L + 70.0 or p.x > CORRIDOR_R - 70.0:
			p.x = clampf(p.x, CORRIDOR_L + 70.0, CORRIDOR_R - 70.0)
			v.x = -v.x * 0.6
		v *= exp(-YARN_DRAG * delta)
		yb.p = p
		yb.v = v
		yb.spin = float(yb.spin) + v.length() * delta / BALL_R


func _basket_bumped(bp: Vector2, dog_p: Vector2) -> bool:
	if dog_p.distance_to(bp) < BASKET_R + 16.0:
		return true
	var l = main.leash
	if l == null or l.detached:
		return false
	var r_sq := (BASKET_R + 6.0) * (BASKET_R + 6.0)
	for lp: Vector2 in l.pts:
		if lp.distance_squared_to(bp) < r_sq:
			return true
	return false


func _tip_basket(i: int) -> void:
	basket_tipped[i] = true
	basket_t[i] = -1.0
	var bp: Vector2 = YARN_BASKETS[i]
	# out across the rambla and up it, ahead of the pair, where he walks
	var out_dir := Vector2(-signf(bp.x - 640.0), -0.55).normalized()
	Sfx.play("bump", 0.9, -3.0)
	Sfx.play("pop", 1.2, -6.0)
	main.feed.say(I18n.t("w_basket_down_yarn_everywhere"), EventFeed.Tone.PLAIN)
	for k in range(YARN_BALLS):
		var spread := lerpf(-0.65, 0.65, float(k) / float(YARN_BALLS - 1))
		var v := out_dir.rotated(spread) * YARN_ROLL * (0.8 + 0.2 * float((k + i) % 2))
		yarn.append({"p": bp + out_dir * BASKET_R * 0.6, "v": v,
			"col": YARN_COLS[(i * YARN_BALLS + k) % YARN_COLS.size()], "spin": 0.0, "from": bp})
	_burst(bp + out_dir * 10.0, 8, WICKER, 60.0, 180.0, 3.0, 0.6, false, 160.0)


# The nearest loose ball he can see from the prowl, or -1.
func _yarn_in_reach() -> int:
	if yarn_cd > 0.0:
		return -1
	var best := -1
	var best_d := YARN_NOTICE
	for k in range(yarn.size()):
		var d: float = (yarn[k].p as Vector2).distance_to(pos)
		if d < best_d:
			best_d = d
			best = k
	return best


# After the ball: he stalks it, and when he reaches it he bats it on, away
# from her, so his back stays to her. When the chase runs out the ball is
# wool on the paving and he remembers the fight.
func _tick_yarn_chase(delta: float, dog_p: Vector2) -> void:
	state_t -= delta
	bat_cd -= delta
	if yarn_ball < 0 or yarn_ball >= yarn.size():
		yarn_cd = YARN_COOLDOWN
		transition_to(State.PROWL)
		return
	var yb: Dictionary = yarn[yarn_ball]
	var bp: Vector2 = yb.p
	var to_ball := bp - pos
	if to_ball.length() > 1.0:
		_turn(to_ball, TURN_STRIKE, delta)
	if to_ball.length() > YARN_PAW:
		pos += to_ball.normalized() * minf(YARN_SPEED * delta, to_ball.length() - YARN_PAW)
	elif bat_cd <= 0.0:
		# straight on away from her: he follows it, and turns his back
		bat_cd = 0.7
		var away := bp - dog_p
		yb.v = (away.normalized() if away.length() > 1.0 else face_dir) * YARN_BAT
		Sfx.play("pop", 1.5, -10.0)
	# a little hop as he goes after it
	hop_z = absf(sin(act_t * 7.0)) * 6.0
	pos.x = clampf(pos.x, CORRIDOR_L + 70.0, CORRIDOR_R - 70.0)
	pos.y = maxf(pos.y, PEDESTAL_POS.y + 160.0)
	_push_from_solids(false)
	update_leg_positions()
	if check_human_pummel():
		hop_z = 0.0
		_pummel()
		transition_to(State.STUNNED)
		stun_pummeled = true
		return
	if state_t <= 0.0:
		hop_z = 0.0
		_unravel(yarn_ball)
		yarn_cd = YARN_COOLDOWN
		transition_to(State.PROWL)


# The ball he was after is wool on the paving now.
func _unravel(k: int) -> void:
	if k < 0 or k >= yarn.size():
		return
	yarn_tangles.append({"p": yarn[k].p, "col": yarn[k].col, "a": fx.randf() * TAU})
	yarn.remove_at(k)
	yarn_ball = -1


func tail_pos() -> Vector2:
	return pos - face_dir * 82.0 + face_dir.orthogonal() * 44.0


# On his plinth with no fight left, he still swats at her while she ties him.
func _tick_last_stand(delta: float, dog_p: Vector2) -> void:
	# his feet are roped where they stand: he turns from the waist, so far
	var to_dog := _to_dog_dir()
	var off := clampf(Vector2.DOWN.angle_to(to_dog), -0.9, 0.9)
	_turn(Vector2.DOWN.rotated(off), TURN_ANGRY, delta)
	if ls_swat_t > 0.0:
		ls_swat_t -= delta
		if ls_swat_t <= 0.0:
			execute_swat()
		return
	ls_swat_cd -= delta
	if ls_swat_cd <= 0.0 and dog_p.distance_to(pos) < LAST_SWAT_REACH:
		ls_swat_cd = LAST_SWAT_EVERY
		ls_swat_t = SWAT_WARN
		swat_paw_active = 1 - swat_paw_active
		swat_pos = pos + (dog_p - pos).limit_length(120.0)
		dust_rings.append({"pos": swat_pos, "r": SWAT_RADIUS, "life": SWAT_WARN, "max_life": SWAT_WARN, "warn": true})


func _awning_at(p: Vector2) -> int:
	for i in range(AWNINGS.size()):
		if AWNINGS[i].grow(AWNING_CATCH_GROW).has_point(p):
			return i
	return -1


# Touchdown: a striped café awning catches him and flings him back off balance
# before anything under it gets flattened; onto a terrace table or a palm he
# crashes; onto her (or your human) it is a hit; onto nothing he skids.
func _land() -> void:
	hop_z = 0.0
	pos = pounce_to
	update_leg_positions()
	_scatter_pigeons(pos, 200.0)
	var aw_idx := _awning_at(pos)
	if aw_idx >= 0:
		bounce_awning_idx = aw_idx
		if aw_idx < awning_bounce_t.size():
			awning_bounce_t[aw_idx] = AWNING_BOUNCE_FX
		bounce_from = pos
		var center_shift := 40.0 if pos.x < 640.0 else -40.0
		bounce_to = Vector2(640.0 + center_shift, clampf(pos.y, HOLD_Y + 80.0, -560.0))
		face_dir = (pos - bounce_to).normalized() if bounce_to.distance_to(pos) > 1.0 else Vector2.DOWN
		Sfx.play("intro_taut", 1.1, -2.0)
		Sfx.play("fling", 1.15, -3.0)
		main.shake_t = maxf(float(main.shake_t), 0.45)
		dust_rings.append({"pos": pos, "r": POUNCE_R * 1.1, "life": 0.45, "max_life": 0.45, "col": AWNING_B})
		_burst(pos, 8, AWNING_B, 70.0, 170.0, 4.0, 0.5, false, 150.0)
		main.feed.say(I18n.t("w_boing_off_the_cafe_awning"), EventFeed.Tone.GOOD)
		main.float_text(pos, I18n.t("w_boing"), Color(1.0, 0.88, 0.35))
		gasp = 0.8
		transition_to(State.BOUNCE)
		return
	Sfx.play("gat_clang", 0.75, -5.0)
	main.shake_t = maxf(float(main.shake_t), 0.5)
	dust_rings.append({"pos": pos, "r": POUNCE_R * 1.3, "life": 0.5, "max_life": 0.5})
	_burst(pos, 10, DUST_COLOR, 60.0, 200.0, 4.0, 0.6, false, 140.0)
	if check_obstacle_collision():
		main.gat_tree_smashed = true
		damage_boss(SMASH_DAMAGE)
		Sfx.play("stone", 0.9, -3.0)
		Sfx.play("gat_clang", 0.95, -3.0)
		main.shake_t = 1.2
		main.feed.say(I18n.t("w_crash_right_onto_it"), EventFeed.Tone.LOUD)
		main.combo.add("SMASH", 6)
		main.float_text(pos, I18n.t("w_smash_6"), Color(0.9, 0.5, 0.3))
		for d_rad in [40.0, 80.0]:
			dust_rings.append({"pos": pos, "r": d_rad, "life": 0.7, "max_life": 0.7})
		_burst(pos, 12, PALM_LEAF_LIGHT, 60.0, 200.0, 4.0, 1.1, false, 200.0)
		screen_flash = 0.3
		_big_hit()
		transition_to(State.STUNNED)
		return
	if check_human_pummel():
		_pummel()
		transition_to(State.STUNNED)
		stun_pummeled = true
		return
	var hit := false
	if main.dog.global_position.distance_to(pos) <= POUNCE_R:
		hit = true
		main.dog.knocked(pounce_dir, "pounce")
	if main.human.global_position.distance_to(pos) <= POUNCE_R:
		main.human.bumped(pounce_dir)
	if hit:
		transition_to(State.PROWL)
		return
	# she was not there: he skids on, and it costs him
	main.gat_swats_dodged += 1
	main.combo.add("DODGE", 2)
	main.float_text(pos, I18n.t("w_dodged_2"), Color(0.8, 1.0, 0.7))
	damage_boss(MISS_DAMAGE)
	transition_to(State.SKID)


func _finish_awning_bounce() -> void:
	hop_z = 0.0
	pos = bounce_to
	update_leg_positions()
	awnings_bounced += 1
	damage_boss(AWNING_DAMAGE)
	Sfx.play("head_bump", 0.9, -2.0)
	Sfx.play("gat_clang", 0.85, -3.0)
	Sfx.play("thud", 0.9, -4.0)
	main.shake_t = 1.0
	main.combo.add("AWNING", AWNING_PAY)
	main.float_text(pos, I18n.t("w_off_balance") % AWNING_PAY, Color(1.0, 0.85, 0.25))
	main.feed.say(I18n.t("w_landed_off_balance"), EventFeed.Tone.LOUD)
	for d_rad in [42.0, 84.0]:
		dust_rings.append({"pos": pos, "r": d_rad, "life": 0.7, "max_life": 0.7, "col": AWNING_A})
	_burst(pos, 12, AWNING_B, 70.0, 210.0, 4.0, 0.9, false, 180.0)
	screen_flash = 0.3
	_big_hit()
	transition_to(State.STUNNED)
	state_t = AWNING_STUN


func _firework() -> void:
	# over the plaça, in the part of it the camera holds
	var at := PEDESTAL_POS + Vector2(fx.randf_range(-260.0, 260.0), fx.randf_range(-200.0, 60.0))
	var col: Color = FIRE_COLS[fx.randi() % FIRE_COLS.size()]
	var col2: Color = FIRE_COLS[fx.randi() % FIRE_COLS.size()].lightened(0.4)
	Sfx.play("cracker", fx.randf_range(0.85, 1.2), -6.0)
	for i in range(40):
		var ang := TAU * float(i) / 40.0
		var spd := fx.randf_range(240.0, 330.0) if i % 2 == 0 else fx.randf_range(120.0, 180.0)
		bits.append({"p": at, "v": Vector2(cos(ang), sin(ang)) * spd, "z": 0.0, "vz": 0.0,
			"life": 1.2, "max": 1.2, "col": col if i % 2 == 0 else col2, "r": 4.0,
			"spark": true, "drag": 1.8})
	bits.append({"p": at, "v": Vector2.ZERO, "z": 0.0, "vz": 0.0, "life": 0.3, "max": 0.3,
		"col": Color(1.0, 1.0, 0.92, 0.9), "r": 26.0, "spark": false})
	dust_rings.append({"pos": at, "r": 110.0, "life": 0.45, "max_life": 0.45, "col": col})


# Everything that is only for show: the particles, the flashes, the crowd's
# mood, the title card and the camera's lean.
func _tick_show(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 5.0)
	screen_flash = maxf(0.0, screen_flash - delta * 2.5)
	spin_t = maxf(0.0, spin_t - delta)
	for i in range(awning_bounce_t.size()):
		awning_bounce_t[i] = maxf(0.0, awning_bounce_t[i] - delta)
	cheer = maxf(0.0, cheer - delta * (0.25 if state == State.PURR else 0.6))
	gasp = maxf(0.0, gasp - delta * 0.8)
	shout_cd = maxf(0.0, shout_cd - delta)
	for i in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[i]
		b.life -= delta
		if b.life <= 0.0:
			bits.remove_at(i)
			continue
		b.p += b.v * delta
		b.v *= exp(-float(b.get("drag", 1.5)) * delta)
		if b.vz != 0.0 or b.z > 0.0:
			b.vz -= 900.0 * delta
			b.z = maxf(0.0, b.z + b.vz * delta)
			if b.z <= 0.0:
				b.vz = 0.0
	for i in range(ghosts.size() - 1, -1, -1):
		ghosts[i].life -= delta
		if ghosts[i].life <= 0.0:
			ghosts.remove_at(i)
	for i in range(cracks.size() - 1, -1, -1):
		cracks[i].life -= delta
		if cracks[i].life <= 0.0:
			cracks.remove_at(i)
	# steam from his nose while he is furious
	if phase == 2 and hp > 0.0 and state in [State.PROWL, State.POUNCE_WARN, State.ENRAGE]:
		steam_t -= delta
		if steam_t <= 0.0:
			steam_t = 0.7
			var nose := pos + face_dir * 74.0
			for sd: float in [-1.0, 1.0]:
				bits.append({"p": nose + face_dir.orthogonal() * sd * 6.0,
					"v": (face_dir + face_dir.orthogonal() * sd * 0.8) * 110.0, "z": 0.0, "vz": 0.0,
					"life": 0.6, "max": 0.6, "col": Color(0.92, 0.92, 0.95, 0.30), "r": 4.0,
					"spark": false, "grow": true})
	if card_t >= 0.0:
		card_t += delta
		if card_t > CARD_TIME + CARD_FROM:
			card_t = -1.0
	if card != null and is_instance_valid(card):
		card.queue_redraw()
	# the camera leans toward him while he is the thing to watch
	var want := 0.0
	var mid: float = (main.dog.global_position.y + main.human.global_position.y) * 0.5
	match state:
		State.AWAKEN:
			want = (pos.y - mid) * 0.55
		State.ENRAGE, State.WRAPPED:
			want = (pos.y - mid) * 0.35
		State.TOPPLED, State.PURR:
			if act_t < 2.5:
				want = (pos.y - mid) * 0.35
	want = clampf(want, -LEAN_MAX, LEAN_MAX)
	lean = lerpf(lean, want, 1.0 - exp(-LEAN_EASE * delta))


func on_bark_action(bark_pos: Vector2) -> bool:
	var dog_p: Vector2 = main.dog.global_position
	if state == State.TOPPLED:
		if bark_pos.distance_to(snout_pos) < BOOP_REACH or dog_p.distance_to(snout_pos) < BOOP_REACH:
			Sfx.bark(1.25)
			transition_to(State.PURR)
			return true
	elif state == State.YARN and not tail_tugged:
		var tail := tail_pos()
		if bark_pos.distance_to(tail) < TAIL_REACH or dog_p.distance_to(tail) < TAIL_REACH:
			_tail_tug()
			return true
	elif state == State.STUNNED and not stun_booped:
		var nose := pos + face_dir * 48.0
		if bark_pos.distance_to(nose) < BOOP_REACH or dog_p.distance_to(nose) < BOOP_REACH:
			stun_booped = true
			damage_boss(BOOP_DAMAGE)
			main.combo.add("BOOP", 3)
			main.float_text(nose, I18n.t("w_boop_3"), Color(1.0, 0.88, 0.25))
			return true
	return false


# A bark on his tail while he is after the yarn: he yowls, spins round and is
# dazed, and the ball rolls on without him.
func _tail_tug() -> void:
	tail_tugged = true
	Sfx.play("hiss", 0.8, -2.0)
	Sfx.play("gat_clang", 1.3, -6.0)
	main.feed.say(I18n.t("w_tail_tug"), EventFeed.Tone.LOUD)
	main.combo.add("TAIL", 6)
	main.award_points(6, I18n.t("w_tail_tug_6"))
	main.shake_t = maxf(float(main.shake_t), 0.7)
	_burst(tail_pos(), 10, Color(1.0, 0.9, 0.45), 160.0, 320.0, 2.5, 0.3, true)
	yarn_ball = -1
	yarn_cd = YARN_COOLDOWN + STUN_TIME
	hop_z = 0.0
	damage_boss(TAIL_DAMAGE)
	_big_hit()
	transition_to(State.STUNNED)


# The banner while he is about: what to do about him right now. Empty lets the
# walk's ordinary banner through.
func status() -> String:
	var fight := fight_status()
	if fight != "":
		return fight
	if in_fight():
		return I18n.t("boss_gat_block")
	return ""


# The beat of the fight that needs the dog now: it outranks the bladder and
# the reel's banners, which return once the beat is over.
func fight_status() -> String:
	var near: bool = main.dog.global_position.distance_to(pos) < 600.0
	match state:
		State.PROWL, State.SKID:
			return I18n.t("boss_gat_prowl")
		State.SWAT:
			return I18n.t("boss_gat_paw") if near else ""
		State.POUNCE_WARN:
			return I18n.t("boss_gat_crouch") if near else ""
		State.POUNCE:
			return I18n.t("boss_gat_pounce") if near else ""
		State.BOUNCE:
			return I18n.t("boss_gat_bounce") if near else ""
		State.STUNNED:
			return Prompts.fill(I18n.t("boss_gat_dazed")) if near else ""
		State.YARN:
			return Prompts.fill(I18n.t("boss_gat_yarn")) if near else ""
		State.RETREAT:
			return I18n.t("boss_gat_retreat")
		State.ENRAGE:
			return I18n.t("boss_gat_furious") if near else ""
		State.ROAR:
			return I18n.t("boss_wrap_legs") % [legs_tied, LEGS_TO_TIE]
		State.WRAPPED:
			return I18n.t("boss_gat_wrapped")
		State.TOPPLED:
			return Prompts.fill(I18n.t("boss_gat_down"))
	return ""


# --- Walk Module Hooks Called by main.gd ------------------------------------

static func tick(m: Node2D, delta: float) -> void:
	if m.lvl != "raval" or m.boss_gat == null:
		return
	m.boss_gat.tick_state(delta)


static func keep_out(m: Node2D) -> void:
	if m.lvl == "raval" and m.boss_gat != null:
		m.boss_gat.push_clear()


static func on_bark(m: Node2D, pos: Vector2) -> void:
	if m.lvl != "raval" or m.boss_gat == null:
		return
	m.boss_gat.on_bark_action(pos)


static func idle_status(m: Node2D) -> String:
	if m.lvl != "raval" or m.boss_gat == null:
		return ""
	return m.boss_gat.status()


static func urgent_status(m: Node2D) -> String:
	if m.lvl != "raval" or m.boss_gat == null:
		return ""
	# the whole of what he asks of her, over the bladder and the reel
	return m.boss_gat.status()


# his title card runs across the top of the screen, where the banner sits
static func hush_banner(m: Node2D) -> bool:
	if m.lvl != "raval" or m.boss_gat == null:
		return false
	var k: float = m.boss_gat.card_t
	return k >= CARD_FROM and k <= CARD_TIME + CARD_FROM


static func cam_lean(m: Node2D) -> float:
	if m.lvl != "raval" or m.boss_gat == null:
		return 0.0
	return m.boss_gat.lean


# --- The title card and the flash, over the world ----------------------------

func _ensure_card() -> void:
	if card != null or main.hud == null:
		return
	card = Control.new()
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.add_child(card)
	# under the pause dim and the menus
	if main.dim != null:
		main.hud.move_child(card, main.dim.get_index())
	card.draw.connect(_draw_card)


func _draw_card() -> void:
	var vs: Vector2 = card.size
	var _ml := Engine.get_main_loop()
	var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
	var flashes_on := true if _gm == null else bool(_gm.flashes)
	if screen_flash > 0.0 and flashes_on:
		card.draw_rect(Rect2(Vector2.ZERO, vs), Color(1.0, 0.97, 0.88, screen_flash * 0.55))
	if card_t < CARD_FROM:
		return
	var k := card_t - CARD_FROM
	# slides in from the left, holds, slides out to the right
	var slide := 0.0
	if k < 0.35:
		slide = -(1.0 - ease(k / 0.35, 0.4)) * vs.x
	elif k > CARD_TIME - 0.35:
		slide = ease((k - CARD_TIME + 0.35) / 0.35, 2.5) * vs.x
	# across the top, where the banner sits: the pair stands low on screen and
	# El Gat mid-screen, and a sideways phone gets a slimmer band
	var u := clampf(vs.y / 720.0, 0.5, 1.0)
	var cy := 64.0 * u
	var band := Rect2(Vector2(slide, cy - 58.0 * u), Vector2(vs.x, 116.0 * u))
	card.draw_rect(band, Color(0.06, 0.05, 0.05, 0.82))
	card.draw_rect(Rect2(band.position, Vector2(vs.x, 5.0 * u)), BRONZE_LIT)
	card.draw_rect(Rect2(band.position + Vector2(0.0, band.size.y - 5.0 * u), Vector2(vs.x, 5.0 * u)), BRONZE_LIT)
	Kit.heading(card, Vector2(slide, cy - 34.0 * u), "RAMBLA DEL RAVAL", int(18.0 * u), Color(0.86, 0.72, 0.52),
		HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# El Gat is a cartoon cat of our own: never named for an artist or a real
	# sculpture, on the card or anywhere else a player reads
	Kit.heading(card, Vector2(slide, cy + 18.0 * u), "EL GAT", int(52.0 * u), EYE_AMBER,
		HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	var gloss := I18n.t("w_the_ravals_bronze_cat_and_he")
	var gs := int(20.0 * u)
	var gw: float = Kit.text_w(Kit.body(), gloss, gs)
	card.draw_string(Kit.body(), Vector2(slide + (vs.x - gw) * 0.5, cy + 46.0 * u), gloss,
		HORIZONTAL_ALIGNMENT_LEFT, -1, gs, Color(0.92, 0.88, 0.80))


static func surface(m: Node2D, p: Vector2) -> int:
	if p.y > m.GATE_Y:
		return Surfaces.S.PAVEMENT
	return -1


# The two one-way streets the rambla runs between, their parked scooters and
# containers, and the Raval's houses across them
static func _draw_streets(b: ShapeBatch, vt: float, vb: float) -> void:
	var lo := maxf(vt - 80.0, -5200.0)
	var hi := minf(vb + 80.0, 400.0)
	if hi <= lo:
		return
	for side: float in [-1.0, 1.0]:
		var e := CORRIDOR_L - 30.0 if side < 0.0 else CORRIDOR_R + 30.0
		var x := func(a: float, z: float) -> Rect2: return Rect2(minf(e + side * a, e + side * z), lo, absf(z - a), hi - lo)
		b.rect(x.call(0.0, 7.0), Color(0.72, 0.70, 0.66))
		b.rect(x.call(7.0, 112.0), Color(0.25, 0.25, 0.28))
		b.rect(x.call(7.0, 16.0), Color(0.05, 0.04, 0.08, 0.22))
		b.rect(x.call(76.0, 77.5), Color(0.86, 0.84, 0.78, 0.55))
		b.rect(x.call(112.0, 118.0), Color(0.72, 0.70, 0.66))
		b.rect(x.call(118.0, 160.0), PANOT_TILE)
		b.rect(x.call(150.0, 160.0), Color(0.05, 0.04, 0.08, 0.20))
		var y := floorf(lo / 22.0) * 22.0
		while y < hi:
			b.line(Vector2(e + side * 118.0, y), Vector2(e + side * 160.0, y), PANOT_LINE, 1.0)
			y += 22.0
		y = floorf(lo / 40.0) * 40.0
		while y < hi:
			var k := int(absf(y) / 40.0) * 2 + (1 if side > 0.0 else 0)
			var h := fposmod(sin(float(k) * 12.99) * 43758.5, 1.0)
			var p := Vector2(e + side * 94.0, y + 20.0)
			if k % 23 < 5:
				# the containers, one colour for each
				if k % 23 < 4:
					var cc: Color = [Color(0.22, 0.46, 0.72), Color(0.90, 0.74, 0.20), Color(0.28, 0.52, 0.32), Color(0.46, 0.34, 0.24)][k % 4]
					b.rect(Rect2(p - Vector2(13, 17) + Shade.light * 6.0, Vector2(26, 34)), SHADOW)
					b.rect(Rect2(p - Vector2(13, 17), Vector2(26, 34)), cc.darkened(0.25))
					b.rect(Rect2(p - Vector2(11, 15), Vector2(22, 24)), cc)
			elif h < 0.62:
				# a scooter, nose to the kerb
				var sc: Color = [Color(0.72, 0.20, 0.20), Color(0.86, 0.86, 0.84), Color(0.16, 0.17, 0.20), Color(0.30, 0.50, 0.62)][int(h * 40.0) % 4]
				b.capsule(p - Vector2(14, 0) + Shade.light * 4.0, p + Vector2(14, 0) + Shade.light * 4.0, 5.0, SHADOW)
				b.capsule(p - Vector2(15, 0), p + Vector2(15, 0), 3.0, Color(0.10, 0.10, 0.12))
				b.capsule(p - Vector2(8, 0), p + Vector2(7, 0), 5.0, sc)
				b.rect(Rect2(p - Vector2(5, 4), Vector2(10, 8)), Color(0.12, 0.12, 0.14))
				b.line(p + Vector2(-side * 10.0, -7), p + Vector2(-side * 10.0, 7), Color(0.20, 0.20, 0.22), 2.4)
			y += 40.0
		# the houses: a strip of front, then their roofs
		var f := e + side * 160.0
		y = floorf(lo / 220.0) * 220.0
		while y < hi:
			var k := int(absf(y) / 220.0) * 2 + (1 if side > 0.0 else 0)
			var wall: Color = [Color(0.72, 0.54, 0.40), Color(0.76, 0.66, 0.50), Color(0.62, 0.48, 0.44), Color(0.70, 0.60, 0.56)][k % 4]
			b.rect(Rect2(minf(f, f + side * 22.0), y, 22.0, 220.0), wall.darkened(0.30))
			b.rect(Rect2(minf(f + side * 16.0, f + side * 22.0), y, 6.0, 220.0), wall.lightened(0.10))
			for w in range(5):
				b.rect(Rect2(minf(f + side * 5.0, f + side * 13.0), y + 16.0 + 42.0 * float(w), 8.0, 16.0),
					Color(1.0, 0.80, 0.48) if (k * 3 + w) % 4 != 0 and Game.lamp_glow() > 0.05 else Color(0.24, 0.26, 0.32))
			CityRoofs.kept_module(b, f + side * 22.0, side, 420.0, y, y + 220.0, 700 + k)
			y += 220.0


static func draw_edge_layer(m: Node2D, b: ShapeBatch, vt: float = 0.0, vb: float = 0.0) -> void:
	if m.lvl != "raval":
		return

	_draw_streets(b, vt, vb)
	# 1. Main promenade granite flagstones, laid in courses, no two quite alike
	b.rect(Rect2(CORRIDOR_L, -5200.0, CORRIDOR_R - CORRIDOR_L, 5600.0), STONE_PLAZA)
	var sy := floorf(maxf(vt - 60.0, -5200.0) / 48.0) * 48.0
	while sy < minf(vb + 60.0, 400.0):
		var row := int(absf(sy) / 48.0)
		var sx := CORRIDOR_L + (32.0 if row % 2 == 0 else 0.0)
		while sx < CORRIDOR_R - 1.0:
			var w := minf(64.0, CORRIDOR_R - sx)
			var h := fposmod(sin(float(row * 71) + sx * 0.37) * 43758.5, 1.0)
			b.rect(Rect2(sx + 0.8, sy + 0.8, w - 1.6, 46.4), STONE_PLAZA.darkened(0.07 * h) if h > 0.35 else STONE_PLAZA.lightened(0.07 * (1.0 - h)))
			sx += 64.0
		sy += 48.0

	# 2. Flanking terracotta borders and panots pavement bands
	b.rect(Rect2(CORRIDOR_L - 30.0, -5200.0, 30.0, 5600.0), BAND_TERRACOTTA)
	b.rect(Rect2(CORRIDOR_R, -5200.0, 30.0, 5600.0), BAND_TERRACOTTA)

	# 3. Decorative panot strips
	for y: float in [-600.0, -1400.0, -2200.0, -3000.0, -3800.0]:
		b.rect(Rect2(CORRIDOR_L, y, CORRIDOR_R - CORRIDOR_L, 12.0), BAND_CREAM)
		b.rect(Rect2(CORRIDOR_L, y + 3.0, CORRIDOR_R - CORRIDOR_L, 6.0), STONE_DARK)

	# 4. Central circular plaza
	b.circle(PEDESTAL_POS + Shade.light * 8.0, PLAZA_R + 8.0, SHADOW)
	b.circle(PEDESTAL_POS, PLAZA_R, STONE_PLAZA)
	b.circle(PEDESTAL_POS, PLAZA_R - 12.0, BAND_TERRACOTTA)
	b.circle(PEDESTAL_POS, PLAZA_R - 24.0, STONE_PLAZA)
	for i in range(16):
		var a := float(i) * (TAU / 16.0)
		var dir := Vector2(cos(a), sin(a))
		b.line(PEDESTAL_POS + dir * 65.0, PEDESTAL_POS + dir * (PLAZA_R - 30.0), BAND_CREAM, 4.0)

	# 5. Both plinths, with sunlit bevels and bronze plaques
	for pc: Vector2 in [START_PLINTH, PEDESTAL_POS]:
		var outer := Rect2(pc - PLINTH_HALF - Vector2(15, 5), PLINTH_HALF * 2.0 + Vector2(30, 10))
		var top_r := Rect2(pc - PLINTH_HALF - Vector2(9, 0), PLINTH_HALF * 2.0 + Vector2(18, 0))
		b.rect(Rect2(outer.position + Shade.light * 6.0, outer.size), SHADOW)
		b.rect(outer, STONE_DARK)
		b.rect(Rect2(outer.position, Vector2(outer.size.x, 3.0)), Color(0.60, 0.58, 0.54))
		b.rect(top_r, Color(0.72, 0.70, 0.66))
		b.rect(Rect2(top_r.position, Vector2(top_r.size.x, 3.0)), Color(0.82, 0.80, 0.76))
		b.rect(Rect2(top_r.position, Vector2(3.0, top_r.size.y)), Color(0.78, 0.76, 0.72))
		var pq := Rect2(pc.x - 22.0, outer.end.y - 11.0, 44.0, 9.0)
		b.rect(pq, BRONZE_DARK)
		b.rect(pq.grow(-1.5), BRONZE_LIT)
		b.line(Vector2(pq.position.x + 6.0, pq.get_center().y), Vector2(pq.end.x - 6.0, pq.get_center().y), BRONZE_DARK, 1.2)

	# 6. Palm trunks and tree grates
	var culled := vb > vt
	for p: Vector2 in PALMS:
		if culled and (p.y < vt - 120.0 or p.y > vb + 120.0):
			continue
		for i in range(9):
			var a := float(i) * (TAU / 9.0) + _palm_spin(p)
			_frond(b, p + Shade.light * 22.0, a, 60.0 + sin(float(i) * 2.3) * 8.0, 13.0, SHADOW)
		b.circle(p + Shade.light * 5.0, 18.0, SHADOW)
		b.rect(Rect2(p.x - 16.0, p.y - 16.0, 32.0, 32.0), STONE_DARK)
		b.circle(p, 14.0, PALM_TRUNK)
		b.circle(p, 8.0, PALM_BARK)

	# 7. Dining terraces
	for tr: Rect2 in TERRACES:
		if culled and (tr.end.y < vt - 40.0 or tr.position.y > vb + 40.0):
			continue
		b.rect(Rect2(tr.position + Shade.light * 4.0, tr.size), SHADOW)
		b.rect(tr, Color(0.18, 0.16, 0.18, 0.35))
		for r in range(int(tr.size.y / 48.0)):
			for c in range(2):
				var tp := tr.position + Vector2(16.0 + float(c) * 44.0, 24.0 + float(r) * 48.0)
				b.circle(tp + Shade.light * 3.0, 12.0, SHADOW)
				b.circle(tp, 11.0, Color(0.92, 0.90, 0.86))
				b.circle(tp, 3.5, Color(0.25, 0.22, 0.20))

	# 8. Drinking fountain
	b.circle(FOUNTAIN + Shade.light * 4.0, 14.0, SHADOW)
	b.circle(FOUNTAIN, 12.0, Color(0.18, 0.26, 0.20))
	b.circle(FOUNTAIN, 6.0, Color(0.85, 0.72, 0.25))

	# 9. Overturned kiosk at the plaza edge
	b.rect(Rect2(KIOSK.position + Shade.light * 4.0, KIOSK.size), SHADOW)
	b.rect(KIOSK, Color(0.35, 0.24, 0.18))
	b.rect(KIOSK.grow(-4.0), Color(0.85, 0.40, 0.30))


# The Rambla's palms: a crown fades over whoever is under it
# (world/canopylayer.gd)
static func covers(m: Node2D) -> Array:
	return PALMS.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, PALM_R)) if m.lvl == "raval" else []


static func draw_cover(_m: Node2D, b: ShapeBatch, which: int) -> void:
	var p: Vector2 = PALMS[which]
	var spin := _palm_spin(p)
	for i in range(9):
		var a := float(i) * (TAU / 9.0) + spin
		_frond(b, p, a, 60.0 + sin(float(i) * 2.3) * 8.0, 13.0, PALM_LEAF)
	for i in range(7):
		var a := float(i) * (TAU / 7.0) + spin + 0.35
		_frond(b, p, a, 40.0 + cos(float(i) * 1.7) * 6.0, 10.0, PALM_LEAF_LIGHT)
	for i in range(9):
		var a := float(i) * (TAU / 9.0) + spin
		var dir := Vector2(cos(a), sin(a))
		b.line(p + dir * 8.0, p + dir * (52.0 + sin(float(i) * 2.3) * 8.0), PALM_LEAF.darkened(0.25), 1.5)
	b.circle(p, 9.0, PALM_BARK)
	b.circle(p + Vector2(-2.0, -2.0), 5.0, PALM_TRUNK)


# The overhead layer draws once and is never redrawn, so this covers the whole
# walk and stays still.
static func draw_overhead(m: Node2D, ci: CanvasItem) -> void:
	if m.lvl != "raval":
		return
	var b := ShapeBatch.new(ci)
	# a lamp on a wire between every pair of palms
	for y: float in _strung():
		var sag := PackedVector2Array()
		for i in range(13):
			var u := float(i) / 12.0
			sag.append(Vector2(lerpf(400.0, 880.0, u), y + 16.0 * sin(u * PI)))
		for i in range(12):
			b.line(sag[i], sag[i + 1], Color(0.12, 0.12, 0.15), 1.6)
		for i in [3, 6, 9]:
			var lp: Vector2 = sag[i]
			b.circle(lp, 8.5 if i == 6 else 5.0, Color(0.14, 0.14, 0.17))
			b.circle(lp, 6.5 if i == 6 else 3.6, Color(1.0, 0.92, 0.72))
	b.flush()


static func _palm_spin(p: Vector2) -> float:
	return p.y * 0.0007 + p.x * 0.003


# One frond seen from above: narrow at the crown, widest past the middle,
# a point at the tip, curling a little to one side.
static func _frond(b: ShapeBatch, root: Vector2, a: float, length: float, width: float, color: Color) -> void:
	var dir := Vector2(cos(a), sin(a))
	var side := Vector2(-dir.y, dir.x)
	var curl := side * length * 0.08
	b.polygon(PackedVector2Array([
		root + side * 2.0,
		root + dir * length * 0.55 + side * width * 0.5 + curl * 0.5,
		root + dir * length + curl,
		root + dir * length * 0.55 - side * width * 0.5 + curl * 0.5,
		root - side * 2.0,
	]), color)


static func draw_live(m: Node2D, c: Object, vt: float, vb: float) -> void:
	if m.lvl != "raval" or m.boss_gat == null:
		return
	var gat: BossGat = m.boss_gat
	var t: float = AnimClock.msec() / 1000.0
	gat.draw_ground_marks(c, vt, vb)
	gat.draw_awning_shades(c, vt, vb)
	gat.draw_market(c, vt, vb, t)
	gat.draw_crowd(c, vt, vb, t)
	gat.draw_awnings(c, vt, vb, t)


# El Gat himself, on the bosses' own layer (world/boss_layer.gd)
static func draw_boss(m: Node2D, b: ShapeBatch, vt: float, vb: float) -> void:
	var gat: BossGat = m.boss_gat
	if gat == null:
		return
	if gat.pos.y > vt - 240.0 and gat.pos.y < vb + 240.0:
		gat.draw_gat(b, AnimClock.msec() / 1000.0)
	gat.draw_bits(b, vt, vb)


# The cracked plinth he left and the paving his paws cracked.
func draw_ground_marks(c: Object, vt: float, vb: float) -> void:
	var sb := ShapeBatch.new()
	var crack_col := Color(0.22, 0.20, 0.18, 0.75)
	if plinth_cracked and START_PLINTH.y > vt - 100.0 and START_PLINTH.y < vb + 100.0:
		var p := START_PLINTH
		sb.line(p + Vector2(-40, -30), p + Vector2(-8, -4), crack_col, 2.5)
		sb.line(p + Vector2(-8, -4), p + Vector2(14, -22), crack_col, 2.0)
		sb.line(p + Vector2(-8, -4), p + Vector2(4, 26), crack_col, 2.0)
		sb.line(p + Vector2(4, 26), p + Vector2(34, 18), crack_col, 1.5)
		sb.line(p + Vector2(14, -22), p + Vector2(42, -34), crack_col, 1.5)
		sb.rect(Rect2(p + Vector2(30, -40), Vector2(22, 14)), Color(0.48, 0.46, 0.43))
	for cr: Dictionary in cracks:
		var cp: Vector2 = cr.p
		if cp.y < vt - 60.0 or cp.y > vb + 60.0:
			continue
		var a: float = cr.a
		var col := Color(crack_col.r, crack_col.g, crack_col.b, crack_col.a * minf(float(cr.life) / 1.5, 1.0))
		for i in range(5):
			var d := Vector2.from_angle(a + float(i) * (TAU / 5.0) + sin(float(i) * 3.1) * 0.4)
			var mid := cp + d * (12.0 + float(i % 2) * 8.0)
			sb.line(cp, mid, col, 2.5)
			sb.line(mid, mid + d.rotated(0.6 - float(i % 3) * 0.5) * 14.0, col, 1.5)
		sb.circle(cp, 7.0, Color(col.r, col.g, col.b, col.a * 0.6))
	sb.flush(c)


# The shade, bistro tables, and menu board beneath each striped café awning.
func draw_awning_shades(c: Object, vt: float, vb: float) -> void:
	var sb := ShapeBatch.new()
	for i in range(AWNINGS.size()):
		var aw: Rect2 = AWNINGS[i]
		if aw.end.y < vt - 120.0 or aw.position.y > vb + 120.0:
			continue
		var west := aw.position.x < 640.0
		var wall_x := aw.position.x if west else aw.end.x
		var dir := 1.0 if west else -1.0
		var shade := Rect2(aw.position + Shade.light * 18.0, aw.size)
		sb.rect(shade, Color(0.06, 0.05, 0.08, 0.26))
		# two small marble-top bistro tables and chairs tucked near the wall under the awning
		for ty_off: float in [36.0, 92.0]:
			var tp := Vector2(wall_x + dir * 28.0, aw.position.y + ty_off)
			sb.circle(tp + Shade.light * 3.0, 11.0, SHADOW)
			for ch_dy: float in [-13.0, 13.0]:
				sb.circle(tp + Vector2(0.0, ch_dy), 5.5, Color(0.28, 0.24, 0.22))
			sb.circle(tp, 10.0, Color(0.88, 0.85, 0.78))
			sb.circle(tp, 3.0, Color(0.26, 0.22, 0.20))
		# café chalkboard easel leaned against the shopfront beneath the awning
		var bx := wall_x + dir * 10.0
		var by := aw.position.y + 14.0
		sb.rect(Rect2(bx - 6.0, by - 9.0, 12.0, 18.0), Color(0.28, 0.20, 0.14))
		sb.rect(Rect2(bx - 4.0, by - 7.0, 8.0, 14.0), Color(0.14, 0.17, 0.16))
	sb.flush(c)


# Striped café awnings jutting from the shopfronts: rigid wrought-iron brackets,
# taut translucent canvas with side gussets and scalloped fringe, evening bulbs,
# and a springy bounce when El Gat lands on one.
func draw_awnings(c: Object, vt: float, vb: float, t: float) -> void:
	var sb := ShapeBatch.new()
	var lit: float = Game.lamp_glow()
	var warn_idx := _awning_at(pounce_to) if state == State.POUNCE_WARN else -1
	var iron := Color(0.18, 0.16, 0.17)
	for i in range(AWNINGS.size()):
		var aw: Rect2 = AWNINGS[i]
		if aw.end.y < vt - 120.0 or aw.position.y > vb + 120.0:
			continue
		var west := aw.position.x < 640.0
		var col_a := AWNING_A if i % 2 == 0 else AWNING_GREEN_A
		var col_b := AWNING_B if i % 2 == 0 else AWNING_GREEN_B
		col_a.a = 0.88
		col_b.a = 0.86
		var b_rem := awning_bounce_t[i] if i < awning_bounce_t.size() else 0.0
		var spring := 0.0
		if b_rem > 0.0:
			var k := 1.0 - clampf(b_rem / AWNING_BOUNCE_FX, 0.0, 1.0)
			spring = sin(k * TAU * 2.5) * (1.0 - k) * 10.0
		var r := aw
		if west:
			r.size.x = maxf(68.0, aw.size.x + spring)
		else:
			r.position.x = aw.position.x - spring
			r.size.x = maxf(68.0, aw.size.x + spring)
		var wall_x := r.position.x if west else r.end.x
		var outer_x := r.end.x if west else r.position.x
		# wrought-iron support arms along top and bottom seams
		for y_arm: float in [r.position.y + 4.0, r.end.y - 4.0]:
			sb.line(Vector2(wall_x, y_arm), Vector2(outer_x, y_arm), iron, 3.0)
		var stripes := 8
		var sh := r.size.y / float(stripes)
		for k in range(stripes):
			var y0 := r.position.y + float(k) * sh
			var sc := col_a if k % 2 == 0 else col_b
			sb.rect(Rect2(r.position.x, y0, r.size.x, sh + 0.5), sc)
			# crisp scalloped valance along the rambla-facing edge
			sb.circle(Vector2(outer_x, y0 + sh * 0.5), sh * 0.48, sc.darkened(0.10))
		# folded fabric side flaps so the canopy reads overhanging, not flat
		var gusset_col := col_a.darkened(0.30)
		sb.line(Vector2(wall_x, r.position.y), Vector2(outer_x, r.position.y), gusset_col, 2.5)
		sb.line(Vector2(wall_x, r.end.y), Vector2(outer_x, r.end.y), gusset_col, 2.5)
		# roller box at the wall and top highlight across the slope
		var roll_x := wall_x - (2.0 if west else 6.0)
		sb.rect(Rect2(roll_x, r.position.y - 2.0, 8.0, r.size.y + 4.0), iron)
		var sheen_x := wall_x + (8.0 if west else -24.0)
		sb.rect(Rect2(sheen_x, r.position.y + 4.0, 16.0, r.size.y - 8.0), Color(1.0, 0.98, 0.90, 0.14))
		sb.line(Vector2(outer_x, r.position.y), Vector2(outer_x, r.end.y), col_a.darkened(0.32), 2.2)
		if lit > 0.0:
			for k in range(5):
				var lb := Vector2(outer_x + (-5.0 if west else 5.0), r.position.y + 12.0 + float(k) * (r.size.y - 24.0) / 4.0)
				sb.glow(lb, 14.0, Color(1.0, 0.86, 0.55, 0.28 * lit), 0.2)
				sb.circle(lb, 2.4, Color(1.0, 0.95, 0.78).lerp(Color(0.5, 0.45, 0.35), 1.0 - lit))
		if warn_idx == i:
			var glow_a := 0.22 + 0.14 * sin(t * 14.0)
			sb.rect(r.grow(3.0), Color(1.0, 0.88, 0.28, glow_a))
			var wr := aw.grow(2.0)
			var w_col := Color(1.0, 0.88, 0.28, 0.65 + 0.30 * sin(t * 14.0))
			sb.line(wr.position, Vector2(wr.end.x, wr.position.y), w_col, 3.0)
			sb.line(Vector2(wr.end.x, wr.position.y), wr.end, w_col, 3.0)
			sb.line(wr.end, Vector2(wr.position.x, wr.end.y), w_col, 3.0)
			sb.line(Vector2(wr.position.x, wr.end.y), wr.position, w_col, 3.0)
	sb.flush(c)


# The yarn stalls from above: a trestle table of skeins under the edge of a
# striped awning, a string of bulbs along it after dark, the wicker basket in
# front; the basket rocking with a ball peeking over its rim, or on its side
# with the wool trailing from it to each loose ball.
func draw_market(c: Object, vt: float, vb: float, t: float) -> void:
	var sb := ShapeBatch.new()
	var lit: float = Game.lamp_glow()
	for i in range(YARN_BASKETS.size()):
		var bp: Vector2 = YARN_BASKETS[i]
		if bp.y < vt - 120.0 or bp.y > vb + 120.0:
			continue
		var side := signf(bp.x - 640.0)
		var tr := _stall_rect(bp)
		# the table and its skeins
		sb.rect(Rect2(tr.position + Shade.light * 6.0, tr.size), SHADOW)
		sb.rect(tr.grow(2.0), TABLE_WOOD.darkened(0.35))
		sb.rect(tr, TABLE_WOOD)
		for r in range(5):
			for col in range(2):
				var sk := tr.position + Vector2(11.0 + float(col) * 20.0, 12.0 + float(r) * 17.0)
				var yc: Color = YARN_COLS[(r * 2 + col + i) % YARN_COLS.size()]
				sb.circle(sk + Vector2(0.0, 1.5), 7.0, yc.darkened(0.35))
				sb.circle(sk, 6.5, yc)
				sb.line(sk + Vector2(-4.0, -2.0), sk + Vector2(4.0, 2.0), yc.lightened(0.25), 1.2)
		# the awning's front edge along the back of the table, scalloped stripes
		var ax := tr.end.x - 8.0 if side > 0.0 else tr.position.x - 4.0
		var stripe := tr.size.y / 6.0
		for k in range(6):
			var y0 := tr.position.y + float(k) * stripe
			sb.rect(Rect2(ax, y0, 12.0, stripe), AWNING_A if k % 2 == 0 else AWNING_B)
			sb.circle(Vector2(ax + (12.0 if side < 0.0 else 0.0), y0 + stripe * 0.5), stripe * 0.5,
				AWNING_A if k % 2 == 0 else AWNING_B)
		if lit > 0.0:
			# the string of bulbs along the awning
			for k in range(5):
				var lb := Vector2(ax + 6.0, tr.position.y + 8.0 + float(k) * (tr.size.y - 16.0) / 4.0)
				sb.glow(lb, 16.0, Color(1.0, 0.86, 0.55, 0.30 * lit), 0.2)
				sb.circle(lb, 2.6, Color(1.0, 0.95, 0.75).lerp(Color(0.5, 0.45, 0.35), 1.0 - lit))
		# the basket
		if not basket_tipped[i]:
			var rock := 0.0
			var peek := 0.0
			if basket_t[i] >= 0.0:
				var k := clampf(basket_t[i] / YARN_WARN, 0.0, 1.0)
				rock = sin(basket_t[i] * (22.0 + 18.0 * k)) * (2.0 + 5.0 * k)
				peek = k
			var c0 := bp + Vector2(rock, 0.0)
			sb.circle(c0 + Shade.light * 4.0, BASKET_R + 1.0, SHADOW)
			sb.circle(c0, BASKET_R, WICKER_DARK)
			sb.circle(c0, BASKET_R - 3.0, WICKER)
			for w in range(8):
				var a := float(w) * TAU / 8.0
				sb.line(c0 + Vector2.from_angle(a) * (BASKET_R - 6.0), c0 + Vector2.from_angle(a) * (BASKET_R - 1.0), WICKER_DARK, 1.4)
			sb.circle(c0, BASKET_R - 6.0, WICKER_DARK.darkened(0.3))
			for k in range(YARN_BALLS):
				var bc := c0 + Vector2.from_angle(float(k) * TAU / float(YARN_BALLS) + 0.4) * 6.0
				_yarn_ball(sb, bc, BALL_R * 0.85, YARN_COLS[(i * YARN_BALLS + k) % YARN_COLS.size()], float(k))
			if peek > 0.0:
				# the one that is coming: up over the rim, toward the rambla
				var pc := c0 + Vector2(-side * (BASKET_R - 4.0) * peek, -4.0 * peek)
				_yarn_ball(sb, pc, BALL_R * (0.85 + 0.25 * peek), YARN_COLS[(i * YARN_BALLS) % YARN_COLS.size()], t * 6.0)
		else:
			# on its side, its mouth to the rambla
			var mouth := Vector2(-side, 0.0)
			var body := bp + mouth * 2.0
			var pts := PackedVector2Array()
			for k in range(14):
				var a := float(k) * TAU / 14.0
				pts.append(body + Vector2(cos(a) * BASKET_R * 1.05, sin(a) * BASKET_R * 0.8))
			sb.polygon(pts, WICKER_DARK)
			for k in range(4):
				var x := body.x - side * (-12.0 + float(k) * 7.0)
				sb.line(Vector2(x, body.y - BASKET_R * 0.7), Vector2(x, body.y + BASKET_R * 0.7), WICKER, 3.0)
			sb.circle(body + mouth * BASKET_R * 0.7, BASKET_R * 0.55, Color(0.16, 0.11, 0.07))
	# the wool on the paving where he gave up on a ball
	for tg: Dictionary in yarn_tangles:
		var p: Vector2 = tg.p
		if p.y < vt - 60.0 or p.y > vb + 60.0:
			continue
		var col: Color = tg.col
		var a: float = tg.a
		for k in range(6):
			var d := Vector2.from_angle(a + float(k) * 1.9)
			sb.line(p + d * 6.0, p + d.rotated(1.2) * 18.0 + d * 8.0, col.darkened(0.15), 2.0)
		sb.circle(p, 4.0, col)
	# the loose balls, each still trailing its wool back to the basket
	for yb: Dictionary in yarn:
		var p: Vector2 = yb.p
		if p.y < vt - 80.0 or p.y > vb + 80.0:
			continue
		var col: Color = yb.col
		var from: Vector2 = yb.from
		var mid := from.lerp(p, 0.5) + (p - from).orthogonal().normalized() * 10.0
		sb.line(from, mid, col.darkened(0.1), 1.6)
		sb.line(mid, p, col.darkened(0.1), 1.6)
		sb.circle(p + Shade.light * 3.0, BALL_R, SHADOW)
		_yarn_ball(sb, p, BALL_R, col, float(yb.spin))
	sb.flush(c)


# One ball of yarn: the ball, its wound strands turning with its roll.
func _yarn_ball(sb: ShapeBatch, p: Vector2, r: float, col: Color, spin: float) -> void:
	sb.circle(p, r, col.darkened(0.3))
	sb.circle(p - Shade.light * 1.0, r - 1.5, col)
	for k in range(3):
		var d := Vector2.from_angle(spin + float(k) * 1.05)
		sb.line(p - d * (r - 2.5), p + d * (r - 2.5) + d.orthogonal() * 2.0, col.lightened(0.3), 1.2)


# The onlookers: they lean away when he swats or pounces, and jump with their
# arms up when she lands one on him.
func draw_crowd(c: Object, vt: float, vb: float, t: float) -> void:
	var sb := ShapeBatch.new()
	for pp: Dictionary in crowd:
		var p: Vector2 = pp.p
		if p.y < vt - 40.0 or p.y > vb + 40.0:
			continue
		var ph: float = pp.ph
		var away := Vector2(signf(p.x - pos.x), 0.0)
		var jump := absf(sin(t * 9.0 + ph)) * 7.0 * cheer
		var at := p + away * gasp * 4.0 + Vector2(0.0, -jump + sin(t * 1.3 + ph) * 0.6)
		var up := cheer > 0.3
		NpcFigure.extra(sb, at, Vector2.DOWN if pp.seated else pos - p, int(ph * 100.0), -1.0, {"top": pp.shirt, "skin": pp.skin, "hair": pp.hair,
			"arms": NpcFigure.Arms.UP if up else (NpcFigure.Arms.READY if gasp > 0.5 else NpcFigure.Arms.SIDE), "size": 0.8 if pp.seated else 0.9})
	sb.flush(c)


func draw_bits(c: Object, vt: float, vb: float) -> void:
	var sb := ShapeBatch.new()
	for cf in confetti:
		sb.rect(Rect2(cf.pos.x - 3.0, cf.pos.y - 3.0, 6.0, 6.0), cf.col)
	for b: Dictionary in bits:
		var p: Vector2 = b.p
		if p.y < vt - 80.0 or p.y > vb + 80.0:
			continue
		var f: float = clampf(float(b.life) / float(b.max), 0.0, 1.0)
		var col: Color = b.col
		col.a *= minf(f * 2.0, 1.0)
		var at := p - Vector2(0.0, float(b.z))
		if b.spark:
			sb.line(at, at - (b.v as Vector2) * 0.035, col, float(b.r))
		elif b.has("heart"):
			var r: float = b.r
			sb.circle(at + Vector2(-r * 0.5, 0.0), r * 0.6, col)
			sb.circle(at + Vector2(r * 0.5, 0.0), r * 0.6, col)
			sb.circle(at + Vector2(0.0, r * 0.5), r * 0.55, col)
		else:
			if b.z > 0.0:
				sb.circle(p + Shade.light * 2.0, float(b.r) * 0.8, SHADOW)
			var r: float = float(b.r) * ((2.2 - f * 1.2) if b.has("grow") else (0.5 + f * 0.5))
			sb.circle(at, r, col)
	sb.flush(c)


func draw_gat(c: Object, t: float) -> void:
	var sb := ShapeBatch.new()
	var cur_pos := pos + Vector2(0, purr_vibe)
	# tied up, he teeters harder and harder until he goes over
	if state == State.WRAPPED:
		var k := clampf(act_t / WOBBLE_TIME, 0.0, 1.0)
		cur_pos.x += sin(act_t * 16.0) * (3.0 + k * 12.0)
	elif state == State.POUNCE_WARN:
		# low on his front paws, his rear up and wiggling: the cat's telegraph
		var k := 1.0 - clampf(state_t / POUNCE_WARN, 0.0, 1.0)
		cur_pos -= pounce_dir * 12.0 * k
		cur_pos += pounce_dir.orthogonal() * sin(t * (18.0 + 22.0 * k)) * (2.0 + 4.0 * k)

	if state == State.POUNCE_WARN:
		# the arc he will fly, in dashes, from him to the landing ring
		var a_col := Color(1.0, 0.45, 0.30, 0.55 + sin(t * 14.0) * 0.15)
		var steps := 12
		for i in range(steps):
			if i % 2 == 1:
				continue
			var u0 := float(i) / float(steps)
			var u1 := float(i + 1) / float(steps)
			var p0 := pos.lerp(pounce_to, u0) - Vector2(0.0, sin(u0 * PI) * POUNCE_HEIGHT * 0.5)
			var p1 := pos.lerp(pounce_to, u1) - Vector2(0.0, sin(u1 * PI) * POUNCE_HEIGHT * 0.5)
			sb.line(p0, p1, a_col, 4.0)

	# afterimages behind a pounce
	for g: Dictionary in ghosts:
		var a: float = float(g.life) / 0.3 * 0.35
		sb.polygon(Clay.ellipse_pts(g.p, Vector2(62.0, 52.0), g.f, 14),
			Color(BRONZE_LIT.r, BRONZE_LIT.g, BRONZE_LIT.b, a))
		sb.circle(g.p + (g.f as Vector2) * 38.0, 34.0, Color(BRONZE_LIT.r, BRONZE_LIT.g, BRONZE_LIT.b, a))

	if state == State.TOPPLED:
		draw_toppled_gat(sb, cur_pos, t)
	else:
		draw_upright_gat(sb, cur_pos, t)

	# the warning and stun rings all stay in the batch via segmented _ring
	for dr in dust_rings:
		var frac: float = 1.0 - (float(dr.life) / maxf(float(dr.max_life), 0.01))
		if dr.get("warn", false):
			# where the paw will land: the ring holds still and fills to it
			var wr: float = dr.r
			sb.circle(dr.pos, wr * frac, Color(1.0, 0.35, 0.2, 0.18 + 0.22 * frac))
			_ring(sb, dr.pos, wr, Color(1.0, 0.4, 0.25, 0.55 + 0.4 * frac), 3.0, 32)
			continue
		var r: float = float(dr.r) * (0.3 + frac * 0.7)
		var base: Color = dr.get("col", DUST_COLOR)
		_ring(sb, dr.pos, r, Color(base.r, base.g, base.b, (1.0 - frac) * 0.6), 4.0, 32)
	if state == State.YARN and not tail_tugged:
		# his tail is the target: a ring round it, like the legs at the end
		_ring(sb, tail_pos(), 22.0 + sin(t * 10.0) * 3.0, Color(1.0, 0.90, 0.20, 0.85), 3.0, 20)
	if state == State.ROAR:
		var ring_col := Color(0.98, 0.85, 0.30, 0.35 + sin(t * 8.0) * 0.15)
		_ring(sb, cur_pos, 92.0, ring_col, 3.0, 40)
	if state == State.ROAR or state == State.WRAPPED:
		for k in range(leg_poles.size()):
			if main.elapsed - leg_touch_t[k] <= LEG_MEMORY or state == State.WRAPPED:
				_ring(sb, leg_poles[k], LEG_RADIUS + 6.0, Color(1.0, 0.90, 0.20, 0.9), 3.0, 20)

	var show_hp := state != State.IDLE and state != State.AWAKEN and hp > 0.0
	var hp_at := cur_pos - Vector2(0.0, hop_z)
	if show_hp:
		_draw_health_bar_rects(sb, hp_at)
	sb.flush(c)
	if show_hp:
		_draw_health_bar_text(c, hp_at)


static func _ring(b: ShapeBatch, c: Vector2, r: float, col: Color, w: float, segs := 28) -> void:
	var prev := c + Vector2(r, 0.0)
	for i in range(1, segs + 1):
		var cur := c + Vector2.from_angle(TAU * float(i) / float(segs)) * r
		b.line(prev, cur, col, w)
		prev = cur


# The plate's top-left, pushed down below the HUD banner when the banner is up
# over him: the banner sits top centre, and he is in the top third of the
# screen for most of the fight. `above` is how far the name rises over `bp`.
func _below_banner(bp: Vector2, above: float) -> Vector2:
	if main == null or main.feed == null:
		return bp
	var r: Rect2 = main.feed.banner_rect()
	if r.size == Vector2.ZERO:
		return bp
	var screen_bottom: Vector2 = main.feed.get_canvas_transform() * Vector2(r.get_center().x, r.end.y + 6.0)
	var world: Vector2 = main.get_global_transform_with_canvas().affine_inverse() * screen_bottom
	bp.y = maxf(bp.y, world.y + above)
	return bp


func _health_bar_pos(at: Vector2) -> Vector2:
	return _below_banner(at + Vector2(-75.0, -104.0), 24.0)


func _draw_health_bar_rects(c: Object, at: Vector2) -> void:
	var bar_w := 150.0
	var bar_h := 10.0
	var bar_pos := _health_bar_pos(at)
	c.draw_rect(Rect2(bar_pos + Shade.light * 3.0, Vector2(bar_w, bar_h)), SHADOW)
	c.draw_rect(Rect2(bar_pos - Vector2(2.0, 2.0), Vector2(bar_w + 4.0, bar_h + 4.0)), BRONZE_DARK)
	c.draw_rect(Rect2(bar_pos - Vector2(1.0, 1.0), Vector2(bar_w + 2.0, bar_h + 2.0)), BRONZE_LIT)
	c.draw_rect(Rect2(bar_pos, Vector2(bar_w, bar_h)), Color(0.10, 0.08, 0.07))
	var hp_frac := clampf(hp / max_hp, 0.0, 1.0)
	if hp_frac > 0.0:
		var _ml := Engine.get_main_loop()
		var _gm: Node = _ml.root.get_node_or_null("Game") if _ml != null and _ml is SceneTree else null
		var flashes_on := true if _gm == null else bool(_gm.flashes)
		var hit_f := flash if flashes_on else 0.0
		var fill_col := Color(0.96, 0.32, 0.22) if phase == 2 else Color(0.96, 0.74, 0.18)
		fill_col = fill_col.lerp(Color.WHITE, hit_f * 0.7)
		var fill := Rect2(bar_pos + Vector2(1, 1), Vector2((bar_w - 2.0) * hp_frac, bar_h - 2.0))
		c.draw_rect(fill, fill_col)
		c.draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2.0)), fill_col.lightened(0.35))
	# the notch where he loses his temper
	c.draw_rect(Rect2(bar_pos + Vector2(bar_w * 0.5 - 1.0, -2.0), Vector2(2.0, bar_h + 4.0)), BRONZE_DARK)


func _draw_health_bar_text(c: Object, at: Vector2) -> void:
	var bar_w := 150.0
	var bar_pos := _health_bar_pos(at)
	var f: Font = Kit.display()
	var label := "EL GAT"
	var tw: float = Kit.text_w(f, label, 14)
	var tp := bar_pos + Vector2((bar_w - tw) * 0.5, -5.0)
	c.draw_string_outline(f, tp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Color(0.05, 0.04, 0.04, 0.85))
	c.draw_string(f, tp, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, EYE_AMBER)


func draw_boss_health_bar(c: Object, at: Vector2) -> void:
	_draw_health_bar_rects(c, at)
	_draw_health_bar_text(c, at)


func draw_upright_gat(c: ShapeBatch, ground: Vector2, t: float) -> void:
	Clay.ground_shadow(c, ground, 84.0 - hop_z * 0.3, 66.0 - hop_z * 0.25, 8.0, 0.30)
	var at := ground - Vector2(0.0, hop_z)
	var angry := phase == 2 and hp > 0.0
	var charging := state == State.POUNCE_WARN or state == State.POUNCE
	# a hit lights his bronze; below half the metal runs hot
	var flashes_on := true
	var loop := Engine.get_main_loop()
	var game: Node = loop.root.get_node_or_null("Game") if loop is SceneTree else null
	if game != null:
		flashes_on = bool(game.flashes)
	var tint := BronzeCat.BASE.lerp(Color(0.62, 0.22, 0.12), 0.22 if angry else 0.0)
	tint = tint.lerp(Color.WHITE, (flash if flashes_on else 0.0) * 0.55)
	# the tumble at the start of a stun turns him a full circle; during an
	# awning bounce he spins head-over-heels back into the rambla
	var face := face_dir
	if state == State.BOUNCE:
		face = face_dir.rotated(TAU * 1.5 * (1.0 - clampf(state_t / BOUNCE_TIME, 0.0, 1.0)))
	elif spin_t > 0.0:
		face = face_dir.rotated(TAU * (spin_t / 0.5))
	var paws: Array[Vector2] = []
	for leg: Vector2 in leg_poles:
		# a fat cat's walk: opposite corners step together, a foot comes up
		# and forward while the others carry him
		var phase_k := sin(gait * 0.07 + (0.0 if paws.size() == 0 or paws.size() == 3 else PI))
		var step := clampf(moved / 90.0, 0.0, 1.0)
		paws.append(leg + (at - pos) + stance * phase_k * 9.0 * step - Vector2(0.0, maxf(0.0, phase_k) * 5.0 * step))
	# a statue's eyes are shut; they open on the wake
	var open := 1.0
	if state == State.IDLE:
		open = 0.0
	elif state == State.AWAKEN:
		open = clampf(act_t / 0.5, 0.0, 1.0)
	elif fmod(t + pos.x * 0.01, 4.5) < 0.18 and state != State.ROAR and not charging and not angry:
		open = 0.0
	var mood := ""
	if state == State.PURR:
		mood = "purr"
	elif state == State.STUNNED:
		mood = "stun"
	elif angry or charging or state == State.SWAT or state == State.ENRAGE or state == State.ROAR:
		mood = "cross"
	var keen := angry or state == State.YARN
	var look := {
		"face": face, "look": look_dir if face == face_dir else face, "paws": paws, "tint": tint, "eyes": open, "mood": mood,
		"hot": charging or angry or state == State.ENRAGE or (state == State.AWAKEN and act_t < 1.4),
		"swell": 1.0 + (0.06 if mood == "cross" else 0.0) + 0.012 * sin(t * 2.2),
		"lash": sin(t * (9.0 if keen else 3.0)) * (14.0 if keen else 5.0),
		"ear": 6.0 if mood == "stun" else (3.0 if mood == "cross" else 0.0),
	}
	# the paw goes up during the warning and lands at the ring
	var paw_t := state_t if state == State.SWAT else (ls_swat_t if state == State.ROAR else 0.0)
	if paw_t > 0.0:
		var lift := clampf(paw_t / SWAT_WARN, 0.0, 1.0)
		var shoulder := at + face.orthogonal() * (34.0 if swat_paw_active == 1 else -34.0)
		look["paw_from"] = shoulder
		look["paw_to"] = swat_pos.lerp(shoulder, lift * 0.6) + Vector2(0, -26.0 * lift)
		look["paw_lift"] = lift
	BronzeCat.top(c, at, look, t)
	if state == State.STUNNED:
		var head_c := at + face * 48.0
		for i in range(4):
			var star_a := t * 4.5 + float(i) * (TAU / 4.0)
			var star_p := head_c + Vector2(cos(star_a) * 38.0, sin(star_a) * 14.0 - 20.0)
			c.circle(star_p, 4.0, STAR_GOLD)
			c.circle(star_p, 2.0, Color.WHITE)


func draw_toppled_gat(c: ShapeBatch, at: Vector2, t: float) -> void:
	Clay.ground_shadow(c, at, 94.0, 60.0, 6.0, 0.32)
	var hc := snout_pos + (at - pos)
	BronzeCat.toppled(c, at, hc, t)
	if main.dog.global_position.distance_to(snout_pos) < BOOP_REACH:
		var pulse := 1.0 + sin(t * 10.0) * 0.15
		_ring(c, hc, 46.0 * pulse, Color(1.0, 0.90, 0.20, 0.9), 4.0, 28)


# The street after dark (world/night_fronts.gd): this walk draws its own
# edges, so it says where its lit doorways and shopfronts are.
# the lamps strung down the middle of the rambla, and the walk's own
static func night_lights(m: Node2D) -> Array[Vector3]:
	var out: Array[Vector3] = m.street_night_lights()
	for y: float in _strung():
		out.append(Vector3(640.0, y, 240.0))
	return out


static func _strung() -> Array[float]:
	var out: Array[float] = []
	# no wire over the start: it would run across the walk's name
	var y := -300.0
	while y > -4300.0:
		out.append(y)
		y -= 400.0
	return out


static func night_fronts(m: Node2D) -> Array[Dictionary]:
	# the bars and shops are the houses' across each street
	var out: Array[Dictionary] = []
	for f: Dictionary in NightFronts.along_edges(m, float(m.START_Y), float(m.GATE_Y), 190.0, 0.0, 1):
		var at: Vector2 = f.at
		f.at = Vector2(130.0 if at.x < 640.0 else 1150.0, at.y)
		out.append(f)
	# the yarn stalls are lit like a shopfront, into the rambla; a key with no
	# lit window up behind, as a stall has no upstairs
	for bp: Vector2 in YARN_BASKETS:
		var side := signf(bp.x - 640.0)
		var k := 0
		while NightFronts._hash(k, 2.0) < NightFronts.ROOF_SHARE:
			k += 1
		var tr := _stall_rect(bp)
		out.append(NightFronts.front(Vector2(tr.end.x if side > 0.0 else tr.position.x, bp.y), -side, "shop", k))
	return out


# after dark the edge lamps stand on posts: the rambla's edge is a kerb
static func edge_lamp(m: Node2D, _at: Vector2, _side: float) -> int:
	return m.LAMP_POST
