extends Node2D

# Path of Leash Resistance.
# You play the dog. Walk the phone-zombie human through it with the
# phone intact.

# The walkable corridor. These used to be fixed constants, which is why
# every walk had identical proportions no matter how differently it was
# dressed. They are now derived from walk_cx/walk_half, so each level sets
# ONE width dial and both the pavement and the gameplay bounds follow: a
# tight medieval alley genuinely pinches, a station concourse genuinely
# opens out. (Set in _apply_corridor, per level.)
var sw_l := 300.0
var sw_r := 980.0
# THE CROSS-SECTION either side of the walk (#65): pavement | strip | the
# building line. Set per walk in LevelBuild.apply_corridor. A strip is "grass",
# "sidewalk" or "none" (buildings straight onto the paving, as in an alley).
# built is false on the green walks and the seafront, which keep their verge
# out to the level edge and have no building line.
var built := false
# the intro is playing over the title (intro/intro_player.gd)
var intro_playing := false
# a chase walk's story film is playing over the frozen walk (intro/film_player.gd)
var film_playing := false
# Montjuic's wind (systems/montjuic.gd): its own RNG, the next gust, the
# telegraph and the gust itself
var wind_rng := RandomNumberGenerator.new()
var wind_rng_seeded := false
var wind_next := 0.0
var wind_warn := 0.0
var wind_gust := 0.0
var wind_dir := Vector2.RIGHT
# the wind is coming in off the sea here (systems/gusts.gd, tick_sea): the
# weather overlay blows spray, not leaves
var wind_off_sea := false
var sea_check_t := 0.0
# Montjuic's telefèric (systems/cable_car.gd): the stations and the dropped
# ticket, whether she has it, and the ride under way
var cable_low := Vector2.ZERO
var cable_top := Vector2.ZERO
var cable_ticket_pos := Vector2.ZERO
var cable_ticket := false
var cable_ticket_taken := false
var cable_told := false          # told once that the ride wants a ticket
var cable_riding := false
var cable_up_done := false
var cable_down_done := false
var cable_from := Vector2.ZERO
var cable_to := Vector2.ZERO
var cable_t := 0.0
var cable_rides := 0
# Artsy Detours (systems/detour.gd): hidden-in-plain-sight side rooms
var detour_door_pos := Vector2.ZERO
var detour_return_pos := Vector2.ZERO
var detour_active := false
var detour_kind := ""
var detour_entered := false
var somni_bone_taken := false
var estel_bone_taken := false
var estel_ladders_climbed := 0
var colom_bone_taken := false
var colom_doves_greeted := 0
var drac_bone_taken := false
var drac_dragon_greeted := 0
var detour_layer: Node2D = null
# where --shot-cam points the camera (INF: follow the pair as usual)
var shot_cam := Vector2(INF, INF)
var shot_zoom_set := false
const Things := preload("res://entities/things.gd")
const DareMarks := preload("res://entities/dare_marks.gd")
const JunkArt := preload("res://entities/junk_art.gd")
const NpcFigure := preload("res://entities/npc_figure.gd")
const Parked := preload("res://entities/parked.gd")
const LampArt := preload("res://world/lamp_art.gd")
const Woods := preload("res://world/woods.gd")
const CityRoofs := preload("res://world/city_roofs.gd")
const CamTricks := preload("res://systems/cam_tricks.gd")
const Ach := preload("res://systems/achievements.gd")
var arena_zoom_mult := 1.0
var _arena_zoom_applied := 1.0
var fight_lean := 0.0
var walk_lean := 0.0
var cam_tilt_t := 0.0
var _cam_tilt_dir := 1.0
var _cam_tilt_base_rot := 0.0
var _cam_tilt_base_ignore := true
var _boss_was_enraged := false
var _prev_saves_done := 0
var _prev_close_calls := 0
var letterbox_amt := 0.0
var letterbox_top: ColorRect = null
var letterbox_bot: ColorRect = null
var strip_l := 0.0
var strip_r := 0.0
var strip_kind_l := "none"
var strip_kind_r := "none"
# The corridor's shape down the level: a short list of {y, cx, half} control
# nodes (edge_path.gd). Empty = the straight corridor sw_l..sw_r. Ask
# walk_edges(y) rather than sw_l/sw_r anywhere the answer depends on WHERE
# you are, or the path and the thing testing against it will disagree the
# moment a level bends.
var edge_nodes: Array = []
# every solid rectangle LevelBuild.add_rect_body made (stall blocks, the
# salamander, dumpsters...), for placing loose things clear of them
var solid_rects: Array[Rect2] = []
# Dia de Partit's river, and El Diluvi's two-way stroll (systems/crowd_river.gd).
# Null on every other walk. The push is px/s along the flow from people held
# on a taut cross-leash. The canopy layer is the umbrellas, above the leash.
var match_crowd: CrowdRiver
# pole -> whether she has room to swing round it (entities/dare_marks.gd)
var swing_room := {}
var match_crowd_layer: Node2D
var match_canopy_layer: Node2D
var match_crowd_push := Vector2.ZERO
# the kick-off clock (systems/match_day.gd). Null on every other walk.
var match_day: MatchDay
# the away column (systems/march.gd). Null on every other walk.
var march: RefCounted = null    # March
var _match_roar := 0.0
var _goal_in := -1.0
var _match_flash := 0.0
var _flare_t := 0.0
var _flare_at := Vector2.ZERO
var terrace_kick := 0.0
var _final_blasts := 0
var _final_gap := 0.0
var _fan_dogs := false
var _out_noise := false
var _out_arrived := false
var _chant_in := 0.0
var kickabout: RefCounted = null    # Kickabout
var lost_scarf: RefCounted = null    # LostScarf
var petanca: Petanca
var sprinkler: Sprinkler
var mercat_cart: MercatCart
var volleyball: Volleyball
var kite_flyer: RefCounted = null    # KiteFlyer
var awning_dump: RefCounted = null    # AwningDump
var jackhammer: RefCounted = null    # Jackhammer
var fisherman: RefCounted = null    # Fisherman
var luggage_trolley: RefCounted = null    # LuggageTrolley
var estacio_crowd: RefCounted = null    # EstacioCrowd
var waiter: RefCounted = null    # Waiter
var cone_dog: RefCounted = null    # ConeDog
var unicyclist: RefCounted = null    # Unicyclist
var trail_runner: RefCounted = null    # TrailRunner
var lost_tourist: RefCounted = null    # LostTourist
var surfer: RefCounted = null    # Surfer
var wild_boar: RefCounted = null    # WildBoar
var gegant: RefCounted = null    # Gegant
var castanyera: RefCounted = null    # Castanyera
var gardener: RefCounted = null    # Gardener
var forklift: RefCounted = null    # Forklift
var scooter: RefCounted = null    # Scooter
var boletaire: RefCounted = null    # Boletaire
var florista: RefCounted = null    # Florista
var ornitoleg: RefCounted = null    # Ornitoleg
var escombriaire: RefCounted = null    # Escombriaire
var botanic: RefCounted = null    # Botanic
var banderer: RefCounted = null    # Banderer
var guitarrista: RefCounted = null    # Guitarrista
var cargo: RefCounted = null    # SuperillaCargo
var skater: RefCounted = null    # ForumSkater
var espanya_bubble: RefCounted = null    # EspanyaBubble
var eixample_tour: RefCounted = null    # EixampleTour
var angels_skate: RefCounted = null    # AngelsSkate
var poble_balcony: RefCounted = null    # PobleBalcony
var churro_cart: RefCounted = null    # ChurroCart
var _tout_said := false
var _fan_pairs := false
var _partit_mark: Node2D
# parallel bike lane along the right side, plus a narrow far shoulder
# with temptations - crossing the lane is a voluntary risk
# the hang-time beat on big moments: game speed, and how long it lasts in
# real time
const SLOWMO_SCALE := 0.3
const SLOWMO_SECS := 0.35
const BLANE_L := 988.0
const BLANE_R := 1072.0
const SHOULDER_R := 1100.0
const START_Y := 260.0
const GATE_Y := -5000.0
# what a live event's bump takes off your human's patience, which runs 0..1:
# a fraction, so one bump never springs a correction (test_patience_scale.gd)
const LIVE_EVENT_BUMP_PATIENCE := 0.08
const PAIR_SPAWN_DIST := 560.0
const AUTOWALK_SEED := 0x5A17C0DE
const AUTOWALK_MIN_FINISH_TIME := 120.0
# never nearer than this: half the view (360), the dog well ahead of
# its owner (otherpair.gd DOG_LEAD, 70) and the dog itself, or it pops in on screen
const PAIR_MIN_SPAWN_DIST := 460.0
const MAX_ACTIVE_PAIRS := 3
# the walks with riders along the path (_vlane has a case for each)
const VLANE_LEVELS := ["street", "park", "beach", "market"]
const LEASH_LENGTH := 340.0  # a proper 5-meter leash
const LEASH_STRETCH_CAP := 1.15
# how far into the leash's onset band (leash.taut_amount) the rope snaps
# tight on a dug-in dog: your human running off at stumble speed is yanked
# back there and then, not first slowed by the spring until the cap
const SNAP_TIGHT := 0.5
const LEASH_K := 32.0
const DOG_MASS := 1.0
const HUMAN_MASS := 4.0
# how much planting multiplies the dog's mass in the tug: dug in on dry
# ground, on wet ground, and on packed snow, where she skids a long way
const PLANT_GRIP := 14.0
const PLANT_GRIP_WET := 9.0
const PLANT_GRIP_ICE := 5.0
# The whirl's arming (_apply_leash). The rope must be wound, at the owner's
# end, on a real pole within reach, and stay that way for WHIRL_ARM_T before
# the orbit starts - walking past a pole briefly curves the rope and must not
# trigger. WHIRL_SLIP keeps the rope free-slipping for the choreographed
# unwind, and WHIRL_SLIP_BAIL does the same while she staggers out of one.
const WHIRL_ARM_T := 0.25
const WHIRL_ARM_EXCESS := 8.0
# turns the leash must go round the pole from her hand to arm a whirl
const WHIRL_ARM_SWEEP := 0.75
# how hard, and how nearly straight away from her leash, she must pull
const WHIRL_STRAIN_INPUT := 0.6
const WHIRL_STRAIN_DOT := 0.5
const WHIRL_ARM_RANGE := 70.0
# further, when the leash runs straight from her hand to the pole (nothing
# solid between, or the rope would be on it): a wound leash can hold her this
# far off the post, and with no whirl she stood there for good
# (tools/leash_audit.gd, El Port). The orbit pulls her in (WHIRL_TIGHTEN);
# kept inside the orbit's own lose radius, human.WHIRL_LOSE_R.
const WHIRL_ARM_REACH := 120.0
# after an orbit ends (a fling or a bail), this long before another can arm:
# a rope still wound round the pole re-armed at once and she went round again
# straight off the fling, which read as a glitch rather than a second trick
const WHIRL_REARM := 0.9
var whirl_rearm_t := 0.0
# After a fling your human flies free of the leash this long: no raw tension,
# no damping of the flight and none of the geometry cap on their end (the
# dog's end takes all of it, the bungee), while the coil slides off the post.
# Each of those used to pull a flung human straight back to the post the rope
# was still on: the fling died there (tools/leash_audit.gd, as PoLR 2 found).
const FLING_FREE_T := 0.4
const LET_GO_LIFT_S := 0.35
var fling_free_t := 0.0
# how much heavier a tutorial owner waiting at a lesson is in the tug of war
const TUT_BRACE := 8.0
# Round the pole, not into it: with the rope over a pole beside the owner, the
# pull at their end points almost straight at the pole, and a body pulled into
# a pole just pins there. Within POLE_STEP_R of it, the part of the pull aimed
# into the pole becomes a step round it, the way that unwinds the rope.
const POLE_STEP_R := 48.0
const WHIRL_SLIP := 0.7
const WHIRL_SLIP_BAIL := 0.5
# a planted dog dragged at least this far in a frame is skidding, and leaves
# paw furrows that fade over SKID_LIFE seconds, at most SKID_MAX of them
const SKID_MIN := 0.25
const SKID_LIFE := 8.0
const SKID_MAX := 120
const SwingMath := preload("res://systems/swing.gd")
const Mood := preload("res://systems/mood.gd")
const Surfaces := preload("res://world/surfaces.gd")
const Panot := preload("res://world/panot.gd")
const EventFeed := preload("res://hud/event_feed.gd")
const BikeScript := preload("res://entities/bike.gd")
const EdgePath := preload("res://world/edge_path.gd")
const TangleGeom := preload("res://systems/tangle_geom.gd")
const MoodWiring := preload("res://systems/mood_wiring.gd")
const Gusts := preload("res://systems/gusts.gd")
const BuriedFinds := preload("res://systems/buried_finds.gd")
const GrabFinds := preload("res://systems/grab_finds.gd")
const ContextPrompt := preload("res://hud/context_prompt.gd")
const DogSkills := preload("res://systems/dog_skills.gd")
const SkyLook := preload("res://systems/sky.gd")
const Outdoors := preload("res://systems/outdoors.gd")
const NightFronts := preload("res://world/night_fronts.gd")
const Arrival := preload("res://systems/arrival.gd")
const HomeChase := preload("res://systems/home_chase.gd")
const ChaseWrecks := preload("res://systems/chase_wrecks.gd")
const CurrentFlow := preload("res://systems/current_flow.gd")
const RunEvents := preload("res://systems/run_events.gd")
const Goals := preload("res://systems/goals.gd")
const TonyHawk := preload("res://systems/tony_hawk.gd")
const TofuRoute := preload("res://systems/tofu_route.gd")
const HudBuild := preload("res://hud/hud_build.gd")
const MenuFlow := preload("res://hud/menu_flow.gd")
const Rails := preload("res://systems/rails.gd")
const Hop := preload("res://systems/hop.gd")
const LeashCaught := preload("res://systems/leash_caught.gd")
const Saves := preload("res://systems/saves.gd")
const CableCar := preload("res://systems/cable_car.gd")
const UiScale := preload("res://hud/ui_scale.gd")
const LevelBuild := preload("res://world/level_build.gd")
const WorldSign := preload("res://world/world_sign.gd")
const PopsLayer := preload("res://world/pops_layer.gd")
const Roofs := preload("res://systems/roofs.gd")
# float_text(..., POP_SAY) draws a speech bubble rather than a sound or a score
const POP_SAY := 0
const POLE_RADIUS := 10.0
const TREE_RADIUS := 13.0  # a trunk is stouter than a lamppost
const HYDRANT_RADIUS := 9.0
const FOUNTAIN_RADIUS := 12.0
const PERFORMER_RADIUS := 12.0
const MANHOLE_RADIUS := 24.0
# Walks this early in Game.LEVELS (through Les Obres, walk 12) forgive every
# open hole: each only trips your human. Later walks forgive the first one.
# Les Obres' trench is never forgiven.
const GENTLE_HOLE_WALKS := 12
# The dog and your human are on layers that do not collide, so the leash owns
# every pull between them. _part_bodies keeps her from standing inside them:
# each frame it removes this share of the overlap of their two bodies (14 and
# 15 px), and she, the lighter, takes this share of the push while she is on the
# move. They take the rest and what a wall stops her taking, as a step back and
# aside round her; a dog standing still or dug in is not pushed at all.
const BODY_REACH := 29.0
const BODY_PART_RATE := 0.5
const BODY_PART_DOG := 0.75
const BENCH_BODY_SIZE := Vector2(16.0, 48.0)
const VAN_BODY_SIZE := Vector2(64.0, 132.0)
const STALL_BODY_SIZE := Vector2(96.0, 56.0)
# chairs/tables/parasols share pole-radius bodies and leash POLE_PAD wraps;
# authored centres must clear both (2 * 13 + margin)
const FURNITURE_MIN_SEP := 28.0

const LANE_HALF := 70.0

const COL_GRASS := Color(0.32, 0.42, 0.3)
const COL_GRASS_DARK := Color(0.28, 0.37, 0.26)
const COL_SIDEWALK := Color(0.68, 0.66, 0.61)
const COL_SEAM := Color(0.6, 0.58, 0.53)
# a sidewalk strip between the walk and the buildings (#65)
const STRIP_SIDEWALK := Color(0.63, 0.61, 0.57)
const STRIP_JOINT := Color(0.52, 0.50, 0.47, 0.6)
const STRIP_KERB := Color(0.47, 0.46, 0.44)
const COL_ROAD := Color(0.24, 0.24, 0.27)
const COL_STRIPE := Color(0.75, 0.72, 0.63)

var dog: CharacterBody2D
var human: CharacterBody2D
var leash: Node2D
var cam: Camera2D

var poles: Array[Vector2] = []
var rope_radii := PackedFloat32Array()
# the poles that move (a boss's legs), by index (leash.roaming)
var rope_roaming: Array[int] = []
var rope_soft: Array[Vector2] = []
# Solid outlines the strap must go around: stalls, vans, benches, the train.
var rope_rects: Array[Rect2] = []
var manholes: Array[Vector2] = []
# where in `poles` El Parc's lake shore is, [from, to) (Parc.tick_shore)
var shore_poles := Vector2i.ZERO
var hydrants: Array = []
var kebabs: Array = []
var tufts: Array[Vector2] = []
var trees: Array[Vector2] = []
var benches: Array[Vector2] = []
# who sits on them ({pos, face, key, arms}), drawn right after them, or the
# bench goes over its sitter
var bench_sitters: Array = []
var cellars: Array[Rect2] = []
# An open manhole or cellar hatch is the top tier of danger, but a walk
# forgives your human one: the first they step in trips them (a crack, a
# fall) and it is shut after; the next ends the walk. Holes tripped over, by
# their centre. Les Obres' trench is not forgiven: it has a plank.
var holes_tripped: Array[Vector2] = []
var tables: Array[Vector2] = []
var deco_pole_count := 0
var lane_state: Array = []
var vspawn_t := 2.5

# level identity: "street" or "park" (branch-based for now; extract a
# data-driven level system when the third setting arrives)
var lvl := "street":
	set(v):
		lvl = v
		walk_mod = Walks.of(v)
		walk_surface = walk_mod != null and walk_mod.has_method("surface")
# The walks laid out in their own module (systems/*.gd). Main calls their
# hooks through walk_mod by what the module defines, not by the walk's name:
# build_layer, draw_edge_layer, draw_ground, draw_overhead, draw_freedom,
# draw_live (given the whole view: a module clamps to the gate itself),
# draw_bollard, draw_conveyor, draw_column, draw_clearing, tick, tick_crowd,
# on_bark, surface and grass_blocked; and the scrapyard's draw_verge,
# draw_grove, draw_yard, draw_log_prop, draw_van, draw_top and idle_status;
# El Gat's urgent_status (outranks the walk's own banners), hush_banner
# (clears it under his title card) and cam_lean;
# El Bosc's draw_wood_layer, draw_scenery, draw_path_edges, draw_snack and draw_trough_prop;
# L'Estacio's draw_freedom_beyond and draw_freedom_ground; and El Barri's
# draw_gate_fence, draw_fountain and draw_performer; and Passeig Maritim's
# draw_cross_section, takes_prints and draw_bin, and its kite flyer's tick,
# on_bark and draw_live. El Diluvi's arcade pillars
# are draw_column, its panots draw_over_walkway, and El Porxo is
# draw_freedom_beyond and draw_freedom_ground.
# El Mercat's hall is draw_live, its arches covers, its cast-iron
# columns draw_column, and its greengrocer's van draw_van. La Castanyada's
# street is draw_live, its lights draw_overhead and its festival yard on the
# plaça draw_yard. El Gòtic's module is the El Somni detour, which forwards
# draw_live, draw_overhead, draw_freedom, draw_column and draw_fountain to
# world/gotic.gd. La Neteja and El Parc are draw_live (El Parc's lawns also
# grass_blocked); El Besòs's river is draw_over_walkway and its waymarkers
# draw_bollard. Les Obres (world/obres.gd) is draw_top, draw_van,
# draw_performer and draw_log_prop. La Carretera de les Aigües draws its track
# as draw_cross_section and the slope and city as draw_edge_layer, says its
# margin pines are forest trees with tree_kind, and sends its mountain bikes
# down the middle of the track with rider_lane. El Laberint d'Horta draws its
# gravel, hedges and Eros as draw_cross_section, the gardens round the maze
# as draw_edge_layer, and the gardener's barrow as draw_live. Carrer de Blai
# lays its own terrace tables with draw_table.
# The tutorial is laid out on El Barri (lvl "barri"), so El Barri's hooks run
# in it too. tests/test_walk_hooks.gd holds each walk's declared hooks: a new
# hook in a module, or a helper named like one, fails there until declared.
const WALK_MODULES := Walks.CODE
var walk_mod: GDScript = null
var walk_surface := false
var lane_ys: Array[float] = []
var pond := Rect2()
# Every body of water she can get into. `pond` is still the park's, because
# the prize and the NPC pairs' avoidance both reason about that one
# specifically, but the swimming, the wading owner and the skid at the edge
# all work off this list - which is how the beach gets a swimmable sea in two
# places at once, and how any later walk gets water for free.
var water: Array[Rect2] = []
var freedom_kind := "yard"
var dune_spots: Array[Vector2] = []
# THE FUR-GONETA: a mobile dog-grooming van, upholstered in shaggy fur, with
# ears on the front corners and a wet nose on the bonnet. An homage rather than
# a copy - our own name, our own livery - and to a dog it is the single most
# interesting object in the city, which is why it is worth a fortune to sniff.
var furgoneta := Vector2(INF, INF)
var furgoneta_sniffed := false
var furgoneta_flash_t := 0.0
var furgoneta_wiper_t := 0.0
var furgoneta_honk_cd := 0.0
var furgoneta_honk_paid := false
var fresh_coat_t := 0.0
var furgoneta_dare_offered := false
var furgoneta_dare_won := false
var freedomlayer: Node2D
var gate_text := "PIPICÀ"
var duck_ys: Array[float] = []
var boars_out := false
# where the path splits round something: {"rect", "side"}. The owner keeps
# to that side of it (+1 east, -1 west); see human._walk
var islands: Array[Dictionary] = []
# solid posts standing off the path (El Parc's bandstand), drawn by their walk
var park_posts: Array[Vector2] = []
# where the owner is kept to a narrow line across the path (Les Obres' plank
# over the trench): {"y0", "y1", "x0", "x1"}; see human._walk
var narrows: Array[Dictionary] = []
# solid things against the path's edges (El Mercat's wall stalls and what
# stands between them) that the owner steers wide of before he meets them;
# see human._walk
var owner_keepouts: Array[Rect2] = []
# El Gotic and La Neteja's parked scooters: light enough to topple
var scooters: Array[Vector2] = []
var scooter_falls: Dictionary = {}
# where it is dry (El Diluvi's arcade and awnings), and how wet the owner is
var shelters: Array[Rect2] = []
var human_soak := 0.0          # 0 dry, 1 wet through
# L'Estacio: where she got on the walkway (INF off it), and full rides
var walkway_from := INF
var walkway_rides := 0
var splashes := 0
var shallow_splashes := 0
var splash_cd := 0.0
# out in it, the owner soaks through in SOAK_T seconds; under cover, dries in DRY_T
const SOAK_T := 150.0
const DRY_T := 40.0
const SPLASH_SPEED := 250.0
var ducks_disturbed := 0
# where the HUMAN's autopilot lives; the dog may roam anywhere between
# the outer walls, though an undistracted owner has opinions about it
var walk_cx := 640.0
var walk_half := 340.0
var gate_l := sw_l
var gate_r := sw_r
var tut_l := 220.0
var tut_r := 1160.0
var offpath_t := 0.0
# beach furniture
var towels: Array[Dictionary] = []
var parasols: Array[Vector2] = []
# the promenade palm ranks, kept so the paving cut-outs under them and the
# benches between them are placed from the same numbers (see the beach block)
var palm_spots: Array[Vector2] = []
var canopies: Array[Rect2] = []
# street furniture: chair backs catch; A-stands and scooters topple; vans use
# a close outline; performers are people, never rope anchors
var chairs: Array[Vector2] = []
# chairs somebody is sitting on, which never topple (systems/chair_topple.gd)
var chairs_taken: Array[Vector2] = []
var chairs_toppled := 0
var chair_rope_t: Dictionary = {}     # chair index -> how long the rope has hauled on it
var chair_dog_run := 0.0
var chair_dog_last := Vector2.INF
var chair_hum_run := 0.0
var chair_hum_last := Vector2.INF
var chair_say_cd := 0.0
var astands: Array[Vector2] = []
var vans: Array[Vector2] = []
var performers: Array[Vector2] = []
var cone_spots: Array[Vector2] = []
var stalls: Array[Vector2] = []
# what each stall sells, where a walk says ("kiosk", "flowers", ...); empty
# is the market's produce stall
var stall_kinds: Array[String] = []
# La Rambla: sellers' blankets {"rect", "goods", "cd"} and the human statues
var blankets: Array[Dictionary] = []
var statues: Array[Vector2] = []
var statue_wait: Dictionary = {}     # index -> how long she has stood watching
var statue_bow: Dictionary = {}      # index -> time left on the bow
# the shell game: {"pos", "done", "t"}; empty where there is none
var shell_game: Dictionary = {}
var whistle_t := WHISTLE_FIRST
# La Rambla's crowd and its pickpockets (entities/tourist.gd, pickpocket.gd).
# The crowd has its own RNG so it never shifts the global sequence.
var crowd_rng := RandomNumberGenerator.new()
var crowd_seeded := false
var pp_spawn_t := PP_FIRST
var pp_spawned := 0
# El Mosaic's standing groups, out once each walk, and the salamander's "aww"
var mosaic_queue_out := false
var mosaic_posers_out := false
var mosaic_bays_out := false
var mosaic_aww := false
var thieves_stopped := 0
var wallets_returned := 0
var owner_wallet_taken := false      # he has it right now
var owner_wallet_lost := false       # and he got away with it, or it went down a drain
var fountains: Array[Vector2] = []
var body_pole_count := 0
var bypasser_blockers: Array[Dictionary] = []
var wrecked: Dictionary = {}
var blocker_bodies: Dictionary = {}
var drunk_amount := 0.0
# what the "drink" goal asks for, and whether she has been told she managed it
const DRINK_ENOUGH := 0.4
var drink_praised := false
var lap_t := 0.0
var swam := false
var night_cm: CanvasModulate
# the weather's and the hour's changes to the grade (systems/sky.gd)
var sky_mod: Dictionary = SkyLook.NONE
var roof_u := -1.0               # how far in under a roof the pair is (systems/roofs.gd)
# the walk has three legs: out to the destination, an off-leash FREEDOM
# romp there, then the walk HOME. Reaching the gate is halfway, not the end.
var phase := "out"  # "out" | "freedom" | "home"
var gate_bench := Vector2(640, GATE_Y - 150)
# Furniture for the off-leash area. It was a bare green field, which is a
# waste of the one place in the game where the dog is free - so it gets
# things to climb, dig, drink from and sniff, spread wide so running around
# and exploring is rewarded rather than just running in a line.
var park_props: Array[Dictionary] = []
# the walk's buried finds (systems/buried_finds.gd), laid out on the first
# tick once the walk's ground and solids are all known
var finds: Array = []
var finds_built := false
# what she can pick up with Grab on the walk out (systems/grab_finds.gd), and
# how many she has given your human
var grab_finds: Array[Node2D] = []
var grab_built := false
var gifts := 0
# finds dug up this walk, and the dog's skill goal and what she has done
# toward it (systems/dog_skills.gd)
var finds_dug := 0
var skill_quest: Dictionary = {}
var skill_done_run := false
var skill_sprint_t := 0.0
var skill_sprint_best := 0.0
var skill_stumbles := 0
var skill_herd_t := 0.0
var skill_squeezes := 0
var skill_squeeze_t := 0.0
var skill_squeeze_at := Vector2.INF
# Duna's standing jump over a bench (systems/dog_skills.gd): how far through
# it she is, the bench she is clearing, and how many she has cleared
var skill_leaps := 0
var leap_t := 0.0
# the hop (systems/hop.gd)
var hop_cd := 0.0
var hop_buf := 0.0
var hop_was_air := false
var hop_held := false
var hop_over: Array = []
var hops := 0
# leash caught on a post after a swing (systems/leash_caught.gd)
var caught_t := 0.0
var caught_said := false
var caught_last := Vector2.INF
# a furniture snag holding your human: how long, and their eased position
var snag_held_t := 0.0
var threaded_t := 0.0
var threaded_on := -INF
var snag_hum_last := Vector2.INF
var leap_body: StaticBody2D = null
var leap_dir := Vector2.ZERO
var leap_cd := 0.0
var skill_gaps_scanned := false
var skill_scan_y := INF
var skill_scan_spots: Array = []
var digs_done := 0
# the teeter: the moment before you fall in (see teeter.gd)
var teeter: Node
var teeter_kind := ""
var teeter_at := Vector2.ZERO
var teeter_msg := ""
var teeter_cd := 0.0
# past this distance from the brink she has physically escaped it, whatever
# the balance meter thinks
const TEETER_ESCAPE_R := 34.0
# the nose: how far scent carries, at a dead run vs at an amble
const SCENT_REACH_MIN := 130.0
const SCENT_REACH_MAX := 430.0
# the tutorial walk (see tutorial.gd): one lesson at a time, all skippable
const TutorialSteps := preload("res://systems/tutorial.gd")
const TutorialLayer := preload("res://world/tutorial_layer.gd")
const UiIcons := preload("res://hud/ui_icons.gd")
var tutorial_mode := false
var tut_step := 0
# where the owner stands to wait, and how far in from the path's edge a
# lesson's "stand" puts them (systems/tutorial.gd)
const TUT_HOLD_BACK := TutorialSteps.HOLD_BACK
const TUT_STAND_IN := TutorialSteps.STAND_IN
var tut_flash := 0.0
var tut_start_y := 0.0
# she has taken her first step of the First Walk (TutorialSteps._set_off)
var tut_set_off := false
var tut_label: Label
var tut_hint: Label
# the lesson up can be skipped: event_feed draws its prompt bar, offering
# tut_skip_label ("move on", or "finish" in the free practice)
var tut_skippable := false
var tut_skip_label := "move on"
# how long the current lesson card has been up
var tut_card_t := 0.0
# the lead lesson's chalk ring (systems/tutorial.gd ring_at)
var tut_ring := Vector2(INF, INF)
# the patience lesson: the temper cloud has shown
var tut_clouded := false
# the practice yard: she has headed for the gate, and your human goes with her
var tut_leaving := false
# a lesson counts only what is done while its card is up: the counter it
# reads, as it stood when the card came up (systems/tutorial.gd count_of),
# and which step that was
var tut_base := 0
var tut_base_step := -1
# the ledge lesson: whether she was up on it last frame, and the rides landed
# when she got up (systems/tutorial.gd _tick_ledge)
var tut_on_ledge := false
var tut_ledge_rides := 0
# how many the card has counted so far (systems/tutorial.gd says "once more")
var tut_rep := 0
var tut_ghost: Node2D = null
# the hold lesson: the next "Ooh!" it stages, in this many seconds
var tut_ooh_t := 0.0
# the swing lesson: how long the leash has been caught round its post
var tut_caught_t := 0.0
# how long the leash has been left wound on the last lesson's post
var tut_left_on_t := 0.0
var tut_wound_at := Vector2(INF, INF)
# counters the tutorial checks against
var barks_done := 0
var grinds_landed := 0
var vaults_landed := 0
var rivals_beaten := 0
# the grind (see grind.gd): ride a grindable for style
var grind: Node
# the walk's grindables (systems/rails.gd), and which one she is on
var grind_rail := -1
var _grind_exit_side := -1.0
var ledge_bodies: Array = []
var rails: Array[Dictionary] = []
# GOLDEN ZOOMIES: tricks refill the zoomies, and filling them that way turns
# them golden for GOLDEN_S - tricks score double and the grind steadies
const GOLDEN_S := 6.0
const ZOOM_REFILL_PER_PT := 1.0 / 110.0
const ZOOM_REFILL := Vector2(0.05, 0.35)   # the least and most one trick refills
const GOLDEN_EASE := 0.6
var golden_t := 0.0
var grind_cd := 0.0
# the owner's phone call: a long window of maximum slack (see _tick_call)
var call_active := false
var call_haul := 0
var call_slack_was := 340.0
# the leash-vault: swing around a wrapped pole and slingshot out
var vault_t := 0.0
var vault_cd := 0.0
var vault_arc := 0.0
var vault_pole := Vector2.ZERO
var vault_last_pos := Vector2(INF, INF)   # where she was a step ago
var vault_elapsed := 0.0
var vault_speed_sum := 0.0
# the last swing, for the figure eight: {"pole", "sense"} while it counts
var last_swing: Dictionary = {}
var last_swing_t := 0.0
var needles_done := 0
var needle_cd := 0.0
var needle_prev := Vector2(INF, INF)
var _needle_people: Array[Vector2] = []
var _needle_owner: Array[int] = []
var port_gulls_startled := 0
var port_bollard_wrapped := false
var reial_gaudi_wrapped := false
var carmel_cannon_wrapped := false
var superilla_circles_sprinted := 0
var superilla_pingpong_slid := false
var superilla_circles_visited: Dictionary = {}
var forum_pergola_sprinted: int = 0
var forum_rails_grinded: int = 0
var espanya_bubbles_popped: int = 0
var espanya_fountain_splashed: int = 0
var espanya_columns_wrapped: int = 0
var espanya_escalator_ridden: int = 0
var eixample_pond_paddled := false
var angels_ledge_ground := false
var angels_decks_sniffed := 0
var angels_decks_visited: Dictionary = {}
var angels_churro_stolen := false
var angels_lamps_wrapped: Dictionary = {}
var poble_columns_wrapped: Dictionary = {}
var poble_workshops_sniffed: Dictionary = {}
var poble_shakes: int = 0
var poble_fountain_wrapped: bool = false
var reial_fountain_drank := false
var reial_busker_barked := false
var vet_scale_weighed := false
var tibidabo_viewfinder_gazed := false
var tibidabo_funicular_seen := false
var gat_toppled := false
var gat_booped := false
var gat_swats_dodged := 0
var raval_pigeons_scattered := 0
var gat_clotheslined := false
var gat_human_pummeled := false
var gat_tree_smashed := false
var boss_gat: RefCounted = null
# La Ciutadella: El Mamut (systems/boss_mamut.gd) and what the goals count of him
var mamut: RefCounted = null
var mamut_dodges := 0
var mamut_splashed := false
var mamut_tripped := false
var mamut_bonked := false
var mamut_bowled := false
var mamut_booped := false
var mamut_sat := false
var mamut_settled := false
# El Port: Els Lleons (systems/boss_lleons.gd) and what the goals count of them
var lleons: RefCounted = null
var lleons_pincer_dodges := 0
var lleons_roars_dodged := 0
var lleons_bumped := false
var lleons_tied := false
var lleons_booped := false
var lleons_settled := false

# El Mosaic: El Drac (systems/boss_drac.gd) and what the goals count of him
var drac: RefCounted = null
var drac_dodges := 0
var drac_wound := false
var drac_tripped := false
var drac_bowled := false
var drac_booped := false
var drac_slid := false
var drac_settled := false
# the zoo palms' parakeets and your human's croissant
var ciut_shooed := false
var ciut_birds: Dictionary = {"state": "perched", "t": 0.0, "done": false}
# La Cremada: the traca across Carrer del Mar, and the Dimoni's rockets
var cremada_traca: Dictionary = {"state": "hung", "t": 0.0}
var cremada_traca_dodged := false
var cremada_dodges := 0
var cremada_hits := 0
# L'Aeroport: the gate rush announcement, luggage dodges, and baggage carousel
var aeroport_rush: Dictionary = {"state": "waiting", "t": 0.0}
var aeroport_rush_dodged := false
var aeroport_luggage_dodges := 0
var aeroport_cart_hits := 0
var aeroport_carousel_barked := false
# La Diagonal: the tram (systems/diagonal.gd), dodged and dealt with, and the kiosk
var diagonal_tram: RefCounted = null
var diagonal_tram_dodges := 0
var diagonal_tram_hits := 0
var diagonal_kiosk_barked := false
# Carrer de Blai (systems/blai.gd): the waiters and their trays, pintxos in
# the air, the "Leave it!" your human has going, the terraces and who is out
var blai_waiters: Array = []
var blai_pieces: Array = []
var blai_spill_at := Vector2.INF
var blai_spill_wait := 0.0
var blai_leave: Dictionary = {}
var blai_leave_cool := 0.0
var blai_floor_seen := 0
var blai_leaves := 0
var blai_gobbled := 0
var blai_tray_catches := 0
var blai_trays_tipped := 0
var blai_begged := 0
var blai_beg_t := 0.0
var blai_open: Array = []
var blai_diners: Array = []
var blai_standers: Array = []
var blai_delivery: Array = []
# Sant Pau (systems/santpau.gd): the clock tower chimes, the school tour,
# the garden beds visited and the outdoor visitors
var santpau_tour: RefCounted = null
var santpau_chime_t := 0.0
var santpau_chime_out := false
var santpau_chime_home := false
var santpau_chime_howled := false
var santpau_beds_visited: Dictionary = {}
var santpau_sketchers: Array = []
# Camí de Ronda: tramuntana gusts, coves, boats, flying hats/maps and cliff sitters
var ronda_gust: Dictionary = {}
var ronda_gust_held := 0
var ronda_coves_seen: Dictionary = {}
var ronda_boats_barked: Dictionary = {}
var ronda_wind_props: Array = []
var ronda_wind_caught := 0
var ronda_wind_next := 3.0
# Els Encants: chair-stack spill, auction bark, flea-market browsers
var encants_spill: Dictionary = {}
var encants_spill_held := 0
var encants_auction_barked := false
var encants_stilts_marked: Dictionary = {}
var encants_browsers: Array = []
# Tarragona: casteller practice, Balcó view, Roman stones
var tarragona_castell: Dictionary = {}
var tarragona_balco := false
var tarragona_balco_t := 0.0
var tarragona_stones: Dictionary = {}
# Vic: loose fuet, fog find-your-human, arcade column marks (systems/vic.gd)
var vic_sausage: Dictionary = {}
var vic_sausage_returned := 0
var vic_sausage_eaten := 0
var vic_found_human := 0
var vic_lost := false
var vic_cols_marked: Dictionary = {}
var vic_tower_barked := false
var vic_sniffs: Dictionary = {}
# Girona: steps cascade, Onyar front sniffs (systems/girona.gd)
var girona_spout: Dictionary = {}
var girona_steps_saved := 0
var girona_houses_sniffed: Dictionary = {}
# Rambla del Poblenou: horchata waiter tray, plane trees, Rambla kiosks (systems/poblenou.gd)
var poblenou_tray: Dictionary = {}
var poblenou_trays_dodged := 0
var poblenou_trees_marked: Dictionary = {}
var poblenou_kiosks_sniffed: Dictionary = {}
# Les Tres Xemeneies: muralist spray, chimneys, walls, echo (systems/xemeneies.gd)
var xemeneies_spray: Dictionary = {}
var xemeneies_sprays_dodged := 0
var xemeneies_chimneys_marked: Dictionary = {}
var xemeneies_murals_sniffed: Dictionary = {}
var xemeneies_echo_barked := false
# Fira de Santa Llúcia: Caga Tió log drop, fair stalls, festive pines (systems/llucia.gd)
var llucia_tio: Dictionary = {}
var llucia_tio_dodged := 0
var llucia_stalls_sniffed: Dictionary = {}
var llucia_trees_marked: Dictionary = {}
# Santa Coloma: Capicua domino slam, spice stalls, barber poles, clock (systems/santacoloma.gd)
var santacoloma_domino: Dictionary = {}
var santacoloma_slams_dodged := 0
var santacoloma_spices_sniffed: Dictionary = {}
var santacoloma_poles_marked: Dictionary = {}
var santacoloma_clock_barked := false
# La Lleona (systems/boss_lleona.gd) and what the goals count of her
var lleona: RefCounted = null
var lleona_dodges := 0
var lleona_hides := 0
var lleona_tripped := false
var lleona_blinded := false
var lleona_bowled := false
var lleona_booped := false
var lleona_kissed := false
var lleona_sat := false
var lleona_settled := false
# El Metro: the walk's state (systems/metro.gd), and its goals' tallies
var metro: RefCounted = null
var metro_turnstile_slipped := false
var metro_surge_held := false
var metro_door_catches := 0
var metro_busker_cheered := false
# Sarrià: the bells, the bakeries, the shutters and the cast (systems/sarria.gd)
var sarria: RefCounted = null
# Sitges: breaking wave, blowing napkins, church bell, café tables (systems/sitges.gd)
var sitges_wave: Dictionary = {}
var sitges_napkins: Array = []
var sitges_waves_dodged := 0
var sitges_napkins_caught := 0
var sitges_church_barked := false
var sitges_diners: Array = []
var sitges_tables_list: Array = []
# Montserrat: the funicular crossing, rolling boulders, and mel i mató stall
var montserrat_funicular: Dictionary = {"state": "waiting", "t": 0.0}
var montserrat_funicular_dodged := false
var montserrat_boulder_dodges := 0
var montserrat_goat_hits := 0
var montserrat_mato_barked := false
# La Molina: the snow cannons (by index: state, hit, involved), the
# groomer's snowballs dodged and taken, the snowman's nose
var molina_cannons: Dictionary = {}
var molina_cannon_dodges := 0
var molina_cannon_hits := 0
var molina_snowball_dodges := 0
var molina_snowball_hits := 0
var molina_snowman_barked := false
var atraccions_flume: Dictionary = {}
var atraccions_flume_dodges := 0
var atraccions_churro_barked := false
var atraccions_carousel_spins := 0
var atraccions_flop_dodges := 0
var atraccions_flop_hits := 0
# Els Senglars (systems/boars.gd) and Festa de Gràcia (systems/gracia.gd)
var boar_mud_splashes := 0
var boar_mud_cd := 0.0
var boar_swings := 0
var boar_vaults_seen := 0
var churros_eaten := 0
var gracia_beg_t := 0.0
var gracia_arches_zoomed := 0
var gracia_arch_mask := 0
var gracia_castell_t := 0.0
var gracia_castell_watched := false
var gracia_aleta_cheered := false
var gotic_castell_t := 0.0
var gotic_castell_watched := false
var gotic_aleta_cheered := false
# the pole she last vaulted, and whether she has since cleared it. Without
# this she can sit in one pole's orbit re-triggering forever: the autowalk
# stall watchdog caught it, and it would also have been a score exploit
# (unlimited combo points from one lamppost).
var vault_done_pole := Vector2(INF, INF)
const VAULT_TRIGGER_SPEED := 200.0
# and she must be getting somewhere: straining at the end of a tight leash her
# legs go flat out while she stands still, and a leash that brushed a post
# then threw her sideways round it
const VAULT_MOVING := 60.0
const VAULT_MIN_SPEED := 210.0
const VAULT_MAX_SPEED := 430.0
const VAULT_LAUNCH := 470.0
# the swing takes the zoomies to start, so it is never an accident; holding
# them keeps it going (its clock runs at VAULT_HELD speed) up to VAULT_MAX_T,
# and a fast swing pays up to VAULT_SPEED_PAY times more
const VAULT_HELD := 0.35
const VAULT_MAX_T := 2.4
const VAULT_SPEED_PAY := 1.6
# FIGURE EIGHT: two swings, opposite ways round two posts at least
# FIG8_APART apart, the second ending within FIG8_WINDOW of the first
const FIG8_WINDOW := 3.0
const FIG8_APART := 40.0
const FIG8_PTS := 60
# THREAD THE NEEDLE: a dash between two people standing NEEDLE_GAP apart
const NEEDLE_GAP := Vector2(26.0, 96.0)
const NEEDLE_SPEED := 250.0
const NEEDLE_PTS := 25
const NEEDLE_CD := 1.5
const GRIND_SPEED := 190.0   # you have to be moving to get up on it
const GRIND_BAND := 13.0     # how close to the kerb line counts as on it
var ball: Node2D
# the off-leash games (systems/freedom_games.gd)
var agility: AgilityCourse
var agility_prev := Vector2.ZERO
var agility_runs := 0
var games_ground: Node2D
var games_cover: Node2D
var frisbee: Node2D
var frisbee_done := false
var frisbee_air := 0
var tug: RopeTug
var tug_dog: Node2D
# Grab let go since she took the toy in her mouth: the next press may swap it
# for the rope (systems/freedom_games.gd)
var toy_swap := false
var tug_phase_was := -1         # RopeTug.P last frame, for its sounds
var pigeon_game: RefCounted = null   # a plaça's pigeons (systems/pigeon_game.gd)
var wave_game: RefCounted = null     # the dog beach's waves (systems/wave_game.gd)
var squirrel_game: RefCounted = null # a woodland clearing's squirrels (systems/squirrel_game.gd)
var tug_prev := Vector2.ZERO
var tugs_won := 0
var rope_loose := Vector2(INF, INF)
var rope_carry_t := 0.0
var hop_t := 0.0
var romp_timer := 0.0
var romp_catches := 0
var romp_target := 3
var romp_done := false
var tofu_quest_active := false
var tofu_home := false
const TOFU_STEP := 30.0
var freedom_lo := GATE_Y - 620.0
const HOME_Y := 320.0
# the "outrun the sweeper" chase: a slow devourer that grinds down the
# corridor on the walk home. Slower than a pulling dog, faster than the
# owner's dawdle - keep moving or it eats the oblivious owner.
var chase_active := false
var chase_sweeper: Node2D
var chase_kind := "sweeper"  # "sweeper" (slow, drag the owner) or "bolt" (fast, owner drags you)
# the profile HomeChase.begin started this chase with; empty until it begins
var chase_profile: Dictionary = {}
# the closest the machine has come to the dog or the human this chase (px);
# INF until it starts. The "outrun" goal reads it.
var chase_min_gap := INF
# seconds left of the catch beat: the machine rolls over whoever it caught
# before the card comes up (systems/home_chase.gd)
var chase_catch_t := 0.0
var chase_catch_msg := ""
var chase_catch_first := ""
var chase_catch_elapsed := 0.0
# how far the camera leans back up the street to keep the machine in shot
var chase_lean := 0.0
# the arrival home (systems/arrival.gd): the walk freezes at the threshold
# and the pair is played into the door before the card
var arriving := false
var arrival_t := 0.0
var depart_open := 0.0
var depart_hold := 0.0
var arrival_at := Vector2(INF, INF)
var arrival_prints := PackedVector2Array()
var arrival_print_n := 0
# the brooms have come within a whisker; getting clear again is a CLOSE SHAVE
var chase_shave_armed := false
# where the walk home is (systems/home_chase.gd): "" until it begins, then
# "warning", "head_start", "chase", or "hold" after a midpoint continue; and
# the seconds left of a held phase
var chase_phase := ""
var chase_phase_t := 0.0
# the latest checkpoint's snapshot (systems/chase_checkpoint.gd), run-local
# and never saved
var chase_checkpoint: Dictionary = {}
# where this walk's sweeper snags a broom on a dumpster and stalls (level data)
var chase_jams: Array[Vector2] = []
var chase_kerb_blocks: Array[Rect2] = []
# El Gotic wall cats: perched temptations you shoo with a bark
var wallcat_spots: Array[Vector2] = []
var laundry_lines: Array[float] = []
var wall_cats_spooked := 0
var gotic_pilones: Array[Dictionary] = []
# El Bosc: the owner keeps losing signal; muddy patches slow the going
var signal_prone := false
var mud_zones: Array[Rect2] = []
# Patches of something underfoot, as organic blobs that follow the path
# (see patch_has_point). Each carries its own substance kind, so a walk can
# have puddles, another wet cement, another spilled paint. The Rect2 list
# above is kept as their coarse bounds for culling and for the code that
# still only speaks rectangles.
var patches: Array[Dictionary] = []
# what sits on the grass either side of the walk (see _build_verge). Drawn on
# the cached edge canvas, because a lawn does not move.
var verge_items: Array[Dictionary] = []
# L'Estacio: a moving walkway that carries whoever stands on it
var conveyor_zone := Rect2()
var conveyor_dir := Vector2.ZERO
const CONV_SPEED := 118.0
const CONVEYOR_BESIDE_HOME: Array[String] = ["station", "montjuic", "carmel"]
const CAM_ZOOM := 1.28
# the west wall's x on the beach, out in the sea (LevelBuild.build_walls)
const FREEDOM_WALL_W := -180.0
# how quickly the camera's x catches up when it starts or stops following her
# sideways (it eases, so crossing the gate never jumps the view)
const CAM_X_EASE := 5.0
# how near the view's side they may come before it leans, and how far it leans
const CAM_KEEP := 80.0
const CAM_LEAN := 80.0
var cam_x_now := 1e9
# autowalk stall watchdog: how long a travelling leg may make no headway
# the goals card: wide enough that the longest goal name cannot spill out
const GOALS_X := 856.0
const GOALS_W := 416.0
const GOALS_MAX_ROWS := 7
const STALL_WINDOW := 13.0
const STALL_MIN_PROGRESS := 90.0
var _stall_t := 0.0
var _stall_last_y := 0.0
# Les Obres: wet cement that slows you and takes a trail of paw prints
var cement_zones: Array[Rect2] = []
# WHAT SHE IS TRACKING. Any dog owner knows the walk does not end at the
# door: whatever she stood in comes home with her, on the floor, on the
# furniture, and on you. Substances are data, so each walk can offer its own
# (mud in the woods, wet cement at the works, wet paint, beach sand, fish at
# the market, slush in the snow, festival confetti) and they all use one
# tracking, printing and smudging system.
const SUBSTANCES := {
	"mud":      {"col": Color(0.34, 0.26, 0.18), "life": 2.6, "quip": "MUDDY PAWS!"},
	"cement":   {"col": Color(0.62, 0.62, 0.60), "life": 2.5, "quip": "CEMENT PAWS!"},
	"paint":    {"col": Color(0.85, 0.30, 0.35), "life": 3.4, "quip": "WET PAINT!"},
	"sand":     {"col": Color(0.80, 0.72, 0.52), "life": 3.2, "quip": "SANDY PAWS!"},
	"fish":     {"col": Color(0.62, 0.68, 0.60), "life": 3.0, "quip": "FISHY PAWS!"},
	"slush":    {"col": Color(0.78, 0.82, 0.88), "life": 2.0, "quip": "SLUSHY PAWS!"},
	"confetti": {"col": Color(0.92, 0.55, 0.75), "life": 2.8, "quip": "COVERED IN CONFETTI!"},
	"oil":      {"col": Color(0.20, 0.19, 0.22), "life": 3.2, "quip": "OILY PAWS!"},
	"puddle":   {"col": Color(0.42, 0.50, 0.58), "life": 1.4, "quip": "WET PAWS!"},
	"icecream": {"col": Color(0.96, 0.72, 0.78), "life": 2.6, "quip": "STICKY PAWS!"},
	"stinky":  {"col": Color(0.28, 0.22, 0.12), "life": 2.4, "quip": "STINKY PAWS!"},
}
var substance_zones: Array[Dictionary] = []
var paw_prints: Array[Dictionary] = []
# FOOTPRINTS PRESSED INTO THE GROUND: sand, and any ground under snow, takes
# the shape of whatever walks on it. Hers and his, fading as it fills back in.
# Separate from paw_prints, which is what a wet paw LEAVES on dry ground.
var dents: Array[Dictionary] = []
# what her paws do to the ground as she goes (_ground_marks): grass she
# flattens springs back, mud she runs through flies up, water she steps into
# rings out. Pooled and capped at MARKS_MAX, deterministic, cosmetic only.
var ground_marks: Array[Dictionary] = []
var mark_last := Vector2(INF, INF)
var mark_surface := -1
var squelch_t := 0.0
const MARKS_MAX := 24
const FLAT_LIFE := 2.5
const SPLAT_LIFE := 1.2
const RING_LIFE := 1.0
const SPRAY_LIFE := 0.6
var dent_last_dog := Vector2(INF, INF)
var dent_last_human := Vector2(INF, INF)
var paw_last := Vector2(INF, INF)
var wet_paws := 0.0
var paw_kind := "cement"
# ...and the owner has feet too. He walks through the same wet cement she
# does, and tracking it up the pavement without ever noticing is exactly
# what he would do. Same array, flagged as boots so it draws as a shoe.
var boot_last := Vector2(INF, INF)
var wet_boots := 0.0
var boot_kind := "cement"
# smudges she has left on her human, which is the actual joke
var owner_smudges: Array[Dictionary] = []
var smudges_left := 0
var smudge_cd := 0.0
var _scent_cache: Array = []
var _scent_cache_t := 0.0
var edge_layer: Node2D
# the verge scenery's own cached canvas. Cannot share the edge layer: that
# one is at z -5, behind the ground pass that would paint over it.
var verge_layer: Node2D
# La Castanyada: candy you must NOT eat (chocolate is poison to dogs)
var candy_spots: Array[Vector2] = []
var candy: Array[Dictionary] = []
var candy_eaten := 0
# El Desguas: stealth. Sleeping guard dogs (see guarddog.gd), sweeping
# security cameras and moving laser beams. Non-lethal - getting caught
# costs bones and dignity - but the ghost/unseen goals want a clean run.
var guard_posts: Array[Vector2] = []
var cameras: Array[Dictionary] = []
var lasers: Array[Dictionary] = []
var guards_woken := 0
var times_spotted := 0
# goals completed this run (ids), for scoring/toasts/results independent
# of persistence; plus the star snapshot captured when the walk begins
var run_goals_hit := {}
# goals ticked for the first time ever on this walk (the loss card counts them)
var run_goals_new := 0
var run_pre_total_stars := 0
var run_pre_level_stars := 0
var run_pre_unlocked: Array[String] = []
# the hazardous hard-to-reach collectible, one per level
var prize_pos := Vector2(INF, INF)
var prize_text := "grab the prize"
var prize_taken := false
var prize_glow := 0.0
# Tony Hawk quests: spell a word, secret tape, beat-the-clock
var spell_word := ""
var word_letters: Array = []
var word_letters_collected := 0
var jamon_pos := Vector2(INF, INF)
var jamon_found := false
var clock_target := 75
# carry / delivery mission: pick an item up in your mouth and take it to a
# marked drop-off. 0 = not yet picked up, 1 = carrying, 2 = delivered.
var carry_pickup := Vector2(INF, INF)
var carry_drop := Vector2(INF, INF)
var carry_state := 0
var carry_text := "make the delivery"
var carry_item := "the parcel"
const PAIR_PARK_SPOTS := [
	{"name": &"west_fence", "position": Vector2(240.0, GATE_Y - 120.0)},
	{"name": &"north_fence", "position": Vector2(430.0, GATE_Y - 260.0)},
	{"name": &"east_fence", "position": Vector2(1040.0, GATE_Y - 120.0)},
]
var auto_walk := false
var finished := false
var pair_spawn_t := 5.0
var park_pair_spawn_t := 5.0
var pair_park_slots := {}
var tangles := 0
var my_rope_sample: Array[Vector2] = []
var dogs_greeted := 0
var greeted := {}
# one group query per physics tick, shared by every cone, bird, duck and
# A-stand - thirty entities each asking the scene tree was the stutter
var riders_cache: Array = []
# the other dog walkers this frame, for the junk they walk into (cone.gd)
var pairs_cache: Array = []
var critters_cache: Array = []
var birds_cache: Array = []
var hud_t := 0.0
var sq_spawn_t := 6.0
var whirl_arm := 0.0
# Her coil, SIGNED, added up over the arming frames, and how many of them. One
# number for both halves of the decision: a window that keeps changing its mind
# nets out to nearly nothing, and nearly nothing is what there is to take off -
# votes for the way round counted separately from how wound she was would read a
# contested coil as a busy one and send her round as far as a coil that never
# wavered.
var whirl_coil_acc := 0.0
var whirl_arm_n := 0
var vault_recent := 0.0

var leash_len := LEASH_LENGTH
# set when the owner is deliberately hauling the leash in (the nag), which
# may shorten a taut rope; a plain reel click only takes up slack
var leash_haul := false
const NAG_WARN := 0.8
var nag_haul_t := 0.0
var leash_target := LEASH_LENGTH
var started := false
var bones := 0
var streak := 0
var phone_hp := 3
# a first-time tip on the banner (systems/tips.gd), and how long it has left
var tip_text := ""
var tip_t := 0.0
var pee := 1.0
var marks: Array[Vector2] = []
var puddles: Array[Dictionary] = []
# marks left by the OTHER dogs. A dog park is a noticeboard, so these are
# worth a sniff, and peeing over one is the whole point of being a dog.
var npc_marks: Array[Dictionary] = []
var overmarks := 0
var mark_progress := 0.0
var mark_target := Vector2(INF, INF)
var stray_t := 0.0
var mark_quest_done := false
var bins: Array[Vector2] = []
var bag_pending := false
# your human really picked it up: what the goal asks. bag_pending alone goes
# false when they give up on it too
var business_bagged := false
# Brutus, while he is about (off the leash, some walks)
var rival: Node2D = null
# when she came through the gate this visit
var freedom_at := 0.0
# the gate swings shut behind them on the way home (0 open, 1 shut): one
# visit a walk, the off-leash space is not there to walk back into
var gate_shut := 0.0
var gate_body: StaticBody2D = null
var gate_say_cd := 0.0
const GATE_CLEAR := 70.0   # how far past the gate both are before it shuts
const GATE_SHUT_S := 0.45  # how long the leaves take to swing to
var bag_flights: Array[Dictionary] = []
var cat_y := 0.0
var flock_ys: Array[float] = []

# per-walk counters feeding the rotating quests
var squirrels_chased := 0
var close_calls := 0
var sniffs_done := 0
var kebabs_eaten := 0
var saves_done := 0
var flings_done := 0
var dog_hits := 0
var active_quests: Array[Dictionary] = []
var poop_state := 0  # 0 not yet, 1 urge, 2 done, 3 forced telegraph, 4 forced squat
var urge_y := -2000.0
var urge_timer := 0.0
# the good spot the arrows are round, and when to look for one again
# (systems/nature_call.gd)
var nature_spot := Vector2.INF
var nature_look_at := 0.0
# THE CALL OF NATURE. It comes at urge_y down the walk (a random point, set
# by level_build), and what she does brings it on sooner: a dropped snack
# moves it POOP_SNACK_PULL back up the walk, zoomies POOP_ZOOM_PULL a second.
# Once it comes, any spot will do, but a dog has standards: soft ground (grass,
# earth) or a tree's pit is a good spot and pays POOP_GOOD_BONES; the pavement
# pays POOP_PAVE_BONES and costs your human a little patience.
const POOP_URGE_S := 35.0
const POOP_SQUAT := 2.5           # s of squat for her business
const POOP_SQUAT_RUSHED := 1.0    # and with a chase or a boss on (under_pressure)
const POOP_SNACK_PULL := 300.0
const POOP_ZOOM_PULL := 60.0
# never so soon it comes at the start line, nor in a walk's first seconds
# (zoomies cover the gap in two): a walk opens on the walk
const POOP_URGE_MIN_GAP := 600.0
const POOP_URGE_EARLIEST_S := 15.0
const POOP_TREE_R := 34.0
const POOP_GOOD_BONES := 8
const POOP_PAVE_BONES := 2
const POOP_PAVE_PATIENCE := 0.06
# the sniff that starts a squat, said once per squat
var _poop_sniffed := false
# whether this walk has a good spot anywhere (-1 not looked yet). A walk of
# nothing but paving and stone (L'Estació, El Mercat) asks for none: any spot
# is the spot, at the old price, and nobody minds.
var _poop_good_walk := -1
const POOP_ANY_BONES := 5
var squat_progress := 0.0
var business_spot := Vector2(INF, INF)
var elapsed := 0.0
# this walk's mood moment has come (systems/walk_moods.gd)
var walk_mood_done := false
var frozen := false
var shake_t := 0.0
# The shake runs on the wall clock and lands in cam.offset, which
# get_screen_center_position() includes: what the game decides by the camera
# asks steady_cam_y(), or the same walk plays out differently from run to run.

var hud: CanvasLayer
var panel: Control
var goals_card: Control
# a goal landing opens the card for a moment even when it is collapsed:
# feedback without a permanent block of text in the corner
var goals_peek := 0.0
var epilogue_stage: Node2D
var results_card: Control
var results: Dictionary = {}
var weather_fx: Control
var menu_step := 0
var hud_status := ""
# the build's version, bottom right: on the menus and the pause grid, where a
# bug report reads it, never over the walk or its results card, the screens
# that get shared
var version_l: Label
# every menu screen (hud/menu_screen.gd) and where the cursor is on the ones
# with rows; locked_nudge shakes whatever refused a press
var menu_screen: Control
# the walk's name and HOME, made of loose things on the ground
# (world/world_sign.gd); rebuilt when the menu step changes what it says
var signs: Array[Dictionary] = []
var _signs_for := ""
# counts rebuilds of `signs`, so their canvas knows the pieces are new
var signs_built := 0
# the signs' own cached canvas (world/sign_layer.gd)
var sign_layer: Node2D
# the gloss under the name is menu text: it fades as the walk begins, however
# it began (the menus, a command line, a test), over GLOSS_FADE seconds
var gloss_a := 1.0
const GLOSS_FADE := 1.2
# a walk's name on the ground: its cap height, and the bottom of the name as
# laid out (one line or two), which the gloss sits under
const NAME_H := 44.0
# its baseline: high enough that a full-width name clears the top of the GET
# READY panel and the walk select's plaque, low enough to miss the header
const NAME_Y := START_Y - 227.0
const NAME_MARGIN := 100.0
# and no wider than this, however wide the walk: a wide avenue's name breaks
# onto two lines rather than spanning its sidewalks
const NAME_MAX_W := 400.0
# on GET READY the panel covers the screen's left: the gloss keeps this far
# from the screen's left edge (screen px at zoom 1)
const GLOSS_CLEAR_X := 476.0
# The words over the gate lie in the band between the threshold's course
# (GATE_Y - 40, _draw_threshold) and the bench your human sits on (gate_bench, GATE_Y -
# 150), inside the posts of the mouth: the place's name nearest the edge, OFF
# LEASH above it. Baselines are measured up from GATE_Y; the backing a
# material lies on keeps clear of the edge, the bench and the trough.
const GATE_NAME_H := 26.0
const GATE_NAME_BASE := 66.0
const GATE_SUB_H := 18.0
const GATE_SUB_BASE := 112.0   # clear of the name under it: its letters rise 1.3x their height
# how far inside each post the words stop
const GATE_SIGN_MARGIN := 14.0
# a material that cannot spell this small, or not readably, lies at the gate as
# something the place also has: the works' cones give way to their rubble, the
# fans' seed shells to the forest's pinecones
const GATE_SIGN_MATS := {"cones": "rubble", "pipes": "pinecones"}
# what the gate's words lie on, by the walk's own material, where it alone is
# too pale to read on that ground: sand and shells on a boardwalk board, the
# bunkers' rubble on a slate panel in the terracotta (Les Obres' rubble, its
# cones', reads on the asphalt as it is)
const GATE_SIGN_BACKINGS := {"sand": ["timber"], "shells": ["timber"],
	"rubble": ["tiles", [Color(0.40, 0.40, 0.42), Color(0.32, 0.32, 0.34), Color(0.28, 0.28, 0.30)]]}
# and where the walk's own ground past the gate swallows its words (clipped box
# on a dark lawn, tan on tan paving): a flat panel of the place's paving
const GATE_SIGN_PANELS := {
	"horta": WorldSign.SANDSTONE_TILE, "montserrat": WorldSign.SANDSTONE_TILE, "park": WorldSign.SANDSTONE_TILE,
	"vet": WorldSign.PALE_TILE, "oldtown": WorldSign.PALE_TILE,
	"poblenou": WorldSign.DARK_TILE, "superilla": WorldSign.DARK_TILE, "station": WorldSign.DARK_TILE,
	"santacoloma": WorldSign.DARK_TILE, "xemeneies": WorldSign.DARK_TILE,
}
var _name_baseline := 0.0
# the gloss's cap line sits this far under the name's last baseline, the same
# on every walk whatever size the name came out
const GLOSS_GAP := 34.0
var details_idx := 0
var pause_idx := 0
# the main menu's cursor, and the first-time question's (hud/menu_flow.gd)
var main_idx := 0
var first_idx := 0
# a question the menus are waiting on ("restart", "exit"), and which pause
# card is open over the grid ("walk"); empty when neither
var confirm_id := ""
var _restart_consume_frame := -1
# the tutorial's halfway card has been answered "the tricks", and how long
# the last card has been up (the tutorial ends itself after it)
var tut_basics_seen := false
# the window's content scale factor on a small screen (hud/ui_scale.gd); the
# camera's zoom is divided by it, so only the interface grows
var ui_scale := 1.0
# the HUD meter the current lesson uses ("tank", "zoomies"), outlined on the
# card while the lesson is up; "" for none
var hud_point := ""
var pause_view := ""
var locked_nudge := 0.0
var shop_preview: CharacterBody2D
var in_shop := false
var shop_items: Array[Dictionary] = []
var shop_idx := 0
var msg_label: Label
var combo: Node
# the dog's mood: arrives from events, fades on its own, re-colours both the
# picture and the handling while it lasts (mood.gd)
var mood: Node
# the one channel for announcements about the state of the walk
var feed: Control
var word_strip: Control
var touch_ui: Control              # the round buttons (hud/touch_controls.gd)
# latch for the run-yourself-empty trigger, so hitting empty is a moment
# rather than a condition (see systems/mood_wiring.gd)
var mood_worn := false
# -1 for normal play; a Mood.M value when --mood= pins one on for photography
var mood_forced := -1
# floor between owner-event announcements at the dog (see owner_news)
var owner_news_cd := 0.0
var challenge: Node
var challenge_l: Label
# what a dare pays (start_challenge): a base and a bit a trick, so the
# harder dares up the giver's ladder pay more, and a dare tried again pays
# what it paid the first time
const DARE_BASE := 26
const DARE_PER_TRICK := 3
var challenge_giver: Node2D
var challenge_offered := false
# the live dare's card says what just counted, for DARE_SAID_S, and otherwise
# what to try (dare_hint); a wrap at a run without the zoomies held is told
# to hold them, at most every DARE_NAG_S
const DARE_SAID_S := 2.2
const DARE_NAG_S := 4.0
var dare_last := ""
var dare_last_t := 0.0
var dare_nag_t := 0.0
var dog_carrying := false
var paused := false
var grade_rect: ColorRect
var _shot_done := false
var _shot_frames := 0
var _shot_at := 320
# --soak[=SECONDS]: start a walk, touch nothing, count what happens to the
# dog, print one SOAK line and quit. See tools/idle_soak.sh.
var _soak_secs := 0.0
var _soak_frames := 0
var _soak_t0 := -1.0
var _soak_knocks := {}
var _soak_moods := {}
var _soak_last_mood := 0
var _soak_cracks := 0
var _draw_cost_on := false
var _draw_us := 0
var _draw_n := 0
# microseconds the most recent world draw took, while --drawcost (or the perf
# probe, which turns it on) is timing draws
var last_draw_us := 0
# per-subsystem physics timing for the perf probe: _prof("name") charges the
# time since the previous mark to that name. Off (one bool test) unless --perf.
var _prof_on := false
var _prof_t := 0
var prof_us := {}
# scattered ground detail (cracks, litter, stones, stains) so hard surfaces
# stop reading as empty colour fields. Built with a LOCAL rng so it never
# perturbs the global seed the deterministic autowalk depends on.
var ground_detail: Array[Dictionary] = []
var in_progress_view := false
var progress_chapter := 0        # the chapter YOUR WALKS shows
var in_credits := false
var credits_scroll := 0.0
var in_city_map := false
var city_map_sel := ""
var in_postcards := false
var postcards_page := 0
var in_settings := false
var in_controls := false
var settings_idx := 0
var controls_idx := 0
var settings_panel: Control
var rotate_prompt: CanvasLayer
var _redraw_acc := 0.0
# a neighbour's ball: a parked NPC owner throws one you can intercept and
# return to them for a shared-fetch bonus
var npc_ball: Node2D
var npc_ball_pair: Node2D
var run_seed := 0
var bosc_high_stream := false
var stream_find: Node2D
var combo_l: Label
var combo_bar: ColorRect
var combo_bar_bg: ColorRect
var dim: ColorRect
var font: Font


# every script something spawns after the level is built (see _ready)
const MIDWALK_SCRIPTS := [
	"res://entities/ball.gd", "res://entities/freedog.gd", "res://entities/rival.gd",
	"res://entities/tofu.gd", "res://entities/sweeper.gd", "res://entities/otherpair.gd",
	"res://entities/bike.gd", "res://entities/squirrel.gd", "res://entities/pigeon.gd",
	"res://entities/duckling.gd", "res://entities/boar.gd", "res://entities/tourist.gd",
	"res://entities/pickpocket.gd", "res://intro/film_player.gd", "res://intro/film_loss.gd",
	"res://intro/scene_home.gd",
]
var midwalk_left: Array[String] = []


func compile_ahead() -> void:
	if not midwalk_left.is_empty():
		load(midwalk_left.pop_front())


func _ready() -> void:
	Game.count_first_walks()
	Engine.time_scale = 1.0
	font = ThemeDB.fallback_font
	var autowalk_requested := "--autowalk" in OS.get_cmdline_user_args()
	if "--no-exit" in OS.get_cmdline_user_args():
		MenuFlow.exit_hidden = true
	if "--free-play" in OS.get_cmdline_user_args():
		Game.free_play = true
	if Game.is_tutorial(Game.level_id):
		# THE FIRST WALK: El Barri laid out as one station per lesson, calm and
		# safe by construction - no traffic to dodge, no chase, no other
		# walkers, and a bright clear day. Nothing here can end your walk.
		tutorial_mode = true
		lvl = "barri"
	else:
		# Recorded for the rainy-stream hash. A normal launch keeps the engine
		# RNG: reseeding from the clock here changes every later randf, and
		# the park-traffic regression depends on that sequence.
		run_seed = int(Time.get_ticks_usec() & 0x7fffffff)
		if autowalk_requested:
			# The named call stays here: the route regression reads this source.
			run_seed = AUTOWALK_SEED
			seed(AUTOWALK_SEED)
		lvl = Game.level_id
	# --seed=N pins every random layout and spawn, so a soak or a bug report
	# can be replayed exactly, and a screenshot of any walk, the tutorial's
	# too, comes out the same every time. It wins over the autowalk seed.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			run_seed = int(a.substr(7))
			seed(run_seed)
	ShapeBatch.walk_begins(Game.level_id)
	Game.apply_walk_sky(Game.level_id)
	Shade.set_night(Game.night)
	bosc_high_stream = RunEvents.chosen(run_seed, lvl, "high_stream", Game.weather, 20)
	_setup_input()
	_build_level_data()
	_build_bypasser_blockers()
	_build_walls()
	Rails.build(self)
	_build_entities()
	if walk_mod != null and walk_mod.has_method("build_layer"):
		walk_mod.build_layer(self)
	_spawn_stream_find()
	TonyHawk.setup_walk(self)
	_build_quests()
	UiScale.apply(self)
	if get_tree() != null:
		get_tree().quit_on_go_back = false
	get_tree().root.size_changed.connect(_on_window_resized)
	_build_hud()
	UiScale.apply_safe_area(self)
	_pops_layer().add_speaker(human, _human_speech)
	var cprompt := ContextPrompt.new()
	cprompt.m = self
	add_child(cprompt)
	_spawn_challenger()
	_spawn_wallcats()
	_spawn_guards()
	LevelBuild.append_entity_blockers(self)
	_spawn_cones()
	# Scripts first needed mid-walk are compiled now, while the level loads
	# anyway: load() keeps them, so the later load() calls cost nothing.
	# Compiling ball.gd, freedog.gd and rival.gd on the spot was a 36-49 ms
	# hitch at the gate, and tofu.gd and the sweeper hitched the way home.
	# The First Walk needs none of them for nine lessons, and a new player is
	# waiting to see it, so it compiles them on the way (compile_ahead).
	midwalk_left.assign(MIDWALK_SCRIPTS)
	# and this walk's own chase: its threat and its film were compiled in the
	# very frame the chase began
	midwalk_left.append_array(HomeChase.scripts_ahead(lvl))
	if not tutorial_mode:
		while not midwalk_left.is_empty():
			compile_ahead()
		# what walkers and riders steer round, grouped: the first of each to
		# come along stopped the walk for it (10-25 ms natively)
		BypasserRoute.warm(route_blockers(), [
			load("res://entities/otherpair.gd").PAIR_CLEARANCE,
			load("res://entities/bike.gd").RIDER_CLEARANCE,
		])
	# day/night + weather: a canvas tint; HUD lives on a CanvasLayer,
	# unaffected
	night_cm = CanvasModulate.new()
	add_child(night_cm)
	apply_sky()
	# title screen holds the world until the player goes walkies;
	# headless runs (CI smoke test) start immediately
	if DisplayServer.get_name() == "headless":
		started = true
	else:
		frozen = true
	# --autowalk drives the dog through all three legs unattended, so CI
	# actually traverses out -> freedom -> home -> finish
	if autowalk_requested:
		auto_walk = true
		# the attract/CI bot cannot navigate clutter; let it glide through
		# so the full out->freedom->home->finish loop can be verified
		dog.collision_mask = 0
		human.collision_mask = 0
	# whether this walk gets a chase on the way home: systems/home_chase.gd
	HomeChase.roll(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--goal-in="):
			_goal_in = maxf(0.0, float(a.trim_prefix("--goal-in=")))
	if match_day != null and _goal_in >= 0.0:
		match_day.force_in = _goal_in
	_draw_cost_on = "--drawcost" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a == "--soak":
			_soak_secs = 30.0
		elif a.begins_with("--soak="):
			_soak_secs = maxf(1.0, float(a.substr(7)))
		elif a == "--perf" or a.begins_with("--perf="):
			# frame-time probe; see dev/perf_probe.gd and tools/perf_sweep.sh
			var probe := Node.new()
			probe.set_script(load("res://dev/perf_probe.gd"))
			probe.setup(self, float(a.substr(7)) if a.begins_with("--perf=") else 60.0)
			add_child(probe)
	menu_step = Game.menu_step
	_apply_menu_step()
	build_signs()
	# the apartment door is open behind them; headless runs are already in the
	# walk, so it starts to shut on the next frames
	begin_departure()
	# "try again" and "start again" come straight back into the walk
	if Game.quick_start:
		Game.quick_start = false
		MenuFlow.start_walk(self)
	# --at-freedom drops her straight into the off-leash space. Walking there
	# takes half a minute of real time per look, which is no way to iterate on
	# how the dog beach or the clearing is drawn.
	if "--at-home" in OS.get_cmdline_user_args():
		start_at_home()
	elif "--at-freedom" in OS.get_cmdline_user_args():
		started = true
		frozen = false
		dog.global_position = Vector2(640.0, GATE_Y - 260.0)
		human.global_position = Vector2(640.0, GATE_Y - 120.0)
		cam.position = dog.global_position
		_enter_freedom()
		FreedomGames.shot_setup(self)
	Sfx.start_music()
	# the intro, on a plain launch, once a session (intro/intro_player.gd)
	if not started and not Game.intro_seen:
		var intro := Walks.part("res://intro/intro_player.gd")
		if intro.should_play(self):
			intro.play(self)
	# --selftest: validate the level we just built and exit. Runs inside the
	# real runtime (autoloads and all), so CI can sweep every walk for
	# content mistakes a pure-logic test cannot see.
	if "--selftest" in OS.get_cmdline_user_args():
		var problems: Array = load("res://world/level_check.gd").check(self)
		problems.append_array(_check_settings_roundtrip())
		for pr in problems:
			print("SELFTEST FAIL [%s] %s" % [lvl, pr])
		if problems.is_empty():
			print("SELFTEST OK [%s]" % lvl)
		get_tree().quit(1 if not problems.is_empty() else 0)


# --at-home: the selected walk started already turned for home, south of the
# gate, whatever the star gate says, so a locked walk's chase can be played.
# Nothing from it reaches the save. On a chase walk the destination
# checkpoint, the warning and the head start follow as they would anyway.
func start_at_home() -> void:
	Game.persist = false
	MenuFlow.start_walk(self)
	var hy := GATE_Y + 700.0
	var he := walk_edges(hy)
	var hx := (he.x + he.y) * 0.5
	dog.global_position = Vector2(hx + 30.0, hy - 60.0)
	human.global_position = Vector2(hx - 20.0, hy + 40.0)
	cam.position = dog.global_position
	leash.resnap()
	depart_open = 0.0
	_enter_home()


# a small screen gets a bigger interface, the same walk (hud/ui_scale.gd)
func _on_window_resized() -> void:
	UiScale.apply(self)
	UiScale.apply_safe_area(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		on_back_request()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		on_app_paused()


func on_back_request() -> void:
	if intro_playing or film_playing:
		for ch in get_children():
			# the intro (intro/intro_player.gd)
			if intro_playing and "done_t" in ch:
				if ch.done_t < 0.0:
					ch.skipped = true
					ch.done_t = ch.t
				return
			if ch.has_method("_finish"):
				ch._finish()
				return
		return
	if started and arriving and Arrival.can_skip(self):
		Arrival.skip(self)
		return
	if started and not frozen and not paused:
		MenuFlow.open_pause(self)
		return
	MenuFlow.back_requested = true


func on_app_paused(force_mobile := false) -> void:
	# an old save is replaced by something the player does, never by looking away
	if Game.persist and not Game.fresh_start:
		Game.save_records()
	var mobile := force_mobile or OS.has_feature("android") or OS.has_feature("mobile") \
		or DisplayServer.is_touchscreen_available()
	if mobile and started and not frozen and not paused and not arriving:
		MenuFlow.open_pause(self)


# the soundtrack: the loop that belongs on screen now (see Sfx.music_tick)
func _music_cue() -> String:
	if intro_playing:
		return "intro"
	if not started:
		return _menu_music()
	if finished:
		return "won"
	# frozen and not paused, mid-walk: a card the walk ended on
	if frozen and not paused:
		return "lost"
	if phase == "freedom":
		return "freedom"
	# a dare: quiet while she gets ready (the count-in), then the giver's own
	# tune while the clock runs
	if challenge != null and is_instance_valid(challenge_giver):
		if challenge.phase == "offer" and not challenge.waiting:
			return ""
		if challenge.phase == "live":
			return challenge_giver.tune()
	return Music.walk_style(lvl)


# Before a walk: the menus' own tune on the main menu and the screens it
# opens (the wardrobe, YOUR WALKS, settings, controls, credits), and the shown
# walk's tune on the walk select and GET READY, so browsing walks is hearing
# them.
func _menu_music() -> String:
	if menu_step == 0 or in_shop or in_settings or in_controls or in_progress_view or in_credits:
		return "menu"
	return Music.walk_style(lvl)


# how much faster a dare's tune plays: 1 until its last HURRY_S, then up to
# DARE_HURRY by the end of the clock
const HURRY_S := 5.0
const DARE_HURRY := 1.12


func _dare_tempo() -> float:
	if challenge == null or challenge.phase != "live":
		return 1.0
	return lerpf(1.0, DARE_HURRY, clampf(1.0 - float(challenge.timer) / HURRY_S, 0.0, 1.0))


# ...and the one to have ready for when it changes
func _music_next() -> String:
	# the phrase is playing and the full title theme is the one being built
	if intro_playing:
		return "menu"
	if not started:
		return Music.walk_style(lvl) if _menu_music() == "menu" else "menu"
	if phase == "freedom":
		return Music.walk_style(lvl)
	# a dare on offer: its tune, ready for when she takes it
	if challenge != null and challenge.phase == "offer" and is_instance_valid(challenge_giver):
		return challenge_giver.tune()
	return "freedom" if phase != "home" else ""


func _input(event: InputEvent) -> void:
	# the prompts follow whichever device the player last used; text set once
	# (the pause menu, a death card) is re-filled, and the title's is rebuilt
	if Prompts.note(event):
		Prompts.refresh()
		Tips.refill(self)
		if started:
			_update_hud()
			if tutorial_mode:
				TutorialSteps.update_card(self)
		if menu_screen != null:
			menu_screen.queue_redraw()
		if settings_panel != null and settings_panel.visible:
			settings_panel.queue_redraw()
		queue_redraw()
	if (in_controls or in_settings) and Game.rebind_step >= 0:
		MenuFlow.rebind_input(self, event)


func _setup_input() -> void:
	if InputMap.has_action("plant"):
		return
	for act: String in Game.REBIND_ACTIONS:
		InputMap.add_action(act)
	Game.apply_control_layout()


func _apply_corridor() -> void:
	LevelBuild.apply_corridor(self)


func _build_level_data() -> void:
	LevelBuild.build_level_data(self)


# The straight streets paved in panots de flor over main's slabs
# (world/panot.gd), each with the ink of its grooves and the shine of its
# crowns: a walk at night presses its flowers darker, the lamps do the rest.
const PANOT_WALKS := {
	"gracia": [Color(0.04, 0.03, 0.05, 0.12), Color(1.0, 0.95, 0.86, 0.07)],
}


func _draw_paving(vt: float, vb: float, base: Color) -> void:
	# A single flat fill with a seam line every 150px was the main reason the
	# ground read as a colour swatch. Real paving has JOINTS and every slab
	# has slightly different tone, which together give the eye a sense of
	# scale and of a surface. Slab size and bond pattern change per level, so
	# the alley's small setts do not look like the concourse's big tiles.
	var sw := 96.0     # slab width
	var sh := 112.0    # slab height
	var stagger := 0.5 # brick-bond offset per row
	var joint := Color(0.0, 0.0, 0.0, 0.10)
	match lvl:
		"oldtown", "spook":
			# setts, but not SO fine that the slab count doubles the frame's
			# draw cost - measured at 46x40 they alone pushed this walk to
			# 1.3ms of world draw. Still visibly smaller than the boulevard's.
			sw = 64.0
			sh = 56.0
			stagger = 0.5
		"rain", "gracia":
			# laid square under the panots (El Diluvi's are its own
			# draw_over_walkway, the rest PANOT_WALKS), two to a slab each
			# way, so the slabs' tone and the tiles' joints agree (Panot.FLOR)
			sw = 80.0
			sh = 80.0
			stagger = 0.0
		"station":
			sw = 132.0   # big polished tiles, laid square
			sh = 132.0
			stagger = 0.0
			joint = Color(0.0, 0.0, 0.0, 0.07)
		"market":
			sw = 84.0
			sh = 96.0
		"site", "scrap":
			return       # broken ground: no paving pattern at all
		"park", "trail", "barri", "boars":
			return       # dirt and gravel, not slabs
	var row := int(floorf(vt / sh)) - 1
	var y := float(row) * sh
	while y < vb + sh:
		var off := fmod(absf(float(row)) * stagger, 1.0) * sw
		var x := sw_l - sw + off
		while x < sw_r:
			var x0 := maxf(x, sw_l)
			var x1 := minf(x + sw - 2.0, sw_r)
			if x1 > x0:
				# a stable per-slab tone wobble, hashed from the grid position
				var h := fmod(absf(sin(float(row) * 12.9898 + floorf(x / sw) * 78.233) * 43758.5453), 1.0)
				var slab := base.lightened((h - 0.5) * 0.09) if h > 0.5 else base.darkened((0.5 - h) * 0.10)
				_wc.draw_rect(Rect2(x0, y, x1 - x0, sh - 2.0), slab)
			x += sw
		# the joints: a dark line, plus a light one below it so the slab edge
		# catches the light like a real chamfer
		_wc.draw_line(Vector2(sw_l, y), Vector2(sw_r, y), joint, 2.0)
		_wc.draw_line(Vector2(sw_l, y + 2.0), Vector2(sw_r, y + 2.0), Color(1, 1, 1, 0.045), 1.5)
		var vx := sw_l - sw + off
		while vx < sw_r:
			if vx > sw_l and vx < sw_r:
				_wc.draw_line(Vector2(vx, y), Vector2(vx, y + sh - 2.0), joint, 2.0)
			vx += sw
		row += 1
		y += sh


func _draw_edges(c: Object, vt: float, vb: float) -> void:
	# What flanks the corridor is what actually gives a walk its identity:
	# shopfronts say boulevard, stone walls say medieval alley, chain-link
	# says scrapyard. Drawn as repeating modules down the walk and culled to
	# the view, on both verges, facing inward.
	if walk_mod != null and walk_mod.has_method("draw_edge_layer"):
		# the walk's own ground, sidewalks and blocks, in its module
		walk_mod.draw_edge_layer(self, c, vt, vb)
		return
	var mod := 220.0                     # height of one facade module
	var depth := 78.0                    # how far the detailed frontage juts
	# Built-up walks fill everything past the building line with masonry, so
	# no stray grass shows past the buildings - a big part of why an alley
	# feels enclosed. Green walks (park, trail) keep their verge and crowd
	# the path with foliage instead. The line is main.frontage(y): the paving
	# edge plus the walk's strip, and it follows the path where it bends, so
	# everything here is drawn in horizontal slices at that slice's line.
	if built:
		var base := _edge_base_color()
		var far := 520.0
		var face := 22.0
		var cast := 38.0
		var slice := 55.0
		# El Gòtic's slices end exactly at the plaça's edge, so the last one
		# does not paint masonry over the square's bottom row of paving
		var phase := fposmod(GATE_Y - 30.0, slice) if lvl == "oldtown" or lvl == "neteja" else 0.0
		var sy := floorf((vt - 320.0 - phase) / slice) * slice + phase
		while sy < vb + 320.0:
			# past the gate the off-leash space draws its own surroundings:
			# the street's buildings stop at the gate, not halfway across it
			if sy + slice <= GATE_Y - 30.0:
				sy += slice
				continue
			# the slice, split where the building line steps (building_line),
			# so each step's wall stands square
			var pa := sy
			while pa < sy + slice - 0.5:
				var pb := minf(sy + slice, (floorf(pa / EDGE_MOD) + 1.0) * EDGE_MOD) if _stepped_line() else sy + slice
				_edge_band(c, pa, pb - pa, base, far, face, cast)
				pa = pb
			sy += slice
	_draw_yards(c, vt, vb)
	if lvl == "oldtown" or lvl == "neteja":
		Walks.part("res://world/gotic.gd").draw_roofs(self, c, vt, vb)
	# the roof sits BACK from the kerb by the depth of the wall face drawn
	# above, otherwise the roof clutter would be painted over the wall
	var inset := 27.0 if built else 0.0
	var y := floorf((vt - mod) / mod) * mod
	while y < vb + mod:
		if y + mod * 0.5 < GATE_Y:
			y += mod
			continue
		for side in [-1.0, 1.0]:
			if lvl == "besos" and side > 0.0:
				continue
			var line: Vector2 = frontage(y + mod * 0.5) if built else Vector2(sw_l, sw_r)
			var inner: float = (line.x - inset) if side < 0.0 else (line.y + inset)
			var x0: float = inner - depth if side < 0.0 else inner
			# contiguous modules: gaps between them looked like missing wall
			var r := Rect2(x0, y, depth, mod)
			# a stable per-module variation without touching the global rng
			var k := int(absf(y) / mod) + (0 if side < 0.0 else 7)
			_edge_module_along(c, r, side, k, y, mod)
		y += mod


# One band of the building line from y = sy to sy + h, lo to hi px across
# from the line, which runs from x = xa at the top to xb at the bottom. On a
# straight walk it is exactly the rect it replaced.
func _edge_slab(c: Object, xa: float, xb: float, lo: float, hi: float, sy: float, h: float, col: Color) -> void:
	if c is ShapeBatch:
		(c as ShapeBatch).quad(Vector2(xa + lo, sy), Vector2(xa + hi, sy), Vector2(xb + hi, sy + h), Vector2(xb + lo, sy + h), col)
	else:
		c.draw_colored_polygon(PackedVector2Array([Vector2(xa + lo, sy), Vector2(xa + hi, sy),
			Vector2(xb + hi, sy + h), Vector2(xb + lo, sy + h)]), col)


# One band of the building line, y = sy to sy + h: the masonry behind it, the
# wall face, its cap, and the shadow it casts. The line is building_line at
# the band's top and bottom: where the street bends without steps, a strip
# from one to the other, so the walls follow it in a clean slant instead of
# stepping down in stairs.
func _edge_band(c: Object, sy: float, h: float, base: Color, far: float, face: float, cast: float) -> void:
	var fa := building_line(sy)
	var fb := building_line(sy + h - 0.01)
	var has_r := lvl != "besos"
	_edge_slab(c, fa.x, fb.x, -far, 0.0, sy, h, base)
	if has_r:
		_edge_slab(c, fa.y, fb.y, 0.0, far, sy, h, base)
	# Les Obres' line is a fence, not a building: no wall face, no cast
	if lvl == "site":
		return
	# Seen from directly overhead you do not see a facade at all - you
	# see the ROOF. The roof is inset from its footprint and the gap
	# becomes a visible WALL FACE, angled toward the viewer: dark at the
	# base, lighter up the wall, with a bright cap along the roof edge.
	for i in range(7):
		var t := float(i) / 6.0
		var lo := -face + face * t
		_edge_slab(c, fa.x, fb.x, lo, lo + face / 6.0 + 1.0, sy, h, base.darkened(0.52 - t * 0.34))
		if has_r:
			var hi := face - face * t
			_edge_slab(c, fa.y, fb.y, hi - face / 6.0 - 1.0, hi, sy, h, base.darkened(0.56 - t * 0.34))
	_edge_slab(c, fa.x, fb.x, -face - 5.0, -face, sy, h, base.lightened(0.30))
	if has_r:
		_edge_slab(c, fa.y, fb.y, face, face + 5.0, sy, h, base.lightened(0.24))
	# the light is up-and-left, so the LEFT block throws a shadow out
	# across the ground; the right block throws its own away from us
	for i in range(6):
		var t := float(i) / 5.0
		_edge_slab(c, fa.x, fb.x, 0.0, cast * (1.0 - t * 0.82), sy, h, Color(0.05, 0.04, 0.07, 0.055))
	if has_r:
		for i in range(3):
			var g := float(i) / 2.0
			_edge_slab(c, fa.y, fb.y, -11.0 * (1.0 - g), 0.0, sy, h, Color(0.05, 0.04, 0.07, 0.05))


# A roof module beside a bending street stands square, at the building line,
# which steps out with each module (building_line): laid at the street's
# middle, the paving cut its street side off on the diagonal. Between the
# kerb and the step is a front yard, paved like the street, walkable, the
# building line's wall along its back. A straight walk draws the module
# exactly as before.
func _edge_module_along(c: Object, r: Rect2, side: float, k: int, y: float, mod: float) -> void:
	if not _stepped_line():
		_draw_edge_module(c, r, side, k)
		return
	var inset := 27.0
	var bl := building_line(y + mod * 0.5)
	var lx: float = (bl.x - inset) if side < 0.0 else (bl.y + inset)
	var x0: float = lx - r.size.x if side < 0.0 else lx
	_draw_edge_module(c, Rect2(x0, r.position.y, r.size.x, r.size.y), side, k)


# The yards: from the street's own edge (frontage) out to the building line,
# in the ground the street side has there.
func _draw_yards(c: Object, vt: float, vb: float) -> void:
	if not _stepped_line():
		return
	var y := maxf(floorf((vt - 320.0) / EDGE_MOD) * EDGE_MOD, GATE_Y - 30.0)
	while y < vb + 320.0:
		# on the buildings' own grid, whatever row the gate starts it on
		var y1 := (floorf(y / EDGE_MOD) + 1.0) * EDGE_MOD
		var bl := building_line((y + y1) * 0.5)
		for side: float in [-1.0, 1.0]:
			if lvl == "besos" and side > 0.0:
				continue
			var kind := strip_kind_l if side < 0.0 else strip_kind_r
			var col := walkway_col()
			if kind == "grass":
				col = grass_col()
			elif lvl == "site":
				col = Walks.of("site").YARD     # past the fence is the works, not pavement
			elif kind != "none":
				col = STRIP_SIDEWALK
			var pts := PackedVector2Array()
			var back: float = bl.x if side < 0.0 else bl.y
			for i in range(EDGE_SAMPLES + 1):
				var sy := lerpf(y, y1, float(i) / float(EDGE_SAMPLES))
				var f := frontage(sy)
				pts.append(Vector2(f.x if side < 0.0 else f.y, sy))
			if absf(back - pts[0].x) < 0.5 and absf(back - pts[EDGE_SAMPLES].x) < 0.5:
				continue
			pts.append(Vector2(back, y1))
			pts.append(Vector2(back, y))
			c.draw_colored_polygon(pts, col)
		# the end wall of a building standing forward of the next: its shadow
		# lying across the yard, a few steps of soft dark
		if lvl == "site":
			y = y1
			continue          # a fence casts none
		var nb := building_line(y1 + 0.01)
		for side: float in [-1.0, 1.0]:
			if lvl == "besos" and side > 0.0:
				continue
			var here: float = bl.x if side < 0.0 else bl.y
			var next: float = nb.x if side < 0.0 else nb.y
			if absf(here - next) < 1.0:
				continue
			var fwd: bool = (here > next) if side < 0.0 else (here < next)
			var x_a := minf(here, next)
			var w := absf(here - next)
			for i in range(4):
				var t := float(i) / 3.0
				var d := 14.0 * (1.0 - t * 0.75)
				var r := Rect2(x_a, y1, w, d) if fwd else Rect2(x_a, y1 - d, w, d)
				c.draw_rect(r, Color(0.05, 0.04, 0.07, 0.07))
		y = y1


# Where a built walk's buildings stand: the street's edge (frontage) where it
# runs straight, and where it bends, stepped out module by module to the
# street's outermost point across that module, so the buildings stay square
# and the street never cuts a corner off one. The wall's collision follows it
# too (level_build), so the step's front yard is somewhere she can go. Walks
# that draw their own edges keep their line at the frontage.
const EDGE_MOD := 220.0
const EDGE_SAMPLES := 8
var _bl_cache := {}


func _stepped_line() -> bool:
	return built and not detour_active and not (walk_mod != null and walk_mod.has_method("draw_edge_layer"))


func building_line(y: float) -> Vector2:
	if not _stepped_line():
		return frontage(y)
	var i := int(floorf(y / EDGE_MOD))
	var got: Variant = _bl_cache.get(i)
	if got != null:
		return got
	var y0 := float(i) * EDGE_MOD
	var out := Vector2(INF, -INF)
	for k in range(EDGE_SAMPLES + 1):
		var f := frontage(maxf(y0 + EDGE_MOD * float(k) / float(EDGE_SAMPLES), GATE_Y + 1.0))
		out.x = minf(out.x, f.x)
		out.y = maxf(out.y, f.y)
	_bl_cache[i] = out
	return out


func draw_edges_onto(b: ShapeBatch, vt: float, vb: float) -> void:
	# called by the edge layer, which decides WHEN rather than what. Through a
	# ShapeBatch: the modules alternate rects, lines and discs, and every
	# switch was a new draw call (316 of street's 781 a frame).
	_draw_edges(b, vt, vb)


func _edge_base_color() -> Color:
	match lvl:
		"oldtown", "spook": return Color(0.36, 0.33, 0.30)   # old stone
		"neteja": return Color(0.40, 0.32, 0.28)             # warm stone, dawn
		"gracia": return Color(0.42, 0.34, 0.29)             # the vila's warm render
		"cremada": return Color(0.40, 0.33, 0.30)            # Badalona's old town at night
		"aeroport": return Color(0.85, 0.88, 0.91)           # Terminal 1 polished tile
		"montserrat": return Color(0.72, 0.65, 0.55)         # Montserrat conglomerate rock
		"molina": return Color(0.80, 0.85, 0.94)             # La Molina's snowbanks
		"besos": return Color(0.58, 0.56, 0.52)              # the concrete flood wall
		"station": return Color(0.48, 0.48, 0.52)            # tiled interior
		"site": return Walks.of("site").YARD                            # the works compound
		"scrap": return Color(0.26, 0.25, 0.24)              # yard beyond the fence
		"market": return Color(0.44, 0.38, 0.34)
		_: return Color(0.38, 0.35, 0.37)                    # city block


func _draw_doorway(c: Object, inner_x: float, side: float, y: float, wall: Color) -> void:
	# A door from directly above is genuinely hard: the leaf is vertical, so
	# there is nothing to see. What you DO see is a recess in the wall, a
	# threshold sticking out onto the pavement, and the lintel's shadow lying
	# across it - and that shadow is the whole trick. Drawn as a grey
	# rectangle it read as a doormat someone had left in the street, which is
	# exactly what it looked like.
	var into: float = side           # away from the pavement, into the building
	var street: float = -side        # toward the pavement
	var jamb := wall.darkened(0.30)
	# the reveal: the wall thickness the door is set back into
	c.draw_rect(Rect2(minf(inner_x, inner_x + into * 22.0),
		y - 18.0, 22.0, 36.0), jamb)
	# the leaf, foreshortened into a dark band, with a warm line of light
	# escaping under it
	var leaf_x: float = inner_x + into * 15.0
	c.draw_rect(Rect2(minf(leaf_x, leaf_x + into * 7.0), y - 15.0, 7.0, 30.0),
		Color(0.16, 0.12, 0.10))
	c.draw_rect(Rect2(minf(leaf_x, leaf_x + into * 7.0), y - 15.0, 2.0, 30.0),
		Color(0.30, 0.23, 0.18))
	c.draw_circle(Vector2(leaf_x + into * 3.0, y + 7.0), 1.6, Color(0.80, 0.70, 0.42))
	# the threshold, projecting onto the pavement, with a nosing on its edge
	var t_out: float = inner_x + street * 13.0
	c.draw_rect(Rect2(minf(inner_x, t_out), y - 16.0, 13.0, 32.0), Color(0.60, 0.57, 0.52))
	c.draw_rect(Rect2(t_out - (2.0 if street > 0.0 else 0.0), y - 16.0, 2.0, 32.0),
		Color(0.72, 0.69, 0.63))
	# the lintel shadow: deepest against the wall, fading out over the step
	for i in range(4):
		var f := float(i) / 3.0
		var sx: float = inner_x + street * (2.0 + f * 16.0)
		c.draw_rect(Rect2(minf(sx, sx + street * 5.0), y - 16.0, 5.0, 32.0),
			Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.30 * (1.0 - f)))


# La Neteja's open shops (systems/neteja.gd); tests ask main
func _neteja_open_shop(y: float, side: float) -> bool:
	return Walks.of("neteja").open_shop(y, side)


func _draw_edge_module(c: Object, r: Rect2, side: float, k: int) -> void:
	var inner_x: float = r.end.x if side < 0.0 else r.position.x
	var lit := fmod(float(k) * 0.37, 1.0)
	# Roofscape, not facades: from overhead the readable features are roof
	# material, chimneys, vents, skylights and plant - plus the things that
	# genuinely project over the pavement (awnings) and the things that sit
	# in the ground plane (doorsteps).
	var style := lvl
	if lvl == "guell":
		style = "guell"
	elif lvl == "boars":
		style = "trail"      # the same Collserola wood as El Bosc
	elif lvl == "gracia" or lvl == "cremada":
		style = "oldtown"    # the vila's low tiled houses; Carrer del Mar's
	if lvl == "market":
		# inside the hall the edge is the hall's own roof; outside it, the city's
		var in_hall: bool = r.position.y < LevelBuild.MERCAT_ARCH_Y and r.end.y > LevelBuild.MERCAT_DOOR_Y
		style = "hall" if in_hall else "oldtown"
	match style:
		"besos":
			Walks.of("besos").draw_wall_module(self, c, r, k, inner_x)
		"neteja":
			Walks.of("neteja").draw_module(self, c, r, side, k, inner_x)
		"guell":
			# beyond the terrace wall, the park's garden on the hillside: dry
			# ground, stone pines and carobs, agaves, all of it out to the frame
			var gx: float = r.position.x - 640.0 if side < 0.0 else r.end.x
			c.draw_rect(Rect2(gx, r.position.y, 640.0, r.size.y), Walks.of("guell").HILL_SCRUB)
			for gi in range(14):
				var gh := fmod(absf(sin(float(k * 11 + gi) * 12.9898) * 43758.5453), 1.0)
				var gp := Vector2(gx + 30.0 + fmod(float(gi) * 97.0 + gh * 60.0, 580.0), r.position.y + fmod(float(gi) * 61.0 + gh * 40.0, r.size.y))
				if gi % 3 == 2:
					for f in range(7):
						c.draw_line(gp, gp + Vector2.from_angle(float(f) * TAU / 7.0 + gh) * 15.0, Color(0.44, 0.58, 0.54), 4.0)
					continue
				# whole within its own module: the next one's ground cut it in half
				var gr := 26.0 + gh * 18.0
				gp.y = clampf(gp.y, r.position.y + gr + 2.0, r.end.y - gr - 2.0)
				Woods.crown(c, Woods.K.PINE if gi % 3 == 0 else Woods.K.OLIVE, gp, gr, k * 11 + gi)
			# rubble-stone terrace walls, the stones laid rough, and the
			# planting along the top: palms and agaves
			var stone := Color(0.56, 0.48, 0.38).lightened(lit * 0.08)
			c.draw_rect(r, stone)
			for si in range(14):
				var sp := r.position + Vector2(fmod(float(si) * 53.0 + float(k) * 17.0, r.size.x),
					fmod(float(si) * 31.0 + float(k) * 41.0, r.size.y))
				c.draw_circle(sp, 9.0 + float(si % 3) * 4.0, stone.darkened(0.12) if si % 2 == 0 else stone.lightened(0.08))
			c.draw_line(Vector2(inner_x + side * 3.0, r.position.y), Vector2(inner_x + side * 3.0, r.end.y),
				Color(0.40, 0.33, 0.26), 6.0)
			var palm := Vector2(inner_x + side * 60.0, r.position.y + 70.0 + float(k % 3) * 30.0)
			for f in range(8):
				var fd := Vector2.from_angle(float(f) * TAU / 8.0 + float(k))
				c.draw_line(palm, palm + fd * 34.0, Color(0.30, 0.48, 0.24), 5.0)
			c.draw_circle(palm, 6.0, Color(0.46, 0.36, 0.24))
			var ag := Vector2(inner_x + side * 34.0, r.position.y + 170.0)
			for f in range(6):
				c.draw_line(ag, ag + Vector2.from_angle(float(f) * TAU / 6.0 + 0.3) * 18.0, Color(0.42, 0.56, 0.52), 4.0)
		"hall":
			# the market hall's roof: glazing between red iron trusses, and a
			# glow of the stalls' light coming up through it
			var glass := Color(0.60, 0.66, 0.66).lightened(lit * 0.06)
			c.draw_rect(r, glass)
			var ty := r.position.y
			while ty < r.end.y:
				c.draw_line(Vector2(r.position.x, ty), Vector2(r.end.x, ty), Color(0.56, 0.20, 0.16), 5.0)
				c.draw_line(Vector2(r.position.x, ty + 5.0), Vector2(r.end.x, ty + 5.0), Color(0.80, 0.86, 0.86, 0.45), 1.5)
				ty += 48.0
			var spine := r.get_center().x
			c.draw_line(Vector2(spine, r.position.y), Vector2(spine, r.end.y), Color(0.50, 0.18, 0.14), 7.0)
			c.draw_line(Vector2(inner_x + side * 4.0, r.position.y), Vector2(inner_x + side * 4.0, r.end.y),
				Color(0.40, 0.34, 0.30), 8.0)
		"oldtown", "spook":
			# terracotta pantiles running in courses, with chimney stacks
			var tile := Color(0.55, 0.31, 0.22).lightened(lit * 0.10)
			c.draw_rect(r, tile)
			var course := r.position.y
			while course < r.end.y:
				c.draw_line(Vector2(r.position.x, course), Vector2(r.end.x, course), tile.darkened(0.22), 2.0)
				course += 13.0
			# ridge line along the outer edge
			var ridge_x: float = r.position.x + 6.0 if side < 0.0 else r.end.x - 6.0
			c.draw_line(Vector2(ridge_x, r.position.y), Vector2(ridge_x, r.end.y), tile.lightened(0.26), 5.0)
			# a chimney with its own little shadow
			if k % 2 == 0:
				var cp := Vector2(inner_x + side * 46.0, r.position.y + 64.0)
				c.draw_rect(Rect2(cp.x - 8.0, cp.y - 9.0, 16.0, 18.0), Color(0.40, 0.24, 0.19))
				c.draw_rect(Rect2(cp.x - 8.0, cp.y - 9.0, 16.0, 5.0), Color(0.30, 0.19, 0.16))
				c.draw_rect(Rect2(cp.x + 8.0, cp.y - 5.0, 7.0, 18.0), Color(0.05, 0.04, 0.07, 0.22))
			_draw_doorway(c, inner_x, side, r.position.y + 156.0, tile)
			# and the roofs behind the first row (Gotic and the market draw theirs)
			if lvl == "gracia" or lvl == "cremada" or lvl == "spook":
				_city_module(c, inner_x + side * 80.0, side, r)
		"trail", "park":
			# dense undergrowth and trunks crowding the path
			for b in range(4):
				var by := r.position.y + 26.0 + b * 52.0
				var bx := inner_x + side * (14.0 + float((k + b) % 3) * 13.0)
				c.draw_circle(Vector2(bx, by), 21.0 + float((k + b) % 4) * 4.0, Color(0.19, 0.31, 0.20))
				c.draw_circle(Vector2(bx - side * 5.0, by - 5.0), 12.0, Color(0.24, 0.38, 0.24))
			var trunk_x := inner_x + side * 44.0
			c.draw_circle(Vector2(trunk_x, r.get_center().y), 9.0, Color(0.32, 0.25, 0.18))
		"station":
			# a glazed platform canopy: steel frame, dusty glass panels, and
			# the light that leaks through it onto the concourse
			Walks.of("station").draw_tracks(c, r, side)
			var glass := Color(0.52, 0.58, 0.62).lightened(lit * 0.07)
			c.draw_rect(r, glass)
			var pane_y := r.position.y
			while pane_y < r.end.y:
				c.draw_line(Vector2(r.position.x, pane_y), Vector2(r.end.x, pane_y), Color(0.36, 0.38, 0.42), 3.0)
				c.draw_line(Vector2(r.position.x, pane_y + 4.0), Vector2(r.end.x, pane_y + 4.0), Color(0.68, 0.74, 0.78, 0.5), 1.5)
				pane_y += 36.0
			# the spine truss running the length of the canopy
			var spine_x := r.get_center().x
			c.draw_line(Vector2(spine_x, r.position.y), Vector2(spine_x, r.end.y), Color(0.33, 0.35, 0.39), 6.0)
		"site":
			# the works compound behind the Heras fence (world/obres.gd)
			Walks.of("site").draw_yard_module(self, c, r, side, k)
		"rain":
			_city_module(c, inner_x, side, r)
			_draw_edge_awning(c, r, side, k, inner_x)
			_draw_doorway(c, inner_x, side, r.position.y + 168.0, Color(0.48, 0.30, 0.22))
		"scrap":
			# corrugated shed roofs, rusting, with junk heaps between them
			Walks.of("scrap").draw_wreck_rows(c, r, side, k)
			var iron := Color(0.40, 0.38, 0.35).lightened(lit * 0.09)
			c.draw_rect(r, iron)
			var rib := r.position.x
			while rib < r.end.x:
				c.draw_line(Vector2(rib, r.position.y), Vector2(rib, r.end.y), iron.darkened(0.22), 2.0)
				c.draw_line(Vector2(rib + 4.0, r.position.y), Vector2(rib + 4.0, r.end.y), iron.lightened(0.16), 1.5)
				rib += 11.0
			# rust streaking down from the ridge, every roof its own
			Walks.of("scrap").draw_roof_rust(c, r, inner_x, side, k)
			# the fence line at the kerb, seen from above as posts and wire
			var fx: float = inner_x + side * 5.0
			c.draw_line(Vector2(fx, r.position.y), Vector2(fx, r.end.y), Color(0.55, 0.57, 0.58, 0.7), 2.0)
			for d in range(5):
				c.draw_circle(Vector2(fx, r.position.y + float(d) * 46.0), 3.0, Color(0.42, 0.44, 0.45))
		_:
			# the city's own rooftops, out to the edge of the screen
			_city_module(c, inner_x, side, r)
			_draw_edge_awning(c, r, side, k, inner_x)
			_draw_doorway(c, inner_x, side, r.position.y + 168.0, Color(0.50, 0.42, 0.36))


func _city_module(c: Object, inner_x: float, side: float, r: Rect2) -> void:
	var b: ShapeBatch = c if c is ShapeBatch else ShapeBatch.new(c)
	CityRoofs.kept_module(b, inner_x, side, 520.0, r.position.y, r.end.y, int(absf(r.position.y) / 220.0) * 2 + (1 if side > 0.0 else 0))
	if not (c is ShapeBatch):
		b.flush()


# the awning: projects over the pavement, so it reads correctly from
# overhead, and throws a shadow onto the paving below it
func _draw_edge_awning(c: Object, r: Rect2, side: float, k: int, inner_x: float) -> void:
	if k % 2 != 0:
		return
	var ac := Color(0.72, 0.3, 0.28) if k % 4 == 0 else Color(0.28, 0.42, 0.55)
	var aw_x: float = inner_x if side < 0.0 else inner_x - 34.0
	c.draw_rect(Rect2(aw_x, r.position.y + 44.0, 34.0, 76.0), Color(0.05, 0.04, 0.07, 0.16))
	c.draw_rect(Rect2(aw_x, r.position.y + 40.0, 30.0, 72.0), ac)
	for st in range(4):
		c.draw_line(Vector2(aw_x + 7.0 * float(st), r.position.y + 40.0),
			Vector2(aw_x + 7.0 * float(st), r.position.y + 112.0), ac.lightened(0.30), 3.0)


func _build_verge() -> void:
	LevelBuild.build_verge(self)


func draw_verge_onto(c: Object, vt: float, vb: float) -> void:
	# On the cached edge canvas, NOT the per-frame world draw. A lawn does not
	# move, and the edge treatment was already more than half the frame once
	# before it was moved off it (see edgelayer.gd) - putting picnics into the
	# 30-times-a-second draw is exactly how a walk starts to stutter.
	_draw_grass_detail(c, vt, vb)
	# a wood beside the walk (world/woods.gd)
	if walk_mod != null and walk_mod.has_method("draw_wood_layer"):
		walk_mod.draw_wood_layer(self, c, vt, vb)
	# Les Obres' Heras fence stands on the building line, so it goes on this
	# canvas, above the sidewalk its feet and shadow lie on
	if lvl == "site":
		Walks.of("site").draw_fence(self, c, vt, vb)
	for it: Dictionary in verge_items:
		var p: Vector2 = it["pos"]
		if p.y < vt - 160.0 or p.y > vb + 160.0:
			continue
		match String(it["kind"]):
			"picnic":
				_draw_picnic(c, p)
			"stump":
				_draw_stump(c, p)
			"bush":
				_draw_verge_bush(c, p)


# GRASS THAT READS AS GRASS: tufts in two greens, now and then a seed head or
# a flower, on a jittered grid wherever surface_at() says grass - so it can
# never disagree with the handling. Drawn on the cached verge canvas: a redraw
# every 150px of camera, never a frame. Positions are hashed from the grid
# cell, never from the RNG, so the same lawn grows the same way every walk.
const GRASS_STEP := 34.0


static func _cell01(x: float, y: float) -> float:
	var n := sin(x * 12.9898 + y * 78.233) * 43758.5453
	return n - floorf(n)


func _grass_blocked(p: Vector2) -> bool:
	if built:
		# past the building line are roofs, which the edge layer draws
		var f := building_line(p.y)
		if p.x < f.x or p.x > f.y:
			return true
	if walk_mod != null and walk_mod.has_method("grass_blocked") and walk_mod.grass_blocked(self, p):
		return true
	# the tutorial's lessons sit on El Barri's square, whatever walk is loaded
	if tutorial_mode and Walks.of("barri").grass_blocked(self, p):
		return true
	for r: Rect2 in solid_rects:
		if r.grow(6.0).has_point(p):
			return true
	# the brink lesson's pond is water, banks included: no grass grows on it
	if tutorial_mode and LevelBuild.tutorial_pond(self).grow(14.0).has_point(p):
		return true
	for it: Dictionary in verge_items:
		if p.distance_to(it["pos"]) < 52.0:
			return true
	return false


# The cells of a grass row that grow, by the row's y: which cells pass
# surface_at and _grass_blocked was 7-24 ms of every verge redraw (the drawing
# itself a fraction of that), for an answer that only changes with the ground.
# Kept until the ground's runtime parts change (_grass_ground_key): a detour,
# or a zone, patch, solid or verge item added mid-walk (the horses' droppings).
var _grass_rows := {}
var _grass_key := []
# each row's tufts as triangles, built once and re-appended to the verge batch
var _grass_geo := {}


func _grass_ground_key() -> Array:
	return [detour_active, tutorial_mode, water.size(), patches.size(),
		substance_zones.size(), solid_rects.size(), verge_items.size()]


func grass_row(y: float) -> PackedFloat32Array:
	var key := _grass_ground_key()
	if key != _grass_key:
		_grass_key = key
		_grass_rows.clear()
		_grass_geo.clear()
	var xs: Variant = _grass_rows.get(y)
	if xs != null:
		return xs
	var row := PackedFloat32Array()
	var x := -200.0
	while x < 1480.0:
		var p := _grass_spot(x, y, _cell01(x, y))
		if p.y > GATE_Y and surface_at(p) == Surfaces.S.GRASS and not _grass_blocked(p):
			row.append(x)
		x += GRASS_STEP
	_grass_rows[y] = row
	return row


func _draw_grass_detail(c: Object, vt: float, vb: float) -> void:
	var y := floorf((vt - 40.0) / GRASS_STEP) * GRASS_STEP
	var own_verge := walk_mod != null and walk_mod.has_method("draw_verge")
	while y < vb + 40.0:
		var xs := grass_row(y)
		if own_verge:
			for x: float in xs:
				var h := _cell01(x, y)
				# the scrapyard: oily gravel along the fences, the odd weed, never a lawn
				var p := _grass_spot(x, y, h)
				walk_mod.draw_verge(self, c, p, h)
		elif c is ShapeBatch:
			var geo: ShapeBatch = _grass_geo.get(y)
			if geo == null:
				geo = ShapeBatch.new()
				geo.lod = (c as ShapeBatch).lod
				_draw_grass_tufts(geo, y, xs)
				_grass_geo[y] = geo
			geo.append_to(c)
		else:
			_draw_grass_tufts(c, y, xs)
		y += GRASS_STEP


func _grass_spot(x: float, y: float, h: float) -> Vector2:
	return Vector2(x + (h - 0.5) * GRASS_STEP * 0.9, y + (fmod(h * 7.13, 1.0) - 0.5) * GRASS_STEP * 0.9)


func _draw_grass_tufts(c: Object, y: float, xs: PackedFloat32Array) -> void:
	var dark := Color(0.16, 0.30, 0.16, 0.55)
	var lite := Color(0.50, 0.66, 0.36, 0.55)
	var seedc := Color(0.86, 0.82, 0.62, 0.7)
	var forest := lvl == "trail" or lvl == "boars"
	if forest:
		# the forest floor: browner, and no meadow flowers under the trees
		dark = Color(0.14, 0.22, 0.12, 0.6)
		lite = Color(0.42, 0.50, 0.26, 0.5)
	var flowers := [Color(0.97, 0.96, 0.92), Color(0.98, 0.84, 0.30), Color(0.86, 0.48, 0.70)]
	for x: float in xs:
		var h := _cell01(x, y)
		var p := _grass_spot(x, y, h)
		var lean := (h - 0.5) * 0.8
		for bl in range(3):
			var a := -PI * 0.5 + lean + (float(bl) - 1.0) * 0.45
			var foot := p + Vector2((float(bl) - 1.0) * 1.6, 0.0)
			var ln := 5.0 + fmod(h * 13.0 + float(bl), 1.0) * 3.5
			c.draw_line(foot, foot + Vector2.from_angle(a) * ln, lite if bl == 1 else dark, 1.6)
		var kind := int(h * 1000.0) % 29
		if forest and kind < 12:
			# ferns, and leaves come down off the trees
			if kind < 7:
				for fr in range(5):
					var fa := -PI * 0.5 + (float(fr) - 2.0) * 0.55 + lean
					c.draw_line(p, p + Vector2.from_angle(fa) * (9.0 + float(fr % 2) * 3.0), Color(0.26, 0.42, 0.20, 0.8), 2.0)
			else:
				c.draw_circle(p + Vector2(4.0, 2.0), 2.4, Color(0.62, 0.42, 0.18, 0.8))
				c.draw_circle(p + Vector2(-3.0, 4.0), 2.0, Color(0.52, 0.34, 0.14, 0.8))
		elif kind == 0 and not forest:
			var fc: Color = flowers[int(h * 97.0) % 3]
			for pe in range(4):
				c.draw_circle(p + Vector2(3.0, -7.0) + Vector2.from_angle(float(pe) * PI * 0.5) * 1.8, 1.4, fc)
			c.draw_circle(p + Vector2(3.0, -7.0), 1.0, Color(0.95, 0.72, 0.20))
		elif kind < 4:
			c.draw_line(p, p + Vector2(lean * 4.0, -11.0), dark, 1.0)
			c.draw_circle(p + Vector2(lean * 4.0, -11.5), 1.6, seedc)


const PICNIC_SEATS: Array[Vector2] = [Vector2(-30.0, -22.0), Vector2(32.0, -18.0), Vector2(6.0, 26.0)]


func _draw_picnic(c: Object, at: Vector2) -> void:
	# A blanket on the grass with people sitting round it, from above: the
	# blanket is the shape you read first, then heads. Same top-down anatomy as
	# everyone else in this game - a body disc and a head with hair on it.
	contact_shadow(c, at, 44.0, 6.0, 0.16)
	var cloth := Color(0.80, 0.28, 0.30) if int(at.y) % 3 == 0 else Color(0.36, 0.48, 0.68)
	c.draw_colored_polygon(
		PackedVector2Array([
			at + Vector2(-42.0, -30.0), at + Vector2(44.0, -34.0),
			at + Vector2(41.0, 33.0), at + Vector2(-45.0, 29.0),
		]), cloth)
	# a check pattern, which is what stops it reading as a flat red lozenge
	for i in range(1, 4):
		var f := float(i) / 4.0
		c.draw_line(at + Vector2(-43.0 + 86.0 * f, -32.0), at + Vector2(-44.0 + 86.0 * f, 31.0),
			cloth.lightened(0.22), 2.0)
		c.draw_line(at + Vector2(-43.0, -32.0 + 64.0 * f), at + Vector2(43.0, -33.0 + 64.0 * f),
			cloth.lightened(0.22), 2.0)
	# the spread: a basket and a couple of cups, which is the bit that smells
	c.draw_rect(Rect2(at.x - 9.0, at.y - 8.0, 20.0, 15.0), Color(0.62, 0.45, 0.24))
	c.draw_rect(Rect2(at.x - 9.0, at.y - 8.0, 20.0, 4.0), Color(0.74, 0.56, 0.32))
	for cup: Vector2 in [Vector2(20.0, 10.0), Vector2(-24.0, 6.0)]:
		c.draw_circle(at + cup, 4.0, Color(0.92, 0.90, 0.84))
	# two or three sitters round the edge, facing in
	var skins := [Color(0.88, 0.73, 0.58), Color(0.70, 0.54, 0.40), Color(0.94, 0.82, 0.70)]
	var shirts := [Color(0.42, 0.52, 0.44), Color(0.78, 0.72, 0.42), Color(0.50, 0.42, 0.60)]
	var seats := PICNIC_SEATS
	for i in range(3):
		var s: Vector2 = at + seats[i]
		var pic: ShapeBatch = c if c is ShapeBatch else ShapeBatch.new(c)
		NpcFigure.person(pic, s, at - s, i * 9 + int(absf(at.y)) % 7, -1.0, {"sit": true, "top": shirts[i], "skin": skins[i],
			"arms": NpcFigure.Arms.READY if i != 1 else NpcFigure.Arms.BEHIND})
		if pic != c:
			pic.flush()


func _draw_stump(c: Object, at: Vector2) -> void:
	# a sawn-off trunk: end grain in rings, and a real shadow so it has height
	cast_shadow(c, at, 17.0, 22.0, 0.20)
	c.draw_circle(at, 17.0, Color(0.44, 0.33, 0.22))
	c.draw_circle(at + Vector2(-2.0, -2.0), 14.0, Color(0.62, 0.49, 0.32))
	for r: float in [10.0, 6.0, 3.0]:
		c.draw_arc(at + Vector2(-2.0, -2.0), r, 0.0, TAU, 14, Color(0.48, 0.36, 0.23), 1.4)


func _draw_verge_bush(c: Object, at: Vector2) -> void:
	contact_shadow(c, at, 21.0, 14.0, 0.18)
	Woods.bush(c, at, 23.0, int(absf(at.y)))


func _scent_sources() -> Array:
	# cached: this allocates a dictionary per source and does a group query,
	# and it was being rebuilt on every single world redraw
	if _scent_cache_t > 0.0:
		return _scent_cache
	_scent_cache_t = 0.45
	_scent_cache = _build_scent_sources()
	return _scent_cache


func _build_scent_sources() -> Array:
	# Everything worth smelling, and what it smells LIKE. Colour carries the
	# meaning, so a nose-led player learns to read them: warm amber for food,
	# pale bone for something buried, pink for the cat, blue for a job to do,
	# and a sickly green for the chocolate she must NOT eat - smelling
	# wonderful and being bad for you is the whole joke of that level.
	var out: Array = []
	for pp in park_props:
		if String(pp.kind) == "dig" and not pp.done:
			out.append({"pos": pp.pos, "col": Color(0.94, 0.90, 0.76)})
	# the walk's buried finds: faint, each smelled only within her nose's reach
	out.append_array(BuriedFinds.scents(self))
	for k in kebabs:
		if not k.eaten:
			out.append({"pos": k.pos, "col": Color(1.0, 0.76, 0.36)})
	# somebody else's lunch, out on the grass. This is what makes
	# the verge worth the detour rather than just a nicer colour: the best
	# smell on the boulevard is well off the path, and grass carries it
	# further than pavement would (see surfaces.gd)
	for it: Dictionary in verge_items:
		if String(it["kind"]) == "picnic":
			out.append({"pos": it["pos"], "col": Color(1.0, 0.82, 0.44)})
	for c in candy:
		if not c.eaten:
			out.append({"pos": c.pos, "col": Color(0.55, 0.85, 0.45)})
	if not prize_taken and prize_pos.x < INF:
		out.append({"pos": prize_pos, "col": Color(1.0, 0.86, 0.42)})
	if not jamon_found and jamon_pos.x < INF:
		out.append({"pos": jamon_pos, "col": Color(1.0, 0.78, 0.28)})
	for l: Dictionary in word_letters:
		if not bool(l.collected):
			out.append({"pos": l.pos, "col": Color(1.0, 0.88, 0.28)})
	if carry_state == 0 and carry_pickup.x < INF:
		out.append({"pos": carry_pickup, "col": Color(0.62, 0.82, 1.0)})
	elif carry_state == 1 and carry_drop.x < INF:
		out.append({"pos": carry_drop, "col": Color(0.62, 0.82, 1.0)})
	for tf in get_tree().get_nodes_in_group("tofu"):
		out.append({"pos": tf.global_position, "col": Color(1.0, 0.66, 0.80)})
	if furgoneta.x < INF and not furgoneta_sniffed:
		out.append({"pos": furgoneta, "col": Color(0.98, 0.82, 0.45)})
	# another dog's mark: a pale, unmistakable yellow-green
	for nm in npc_marks:
		if not bool(nm.sniffed):
			out.append({"pos": nm.pos, "col": Color(0.86, 0.88, 0.42)})
	return out


func _draw_scents() -> void:
	# THE NOSE. A dog's strongest sense, so it gets to be a real one rather
	# than a marker on a map: scent drifts off a source toward her, thickening
	# as she nears it, and she can sense things far outside what she can see -
	# which is what makes wandering off the direct line pay.
	#
	# The clever bit, and the reason this needs no extra button (so it works
	# the same on keyboard, pad and touch): her nose REACHES FURTHER THE
	# SLOWER SHE GOES. Barrel along and you smell almost nothing; drop to an
	# amble and the whole street opens up. Being a dog rewards taking your
	# time, which is rather the point of a walk.
	var speed := dog.velocity.length()
	var reach: float = lerpf(SCENT_REACH_MAX, SCENT_REACH_MIN, clampf(speed / 300.0, 0.0, 1.0))
	# and the mood closes the nose down on top of that. This is the sharpest
	# thing a mood does: frightened, the street stops telling you anything, so
	# SCARED costs you the sense the whole game is built on. It only shortens
	# what you can PERCEIVE - nothing here changes what is actually findable,
	# so a mood makes a walk harder to read, never impossible to finish.
	if mood != null:
		reach *= mood.scent_mult()
	# ...and what she is standing on. Grass and mud hold a day's worth of
	# smell where pavement holds almost none and water holds none at all, so
	# stepping onto the verge opens the street up. This is the reward half of
	# the surface trade: grass costs a little speed and pays in nose.
	reach *= Surfaces.scent_mult(dog.surface)
	var t := AnimClock.msec() / 1000.0
	var shown := 0
	# every mote and bloom is one draw call (systems/shape_batch.gd)
	var puffs := ShapeBatch.new()
	if _wc != null:
		puffs.lod = _wc.lod
	for src in _scent_sources():
		if shown >= 6:
			break  # keep the draw cost bounded on busy walks
		var at: Vector2 = src.pos
		var to_dog := dog.global_position - at
		var d := to_dog.length()
		if d > reach or d < 6.0 or d > float(src.get("reach", INF)):
			continue
		shown += 1
		var near: float = 1.0 - d / reach          # 0 at the edge, 1 on top of it
		var col: Color = src.col
		var dir := to_dog / d
		# motes drift from the source toward her nose, so the trail reads as
		# something arriving rather than a line pointing at a waypoint
		var motes := 3 + int(near * 5.0)
		for i in range(motes):
			var f := fmod(t * 0.45 + float(i) / float(motes), 1.0)
			var along := at + dir * (d * f)
			# a lazy sideways wander, so it looks carried on the air
			var wob := dir.orthogonal() * sin(f * 7.0 + float(i) * 1.7 + at.x * 0.01) * (9.0 + near * 7.0)
			var a: float = (0.10 + near * 0.34) * (1.0 - f * 0.55)
			puffs.circle(along + wob, 2.0 + near * 2.4, Color(col.r, col.g, col.b, a))
		# right on top of it, a soft bloom so the last step is unmistakable
		if near > 0.62:
			puffs.circle(at, 15.0 + near * 9.0, Color(col.r, col.g, col.b, 0.07 * near))
	puffs.flush(self)


# --- one light for the whole game -------------------------------------
#
# Shadows were being written by hand at each prop, so some had one, some did
# not, and the ones that did disagreed about where the sun was - which is
# exactly what makes a scene look pasted together rather than lit. There is
# now ONE light, up and to the left, and every shadow in the game comes out
# of these two helpers.
#
# Height is the input, not offset: a snack sits on the pavement and barely
# has a shadow, a lamppost throws one several metres long. That difference
# is most of what tells the eye how tall something is in a top-down view.

const SHADOW_COL := Color(0.05, 0.05, 0.08)


func contact_shadow(c: Object, at: Vector2, r: float, h: float, a := 0.24) -> void:
	# for things that sit ON the ground: a squashed ellipse, pushed away from
	# the light by however tall the thing is
	var col := Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, a)
	if c is ShapeBatch:
		c.ellipse(at + Shade.light * h, r * 1.15, r * 0.5, col)
		return
	c.draw_set_transform(at + Shade.light * h, 0.0, Vector2(1.15, 0.5))
	c.draw_circle(Vector2.ZERO, r, col)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func cast_shadow(c: Object, at: Vector2, w: float, h: float, a := 0.20) -> void:
	# for uprights: a tapering shadow lying on the ground away from the light,
	# plus the darker patch where the object actually meets it
	var tip := at + Shade.light * h
	var side := Shade.SUN.orthogonal()
	c.draw_colored_polygon(
		PackedVector2Array([
			at + side * w, at - side * w,
			tip - side * w * 0.62, tip + side * w * 0.62,
		]),
		Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, a))
	var fcol := Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, a * 0.9)
	if c is ShapeBatch:
		c.ellipse(at + Shade.light * (w * 0.5), w * 1.15 * 1.2, w * 1.15 * 0.55, fcol)
	else:
		c.draw_set_transform(at + Shade.light * (w * 0.5), 0.0, Vector2(1.2, 0.55))
		c.draw_circle(Vector2.ZERO, w * 1.15, fcol)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# what of a broadleaf lies on the ground: the crown's shadow, thrown clear of
# the trunk so the tree stands up
func _broadleaf_ground(c: Object, p: Vector2, scale: float) -> void:
	var r := 34.0 * scale
	var col := Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.17)
	if c is ShapeBatch:
		c.ellipse(p + Shade.light * (46.0 * scale), r * 1.02 * 1.1, r * 1.02 * 0.55, col)
		return
	c.draw_set_transform(p + Shade.light * (46.0 * scale), 0.0, Vector2(1.1, 0.55))
	c.draw_circle(Vector2.ZERO, r * 1.02, col)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# the trunk: on the ground pass too, so a faded crown still stands on solid wood
func _broadleaf_trunk(b: Object, p: Vector2, scale: float) -> void:
	b.circle(p, 6.5 * scale, Color(0.22, 0.16, 0.11))
	b.circle(p + Vector2(-1, -1) * scale, 4.4 * scale, Color(0.36, 0.27, 0.18))


# an off-leash grove tree standing in a lawn, for a walk's draw_grove hook: the
# broadleaf's shadow and trunk, without the forest roots the shared grove runs
# toward the edge lines, which read in a lawn as sticks poking out of the crowns
func broadleaf_grove(c: Object, p: Vector2) -> void:
	_broadleaf_ground(c, p, 0.85)
	var b := ShapeBatch.new()
	_broadleaf_trunk(b, p, 0.85)
	b.flush(c)


# a broadleaf's crown, into a batch (the canopy layer draws it over everyone):
# green, and turning on La Castanyada
func _broadleaf_crown(crown: ShapeBatch, p: Vector2, scale: float) -> void:
	Woods.crown(crown, Woods.K.OAK if lvl == "spook" else Woods.K.TOWN, p, 34.0 * scale, int(absf(p.x) + absf(p.y)))


# El Barri's plane trees (TREE_PLANE): a London plane's bark flakes off in
# patches, cream and olive over grey, and its crown is broad and pale, the big
# lobed leaves catching the light in clumps
const PLANE_SCALE := 1.08
const PLANE_BARK: Array[Color] = [Color(0.78, 0.76, 0.62), Color(0.52, 0.54, 0.40), Color(0.64, 0.62, 0.56)]


func _plane_trunk(b: Object, p: Vector2) -> void:
	b.circle(p, 7.5, Color(0.40, 0.40, 0.34))
	b.circle(p + Vector2(-1.5, -1.5), 5.6, PLANE_BARK[2])
	b.circle(p + Vector2(-2.5, 0.5), 2.4, PLANE_BARK[0])
	b.circle(p + Vector2(1.8, -2.2), 2.0, PLANE_BARK[1])
	b.circle(p + Vector2(0.8, 2.4), 1.6, PLANE_BARK[0])


const ROOT_STEPS := 5


# El Bosc's ground: packed dark earth on the trail, leaf litter either side
const TRAIL_DIRT := Color(0.50, 0.41, 0.29)
const TRAIL_FLOOR := Color(0.25, 0.31, 0.19)
const TRAIL_LITTER: Array = [
	Color(0.36, 0.30, 0.17), Color(0.45, 0.33, 0.16), Color(0.21, 0.27, 0.16), Color(0.52, 0.40, 0.20),
]


# one root: thick at the trunk, bending as it goes and tapering into the earth
func _tree_root(b: ShapeBatch, p: Vector2, dir: Vector2, length: float, bend: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var spine := PackedVector2Array()
	for k in range(ROOT_STEPS + 1):
		var f := float(k) / float(ROOT_STEPS)
		var d := dir.rotated(bend * f)
		var at := p + d * length * f
		var half := lerpf(4.2, 0.5, f)
		left.append(at + d.orthogonal() * half)
		right.append(at - d.orthogonal() * half)
		spine.append(at + Vector2(-0.8, -0.8))
	right.reverse()
	left.append_array(right)
	b.polygon(left, Color(0.33, 0.25, 0.16))
	for k in range(ROOT_STEPS - 1):
		b.line(spine[k], spine[k + 1], Color(0.44, 0.35, 0.23, 1.0 - 0.7 * float(k) / float(ROOT_STEPS)), 1.4)


# what of a forest tree lies on the ground: roots out across the trail from a
# trunk at its edge, and the crown's shadow
func _forest_ground(c: Object, p: Vector2, i: int) -> void:
	# only along the trail: past the gate there is no trail edge to run out over,
	# and on open grass they were sticks poking out from under the crown
	var e := walk_edges(p.y)
	var edge_side := 0.0
	if p.y > GATE_Y and p.x < e.x + 50.0:
		edge_side = 1.0
	elif p.y > GATE_Y and p.x > e.y - 50.0:
		edge_side = -1.0
	if edge_side != 0.0:
		var b := ShapeBatch.new()
		for ri in range(3):
			var a := (float(ri) - 1.0) * 0.55 + (0.2 if i % 2 == 0 else -0.2)
			var bend := 0.5 if (i + ri) % 2 == 0 else -0.5
			_tree_root(b, p, Vector2(edge_side, 0.0).rotated(a), 38.0 + float((i + ri) % 3) * 12.0, bend)
		b.flush(c)
	if i % 3 == 1:
		_broadleaf_ground(c, p, 0.85)   # holm oak
		return
	c.draw_set_transform(p + Shade.light * 52.0, 0.0, Vector2(1.15, 0.55))
	c.draw_circle(Vector2.ZERO, 40.0, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.18))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _pine_trunk(b: Object, p: Vector2) -> void:
	b.circle(p, 6.0, Color(0.42, 0.22, 0.14))
	b.circle(p + Vector2(-1, -1), 3.6, Color(0.58, 0.33, 0.20))


# A waymarker post, where the town has hydrants: a squared timber post with
# the long-distance path's red-over-white bands. Marked posts go grey-brown.
func _draw_waymarker(c: Object, h: Dictionary) -> void:
	var hp: Vector2 = h.pos
	cast_shadow(c, hp, 7.0, 30.0)
	var wood := Color(0.47, 0.36, 0.24) if not h.done else Color(0.40, 0.36, 0.32)
	c.draw_rect(Rect2(hp.x - 7.0, hp.y - 7.0, 14.0, 14.0), wood.darkened(0.3))
	c.draw_rect(Rect2(hp.x - 6.0, hp.y - 6.0, 12.0, 12.0), wood)
	c.draw_rect(Rect2(hp.x - 6.0, hp.y - 6.0, 5.0, 12.0), wood.lightened(0.12))
	var band_a := 1.0 if not h.done else 0.35
	c.draw_rect(Rect2(hp.x - 6.0, hp.y - 4.0, 12.0, 3.0), Color(0.95, 0.94, 0.90, band_a))
	c.draw_rect(Rect2(hp.x - 6.0, hp.y - 1.0, 12.0, 3.0), Color(0.80, 0.16, 0.14, band_a))
	if not h.done and h.progress > 0.0:
		c.draw_arc(hp, 17.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)


# parked scooters, El Gotic's and La Neteja's: Vespas, nose up the alley.
# From above a Vespa is its bodywork: the round rear cowls wider than the
# saddle, a narrow floorboard, the curved leg shield, the mudguard over the
# front wheel and the handlebars with the headlamp in them.
const VESPA_COLS: Array[Color] = [Color(0.72, 0.16, 0.14), Color(0.90, 0.87, 0.78), Color(0.56, 0.76, 0.72)]


func _draw_scooters(b: ShapeBatch, vt: float, vb: float) -> void:
	for sc: Vector2 in scooters:
		if sc.y < vt - 60.0 or sc.y > vb + 60.0:
			continue
		var tipped: Vector2 = scooter_falls.get(sc, Vector2.ZERO)
		if tipped != Vector2.ZERO:
			var scale := Vector2(1.5, 0.88)
			b.draw_set_transform(sc + tipped * 8.0 - sc * scale, 0.0, scale)
		var c: Color = VESPA_COLS[int(absf(sc.y)) % 3]
		var lo := c.darkened(0.24)
		var hi := c.lightened(0.24)
		var tyre := Color(0.10, 0.10, 0.11)
		var chrome := Color(0.80, 0.82, 0.84)
		b.polygon(oval_pts(sc + Vector2(5.0, 8.0), 13.0, 29.0), Color(0, 0, 0, 0.2))
		# the wheels, showing only fore and aft of the bodywork
		b.rect(Rect2(sc.x - 3.0, sc.y - 32.0, 6.0, 12.0), tyre)
		b.rect(Rect2(sc.x - 3.0, sc.y + 18.0, 6.0, 10.0), tyre)
		# the rear: two side cowls, bulging past the saddle, lit on the left
		b.polygon(oval_pts(sc + Vector2(0.0, 11.0), 11.5, 14.5), lo)
		b.polygon(oval_pts(sc + Vector2(-0.8, 10.4), 10.4, 13.4), c)
		b.polygon(oval_pts(sc + Vector2(-6.0, 9.0), 3.0, 8.0), hi)
		# the floorboard and its rubber strips
		b.rect(Rect2(sc.x - 6.5, sc.y - 13.0, 13.0, 13.0), Color(0.30, 0.30, 0.32))
		for k in range(3):
			var fy := sc.y - 10.5 + float(k) * 4.0
			b.line(Vector2(sc.x - 5.0, fy), Vector2(sc.x + 5.0, fy), Color(0.16, 0.16, 0.18), 1.4)
		# the leg shield, curved across the front
		b.polygon(PackedVector2Array([sc + Vector2(-11.5, -11.0), sc + Vector2(-10.0, -16.5),
			sc + Vector2(-5.0, -19.5), sc + Vector2(5.0, -19.5), sc + Vector2(10.0, -16.5),
			sc + Vector2(11.5, -11.0), sc + Vector2(8.0, -12.5), sc + Vector2(-8.0, -12.5)]), c)
		b.line(sc + Vector2(-10.0, -16.5), sc + Vector2(-5.0, -19.5), hi, 1.6)
		b.line(sc + Vector2(-5.0, -19.5), sc + Vector2(5.0, -19.5), hi, 1.6)
		# the mudguard over the front wheel
		b.polygon(oval_pts(sc + Vector2(0.0, -23.0), 4.6, 6.5), c)
		b.polygon(oval_pts(sc + Vector2(-1.2, -24.0), 2.0, 3.8), hi)
		# the saddle, long and dark, and the chrome rack behind it
		b.polygon(oval_pts(sc + Vector2(0.0, 6.5), 5.6, 11.5), Color(0.15, 0.12, 0.10))
		b.line(sc + Vector2(-2.2, -1.0), sc + Vector2(-2.2, 12.0), Color(0.30, 0.25, 0.22), 1.4)
		b.line(sc + Vector2(-4.5, 19.0), sc + Vector2(4.5, 19.0), chrome, 1.4)
		b.line(sc + Vector2(-4.5, 19.0), sc + Vector2(-4.5, 23.0), chrome, 1.4)
		b.line(sc + Vector2(4.5, 19.0), sc + Vector2(4.5, 23.0), chrome, 1.4)
		b.rect(Rect2(sc.x - 2.5, sc.y + 24.5, 5.0, 2.5), Color(0.82, 0.16, 0.12))
		# the handlebars: grips, mirrors, the headset with its lamp
		b.line(sc + Vector2(-12.0, -17.0), sc + Vector2(12.0, -17.0), lo, 2.6)
		b.line(sc + Vector2(-13.5, -17.0), sc + Vector2(-9.5, -17.0), tyre, 3.0)
		b.line(sc + Vector2(9.5, -17.0), sc + Vector2(13.5, -17.0), tyre, 3.0)
		b.circle(sc + Vector2(-9.0, -21.0), 2.2, chrome)
		b.circle(sc + Vector2(9.0, -21.0), 2.2, chrome)
		b.polygon(round_rect_pts(Rect2(sc.x - 5.0, sc.y - 21.0, 10.0, 7.0), 3.0), c)
		b.circle(sc + Vector2(0.0, -20.5), 2.6, Color(1.0, 0.95, 0.76))
		if tipped != Vector2.ZERO:
			b.draw_set_transform(Vector2.ZERO)


# an ellipse as a polygon, for the batch
static func oval_pts(at: Vector2, rx: float, ry: float, n := 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# El Gotic's alley posts: cast-iron bollards with a domed top
func _draw_bollard(p: Vector2) -> void:
	cast_shadow(_wc, p, 9.0, 30.0, 0.22)
	_wc.circle(p, 9.5, Color(0.12, 0.11, 0.11))
	_wc.circle(p - Shade.light * 0.8, 8.2, Color(0.34, 0.32, 0.30))
	_wc.circle(p, 6.4, Color(0.17, 0.16, 0.16))
	_wc.circle(p - Shade.light * 1.4, 4.6, Color(0.26, 0.25, 0.24))
	_wc.circle(p - Shade.light * 2.8, 1.8, Color(0.56, 0.55, 0.53))


# a street tree's pit, square in the paving: a stone kerb, earth, and the
# iron grate over it, wide enough to show round the crown
# Which of the walk's posts are trees, and what kind: the one place that says,
# for the ground pass and the canopy layer alike. Order matters: it is the
# post-drawing chain's order (a post in La Rambla's row that is not a tree is
# a lamp standard; the tutorial's posts are all lampposts).
const TREE_NONE := 0
const TREE_OAK := 1        # a broadleaf in the open
const TREE_FOREST := 2     # El Bosc: holm oak or stone pine
const TREE_PALM := 3
const TREE_STREET := 4     # a street tree in its grate
const TREE_PIT := 5        # El Gotic's plaça tree in its stone pit
const TREE_PLANE := 6      # El Barri's plane tree: mottled bark, a big pale crown

func pole_tree(i: int) -> int:
	var p := poles[i]
	if tutorial_mode or lvl == "scrap" or lvl == "station" or lvl == "guell" or lvl == "market" or lvl == "neteja" or lvl == "carmel":
		return TREE_NONE
	if walk_mod != null and walk_mod.has_method("tree_kind"):
		return walk_mod.tree_kind(self, p)
	if lvl == "rain" and p.x < walk_cx:
		return TREE_NONE
	if lvl == "park" or lvl == "barri" or lvl == "spook":
		return TREE_OAK
	if lvl == "trail":
		return TREE_FOREST
	if lvl == "partit":
		return TREE_STREET if Walks.of("partit").is_street_tree(p) else TREE_NONE
	if lvl == "beach" or lvl == "llevant":
		return TREE_PALM
	if lvl == "oldtown":
		return TREE_PIT if p.distance_to(LevelBuild.GOTIC_PLACA) < 260.0 else TREE_NONE
	if (p.x > sw_l + 60.0 and p.x < sw_r - 60.0) \
			or (rambla() and int(absf(p.y) / LevelBuild.RAMBLA_TREE_STEP) % 4 != 1):
		# mid-walkway poles are street trees in grates, and so is La Rambla's
		# row of plane trees down each edge (every fourth one a lamp standard
		# instead) - that is WHY they stand in the middle of a sidewalk
		return TREE_STREET
	return TREE_NONE


# what of a tree lies on the ground: its pit or grate, the crown's shadow, roots
func _draw_tree_ground(c: Object, p: Vector2, i: int, kind: int) -> void:
	_draw_tree_ground_only(c, p, i, kind)
	var b := ShapeBatch.new()
	if _wc != null:
		b.lod = _wc.lod
	_tree_trunk(b, p, i, kind)
	b.flush(c)


func _tree_trunk(b: ShapeBatch, p: Vector2, i: int, kind: int) -> void:
	match kind:
		TREE_OAK: _broadleaf_trunk(b, p, 1.0)
		TREE_FOREST:
			if i % 3 == 1:
				_broadleaf_trunk(b, p, 0.85)
			else:
				_pine_trunk(b, p)
		TREE_PALM: _palm_trunk(b, p)
		TREE_STREET: _broadleaf_trunk(b, p, 0.72)
		TREE_PIT: _broadleaf_trunk(b, p, 0.8)
		TREE_PLANE: _plane_trunk(b, p)


func _draw_tree_ground_only(c: Object, p: Vector2, i: int, kind: int) -> void:
	match kind:
		TREE_OAK:
			_broadleaf_ground(c, p, 1.0)
		TREE_FOREST:
			_forest_ground(c, p, i)
		TREE_PALM:
			_palm_ground(c, p)
		TREE_PIT:
			_draw_tree_pit(p)
			_broadleaf_ground(c, p, 0.8)
		TREE_PLANE:
			_broadleaf_ground(c, p, PLANE_SCALE)
		TREE_STREET:
			cast_shadow(c, p, 20.0, 40.0, 0.16)
			c.draw_circle(p, 19.0, Color(0.26, 0.24, 0.22))          # the pit
			c.draw_rect(Rect2(p.x - 16, p.y - 16, 32, 32), Color(0.34, 0.34, 0.37))
			for gi in range(4):
				var gy := p.y - 12.0 + float(gi) * 8.0
				c.draw_line(Vector2(p.x - 15, gy), Vector2(p.x + 15, gy), Color(0.2, 0.2, 0.22), 2.0)
			c.draw_rect(Rect2(p.x - 16, p.y - 16, 32, 32), Color(0.44, 0.44, 0.47), false, 2.0)
			_broadleaf_ground(c, p, 0.72)


# What a walk lays over the way itself (its `covers`: Rect2s, and a
# Vector3(x, y, radius) for a crown). True where something as big as `reach`
# would lie under one: nothing to be found may.
func under_cover(at: Vector2, reach: float) -> bool:
	if walk_mod == null or not walk_mod.has_method("covers"):
		return false
	for c: Variant in walk_mod.covers(self):
		if c is Rect2:
			if (c as Rect2).grow(reach).has_point(at):
				return true
		elif at.distance_to(Vector2(c.x, c.y)) < c.z + reach:
			return true
	return false


# The crowns in view, for the canopy layer: the walk's tree posts and the
# off-leash grove. {"p", "kind", "i", "r" (the crown's radius), "id"}
var _canopy: Array[Dictionary] = []

func canopy_trees() -> Array[Dictionary]:
	_canopy.clear()
	var vt: float = view_lo(500.0)
	var vb: float = view_hi(500.0)
	for i in range(deco_pole_count):
		if wrecked.has("pole_%d" % i):
			continue
		var p := poles[i]
		if p.y < vt or p.y > vb:
			continue
		var k := pole_tree(i)
		if k != TREE_NONE:
			_canopy.append({"p": p, "kind": k, "i": i, "r": _crown_r(k, i), "id": i})
	for gi in range(trees.size()):
		if wrecked.has("tree_%d" % gi):
			continue
		var t: Vector2 = trees[gi]
		if t.y < vt or t.y > vb:
			continue
		# a walk that lists its street trees in both (Tarragona) crowns them once
		if t.y > GATE_Y and walk_mod != null and walk_mod.has_method("tree_kind") and int(walk_mod.tree_kind(self, t)) != TREE_NONE:
			continue
		if lvl == "scrap":
			continue        # the scrapyard's grove is tyre stacks and drums: no crowns
		var gk := TREE_PALM if (freedom_kind == "beach" or lvl == "beach") else TREE_FOREST
		# El Barri's pipicà is shaded by the square's own plane trees
		if lvl == "barri":
			gk = TREE_OAK
		# the grove's broadleaves are holm-oak sized: drawn as TREE_FOREST's
		# oak (i % 3 == 1) so they keep the 0.85 they always had
		_canopy.append({"p": t, "kind": gk, "i": 1 if gk == TREE_FOREST else gi,
			"r": 34.0 if gk == TREE_OAK else 34.0 * 0.85, "id": 100000 + gi})
	return _canopy


func _crown_r(kind: int, i: int) -> float:
	match kind:
		TREE_OAK: return 34.0
		TREE_FOREST: return 34.0 * 0.85 if i % 3 == 1 else 40.0
		TREE_PALM: return 38.0
		TREE_STREET: return 34.0 * 0.72
		TREE_PIT: return 34.0 * 0.8
		TREE_PLANE: return 34.0 * PLANE_SCALE
	return 0.0


# The crown hides its trunk, which the ground pass draws: it shows once the
# crown is faded for somebody under it (canopylayer.gd)
func draw_tree_crown(b: ShapeBatch, t: Dictionary) -> void:
	var p: Vector2 = t["p"]
	match int(t["kind"]):
		TREE_OAK: _broadleaf_crown(b, p, 1.0)
		TREE_FOREST:
			if lvl == "molina":
				Woods.crown(b, Woods.K.SNOW_FIR, p, 40.0, int(p.x) + int(p.y))
			else:
				# holm oak or stone pine, as the wood beside it (world/woods.gd)
				var holm := int(t["i"]) % 3 == 1
				Woods.crown(b, Woods.K.HOLM if holm else Woods.K.PINE, p, 33.0 if holm else 42.0, int(absf(p.x) + absf(p.y)))
		TREE_PALM: _palm_crown(b, p)
		TREE_STREET: _broadleaf_crown(b, p, 0.76)
		TREE_PIT: _broadleaf_crown(b, p, 0.8)
		TREE_PLANE: Woods.crown(b, Woods.K.PLANE, p, 34.0 * PLANE_SCALE, int(absf(p.x) + absf(p.y)))


# What else is over her head, drawn by the canopy layer with the crowns: above
# the dog, the owner, the rope, every NPC and the riders, and faded over the
# dog or the owner when either is under it. The ground pass keeps what lies on
# the ground (shadows, posts, plinths). Every piece is fixed in place, so the
# list is built once per walk and only culled to the view each redraw.
# {"over" (Over), "id", "i", "p", "top", "bot", and "r" (round: under within
# r of p) or "rect" (under inside it); "solid" if it never fades: a lamp head
# is too small to hide her, and she is always by a lamppost}
enum Over { PARASOL, PERGOLA, AWNING, ARCADE, LAUNDRY, WALL_LAMP, BOARD, BANDSTAND, LAMP,
	ICECREAM, BROLLY, BEACH_PARASOL, SHOP_AWNING, COVER }
# clear of the tree ids (pole index, and 100000 + grove index)
const OVER_ID := 200000
const PARASOL_R := 40.0
const BEACH_PARASOL_R := 36.0
const LAMP_HEAD_R := 21.0
const ICECREAM_BROLLY_R := 34.0
const PARASOL_COLS: Array[Color] = [Color(0.85, 0.45, 0.35, 0.7), Color(0.4, 0.6, 0.75, 0.7), Color(0.9, 0.8, 0.4, 0.7)]
const BROLLY_COLS: Array[Color] = [Color(0.75, 0.2, 0.25), Color(0.2, 0.35, 0.6), Color(0.25, 0.5, 0.35), Color(0.35, 0.3, 0.4)]
const BEACH_PARASOL_COLS: Array[Color] = [Color(0.85, 0.45, 0.35, 0.85), Color(0.4, 0.6, 0.75, 0.85), Color(0.9, 0.8, 0.4, 0.85)]
var _over_all: Array[Dictionary] = []
var _over_built := false
var covers_move := false   # the walk's covers stir (its COVERS_MOVE), so they are redrawn
var _over: Array[Dictionary] = []


func _add_over(kind: Over, i: int, p: Vector2, r: float, rect := Rect2()) -> void:
	var t := {"over": kind, "id": OVER_ID + int(kind) * 1000 + i, "i": i, "p": p,
		"solid": kind == Over.LAMP or kind == Over.WALL_LAMP}
	if rect.size != Vector2.ZERO:
		t["rect"] = rect
		t["top"] = rect.position.y
		t["bot"] = rect.end.y
	else:
		t["r"] = r
		t["top"] = p.y - r
		t["bot"] = p.y + r
	_over_all.append(t)


func _build_overhead() -> void:
	_over_built = true
	_over_all.clear()
	for i in range(parasols.size()):
		_add_over(Over.PARASOL, i, parasols[i], PARASOL_R)
	for i in range(canopies.size()):
		_add_over(Over.PERGOLA, i, canopies[i].get_center(), 0.0, canopies[i])
	if lvl == "rain":
		for i in range(shelters.size()):
			_add_over(Over.ARCADE if i == 0 else Over.AWNING, i, shelters[i].get_center(), 0.0, shelters[i])
	if lvl == "oldtown" or lvl == "neteja":
		for i in range(laundry_lines.size()):
			var ly: float = laundry_lines[i]
			var le := walk_edges(ly)
			_add_over(Over.LAUNDRY, i, Vector2(walk_cx, ly), 0.0, Rect2(le.x - 20.0, ly - 16.0, le.y - le.x + 40.0, 64.0))
			var wy := ly + 380.0
			_add_over(Over.WALL_LAMP, i, Vector2(walk_edges(wy).x + 6.0, wy), 10.0)
	if lvl == "market":
		for i in range(Walks.of("market").AWNINGS.size()):
			var ar: Rect2 = Walks.of("market").awning_rect(self, i)
			_add_over(Over.SHOP_AWNING, i, ar.get_center(), 0.0, ar)
	if lvl == "station":
		var bd: Vector2 = LevelBuild.ESTACIO_BOARD
		_add_over(Over.BOARD, 0, bd, 0.0, Rect2(bd.x - 154.0, bd.y - 38.0, 308.0, 76.0))
	if lvl == "park":
		_add_over(Over.BANDSTAND, 0, LevelBuild.PARK_BANDSTAND, LevelBuild.BANDSTAND_R + 14.0)
	for i in range(deco_pole_count):
		if wrecked.has("pole_%d" % i):
			continue
		if is_lamppost(i):
			_add_over(Over.LAMP, i, poles[i], LAMP_HEAD_R)
	for i in range(mini(stalls.size(), stall_kinds.size())):
		if stall_kinds[i] == "icecream" and Outdoors.icecream_open(Game.weather, Game.hour):
			_add_over(Over.ICECREAM, i, stalls[i], ICECREAM_BROLLY_R)
	if lvl != "barri" and lvl != "site":
		for i in range(performers.size()):
			_add_over(Over.BROLLY, i, performers[i] + Vector2(0, -20), 30.0)
	if freedom_kind == "beach" and lvl != "montjuic" and lvl != "oldtown":
		var spots := beach_parasol_spots()
		for i in range(spots.size()):
			_add_over(Over.BEACH_PARASOL, i, spots[i], BEACH_PARASOL_R)
	# what a walk draws for itself that is big enough to hide somebody: a Rect2
	# across the way (a bridge's deck, a gate's arch) or a Vector3(x, y, radius)
	# (a palm's crown). It fades over them like the rest
	if walk_mod != null and walk_mod.has_method("covers"):
		covers_move = (walk_mod as Script).get_script_constant_map().get("COVERS_MOVE", false) == true
		var cv: Array = walk_mod.covers(self)
		for i in range(cv.size()):
			if cv[i] is Rect2:
				_add_over(Over.COVER, i, (cv[i] as Rect2).get_center(), 0.0, cv[i])
			else:
				_add_over(Over.COVER, i, Vector2(cv[i].x, cv[i].y), cv[i].z)


# what is overhead in view, for the canopy layer; a reused array
func overhead_pieces() -> Array[Dictionary]:
	if not _over_built:
		_build_overhead()
	_over.clear()
	# a detour gallery shares the street's y range, and the alley's washing
	# hangs between walk_edges at draw time: it would be strung across the room
	if detour_active:
		return _over
	var vt: float = view_lo(500.0)
	var vb: float = view_hi(500.0)
	var busking := Outdoors.busking(Game.weather, Game.hour)
	for t: Dictionary in _over_all:
		if float(t["bot"]) < vt or float(t["top"]) > vb:
			continue
		if int(t["over"]) == Over.LAMP and wrecked.has("pole_%d" % int(t["i"])):
			continue
		# a performer only puts an umbrella up in rain or snow
		if int(t["over"]) == Over.BROLLY and busking:
			continue
		_over.append(t)
	return _over


# Whether the walk's parasols are up. On the sand they are sunshades and
# go up over the sunbathers only; in town they shade a terrace, rain or shine,
# and are furled at night and under snow.
func parasols_up() -> bool:
	if lvl == "beach" or lvl == "llevant":
		return Outdoors.sunbathers(Game.weather, Game.hour)
	return Outdoors.terrace_parasols(Game.weather, Game.hour)


# the post chain's lampposts (_draw_world): their heads are overhead
func is_lamppost(i: int) -> bool:
	if pole_tree(i) != TREE_NONE:
		return false
	if tutorial_mode or lvl == "scrap":
		return true
	if walk_mod != null and walk_mod.has_method("is_lamp"):
		return walk_mod.is_lamp(self, poles[i])
	if lvl == "station" or lvl == "guell" or lvl == "market" or lvl == "oldtown" or lvl == "carmel" or lvl == "superilla" or lvl == "forum" or lvl == "angels" or lvl == "poble":
		return false
	return not (lvl == "rain" and poles[i].x < walk_cx)


# What lights the walk at night, as (x, y, radius): every lamppost, and a lamp
# on the wall wherever the walk would otherwise go dark for longer than
# NIGHT_GAP. Built once; world/light_layer.gd draws the light.
const NIGHT_LAMP_R := 190.0
const NIGHT_WALL_R := 150.0
const NIGHT_POST_R := 160.0        # the same, on a post of its own where there is no wall
const NIGHT_GAP := 300.0
const NIGHT_WALL_STEP := 280.0
var _night_lights: Array[Vector3] = []
var _night_built := false
var _night_wrecks := 0


func night_lights() -> Array[Vector3]:
	if _night_built and _night_wrecks != wrecked.size():
		_drop_wrecked_lights()
	if _night_built:
		return _night_lights
	_night_built = true
	_night_lights.clear()
	if walk_mod != null and walk_mod.has_method("night_lights"):
		_night_lights.append_array(walk_mod.night_lights(self))
	else:
		_night_lights.append_array(street_night_lights())
	_night_lights.append_array(_yard_lamps_wanted())
	_drop_wrecked_lights()
	return _night_lights


# A lamppost a chase has run over is out: its pool of light went on shining
# with no post in it. The rest stay as they were built, so no wall lamp comes
# up where the post was.
func _drop_wrecked_lights() -> void:
	_night_wrecks = wrecked.size()
	for i in range(deco_pole_count):
		if wrecked.has("pole_%d" % i) and is_lamppost(i):
			_night_lights = _night_lights.filter(func(l: Vector3) -> bool:
				return Vector2(l.x, l.y).distance_to(poles[i]) > LAMP_HEAD_R)


# A square, a yard or a dog park whose walk hangs no lamp in it gets a pair on
# each side: past the gate it was pitch dark at night. Not a wood or a beach,
# nor the jet's cabin, which has its own lights.
const YARD_LAMP_FRACS: Array[float] = [0.25, 0.6]
const YARD_LAMP_REACH := 150.0


func _yard_lamps_wanted() -> Array[Vector3]:
	if freedom_kind in ["beach", "clearing"] or lvl in ["beach", "aeroport"]:
		return []
	var r := _freedom_rect()
	for l: Vector3 in _night_lights:
		if l.y < r.end.y - 60.0:
			return []
	var mid := r.get_center().x
	# (nothing to hang one on over the water at El Fòrum's baths)
	return freedom_side_lamps(YARD_LAMP_FRACS, 6.0, YARD_LAMP_REACH).filter(func(l: Vector3) -> bool:
		return surface_at(Vector2(l.x + signf(mid - l.x) * 24.0, l.y)) != Surfaces.S.WATER)


# Lamps down both sides of the off-leash area, for a walk's night_lights hook:
# a pair at each fraction of its depth in `fracs`, `inset` in from its edges,
# each reaching `reach`. Under NIGHT_LAMP_R the light layer draws each its
# bracket, so they read as lamps on the wall or fence there.
func freedom_side_lamps(fracs: Array[float], inset: float, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var r := _freedom_rect()
	for f: float in fracs:
		var y := r.position.y + r.size.y * f
		out.append(Vector3(r.position.x + inset, y, reach))
		out.append(Vector3(r.end.x - inset, y, reach))
	return out


# The street's own lamps: its lampposts, and a wall lamp every so often down
# the building line where no lamppost is near. A walk's night_lights hook
# that only adds lights of its own starts from these.
func street_night_lights() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in range(deco_pole_count):
		if is_lamppost(i):
			out.append(Vector3(poles[i].x, poles[i].y + 16.0, NIGHT_LAMP_R))
	if not built:
		# no houses to hang a lamp on: on the seafront a palm here and there is
		# lit from its foot, and the woods and the parks have only their posts
		if lvl == "beach" or lvl == "llevant":
			for i in range(deco_pole_count):
				var p: Vector2 = poles[i]
				var clear := p.y < START_Y - 60.0 and p.y > GATE_Y + 120.0
				for l: Vector3 in out:
					clear = clear and (absf(l.x - p.x) > 200.0 or absf(l.y - p.y) >= NIGHT_WALL_STEP * 1.5)
				if clear:
					out.append(Vector3(p.x, p.y, NIGHT_LAMP_R))
		return out
	var side := -1.0
	var y := START_Y - 60.0
	while y > GATE_Y + 120.0:
		# on the wall, which is the building line: where the street steps
		# out, the paving's edge is the front of a yard, mid-air for a lamp
		var e := building_line(y)
		var at := Vector2(e.x + 8.0 if side < 0.0 else e.y - 8.0, y)
		var near := false
		for l: Vector3 in out:
			if Vector2(l.x, l.y).distance_to(at) < NIGHT_GAP:
				near = true
				break
		# never out in the mouth of a side street
		if not near and not in_side_street(y, 8.0):
			var on := edge_lamp(at, side)
			if on != LAMP_NONE:
				out.append(Vector3(at.x, at.y, NIGHT_POST_R if on == LAMP_POST else NIGHT_WALL_R))
		side = -side
		y -= NIGHT_WALL_STEP
	return out


# What an edge lamp hangs on: a house wall, or a post of its own where the walk
# is lined by a hedge, a kerb, a quay or a fence. A walk says so in its
# `edge_lamp(m, at, side)` hook; LAMP_NONE leaves that spot dark.
enum { LAMP_NONE, LAMP_WALL, LAMP_POST }


func edge_lamp(at: Vector2, side: float) -> int:
	if walk_mod != null and walk_mod.has_method("edge_lamp"):
		return walk_mod.edge_lamp(self, at, side)
	return LAMP_POST if lvl == "scrap" or lvl == "site" else LAMP_WALL


# within a cross street's lane, or `margin` of it
func in_side_street(y: float, margin: float) -> bool:
	for ly: float in lane_ys:
		if absf(y - ly) < LANE_HALF + margin:
			return true
	return false


# The lit doorways, shopfronts and windows of the street after dark
# (world/night_fronts.gd), built once like the lamps.
var _night_fronts: Array[Dictionary] = []
var _night_fronts_built := false


func night_fronts() -> Array[Dictionary]:
	if not _night_fronts_built:
		_night_fronts_built = true
		_night_fronts = NightFronts.build(self)
		if walk_mod != null and walk_mod.has_method("night_fronts"):
			_night_fronts.append_array(walk_mod.night_fronts(self))
	return _night_fronts


# An umbrella from above: a filled canopy of eight panels, every other one in
# shade, the ribs running out to their tips, the ferrule in the middle and
# the rain running off the rim. It covers the person under it.
const BROLLY_R := 24.0


func _brolly_canopy(b: ShapeBatch, c: Vector2, col: Color, seed_f: float) -> void:
	var t := AnimClock.msec() / 1000.0
	var wg := wind_gust
	var wk := Game.wind_amount()
	var rot := seed_f * 0.37 + sin(t * (7.5 + wg * 4.0) + seed_f * 2.1) * (0.04 * wk + 0.11 * wg)
	var lean := wind_dir * (1.8 * wk + 5.2 * wg) + Vector2(0.0, 0.6 * wg)
	var cc := c + lean * 0.35
	var crown := c + lean * 0.50
	var tips := PackedVector2Array()
	for k in range(8):
		tips.append(cc + Vector2.from_angle(rot + TAU * float(k) / 8.0) * BROLLY_R)
	b.circle(c + Shade.light * 7.0 + lean * 0.25, BROLLY_R, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.22))
	b.polygon(tips, col)
	for k in range(8):
		var a := tips[k]
		var z := tips[(k + 1) % 8]
		# the panels facing the light are lit, the far ones in shade
		var facing := (a + z - cc * 2.0).normalized().dot(-Shade.light)
		if facing < 0.0:
			b.polygon(PackedVector2Array([crown, a, z]), col.darkened(0.22 * -facing))
		else:
			b.polygon(PackedVector2Array([crown, a, z]), col.lightened(0.18 * facing))
	for k in range(8):
		b.line(crown, tips[k], col.darkened(0.38), 1.4)
		b.circle(tips[k], 1.6, Color(0.20, 0.18, 0.18))
	b.circle(crown, 3.0, Color(0.18, 0.16, 0.16))
	b.circle(crown - Shade.light * 1.0, 1.4, Color(0.75, 0.75, 0.78))
	# drops running off two of the tips
	for k in range(2):
		var tip := tips[(k * 4 + int(seed_f)) % 8]
		var fall := fmod(t * 1.6 + seed_f * 0.3 + float(k) * 0.5, 1.0)
		b.circle(tip + (tip - cc).normalized() * (2.0 + fall * 5.0), 1.5 * (1.0 - fall * 0.5), Color(0.80, 0.88, 0.96, 0.8 * (1.0 - fall)))


# the dog beach's lifeguard tower, on the sand above the sea
func dog_beach_tower() -> Vector2:
	return Vector2(BEACH_SEA_R + 240.0, _freedom_rect().get_center().y)


# a dog beach parasol from above, overhead: panels radiating from a hub
func _beach_parasol_canopy(b: ShapeBatch, pa: Vector2, i: int) -> void:
	var pc: Color = BEACH_PARASOL_COLS[i % 3]
	b.circle(pa, BEACH_PARASOL_R, pc)
	for panel in range(8):
		var a0 := TAU * float(panel) / 8.0 + float(i) * 0.2
		b.line(pa, pa + Vector2.from_angle(a0) * BEACH_PARASOL_R, pc.darkened(0.22), 2.0)
		if panel % 2 == 0:
			b.polygon(PackedVector2Array([pa, pa + Vector2.from_angle(a0) * BEACH_PARASOL_R,
				pa + Vector2.from_angle(a0 + TAU / 8.0) * BEACH_PARASOL_R]), Color(1, 1, 1, 0.10))
	b.circle(pa - Shade.light * 10.0, 12.0, Color(1, 1, 1, 0.13))   # the lit side
	b.circle(pa, 5.0, Color(0.42, 0.38, 0.34))                # the pole
	b.circle(pa, 2.2, Color(0.62, 0.58, 0.52))


# the dog beach's parasols, round its agility lane
func beach_parasol_spots() -> Array[Vector2]:
	var r := _freedom_rect()
	var out: Array[Vector2] = []
	for dy: float in [150.0, 390.0]:
		out.append(Vector2(r.end.x - 260.0, r.position.y + dy))
	# the last one stands inland, off the words laid at the gate
	out.append(Vector2(r.end.x - 140.0, r.position.y + 545.0))
	return out


# One overhead piece into the canopy layer's batch. `b` stands in for that
# layer's canvas, so text and arcs pass straight through to it.
func draw_overhead_piece(b: ShapeBatch, t: Dictionary, _faded := false) -> void:
	var p: Vector2 = t["p"]
	var i: int = t["i"]
	match int(t["over"]):
		Over.PARASOL:
			# wide, over the tables by day, in the rain too; furled spikes
			# at night and under snow (parasols_up)
			if walk_mod != null and walk_mod.has_method("draw_parasol"):
				var up := parasols_up()
				walk_mod.draw_parasol(self, b, p, i, up)
			elif not parasols_up():
				b.line(p + Vector2(-3, 24), p + Vector2(3, -28), Color(0.45, 0.4, 0.35), 5.0)
				b.circle(p + Vector2(3, -28), 4.0, PARASOL_COLS[i % 3])
			else:
				_parasol_canopy(b, p, PARASOL_COLS[i % 3], float(i))
		Over.PERGOLA:
			# the beach terraces' canopies: out by day, furled at night and
			# under snow
			var cn: Rect2 = t["rect"]
			if not Outdoors.terrace_parasols(Game.weather, Game.hour):
				b.draw_rect(Rect2(cn.position.x, cn.position.y, cn.size.x, 10), Color(0.72, 0.67, 0.57))
				b.draw_rect(Rect2(cn.position.x, cn.position.y, cn.size.x, 10), Color(0.5, 0.46, 0.38), false, 1.5)
			else:
				_draw_pergola(b, cn)
		Over.AWNING:
			_diluvi_awning(b, t["rect"], i)
		Over.ARCADE:
			_diluvi_arcade_roof(b, t["rect"])
		Over.LAUNDRY:
			_laundry_line(b, i, AnimClock.msec() / 1000.0)
		Over.WALL_LAMP:
			var glow := 0.6 + 0.25 * sin(AnimClock.msec() / 1000.0 * 3.0 + i)
			b.circle(p, 6.0, Color(1.0, 0.8, 0.4, glow))
		Over.BOARD:
			Walks.of("station").departures_board(self, b, p)
		Over.BANDSTAND:
			_bandstand_roof(b, p)
		Over.LAMP:
			_lamp_head(b, p)
		Over.ICECREAM:
			_icecream_brolly(b, p)
		Over.BROLLY:
			_brolly_canopy(b, performers[i] + Vector2(0, -8), BROLLY_COLS[i % BROLLY_COLS.size()], float(i))
		Over.BEACH_PARASOL:
			# up over the sunbathers; furled when nobody is lying out
			if Outdoors.sunbathers(Game.weather, Game.hour):
				_beach_parasol_canopy(b, p, i)
			else:
				var pc: Color = BEACH_PARASOL_COLS[i % 3]
				b.line(p + Vector2(-3, 24), p + Vector2(3, -28), Color(0.45, 0.4, 0.35), 5.0)
				b.capsule(p + Vector2(1, -6), p + Vector2(3, -26), 5.0, pc)
				b.circle(p + Vector2(3, -28), 3.0, pc.darkened(0.25))
		Over.SHOP_AWNING:
			Walks.of("market").draw_awning(self, b, i)
		Over.COVER:
			walk_mod.draw_cover(self, b, i)


func _draw_tree_pit(p: Vector2) -> void:
	var b := ShapeBatch.new()
	var pit := Rect2(p - Vector2(38.0, 38.0), Vector2(76.0, 76.0))
	b.rect(pit, Color(0.64, 0.60, 0.54))
	b.rect(Rect2(pit.position.x, pit.end.y - 4.0, pit.size.x, 4.0), Color(0.52, 0.48, 0.43))
	var earth := pit.grow(-5.0)
	b.rect(earth, Color(0.32, 0.25, 0.18))
	var iron := Color(0.20, 0.20, 0.22)
	var gy := earth.position.y + 4.0
	while gy < earth.end.y - 2.0:
		b.line(Vector2(earth.position.x + 2.0, gy), Vector2(earth.end.x - 2.0, gy), iron, 2.2)
		gy += 7.0
	b.line(Vector2(earth.position.x + 2.0, earth.position.y + 2.0), Vector2(earth.position.x + 2.0, earth.end.y - 2.0), iron, 2.2)
	b.line(Vector2(earth.end.x - 2.0, earth.position.y + 2.0), Vector2(earth.end.x - 2.0, earth.end.y - 2.0), iron, 2.2)
	b.flush(_wc)


# Washing strung across the alley overhead, on a line that sags between the
# walls: shirts with their sleeves out, sheets folded over the line, trousers
# by the waistband, socks in pairs, every piece held by its pegs.
const WASH_COLS: Array[Color] = [Color(0.80, 0.30, 0.35), Color(0.30, 0.50, 0.70), Color(0.92, 0.88, 0.66),
	Color(0.40, 0.65, 0.50), Color(0.95, 0.94, 0.91), Color(0.86, 0.62, 0.30)]
const WASH_KINDS := ["shirt", "sheet", "trousers", "shirt", "socks", "towel", "shirt", "sheet"]
const WASH_W := {"shirt": 32.0, "sheet": 54.0, "trousers": 26.0, "socks": 22.0, "towel": 30.0}


func _laundry_y(a: Vector2, z: Vector2, x: float) -> float:
	var f := clampf((x - a.x) / maxf(z.x - a.x, 1.0), 0.0, 1.0)
	return lerpf(a.y, z.y, f) + 12.0 * 4.0 * f * (1.0 - f)


# one line of it, overhead (draw_overhead_piece): over the dog, the owner and
# the rope, not under them
func _laundry_line(b: ShapeBatch, i: int, lt: float) -> void:
	var cord := Color(0.20, 0.18, 0.16)
	var peg := Color(0.80, 0.68, 0.48)
	var ly: float = laundry_lines[i]
	var le := walk_edges(ly)
	var a := Vector2(le.x - 20.0, ly)
	var z := Vector2(le.y + 20.0, ly - 8.0)
	var prev := a
	for s in range(1, 9):
		var qx := lerpf(a.x, z.x, float(s) / 8.0)
		var q := Vector2(qx, _laundry_y(a, z, qx))
		b.line(prev, q, cord, 1.5)
		prev = q
	var x := le.x + 14.0
	var j := 0
	while true:
		var kind: String = WASH_KINDS[(i * 3 + j) % WASH_KINDS.size()]
		var w: float = WASH_W[kind]
		if x + w > le.y - 14.0:
			break
		var cx := x + w * 0.5
		var top := Vector2(cx, _laundry_y(a, z, cx))
		var col: Color = WASH_COLS[(i * 2 + j) % WASH_COLS.size()]
		var dx := sin(lt * 1.2 + float(j) + float(i)) * 2.0
		_draw_wash(b, kind, top, col, dx)
		for px: float in _wash_pegs(kind):
			var pp := Vector2(cx + px, _laundry_y(a, z, cx + px))
			b.rect(Rect2(pp.x - 1.4, pp.y - 3.5, 2.8, 7.0), peg)
		x += w + 4.0
		j += 1


func _wash_pegs(kind: String) -> Array[float]:
	match kind:
		"sheet": return [-22.0, 0.0, 22.0]
		"trousers": return [-8.0, 8.0]
		"socks": return [-6.0, 6.0]
		"towel": return [-10.0, 10.0]
	return [-7.0, 7.0]


func _draw_wash(b: ShapeBatch, kind: String, p: Vector2, col: Color, dx: float) -> void:
	var fold := col.darkened(0.20)
	var hem := col.darkened(0.30)
	match kind:
		"shirt":
			# the body, the sleeves out at an angle, the collar, the placket
			b.polygon(PackedVector2Array([p + Vector2(-8.5, 0.0), p + Vector2(8.5, 0.0),
				p + Vector2(8.5 + dx, 25.0), p + Vector2(-8.5 + dx, 25.0)]), col)
			b.polygon(PackedVector2Array([p + Vector2(-8.5, 0.5), p + Vector2(-16.0, 5.0),
				p + Vector2(-13.5 + dx * 0.4, 12.0), p + Vector2(-8.5, 8.5)]), col)
			b.polygon(PackedVector2Array([p + Vector2(8.5, 0.5), p + Vector2(16.0, 5.0),
				p + Vector2(13.5 + dx * 0.4, 12.0), p + Vector2(8.5, 8.5)]), col)
			b.line(p + Vector2(-8.5, 8.5), p + Vector2(-14.5 + dx * 0.4, 9.5), fold, 1.2)
			b.line(p + Vector2(8.5, 8.5), p + Vector2(14.5 + dx * 0.4, 9.5), fold, 1.2)
			b.polygon(PackedVector2Array([p + Vector2(-4.0, 0.0), p + Vector2(4.0, 0.0), p + Vector2(0.0, 5.0)]), hem)
			b.line(p + Vector2(0.0, 5.0), p + Vector2(dx, 24.5), fold, 1.2)
			b.line(p + Vector2(-8.5 + dx, 24.0), p + Vector2(8.5 + dx, 24.0), hem, 1.6)
		"sheet":
			# folded over the line, so a band of it hangs doubled at the top,
			# and the creases from the cupboard run down it
			var pale := col.lightened(0.55)
			b.polygon(PackedVector2Array([p + Vector2(-25.0, 0.0), p + Vector2(25.0, 0.0),
				p + Vector2(25.0 + dx, 34.0), p + Vector2(-25.0 + dx, 34.0)]), pale)
			b.rect(Rect2(p.x - 25.0, p.y, 50.0, 6.0), pale.lightened(0.25))
			b.line(Vector2(p.x - 25.0, p.y + 6.0), Vector2(p.x + 25.0, p.y + 6.0), pale.darkened(0.18), 1.2)
			b.line(p + Vector2(-8.0, 7.0), p + Vector2(-8.0 + dx * 0.7, 33.0), pale.darkened(0.12), 1.4)
			b.line(p + Vector2(9.0, 7.0), p + Vector2(9.0 + dx * 0.7, 33.0), pale.darkened(0.12), 1.4)
			b.line(p + Vector2(-25.0 + dx, 29.0), p + Vector2(25.0 + dx, 29.0), col, 2.4)
			b.line(p + Vector2(-25.0 + dx, 33.0), p + Vector2(25.0 + dx, 33.0), pale.darkened(0.22), 1.6)
		"trousers":
			# by the waistband: the seat, then two legs with a gap between
			var denim := Color(0.26, 0.34, 0.50) if col.v > 0.8 else col.darkened(0.15)
			b.rect(Rect2(p.x - 9.5, p.y, 19.0, 4.0), denim.darkened(0.20))
			b.polygon(PackedVector2Array([p + Vector2(-9.5, 4.0), p + Vector2(9.5, 4.0),
				p + Vector2(9.5 + dx * 0.3, 11.0), p + Vector2(-9.5 + dx * 0.3, 11.0)]), denim)
			b.polygon(PackedVector2Array([p + Vector2(-9.5, 10.0), p + Vector2(-0.8, 10.0),
				p + Vector2(-1.4 + dx, 30.0), p + Vector2(-9.0 + dx, 30.0)]), denim)
			b.polygon(PackedVector2Array([p + Vector2(0.8, 10.0), p + Vector2(9.5, 10.0),
				p + Vector2(9.0 + dx, 30.0), p + Vector2(1.4 + dx, 30.0)]), denim)
			b.line(p + Vector2(-5.0, 11.0), p + Vector2(-5.0 + dx, 29.0), denim.lightened(0.12), 1.0)
			b.line(p + Vector2(5.0, 11.0), p + Vector2(5.0 + dx, 29.0), denim.lightened(0.12), 1.0)
		"socks":
			for s: float in [-6.0, 6.0]:
				b.rect(Rect2(p.x + s - 2.0, p.y, 4.0, 11.0), col)
				b.polygon(PackedVector2Array([p + Vector2(s - 2.0 + dx * 0.4, 11.0), p + Vector2(s + 2.0 + dx * 0.4, 11.0),
					p + Vector2(s + 5.5 + dx * 0.4, 14.5), p + Vector2(s - 2.0 + dx * 0.4, 14.5)]), col)
				b.line(Vector2(p.x + s - 2.0, p.y + 2.0), Vector2(p.x + s + 2.0, p.y + 2.0), hem, 1.4)
		"towel":
			b.polygon(PackedVector2Array([p + Vector2(-12.0, 0.0), p + Vector2(12.0, 0.0),
				p + Vector2(12.0 + dx, 28.0), p + Vector2(-12.0 + dx, 28.0)]), col)
			b.line(p + Vector2(-12.0 + dx * 0.8, 21.0), p + Vector2(12.0 + dx * 0.8, 21.0), col.lightened(0.45), 2.0)
			b.line(p + Vector2(-12.0 + dx * 0.85, 24.0), p + Vector2(12.0 + dx * 0.85, 24.0), col.lightened(0.45), 1.2)
			b.line(p + Vector2(-12.0 + dx, 27.5), p + Vector2(12.0 + dx, 27.5), hem, 1.4)


# El Mosaic's plaza edges are the serpentine bench: grinding them is the bench
# a grindable's line, where it is on screen
func _draw_rail(r: Dictionary, vt: float, vb: float, col: Color, w: float) -> void:
	var pts: PackedVector2Array = r["pts"]
	for i in range(pts.size() - 1):
		var a := pts[i]
		var bb := pts[i + 1]
		if maxf(a.y, bb.y) < vt - 20.0 or minf(a.y, bb.y) > vb + 20.0:
			continue
		_wc.draw_line(a, bb, col, w)


# El Mosaic (systems/mosaic.gd); tests and the grind rails ask main
func on_mosaic_bench(y: float) -> bool:
	return Walks.of("guell").on_bench(self, y)


# One carved festival pumpkin (carbassa de Tots Sants) with candle glow
static func _draw_cast_pumpkin(b: ShapeBatch, p: Vector2, seed: float, t: float) -> void:
	var flk := 0.82 + 0.18 * sin(t * 11.0 + seed * 6.28)
	# warm candle light pool on the flagstones
	b.circle(p + Vector2(0.0, 3.0), 28.0, Color(1.0, 0.64, 0.18, 0.11 * flk))
	b.circle(p + Vector2(0.0, 3.0), 14.0, Color(1.0, 0.78, 0.32, 0.12 * flk))
	# drop shadow
	b.circle(p + Shade.light * 3.5, 9.5, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.28))
	# ribbed pumpkin body
	var pcol := Color(0.92, 0.44, 0.10)
	var pshd := Color(0.80, 0.34, 0.06)
	b.circle(p + Vector2(-5.0, 0.0), 7.5, pshd)
	b.circle(p + Vector2(5.0, 0.0), 7.5, pshd)
	b.circle(p, 8.5, pcol)
	b.circle(p + Vector2(-1.5, -2.0), 3.0, pcol.lightened(0.2))
	# curled green stem
	b.line(p + Vector2(0.0, -7.0), p + Vector2(1.5, -11.0), Color(0.32, 0.46, 0.20), 2.2)
	# carved glowing face: triangular eyes and jagged grin
	var eye_col := Color(1.0, 0.92, 0.48, flk)
	b.polygon(PackedVector2Array([p + Vector2(-4.0, -1.0), p + Vector2(-2.0, -4.0), p + Vector2(-1.0, -1.0)]), eye_col)
	b.polygon(PackedVector2Array([p + Vector2(1.0, -1.0), p + Vector2(2.0, -4.0), p + Vector2(4.0, -1.0)]), eye_col)
	b.line(p + Vector2(-4.0, 2.5), p + Vector2(-1.0, 4.0), eye_col, 1.8)
	b.line(p + Vector2(-1.0, 4.0), p + Vector2(1.0, 2.5), eye_col, 1.8)
	b.line(p + Vector2(1.0, 2.5), p + Vector2(4.0, 4.0), eye_col, 1.8)


# Drifts of crisp autumn leaves (fulles seques) gathered in corners and gutters
static func _draw_autumn_leaves(b: ShapeBatch, at: Vector2, seed: float) -> void:
	var leaf_cols: Array[Color] = [
		Color(0.84, 0.58, 0.18, 0.85),
		Color(0.72, 0.32, 0.12, 0.85),
		Color(0.56, 0.24, 0.10, 0.85),
		Color(0.68, 0.54, 0.22, 0.85),
	]
	for i: int in range(6):
		var h := fmod(seed * 13.7 + float(i) * 0.41, 1.0)
		var ang := h * TAU
		var dist := 2.0 + fmod(seed * 7.3 + float(i) * 2.9, 8.0)
		var lp := at + Vector2(cos(ang), sin(ang)) * dist
		var col: Color = leaf_cols[(int(seed * 10.0) + i) % leaf_cols.size()]
		b.line(lp, lp + Vector2(cos(ang + 0.8) * 4.5, sin(ang + 0.8) * 3.0), col, 2.2)
		b.circle(lp, 1.0, col.darkened(0.2))


# the overhead layer's picture: what a walk hangs over everyone. Anything big
# enough to hide somebody is one of its `covers` instead, which fade
func draw_overhead_onto(c: CanvasItem) -> void:
	Arrival.draw_overhead(self, c)
	if walk_mod != null and walk_mod.has_method("draw_overhead"):
		walk_mod.draw_overhead(self, c)
		return


# the boss layer's picture (world/boss_layer.gd): a statue boss himself
func draw_boss_onto(b: ShapeBatch) -> void:
	var vt := view_lo(440.0)
	var vb := view_hi(440.0)
	walk_mod.draw_boss(self, b, vt, vb)


# what stands on this walk and stops her, beyond its poles, props and buildings:
# Rect2s, and Vector3(x, y, radius) for a round thing
func walk_stands() -> Array:
	var out: Array = walk_mod.stands(self) if walk_mod != null and walk_mod.has_method("stands") else []
	# whoever sits round a picnic blanket on the verge
	for it: Dictionary in verge_items:
		if String(it["kind"]) == "picnic":
			for seat: Vector2 in PICNIC_SEATS:
				out.append(Vector3(it["pos"].x + seat.x, it["pos"].y + seat.y, NpcFigure.BODY_R))
			# and the lunch in the middle: your human stood in it, among them
			out.append(Vector3(it["pos"].x, it["pos"].y, 14.0))
	return out


# what is laid in the off-leash area's floor and has no tree on it
func laid_in_yard() -> Array[Rect2]:
	var none: Array[Rect2] = []
	return walk_mod.laid_in_yard(self) if walk_mod != null and walk_mod.has_method("laid_in_yard") else none


func sheltered(p: Vector2) -> bool:
	for r: Rect2 in shelters:
		if r.has_point(p):
			return true
	return Roofs.over(lvl, p)


# El Besòs: the flood's shallow edge, crossed at speed, is the same trick as
# El Diluvi's puddles (she is in it this frame; the caller checked)
func _tick_shallows(delta: float) -> void:
	splash_cd = maxf(0.0, splash_cd - delta)
	if splash_cd > 0.0 or dog.velocity.length() <= SPLASH_SPEED:
		return
	shallow_splashes += 1
	splash_cd = 0.8
	Sfx.play("splash", 1.1)
	combo.add("SPLASH", 3)
	float_text(dog.global_position + Vector2(0, -26), I18n.t("w_splash"), Color(0.75, 0.88, 1.0))


# El Diluvi: the owner soaks in the open and dries under cover; the dog
# splashing through a puddle at speed is a trick
func _tick_wet(delta: float) -> void:
	var was := human_soak
	if sheltered(human.global_position):
		human_soak = maxf(0.0, human_soak - delta / DRY_T)
	else:
		human_soak = minf(1.0, human_soak + delta / SOAK_T)
	if was < 0.5 and human_soak >= 0.5:
		human.notice(I18n.t("w_i_m_soaked"), 1.6)
		feed.say(I18n.t("w_your_human_is_half_soaked"), EventFeed.Tone.BAD)
	splash_cd = maxf(0.0, splash_cd - delta)
	if splash_cd <= 0.0 and dog.velocity.length() > SPLASH_SPEED and not dog.is_airborne():
		for pt: Dictionary in patches:
			if String(pt["kind"]) == "puddle" and patch_has_point(pt, dog.global_position):
				splashes += 1
				splash_cd = 0.8
				Sfx.play("splash", 1.2)
				combo.add("SPLASH", 3)
				float_text(dog.global_position + Vector2(0, -26), I18n.t("w_splash"), Color(0.75, 0.88, 1.0))
				# and anyone near gets it too
				if human.global_position.distance_to(dog.global_position) < 70.0:
					human_soak = minf(1.0, human_soak + 0.06)
				break


# an El Diluvi awning: striped canvas over the pavement, dripping at the edge
const DILUVI_AWNING_COLS: Array[Color] = [Color(0.62, 0.20, 0.22), Color(0.20, 0.36, 0.30), Color(0.22, 0.30, 0.50)]


func _diluvi_awning(b: ShapeBatch, r: Rect2, i: int) -> void:
	var t := AnimClock.msec() / 1000.0
	var ac: Color = DILUVI_AWNING_COLS[i % 3]
	b.rect(r, ac)
	var sx := r.position.x + 6.0
	while sx < r.end.x:
		b.rect(Rect2(sx, r.position.y, 6.0, r.size.y), ac.lightened(0.25))
		sx += 14.0
	# rainwater cascading off the scalloped awning hem
	for k in range(5):
		var dy := fmod(t * 70.0 + float(k) * 11.0 + r.position.y, 28.0)
		var py := r.position.y + 8.0 + float(k) * (r.size.y - 16.0) / 4.0
		b.line(Vector2(r.position.x - 2.0, py), Vector2(r.position.x - 2.0, py + 4.0), Color(0.82, 0.90, 0.98, 0.75), 1.5)
		b.circle(Vector2(r.position.x - 3.0, py + dy * 0.25), 1.6, Color(0.85, 0.92, 0.98, 0.8))
		b.circle(Vector2(r.position.x - 6.0, py + 12.0), 3.0, Color(0.80, 0.88, 0.96, 0.3))


# the arcade's vaulted roof seen from above, only the stretch on screen
func _diluvi_arcade_roof(b: ShapeBatch, ar: Rect2) -> void:
	var vt: float = view_lo(440.0)
	var vb: float = view_hi(440.0)
	var y0 := maxf(ar.position.y, vt - 40.0)
	var y1 := minf(ar.end.y, vb + 40.0)
	if y1 <= y0:
		return
	# a lean-to of wet pantiles falling from the building to the pillars,
	# the courses running down the slope, a stone cornice over each pillar bay
	var tile := Color(0.50, 0.30, 0.22)
	b.rect(Rect2(ar.position.x, y0, ar.size.x, y1 - y0), tile)
	b.rect(Rect2(ar.position.x, y0, 8.0, y1 - y0), tile.lightened(0.14))
	var ty := floorf(y0 / 9.0) * 9.0
	while ty < y1:
		if ty >= y0:
			b.line(Vector2(ar.position.x + 8.0, ty), Vector2(ar.end.x - 10.0, ty), tile.darkened(0.30), 2.0)
			b.line(Vector2(ar.position.x + 8.0, ty + 3.0), Vector2(ar.end.x - 10.0, ty + 3.0), tile.lightened(0.10), 1.0)
		ty += 9.0
	var vy := floorf(y0 / 120.0) * 120.0 + 20.0
	while vy < y1:
		if vy >= y0:
			b.rect(Rect2(ar.position.x, vy - 2.5, ar.size.x - 10.0, 5.0), Color(0.62, 0.56, 0.50))
		vy += 120.0
	# the gutter along the eave over the pillars, running full
	b.rect(Rect2(ar.end.x - 10.0, y0, 10.0, y1 - y0), Color(0.50, 0.53, 0.56))
	b.rect(Rect2(ar.end.x - 8.0, y0, 6.0, y1 - y0), Color(0.40, 0.52, 0.64))
	var t := AnimClock.msec() / 1000.0
	var fy := y0 + fmod(t * 70.0, 30.0)
	while fy < y1 - 10.0:
		b.line(Vector2(ar.end.x - 5.0, fy), Vector2(ar.end.x - 5.0, fy + 10.0), Color(0.80, 0.88, 0.95, 0.7), 1.5)
		fy += 30.0


# L'Estacio's moving walkway, a steel travelator: grooved treads moving the
# carry way between black rubber handrails on glass balustrades, steel comb
# plates with a yellow edge at each end, and small arrows in the tread. Only
# the stretch on screen; one batch.
func _draw_travelator(vt: float, vb: float) -> void:
	var z := conveyor_zone
	var y0 := maxf(z.position.y, vt - 40.0)
	var y1 := minf(z.end.y, vb + 40.0)
	if y1 <= y0:
		return
	var b := ShapeBatch.new()
	var belt := Rect2(z.position.x + 16.0, y0, z.size.x - 32.0, y1 - y0)
	b.rect(Rect2(z.position.x, y0, z.size.x, y1 - y0), Color(0.62, 0.64, 0.66))
	b.rect(belt, Color(0.36, 0.38, 0.41))
	# the grooves run with the belt; the tread joints move along it
	var gx := belt.position.x + 5.0
	while gx < belt.end.x - 2.0:
		b.line(Vector2(gx, y0), Vector2(gx, y1), Color(0.28, 0.30, 0.33), 1.5)
		gx += 7.0
	var scroll := fmod(AnimClock.msec() / 1000.0 * 90.0, 40.0) * conveyor_dir.y
	var jy := floorf(y0 / 40.0) * 40.0 + fposmod(scroll, 40.0)
	while jy < y1:
		if jy > y0:
			b.line(Vector2(belt.position.x, jy), Vector2(belt.end.x, jy), Color(0.50, 0.52, 0.56), 1.5)
		jy += 40.0
	var ay := floorf(y0 / 160.0) * 160.0 + fposmod(scroll * 4.0, 160.0)
	while ay < y1:
		if ay > y0 + 12.0:
			var ac := Vector2(belt.get_center().x, ay)
			b.polygon(PackedVector2Array([ac + Vector2(0, 10.0 * conveyor_dir.y), ac + Vector2(12, -4.0 * conveyor_dir.y),
				ac + Vector2(-12, -4.0 * conveyor_dir.y)]), Color(0.95, 0.80, 0.20, 0.75))
		ay += 160.0
	# the balustrades: glass, a steel skirt, the black handrail on top
	for hx: float in [z.position.x + 2.0, z.end.x - 14.0]:
		b.rect(Rect2(hx, y0, 12.0, y1 - y0), Color(0.70, 0.82, 0.88, 0.45))
		b.rect(Rect2(hx + 3.0, y0, 6.0, y1 - y0), Color(0.10, 0.10, 0.11))
		b.rect(Rect2(hx + 3.0, y0, 2.0, y1 - y0), Color(0.30, 0.30, 0.32))
	# the comb plates and newel ends
	for ey: float in [z.position.y, z.end.y - 22.0]:
		if ey + 22.0 > y0 and ey < y1:
			b.rect(Rect2(z.position.x, ey, z.size.x, 22.0), Color(0.72, 0.74, 0.76))
			b.rect(Rect2(belt.position.x, ey + (18.0 if ey == z.position.y else 0.0), belt.size.x, 4.0), Color(0.95, 0.80, 0.20))
			for hx: float in [z.position.x + 8.0, z.end.x - 8.0]:
				b.circle(Vector2(hx, ey + 11.0), 8.0, Color(0.10, 0.10, 0.11))
	b.flush(_wc)


# the narrow pavement between a "road" strip and the building line
const ROAD_PAVEMENT := 44.0


# La Rambla proper, not the First Walk that shares its boulevard
func rambla() -> bool:
	return lvl == "street" and not tutorial_mode


func _tick_rambla(delta: float) -> void:
	var dp := dog.global_position
	_tick_whistle(delta)
	_tick_shells(delta)
	# walk across a seller's blanket and you hear about it
	for i in range(blankets.size()):
		var bl: Dictionary = blankets[i]
		bl["cd"] = maxf(0.0, float(bl["cd"]) - delta)
		var r: Rect2 = bl["rect"]
		if String(bl.get("state", "laid")) == "laid" and r.grow(4.0).has_point(dp) and float(bl["cd"]) <= 0.0:
			bl["cd"] = 3.0
			float_text(_seller_pos(r) + Vector2(0, -22), I18n.t("w_hey_hey"), Color(1, 0.9, 0.75), POP_SAY)
	# a human statue holds still until she stands and watches, then bows
	for i in range(statues.size()):
		statue_bow[i] = maxf(0.0, float(statue_bow.get(i, 0.0)) - delta)
		var sp: Vector2 = statues[i]
		if dp.distance_to(sp) < 70.0 and dog.velocity.length() < 40.0:
			statue_wait[i] = float(statue_wait.get(i, 0.0)) + delta
			if float(statue_wait[i]) >= STATUE_WATCH and float(statue_bow[i]) <= 0.0:
				statue_bow[i] = 2.2
				statue_wait[i] = -4.0      # not another bow straight away
				bones += 2
				combo.add("STATUE", 3)
				float_text(sp + Vector2(0, -34), I18n.t("w_bows"), Color(0.95, 0.9, 0.7))
		elif float(statue_wait.get(i, 0.0)) > 0.0:
			statue_wait[i] = 0.0

# stand and watch a human statue this long and it bows to her
const STATUE_WATCH := 1.0
# the whistle: the sellers bundle up their blankets and clear off for a while
const WHISTLE_FIRST := 24.0
const WHISTLE_EVERY := 42.0
const BUNDLE_SPEED := 150.0
const BUNDLE_AWAY := 8.0


func _tick_whistle(delta: float) -> void:
	whistle_t -= delta
	if whistle_t <= 0.0:
		var near: Array[Dictionary] = []
		for bl: Dictionary in blankets:
			if String(bl["state"]) == "laid" and absf((bl["rect"] as Rect2).get_center().y - cam.position.y) < 460.0:
				near.append(bl)
		if near.is_empty():
			whistle_t = 5.0
		else:
			whistle_t = WHISTLE_EVERY
			# the whistle from somewhere up the promenade: the tell for all of it
			float_text(Vector2(walk_cx, cam.position.y - 200.0), I18n.t("w_phweeet"), Color(0.9, 0.95, 1.0))
			feed.say(I18n.t("w_phweet_the_sellers_bolt"), EventFeed.Tone.LOUD)
			for bl: Dictionary in near:
				bl["state"] = "pack"
				bl["t"] = 0.0
	for bl: Dictionary in blankets:
		var st := String(bl["state"])
		if st == "laid":
			continue
		bl["t"] = float(bl["t"]) + delta
		var r: Rect2 = bl["rect"]
		var home: Vector2 = _seller_pos(r)
		match st:
			"pack":
				if float(bl["t"]) >= 0.6:
					# off to the nearer edge of the promenade, and along it
					var e := walk_edges(r.get_center().y)
					var ex := e.x + 18.0 if r.get_center().x < walk_cx else e.y - 18.0
					var along := -220.0 if int(r.position.y) % 2 == 0 else 220.0
					bl["to"] = Vector2(ex, r.get_center().y + along)
					bl["state"] = "carry"
					bl["t"] = 0.0
			"carry":
				var sp: Vector2 = bl["sp"]
				sp = sp.move_toward(bl["to"], BUNDLE_SPEED * delta)
				bl["sp"] = sp
				if sp.distance_to(bl["to"]) < 2.0:
					bl["state"] = "away"
					bl["t"] = 0.0
			"away":
				if float(bl["t"]) >= BUNDLE_AWAY:
					bl["state"] = "back"
					bl["t"] = 0.0
			"back":
				var sp2: Vector2 = bl["sp"]
				sp2 = sp2.move_toward(home, BUNDLE_SPEED * 0.7 * delta)
				bl["sp"] = sp2
				if sp2.distance_to(home) < 2.0:
					bl["state"] = "unpack"
					bl["t"] = 0.0
			"unpack":
				if float(bl["t"]) >= 0.6:
					bl["state"] = "laid"


# where a blanket seller is right now (on the move with the bundle, or by it)
func seller_at(bl: Dictionary) -> Vector2:
	return bl["sp"] if bl.has("sp") else _seller_pos(bl["rect"])


func bundle_moving(bl: Dictionary) -> bool:
	return String(bl.get("state", "laid")) in ["carry", "back"]


func _tick_shells(delta: float) -> void:
	if shell_game.is_empty():
		return
	if bool(shell_game["done"]):
		shell_game["t"] = float(shell_game["t"]) + delta
		return
	var sp: Vector2 = shell_game["pos"]
	if dog.global_position.distance_to(sp) < 34.0 and dog.velocity.length() > 200.0:
		_bust_shells("the dog ploughed through it")


func _bust_shells(_why: String) -> void:
	shell_game["done"] = true
	shell_game["t"] = 0.0
	var sp: Vector2 = shell_game["pos"]
	bones += 6
	combo.add("RIGGED", 6)
	float_text(sp + Vector2(0, -30), I18n.t("w_the_jig_is_up"), Color(1, 0.9, 0.5), POP_SAY)
	feed.say(I18n.t("w_shell_game_busted_6"), EventFeed.Tone.GOOD)
	for tw: Node2D in get_tree().get_nodes_in_group("tourists"):
		if tw.global_position.distance_to(sp) < 240.0:
			tw.cheer()
# La Castanyada's queue for the roaster, out once when the plaça comes near:
# people waiting their turn for a paper cone, facing the cart
var cast_queue_out := false


func _tick_castanyada_queue() -> void:
	if cast_queue_out or cam.position.y > LevelBuild.CAST_PLACA.y + 900.0:
		return
	cast_queue_out = true
	var qr := RandomNumberGenerator.new()
	qr.seed = 0xCA57
	for off: Vector2 in LevelBuild.CAST_QUEUE:
		var tw := Node2D.new()
		tw.set_script(load("res://entities/tourist.gd"))
		tw.z_index = 8
		add_child(tw)
		tw.setup(self, qr, LevelBuild.CAST_ROASTER_AT + off, -1.0)
		tw.stand("wait", LevelBuild.CAST_ROASTER_AT + Vector2(-26.0, 0.0))
		tw.look = "none"


# the crowd: this many tourists kept walking around the camera (El Mosaic's
# walkers are fewer; most of its tourists stand in the queue or at the
# salamander)
const CROWD_SIZE := 14
const MOSAIC_CROWD := 6


# La Rambla and El Mosaic have a crowd, and pickpockets working it. Dia de
# Partit has two of them before kick-off, and none of the tourist flock:
# the avenue is the river.
func crowded() -> bool:
	if lvl == "partit":
		return match_day != null and match_day.phase == MatchDay.Ph.PREMATCH and not tutorial_mode
	return (lvl == "street" or lvl == "guell") and not tutorial_mode


func _spawn_tourist(at: Vector2, d: float) -> Node2D:
	var tw := Node2D.new()
	tw.set_script(load("res://entities/tourist.gd"))
	tw.z_index = 8
	add_child(tw)
	tw.setup(self, crowd_rng, at, d)
	return tw


# a flock of parakeets going up: one squawk for the lot of them
var squawk_t := 0.0


func parakeet_squawk(at: Vector2) -> void:
	if elapsed < squawk_t:
		return
	squawk_t = elapsed + 1.5
	Sfx.play("squawk", randf_range(0.9, 1.1), -8.0)
	float_text(at + Vector2(0, -16), I18n.t("w_squawk"), Color(0.6, 0.9, 0.5))


# pickpockets: the first this many seconds in, then one every PP_EVERY while
# none is at work, PP_MAX a walk. The first one always goes for the owner.
const PP_FIRST := 10.0
const PP_EVERY := 28.0
const PP_MAX := 3


func _tick_crowd(delta: float) -> void:
	if not crowd_seeded:
		crowd_seeded = true
		crowd_rng.seed = 0xC40D
	var cy: float = cam.position.y
	var n := 0
	for tw: Node2D in get_tree().get_nodes_in_group("tourists"):
		if absf(tw.global_position.y - cy) > 950.0:
			tw.queue_free()
		elif tw.mode == "amble":
			n += 1
	var mosaic := lvl == "guell"
	if walk_mod != null and walk_mod.has_method("tick_crowd"):
		walk_mod.tick_crowd(self)
	if lvl == "partit":
		_spawn_partit_thief(delta, cy)
		return
	# the first fill puts people on screen too; after that they arrive from
	# off screen, so nobody pops into view
	var first_fill := n == 0
	# fewer out at first light, after dark and in rain or snow
	var want := Outdoors.crowd_here(MOSAIC_CROWD if mosaic else CROWD_SIZE)
	while n < want:
		var y := cy + crowd_rng.randf_range(-680.0, 680.0)
		if absf(y - cy) < 420.0 and not first_fill:
			y = cy + (420.0 + crowd_rng.randf_range(0.0, 300.0)) * (1.0 if crowd_rng.randf() < 0.5 else -1.0)
		if y < GATE_Y + 200.0 or y > START_Y - 60.0:
			break
		var e := walk_edges(y)
		_spawn_tourist(Vector2(crowd_rng.randf_range(e.x + 40.0, e.y - 40.0), y),
			-1.0 if crowd_rng.randf() < 0.5 else 1.0)
		n += 1
	# a pickpocket, now and then, while none is at work; never on top of a
	# boss fight or a chase home, where she has no hands free for him
	if get_tree().get_nodes_in_group("pickpockets").size() > 0 or pp_spawned >= PP_MAX:
		return
	if under_pressure():
		return
	# El Mosaic's work the gate queue, so they start at the gate
	if cy > START_Y - (100.0 if mosaic else 500.0) or cy < GATE_Y + 900.0:
		return
	pp_spawn_t -= delta
	if pp_spawn_t > 0.0:
		return
	pp_spawn_t = PP_EVERY
	var target: Node2D = human
	var is_owner := pp_spawned == 0
	if not is_owner:
		var best := INF
		for tw: Node2D in get_tree().get_nodes_in_group("tourists"):
			var d: float = tw.global_position.distance_to(dog.global_position)
			if tw.has_wallet and d > 120.0 and d < best and absf(tw.global_position.y - cy) < 300.0:
				best = d
				target = tw
		if target == human:
			return
	pp_spawned += 1
	var pe := walk_edges(cy - 260.0)
	var from := Vector2(pe.x + 50.0 if target.global_position.x > walk_cx else pe.y - 50.0, cy - 260.0)
	# at El Mosaic he steps out of the queue, when there is one in sight
	if mosaic:
		for tw: Node2D in get_tree().get_nodes_in_group("tourists"):
			if tw.mode == "queue" and absf(tw.global_position.y - cy) < 300.0 \
					and tw.global_position.distance_to(target.global_position) > 90.0:
				from = tw.global_position + Vector2(24.0, 0.0)
				break
	var pp := Node2D.new()
	pp.set_script(load("res://entities/pickpocket.gd"))
	pp.z_index = 9
	add_child(pp)
	pp.setup(self, from, target, is_owner, crowd_rng.randf() * 10.0)
	feed.say(I18n.t("w_pickpocket_watch_his_hands"), EventFeed.Tone.LOUD)


# Two thieves before kick-off. The second works a fan in the river, not the
# tourist flock this walk does not have.
func _spawn_partit_thief(delta: float, cy: float) -> void:
	if get_tree().get_nodes_in_group("pickpockets").size() > 0 or pp_spawned >= 2:
		return
	if cy > START_Y - 500.0 or cy < GATE_Y + 900.0:
		return
	pp_spawn_t -= delta
	if pp_spawn_t > 0.0:
		return
	pp_spawn_t = PP_EVERY
	var target: Node2D = human
	var is_owner := pp_spawned == 0
	if not is_owner:
		target = _fan_mark(cy)
		if target == null:
			return
	pp_spawned += 1
	var pe := walk_edges(cy - 260.0)
	var from := Vector2(pe.x + 50.0 if target.global_position.x > walk_cx else pe.y - 50.0, cy - 260.0)
	var pp := Node2D.new()
	pp.set_script(load("res://entities/pickpocket.gd"))
	pp.z_index = 9
	add_child(pp)
	pp.setup(self, from, target, is_owner, crowd_rng.randf() * 10.0)
	feed.say(I18n.t("w_pickpocket_watch_his_hands"), EventFeed.Tone.LOUD)


func _fan_mark(cy: float) -> Node2D:
	if is_instance_valid(_partit_mark) and _partit_mark.has_wallet:
		return _partit_mark
	var e := walk_edges(cy)
	_partit_mark = _spawn_tourist(Vector2(clampf(e.y - 120.0, e.x + 40.0, e.y - 40.0), cy + 80.0), -1.0)
	_partit_mark.stand("pose", _partit_mark.global_position + Vector2(0.0, -40.0))
	_partit_mark.col = Walks.of("partit").HOME_BLUE
	return _partit_mark


func on_pickpocket_lift(at: Vector2, from_owner: bool) -> void:
	float_text(at + Vector2(0, -30), I18n.t("w_hey_my_wallet") if not from_owner else "!", Color(1, 0.6, 0.5), POP_SAY)
	feed.say(I18n.t("w_your_wallet_stop_him") if from_owner else I18n.t("w_a_wallet_stop_him"), EventFeed.Tone.BAD)


const PP_WHY := {"bump": "BOWLED OVER!", "tangle": "TANGLED!", "owner": "HUMAN BOWLING!",
	"blanket": "TRIPPED!", "slip": "SLIP!"}


func on_pickpocket_stopped(at: Vector2, why: String, lost: bool, mark: Node2D, from_owner: bool) -> void:
	Sfx.play("thud", 1.1, -6.0)
	float_text(at + Vector2(0, -28), String(PP_WHY.get(why, I18n.t("w_got_him"))), Color(1, 0.9, 0.5))
	if lost:
		# stopped, but the wallet went down the hole: a stop that earns nothing
		float_text(at + Vector2(0, -8), I18n.t("w_plop"), Color(0.8, 0.85, 1.0))
		feed.say(I18n.t("w_it_went_down_the_drain"), EventFeed.Tone.BAD)
		if from_owner:
			owner_wallet_taken = false
			owner_wallet_lost = true
		return
	thieves_stopped += 1
	wallets_returned += 1
	var pay := 15 if from_owner else 8
	bones += pay
	combo.add("THIEF", 10)
	if from_owner:
		owner_wallet_taken = false
		feed.say(I18n.t("w_your_human_s_wallet_is_back") % pay, EventFeed.Tone.GOOD)
	else:
		if mark != null and is_instance_valid(mark) and "has_wallet" in mark:
			mark.has_wallet = true
		feed.say(I18n.t("w_wallet_saved") % pay, EventFeed.Tone.GOOD)
	# the crowd round about applauds the dog
	for tw: Node2D in get_tree().get_nodes_in_group("tourists"):
		if tw.global_position.distance_to(at) < 260.0:
			tw.cheer()
	_update_hud()


func on_pickpocket_escaped(from_owner: bool) -> void:
	feed.say(I18n.t("w_he_got_away"), EventFeed.Tone.BAD)
	if from_owner:
		owner_wallet_taken = false
		owner_wallet_lost = true


func on_pickpocket_busted(at: Vector2) -> void:
	# seen off before the lift
	thieves_stopped += 1
	bones += 4
	combo.add("BUSTED", 5)
	float_text(at + Vector2(0, -26), I18n.t("w_busted"), Color(1, 0.9, 0.5))


func _seller_pos(r: Rect2) -> Vector2:
	# the seller stands on the promenade side of the blanket
	var inward := 1.0 if r.get_center().x < walk_cx else -1.0
	return Vector2(r.get_center().x + inward * (r.size.x * 0.5 + 16.0), r.get_center().y)


func _draw_rambla_static(vt: float, vb: float) -> void:
	Walks.of("street").draw_pavement_waves(self, _wc, vt, vb)
	Walks.of("street").draw_tree_leaf_drifts(self, _wc, vt, vb)
	# the round pavement mosaic in the square: Joan Miro's Pla de l'Os mosaic
	var mc: Vector2 = LevelBuild.RAMBLA_MOSAIC
	var mr: float = LevelBuild.RAMBLA_MOSAIC_R
	if mc.y > vt - 100.0 and mc.y < vb + 100.0:
		Walks.of("street").draw_miro_mosaic(_wc, mc, mr)
	# the dropped ice cream: the cone, upside down in its pink puddle
	var ic: Vector2 = LevelBuild.RAMBLA_ICECREAM
	if ic.y > vt - 40.0 and ic.y < vb + 40.0:
		_wc.polygon(PackedVector2Array([ic + Vector2(-3, -2), ic + Vector2(12, -9), ic + Vector2(10, -1)]), Color(0.85, 0.66, 0.40))
		_wc.circle(ic + Vector2(-2, 1), 6.0, Color(0.98, 0.84, 0.88))


func _draw_rambla(vt: float, vb: float) -> void:
	_draw_section("rambla_static", [], vt, vb, _draw_rambla_static)
	var b := _wc
	# the blankets and their goods, and the seller beside each; bundled up
	# and carried off when the whistle goes
	for bl: Dictionary in blankets:
		var r: Rect2 = bl["rect"]
		if r.end.y < vt - 240.0 or r.position.y > vb + 240.0:
			continue
		var bst := String(bl.get("state", "laid"))
		if bst != "laid":
			var sat := seller_at(bl)
			if bst in ["pack", "unpack"]:
				b.rect(Rect2(r.get_center() - Vector2(20, 14), Vector2(40, 28)), Color(0.86, 0.84, 0.80))
			b.circle(sat + Vector2(2, 3), 11.0, Color(0, 0, 0, 0.18))
			b.circle(sat, 11.0, Color(0.20, 0.24, 0.32))
			b.circle(sat + Vector2(0, -3), 6.5, Color(0.36, 0.24, 0.17))
			if bst in ["carry", "away", "back"]:
				# the whole stall in a sheet over his shoulder
				b.circle(sat + Vector2(12, 4), 13.0, Color(0.86, 0.84, 0.80))
				b.circle(sat + Vector2(10, 2), 9.0, Color(0.93, 0.92, 0.89))
				b.line(sat + Vector2(4, -4), sat + Vector2(10, -8), Color(0.55, 0.50, 0.45), 2.0)
			continue
		b.rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.16))
		# a white sheet, tasselled at its ends, with the fold still in it
		for tx in range(int(r.size.y / 6.0)):
			for side: float in [r.position.x - 3.0, r.end.x]:
				b.rect(Rect2(side, r.position.y + 3.0 + float(tx) * 6.0, 3.0, 2.0), Color(0.80, 0.78, 0.74))
		b.rect(r, Color(0.84, 0.82, 0.78))
		b.rect(Rect2(r.position, r.size - Vector2(2, 2)), Color(0.92, 0.91, 0.88))
		b.line(Vector2(r.get_center().x, r.position.y + 2.0), Vector2(r.get_center().x, r.end.y - 3.0), Color(0.82, 0.80, 0.76), 1.5)
		var goods := String(bl["goods"])
		# the cords at the corners, gathered to the seller's hand: one pull
		# and the whole stall is a bundle
		var sp: Vector2 = bl["sp"]
		for corner: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
			b.line(corner, corner.lerp(sp, 0.35), Color(0.30, 0.30, 0.34, 0.8), 1.2)
		b.line(Vector2(r.position.x + 2.0, r.get_center().y), Vector2(r.end.x - 3.0, r.get_center().y), Color(0.84, 0.82, 0.78), 1.0)
		var bi := posmod(int(r.position.y), 7)
		for gi in range(6):
			# laid out by hand: not quite a grid, not quite straight
			var jx := float((gi * 5 + bi) % 7) - 3.0
			var jy := float((gi * 3 + bi) % 5) - 2.0
			var gp := r.position + Vector2(13.0 + float(gi % 3) * 24.0 + jx, 14.0 + float(gi / 3) * 23.0 + jy)
			var tilt := (float((gi + bi) % 5) - 2.0) * 0.18
			_draw_blanket_good(b, goods, gp, tilt, gi + bi)
		NpcFigure.person(b, sp, Vector2.DOWN, bi * 7 + 3, -1.0, {"top": Color(0.20, 0.24, 0.32), "skin": Color(0.36, 0.24, 0.17),
			"hair": Color(0.12, 0.10, 0.10), "hair_style": "short", "arms": NpcFigure.Arms.READY})
	# the shell game: a cardboard box, three cups, the man working it and his
	# shills leaning in; scattered and gone once it is busted
	if not shell_game.is_empty():
		var sg: Vector2 = shell_game["pos"]
		if sg.y > vt - 80.0 and sg.y < vb + 80.0:
			var busted := bool(shell_game["done"])
			var sbox := Rect2(sg.x - 22.0, sg.y - 14.0, 44.0, 28.0)
			box_shadow(b, sbox, 3.0, 5.0)
			clay_slab(b, sbox, 3.0, Color(0.66, 0.50, 0.32), 2.0)
			b.line(Vector2(sg.x - 21.0, sg.y), Vector2(sg.x + 20.0, sg.y), Color(0.52, 0.38, 0.24), 1.5)
			var tt2 := AnimClock.msec() / 1000.0
			for k in range(3):
				var cx := sg.x - 12.0 + float(k) * 12.0
				var cup := Vector2(cx + (0.0 if busted else sin(tt2 * 6.0 + float(k) * 2.1) * 6.0), sg.y)
				if busted:
					cup = sg + Vector2(-30.0 + float(k) * 34.0, 22.0 - float(k % 2) * 40.0)
				b.circle(cup + Vector2(1.0, 1.6), 5.0, Color(0, 0, 0, 0.22))
				b.circle(cup, 5.0, Color(0.16, 0.16, 0.18))
				b.circle(cup + Vector2(-0.6, -0.6), 3.8, Color(0.32, 0.32, 0.36))
				b.circle(cup + Vector2(-1.6, -1.6), 1.4, Color(0.70, 0.70, 0.74))
			if not busted:
				# the man with the cups, a hand on the nearest two, and his shills
				var slide := sin(tt2 * 6.0) * 6.0
				NpcFigure.person(b, sg + SHELL_MAN, Vector2.DOWN, 6, -1.0, {"top": Color(0.34, 0.29, 0.25), "skin": Color(0.72, 0.56, 0.42),
					"headwear": "cap", "headwear_col": Color(0.24, 0.25, 0.28), "hands": [sg + Vector2(-13.0 + slide, -7.0), sg + Vector2(13.0 - slide, -7.0)]})
				for k in range(4):
					var on := shill_at(sg, k)
					NpcFigure.person(b, on, sg - on, 30 + k * 7, -1.0, {"arms": NpcFigure.Arms.BEHIND if k % 2 == 0 else NpcFigure.Arms.READY, "size": 0.94,
						"top": [Color(0.55, 0.40, 0.60), Color(0.35, 0.55, 0.45), Color(0.70, 0.50, 0.30), Color(0.40, 0.45, 0.60)][k]})
	# the human statues: a box, and a figure painted all one metal colour
	var t := AnimClock.msec() / 1000.0
	for i in range(statues.size()):
		var sp: Vector2 = statues[i]
		if sp.y < vt - 60.0 or sp.y > vb + 60.0:
			continue
		var paint := Color(0.80, 0.66, 0.30) if i % 2 == 0 else Color(0.72, 0.74, 0.76)
		var box := Rect2(sp.x - 16.0, sp.y - 16.0, 32.0, 32.0)

		var bow := float(statue_bow.get(i, 0.0))
		Walks.of("street").draw_statue_dressing(self, b, sp, i, paint, bow, t)
		var lean := Vector2(0, 8.0 * sin(clampf(bow / 2.2, 0.0, 1.0) * PI)) if bow > 0.0 else Vector2.ZERO
		# the figure, painted head to foot in one metal: shoulders, the arm
		# held out frozen (it drops for the bow), the head under a hat, and
		# a hard sheen on the lit side that says paint, not skin
		var arm := sp + (Vector2(20, 10) if bow <= 0.0 else Vector2(8, 15))
		var hp := sp + Vector2(0, 1.3) + lean
		NpcFigure.person(b, sp + lean * 0.5, Vector2.DOWN, i, -1.0, {"top": paint, "legs": paint.darkened(0.2), "skin": paint.lightened(0.06),
			"hair": paint.darkened(0.14), "hair_style": "curly", "headwear": "sunhat" if i % 2 == 1 else "none", "headwear_col": paint.darkened(0.08),
			"coat": true, "hands": [arm, Vector2.INF]})
		b.circle(hp + Vector2(-2.6, -2.8), 1.6, Color(paint.lightened(0.6), 0.8))
		# the hat for coins on the paving in front
		b.circle(sp + Vector2(-2, 25), 7.0, Color(0.10, 0.09, 0.09))
		b.circle(sp + Vector2(-2.4, 24.4), 5.4, Color(0.20, 0.18, 0.18))
		b.circle(sp + Vector2(-4, 23.5), 1.7, Color(0.95, 0.82, 0.30))
		b.circle(sp + Vector2(-0.5, 25.5), 1.5, Color(0.84, 0.70, 0.26))
		if bow <= 0.0 and float(statue_wait.get(i, 0.0)) > 0.3:
			# the eyes slide towards her, under the brim: it is alive
			for ex: float in [-2.6, 2.6]:
				b.circle(hp + Vector2(ex, 6.2), 1.7, Color(0.98, 0.96, 0.92))
				b.circle(hp + Vector2(ex + 0.6 * sin(t * 3.0), 6.6), 0.9, Color(0.1, 0.1, 0.1))
	if florista != null:
		florista.draw(self, b, vt, vb)


# The Canaletes fountain: a cast-iron column with four taps and a lamp on
# top, painted black, on a round step.
func _draw_canaletes(f: Vector2) -> void:
	Walks.of("street").draw_canaletes(self, _wc, f)


# an open paper fan: its leaf in pleats round the pivot, `a` the way it opens
func _paper_fan(at: Vector2, a: float, r: float, col: Color) -> void:
	var n := 8
	var rim := PackedVector2Array([at])
	for k in range(n + 1):
		rim.append(at + Vector2.from_angle(a + (float(k) / float(n) - 0.5) * 2.1) * r)
	Things.card(_wc, rim, col)
	for k in range(0, n, 2):
		_wc.draw_colored_polygon(PackedVector2Array([at, rim[k + 1], rim[k + 2]]), col.darkened(0.16))
	_wc.draw_circle(at, 1.6, Color(0.30, 0.20, 0.12))


# A busker, from above: shoulders and a head of hair, a guitar slung across
# the front with the strumming hand going, the case lying open on the paving
# beside him with the day's coins in it, and notes going up. Colours come from
# where he stands, so the same busker always wears the same jumper.
func _draw_busker(pf: Vector2, idx: int, pt: float) -> void:
	var k := int(absf(pf.x * 3.0 + pf.y))
	var jumper: Color = [Color(0.52, 0.34, 0.54), Color(0.24, 0.46, 0.50), Color(0.30, 0.48, 0.30), Color(0.30, 0.34, 0.52)][k % 4]
	var hair: Color = [Color(0.20, 0.14, 0.10), Color(0.46, 0.28, 0.14), Color(0.12, 0.11, 0.11)][k % 3]
	var skin: Color = [Color(0.86, 0.70, 0.56), Color(0.64, 0.44, 0.32), Color(0.92, 0.76, 0.62)][(k / 3) % 3]
	var wood := Color(0.86, 0.50, 0.20)
	# the open case, on the paving to his right: lid, red lining, coins
	var cs := pf + Vector2(28.0, 13.0)
	contact_shadow(_wc, cs, 14.0, 2.0, 0.16)
	_wc.draw_colored_polygon(round_rect_pts(Rect2(cs.x - 14.0, cs.y - 7.0, 28.0, 15.0), 6.0), Color(0.16, 0.12, 0.10))
	_wc.draw_colored_polygon(round_rect_pts(Rect2(cs.x - 12.0, cs.y - 5.0, 24.0, 11.0), 5.0), Color(0.62, 0.14, 0.18))
	_wc.draw_colored_polygon(round_rect_pts(Rect2(cs.x - 11.0, cs.y - 4.5, 12.0, 5.0), 2.5), Color(0.76, 0.24, 0.26))
	for c in range(4):
		var cp := cs + Vector2(-7.0 + float((k + c * 5) % 14), -2.0 + float((k + c * 3) % 5))
		_wc.draw_circle(cp, 1.9, Color(0.70, 0.56, 0.20))
		_wc.draw_circle(cp + Vector2(-0.4, -0.4), 1.3, Color(0.98, 0.86, 0.38))
	# the busker, one hand up the neck, one strumming over the sound hole
	var strum := sin(pt * 9.0 + float(idx)) * 2.6
	NpcFigure.person(_wc, pf, Vector2.DOWN, k, -1.0, {"top": jumper, "hair": hair, "skin": skin, "hair_style": ["curly", "long", "bun"][k % 3],
		"hands": [pf + Vector2(16.0, 6.0), pf + Vector2(-7.0, 14.0 + strum)]})
	# the guitar, slung across the front: body low on his left, neck up to his right
	var gb := pf + Vector2(-7.0, 13.0)
	var gn := pf + Vector2(20.0, 4.0)
	var ga := (gn - gb).normalized()
	Things.turned(_wc, gb, ga, [[-9.0, 5.4], [-4.0, 7.6], [2.0, 4.8], [6.0, 5.8], [9.5, 3.6]], wood, 0.26)
	Things.rod(_wc, gb + ga * 9.0, gn, 2.8, Color(0.42, 0.28, 0.17))
	Things.box(_wc, gn + ga * 3.0, ga, 7.0, 5.0, Color(0.24, 0.16, 0.10), 0.7, 0.0)
	_wc.draw_circle(gb + ga * 2.0, 2.5, Color(0.14, 0.09, 0.06))
	_wc.draw_line(gb - ga * 5.0, gn, Color(0.95, 0.92, 0.82, 0.7), 0.7)
	for hand: Vector2 in [pf + Vector2(15.0, 7.0), gb + ga * 1.0 + Vector2(0.0, strum)]:
		Things.ball(_wc, hand, 2.8, skin, 0.14, 0.7)
	# music, going up
	for i in range(2):
		var ny := fmod(pt * 22.0 + i * 20.0, 44.0)
		var np := pf + Vector2(14.0 + i * 10.0 - ny * 0.2, -14.0 - ny)
		var na := clampf(1.0 - ny / 44.0, 0.0, 1.0) * 0.8
		_wc.draw_circle(np, 3.0, Color(1, 1, 1, na))
		_wc.draw_line(np + Vector2(2.5, -1), np + Vector2(2.5, -9), Color(1, 1, 1, na), 1.5)


# the ice cream cart's striped umbrella, overhead (draw_overhead_piece)
func _icecream_brolly(b: ShapeBatch, st: Vector2) -> void:
	for k in range(8):
		var a := TAU * float(k) / 8.0
		b.polygon(PackedVector2Array([st, st + Vector2.from_angle(a) * ICECREAM_BROLLY_R,
			st + Vector2.from_angle(a + TAU / 8.0) * ICECREAM_BROLLY_R]),
			Color(0.95, 0.45, 0.55, 0.85) if k % 2 == 0 else Color(0.98, 0.96, 0.92, 0.85))
	b.circle(st, 3.0, Color(0.4, 0.35, 0.3))


# the bandstand's octagonal roof over its eight iron posts, overhead
# (draw_overhead_piece): a ring of eight green copper panels round an open
# lantern, the post heads showing where they meet it
func _bandstand_roof(b: ShapeBatch, bs: Vector2) -> void:
	var r: float = LevelBuild.BANDSTAND_R
	for i in range(8):
		var a0 := TAU * float(i) / 8.0 + PI / 8.0
		var a1 := TAU * float(i + 1) / 8.0 + PI / 8.0
		var pan := PackedVector2Array([bs + Vector2.from_angle(a0) * (r + 14.0), bs + Vector2.from_angle(a1) * (r + 14.0),
			bs + Vector2.from_angle(a1) * (r - 12.0), bs + Vector2.from_angle(a0) * (r - 12.0)])
		b.polygon(pan, Color(0.30, 0.52, 0.46) if i % 2 == 0 else Color(0.26, 0.46, 0.41))
	b.circle(bs, 9.0, Color(0.36, 0.58, 0.51))
	for bp: Vector2 in park_posts:
		b.circle(bp, 5.0, Color(0.16, 0.17, 0.19))


# A La Rambla stall by what it sells. Same footprint as a market stall
# (STALL_BODY_SIZE), so bodies, wrap points and blockers are unchanged.
func _draw_cellar(c: Rect2) -> void:
	var b := ShapeBatch.new()
	var steel := Color(0.40, 0.41, 0.44)
	var tread := Color(0.54, 0.55, 0.58)
	b.rect(Rect2(c.position + Shade.light * 4.0, c.size).grow(3.0), Color(0, 0, 0, 0.18))
	b.rect(c.grow(3.0), Color(0.60, 0.58, 0.54))
	var lw := c.size.x * 0.24
	var hole := Rect2(c.position.x + lw, c.position.y + 3.0, c.size.x - lw * 2.0, c.size.y - 6.0)
	for side in range(2):
		var leaf := Rect2(c.position.x if side == 0 else c.end.x - lw, c.position.y, lw, c.size.y)
		b.rect(leaf, steel)
		b.rect(Rect2(leaf.position.x, leaf.position.y, leaf.size.x, 2.0), steel.lightened(0.25))
		var ty := leaf.position.y + 5.0
		var k := 0
		while ty < leaf.end.y - 4.0:
			var x0 := leaf.position.x + (3.0 if k % 2 == 0 else 6.0)
			b.line(Vector2(x0, ty), Vector2(x0 + 3.5, ty + 2.0), tread, 1.4)
			ty += 6.0
			k += 1
		var hx := leaf.end.x - 2.0 if side == 0 else leaf.position.x
		for hy: float in [leaf.position.y + 8.0, leaf.end.y - 14.0]:
			b.rect(Rect2(hx, hy, 2.0, 6.0), Color(0.16, 0.16, 0.18))
	b.rect(hole, Color(0.06, 0.06, 0.07))
	# the treads, lit where the daylight reaches down into it
	var n := 5
	for k in range(n):
		var sy := hole.end.y - float(k + 1) * hole.size.y / float(n + 1)
		b.rect(Rect2(hole.position.x, sy, hole.size.x, 4.0),
			Color(0.36, 0.32, 0.28, 0.85 - 0.15 * float(k)))
	# the delivery: two crates on a sack truck beside the hatch
	var tx := c.end.x + 6.0
	b.line(Vector2(tx + 2.0, c.position.y + 6.0), Vector2(tx + 2.0, c.position.y + 46.0), Color(0.22, 0.22, 0.24), 2.0)
	for cr in range(2):
		var cy := c.position.y + 8.0 + float(cr) * 18.0
		b.rect(Rect2(tx + 4.0, cy, 18.0, 16.0), Color(0.62, 0.46, 0.28))
		b.rect(Rect2(tx + 4.0, cy, 18.0, 3.0), Color(0.72, 0.56, 0.36))
		b.line(Vector2(tx + 4.0, cy + 9.0), Vector2(tx + 22.0, cy + 9.0), Color(0.48, 0.34, 0.20), 1.2)
	b.circle(Vector2(tx + 4.0, c.position.y + 47.0), 3.0, Color(0.12, 0.12, 0.13))
	b.circle(Vector2(tx + 20.0, c.position.y + 47.0), 3.0, Color(0.12, 0.12, 0.13))
	b.flush(_wc)


# people browsing at a La Rambla stall, pressed up to its front: not solid,
# so they stand close enough to the counter that nobody walks through them
const BROWSER_SHIRTS := [Color(0.86, 0.30, 0.28), Color(0.25, 0.45, 0.70), Color(0.92, 0.84, 0.62),
	Color(0.30, 0.52, 0.36), Color(0.62, 0.40, 0.62), Color(0.95, 0.95, 0.92)]
const BROWSER_HAIR := [Color(0.16, 0.12, 0.10), Color(0.42, 0.28, 0.16), Color(0.80, 0.66, 0.40), Color(0.30, 0.30, 0.32)]
const BROWSER_SKIN := [Color(0.92, 0.76, 0.62), Color(0.62, 0.44, 0.32), Color(0.82, 0.64, 0.50), Color(0.45, 0.30, 0.22)]


func _draw_browsers(b: ShapeBatch, r: Rect2, i: int) -> void:
	# the counter faces the middle of the promenade
	var face_right := r.get_center().x < 640.0
	var fwd := Vector2.LEFT if face_right else Vector2.RIGHT
	var fx := r.end.x + 12.0 if face_right else r.position.x - 12.0
	var count := Outdoors.crowd_here(2 + (i % 2), 0)
	for k in range(count):
		var h := (i * 7 + k * 13) % 97
		var p := Vector2(fx + float(h % 5) - 2.0, r.position.y + 10.0 + float(k) * (r.size.y - 16.0) / float(maxi(count - 1, 1)))
		var lean := fwd.rotated((float(h % 7) - 3.0) * 0.08)
		b.circle(p + Vector2(3, 4), 10.0, Color(0, 0, 0, 0.16))
		HumanAppearance.draw_torso(b, p, lean, Vector2(8.0, 10.5), BROWSER_SHIRTS[h % BROWSER_SHIRTS.size()])
		HumanAppearance.draw_head(b, p + lean * 3.0, lean, 6.0, BROWSER_SKIN[h % BROWSER_SKIN.size()],
			BROWSER_HAIR[(h / 3) % BROWSER_HAIR.size()], ["short", "long", "curly", "bun"][h % 4])


# one thing on a seller's blanket, drawn as itself
func _draw_blanket_good(b: ShapeBatch, goods: String, p: Vector2, tilt: float, k: int) -> void:
	var ax := Vector2.RIGHT.rotated(tilt)
	var ay := ax.orthogonal()
	match goods:
		"shades":
			# a pair of sunglasses, folded: two lenses, the bridge, the arms
			var frame: Color = [Color(0.08, 0.08, 0.10), Color(0.46, 0.28, 0.16), Color(0.92, 0.90, 0.86), Color(0.70, 0.16, 0.18)][k % 4]
			for s: float in [-1.0, 1.0]:
				var lc := p + ax * 5.0 * s
				b.circle(lc, 4.4, frame)
				b.circle(lc, 3.2, Color(0.12, 0.14, 0.18))
				b.circle(lc - Vector2(1.2, 1.2), 1.0, Color(1, 1, 1, 0.6))
				b.line(lc - ay * 3.6 + ax * 3.0 * s, lc - ay * 3.6 - ax * 3.0 * s, frame, 1.2)
			b.line(p - ax * 1.2, p + ax * 1.2, frame, 1.6)
		"bags":
			# a handbag: a soft trapezoid body, the strap up over it, a clasp
			var col: Color = [Color(0.66, 0.46, 0.28), Color(0.12, 0.12, 0.14), Color(0.72, 0.18, 0.22), Color(0.90, 0.86, 0.76)][k % 4]
			var body := PackedVector2Array([p - ax * 8.0 + ay * 6.0, p + ax * 8.0 + ay * 6.0,
				p + ax * 6.0 - ay * 3.0, p - ax * 6.0 - ay * 3.0])
			b.polygon(body, col)
			b.line(p - ax * 4.0 - ay * 3.0, p - ax * 2.0 - ay * 8.0, col.darkened(0.3), 1.6)
			b.line(p - ax * 2.0 - ay * 8.0, p + ax * 2.0 - ay * 8.0, col.darkened(0.3), 1.6)
			b.line(p + ax * 2.0 - ay * 8.0, p + ax * 4.0 - ay * 3.0, col.darkened(0.3), 1.6)
			b.circle(p + ay * 0.5, 1.4, Color(0.86, 0.74, 0.34))
		_:
			# toys: a football, a light-up spinner, a little plush bear
			match k % 3:
				0:
					b.circle(p, 5.0, Color(0.96, 0.96, 0.94))
					b.circle(p, 2.0, Color(0.12, 0.12, 0.14))
					for a in range(5):
						b.circle(p + Vector2.from_angle(TAU * float(a) / 5.0 + tilt) * 4.0, 1.0, Color(0.12, 0.12, 0.14))
				1:
					for a in range(3):
						var bl := Vector2.from_angle(TAU * float(a) / 3.0 + tilt)
						b.line(p, p + bl * 7.0, [Color(0.95, 0.3, 0.6), Color(0.3, 0.8, 0.95), Color(0.98, 0.85, 0.3)][a], 2.4)
					b.circle(p, 2.2, Color(0.95, 0.95, 0.9))
				_:
					b.circle(p + ay * 2.0, 4.6, Color(0.66, 0.46, 0.30))
					b.circle(p - ay * 3.0, 3.6, Color(0.70, 0.50, 0.32))
					b.circle(p - ay * 3.0 - ax * 3.0 - ay * 2.0, 1.6, Color(0.56, 0.38, 0.24))
					b.circle(p - ay * 3.0 + ax * 3.0 - ay * 2.0, 1.6, Color(0.56, 0.38, 0.24))
					b.circle(p - ay * 2.4, 0.8, Color(0.1, 0.1, 0.1))


# how far past the view a stall is still drawn: its awning, the browsers at
# its side and their shadows reach this far from its centre
const STALL_CULL := 120.0


func _draw_rambla_stall(st: Vector2, kind: String, i: int) -> void:
	var b := ShapeBatch.new()
	if _wc != null:
		b.lod = _wc.lod
	var r := Rect2(st.x - 48.0, st.y - 28.0, 96.0, 56.0)
	Walks.of("street").draw_rambla_stall(self, b, st, kind, i)
	if kind == "icecream" and not Outdoors.icecream_open(Game.weather, Game.hour):
		# shut: a cover drawn over the cart and tied down, nobody queueing
		var cv := Rect2(st.x - 32.0, st.y - 20.0, 64.0, 40.0)
		b.rect(cv, Color(0.30, 0.42, 0.50))
		b.rect(cv.grow(-4.0), Color(0.36, 0.49, 0.57))
		for tx: float in [-16.0, 16.0]:
			b.line(Vector2(st.x + tx, cv.position.y), Vector2(st.x + tx, cv.end.y), Color(0.20, 0.18, 0.16), 1.6)
	elif kind == "icecream":
		# the cart is narrower than a stall: they queue at its side
		_draw_browsers(b, r.grow_individual(-18.0, 0.0, -18.0, 0.0), i)
	elif kind != "caricature":
		_draw_browsers(b, r, i)
	if kind != "icecream" and kind != "caricature" and kind != "painter":
		# the counter's edges, plasticine-soft: a lit lip along the top and
		# left, a dark rim along the bottom and right where it turns away
		b.line(Vector2(r.position.x + 1.0, r.position.y + 1.5), Vector2(r.end.x - 2.0, r.position.y + 1.5), Color(1, 1, 1, 0.26), 3.0)
		b.line(Vector2(r.position.x + 1.5, r.position.y + 1.0), Vector2(r.position.x + 1.5, r.end.y - 2.0), Color(1, 1, 1, 0.20), 3.0)
		b.line(Vector2(r.position.x + 2.0, r.end.y - 1.5), Vector2(r.end.x, r.end.y - 1.5), Color(0, 0, 0, 0.26), 3.0)
		b.line(Vector2(r.end.x - 1.5, r.position.y + 2.0), Vector2(r.end.x - 1.5, r.end.y), Color(0, 0, 0, 0.30), 3.0)
	b.flush(_wc)


# BAR LA PENYA leaves a bowl out by the door. Low, so the leash clears it.
func _draw_water_bowl(f: Vector2) -> void:
	contact_shadow(_wc, f, 9.0, 3.2, 0.22)
	_wc.draw_circle(f, 8.2, Color(0.74, 0.76, 0.78))
	_wc.draw_circle(f + Vector2(0.4, 0.6), 5.4, Color(0.28, 0.46, 0.60))
	_wc.draw_circle(f + Vector2(-1.8, -1.6), 1.5, Color(0.84, 0.93, 0.98, 0.9))


# the ping-pong table: concrete, a net across it, a white line round
func _draw_pingpong(st: Vector2) -> void:
	var r := Rect2(st.x - 44.0, st.y - 24.0, 88.0, 48.0)
	contact_shadow(_wc, st, 44.0, 8.0, 0.22)
	var b := ShapeBatch.new()
	if _wc != null:
		b.lod = _wc.lod
	b.rect(r, Color(0.36, 0.48, 0.44))
	b.rect(r.grow(-1.5), Color(0.92, 0.92, 0.88))
	b.rect(r.grow(-3.0), Color(0.42, 0.56, 0.50))
	# white doubles centerline dividing service boxes
	b.line(Vector2(r.position.x + 3.0, st.y), Vector2(r.end.x - 3.0, st.y), Color(0.94, 0.94, 0.90, 0.85), 1.2)
	# perforated stainless steel net plate (xarxa metallica Benito)
	b.line(Vector2(st.x, r.position.y - 4.0), Vector2(st.x, r.end.y + 4.0), Color(0.70, 0.72, 0.76), 3.2)
	b.line(Vector2(st.x + 1.0, r.position.y - 4.0), Vector2(st.x + 1.0, r.end.y + 4.0), Color(0.42, 0.44, 0.46), 1.0)
	for ny in range(7):
		var py := r.position.y + 4.0 + float(ny) * 6.0
		b.circle(Vector2(st.x, py), 1.0, Color(0.22, 0.24, 0.26))
	b.circle(Vector2(st.x, r.position.y - 4.0), 2.2, Color(0.35, 0.35, 0.38))
	b.circle(Vector2(st.x, r.end.y + 4.0), 2.2, Color(0.35, 0.35, 0.38))
	# two ping-pong paddles (pales) left on table corner
	# red paddle (face up)
	b.line(st + Vector2(33.0, -11.0), st + Vector2(39.0, -8.0), Color(0.68, 0.52, 0.36), 2.2)
	b.circle(st + Vector2(28.0, -14.0), 4.2, Color(0.85, 0.22, 0.18))
	# black paddle (underneath)
	b.line(st + Vector2(36.0, -19.0), st + Vector2(42.0, -21.0), Color(0.68, 0.52, 0.36), 2.0)
	b.circle(st + Vector2(32.0, -18.0), 4.0, Color(0.18, 0.18, 0.20))
	# white celluloid ball (pilota)
	b.circle(st + Vector2(-16.0, 10.0) + Shade.light * 1.0, 2.0, Color(0, 0, 0, 0.15))
	b.circle(st + Vector2(-16.0, 10.0), 2.0, Color(0.98, 0.98, 0.95))
	b.circle(st + Vector2(-16.5, 9.5), 0.8, Color(1, 1, 1))
	b.flush(_wc)


# A playground: a soft red surface, a slide, a pair of swings, and a sandpit
# (whose sand is a patch the level lays at the same spot).
# a rectangle with rounded corners, in one colour
func _soft_rect(b: ShapeBatch, r: Rect2, rad: float, col: Color) -> void:
	rad = minf(rad, minf(r.size.x, r.size.y) * 0.5)
	b.rect(Rect2(r.position.x + rad, r.position.y, r.size.x - rad * 2.0, r.size.y), col)
	b.rect(Rect2(r.position.x, r.position.y + rad, r.size.x, r.size.y - rad * 2.0), col)
	for cx: float in [r.position.x + rad, r.end.x - rad]:
		for cy: float in [r.position.y + rad, r.end.y - rad]:
			b.circle(Vector2(cx, cy), rad, col)


# El Parc's playground (systems/parc.gd); El Barri's square asks main
func _playground(b: ShapeBatch, pg: Rect2) -> void:
	Walks.of("park").playground(self, b, pg)


func _draw_palm(c: Object, p: Vector2) -> void:
	_palm_ground(c, p)
	var crown := ShapeBatch.new()
	_palm_crown(crown, p)
	crown.flush(c)


# a palm's shadow copies the frond pattern, which is what makes the beach read
# as glaring midday sun
func _palm_ground(c: Object, p: Vector2) -> void:
	var sh := p + Shade.light * 40.0
	for j in range(7):
		var sa := TAU * float(j) / 7.0 + p.x * 0.01 + p.y * 0.007
		c.draw_line(sh, sh + Vector2.from_angle(sa) * 34.0,
			Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.14), 7.0)


# a palm's crown (world/woods.gd), nodding in the sea breeze
# (still: on a layer drawn once, where it could only freeze mid-nod)
func _palm_crown(crown: ShapeBatch, p: Vector2, _trunk := true, still := false) -> void:
	Woods.palm(crown, p, 40.0, p.x * 0.01 + p.y * 0.007, 0.0 if still else AnimClock.msec() / 1000.0)


func _palm_trunk(b: Object, p: Vector2) -> void:
	b.circle(p, 9.0, Color(0.34, 0.26, 0.17))
	b.circle(p + Vector2(-2, -2), 6.0, Color(0.48, 0.38, 0.25))
	b.circle(p + Vector2(5, 4), 3.4, Color(0.28, 0.22, 0.14))
	b.circle(p + Vector2(-4, 5), 3.0, Color(0.28, 0.22, 0.14))


func _draw_lamppost(p: Vector2) -> void:
	LampArt.ground(_wc, p, POLE_RADIUS, SHADOW_COL)
	# (its head, up top, is overhead: _lamp_head)


# a lamppost's head. Overhead (draw_overhead_piece): the rope wound on the
# column runs under it.
func _lamp_head(b: ShapeBatch, p: Vector2) -> void:
	var lit := Game.lamp_glow()
	var glass := SkyLook.light(Color(1.0, 0.96, 0.80), night_cm.color) if lit > 0.0 else Color(0.86, 0.92, 0.95)
	LampArt.head(b, p, lit, glass, SkyLook.light(Color(1.0, 0.90, 0.62, 0.50 * lit), night_cm.color))


# A rounded rectangle as one polygon: four corners of three steps each. One
# polygon is one batched run, where four circles and two rects would be six.
static func round_rect_pts(r: Rect2, rad: float) -> PackedVector2Array:
	var k := minf(rad, minf(r.size.x, r.size.y) * 0.5)
	var cs := [Vector2(r.end.x - k, r.position.y + k), Vector2(r.end.x - k, r.end.y - k),
		Vector2(r.position.x + k, r.end.y - k), Vector2(r.position.x + k, r.position.y + k)]
	var pts := PackedVector2Array()
	for ci in range(4):
		for s in range(4):
			pts.append(cs[ci] + Vector2.from_angle(-PI * 0.5 + float(ci) * PI * 0.5 + float(s) * PI / 6.0) * k)
	return pts


# An ellipse as one polygon of n points, for shoulders and seats; batchable
# where a transformed circle is not.
static func ellipse_pts(at: Vector2, rx: float, ry: float, n := 14) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in range(n):
		var a := TAU * float(k) / float(n)
		pts.append(at + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# A slab of plasticine seen from above: a darker rim showing on the side away
# from the light, the face itself, and a soft sheen on the lit corner. Three
# polygons, all batchable.
func clay_slab(c: Object, r: Rect2, rad: float, col: Color, lift := 2.5) -> void:
	c.draw_colored_polygon(round_rect_pts(r, rad), col.darkened(0.30))
	c.draw_colored_polygon(round_rect_pts(Rect2(r.position, r.size - Vector2(lift, lift)), rad), col)
	var sheen := Rect2(r.position + Vector2(lift, lift), Vector2(r.size.x * 0.55, r.size.y * 0.42))
	var lit := col.lightened(0.22)
	c.draw_colored_polygon(round_rect_pts(sheen, rad * 0.8), Color(lit.r, lit.g, lit.b, 0.55))


# The long soft shadow of anything a couple of metres tall and boxy: a firm
# core and a fainter fringe, both pushed away from the light.
func box_shadow(c: Object, r: Rect2, rad: float, h: float) -> void:
	var sc := Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.10)
	c.draw_colored_polygon(round_rect_pts(Rect2(r.position + Shade.light * (h * 1.15), r.size).grow(3.0), rad + 3.0), sc)
	c.draw_colored_polygon(round_rect_pts(Rect2(r.position + Shade.light * h, r.size), rad),
		Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.18))


# The service van: the parked set's van, with a vent and bars on its roof and
# a hazard beacon.
func _draw_service_van(v: Vector2) -> void:
	Parked.van(_wc, v, Vector2.UP, Vector2(66.0, 32.0), Color(0.88, 0.88, 0.86), Color(0.70, 0.32, 0.27))
	# roof vent and bars
	clay_slab(_wc, Rect2(v.x - 11.0, v.y - 10.0, 22.0, 16.0), 4.0, Color(0.76, 0.76, 0.74), 2.0)
	for bx: float in [-18.0, 18.0]:
		_wc.draw_line(v + Vector2(bx, -20.0), v + Vector2(bx, 48.0), Color(0.42, 0.42, 0.43), 3.0)
		_wc.draw_line(v + Vector2(bx - 1.0, -20.0), v + Vector2(bx - 1.0, 48.0), Color(0.80, 0.80, 0.80), 1.0)
	# a hazard beacon on the cab, because it is parked where it should not be
	var beat := 0.55 + 0.45 * sin(AnimClock.msec() / 190.0)
	_wc.draw_circle(v + Vector2(0, -38.0), 5.0, Color(0.55, 0.36, 0.10))
	_wc.draw_circle(v + Vector2(0, -38.0), 4.0, Color(0.95, 0.62, 0.15, 0.55 + beat * 0.45))
	_wc.draw_circle(v + Vector2(-1.2, -39.2), 1.4, Color(1.0, 0.95, 0.80, 0.8))


# THE FUR-GONETA. A grooming van done up as a shaggy dog, in the tradition of
# every mobile groomer that has ever driven past you: fur over the roof,
# floppy ears hanging down the sides, a fringe falling over the windscreen
# with the eyes peering out from under it, a wet nose on the bonnet, a tail
# on the back doors. Our own name and livery: the van it tips its hat to
# belongs to somebody else.
#
# The one surface you can read from directly overhead is the roof, so the
# signwriting is painted up there, which is where a real grooming van puts it
# anyway. Front is north; body, wheels and footprint are the service van's.
func _draw_furgoneta(v: Vector2) -> void:
	Walks.part("res://systems/furgoneta.gd").draw(self, v, _wc)


func _freedom_dirty() -> void:
	# the cached off-leash canvas is out of date: a hole got deeper, a post got
	# sniffed, Brutus made off with a bone
	if freedomlayer != null:
		freedomlayer.mark_dirty()


func draw_freedom_onto(c: Object) -> void:
	# Everything in the off-leash space that does not move, drawn onto
	# freedomlayer's canvas so it survives between redraws. `c` is that canvas;
	# the helpers below take it rather than assuming `self`.
	# the ground the space sits in, out to the level edges
	var surround := Color(0.27, 0.4, 0.27)
	match freedom_kind:
		"beach": surround = Color(0.80, 0.74, 0.59)
		"clearing": surround = (Woods.LOOKS[Woods.look(lvl)] as Dictionary).floor
		"lot": surround = Color(0.32, 0.31, 0.29)
		"placa": surround = Color(0.36, 0.32, 0.30)
	if lvl == "rain":
		surround = Color(0.38, 0.35, 0.37)
	if lvl == "montjuic":
		surround = Walks.of("montjuic").RAMPART.darkened(0.2)
	elif lvl == "guell":
		surround = Walks.of("guell").HILL_SCRUB
	elif lvl == "carmel":
		surround = Walks.of("carmel").SCRUB_DARK
	# the edges run on up to the fence line, under this layer: stop there
	# rather than paint a band over them
	c.draw_rect(Rect2(-400.0, GATE_Y - 2400.0, 2100.0, 2370.0), surround)
	# Montjuic's off-leash space is a plaça in everything but its look: the
	# castle's esplanade
	if walk_mod != null and walk_mod.has_method("draw_freedom"):
		# Montjuic's castle esplanade, Dia de Partit's square beside the
		# stadium, El Port's Plaça del Far
		walk_mod.draw_freedom(self, c)
	else:
		if walk_mod != null and walk_mod.has_method("draw_freedom_beyond"):
			walk_mod.draw_freedom_beyond(self, c)
		else:
			_draw_freedom_beyond(c)
		match freedom_kind:
			"beach": _draw_dog_beach(c)
			"clearing": _draw_clearing(c)
			"lot": _draw_yard(c, true)
			"placa": _draw_placa(c)
			_:
				if walk_mod != null and walk_mod.has_method("draw_freedom_ground"):
					walk_mod.draw_freedom_ground(self, c)
				else:
					_draw_yard(c, false)
	# the grove stands in the off-leash area, so it is static too. It used to be
	# drawn every frame in the world, with its own near-duplicate tree
	# renderer: 16 trees at ~20 draw calls each, measured at over a
	# millisecond, for a picture that never changed.
	# The grove doubles as rope-wrap geometry, so it exists on every walk and
	# has to be drawn on every walk - but a broadleaf on a beach is nonsense,
	# so it wears whatever that place grows.
	# Its crowns are the canopy layer's (world/canopylayer.gd), above her.
	for ti in range(trees.size()):
		var t: Vector2 = trees[ti]
		if walk_mod != null and walk_mod.has_method("draw_grove"):
			walk_mod.draw_grove(self, c, t, ti)
		elif freedom_kind == "beach" or lvl == "beach":
			_draw_tree_ground(c, t, 0, TREE_PALM)
		elif lvl == "barri":
			_draw_tree_ground(c, t, 0, TREE_OAK)
		else:
			_draw_tree_ground(c, t, 1, TREE_FOREST)


# what the off-leash space has that does change: its furniture, as she digs,
# sniffs and drinks at it (freedomlayer draws it over the picture above)
func draw_freedom_props_onto(c: Object) -> void:
	_draw_park_props(c, -1e9, 1e9)


# Off the leash the camera follows her sideways too. On the walk the
# path fits the view (walk_cam_x); the off-leash space is wider than
# the view at play zoom (and far wider on a phone), so she could run off
# either side, and on the beach swim out of sight. It follows her, clamped so
# the view never shows past the space's walls.
func _cam_x() -> float:
	if detour_active:
		return Walks.of("oldtown").cam_x(self)
	# off the leash, or on it again but still inside the space going home;
	# never on the way out, where the path fits the view
	var inside := dog.global_position.y < GATE_Y + 20.0
	var hw := get_viewport_rect().size.x / (2.0 * cam.zoom.x)
	if not (phase == "freedom" or (phase == "home" and inside)):
		return walk_cam_x(dog.global_position.x, human.global_position.x, hw)
	var lo := FREEDOM_WALL_W + 50.0 if (freedom_kind == "beach" or lvl == "beach") else _freedom_rect().position.x - 20.0
	var hi := _freedom_rect().end.x + 20.0
	if hi - lo <= hw * 2.0:
		return (lo + hi) * 0.5
	return clampf(dog.global_position.x, lo + hw, hi - hw)


# On the walk the view stands still at 640 while they are well inside it, and
# leans no more than CAM_LEAN when either comes within CAM_KEEP of its side:
# the side walls are at the view's edges, and at a wall half of her was cut off.
static func walk_cam_x(dog_x: float, human_x: float, hw: float) -> float:
	var east := maxf(0.0, maxf(dog_x, human_x) + CAM_KEEP - (640.0 + hw))
	var west := maxf(0.0, (640.0 - hw) - (minf(dog_x, human_x) - CAM_KEEP))
	return 640.0 + clampf(east - west, -CAM_LEAN, CAM_LEAN)


# what a walk has standing on its beach, over the wave game's water: a wave
# ran up over La Cremada's float (world/games_layer.gd)
func draw_in_surf(b: ShapeBatch) -> void:
	if walk_mod != null and walk_mod.has_method("draw_in_surf"):
		walk_mod.draw_in_surf(self, b)


func _freedom_rect() -> Rect2:
	return Rect2(70.0, freedom_lo, 1110.0, GATE_Y - 30.0 - freedom_lo)


# the trees behind a dog park in a park
const PARK_WOOD := [Woods.K.TOWN, Woods.K.CHESTNUT, Woods.K.TOWN, Woods.K.HOLM, Woods.K.PLANE]


# PAST THE FAR FENCE. The off-leash space used to stop in a ruled line onto
# the grey of nothing, wherever the camera could see over it. Now there is a
# place beyond it: a hedge and trees behind a dog park, sheds and a wall behind
# a yard, more forest round a clearing, roofs behind a plaça's houses, and the
# sea and sand going on at the beach. Static, on the cached canvas.
func _draw_freedom_beyond(c: Object) -> void:
	var r := _freedom_rect()
	var top := r.position.y
	var b := ShapeBatch.new()
	match freedom_kind:
		"yard":
			# a clipped hedge along the fence; behind it, in the city, a
			# street's pavement with its trees and the roofs across it, and
			# elsewhere a wood of trees of every size
			if built:
				b.rect(Rect2(-400.0, top - 150.0, 2100.0, 130.0), Color(0.66, 0.63, 0.57))
				var jx := -400.0
				while jx < 1700.0:
					b.line(Vector2(jx, top - 150.0), Vector2(jx, top - 20.0), Color(0.56, 0.53, 0.48), 1.2)
					jx += 34.0
				b.rect(Rect2(-400.0, top - 94.0, 2100.0, 1.2), Color(0.56, 0.53, 0.48))
				CityRoofs.quarter(b, Rect2(-400.0, top - 900.0, 2100.0, 750.0), 71)
				b.rect(Rect2(-400.0, top - 150.0, 2100.0, 14.0), Color(0.05, 0.04, 0.08, 0.26))
			else:
				b.rect(Rect2(-400.0, top - 900.0, 2100.0, 880.0), Color(0.24, 0.37, 0.22))
			var rows := 1 if built else 5
			for row in range(rows):
				var tx := -380.0 + 70.0 * float(row % 2)
				var k := row * 40
				while tx < 1700.0:
					var rr := (26.0 if built else 34.0) + 22.0 * fmod(absf(sin(float(k) * 12.99) * 43758.5), 1.0)
					var tp := Vector2(tx, top - 82.0 - float(row) * 92.0 + 22.0 * sin(float(k) * 2.3))
					# a street's planes, or the park's own trees going on
					Woods.crown(b, Woods.K.PLANE if built else int(PARK_WOOD[k % PARK_WOOD.size()]), tp, rr * 1.12, k, not built and row > 1)
					tx += (150.0 if built else 92.0) + 36.0 * fmod(absf(sin(float(k) * 78.2) * 9631.7), 1.0)
					k += 1
			b.rect(Rect2(-400.0, top - 34.0, 2100.0, 30.0), Color(0.18, 0.30, 0.18))
			var hx := -380.0
			while hx < 1700.0:
				Woods.crown(b, Woods.K.SHRUB, Vector2(hx, top - 19.0), 19.0, absi(int(hx / 24.0)), true)
				hx += 24.0
		"lot":
			# a block wall along the fence, and the backs of sheds behind it
			b.rect(Rect2(-400.0, top - 26.0, 2100.0, 22.0), Color(0.52, 0.50, 0.46))
			b.rect(Rect2(-400.0, top - 26.0, 2100.0, 4.0), Color(0.64, 0.62, 0.58))
			var sx := -360.0
			var k := 0
			while sx < 1700.0:
				var w := 150.0 + fmod(float(k) * 71.0, 90.0)
				var sh := Rect2(sx, top - 230.0 - fmod(float(k) * 37.0, 60.0), w - 16.0, 180.0)
				b.rect(Rect2(sh.position + Shade.light * 12.0, sh.size), Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.22))
				var roof := [Color(0.46, 0.48, 0.50), Color(0.56, 0.40, 0.30), Color(0.40, 0.44, 0.40)][k % 3] as Color
				b.rect(sh, roof)
				var ry := sh.position.y + 8.0
				while ry < sh.end.y:
					b.line(Vector2(sh.position.x, ry), Vector2(sh.end.x, ry), roof.darkened(0.18), 2.0)
					ry += 12.0
				sx += w
				k += 1
		"clearing":
			# the wood goes on, behind it and down both sides (world/woods.gd)
			var wood := Woods.look(lvl)
			var all := Rect2(-400.0, top - 620.0, 2100.0, r.size.y + 590.0)
			Woods.ground(b, Rect2(all.position, Vector2(2100.0, 620.0)), wood, 5)
			Woods.ground(b, Rect2(-400.0, top, r.position.x + 400.0, r.size.y - 30.0), wood, 7)
			Woods.ground(b, Rect2(r.end.x, top, 1700.0 - r.end.x, r.size.y - 30.0), wood, 9)
			Woods.trees(b, all, wood, 11, 66.0, r)
		"placa":
			# the town's roofs behind the houses' fronts
			CityRoofs.quarter(b, Rect2(-400.0, top - 700.0, 2100.0, 654.0), 83)
			if lvl not in ["market", "port", "montjuic", "partit", "tibidabo", "beach"]:
				CityRoofs.quarter(b, Rect2(-400.0, top - 46.0, r.position.x - 40.0 + 400.0, r.size.y + 16.0), 91)
				CityRoofs.quarter(b, Rect2(r.end.x + 40.0, top - 46.0, 1660.0 - r.end.x, r.size.y + 16.0), 97)
		"beach":
			# the sea and the sand both go on: no edge on the coast
			b.rect(Rect2(-400.0, top - 2000.0, BEACH_SEA_R + 400.0, 1960.0), BEACH_SEA_DEEP)
			b.rect(Rect2(BEACH_SEA_R - BEACH_SHALLOW_W, top - 2000.0, BEACH_SHALLOW_W, 1960.0), BEACH_SEA_SHALLOW)
			b.rect(Rect2(BEACH_SEA_R, top - 2000.0, 70.0, 1960.0), BEACH_WET)
	b.flush(c)


# THE THRESHOLD. The walk's fill stops in a straight line THRESH_Y, and the
# off-leash ground began right above it, two pictures laid edge to edge.
# Joined now the way the place would join them, by what meets what:
# - paving into soft ground (grass, sand, mud): a granite kerb along the
#   line, the grass poking over it or the sand drifting onto the paving, and
#   a worn tongue of the path's own ground running on through the gate, the
#   way people actually walk in;
# - paving into paving: a soldier course of setts across the line, as a
#   plaça's paving meets a street's.
# Water past the gate, or a walk that draws its own (walk_mod.draw_threshold),
# keeps to itself. One batch.
const THRESH_KERB := Color(0.70, 0.67, 0.61)
const THRESH_KERB_W := 9.0
const THRESH_TONGUE := 150.0     # how far the worn way runs on past the gate
const THRESH_GAP := 120.0        # the way through the kerb


func _draw_threshold() -> void:
	var b := ShapeBatch.new()
	if _wc != null:
		b.lod = _wc.lod
	if walk_mod != null and walk_mod.has_method("draw_threshold"):
		walk_mod.draw_threshold(self, b)
		b.flush(_wc)
		return
	var y := GATE_Y - 40.0
	var e := walk_edges(y + 2.0)
	var cx := (e.x + e.y) * 0.5
	var past := surface_at(Vector2(cx, y - 70.0))
	var path := surface_at(Vector2(cx, y + 60.0))
	if past == Surfaces.S.WATER or path == Surfaces.S.WATER or path != Surfaces.S.PAVEMENT:
		return
	var walkway: Color = _ground_cols()[1]
	var sh := Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.22)
	var ge := walk_edges(GATE_Y - 16.0)
	var gl := maxf(gate_l, ge.x)
	var gr := minf(gate_r, ge.y)
	if past == Surfaces.S.PAVEMENT or past == Surfaces.S.TILE:
		# a soldier course: a row of setts laid across the line
		b.rect(Rect2(e.x, y - 7.0, e.y - e.x, 14.0), walkway.darkened(0.16))
		var sx := e.x
		while sx < e.y - 2.0:
			var w := minf(22.0, e.y - sx)
			b.rect(Rect2(sx + 1.0, y - 6.0, w - 2.0, 12.0), walkway.darkened(0.06 + 0.05 * float(int(sx / 22.0) % 2)))
			sx += 22.0
		b.rect(Rect2(e.x, y + 7.0, e.y - e.x, 2.0), sh)
		b.flush(_wc)
		return
	# the worn way in: the path's ground feathering on into the grass or sand
	# for a few steps, as wide as people walk two abreast
	var mx := (gl + gr) * 0.5
	b.glow(Vector2(mx, y - THRESH_TONGUE * 0.45), THRESH_GAP * 0.75, Color(walkway.r, walkway.g, walkway.b, 0.42), 0.3)
	b.glow(Vector2(mx, y - 12.0), THRESH_GAP * 0.62, Color(walkway.r, walkway.g, walkway.b, 0.62), 0.45)
	# the kerb right across, broken where the way runs through
	for seg: Vector2 in [Vector2(e.x, mx - THRESH_GAP * 0.5), Vector2(mx + THRESH_GAP * 0.5, e.y)]:
		if seg.y - seg.x < 4.0:
			continue
		b.rect(Rect2(seg.x, y - THRESH_KERB_W * 0.5 + 3.0, seg.y - seg.x, THRESH_KERB_W), sh)
		b.rect(Rect2(seg.x, y - THRESH_KERB_W * 0.5, seg.y - seg.x, THRESH_KERB_W), THRESH_KERB)
		b.rect(Rect2(seg.x, y - THRESH_KERB_W * 0.5, seg.y - seg.x, 2.5), THRESH_KERB.lightened(0.18))
		var jx := seg.x + 30.0
		while jx < seg.y - 4.0:
			b.line(Vector2(jx, y - THRESH_KERB_W * 0.5), Vector2(jx, y + THRESH_KERB_W * 0.5), THRESH_KERB.darkened(0.18), 1.2)
			jx += 30.0
		# what grows or drifts over it, by a hash along the line
		var tx := seg.x + 6.0
		while tx < seg.y - 6.0:
			var h := fmod(sin(tx * 12.9898) * 43758.5453, 1.0)
			h = h if h >= 0.0 else h + 1.0
			if past == Surfaces.S.SAND:
				b.circle(Vector2(tx, y + 6.0 + h * 10.0), 2.0 + h * 2.0, Color(0.90, 0.82, 0.62, 0.55))
			elif h > 0.35:
				var g := COL_GRASS.darkened(0.08 + 0.12 * h)
				b.line(Vector2(tx, y - 2.0), Vector2(tx - 3.0, y + 5.0 + h * 5.0), g, 2.0)
				b.line(Vector2(tx, y - 2.0), Vector2(tx + 3.0, y + 4.0 + h * 4.0), g, 2.0)
			tx += 9.0 + h * 8.0
	b.flush(_wc)


# THE GATE, as the place would have it. It was a dark bar across the path
# over a dashed line, which read as a road to cross on every walk, the forest
# included. Now: timber posts and no sill on the walks that end in nature,
# stone gateposts and a stone sill in town, and an iron dog-park gate with its
# two leaves swung open everywhere else. Same mouth, gate_l to gate_r.
func _draw_gate() -> void:
	var b := ShapeBatch.new()
	if _wc != null:
		b.lod = _wc.lod
	if walk_mod != null and walk_mod.has_method("draw_gate"):
		# a way in that is no gate at all (the door of L'Aeroport's jet)
		walk_mod.draw_gate(self, b)
		_draw_gate_bar(b, gate_l, gate_r, GATE_Y - 16.0, Color(0.30, 0.31, 0.33))
		b.flush(_wc)
		return
	var style := "iron"
	if lvl in ["trail", "guell", "park", "llevant"] and not tutorial_mode:
		style = "timber"
	elif freedom_kind == "placa" or lvl == "rain" or lvl == "carmel":
		style = "stone"
	var gy := GATE_Y - 16.0
	# the posts stand at the path's real edges here: gate_l and gate_r are the
	# nominal mouth, which a bending walk's path does not always fill
	var ge := walk_edges(gy)
	var gl := maxf(gate_l, ge.x)
	var gr := minf(gate_r, ge.y)
	match style:
		"timber":
			for px: float in [gl - 12.0, gr + 12.0]:
				b.circle(Vector2(px, gy) + Shade.light * 6.0, 10.0, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.25))
				b.circle(Vector2(px, gy), 9.0, Color(0.42, 0.30, 0.18))
				b.circle(Vector2(px, gy), 6.0, Color(0.58, 0.44, 0.28))
				# the end grain: a ring, and the heart
				b.circle(Vector2(px, gy), 4.0, Color(0.50, 0.37, 0.23))
				b.circle(Vector2(px, gy), 1.8, Color(0.42, 0.30, 0.18))
		"stone":
			var sill := Rect2(gl, GATE_Y - 6.0, gr - gl, 12.0)
			b.rect(sill, Color(0.70, 0.66, 0.58))
			var jx := gl + 40.0
			while jx < gr:
				b.line(Vector2(jx, sill.position.y), Vector2(jx, sill.end.y), Color(0.56, 0.52, 0.46), 1.5)
				jx += 40.0
			for px: float in [gl - 14.0, gr + 14.0]:
				var pr := Rect2(px - 14.0, gy - 14.0, 28.0, 28.0)
				b.rect(Rect2(pr.position + Shade.light * 8.0, pr.size), Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.25))
				b.rect(pr, Color(0.62, 0.56, 0.48))
				b.rect(pr.grow(-5.0), Color(0.74, 0.69, 0.60))
				b.circle(pr.get_center(), 5.0, Color(0.66, 0.60, 0.52))
		_:
			var iron := Color(0.20, 0.22, 0.22)
			# swung shut on the way home: each leaf turns down across the mouth
			# and reaches the middle, where the two meet
			var e := gate_shut * gate_shut * (3.0 - 2.0 * gate_shut)
			for side: float in [-1.0, 1.0]:
				var hinge := Vector2(gl - 10.0 if side < 0.0 else gr + 10.0, gy)
				b.rect(Rect2(hinge - Vector2(8, 8) + Shade.light * 5.0, Vector2(16, 16)), Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.25))
				b.rect(Rect2(hinge - Vector2(7, 7), Vector2(14, 14)), iron)
				b.circle(hinge, 3.0, Color(0.40, 0.42, 0.42))
				# the leaf, swung open into the dog park against the fence
				var open_tip := Vector2(side * 18.0, -62.0)
				var shut_tip := Vector2(-side * ((gr - gl) * 0.5 + 10.0), 0.0)
				var ang := lerp_angle(open_tip.angle(), shut_tip.angle(), e)
				var tip := hinge + Vector2.from_angle(ang) * lerpf(open_tip.length(), shut_tip.length(), e)
				b.line(hinge, tip, iron, 3.0)
				var mid := hinge.lerp(tip, 0.5)
				# the rail and the bars stand off the leaf whichever way it points
				var nrm := Vector2.from_angle(ang).orthogonal() * -side
				b.line(hinge + nrm * 4.0, tip + nrm * 4.0, Color(0.36, 0.38, 0.38), 1.2)
				for k in range(1, 5):
					var q := hinge.lerp(tip, float(k) / 5.0)
					b.line(q, q + nrm * 6.0, iron, 1.6)
				b.circle(mid, 2.0, Color(0.50, 0.40, 0.20))
	if style != "iron":
		_draw_gate_bar(b, gl, gr, gy, Color(0.52, 0.36, 0.20) if style == "timber" else Color(0.30, 0.31, 0.33))
	if walk_mod != null and walk_mod.has_method("draw_gate_fence"):
		walk_mod.draw_gate_fence(self, b, gl, gr, gy)
	b.flush(_wc)


# A gate with no leaves to swing shuts with a rope or a chain drawn across it
# from the left post, sagging a little between them.
func _draw_gate_bar(b: ShapeBatch, gl: float, gr: float, gy: float, col: Color) -> void:
	if gate_shut <= 0.0:
		return
	var e := gate_shut * gate_shut * (3.0 - 2.0 * gate_shut)
	var reach := lerpf(gl, gr, e)
	var prev := Vector2(gl, gy)
	var n := 10
	for k in range(1, n + 1):
		var x := lerpf(gl, reach, float(k) / float(n))
		var u := (x - gl) / maxf(gr - gl, 1.0)
		var p := Vector2(x, gy + sin(u * PI) * 7.0 * e)
		b.line(prev + Shade.light * 3.0, p + Shade.light * 3.0, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.22), 3.0)
		b.line(prev, p, col, 2.6)
		prev = p


func _draw_beach_water() -> void:
	# The only part of the dog beach that moves. Everything else - sand, dunes,
	# parasols, the shower - is on freedomlayer's cached canvas, so this is all
	# the sea costs per frame. Crests and foam follow beach_shore_x so they
	# never draw over dry sand in the headland taper.
	var r := _freedom_rect()
	var t := AnimClock.msec() / 1000.0
	var sea_top := r.position.y - 40.0
	var sea_bot := r.end.y
	for rank in range(3):
		var pts := PackedVector2Array()
		var wy := sea_top
		while wy < sea_bot:
			var shore := beach_shore_x(wy)
			var base_x := shore - 26.0 - float(rank) * 78.0
			pts.append(Vector2(
				base_x + sin(wy * 0.010 + t * (1.0 + float(rank) * 0.35)) * 15.0,
				wy))
			wy += 26.0
		if pts.size() > 1:
			_wc.draw_polyline(pts, Color(1, 1, 1, 0.22 - float(rank) * 0.055),
				4.0 - float(rank) * 0.8)
	var swell := PackedVector2Array()
	var sy2 := sea_top
	while sy2 < sea_bot:
		swell.append(Vector2(-210.0 + sin(sy2 * 0.007 - t * 0.6) * 26.0, sy2))
		sy2 += 34.0
	if swell.size() > 1:
		_wc.draw_polyline(swell, Color(1, 1, 1, 0.07), 5.0)
	var fy := r.position.y
	while fy < r.end.y:
		var fx := beach_shore_x(fy) + 4.0 + sin(fy * 0.02 + t * 1.4) * 4.0
		_wc.draw_line(Vector2(fx, fy), Vector2(fx, fy + 40.0), Color(1, 1, 1, 0.30), 2.5)
		fy += 52.0


func _draw_freedom_fence(c: Object, r: Rect2, gravel: bool) -> void:
	# chain-link on all four sides, open at the gate
	var fence := Color(0.62, 0.63, 0.6) if not gravel else Color(0.55, 0.5, 0.44)
	var post := Color(0.5, 0.5, 0.48)
	var mesh := Color(0.66, 0.68, 0.66, 0.25)
	var yl := r.position.x
	var yr := r.end.x
	var ytop := r.position.y
	var ybot := r.end.y
	c.draw_line(Vector2(yl, ytop), Vector2(yl, ybot), fence, 3.0)
	c.draw_line(Vector2(yr, ytop), Vector2(yr, ybot), fence, 3.0)
	c.draw_line(Vector2(yl, ytop), Vector2(yr, ytop), fence, 3.0)
	c.draw_line(Vector2(yl, ybot), Vector2(gate_l - 20.0, ybot), fence, 3.0)
	c.draw_line(Vector2(gate_r + 20.0, ybot), Vector2(yr, ybot), fence, 3.0)
	for px in range(int(yl), int(yr), 60):
		c.draw_line(Vector2(px, ytop), Vector2(px, ytop + 8.0), post, 2.0)
		if px < gate_l - 20.0 or px > gate_r + 20.0:
			c.draw_line(Vector2(px, ybot - 8.0), Vector2(px, ybot), post, 2.0)
	c.draw_line(Vector2(yl + 6.0, ytop + 6.0), Vector2(yr - 6.0, ytop + 6.0), mesh, 6.0)
	for cp: Vector2 in [Vector2(yl, ytop), Vector2(yr, ytop), Vector2(yl, ybot), Vector2(yr, ybot)]:
		c.draw_circle(cp, 4.0, post)


func _draw_freedom_benches(c: Object, _r: Rect2, col: Color) -> void:
	for bx: Vector2 in LevelBuild.yard_benches(self):
		contact_shadow(c, bx, 22.0, 8.0, 0.20)
		c.draw_rect(Rect2(bx.x - 22, bx.y - 5, 44, 10), col)
		c.draw_line(Vector2(bx.x - 20, bx.y - 5), Vector2(bx.x - 20, bx.y + 8), col.darkened(0.2), 2.0)
		c.draw_line(Vector2(bx.x + 20, bx.y - 5), Vector2(bx.x + 20, bx.y + 8), col.darkened(0.2), 2.0)
	# the bench the parked owner throws the ball from
	contact_shadow(c, gate_bench, 20.0, 8.0, 0.20)
	c.draw_rect(Rect2(gate_bench.x - 18, gate_bench.y - 6, 36, 11), Color(0.54, 0.4, 0.27))


# The place's name at the far end of the off-leash space, on a board fixed to
# its far fence and sized to its words, so they never lie over the trees or the
# roofs beyond: the city's cream marble street plaque on a plaça, sea blue on
# a beach, the parks department's green everywhere else. Inside
# level_build.freedom_sign_rect, which the props keep clear of.
const FSIGN_NAME_PX := 20
const FSIGN_GLOSS_PX := 13
const FSIGN_PAD_X := 16.0
const FSIGN_LIFT := 22.0         # clear of her nose at the fence
const FSIGN_LOOKS := {
	# [board, rim, name ink, gloss ink]
	"placa": [Color(0.93, 0.91, 0.86), Color(0.50, 0.47, 0.43), Color(0.13, 0.13, 0.15), Color(0.30, 0.29, 0.30)],
	"beach": [Color(0.10, 0.30, 0.50), Color(0.90, 0.88, 0.80), Color(0.97, 0.95, 0.88), Color(0.80, 0.86, 0.90)],
	"park": [Color(0.12, 0.29, 0.19), Color(0.86, 0.84, 0.74), Color(0.97, 0.95, 0.86), Color(0.78, 0.84, 0.74)],
	# L'Aeroport's cabin: the airline's slate plaque over the forward bulkhead
	"aeroport": [Color(0.20, 0.22, 0.28), Color(0.70, 0.72, 0.76), Color(0.95, 0.95, 0.97), Color(0.78, 0.80, 0.86)],
}
func _freedom_sign(c: Object, r: Rect2, gloss := "") -> void:
	# always the name on the ground at the gate; a square with none is the dogs'
	var txt := gate_text if gate_text != "PLAÇA" else "PLAÇA DELS GOSSOS"
	var kit: GDScript = load("res://hud/ui_kit.gd")
	var fd: Font = kit.body()
	var nw: float = fd.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, FSIGN_NAME_PX).x
	var gw := 0.0 if gloss == "" else fd.get_string_size(gloss, HORIZONTAL_ALIGNMENT_LEFT, -1, FSIGN_GLOSS_PX).x
	var w := maxf(nw, gw) + FSIGN_PAD_X * 2.0
	var bh := 46.0 if gloss != "" else 30.0
	var cx := r.get_center().x
	var board := Rect2(cx - w * 0.5, r.position.y - bh - FSIGN_LIFT, w, bh)
	var kind := lvl if lvl in FSIGN_LOOKS else (freedom_kind if freedom_kind in FSIGN_LOOKS else "park")
	var look: Array = FSIGN_LOOKS[kind]
	# its two posts in the fence line, and its shadow on the ground beyond
	for px: float in [board.position.x + 10.0, board.end.x - 10.0]:
		c.draw_rect(Rect2(px - 3.0, board.end.y - 2.0, 6.0, FSIGN_LIFT + 3.0), Color(0.16, 0.15, 0.15))
	c.draw_rect(Rect2(board.position + Vector2(3.0, 4.0), board.size), Color(0.03, 0.03, 0.06, 0.30))
	c.draw_rect(board, look[0])
	c.draw_rect(board.grow(-3.0), look[1], false, 1.2)
	var ny := board.position.y + (19.0 if gloss != "" else 21.0)
	c.draw_string(fd, Vector2(board.position.x, ny), txt, HORIZONTAL_ALIGNMENT_CENTER, w, FSIGN_NAME_PX, look[2])
	if gloss != "":
		c.draw_string(fd, Vector2(board.position.x, ny + 18.0), gloss, HORIZONTAL_ALIGNMENT_CENTER, w, FSIGN_GLOSS_PX, look[3])




# the patch worn into the middle of a yard, a clearing or a plaça: a gradient
# a little wider than its radius and denser at its heart, with no edge
func _worn_patch(c: Object, at: Vector2, radius: float, col: Color) -> void:
	c.glow(at, radius * 1.4, Color(col.r, col.g, col.b, minf(1.0, col.a * 1.15)), 0.3)


func _draw_yard(c: Object, gravel: bool) -> void:
	# the municipal dog park: grass (or a gravel compound on the industrial
	# walks), a worn patch in the middle where every dog plays, and a fence
	var r := _freedom_rect()
	c.draw_rect(r, Color(0.40, 0.38, 0.34) if gravel else Color(0.34, 0.5, 0.32))
	_worn_patch(c, r.get_center(), 150.0,
		Color(0.34, 0.32, 0.29, 0.5) if gravel else Color(0.42, 0.44, 0.3, 0.35))
	if gravel:
		# grit, in place of the grass tufts
		for gi in range(90):
			var gp := Vector2(
				r.position.x + fmod(float(gi) * 197.0, r.size.x),
				r.position.y + fmod(float(gi) * 331.0, r.size.y))
			c.draw_circle(gp, 1.6, Color(0.30, 0.29, 0.27, 0.6))
	else:
		for tf in range(28):
			var gxp := r.position.x + 20.0 + tf * ((r.size.x - 40.0) / 27.0)
			var gyp := r.position.y + 40.0 + fmod(tf * 137.0, r.size.y - 80.0)
			c.draw_line(Vector2(gxp, gyp), Vector2(gxp - 3.0, gyp - 8.0), Color(0.28, 0.44, 0.27), 2.0)
			c.draw_line(Vector2(gxp, gyp), Vector2(gxp + 3.0, gyp - 7.0), Color(0.28, 0.44, 0.27), 2.0)
	if walk_mod != null and walk_mod.has_method("draw_yard"):
		walk_mod.draw_yard(self, c, r)
	_draw_freedom_fence(c, r, gravel)
	_draw_freedom_benches(c, r, Color(0.5, 0.38, 0.26))
	_freedom_sign(c, r, I18n.t("w_the_off_leash_yard") if gravel else I18n.t("w_the_off_leash_dog_park"))


# EL BARRI's PIPICÀ: the fenced dog area every neighbourhood park has. Raked
# sauló worn darker where the dogs run, a green steel mesh fence all round,
# the bag dispenser and a bin inside the gate, the benches for the owners.


# EL PORXO, El Diluvi's off-leash yard: a courtyard with a covered porch
# round three sides. The porch is dry terracotta tile in the shade of its
# roof, stone columns along its open edge; the court in the middle is wet
# sauló, puddled, the grove's trees growing out of it. Stone walls, not a
# chain-link fence; the porch roofs' pantiles go on past the walls.
const PORXO_W := 96.0              # the porch's depth, from the wall to the columns
const PORXO_BAY := 111.0           # column spacing


func _draw_placa(c: Object) -> void:
	# a town square: paving in big squares, house fronts round three sides
	# instead of a fence, plane trees in their pits, and the fountain
	var r := _freedom_rect()
	c.draw_rect(r, Color(0.66, 0.60, 0.52))
	var gx := r.position.x
	while gx < r.end.x:
		c.draw_line(Vector2(gx, r.position.y), Vector2(gx, r.end.y), Color(0.56, 0.50, 0.43, 0.5), 1.5)
		gx += 56.0
	var gy := r.position.y
	while gy < r.end.y:
		c.draw_line(Vector2(r.position.x, gy), Vector2(r.end.x, gy), Color(0.56, 0.50, 0.43, 0.5), 1.5)
		gy += 56.0
	# worn pale where every dog in the barri plays
	_worn_patch(c, r.get_center() + Vector2(-80.0, 40.0), 140.0, Color(0.74, 0.68, 0.58, 0.35))
	# the house fronts along the top and both sides, each with its cornice,
	# its balconies (shutters either side of the window, an iron rail, a
	# stone slab, a pot of something), and its door in a stone surround
	var k := 0
	var fx := r.position.x
	while fx < r.end.x:
		var w := minf(150.0, r.end.x - fx)
		_draw_house_front(c, Vector2(fx, r.position.y - 46.0), Vector2.RIGHT, Vector2.DOWN, w, 46.0, k)
		fx += 150.0
		k += 1
	for sx: float in [r.position.x - 40.0, r.end.x]:
		var fy := r.position.y
		k = 1
		var west: bool = sx < r.position.x
		while fy < r.end.y - 60.0:
			# laid along the side wall, the street side toward the square
			var o := Vector2(sx, fy) if west else Vector2(sx + 40.0, fy)
			_draw_house_front(c, o, Vector2.DOWN, Vector2.RIGHT if west else Vector2.LEFT, 130.0, 40.0, k)
			fy += 130.0
			k += 1
	# the plane trees' pits: squares of earth in the paving
	for t: Vector2 in trees:
		c.draw_rect(Rect2(t - Vector2(20, 20), Vector2(40, 40)), Color(0.36, 0.28, 0.20))
		c.draw_rect(Rect2(t - Vector2(20, 20), Vector2(40, 40)), Color(0.30, 0.30, 0.32), false, 2.0)
	# the fountain: a stone basin, water a dog can get into, a spout
	var fr: Rect2 = LevelBuild.placa_fountain(self)
	contact_shadow(c, fr.get_center(), fr.size.x * 0.5, 10.0, 0.2)
	c.draw_rect(fr.grow(10.0), Color(0.78, 0.74, 0.66))
	c.draw_rect(fr.grow(10.0), Color(0.58, 0.54, 0.48), false, 2.0)
	c.draw_rect(fr, Color(0.30, 0.50, 0.58))
	c.draw_rect(Rect2(fr.position, Vector2(fr.size.x, 8.0)), Color(0.22, 0.40, 0.48))
	for i in range(3):
		c.draw_arc(fr.get_center(), 16.0 + float(i) * 14.0, 0.0, TAU, 24, Color(0.70, 0.86, 0.92, 0.35 - float(i) * 0.1), 1.5)
	c.draw_circle(fr.get_center(), 9.0, Color(0.70, 0.66, 0.58))
	c.draw_circle(fr.get_center(), 4.0, Color(0.84, 0.94, 0.98))
	if walk_mod != null and walk_mod.has_method("draw_yard"):
		walk_mod.draw_yard(self, c, r)
	_draw_freedom_benches(c, r, Color(0.36, 0.30, 0.24))
	_freedom_sign(c, r, I18n.t("w_the_festival_square_off_leash") if lvl in ["spook", "gracia"] else I18n.t("w_the_dogs_square_off_leash"))


const HOUSE_COLS: Array[Color] = [Color(0.62, 0.44, 0.34), Color(0.70, 0.58, 0.42), Color(0.56, 0.48, 0.44)]
const SHUTTER_COLS: Array[Color] = [Color(0.30, 0.50, 0.36), Color(0.52, 0.36, 0.22), Color(0.50, 0.62, 0.66)]


# One house front as the square sees it: o is its outer top corner, along the
# direction the front runs, inward toward the square; u runs along it and v
# from the cornice (0) to the pavement (depth).
func _draw_house_front(c: Object, o: Vector2, along: Vector2, inward: Vector2, length: float, depth: float, k: int) -> void:
	var col: Color = HOUSE_COLS[k % 3]
	var shutter: Color = SHUTTER_COLS[(k + 1) % 3]
	var stone := Color(0.74, 0.70, 0.62)
	var iron := Color(0.14, 0.14, 0.16)
	_front_rect(c, o, along, inward, 0.0, 0.0, length, depth, col)
	_front_rect(c, o, along, inward, 0.0, 0.0, length, 4.0, col.lightened(0.22))
	_front_rect(c, o, along, inward, 0.0, 4.0, length, 2.0, col.darkened(0.28))
	_front_rect(c, o, along, inward, 0.0, depth - 6.0, length, 6.0, col.darkened(0.3))
	if length >= 110.0:
		for u: float in [26.0, length - 26.0]:
			_front_rect(c, o, along, inward, u - 13.0, 9.0, 6.0, 15.0, shutter)
			_front_rect(c, o, along, inward, u + 7.0, 9.0, 6.0, 15.0, shutter)
			_front_rect(c, o, along, inward, u - 7.0, 9.0, 14.0, 15.0, Color(0.18, 0.20, 0.24))
			_front_rect(c, o, along, inward, u - 7.0, 9.0, 14.0, 3.0, Color(0.34, 0.38, 0.44))
			_front_rect(c, o, along, inward, u - 16.0, 25.0, 32.0, 3.0, stone)
			_front_rect(c, o, along, inward, u - 15.0, 19.0, 30.0, 1.6, iron)
			for bu: float in [-12.0, -6.0, 0.0, 6.0, 12.0]:
				_front_rect(c, o, along, inward, u + bu - 0.6, 19.0, 1.2, 6.0, iron)
			if (k + int(u)) % 2 == 0:
				_front_rect(c, o, along, inward, u + 9.0, 20.0, 5.0, 5.0, Color(0.62, 0.34, 0.22))
				_front_rect(c, o, along, inward, u + 9.0, 17.0, 5.0, 4.0, Color(0.30, 0.48, 0.24))
	var uc := length * 0.5
	_front_rect(c, o, along, inward, uc - 15.0, depth - 33.0, 30.0, 33.0, stone)
	_front_rect(c, o, along, inward, uc - 11.0, depth - 29.0, 22.0, 29.0, Color(0.30, 0.18, 0.12) if k % 2 == 0 else Color(0.18, 0.28, 0.24))
	_front_rect(c, o, along, inward, uc - 0.6, depth - 27.0, 1.2, 27.0, Color(0.10, 0.08, 0.07))
	_front_rect(c, o, along, inward, uc - 11.0, depth - 29.0, 22.0, 4.0, Color(0.12, 0.10, 0.09))
	_front_rect(c, o, along, inward, uc - 17.0, depth - 2.5, 34.0, 2.5, stone.lightened(0.12))


func _front_rect(c: Object, o: Vector2, along: Vector2, inward: Vector2, u: float, v: float, du: float, dv: float, col: Color) -> void:
	var a := o + along * u + inward * v
	var z := o + along * (u + du) + inward * (v + dv)
	c.draw_rect(Rect2(a, Vector2.ZERO).expand(z), col)


func _draw_clearing(c: Object) -> void:
	# a clearing in the woods: no fence, because nothing out here is fenced.
	# The trees ARE the boundary, drawn with the same renderer as the ones on
	# the trail so it reads as the same wood.
	var r := _freedom_rect()
	if walk_mod != null and walk_mod.has_method("draw_clearing"):
		walk_mod.draw_clearing(self, c, r)
		return
	var wood := Woods.look(lvl)
	var b := ShapeBatch.new(c if not (c is ShapeBatch) else null)
	b.lod = true
	Woods.clearing(b, r, wood)
	b.flush(c)
	# Sixteen, not forty. Forty of these cost 5.7ms of a 9ms frame, measured -
	# a ring of trees does not read forty times better than a ring of sixteen.
	# The ring of trees is not drawn here any more. It was decoration you could
	# walk straight through - and a tree you can walk through is worse than no
	# tree. They are placed as real trees at build time now, so they have
	# collision, the rope wraps them, and the grove draws them.
	_draw_freedom_benches(c, r, Color(0.42, 0.33, 0.22))
	var gloss := "w_the_clearing_off_leash"
	match lvl:
		"montserrat": gloss = "w_below_the_monastery_off_leash"
		"molina": gloss = "w_the_snow_by_the_chalet_off_leash"
	_freedom_sign(c, r, I18n.t(gloss))


func _draw_dog_beach(c: Object) -> void:
	# THE DOG BEACH. The other walks all end in the same municipal field; this
	# one ends where the city ends. Dry sand, wet sand, and open sea on the
	# west - and the sea is real water: she swims in it, the ball gets thrown
	# into it, and the owner will not enjoy any of that.
	var r := _freedom_rect()
	c.draw_rect(r, BEACH_SAND)
	# The bay OPENS OUT of the seafront's coastline rather than starting
	# abruptly at the gate. Shore x comes from beach_shore_x so fill,
	# foam and gameplay water agree.
	var bend_y := GATE_Y - 300.0
	var top_y := r.position.y - 40.0
	var bot_y := r.end.y
	var shore := PackedVector2Array([
		Vector2(-330.0, top_y), Vector2(beach_shore_x(top_y), top_y),
		Vector2(beach_shore_x(bend_y), bend_y), Vector2(beach_shore_x(bot_y), bot_y),
		Vector2(-330.0, bot_y),
	])
	# The same sea as the walk's, band for band, so the two meet without a
	# seam at the gate line (#151): the shallows are as wide, and the wet
	# sand narrows to the walk's own strip of it on the way in.
	c.draw_colored_polygon(shore, BEACH_SEA_DEEP)
	var shallow := PackedVector2Array([
		Vector2(beach_shore_x(top_y) - BEACH_SHALLOW_W, top_y), Vector2(beach_shore_x(top_y), top_y),
		Vector2(beach_shore_x(bend_y), bend_y), Vector2(beach_shore_x(bot_y), bot_y),
		Vector2(beach_shore_x(bot_y) - BEACH_SHALLOW_W, bot_y),
		Vector2(beach_shore_x(bend_y) - BEACH_SHALLOW_W, bend_y),
	])
	c.draw_colored_polygon(shallow, BEACH_SEA_SHALLOW)
	var wet := PackedVector2Array([
		Vector2(beach_shore_x(top_y), top_y), Vector2(beach_shore_x(top_y) + 70.0, top_y),
		Vector2(beach_shore_x(bend_y) + 70.0, bend_y),
		Vector2(beach_shore_x(bot_y) + BEACH_WET_W, bot_y),
		Vector2(beach_shore_x(bot_y), bot_y), Vector2(beach_shore_x(bend_y), bend_y),
	])
	c.draw_colored_polygon(wet, BEACH_WET)
	# driftwood and tide drift line along the dog beach waterline
	var db := ShapeBatch.new()
	var dby := top_y + 30.0
	while dby < bot_y - 20.0:
		var dsx := beach_shore_x(dby) + BEACH_WET_W * 0.8
		var dpk := absi(int(dby * 0.17)) % 4
		if dpk == 0:
			db.circle(Vector2(dsx, dby) + Shade.light * 1.5, 2.5, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.20))
			db.circle(Vector2(dsx, dby), 2.4, Color(0.50, 0.48, 0.44))
			db.circle(Vector2(dsx - 0.7, dby - 0.7), 1.2, Color(0.68, 0.66, 0.62))
		elif dpk == 1:
			db.polygon(PackedVector2Array([
				Vector2(dsx, dby - 2.0), Vector2(dsx + 4.0, dby),
				Vector2(dsx, dby + 2.0)
			]), Color(0.96, 0.93, 0.88))
		elif dpk == 2:
			# stranded smooth driftwood stick
			db.line(Vector2(dsx, dby), Vector2(dsx + 8.0, dby + 2.0), Color(0.42, 0.32, 0.22), 2.0)
		dby += 44.0
	db.flush(c)
	# dunes along the east and north instead of a fence: marram grass on pale
	# mounds is a boundary you can see without chain-link
	# Pale sand mounds on pale sand were invisible; a dune reads by its SHADED
	# side and the grass on top, not by being a slightly different beige.
	for dp: Vector2 in dune_spots:
		contact_shadow(c, dp, 27.0, 12.0, 0.16)
		c.draw_circle(dp, 27.0, Color(0.74, 0.67, 0.52))          # the shaded flank
		c.draw_circle(dp - Shade.light * 7.0, 21.0, Color(0.93, 0.88, 0.73))  # the lit crest
		for g in range(6):
			var ga := -PI * 0.62 + (float(g) - 2.5) * 0.26
			var gl := 15.0 + fmod(dp.x * 0.7 + float(g) * 3.0, 9.0)
			c.draw_line(dp - Shade.light * 5.0, dp - Shade.light * 5.0 + Vector2.from_angle(ga) * gl,
				Color(0.55, 0.62, 0.36, 0.9), 2.0)
	# the outdoor shower, a lifeguard chair and parasols: a real beach has
	# furniture, and the shower is hers - it fills the tank back up
	# (the walk has the same two, from the same drawing code)
	_draw_beach_shower(c, Vector2(BEACH_SEA_R + 150.0, r.position.y + 120.0))
	# the tower's legs and ladder; on the seafront walk its cabin is over
	# everyone (the overhead layer, draw_overhead_onto)
	_draw_lifeguard_tower(c, dog_beach_tower(), true, lvl != "beach" and lvl != "llevant")
	# the parasols, spaced round the agility lane (which runs between the
	# first two): here the shade each casts falling clear of it, and their
	# canopies overhead (draw_overhead_piece)
	for pa: Vector2 in beach_parasol_spots():
		contact_shadow(c, pa, BEACH_PARASOL_R, 30.0, 0.20)
	_draw_freedom_benches(c, r, Color(0.62, 0.5, 0.34))
	if lvl == "cremada":
		_freedom_sign(c, r, I18n.t("w_where_the_devil_burns_off_leash"))
	elif lvl == "sitges":
		_freedom_sign(c, r, I18n.t("w_under_sant_bartomeu_off_leash"))
	else:
		_freedom_sign(c, r, I18n.t("w_the_dog_beach_off_leash"))
	_draw_espigo(c)


# the espigó: a breakwater of big rocks across the water at the gate line,
# which is where the dog beach's bottom boundary runs (LevelBuild.build_walls)
func _draw_espigo(c: Object) -> void:
	if walk_mod != null and walk_mod.has_method("draw_espigo"):
		walk_mod.draw_espigo(self, c)
		return
	var b := ShapeBatch.new()
	var fy := GATE_Y - 30.0
	var bx := FREEDOM_WALL_W - 10.0
	var k := 0
	while bx < BEACH_GATE_SHORE_X + 10.0:
		var rr := 15.0 + fmod(float(k) * 7.3, 8.0)
		var rp := Vector2(bx, fy + fmod(float(k) * 5.1, 8.0) - 4.0)
		b.circle(rp + Shade.light * 5.0, rr, Color(0.10, 0.20, 0.26, 0.45))
		b.circle(rp, rr, Color(0.46, 0.44, 0.40))
		b.circle(rp - Shade.light * rr * 0.35, rr * 0.5, Color(0.60, 0.58, 0.53))
		bx += rr * 1.5
		k += 1
	b.flush(c)


# --- writing that belongs to the world --------------------------------
#
# The title and the walk's name used to float over the level as HUD labels,
# which is the one thing on screen that admits it is a screen. They are drawn
# INTO the world now, in whatever medium that walk would actually have to hand:
# chalk on the boulevard, a stick in the sand at the beach, scuffed dirt in the
# park, a painted board at the station. Because they live in world space they
# scroll away underfoot as you set off, which is free parallax and costs one
# more string per frame while the title is up.

const SIGN_STYLES := {
	"street": "chalk", "market": "chalk", "spook": "chalk",
	"beach": "sand", "llevant": "sand", "park": "dirt", "trail": "dirt", "barri": "dirt",
	"station": "board", "site": "board", "scrap": "board",
	"rain": "wet", "oldtown": "tile", "tutorial": "chalk",
}


# Light sign colour, undone against the night tint, so a chalk stroke or a
# lit board stays the colour it was painted. Dark strokes are left to the
# tint, which keeps them sitting in the ground instead of floating on it.
func _sign_ink(col: Color) -> Color:
	var lum := col.r * 0.30 + col.g * 0.59 + col.b * 0.11
	if lum < 0.55 or night_cm == null:
		return col
	return SkyLook.light(col, night_cm.color)


func _hand_text(at: Vector2, txt: String, px: int, col: Color, jitter: float,
		key: float) -> void:
	# Each glyph placed by hand with its own wobble and tilt, so it reads as
	# something a person drew rather than something a font laid out. Advance
	# widths come from the font, so it stays centred whatever it says.
	var f := font
	var total: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x - total * 0.5
	for i in range(txt.length()):
		var ch := txt.substr(i, 1)
		var w: float = f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		# deterministic per-character wobble: same title, same wobble, always
		var n := sin(float(i) * 12.9898 + key) * 43758.5453
		var wob := fmod(absf(n), 1.0) * 2.0 - 1.0
		var n2 := sin(float(i) * 78.233 + key * 1.7) * 12345.6789
		var wob2 := fmod(absf(n2), 1.0) * 2.0 - 1.0
		_wc.draw_set_transform(Vector2(x + w * 0.5, at.y + wob * jitter),
			wob2 * jitter * 0.02, Vector2.ONE)
		_wc.draw_char(f, Vector2(-w * 0.5, 0.0), ch, px, _sign_ink(col))
		x += w
	_wc.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_world_text(at: Vector2, txt: String, px: int, style: String,
		key := 1.0) -> void:
	match style:
		"chalk":
			# pastel chalk: a soft dusty ghost under a brighter stroke, drawn
			# twice off-register the way chalk goes down
			_hand_text(at + Vector2(2, 2), txt, px, Color(0.55, 0.52, 0.48, 0.30), 2.2, key)
			_hand_text(at, txt, px, Color(0.96, 0.93, 0.86, 0.80), 2.2, key)
			_hand_text(at - Vector2(1, 1), txt, px, Color(1, 1, 1, 0.35), 2.4, key + 3.0)
		"sand":
			# a trench dragged with a stick: dark inside, bright sand piled on
			# the light side of the furrow
			_hand_text(at + Shade.light * 3.0, txt, px, Color(0.62, 0.55, 0.42, 0.75), 3.0, key)
			_hand_text(at, txt, px, Color(0.48, 0.42, 0.32, 0.85), 3.0, key)
			_hand_text(at - Shade.light * 2.0, txt, px, Color(0.97, 0.93, 0.82, 0.55), 3.0, key)
		"dirt":
			# scuffed into bare earth with a paw
			_hand_text(at, txt, px, Color(0.34, 0.28, 0.20, 0.75), 3.4, key)
			_hand_text(at - Vector2(1, 2), txt, px, Color(0.52, 0.46, 0.34, 0.5), 3.4, key + 2.0)
		"wet":
			# written on wet asphalt: it runs, and the shine sits under it
			_hand_text(at + Vector2(0, 3), txt, px, Color(0.55, 0.62, 0.70, 0.35), 2.0, key)
			_hand_text(at, txt, px, Color(0.80, 0.86, 0.92, 0.70), 2.0, key)
		"tile":
			# painted tiles set into the wall of the alley
			var w: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var pad := 16.0
			var r := Rect2(at.x - w * 0.5 - pad, at.y - float(px) * 0.86,
				w + pad * 2.0, float(px) * 1.2)
			_wc.draw_rect(r, _sign_ink(Color(0.90, 0.88, 0.82)))
			_wc.draw_rect(r, Color(0.30, 0.42, 0.62), false, 3.0)
			var tx := r.position.x
			while tx < r.end.x:
				_wc.draw_line(Vector2(tx, r.position.y), Vector2(tx, r.end.y),
					Color(0.72, 0.72, 0.70, 0.6), 1.0)
				tx += r.size.y * 0.5
			_hand_text(at, txt, px, Color(0.18, 0.30, 0.55, 0.92), 0.8, key)
		_:
			# a works board or a departures board: dot-matrix on steel
			var bw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			var br := Rect2(at.x - bw * 0.5 - 22.0, at.y - float(px) * 0.9,
				bw + 44.0, float(px) * 1.3)
			_wc.draw_rect(br, Color(0.14, 0.15, 0.16))
			_wc.draw_rect(br, _sign_ink(Color(0.40, 0.42, 0.44)), false, 3.0)
			_wc.draw_rect(Rect2(br.position.x + 4.0, br.position.y + 4.0, br.size.x - 8.0, 3.0),
				Color(1, 1, 1, 0.10))
			_hand_text(at, txt, px, Color(0.98, 0.78, 0.28, 0.95), 0.0, key)


# the tutorial walks another walk's ground, but it is still the First Walk
func _walk_name() -> String:
	return I18n.t("w_first_walk") if tutorial_mode else String(Game.LEVEL_NAMES[lvl])


func _sign_mat() -> String:
	return WorldSign.material_for("tutorial" if tutorial_mode else lvl, Game.weather)


# The name and the browse arrows, as loose pieces for a walk with a
# material. Built from what the title step says; the same step twice keeps
# the pieces where they are. The way in is the arrival (systems/arrival.gd),
# not a word on the ground.
func build_signs() -> void:
	var mat := _sign_mat()
	var arrows := not started and menu_step == 1
	var want := "%s/%d/%s" % [mat, 0 if menu_step == 0 and not started else 1, arrows]
	if want == _signs_for:
		return
	_signs_for = want
	signs.clear()
	signs_built += 1
	if mat == "":
		return
	var e := walk_edges(START_Y - 190.0)
	var room := maxf(300.0, e.y - e.x - 80.0)
	var mid := (e.x + e.y) * 0.5
	var born := AnimClock.msec() / 1000.0
	if menu_step == 0 and not started:
		signs.append(WorldSign.build("PATH OF", Vector2(mid, START_Y - 232.0), 44.0, mat, 1.0, room))
		signs.append(WorldSign.build("LEASH RESISTANCE", Vector2(mid, START_Y - 172.0), 44.0, mat, 2.0, room))
		for sg: Dictionary in signs:
			sg.born = born
		_share_bed(signs[0], signs[1])
	else:
		var name := _walk_name()
		# the name stays on the path, inside its edges where the letters lie: a
		# long one breaks onto two lines or, where it cannot, comes down in size
		var span := name_span()
		var nroom := minf(span.y - span.x - NAME_MARGIN, NAME_MAX_W)
		var np := name_place()
		var nm: Dictionary
		if np.is_empty():
			nm = WorldSign.build_name(name, Vector2((span.x + span.y) * 0.5, NAME_Y), NAME_H, mat, 4.0, nroom)
		else:
			nm = WorldSign.build_name(name, Vector2(float(np.x), NAME_Y + float(np.get("down", 0.0))), NAME_H, mat, 4.0,
				float(np.room))
		nm.born = born
		signs.append(nm)
		_name_baseline = float(nm.baseline)
		# (the walk select's browse arrows are on its card, hud/menu_screen.gd,
		# so the name has its path to itself and one size on every screen)
	# over the gate, what is through it and what that means, in the same stuff,
	# centred in the mouth as its posts stand (_draw_gate) and no wider
	var ge := walk_edges(GATE_Y - 16.0)
	var gl := maxf(gate_l, ge.x)
	var gr := minf(gate_r, ge.y)
	var gm := (gl + gr) * 0.5
	var gw := maxf(160.0, gr - gl - GATE_SIGN_MARGIN * 2.0)
	var gmat := String(GATE_SIGN_MATS.get(mat, mat))
	signs.append(WorldSign.build(gate_text, Vector2(gm, GATE_Y - GATE_NAME_BASE), GATE_NAME_H, gmat, 11.0, gw))
	signs.append(WorldSign.build(I18n.t("w_off_leash_gate"), Vector2(gm, GATE_Y - GATE_SUB_BASE), GATE_SUB_H, gmat, 12.0, gw))
	if GATE_SIGN_BACKINGS.has(mat):
		var gb: Array = GATE_SIGN_BACKINGS[mat]
		for sg: Dictionary in [signs[signs.size() - 2], signs[signs.size() - 1]]:
			sg.backing = gb[0]
			if gb.size() > 1:
				sg.tones = gb[1]
	elif GATE_SIGN_PANELS.has(lvl) and not tutorial_mode:
		for sg: Dictionary in [signs[signs.size() - 2], signs[signs.size() - 1]]:
			sg.backing = "tiles"
			sg.tones = GATE_SIGN_PANELS[lvl]
	_share_bed(signs[signs.size() - 2], signs[signs.size() - 1])


# Two lines of one name lie on one bed or backing (a flower bed, a tile panel, a
# newspaper), not two boxes overlapping: drawn by `first`, which is drawn
# first, under both.
func _share_bed(first: Dictionary, second: Dictionary) -> void:
	var mat := String(first.mat)
	if mat != "carnations" and WorldSign.backing_of(first) == "":
		return
	var bed := WorldSign.planter_rect(first).merge(WorldSign.planter_rect(second))
	first.planter = bed
	second.planter = bed
	second.bed_shared = true


func _tick_signs(delta: float) -> void:
	if signs.is_empty():
		return
	var bodies := [[dog.global_position, dog.velocity, 15.0], [human.global_position, human.velocity, 18.0]]
	var rope := []
	if not leash.detached:
		for k in range(leash.pts.size()):
			rope.append([leash.pts[k], (leash.pts[k] - leash.prev[k]) / maxf(delta, 0.001)])
	var toppled := 0
	for sg: Dictionary in signs:
		toppled += WorldSign.tick(sg, bodies, rope, delta, elapsed, self)
	if toppled > 0:
		Sfx.play("clatter", 1.0, -14.0)


# Whether a sign is drawn with the world drawn for the band vt..vb.
func sign_shown(sg: Dictionary, vt: float, vb: float) -> bool:
	if float(sg.bottom) < vt - 60.0 or float(sg.top) > vb + 60.0:
		return false
	# HOME means nothing before she has set off, and on the title and the
	# walk select it sits under the prompt bar (#21)
	return started or String(sg.get("txt", "")) != "HOME"


func _draw_signs(vt: float, vb: float) -> void:
	draw_signs_onto(_wc, vt, vb)


# the sign layer's picture: every sign shown for the band vt..vb
func draw_signs_onto(c: Object, vt: float, vb: float) -> void:
	for sg: Dictionary in signs:
		if sign_shown(sg, vt, vb):
			WorldSign.draw(c, sg, AnimClock.msec() / 1000.0, Shade.light)


func _draw_ground_title() -> void:
	# On the title screen the game's name is on the ground she is standing
	# on; on the walk select it is the walk's name. A walk with a material
	# (world/world_sign.gd) spells it in loose pieces, drawn by _draw_signs
	# whether or not the walk has started; the rest write it in their medium
	# here. The gloss is menu text, and fades as the walk begins.
	var style := String(SIGN_STYLES.get(lvl, "chalk"))
	var mat := _sign_mat()
	var ge := walk_edges(START_Y - 190.0)
	var mid := (ge.x + ge.y) * 0.5
	if menu_step != 0 or started:
		var ns := name_span()
		mid = (ns.x + ns.y) * 0.5
	if menu_step == 0 and not started:
		if mat == "":
			_draw_world_text(Vector2(mid, START_Y - 232.0), "PATH OF", 52, style, 1.0)
			_draw_world_text(Vector2(mid, START_Y - 176.0), "LEASH RESISTANCE", 52, style, 2.0)
		# no subtitle under the title: the name and the walk say it
		return
	var name := _walk_name().to_upper()
	var y := START_Y - 190.0
	if mat == "":
		_draw_world_text(Vector2(mid, y), name, 46, style, 4.0)
		if menu_step == 1 and not started:
			var w: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
			_draw_world_text(Vector2(mid - w * 0.5 - 44.0, y), "<", 46, style, 6.0)
			_draw_world_text(Vector2(mid + w * 0.5 + 44.0, y), ">", 46, style, 7.0)
	# The name is Catalan for character; this says what it MEANS, because the
	# game ships in English and nobody should have to guess what a walk is.
	# On the walk select the plaque says it, in type. Here it is the line
	# under the name as the walk begins, and it has to read on any ground.
	var gloss := Game.gloss("tutorial" if tutorial_mode else lvl)
	if gloss != "":
		var np := name_place()
		if np.is_empty():
			_draw_gloss(Vector2(mid, gloss_baseline(y)), gloss)
		else:
			_draw_gloss(Vector2(float(np.x), gloss_baseline(y)), gloss, float(np.room))


# Where a walk centres its name and gloss across the path when the middle of
# its walls is not the middle of its ground: its module's name_place(m) gives
# the centre ("x"), the room either side of it together ("room") and how far
# down the walk from NAME_Y it lies ("down", for a turned camera). Empty
# for every walk that centres them between its edges.
func name_place() -> Dictionary:
	if walk_mod != null and walk_mod.has_method("name_place"):
		return walk_mod.name_place(self)
	return {}


# The stretch of path every row of a walk's name and its gloss lies on, as
# (left, right): the narrowest the path gets between the name's top and the
# gloss, so a name on a bend (Montjuïc) sits on the path, not the grass.
func name_span() -> Vector2:
	var lo := -INF
	var hi := INF
	var y := NAME_Y - NAME_H
	while y <= NAME_Y + NAME_H * 1.6 + GLOSS_GAP:
		var e := walk_edges(y)
		lo = maxf(lo, e.x)
		hi = minf(hi, e.y)
		y += 8.0
	return Vector2(lo, hi)


# where the gloss's baseline is: its cap line GLOSS_GAP under the name's
func gloss_baseline(fallback_y := START_Y - 190.0) -> float:
	var base := _name_baseline if _sign_mat() != "" else fallback_y
	return base + GLOSS_GAP + float(GLOSS_PX) * 0.72


# The line under the name, in the player's language. No box: cream type with a
# dark outline and a soft shadow, so it reads by brightness on sand, grass,
# snow, wet paving and a night street, whatever colours the reader can tell
# apart. Drawn so the night tint cannot grey it.
const GLOSS_PX := 24
const GLOSS_EDGE := 4
func _draw_gloss(at: Vector2, txt: String, room := -1.0) -> void:
	if gloss_a <= 0.01:
		return
	var f: Font = load("res://hud/ui_kit.gd").body()
	# on the path too: a long gloss on a narrow walk comes down in size
	if room < 0.0:
		var ge := walk_edges(at.y)
		room = ge.y - ge.x - NAME_MARGIN
	var px := GLOSS_PX
	var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > room:
		px = maxi(18, int(float(GLOSS_PX) * room / w))
		w = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x0 := at.x - w * 0.5
	if not started and menu_step == 2 and cam != null and name_place().is_empty():
		var vw: float = get_viewport_rect().size.x / cam.zoom.x
		x0 = maxf(x0, cam.position.x - vw * 0.5 + GLOSS_CLEAR_X / cam.zoom.x)
	var o := Vector2(x0, at.y)
	var tint: Color = night_cm.color if night_cm != null else Color.WHITE
	# a thin edge and a close shadow: a fat outline turned the letters to blobs
	_wc.draw_string_outline(f, o + Vector2(0.0, 2.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GLOSS_EDGE + 2,
		SkyLook.light(Color(0.02, 0.02, 0.04, 0.28 * gloss_a), tint))
	_wc.draw_string_outline(f, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px, GLOSS_EDGE,
		SkyLook.light(Color(0.08, 0.07, 0.10, 0.85 * gloss_a), tint))
	_wc.draw_string(f, o, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		SkyLook.light(Color(0.99, 0.96, 0.88, gloss_a), tint))


# An outdoor shower from above: a steel column on a slatted timber footplate,
# the rose over it and the drip below. The dog beach's (it refills the tank)
# and the two at the top of the sand on the walk.
func _draw_beach_shower(c: Object, sh: Vector2) -> void:
	var b := ShapeBatch.new()
	var plate := Rect2(sh.x - 15.0, sh.y - 13.0, 30.0, 30.0)
	b.rect(Rect2(plate.position + Shade.light * 3.0, plate.size), Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.16))
	b.rect(plate, Color(0.50, 0.38, 0.26))
	for k in range(5):
		var sx := plate.position.x + 1.0 + float(k) * 6.0
		b.rect(Rect2(sx, plate.position.y + 1.0, 4.0, plate.size.y - 2.0),
			Color(0.64, 0.50, 0.34))
		b.circle(Vector2(sx + 2.0, plate.position.y + 3.0), 0.8, Color(0.35, 0.25, 0.15))
		b.circle(Vector2(sx + 2.0, plate.end.y - 3.0), 0.8, Color(0.35, 0.25, 0.15))
	# the puddle it always leaves, darker sand round the plate
	b.circle(sh + Vector2(10.0, 16.0), 10.0, Color(0.55, 0.50, 0.40, 0.35))
	# stainless drainage grate set into the puddle
	var drain := Rect2(sh.x + 5.0, sh.y + 11.0, 10.0, 10.0)
	b.rect(drain, Color(0.60, 0.62, 0.64))
	b.rect(drain.grow(-1.5), Color(0.42, 0.44, 0.46))
	for dxi in range(3):
		var gx := drain.position.x + 2.5 + float(dxi) * 2.5
		b.line(Vector2(gx, drain.position.y + 2.0), Vector2(gx, drain.end.y - 2.0), Color(0.24, 0.25, 0.26), 1.0)
	# wet duckboard sheen
	b.circle(sh + Vector2(0.0, -8.0), 6.0, Color(0.40, 0.28, 0.18, 0.4))
	b.flush(c)
	cast_shadow(c, sh, 5.0, 34.0)
	c.draw_circle(sh, 7.0, Color(0.68, 0.70, 0.72))
	# upper shower column and rose
	c.draw_line(sh, sh + Vector2(0, -16.0), Color(0.76, 0.78, 0.80), 4.0)
	c.draw_circle(sh + Vector2(0, -18.0), 5.0, Color(0.82, 0.86, 0.88))
	# lower foot-wash tap (rentapeus)
	c.draw_line(sh, sh + Vector2(0.0, 8.0), Color(0.74, 0.76, 0.78), 3.0)
	c.draw_circle(sh + Vector2(0.0, 8.0), 2.6, Color(0.85, 0.88, 0.90))
	c.draw_line(sh + Vector2(-3.0, 7.5), sh + Vector2(3.0, 7.5), Color(0.60, 0.62, 0.65), 1.5)
	c.draw_circle(sh + Vector2(0.0, 12.0), 1.4, Color(0.7, 0.86, 0.95, 0.6))
	for di in range(4):
		c.draw_line(sh + Vector2(-6.0 + float(di) * 4.0, -14.0),
			sh + Vector2(-6.0 + float(di) * 4.0, -4.0), Color(0.7, 0.86, 0.95, 0.5), 1.5)


# A lifeguard tower from above, in two parts so the walk's can stand over her:
# the legs, ladder and long shadow on the sand, and the yellow cabin with its
# flag, which the walk draws on the overhead layer and the dog beach draws on
# its own canvas with the rest.
func _draw_lifeguard_tower(c: Object, lg: Vector2, legs: bool, cabin: bool) -> void:
	var b := ShapeBatch.new()
	if legs:
		var shade := Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.20)
		# a tall thing announces itself by its shadow: the cabin's, well clear
		b.rect(Rect2(lg + Shade.light * 46.0 - Vector2(15.0, 15.0), Vector2(30.0, 30.0)), shade)
		for lo: Vector2 in [Vector2(-20, -20), Vector2(20, -20), Vector2(-20, 20), Vector2(20, 20)]:
			b.line(lg + lo, lg + lo + Shade.light * 44.0, shade, 3.0)
			b.circle(lg + lo, 3.6, Color(0.30, 0.28, 0.24))
			b.circle(lg + lo + Vector2(-0.8, -0.8), 2.2, Color(0.92, 0.92, 0.88))
		# cross-bracing diagonal shadows on the sand
		b.line(lg + Vector2(-20, -20) + Shade.light * 22.0, lg + Vector2(20, 20) + Shade.light * 22.0, shade, 1.2)
		b.line(lg + Vector2(20, -20) + Shade.light * 22.0, lg + Vector2(-20, 20) + Shade.light * 22.0, shade, 1.2)
		# structural perimeter tie-beams between leg footings
		b.line(lg + Vector2(-20, -20), lg + Vector2(20, -20), Color(0.72, 0.70, 0.65), 1.5)
		b.line(lg + Vector2(-20, 20), lg + Vector2(20, 20), Color(0.72, 0.70, 0.65), 1.5)
		b.line(lg + Vector2(-20, -20), lg + Vector2(-20, 20), Color(0.72, 0.70, 0.65), 1.5)
		# hanging lifebuoy ring (salva-vides) on the seaward stanchion
		var bp := lg + Vector2(-19.0, 8.0)
		b.circle(bp + Shade.light * 10.0, 4.5, shade)
		b.circle(bp, 4.5, Color(0.96, 0.44, 0.14))
		b.circle(bp, 2.2, Color(0.85, 0.80, 0.68))
		b.rect(Rect2(bp.x - 1.0, bp.y - 4.5, 2.0, 9.0), Color(0.98, 0.98, 0.98))
		b.rect(Rect2(bp.x - 4.5, bp.y - 1.0, 9.0, 2.0), Color(0.98, 0.98, 0.98))
		b.circle(bp, 2.0, Color(0.85, 0.80, 0.68))
		# the ladder up the landward side
		var l0 := lg + Vector2(17.0, -6.0)
		for side: float in [0.0, 12.0]:
			b.line(l0 + Vector2(0.0, side), l0 + Vector2(26.0, side), Color(0.88, 0.86, 0.80), 2.0)
		for rung in range(5):
			var rx := l0.x + 4.0 + float(rung) * 5.0
			b.line(Vector2(rx, l0.y), Vector2(rx, l0.y + 12.0), Color(0.80, 0.78, 0.72), 1.5)
	if cabin:
		b.rect(Rect2(lg.x - 14.0, lg.y - 14.0, 30.0, 30.0), Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.25))
		b.rect(Rect2(lg.x - 17.0, lg.y - 17.0, 34.0, 34.0), Color(0.62, 0.56, 0.22))
		b.rect(Rect2(lg.x - 15.0, lg.y - 15.0, 30.0, 30.0), Color(0.86, 0.80, 0.34))
		b.rect(Rect2(lg.x - 9.0, lg.y - 9.0, 18.0, 18.0), Color(0.94, 0.90, 0.58))
		b.rect(Rect2(lg.x - 15.0, lg.y - 15.0, 30.0, 4.0), Color(0.80, 0.26, 0.20))
		# Salvament de Platges emblem: red cross on white square
		b.rect(Rect2(lg.x - 4.0, lg.y - 4.0, 8.0, 8.0), Color(0.98, 0.98, 0.96))
		b.rect(Rect2(lg.x - 1.0, lg.y - 3.0, 2.0, 6.0), Color(0.86, 0.18, 0.16))
		b.rect(Rect2(lg.x - 3.0, lg.y - 1.0, 6.0, 2.0), Color(0.86, 0.18, 0.16))
		# public announcement horn / speaker pointing seaward
		b.circle(lg + Vector2(-15.0, 12.0), 2.0, Color(0.35, 0.35, 0.38))
		b.polygon(PackedVector2Array([
			lg + Vector2(-15.0, 10.5), lg + Vector2(-22.0, 7.5),
			lg + Vector2(-22.0, 16.5), lg + Vector2(-15.0, 13.5)
		]), Color(0.84, 0.84, 0.82))
		b.line(lg + Vector2(-22.0, 7.5), lg + Vector2(-22.0, 16.5), Color(0.30, 0.30, 0.32), 1.5)
		# the flag on its pole at the seaward corner: green, swim away
		var fp := lg + Vector2(-17.0, -17.0)
		b.circle(fp, 2.4, Color(0.36, 0.36, 0.38))
		b.polygon(PackedVector2Array([fp + Vector2(-1.0, -1.0), fp + Vector2(-17.0, -6.0), fp + Vector2(-5.0, -12.0)]),
			Color(0.24, 0.62, 0.30))
	b.flush(c)


# the shade over a chiringuito's terrace: a timber pergola with reed matting
# laid across it, the tables showing through between the reeds. Overhead
# (draw_overhead_piece), into the canopy layer's batch.
func _draw_pergola(b: ShapeBatch, cn: Rect2) -> void:
	var ry := cn.position.y + 4.0
	var k := 0
	while ry < cn.end.y - 2.0:
		if k % 4 != 3:
			b.line(Vector2(cn.position.x + 2.0, ry), Vector2(cn.end.x - 2.0, ry), Color(0.84, 0.74, 0.50, 0.5), 3.0)
		ry += 5.0
		k += 1
	for bx: float in [cn.position.x + 3.0, cn.get_center().x, cn.end.x - 3.0]:
		b.line(Vector2(bx, cn.position.y), Vector2(bx, cn.end.y), Color(0.30, 0.20, 0.12, 0.35), 6.0)
		b.line(Vector2(bx, cn.position.y), Vector2(bx, cn.end.y), Color(0.52, 0.36, 0.22), 4.0)
	for corner: Vector2 in [cn.position, Vector2(cn.end.x, cn.position.y), Vector2(cn.position.x, cn.end.y), cn.end]:
		b.circle(corner, 5.0, Color(0.40, 0.28, 0.18))


func _draw_park_props(c: Object, vt: float, vb: float) -> void:
	for pp in park_props:
		var p: Vector2 = pp.pos
		# these were drawn in full every redraw with no culling at all
		if p.y < vt - 60.0 or p.y > vb + 60.0:
			continue
		# a walk whose space is not a park draws its own furniture (L'Aeroport's
		# cabin: bags to dig in, trolleys, roller cases)
		if walk_mod != null and walk_mod.has_method("draw_park_prop") and walk_mod.draw_park_prop(self, c, pp):
			continue
		var prog := float(pp.prog)
		var done: bool = pp.done
		# everything gets a shadow: it is an object, not a decal. Uprights get
		# a cast one, things lying on the ground get a contact patch.
		match String(pp.kind):
			"post" when freedom_kind == "placa":
				contact_shadow(c, p, 8.0, 5.0)
			"dig" when freedom_kind == "placa":
				# dug in a tree pit's earth, not through the paving
				c.draw_rect(Rect2(p - Vector2(24, 24), Vector2(48, 48)), Color(0.38, 0.30, 0.22))
				c.draw_rect(Rect2(p - Vector2(24, 24), Vector2(48, 48)), Color(0.30, 0.30, 0.32), false, 2.0)
			"post":
				cast_shadow(c, p, 5.0, 34.0)
			"shrub":
				contact_shadow(c, p, 15.0, 9.0)
			"log", "driftwood":
				contact_shadow(c, p, 17.0, 6.0)
			"dig":
				pass       # a hole in the ground casts nothing
			_:
				contact_shadow(c, p, 14.0, 7.0)
		match String(pp.kind):
			"dig":
				# A HOLE, which means a rim of thrown earth around it and dark
				# inside - flat brown circles read as stains on the grass, and
				# this is the main reward for wandering off the path.
				var soil := Color(0.34, 0.26, 0.18)
				# spoil heaped on the far side, where a digging dog puts it
				c.draw_circle(p + Shade.light * 9.0, 16.0, soil.lightened(0.10))
				c.draw_circle(p + Shade.light * 12.0, 10.0, soil.lightened(0.22))
				c.draw_circle(p, 17.0, soil.darkened(0.10))
				# the pit: darker toward the light side, where the wall is
				c.draw_circle(p, 12.0 + prog * 3.0, soil.darkened(0.42 + prog * 0.2))
				c.draw_circle(p - Shade.light * 3.0, 8.0 + prog * 3.0, soil.darkened(0.62))
				c.draw_arc(p, 13.0 + prog * 3.0, PI * 0.95, PI * 1.95, 14,
					soil.lightened(0.30), 2.0)
				# clods and a couple of scratched-up roots
				for i in range(5):
					var a := TAU * float(i) / 5.0 + p.x * 0.02
					c.draw_circle(p + Vector2.from_angle(a) * (15.0 + prog * 6.0), 3.0, soil)
				c.draw_line(p + Vector2(-14, 6), p + Vector2(-6, 10), soil.lightened(0.3), 1.5)
				if done:
					# the prize, unearthed and left sitting in the hole
					c.draw_circle(p, 9.0, soil.darkened(0.35))
					c.draw_rect(Rect2(p.x - 7.0, p.y - 2.5, 14.0, 5.0), Color(0.92, 0.89, 0.80))
					c.draw_circle(p + Vector2(-7.0, 0.0), 3.4, Color(0.92, 0.89, 0.80))
					c.draw_circle(p + Vector2(7.0, 0.0), 3.4, Color(0.92, 0.89, 0.80))
				elif prog > 0.05:
					c.draw_arc(p, 22.0, -PI / 2.0, -PI / 2.0 + TAU * prog / 1.1, 18, Color(1, 0.9, 0.5), 3.0)
			"log" when walk_mod != null and walk_mod.has_method("draw_log_prop"):
				walk_mod.draw_log_prop(self, c, p)
			"log":
				# a fallen log: bark, end grain, and a couple of knots
				var bark := Color(0.40, 0.30, 0.20)
				c.draw_rect(Rect2(p.x - 30.0, p.y - 9.0, 60.0, 18.0), bark)
				c.draw_rect(Rect2(p.x - 30.0, p.y - 9.0, 60.0, 5.0), bark.lightened(0.18))
				c.draw_circle(Vector2(p.x + 30.0, p.y), 9.0, Color(0.62, 0.50, 0.34))
				c.draw_arc(Vector2(p.x + 30.0, p.y), 5.0, 0, TAU, 10, Color(0.48, 0.38, 0.25), 1.5)
				c.draw_circle(Vector2(p.x - 8.0, p.y - 1.0), 3.0, bark.darkened(0.30))
			"driftwood":
				var pale := Color(0.72, 0.67, 0.58) if lvl == "besos" else Color(0.68, 0.63, 0.55)
				c.draw_rect(Rect2(p.x - 32.0, p.y - 6.0, 64.0, 12.0), pale)
				c.draw_line(p + Vector2(-32, -1), p + Vector2(32, -1), pale.darkened(0.22), 2.0)
				c.draw_line(p + Vector2(8, -6), p + Vector2(22, -16), pale, 5.0)
				if lvl == "besos":
					# flood-caught river reeds tangled against the upstream flank
					c.draw_line(p + Vector2(-18, 5), p + Vector2(6, 7), Color(0.56, 0.52, 0.34), 2.2)
					c.draw_circle(p + Vector2(-28, 0), 4.5, Color(0.46, 0.42, 0.34))
			"tyre":
				c.draw_circle(p, 17.0, Color(0.14, 0.14, 0.15))
				c.draw_circle(p, 9.0, Color(0.26, 0.30, 0.24))
				for i in range(10):
					var a := TAU * float(i) / 10.0
					c.draw_line(p + Vector2.from_angle(a) * 11.0, p + Vector2.from_angle(a) * 17.0, Color(0.24, 0.24, 0.26), 2.0)
			"rock" when lvl == "montjuic":
				# a pyramid of cast-iron fortress cannonballs on an ashlar plinth
				c.draw_rect(Rect2(p - Vector2(15, 13), Vector2(30, 26)), Color(0.66, 0.62, 0.54))
				c.draw_rect(Rect2(p - Vector2(15, 13), Vector2(30, 26)), Color(0.46, 0.43, 0.38), false, 1.5)
				for off: Vector2 in [Vector2(-6, -4), Vector2(6, -4), Vector2(-6, 5), Vector2(6, 5), Vector2(0, -1)]:
					c.draw_circle(p + off, 5.8, Color(0.16, 0.17, 0.19))
					c.draw_circle(p + off + Vector2(-1.8, -1.8), 2.0, Color(0.38, 0.40, 0.44))
			"rock" when lvl == "besos":
				# water-smoothed pale limestone river cobbles
				c.draw_circle(p + Vector2(-4, 1), 13.0, Color(0.68, 0.66, 0.60))
				c.draw_circle(p + Vector2(-6, -2), 8.5, Color(0.78, 0.76, 0.70))
				c.draw_circle(p + Vector2(9, 4), 8.0, Color(0.60, 0.58, 0.53))
				c.draw_circle(p + Vector2(7, 2), 4.5, Color(0.72, 0.70, 0.64))
			"rock":
				# faceted rather than round: a boulder is flat planes, and the
				# planes are what catch the light differently
				var rcol := Color(0.62, 0.48, 0.34) if lvl == "guell" else Color(0.46, 0.44, 0.42)
				var tcol := Color(0.76, 0.62, 0.46) if lvl == "guell" else Color(0.63, 0.61, 0.57)
				var rp := PackedVector2Array()
				for i in range(7):
					var a := TAU * float(i) / 7.0 + p.y * 0.01
					var rr := 13.0 + fmod(float(i) * 5.7 + p.x * 0.03, 4.0)
					rp.append(p + Vector2(cos(a) * rr, sin(a) * rr * 0.88))
				c.draw_colored_polygon(rp, rcol)
				var top := PackedVector2Array()
				for i in range(5):
					var a2 := TAU * float(i) / 5.0 + 0.4
					top.append(p - Shade.light * 4.0 + Vector2(cos(a2), sin(a2) * 0.9) * 8.0)
				c.draw_colored_polygon(top, tcol)
				c.draw_polyline(rp, rcol.darkened(0.25), 1.4)
			"post" when freedom_kind == "placa":
				# a cast-iron bollard, the barri's lamp-post for dogs
				c.draw_circle(p, 13.0, Color(0.52, 0.48, 0.42, 0.35))
				if lvl == "neteja":
					# a ring of white BCNeteja hose-down soap suds around the foot
					c.draw_arc(p, 11.5, 0, TAU, 14, Color(0.92, 0.96, 1.0, 0.55), 2.2)
				c.draw_circle(p, 7.0, Color(0.16, 0.17, 0.18))
				if lvl == "partit":
					c.draw_arc(p, 5.8, 0, PI, 8, Color(0.62, 0.12, 0.24), 2.0)
					c.draw_arc(p, 5.8, PI, TAU, 8, Color(0.12, 0.26, 0.58), 2.0)
				c.draw_circle(p + Vector2(-1.5, -1.5), 4.5, Color(0.28, 0.29, 0.31))
				c.draw_circle(p + Vector2(-2.0, -2.0), 1.6, Color(0.50, 0.52, 0.54))
			"planter":
				if lvl == "spook":
					# a castanyera's brazier: a steel drum on its legs, coals
					# glowing through the grille, sacks of chestnuts by it
					c.draw_circle(p, 48.0, Color(1.0, 0.60, 0.24, 0.10))
					contact_shadow(c, p, 18.0, 8.0, 0.25)
					c.draw_circle(p + Vector2(18, 14), 9.0, Color(0.62, 0.50, 0.34))
					c.draw_circle(p + Vector2(-17, 15), 8.0, Color(0.58, 0.47, 0.32))
					c.draw_circle(p, 17.0, Color(0.16, 0.15, 0.15))
					c.draw_circle(p, 13.0, Color(0.96, 0.44, 0.12))
					c.draw_circle(p, 8.0, Color(1.0, 0.78, 0.32))
					for g in range(3):
						c.draw_line(p + Vector2(-13.0, -6.0 + float(g) * 6.0), p + Vector2(13.0, -6.0 + float(g) * 6.0), Color(0.12, 0.10, 0.10), 1.5)
					continue
				if lvl == "market":
					# stacked wooden Boqueria fruit & produce crates outside the hall
					c.draw_rect(Rect2(p - Vector2(17, 15), Vector2(34, 30)), Color(0.68, 0.52, 0.32))
					c.draw_rect(Rect2(p - Vector2(17, 15), Vector2(34, 30)), Color(0.46, 0.34, 0.20), false, 2.0)
					c.draw_line(p + Vector2(-16, 0), p + Vector2(16, 0), Color(0.46, 0.34, 0.20), 2.0)
					for fo: Vector2 in [Vector2(-9, -7), Vector2(-2, -8), Vector2(7, -6)]:
						c.draw_circle(p + fo, 4.2, Color(0.92, 0.48, 0.14))
					for vo: Vector2 in [Vector2(-8, 7), Vector2(1, 6), Vector2(9, 7)]:
						c.draw_circle(p + vo, 4.2, Color(0.84, 0.22, 0.18))
					continue
				if lvl == "rain":
					# glazed terracotta Eixample interior-courtyard olive tub
					c.draw_circle(p, 17.0, Color(0.68, 0.36, 0.22))
					c.draw_circle(p, 13.5, Color(0.30, 0.22, 0.16))
					Woods.bush(c, p, 14.0, 1)
					continue
				# a stone planter with a clipped bush in it: solid, go round it
				c.draw_rect(Rect2(p - Vector2(18.2, 18.2), Vector2(36.4, 36.4)), Woods.INK)
				c.draw_rect(Rect2(p - Vector2(17, 17), Vector2(34, 34)), Color(0.60, 0.56, 0.49))
				c.draw_rect(Rect2(p - Vector2(17, 17), Vector2(31, 31)), Color(0.80, 0.76, 0.68))
				c.draw_rect(Rect2(p - Vector2(13.5, 13.5), Vector2(27, 27)), Color(0.30, 0.23, 0.17))
				if lvl == "partit":
					c.draw_rect(Rect2(p.x - 16.0, p.y + 11.0, 16.0, 4.0), Color(0.12, 0.26, 0.58))
					c.draw_rect(Rect2(p.x, p.y + 11.0, 16.0, 4.0), Color(0.62, 0.12, 0.24))
				Woods.bush(c, p, 14.5, int(absf(p.x) + absf(p.y)))
			"post" when lvl == "guell":
				# rough quarry-stone and trencadís mosaic cairn post
				c.draw_circle(p, 14.0, Color(0.58, 0.44, 0.28, 0.35))
				c.draw_circle(p, 9.5, Color(0.64, 0.50, 0.34))
				c.draw_circle(p + Vector2(0, -14), 8.0, Color(0.72, 0.58, 0.40))
				c.draw_circle(p + Vector2(-2, -23), 6.0, Color(0.18, 0.42, 0.76))
				c.draw_circle(p + Vector2(2, -24), 3.2, Color(0.94, 0.92, 0.86))
			"post":
				# A sniff post: a round timber post with a chamfered top, the
				# grain showing, and the bare patch every dog in the park has
				# worn round its foot.
				c.draw_circle(p, 15.0, Color(0.44, 0.40, 0.28, 0.40))
				var pcol := Color(0.28, 0.42, 0.26) if lvl in ["trail", "besos"] else Color(0.40, 0.29, 0.19)
				c.draw_rect(Rect2(p.x - 6.2, p.y - 26.0, 12.4, 31.2), Woods.INK)
				c.draw_circle(p + Vector2(0.0, -27.0), 8.2, Woods.INK)
				c.draw_rect(Rect2(p.x - 5.0, p.y - 26.0, 10.0, 30.0), pcol)
				c.draw_rect(Rect2(p.x - 5.0, p.y - 26.0, 4.0, 30.0), pcol.lightened(0.22))
				if lvl in ["trail", "besos"]:
					# white-and-green Parc Natural / Parc Fluvial waymarker band
					c.draw_rect(Rect2(p.x - 5.0, p.y - 18.0, 10.0, 3.0), Color(0.92, 0.92, 0.88))
				elif lvl == "site":
					# high-vis yellow/orange survey band near the top
					c.draw_rect(Rect2(p.x - 5.0, p.y - 22.0, 10.0, 5.0), Color(0.96, 0.54, 0.14))
				for gi in range(3):
					c.draw_line(Vector2(p.x - 2.0 + float(gi) * 2.5, p.y - 24.0),
						Vector2(p.x - 2.0 + float(gi) * 2.5, p.y + 2.0),
						pcol.darkened(0.18), 1.0)
				# the cut top, seen from above: end grain in rings
				c.draw_circle(p + Vector2(0.0, -27.0), 7.0, Color(0.60, 0.47, 0.30))
				c.draw_arc(p + Vector2(0.0, -27.0), 4.0, 0, TAU, 10, Color(0.48, 0.36, 0.23), 1.4)
				c.draw_arc(p + Vector2(0.0, -27.0), 6.5, 0, TAU, 12, Color(0.42, 0.31, 0.20), 1.2)
			"trough" when walk_mod != null and walk_mod.has_method("draw_trough_prop"):
				walk_mod.draw_trough_prop(self, c, p)
			"trough":
				# A galvanised water trough: a thick rim, water sitting BELOW
				# it, a highlight where the light hits the surface, and a
				# slow ripple. It was three flat rectangles.
				var tw := AnimClock.msec() / 1000.0
				c.draw_rect(Rect2(p.x - 23.0, p.y - 13.0, 46.0, 26.0), Color(0.34, 0.34, 0.38))
				c.draw_rect(Rect2(p.x - 23.0, p.y - 13.0, 46.0, 5.0), Color(0.52, 0.52, 0.56))
				# the water, inset and darker at the light-side wall
				c.draw_rect(Rect2(p.x - 18.0, p.y - 8.0, 36.0, 16.0), Color(0.22, 0.38, 0.48))
				c.draw_rect(Rect2(p.x - 18.0, p.y - 8.0, 36.0, 4.0), Color(0.16, 0.28, 0.38))
				c.draw_rect(Rect2(p.x - 15.0, p.y - 4.0, 30.0, 9.0), Color(0.34, 0.54, 0.66))
				# ripples, and the sky in it
				for i in range(2):
					var ry := p.y - 2.0 + float(i) * 6.0
					var rw := 11.0 + sin(tw * 1.3 + float(i) * 2.0) * 4.0
					c.draw_line(Vector2(p.x - rw, ry), Vector2(p.x + rw, ry),
						Color(0.72, 0.86, 0.92, 0.30), 1.5)
				c.draw_circle(p + Vector2(-9.0, -3.0), 3.0, Color(0.86, 0.94, 0.98, 0.35))
			_:
				Woods.bush(c, p, 21.0, int(absf(p.x) + absf(p.y)))
				if done:
					c.draw_circle(p + Vector2(9, -12), 2.6, Color(0.85, 0.85, 0.6, 0.7))
		# the sniff affordance: a soft scent bloom while she is working on it
		if not done and prog > 0.05 and String(pp.kind) != "dig":
			for i in range(2):
				var rr := 16.0 + prog * 12.0 + float(i) * 7.0
				c.draw_arc(p, rr, 0, TAU, 16, Color(0.85, 0.9, 0.75, 0.28 * (1.0 - float(i) * 0.4)), 1.5)


func _draw_ground_detail(vt: float, vb: float) -> void:
	var crack := Color(0.24, 0.23, 0.22, 0.30)
	var grit := Color(0.32, 0.31, 0.29, 0.36)
	var stain := Color(0.30, 0.30, 0.27, 0.13)
	var litter := [Color(0.66, 0.48, 0.24, 0.75), Color(0.52, 0.52, 0.28, 0.70), Color(0.58, 0.36, 0.20, 0.75)]
	for d in ground_detail:
		var p: Vector2 = d.pos
		if p.y < vt - 30.0 or p.y > vb + 30.0:
			continue
		var dir := Vector2.from_angle(float(d.rot))
		# the concourse floor is polished terrazzo, indoors: grit and litter
		# on it, never a cracked or damp street slab
		if lvl == "vet":
			continue        # mopped twice a day
		if (lvl == "station" or lvl == "aeroport") and (int(d.kind) == 0 or int(d.kind) == 2):
			continue
		match int(d.kind):
			0:
				# a hairline crack with a kink in it
				var mid := p + dir * float(d.len) * 0.55
				var kink := mid + dir.rotated(0.5) * float(d.len) * 0.45
				_wc.draw_line(p, mid, crack, 1.4)
				_wc.draw_line(mid, kink, crack, 1.1)
			1:
				# a scatter of grit
				for g in range(3):
					_wc.draw_circle(p + dir.rotated(float(g) * 2.1) * (4.0 + g * 3.0), float(d.sz) * 0.5, grit)
			2:
				# a damp patch / old stain
				_wc.draw_circle(p, float(d.len) * 0.35, stain)
			4:
				# a drain grate set in the paving: a dark frame and its slots,
				# square to the slabs (and so to the walk), never at an angle
				dir = Vector2.from_angle(snappedf(float(d.rot), PI * 0.5))
				var dq := PackedVector2Array([p + dir * 9.0 + dir.orthogonal() * 6.0, p + dir * 9.0 - dir.orthogonal() * 6.0,
					p - dir * 9.0 - dir.orthogonal() * 6.0, p - dir * 9.0 + dir.orthogonal() * 6.0])
				_wc.draw_colored_polygon(dq, Color(0.20, 0.20, 0.22, 0.75))
				for k in range(4):
					var sx := p + dir * (-6.0 + float(k) * 4.0)
					_wc.draw_line(sx + dir.orthogonal() * 4.0, sx - dir.orthogonal() * 4.0, Color(0.08, 0.08, 0.10, 0.8), 1.4)
			5:
				# an old repair: an uneven patch of newer, darker surface, its seam
				# showing only along the edges the roller missed. Six corners, so
				# it reads as patched ground, not a box set on it
				var o := dir.orthogonal()
				var rq := PackedVector2Array([p + dir * 17.0 + o * 6.0, p + dir * 9.0 - o * 11.0,
					p - dir * 8.0 - o * 10.0, p - dir * 16.0 - o * 2.0, p - dir * 10.0 + o * 11.0, p + dir * 6.0 + o * 12.0])
				_wc.draw_colored_polygon(rq, Color(0.22, 0.22, 0.24, 0.12))
				var seam_col := Color(0.18, 0.18, 0.20, 0.22)
				_wc.draw_line(rq[4], rq[5], seam_col, 1.1)
				_wc.draw_line(rq[5], rq[0], seam_col, 1.1)
				_wc.draw_line(rq[0], rq[1], seam_col, 1.1)
			_:
				# a fallen leaf, curled up a little along its rib
				var c: Color = litter[int(float(d.len)) % litter.size()]
				var ln := 2.6 + float(d.sz) * 1.1
				var o := dir.orthogonal() * ln * 0.46
				_wc.draw_colored_polygon(PackedVector2Array([p - dir * ln, p - dir * ln * 0.2 + o, p + dir * ln, p - dir * ln * 0.1]), c)
				_wc.draw_colored_polygon(PackedVector2Array([p - dir * ln, p - dir * ln * 0.1, p + dir * ln, p - dir * ln * 0.2 - o]), c.darkened(0.22))
				_wc.draw_line(p - dir * ln * 1.5, p + dir * ln * 0.8, c.darkened(0.45), 0.7)


# A parasol from above, as the dog beach draws them: eight panels in two
# tones round a hub, a scalloped hem, the lit side, and its shade falling
# clear on the ground. Still see-through, so she can be seen under it.
# The canopy is overhead (draw_overhead_piece); the shade is the ground pass's.
func _parasol_canopy(b: ShapeBatch, pa: Vector2, col: Color, key: float) -> void:
	var R := PARASOL_R
	var turn := key * 0.37
	var light := Color(minf(col.r + 0.30, 1.0), minf(col.g + 0.30, 1.0), minf(col.b + 0.28, 1.0), col.a)
	for panel in range(8):
		var a0 := TAU * float(panel) / 8.0 + turn
		var a1 := a0 + TAU / 8.0
		var mid := Vector2.from_angle((a0 + a1) * 0.5) * R * 1.03
		b.polygon(PackedVector2Array([pa, pa + Vector2.from_angle(a0) * R * 0.97, pa + mid,
			pa + Vector2.from_angle(a1) * R * 0.97]), col if panel % 2 == 0 else light)
	for panel in range(8):
		var a := TAU * float(panel) / 8.0 + turn
		b.line(pa, pa + Vector2.from_angle(a) * R * 0.97, Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, 0.55), 1.5)
	b.circle(pa - Shade.light * 12.0, 13.0, Color(1, 1, 1, 0.12))
	b.circle(pa, 4.5, Color(0.42, 0.38, 0.34))
	b.circle(pa, 2.0, Color(0.66, 0.62, 0.56))


func _build_bypasser_blockers() -> void:
	LevelBuild.build_bypasser_blockers(self)


# What walkers and riders route round: bypasser_blockers without the trees
# and furniture LevelBuild.append_entity_blockers adds for chase threats and
# bosses. A row of yard trees across the whole path left an arriving pair no
# lane at all, and riders lost spawns the same way.
func route_blockers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bl: Dictionary in bypasser_blockers:
		if not bool(bl.get("entity", false)):
			out.append(bl)
	return out


func _build_walls() -> void:
	LevelBuild.build_walls(self)


func _build_entities() -> void:
	LevelBuild.build_entities(self)


# each walk's goal list; defined in systems/goals.gd, aliased for level_check.gd
const LEVEL_GOAL_IDS := Goals.LEVEL_GOAL_IDS


func _goal_defs() -> Dictionary:
	# goals and scoring live in systems/goals.gd
	return Goals.defs(self)


func _build_quests() -> void:
	Goals.build_quests(self)
	DogSkills.build(self)


func _quest_text(q: Dictionary) -> String:
	return Goals.quest_text(q)


func _peek_goals() -> void:
	goals_peek = 3.0


func _credit_goal(q: Dictionary) -> void:
	Goals.credit(self, q)


func _check_goals() -> void:
	Goals.check(self)


func _spawn_cones() -> void:
	LevelBuild.spawn_cones(self)


func _spawn_stream_find() -> void:
	if not bosc_high_stream:
		return
	var sy: float = LevelBuild.TRAIL_STREAM_Y
	var e := walk_edges(sy)
	var kind := "branch" if RunEvents.bucket(run_seed, lvl, "high_stream_kind") < 50 else "ball"
	stream_find = Node2D.new()
	stream_find.set_script(load("res://entities/stream_find.gd"))
	stream_find.z_index = 4
	add_child(stream_find)
	stream_find.setup(self, kind, Vector2(e.x - 260.0, sy), e.x - 10.0, sy,
		LevelBuild.TRAIL_HIGH_STREAM_HALF)


func on_stream_find_returned(kind: String, at: Vector2) -> void:
	bones += 5
	Sfx.play("star")
	combo.add("RESCUE", 3)
	float_text(at, I18n.t("w_ball_saved") if kind == "ball" else I18n.t("w_saved_5_2"),
		Color(0.78, 0.94, 0.84))
	_update_hud()


func on_stream_find_grabbed(_at: Vector2) -> void:
	if feed != null:
		feed.say(I18n.t("w_to_the_bank"), EventFeed.Tone.PLAIN)


func _push_bosc_current(delta: float) -> void:
	if not bosc_high_stream:
		return
	var stream: Array[Rect2] = LevelBuild.trail_stream(self)
	for body: CharacterBody2D in [dog, human]:
		var active := false
		for r: Rect2 in stream:
			if r.has_point(body.global_position):
				active = true
				break
		CurrentFlow.shove_body(body, active, Vector2.RIGHT, 54.0, 8.0,
			body == dog and bool(dog.planted), delta)


func on_junk_kicked(pos: Vector2, kind: String) -> void:
	# a light, kind-appropriate clatter; heavier things thud
	match kind:
		"can": Sfx.play("clatter", 1.25, -12.0)
		"bottle": Sfx.play("clink", 1.0, -12.0)
		"ball": Sfx.play("slap", 1.2, -14.0)
		"sack", "crate": Sfx.play("thud", 1.25, -12.0)
		_: Sfx.play("clatter", 1.0, -13.0)


func _build_hud() -> void:
	# every card, label and bar, in draw order: hud/hud_build.gd
	HudBuild.build(self)


func _weather_tint() -> Color:
	return SkyLook.tint(lvl, Game.sky, Game.time)


# the world's tint and the sky's grade, from the weather and the hour; again
# whenever either changes
func apply_sky() -> void:
	Shade.set_night(Game.night)
	night_cm.color = _weather_tint()
	sky_mod = SkyLook.grade_mod(lvl, Game.sky, Game.time)
	if grade_rect != null:
		var g: Dictionary = mood.grade() if mood != null else {}
		SkyLook.apply(grade_rect.material, SkyLook.compose(Mood.GRADE[Mood.M.HAPPY] if g.is_empty() else g, sky_mod))
	if weather_fx != null:
		weather_fx.set_sky(Game.weather, Game.rain_amount(), Game.wind_amount(), Game.dust_amount())
		weather_fx.night = Game.night
	SnowCover.lay(self, [edge_layer, ground_layer, verge_layer, freedomlayer])
	Roofs.tick(self, true)


func _apply_menu_step() -> void:
	MenuFlow.apply_menu_step(self)


func _open_shop() -> void:
	MenuFlow.open_shop(self)


# --- settings ----------------------------------------------------------
#
# A download needs volume and fullscreen; muting the music with M was the
# whole of it before. Reachable with the pause key from either the title
# screen or a paused walk, and saved to the same records file as everything
# else. settings_panel.gd draws it; the rows below are the only source of
# truth for what is in there and in what order.

const SETTING_NAMES := {
	"master": "MASTER VOLUME", "sfx": "SOUND EFFECTS",
	"music": "MUSIC", "fullscreen": "FULLSCREEN", "goals": "GOAL LIST", "language": "LANGUAGE",
	"controls": "CONTROLS", "screen_shake": "SCREEN SHAKE",
	"flashes": "FLASHES", "text_size": "TEXT SIZE", "prompts": "BUTTON PROMPTS",
	"free_play": "FREE PLAY (DEMO)",
}


func settings_keys() -> Array:
	return MenuFlow.settings_keys(self)


func settings_rows() -> Array:
	return MenuFlow.settings_rows(self)


func pad_hints() -> bool:
	return MenuFlow.pad_hints(self)


func _check_settings_roundtrip() -> Array:
	return MenuFlow.check_settings_roundtrip(self)


func _open_settings_from_menu() -> void:
	MenuFlow.open_settings_from_menu(self)


func _open_settings() -> void:
	MenuFlow.open_settings(self)


func _close_settings() -> void:
	MenuFlow.close_settings(self)


func _settings_adjust(dir: int) -> void:
	MenuFlow.settings_adjust(self, dir)


func _tick_settings() -> void:
	MenuFlow.tick_settings(self)


func _open_controls() -> void:
	MenuFlow.open_controls(self)


func _close_controls() -> void:
	MenuFlow.close_controls(self)


func _tick_controls() -> void:
	MenuFlow.tick_controls(self)


func _apply_ui_scale() -> void:
	UiScale.apply(self)


# the moment the "drink" goal is met, wherever she was drinking: said once
func _praise_drink(at: Vector2) -> void:
	if drink_praised or drunk_amount < DRINK_ENOUGH:
		return
	drink_praised = true
	bones += 2
	combo.add("DRINK", 2)
	float_text(at, I18n.t("w_a_good_long_drink_2"), Color(0.8, 0.92, 1.0))
	_update_hud()


# After fetch, the banner says what else there is to do here, a few seconds
# each, instead of only pointing home: the off-leash space is a break with
# things in it, and nothing else ever told her about digging or the water.
func _freedom_hint() -> String:
	var hints: Array[String] = []
	var digs_left := false
	var sniffs_left := false
	for pp in park_props:
		if pp.done:
			continue
		match String(pp.kind):
			"dig": digs_left = true
			"shrub", "post", "rock", "driftwood", "tyre", "planter", "log": sniffs_left = true
	if digs_left:
		hints.append(I18n.t("hint_dig"))
	if drunk_amount < DRINK_ENOUGH:
		hints.append(I18n.t("hint_drink"))
	if sniffs_left:
		hints.append(I18n.t("hint_sniff"))
	hints.append_array(FreedomGames.hints(self))
	hints.append(I18n.t("hint_gate"))
	return hints[int(elapsed / 4.0) % hints.size()]


func _progress_rows() -> Array:
	return MenuFlow.progress_rows(self)


func _update_hud() -> void:
	hud_status = ""
	if phase == "freedom":
		var dp := dog.global_position
		if not romp_done and elapsed - freedom_at > 2.0 and dp.y > GATE_Y - 70.0 				and dp.x > gate_l and dp.x < gate_r and dog.velocity.y > 40.0:
			# heading back out with the round still on: say so before it is lost
			hud_status = I18n.t("hud_leaving")
		elif FreedomGames.banner(self) != "":
			hud_status = FreedomGames.banner(self)
		elif romp_done:
			hud_status = _freedom_hint()
		else:
			hud_status = I18n.t("hud_fetch") % [romp_catches, romp_target, int(ceil(romp_timer))]
	elif phase == "home":
		if chase_active and chase_sweeper != null:
			hud_status = HomeChase.banner(self)
		elif tofu_quest_active and not tofu_home:
			hud_status = I18n.t("hud_cat_home")
		else:
			hud_status = I18n.t("hud_head_home")
	elif under_pressure():
		# a boss is up: the banner is his (urgent_status, below) or nothing, never
		# a chore in the gaps between his lines (the boss bot, 2026-12-15)
		hud_status = ""
	elif poop_state == 1:
		if not walk_has_good_spots():
			hud_status = Prompts.fill(I18n.t("hud_nature_hold"))
		elif poop_spot_good(dog.global_position):
			hud_status = Prompts.fill(I18n.t("hud_good_spot"))
		else:
			hud_status = I18n.t("hud_nature_find")
	elif poop_state >= 3:
		hud_status = I18n.t("hud_uh_oh")
	elif carry_state == 0 and carry_pickup.x < INF and dog.global_position.distance_to(carry_pickup) < 45.0:
		hud_status = Prompts.fill(I18n.t("hud_pick_up") % I18n.of_english(carry_item).to_upper())
	elif GrabFinds.status(self) != "":
		hud_status = GrabFinds.status(self)
	elif call_active:
		# NOT "they are on the phone": he is on the phone for the whole walk, so
		# saying so is never news. What is news is that he has stopped MOVING,
		# which is the part you can actually spend.
		hud_status = I18n.t("hud_loose_leash") % int(ceil(human.call_left()))
	elif walk_mod != null and walk_mod.has_method("idle_status") and walk_mod.idle_status(self) != "":
		hud_status = walk_mod.idle_status(self)
	elif pee >= 0.999:
		hud_status = I18n.t("hud_bursting")
	elif pee <= 0.02:
		hud_status = I18n.t("hud_thirsty")
	if phase == "out" and walk_mod != null and walk_mod.has_method("urgent_status"):
		var urgent: String = walk_mod.urgent_status(self)
		if urgent != "":
			hud_status = urgent
	if walk_mod != null and walk_mod.has_method("hush_banner") and walk_mod.hush_banner(self):
		hud_status = ""
	# The one-line answer to "what is going on" lives in the feed banner,
	# centre screen near the dog, instead of as small text tucked under the
	# vitals card where it was never read. This call used to sit after a
	# return in _progress_text, so the banner was never set and none of the
	# lines above reached the screen (#29).
	# Only during a walk: on the title the status would sit over the chalked
	# name (the scrapyard's "GO SLOW" is set before you have set off).
	if match_day != null and phase == "out" and poop_state == 0 and not call_active:
		if match_day.phase == MatchDay.Ph.RUSH:
			hud_status = I18n.t("hud_kickoff")
	if march != null and march.banner != "":
		hud_status = I18n.of_english(march.banner)
	if match_day != null and match_day.phase == MatchDay.Ph.FULLTIME and not match_day.outflow_due():
		hud_status = I18n.t("hud_fulltime")
	if feed != null:
		# a first-time tip takes the banner while it is up
		if tip_t > 0.0 and tip_text != "" and not Tips.hushed(self):
			hud_status = tip_text
		# the tutorial teaches one thing at a time: the lesson card is the only instruction
		feed.set_banner(hud_status if started and not tutorial_mode else "", hud_status in _chore_lines())
	goals_card.visible = started and not tutorial_mode


# The banners that only ask for something, with no clock and no danger in them.
func _chore_lines() -> Array[String]:
	return [I18n.t("hud_head_home"), I18n.t("hud_cat_home"), I18n.t("hud_nature_find"),
		Prompts.fill(I18n.t("hud_nature_hold")), I18n.t("hud_bursting"), I18n.t("hud_thirsty")]


func goal_card_data() -> Dictionary:
	return Goals.card_data(self)


func _update_combo_hud() -> void:
	var live: bool = combo.active() and combo.mult() >= 2
	combo_l.visible = live
	combo_bar.visible = live
	combo_bar_bg.visible = live
	if not live:
		return
	combo_l.text = "%s    %d   x%d" % [combo.label_text(), combo.points, combo.mult()]
	# the bar drains as the window closes, and warms to red near the end
	var f: float = combo.fraction()
	combo_bar.size.x = 400.0 * f
	combo_bar.color = Color(1.0, 0.78, 0.32) if f > 0.35 else Color(1.0, 0.45, 0.3)


func on_combo_banked(score: int, mult: int, bonus: int) -> void:
	Sfx.play("combo", 1.0 + 0.05 * mult)
	if bonus > 0:
		bones += bonus
	var col := Color(1.0, 0.85, 0.4) if mult < 5 else Color(1.0, 0.7, 0.85)
	var msg := I18n.t("w_combo_banked") % [mult, score]
	if bonus > 0:
		msg += "   " + I18n.t("w_combo_bonus") % bonus
	float_text(dog.global_position + Vector2(0, -26), msg, col)
	if mult >= 5:
		_slowmo()
	Ach.on_combo_banked(self, mult)


func _update_challenge_hud() -> void:
	# the card itself is drawn by the feed (hud/event_feed.gd) from challenge
	var up: bool = challenge.showing()
	challenge_l.visible = up
	if not up:
		return
	challenge_l.text = "DARE %s %d/%d" % [challenge.phase, challenge.count, challenge.target]
	match String(challenge.phase):
		"live":
			challenge_l.modulate = Color(1, 0.95, 0.6) if challenge.fraction() > 0.3 else Color(1, 0.55, 0.4)
		"end":
			challenge_l.modulate = Color(0.58, 0.90, 0.62) if challenge.succeeded else Color(1.0, 0.56, 0.48)
		_:
			challenge_l.modulate = Color(1, 0.95, 0.6)


# Every scored thing passes through here on its way into the combo
# (systems/combo.gd), which takes back the points it returns.
func on_scored(label: String, pts: int, trick: bool) -> int:
	# anything she gets up to during the call counts toward the payout
	if call_active:
		call_haul += 1
	if not trick:
		return pts
	if challenge.active:
		dare_last = label
		dare_last_t = DARE_SAID_S
	challenge.add_trick()
	if challenge.active:
		Sfx.play("star", minf(0.95 + 0.08 * float(challenge.count), 1.45), -6.0)
	if fresh_coat_t > 0.0:
		pts += 1
	if golden_t > 0.0:
		pts *= 2
	else:
		_refill_zoomies(pts)
	return pts


# A trick refills the zoomies by how much it was worth; filling them that
# way turns them golden.
func _refill_zoomies(pts: int) -> void:
	var was: float = dog.energy
	dog.energy = minf(1.0, was + clampf(float(pts) * ZOOM_REFILL_PER_PT, ZOOM_REFILL.x, ZOOM_REFILL.y))
	if was < 1.0 and dog.energy >= 1.0:
		golden_t = GOLDEN_S
		Sfx.play("star", 1.4)
		feed.say(I18n.t("w_golden_zoomies"), EventFeed.Tone.LOUD)
		_update_hud()


const DARE_POLE_FAR := 1200.0     # as far as the card sends her for a pole


# The live dare card's second line: what just counted, or what to try next,
# from what is near her (the same spots entities/dare_marks.gd rings).
func dare_hint() -> String:
	if dare_last_t > 0.0 and dare_last != "":
		var said := I18n.of_english(dare_last)
		return I18n.t("dare_counts") % (dare_last.capitalize() if said == dare_last else said.left(1) + said.substr(1).to_lower())
	if human.is_whirling() or whirl_arm > 0.0:
		return I18n.t("dare_hint_whirl")
	var at: Vector2 = dog.global_position
	var rail := INF
	for r: Dictionary in rails:
		rail = minf(rail, float(Rails.nearest(r, at)["d"]))
	var pole := INF
	var kinds: PackedInt32Array = leash.kinds()
	for i in range(mini(leash.poles.size(), kinds.size())):
		if kinds[i] == leash.K_POLE and leash.poles[i].distance_to(at) < minf(pole, DareMarks.REACH) \
				and DareMarks.swingable(self, leash.poles[i]):
			pole = leash.poles[i].distance_to(at)
	if rail < 160.0 and rail < pole:
		return Prompts.fill(I18n.t("dare_hint_grind"))
	if pole < INF:
		return Prompts.fill(I18n.t("dare_hint_pole"))
	# nowhere to send her for one (El Mercat's columns are part of the stalls)
	for i in range(mini(leash.poles.size(), kinds.size())):
		if kinds[i] == leash.K_POLE and leash.poles[i].distance_to(at) < DARE_POLE_FAR \
				and DareMarks.swingable(self, leash.poles[i]):
			return Prompts.fill(I18n.t("dare_hint_find"))
	return Prompts.fill(I18n.t("dare_hint_any"))


# What a dare pays.
static func dare_reward(target: int) -> int:
	return DARE_BASE + target * DARE_PER_TRICK


# The giver has said the dare; the clock starts after the offer has been read
# (systems/challenge.gd). A follow-up is the giver's next dare once the last
# is over (entities/challenger.gd); `again` is the same dare after a loss.
func start_challenge(giver: Node2D, target: int, seconds: float, follow_up := false, again := false) -> void:
	if challenge.showing():
		return
	# no dare card over a boss fight
	if (boss_gat != null and boss_gat.in_fight()) or (mamut != null and mamut.in_fight()) or (drac != null and drac.in_fight()) or (lleons != null and lleons.in_fight()) or (lleona != null and lleona.in_fight()):
		return
	# one first offer from each giver (the van's was the kite kid's only one)
	if challenge_offered and not follow_up and challenge_giver == giver:
		return
	if not tutorial_mode and not dares_open():
		return
	challenge_offered = true
	challenge_giver = giver
	challenge.offer(target, seconds, dare_reward(target), again)
	Sfx.play("ui")


# the count-in while she gets ready: three, two, one, each a little higher
func on_dare_count(n: int) -> void:
	dare_counts += 1
	Sfx.play("count", 1.0 + 0.12 * float(3 - n), -4.0)


# count-in ticks heard this walk, for tests
var dare_counts := 0


func on_challenge_live() -> void:
	# the dare tops her zoomies up, and they stay free until it is over
	dog.energy = 1.0
	dare_last = ""
	dare_last_t = 0.0
	Sfx.play("go", 1.0, -3.0)
	shake_t = maxf(shake_t, 0.2)
	feed.say(I18n.t("w_go_tricks") % challenge.target, EventFeed.Tone.LOUD)


func on_challenge_done(win: bool, target: int, count: int) -> void:
	Sfx.play("dare_won" if win else "dare_lost", 1.0, -3.0)
	if is_instance_valid(challenge_giver):
		challenge_giver.resolve(win)
	Ach.on_challenge_done(self, win)
	if win:
		var reward: int = challenge.reward if challenge.reward > 0 else dare_reward(target)
		bones += reward
		feed.say(I18n.t("dare_won_title") % reward, EventFeed.Tone.GOOD)
		_slowmo()
	else:
		feed.say(I18n.t("w_dare_lost_of") % [count, target], EventFeed.Tone.BAD)


# a first-time tip, from a script that has no Tips (human.gd)
func tip(id: String) -> void:
	Tips.show(self, id)


func _physics_process(delta: float) -> void:
	# first, ahead of the scenes that stop the walk below (a catch, the way in
	# at home, the cable car): riders and litter go on by themselves through
	# those, and read these lists
	riders_cache = get_tree().get_nodes_in_group("bikes")
	pairs_cache = get_tree().get_nodes_in_group("pairs")
	critters_cache = get_tree().get_nodes_in_group("squirrels")
	birds_cache = get_tree().get_nodes_in_group("pigeons")
	if arrival_at.x >= INF:
		arrival_at = Arrival.fit(self)
	if chase_catch_t > 0.0:
		HomeChase.tick_catch(self, delta)
		return
	if arriving:
		Arrival.tick(self, delta)
		return
	if frozen:
		return
	if not detour_active:
		elapsed += delta
	if depart_open > 0.0:
		Arrival.tick_depart(self, delta)
	# the telefèric ride is a short cinematic: the walk holds still round it
	if cable_riding:
		CableCar.tick_ride(self, delta)
		return
	_prof("")
	# weather nudges: rain makes the pavement slick, wind shoves everyone
	# gently downwind (the owner, dead weight, catches more of it)
	dog.slick = Game.weather == "rain" and not sheltered(dog.global_position)
	dog.flooded = false
	if chase_sweeper != null and String(chase_phase) == "chase" and chase_sweeper.has_method("in_shallow"):
		if chase_sweeper.in_shallow(dog.global_position):
			# wet ground, and one sideways scale inside her tick
			dog.slick = true
			dog.flooded = true
			_tick_shallows(delta)
	if lvl == "rain":
		_tick_wet(delta)
	var dog_in := Roofs.indoors(self, dog.global_position)
	var human_in := Roofs.indoors(self, human.global_position)
	dog.ice = Game.weather == "snow" and not dog_in
	human.ice = Game.weather == "snow" and not human_in
	if Game.weather == "wind":
		if not dog_in:
			dog.velocity += Vector2(46.0, 0) * delta
		if not human_in:
			human.velocity += Vector2(70.0, 0) * delta
	# a windy sky comes in telegraphed gusts that shove the pair downwind
	Gusts.tick(self, delta)
	Roofs.tick(self)
	if weather_fx != null:
		weather_fx.push = Gusts.push(self)
		weather_fx.wind_sign = 1.0 if wind_dir.x >= 0.0 else -1.0
		weather_fx.sea = wind_off_sea
	if walk_mod != null and walk_mod.has_method("tick"):
		walk_mod.tick(self, delta)
	# the moving walkway (L'Estacio) and the escalators (Montjuic) move whoever
	# stands on them outright: a push on velocity is eased away by a dog or
	# human standing still
	if conveyor_zone.size.y > 0.0:
		var carry := conveyor_dir * CONV_SPEED
		if conveyor_zone.has_point(dog.global_position):
			dog.move_and_collide(carry * delta)
			# a ride counts from getting on near one end to off at the other
			if walkway_from == INF:
				walkway_from = dog.global_position.y
			elif walkway_from > conveyor_zone.end.y - 120.0 and dog.global_position.y < conveyor_zone.position.y + 40.0:
				walkway_rides += 1
				walkway_from = -INF
				combo.add("WALKWAY", 4)
				float_text(dog.global_position + Vector2(0, -26), I18n.t("w_all_the_way"), Color(0.8, 0.95, 1.0))
		else:
			walkway_from = INF
		if conveyor_zone.has_point(human.global_position):
			human.move_and_collide(carry * delta)
	if auto_walk:
		_auto_drive(delta)
		_watch_stall(delta)
	_tick_match_crowd(delta)
	_tick_corners(delta)
	_tick_petanca(delta)
	_tick_sprinkler(delta)
	_tick_mercat_cart(delta)
	_tick_volleyball(delta)
	_tick_awning_dump(delta)
	_tick_jackhammer(delta)
	_tick_fisherman(delta)
	_tick_luggage_trolley(delta)
	_tick_waiter(delta)
	_tick_cone_dog(delta)
	_tick_unicyclist(delta)
	_tick_trail_runner(delta)
	_tick_lost_tourist(delta)
	_tick_surfer(delta)
	_tick_wild_boar(delta)
	_tick_gegant(delta)
	_tick_castanyera(delta)
	_tick_gardener(delta)
	_tick_forklift(delta)
	_tick_scooter(delta)
	_tick_boletaire(delta)
	_tick_florista(delta)
	_tick_ornitoleg(delta)
	_tick_escombriaire(delta)
	_tick_botanic(delta)
	_tick_banderer(delta)
	if march != null:
		march.tick(self, delta)
	dog.free_turbo = challenge.active
	Hop.tick(self, delta)
	dog.tick(delta)
	Hop.after_move(self)
	human.tick(delta)
	human.hold_leash(leash, delta)
	_part_bodies()
	_push_bosc_current(delta)
	if stream_find != null:
		stream_find.tick(delta)
	# the flood's shove lands before the leash, so the rope holds it this frame
	if phase == "home" and chase_active and String(chase_phase) == "chase" \
			and chase_sweeper != null and chase_sweeper.has_method("push_bodies"):
		chase_sweeper.push_bodies(self, delta)
	_prof("dog, owner, drive")
	# the human owns the retractable leash: length changes on their whim
	# ("click!" event), never the dog's
	_tick_reel_length(delta)
	# Dynamic NPC-rope obstacles must be current before the player leash
	# solve; a post-solve feed left the hero rope one frame stale.
	_refresh_pair_obstacles()
	_prof("pair obstacles")
	_apply_leash(delta)
	_shove_match_crowd(delta)
	# a boss shoves her and your human out of his body after the rope has had
	# its say: shoved before it, a taut leash pulled her straight back into him
	if walk_mod != null and walk_mod.has_method("keep_out"):
		walk_mod.keep_out(self)
	_prof("leash solve")
	if phase != "freedom":
		_lanes(delta)
		_vlane(delta)
		_prof("lanes")
	_squirrels(delta)
	if rambla():
		_tick_rambla(delta)
	# the crowd fills in round the camera: not inside an art room off La
	# Rambla, where it would walk (and pick pockets) on the gallery floor
	if crowded() and not detour_active:
		_tick_crowd(delta)
	if lvl == "spook" and not tutorial_mode:
		_tick_castanyada_queue()
	_prof("critters")
	_temptation(delta)
	_prof("temptation")
	_offpath(delta)
	_prof("offpath")
	_greetings()
	_prof("greetings")
	_pairs(delta)
	_prof("pairs")
	_hazards(delta)
	_prof("hazards")
	_pickups(delta)
	_prof("pickups")
	_bodily(delta)
	_prof("bodily")
	for i in range(bag_flights.size() - 1, -1, -1):
		var f: Dictionary = bag_flights[i]
		f.t += delta / 0.45
		if f.t >= 1.0:
			var to: Vector2 = f.to
			bag_flights.remove_at(i)
			on_business_bagged(to)
	_prof("bag flights")
	if not cameras.is_empty() or not lasers.is_empty():
		_stealth(delta)
		_prof("stealth")
	if phase == "freedom":
		_romp(delta)
		_neighbour_fetch()
		freedom_games_tick(delta)
	elif phase == "home" and chase_active:
		_chase(delta)
		if chase_catch_t > 0.0:
			return
	_prof("romp, chase")
	_check_goals()
	_prof("goals")
	_progress(delta)
	_prof("progress")
	combo.tick(delta)
	challenge.tick(delta)
	dare_last_t = maxf(0.0, dare_last_t - delta)
	dare_nag_t = maxf(0.0, dare_nag_t - delta)
	Tips.tick(self, delta)
	if furgoneta.x < INF:
		Walks.part("res://systems/furgoneta.gd").tick(self, delta)
	_prof("combo, challenge")
	owner_news_cd = maxf(0.0, owner_news_cd - delta)
	# the banner shows live countdowns (slack left, fetch timer, chase), and
	# _update_hud is otherwise event-driven, so those would sit frozen. A boss
	# fight too, and the frame after it: a chore line from just before he woke
	# sat over his warnings (the boss bot, 2026-12-15)
	var boss_now := boss_up()
	if call_active or chase_active or phase == "freedom" or boss_now or _hud_boss:
		_update_hud()
		_prof("hud")
	_hud_boss = boss_now
	_tick_mood(delta)
	_prof("mood")
	_tick_teeter(delta)
	_prof("teeter")
	if tutorial_mode:
		_tick_tutorial(delta)
		_update_tut_card()
	if phase != "freedom":
		_tick_grind(delta)
		_tick_call(delta)
		_tick_vault(delta)
		LeashCaught.tick(self, delta)
		ChairTopple.tick(self, delta)
		LeashCaught.tick_let_go(self, delta)
		_prof("grind, call, vault")
	_update_combo_hud()
	_update_challenge_hud()
	goals_peek = maxf(0.0, goals_peek - delta)
	vault_recent = maxf(0.0, vault_recent - delta)
	shake_t = maxf(0.0, shake_t - delta * 2.5)
	prize_glow += delta * 4.0
	_scent_cache_t = maxf(0.0, _scent_cache_t - delta)
	if freedomlayer != null:
		freedomlayer.tick(cam.position)
		_prof("rest")


# the same for the world pass, by section: on with the perf probe's
# --perf-scripts, so each section's share of a world redraw is known
var _dprof_on := false
var _dprof_t := 0
var dprof_us := {}


func _dprof(tag: String) -> void:
	if not _dprof_on:
		return
	var now := Time.get_ticks_usec()
	if tag != "":
		dprof_us[tag] = int(dprof_us.get(tag, 0)) + (now - _dprof_t)
	_dprof_t = now


func _prof(tag: String) -> void:
	if not _prof_on:
		return
	var now := Time.get_ticks_usec()
	if tag != "":
		prof_us[tag] = int(prof_us.get(tag, 0)) + (now - _prof_t)
	_prof_t = now


# The menu screens by name, for screenshots: each is left as pressing
# through the title would leave it.
func _shot_menu(which: String) -> void:
	match which:
		"main":
			# the main menu is the title screen, as a launch leaves it
			menu_step = 0
			Game.menu_step = 0
			_apply_menu_step()
		"walk", "details", "shop", "progress":
			menu_step = 2 if which == "details" else 1
			Game.menu_step = menu_step
			_apply_menu_step()
			# --shot-row=N picks GET READY's row (1 is YOUR HUMAN)
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot-row="):
					details_idx = clampi(int(a.substr(11)), 0, MenuFlow.DETAIL_ROWS.size() - 1)
			if which == "shop":
				MenuFlow.open_shop(self)
				# --shot-tab=collar|bandana|coat|stats opens that wardrobe tab
				for a in OS.get_cmdline_user_args():
					if a.begins_with("--shot-tab="):
						var to := MenuFlow.SHOP_TABS.find(a.substr(11))
						var from := MenuFlow.SHOP_TABS.find(MenuFlow.shop_tab_of(self))
						if to >= 0 and from >= 0:
							MenuFlow.shop_tab(self, to - from)
			elif which == "progress":
				MenuFlow.open_progress(self)
				for a in OS.get_cmdline_user_args():
					if a == "--shot-achievements":
						progress_chapter = Game.chapters().size()
					elif a.begins_with("--shot-page="):
						progress_chapter = clampi(int(a.substr(12)), 0, MenuFlow.progress_page_count() - 1)
		"credits":
			menu_step = 0
			Game.menu_step = 0
			_apply_menu_step()
			MenuFlow.open_credits(self)
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot-scroll="):
					credits_scroll = maxf(0.0, float(a.substr(14)))
		"city_map":
			menu_step = 1
			MenuFlow.open_city_map(self)
		"postcards":
			menu_step = 1
			MenuFlow.open_postcards(self)
		"pause":
			_skip_title()
			MenuFlow.open_pause(self)
		"walkcard":
			_skip_title()
			MenuFlow.open_pause(self)
			MenuFlow.open_walk_card(self)
		"confirm":
			_skip_title()
			MenuFlow.open_pause(self)
			MenuFlow.open_confirm(self, "exit")
		"first":
			# PLAY's first-walk question, as a new player sees it
			MenuFlow.open_first(self)
		"basics":
			# the tutorial's halfway card (use with --level=tutorial)
			_skip_title()
			MenuFlow.open_basics(self)
		"notice":
			_skip_title()
			_death(I18n.t("death_edge"), "edge")
		"settings":
			_open_settings_from_menu()
		"controls":
			_open_settings_from_menu()
			_open_controls()


# Straight into the walk, as if SPACE had been pressed on the title. For the
# capture and soak modes, which exist to get past the menu.
func _skip_title() -> void:
	started = true
	frozen = false
	_apply_menu_step()


func _tick_soak() -> void:
	_soak_frames += 1
	if _soak_frames == 2:
		_skip_title()
		_soak_t0 = elapsed
		_soak_last_mood = mood.active
		return
	if _soak_t0 < 0.0:
		return
	var ran := elapsed - _soak_t0
	# frozen after the start means the walk ended on its own: a game-over or
	# the finish. Report what happened up to there rather than hang.
	var ended := ""
	if frozen:
		ended = "finish" if finished else ("phone" if phone_hp <= 0 else "gameover")
		if ended == "gameover" and msg_label != null:
			print("SOAK gameover: %s" % msg_label.text.get_slice("\n", 0))
	if ran < _soak_secs and ended == "":
		return
	var knocks := 0
	for k in _soak_knocks:
		knocks += int(_soak_knocks[k])
	var moods := 0
	for m in _soak_moods:
		moods += int(_soak_moods[m])
	var vs := get_viewport_rect().size
	print("SOAK level=%s size=%dx%d secs=%.1f knocks=%d moods=%d cracks=%d ended=%s by_cause=%s by_mood=%s" % [
		lvl, int(vs.x), int(vs.y), ran, knocks, moods, _soak_cracks, ended if ended != "" else "no",
		JSON.stringify(_soak_knocks), JSON.stringify(_soak_moods)])
	_soak_secs = 0.0
	get_tree().quit()


func _process(_delta: float) -> void:
	Sfx.music_tick(_music_cue(), _music_next(), started and paused, started and not frozen)
	Sfx.music_tempo(_dare_tempo())
	if version_l != null:
		version_l.visible = not (MenuFlow.screen(self) in ["walking", "results"])
	if started and gloss_a > 0.0:
		# a lesson's card comes straight up over it on the First Walk
		gloss_a = 0.0 if tutorial_mode else maxf(0.0, gloss_a - _delta / GLOSS_FADE)
	if _soak_secs > 0.0:
		_tick_soak()
	if not _shot_done and "--shot" in OS.get_cmdline_user_args():
		# --shot-at=N photographs frame N instead of 320, so a prop halfway up
		# the walk can be inspected by letting --autowalk drive there first
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shot-at="):
				_shot_at = int(a.substr(10))
		_shot_frames += 1
		if _shot_frames == 2:
			# --shot --shot-settings photographs the settings screen instead
			# of the world, so its layout can be eyeballed without playing
			if "--shot-results" in OS.get_cmdline_user_args():
				# the results card with this walk's real goals, in a spread of
				# states, so its layout can be checked without playing a walk
				# to the end (which takes two minutes)
				started = true
				frozen = true
				dim.visible = true
				var rr := _results_rows()
				for i in range(rr.size()):
					rr[i]["state"] = [UiIcons.Check.DONE_NOW, UiIcons.Check.DONE_BEFORE,
						UiIcons.Check.PARTIAL, UiIcons.Check.OPEN][i % 4]
				# the English sweep's baseline reads "best combo" in lower case here
				var combo_line := "best combo x6    style 412" if I18n.language == "en" \
					else I18n.t("results_best_combo") % [6, 412, ""]
				results = {
					"title": I18n.t("results_good_dog"), "stars": 2, "rating": I18n.t("results_rating_none"),
					"rows": rr, "bones": 148, "phone": 2, "time": 137, "goal_bones": 30,
					"lines": [
						I18n.t("results_star_one") % 1 + "   " + I18n.t("results_bones_record"),
						I18n.t("results_tally") % [7, 12, 9, 1240],
						combo_line,
						I18n.t("results_overmark_other") % 3,
					],
					"prompt": "press  {restart}  for another walk",
				}
				results_card.visible = true
				goals_card.visible = false
				panel.visible = false
				return
			if "--shot-settings" in OS.get_cmdline_user_args():
				_open_settings_from_menu()
				return
			if "--shot-controls" in OS.get_cmdline_user_args():
				_open_settings_from_menu()
				_open_controls()
				return
			# --shot-title leaves the main menu up instead of skipping it, so
			# it and the name chalked on the pavement can be reviewed.
			# Everything else about --shot exists to get PAST this.
			if "--shot-title" in OS.get_cmdline_user_args():
				return
			# --shot-menu=main|walk|details|shop|progress|pause|walkcard|confirm|first|basics|notice opens that screen
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot-menu="):
					_shot_menu(a.substr(12))
					return
			_skip_title()
			# --surface-map dots what surface_at() says over the shot;
			# --surface-map=dump prints it instead and leaves the shot clean
			# (tools/surface_map.sh, tools/surface_check.py)
			for a in OS.get_cmdline_user_args():
				if a == "--surface-map" or a == "--surface-map=dump":
					var ov: Node2D = load("res://tools/surface_overlay.gd").new()
					ov.m = self
					ov.dump = a.ends_with("=dump")
					ov.z_index = 4000
					add_child(ov)
			# --shot-y=N starts the pair at that point down the walk, so one
			# stretch of a level can be photographed without walking there
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot-y="):
					var sy := float(a.substr(9))
					var se := walk_edges(sy)
					var scx := (se.x + se.y) * 0.5
					# --shot-x=N puts the pair at that x instead of mid-walk, to
					# frame something at the side of the path
					for a2 in OS.get_cmdline_user_args():
						if a2.begins_with("--shot-x="):
							scx = float(a2.substr(9))
					dog.global_position = Vector2(scx + 30.0, sy - 60.0)
					human.global_position = Vector2(scx - 20.0, sy + 40.0)
					leash.resnap()
					cam.position = dog.global_position
					# everything world-space is drawn for where the camera WAS:
					# redraw it here, or the shot shows the start line's ground
					# under this stretch's props
					for still: Node2D in [edge_layer, ground_layer, verge_layer]:
						if still != null:
							still.finish()
					queue_redraw()
			# --shot-zoom=Z magnifies the shot Z times, to judge how a prop or a
			# person is drawn: the play zoom is too far out to tell; and
			# --shot-cam=X,Y points the camera there instead of at the pair;
			# --shot-goals opens the goal list for the run (unsaved)
			if "--shot-goals" in OS.get_cmdline_user_args():
				Game.goals_expanded = true
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot-zoom="):
					cam.zoom *= float(a.substr(12))
					shot_zoom_set = true
				elif a.begins_with("--shot-cam="):
					var xy := a.substr(11).split(",")
					shot_cam = Vector2(float(xy[0]), float(xy[1]))
					queue_redraw()
			# --shot-home turns the pair for home there, so a chase can be
			# photographed without walking the whole way out first
			if "--shot-home" in OS.get_cmdline_user_args():
				dog.global_position.y = human.global_position.y + 100.0
				leash.resnap()
				_enter_home()
		# --shot-say has your human and someone beside them talk at once, to
		# judge the speech bubbles and how two of them stack, with a shout in
		# the feed and a score over the dog: half a second before the shot, as
		# the walk's start clears what was said before it
		if _shot_frames == maxi(3, _shot_at - 30) and "--shot-say" in OS.get_cmdline_user_args():
			human._show_bubble(I18n.t("w_ugh_hold_on"))
			float_text(human.global_position + Vector2(40.0, -20.0), I18n.t("w_excuse_me_go_ahead"), Color.WHITE, POP_SAY)
			feed.say(I18n.t("w_pickpocket_watch_his_hands"), EventFeed.Tone.BAD)
			float_text(dog.global_position, I18n.t("w_marked_3"), Color(1, 0.9, 0.5))
		if _shot_frames > _shot_at:
			_shot_done = true
			# --shot-out=PATH writes somewhere other than user://shot.png, so a
			# sweep can keep every shot; --shot-quit exits once the PNG is on
			# disk instead of leaning on --quit-after
			var out := "user://shot.png"
			for a in OS.get_cmdline_user_args():
				if a.begins_with("--shot-out="):
					out = a.substr(11)
			var img := get_viewport().get_texture().get_image()
			var err := img.save_png(out)
			if err != OK:
				push_error("SHOT failed to write %s (error %d)" % [out, err])
			else:
				print("SHOT saved to %s" % out)
			if "--shot-quit" in OS.get_cmdline_user_args():
				get_tree().quit(0 if err == OK else 1)
	# while the intro plays the title screen waits: the key that skips the
	# intro must not also start a walk, restart, or toggle the music; a chase
	# film likewise keeps its skip from pausing the walk
	if intro_playing or film_playing:
		return
	if in_controls:
		_tick_controls()
		return
	if in_settings:
		_tick_settings()
		return
	if Input.is_action_just_pressed("goals") and started and not frozen:
		Game.goals_expanded = not Game.goals_expanded
		Game.save_records()
		Sfx.play("ui")
		goals_peek = 0.0
	if Input.is_action_just_pressed("mute_music"):
		Sfx.toggle_music()
	if started and arriving:
		# confirm or back, once the opening beat has played
		if Arrival.can_skip(self) and (Input.is_action_just_pressed("plant") \
				or Input.is_action_just_pressed("bark") or Input.is_action_just_pressed("pause")):
			Arrival.skip(self)
	elif started and paused:
		MenuFlow.tick_pause(self)
		return
	elif started and frozen and chase_catch_t > 0.0:
		pass  # the catch beat takes no input; the card that follows does
	elif started and frozen and not arriving:
		# a result or a game-over: the walk has stopped
		if MenuFlow.tick_end(self):
			return
	elif Input.is_action_just_pressed("restart") and Engine.get_process_frames() > _restart_consume_frame:
		# R mid-walk asks before wiping the run; on the title it just reloads
		if started:
			MenuFlow.open_pause(self)
			MenuFlow.open_confirm(self, "restart")
		else:
			get_tree().reload_current_scene()
		return
	if started and not frozen and Input.is_action_just_pressed("pause"):
		MenuFlow.open_pause(self)
		return
	if not started and MenuFlow.tick_title(self):
		return
	var target_y := (dog.global_position.y + human.global_position.y) / 2.0 \
		+ HomeChase.CAMERA_PAIR_OFFSET_Y
	if phase == "freedom":
		target_y = dog.global_position.y  # owner is parked; follow the dog
	elif phase == "home" and chase_sweeper != null:
		target_y -= chase_lean
	# a walk's set piece can lean the camera toward itself (El Gat's wake)
	# and a fight leans it to keep the boss in the picture (cam_tricks.gd)
	if walk_mod != null and walk_mod.has_method("cam_lean") and phase != "freedom":
		walk_lean = walk_mod.cam_lean(self)
		target_y += fight_lean
	var cx_want := _cam_x()
	# SPIKE: on a turned camera a step off the path is a step across the
	# screen, so the camera follows the pair across as well as along
	if LevelBuild.CAM_ROT.has(lvl) and phase != "freedom":
		cx_want = (dog.global_position.x + human.global_position.x) * 0.5
	if cam_x_now > 1e8:
		cam_x_now = cx_want
	cam_x_now = lerpf(cam_x_now, cx_want, 1.0 - exp(-CAM_X_EASE * get_process_delta_time()))
	cam.position = Vector2(cam_x_now, target_y)
	if shot_cam.x < INF:
		cam.position = shot_cam
		cam.reset_smoothing()
	if shake_t > 0.0 and Game.screen_shake:
		cam.offset = CamTricks.shake(AnimClock.msec() * 0.001, shake_t)
	else:
		cam.offset = Vector2.ZERO
	# the world is drawn in world space, so the camera scroll stays smooth
	# without re-running _draw - only the world's own animations (glints,
	# blinking lights) need refreshing, and 30fps is plenty for those. This
	# frees the big per-frame draw cost that hurt the web build most.
	_redraw_acc += _delta
	# the teeter is a reflex moment, so it gets every frame, not 30fps
	for still: Node2D in [edge_layer, ground_layer, verge_layer]:
		if still != null:
			still.tick()
	if _redraw_acc >= 0.033 or shake_t > 0.0 or teeter.active or grind.active:
		_redraw_acc = 0.0
		queue_redraw()
	CamTricks.tick(self, _delta)
	# keep the grade's surface texture pinned to world space, and give the
	# water's shimmer its clock. Three uniform writes a frame - negligible
	# next to a redraw.
	if grade_rect != null:
		var gm: ShaderMaterial = grade_rect.material
		# the view in world units: the ACTUAL viewport (a wide window sees past
		# the reference frame's edges) over the zoom. In screen pixels the
		# texture crept along at the zoom's excess as the camera moved.
		var view_w: Vector2 = get_viewport_rect().size / cam.zoom
		gm.set_shader_parameter("view_px", view_w)
		gm.set_shader_parameter("cam_off", cam.get_screen_center_position() - view_w * 0.5)
		gm.set_shader_parameter("cam_rot", cam.rotation)
		gm.set_shader_parameter("world_t", AnimClock.msec() / 1000.0)
		var sf := 0.0
		if Game.sky == "storm" and Game.flashes and not AnimClock.frame_clock:
			sf = SkyLook.storm_flash(AnimClock.msec() / 1000.0)
		gm.set_shader_parameter("flash", sf)


func _tick_mood(delta: float) -> void:
	# how the walk feeds her moods and where they go: systems/mood_wiring.gd
	MoodWiring.tick(self, delta)
	# and each walk's own moment that sets one off (systems/walk_moods.gd)
	WalkMoods.tick(self)


func owner_news(line: String) -> void:
	# WHAT THE OWNER IS DOING, SAID WHERE THE PLAYER IS LOOKING.
	#
	# The owner announces himself with a speech bubble over his own head, which
	# is right - it is his moment and it belongs on his body. The trouble is
	# that the player is watching the DOG, and on a long leash he can be
	# most of a screen away, so the one thing that tells you the walk has gone
	# slack was arriving somewhere nobody was looking. Same news, repeated next
	# to her, in her voice.
	#
	# Rate-limited: he has seven of these states and they fire every few
	# seconds, so without a floor this would be a running commentary rather
	# than a signal.
	if not started or frozen or dog == null:
		return
	# a boss's warnings own that spot: "FILMING! STOPPED" over "PINCER ATTACK!"
	# was the one line read (the boss bot's sheets, 2026-12-15). His bubble
	# still says it over his head. A chase keeps it: your human stopping is
	# the news there.
	if boss_up():
		return
	if owner_news_cd > 0.0:
		return
	owner_news_cd = 3.2
	feed.flash(line)


# A soft push apart, not a collision: no contact for the rope or the tug to
# read, and no push at all while an orbit owns their motion or she is off leash.
func _part_bodies() -> void:
	_part_from_people()
	if leash.detached or human.is_whirling() or human.whirl_bailed:
		return
	var gap: Vector2 = dog.global_position - human.global_position
	var dist := gap.length()
	if dist >= BODY_REACH:
		return
	# dead on top of each other: part them across their way, not along it
	var n: Vector2 = gap / dist if dist > 0.01 else human.walk_intent.orthogonal().normalized()
	if n == Vector2.ZERO:
		n = Vector2.RIGHT
	var push := (BODY_REACH - dist) * BODY_PART_RATE
	# she gives way only while she is going somewhere: standing, or dug in,
	# she is where she means to be, and they walk round her
	var dog_share := BODY_PART_DOG if dog.input_active and not dog.planted else 0.0
	var held := _nudge(dog, n * push * dog_share)
	# their share, and whatever a wall refused her, goes back and to one side,
	# so they step round her: the side they were heading for, unless it is shut
	var give := push * (1.0 - dog_share) + held
	var side := n.orthogonal()
	if side.dot(human.walk_intent) < 0.0:
		side = -side
	if human.test_move(human.global_transform, side * maxf(give, 2.0)):
		side = -side
	_nudge(human, (side - n) * give)
	# walking into her where she will not give way (standing, dug in, or held
	# by a wall): they go round, not into her
	if (held > 0.01 or dog_share == 0.0) and human.walk_intent.dot(n) > 0.0:
		human.sidestep_round(side)


# The people of a walk's live events move, so they are no bodies in the ground;
# she ran straight through them all the same. The same soft push: hers alone
# for an event's people, because your human walking into them is the event. Well inside a boop's reach.
const PERSON_REACH := 20.0
const STANDER_REACH := 28.0      # your human and someone standing there

func _part_from_people() -> void:
	if detour_active:
		return
	# and your human eases past whoever simply stands about on the walk: they
	# stood on top of whoever had a dare for her
	if not human.is_whirling():
		for p: Vector2 in standing_people():
			var gap: Vector2 = human.global_position - p
			var dist := gap.length()
			if dist < STANDER_REACH and dist > 0.01:
				var n := gap / dist
				var side := n.orthogonal()
				if side.dot(human.walk_intent) < 0.0:
					side = -side
				_nudge(human, (n + side) * (STANDER_REACH - dist) * BODY_PART_RATE)
	if dog.planted:
		return
	var at: Vector2 = dog.global_position
	for p: Vector2 in event_people():
		var gap := at - p
		var dist := gap.length()
		if dist < PERSON_REACH:
			var n := gap / dist if dist > 0.01 else Vector2.DOWN
			_nudge(dog, n * (PERSON_REACH - dist) * BODY_PART_RATE)


# whoever keeps to one spot on the walk: the dare-givers, and those a walk
# module says stand about
func standing_people() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for g: Node in get_tree().get_nodes_in_group("challengers"):
		out.append((g as Node2D).global_position)
	if walk_mod != null and walk_mod.has_method("people_about"):
		out.append_array(walk_mod.people_about(self))
	return out


# where this walk's event people are, while they are there to be seen
func event_people() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for who: String in EVENT_PEOPLE:
		var o: Variant = get(who)
		if o is Object and is_instance_valid(o) and not (who in COMES_ON and int(o.state) == 0):
			out.append(o.skater_pos if who == "angels_skate" else o.pos)
	if kite_flyer != null and kite_flyer.sky_ok:
		out.append(Walks.part("res://systems/kite_flyer.gd").FLYER_POS)
	if awning_dump != null:
		out.append(Walks.part("res://systems/awning_dump.gd").SHOPKEEPER_POS)
	if jackhammer != null:
		out.append(Walks.part("res://systems/jackhammer.gd").WORKER_POS)
	if fisherman != null:
		out.append(Walks.part("res://systems/fisherman.gd").FISHERMAN_POS)
	if lost_scarf != null and lost_scarf.draws_them():
		out.append(lost_scarf.at)
	for w: Variant in blai_waiters:
		out.append(w.pos)
	if churro_cart != null and churro_cart.sky_ok:
		out.append(Walks.part("res://systems/churro_cart.gd").VENDOR_POS)
	# La Rambla: the sellers beside their blankets, and the shell game's crew
	for bl: Dictionary in blankets:
		out.append(seller_at(bl))
	if not shell_game.is_empty() and not bool(shell_game["done"]):
		var sg: Vector2 = shell_game["pos"]
		out.append(sg + SHELL_MAN)
		for k in range(4):
			out.append(shill_at(sg, k))
	if walk_mod != null and walk_mod.has_method("people_about"):
		out.append_array(walk_mod.people_about(self))
	return out


# the shell game's crew round its box: the man with the cups, and his shills
const SHELL_MAN := Vector2(0.0, -30.0)

func shill_at(sg: Vector2, k: int) -> Vector2:
	return sg + Vector2.from_angle(PI * 0.12 + float(k) * PI * 0.253) * 38.0


# moves a body by `by`, sliding once along whatever it meets; returns how much
# of the move was refused
func _nudge(body: CharacterBody2D, by: Vector2) -> float:
	var hit := body.move_and_collide(by)
	if hit == null:
		return 0.0
	var rest := hit.get_remainder()
	var slide := rest.slide(hit.get_normal())
	var hit2 := body.move_and_collide(slide)
	return rest.length() - slide.length() + (hit2.get_remainder().length() if hit2 != null else 0.0)


# El Parc's rotary lawn sprinkler: watering the lawn and edging the path.
func _tick_sprinkler(delta: float) -> void:
	if not started or paused or lvl != "park" or sprinkler == null:
		return
	var sc: Dictionary = sprinkler.tick(delta, dog.global_position, human.global_position)
	if bool(sc["warn"]):
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_watch_the_sprinkler"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(sc["click"]):
		Sfx.play("intro_tap", 2.2, -12.0)
	if bool(sc["dog_splash"]):
		bones += 2
		drunk_amount += 0.25
		combo.add("SPLASH", 2)
		Sfx.play("splash", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_splish_2"), Color(0.70, 0.90, 1.0))
		_update_hud()
	if bool(sc["human_soaked"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("splash", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whoa_my_phone"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(sc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_good_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Mercat's fruit handcart: crossing the cross aisle between stalls.
func _tick_mercat_cart(delta: float) -> void:
	if not started or paused or lvl != "market" or mercat_cart == null:
		return
	var mc: Dictionary = mercat_cart.tick(delta, dog.global_position, human.global_position)
	if bool(mc["warn"]):
		float_text(mercat_cart.pos + Vector2(0.0, -32.0), I18n.t("w_produce_cart_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(mc["creak"]):
		Sfx.play("creak", 1.2, -6.0)
	if bool(mc["drop_orange"]):
		Sfx.play("pop", 1.4, -6.0)
	if bool(mc["snack"]):
		bones += 2
		kebabs_eaten += 1
		combo.add("SNACK", 2)
		Sfx.play("snack", 1.0, -4.0)
		float_text(mercat_cart.orange_pos + Vector2(0.0, -18.0), I18n.t("w_orange_2"), Color(1.0, 0.78, 0.32))
		_update_hud()
	if bool(mc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.0, -4.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_watch_out"), Color(1.0, 0.75, 0.75), POP_SAY)
	if bool(mc["yield"]):
		float_text(mercat_cart.pos + Vector2(0.0, -32.0), I18n.t("w_after_you"), Color(0.96, 0.94, 0.88), POP_SAY)


# La Platja's beach volleyball: casual game by the boardwalk, rogue spiked ball.
func _tick_volleyball(delta: float) -> void:
	if not started or paused or lvl != "beach" or volleyball == null:
		return
	var vc: Dictionary = volleyball.tick(delta, dog.global_position, dog.facing, human.global_position)
	if bool(vc["warn"]):
		float_text(Volleyball.SPIKER_POS + Vector2(0.0, -32.0), I18n.t("w_ball_coming_in_hot"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(vc["spike"]):
		Sfx.play("slap", 1.0, -4.0)
	if bool(vc["bounce"]):
		Sfx.play("grit", 1.2, -6.0)
	if bool(vc["boop"]):
		bones += 2
		combo.add("VOLLEY", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(volleyball.pos + Vector2(0.0, -20.0), I18n.t("w_volley_2"), Color(1.0, 0.92, 0.45))
		float_text(Volleyball.SPIKER_POS + Vector2(0.0, -32.0), I18n.t("w_nice_return"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(vc["human_hit"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.0, -4.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_watch_the_game"), Color(1.0, 0.75, 0.75), POP_SAY)
	if bool(vc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_good_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Diluvi's awning rain dump: shopkeeper pokes water-logged awning with broom.
func _tick_awning_dump(delta: float) -> void:
	if not started or paused or lvl != "rain" or awning_dump == null:
		return
	var dc: Dictionary = awning_dump.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(dc["warn"]):
		var says_at: Vector2 = Walks.part("res://systems/awning_dump.gd").SHOPKEEPER_POS
		float_text(says_at + Vector2(0.0, -32.0), I18n.t("w_water_coming_down"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(dc["dump"]):
		Sfx.play("splash", 1.3, -2.0)
	if bool(dc["soak"]):
		human_soak = minf(1.0, human_soak + 0.35)
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("splash", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_aah_i_m_soaked"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(dc["dog_splash"]):
		bones += 2
		splashes += 1
		combo.add("SPLASH", 2)
		Sfx.play("splash", 1.1, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_awning_splash_2"), Color(0.70, 0.90, 1.0))
		_update_hud()
	if bool(dc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_dry_passage_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Les Obres' pneumatic jackhammer: roadworks pavement excavation crew.
func _tick_jackhammer(delta: float) -> void:
	if not started or paused or lvl != "site" or jackhammer == null:
		return
	var jc: Dictionary = jackhammer.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(jc["warn"]):
		var says_at: Vector2 = Walks.part("res://systems/jackhammer.gd").WORKER_POS
		float_text(says_at + Vector2(0.0, -32.0), I18n.t("w_jackhammer_starting"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(jc["drill"]):
		Sfx.play("drill", 1.0, -6.0)
		Sfx.play("grit", 1.4, -6.0)
	if bool(jc["rattle"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.0, -4.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_aah_too_loud"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(jc["dog_detour"]):
		bones += 2
		combo.add("DETOUR", 2)
		Sfx.play("star", 1.1, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_smooth_detour_2"), Color(0.70, 0.90, 1.0))
		_update_hud()
	if bool(jc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_quiet_detour_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Port's quayside fisherman: old angler reels in a sea bass on the coping.
func _tick_fisherman(delta: float) -> void:
	if not started or paused or lvl != "port" or fisherman == null:
		return
	var fc: Dictionary = fisherman.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(fc["warn"]):
		var says_at: Vector2 = Walks.part("res://systems/fisherman.gd").FISHERMAN_POS
		float_text(says_at + Vector2(0.0, -32.0), I18n.t("w_mind_the_fishing_line"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(fc["reel"]):
		Sfx.play("splash", 1.3, -2.0)
	if bool(fc["line_snag"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_yikes_that_s_a_hook"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(fc["fish_snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("star", 1.1, -4.0)
		Sfx.play("splash", 1.4, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_fish_snatch_2"), Color(0.70, 0.90, 1.0))
		var says_at: Vector2 = Walks.part("res://systems/fisherman.gd").FISHERMAN_POS
		float_text(says_at + Vector2(0.0, -32.0), I18n.t("w_hey_my_fish"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(fc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_boardwalk_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# L'Estació's runaway luggage trolley: overloaded cart careens across concourse.
func _tick_luggage_trolley(delta: float) -> void:
	if not started or paused or lvl != "station" or luggage_trolley == null:
		return
	var tc: Dictionary = luggage_trolley.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(tc["warn"]):
		float_text(luggage_trolley.chaser_pos + Vector2(0.0, -32.0), I18n.t("w_luggage_cart_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(tc["roll"]):
		Sfx.play("clatter", 0.8, -5.0)
	if bool(tc["clatter"]):
		Sfx.play("clatter", 1.1, -8.0)
	if bool(tc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_ow_my_ankles"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(tc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_trolley_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(luggage_trolley.chaser_pos + Vector2(0.0, -32.0), I18n.t("w_hey_careful"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(tc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_concourse_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Platja de Llevant's beach surfer.
func _tick_surfer(delta: float) -> void:
	if not started or paused or lvl != "llevant" or surfer == null:
		return
	var sf: Dictionary = surfer.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(sf["warn"]):
		float_text(surfer.pos + Vector2(0.0, -32.0), I18n.t("w_surfboard_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(sf["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_ow_was_that_a_surfboard"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(sf["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_surfer_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(surfer.pos + Vector2(0.0, -32.0), I18n.t("w_dude"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(sf["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_polo_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(surfer.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_polo"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(sf["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_surf_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Festa de Gràcia's giant twirl rehearsal.
func _tick_gegant(delta: float) -> void:
	if not started or paused or lvl != "gracia" or gegant == null:
		return
	var gc: Dictionary = gegant.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(gc["warn"]):
		float_text(gegant.pos + Vector2(0.0, -32.0), I18n.t("w_giant_coming_through_visca"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("bell", 1.05, -4.0)
	if bool(gc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_wow_that_thing_is_huge"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(gc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_giant_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(gegant.pos + Vector2(0.0, -32.0), I18n.t("w_easy_little_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(gc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_rosette_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(gegant.pos + Vector2(0.0, -32.0), I18n.t("w_thanks_pup"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(gc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_giant_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()



# La Castanyada's hurrying castanyera with steaming chestnuts.
func _tick_castanyera(delta: float) -> void:
	if not started or paused or lvl != "spook" or castanyera == null:
		return
	var cc: Dictionary = castanyera.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(cc["warn"]):
		float_text(castanyera.pos + Vector2(0.0, -32.0), I18n.t("w_hot_chestnuts_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("bell", 1.15, -4.0)
	if bool(cc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_hot_hot_hot"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(cc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_chestnut_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(castanyera.pos + Vector2(0.0, -32.0), I18n.t("w_happy_castanyada_pup"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(cc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_chestnut_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(castanyera.pos + Vector2(0.0, -32.0), I18n.t("w_careful_they_re_hot"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(cc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_chestnut_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Park Güell's municipal gardener pushing geranium wheelbarrow across Plaça de la Natura.
func _tick_gardener(delta: float) -> void:
	if not started or paused or lvl != "guell" or gardener == null:
		return
	var gc: Dictionary = gardener.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(gc["warn"]):
		float_text(gardener.pos + Vector2(0.0, -32.0), I18n.t("w_wheelbarrow_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(gc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_sorry_sorry_your_plants"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(gardener.pos + Vector2(0.0, -32.0), I18n.t("w_mind_the_plants"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(gc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_gardener_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(gardener.pos + Vector2(0.0, -32.0), I18n.t("w_hello_little_troublemaker"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(gc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_geranium_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(gardener.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_flowers"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(gc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_mosaic_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# La Ferralla's industrial forklift live event.
func _tick_forklift(delta: float) -> void:
	if not started or paused or lvl != "scrap" or forklift == null:
		return
	var fc: Dictionary = forklift.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(fc["warn"]):
		float_text(forklift.pos + Vector2(0.0, -32.0), I18n.t("w_forklift_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("ui", 1.8, -2.0)
	if bool(fc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_that_forklift_clipped_me"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(forklift.pos + Vector2(0.0, -32.0), I18n.t("w_scrap_load_clear_the_way"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(fc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_forklift_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(forklift.pos + Vector2(0.0, -32.0), I18n.t("w_hey_there_scrap_hound"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(fc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_hubcap_snatch_2"), Color(1.0, 0.82, 0.35))
		float_text(forklift.pos + Vector2(0.0, -32.0), I18n.t("w_hey_that_s_my_scrap"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(fc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_scrap_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Gòtic's vintage courier scooter live event.
func _tick_scooter(delta: float) -> void:
	if not started or paused or lvl != "oldtown" or scooter == null:
		return
	var sc: Dictionary = scooter.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(sc["warn"]):
		float_text(scooter.pos + Vector2(0.0, -32.0), I18n.t("w_scooter_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("whistle", 1.8, -3.0)
	if bool(sc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_ow_my_elbow"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(scooter.pos + Vector2(0.0, -32.0), I18n.t("w_tight_alley_watch_it"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(sc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_scooter_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(scooter.pos + Vector2(0.0, -32.0), I18n.t("w_hello_little_guy"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(sc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_letter_snatch_2"), Color(1.0, 0.82, 0.35))
		float_text(scooter.pos + Vector2(0.0, -32.0), I18n.t("w_thanks_for_the_mail"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(sc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_gotic_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Dia de Partit's match-day flag bearer live event.
func _tick_banderer(delta: float) -> void:
	if not started or paused or lvl != "partit" or banderer == null:
		return
	var bc: Dictionary = banderer.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(bc["warn"]):
		float_text(banderer.pos + Vector2(0.0, -32.0), I18n.t("w_big_flag_coming_through_kickoff_soon"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("bark", 1.2, -4.0)
	if bool(bc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whoa_watch_the_flag"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(banderer.pos + Vector2(0.0, -32.0), I18n.t("w_al_tanto_amb_la_bandera"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(bc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_banderer_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(banderer.pos + Vector2(0.0, -32.0), I18n.t("w_hola_gosset_culer"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_bufanda_snatch_2"), Color(1.0, 0.72, 0.32))
		float_text(banderer.pos + Vector2(0.0, -32.0), I18n.t("w_ei_la_meva_bufanda"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_partit_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Montjuïc's botanist live event.
func _tick_botanic(delta: float) -> void:
	if not started or paused or lvl != "montjuic" or botanic == null:
		return
	var bc: Dictionary = botanic.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(bc["warn"]):
		float_text(botanic.pos + Vector2(0.0, -32.0), I18n.t("w_mind_the_cactus"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("rustle", 1.1, -3.0)
	if bool(bc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_ouch_is_that_a_cactus"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(botanic.pos + Vector2(0.0, -32.0), I18n.t("w_mind_the_spines"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(bc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_botanist_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(botanic.pos + Vector2(0.0, -32.0), I18n.t("w_hello_mountain_pup"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_succulent_snatch_2"), Color(1.0, 0.72, 0.32))
		float_text(botanic.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_cactus"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_montjuic_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# La Neteja's street cleaner live event.
func _tick_escombriaire(delta: float) -> void:
	if not started or paused or lvl != "neteja" or escombriaire == null:
		return
	var ec: Dictionary = escombriaire.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(ec["warn"]):
		float_text(escombriaire.pos + Vector2(0.0, -32.0), I18n.t("w_wet_street_mind_the_broom"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("rustle", 1.1, -3.0)
	if bool(ec["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_ugh_i_m_all_dusty"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(escombriaire.pos + Vector2(0.0, -32.0), I18n.t("w_watch_the_bristles"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(ec["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_sweeper_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(escombriaire.pos + Vector2(0.0, -32.0), I18n.t("w_good_morning_pup"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(ec["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_duck_snatch_2"), Color(1.0, 0.72, 0.32))
		float_text(escombriaire.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_duck"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(ec["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_neteja_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Besòs's birdwatcher live event.
func _tick_ornitoleg(delta: float) -> void:
	if not started or paused or lvl != "besos" or ornitoleg == null:
		return
	var oc: Dictionary = ornitoleg.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(oc["warn"]):
		float_text(ornitoleg.pos + Vector2(0.0, -32.0), I18n.t("w_birdwatcher_crossing"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("rustle", 1.1, -3.0)
	if bool(oc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_oops_didn_t_see_you_there"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(ornitoleg.pos + Vector2(0.0, -32.0), I18n.t("w_mind_the_scope"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(oc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_birder_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(ornitoleg.pos + Vector2(0.0, -32.0), I18n.t("w_hello_handsome_bird"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(oc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_binoculars_snatch_2"), Color(1.0, 0.72, 0.32))
		float_text(ornitoleg.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_binoculars"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(oc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_besos_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# La Rambla's flower seller live event.
func _tick_florista(delta: float) -> void:
	if not started or paused or lvl != "street" or florista == null:
		return
	var fc: Dictionary = florista.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(fc["warn"]):
		float_text(florista.pos + Vector2(0.0, -32.0), I18n.t("w_fresh_flowers_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("rustle", 1.1, -3.0)
	if bool(fc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_oops_petals_everywhere"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(florista.pos + Vector2(0.0, -32.0), I18n.t("w_oh_my_roses"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(fc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_florist_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(florista.pos + Vector2(0.0, -32.0), I18n.t("w_hello_handsome"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(fc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_rose_snatch_2"), Color(1.0, 0.72, 0.32))
		float_text(florista.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_rose"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(fc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_rambla_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Bosc's mushroom forager live event.
func _tick_boletaire(delta: float) -> void:
	if not started or paused or lvl != "trail" or boletaire == null:
		return
	var bc: Dictionary = boletaire.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(bc["warn"]):
		float_text(boletaire.pos + Vector2(0.0, -32.0), I18n.t("w_mushroom_picker_crossing"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("rustle", 1.2, -3.0)
	if bool(bc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("grunt", 0.9, -2.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_oops_not_the_mushrooms"), Color(1.0, 0.72, 0.72), POP_SAY)
		float_text(boletaire.pos + Vector2(0.0, -32.0), I18n.t("w_mind_the_mushrooms"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(bc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_forager_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(boletaire.pos + Vector2(0.0, -32.0), I18n.t("w_hello_forest_pup"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("pickup", 1.2, -3.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_mushroom_snatch_2"), Color(1.0, 0.72, 0.32))
		float_text(boletaire.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_mushroom"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_bosc_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Els Senglars's wild boar family crossing.
func _tick_wild_boar(delta: float) -> void:
	if not started or paused or lvl != "boars" or wild_boar == null:
		return
	var bc: Dictionary = wild_boar.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(bc["warn"]):
		float_text(wild_boar.pos + Vector2(0.0, -32.0), I18n.t("w_snort_snort"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("grunt", 0.95, -4.0)
	if bool(bc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_is_that_a_boar"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(bc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_boar_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(wild_boar.pos + Vector2(0.0, -32.0), I18n.t("w_hmph"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_truffle_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(wild_boar.pos + Vector2(0.0, -32.0), I18n.t("w_snort"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(bc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_boar_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Laberint d'Horta's lost maze tourist.
func _tick_lost_tourist(delta: float) -> void:
	if not started or paused or lvl != "horta" or lost_tourist == null:
		return
	var lt: Dictionary = lost_tourist.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(lt["warn"]):
		float_text(lost_tourist.pos + Vector2(0.0, -32.0), I18n.t("w_lost_tourist_mind_the_map"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(lt["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_oof_that_s_a_big_map"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(lt["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_tourist_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(lost_tourist.pos + Vector2(0.0, -32.0), I18n.t("w_sorry_sorry"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(lt["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_cookie_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(lost_tourist.pos + Vector2(0.0, -32.0), I18n.t("w_my_cookie"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(lt["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_maze_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# La Carretera de les Aigües's trail runner.
func _tick_trail_runner(delta: float) -> void:
	if not started or paused or lvl != "aigues" or trail_runner == null:
		return
	var tc: Dictionary = trail_runner.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(tc["warn"]):
		float_text(trail_runner.pos + Vector2(0.0, -32.0), I18n.t("w_runner_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(tc["clack"]):
		Sfx.play("clack", 1.1, -6.0)
	if bool(tc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_oof_fast_aren_t_you"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(tc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_runner_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(trail_runner.pos + Vector2(0.0, -32.0), I18n.t("w_hey_good_hustle"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(tc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_gel_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(trail_runner.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_energy_gel"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(tc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_trail_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Tibidabo's juggling unicyclist.
func _tick_unicyclist(delta: float) -> void:
	if not started or paused or lvl != "tibidabo" or unicyclist == null:
		return
	var uc: Dictionary = unicyclist.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(uc["warn"]):
		float_text(unicyclist.pos + Vector2(0.0, -32.0), I18n.t("w_unicycle_coming_through"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(uc["wobble"]):
		Sfx.play("creak", 1.2, -6.0)
	if bool(uc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_a_unicycle_really"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(uc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_unicycle_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(unicyclist.pos + Vector2(0.0, -32.0), I18n.t("w_oop_wobble"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(uc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_pin_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(unicyclist.pos + Vector2(0.0, -32.0), I18n.t("w_well_spotted"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(uc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_summit_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Veterinari's runaway cone-of-shame dog.
func _tick_cone_dog(delta: float) -> void:
	if not started or paused or lvl != "vet" or cone_dog == null:
		return
	var cc: Dictionary = cone_dog.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(cc["warn"]):
		float_text(cone_dog.pos + Vector2(0.0, -32.0), I18n.t("w_cone_dog_on_the_loose"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(cc["scuffle"]):
		Sfx.play("clatter", 0.8, -6.0)
	if bool(cc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_ow_that_cone_is_hard"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(cc["boop"]):
		bones += 2
		combo.add("BOOP", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_cone_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(cone_dog.pos + Vector2(0.0, -32.0), I18n.t("w_yip"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(cc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_treat_snatch_2"), Color(1.0, 0.78, 0.32))
		var says_at: Vector2 = Walks.part("res://systems/cone_dog.gd").DOOR
		float_text(says_at + Vector2(0.0, -32.0), I18n.t("w_good_dog"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(cc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_dodge"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_clinic_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# Plaça Reial's bistro waiter: balances tapas tray across plaza flagstones.
func _tick_waiter(delta: float) -> void:
	if not started or paused or lvl != "reial" or waiter == null:
		return
	var wc: Dictionary = waiter.tick(delta, dog.global_position, dog.velocity, human.global_position)
	if bool(wc["warn"]):
		float_text(waiter.pos + Vector2(0.0, -32.0), I18n.t("w_mind_the_tray"), Color(0.96, 0.94, 0.88), POP_SAY)
		Sfx.play("intro_tap", 1.8, -4.0)
	if bool(wc["clink"]):
		Sfx.play("clink", 1.0, -6.0)
	if bool(wc["bump"]):
		human.patience = maxf(0.0, human.patience - LIVE_EVENT_BUMP_PATIENCE)
		Sfx.play("bump", 1.1, -3.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_hey_my_shirt"), Color(1.0, 0.72, 0.72), POP_SAY)
	if bool(wc["snatch"]):
		bones += 2
		combo.add("SNATCH", 2)
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -6.0)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_croqueta_snatch_2"), Color(1.0, 0.78, 0.32))
		float_text(waiter.pos + Vector2(0.0, -32.0), I18n.t("w_hey_my_croquette"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if bool(wc["dodge"]):
		saves_done += 1
		bones += 2
		combo.add("DODGE", 2)
		Sfx.play("star", 1.1, -6.0)
		float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_whew_nice_save"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(dog.global_position + Vector2(0.0, -20.0), I18n.t("w_placa_dodge_2"), Color(1.0, 0.92, 0.45))
		_update_hud()


# El Barri's petanca game: the old man bowls, dog can boop it.
func _tick_petanca(delta: float) -> void:
	if not started or paused or lvl != "barri" or petanca == null:
		return
	var pc: Dictionary = petanca.tick(delta, dog.global_position, dog.facing, human.global_position)
	if bool(pc["warn"]):
		float_text(Petanca.THROWER + Vector2(0.0, -28.0), I18n.t("w_watch_the_boule"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(pc["clink"]):
		Sfx.play("clack", 1.0, -6.0)
	if bool(pc["boop"]):
		bones += 2
		Sfx.play("boop", 1.0, -5.0)
		Sfx.play("star", 1.1, -8.0)
		combo.add("BOOP", 2)
		float_text(petanca.pos + Vector2(0.0, -20.0), I18n.t("w_boop_2"), Color(1.0, 0.92, 0.45))
		float_text(Petanca.THROWER + Vector2(0.0, -28.0), I18n.t("w_ha_good_dog"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()


# The side street, the lost scarf and the tout. None of them touch the rope.
func _tick_corners(delta: float) -> void:
	if not started or paused:
		return
	if lvl != "partit" or kickabout == null or lost_scarf == null:
		return
	var kickoff := match_day != null and match_day.phase >= MatchDay.Ph.KICKOFF
	var face: Vector2 = dog.facing
	var tumbling: bool = dog.is_tumbling()
	var kc: Dictionary = kickabout.tick(delta, dog.global_position, face, tumbling, kickoff)
	if bool(kc["yell"]):
		var says_at: Vector2 = Walks.part("res://systems/kickabout.gd").KIDS[1]
		float_text(says_at + Vector2(0.0, -28.0), I18n.t("w_kick_it_back"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(kc["gol"]):
		bones += 5
		Sfx.play("star", 1.1, -4.0)
		var says_at: Vector2 = Walks.part("res://systems/kickabout.gd").MOUTH
		float_text(says_at + Vector2(0.0, -30.0), I18n.t("w_gol_5"), Color(1.0, 0.92, 0.45))
		_update_hud()
	if bool(kc["back"]):
		var says_at: Vector2 = Walks.part("res://systems/kickabout.gd").KIDS[1]
		float_text(says_at + Vector2(0.0, -28.0), I18n.t("w_good_dog"), Color(0.96, 0.94, 0.88), POP_SAY)
	lost_scarf.wind = Game.weather == "wind"
	var sc: Dictionary = lost_scarf.tick(delta, dog.global_position, face, tumbling, kickoff, Callable(self, "walk_edges"))
	if bool(sc["scarf"]) and lost_scarf.waiting():
		float_text(lost_scarf.at + Vector2(0.0, -36.0), I18n.t("w_hey_my_lucky_scarf"), Color(0.96, 0.94, 0.88), POP_SAY)
	if bool(sc["good"]):
		bones += 6
		Sfx.play("star", 0.95, -4.0)
		float_text(lost_scarf.at + Vector2(0.0, -36.0), I18n.t("w_good_dog_6"), Color(0.85, 1.0, 0.85))
		float_text(lost_scarf.at + Vector2(-28.0, -16.0), I18n.t("w_yay"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if phase == "out" and not _fan_pairs and dog.global_position.y < -1400.0:
		_fan_pairs = true
		_spawn_fan_pairs()
	if not _tout_said and dog.global_position.distance_to(Walks.of("partit").TOUT) < 130.0:
		_tout_said = true
		var says_at: Vector2 = Walks.of("partit").TOUT
		float_text(says_at + Vector2(0.0, -28.0), I18n.t("w_anyone_selling_tickets"), Color(0.96, 0.94, 0.88), POP_SAY)


# Fans on the way to the bar: home shirts, the other colour on the cap.
func _spawn_fan_pairs() -> void:
	var starts: Array[Vector2] = [Vector2(480.0, -2000.0), Vector2(760.0, -2120.0), Vector2(560.0, -1880.0)]
	var shirts: Array[Color] = [Walks.of("partit").HOME_BLUE, Walks.of("partit").HOME_CLARET, Walks.of("partit").HOME_BLUE]
	var caps: Array[Color] = [Walks.of("partit").HOME_CLARET, Walks.of("partit").HOME_BLUE, Walks.of("partit").HOME_CLARET]
	for i in starts.size():
		var pair := _make_pair(starts[i], Vector2(0.0, 1.0))
		if pair == null:
			continue
		pair.owner_appearance_profile["shirt_color"] = shirts[i]
		pair.owner_col = shirts[i]
		pair.owner_appearance_profile["headwear_style"] = "cap"
		pair.owner_appearance_profile["headwear_color"] = caps[i]


# The river reads the pair and the leash, then says how the pair should give.
# It never touches the rope. Carry is aim and pace (human.gd); the shove is a
# displacement along the flow, and only while the leash is taut across it.
func _tick_match_crowd(delta: float) -> void:
	if match_crowd == null:
		return
	if not started or paused:
		human.crowd_pace = 1.0
		human.crowd_shift = 0.0
		human.match_pace = 1.0
		human.match_on = false
		if human.score_bug != null:
			human.score_bug.visible = false
		match_crowd_push = Vector2.ZERO
		return
	_tick_match_day(delta)
	var dog_p: Vector2 = dog.global_position
	var human_p: Vector2 = human.global_position
	var mid_y := (dog_p.y + human_p.y) * 0.5
	var taut := 0.0
	var path := PackedVector2Array()
	if leash != null and leash.rest_len > 1.0:
		taut = leash.taut_amount(leash.used_length() / leash.rest_len)
		path = leash.visible_path()
	if match_crowd.flow_mode == CrowdRiver.MODE_OUT:
		match_crowd.out_wall = minf(dog_p.y, human_p.y)
	match_crowd_push = match_crowd.step(delta, mid_y, dog_p, human_p, path, taut, solid_rects, Callable(self, "walk_edges"))
	var give: Vector2 = match_crowd.carry(human_p.y, human.homeward)
	human.crowd_shift = give.x
	human.crowd_pace = give.y
	if match_crowd.flow_mode == CrowdRiver.MODE_OUT and _held_clear(human_p):
		human.crowd_shift = 0.0
		human.crowd_pace = 1.0
	if match_day != null and match_day.outflow_due():
		match_day.watch_home(dog_p.y, HOME_Y, match_crowd.any_south_of(dog_p.y))
	if match_crowd.hup_fresh:
		float_text(match_crowd.hup_at, I18n.t("w_hup"), Color(0.95, 0.93, 0.86))


# The clock, then what it asks of the crowd and of your human. The river's
# mode changes with the phase; the rope is not involved.
func _tick_match_day(delta: float) -> void:
	if match_day == null:
		return
	if _match_roar > 0.0:
		_match_roar -= delta
		if _match_roar <= 0.0:
			Sfx.play("roar", 0.9, -10.0)
	var pair_y := minf(dog.global_position.y, human.global_position.y)
	var was: int = match_day.phase
	var cue: Dictionary = match_day.advance(delta, pair_y, GATE_Y, phase == "home")
	if match_day.phase == MatchDay.Ph.RUSH or match_day.phase != was:
		_update_hud()
	if bool(cue["pa"]):
		var at := human.global_position + Vector2(0.0, -70.0)
		float_text(at, I18n.t("w_five_minutes_to_kickoff"), Color(0.96, 0.94, 0.88), POP_SAY)
		float_text(at + Vector2(0.0, 22.0), I18n.t("w_five_minutes_left"), Color(0.85, 0.84, 0.78), POP_SAY)
	if bool(cue["whistle"]):
		Sfx.play("whistle", 1.0, -2.0)
		_match_roar = 0.6
		for spot in MatchDay.LITTER:
			kebabs.append({"pos": spot, "eaten": false})
	if bool(cue["ooooh"]):
		Sfx.play("ooooh", 1.0, -8.0)
		_match_flash = MatchDay.SWELL_T
		float_text(human.global_position + Vector2(0.0, -78.0), I18n.t("w_ooooh"), Color(0.96, 0.94, 0.86), POP_SAY)
	if bool(cue["roar"]):
		Sfx.play("roar", 0.85, -6.0)
		_match_flash = 0.45
		_on_match_roar(String(match_day.roar_side))
	if String(cue["react"]) != "":
		var side := String(cue["react"])
		if side == "no":
			Sfx.play("groan", 1.0, -8.0)
		human.match_react(side)
	if bool(cue["flare"]):
		_arm_flare()
	if bool(cue["final"]):
		_final_blasts = 3
		_final_gap = 0.0
		_out_noise = false
		_out_arrived = false
		_fan_dogs = false
	if _final_blasts > 0:
		_final_gap -= delta
		if _final_gap <= 0.0:
			Sfx.play("whistle", 1.0, -6.0)
			_final_blasts -= 1
			_final_gap = 0.5
	if match_day.phase == MatchDay.Ph.FULLTIME and not _out_noise and match_day.phase_t >= 1.5:
		_out_noise = true
		Sfx.play("roar", 0.85, -16.0)
	_match_flash = maxf(0.0, _match_flash - delta)
	terrace_kick = maxf(0.0, terrace_kick - delta)
	if _flare_t > 0.0:
		_flare_t -= delta
		if _flare_t <= 0.0:
			Sfx.play("cracker", 1.0, -4.0)
			mood.bump(Mood.M.SCARED, 0.22)
	var watching: bool = match_day.on_the_match()
	human.match_on = watching
	human.match_pace = MatchDay.MATCH_PACE if watching else 1.0
	if human.score_bug != null:
		human.score_bug.visible = watching
		if match_day.result != "":
			human.score_bug.text = MatchDay.score_line(match_day.result)
	if match_crowd == null:
		return
	match match_day.phase:
		MatchDay.Ph.RUSH:
			match_crowd.flow_mode = CrowdRiver.MODE_JOG
		MatchDay.Ph.KICKOFF:
			match_crowd.flow_mode = CrowdRiver.MODE_DRAIN
		MatchDay.Ph.MATCH:
			match_crowd.flow_mode = CrowdRiver.MODE_LATE
		MatchDay.Ph.FULLTIME:
			if match_day.outflow_due():
				match_crowd.flow_mode = CrowdRiver.MODE_OUT
				match_crowd.out_rate = CrowdRiver.outflow_rate(match_day.result)
				if not _out_arrived:
					_out_arrived = true
					Sfx.play("roar", 0.8, -8.0)
					if match_day.result == "draw":
						Sfx.play("groan", 0.88, -10.0)
					_release_fan_dogs()
				if match_day.result == "home":
					_chant_in -= delta
					if _chant_in <= 0.0:
						_chant_in = 1.4
						Sfx.play("drum", 0.9, -12.0)
			else:
				match_crowd.flow_mode = CrowdRiver.MODE_LATE
		_:
			match_crowd.flow_mode = CrowdRiver.MODE_WALK


# A lamppost or the kerb barriers: the river can pass a human who is against one.
func _held_clear(at: Vector2) -> bool:
	if absf(at.x - 330.0) < 42.0 or absf(at.x - 950.0) < 42.0:
		return true
	if absf(at.x - 640.0) < 36.0:
		for y: float in Walks.of("partit").MEDIAN_YS:
			if absf(at.y - y) < 52.0:
				return true
	return false


func _release_fan_dogs() -> void:
	if _fan_dogs:
		return
	_fan_dogs = true
	var y := minf(dog.global_position.y, human.global_position.y)
	_make_pair(Vector2(520.0, y - 420.0), Vector2(0.0, 1.0))
	_make_pair(Vector2(800.0, y - 560.0), Vector2(0.0, 1.0))


func _on_match_roar(side: String) -> void:
	var beside := dog.global_position.distance_to(human.global_position) <= MatchDay.BESIDE
	var bowl := Vector2(980.0, Walks.of("partit").STADIUM_Y0)
	var hit := MatchDay.roar_mood(beside, dog.global_position.distance_to(bowl))
	if hit.y > 0.0:
		mood.bump(Mood.M.ZOOMIES, hit.y)
	if hit.x > 0.0:
		mood.bump(Mood.M.SCARED, hit.x)
	if phase == "freedom":
		for pup in get_tree().get_nodes_in_group("freedogs"):
			pup.hear_roar()
	_terrace_erupts()


func _terrace_erupts() -> void:
	terrace_kick = 0.7
	var c: Vector2 = Walks.of("partit").DECK.get_center()
	for i in 4:
		kebabs.append({
			"pos": c + Vector2(48.0 + float(i) * 16.0, -24.0 + float(i) * 14.0),
			"eaten": false,
		})


func _arm_flare() -> void:
	var edge: Vector2 = walk_edges(Walks.of("partit").STADIUM_Y0 + 160.0)
	_flare_at = Vector2(edge.y + 86.0, Walks.of("partit").STADIUM_Y0 + 160.0)
	_flare_t = 0.8
	Sfx.play("hiss", 1.0, -10.0)


func _shove_match_crowd(delta: float) -> void:
	if match_crowd_push.length_squared() < 1.0:
		return
	var shove := match_crowd_push * delta
	if not dog.planted:
		dog.move_and_collide(shove * 0.5)
	human.move_and_collide(shove)


func _apply_leash(delta: float) -> void:
	whirl_rearm_t = maxf(0.0, whirl_rearm_t - delta)
	fling_free_t = maxf(0.0, fling_free_t - delta)
	_leash_tug(delta)
	# The two ways an orbit ends, as one-shots, consumed once the tug above has
	# had its frame - on EVERY path through it, including the early ones (no
	# leash at all, a slack rope, degenerate tangents). A flag that survives the
	# frame it was raised on is paid out twice, or shields her from a tug she
	# should feel; a flag the early returns swallow is never paid out at all.
	if human.whirl_bailed:
		# an abandoned orbit is not a fling: no score, no sfx, just enough
		# slip left for her to stagger clear of the coil
		human.whirl_bailed = false
		whirl_rearm_t = WHIRL_REARM
		if not leash.detached:
			leash.free_slip_t = maxf(float(leash.free_slip_t), WHIRL_SLIP_BAIL)
	if human.just_flung:
		human.just_flung = false
		whirl_rearm_t = WHIRL_REARM
		flings_done += 1
		# the two moves now CHAIN: wind him up with a carve, then let go
		if vault_recent > 0.0:
			bones += 8
			combo.add("SLINGSHOT", 20)
			float_text(human.global_position + Vector2(0, -34), I18n.t("w_slingshot_8"),
				Color(1.0, 0.86, 0.5))
			vault_recent = 0.0
		Sfx.play("fling")
		# the hardest thing on the leash, and paid like it, and said out loud
		if human.super_whirl:
			bones += 10
			combo.add("SUPER WHIRL", 60)
			feed.say(I18n.t("w_super_whirl_60"), EventFeed.Tone.LOUD)
		else:
			bones += 6
			combo.add("FLING", 30)
			feed.say(I18n.t("w_fling_30"), EventFeed.Tone.LOUD)
		_slowmo()
		if not leash.detached:
			# a fresh fling must never be arrested by a residual wrap
			leash.free_slip_t = 1.2
			fling_free_t = FLING_FREE_T
			# let go of early there is coil left on the post: it goes with them
			if human.let_go:
				leash.furniture_lift_t = maxf(float(leash.furniture_lift_t), LET_GO_LIFT_S)
				leash.over_head = true


func _leash_tug(delta: float) -> void:
	# The rope itself (leash.gd) is the constraint. Here: run the rope
	# physics, then turn its stretch into tug-of-war forces. One tension,
	# applied to each end inversely to effective mass along the rope's end
	# tangent - so a wound-up human is pulled around the pole in an arc.
	# The human is ~4x the dog, so raw pulls yank the DOG around; the dog
	# wins by bracing (plant), winding poles (the coil grips and shields
	# both ends from raw tension while geometry still constrains), timing.
	human.strain = false
	dog.dragged = false
	dog.drag_amt = 0.0
	_tick_signs(delta)
	if leash.detached:
		# off leash during the freedom romp. A window left standing here would
		# telegraph rings for an orbit that is not coming, and refuse her a
		# vault for as long as it stood.
		_disarm_whirl()
		return
	if shore_poles != Vector2i.ZERO:
		Walks.of("park").tick_shore(self)
	leash.walls_off = detour_active
	leash.tick(delta)
	# run out of slack at a pace, the strap is heard as well as seen
	if leash.plucked > 0.0:
		var hard := clampf((leash.plucked - 60.0) / 300.0, 0.0, 1.0)
		leash.plucked = 0.0
		if not human.is_whirling():
			Sfx.play("intro_taut", lerpf(1.35, 1.0, hard), lerpf(-20.0, -10.0, hard))
	# The whirl manages its own release (aimed at the dog); no early exit, or
	# the launch direction would be random. `whirling` means the owner's
	# motion is the orbit's to choreograph, and that includes the frame an
	# orbit is given up on. human.tick runs BEFORE this, so a timeout or a
	# pole that stopped being reachable has already put her in a stumble by
	# now: raw forces and the geometry cap must still skip her on that frame,
	# or the way out gets exactly the yank the orbit was shielding her from.
	var whirling: bool = human.is_whirling() or human.whirl_bailed
	# flying from a fling: their end is as shielded as an orbit's, from the
	# frame of the release itself (just_flung is consumed after this) and only
	# while they are still in the stumble it threw them into
	var flying: bool = (fling_free_t > 0.0 or human.just_flung) and human.state == human.HState.STUMBLE
	if not flying:
		fling_free_t = 0.0
	if human.is_whirling():
		# the choreographed unwind must never be arrested by rope grip
		leash.free_slip_t = WHIRL_SLIP
		# There is no wrong-way correction: the direction was committed from
		# the rope's own human-end geometry at arming and an orbit in flight
		# cannot change it. What CAN go wrong is the orbit pole turning out
		# not to be a pole, and orbiting a cafe table unwinds nothing.
		if not leash.is_real_pole(human.whirl_pole):
			human.bail_whirl()
	var used: float = leash.used_length()
	var excess := used - leash_len
	leash.taut = excess > 0.0
	if excess <= 0.0:
		_disarm_whirl()
		return
	var h_dir: Vector2 = leash.human_pull_dir()
	var d_dir: Vector2 = leash.dog_pull_dir()
	if h_dir == Vector2.ZERO or d_dir == Vector2.ZERO:
		_disarm_whirl()
		return
	human.notify_strain()
	# the tug eases in over the leash's onset band: force, separation damping
	# and how much of the dog's control the leash takes all follow one amount
	var tight: float = leash.taut_amount(used / maxf(leash.rest_len, 1.0))
	dog.dragged = not dog.planted
	dog.drag_amt = tight if dog.dragged else 0.0
	# Only static wraps (poles/furniture) shield/anchor. Dynamic leash
	# tangles must not borrow pole-vault semantics.
	var shield := 1.0 / (1.0 + 0.3 * float(leash.static_contacts))
	var dog_m: float = DOG_MASS
	if dog.planted:
		var base_grip: float = PLANT_GRIP_ICE if dog.ice else (PLANT_GRIP_WET if dog.slick else PLANT_GRIP)
		dog_m *= base_grip * (dog.plant_grip_mult() if dog.has_method("plant_grip_mult") else 1.0)
	else:
		dog_m *= (dog.mass_mult() if (dog != null and dog.has_method("mass_mult")) else 1.0)
		if dog.input_active:
			dog_m *= 2.0
	var human_m := HUMAN_MASS * (2.0 if human.is_fallen() else 1.0)
	# a tutorial owner waiting at a lesson plants their feet, as she does:
	# pulling ahead must not tow them past the lesson and out of the tutorial.
	# Not at tetherball, where being wound round the post is the lesson
	if human.tut_holding() and not tut_loose():
		human_m *= TUT_BRACE
	var base_tension := minf(leash.tension_force(excess, LEASH_K), 1600.0)
	# pulley: with the rope wound and the dog working its end, the pole
	# redirects and amplifies the pull on the human continuously - not
	# only during the whirl. Wraps still shield the DOG from raw yanks.
	# turning round poles and furniture only: draped over another walker's
	# rope is a tangle, and a tangle does not get the pole's pulley
	var wind_turns := absf(leash.static_winding())
	var pulley := 1.0
	if wind_turns > 0.3 and (dog.input_active or dog.planted):
		pulley = 1.0 + 0.4 * minf(wind_turns, 3.0)
	if whirling:
		# the dog's pulling feeds the whirl's spin-up
		human.whirl_pull = maxf(float(human.whirl_pull), base_tension)
	if not whirling:
		h_dir = round_pole_dir(h_dir)
	# lifting the leash over what it went through and walking round: her pull
	# held them against it, so for that long her end takes it
	flying = flying or human.going_round()
	if not whirling and not flying:
		# the mood rides on the DOG's side of the tug of war: lunging at
		# something worth telling off tows the human further than an ordinary
		# pull would, and a flat dog barely troubles him at all. This is what
		# makes a mood something the human notices too.
		var lunge: float = mood.pull_mult() if mood != null else 1.0
		human.velocity += h_dir * (base_tension * pulley * lunge / human_m) * delta
		# and what they make of it: led by a steady pull, worn down by a hard
		# one (human.gd, the leash conversation)
		human.feel_pull(h_dir, base_tension * tight)
	if not dog.planted:
		dog.velocity += d_dir * (base_tension * shield / dog_m) * delta
	# The snap. Dug in as he runs off the end of the leash, the rope comes
	# tight and he is yanked back (human.on_leash_yank decides on his speed):
	# read before the damping below eases his speed away, or a well-timed
	# dig-in only ever slowed him and a save almost never counted.
	if dog.planted and not whirling and not flying and tight >= SNAP_TIGHT:
		human.on_leash_yank(-h_dir, true, maxf(human.velocity.dot(-h_dir), 0.0))
	# damp separating components so neither end bungees
	var sep_h := human.velocity.dot(-h_dir)
	if sep_h > 0.0 and not whirling and not flying:
		human.velocity += h_dir * sep_h * minf(5.0 * delta, 1.0) * tight
	var sep_d := dog.velocity.dot(-d_dir)
	if sep_d > 0.0 and not dog.planted:
		dog.velocity += d_dir * sep_d * minf(3.0 * delta, 1.0) * tight
	# hard cap: geometry always wins. Corrections follow the rope tangents
	# (unshielded), which is what whips a wound human along the arc.
	var cap := leash_len * (LEASH_STRETCH_CAP - 1.0)
	if excess > cap:
		var over := excess - cap
		var w_d := (1.0 / dog_m) / (1.0 / dog_m + 1.0 / human_m)
		# nor does an owner braced at a lesson give ground to the rope's end:
		# a few percent of every frame's overrun still towed them out of it
		if flying or (human.tut_holding() and not tut_loose()):
			w_d = 1.0
		# never haul either end more than one rope segment in a single frame:
		# hauling the whole overrun at once during a fling threw the dog past
		# the post and folded the rope back on itself, bouncing her back and
		# forth by hundreds of pixels on Tarragona, Sant Pau and the Ronda
		var step := minf(over, leash_len / float(leash.N - 1))
		var yank_speed := maxf(human.velocity.dot(-h_dir), 0.0)
		dog.move_and_collide(d_dir * step * w_d)
		if dog.planted:
			_skid(d_dir, step * w_d)
		if not whirling and not flying:
			human.move_and_collide(h_dir * step * (1.0 - w_d))
			var rel := human.velocity.dot(-h_dir)
			if rel > 0.0:
				human.velocity += h_dir * rel * 0.9
			var anchored: bool = dog.planted or leash.static_contacts > 0
			human.on_leash_yank(-h_dir, anchored, yank_speed)
	# cartoon tetherball: a human wound around a nearby pole who keeps
	# getting pulled starts to WHIRL - an accelerating orbit that unwinds
	# the rope and flings them when it runs out (Bugs Bunny physics).
	# The condition must hold for WHIRL_ARM_T, and the direction is decided
	# over that same window.
	var armed := false
	if not whirling and not human.is_fallen() and excess > WHIRL_ARM_EXCESS and whirl_rearm_t <= 0.0:
		# A whirl is hers to start: she must be pulling away herself (a human
		# walking off with a coiled leash does not whirl), round a real pole
		# by her human that the leash really goes round from the hand
		# (leash.pole_sweep). The polyline's turning at the hand and the whole
		# rope's winding, which this used to ask for as well, passed on as few
		# as none of the frames of a leash wound a turn and a half
		# (tools/leash_audit.gd), so most wound posts never whirled.
		var wp := _whirl_pole() if _dog_strains() else Vector2(INF, INF)
		if wp.x < INF:
			var sweep: float = leash.pole_sweep(wp)
			if absf(sweep) > WHIRL_ARM_SWEEP * TAU:
				armed = true
				whirl_arm += delta
				# How far the rope goes round THIS pole from her hand, signed,
				# every frame of the window: only the rope near this pole, so
				# the dog's coil round another one does not count. Added up so
				# that no one frame of a rope mid-solve decides either how far
				# she goes round or which way; _commit_whirl settles both from
				# the average, once, for good.
				whirl_coil_acc += sweep
				whirl_arm_n += 1
				if whirl_arm >= WHIRL_ARM_T:
					_commit_whirl(wp, whirl_coil_acc / float(maxi(whirl_arm_n, 1)))
					armed = false
	if not armed:
		_disarm_whirl()


# The real pole a whirl would go round: the one the hand's end of the leash is
# on (within WHIRL_ARM_REACH), else the nearest real pole within
# WHIRL_ARM_RANGE of your human. Furniture and
# other leashes never: nobody swings round a cafe table.
func _whirl_pole() -> Vector2:
	var hp: Vector2 = human.global_position
	if leash.human_contact_is_pole and leash.human_contact_pole.distance_to(hp) < WHIRL_ARM_REACH \
			and leash.is_real_pole(leash.human_contact_pole):
		return leash.human_contact_pole
	var best := Vector2(INF, INF)
	var kinds: PackedInt32Array = leash.kinds()
	for i in range(mini(kinds.size(), leash.poles.size())):
		if kinds[i] != leash.K_POLE:
			continue
		var p: Vector2 = leash.poles[i]
		if p.distance_to(hp) < WHIRL_ARM_RANGE and (best.x == INF or p.distance_to(hp) < best.distance_to(hp)):
			best = p
	return best


# She is pulling away herself: moving hard, within 60 degrees of straight away
# from where the leash leaves her collar (PoLR 2's strain gate).
func _dog_strains() -> bool:
	var iv: Vector2 = dog.input_dir
	if iv.length() < WHIRL_STRAIN_INPUT:
		return false
	return iv.normalized().dot(-leash.dog_pull_dir()) >= WHIRL_STRAIN_DOT


# The pull on the owner, with the part aimed into the pole the rope is over
# beside them turned into a step round it (POLE_STEP_R): the way the rope's
# own probe says unwinds it, as the whirl goes, or with no opinion, the way
# that brings them toward the dog. Unchanged when there is no such pole or the
# pull is not into it.
func round_pole_dir(h_dir: Vector2) -> Vector2:
	if leash.static_contacts == 0 or not leash.human_contact_is_pole:
		return h_dir
	var pole: Vector2 = leash.human_contact_pole
	var to_pole: Vector2 = pole - human.global_position
	var d := to_pole.length()
	if d > POLE_STEP_R or d < 0.001:
		return h_dir
	var n := to_pole / d
	var into := h_dir.dot(n)
	if into <= 0.0:
		return h_dir
	var radial := -n
	var s: float = leash.unwind_bias_of(leash.coil_winding(pole))
	if s == 0.0:
		var to_dog: Vector2 = dog.global_position - human.global_position
		s = 1.0 if radial.rotated(PI / 2.0).dot(to_dog) >= 0.0 else -1.0
	var tangent := radial.rotated(signf(s) * PI / 2.0)
	var round_it := h_dir - n * into + tangent * into
	# a pull at 45 degrees against the way round cancels it to nothing, which
	# left them unpulled at the post: then the way round wins
	return round_it.normalized() if round_it.length() > 0.05 else tangent


# Which way round, and how far, from the coil averaged over the arming window:
# the rope's own probe, a tiny virtual step each way against that average, and
# then the same average for the length. A window that cancels has no opinion to
# give, and a direction is not picked out of the air: she keeps going the way she
# is already travelling round the pole, for the shortest orbit there is.
func _commit_whirl(pole: Vector2, coil: float) -> void:
	Tips.show(self, "whirl")
	# she goes round the way the rope goes round from her hand: following it
	# takes the coil off
	var dir: float = signf(coil)
	if dir == 0.0:
		dir = human.orbit_sense(human.global_position - pole, human.velocity)
	human.start_whirl(pole, dir, absf(coil) / TAU)


# Nothing held over from an arming window that came to nothing, or the next one
# decides its way round and its length partly from a rope that has moved on.
func _disarm_whirl() -> void:
	whirl_arm = 0.0
	whirl_coil_acc = 0.0
	whirl_arm_n = 0


# how far into the arming window a whirl is, 0 to 1: what the owner's
# anticipation is drawn from (entities/human.gd)
func whirl_arm_amount() -> float:
	return clampf(whirl_arm / WHIRL_ARM_T, 0.0, 1.0)


func _lanes(delta: float) -> void:
	for i in range(lane_state.size()):
		var ls: Dictionary = lane_state[i]
		if absf(lane_ys[i] - cam.position.y) > 950.0:
			continue
		ls.t -= delta
		if ls.t <= 0.0:
			if ls.phase == 0:
				ls.phase = 1
				ls.dir = 1 if randf() < 0.5 else -1
				ls.t = 0.75
			else:
				ls.phase = 0
				ls.t = randf_range(1.7, 3.2)
				_spawn_bike(lane_ys[i] + randf_range(-34.0, 34.0), ls.dir)


func _spawn_bike(y: float, dir: int) -> void:
	var b := Node2D.new()
	b.set_script(load("res://entities/bike.gd"))
	b.position = Vector2(-250.0 if dir > 0 else 1530.0, y)
	b.z_index = 12
	b.setup(self, dog, human, Vector2(dir * randf_range(480.0, 640.0), 0.0), "bike")
	# set up all the same, so the walk's sequence holds, then left out if
	# this style does not ride in this sky (Outdoors.rider_out)
	if not Outdoors.rider_out(b.kind, b.style, Game.weather, Game.hour):
		b.free()
		return
	add_child(b)


func _vlane(delta: float) -> void:
	# the parallel bike lane: fast commuters hold their line, kids on
	# scooters weave - and sometimes ride on the sidewalk itself
	# only walks with a rider lane: anywhere else the match below has no case
	# and would spawn a motionless rider at x=0, off screen, every few seconds.
	# A walk module with rider_lane says where its own riders go.
	var mod_lane: bool = walk_mod != null and walk_mod.has_method("rider_lane")
	if not mod_lane and not lvl in VLANE_LEVELS:
		return
	vspawn_t -= delta
	if vspawn_t > 0.0:
		return
	vspawn_t = randf_range(3.2, 5.6) if lvl == "park" else randf_range(2.2, 4.2)
	if get_tree().get_nodes_in_group("bikes").size() >= 7:
		return
	var up := randf() < 0.62
	var y: float = cam.position.y + (560.0 if up else -560.0)
	if y > START_Y + 150.0 or y < GATE_Y - 400.0:
		return
	var kid := false
	var speed := 0.0
	var x := 0.0
	var band_lo := 0.0
	var band_hi := 0.0
	match lvl:
		"street":
			kid = randf() < 0.38
			speed = randf_range(70.0, 120.0) if kid else randf_range(300.0, 460.0)
			if kid and randf() < 0.45:
				x = randf_range(sw_l + 40.0, sw_r - 40.0)
				band_lo = sw_l + 30.0
				band_hi = sw_r - 30.0
			else:
				x = randf_range(BLANE_L + 16.0, BLANE_R - 16.0)
				band_lo = BLANE_L + 14.0
				band_hi = BLANE_R - 14.0
		"park":
			kid = randf() < 0.7
			speed = randf_range(70.0, 120.0) if kid else randf_range(220.0, 320.0)
			x = randf_range(sw_l + 40.0, sw_r - 40.0)
			band_lo = sw_l + 30.0
			band_hi = sw_r - 30.0
		"beach":
			kid = randf() < 0.4
			speed = randf_range(70.0, 120.0) if kid else randf_range(300.0, 440.0)
			if kid and randf() < 0.5:
				x = randf_range(590.0, 950.0)
				band_lo = 575.0
				band_hi = 960.0
			else:
				x = randf_range(488.0, 552.0)
				band_lo = 486.0
				band_hi = 554.0
		"market":
			# strollers and the occasional delivery scooter, down one of the
			# hall's two aisles, between the wall stalls and the middle blocks
			kid = randf() < 0.75
			speed = randf_range(60.0, 105.0) if kid else randf_range(200.0, 300.0)
			var east := randf() < 0.5
			# clear of the walls either side of the terrace door (x 400 and 880)
			band_lo = 768.0 if east else 418.0
			band_hi = 862.0 if east else 512.0
			x = randf_range(band_lo, band_hi)
		_:
			var rl: Dictionary = walk_mod.rider_lane(self, up)
			kid = bool(rl.kid)
			speed = float(rl.speed)
			x = float(rl.x)
			band_lo = float(rl.lo)
			band_hi = float(rl.hi)
	var r_kind := "bike"
	if kid:
		if lvl in ["beach", "llevant"] and fmod(absf(x * 13.7 + y * 0.31), 1.0) < 0.72:
			r_kind = "roller"
		elif lvl in ["street", "park"] and fmod(absf(x * 13.7 + y * 0.31), 1.0) < 0.45:
			r_kind = "roller"
		else:
			r_kind = "kid"
	# adults in a narrow two-way lane keep to their own side of it, the right;
	# where in that half comes from the x already drawn
	if not kid and band_hi - band_lo < 120.0 and lvl != "aigues":
		x = BikeScript.keep_right(band_lo, band_hi, up, inverse_lerp(band_lo, band_hi, x))
	var b := Node2D.new()
	b.set_script(BikeScript)
	b.position = Vector2(x, y)
	b.z_index = 12
	b.setup(self, dog, human, Vector2(0.0, -speed if up else speed), r_kind)
	if kid:
		b.lane_keep(band_lo, band_hi)
	# kids on scooters are out in fair weather by day, skaters whenever it
	# is dry and light, road cyclists in the dry (Outdoors.rider_out); drawn
	# and set up all the same, so the walk's sequence holds
	if not b.configure_route(x, band_lo, band_hi, route_blockers()) or not Outdoors.rider_out(r_kind, b.style, Game.weather, Game.hour):
		b.free()
		return
	add_child(b)


func _squirrels(delta: float) -> void:
	# rare visitors arrive when the camera approaches their spot
	if cat_y < 0.0 and cam.position.y < cat_y + 700.0:
		var c := Node2D.new()
		c.set_script(load("res://entities/squirrel.gd"))
		var cat_x := 336.0 if randf() < 0.5 else 944.0
		if lvl == "beach" or lvl == "llevant":
			cat_x = 1010.0 if randf() < 0.5 else 462.0
		c.position = Vector2(cat_x, cat_y)
		c.z_index = 9
		add_child(c)
		c.setup(self, dog, "cat")
		cat_y = 0.0
	while flock_ys.size() > 0 and cam.position.y < flock_ys[0] + 650.0:
		var fy: float = flock_ys.pop_front()
		var gulls := lvl == "beach" or lvl == "llevant" or lvl == "port" or lvl == "forum"
		var keets := lvl == "guell"
		var fe := walk_edges(fy)
		# only El Mosaic draws a side, so other walks keep their random sequence
		var west := keets and randf() < 0.5
		for i in range(6 if keets else 5):
			var p := Node2D.new()
			p.set_script(load("res://entities/pigeon.gd"))
			var fx := randf_range(480.0, 820.0)
			if lvl == "port":
				fx = randf_range(480.0, 880.0)
			elif gulls:
				fx = randf_range(120.0, 320.0) if randf() < 0.7 else randf_range(350.0, 470.0)
			elif keets:
				# parakeets feed along the foot of the terrace wall, under the palms
				fx = (fe.x + randf_range(14.0, 60.0)) if west else (fe.y - randf_range(14.0, 60.0))
			p.position = Vector2(fx, fy + randf_range(-40.0, 40.0))
			p.z_index = 8
			add_child(p)
			p.setup(self, dog, human, gulls)
			if keets:
				p.make_parakeet(-1.0 if west else 1.0)
	# El Bosc's boars come out of the trees as the stretch comes into view,
	# so the crossing happens on screen
	if lvl == "trail" and not boars_out and not tutorial_mode and cam.position.y < LevelBuild.TRAIL_BOAR_Y + 520.0:
		boars_out = true
		var be := walk_edges(LevelBuild.TRAIL_BOAR_Y)
		var bo := Node2D.new()
		bo.set_script(load("res://entities/boar.gd"))
		bo.z_index = 9
		add_child(bo)
		bo.setup(self, dog, human, LevelBuild.TRAIL_BOAR_Y,
			be.x - LevelBuild.TRAIL_WOOD_OUT + 10.0, be.y + LevelBuild.TRAIL_WOOD_OUT + 60.0)
		feed.say(I18n.t("w_wild_boar_give_them_room"), EventFeed.Tone.LOUD)
	while duck_ys.size() > 0 and cam.position.y < duck_ys[0] + 650.0:
		var dy: float = duck_ys.pop_front()
		var ddir := 1.0 if randf() < 0.5 else -1.0
		var start_x := 310.0 if ddir > 0.0 else 970.0
		for i in range(5):
			var d := Node2D.new()
			d.set_script(load("res://entities/duckling.gd"))
			d.position = Vector2(start_x - ddir * i * 17.0, dy + sin(i * 1.7) * 4.0)
			d.z_index = 9
			add_child(d)
			d.setup(self, dog, ddir, i == 0)
	if tutorial_mode:
		return      # the tutorial has only the critters its lessons need
	sq_spawn_t -= delta
	if sq_spawn_t > 0.0:
		return
	sq_spawn_t = randf_range(7.0, 13.0)
	if get_tree().get_nodes_in_group("squirrels").size() >= 2:
		return
	var y: float = cam.position.y - randf_range(420.0, 640.0)
	if y < GATE_Y + 100.0 or y > START_Y - 100.0:
		return
	var roll := randf()
	var x := 0.0
	if lvl == "beach" or lvl == "llevant":
		x = randf_range(1000.0, 1150.0) if roll < 0.6 else randf_range(320.0, 480.0)
	elif lvl == "trail":
		# in the strip of forest floor either side, inside the wood line
		var te := walk_edges(y)
		var into := randf_range(24.0, LevelBuild.TRAIL_WOOD_OUT - 24.0)
		x = (te.x - into) if roll < 0.5 else (te.y + into)
	elif roll < 0.35:
		# open grass now that the dog can roam it
		x = randf_range(150.0, 290.0)
	elif roll < 0.65:
		x = randf_range(sw_r - 60.0, sw_r - 25.0) if lvl == "street" else randf_range(1000.0, 1140.0)
	else:
		# street: the far shoulder, live traffic between; park: far grass
		x = randf_range(BLANE_R + 8.0, SHOULDER_R - 8.0) if lvl == "street" else randf_range(150.0, 290.0)
	var s := Node2D.new()
	s.set_script(load("res://entities/squirrel.gd"))
	s.position = Vector2(x, y)
	s.z_index = 9
	add_child(s)
	# the passeig has no squirrels; it has rats, and Millie is not picky
	s.setup(self, dog, "rat" if (lvl == "beach" or lvl == "llevant") else "squirrel")


func _temptation(delta: float) -> void:
	# a nearby creature physically pulls at Millie; fight it or lean in.
	# The pull is instinct, tiered: cats are magnetic, squirrels and rats
	# nearly so, grounded birds a gentler tug.
	dog.tempted = false
	if dog.planted or dog.is_tumbling() or dog.peeing:
		return
	var best_s: Node2D = null
	var best_d := 1e9
	var best_rng := 0.0
	var best_str := 0.0
	for s in critters_cache:
		if s.state == 2:
			continue
		var rng: float = 320.0 if s.kind == "cat" else 240.0
		var d: float = dog.global_position.distance_to(s.global_position)
		if d < rng and d < best_d:
			best_d = d
			best_s = s
			best_rng = rng
			best_str = 500.0 if s.kind == "cat" else 420.0
	for p in birds_cache:
		if p.flying:
			continue
		var d2: float = dog.global_position.distance_to(p.global_position)
		if d2 < 160.0 and d2 < best_d:
			best_d = d2
			best_s = p
			best_rng = 160.0
			best_str = 200.0
	if best_s != null:
		dog.tempted = true
		var pull := (best_s.global_position - dog.global_position).normalized() * best_str * (1.0 - best_d / best_rng)
		dog.velocity += pull * delta


func nearest_cover(from: Vector2, threat: Vector2) -> Vector2:
	# where a cat hides: beside anything with a silhouette, away from
	# whatever spooked her
	var best := Vector2(INF, INF)
	var best_score := -1e9
	var away := (from - threat).normalized()
	for i in range(body_pole_count):
		var p := poles[i]
		var d := from.distance_to(p)
		if d < 120.0 or d > 520.0:
			continue
		var dirdot := (p - from).normalized().dot(away)
		if dirdot < 0.1:
			continue
		var score := dirdot * 200.0 - absf(d - 280.0)
		if score > best_score:
			best_score = score
			best = p
	if best.x < INF:
		return best + Vector2(16.0, 12.0)
	return best


func on_duck_disturbed(pos: Vector2) -> void:
	ducks_disturbed += 1
	float_text(pos, I18n.t("w_quack"), Color(1, 0.9, 0.5))


func on_critter_chase(pos: Vector2, kind: String) -> void:
	squirrels_chased += 1
	# barky already, a chase is what she is for: it scores double (read
	# before this chase feeds the mood, so the first chase is never doubled)
	var x2: bool = mood.active == Mood.M.BARKY
	var k: int = Mood.BARKY_CHASE if x2 else 1
	mood.bump(Mood.M.BARKY, 0.35)
	if kind == "cat":
		# not enemies - Tofu just prefers a respectful distance, and a
		# nose boop is the closest Millie ever gets
		bones += 4 * k
		combo.add("BOOP", 4 * k)
		var boop_key := "w_boop_8" if x2 else "w_boop_4"
		float_text(pos, I18n.t(boop_key), Color(1, 0.95, 0.7))
	else:
		bones += 2 * k
		combo.add("CHASE", 2 * k)
		var chase_key := "w_almost_got_it_4" if x2 else "w_almost_got_it_2"
		float_text(pos, I18n.t(chase_key), Color(1, 0.95, 0.7))
	_update_hud()


func on_dog_hit(cause := "hit") -> void:
	dog_hits += 1
	if _soak_t0 >= 0.0:
		_soak_knocks[cause] = int(_soak_knocks.get(cause, 0)) + 1
		print("SOAK knock t=%.2f cause=%s dog=%s" % [elapsed - _soak_t0, cause, dog.global_position])
	mood.bump(Mood.M.SCARED, 0.45)
	# a knock is a wipeout: whatever chain you had going is gone
	combo.bail()


func _greetings() -> void:
	# a nose-to-nose with any other dog counts once - sniff hello
	var others: Array = get_tree().get_nodes_in_group("freedogs")
	others.append_array(get_tree().get_nodes_in_group("pairs"))
	for o in others:
		var op: Vector2 = o.global_position if o.is_in_group("freedogs") else o.npc_dog.position
		var id: int = o.get_instance_id()
		if dog.global_position.distance_to(op) < 28.0 and not greeted.has(id):
			greeted[id] = true
			dogs_greeted += 1
			combo.add("HELLO", 3)
			if o.is_in_group("pairs"):
				_greet_pair(o)
			else:
				float_text(op + Vector2(0, -18), I18n.t("w_sniff_hi"), Color(0.8, 1.0, 0.85))


# what another walker's dog and its owner make of yours coming up to say hello
const GREET_LINES := ["Aw, hello there!", "Say hello!", "Don't worry, he's friendly!", "Hi there, pup!", "Go ahead."]
const GRUMPY_LINES := ["Sorry! He's not friendly.", "Bruno! Leave it.", "Sorry! He's grumpy.", "Not today, buddy."]


# A walk's small reward for a trick or a find: bones, the chime, the score
# chip over the dog ("solar sprint! +2"), the HUD. The way every live event
# pays out (the forklift boop, the trolley boop).
func award_points(amount: int, text: String) -> void:
	bones += amount
	Sfx.play("star", 1.2, -4.0)
	float_text(dog.global_position + Vector2(0.0, -20.0), text, Color(1.0, 0.92, 0.45))
	_update_hud()


func _greet_pair(pair: Node2D) -> void:
	pair.greet()
	var dp: Vector2 = pair.npc_dog.position
	var op: Vector2 = pair.npc_owner.position
	if bool(pair.grumpy):
		float_text(dp + Vector2(0, -18), I18n.t("w_grrr"), Color(1.0, 0.7, 0.55))
		# its owner already said sorry when it lunged
		if String(pair.meet) != "lunge" and String(pair.meet) != "done":
			float_text(op + Vector2(0, -30), String(GRUMPY_LINES[int(pair.seed_o * 1000.0) % GRUMPY_LINES.size()]), Color(1, 0.92, 0.85), POP_SAY)
	else:
		float_text(dp + Vector2(0, -18), I18n.t("w_sniff_hi"), Color(0.8, 1.0, 0.85))
		float_text(op + Vector2(0, -30), String(GREET_LINES[int(pair.seed_o * 1000.0) % GREET_LINES.size()]), Color(1, 0.95, 0.9), POP_SAY)


# Another walker's dog meeting yours on the way past (entities/otherpair.gd):
# a grumpy one stiffens and growls, then lunges barking while its owner says
# sorry; a friendly one just comes over, wagging, and needs no words.
func on_pair_meet(pair: Node2D, kind: String) -> void:
	var dp: Vector2 = pair.npc_dog.position
	var op: Vector2 = pair.npc_owner.position
	match kind:
		"warn":
			float_text(dp + Vector2(0, -18), I18n.t("w_grrr"), Color(1.0, 0.7, 0.55))
		"lunge":
			float_text(op + Vector2(0, -30), String(GRUMPY_LINES[int(pair.seed_o * 1000.0) % GRUMPY_LINES.size()]), Color(1, 0.92, 0.85), POP_SAY)


# every bark is heard; every other one is written (second grand review,
# finding 8: WOOF! was the most common pop in the game)
var pair_barks := 0


func on_pair_bark(pair: Node2D) -> void:
	Sfx.play("bark_bruna", 1.05, -9.0)
	pair_barks += 1
	if pair_barks % 2 == 1:
		float_text(pair.npc_dog.position + Vector2(0, -20), I18n.t("w_woof"), Color(1.0, 0.86, 0.72))


const CALL_LINES := ["Yeah, I'm walking the dog.", "No, go on, I'm listening.", "Sí, sí... vale.",
	"Can I call you back?", "He's sniffing everything.", "Hold on, the dog's busy."]


# another walker on the phone, one line of the call as they pass
func on_pair_call(pair: Node2D) -> void:
	float_text(pair.npc_owner.position + Vector2(0, -30), String(CALL_LINES[int(pair.seed_o * 1000.0) % CALL_LINES.size()]),
		Color(1, 0.92, 0.85), POP_SAY)


# she got too near a dog lunging at her
func on_pair_scare(_pair: Node2D) -> void:
	mood.bump(Mood.M.SCARED, 0.35)


func _pair_spawn_distance(camera_y: float) -> float:
	var max_distance := minf(
		PAIR_SPAWN_DIST,
		minf(camera_y - (GATE_Y + 60.0), (START_Y + 100.0) - camera_y)
	)
	return max_distance if max_distance >= PAIR_MIN_SPAWN_DIST else 0.0


func _pair_spawn_route(walk_phase: String, oncoming: bool, camera_y: float) -> Dictionary:
	var player_dir_y := -1.0 if walk_phase == "out" else 1.0
	var pair_dir_y := -player_dir_y if oncoming else player_dir_y
	var spawn_distance := _pair_spawn_distance(camera_y)
	return {
		"y": camera_y - pair_dir_y * spawn_distance,
		"direction": Vector2(0.0, pair_dir_y),
	}


func _pair_park_bounds() -> Rect2:
	return Rect2(90.0, freedom_lo, 1100.0, GATE_Y - 30.0 - freedom_lo)


func reserve_pair_park_spot(pair_id: int) -> Dictionary:
	if pair_park_slots.has(pair_id):
		var existing := int(pair_park_slots[pair_id])
		return {
			"found": true,
			"slot_id": existing,
			"position": pair_park_spot(existing),
		}
	var occupied := pair_park_slots.values()
	for i in range(PAIR_PARK_SPOTS.size()):
		if i not in occupied:
			pair_park_slots[pair_id] = i
			return {
				"found": true,
				"slot_id": i,
				"position": pair_park_spot(i),
			}
	return {"found": false, "slot_id": -1, "position": Vector2.ZERO}


func release_pair_park_spot(pair_instance_id: int) -> void:
	pair_park_slots.erase(pair_instance_id)


func _furniture_wrap_poles() -> Array[Vector2]:
	# typed furniture wrap centres: same collision as poles, distinct slip /
	# contact metadata so terrace chairs do not share pole-only semantics
	var furn: Array[Vector2] = []
	for arr in [tables, chairs, parasols, bins]:
		for p: Vector2 in arr:
			furn.append(p)
	furn.append_array(rope_soft)
	return furn


func add_rope_rect(r: Rect2, soft := true) -> void:
	LevelBuild.add_rope_rect(self, r, soft)
	if leash != null:
		leash.pole_radii = rope_radii
		leash.furniture_poles = _furniture_wrap_poles()
		leash.rope_rects = rope_rects


func _make_pair(start: Vector2, direction: Vector2, activate := true) -> Node2D:
	var pair := Node2D.new()
	pair.set_script(load("res://entities/otherpair.gd"))
	pair.setup(self, dog, poles, start, direction)
	pair.leash.pole_radii = rope_radii
	pair.leash.roaming = rope_roaming
	pair.leash.furniture_poles = _furniture_wrap_poles()
	pair.leash.rope_rects = rope_rects
	pair.leash.wall_top = leash.wall_top
	pair.leash.wall_lo = leash.wall_lo
	pair.leash.wall_hi = leash.wall_hi
	if not pair.configure_route(
		start.x,
		walk_cx - walk_half + 30.0,
		walk_cx + walk_half - 30.0,
		route_blockers()
	):
		pair.free()
		return null
	pair.configure_park_area(GATE_Y, _pair_park_bounds())
	if activate:
		add_child(pair)
	return pair


func _create_configured_pair(start: Vector2, direction: Vector2) -> Node2D:
	return _make_pair(start, direction, false)


func _pair_qualifies_for_arrival(pair: Node2D) -> bool:
	return (
		phase == "out" or phase == "freedom"
	) and (
		not pair.is_park_lifecycle_active()
		and pair.desired_vertical_speed < 0.0
		and pair.npc_owner.position.y <= GATE_Y + 35.0
		and pair.npc_owner.position.y >= GATE_Y - 45.0
	)


func _try_start_pair_arrival(pair: Node2D) -> bool:
	if not _pair_qualifies_for_arrival(pair):
		return false
	var pair_id := pair.get_instance_id()
	var reservation := reserve_pair_park_spot(pair_id)
	if not bool(reservation.found):
		return false
	if pair.begin_park_arrival(
		int(reservation.slot_id),
		reservation.position
	):
		return true
	release_pair_park_spot(pair_id)
	return false


func _start_pair_arrivals(pairs: Array) -> void:
	for pair in pairs:
		_try_start_pair_arrival(pair)


func _build_park_pair(kind: String) -> Node2D:
	var arriving := kind == "arrival"
	if not arriving and kind != "departure":
		return null
	var start := Vector2(
		randf_range(walk_cx - 120.0, walk_cx + 120.0),
		GATE_Y + 420.0 if arriving else GATE_Y - 120.0
	)
	var pair := _create_configured_pair(
		start,
		Vector2.UP if arriving else Vector2.DOWN
	)
	if pair == null:
		return null
	var pair_id := pair.get_instance_id()
	var reservation := reserve_pair_park_spot(pair_id)
	var prepared := false
	if bool(reservation.found):
		if arriving:
			prepared = pair.begin_park_arrival(
				int(reservation.slot_id),
				reservation.position
			)
		else:
			var bounds := _pair_park_bounds()
			var dog_position := Vector2(
				randf_range(bounds.position.x, bounds.end.x),
				randf_range(bounds.position.y, bounds.end.y)
			)
			prepared = pair.initialize_parked_departure(
				int(reservation.slot_id),
				reservation.position,
				dog_position,
				randf_range(1.5, 4.0)
			)
	if not prepared:
		release_pair_park_spot(pair_id)
		pair.free()
		return null
	return pair


func _spawn_freedom_pair(active_pair_count: int, preferred_kind: String) -> Node2D:
	if active_pair_count >= MAX_ACTIVE_PAIRS:
		return null
	var other_kind := "departure" if preferred_kind == "arrival" else "arrival"
	for kind in [preferred_kind, other_kind]:
		var pair := _build_park_pair(kind)
		if pair != null:
			add_child(pair)
			return pair
	return null


func _clear_detached_pair_tangles(pairs: Array, delta: float) -> void:
	for pair in pairs:
		pair.leash.dynamic_obstacles.clear()
		pair.update_tangle_state(false, delta)


func _prepare_pairs_for_home(pairs: Array) -> void:
	for pair in pairs:
		pair.begin_home_departure()


func _sample_player_rope() -> void:
	my_rope_sample.clear()
	for i in range(0, leash.N, 2):
		my_rope_sample.append(leash.pts[i])


# paw furrows a planted dog leaves as the leash hauls her: {"a", "b", "col",
# "w", "t"}, two per stretch, one for each front paw
var skids: Array[Dictionary] = []
var skid_from := Vector2(INF, INF)
var skid_snd_t := 0.0


func _skid(dir: Vector2, step: float) -> void:
	if step < SKID_MIN:
		return
	dog.skid = 1.0
	dog.skid_dir = dir
	# braced: facing the one hauling her, leaning back on the collar
	dog.facing = dog.facing.slerp(dir, 0.3).normalized()
	var at: Vector2 = dog.global_position
	if skid_from.x == INF or skid_from.distance_to(at) > 40.0:
		skid_from = at
	if skid_from.distance_to(at) >= 6.0:
		var look := _skid_look()
		if float(look[1]) > 0.0:
			var off := dir.orthogonal() * 5.0
			for sd: float in [-1.0, 1.0]:
				skids.append({"a": skid_from + off * sd, "b": at + off * sd, "col": look[0], "w": look[1], "t": elapsed})
			while skids.size() > SKID_MAX:
				skids.pop_front()
		skid_from = at
	if elapsed >= skid_snd_t:
		skid_snd_t = elapsed + 0.3
		Sfx.play("hiss", 0.55, -16.0)


# what her paws dig into: [colour, width]; water takes no marks
func _skid_look() -> Array:
	if dog.ice:
		return [Color(0.60, 0.66, 0.80, 0.6), 5.0]
	match dog.surface:
		Surfaces.S.SAND:
			return [Color(0.52, 0.40, 0.26, 0.45), 4.5]
		Surfaces.S.MUD:
			return [Color(0.22, 0.15, 0.10, 0.55), 5.0]
		Surfaces.S.GRASS:
			return [Color(0.38, 0.27, 0.16, 0.5), 4.0]
		Surfaces.S.WATER:
			return [Color(), 0.0]
	return [Color(0.08, 0.08, 0.08, 0.22), 2.5]


func _draw_skids(vt: float, vb: float) -> void:
	if skids.is_empty():
		return
	while not skids.is_empty() and elapsed - float(skids[0]["t"]) > SKID_LIFE:
		skids.pop_front()
	var b := ShapeBatch.new()
	for sk: Dictionary in skids:
		var a: Vector2 = sk["a"]
		if a.y < vt - 40.0 or a.y > vb + 40.0:
			continue
		var c: Color = sk["col"]
		c.a *= clampf(1.0 - (elapsed - float(sk["t"])) / SKID_LIFE, 0.0, 1.0)
		b.line(a, sk["b"], c, float(sk["w"]))
	b.flush(_wc)


func _refresh_pair_obstacles() -> void:
	# Called before the player leash solve. Clears stale dynamic contacts and
	# re-feeds from each visible pair whose rope bounds overlap ours.
	leash.dynamic_obstacles.clear()
	if tutorial_mode or not is_inside_tree():
		return
	# a seller on the move with the bundle snags the rope like another lead
	if rambla():
		for bl: Dictionary in blankets:
			if bundle_moving(bl):
				leash.dynamic_obstacles.append(seller_at(bl))
	var pairs := get_tree().get_nodes_in_group("pairs")
	if leash.detached:
		for pair in pairs:
			pair.leash.dynamic_obstacles.clear()
		return
	_sample_player_rope()
	var my_bounds := TangleGeom.rope_bounds(my_rope_sample, TangleGeom.BROADPHASE_PAD)
	for p in pairs:
		if not p.leash.visible or bool(p.leash.detached) or bool(p.mercy_hold):
			p.leash.dynamic_obstacles.clear()
			continue
		var their: Array[Vector2] = p.sampled
		if their.is_empty():
			p.leash.dynamic_obstacles.clear()
			continue
		var their_bounds := TangleGeom.rope_bounds(their, TangleGeom.BROADPHASE_PAD)
		if not TangleGeom.bounds_overlap(my_bounds, their_bounds):
			p.leash.dynamic_obstacles.clear()
			continue
		leash.dynamic_obstacles.append_array(their)
		p.leash.dynamic_obstacles = my_rope_sample.duplicate()


func _pairs(delta: float) -> void:
	if tutorial_mode:
		return  # a first walk is quiet: no other dog-walkers at all
	# mixed-direction dog-walkers; their leashes tangle yours
	var pairs := get_tree().get_nodes_in_group("pairs")
	if phase == "freedom":
		park_pair_spawn_t -= delta
		if park_pair_spawn_t <= 0.0 and pairs.size() < MAX_ACTIVE_PAIRS:
			var preferred_kind := "arrival" if randf() < 0.5 else "departure"
			var pair := _spawn_freedom_pair(pairs.size(), preferred_kind)
			park_pair_spawn_t = randf_range(7.0, 11.0) if pair != null else 1.0
			if pair != null:
				pairs.append(pair)
	else:
		pair_spawn_t -= delta
		if pair_spawn_t <= 0.0 and pairs.size() < MAX_ACTIVE_PAIRS:
			var camera_y := steady_cam_y()
			var spawn_distance := _pair_spawn_distance(camera_y)
			if spawn_distance > 0.0:
				# first light and late evening are the dog walkers' hours
				pair_spawn_t = randf_range(6.0, 11.0) * Outdoors.pair_gap(Game.weather, Game.hour)
				var route := _pair_spawn_route(phase, randf() < 0.5, camera_y)
				var y: float = route["y"]
				if y >= GATE_Y + 60.0 and y <= START_Y + 100.0:
					var direction: Vector2 = route["direction"]
					var start := Vector2(randf_range(walk_cx - 120.0, walk_cx + 120.0), y)
					var pair := _make_pair(start, direction)
					if pair != null:
						pairs.append(pair)
	_start_pair_arrivals(pairs)
	if leash.detached:
		_clear_detached_pair_tangles(pairs, delta)
		return
	# Obstacle feed already ran before the player leash solve; here we only
	# evaluate segment/capsule contact + the rising-edge reward latch.
	_sample_player_rope()
	var my_bounds := TangleGeom.rope_bounds(my_rope_sample, TangleGeom.BROADPHASE_PAD)
	for p in pairs:
		p.track_weave(dog.global_position, delta)
		var crossing := false
		if not p.leash.visible or bool(p.leash.detached):
			p.leash.dynamic_obstacles.clear()
		else:
			if bool(p.mercy_hold):
				p.leash.dynamic_obstacles.clear()
			var their: Array[Vector2] = p.sampled
			var their_bounds := TangleGeom.rope_bounds(their, TangleGeom.BROADPHASE_PAD)
			if their.is_empty() or not TangleGeom.bounds_overlap(my_bounds, their_bounds):
				if not bool(p.mercy_hold):
					p.leash.dynamic_obstacles.clear()
			else:
				crossing = TangleGeom.contact_with_hysteresis(
					my_rope_sample, their, bool(p.tangle_touching) or bool(p.mercy_hold)
				)
		var paid := false
		if p.update_tangle_state(crossing, delta):
			# one that just happened to her is a sound, not a reward
			paid = bool(p.tangle_paid)
			if not paid:
				Sfx.play("tangle")
		elif p.claim_weave():
			paid = true
		if paid:
			tangles += 1
			bones += 3
			Sfx.play("tangle")
			combo.add("TANGLE", 3)
			feed.say(I18n.t("w_you_tangled_them_3"), EventFeed.Tone.GOOD)


# A PATCH THAT LIES ON THE PATH.
#
# Everything that covers part of the walk - mud, a stream, the conveyor, a
# terrace awning - was a Rect2, and a hard axis-aligned rectangle laid across a
# bend overhangs the pavement onto the grass on the outside of every curve.
# That, not the edge maths, is what actually stopped a level from bending: the
# corridor could curve, but the things sitting on it could not follow.
#
# So a band spans a y RANGE and a fraction of the corridor's WIDTH, and asks
# walk_edges where the path is at each point down itself. Full width is
# {lo: 0, hi: 1}; the station's centre conveyor is about {lo: 0.38, hi: 0.62}.
# Being fractions rather than pixels also means a band narrows where the path
# narrows, which is what you want from a puddle and from a moving walkway both.
#
#   {"y": top y, "h": height, "lo": 0..1, "hi": 0..1}

# ORGANIC PATCHES: mud, wet cement, spilled paint, a pond.
#
# In life not one of these has a straight edge, and every one of them was a
# Rect2 - which is a good part of why the levels read as blocky. The park's
# pond was the worst of it: a rectangle with a grey rim reads as a municipal
# swimming pool rather than as water.
#
# A patch is a wobbled ellipse. Its outline is a sum of sines keyed to its own
# seed, which makes it organic, cheap enough to test every frame, and
# DETERMINISTIC - no RNG anywhere near it, so the autowalk stays reproducible.
#
# Position is PATH-RELATIVE: a fraction across the corridor plus a world y. So
# a puddle sits in the same part of the trail wherever the trail goes, and
# follows a bend for nothing.
#
#   {"y": float, "at": 0..1 across the path, "rx": float, "ry": float,
#    "seed": float}

const PATCH_LOBES := 22


func _patch_lobes(rx: float, ry: float) -> int:
	# segments scale with the patch, or a big one reads as a cut gem rather
	# than as water. The pond was visibly faceted at a flat 22.
	return clampi(int((rx + ry) * 0.5 / 6.0) + 12, 16, 56)


func patch_centre(pt: Dictionary) -> Vector2:
	# a pinned patch stands where it was put (a sandpit on the lawn); the rest
	# sit across the path wherever the path is at their height
	if pt.has("pin"):
		return pt["pin"]
	var y := float(pt["y"])
	var e := walk_edges(y)
	return Vector2(e.x + (e.y - e.x) * float(pt["at"]), y)


func _patch_wobble(pt: Dictionary, ang: float) -> float:
	# three sines at unrelated frequencies: lumpy enough to read as natural,
	# smooth enough that the outline never kinks
	var sd := float(pt["seed"])
	return (1.0 + 0.17 * sin(ang * 3.0 + sd) + 0.10 * sin(ang * 5.0 + sd * 1.7)
		+ 0.06 * sin(ang * 8.0 + sd * 2.3))


func patch_has_point(pt: Dictionary, p: Vector2) -> bool:
	var d := p - patch_centre(pt)
	var nx := d.x / float(pt["rx"])
	var ny := d.y / float(pt["ry"])
	var dist := sqrt(nx * nx + ny * ny)
	if dist > 1.4:
		return false      # outside even the lumpiest possible outline
	return dist <= _patch_wobble(pt, atan2(ny, nx))


func patch_bounds(pt: Dictionary) -> Rect2:
	# a coarse box round the whole thing, for culling and for the code that
	# still only speaks Rect2
	var c := patch_centre(pt)
	var rx: float = float(pt["rx"]) * 1.3
	var ry: float = float(pt["ry"]) * 1.3
	return Rect2(c.x - rx, c.y - ry, rx * 2.0, ry * 2.0)


# TRENCADIS: a mosaic of broken tile, the technique El Parc's terraces are
# surfaced with. Style, not any particular work - a way of laying shards, which
# is nobody's property.
#
# Drawn as irregular shards inside the patch outline, from the same deterministic
# sine hashing as everything else here, so it never touches the RNG the autowalk
# depends on. The shard grid is bounded by the patch's own size, so a big terrace
# costs proportionally and no more.
const TRENCADIS := [
	Color(0.86, 0.88, 0.84),   # ceramic white
	Color(0.42, 0.66, 0.66),   # sea glass
	Color(0.30, 0.48, 0.62),   # deep blue
	Color(0.84, 0.62, 0.30),   # terracotta
	Color(0.72, 0.76, 0.52),   # olive
	Color(0.90, 0.80, 0.56),   # sand glaze
]


func _draw_sand_drift(pt: Dictionary) -> void:
	# WIND-BLOWN SAND, which is not a puddle.
	#
	# The generic patch draw gave this a solid body and a darker RIM, and a rim
	# is how you draw standing liquid - it reads as a depression holding
	# something, so a sand drift came out looking like quicksand on the paving.
	# Sand does the opposite of all of that. It arrives grain by grain, banks up
	# thickest on the side it blew in from, and has no edge at all: it dissolves
	# into the concrete.
	#
	# So: no rim and no outline. The body is one mesh of rings on the patch's own
	# outline (the one it handles by), feathered to nothing just past it, with
	# the thick of it pushed back toward the beach. Stacked flat polygons were
	# here before: straight-sided steps, which read as spilt glue. Then ripples,
	# where the wind has combed it, and loose grains scattered past the body,
	# reaching furthest INLAND because that is the direction the drift is
	# creeping. All of it deterministic - no RNG anywhere near the autowalk.
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var col := Color(0.87, 0.79, 0.59)
	if not pt.has("body"):
		pt["body"] = _seed_drift_body(pt)
	# dense enough to be READ. This is a real surface - heavy going, poor
	# grip, marks her paws - so a drift you cannot see is a slow patch that
	# punishes you for nothing. Soft-edged, not faint.
	_wc.band(pt["body"], DRIFT_SPOKES + 1, col, DRIFT_ALPHA)
	for rl: PackedVector2Array in _drift_ripples(pt):
		_wc.band(rl, DRIFT_RIPPLE_N, Color(0.66, 0.56, 0.38), PackedFloat32Array([0.0, 0.34, 0.0]), DRIFT_RIPPLE_FADE)
	# The dissolve: individual grains, thinning outward and carried further on
	# the inland side so the drift reads as a tongue rather than a blot.
	#
	# Precomputed at build time (see _seed_drift_grains), because a drift never
	# moves and hashing ninety positions per drift per frame is waste on
	# principle. Measured honestly: it did NOT move the number - the beach draw
	# is ~580us either way - so this is tidiness rather than a fix. The hot spot
	# at the far end of that walk is somewhere else and is not the drifts.
	var grains: PackedVector3Array = pt.get("grains", PackedVector3Array())
	if grains.is_empty():
		grains = _seed_drift_grains(pt)
		pt["grains"] = grains
	for gv: Vector3 in grains:
		_wc.draw_circle(mid + Vector2(gv.x, gv.y) * Vector2(rx, ry), 1.5 + gv.z * 1.5,
			Color(col.r, col.g, col.b, (1.0 - gv.z) * 0.55 + 0.12))


# the drift's rings, out from its middle, and how thick the sand lies on each
const DRIFT_SPOKES := 48
const DRIFT_RINGS: Array[float] = [0.02, 0.42, 0.72, 0.93, 1.09]
var DRIFT_ALPHA := PackedFloat32Array([0.84, 0.80, 0.62, 0.42, 0.0])
const DRIFT_RIPPLE_N := 9
var DRIFT_RIPPLE_FADE := PackedFloat32Array([0.0, 0.5, 0.85, 1.0, 1.0, 1.0, 0.85, 0.5, 0.0])


func _seed_drift_body(pt: Dictionary) -> PackedVector2Array:
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var out := PackedVector2Array()
	for g: float in DRIFT_RINGS:
		for i in range(DRIFT_SPOKES + 1):
			var a := TAU * float(i % DRIFT_SPOKES) / float(DRIFT_SPOKES)
			var r := _patch_wobble(pt, a) * g
			out.append(mid + Vector2(cos(a) * rx * r - rx * 0.2 * maxf(0.0, 1.0 - g), sin(a) * ry * r))
	return out


# Ripples across the wind, which blows in from the sea: short bowed lines, each
# a strip of three rows that is dark along its middle.
func _drift_ripples(pt: Dictionary) -> Array:
	if pt.has("ripples"):
		return pt["ripples"]
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var sd := float(pt["seed"])
	var out: Array = []
	for k in range(6):
		var u := -0.62 + float(k) * 0.24 + 0.05 * sin(sd + float(k) * 2.1)
		var reach := sqrt(maxf(0.0, 1.0 - u * u)) * (0.52 + 0.12 * sin(sd * 1.3 + float(k) * 1.7))
		var at := 0.16 * sin(sd * 0.7 + float(k) * 2.9)
		var strip := PackedVector2Array()
		for w: float in [-2.2, 0.0, 2.2]:
			for i in range(DRIFT_RIPPLE_N):
				var v := float(i) / float(DRIFT_RIPPLE_N - 1) * 2.0 - 1.0
				strip.append(mid + Vector2(u * rx + (1.0 - v * v) * 9.0 + 2.0 * sin(v * 5.0 + sd + float(k)) + w,
					(at + v * reach) * ry))
		out.append(strip)
	pt["ripples"] = out
	return out


func _seed_drift_grains(pt: Dictionary) -> PackedVector3Array:
	# x,y are offsets in UNIT patch space (multiplied by rx/ry at draw time, so
	# the same grains still work if a drift is resized); z carries how far out
	# the grain got, which the draw turns into both its size and its fade.
	var sd := float(pt["seed"])
	var out := PackedVector3Array()
	for i in range(90):
		var h := sin(float(i) * 12.9898 + sd) * 43758.5453
		h = h - floor(h)
		var h2 := sin(float(i) * 78.233 + sd * 1.7) * 24634.6345
		h2 = h2 - floor(h2)
		var a := h * TAU
		var reach: float = 0.58 * (1.0 + 0.9 * maxf(0.0, cos(a)))
		var r: float = 0.94 + h2 * reach
		out.append(Vector3(cos(a) * r, sin(a) * r, clampf((r - 0.94) / reach, 0.0, 1.0)))
	return out


func _draw_trencadis(pt: Dictionary) -> void:
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var sd := float(pt["seed"])
	# the mortar bed first, so the gaps between shards read as grout
	draw_patch(_wc, pt, Color(0.30, 0.28, 0.26, 0.95))
	# then the shards. Stepped in a grid and jittered, which is how a real
	# mosaic goes down - laid roughly in courses, never square.
	var step := 17.0
	var nx := int(rx * 2.0 / step)
	var ny := int(ry * 2.0 / step)
	for iy in range(ny):
		for ix in range(nx):
			var u := (float(ix) + 0.5) / float(nx) * 2.0 - 1.0
			var v := (float(iy) + 0.5) / float(ny) * 2.0 - 1.0
			# a deterministic wobble per cell, so shards are not on a lattice
			var h := sin(float(ix) * 12.9898 + float(iy) * 78.233 + sd) * 43758.5453
			h = h - floor(h)
			var h2 := sin(float(ix) * 39.3468 + float(iy) * 11.135 + sd * 1.7) * 24634.6345
			h2 = h2 - floor(h2)
			# jitter kept well under the step: real trencadis is fitted tight
			# with thin grout between shards, and at 0.8 of a step they drifted
			# apart and read as scattered confetti on tarmac
			var px := u * rx + (h - 0.5) * step * 0.42
			var py := v * ry + (h2 - 0.5) * step * 0.42
			# keep inside the patch's own wobbled outline
			var d := Vector2(px / rx, py / ry)
			if d.length() > _patch_wobble(pt, d.angle()) * 0.94:
				continue
			var col: Color = TRENCADIS[int(h * float(TRENCADIS.size())) % TRENCADIS.size()]
			# a shard: a quad, tilted and unequal, never a tile
			var w := step * (0.50 + 0.18 * h)
			var t := (h2 - 0.5) * 1.1
			var a := Vector2(cos(t), sin(t)) * w
			var b := Vector2(-sin(t), cos(t)) * (w * (0.62 + 0.4 * h2))
			var c := mid + Vector2(px, py)
			_wc.draw_colored_polygon(
				PackedVector2Array([c - a - b, c + a - b * 0.8, c + a * 0.9 + b, c - a * 0.8 + b]),
				col)


func _draw_pinned_patch(pt: Dictionary, at: Vector2, col: Color,
		grow := 1.0) -> void:
	# A patch at an absolute world position rather than a fraction across the
	# path, for things authored against the level itself - the park's pond sits
	# where the park put it, not where the path happens to be.
	#
	# grow scales the SAME outline outward, which is how the bank and the water
	# stay concentric. Drawing them from two different seeds made the bank poke
	# through the water as dark spikes wherever the two wobbles disagreed.
	var rx: float = float(pt["rx"]) * grow
	var ry: float = float(pt["ry"]) * grow
	var n := _patch_lobes(rx, ry)
	var poly := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		var r := _patch_wobble(pt, a)
		poly.append(at + Vector2(cos(a) * rx * r, sin(a) * ry * r))
	_wc.draw_colored_polygon(poly, col)


# MUD THAT READS AS MUD: wet, rutted, holding water. Two ruts curving through
# it where wheels and boots have gone, little pools sitting in its hollows
# with the sky in them, a wet sheen on the lit side, and a few suction rings.
# One batch, a handful of shapes, and only for patches on screen.
func _draw_mud_detail(pt: Dictionary, base: Color) -> void:
	var b := ShapeBatch.new()
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var sd := float(pt["seed"])
	var rut := Color(base.r * 0.55, base.g * 0.55, base.b * 0.55, 0.7)
	var ridge := Color(minf(base.r * 1.25, 1.0), minf(base.g * 1.22, 1.0), minf(base.b * 1.18, 1.0), 0.45)
	for side: float in [-1.0, 1.0]:
		var prev := Vector2(INF, INF)
		for k in range(7):
			var f := float(k) / 6.0
			var q := mid + Vector2(side * rx * 0.22 + sin(f * PI + sd) * rx * 0.08, lerpf(-ry * 0.82, ry * 0.82, f))
			if prev.x < INF:
				b.line(prev, q, rut, 4.5)
				b.line(prev + Vector2(-2.2, 0.0), q + Vector2(-2.2, 0.0), ridge, 1.2)
			prev = q
	# brown water standing in the hollows: flat, dark, a thin glint of sky on
	# the far edge (round grey discs read as stones)
	for i in range(3):
		var a := sd * 2.1 + float(i) * 2.3
		var pp := mid + Vector2(cos(a) * rx * 0.42, sin(a) * ry * 0.4)
		var pw := 9.0 + fmod(sd * 3.7 + float(i), 1.0) * 9.0
		var pool := PackedVector2Array()
		for k in range(12):
			var t := TAU * float(k) / 12.0
			pool.append(pp + Vector2(cos(t) * pw * (1.0 + 0.15 * sin(t * 3.0 + sd)), sin(t) * pw * 0.45))
		b.polygon(pool, Color(base.r * 0.62, base.g * 0.62, base.b * 0.66, 0.9))
		b.line(pp + Vector2(-pw * 0.5, -pw * 0.22), pp + Vector2(pw * 0.3, -pw * 0.3), Color(0.78, 0.84, 0.88, 0.40), 1.5)
	# the wet sheen on the side the light comes from
	b.circle(mid + Shade.light * rx * 0.35, minf(rx, ry) * 0.36, Color(1.0, 1.0, 1.0, 0.06))
	# suction rings where something sank in and came out again
	for i in range(2):
		var a2 := sd * 5.3 + float(i) * 3.1
		var sp := mid + Vector2(cos(a2) * rx * 0.6, sin(a2) * ry * 0.55)
		b.circle(sp, 4.5, Color(base.r * 0.6, base.g * 0.6, base.b * 0.6, 0.7))
		b.circle(sp, 2.6, base)
	b.flush(_wc)


# Barcelona's street bin, the paperera: a perforated steel basket hung between
# two posts on the axle it tips over to be emptied, a black sack folded over
# its rim. Filled shapes only, so the whole bin stays in the world batch (the
# green drum it replaces drew two arcs, a draw call each).
const PAPERERA_STEEL := Color(0.63, 0.66, 0.68)
const PAPERERA_IRON := Color(0.19, 0.20, 0.22)


func _draw_paperera(bn: Vector2) -> void:
	cast_shadow(_wc, bn, 11.0, 22.0)
	# the posts and the axle between them
	_wc.draw_line(bn + Vector2(-15.5, 0.0), bn + Vector2(15.5, 0.0), PAPERERA_IRON, 3.0)
	for sx: float in [-15.5, 15.5]:
		_wc.draw_circle(bn + Vector2(sx, 0.0), 3.4, PAPERERA_IRON)
		_wc.draw_circle(bn + Vector2(sx - 0.8, -0.8), 1.7, PAPERERA_IRON.lightened(0.30))
	# the basket: its shaded far side, the steel, the rim lit on the upper left
	_wc.draw_circle(bn + Vector2(0.9, 1.1), 12.4, PAPERERA_STEEL.darkened(0.50))
	_wc.draw_circle(bn, 11.8, PAPERERA_STEEL)
	for k in range(4):
		var a := PI * (1.04 + 0.11 * float(k))
		_wc.draw_line(bn + Vector2.from_angle(a) * 11.0, bn + Vector2.from_angle(a + PI * 0.11) * 11.0,
			PAPERERA_STEEL.lightened(0.45), 1.6)
	# the punched holes, showing between the rim and the sack
	for k in range(12):
		_wc.draw_circle(bn + Vector2.from_angle(TAU * float(k) / 12.0 + 0.26) * 9.7, 1.0,
			PAPERERA_STEEL.darkened(0.55))
	# the sack folded over the rim, and the dark it holds
	_wc.draw_circle(bn, 7.8, Color(0.13, 0.14, 0.15))
	_wc.draw_circle(bn + Vector2(-1.4, -1.4), 6.2, Color(0.20, 0.21, 0.23))
	_wc.draw_circle(bn + Vector2(0.8, 1.0), 5.8, Color(0.05, 0.05, 0.06))
	# what is in it: a crushed can and a ball of paper, near the top
	_wc.draw_circle(bn + Vector2(2.6, 2.4), 2.3, Color(0.70, 0.72, 0.70))
	_wc.draw_circle(bn + Vector2(2.0, 1.8), 1.0, Color(0.92, 0.92, 0.88))
	_wc.draw_line(bn + Vector2(-3.4, 2.8), bn + Vector2(-0.6, 4.2), Color(0.78, 0.20, 0.18), 2.4)


# On a Barcelona street the thing a dog marks is a pilona: the knee-high
# cast-iron bollard on every corner, near black, a collar ring under its
# domed head. Seen from above: base, barrel, collar, dome. The rim on the
# lit side keeps it readable on dark and night paving. Marked, a wet stain
# spreads round its foot.
const PILONA_IRON := Color(0.17, 0.16, 0.15)
const PILONA_EDGE := Color(0.07, 0.07, 0.07)


func _draw_pilona(c: Object, p: Vector2, done: bool) -> void:
	if done:
		var mcol := Color(0.30, 0.27, 0.12, 0.30)
		if c is ShapeBatch:
			c.ellipse(p + Vector2(3.0, 5.0), 15.0 * 1.25, 15.0 * 0.8, mcol)
		else:
			c.draw_set_transform(p + Vector2(3.0, 5.0), 0.0, Vector2(1.25, 0.8))
			c.draw_circle(Vector2.ZERO, 15.0, mcol)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	cast_shadow(c, p, 8.0, 24.0)
	# the base it is bolted into the paving with
	c.draw_circle(p + Vector2(0, 2), 10.5, PILONA_EDGE)
	c.draw_circle(p + Vector2(0, 2), 9.0, PILONA_IRON.darkened(0.15))
	# the barrel, then the collar ring under the head
	c.draw_circle(p, 8.0, PILONA_EDGE)
	c.draw_circle(p, 7.0, PILONA_IRON)
	c.draw_circle(p - Shade.SUN * 1.2, 6.4, PILONA_IRON.lightened(0.18))
	# a rim of light on the lit side of the barrel, so it reads on night paving
	var lit := (-Shade.SUN).angle()
	if c is ShapeBatch:
		c.arc(p, 7.4, lit - 1.1, lit + 1.1, 10, Color(0.70, 0.68, 0.62, 0.75), 1.4)
	else:
		c.draw_arc(p, 7.4, lit - 1.1, lit + 1.1, 10, Color(0.70, 0.68, 0.62, 0.75), 1.4)
	c.draw_circle(p, 5.2, PILONA_EDGE)
	# the domed head, lit on one side
	var head := PILONA_IRON.lightened(0.08) if not done else PILONA_IRON.darkened(0.1)
	c.draw_circle(p, 4.6, head)
	c.draw_circle(p - Shade.SUN * 1.3, 2.6, PILONA_IRON.lightened(0.42))
	c.draw_circle(p - Shade.SUN * 2.0, 1.1, Color(0.86, 0.84, 0.80, 0.9))


# In a park the thing a dog marks is a tree stump: sawn flat, its rings
# showing, moss on the shaded side, a fungus bracket. Marked, it darkens.
func _draw_mark_stump(p: Vector2, done: bool) -> void:
	var wet := 0.18 if done else 0.0
	cast_shadow(_wc, p, 11.0, 16.0)
	var bark := Color(0.36, 0.25, 0.17).darkened(wet)
	var wood := Color(0.78, 0.62, 0.42).darkened(wet)
	# the roots spreading into the ground
	for k in range(4):
		var a := 0.6 + float(k) * 1.55
		_wc.draw_line(p, p + Vector2.from_angle(a) * 16.0, bark.darkened(0.15), 5.0)
	_wc.draw_circle(p, 12.0, bark)
	_wc.draw_circle(p, 9.5, wood)
	for r: float in [6.8, 4.2, 1.8]:
		_wc.draw_arc(p, r, 0.0, TAU, 14, wood.darkened(0.16), 1.0)
	# the saw's last cut, a split, moss on the shaded side
	_wc.draw_line(p + Vector2(-2.0, -1.0), p + Vector2(7.0, 4.0), wood.darkened(0.3), 1.2)
	_wc.draw_arc(p + Shade.SUN * 1.5, 11.5, 0.2, 1.9, 8, Color(0.34, 0.48, 0.20).darkened(wet), 3.0)
	_wc.draw_circle(p + Vector2(-11.0, 4.0), 3.2, Color(0.86, 0.68, 0.40).darkened(wet))
	_wc.draw_circle(p + Vector2(-10.5, 3.2), 1.8, Color(0.96, 0.84, 0.58).darkened(wet))


# water on an indoor floor (a mopped spot, a knocked-over bowl): a thin film,
# barely tinted, that shows itself by its sheen and a smoother edge, never by
# a dark lobed body with flecks (that is an outdoor puddle, and on lino it
# read as wet cement)
func _draw_spill(pt: Dictionary) -> void:
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	if pt.get("ice", false):
		# meltwater, on a warm stone floor: a little more body than a mopped film
		draw_patch(_wc, pt, Color(0.66, 0.80, 0.90, 0.46), Color(0.40, 0.52, 0.60, 0.26))
	else:
		draw_patch(_wc, pt, Color(0.80, 0.90, 0.96, 0.30), Color(0.55, 0.66, 0.72, 0.16))
	# the sheen: two soft streaks catching the ceiling lights
	var sd := float(pt["seed"])
	for k in range(2):
		var off := Vector2(-rx * (0.22 - 0.30 * float(k)), -ry * (0.28 - 0.22 * float(k)))
		var a := mid + off + Vector2(-rx * 0.20, ry * 0.06)
		var b := mid + off + Vector2(rx * 0.16, -ry * 0.10)
		_wc.draw_line(a, b, Color(1.0, 1.0, 1.0, 0.55 - 0.2 * float(k)), 3.0 - float(k))
	# a few drops flicked off the mop past the edge
	for i in range(3):
		var ang := sd * 2.3 + float(i) * 2.1
		var dp := mid + Vector2(cos(ang) * rx * 1.25, sin(ang) * ry * 1.25)
		_wc.draw_circle(dp, 2.2 - float(i) * 0.4, Color(0.80, 0.90, 0.96, 0.4))
		_wc.draw_circle(dp + Vector2(-0.6, -0.6), 0.8, Color(1, 1, 1, 0.6))
	if pt.get("ice", false):
		_draw_ice_chips(mid, rx * 0.62, ry * 0.62, sd, 6)


# crushed ice off a fish counter, melting where it fell: pale chips, each with
# its lit corner
func _draw_ice_chips(mid: Vector2, rx: float, ry: float, sd: float, n: int) -> void:
	for i in range(n):
		var a := sd * 1.7 + float(i) * 2.4
		var rr := 0.35 + 0.65 * fmod(float(i) * 0.41 + sd * 0.13, 1.0)
		var ip := mid + Vector2(cos(a) * rx * rr, sin(a) * ry * rr)
		var sz := 2.6 + fmod(float(i) * 1.3 + sd, 2.2)
		_wc.draw_rect(Rect2(ip.x - sz * 0.5, ip.y - sz * 0.5, sz, sz), Color(0.86, 0.93, 0.97, 0.85))
		_wc.draw_rect(Rect2(ip.x - sz * 0.5, ip.y - sz * 0.5, sz * 0.5, sz * 0.5), Color(1, 1, 1, 0.9))


# what lies on the floor in front of a fish counter: a thin slick of brine,
# scales that catch the light, a few chips of ice and one sardine that got
# away. (It was a flat grey-green lobe with dark flecks, which read as moss.)
func _draw_fish_slick(pt: Dictionary) -> void:
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var sd := float(pt["seed"])
	draw_patch(_wc, pt, Color(0.62, 0.74, 0.80, 0.50), Color(0.36, 0.46, 0.52, 0.28))
	# the scales: small silver discs, each with a glint
	for i in range(11):
		var a := sd * 1.3 + float(i) * 2.399
		var rr := 0.18 + 0.72 * fmod(float(i) * 0.618 + sd * 0.21, 1.0)
		var sp := mid + Vector2(cos(a) * rx * rr, sin(a) * ry * rr)
		_wc.draw_circle(sp, 1.9, Color(0.72, 0.78, 0.82, 0.9))
		_wc.draw_circle(sp + Vector2(-0.5, -0.5), 0.8, Color(1, 1, 1, 0.9))
	_draw_ice_chips(mid, rx * 0.8, ry * 0.8, sd + 1.0, 4)
	# the sardine: blue-grey back, silver flank, forked tail, one eye
	var dir := Vector2.from_angle(sd * 2.1)
	var side := dir.orthogonal()
	var fp := mid + Vector2(cos(sd * 3.3) * rx * 0.3, sin(sd * 3.3) * ry * 0.3)
	_wc.draw_colored_polygon(PackedVector2Array([fp - dir * 6.0, fp - dir * 10.5 + side * 3.2,
		fp - dir * 9.0, fp - dir * 10.5 - side * 3.2]), Color(0.36, 0.44, 0.52))
	_wc.draw_colored_polygon(PackedVector2Array([fp + dir * 8.0, fp + dir * 3.0 + side * 3.0,
		fp - dir * 4.0 + side * 2.2, fp - dir * 7.0, fp - dir * 4.0 - side * 2.2,
		fp + dir * 3.0 - side * 3.0]), Color(0.38, 0.47, 0.56))
	_wc.draw_colored_polygon(PackedVector2Array([fp + dir * 7.4 + side * 0.4, fp + dir * 3.0 + side * 2.9,
		fp - dir * 4.0 + side * 2.1, fp - dir * 6.6 + side * 0.3]), Color(0.80, 0.85, 0.88))
	_wc.draw_circle(fp + dir * 5.4 + side * 0.9, 1.0, Color(0.08, 0.08, 0.10))


func draw_patch(c: Object, pt: Dictionary, col: Color,
		rim := Color(0, 0, 0, 0)) -> void:
	var mid := patch_centre(pt)
	var rx := float(pt["rx"])
	var ry := float(pt["ry"])
	var n := _patch_lobes(rx, ry)
	var poly := PackedVector2Array()
	for i in range(n):
		var a := TAU * float(i) / float(n)
		var r := _patch_wobble(pt, a)
		poly.append(mid + Vector2(cos(a) * rx * r, sin(a) * ry * r))
	if rim.a > 0.0:
		# a darker wet ring just outside, which is what makes a puddle read as
		# a dip in the ground rather than a sticker on top of it
		var out := PackedVector2Array()
		for i in range(poly.size()):
			out.append(mid + (poly[i] - mid) * 1.10)
		c.draw_colored_polygon(out, rim)
	c.draw_colored_polygon(poly, col)


func zone_has_point(z: Dictionary, p: Vector2) -> bool:
	# a substance zone is either a plain rectangle or a band that follows the
	# path. Asking here rather than at each call site is what stops the two
	# from drifting apart the way the old surface bools did.
	if z.has("patch"):
		return patch_has_point(z["patch"] as Dictionary, p)
	if z.has("band"):
		return band_has_point(z["band"] as Dictionary, p)
	return (z["rect"] as Rect2).has_point(p)


func band_x(band: Dictionary, y: float) -> Vector2:
	# the band's left and right edge at this point down the level
	var e := walk_edges(y)
	var w: float = e.y - e.x
	return Vector2(e.x + w * float(band["lo"]), e.x + w * float(band["hi"]))


func band_has_point(band: Dictionary, p: Vector2) -> bool:
	var top: float = float(band["y"])
	if p.y < top or p.y > top + float(band["h"]):
		return false
	var x := band_x(band, p.y)
	return p.x >= x.x and p.x <= x.y


func band_bounds(band: Dictionary) -> Rect2:
	# a coarse rectangle around the whole band, for the cheap early-out tests
	# and for the code that still only speaks Rect2
	var top: float = float(band["y"])
	var h: float = float(band["h"])
	var a := band_x(band, top)
	var b := band_x(band, top + h * 0.5)
	var c := band_x(band, top + h)
	var lo: float = minf(a.x, minf(b.x, c.x))
	var hi: float = maxf(a.y, maxf(b.y, c.y))
	return Rect2(lo, top, hi - lo, h)


func draw_band(c: Object, band: Dictionary, col: Color, step := 40.0) -> void:
	# the same ribbon trick the pavement uses, so a patch follows the bend it
	# is lying on instead of hanging off the side of it
	var top: float = float(band["y"])
	var bot: float = top + float(band["h"])
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var y := top
	while true:
		var yy: float = minf(y, bot)
		var x := band_x(band, yy)
		left.append(Vector2(x.x, yy))
		right.append(Vector2(x.y, yy))
		if yy >= bot:
			break
		y += step
	var poly := PackedVector2Array(left)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	c.draw_colored_polygon(poly, col)


# The strips either side of the walk on a built walk: grass, or a sidewalk
# with its paving joints, from the paving edge out to the building line.
# Sampled down the visible stretch, so they follow the path where it bends.
func _draw_strips(vt: float, vb: float, grass: Color) -> void:
	var y0 := maxf(vt - 60.0, GATE_Y - 40.0)
	var y1 := minf(vb + 60.0, START_Y + 560.0)
	for side: float in [-1.0, 1.0]:
		var kind := strip_kind_l if side < 0.0 else strip_kind_r
		if kind == "none":
			continue
		var col := grass if kind == "grass" else (COL_ROAD if kind == "road" else STRIP_SIDEWALK)
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		var y := y0
		while true:
			var yy := minf(y, y1)
			var e := walk_edges(yy)
			var f := frontage(yy)
			inner.append(Vector2(e.x if side < 0.0 else e.y, yy))
			outer.append(Vector2(f.x if side < 0.0 else f.y, yy))
			if yy >= y1:
				break
			# on a grid fixed in the world, as the walk ribbon's samples
			y = (floorf(y / 40.0) + 1.0) * 40.0
		var poly := PackedVector2Array(inner)
		for i in range(outer.size() - 1, -1, -1):
			poly.append(outer[i])
		_wc.draw_colored_polygon(poly, col)
		if kind == "road":
			# a traffic lane with a narrow pavement along the building fronts:
			# the dashes down the lane, the kerb both sides of it
			var pave := PackedVector2Array()
			var lane_kerb := PackedVector2Array()
			for i in range(outer.size()):
				lane_kerb.append(outer[i] - Vector2(side * ROAD_PAVEMENT, 0.0))
			for q in lane_kerb:
				pave.append(q)
			for i in range(outer.size() - 1, -1, -1):
				pave.append(outer[i])
			_wc.draw_colored_polygon(pave, STRIP_SIDEWALK)
			for i in range(inner.size() - 1):
				_wc.draw_line(inner[i], inner[i + 1], STRIP_KERB, 3.0)
				_wc.draw_line(lane_kerb[i], lane_kerb[i + 1], STRIP_KERB, 3.0)
			var dy := floorf(y0 / 70.0) * 70.0
			while dy < y1:
				var mid := (walk_edges(dy).x + frontage(dy).x + ROAD_PAVEMENT) * 0.5 if side < 0.0 \
					else (walk_edges(dy).y + frontage(dy).y - ROAD_PAVEMENT) * 0.5
				_wc.draw_line(Vector2(mid, dy), Vector2(mid, dy + 30.0), COL_STRIPE, 2.0)
				dy += 70.0
		if kind == "sidewalk":
			# paving joints across the sidewalk, every slab
			var jy := floorf(y0 / 48.0) * 48.0
			while jy < y1:
				var e2 := walk_edges(jy)
				var f2 := frontage(jy)
				var a := Vector2(e2.x if side < 0.0 else e2.y, jy)
				var b := Vector2(f2.x if side < 0.0 else f2.y, jy)
				_wc.draw_line(a, b, STRIP_JOINT, 1.5)
				jy += 48.0
			# the kerb along the paving edge
			for i in range(inner.size() - 1):
				_wc.draw_line(inner[i], inner[i + 1], STRIP_KERB, 3.0)


func _on_grass_strip(p: Vector2) -> bool:
	if not built:
		return true
	var e := walk_edges(p.y)
	if p.x >= e.x and p.x <= e.y:
		return false
	var kind := strip_kind_l if p.x < e.x else strip_kind_r
	var f := frontage(p.y)
	return kind == "grass" and p.x > f.x and p.x < f.y


func _draw_walk_ribbon(vt: float, vb: float, bottom: float, col: Color) -> void:
	# The pavement as a ribbon following the corridor, for a level whose path
	# bends. Sampled ONLY down the visible range: a walk is five thousand
	# pixels long and re-tracing all of it every frame is exactly the sort of
	# thing that turns a smooth walk choppy.
	#
	# The straight case never comes here (see the caller) so nothing pays for
	# this until a level actually uses it. The slab texture is left off a
	# curved path on purpose for now - _draw_paving rules its slabs between
	# the straight sw_l/sw_r and would overhang a bend.
	var top: float = maxf(GATE_Y - 40.0, vt - 80.0)
	var bot: float = minf(bottom, vb + 80.0)
	if bot <= top:
		return
	const STEP := 48.0
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var y := top
	while y < bot + STEP:
		var yy: float = minf(y, bot)
		var e := walk_edges(yy)
		left.append(Vector2(e.x, yy))
		right.append(Vector2(e.y, yy))
		if yy >= bot:
			break
		# every sample after the first on a grid fixed in the world: sampled
		# from the camera, the chords across a bend moved with every pixel of
		# scrolling, and the edge shimmered (the first and last are off view)
		y = (floorf(y / STEP) + 1.0) * STEP
	# one polygon: down the left edge and back up the right
	var poly := PackedVector2Array(left)
	for i in range(right.size() - 1, -1, -1):
		poly.append(right[i])
	_wc.draw_colored_polygon(poly, col)
	if walk_mod != null and walk_mod.has_method("draw_path_edges"):
		walk_mod.draw_path_edges(self, left, right, col)
		return
	# the kerbs, following the same two edges the surface test uses; a dot at
	# every joint where the line turns, so the segments meet without a notch
	for pts: PackedVector2Array in [left, right]:
		for i in range(pts.size() - 1):
			_wc.draw_line(pts[i], pts[i + 1], COL_SEAM, 3.0)
			if i > 0 and absf((pts[i] - pts[i - 1]).normalized().cross((pts[i + 1] - pts[i]).normalized())) > 0.01:
				_wc.draw_circle(pts[i], 1.5, COL_SEAM)


# A forest trail has no kerb: it frays into the floor. A darker trodden band
# just inside each edge, clods of loose dirt spilling outward, and now and
# then a root running across the edge. Everything is placed on a grid fixed
# in the world (never on the camera-relative samples the ribbon uses, which
# moved with every pixel of scrolling and re-rolled the whole edge), so the
# same trail frays the same way every frame. Clods are hexagons, not circles:
# one batch, a few hundred triangles at a typical view.
const TRAIL_FRAY_STEP := 48.0


# One Collserola Natural Park trail marker post (fita de sender) with PR blazes
static func _draw_trail_waymarker(b: ShapeBatch, p: Vector2, out: float) -> void:
	b.rect(Rect2(p + Shade.light * 4.0 - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.25))
	b.rect(Rect2(p - Vector2(4.5, 4.5), Vector2(9.0, 9.0)), Color(0.44, 0.32, 0.20))
	b.rect(Rect2(p - Vector2(3.5, 3.5), Vector2(7.0, 7.0)), Color(0.56, 0.42, 0.26))
	b.line(p - Vector2(3.5, 3.5), p + Vector2(3.5, -3.5), Color(0.72, 0.58, 0.38), 1.5)
	var sx := p.x - out * 1.5
	b.rect(Rect2(sx - 3.0, p.y - 1.5, 6.0, 2.0), Color(0.94, 0.94, 0.96))
	b.rect(Rect2(sx - 3.0, p.y + 1.0, 6.0, 2.0), Color(0.24, 0.58, 0.28))


# Where the buildings start at this point down the walk: x = left building
# line, y = right. Follows the path where it bends. Only meaningful when built.
func frontage(y: float) -> Vector2:
	var e := walk_edges(y)
	return Vector2(e.x - strip_l, e.y + strip_r)


func walk_edges(y: float) -> Vector2:
	if detour_active:
		return Walks.of("oldtown").walk_edges(self, y)
	# (left_x, right_x) of the walkable path at this point down the level.
	# The single source of truth for where the path IS - the pavement is drawn
	# from it, the surface under her paws is decided by it, and props are
	# fitted to it, so a bend moves all three together.
	return EdgePath.edges(edge_nodes, y, walk_cx, walk_half)


func surface_at(p: Vector2) -> int:
	if detour_active:
		return Surfaces.S.SAND if detour_kind == "somni" else Surfaces.S.TILE
	# The one place that decides what the ground is. Everything that cares -
	# how fast she goes, how well she can turn, how far she can smell - asks
	# this and then asks surfaces.gd, rather than each re-deriving it from a
	# different bit of geometry the way the old bools did.
	for w: Rect2 in water:
		if water_has_point(w, p):
			return Surfaces.S.WATER
	for pt: Dictionary in patches:
		if patch_has_point(pt, p):
			match String(pt["kind"]):
				"mud": return Surfaces.S.MUD
				"tile": return Surfaces.S.TILE
				# a mess to carry around, not ground that slows you
				"paint", "fish", "oil", "confetti", "icecream", "puddle": continue
				_: return Surfaces.S.SAND
	if walk_surface:
		var ws: int = walk_mod.surface(self, p)
		if ws >= 0:
			return ws
	for sz in substance_zones:
		if bool(sz.get("slow", false)) and zone_has_point(sz, p):
			return Surfaces.S.SAND
	var e := walk_edges(p.y)
	if p.x >= e.x and p.x <= e.y:
		return Surfaces.S.PAVEMENT
	# the carriageway and its shoulder are hard ground, not verge. Checked
	# after the walkway so the wider levels, whose pavement reaches across
	# this band, still read as pavement.
	# Only La Rambla has the bike lane; the other walks built on its
	# cross-section have their own strips now (#65).
	if lvl == "street" and p.x >= BLANE_L - 10.0 and p.x <= SHOULDER_R:
		return Surfaces.S.PAVEMENT
	# a sidewalk strip is paving; a grass strip falls through to grass. Only
	# along the walk: the off-leash area past the gate keeps its own ground.
	if built and p.y > GATE_Y:
		var kind := strip_kind_l if p.x < e.x else strip_kind_r
		if kind != "grass":
			return Surfaces.S.PAVEMENT
	# anything else is the green either side, which is now somewhere worth
	# being rather than merely somewhere allowed
	return Surfaces.S.GRASS


# how long a pressed footprint takes to fill back in (s), and how many are kept
const DENT_LIFE := 40.0
const DENT_MAX := 240


func _takes_prints(p: Vector2) -> bool:
	if Game.weather == "snow" and p.y > GATE_Y and not Roofs.indoors(self, p):
		return true
	if walk_mod != null and walk_mod.has_method("takes_prints"):
		return walk_mod.takes_prints(self, p)
	# a sandpit, wet cement, mud: soft ground takes a print anywhere
	var soft := surface_at(p)
	return soft == Surfaces.S.SAND or soft == Surfaces.S.MUD


func _ground_marks() -> void:
	var dp: Vector2 = dog.global_position
	var s: int = dog.surface
	var speed: float = dog.velocity.length()
	# stepping into water: a ring, whatever the speed
	if s == Surfaces.S.WATER and mark_surface != Surfaces.S.WATER and mark_surface != -1:
		_add_mark({"kind": "ring", "pos": dp, "t": elapsed})
	# into mud at a run: a squelch; into grass, a rustle; onto sand, grit.
	# Quiet, and not more than one a second between them
	if s != mark_surface and mark_surface != -1 and speed > 80.0 and elapsed >= squelch_t:
		match s:
			Surfaces.S.MUD:
				squelch_t = elapsed + 1.0
				Sfx.play("squelch", 1.0, -12.0)
			Surfaces.S.GRASS:
				squelch_t = elapsed + 1.0
				Sfx.play("rustle", 1.0, -18.0)
			Surfaces.S.SAND:
				squelch_t = elapsed + 1.0
				Sfx.play("grit", 1.0, -16.0)
	mark_surface = s
	if speed < 70.0:
		return
	var gap := 22.0 if s == Surfaces.S.GRASS else 18.0
	if mark_last.x < INF and mark_last.distance_to(dp) < gap:
		return
	mark_last = dp
	var ang: float = dog.velocity.angle()
	match s:
		Surfaces.S.GRASS:
			_add_mark({"kind": "flat", "pos": dp, "t": elapsed, "ang": ang})
		Surfaces.S.MUD:
			if speed > 140.0:
				_add_mark({"kind": "splat", "pos": dp, "t": elapsed, "ang": ang})
		Surfaces.S.SAND:
			if speed > 120.0:
				_add_mark({"kind": "grains", "pos": dp, "t": elapsed, "ang": ang})
		Surfaces.S.WATER:
			_add_mark({"kind": "ring", "pos": dp, "t": elapsed})
			if speed > 160.0:
				_add_mark({"kind": "spray", "pos": dp, "t": elapsed, "ang": ang})


func _add_mark(m: Dictionary) -> void:
	ground_marks.append(m)
	while ground_marks.size() > MARKS_MAX:
		ground_marks.remove_at(0)


func _draw_ground_marks(vt: float, vb: float) -> void:
	if ground_marks.is_empty():
		return
	var b := ShapeBatch.new()
	if _wc != null:
		b.lod = _wc.lod
	var i := 0
	while i < ground_marks.size():
		var m: Dictionary = ground_marks[i]
		var age := elapsed - float(m["t"])
		var life: float = FLAT_LIFE if m["kind"] == "flat" else (RING_LIFE if m["kind"] == "ring" else (SPRAY_LIFE if m["kind"] == "spray" else SPLAT_LIFE))
		if age > life:
			ground_marks.remove_at(i)
			continue
		i += 1
		var p: Vector2 = m["pos"]
		if p.y < vt - 30.0 or p.y > vb + 30.0:
			continue
		var f := 1.0 - age / life
		match String(m["kind"]):
			"flat":
				# two lighter streaks where the blades are pressed flat
				var fwd := Vector2.from_angle(float(m["ang"]))
				var sd := fwd.orthogonal() * 4.0
				for k: float in [-1.0, 1.0]:
					b.line(p + sd * k - fwd * 5.0, p + sd * k + fwd * 5.0, Color(0.70, 0.80, 0.52, 0.30 * f), 3.0)
			"splat":
				# drops thrown out sideways and behind
				var fwd2 := Vector2.from_angle(float(m["ang"]))
				var sd2 := fwd2.orthogonal()
				var spread := 6.0 + (1.0 - f) * 10.0
				for k in range(3):
					var o := sd2 * (float(k) - 1.0) * spread - fwd2 * (4.0 + float(k) * 2.0)
					b.circle(p + o, 2.4, Color(0.30, 0.22, 0.14, 0.8 * f))
			"grains":
				# sand kicked up behind her: no purchase
				var fwd3 := Vector2.from_angle(float(m["ang"]))
				var sd3 := fwd3.orthogonal()
				var fly := 4.0 + (1.0 - f) * 14.0
				for k in range(4):
					var o3 := -fwd3 * (fly + float(k) * 2.5) + sd3 * (float(k) - 1.5) * 3.0 * (1.0 + (1.0 - f))
					b.circle(p + o3, 1.5, Color(0.86, 0.76, 0.54, 0.85 * f))
			"ring":
				var r := 6.0 + (1.0 - f) * 26.0
				var pts := 18
				var prev := p + Vector2(r, 0.0)
				for k in range(1, pts + 1):
					var q := p + Vector2.from_angle(TAU * float(k) / float(pts)) * r
					b.line(prev, q, Color(0.90, 0.95, 1.0, 0.5 * f), 2.0)
					prev = q
			"spray":
				# small water droplets kicked up sideways and behind at a run
				var fwd4 := Vector2.from_angle(float(m["ang"]))
				var sd4 := fwd4.orthogonal()
				var spread4 := 6.0 + (1.0 - f) * 12.0
				for k in range(3):
					var o4 := sd4 * (float(k) - 1.0) * spread4 - fwd4 * (4.0 + float(k) * 2.0)
					b.circle(p + o4, 1.8, Color(0.85, 0.94, 1.0, 0.65 * f))
	b.flush(_wc)


func _press_dents() -> void:
	if _takes_prints(dog.global_position) and dent_last_dog.distance_to(dog.global_position) > 20.0:
		dent_last_dog = dog.global_position
		var side: Vector2 = dog.facing.orthogonal() * (4.5 if dents.size() % 2 == 0 else -4.5)
		dents.append({"pos": dog.global_position + side, "t": elapsed, "ang": dog.facing.angle()})
	if _takes_prints(human.global_position) and dent_last_human.distance_to(human.global_position) > 32.0:
		dent_last_human = human.global_position
		var hside: Vector2 = human.face_dir.orthogonal() * (7.0 if dents.size() % 2 == 0 else -7.0)
		dents.append({"pos": human.global_position + hside, "t": elapsed, "ang": human.face_dir.angle(), "boot": true})
	elif human.wading and maxf(human.velocity.length(), human.presentation_speed) > 15.0 and dent_last_human.distance_to(human.global_position) > 32.0:
		dent_last_human = human.global_position
		_add_mark({"kind": "ring", "pos": human.global_position + Vector2(0.0, 4.0), "t": elapsed})
	while dents.size() > DENT_MAX or (not dents.is_empty() and elapsed - float(dents[0]["t"]) > DENT_LIFE):
		dents.remove_at(0)


func _offpath(delta: float) -> void:
	# the dog may roam, but an undistracted owner has opinions: after a
	# few seconds off the walk they tut and reel the leash in a notch
	dog.surface = surface_at(dog.global_position)
	# kept in step for the code that still asks the old question directly
	# (the dog's own drawing, the wading owner, the splash at the edge)
	dog.sand_slow = dog.surface == Surfaces.S.SAND or dog.surface == Surfaces.S.MUD
	# stand in something and it comes with you (in the air, nothing does)
	for sz in substance_zones:
		if dog.is_airborne():
			break
		if zone_has_point(sz, dog.global_position):
			paw_kind = String(sz.kind)
			var sd: Dictionary = SUBSTANCES[paw_kind]
			var muck_mult: float = dog.muck_mult() if dog != null else 1.0
			wet_paws = float(sd.life) * muck_mult
			break
	# ...and a swim takes it all straight back off. True of dogs, the only way
	# to undo a substance, and the thing that makes water a trade rather than
	# purely a slow patch you have to cross
	if bool(Surfaces.feel(dog.surface)["washes"]) and wet_paws > 0.0:
		wet_paws = 0.0
		paw_kind = ""
	wet_paws = maxf(0.0, wet_paws - delta)
	if wet_paws > 0.0 and paw_last.distance_to(dog.global_position) > 26.0:
		paw_last = dog.global_position
		var side: Vector2 = dog.facing.orthogonal() * (5.0 if paw_prints.size() % 2 == 0 else -5.0)
		paw_prints.append({"pos": dog.global_position + side, "kind": paw_kind})
		if paw_prints.size() > 90:
			paw_prints.remove_at(0)
	# THE OWNER'S BOOTS. He is not exempt from the pavement, and a man who
	# has walked through wet cement while reading his phone leaves a trail
	# of it behind him. Strides are longer than hers and set wider apart.
	for sz in substance_zones:
		if zone_has_point(sz, human.global_position):
			boot_kind = String(sz.kind)
			wet_boots = float((SUBSTANCES[boot_kind] as Dictionary)["life"])
			break
	if wet_boots > 0.0:
		# he wades through the pond and it comes off him too
		var hf: Dictionary = Surfaces.feel(surface_at(human.global_position))
		if bool(hf["washes"]):
			wet_boots = 0.0
	wet_boots = maxf(0.0, wet_boots - delta)
	if wet_boots > 0.0 and boot_last.distance_to(human.global_position) > 38.0:
		boot_last = human.global_position
		var bside: Vector2 = human.face_dir.orthogonal() * (8.0 if paw_prints.size() % 2 == 0 else -8.0)
		paw_prints.append({"pos": human.global_position + bside, "kind": boot_kind,
			"boot": true, "ang": human.face_dir.angle()})
		if paw_prints.size() > 90:
			paw_prints.remove_at(0)
	_press_dents()
	_ground_marks()
	# ...and so does your human, the moment you lean on their nice trousers
	var is_bruna: bool = dog != null and dog._dog_breed() == "gos d'atura"
	var smudge_dist := 30.0 if is_bruna else 26.0
	if wet_paws > 0.0 and dog.global_position.distance_to(human.global_position) < smudge_dist and smudge_cd <= 0.0:
		smudge_cd = 1.1
		var sdd: Dictionary = SUBSTANCES[paw_kind]
		owner_smudges.append({
			"off": (dog.global_position - human.global_position).limit_length(15.0),
			"kind": paw_kind,
		})
		if owner_smudges.size() > 10:
			owner_smudges.remove_at(0)
		smudges_left += 1
		var bonus_bones := 3 if is_bruna else 2
		bones += bonus_bones
		Sfx.play("snack", 0.8)
		combo.add("MESSY", 4 if is_bruna else 3)
		float_text(human.global_position + Vector2(0, -34), I18n.of_english(String(sdd.quip)) + (" +%d" % bonus_bones), Color(sdd.col).lightened(0.35))
	smudge_cd = maxf(0.0, smudge_cd - delta)
	var off: bool = dog.global_position.x < tut_l or dog.global_position.x > tut_r
	if off and human.is_available_for_chore() and not human.is_fallen():
		offpath_t += delta
		if offpath_t > 3.0:
			offpath_t = 0.0
			human.show_nag()
			# said first, hauled a moment later, like every owner event
			nag_haul_t = NAG_WARN
	else:
		offpath_t = maxf(0.0, offpath_t - delta)
	if nag_haul_t > 0.0:
		nag_haul_t -= delta
		if nag_haul_t <= 0.0:
			set_leash_target(180.0, true)


func _tick_vault(delta: float) -> void:
	# THE LEASH-VAULT. The rope is already the best thing in the game, so it
	# should be a way to MOVE, not only a way to be held back. Catch the
	# leash on a pole and keep running and the rope becomes a pivot: she
	# carves a fast arc around it and slingshots out along the tangent.
	# It steers her velocity rather than teleporting her, so the verlet rope
	# stays the source of truth and holds the radius honestly.
	vault_cd = maxf(0.0, vault_cd - delta)
	last_swing_t = maxf(0.0, last_swing_t - delta)
	if last_swing_t <= 0.0:
		last_swing.clear()
	var covered := dog.global_position.distance_to(vault_last_pos) if vault_last_pos.x < INF else 0.0
	vault_last_pos = dog.global_position
	_tick_needle(delta)
	var pole: Vector2 = leash.contact_pole
	var wrapped: bool = pole.x < INF and leash.static_contacts > 0 and leash.contact_static
	# a boss's legs hold the leash, but they are his, not a pole to swing
	# round: no POLE SWING off El Mamut or El Gat
	if wrapped and _is_boss_leg(pole):
		wrapped = false
	if wrapped and lvl == "port" and not port_bollard_wrapped:
		if pole in Walks.of("port").BOLLARDS:
			port_bollard_wrapped = true
	if wrapped and lvl == "reial" and not reial_gaudi_wrapped:
		if pole in Walks.of("reial").GAUDI_POSTS:
			reial_gaudi_wrapped = true
			feed.say(I18n.t("w_gaudi_slingshot"), EventFeed.Tone.GOOD)
	if wrapped and lvl == "carmel" and not carmel_cannon_wrapped:
		if pole in [Walks.of("carmel").CANNON_1, Walks.of("carmel").CANNON_2, Walks.of("carmel").CANNON_3]:
			carmel_cannon_wrapped = true
			feed.say(I18n.t("w_cannon_battery_slingshot"), EventFeed.Tone.GOOD)
	if vault_t > 0.0:
		# held zoomies keep the swing going, up to its cap
		var held: bool = dog.turbo_active and vault_elapsed < VAULT_MAX_T
		vault_t -= delta * (VAULT_HELD if held else 1.0)
		vault_elapsed += delta
		vault_speed_sum += dog.velocity.length() * delta
		if not wrapped or dog.velocity.length() < 90.0 or dog.is_tumbling():
			_end_vault()
			return
		var tan := SwingMath.vault_tangent(pole, dog.global_position, dog.velocity)
		# hold her speed up and keep her pointed along the arc: this is the
		# carve. The rope itself stops her flying off the radius.
		var speed: float = maxf(dog.velocity.length(), VAULT_MIN_SPEED)
		dog.velocity = tan * minf(speed * 1.03, VAULT_MAX_SPEED)
		vault_arc += absf(dog.velocity.length() * delta / maxf(dog.global_position.distance_to(pole), 1.0))
		if vault_t <= 0.0:
			_end_vault()
		return
	if vault_cd > 0.0 or not wrapped or dog.is_tumbling() or teeter.active or grind.active:
		return
	# the zoomies say she means it: a wrap at a trot is just a wrap
	if not dog.turbo_active:
		if leash.taut and dog.velocity.length() >= VAULT_TRIGGER_SPEED:
			tip("swing")
			# mid-dare, say so out loud: this is the swing she is after
			if challenge.active and dare_nag_t <= 0.0:
				dare_nag_t = DARE_NAG_S
				feed.say(Prompts.fill(I18n.t("w_hold_to_swing")), EventFeed.Tone.LOUD)
		return
	# THE FLING HAS RIGHT OF WAY.
	#
	# These two moves are opposites and they were fighting over the same rope.
	# The vault steers her velocity along the arc, which is precisely the input
	# the whirl needs her to keep NOT doing - so a vault firing mid-wind-up
	# stole the fling, and the fling stole the vault back. They read as one
	# mechanic misbehaving rather than two.
	#
	# So the rope decides, by how wound the OWNER's end is: a clean single
	# wrap is a vault, and once his end is properly wound the vault stands
	# aside and lets the tetherball happen. Which also makes the vault the
	# set-up move - carve two arcs around a pole and you have wound him up
	# for the fling yourself.
	if human.is_whirling() or whirl_arm > 0.0:
		return
	if absf(leash.human_end_winding()) > 1.2:
		return
	# one vault per approach: she has to actually leave a pole before it will
	# give her another swing
	if vault_done_pole.x < INF:
		if dog.global_position.distance_to(vault_done_pole) > 210.0:
			vault_done_pole = Vector2(INF, INF)
		elif pole.distance_to(vault_done_pole) < 24.0:
			return
	# needs real pace and a rope under tension - a gentle wrap is not a vault
	var r := dog.global_position.distance_to(pole)
	if dog.velocity.length() < VAULT_TRIGGER_SPEED or r < 18.0 or r > 190.0:
		return
	if covered < VAULT_MOVING * delta:
		return
	if not leash.taut:
		return
	vault_t = 0.85
	vault_arc = 0.0
	vault_elapsed = 0.0
	vault_speed_sum = 0.0
	vault_pole = pole
	vault_recent = 2.6
	Sfx.play("fling", 1.2, -8.0)
	feed.say(I18n.t("w_pole_swing"), EventFeed.Tone.LOUD)


# a pole that is one of a boss's legs
func _is_boss_leg(p: Vector2) -> bool:
	if mamut != null:
		for lp: Vector2 in mamut.leg_poles:
			if lp.distance_to(p) < 1.0:
				return true
	if lleona != null:
		for lp: Vector2 in lleona.leg_poles:
			if lp.distance_to(p) < 1.0:
				return true
	if lleons != null:
		for lp: Vector2 in lleons.leg_poles:
			if lp.distance_to(p) < 1.0:
				return true
	if boss_gat != null:
		for lp: Vector2 in boss_gat.leg_poles:
			if lp.distance_to(p) < 1.0:
				return true
	if drac != null:
		for lp: Vector2 in drac.leg_poles:
			if lp.distance_to(p) < 1.0:
				return true
	return false


func _end_vault() -> void:
	if vault_t <= 0.0 and vault_arc <= 0.0:
		return
	vault_t = 0.0
	vault_cd = 0.7
	vault_done_pole = vault_pole
	# the payoff: a launch along the exit tangent, scaled by how much arc she
	# actually carved, so a committed swing throws her further than a clip
	var turns: float = vault_arc / TAU
	if turns > 0.12:
		var s := SwingMath.sense(vault_pole, dog.global_position, dog.velocity)
		var tan := SwingMath.vault_tangent(vault_pole, dog.global_position, dog.velocity)
		dog.velocity = tan * VAULT_LAUNCH
		if dog.has_method("trigger_launch_stretch"):
			dog.trigger_launch_stretch(tan, 0.28)
		# paid for the turns and for the pace she carried round them
		var pace: float = vault_speed_sum / maxf(vault_elapsed, 0.01)
		var pay: float = clampf(pace / VAULT_MIN_SPEED, 1.0, VAULT_SPEED_PAY)
		var pts := int(round((14.0 + turns * 50.0) * pay))
		bones += int(pts / 4)
		vaults_landed += 1
		combo.add("POLE SWING", pts)
		Sfx.play("star", 1.15)
		if SwingMath.is_figure_eight(last_swing, vault_pole, s, FIG8_APART):
			bones += 8
			combo.add("FIGURE EIGHT", FIG8_PTS)
			feed.say(I18n.t("w_figure_eight") % FIG8_PTS, EventFeed.Tone.LOUD)
			last_swing.clear()
		else:
			feed.say(I18n.t("w_pole_swing_2") % pts, EventFeed.Tone.LOUD)
			last_swing = {"pole": vault_pole, "sense": s}
			last_swing_t = FIG8_WINDOW
		_slowmo()
		_update_hud()
	vault_arc = 0.0


# THREAD THE NEEDLE: a dash between two people walking close together. Not
# an owner and their own dog - between those is their leash, and that is a
# tangle, not a trick - so each pair's two share an id.
func _tick_needle(delta: float) -> void:
	needle_cd = maxf(0.0, needle_cd - delta)
	var p1: Vector2 = dog.global_position
	var p0: Vector2 = needle_prev
	needle_prev = p1
	if p0.x == INF or needle_cd > 0.0 or dog.is_tumbling() or grind.active:
		return
	if dog.velocity.length() < NEEDLE_SPEED:
		return
	_needle_people.clear()
	_needle_owner.clear()
	var near: float = NEEDLE_GAP.y + 30.0
	var id := 0
	for tw: Node2D in get_tree().get_nodes_in_group("tourists"):
		id += 1
		if tw.global_position.distance_to(p1) < near:
			_needle_people.append(tw.global_position)
			_needle_owner.append(id)
	for pr: Node2D in get_tree().get_nodes_in_group("pairs"):
		id += 1
		for who in [pr.get("npc_owner"), pr.get("npc_dog")]:
			if who is Node2D and is_instance_valid(who) and (who as Node2D).global_position.distance_to(p1) < near:
				_needle_people.append((who as Node2D).global_position)
				_needle_owner.append(id)
	var n := _needle_people.size()
	for i in range(n):
		for j in range(i + 1, n):
			if _needle_owner[i] == _needle_owner[j]:
				continue
			if SwingMath.crosses_gap(p0, p1, _needle_people[i], _needle_people[j], NEEDLE_GAP.x, NEEDLE_GAP.y):
				needle_cd = NEEDLE_CD
				needles_done += 1
				bones += 3
				combo.add("THREAD THE NEEDLE", NEEDLE_PTS)
				Sfx.play("star", 1.3, -6.0)
				feed.say(I18n.t("w_thread_the_needle"), EventFeed.Tone.LOUD)
				return


func tut_hold_point(i: int) -> Vector2:
	return TutorialSteps.hold_point(self, i)


func _tick_tutorial(delta: float) -> void:
	TutorialSteps.tick(self, delta)


func _tut_advance(earned: bool) -> void:
	TutorialSteps.advance(self, earned)


func _update_tut_card() -> void:
	TutorialSteps.update_card(self)


# the lesson up wants your human waiting but not braced (systems/tutorial.gd)
func tut_loose() -> bool:
	return tutorial_mode and bool(TutorialSteps.step(tut_step).get("loose", false))


# the yard's kid offers dares only once the dare lesson is up
func tut_dares_open() -> bool:
	return TutorialSteps.dares_open(self)


# whether a dare may be offered at all: in the tutorial once its lesson is up,
# on a walk once the player has a few behind them (Game.OPENS_AFTER)
func dares_open() -> bool:
	return tut_dares_open() if tutorial_mode else Game.has_opened("dares")


func on_rival_snatch(at: Vector2, what: String) -> void:
	mood.bump(Mood.M.BARKY, 0.45)
	# he has your things. This is a provocation, not a punishment: the combo
	# survives, and you can have it straight back if you go and get it.
	shake_t = maxf(shake_t, 0.3)
	Sfx.play("bark_bruna", 1.0, -5.0)
	var label := I18n.t("w_my_ball") if what == "ball" else I18n.t("w_my_bone")
	float_text(at + Vector2(0, -30), label + " " + I18n.t("w_bark_at_him"), Color(1, 0.7, 0.6))
	_update_hud()


func on_rival_drop(at: Vector2, what: String, msg: String, earned: bool, prop: Dictionary = {}) -> void:
	if what == "":
		return
	if what == "ball" and phase == "freedom" and not romp_done and not is_instance_valid(ball):
		# whatever became of that one, your human has another
		_spawn_romp_ball()
		float_text(human.global_position + Vector2(0, -34), I18n.t("w_here_another_one"), Color(1, 0.92, 0.8), POP_SAY)
	if not earned:
		# he wandered off with it. You get nothing, because you did nothing -
		# and the bone stays gone, so a thief who is ignored actually costs
		# you something.
		float_text(at + Vector2(0, -28), msg, Color(0.85, 0.8, 0.75), POP_SAY)
		return
	# recovered: worth more than the thing was, because taking it back off
	# him is the better story
	var reward := 9 if what == "bone" else 7
	bones += reward
	rivals_beaten += 1
	Sfx.play("star", 1.1)
	combo.add("STEAL BACK", 7)
	float_text(at + Vector2(0, -30), "%s  +%d" % [msg, reward], Color(0.85, 1.0, 0.8))
	_slowmo()
	# only a genuine recovery puts the bone back within reach; letting him
	# escape with it means it is gone for good
	if what == "bone" and not prop.is_empty():
		prop["looted"] = false
		prop["kept"] = true
	else:
		for pp in park_props:
			if String(pp.kind) == "dig" and pp.get("looted", false):
				pp["looted"] = false
				pp["kept"] = true
				break
	_update_hud()


func _tick_call(_delta: float) -> void:
	# The owner takes a call and roots themselves for the better part of
	# twenty seconds. This is the premise of the whole game turned into a
	# gift: for once their obliviousness is YOUR window. The leash goes right
	# out (they are not reeling anyone in mid-natter), so the dog gets the
	# widest radius in the game to go and do as she pleases.
	var on_call: bool = human.is_on_call()
	if on_call and not call_active:
		call_active = true
		call_haul = 0
		call_slack_was = leash_target
		set_leash_target(440.0)
		Sfx.play("ui", 0.8)
		# at the DOG, not over an owner who may be most of a leash away. This is
		# the biggest gift in the game and it was being missed completely.
		# no transient here: human.gd already says he has stopped, and the
		# banner below carries the countdown. One event, one announcement.
	elif not on_call and call_active:
		call_active = false
		set_leash_target(call_slack_was)
		# paid by what you actually got up to with the freedom
		if call_haul > 0:
			var bonus := 3 + call_haul * 2
			bones += bonus
			Sfx.play("star", 1.05)
			var busy_txt := I18n.t("w_busy_dog_thing") % bonus if call_haul == 1 else I18n.t("w_busy_dog_things") % [call_haul, bonus]
			feed.say(busy_txt, EventFeed.Tone.GOOD)
			_update_hud()
		else:
			feed.say(I18n.t("w_the_call_s_over"), EventFeed.Tone.BAD)


func _tick_grind(delta: float) -> void:
	# A grind is a trick on something built to be ridden (systems/rails.gd):
	# run onto it along its length with the zoomies on and she is up, held to
	# its line; left and right work the balance; it pays by the second and
	# lands when she runs off its end or slows. Bailing costs the trick and
	# the combo but nothing else, because this is a thing you go looking for.
	grind_cd = maxf(0.0, grind_cd - delta)
	golden_t = maxf(0.0, golden_t - delta)
	grind.ease = GOLDEN_EASE if golden_t > 0.0 else 1.0
	if grind.active:
		var r: Dictionary = rails[grind_rail]
		var n: Dictionary = Rails.nearest(r, dog.global_position)
		var dir: Vector2 = n["dir"]
		var along := dog.velocity.dot(dir)
		# held to the rail: only her speed along it is her own
		dog.global_position = n["q"]
		dog.velocity = dir * along
		# Counter-steering, deliberately literal: the stick tilts the balance,
		# so you hold it up by leaning the other way
		var counter: float = -dog.input_dir.dot(Rails.side(dir))
		var res: String = grind.tick(delta, counter)
		var at_end := float(n["s"]) <= 1.0 or float(n["s"]) >= float(n["len"]) - 1.0
		if res == "bailed":
			grind_cd = 0.9
			combo.bail()
			Sfx.play("bump", 1.1, -10.0)
			feed.say(I18n.t("w_fell_off"), EventFeed.Tone.BAD)
			_end_grind(dir, at_end)
			dog.stumble()
		elif at_end or absf(along) < GRIND_SPEED:
			var pts := int(grind.land())
			grind_cd = 0.5
			_end_grind(dir, at_end)
			if pts > 0:
				var trick := String(r["name"])
				bones += int(pts / 4)
				grinds_landed += 1
				combo.add(trick, pts)
				Sfx.play("star", 1.2)
				feed.say("%s!  %d" % [I18n.of_english(trick), pts], EventFeed.Tone.LOUD)
				_update_hud()
		return
	if grind_cd > 0.0 or dog.is_tumbling() or teeter.active:
		return
	# The way up is a hop (systems/hop.gd). Running along one: say how, once
	if not Game.tips_seen.has("grind") and dog.velocity.length() >= GRIND_SPEED 			and Rails.mountable(self, dog.global_position, dog.velocity) >= 0:
		tip("grind")


# Up on rail `ri`: the ride starts (from a hop's landing, systems/hop.gd).
func start_grind(ri: int) -> void:
	grind_rail = ri
	var n: Dictionary = Rails.nearest(rails[ri], dog.global_position)
	var off: float = (dog.global_position - Vector2(n["q"])).dot(Rails.side(Vector2(n["dir"])))
	_grind_exit_side = -1.0 if off <= 0.0 else 1.0
	for b in ledge_bodies:
		if is_instance_valid(b):
			dog.add_collision_exception_with(b)
	grind.begin()
	if lvl == "angels":
		angels_ledge_ground = true
	Sfx.play("save", 1.35, -10.0)
	feed.say("%s!" % I18n.of_english(String(rails[ri]["name"])), EventFeed.Tone.LOUD)


func _end_grind(dir: Vector2, at_end: bool) -> void:
	if not at_end and not ledge_bodies.is_empty():
		dog.global_position += Rails.side(dir) * _grind_exit_side * 22.0
	for b in ledge_bodies:
		if is_instance_valid(b):
			dog.remove_collision_exception_with(b)


# The park's pond is drawn as a blob inside its Rect2 (_draw_world: the bank at
# 1.08 of this outline, the water at 0.94). Swimming follows the drawing out to
# the middle of the bank: still generous, but not the rect's corners, which
# are dry gravel on screen and had her paddling across them.
const POND_SWIM_GROW := 1.0


func pond_outline() -> Dictionary:
	return {"y": pond.get_center().y, "at": 0.5, "rx": pond.size.x * 0.5,
		"ry": pond.size.y * 0.5, "seed": 2.7}


# whether p is in this piece of water, `inset` px in from its edge
func water_has_point(w: Rect2, p: Vector2, inset := 0.0) -> bool:
	if pond.size.x > 0.0 and w == pond:
		var o := pond_outline()
		var d := p - pond.get_center()
		var nx := d.x / maxf(1.0, float(o["rx"]) - inset)
		var ny := d.y / maxf(1.0, float(o["ry"]) - inset)
		return sqrt(nx * nx + ny * ny) <= _patch_wobble(o, atan2(ny, nx)) * POND_SWIM_GROW
	return w.grow(-inset).has_point(p)


# distance from a point outside this water to its edge
func _dist_to_water_edge(w: Rect2, p: Vector2) -> float:
	if pond.size.x > 0.0 and w == pond:
		var o := pond_outline()
		var c := pond.get_center()
		var d := p - c
		var ang := atan2(d.y / float(o["ry"]), d.x / float(o["rx"]))
		var r := _patch_wobble(o, ang) * POND_SWIM_GROW
		return p.distance_to(c + Vector2(cos(ang) * float(o["rx"]) * r, sin(ang) * float(o["ry"]) * r))
	return _dist_to_rect_edge(w, p)


func _dist_to_rect_edge(r: Rect2, p: Vector2) -> float:
	# distance from a point OUTSIDE the rect to its nearest edge
	var cx := clampf(p.x, r.position.x, r.end.x)
	var cy := clampf(p.y, r.position.y, r.end.y)
	return p.distance_to(Vector2(cx, cy))


func _start_teeter(kind: String, at: Vector2, fail_msg := "") -> void:
	if teeter.active or teeter_cd > 0.0 or dog.is_tumbling():
		return
	teeter_kind = kind
	teeter_at = at
	teeter_msg = fail_msg
	teeter.begin()
	Tips.show(self, "teeter")
	Sfx.play("save", 1.5, -8.0)
	shake_t = maxf(shake_t, 0.25)
	_slowmo()  # a beat of hang time, so you register that you can fight it


func _tick_teeter(delta: float) -> void:
	teeter_cd = maxf(0.0, teeter_cd - delta)
	if not teeter.active:
		return
	# scrambling AWAY from the brink is what saves you. Both the input AND
	# the actual travel count: if momentum is carrying her clear, that IS
	# escaping, and it would be daft to ignore it.
	var away := (dog.global_position - teeter_at).normalized()
	var counter := 0.0
	if dog.input_dir.length() > 0.1:
		counter = dog.input_dir.normalized().dot(away)
	if dog.velocity.length() > 40.0:
		counter = maxf(counter, dog.velocity.normalized().dot(away) * 0.9)
	# turbo is a panic scrabble: it helps, which is the intuitive reading
	if dog.turbo_active:
		counter += 0.25
	var res: String = teeter.tick(delta, counter)
	if res == "":
		return
	# She may have walked clear of the brink while the meter was filling, and
	# dying to a hole you are visibly standing past is indefensible. Physical
	# escape beats the meter: if she is no longer over it, she got out.
	if res == "fell" and dog.global_position.distance_to(teeter_at) > TEETER_ESCAPE_R:
		res = "saved"
	teeter_cd = 1.4  # never re-trigger instantly on the same brink
	if res == "saved":
		# a real recovery, scored like the stumble saves it echoes
		saves_done += 1
		streak += 1
		bones += 2
		Sfx.play("star", 1.1)
		combo.add("BALANCE", 4)
		feed.say(I18n.t("w_saved_it_2"), EventFeed.Tone.GOOD)
		_slowmo()
		_update_hud()
		return
	# fell in. What that COSTS depends entirely on what you fell into.
	match teeter_kind:
		"water":
			# she is a dog who loves water: going in is not a punishment and
			# never ends the walk. It just breaks your run of tricks.
			combo.bail()
			Sfx.play("splash")
			feed.say(I18n.t("w_splash_worth_it"), EventFeed.Tone.PLAIN)
		_:
			# a hole is a hole
			if teeter_msg != "":
				_death(teeter_msg, "dog_hole")
			else:
				dog.fall_in(teeter_at)


# A lost walk: the card (systems/losses.gd adds how to avoid it next time).
func _death(msg: String, cause := "") -> void:
	# a walk is lost once: not again under its film or its card
	if loss_film or (frozen and msg_label.visible and msg_label.text != ""):
		return
	PortalSdk.gameplay_stop()
	var card := Losses.card(self, msg, cause)
	# the lost walk's film first (intro/film_loss.gd), then its card
	if Losses.film_plays(self, cause):
		loss_film = true
		var film: GDScript = Walks.part("res://intro/film_loss.gd").for_cause(cause)
		Walks.part("res://intro/film_player.gd").play(self, film, func() -> void:
			loss_film = false
			MenuFlow.show_notice(self, card))
		return
	MenuFlow.show_notice(self, card)


# the lost walk's film is playing (the card follows it)
var loss_film := false


func _hazards(delta: float) -> void:
	for tw in towels:
		tw.cd = maxf(0.0, float(tw.cd) - delta)
		if tw.cd <= 0.0 and (tw.rect as Rect2).has_point(human.global_position):
			tw.cd = 4.0
			human.bumped((human.global_position - (tw.rect as Rect2).get_center()).normalized())
			float_text(human.global_position, I18n.t("w_hey_that_s_my_towel"), Color(1, 0.85, 0.7), POP_SAY)
	# Millie LOVES the water. In she goes, paddling happily - and whatever is
	# on the other end of the leash comes too. The owner wades in reluctantly,
	# phone held high, and edges back to the bank. Nobody drowns; it is just
	# wet and a little undignified.
	if not water.is_empty():
		var dog_wet := false
		var hum_wet := false
		var bank_x: float = human.pond_bank_x
		for w: Rect2 in water:
			if water_has_point(w, dog.global_position, 4.0):
				dog_wet = true
			if water_has_point(w, human.global_position, 4.0):
				hum_wet = true
				# out the side he came in by, whichever is nearer
				bank_x = (w.position.x - 24.0
					if absf(human.global_position.x - w.position.x) < absf(human.global_position.x - w.end.x)
					else w.end.x + 24.0)
			# No brink at the water's edge (docs/trick-review.md): her trot
			# alone set one off, so every run into the sea wobbled her first.
			# She loves water; she runs straight in. Holes keep theirs.
		var was_swim: bool = dog.swimming
		dog.swimming = dog_wet
		if dog_wet and not was_swim:
			Sfx.play("splash")
			float_text(dog.global_position, I18n.t("w_splish"), Color(0.7, 0.85, 1.0))
			swam = true
		var was_wade: bool = human.wading
		human.wading = hum_wet
		human.pond_bank_x = bank_x
		if hum_wet and not was_wade:
			float_text(human.global_position, I18n.t("w_no_no_no"), Color(0.7, 0.85, 1.0), POP_SAY)
	# open holes are the TOP tier of danger: falling in ends the walk,
	# full stop. Bumps hurt a little; holes hurt completely.
	# (auto_walk is a test/attract traversal - it is not allowed to die)
	if auto_walk:
		return
	for m in manholes:
		# one tripped over has its cover back on
		if holes_tripped.has(m):
			continue
		if human.global_position.distance_to(m) < 18.0 and not human.is_fallen():
			if not _trip_in_hole(m, 30.0):
				_death(I18n.t("death_human_manhole"), "manhole")
			return
		# the dog gets a teeter first: a brink is a skill moment, not an
		# instant punishment
		if dog.global_position.distance_to(m) < 22.0:
			_start_teeter("hole", m, I18n.t("death_dog_manhole") % Game.dog_name().to_upper())
			return
	for c in cellars:
		# a cellar hatch forgives like a manhole; Les Obres' trench does not
		if lvl != "site" and holes_tripped.has(c.get_center()):
			continue
		if c.has_point(human.global_position) and not human.is_fallen():
			if lvl == "site" or not _trip_in_hole(c.get_center(), maxf(c.size.x, c.size.y) * 0.5 + 24.0):
				if lvl == "site":
					_death(I18n.t("death_human_trench"), "trench")
				else:
					_death(I18n.t("death_human_cellar"), "cellar")
			return
		if c.grow(6.0).has_point(dog.global_position):
			_start_teeter("hole", c.get_center(), I18n.t("death_dog_trench" if lvl == "site" else "death_dog_cellar") % Game.dog_name().to_upper())
			return


func _gentle_holes() -> bool:
	var i := Game.LEVELS.find(lvl)
	return i >= 0 and i < GENTLE_HOLE_WALKS


# The first hole on a walk: your human catches themself on the rim, falls
# back out of it (a crack), and it is shut after. False when the walk
# has already forgiven one (true when the crack itself ended the walk).
func _trip_in_hole(at: Vector2, clear: float) -> bool:
	if not holes_tripped.is_empty() and not _gentle_holes():
		return false
	holes_tripped.append(at)
	var away := human.global_position - at
	if away.length() < 1.0:
		away = Vector2.DOWN
	human.global_position = at + away.normalized() * clear
	float_text(human.global_position + Vector2(0.0, -32.0), I18n.t("w_oof"), Color(1.0, 0.72, 0.6), POP_SAY)
	feed.say(I18n.t("w_nearly_down_the_hole"), EventFeed.Tone.BAD)
	# on an early walk a hole only trips your human: it never takes the
	# phone's last bar, or the third hole would end the walk after all
	human.fall("hole", not (_gentle_holes() and phone_hp <= 1))
	return true


func _pickups(delta: float) -> void:
	TonyHawk.tick(self, delta)
	if not prize_taken and prize_pos.x < INF and dog.global_position.distance_to(prize_pos) < 28.0:
		prize_taken = true
		bones += 8
		Sfx.play("star", 0.9)
		float_text(prize_pos, I18n.t("w_got_it_8"), Color(1, 0.9, 0.5))
	# carry mission: grab it, then take it to the drop-off
	if carry_pickup.x < INF:
		if carry_state == 0 and not dog_carrying and GrabFinds.held(self) == null and dog.global_position.distance_to(carry_pickup) < 28.0:
			if auto_walk or Input.is_action_pressed("pickup") or Input.is_action_just_pressed("pickup"):
				carry_state = 1
				dog_carrying = true
				Sfx.play("pickup", 0.9)
				float_text(carry_pickup, I18n.t("w_got") % carry_item, Color(0.85, 1.0, 0.85))
				_update_hud()
		elif carry_state == 1 and dog.global_position.distance_to(carry_drop) < 34.0:
			carry_state = 2
			dog_carrying = false
			bones += 10
			Sfx.play("star")
			combo.add("DELIVER", 5)
			float_text(carry_drop, I18n.t("w_delivered_10"), Color(0.8, 1.0, 0.8))
			_slowmo()
			_update_hud()
	if not grab_built:
		grab_built = true
		GrabFinds.build(self)
	GrabFinds.tick(self, delta)
	var digging_now := false
	if not finds_built:
		finds_built = true
		BuriedFinds.build(self)
	if phase != "freedom" and BuriedFinds.tick(self, delta):
		digging_now = true
	DogSkills.tick(self, delta)
	var sniffing_now := false
	var trough_drinking := false
	for hi in range(hydrants.size()):
		if wrecked.has("hydrant_%d" % hi):
			continue
		var h = hydrants[hi]
		if h.done:
			continue
		if dog.global_position.distance_to(h.pos) < 55.0 and dog.velocity.length() < 60.0:
			sniffing_now = true
			h.progress += delta
			if h.progress >= 0.8:
				h.done = true
				bones += 2
				sniffs_done += 1
				Sfx.play("mark", 1.2)
				combo.add("SNIFF", 2)
				float_text(h.pos, I18n.t("w_good_sniff_2"), Color(1, 0.95, 0.7))
				_update_hud()
	# reading the noticeboard: another dog's mark is worth a proper sniff,
	# and it is how you find out who else has been through
	for nm in npc_marks:
		if bool(nm.sniffed):
			continue
		if dog.global_position.distance_to(nm.pos) < 30.0 and dog.velocity.length() < 70.0:
			nm.sniffed = true
			dog.sniffing = maxf(dog.sniffing, 0.85)
			sniffs_done += 1
			bones += 2
			Sfx.play("mark", 1.3)
			combo.add("READ", 2)
			float_text(nm.pos, I18n.t("w_was_here_2") % I18n.of_english(String(nm.who)), Color(0.9, 0.95, 0.75))
			_update_hud()
	# the Fur-Goneta: a van that smells of four hundred other dogs. Sniffing it
	# is the biggest single payout on the walk, and you only get it once.
	if furgoneta.x < INF and not furgoneta_sniffed:
		if dog.global_position.distance_to(furgoneta) < 82.0 and dog.velocity.length() < 90.0:
			furgoneta_sniffed = true
			dog.sniffing = 1.0
			bones += 12
			sniffs_done += 1
			Sfx.play("star", 0.9)
			combo.add("FUR-GONETA", 8)
			float_text(furgoneta + Vector2(0, -70.0),
				I18n.t("w_four_hundred_dogs_have_been_in_there"), Color(1, 0.9, 0.6))
			_update_hud()
	for k in kebabs:
		if not k.eaten and dog.global_position.distance_to(k.pos) < 26.0:
			k.eaten = true
			bones += 1
			kebabs_eaten += 1
			# food answers being tired, it does not cause it. A whole kebab off
			# the pavement is most of the way out of a flagging walk, which is
			# both realistic and the reason to go out of your way for one
			mood.soothe(Mood.M.TIRED, 0.55)
			poop_sooner(POOP_SNACK_PULL)
			Sfx.play("snack")
			combo.add("SNACK", 1)
			float_text(k.pos, I18n.t("w_snack_1"), Color(1, 0.95, 0.7))
			_update_hud()
	# The off-leash furniture, all of it rewarding a nose rather than a
	# straight line: dig patches hide a bone (hold still over one and keep
	# digging), shrubs and posts are worth a sniff, the trough is a drink.
	if phase == "freedom":
		for pp in park_props:
			if pp.done:
				continue
			var d := dog.global_position.distance_to(pp.pos)
			match String(pp.kind):
				"dig":
					if d < 30.0 and dog.velocity.length() < 70.0:
						digging_now = true
						pp.prog = float(pp.prog) + delta
						_freedom_dirty()
						if float(pp.prog) >= 1.1 / Game.dog_dig_mult():
							pp.done = true
							digs_done += 1
							bones += 6
							Sfx.play("star", 0.85)
							combo.add("DIG", 4)
							float_text(pp.pos, I18n.t("w_buried_treasure_6"), Color(1, 0.9, 0.55))
							_update_hud()
					else:
						var was_dig: float = float(pp.prog)
						pp.prog = maxf(0.0, was_dig - delta * 0.6)
						if was_dig > 0.0 and float(pp.prog) < was_dig:
							_freedom_dirty()
				"shrub", "post", "rock", "driftwood", "tyre", "planter", "log":
					if d < 34.0 and dog.velocity.length() < 80.0:
						sniffing_now = true
						pp.prog = float(pp.prog) + delta
						_freedom_dirty()
						if float(pp.prog) >= 0.7:
							pp.done = true
							sniffs_done += 1
							bones += 2
							Sfx.play("mark", 1.15)
							combo.add("SNIFF", 2)
							float_text(pp.pos, I18n.t("w_good_sniff_2"), Color(1, 0.95, 0.7))
							_update_hud()
					else:
						var was_sniff: float = float(pp.prog)
						pp.prog = maxf(0.0, was_sniff - delta)
						if was_sniff > 0.0 and float(pp.prog) < was_sniff:
							_freedom_dirty()
				"trough":
					if d < 34.0:
						trough_drinking = true
						drunk_amount += 0.34 * delta
						pee = minf(1.0, pee + 0.3 * delta)
						# the sound of a dog drinking, and a word when she has
						# had a proper one (it was silent, so nobody knew)
						lap_t -= delta
						if lap_t <= 0.0:
							lap_t = 0.32
							Sfx.play("squelch", 1.9, -18.0)
						_praise_drink(pp.pos)
	dog.digging = move_toward(dog.digging, 1.0 if digging_now else 0.0, delta * (9.0 if digging_now else 6.0))
	dog.sniffing = move_toward(dog.sniffing, 1.0 if sniffing_now else 0.0, delta * (9.0 if sniffing_now else 5.0))
	if trough_drinking:
		dog.drinking = minf(1.0, dog.drinking + delta * 15.0)
	# the candy you should not have: chocolate is poison to dogs, so
	# wolfing it costs you (and your clean-tummy goal)
	for c in candy:
		if not c.eaten and dog.global_position.distance_to(c.pos) < 26.0:
			c.eaten = true
			candy_eaten += 1
			bones = maxi(0, bones - 3)
			shake_t = maxf(shake_t, 0.4)
			Sfx.play("squelch", 0.9)
			float_text(c.pos, I18n.t("w_bleh_not_for_dogs_3"), Color(1, 0.5, 0.45))
			_update_hud()


func _bodily(delta: float) -> void:
	# the life of a dog: pee anywhere the leash allows (spots score),
	# and once per walk nature calls for a longer stop.
	# No free refills: the tank only refills at water - fountains,
	# bowls, the beach shower - drunk standing still, like a lady.
	var fountain_drinking := false
	for fi in range(fountains.size()):
		if wrecked.has("fountain_%d" % fi):
			continue
		var f := fountains[fi]
		var reach: float = Walks.of("reial").FOUNTAIN_DRINK_R if lvl == "reial" else LevelBuild.fountain_radius(self) + 22.0
		if dog.global_position.distance_to(f) < reach and dog.velocity.length() < 40.0:
			fountain_drinking = true
			pee = minf(1.0, pee + 0.3 * delta)
			drunk_amount += 0.3 * delta
			_praise_drink(f)
	if fountain_drinking:
		dog.drinking = move_toward(dog.drinking, 1.0, delta * 9.0)
	else:
		dog.drinking = move_toward(dog.drinking, 0.0, delta * 6.0)
	dog.bladder_slow = pee >= 0.999
	# peeing has its own button now; a yank that gets you moving
	# interrupts it (the tank is a per-walk budget, ~9 breaks)
	# velocity gate is loose: being gently towed must not block the pee
	# (a hard yank still interrupts it)
	var going: bool = Input.is_action_pressed("pee") and pee > 0.02 \
		and poop_state != 1 \
		and not dog.is_tumbling() and dog.velocity.length() < 80.0
	dog.peeing = going
	if going:
		pee = maxf(0.0, pee - 0.16 * delta)
		var target := _nearest_markable(dog.global_position)
		if target.x < INF:
			if target != mark_target:
				mark_target = target
				mark_progress = 0.0
			mark_progress += delta
			stray_t = 0.0
			if mark_progress >= 0.7:
				# Over-marking. Any dog owner has watched this happen: the
				# interesting spot is not the clean post, it is the one that
				# already smells of someone else. So it pays double.
				var over := _npc_mark_at(target)
				var pay := 6 if not over.is_empty() else 3
				bones += pay
				marks.append(target)
				Sfx.play("mark")
				combo.add("OVER-MARK" if not over.is_empty() else "MARK", pay)
				if over.is_empty():
					float_text(target, I18n.t("w_marked_3"), Color(1, 0.95, 0.7))
				else:
					overmarks += 1
					npc_marks.erase(over)
					float_text(target, I18n.t("w_over_marked_6") % I18n.of_english(String(over.who)),
						Color(1, 0.85, 0.55))
				mark_progress = 0.0
				mark_target = Vector2(INF, INF)
				if marks.size() >= 5 and not mark_quest_done:
					mark_quest_done = true
					bones += 10
					feed.say(I18n.t("w_all_your_spots_marked_10"), EventFeed.Tone.GOOD)
		else:
			mark_target = Vector2(INF, INF)
			mark_progress = 0.0
			stray_t += delta
	else:
		if stray_t >= 0.4:
			# puddle size is a matter of commitment
			puddles.append({
				"pos": dog.global_position + Vector2(4, 8),
				"r": clampf(4.0 + stray_t * 7.0, 5.0, 13.0),
			})
		stray_t = 0.0
		mark_progress = 0.0
		mark_target = Vector2(INF, INF)
	match poop_state:
		0:
			if dog.turbo_active:
				poop_sooner(POOP_ZOOM_PULL * delta)
			# never starting mid-fight: it waits for the boss to be dealt with
			if dog.global_position.y < urge_y and (elapsed >= POOP_URGE_EARLIEST_S or tutorial_mode) \
					and not under_pressure():
				poop_state = 1
				urge_timer = POOP_URGE_S
				float_text(dog.global_position, I18n.t("w_uh_oh"), Color(1, 0.9, 0.6))
		1:
			# she holds it while they run for it (a chase home, a boss fight)
			var pressed := under_pressure()
			if not pressed:
				urge_timer -= delta
			var squatting: bool = (Input.is_action_pressed("poop") or Input.is_action_pressed("pee")) \
				and not dog.is_tumbling() and dog.velocity.length() < 90.0
			if squatting:
				if not _poop_sniffed:
					# she checks the spot before she commits to it
					_poop_sniffed = true
					float_text(dog.global_position + Vector2(0, -34), I18n.t("w_sniff_sniff"), Color(1, 0.95, 0.8))
				# with them on your tail it is a quick one
				var squat_secs := POOP_SQUAT_RUSHED if pressed else POOP_SQUAT
				squat_progress += delta
				dog.squat_ui = squat_progress / squat_secs
				if squat_progress >= squat_secs:
					_finish_business(true)
			else:
				squat_progress = maxf(0.0, squat_progress - delta * 2.0)
				dog.squat_ui = squat_progress / (POOP_SQUAT_RUSHED if pressed else POOP_SQUAT)
				if squat_progress <= 0.0:
					_poop_sniffed = false
			if poop_state == 1 and urge_timer <= 0.0:
				poop_state = 3
				urge_timer = 1.2
				float_text(dog.global_position, I18n.t("w_uh_oh_2"), Color(1, 0.6, 0.5))
		2:
			# the owner's chore chain: walk to it, bag it, find a bin.
			# Falls and whirls interrupt; they resume when back on
			# their feet - with the bag, if they already picked it up
			if bag_pending and under_pressure():
				# no time: your human leaves it where it lies (or keeps the
				# bag in hand), and it is there for whoever is chasing
				if human.give_up_chore():
					human.notice(I18n.t("w_no_time"), 1.2)
			elif bag_pending and (human.is_available_for_chore() or human.can_leave_bench()):
				if human.carrying_bag:
					# off the leash the bag waits: the bins are down the walk
					if bins_in_reach(human.global_position):
						human.resume_to_bin(nearest_bin(human.global_position))
				elif business_spot.x < INF:
					human.fetch_poop(business_spot)
		3:
			if not under_pressure():
				urge_timer -= delta
			if urge_timer <= 0.0:
				poop_state = 4
				dog.forced_squat(2.5)
		4:
			if dog.squat_t <= 0.0:
				_finish_business(false)
	# whether she stands on a good spot while nature calls, and only then: read after the state has moved on, so finishing clears it
	if poop_state != 1 or under_pressure():
		dog.poop_cue = 0
	else:
		dog.poop_cue = 2 if walk_has_good_spots() and poop_spot_good(dog.global_position) else 1
	# rebuilding the HUD strings every frame was wasted work
	hud_t -= delta
	if hud_t <= 0.0:
		hud_t = 0.15
		_update_hud()


# A chase home or a boss fight on: no time for chores. She holds it (her urge
# waits), a squat she chooses is a quick one, and your human leaves what she
# does where it lies.
func under_pressure() -> bool:
	if phase == "home" and chase_active and chase_sweeper != null:
		return true
	return boss_up()


var _hud_boss := false


# a boss is awake and not yet beaten
func boss_up() -> bool:
	return (boss_gat != null and boss_gat.in_fight()) or (mamut != null and mamut.in_fight()) \
		or (drac != null and drac.in_fight()) or (lleons != null and lleons.in_fight()) \
		or (lleona != null and lleona.in_fight())


# where she went, left lying because there was no time: for a chaser to step in
func left_business() -> Vector2:
	if bag_pending and business_spot.x < INF:
		return business_spot
	return Vector2(INF, INF)


# The call comes sooner by `px` down the walk (a snack, zoomies), never at
# the start line. The First Walk's comes at its station, always.
func poop_sooner(px: float) -> void:
	if poop_state != 0 or tutorial_mode:
		return
	urge_y = minf(urge_y + px, float(START_Y) - POOP_URGE_MIN_GAP)


# Soft ground (grass, earth) or a tree's pit: where a dog would choose to go.
func poop_spot_good(p: Vector2) -> bool:
	var g := surface_at(p)
	if g == Surfaces.S.GRASS or g == Surfaces.S.MUD:
		return true
	for i in range(deco_pole_count):
		if p.distance_to(poles[i]) < POOP_TREE_R and pole_tree(i) != TREE_NONE:
			return true
	for t: Vector2 in trees:
		if p.distance_to(t) < POOP_TREE_R:
			return true
	return false


func walk_has_good_spots() -> bool:
	# the First Walk's grass is the lawn beside its sand path, outside the
	# edges the scan below walks, and its trees are cleared; the poop lesson
	# rings a patch of that lawn
	if tutorial_mode:
		return true
	if _poop_good_walk < 0:
		_poop_good_walk = 0
		var y := float(START_Y) - 200.0
		while y > float(GATE_Y) + 100.0 and _poop_good_walk == 0:
			var e := walk_edges(y)
			var x := e.x + 10.0
			while x < e.y:
				if poop_spot_good(Vector2(x, y)):
					_poop_good_walk = 1
					break
				x += 40.0
			y -= 80.0
	return _poop_good_walk == 1


func _finish_business(voluntary: bool) -> void:
	poop_state = 2
	dog.squat_ui = 0.0
	squat_progress = 0.0
	_poop_sniffed = false
	business_spot = dog.global_position + Vector2(0, 8)
	if voluntary and not walk_has_good_spots():
		bones += POOP_ANY_BONES
		feed.say(I18n.t("w_much_better") % POOP_ANY_BONES, EventFeed.Tone.GOOD)
	elif voluntary and poop_spot_good(dog.global_position):
		bones += POOP_GOOD_BONES
		feed.say(I18n.t("w_perfect_spot") % POOP_GOOD_BONES, EventFeed.Tone.GOOD)
	elif voluntary:
		bones += POOP_PAVE_BONES
		feed.say(I18n.t("w_on_the_sidewalk") % POOP_PAVE_BONES, EventFeed.Tone.GOOD)
		human.patience = maxf(0.0, human.patience - POOP_PAVE_PATIENCE)
		human.notice(I18n.t("w_here_really"), 1.6)
	else:
		feed.say(I18n.t("w_couldn_t_wait"), EventFeed.Tone.BAD)
	bag_pending = true


# no off-leash space has a bin, and its fence is between it and the walk's
func bins_in_reach(pos: Vector2) -> bool:
	return pos.y > float(GATE_Y) + 40.0


func nearest_bin(pos: Vector2) -> Vector2:
	if bins.is_empty():
		return pos
	var best := bins[0]
	var best_d := 1e12
	for b in bins:
		var d := pos.distance_to(b)
		if d < best_d:
			best_d = d
			best = b
	return best


func on_business_picked() -> void:
	business_bagged = true
	# the poop leaves the sidewalk the moment it is bagged, not at the bin
	business_spot = Vector2(INF, INF)


# your human could not reach it: it stays where it lies, unbagged
func on_poop_unreachable() -> void:
	bag_pending = false


func toss_bag(from: Vector2, to: Vector2) -> void:
	bag_flights.append({"t": 0.0, "from": from, "to": to})


func on_business_bagged(pos: Vector2) -> void:
	bag_pending = false
	bones += 2
	float_text(pos, I18n.t("w_bagged_responsibly_2"), Color(0.8, 1.0, 0.8))
	_update_hud()


# The off-leash space at the top of the walk. Every level ended in the same
# fenced municipal dog park, which is a big part of why the walks still felt
# like one walk redressed - you always finished in the same field. The beach
# gets a DOG BEACH instead: sand, and a sea you can actually swim in.
const FREEDOM_KINDS := {
	"beach": "placa", "llevant": "beach", "trail": "clearing", "site": "lot", "scrap": "lot",
	"guell": "clearing",
	"besos": "clearing",
	# the town walks end in a square, the way their gates say
	"market": "placa", "oldtown": "placa", "spook": "placa", "neteja": "placa",
	# the castle's esplanade at the top of the hill
	"montjuic": "placa",
	# the square beside the stadium
	"partit": "placa",
	# the pier plaza overlooking the Mediterranean
	"port": "placa",
	# the arcaded royal square
	"reial": "placa",
	# the vet clinic recovery courtyard
	"vet": "yard",
	# the fairground summit plaza overlooking Barcelona
	"tibidabo": "placa",
	# the Font de la Budellera, in the wood above the track
	"aigues": "clearing",
	# the wood behind the garden's back gate
	"horta": "clearing",
	"raval": "placa",
	# the garden inside the next block of the grid (systems/eixample.gd)
	"eixample": "yard",
	# Plaça de Sant Vicenç at the top of Carrer Major
	"sarria": "placa",
	# Plaça de les Glòries, where the avenue ends: a plaça with its pigeons
	"diagonal": "placa",
	# Plaça del Sortidor, at the top of Carrer de Blai
	"blai": "placa",
	# Jardins de Sant Pau, the hospital's garden courtyard
	"santpau": "yard",
	# Cala del Pinar, the small shingle cove at the end of Camí de Ronda
	"ronda": "yard",
	"encants": "yard",
	"tarragona": "yard",
	# riverside meadow on the Mèder past the Roman bridge
	"vic": "clearing",
	# walled garden of Jardins dels Alemanys past Passeig Arqueològic
	"girona": "clearing",
	# Plaça del Poblenou along the seaward rambla
	"poblenou": "placa",
	# Jardí de les Xemeneies beside the industrial chimneys
	"xemeneies": "yard",
	# Plaça de la Catedral with its lit Christmas tree
	"llucia": "placa",
	# Mirador del Fondo above the hillside streets
	"santacoloma": "yard",
	# up the stairs at Sant Gos, into its little square
	"metro": "placa",
	# Plaça de la Virreina, where the festival's streets come out, and the
	# paved square at the foot of the fountains
	"gracia": "placa", "espanya": "placa",
	# the beach where the Dimoni is burned
	"cremada": "beach",
	# Platja de la Fragata below La Punta
	"sitges": "beach",
	# the cabin of the jet at the end of the bridge (systems/aeroport_cabin.gd)
	"aeroport": "yard",
	# the monastery terrace lookout clearing overlooking the valleys
	"montserrat": "clearing",
	# a snowfield in the firs above the xalet
	"molina": "clearing",
	# picnic lawn behind the last land
	"atraccions": "yard",
}
const BEACH_SEA_R := 430.0
const BEACH_GATE_SHORE_X := 230.0
# one sea for the walk and the dog beach: a Mediterranean turquoise, paler in
# the shallows where the sand shows through, then wet sand, then dry
const BEACH_SEA_DEEP := Color(0.13, 0.47, 0.60)
const BEACH_SEA_SHALLOW := Color(0.26, 0.66, 0.70)
const BEACH_SHALLOW_W := 110.0
const BEACH_WET := Color(0.76, 0.69, 0.53)
const BEACH_WET_W := 22.0
const BEACH_SAND := Color(0.88, 0.81, 0.64)


func beach_shore_x(y: float) -> float:
	# Shared dog-beach shoreline: visual fill, animated foam/waves, and
	# gameplay water all derive from this so the headland taper cannot
	# disagree with where she actually gets wet.
	var bend_y := GATE_Y - 300.0
	var gate_y := GATE_Y - 30.0
	if y <= bend_y:
		return BEACH_SEA_R
	if y >= gate_y:
		return BEACH_GATE_SHORE_X
	return lerpf(BEACH_SEA_R, BEACH_GATE_SHORE_X, (y - bend_y) / (gate_y - bend_y))


const MARKABLE_PARK_KINDS := ["post", "shrub", "log", "rock", "driftwood", "tyre", "planter"]


func _nearest_markable(pos: Vector2) -> Vector2:
	var best := Vector2(INF, INF)
	var best_d := 42.0
	for hi in range(hydrants.size()):
		if wrecked.has("hydrant_%d" % hi):
			continue
		var h = hydrants[hi]
		var hp: Vector2 = h.pos
		if not marks.has(hp):
			var d := pos.distance_to(hp)
			if d < best_d:
				best_d = d
				best = hp
	for pi in range(poles.size()):
		var p: Vector2 = poles[pi]
		# El Gat's legs walk off with a mark (marks are kept by position)
		if boss_gat != null and boss_gat.is_leg_index(pi):
			continue
		if mamut != null and mamut.is_leg_index(pi):
			continue
		if drac != null and drac.is_leg_index(pi):
			continue
		if lleons != null and lleons.is_leg_index(pi):
			continue
		if lleona != null and lleona.is_leg_index(pi):
			continue
		if not marks.has(p):
			var d := pos.distance_to(p)
			if d < best_d:
				best_d = d
				best = p
	# The off-leash area had nothing markable in it at all - every hydrant and
	# lamppost is back on the street - so the one place a dog is FREE to pee
	# was the one place she could not. Its posts, logs and shrubs count.
	for pp in park_props:
		if not MARKABLE_PARK_KINDS.has(String(pp.kind)):
			continue
		var ppos: Vector2 = pp.pos
		if marks.has(ppos):
			continue
		var pd := pos.distance_to(ppos)
		if pd < best_d:
			best_d = pd
			best = ppos
	return best


func _npc_mark_at(at: Vector2) -> Dictionary:
	for nm in npc_marks:
		if at.distance_to(nm.pos) < 26.0:
			return nm
	return {}


func on_npc_mark(at: Vector2, col: Color, who: String) -> void:
	# another dog has left a message. Cap the list: a long romp with four
	# dogs in it would otherwise grow this without bound.
	if npc_marks.size() > 14:
		npc_marks.remove_at(0)
	npc_marks.append({"pos": at, "col": col, "who": who, "sniffed": false})
	_scent_cache_t = 0.0


func _watch_stall(delta: float) -> void:
	# "the walk finished" is a weak assertion: the bot can crawl, wedge on a
	# prop and still squeak home inside the frame budget. This turns it into
	# "it never got stuck" by requiring real corridor progress in the legs
	# that are supposed to be travelling. The freedom romp is exempt - milling
	# about after a ball is the whole point there.
	# Exempt the legitimately-stationary beats. The watchdog exists to catch
	# being WEDGED, and a scripted pause is not that: while the owner is on
	# the phone they are rooted for the better part of twenty seconds, and on
	# the leash the dog simply cannot travel further than the rope - which
	# read as a stall and would have failed CI for a feature working exactly
	# as designed.
	# Exempt the beats where standing still is the game working, not the bot
	# being wedged. Diagnosing real stalls showed exactly two causes, both
	# legitimate: the owner rooted mid-phone-call (the dog cannot out-travel
	# the rope), and the owner mid-tetherball WHIRL while the dog vaults -
	# both of them orbiting a pole, which is the funniest thing in the game
	# and emphatically not a bug. The watchdog is for wedging.
	if (
		finished
		or phase == "freedom"
		or human.is_on_call()
		or human.is_fallen()
		or human.is_whirling()
		or vault_t > 0.0
		or teeter.active
		or grind.active
	):
		_stall_t = 0.0
		_stall_last_y = dog.global_position.y
		return
	_stall_t += delta
	if _stall_t < STALL_WINDOW:
		return
	_stall_t = 0.0
	var y := dog.global_position.y
	var moved := absf(y - _stall_last_y)
	_stall_last_y = y
	if moved < STALL_MIN_PROGRESS:
		print("AUTOWALK STALL phase=%s y=%.0f moved only %.0fpx in %.0fs" % [phase, y, moved, STALL_WINDOW])


func _auto_drive(_delta: float) -> void:
	# unattended traversal for CI / attract mode: up to the gate, romp on
	# the ball, then back home
	dog.auto = true
	# weave so a head-on pole doesn't stall the dumb driver forever
	var weave := sin(elapsed * 1.6) * 0.6 + clampf((walk_cx - dog.global_position.x) / 300.0, -0.6, 0.6)
	# the bot has no collision, so round an island (L'Estacio's train, El
	# Parc's lake) it keeps to the owner's side, as human._walk does: aimed
	# at the middle it would walk into the train and wind the rope through
	# the wrap points along its sides
	var dp := dog.global_position
	for isl: Dictionary in islands:
		var ir: Rect2 = isl["rect"]
		if dp.y > ir.position.y - human.ISLAND_LEAD and dp.y < ir.end.y + human.ISLAND_LEAD:
			var here := walk_edges(dp.y)
			var side_x: float = (ir.end.x + here.y) * 0.5 if float(isl["side"]) > 0.0 else (here.x + ir.position.x) * 0.5
			weave = clampf((side_x - dp.x) / 60.0, -1.0, 1.0)
	# L'Estacio's moving walkway carries up the middle: going home the bot
	# walks down beside it, on its human's side, not against it
	if phase == "home" and conveyor_zone.size.y > 0.0 and conveyor_dir.y < 0.0 			and dp.y > conveyor_zone.position.y - 80.0 and dp.y < conveyor_zone.end.y + 40.0:
		var beside_x: float = conveyor_zone.end.x + 70.0 if human.global_position.x >= conveyor_zone.get_center().x 			else conveyor_zone.position.x - 70.0
		weave = clampf((beside_x - dp.x) / 60.0, -1.0, 1.0)
	match phase:
		"out":
			if march != null and march.holds_bot(dp):
				var toward := clampf((620.0 - dp.x) / 80.0, -1.0, 1.0)
				dog.auto_move = Vector2(toward, 0.0) if absf(dp.x - 620.0) > 24.0 else Vector2.ZERO
			else:
				dog.auto_move = Vector2(weave, -1.0).normalized()
		"freedom":
			if romp_done:
				dog.auto_move = Vector2(weave, 1.0).normalized()  # head down to leave
			elif is_instance_valid(ball):
				# carry a grabbed ball back to the owner; else chase it
				var goal: Vector2 = human.global_position if ball.is_carried() else ball.global_position
				dog.auto_move = (goal - dog.global_position).normalized()
			else:
				dog.auto_move = Vector2.from_angle(elapsed * 3.0)
		"home":
			dog.auto_move = Vector2(weave, 1.0).normalized()


func _progress(_delta: float) -> void:
	if finished:
		return
	match phase:
		"out":
			# reaching the gate together is the halfway point, not the end
			if dog.global_position.y < GATE_Y + 10.0 and human.global_position.y < GATE_Y + 140.0:
				_enter_freedom()
		"freedom":
			# walk back down through the gate to leave and head home
			if dog.global_position.y > GATE_Y + 40.0:
				_enter_home()
		"home":
			_tick_gate(_delta)
			if (
				dog.global_position.y > Arrival.line_y(self)
				and human.global_position.y > Arrival.line_y(self)
				and (not auto_walk or elapsed >= AUTOWALK_MIN_FINISH_TIME)
			):
				Arrival.begin(self)


func _enter_freedom() -> void:
	if auto_walk:
		print("AUTOWALK reached FREEDOM at t=%.1f" % elapsed)
	phase = "freedom"
	leash.detached = true
	leash.visible = false
	leash.dynamic_obstacles.clear()
	for pair in get_tree().get_nodes_in_group("pairs"):
		pair.leash.dynamic_obstacles.clear()
	human.park_at(gate_bench)
	_freedom_dirty()
	romp_timer = 30.0
	romp_catches = 0
	romp_done = false
	freedom_at = elapsed
	_spawn_romp_ball()
	# other dogs to romp and say hi to (on the sand or plaza, not out in the sea)
	var fd_x0 := BEACH_SEA_R + 60.0 if (freedom_kind == "beach" or lvl == "beach") else 200.0
	var fd_y0: float = (Walks.of("beach").HOTEL_RECT.end.y + 40.0) if lvl == "beach" else (freedom_lo + 40.0)
	for i in range(3):
		var fd := Node2D.new()
		fd.set_script(load("res://entities/freedog.gd"))
		fd.position = Vector2(randf_range(fd_x0, 1080.0), randf_range(fd_y0, GATE_Y - 60.0))
		fd.z_index = 9
		add_child(fd)
		var flo: float = (Walks.of("beach").HOTEL_RECT.end.y + 10.0) if lvl == "beach" else freedom_lo
		fd.setup(self, dog, flo, GATE_Y - 30.0)
	# BRUTUS, the park thief: he turns up on some walks to help himself to
	# whatever you have just earned. Not in the tutorial - a first walk is no
	# place to meet him.
	if not tutorial_mode and randf() < 0.5:
		var rv := Node2D.new()
		rv.set_script(load("res://entities/rival.gd"))
		var rb := _pair_park_bounds()
		rv.position = Vector2(maxf(rb.position.x + 60.0, _dry_x0()), rb.get_center().y)
		rival = rv
		rv.z_index = 9
		add_child(rv)
		rv.setup(self, dog, rb)
		float_text(rv.position, I18n.t("w_oh_no_brutus"), Color(1, 0.85, 0.75), POP_SAY)
	FreedomGames.begin(self)
	feed.say(I18n.t("w_off_the_leash_go_fetch"), EventFeed.Tone.LOUD)


# The owner's ball. Thrown at the start, and thrown again whenever one is lost
# (Brutus ran off with it, or got it taken back off him: either way he dropped
# it out of play), so a stolen ball never ends fetch for the rest of the visit.
func _spawn_romp_ball() -> void:
	ball = Node2D.new()
	ball.set_script(load("res://entities/ball.gd"))
	ball.z_index = 10
	ball.position = human.global_position
	add_child(ball)
	if freedom_kind == "beach" or lvl == "beach":
		# into the surf or across the seafront plaza - window before the first throw
		ball.setup(self, dog, human, freedom_lo, GATE_Y - 30.0, -90.0, BEACH_SEA_R + 240.0)
		if lvl == "beach":
			ball.lo = Walks.of("beach").HOTEL_RECT.end.y + 10.0
	else:
		ball.setup(self, dog, human, freedom_lo, GATE_Y - 30.0)


# where dry ground starts across the off-leash space: on the dog beach the
# west of it is sea, and nobody parks, sits or spawns in that
func _dry_x0() -> float:
	return BEACH_SEA_R + 60.0 if (freedom_kind == "beach" or lvl == "beach") else 0.0


# a parked pair's spot, moved onto the sand on the dog beach (two of the three
# stood in the sea there)
func pair_park_spot(i: int) -> Vector2:
	if lvl == "beach" or lvl == "llevant":
		return BEACH_PAIR_SPOTS[i]
	return PAIR_PARK_SPOTS[i].position


# the dog beach's three: on dry sand, clear of the benches, the owner's bench
# and the shower's trough
const BEACH_PAIR_SPOTS := [Vector2(780.0, GATE_Y - 100.0), Vector2(600.0, GATE_Y - 320.0), Vector2(1040.0, GATE_Y - 120.0)]


func _spawn_wallcats() -> void:
	# perched temptations up both alley walls (El Gotic). They bolt away
	# from the centre when barked at.
	for spot in wallcat_spots:
		var wc := Node2D.new()
		wc.set_script(load("res://entities/wallcat.gd"))
		wc.position = spot
		wc.z_index = 7
		add_child(wc)
		wc.setup(self, dog, 1.0 if spot.x > walk_cx else -1.0)


func on_wallcat_spooked(pos: Vector2) -> void:
	Sfx.play("hiss")
	mood.bump(Mood.M.BARKY, 0.30)
	wall_cats_spooked += 1
	bones += 2
	combo.add("SHOO", 3)
	float_text(pos + Vector2(0, -20), I18n.t("w_scat_2"), Color(0.9, 0.95, 1.0))
	_update_hud()


func _spawn_guards() -> void:
	for spot in guard_posts:
		var gd := Node2D.new()
		gd.set_script(load("res://entities/guarddog.gd"))
		gd.position = spot
		gd.z_index = 7
		add_child(gd)
		gd.setup(self, dog)


func on_guard_woken(pos: Vector2) -> void:
	guards_woken += 1
	mood.bump(Mood.M.SCARED, 0.60)
	bones = maxi(0, bones - 2)
	shake_t = maxf(shake_t, 0.5)
	Sfx.play("bark_bruna", 0.88, -3.0)  # a deeper, angrier dog than Millie
	human.halt(1.0)
	float_text(pos + Vector2(0, -26), I18n.t("w_woof_woof_woof_2"), Color(1, 0.5, 0.4))
	_update_hud()


func on_phone_noise(pos: Vector2) -> void:
	# the owner's phone going off: the world's worst stealth partner
	for g in get_tree().get_nodes_in_group("guards"):
		g.hear_noise(pos, 250.0)


func _stealth(delta: float) -> void:
	# sweeping cameras: a vision cone that pans back and forth. On game time,
	# since the sweep decides detection
	var t := elapsed
	for c in cameras:
		c.cd = maxf(0.0, float(c.cd) - delta)
		var ang: float = float(c.base) + sin(t * float(c.speed)) * float(c.range)
		var to_dog: Vector2 = dog.global_position - (c.pos as Vector2)
		if c.cd <= 0.0 and to_dog.length() < 190.0 and absf(wrapf(to_dog.angle() - ang, -PI, PI)) < 0.32:
			c.cd = 3.0
			_caught(I18n.t("w_the_camera"))
	# laser tripwires: a beam that sweeps up and down its section
	for lz in lasers:
		lz.cd = maxf(0.0, float(lz.cd) - delta)
		var by := lerpf(float(lz.y_lo), float(lz.y_hi), 0.5 + 0.5 * sin(t * float(lz.speed)))
		if lz.cd <= 0.0 and dog.global_position.x > float(lz.x0) and dog.global_position.x < float(lz.x1) and absf(dog.global_position.y - by) < 7.0:
			lz.cd = 3.0
			_caught(I18n.t("w_the_laser"))


func _caught(what: String) -> void:
	times_spotted += 1
	bones = maxi(0, bones - 2)
	shake_t = maxf(shake_t, 0.4)
	Sfx.play("bump", 0.95)
	# `what` already names it ("the laser"), so no second THE
	feed.say(I18n.t("w_saw_you_2") % what.to_upper(), EventFeed.Tone.BAD)
	# the racket wakes anyone dozing nearby
	for g in get_tree().get_nodes_in_group("guards"):
		g.hear_noise(dog.global_position, 200.0)
	_update_hud()


func _spawn_challenger() -> void:
	# one dare-giver per walk, on the out leg where you still have room and
	# energy to show off; who it is depends on the walk (challenger.gd WHO)
	var giver := Node2D.new()
	var script: GDScript = load("res://entities/challenger.gd")
	giver.set_script(script)
	if tutorial_mode:
		# the First Walk's kid sits in the practice yard (systems/tutorial.gd)
		giver.position = TutorialSteps.yard_kid(self)
		giver.z_index = 6
		add_child(giver)
		giver.setup(self, dog, "kid")
		_pops_layer().add_speaker(giver, giver.speech)
		return
	var who: String = script.giver_for(lvl)
	if who == "monkey":
		# the bronze monkey on the Pont del Petroli's steps gives this walk's dares
		giver.position = LevelBuild.beach_monkey()
		giver.z_index = 6
		add_child(giver)
		giver.setup(self, dog, who)
		_pops_layer().add_speaker(giver, giver.speech)
		return
	if script.AT.has(lvl):
		# a walk whose usual spot is taken by something (El Metro's escalator)
		giver.position = script.AT[lvl]
		giver.z_index = 6
		add_child(giver)
		giver.setup(self, dog, who)
		_pops_layer().add_speaker(giver, giver.speech)
		return
	var base := Vector2(walk_cx, -1600.0)
	for offset: Vector2 in [
		Vector2(170.0, 0.0), Vector2(-170.0, 0.0),
		Vector2(170.0, -100.0), Vector2(-170.0, -100.0),
		Vector2(170.0, 100.0), Vector2(-170.0, 100.0),
	]:
		var p := base + offset
		var e := walk_edges(p.y)
		p.x = clampf(p.x, e.x + 22.0, e.y - 22.0)
		giver.position = p
		if _challenger_clear_of_trees(giver.position):
			break
	giver.z_index = 6
	add_child(giver)
	giver.setup(self, dog, who)
	_pops_layer().add_speaker(giver, giver.speech)


func _challenger_clear_of_trees(at: Vector2) -> bool:
	const PERSON_R := 24.0
	# nor in a lamppost, a bin or a bench: the drummer stood in one of Gràcia's
	for p: Vector2 in bins + benches:
		if at.distance_to(p) < PERSON_R + 22.0:
			return false
	for i in range(body_pole_count):
		if at.distance_to(poles[i]) < PERSON_R + POLE_RADIUS:
			return false
	for i in range(deco_pole_count):
		var kind := pole_tree(i)
		if kind != TREE_NONE and at.distance_to(poles[i]) < _crown_r(kind, i) + PERSON_R:
			return false
	for i in range(trees.size()):
		if lvl == "scrap":
			break
		var kind := TREE_PALM if (freedom_kind == "beach" or lvl == "beach") else TREE_FOREST
		if lvl == "barri":
			kind = TREE_OAK
		var r := 34.0 if kind == TREE_OAK else 34.0 * 0.85
		if at.distance_to(trees[i]) < r + PERSON_R:
			return false
	return true


func _neighbour_fetch() -> void:
	# a bonus loop for the player, not the attract bot. Spawning a ball
	# rolls the global RNG (the throw target), which would desync the
	# deterministic autowalk traversal - so the CI bot never sees one.
	if auto_walk:
		return
	# keep one neighbour ball in play, thrown by whichever pair is parked;
	# the player can grab it and bring it back for a shared-fetch bonus
	if is_instance_valid(npc_ball):
		# theirs to take with them, but never out of her mouth: she can still
		# bring it back to them on their way out
		if is_instance_valid(npc_ball_pair) and npc_ball.is_carried():
			return
		if not is_instance_valid(npc_ball_pair) or not npc_ball_pair.is_parked():
			npc_ball.queue_free()
			npc_ball = null
		else:
			return
	for pair in get_tree().get_nodes_in_group("pairs"):
		if pair.is_parked() and is_instance_valid(pair.npc_owner):
			npc_ball = Node2D.new()
			npc_ball.set_script(load("res://entities/ball.gd"))
			npc_ball.z_index = 10
			npc_ball.position = pair.npc_owner.global_position
			add_child(npc_ball)
			npc_ball.setup(self, dog, pair.npc_owner, freedom_lo, GATE_Y - 30.0)
			npc_ball_pair = pair
			float_text(pair.npc_owner.global_position + Vector2(0, -20), I18n.t("w_wanna_play"), Color(0.85, 0.95, 1.0), POP_SAY)
			return


func _romp(delta: float) -> void:
	if romp_done:
		return
	romp_timer = maxf(0.0, romp_timer - delta)
	if romp_timer <= 0.0:
		romp_done = true
		hud_status = ""
		feed.say(I18n.t("w_time_to_head_home"), EventFeed.Tone.PLAIN)


func on_tofu_home(pos: Vector2) -> void:
	if tutorial_mode:
		return
	Sfx.play("star")
	tofu_home = true
	bones += 15
	float_text(pos, I18n.t("w_tofu_s_coming_home_15"), Color(1, 0.85, 0.7))
	_slowmo()


# where Tofu waits for you, home: on the step, square in front of the door
func tofu_doorstep() -> Vector2:
	if arrival_at.x >= INF:
		arrival_at = Arrival.fit(self)
	return Arrival.walk_to(self) - Vector2(0.0, TOFU_STEP)


# the building's door at the bottom of the walk, where other pairs go in
func street_door() -> Vector2:
	if arrival_at.x >= INF:
		arrival_at = Arrival.fit(self)
	return Arrival.walk_to(self)


func freedom_games_tick(delta: float) -> void:
	FreedomGames.tick(self, delta)


# the slope under your human and the dog: 1.0 everywhere but Montjuic
func slope_mult(y: float, fwd_y: float) -> float:
	return Walks.of("montjuic").slope_mult(self, y, fwd_y) if lvl == "montjuic" else 1.0


func dog_slope_mult(y: float, vel_y: float) -> float:
	return Walks.of("montjuic").dog_slope_mult(self, y, vel_y) if lvl == "montjuic" else 1.0


func on_frisbee_caught(air: bool) -> void:
	FreedomGames.on_frisbee_caught(self, air)


func on_frisbee_returned(left: int) -> void:
	FreedomGames.on_frisbee_returned(self, left)


func on_ball_grabbed() -> void:
	var snatched: bool = is_instance_valid(ball) and ball.state == ball.State.CARRIED and ball.snatched
	float_text(dog.global_position, I18n.t("w_snatched") if snatched else I18n.t("w_got_it"), Color(0.85, 1.0, 0.85))


func on_ball_returned(thrower: Node2D) -> void:
	# returning to your OWN owner is the fetch; returning another owner's
	# ball is a neighbourly bonus
	var mine := thrower == human
	romp_catches += 1
	var reward := 3 if mine else 4
	# taken on the bounce, and brought back quick: each worth more
	var b: Node2D = ball if mine else npc_ball
	var extra := ""
	if is_instance_valid(b):
		if b.snatched:
			reward += 2
			extra = " " + I18n.t("w_on_the_bounce")
		if b.out_t < b.QUICK_S:
			reward += 2
			extra += " " + I18n.t("w_quick")
	bones += reward
	Sfx.play("fetch")
	combo.add("FETCH", reward)
	float_text(thrower.global_position, (I18n.t("w_good_dog_2") % [extra, reward]) if mine else (I18n.t("w_shared") % reward), Color(0.8, 1.0, 0.8))
	if mine and is_instance_valid(thrower):
		human.throw_pose()
	if romp_catches >= romp_target and not romp_done:
		romp_done = true
		bones += 10
		feed.say(I18n.t("w_good_fetch_10"), EventFeed.Tone.GOOD)
		_slowmo()


# Once both are clear of it on the way home, the gate shuts behind them and
# stays shut: a body across its mouth that she and your human cannot pass, and
# a word from your human if she noses at it.
func _tick_gate(delta: float) -> void:
	gate_say_cd = maxf(0.0, gate_say_cd - delta)
	if gate_body == null:
		if dog.global_position.y > GATE_Y + GATE_CLEAR and human.global_position.y > GATE_Y + GATE_CLEAR \
				and not _pairs_leaving():
			_shut_gate()
		return
	gate_shut = minf(1.0, gate_shut + delta / GATE_SHUT_S)
	var d := dog.global_position
	if gate_say_cd <= 0.0 and d.y < GATE_Y + 40.0 and d.x > gate_l - 20.0 and d.x < gate_r + 20.0:
		gate_say_cd = 6.0
		human.notice(I18n.t("w_home_is_this_way"), 1.4)


# somebody else is still on the way out of the park: the gate waits for them
func _pairs_leaving() -> bool:
	for pair: Node2D in get_tree().get_nodes_in_group("pairs"):
		if not pair.is_queued_for_deletion() and pair.is_park_lifecycle_active():
			return true
	return false


func _shut_gate() -> void:
	var gl := minf(gate_l, walk_edges(GATE_Y).x)
	var gr := maxf(gate_r, walk_edges(GATE_Y).y)
	gate_body = StaticBody2D.new()
	gate_body.collision_layer = 1
	gate_body.position = Vector2((gl + gr) * 0.5, GATE_Y + 6.0)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(gr - gl + 60.0, 16.0)
	cs.shape = sh
	gate_body.add_child(cs)
	add_child(gate_body)
	Sfx.play("gat_clang", 1.5, -14.0)


func _enter_home() -> void:
	if auto_walk:
		print("AUTOWALK reached HOME leg at t=%.1f" % elapsed)
	phase = "home"
	FreedomGames.end(self)
	# a walkway or escalator that carries the way out (L'Estacio, Montjuic, Els
	# Bunquers): going home your human walks beside it, not against it, where
	# it held them at its foot. L'Aeroport stops its walkway for the chase and
	# El Metro routes its own stairs.
	if lvl in CONVEYOR_BESIDE_HOME and conveyor_zone.size.y > 0.0 and conveyor_dir.y < 0.0 \
			and not owner_keepouts.has(conveyor_zone):
		owner_keepouts.append(conveyor_zone)
	leash.detached = false
	leash.resnap()
	leash.visible = true
	human.unpark()
	if is_instance_valid(ball):
		ball.queue_free()
	if is_instance_valid(npc_ball):
		npc_ball.queue_free()
	dog_carrying = false
	for fd in get_tree().get_nodes_in_group("freedogs"):
		fd.queue_free()
	# Brutus too: left behind, he went on stealing bones off-screen all the
	# way home
	if is_instance_valid(rival):
		rival.queue_free()
	rival = null
	_prepare_pairs_for_home(get_tree().get_nodes_in_group("pairs"))
	# the runaway: Tofu is loose on the way home, to be herded south from
	# hiding spot to hiding spot until she reaches HOME
	var route: Dictionary = TofuRoute.plan(self) if tofu_quest_active and not tofu_home else {}
	var spots: Array[Vector2] = route.get("spots", [] as Array[Vector2])
	if not spots.is_empty():
		var tf := Node2D.new()
		tf.set_script(load("res://entities/tofu.gd"))
		tf.z_index = 9
		add_child(tf)
		tf.setup(self, dog, spots, route["routes"])
		float_text(spots[0], I18n.t("w_tofu_got_out_again_can_you_bring_her"), Color(1, 0.85, 0.7), POP_SAY)
	if chase_active:
		HomeChase.begin(self)
	else:
		feed.say(I18n.t("w_let_s_go_home"), EventFeed.Tone.PLAIN)


func _chase(delta: float) -> void:
	HomeChase.tick(self, delta)


func _finish_walk() -> void:
	Goals.finish_walk(self)


func begin_departure() -> void:
	Arrival.note_start(self)


func complete_tutorial() -> bool:
	return Goals.complete_tutorial(self)


func _finish_tutorial_walk() -> void:
	Goals.finish_tutorial_walk(self)


func _results_rows() -> Array:
	return Goals.results_rows(self)


func results_data() -> Dictionary:
	return results


func on_bark(pos: Vector2) -> void:
	barks_done += 1
	# a bark takes the dare on offer (systems/challenge.gd)
	if challenge != null and challenge.phase == "offer" and challenge.waiting:
		challenge.accept()
		feed.say(I18n.t("w_dare_on_get_set"), EventFeed.Tone.LOUD)
	mood.bump(Mood.M.BARKY, 0.22)
	Sfx.bark()
	# the plaça's pigeon game scores the burst before the bark scatters them
	if pigeon_game != null:
		pigeon_game.on_bark(self, pos)
	# the clearing's squirrel, barked at up its tree
	if squirrel_game != null:
		squirrel_game.on_bark(self, pos)
	if human.global_position.distance_to(pos) < 170.0:
		human.halt(0.8)
	for s in get_tree().get_nodes_in_group("squirrels"):
		if s.global_position.distance_to(pos) < 200.0:
			s.scare()
	for p in get_tree().get_nodes_in_group("pigeons"):
		if p.global_position.distance_to(pos) < 200.0:
			p.scare()
	for rv in get_tree().get_nodes_in_group("rivals"):
		if rv.global_position.distance_to(pos) < 132.0:
			rv.scare()
	for wc in get_tree().get_nodes_in_group("wallcats"):
		if wc.global_position.distance_to(pos) < 150.0:
			wc.scare()
	# the shell game packs up at a bark
	if rambla() and not shell_game.is_empty() and not bool(shell_game["done"]) \
			and (shell_game["pos"] as Vector2).distance_to(pos) < 130.0:
		_bust_shells("a bark")
	# a pickpocket who is only sizing someone up thinks better of it
	for pp in get_tree().get_nodes_in_group("pickpockets"):
		if pp.global_position.distance_to(pos) < pp.BARK_R:
			pp.scare()
	# barking at a boar is a bad idea
	for bo in get_tree().get_nodes_in_group("boars"):
		if bo.global_position.distance_to(pos) < bo.BARK_R:
			bo.provoke()
	# in the scrapyard, YOUR bark is noise too
	for g in get_tree().get_nodes_in_group("guards"):
		g.hear_noise(pos, 230.0)
	if furgoneta.x < INF:
		Walks.part("res://systems/furgoneta.gd").on_bark(self, pos)
	if jackhammer != null and jackhammer.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_jackhammer_bark_2"), Color(1.0, 0.92, 0.45))
		_update_hud()
	if awning_dump != null and awning_dump.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_rain_bark_2"), Color(1.0, 0.92, 0.45))
		_update_hud()
	if fisherman != null and fisherman.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_gull_bark_2"), Color(1.0, 0.92, 0.45))
		_update_hud()
	if luggage_trolley != null and luggage_trolley.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_trolley_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(luggage_trolley.chaser_pos + Vector2(0.0, -32.0), I18n.t("w_stop_that_cart"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if waiter != null and waiter.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_waiter_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(waiter.pos + Vector2(0.0, -32.0), I18n.t("w_hey_hands_off"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if cone_dog != null and cone_dog.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_cone_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(cone_dog.pos + Vector2(0.0, -32.0), I18n.t("w_yip"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if unicyclist != null and unicyclist.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_unicycle_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(unicyclist.pos + Vector2(0.0, -32.0), I18n.t("w_phew_close_one"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if trail_runner != null and trail_runner.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_runner_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(trail_runner.pos + Vector2(0.0, -32.0), I18n.t("w_faster_than_me"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if lost_tourist != null and lost_tourist.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_tourist_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(lost_tourist.pos + Vector2(0.0, -32.0), I18n.t("w_not_that_way"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if surfer != null and surfer.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_surfer_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(surfer.pos + Vector2(0.0, -32.0), I18n.t("w_nice_wave_buddy"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if wild_boar != null and wild_boar.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_boar_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(wild_boar.pos + Vector2(0.0, -32.0), I18n.t("w_snort_snort_2"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if gegant != null and gegant.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_giant_dance_2"), Color(1.0, 0.92, 0.45))
		float_text(gegant.pos + Vector2(0.0, -32.0), I18n.t("w_dance_with_us_visca"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if castanyera != null and castanyera.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_chestnut_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(castanyera.pos + Vector2(0.0, -32.0), I18n.t("w_oh_what_a_cutie"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if gardener != null and gardener.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_gardener_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(gardener.pos + Vector2(0.0, -32.0), I18n.t("w_oof_that_startled_me"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if forklift != null and forklift.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_forklift_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(forklift.pos + Vector2(0.0, -32.0), I18n.t("w_brakes_brakes"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if scooter != null and scooter.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_scooter_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(scooter.pos + Vector2(0.0, -32.0), I18n.t("w_easy_on_the_brakes"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if boletaire != null and boletaire.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_forager_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(boletaire.pos + Vector2(0.0, -32.0), I18n.t("w_yikes_you_spooked_me"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if florista != null and florista.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_florist_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(florista.pos + Vector2(0.0, -32.0), I18n.t("w_oh_what_a_fright"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if ornitoleg != null and ornitoleg.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_birder_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(ornitoleg.pos + Vector2(0.0, -32.0), I18n.t("w_goodness_what_a_fright"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if escombriaire != null and escombriaire.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_sweeper_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(escombriaire.pos + Vector2(0.0, -32.0), I18n.t("w_gosh_you_startled_me"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if botanic != null and botanic.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_botanist_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(botanic.pos + Vector2(0.0, -32.0), I18n.t("w_oh_you_scared_me"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if banderer != null and banderer.on_bark(pos):
		bones += 2
		combo.add("BARK", 2)
		Sfx.play("star", 1.2, -4.0)
		float_text(pos + Vector2(0.0, -20.0), I18n.t("w_banderer_bark_2"), Color(1.0, 0.92, 0.45))
		float_text(banderer.pos + Vector2(0.0, -32.0), I18n.t("w_come_on_team"), Color(0.96, 0.94, 0.88), POP_SAY)
		_update_hud()
	if walk_mod != null and walk_mod.has_method("on_bark"):
		walk_mod.on_bark(self, pos)


# A retractable reel winds slack in briskly; against a taut rope its spring
# only draws in gently, so a "click!" never yanks the dog, yet a dog being
# towed along is still slowly brought in (with no give at all the leash only
# ever lengthened, and an idle dog trailed out into the bike lanes). A
# deliberate haul (the nag) pulls a taut rope in at full speed.
const REEL_RATE := 150.0
const REEL_TAUT_RATE := 45.0


func _tick_reel_length(delta: float) -> void:
	var rate := REEL_RATE
	if leash_target < leash_len and not leash_haul and leash.used_length() >= leash_len:
		rate = REEL_TAUT_RATE
	if leash_target < leash_len and dog != null and dog.has_method("reel_mult"):
		rate *= dog.reel_mult()
	leash_len = move_toward(leash_len, leash_target, rate * delta)
	if is_equal_approx(leash_len, leash_target):
		leash_haul = false
	leash.rest_len = leash_len


func set_leash_target(v: float, haul := false) -> void:
	leash_target = clampf(v, 150.0, 440.0)
	leash_haul = haul


func nearest_bench(pos: Vector2):
	var best = null
	var best_d := 380.0
	for bi in range(benches.size()):
		if wrecked.has("bench_%d" % bi):
			continue
		var b := benches[bi]
		var d := pos.distance_to(b)
		if d < best_d:
			best_d = d
			best = b
	return best


# your human ran out of patience and hauled her in: a step back and a short
# leash (human.gd/_correct). What people actually shout at a pulling dog, in
# turn so it never sounds canned (a trainer's "Heel!" is not one of them)
const CORRECTION_CALLS := ["Stop!", "Easy!", "Slow down!"]
var _correction_n := 0


func on_correction(pos: Vector2) -> void:
	Sfx.play("tangle", 0.8, -8.0)
	float_text(pos + Vector2(0, -30), CORRECTION_CALLS[_correction_n % CORRECTION_CALLS.size()], Color(1, 0.85, 0.75))
	_correction_n += 1


# ...but she was dug in for it, and it is him that lurches
func on_correction_braced(pos: Vector2) -> void:
	Sfx.play("bump", 0.9, -8.0)
	bones += 3
	combo.add("BRACED", 4)
	float_text(pos + Vector2(0, -30), I18n.t("w_held_firm_3"), Color(0.7, 1.0, 0.75))
	_update_hud()


# She dug in and yanked your human back. A save only when it saved the phone:
# a bike or the road train was really coming at them (systems/saves.gd).
func on_stumble_save(pos: Vector2) -> void:
	if not stumble_saved_phone(pos):
		return
	streak += 1
	saves_done += 1
	bones += streak
	Sfx.play("save", 1.0 + 0.06 * streak)
	combo.add("SAVE", 5)
	float_text(pos + Vector2(0, -30), I18n.t("w_nice_save") % streak, Color(0.7, 1.0, 0.75))
	_slowmo()
	_update_hud()


func stumble_saved_phone(pos: Vector2) -> bool:
	for b in get_tree().get_nodes_in_group("bikes"):
		# a kid on a scooter bumps him, it never costs the phone
		if String(b.get("kind")) != "bike" or bool(b.get("hit_done")):
			continue
		var lane_vel: Vector2 = b.lane_vel() if b.has_method("lane_vel") else b.get("vel")
		if Saves.threatens(b.global_position, lane_vel, pos, Saves.HORIZON, Saves.RADIUS):
			return true
	if has_meta("train"):
		var tr = get_meta("train")
		if is_instance_valid(tr) and not bool(tr.get("hit_done")):
			if Saves.train_threatens(tr.rect(), float(tr.dir), tr.SPEED, pos, Saves.HORIZON, 30.0):
				return true
	return false


# She brought your human's hat back (entities/sunhat.gd): it goes back on,
# and they are delighted with her.
func on_hat_returned(_pos: Vector2) -> void:
	human.hat_off = false
	human.patience = 1.0
	bones += 6
	combo.add("HAT", 5)
	Sfx.play("fetch", 1.1)
	float_text(human.global_position + Vector2(0, -34), I18n.t("w_you_found_my_hat_good_dog"), Color(1, 1, 1), POP_SAY)
	feed.say(I18n.t("w_hat_returned"), EventFeed.Tone.GOOD)
	_update_hud()


# She pounced on a paper bag blowing along Montjuïc's path
# (entities/litter.gd).
func on_litter_caught(pos: Vector2) -> void:
	bones += 2
	combo.add("POUNCE", 2)
	Sfx.play("rustle", 0.8)
	float_text(pos + Vector2(0, -24), I18n.t("w_got_it_2"), Color(0.95, 0.88, 0.7))


func _slowmo() -> void:
	if Engine.time_scale < 0.99:
		return
	Engine.time_scale = SLOWMO_SCALE
	# 0.35s of real time, measured in scaled game time rather than on the wall
	# clock: a real-time timer let a slow machine spend more game frames in
	# slow motion than a fast one, so the same walk played out differently (#6)
	var t := get_tree().create_timer(SLOWMO_SECS * SLOWMO_SCALE, true, false, false)
	t.timeout.connect(func() -> void: Engine.time_scale = 1.0)


func crack_phone(pos: Vector2) -> void:
	if auto_walk:
		return  # the attract/CI bot carries an unbreakable phone
	Sfx.play("crack", 1.0, -2.0)
	phone_hp -= 1
	if _soak_t0 >= 0.0:
		_soak_cracks += 1
		print("SOAK crack t=%.2f phone_hp=%d" % [elapsed - _soak_t0, phone_hp])
	streak = 0
	shake_t = 1.0
	_update_hud()
	float_text(pos, I18n.t("w_phone_cracked"), Color(1, 0.45, 0.4))
	if phone_hp > 0:
		Tips.show(self, "crack")
	if phone_hp <= 0:
		_death(I18n.t("death_phone"), "phone")


func close_call(pos: Vector2) -> void:
	bones += 1
	close_calls += 1
	Sfx.play("save", 1.15)
	combo.add("CLOSE", 2)
	float_text(pos, I18n.t("w_close_call_1"), Color(0.75, 0.9, 1.0))
	_update_hud()


# a world label rises this far (world px) over its life
const FLOAT_RISE := 44.0


var pops: Node2D


# What the world says, at the place it said it: a speech bubble when `kind`
# is POP_SAY, a score chip when the text ends in +N or -N, otherwise a sound
# (world/pops_layer.gd).
func float_text(pos: Vector2, text: String, color: Color = Color.WHITE, kind := -1) -> void:
	_pops_layer()
	var k: int = kind if kind >= 0 else PopsLayer.classify(text)
	text = I18n.of_english(text)
	var sz := Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 30.0, 30.0)
	var at := clear_of_feed(pos + Vector2(-sz.x * 0.5, -40.0), sz) + Vector2(sz.x * 0.5, 30.0)
	var p: Dictionary = pops.add(at, text, color, k)
	if k == PopsLayer.Kind.SAY and String(p.text) == text and float(p.t) == 0.0:
		var by: Variant = _speaker_at(pos)
		if by != null:
			pops.follow(p, by, at)


# Who is talking, from where the words were put: every line is put straight
# above whoever says it, so theirs is the only place with that very x. The
# bubble then goes with them (a rider's "On your left!" hung in the air long
# after the rider had gone). Null for a line from somewhere that stands still.
const EVENT_PEOPLE := ["angels_skate", "banderer", "boletaire", "botanic", "castanyera", "escombriaire", "espanya_bubble",
	"florista", "gardener", "guitarrista", "lost_tourist", "luggage_trolley", "ornitoleg", "scooter", "skater", "surfer",
	"trail_runner", "unicyclist", "waiter"]
# and those of them who are not there until they come on
const COMES_ON := ["castanyera", "guitarrista", "lost_tourist", "surfer"]
const SPEAKER_GROUPS := ["bikes", "tourists", "challengers", "rivals", "pickpockets"]
const SPEAKERS_WITH_POS := ["banderer", "boletaire", "botanic", "castanyera", "cone_dog", "escombriaire", "florista", "forklift", "gardener", "gegant", "lost_tourist", "mercat_cart", "ornitoleg", "petanca", "scooter", "surfer", "trail_runner", "unicyclist", "volleyball", "waiter", "wild_boar", "skater", "espanya_bubble"]


func _speaker_at(at: Vector2) -> Variant:
	if human != null and _says_it(human.global_position, at):
		return human
	for g: String in SPEAKER_GROUPS:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n is Node2D and _says_it((n as Node2D).global_position, at):
				return n
	for pair: Node in get_tree().get_nodes_in_group("pairs"):
		var o: Variant = pair.get("npc_owner")
		if o is Node2D and is_instance_valid(o) and _says_it((o as Node2D).global_position, at):
			return o
	for prop: String in SPEAKERS_WITH_POS:
		var o: Variant = get(prop)
		if o is Object and is_instance_valid(o) and o.get("pos") is Vector2 and _says_it(o.pos, at):
			return o
	return null


static func _says_it(who: Vector2, at: Vector2) -> bool:
	return who.x == at.x and absf(who.y - at.y) <= 60.0


func _pops_layer() -> Node2D:
	if pops == null:
		pops = PopsLayer.new()
		add_child(pops)
		# SPIKE: turned with a turned camera, so text and bubbles stay upright
		if cam != null:
			pops.rotation = cam.rotation
	return pops


# Your human's bubble (human.bubble holds the line and when it shows), drawn
# by the speech layer with everyone else's; the tail points at their head.
const HUMAN_SAY_Y := -30.0


func _human_speech() -> Dictionary:
	var b: Label = human.bubble
	if b == null or not b.visible or b.text == "":
		return {}
	return {"tip": pops.to_local(human.global_position + Vector2(0.0, HUMAN_SAY_Y)), "text": b.text}


# A world label at the owner or the dog sits near the middle of the screen,
# which is where the feed is (#66). If the label, over its whole rise, would
# cross a line the feed is showing, it goes up above that line instead.
# at: the label's top-left in world space; size: its size in world px.
func clear_of_feed(at: Vector2, size: Vector2) -> Vector2:
	if feed == null:
		return at
	var xf := get_viewport().get_canvas_transform()
	var zoom := xf.get_scale().y
	var vs := get_viewport_rect().size
	var p := at
	# the lines are stacked downward, so rising above one can land on the one
	# above it: check again until clear
	for _pass in range(4):
		var s := xf * p
		var span := Rect2(s.x, s.y - FLOAT_RISE * zoom, size.x * zoom, (size.y + FLOAT_RISE) * zoom)
		var hit := false
		for r: Rect2 in feed.ink_rects(vs):
			if span.intersects(r):
				p.y -= (span.end.y - r.position.y) / zoom + 4.0
				hit = true
				break
		if not hit:
			break
	return p


# the stand-in canvas for main's own drawing, made fresh each _draw
var _wc: ShapeBatch
# El Mosaic's scenery is static but expensive to tessellate. Retain its
# geometry while still appending it into the live world batch in exact order.
var _mosaic_cache: ShapeBatch
var _mosaic_cache_vt := 1.0e20
var _mosaic_cache_vb := 1.0e20


func _draw() -> void:
	# --drawcost prints what the world costs to draw. Smooth beats pretty, and
	# every visual pass since v1.31 has been signed off with this number rather
	# than a guess - guessing is how the edge treatment quietly grew to over
	# half the frame.
	var _t0 := Time.get_ticks_usec() if _draw_cost_on else 0
	# Every draw call on main goes through one ShapeBatch standing in for the
	# canvas: runs of shapes become one draw call, same pixels
	# (systems/shape_batch.gd), and anything else passes straight through.
	ShapeBatch.world_lod = true
	_wc = ShapeBatch.new(self)
	_draw_world()
	_wc.flush()
	ShapeBatch.world_lod = false
	if _draw_cost_on:
		last_draw_us = Time.get_ticks_usec() - _t0
		_draw_us += last_draw_us
		_draw_n += 1
		if _draw_n >= 60:
			print("DRAWCOST %s %dus avg over %d draws" % [lvl, _draw_us / _draw_n, _draw_n])
			_draw_us = 0
			_draw_n = 0


# El Besòs's waymarker posts (systems/besos.gd); tests ask main
func _draw_besos_post(c: Object, h: Dictionary) -> void:
	Walks.of("besos").draw_post(self, c, h)


# El Besòs's river (systems/besos.gd); tests ask main
func _draw_besos(vt: float, vb: float) -> void:
	Walks.of("besos").draw_river(self, vt, vb)
	Walks.of("besos").draw_moving_ground(self, _wc, vt, vb)


# Sections of the world pass that do not move - the furniture, a hall's stalls,
# a park's borders - are redrawn with it at about 30 fps for what does. Each is
# recorded once for the whole walk and replayed in its place in the pass: the
# same shapes and the same canvas calls in the same order, the long runs from
# the GPU's own copy (ShapeBatch.append_to). A section too big to keep whole
# (SECTION_WHOLE vertices; only the beach's promenade) is recorded for the view
# and SECTION_BAND past it instead, again each time the camera has gone that
# far. Either is recorded again when its key changes (the weather, night, a
# detour, plus whatever state the section shows). A section on a walk where it
# reads the animation clock is drawn live, found out the first time it is
# recorded.
const SECTION_WHOLE := 250000
const SECTION_BAND := 240.0


class SectionCache:
	var rec: ShapeBatch
	var cam := 1.0e20
	var key := []
	var live := false
	var whole := false


var _sections := {}
# the cross-section's own canvas (world/ground_layer.gd), and what it was last
# drawn for; _ground_live once a walk's cross-section is found to animate
var ground_layer: Node2D
var _ground_live := false
var _ground_args := []


# Where the smoothed camera is, without the shake: for anything but drawing.
func steady_cam_y() -> float:
	return cam.get_screen_center_position().y - cam.offset.y


# What is on screen, give or take a margin. The camera is smoothed
# (level_build), so after a jump - a shot, a restart, the turn for home - the
# screen trails cam.position by hundreds of pixels for a while. Everything
# culled to the view covers both where the camera is heading and where the
# screen really is, or the stretch on screen is drawn for the one and the
# rest of the view stays bare.
func view_lo(margin: float) -> float:
	return minf(cam.position.y, cam.get_screen_center_position().y) - margin - _rot_pad()


func view_hi(margin: float) -> float:
	return maxf(cam.position.y, cam.get_screen_center_position().y) + margin + _rot_pad()


# SPIKE: a turned camera sees further up and down the world than its height
func _rot_pad() -> float:
	if cam == null or cam.rotation == 0.0:
		return 0.0
	var half := get_viewport_rect().size / (2.0 * cam.zoom)
	return half.x * absf(sin(cam.rotation)) + half.y * absf(cos(cam.rotation)) - half.y


# Words over a thing in the world, centered in `w`, upright on the screen
# whichever way the street runs on it: La Diagonal's camera is turned, and its
# words lay along the street.
func world_text(c: ShapeBatch, f: Font, at: Vector2, off: Vector2, txt: String, w: float, px: int, col: Color) -> void:
	var turn: float = cam.rotation if cam != null else 0.0
	if turn == 0.0:
		c.draw_string(f, at + off, txt, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)
		return
	c.draw_set_transform(at, turn)
	c.draw_string(f, off, txt, HORIZONTAL_ALIGNMENT_CENTER, w, px, col)
	c.draw_set_transform(Vector2.ZERO)


# The cross-section, on its own canvas behind main's when it does not animate
# (world/ground_layer.gd draws the whole walk's, once), and the world pass
# draws nothing for it. The first time, it is recorded to see whether it reads
# the animation clock; if it does, it is drawn in the world pass every time.
func _draw_ground(top: float, bottom: float, ctop: float, vt: float, vb: float) -> void:
	if not _ground_live and ground_layer != null and not ground_layer.on:
		var rec := ShapeBatch.new()
		if _wc != null:
			rec.lod = _wc.lod
		var keep := _wc
		_wc = rec
		var reads := AnimClock.reads
		_draw_cross_section(top, bottom, ctop, vt, vb)
		_wc = keep
		_ground_live = AnimClock.reads != reads
	if _ground_live or ground_layer == null:
		_draw_cross_section(top, bottom, ctop, vt, vb)
		if walk_mod != null and walk_mod.has_method("draw_moving_ground"):
			walk_mod.draw_moving_ground(self, _wc, vt, vb)
		return
	if not ground_layer.on:
		_ground_args = [top, bottom, ctop]
		ground_layer.on = true
		ground_layer.tick()
	# what moves on it: a sea's waves, a river's reeds
	if walk_mod != null and walk_mod.has_method("draw_moving_ground"):
		walk_mod.draw_moving_ground(self, _wc, vt, vb)


# the ground canvas's picture (world/ground_layer.gd draws it through this)
func draw_ground_onto(b: ShapeBatch, vt: float, vb: float) -> void:
	if _ground_args.is_empty():
		return
	var keep := _wc
	_wc = b
	_draw_cross_section(float(_ground_args[0]), float(_ground_args[1]), float(_ground_args[2]), vt, vb)
	_wc = keep


# draw.call(vt, vb) draws the section onto _wc
func _draw_section(sec: String, key: Array, vt: float, vb: float, draw: Callable) -> void:
	var sc: SectionCache = _sections.get(sec)
	if sc == null:
		sc = SectionCache.new()
		_sections[sec] = sc
	if sc.live:
		draw.call(vt, vb)
		return
	var want_lod := _wc.lod if _wc != null else false
	var full := [Game.weather, Game.hour, detour_active, tutorial_mode, want_lod, wrecked.size()] + key
	var cy: float = cam.position.y
	if sc.rec == null or full != sc.key or (not sc.whole and absf(cy - sc.cam) > SECTION_BAND):
		var rec := ShapeBatch.new()
		rec.lod = want_lod
		var keep := _wc
		_wc = rec
		var reads := AnimClock.reads
		draw.call(freedom_lo - 900.0, START_Y + 900.0)
		sc.whole = rec.size() <= SECTION_WHOLE
		if not sc.whole:
			rec = ShapeBatch.new()
			rec.lod = want_lod
			_wc = rec
			draw.call(vt - SECTION_BAND, vb + SECTION_BAND)
		_wc = keep
		if AnimClock.reads != reads:
			sc.live = true
			sc.rec = null
			draw.call(vt, vb)
			return
		rec.freeze()
		sc.rec = rec
		sc.cam = cy
		sc.key = full
	sc.rec.append_to(_wc)


# Everything there is to pick up: snacks, sweets, letters, the ham, the prize,
# and the parcel with its drop-off. After the furniture and whatever lies on
# the ground: El Poble Espanyol's porró was under its table, Les Obres' prize
# and S under the wet slab, its ham under the zebra crossing.
func _draw_pickups(vt: float, vb: float) -> void:
	# the dropped snack: half a dürüm, unmistakably Barcelona pavement and
	# unmistakably worth eating off it, unless the walk has a snack of its own
	for k in kebabs:
		if k.eaten or k.pos.y < vt - 30.0 or k.pos.y > vb + 30.0:
			continue
		var kp: Vector2 = k.pos
		if walk_mod != null and walk_mod.has_method("draw_snack"):
			walk_mod.draw_snack(self, _wc, kp)
			continue
		JunkArt.snack(self, _wc, kp, "durum")
	# candy: shiny wrapped sweets - tempting, forbidden, faintly glinting
	for ci in range(candy.size()):
		var c: Dictionary = candy[ci]
		if c.eaten or c.pos.y < vt - 20.0 or c.pos.y > vb + 20.0:
			continue
		contact_shadow(_wc, c.pos, 8.0, 3.0, 0.20)
		JunkArt.draw(_wc, ["sweet_red", "sweet_blue", "sweet_violet"][ci % 3], c.pos, Vector2.from_angle(float(ci) * 1.7))
		_wc.draw_circle(c.pos + Vector2(-2, -2), 1.8, Color(1, 1, 1, 0.24 + 0.24 * sin(prize_glow + ci)))
	TonyHawk.draw_world(self, _wc, font, vt, vb)
	# the hazardous prize: a glinting collectible with a beckoning ring
	if not prize_taken and prize_pos.x < INF and prize_pos.y > vt - 40.0 and prize_pos.y < vb + 40.0:
		var pg := 0.5 + 0.5 * sin(prize_glow)
		_wc.draw_arc(prize_pos, 16.0 + pg * 5.0, 0, TAU, 20, Color(1.0, 0.85, 0.3, 0.35 + pg * 0.3), 2.0)
		_wc.draw_circle(prize_pos, 7.0, Color(0.95, 0.8, 0.35))
		_wc.draw_circle(prize_pos + Vector2(-2, -2), 2.5, Color(1, 0.97, 0.85))
		world_text(_wc, font, prize_pos, Vector2(-30, -22), "!", 60, 18, Color(1, 0.9, 0.5))
	# carry mission: the parcel where it waits, the drop-off marker, and
	# the parcel riding in Millie's mouth while she totes it
	if carry_pickup.x < INF and carry_state < 2:
		if carry_state == 0:
			contact_shadow(_wc, carry_pickup, 9.0, 4.0, 0.22)
			JunkArt.draw(_wc, "parcel", carry_pickup, Vector2.from_angle(-0.25))
		# the drop-off: a doormat with a downward chevron
		var dp := 0.5 + 0.5 * sin(prize_glow)
		_wc.draw_rect(Rect2(carry_drop.x - 16.0, carry_drop.y - 10.0, 32.0, 20.0), Color(0.35, 0.4, 0.5, 0.4 + dp * 0.25))
		_wc.draw_rect(Rect2(carry_drop.x - 16.0, carry_drop.y - 10.0, 32.0, 20.0), Color(0.7, 0.8, 0.95, 0.5), false, 2.0)
		world_text(_wc, font, carry_drop, Vector2(-40, -16), I18n.t("w_drop_here"), 80, 13, Color(0.8, 0.9, 1.0, 0.8))
	if carry_state == 1:
		var mp: Vector2 = dog.global_position + dog.facing * 20.0
		JunkArt.draw(_wc, "parcel", mp, dog.facing.orthogonal())


# the furniture: posts and trees' ground, bins, tables, benches, chairs,
# fountains and stalls (the world pass, through _draw_section)
func _draw_furniture(vt: float, vb: float) -> void:
	# lampposts downtown, trees in the park, palms by the sea
	# (same physics, different soul); at night their light is
	# world/light_layer.gd's
	for i in range(deco_pole_count):
		if wrecked.has("pole_%d" % i):
			continue
		var p := poles[i]
		if p.y < vt - 60.0 or p.y > vb + 60.0:
			continue
		# a tree's crown is the canopy layer's (world/canopylayer.gd); here
		# only what lies on the ground
		var tk := pole_tree(i)
		if tk != TREE_NONE:
			_draw_tree_ground(_wc, p, i, tk)
			continue
		if tutorial_mode:
			_draw_lamppost(p)       # the lesson posts are lampposts, as the cards say
		elif walk_mod != null and walk_mod.has_method("draw_column"):
			walk_mod.draw_column(self, _wc, p)
		else:
			_draw_lamppost(p)
	# litter bins: the ONLY thing the owner will throw a bag into. Barcelona's
	# own steel basket unless the walk draws its own (draw_bin)
	for bn in bins:
		if bn.y < vt - 40.0 or bn.y > vb + 40.0:
			continue
		if walk_mod != null and walk_mod.has_method("draw_bin"):
			walk_mod.draw_bin(self, _wc, bn)
			continue
		_draw_paperera(bn)
	# cafe tables with a little service on them
	for tb in tables:
		if tb.y < vt - 40.0 or tb.y > vb + 40.0:
			continue
		if walk_mod != null and walk_mod.has_method("draw_table"):
			walk_mod.draw_table(self, _wc, tb)
			continue
		contact_shadow(_wc, tb, 14.0, 9.0, 0.20)
		# a bistro table: a pale marble top in a dark metal rim, its lit edge on
		# the upper-left. (A grey top the colour of the paving, with a round
		# cup and a highlight disc on it, read as a face looking up at you.)
		_wc.draw_circle(tb + Vector2(0.6, 0.8), 14.0, Color(0.20, 0.20, 0.22))
		_wc.draw_circle(tb + Vector2(-0.3, -0.3), 12.4, Color(0.90, 0.88, 0.84))
		_wc.arc(tb + Vector2(-0.3, -0.3), 12.4, PI * 0.1, PI * 0.9, 8, Color(0.74, 0.72, 0.68), 2.0)
		_wc.draw_line(tb + Vector2(-6, -2), tb + Vector2(2, 5), Color(0.78, 0.76, 0.74, 0.7), 1.0)
		# a coffee in a small cup on its saucer, the handle out to the side
		var cup := tb + Vector2(4.5, -4)
		_wc.draw_circle(cup, 3.6, Color(0.76, 0.74, 0.70))
		_wc.draw_circle(cup, 2.3, Color(0.36, 0.22, 0.12))
		_wc.draw_line(cup + Vector2(2.4, 0.8), cup + Vector2(4.6, 1.8), Color(0.76, 0.74, 0.70), 1.6)
		# then whatever else they ordered: a croissant, or a glass of water
		if int(absf(tb.x * 0.13 + tb.y * 0.07)) % 2 == 0:
			var cr := tb + Vector2(-4.0, 4.0)
			_wc.arc(cr, 3.2, PI * 0.1, PI * 1.1, 7, Color(0.70, 0.44, 0.16), 3.6)
			_wc.arc(cr, 3.2, PI * 0.3, PI * 0.9, 5, Color(0.90, 0.66, 0.30), 1.6)
		else:
			var gl := tb + Vector2(-4.0, 4.5)
			_wc.draw_circle(gl, 2.8, Color(0.60, 0.76, 0.84, 0.8))
			_wc.arc(gl, 2.8, PI * 1.1, PI * 1.6, 5, Color(1, 1, 1, 0.9), 1.0)
		_wc.draw_rect(Rect2(tb.x - 8.0, tb.y - 6.0, 5.0, 3.0), Color(0.92, 0.82, 0.56))
	# the beach terraces' canopies and the parasols over the tables are
	# overhead (draw_overhead_piece); here only the shade a parasol casts
	if parasols_up():
		for pa in parasols:
			if pa.y < vt - PARASOL_R - 30.0 or pa.y > vb + PARASOL_R + 30.0:
				continue
			_wc.circle(pa + Shade.light * 16.0, PARASOL_R * 0.92, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.16))
	# benches
	# benches: three slats on cast-iron ends, each slat a soft plank lit on
	# its upper-left, and the shadow of something knee high
	for bi in range(benches.size()):
		if wrecked.has("bench_%d" % bi):
			continue
		var b := benches[bi]
		if b.y < vt - 60.0 or b.y > vb + 60.0:
			continue
		if walk_mod != null and walk_mod.has_method("draw_bench"):
			walk_mod.draw_bench(self, _wc, b)
			continue
		var bseat := Rect2(b.x - 8.0, b.y - 24.0, 16.0, 48.0)
		box_shadow(_wc, bseat, 4.0, 7.0)
		for ey: float in [-21.0, 17.0]:
			_wc.draw_colored_polygon(round_rect_pts(Rect2(b.x - 10.0, b.y + ey, 20.0, 4.0), 2.0), Color(0.16, 0.16, 0.17))
		for si in range(3):
			var sl := Rect2(b.x - 8.0 + float(si) * 5.5, b.y - 24.0, 5.0, 48.0)
			var wc := Color(0.56, 0.41, 0.27).lightened(0.10 if si == 0 else 0.0).darkened(0.12 if si == 2 else 0.0)
			_wc.draw_colored_polygon(round_rect_pts(sl, 2.2), wc.darkened(0.30))
			_wc.draw_colored_polygon(round_rect_pts(Rect2(sl.position, sl.size - Vector2(1.2, 1.2)), 2.0), wc)
			_wc.draw_line(sl.position + Vector2(1.2, 3.0), sl.position + Vector2(1.2, 20.0), wc.lightened(0.25), 1.2)
		for ey: float in [-19.0, 19.0]:
			for bx: float in [-5.5, 0.0, 5.5]:
				_wc.draw_circle(Vector2(b.x + bx, b.y + ey), 0.9, Color(0.20, 0.18, 0.16))
	for s: Dictionary in bench_sitters:
		var sp: Vector2 = s["pos"]
		if sp.y >= vt - 40.0 and sp.y <= vb + 40.0:
			NpcFigure.person(_wc, sp, s["face"], int(s["key"]), -1.0, {"arms": s["arms"]})
	# terrace chairs: round seats, four legs, a hint of backrest; a toppled
	# one is drawn by ChaseWrecks
	var chair_idx: Array = ChairTopple.pole_index(self) if not wrecked.is_empty() else []
	for chi in range(chairs.size()):
		var ch: Vector2 = chairs[chi]
		if ch.y < vt - 25.0 or ch.y > vb + 25.0:
			continue
		if not chair_idx.is_empty() and wrecked.has("pole_%d" % int(chair_idx[chi])):
			continue
		var seat: Vector2 = ch
		if terrace_kick > 0.0 and lvl == "partit" and ch.distance_to(Walks.of("partit").DECK.get_center()) < 220.0:
			seat += Vector2(-8.0 * sin(terrace_kick * 14.0), 0.0)
		for lg in [Vector2(-5, -5), Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]:
			_wc.draw_circle(seat + lg, 1.5, Color(0.35, 0.27, 0.18))
		_wc.draw_circle(seat, 6.5, Color(0.58, 0.44, 0.3))
		_wc.arc(seat, 6.5, PI * 1.15, PI * 1.85, 8, Color(0.4, 0.3, 0.2), 3.0)
	# fountains: where the tank refills
	for fi in range(fountains.size()):
		if wrecked.has("fountain_%d" % fi):
			continue
		var f := fountains[fi]
		if lvl == "trail":
			break     # El Bosc drinks from the stream, which draws itself
		if f.y < vt - 80.0 or f.y > vb + 80.0:
			continue
		if rambla():
			_draw_canaletes(f)
			continue
		if lvl == "reial":
			continue      # the Three Graces fountain draws with Plaça Reial
		if walk_mod != null and walk_mod.has_method("draw_fountain"):
			walk_mod.draw_fountain(self, f)
			continue
		if lvl == "partit" and f.distance_to(Walks.of("partit").BOWL) < 1.0:
			_draw_water_bowl(f)
			continue
		# a drinking fountain: a stone bowl on a post, water in it, the
		# spout, and the wet patch it always leaves on the paving
		_wc.draw_circle(f + Vector2(14, 8), 6.0, Color(0.45, 0.6, 0.7, 0.45))
		_wc.draw_circle(f + Vector2(19, 12), 3.5, Color(0.45, 0.6, 0.7, 0.35))
		contact_shadow(_wc, f, 12.0, 8.0, 0.22)
		_wc.draw_circle(f + Vector2(0.8, 1.0), 12.5, Color(0.40, 0.44, 0.46))
		_wc.draw_circle(f + Vector2(-0.4, -0.4), 11.4, Color(0.60, 0.64, 0.66))
		_wc.draw_circle(f + Vector2(-3.5, -3.5), 5.0, Color(0.72, 0.76, 0.78))
		_wc.draw_circle(f + Vector2(0.6, 0.6), 7.8, Color(0.26, 0.40, 0.50))
		_wc.draw_circle(f, 7.0, Color(0.38, 0.58, 0.70))
		_wc.draw_circle(f + Vector2(-2.4, -2.0), 2.4, Color(0.80, 0.92, 0.98, 0.85))
		_wc.draw_line(f + Vector2(0, -12), f + Vector2(0, -5), Color(0.30, 0.32, 0.34), 3.0)
		_wc.draw_circle(f + Vector2(0, -4.5), 1.6, Color(0.75, 0.88, 0.95))
	# market stalls: awnings, crates, produce
	for i in range(stalls.size()):
		var st := stalls[i]
		var kind: String = stall_kinds[i] if i < stall_kinds.size() else ""
		# culled first, whatever the kind: a Rambla stall with its browsers
		# round it was drawn the whole length of the walk, every frame
		if st.y < vt - STALL_CULL or st.y > vb + STALL_CULL:
			continue
		if kind == "pingpong":
			_draw_pingpong(st)
			continue
		if walk_mod != null and walk_mod.has_method("draw_stall"):
			walk_mod.draw_stall(self, st, kind, i)
			continue
		if kind != "":
			_draw_rambla_stall(st, kind, i)
			continue
		var sr := Rect2(st.x - 48, st.y - 28, 96, 56)
		box_shadow(_wc, sr, 5.0, 12.0)
		clay_slab(_wc, sr, 5.0, Color(0.55, 0.42, 0.3), 3.0)
		# the striped awning along the back, each stripe rounded at its hem
		var acol := Color(0.75, 0.3, 0.28) if i % 2 == 0 else Color(0.32, 0.5, 0.42)
		_wc.draw_rect(Rect2(st.x - 48, st.y - 37, 96, 4), acol.darkened(0.3))
		for s2 in range(6):
			_wc.draw_colored_polygon(round_rect_pts(Rect2(st.x - 48 + s2 * 16.0, st.y - 37, 8, 11), 3.0), acol)
			_wc.draw_colored_polygon(round_rect_pts(Rect2(st.x - 40 + s2 * 16.0, st.y - 37, 8, 11), 3.0), Color(0.94, 0.92, 0.86))
		clay_slab(_wc, Rect2(st.x - 40, st.y - 18, 24, 16), 3.0, Color(0.7, 0.55, 0.35), 2.0)
		for fr: Array in [[Vector2(18, -2), 5.0, Color(0.85, 0.45, 0.3)], [Vector2(30, 6), 5.0, Color(0.9, 0.7, 0.3)],
				[Vector2(6, 10), 4.0, Color(0.5, 0.65, 0.35)]]:
			var fc: Color = fr[2]
			_wc.draw_circle(st + (fr[0] as Vector2) + Vector2(0.6, 0.6), float(fr[1]), fc.darkened(0.3))
			_wc.draw_circle(st + (fr[0] as Vector2), float(fr[1]) - 0.6, fc)
			_wc.draw_circle(st + (fr[0] as Vector2) + Vector2(-1.5, -1.5), float(fr[1]) * 0.35, fc.lightened(0.35))


# the cross-section's two grounds: the green either side and the walkway
func _ground_cols() -> Array:
	var grass := COL_GRASS if lvl == "street" else Color(0.3, 0.45, 0.28)
	var walkway := Color(0.62, 0.55, 0.42)
	if lvl == "street":
		walkway = COL_SIDEWALK
	elif lvl == "market":
		grass = COL_GRASS
		walkway = Color(0.76, 0.73, 0.66)
	elif lvl == "neteja":
		walkway = Color(0.52, 0.50, 0.50)   # a back street's grey setts, still wet
	elif lvl == "station":
		walkway = Walks.of("station").TERRAZZO          # the concourse's polished terrazzo
	elif lvl == "guell":
		walkway = Color(0.80, 0.72, 0.56)   # sandy gravel, the park's own ground
	elif lvl == "trail" or lvl == "boars":
		grass = TRAIL_FLOOR
		walkway = TRAIL_DIRT
	elif lvl == "park" or lvl == "barri":
		walkway = Color(0.74, 0.67, 0.53)   # sandy gravel, as the city's parks are
	elif lvl == "scrap":
		grass = Walks.of("scrap").GRAVEL             # oily gravel up to the fence
	elif lvl == "montjuic":
		grass = Walks.of("montjuic").HILL
		walkway = Walks.of("montjuic").SAULO
	elif lvl == "besos":
		walkway = Color(0.72, 0.68, 0.60)   # the paved river path, warm concrete
	return [grass, walkway]


func grass_col() -> Color:
	return _ground_cols()[0]


func walkway_col() -> Color:
	return _ground_cols()[1]


func _draw_cross_section(top: float, bottom: float, ctop: float, vt: float, vb: float) -> void:
	if walk_mod != null and walk_mod.has_method("draw_cross_section"):
		walk_mod.draw_cross_section(self, _wc, top, bottom, ctop, vt, vb)
		GroundWear.draw(self, _wc, vt, vb)
	else:
		var grass := grass_col()
		var walkway := walkway_col()
		if walk_mod != null and walk_mod.has_method("draw_ground"):
			# Montjuic: the hill only, between its rims; past them, the city below
			walk_mod.draw_ground(self, _wc, vt, vb)
		elif built:
			# only the strips between the paving and the building line: beyond
			# it the edge layer's buildings show (they sit behind the world, so
			# a full-width lawn here hid every one of them, #65)
			_draw_strips(vt, vb, grass)
		else:
			_wc.draw_rect(Rect2(-400, ctop, 2100, bottom - ctop), grass)
		# leaf litter on the forest floor, grass tufts everywhere else
		var tuft_cols: Array = TRAIL_LITTER if (lvl == "trail" or lvl == "boars") else [COL_GRASS_DARK]
		if lvl == "scrap":
			tuft_cols = [Color(0.16, 0.15, 0.14, 0.6)]    # oil dripped into the gravel
		for ti in range(tufts.size()):
			var t: Vector2 = tufts[ti]
			if t.y > vt and t.y < vb and _on_grass_strip(t):
				_wc.draw_circle(t, 5.0, tuft_cols[ti % tuft_cols.size()])
		# the walkway: sidewalk downtown, packed dirt in the park
		if edge_nodes.is_empty():
			# A straight corridor, which is every level until one is authored a
			# bend: one rect and two lines, exactly as before. Kept as its own
			# branch rather than folded into the ribbon so that straight levels
			# pay nothing at all for the ability to curve.
			_wc.draw_rect(Rect2(sw_l, GATE_Y - 40.0, sw_r - sw_l, bottom - GATE_Y), walkway)
			_draw_paving(maxf(vt, GATE_Y - 30.0), vb, walkway)
			if lvl in PANOT_WALKS:
				Panot.flor(_wc, sw_l, sw_r, maxf(vt - Panot.FLOR, GATE_Y - 30.0), vb + Panot.FLOR, PANOT_WALKS[lvl][0], PANOT_WALKS[lvl][1])
			_wc.draw_line(Vector2(sw_l, bottom), Vector2(sw_l, GATE_Y), COL_SEAM, 3.0)
			_wc.draw_line(Vector2(sw_r, bottom), Vector2(sw_r, GATE_Y), COL_SEAM, 3.0)
		elif lvl != "partit" and lvl != "port" and lvl != "reial" and lvl != "vet" and lvl != "tibidabo" and lvl != "raval":
			# (Dia de Partit's asphalt and sidewalks are on the cached edge layer)
			_draw_walk_ribbon(vt, vb, bottom, walkway)
		# wear down the walked line of a plain corridor (world/ground_wear.gd)
		GroundWear.draw(self, _wc, vt, vb)
		if walk_mod != null and walk_mod.has_method("draw_over_walkway"):
			walk_mod.draw_over_walkway(self, _wc, vt, vb)


# A bike lane across the walk, as the city paints one through a promenade:
# asphalt over the roads it crosses, then across the walk itself the bike
# path's red, edged in granite, the cyclists' squares either side, give-way
# teeth facing the riders at the walk's edges, and the round blue bike-lane
# sign at the corners. It joins the walk instead of cutting it. La Rambla's
# junctions, with their zebras, are its own (Rambla.draw_crossing).
const XING_RED := Color(0.47, 0.30, 0.27)
const XING_KERB := Color(0.66, 0.63, 0.58)
const ZEBRA_DEPTH := 46.0        # how far along the side road a zebra runs
const ZEBRA_GAP := 14.0          # between the junction and the zebra


func _draw_bike_lanes(vt: float, vb: float) -> void:
	var xing_col := Color(0.92, 0.90, 0.84, 0.88)
	for i in range(lane_ys.size()):
		var ly: float = lane_ys[i]
		if ly + LANE_HALF + 50.0 < vt or ly - LANE_HALF - 50.0 > vb:
			continue
		if lvl == "street":
			Walks.of("street").draw_crossing(self, _wc, ly)
			continue
		var top := ly - LANE_HALF
		var bot := ly + LANE_HALF
		_wc.draw_rect(Rect2(-400, top, 2100, LANE_HALF * 2.0), COL_ROAD)
		# across the walk: the bike path's red, and the street's own bike
		# lane carried straight through it
		var red_r := sw_r
		_wc.draw_rect(Rect2(sw_l, top, red_r - sw_l, LANE_HALF * 2.0), XING_RED)
		# the dashed centre and the edge lines run only over the roads
		var x := -380.0
		while x < 1700.0:
			if x + 30.0 < sw_l or x > red_r:
				_wc.draw_line(Vector2(x, ly), Vector2(x + 30.0, ly), COL_STRIPE, 3.0)
			x += 70.0
		for ey: float in [top, bot]:
			_wc.draw_line(Vector2(-400, ey), Vector2(sw_l, ey), COL_STRIPE, 2.0)
			_wc.draw_line(Vector2(red_r, ey), Vector2(1700, ey), COL_STRIPE, 2.0)
			# granite edging where the red meets the walk's paving
			_wc.draw_rect(Rect2(sw_l, ey - 3.0, red_r - sw_l, 6.0), XING_KERB)
			_wc.draw_line(Vector2(sw_l, ey + (3.0 if ey == bot else -3.0)), Vector2(red_r, ey + (3.0 if ey == bot else -3.0)),
				Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.25), 1.5)
		# the cyclists' crossing in white squares either side
		for e: float in [-1.0, 1.0]:
			BikePaint.squares(_wc, Vector2(sw_l - 30.0, ly + e * (LANE_HALF - 10.0)),
				Vector2(red_r + 30.0, ly + e * (LANE_HALF - 10.0)), 9.0, xing_col)
		# give way: teeth at the walk's edges, pointing at the riders coming in
		for edge: Array in [[sw_l + 18.0, 1.0], [sw_r - 18.0, -1.0]]:
			var tx: float = edge[0]
			var dir: float = edge[1]
			var ty := top + 26.0
			while ty + 14.0 < bot - 22.0:
				_wc.draw_colored_polygon(PackedVector2Array([Vector2(tx - dir * 8.0, ty), Vector2(tx - dir * 8.0, ty + 14.0),
					Vector2(tx + dir * 8.0, ty + 7.0)]), Color(0.95, 0.94, 0.90, 0.9))
				ty += 22.0
		for gx: float in [sw_l - 70.0, red_r + 40.0]:
			BikePaint.glyph(_wc, Vector2(gx, ly - 32.0), Vector2.LEFT, xing_col, COL_ROAD)
			BikePaint.glyph(_wc, Vector2(gx + 30.0, ly + 32.0), Vector2.RIGHT, xing_col, COL_ROAD)
		# the round blue bike-lane sign on a post at each corner of the walk
		for corner: Vector2 in [Vector2(sw_l + 14.0, top - 18.0), Vector2(sw_r - 14.0, bot + 18.0)]:
			_bike_sign(corner)


func _bike_sign(at: Vector2) -> void:
	contact_shadow(_wc, at, 4.0, 3.0)
	_wc.draw_line(at, at + Shade.light * 26.0, Color(SHADOW_COL.r, SHADOW_COL.g, SHADOW_COL.b, 0.22), 3.0)
	_wc.draw_circle(at, 3.0, Color(0.42, 0.44, 0.46))
	_wc.draw_circle(at, 9.0, Color(0.95, 0.95, 0.95))
	_wc.draw_circle(at, 7.6, Color(0.12, 0.36, 0.72))
	# the white bicycle, small
	var w := Color(0.97, 0.97, 0.97)
	_wc.draw_arc(at + Vector2(-3.2, 1.6), 2.0, 0, TAU, 10, w, 1.1)
	_wc.draw_arc(at + Vector2(3.2, 1.6), 2.0, 0, TAU, 10, w, 1.1)
	_wc.draw_line(at + Vector2(-3.2, 1.6), at + Vector2(0.0, -1.2), w, 1.1)
	_wc.draw_line(at + Vector2(0.0, -1.2), at + Vector2(3.2, 1.6), w, 1.1)
	_wc.draw_line(at + Vector2(-1.0, -1.2), at + Vector2(1.6, -1.2), w, 1.1)


func _draw_world_bike_lanes(vt: float, vb: float) -> void:
	_draw_section("bike_lanes", [lane_ys.size()], vt, vb, _draw_bike_lanes)
	for i in range(lane_ys.size()):
		var ly: float = lane_ys[i]
		if ly + LANE_HALF + 50.0 < vt or ly - LANE_HALF - 50.0 > vb:
			continue
		var ls: Dictionary = lane_state[i]
		if ls.phase == 1 and fmod(AnimClock.msec() / 150.0, 2.0) < 1.0:
			var wx := 40.0 if ls.dir > 0 else 1240.0
			_wc.draw_circle(Vector2(wx, ly), 16.0, Color(0.95, 0.8, 0.25))
			_wc.draw_rect(Rect2(wx - 2.0, ly - 9.0, 4.0, 10.0), Color(0.15, 0.15, 0.15))
			_wc.draw_circle(Vector2(wx, ly + 6.0), 2.2, Color(0.15, 0.15, 0.15))


func _draw_world() -> void:
	_dprof("")
	var top := GATE_Y - 800.0
	# The ground runs well past the start line: the south wall stops the dog
	# at about START_Y + 110, and the camera on her there sees 280 px further
	# down at 1280x720 (375 at 1280x960). Stopping at START_Y + 320 left a
	# strip of bare background along the bottom of the finish (#67).
	var bottom := START_Y + 560.0
	# The corridor's cross-section stops at the gate. It used to be painted all
	# the way to the top of the level, which was invisible while the off-leash
	# space was drawn afterwards in the same pass - but that space lives on its
	# own cached canvas now, so anything painted here covers it. (This is how
	# the dog beach turned green, and then sand-coloured.)
	var ctop := GATE_Y - 40.0
	# cull to the camera: redrawing 5500px of detail lines every frame
	# was the browser stutter
	var vt: float = view_lo(440.0)
	var vb: float = view_hi(440.0)
	_draw_ground(top, bottom, ctop, vt, vb)
	_dprof("cross section")
	# (what lies beyond the gate is drawn by freedomlayer, which owns
	# everything up there - drawing it here put a green field on top of the
	# cached canvas, which is how the dog beach briefly turned into a lawn)
	# Trees, read from above: two flat green discs said "blob", not "tree".
	# A canopy needs a cast shadow to sit in the world, clustered lobes to
	# break the outline, a lit side, and a hint of trunk and limbs showing
	# through the gaps.
	if lvl == "street":
		# parallel bike lane + far shoulder: two-way, in the red-brown the
		# pavement lanes are laid in, white edges, a dashed centre, and the
		# bicycle with its arrow each way
		var bl_col := Color(0.4, 0.31, 0.29)
		var bl_line := Color(0.90, 0.88, 0.82, 0.78)
		var bl_mid := (BLANE_L + BLANE_R) / 2.0
		_wc.draw_rect(Rect2(BLANE_L, GATE_Y - 40.0, BLANE_R - BLANE_L, bottom - GATE_Y), bl_col)
		_wc.draw_rect(Rect2(BLANE_R, GATE_Y - 40.0, SHOULDER_R - BLANE_R, bottom - GATE_Y), COL_SIDEWALK)
		var lane_top := maxf(GATE_Y, vt - 4.0)
		var lane_bot := minf(START_Y + 200.0, vb + 4.0)
		if lane_bot > lane_top:
			_wc.rect(Rect2(BLANE_L + 4.0, lane_top, 2.0, lane_bot - lane_top), bl_line)
			_wc.rect(Rect2(BLANE_R - 6.0, lane_top, 2.0, lane_bot - lane_top), bl_line)
		var dy := minf(START_Y + 200.0, vb + 64.0 - fmod(vb, 64.0))
		while dy > GATE_Y and dy > vt - 64.0:
			if dy < vb and dy > vt:
				_wc.draw_line(Vector2(bl_mid, dy), Vector2(bl_mid, dy - 26.0), bl_line, 2.0)
			dy -= 64.0
		var gy := START_Y - 100.0
		while gy > GATE_Y:
			# never under a junction's zebra
			if gy < vb + 40.0 and gy > vt - 40.0:
				for g: Array in [[Vector2(bl_mid + 20.0, gy), Vector2.UP], [Vector2(bl_mid - 20.0, gy - 90.0), Vector2.DOWN]]:
					var clear := (g[0] as Vector2).y > GATE_Y + 40.0
					for ly: float in lane_ys:
						clear = clear and absf((g[0] as Vector2).y - ly) > LANE_HALF + ZEBRA_GAP + ZEBRA_DEPTH + 60.0
					if clear:
						BikePaint.glyph(_wc, g[0], g[1], bl_line, bl_col)
			gy -= 600.0
		_wc.draw_line(Vector2(BLANE_L, bottom), Vector2(BLANE_L, GATE_Y), COL_SEAM, 3.0)
		_wc.draw_line(Vector2(BLANE_R, bottom), Vector2(BLANE_R, GATE_Y), COL_SEAM, 2.0)
		_wc.draw_line(Vector2(SHOULDER_R, bottom), Vector2(SHOULDER_R, GATE_Y), COL_SEAM, 3.0)
	_dprof("street ground")
	if pond.size.x > 0.0:
		# THE POND. It was a rectangle with a grey rim, which read as a
		# municipal swimming pool rather than as water in a park - a hard
		# straight edge is the one thing a pond never has. Drawn as two blobs
		# now: a muddy bank and the water inside it, both from the same
		# primitive as the puddles and the wet cement.
		#
		# The Rect2 is kept for what asks about the pond in general - the
		# keep-out margins that stop props being placed in it, the prize in
		# the middle - because being generous about where the water is, is the
		# right way round for those. Swimming follows this outline
		# (water_has_point).
		var pc := pond.get_center()
		var bank := pond_outline()
		# path-relative x would drag the pond sideways on a bend; the park does
		# not bend and the pond is authored against the level, so pin it
		# muddy bank, then the water inside it, from one outline
		_draw_pinned_patch(bank, pc, Color(0.40, 0.36, 0.28), 1.08)
		_draw_pinned_patch(bank, pc, Color(0.31, 0.44, 0.52), 0.94)
		# deeper toward the middle, so it reads as a lake and not a flat fill
		var deep := ShapeBatch.new()
		for oy: float in [-0.22, 0.22]:
			deep.glow(pc + Vector2(0.0, pond.size.y * 0.5 * oy), pond.size.x * 0.31, Color(0.13, 0.25, 0.35, 0.42), 0.2)
		deep.flush(_wc)
		var wt := AnimClock.msec() / 1000.0
		for i in range(4):
			var wy := pond.position.y + 70.0 + i * 105.0
			_wc.draw_arc(Vector2(pc.x + sin(wt * 0.7 + i) * 40.0, wy), 26.0, PI * 0.15, PI * 0.85, 10, Color(1, 1, 1, 0.14), 2.0)
		# a rowing boat for hire, drifting round the lake
		var bt := AnimClock.msec() / 1000.0
		var bpos := pc + Vector2(sin(bt * 0.11) * pond.size.x * 0.24, cos(bt * 0.08) * pond.size.y * 0.28)
		var bang := Vector2(cos(bt * 0.11) * 0.11, -sin(bt * 0.08) * 0.08).angle()
		_wc.draw_set_transform(bpos, bang + PI / 2.0, Vector2.ONE)
		_wc.draw_colored_polygon(PackedVector2Array([Vector2(0, -24), Vector2(10, -8), Vector2(10, 16),
			Vector2(-10, 16), Vector2(-10, -8)]), Color(0.55, 0.30, 0.22))
		_wc.draw_colored_polygon(PackedVector2Array([Vector2(0, -19), Vector2(7, -7), Vector2(7, 13),
			Vector2(-7, 13), Vector2(-7, -7)]), Color(0.78, 0.66, 0.50))
		_wc.draw_line(Vector2(-18, 2), Vector2(18, 2), Color(0.45, 0.33, 0.22), 2.0)
		_wc.draw_circle(Vector2(0, 4), 5.0, Color(0.30, 0.42, 0.62))
		_wc.draw_circle(Vector2(0, 3), 3.2, Color(0.80, 0.62, 0.48))
		_wc.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_dprof("pond")
	# each walk's own ground stops at the gate: past it is the off-leash
	# space, which freedomlayer draws
	var wvt := maxf(vt, GATE_Y - 30.0)
	if walk_mod != null and walk_mod.has_method("draw_live"):
		walk_mod.draw_live(self, _wc, vt, vb)
	if lvl == "partit":
		if march != null:
			march.draw(_wc)
		if _match_flash > 0.0 and Game.flashes:
			var haze := Color(1.0, 0.92, 0.72, 0.10 * clampf(_match_flash, 0.0, 1.0))
			_wc.circle(Vector2(980.0, Walks.of("partit").STADIUM_Y0 + 80.0), 70.0, haze)
			_wc.circle(Vector2(1040.0, Walks.of("partit").STADIUM_Y0 - 40.0), 46.0, haze)
		if _flare_t > 0.0:
			var rise := (0.8 - _flare_t) / 0.8
			var tip := _flare_at + Vector2(8.0, -36.0 - rise * 90.0)
			_wc.line(_flare_at, tip, Color(1.0, 0.55, 0.22, 0.9), 2.2)
			_wc.circle(tip, 3.4, Color(1.0, 0.82, 0.4))
	if tutorial_mode:
		TutorialLayer.draw(self, _wc, wvt, vb)
	if rambla():
		_draw_rambla(vt, vb)
	if walk_mod != null and walk_mod.has_method("draw_scenery"):
		walk_mod.draw_scenery(self, _wc, vt, vb)
	_dprof("live, scenery")
	_draw_world_bike_lanes(vt, vb)
	# manholes - open for street work; the cones are real nodes now.
	# This one has to read as A HOLE from a glance at speed, because falling
	# in ends the walk: hence the lifted cover leaning beside it, the lit
	# near rim, and the shaft going properly dark toward the far side.
	for m in manholes:
		if m.y < vt - 50.0 or m.y > vb + 50.0:
			continue
		if holes_tripped.has(m):
			# your human tripped in it and the cover went back on
			contact_shadow(_wc, m, 20.0, 4.0, 0.16)
			_wc.draw_circle(m, 25.0, Color(0.34, 0.32, 0.31))
			_wc.draw_circle(m, 20.0, Color(0.30, 0.30, 0.33))
			_wc.draw_circle(m, 17.0, Color(0.37, 0.37, 0.40))
			for gi in range(3):
				_wc.draw_line(m + Vector2(-11.0, -6.0 + float(gi) * 6.0), m + Vector2(11.0, -6.0 + float(gi) * 6.0),
					Color(0.26, 0.26, 0.29), 1.6)
			continue
		# the cover, lifted off and propped against the kerb side
		var cv := m + Shade.light * 30.0
		contact_shadow(_wc, cv, 15.0, 5.0, 0.22)
		_wc.draw_circle(cv, 14.0, Color(0.30, 0.30, 0.33))
		_wc.draw_circle(cv, 11.0, Color(0.37, 0.37, 0.40))
		for gi in range(3):
			_wc.draw_line(cv + Vector2(-9.0, -6.0 + float(gi) * 6.0), cv + Vector2(9.0, -6.0 + float(gi) * 6.0),
				Color(0.26, 0.26, 0.29), 1.6)
		# the collar of brickwork it is set into
		_wc.draw_circle(m, 25.0, Color(0.34, 0.32, 0.31))
		_wc.draw_circle(m, 22.0, Color(0.24, 0.23, 0.23))
		# the shaft: dark, and darker away from the light
		_wc.draw_circle(m, 19.0, Color(0.10, 0.10, 0.12))
		_wc.draw_circle(m + Shade.light * 5.0, 15.0, Color(0.05, 0.05, 0.07))
		# the lit rim on the light side, which is what makes it a hole and
		# not a disc
		_wc.arc(m, 19.5, PI * 0.95, PI * 1.95, 16, Color(0.55, 0.53, 0.50), 2.4)
		_wc.arc(m, 19.5, PI * 0.0, PI * 0.6, 12, Color(0.16, 0.16, 0.18), 2.0)
		# rungs going down, just visible
		for ri in range(2):
			_wc.draw_line(m + Vector2(-6.0, 2.0 + float(ri) * 7.0), m + Vector2(6.0, 2.0 + float(ri) * 7.0),
				Color(0.22, 0.21, 0.20), 2.0)
	# the marking spots ("hydrants" in the code): on a town walk a pilona, the
	# city's cast-iron bollard, the most important object in the world if you
	# are a dog; a walk with its own (draw_bollard) or a park, beach, hall or
	# plaça draws what gets marked there.
	for hi in range(hydrants.size()):
		if wrecked.has("hydrant_%d" % hi):
			continue
		var h = hydrants[hi]
		var hp: Vector2 = h.pos
		if hp.y < vt - 40.0 or hp.y > vb + 40.0:
			continue
		if walk_mod != null and walk_mod.has_method("draw_bollard"):
			walk_mod.draw_bollard(self, _wc, h)
			continue
		if lvl == "reial" or lvl == "vet" or lvl == "tibidabo":
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 22.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if lvl == "oldtown":
			# a terracotta pot of geraniums by a door
			contact_shadow(_wc, hp, 12.0, 5.0, 0.22)
			_wc.draw_circle(hp, 11.0, Color(0.70, 0.38, 0.24) if not h.done else Color(0.52, 0.34, 0.26))
			_wc.draw_circle(hp, 8.0, Color(0.30, 0.44, 0.22))
			for k in range(4):
				_wc.draw_circle(hp + Vector2.from_angle(TAU * float(k) / 4.0 + 0.5) * 5.0, 3.0, Color(0.88, 0.18, 0.22))
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 17.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if lvl == "spook":
			# a hessian sack of chestnuts, top rolled down, some spilt
			contact_shadow(_wc, hp, 14.0, 6.0, 0.22)
			var sk := Color(0.66, 0.54, 0.36) if not h.done else Color(0.54, 0.46, 0.34)
			_wc.draw_circle(hp, 13.0, sk)
			_wc.draw_circle(hp + Vector2(0, -2), 9.0, sk.darkened(0.15))
			for k in range(5):
				_wc.draw_circle(hp + Vector2.from_angle(float(k) * 1.3) * 5.0 + Vector2(0, -2), 3.0, Color(0.40, 0.20, 0.10))
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 19.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if lvl == "market":
			# a stack of orange crates by the wall: what gets marked in a hall
			contact_shadow(_wc, hp, 15.0, 6.0, 0.22)
			var cc := Color(0.66, 0.50, 0.32) if not h.done else Color(0.52, 0.42, 0.30)
			_wc.draw_rect(Rect2(hp.x - 14.0, hp.y - 12.0, 28.0, 22.0), cc)
			_wc.draw_rect(Rect2(hp.x - 12.0, hp.y - 18.0, 24.0, 12.0), cc.darkened(0.12))
			for k in range(4):
				_wc.draw_circle(hp + Vector2(-8.0 + float(k) * 5.5, -13.0), 3.2, Color(0.96, 0.56, 0.12))
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 19.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if lvl == "ciutadella" and hp.distance_to(Walks.part("res://systems/boss_mamut.gd").PLINTH) < 140.0:
			# the corner of El Mamut's plinth is what gets marked there
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 17.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if lvl == "park" or lvl == "ciutadella":
			_draw_mark_stump(hp, h.done)
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 20.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if lvl == "beach" or lvl == "llevant":
			# the promenade's outdoor showers: what gets marked on a beach walk
			_draw_beach_shower(_wc, hp)
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 18.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue
		if String(h.get("kind", "")) == "statue":
			if not h.done and h.progress > 0.0:
				_wc.draw_arc(hp, 17.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
			continue     # the corner of the statue's plinth, drawn with it
		_draw_pilona(_wc, hp, h.done)
		if not h.done and h.progress > 0.0:
			_wc.draw_arc(hp, 17.0, -PI / 2.0, -PI / 2.0 + TAU * h.progress / 0.8, 20, Color(1, 0.95, 0.7), 3.0)
	_dprof("lanes to hydrants")
	# the chairs by Dia de Partit's terrace jump when it is kicked
	var kick := terrace_kick if lvl == "partit" else 0.0
	_draw_section("furniture", [kick], vt, vb, _draw_furniture)
	if not wrecked.is_empty():
		ChaseWrecks.draw(self, _wc, vt, vb)
	# parked service vans, half on the walkway, hazards blinking in spirit
	# the service vans, or what a walk has standing in their place
	for v in vans:
		if v.y < vt - 140.0 or v.y > vb + 140.0:
			continue
		if walk_mod != null and walk_mod.has_method("draw_van"):
			walk_mod.draw_van(self, _wc, v)
			continue
		_draw_service_van(v)
	if furgoneta.x < INF and furgoneta.y > vt - 150.0 and furgoneta.y < vb + 150.0:
		_draw_furgoneta(furgoneta)

	# L'Estacio: the moving walkway - a metal band with chevrons scrolling
	# in the carry direction
	if walk_mod != null and walk_mod.has_method("draw_conveyor"):
		# Montjuic's conveyor is its escalators, drawn as such
		walk_mod.draw_conveyor(self, _wc, vt, vb)
	elif conveyor_zone.size.y > 0.0 and conveyor_zone.end.y > vt and conveyor_zone.position.y < vb:
		_draw_travelator(vt, vb)
	_dprof("furniture")
	_draw_section("ground_detail", [], vt, vb, _draw_ground_detail)
	_dprof("ground detail")
	_draw_ground_marks(vt, vb)
	_dprof("ground marks")
	# the paw trail, in whatever she stood in
	# footprints pressed into sand or snow: a shadowed hollow with a lit lip on
	# the far side (the one light is up-left), fading as it fills back in
	var snow := Game.weather == "snow"
	var hollow := Color(0.55, 0.60, 0.72) if snow else Color(0.58, 0.49, 0.33)
	var lip := Color(1.0, 1.0, 1.0) if snow else Color(0.93, 0.87, 0.70)
	for d in dents:
		var dp: Vector2 = d.pos
		if dp.y < vt - 20.0 or dp.y > vb + 20.0:
			continue
		var fade: float = clampf(1.0 - (elapsed - float(d.t)) / DENT_LIFE, 0.0, 1.0)
		if bool(d.get("boot", false)):
			_wc.draw_set_transform(dp, float(d.ang), Vector2(1.0, 0.6))
			_wc.draw_circle(Vector2(0.8, 0.8), 6.8, Color(lip.r, lip.g, lip.b, 0.35 * fade))
			_wc.draw_circle(Vector2.ZERO, 6.4, Color(hollow.r, hollow.g, hollow.b, 0.55 * fade))
			_wc.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		_wc.draw_circle(dp + Vector2(0.7, 0.7), 3.4, Color(lip.r, lip.g, lip.b, 0.35 * fade))
		_wc.draw_circle(dp, 3.2, Color(hollow.r, hollow.g, hollow.b, 0.6 * fade))
		var fwd := Vector2.from_angle(float(d.ang))
		var sd := fwd.orthogonal()
		_wc.draw_circle(dp + fwd * 4.0 + sd * 2.4, 1.4, Color(hollow.r, hollow.g, hollow.b, 0.55 * fade))
		_wc.draw_circle(dp + fwd * 4.0 - sd * 2.4, 1.4, Color(hollow.r, hollow.g, hollow.b, 0.55 * fade))
	for pr in paw_prints:
		var pp: Vector2 = pr.pos
		if pp.y < vt - 20.0 or pp.y > vb + 20.0:
			continue
		var pc: Color = SUBSTANCES[String(pr.kind)].col
		if bool(pr.get("boot", false)):
			# a sole: an oval pointing the way he was walking, so his trail
			# reads as a person's and hers reads as a dog's
			_wc.draw_set_transform(pp, float(pr.get("ang", 0.0)), Vector2(1.0, 0.62))
			_wc.draw_circle(Vector2.ZERO, 6.4, Color(pc.r, pc.g, pc.b, 0.62))
			_wc.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		_wc.draw_circle(pp, 3.2, Color(pc.r, pc.g, pc.b, 0.78))
		_wc.draw_circle(pp + Vector2(-2.5, -3.0), 1.4, Color(pc.r, pc.g, pc.b, 0.72))
		_wc.draw_circle(pp + Vector2(2.5, -3.0), 1.4, Color(pc.r, pc.g, pc.b, 0.72))
	# the substance patches themselves
	for sz in substance_zones:
		var zr: Rect2 = sz.rect
		if zr.end.y < vt - 40.0 or zr.position.y > vb + 40.0:
			continue
		if String(sz.kind) == "mud" or String(sz.kind) == "cement":
			continue  # those two draw themselves with their own level dressing
		if sz.has("zebra"):
			continue  # Les Obres' crossing draws itself as painted bars
		if sz.has("ground"):
			continue  # the seafront's sand is the ground itself, already drawn
		if sz.has("patch"):
			# a patch already drew itself as an organic blob (draw_patch), and
			# painting its bounding RECTANGLE over the top put a visible tinted
			# box round every sand drift on the promenade
			continue
		var zc: Color = SUBSTANCES[String(sz.kind)].col
		if sz.has("band"):
			# only the stretch on screen: a band can run the length of the walk
			var bd: Dictionary = (sz["band"] as Dictionary).duplicate()
			var y0: float = maxf(float(bd["y"]), vt - 40.0)
			var y1: float = minf(float(bd["y"]) + float(bd["h"]), vb + 40.0)
			if y1 > y0:
				bd["y"] = y0
				bd["h"] = y1 - y0
				draw_band(_wc, bd, Color(zc.r, zc.g, zc.b, 0.55))
			continue
		_wc.draw_rect(zr, Color(zc.r, zc.g, zc.b, 0.55))
		_wc.draw_rect(zr, Color(zc.r, zc.g, zc.b, 0.85), false, 2.0)
	_dprof("dents, prints, zones")
	var fb := ShapeBatch.new()
	if _wc != null:
		fb.lod = _wc.lod
	BuriedFinds.draw(self, fb, vt, vb)
	fb.flush(_wc)
	_draw_scents()
	_dprof("scents")
	# the grind: the rail lights up under her and a CENTRED balance bar shows
	# which way she is tipping, with the running score beside it
	# with the zoomies on, the grindables near her show themselves faintly
	if dog.turbo_active and not grind.active:
		for gr: Dictionary in rails:
			if float(Rails.nearest(gr, dog.global_position)["d"]) < 160.0:
				_draw_rail(gr, vt, vb, Color(1.0, 0.92, 0.6, 0.30), 3.0)
	if grind.active:
		_draw_rail(rails[grind_rail], vt, vb, Color(1.0, 0.88, 0.45, 0.55), 4.0)
		var gp: Vector2 = dog.global_position + Vector2(0.0, -42.0)
		var gw := 74.0
		_wc.draw_rect(Rect2(gp.x - gw * 0.5, gp.y - 5.0, gw, 10.0), Color(0.06, 0.05, 0.08, 0.72))
		# centre mark, then the needle: middle is balanced, edges are a bail
		_wc.draw_line(Vector2(gp.x, gp.y - 5.0), Vector2(gp.x, gp.y + 5.0), Color(0.6, 0.62, 0.6, 0.8), 1.5)
		var nf: float = grind.fraction()
		var nx: float = gp.x - gw * 0.5 + gw * nf
		var tipping: float = absf(nf - 0.5) * 2.0
		_wc.draw_rect(Rect2(nx - 3.0, gp.y - 6.0, 6.0, 12.0),
			Color(0.6, 1.0, 0.6).lerp(Color(1.0, 0.4, 0.3), tipping))
		_wc.draw_string(font, gp + Vector2(-18.0, -12.0), I18n.t("w_grind_points") % grind.points(),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.95, 0.65))
	# the teeter meter: a tipping bar over the dog, filling toward the brink,
	# plus an arrow showing which way to scramble. Drawn in the world rather
	# than on the HUD so your eyes never leave her.
	if teeter.active:
		var f: float = teeter.fraction()
		var bp: Vector2 = dog.global_position + Vector2(0.0, -40.0)
		var bw := 66.0
		_wc.draw_rect(Rect2(bp.x - bw * 0.5, bp.y - 5.0, bw, 10.0), Color(0.06, 0.05, 0.08, 0.72))
		var danger := Color(1.0, 0.86, 0.35).lerp(Color(1.0, 0.32, 0.25), f)
		_wc.draw_rect(Rect2(bp.x - bw * 0.5 + 2.0, bp.y - 3.0, (bw - 4.0) * f, 6.0), danger)
		_wc.draw_rect(Rect2(bp.x - bw * 0.5, bp.y - 5.0, bw, 10.0), Color(0.9, 0.9, 0.85, 0.5), false, 1.5)
		# which way to fight: away from the brink
		var away: Vector2 = (dog.global_position - teeter_at).normalized()
		var ap: Vector2 = bp + Vector2(0.0, -16.0)
		var tip: Vector2 = ap + away * 17.0
		_wc.draw_line(ap, tip, Color(0.85, 1.0, 0.85, 0.95), 3.0)
		_wc.draw_line(tip, tip - away.rotated(0.5) * 7.0, Color(0.85, 1.0, 0.85, 0.95), 3.0)
		_wc.draw_line(tip, tip - away.rotated(-0.5) * 7.0, Color(0.85, 1.0, 0.85, 0.95), 3.0)
	_dprof("tricks")
	# El Desguas: sweeping camera cones and laser tripwires; Les Obres' works
	if walk_mod != null and walk_mod.has_method("draw_top"):
		walk_mod.draw_top(self, _wc, vt, vb)
	_dprof("walk top")
	# El Bosc: muddy patches across the trail (slow going)
	# whatever this walk has lying underfoot, drawn as the shape it would
	# actually be. Colour comes from SUBSTANCES so a new kind needs no new
	# drawing code.
	for pi in range(patches.size()):
		var pt: Dictionary = patches[pi]
		var pb := patch_bounds(pt)
		if pb.end.y < vt or pb.position.y > vb:
			continue
		var sk: String = String(pt["kind"])
		if sk == "tile":
			_draw_trencadis(pt)
			continue
		if sk == "sand":
			_draw_sand_drift(pt)
			continue
		if pt.get("spill", false):
			_draw_spill(pt)
			continue
		if sk == "fish":
			_draw_fish_slick(pt)
			continue
		var base: Color = Color(0.34, 0.26, 0.18)
		if SUBSTANCES.has(sk):
			base = Color((SUBSTANCES[sk] as Dictionary)["col"])
		draw_patch(_wc, pt, Color(base.r, base.g, base.b, 0.88),
			Color(base.r * 0.6, base.g * 0.6, base.b * 0.6, 0.45))
		if sk == "mud":
			_draw_mud_detail(pt, base)
			continue
		# a few darker flecks, so a big patch is not one flat colour
		var mid := patch_centre(pt)
		for i in range(5):
			var a := float(i) * 1.31 + float(pt["seed"])
			var rr := 0.34 + 0.4 * fmod(float(i) * 0.37, 1.0)
			_wc.draw_circle(mid + Vector2(cos(a) * float(pt["rx"]) * rr,
				sin(a) * float(pt["ry"]) * rr), 5.0,
				Color(base.r * 0.7, base.g * 0.7, base.b * 0.7, 0.6))
	_dprof("patches")
	# (El Gotic's and La Neteja's laundry strung across the alley, and the
	# lanterns down one wall, are overhead: draw_overhead_piece)
	# street performers: a hat, some coins, music in the air. In the rain
	# they are an umbrella crowd instead - hunched under canopies, no busking.
	var pt := AnimClock.msec() / 1000.0
	var raining := Game.weather == "rain"
	var busking := Outdoors.busking(Game.weather, Game.hour)
	for idx in range(performers.size()):
		var pf: Vector2 = performers[idx]
		if walk_mod != null and walk_mod.has_method("draw_performer"):
			walk_mod.draw_performer(self, _wc, pf, idx)
			continue
		if lvl == "guell" and idx == 1 and busking:
			# a fan seller: a tray of paper fans opened out to show, one open
			# in hand, waving
			var fcols := [Color(0.90, 0.24, 0.30), Color(0.20, 0.50, 0.80), Color(0.98, 0.80, 0.26), Color(0.30, 0.66, 0.40), Color(0.86, 0.46, 0.70)]
			Things.box(_wc, pf + Vector2(35.0, 4.0), Vector2.DOWN, 42.0, 36.0, Color(0.46, 0.34, 0.24))
			for k in range(4):
				_paper_fan(pf + Vector2(27.0 + float(k % 2) * 16.0, 0.0 + float(k / 2) * 19.0), -PI * 0.5, 13.0, fcols[(k + 1) % 5])
			var fh: Vector2 = pf + Vector2(-14, 9)
			NpcFigure.person(_wc, pf, Vector2.DOWN, 26, -1.0, {"top": Color(0.34, 0.34, 0.42), "skin": Color(0.72, 0.54, 0.40), "hair_style": "bun",
				"hands": [fh, pf + Vector2(15.0, 8.0)]})
			_paper_fan(fh, PI * 0.72 + sin(pt * 5.0) * 0.4, 17.0, fcols[idx % 5])
			continue
		if pf.y < vt - 60.0 or pf.y > vb + 60.0:
			continue
		# a busker with a guitar and its open case; in rain or snow, an
		# umbrella crowd instead, hunched under canopies, no busking
		if busking:
			_draw_busker(pf, idx, pt)
			continue
		NpcFigure.person(_wc, pf, Vector2.DOWN, idx * 7 + 4, -1.0, {"top": Color(0.5, 0.35, 0.5), "coat": true, "arms": NpcFigure.Arms.READY})
		# (the wide domed umbrella over the head, on its stick, is overhead:
		# draw_overhead_piece)
		for r in range(2 if raining else 0):
			var rx := fmod(pt * 120.0 + idx * 30.0 + r * 60.0, 120.0)
			_wc.draw_line(pf + Vector2(-24 + rx * 0.4, -28), pf + Vector2(-24 + rx * 0.4, 12), Color(0.6, 0.7, 0.85, 0.4), 1.0)
	_dprof("performers")
	# cellar doors, propped open for a delivery: a stone kerb round the
	# hatch, the two steel leaves folded back flat either side (tread plate,
	# hinges), the stair going down into the dark, and the crates waiting on
	# a sack truck beside it
	# (Les Obres keeps its trench in `cellars` too, and draws it itself)
	for c in cellars:
		if lvl == "site" or c.end.y < vt - 40.0 or c.position.y > vb + 40.0:
			continue
		if holes_tripped.has(c.get_center()):
			# your human tripped in and the leaves went back down
			contact_shadow(_wc, c.get_center(), c.size.x * 0.5, 4.0, 0.16)
			_wc.draw_rect(c.grow(4.0), Color(0.52, 0.50, 0.47))
			_wc.draw_rect(c, Color(0.33, 0.34, 0.37))
			_wc.draw_line(Vector2(c.get_center().x, c.position.y), Vector2(c.get_center().x, c.end.y), Color(0.22, 0.23, 0.25), 2.0)
			for ti in range(int(c.size.y / 12.0)):
				var ty := c.position.y + 6.0 + float(ti) * 12.0
				_wc.draw_line(Vector2(c.position.x + 5.0, ty), Vector2(c.end.x - 5.0, ty), Color(0.40, 0.41, 0.44), 1.2)
			continue
		_draw_cellar(c)
	_draw_pickups(vt, vb)
	_dprof("pickups")
	_draw_skids(vt, vb)
	# marked spots, stray puddles and, discreetly, the business
	var pud := Color(0.93, 0.85, 0.4, 0.4)
	# the other dogs' marks: a small damp patch with a faint bloom, in their
	# own colour so you can tell who from across the park
	for nm in npc_marks:
		var nmp: Vector2 = nm.pos
		if nmp.y < vt - 30.0 or nmp.y > vb + 30.0:
			continue
		var nc: Color = nm.col
		_wc.draw_circle(nmp + Vector2(0, 6), 7.0, Color(0.82, 0.78, 0.32, 0.20))
		_wc.draw_circle(nmp + Vector2(0, 6), 3.4, Color(nc.r, nc.g, nc.b, 0.35))
		if not bool(nm.sniffed):
			var np := 0.5 + 0.5 * sin(prize_glow * 0.7 + nmp.x * 0.05)
			_wc.draw_arc(nmp + Vector2(0, 6), 11.0 + np * 3.0, 0, TAU, 14,
				Color(0.9, 0.92, 0.5, 0.12 + np * 0.10), 1.5)
	for mk in marks:
		_wc.draw_circle(mk + Vector2(6, 10), 6.0, pud)
		_wc.draw_circle(mk + Vector2(11, 13), 3.5, pud)
		_wc.draw_circle(mk + Vector2(7, 9), 3.0, Color(0.95, 0.88, 0.5, 0.7))
	for pd in puddles:
		var pr: float = pd.r
		_wc.draw_circle(pd.pos, pr, pud)
		_wc.draw_circle((pd.pos as Vector2) + Vector2(pr * 0.7, pr * 0.4), pr * 0.6, pud)
	if business_spot.x < INF:
		# soft-serve, cartoon rules, nothing gross
		var pcol := Color(0.36, 0.26, 0.16)
		_wc.draw_circle(business_spot, 4.5, pcol)
		_wc.draw_circle(business_spot + Vector2(0, -3), 3.2, pcol.lightened(0.08))
		_wc.draw_circle(business_spot + Vector2(1, -5.5), 1.8, pcol.lightened(0.16))
	for f in bag_flights:
		var e: float = f.t
		var bp: Vector2 = f.from.lerp(f.to, e) + (f.to - f.from).orthogonal().normalized() * sin(e * PI) * 26.0
		_wc.draw_circle(bp, 4.0 + sin(e * PI) * 2.0, Color(0.92, 0.92, 0.95))
	if mark_target.x < INF and mark_progress > 0.0:
		_wc.draw_arc(mark_target, 17.0, -PI / 2.0, -PI / 2.0 + TAU * mark_progress / 0.7, 20, Color(1, 0.95, 0.6), 3.0)
	_dprof("skids, marks, puddles")
	# the off-leash freedom yard beyond the gate: a proper fenced dog
	# park - grass, chain-link fence with posts, human benches, and a
	# labelled entrance gate
	if vt < GATE_Y + 60.0 and (freedom_kind == "beach" or lvl == "beach"):
		# only the water moves; the sand and everything on it is on the layer
		_draw_beach_water()
	# the gate between the walk and the off-leash space, when it is in view,
	# on the threshold that joins the two grounds
	if vt < GATE_Y + 100.0 and vb > GATE_Y - 120.0:
		_draw_threshold()
		_draw_gate()
	# centred on the gate mouth, not nudged left by an eyeballed 40px; a walk
	# with a material spells it in pieces instead (build_signs)
	if _sign_mat() == "":
		_wc.draw_string(font, Vector2(gate_l, GATE_Y - 66), gate_text, HORIZONTAL_ALIGNMENT_CENTER,
			gate_r - gate_l, 26, Color(0.9, 0.88, 0.8))
		# the place in Catalan, and what it means under it
		_wc.draw_string(font, Vector2(gate_l, GATE_Y - 46), I18n.t("w_off_leash_gate"), HORIZONTAL_ALIGNMENT_CENTER,
			gate_r - gate_l, 14, Color(0.9, 0.88, 0.8, 0.75))
	# the way in, at the bottom, where the walk both begins and ends
	if vb > START_Y + 30.0:
		Arrival.draw(self, _wc)
	# not under the settings panel, the wardrobe or the progress table: the
	# dim only halves it, so the chalked name read straight through (#10)
	var menu_over := in_settings or in_controls or in_shop or in_progress_view or in_credits
	if not menu_over and vb > START_Y - 260.0 and (not started or gloss_a > 0.01 or _sign_mat() == ""):
		_draw_ground_title()
	# the signs are the last thing in the world pass, so their canvas sits
	# directly above this one and is told what this pass would have drawn
	var show_signs := not (menu_over and not started)
	if sign_layer != null:
		sign_layer.refresh(vt, vb, show_signs)
	elif show_signs:
		_draw_signs(vt, vb)
	_dprof("gate, signs, title")
