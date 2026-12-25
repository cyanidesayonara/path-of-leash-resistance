extends RefCounted

# The chase that can take over the walk home: a street sweeper eating the path
# behind you ("sweeper"), a fast threat the owner bolts from ("bolt"), or both
# at once ("both"). sweeper.gd is the machine itself; this decides whether a
# walk gets a chase, starts it on the home leg, and ends the walk if it
# catches anyone.
#
# Static functions over main's state (chase_active, chase_kind,
# chase_sweeper), which the HUD, the mood wiring and the tests also read.
#
# A chase walk owns one PROFILE (profile_for): the threat script to
# instantiate, its fixed behavior kind and speed, and the warning and caught
# copy. La Neteja's is the sweeper, always. The profile also carries "bands",
# the ordered respites of the chase home, nearest the destination first; a
# band marked "checkpoint" is where the midpoint checkpoint is taken.
# The developer hooks --chase, --bolt and --rescue force a named behavior on
# any walk, profile or not; their numbers and copy come from kind_behavior.
#
# THE PHASES of the walk home (main.chase_phase; "" before it begins):
#   "warning"    the destination checkpoint is taken, then the warning is
#                given, for WARNING_SECS
#   "head_start" HEAD_START_SECS to get going
#   "chase"      the machine runs, and only now can it catch anyone
#   "hold"       a midpoint continue: the machine held at its jam for HOLD_SECS,
#                then free at once; the countdown is the whole respite
# Outside "chase" the machine does not advance, catch, or pay a close shave,
# and (mood_wiring.gd, through advancing()) adds no fear. The midpoint is
# never taken during a catch beat or with either of the pair at the kill
# line. Any loss on the home leg (the machine, the phone, a hazard) can be
# continued from the latest checkpoint (systems/chase_checkpoint.gd holds the
# snapshot): the destination repeats the warning and head start, the
# midpoint counts down at its jam.

const CHASE_SPEED := 140.0
const CHASE_SPEED_BOLT := 205.0
const CHASE_SPEED_BOTH := 220.0
# slower than a running dog (330), faster than your human (92)
const FLOOD_SPEED := 128.0
const CHASE_START_GAP := 650.0
# the walk the chase lives on (#20): only here does the home leg roll one
const CHASE_LEVEL := "neteja"
# the "outrun" goal: never let the machine closer than this to the dog or
# the human, about a leash length
const OUTRUN_GAP := 150.0
# how long the machine rolls over whoever it caught before the card comes up,
# so being swept is something you SEE happen rather than a cut to a caption
const CATCH_BEAT := 0.75
# CLOSE SHAVE: let the brooms within this of the rearmost of you, then get
# back out past CLOSE_SHAVE_CLEAR without being swept
const CLOSE_SHAVE_GAP := 60.0
const CLOSE_SHAVE_CLEAR := 200.0
const CLOSE_SHAVE_BONES := 2
# The camera leans back up the street, at most this far, to keep the threat's
# leading boundary LEAN_SHOW deep in the top of the screen. Never further, or
# there is no road left to see ahead of the dog.
# The rubber band: a threat left further behind than LOOM_SHARE of the
# screen's height above the rearmost of you is pulled in, faster the further
# back it is, up to LOOM_PULL more than its own speed, so it looms at the top
# of the screen instead of dropping out of sight. Within the band it runs at
# its own speed: the band never brings it closer, so it stays outrunnable for
# a moment, never for good. A jam still holds it where it is.
const LOOM_SHARE := 0.42
const LOOM_GAIN := 2.2          # per second, of the gap beyond the band
const LOOM_PULL := 400.0        # px/s at most on top of its own speed
const LEAN_MAX := 186.0
const LEAN_SHOW := 176.0
const LEAN_RATE := 3.0
const CAMERA_PAIR_OFFSET_Y := -60.0
const CAMERA_RUNWAY_PX := 110.0
# Camera2D smoothing trails a moving target by speed / smoothing speed.
# Reserve that live amount plus the largest shake; at turbo speed the safe
# chase_lean can become negative and briefly frame further down the road.
const CAMERA_SHAKE_WORLD := 9.0
const THREAT_VISIBLE_PX := 48.0
const LEAN_APPROACH_PX := 64.0

# the warning, the head start after it, and a midpoint continue's countdown
const WARNING_SECS := 1.2
const HEAD_START_SECS := 3.0
const HOLD_SECS := 3.0
# a band's jam_y is its dumpster's depth; the jam point the machine snags on
# is a little short of it
const BAND_JAM_REACH := 100.0

const SWEEPER_SCRIPT := "res://entities/sweeper.gd"
# the story film each chase walk plays as the threat strikes (intro/film_player.gd)
const SWEEPER_FILM := "res://intro/film_sweeper.gd"
# over the verge layer (z 1) or the riverbank's reeds stand up
# through the flood; under everybody and the leash
const THREAT_Z := 2
const FLOOD_FILM := "res://intro/film_flood.gd"
const VET_FILM := "res://intro/film_vet.gd"
const BOARS_FILM := "res://intro/film_boars.gd"
const GRACIA_FILM := "res://intro/film_gracia.gd"
const CREMADA_FILM := "res://intro/film_cremada.gd"
const AEROPORT_FILM := "res://intro/film_aeroport.gd"
const MONTSERRAT_FILM := "res://intro/film_montserrat.gd"
const MOLINA_FILM := "res://intro/film_molina.gd"
const MASCOT_FILM := "res://intro/film_mascots.gd"
# La Neteja's dumpster jams, by depth (world/level_build.gd NETEJA_JAMS):
# the first the way home meets, then the later one, the midpoint
const NETEJA_BANDS := [
	{"id": "first_jam", "kind": "respite", "jam_y": -3600.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]
# El Besos's weir and maintenance apron respites, by depth:
# the weir holds the surge first, then the apron midpoint checkpoint
const BESOS_BANDS := [
	{"id": "weir", "kind": "respite", "jam_y": LevelBuild.BESOS_WEIR_JAM_Y},
	{"id": "midpoint", "kind": "respite", "jam_y": LevelBuild.BESOS_JAM_Y, "checkpoint": true},
]

# El Veterinari: the staff stop for a hissing cat in its carrier, then for a
# patient on the scale (systems/vet.gd CHASE_JAMS)
const VET_BANDS := [
	{"id": "carrier", "kind": "respite", "jam_y": -3600.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1650.0, "checkpoint": true},
]

const BOAR_BANDS := [
	{"id": "picnic", "kind": "respite", "jam_y": -3400.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]

const GRACIA_BANDS := [
	{"id": "castell", "kind": "respite", "jam_y": -3300.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]

# La Cremada: the float wedges in the railway underpass, then on the arch
# over Carrer del Mar (systems/cremada.gd UNDERPASS_JAM_Y, ARCH_JAM_Y)
const CREMADA_BANDS := [
	{"id": "underpass", "kind": "respite", "jam_y": -3400.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]

# L'Aeroport: the security squad goes through the duty-free perfume pyramid,
# then tangles in the gate queue's belts
const AEROPORT_BANDS := [
	{"id": "perfume", "kind": "respite", "jam_y": -3400.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]

# La Molina: the groomer wedges in the ski-hire rack, then on the chairlift's
# queue barriers (systems/molina.gd RACK_POS, LIFT_POSTS)
const MOLINA_BANDS := [
	{"id": "rack", "kind": "respite", "jam_y": -3300.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]

# Les Atraccions: the mascots cannot pass the carousel without a ride, then
# they come to the Canyon's queue, and they always queue
const MASCOT_BANDS := [
	{"id": "carousel", "kind": "respite", "jam_y": -3640.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1850.0, "checkpoint": true},
]

# Montserrat: the goat wedges its horns in the mel i mató cheese stall,
# then gets held at the Sant Joan funicular turnstile crossing gate
const MONTSERRAT_BANDS := [
	{"id": "cheese_stall", "kind": "respite", "jam_y": -3300.0, "checkpoint": true},
	{"id": "midpoint", "kind": "respite", "jam_y": -1900.0, "checkpoint": true},
]

const EventFeed := preload("res://hud/event_feed.gd")
const ChaseCheckpoint := preload("res://systems/chase_checkpoint.gd")
const LevelBuild := preload("res://world/level_build.gd")
const ChaseWrecks := preload("res://systems/chase_wrecks.gd")


# The numbers and copy of one behavior kind ("sweeper", "bolt" or "both";
# anything else is the sweeper): its speed, whether the owner bolts, what is
# shouted when it starts and what a catch says. A profile fixes one kind for
# its walk; the developer hooks pick any.
# "warning_color" present means the warning floats over the owner; absent, it
# is a feed shout.
static func kind_behavior(kind: String) -> Dictionary:
	match kind:
		"bolt":
			return {
				"kind": "bolt", "speed": CHASE_SPEED_BOLT, "flee": true,
				"warning": "AAH!  YOUR HUMAN BOLTED!", "warning_color": Color(1, 0.6, 0.3),
				"caught_human": "THEY GOT YOUR HUMAN\n\nYou pulled. You barked. It was not enough.",
				"caught_dog": "NOBODY WAITED FOR YOU\n\nYou snagged, the leash went tight, and\nthey kept walking. They always keep walking.",
			}
		"both":
			return {
				"kind": "both", "speed": CHASE_SPEED_BOTH, "flee": true,
				"warning": "FIRE TRUCK!  GO GO GO!", "warning_color": Color(1, 0.55, 0.25),
				"caught_human": "THEY GOT YOUR HUMAN\n\nYou pulled. You barked. It was not enough.",
				"caught_dog": "NOBODY WAITED FOR YOU\n\nYou snagged, the leash went tight, and\nthey kept walking. They always keep walking.",
			}
		"boars":
			return {
				"kind": "boars", "speed": 142.0, "flee": false,
				"warning": "WILD BOARS! WATCH OUT!",
				"freed": "SNORT", "freed_sfx": "snort", "caught_shout": "TRAMPLED!",
			"jammed": "CRASH", "jammed_sfx": "grunt", "jammed_shout": "THEY'RE IN THE BINS!",
				"jammed_banner": "THEY'RE IN THE BINS! CATCH YOUR BREATH", "run_banner": "RUN! DON'T LET THEM CATCH YOU",
				"warning_banner": "BOARS! HEAD FOR HOME", "hold_banner": "THEY'RE STILL IN THE BINS! GO  %d",
				"caught_human": "THE BOARS GOT YOUR HUMAN\n\nThey stood between mama and the picnic basket.\nBig mistake.",
				"caught_dog": "BOWLED OVER\n\nMama boar went through you to get to the acorns.\nShe took your snacks, too.",
			}
		"correfoc":
			return {
				"kind": "correfoc", "speed": 140.0, "flee": false,
				"warning": "CORREFOC! RUN FROM THE FIRE DEVILS",
				"freed": "BOOM", "freed_sfx": "cracker", "caught_shout": "SINGED!",
			"jammed": "DRUMS", "jammed_sfx": "drum", "jammed_shout": "THEY STOPPED TO DANCE!",
				"jammed_banner": "THEY'VE STOPPED TO DANCE! CATCH YOUR BREATH", "run_banner": "RUN! DON'T LET THEM CATCH YOU",
				"warning_banner": "FIRE DEVILS! HEAD FOR HOME", "hold_banner": "THEY'RE STILL DANCING! GO  %d",
				"caught_human": "THE FIRE DEVILS GOT YOUR HUMAN\n\nA firecracker found their hood.\nThe phone found the gutter.",
				"caught_dog": "TAIL SINGED\n\nA sparkler went off right behind you.\nYou spent the rest of the night in a doorway.",
			}
		"dimoni":
			return {
				"kind": "dimoni", "speed": 118.0, "flee": false,
				"warning": "THE DIMONI IS LOOSE! RUN!",
				"freed": "CRUNCH", "freed_sfx": "crash", "caught_shout": "SCORCHED!",
				"jammed": "WEDGED", "jammed_sfx": "crash", "jammed_shout": "THE FLOAT'S WEDGED!",
				"jammed_banner": "THE FLOAT'S WEDGED! CATCH YOUR BREATH", "run_banner": "RUN! KEEP OUT OF THE RINGS",
				"warning_banner": "THE DIMONI'S COMING! HEAD FOR HOME", "hold_banner": "STILL WEDGED! GO  %d",
				"rocket_banner": "ROCKET! OUT OF THE RING",
				"caught_human": "THE DIMONI GOT YOUR HUMAN

They stopped to film it. It came closer.
The phone kept a lovely last video.",
				"caught_dog": "SCORCHED

The Dimoni rolled right over you.
You will smell of fireworks for a week.",
			}
		"security":
			return {
				"kind": "security", "speed": 136.0, "flee": false,
				"warning": "AIRPORT SECURITY! RUN FOR IT!",
				"freed": "PHWEEET", "freed_sfx": "whistle", "caught_shout": "STOP RIGHT THERE!",
				"jammed": "CRASH", "jammed_sfx": "crash", "jammed_shout": "SECURITY IS TANGLED UP!",
				"jammed_banner": "SECURITY IS TANGLED UP! CATCH YOUR BREATH", "run_banner": "RUN! WATCH FOR SKIDDING BAGS",
				"warning_banner": "SECURITY'S COMING! HEAD FOR THE EXIT", "hold_banner": "THEY'RE STILL TANGLED! GO  %d",
				"suitcase_banner": "SUITCASE! STEP CLEAR",
				"caught_human": "GROUNDED\n\nSecurity took your human's boarding pass.\nThey are on the no-walk list now.",
				"caught_dog": "IN THE CRATE\n\nSecurity put you in a travel crate.\nYou went around the carousel twice.",
			}
		"goat":
			return {
				"kind": "goat", "speed": 138.0, "flee": false,
				"warning": "WILD GOATS! WATCH FOR BOULDERS",
				"freed": "BLEAT", "freed_sfx": "bleat", "caught_shout": "HEADBUTTED!",
				"jammed": "HORNS WEDGED", "jammed_sfx": "clack", "jammed_shout": "THE GOAT'S HORNS ARE STUCK!",
				"jammed_banner": "THE GOAT'S HORNS ARE STUCK! CATCH YOUR BREATH", "run_banner": "RUN! WATCH FOR BOUNCING ROCKS",
				"warning_banner": "WILD GOATS! HEAD DOWN THE TRAIL", "hold_banner": "STILL WEDGED! GO  %d",
				"boulder_banner": "BOULDER! STEP CLEAR",
				"caught_human": "HEADBUTTED\n\nThe goat sent your human into the brambles.\nThe phone went the rest of the way down.",
				"caught_dog": "CORNERED\n\nThe big goat backed you up against the rock.\nYou gave him your sausages. It seemed fair.",
			}
		"groomer":
			return {
				"kind": "groomer", "speed": 128.0, "flee": false,
				"warning": "THE SNOWCAT'S BRAKE IS OFF! RUN!",
				"freed": "VROOM", "freed_sfx": "diesel", "caught_shout": "PACKED FLAT!",
				"jammed": "CLONK", "jammed_sfx": "crash", "jammed_shout": "THE SNOWCAT'S STUCK!",
				"jammed_banner": "THE SNOWCAT'S STUCK! CATCH YOUR BREATH", "run_banner": "RUN! WATCH FOR ROLLING SNOWBALLS",
				"warning_banner": "THE SNOWCAT'S LOOSE! HEAD DOWN THE PISTE", "hold_banner": "STILL STUCK! GO  %d",
				"snowball_banner": "SNOWBALL! STEP OUT OF ITS TRACK",
				"caught_human": "PACKED FLAT\n\nYour human is now part of the piste.\nVery smooth. Corduroy finish.",
				"caught_dog": "PACKED IN SNOW\n\nThe blade scooped you up with the berm.\nYou came out at the bottom as a snowdog.",
			}
		"mascots":
			return {
				"kind": "mascots", "speed": 134.0, "flee": false,
				"warning": "THE MASCOTS WANT A HUG! RUN!",
				"freed": "WHEE!", "freed_sfx": "whoop", "caught_shout": "GROUP HUG!",
				"jammed": "OOH!", "jammed_sfx": "chime", "jammed_shout": "THE MASCOTS STOPPED!",
				"jammed_banner": "THEY CAN'T RESIST A RIDE OR A QUEUE! BREATHE", "run_banner": "RUN! WATCH FOR BELLY FLOPS",
				"warning_banner": "THE MASCOTS ARE COMING! HEAD FOR THE GATES", "hold_banner": "THEY'RE STILL BUSY! GO  %d",
				"flop_banner": "BELLY FLOP! STEP OUT OF THE LANE",
				"caught_human": "GROUP HUG\n\nFive of them and not one let go.\nYour human is in the souvenir photo.",
				"caught_dog": "SOUVENIR PHOTO\n\nThe big foam dog held you up for the camera.\nYou are a fridge magnet now.",
			}
		"vet":
			return {
				"kind": "vet", "speed": CHASE_SPEED, "flee": false,
				"warning": "THE VET IS HERE! ESCAPE!",
				"freed": "NEXT!", "freed_sfx": "bell", "caught_shout": "BOOSTER TIME!",
				"jammed": "DING", "jammed_sfx": "bell", "jammed_shout": "A PATIENT NEEDS THEM!",
				"jammed_banner": "A PATIENT NEEDS THEM! CATCH YOUR BREATH", "run_banner": "RUN! DON'T LET THEM CATCH YOU",
				"warning_banner": "THE VET'S COMING! HEAD FOR HOME", "hold_banner": "THEY'RE STILL BUSY! GO  %d",
				"caught_human": "THE VET GOT YOUR HUMAN\n\nThey handed you over for your booster shot.\nYou will never trust them again.",
				"caught_dog": "CONE OF SHAME\n\nThe cone slipped over your head.\nThree weeks of bumping into doorways.",
			}
		"flood":
			return {
				"kind": "flood", "speed": FLOOD_SPEED, "flee": false,
				"warning": "THE RIVER'S UP! HEAD FOR HOME",
				"warning_banner": "THE RIVER'S RISING! HEAD FOR HOME",
				"caught_human": "THE FLOOD GOT YOUR HUMAN\n\nThey kept walking. The river did not.",
				"caught_dog": "YOU WENT UNDER\n\nThe shallow would have carried you.\nThe deep did not give you back.",
			}
	return {
		"kind": "sweeper", "speed": CHASE_SPEED, "flee": false,
		"warning": "STREET SWEEPER! RUN!",
		"caught_human": "THE SWEEPER GOT YOUR HUMAN\n\nThey never once looked up from the phone.\nYou did try to tell them.",
		"caught_dog": "YOU WENT INTO THE BRUSHES\n\nYou came out suspiciously clean.\nThe walk did not come out at all.",
	}


# The chase profile of a walk, or an empty dictionary when it has none.
# La Neteja's sweeper and El Besos's flood are the authored ones. A fresh
# copy each call. Keys: "id", "script" (the threat script, a path or a
# Script), "kind", "speed", "flee", "warning", "caught_human", "caught_dog",
# and "bands" (the ordered respites of the chase home: "id", "kind", "jam_y",
# and "checkpoint" on the midpoint).
static func profile_for(level: String) -> Dictionary:
	if level == CHASE_LEVEL:
		var p := kind_behavior("sweeper")
		p["id"] = CHASE_LEVEL
		p["script"] = SWEEPER_SCRIPT
		p["bands"] = NETEJA_BANDS.duplicate(true)
		p["film"] = SWEEPER_FILM
		return p
	if level == "besos":
		var f := kind_behavior("flood")
		f["id"] = "besos"
		f["script"] = "res://entities/flood.gd"
		f["bands"] = BESOS_BANDS.duplicate(true)
		f["film"] = FLOOD_FILM
		return f
	if level == "vet":
		var v := kind_behavior("vet")
		v["id"] = "vet"
		v["script"] = "res://entities/vet_threat.gd"
		v["bands"] = VET_BANDS.duplicate(true)
		v["film"] = VET_FILM
		return v
	if level == "boars":
		var b := kind_behavior("boars")
		b["id"] = "boars"
		b["script"] = "res://entities/boar_threat.gd"
		b["bands"] = BOAR_BANDS.duplicate(true)
		b["film"] = BOARS_FILM
		return b
	if level == "gracia":
		var g := kind_behavior("correfoc")
		g["id"] = "gracia"
		g["script"] = "res://entities/correfoc_threat.gd"
		g["bands"] = GRACIA_BANDS.duplicate(true)
		g["film"] = GRACIA_FILM
		return g
	if level == "cremada":
		var d := kind_behavior("dimoni")
		d["id"] = "cremada"
		d["script"] = "res://entities/dimoni_threat.gd"
		d["bands"] = CREMADA_BANDS.duplicate(true)
		d["film"] = CREMADA_FILM
		return d
	if level == "aeroport":
		var a := kind_behavior("security")
		a["id"] = "aeroport"
		a["script"] = "res://entities/aeroport_threat.gd"
		a["bands"] = AEROPORT_BANDS.duplicate(true)
		a["film"] = AEROPORT_FILM
		return a
	if level == "molina":
		var gr := kind_behavior("groomer")
		gr["id"] = "molina"
		gr["script"] = "res://entities/groomer_threat.gd"
		gr["bands"] = MOLINA_BANDS.duplicate(true)
		gr["film"] = MOLINA_FILM
		return gr
	if level == "atraccions":
		var mc := kind_behavior("mascots")
		mc["id"] = "atraccions"
		mc["script"] = "res://entities/mascot_threat.gd"
		mc["bands"] = MASCOT_BANDS.duplicate(true)
		mc["film"] = MASCOT_FILM
		return mc
	if level == "montserrat":
		var g := kind_behavior("goat")
		g["id"] = "montserrat"
		g["script"] = "res://entities/goat_threat.gd"
		g["bands"] = MONTSERRAT_BANDS.duplicate(true)
		g["film"] = MONTSERRAT_FILM
		return g
	return {}


# What a walk's chase compiles, for main to have ready before it begins.
static func scripts_ahead(level: String) -> Array[String]:
	var out: Array[String] = []
	var p := profile_for(level)
	for k: String in ["script", "film"]:
		if p.get(k) is String and String(p[k]) != "":
			out.append(String(p[k]))
	return out


# The profile a walk runs its chase by: its own, or for a chase forced onto a
# walk that has none, the sweeper script with kind_behavior's numbers and copy.
static func active_profile(m: Node2D) -> Dictionary:
	var p := profile_for(m.lvl)
	if p.is_empty():
		p = kind_behavior("sweeper")
		p["id"] = "hook"
		p["script"] = SWEEPER_SCRIPT
		p["bands"] = []
	return p


# The profile this chase began with (begin() holds it on main). A chase that
# was set up without begin() falls back to the walk's active profile.
static func held_profile(m: Node2D) -> Dictionary:
	if m.chase_profile.is_empty():
		return active_profile(m)
	return m.chase_profile


# The numbers and copy for this walk's chase kind: the profile's when it is
# the profile's own kind, kind_behavior's (a developer hook's) otherwise.
static func _behavior(m: Node2D, profile: Dictionary) -> Dictionary:
	if String(profile.get("kind", "")) == String(m.chase_kind):
		return profile
	return kind_behavior(String(m.chase_kind))


# At level start. La Neteja always gets one; any walk can be forced with
# --chase (slow sweeper), --bolt (fast, owner panics) or --rescue (both).
# Then a roll for which kind. It takes over the home leg, so it and the Tofu
# herding are mutually exclusive.
#
# The chase used to roll on a quarter of every walk. It lives on its own walk
# now (#20), but the roll is still made, and ignored elsewhere: the randf()
# calls are part of each walk's seeded sequence (dailies, --seed replays, the
# soak), and dropping one would reshuffle everything drawn after it. The same
# goes for the kind draw on La Neteja: it is made, and the profile's fixed
# kind wins.
static func roll(m: Node2D, args: PackedStringArray = OS.get_cmdline_user_args()) -> void:
	var chase_forced := "--chase" in args
	var bolt_forced := "--bolt" in args
	var rescue_forced := "--rescue" in args
	var profile := profile_for(m.lvl)
	var chase_walk: bool = not profile.is_empty()
	var forced := chase_forced or bolt_forced or rescue_forced
	# the old roll, drawn exactly when it always was
	var rolled: bool = forced or (not m.auto_walk and randf() < 0.25)
	m.chase_active = (forced or chase_walk) and not m.tutorial_mode
	# ...and so is the kind: whenever the old roll would have started a chase
	if m.chase_active or (rolled and not m.tutorial_mode):
		if m.chase_active:
			m.tofu_quest_active = false
		if bolt_forced:
			m.chase_kind = "bolt"
		elif rescue_forced:
			m.chase_kind = "both"
		elif chase_forced:
			m.chase_kind = "sweeper"
		else:
			var r := randf()
			m.chase_kind = "sweeper" if r < 0.4 else ("bolt" if r < 0.75 else "both")
			# ordinary play on a profiled walk: drawn, then ignored
			if chase_walk:
				m.chase_kind = String(profile["kind"])


# On entering the home leg, when this walk rolled a chase. `profile` is the
# walk's own unless a caller hands one in.
static func begin(m: Node2D, profile: Dictionary = {}) -> void:
	if profile.is_empty():
		profile = active_profile(m)
	clear_catch_pose(m)
	# the one profile the rest of this chase (the catch copy, later the
	# bands) is read from
	m.chase_profile = profile
	var behavior := _behavior(m, profile)
	var threat_script = profile["script"]
	if not threat_script is Script:
		threat_script = load(String(threat_script))
	var sweeper := Node2D.new()
	sweeper.set_script(threat_script)
	sweeper.kind = m.chase_kind
	m.chase_sweeper = sweeper
	sweeper.z_index = THREAT_Z
	m.add_child(sweeper)
	# Behind the living: the brushes reach a little past the kill line, and a
	# machine drawn over the human or the leash (#20) read as a bug, not a
	# threat. Anyone it draws over is already caught - see the catch beat.
	m.move_child(sweeper, mini(m.dog.get_index(), m.human.get_index()))
	m.chase_min_gap = INF
	var spd: float = behavior.get("speed", CHASE_SPEED)
	# --shot-sweeper starts it right on your heels instead of a corridor
	# away, so the machine can be photographed and its art reviewed. It
	# spends the rest of the chase behind the camera, which is exactly how
	# it went unlooked-at long enough to end up as a wall of rectangles.
	var gap: float = 250.0 if "--shot-sweeper" in OS.get_cmdline_user_args() else CHASE_START_GAP
	sweeper.setup(m, m.dog.global_position.y - gap, m.walk_cx, m.walk_half, spd)
	if sweeper.has_method("body_rect"):
		sweeper.drive.clear_under(m, sweeper.body_rect())
	# only the dumpsters still ahead of it: a chase forced on from further
	# down the street must not start stuck on one it never reached
	for j: Vector2 in m.chase_jams:
		if j.y > sweeper.front_y:
			sweeper.jams.append(j)
	sweeper.kerb_blocks = m.chase_kerb_blocks.duplicate()
	m.chase_lean = 0.0
	m.chase_shave_armed = false
	# the destination checkpoint, before anything is said
	ChaseCheckpoint.store(m, "destination")
	# the walk's film is the telegraph: the warning follows it. A continue
	# from the checkpoint repeats only the warning (continue_run).
	var film := String(profile.get("film", ""))
	if film != "" and Walks.part("res://intro/film_player.gd").should_play(m):
		m.chase_phase = "film"
		Walks.part("res://intro/film_player.gd").play(m, load(film), func() -> void: _warn(m, behavior))
	else:
		_warn(m, behavior)


# The warning, and the head start that follows it: the machine is held
# until both are over.
static func _warn(m: Node2D, behavior: Dictionary) -> void:
	m.chase_phase = "warning"
	m.chase_phase_t = WARNING_SECS
	m.shake_t = 1.0
	if behavior.get("flee", false):
		m.human.panic = true
	if String(behavior.get("kind", "")) == "flood":
		Sfx.play("whistle", 0.8, -4.0)
		m.human.notice(I18n.t("w_not_our_problem"), 1.2)
	if behavior.has("warning_color"):
		m.float_text(m.human.global_position, String(behavior.get("warning", "")), behavior["warning_color"])
	else:
		m.feed.say(String(behavior.get("warning", "")), EventFeed.Tone.BAD)


# The head start is over: the machine runs and can catch. Tests call this to
# skip straight to the chase.
static func release(m: Node2D) -> void:
	m.chase_phase = "chase"
	m.chase_phase_t = 0.0


# Moving on the pair right now: what SCARED is fed by (mood_wiring.gd). Not
# before or after the chase, not held by a warning, a head start or a
# countdown, and not stuck on a dumpster.
static func advancing(m: Node2D) -> bool:
	var sweeper: Node2D = m.chase_sweeper
	return m.chase_active and sweeper != null and String(m.chase_phase) == "chase" \
		and not sweeper.jammed()


# The authored leading boundary that camera and fear share. A threat with a
# recoverable outer zone, such as floodwater, exposes that shallow edge with
# threat_boundary(); the sweeper's brushes remain its front_y.
static func threat_boundary(threat: Node2D) -> float:
	if threat.has_method("threat_boundary"):
		return float(threat.call("threat_boundary"))
	return float(threat.get("front_y"))


# Whether an authored threat boundary has entered the rendered world view far
# enough to read.
static func threat_visible(m: Node2D, boundary_y: float) -> bool:
	var zoom_y := maxf(float(m.cam.zoom.y), 0.01)
	var viewport_h := float(m.get_viewport_rect().size.y)
	# without the shake, which runs on the wall clock (main.steady_cam_y)
	var rendered_top := float(m.cam.get_screen_center_position().y) - float(m.cam.offset.y) - viewport_h * 0.5 / zoom_y
	return (boundary_y - rendered_top) * zoom_y >= THREAT_VISIBLE_PX - 0.001


# The chase_lean target remains the one camera mechanism, capped by the
# rendered runway below the southernmost body.
static func camera_target(boundary_y: float, dog_y: float, human_y: float,
		viewport_h: float, zoom_y: float) -> float:
	zoom_y = maxf(zoom_y, 0.01)
	var cam_y := (dog_y + human_y) * 0.5 + CAMERA_PAIR_OFFSET_Y
	var view_half := viewport_h * 0.5 / zoom_y
	var need: float = (cam_y - view_half) - (boundary_y - LEAN_SHOW)
	var max_lean := camera_runway_cap(dog_y, human_y, viewport_h, zoom_y)
	# Begin the lean one small screen band before it can reveal the boundary.
	# The smooth ramp avoids pumping as the pair's separation changes the cap.
	var visible_reach := max_lean + LEAN_SHOW - THREAT_VISIBLE_PX / zoom_y
	var approach := clampf((visible_reach + LEAN_APPROACH_PX / zoom_y - need)
		/ (LEAN_APPROACH_PX / zoom_y), 0.0, 1.0)
	return clampf(need, 0.0, max_lean) * approach


static func camera_runway_cap(dog_y: float, human_y: float,
		viewport_h: float, zoom_y: float, follow_speed_y: float = 0.0,
		smoothing_speed: float = 6.0) -> float:
	zoom_y = maxf(zoom_y, 0.01)
	var cam_y := (dog_y + human_y) * 0.5 + CAMERA_PAIR_OFFSET_Y
	var view_half := viewport_h * 0.5 / zoom_y
	var smoothing_lag := maxf(follow_speed_y, 0.0) / maxf(smoothing_speed, 0.01)
	var runway_world := CAMERA_RUNWAY_PX / zoom_y + CAMERA_SHAKE_WORLD + smoothing_lag
	var runway_cap := cam_y + view_half - maxf(dog_y, human_y) - runway_world
	return minf(LEAN_MAX, runway_cap)


# A held phase's frame: the clock runs down and the machine idles where it
# is. Nothing advances, catches or pays.
static func _hold(m: Node2D, sweeper: Node2D, delta: float) -> void:
	sweeper.jammed_now = false
	sweeper.freed_now = false
	sweeper.rumble += delta
	if sweeper.has_method("touch"):
		sweeper.touch(m, delta, false)
	sweeper.global_position = Vector2(m.walk_cx, sweeper.front_y)
	sweeper.queue_redraw()
	_lean(m, sweeper, delta)
	m.chase_phase_t = float(m.chase_phase_t) - delta
	if m.chase_phase_t > 0.0:
		return
	match String(m.chase_phase):
		"warning":
			m.chase_phase = "head_start"
			m.chase_phase_t = HEAD_START_SECS
		"hold":
			# the countdown was the respite: whatever was left of the jam goes
			sweeper.jam_t = 0.0
			_say_freed(m, sweeper)
			release(m)
		_:
			release(m)


static func _say_freed(m: Node2D, sweeper: Node2D) -> void:
	if String(m.chase_kind) == "flood":
		Sfx.play("splash", 0.8, -6.0)
		m.float_text(Vector2(m.walk_cx, sweeper.front_y - 40.0), I18n.t("w_spill"), Color(0.7, 0.88, 1.0))
		return
	var behavior := _behavior(m, held_profile(m))
	Sfx.play(String(behavior.get("freed_sfx", "hiss")), 0.9, -6.0)
	m.float_text(Vector2(m.walk_cx + sweeper.sway, sweeper.front_y - 60.0), String(behavior.get("freed", I18n.t("w_vrrroom"))), Color(1.0, 0.7, 0.4))


# Whether the jam the machine just snagged on is the profile's checkpoint.
static func _checkpoint_jam(m: Node2D, at: Vector2) -> bool:
	for band: Dictionary in held_profile(m).get("bands", []):
		if bool(band.get("checkpoint", false)) and absf(float(band.get("jam_y", INF)) - at.y) < BAND_JAM_REACH:
			return true
	return false


# What the banner says on the walk home ("" with no chase on the road).
static func banner(m: Node2D) -> String:
	var sweeper: Node2D = m.chase_sweeper
	if not m.chase_active or sweeper == null:
		return ""
	var left := int(ceil(maxf(float(m.chase_phase_t), 0.0)))
	match String(m.chase_phase):
		"warning":
			return _line(m, "warning_banner", "chase_warning")
		"head_start":
			return I18n.t("chase_head_start") % left
		"hold":
			if String(m.chase_kind) == "flood":
				return I18n.t("chase_flood_hold") % left
			return _line(m, "hold_banner", "chase_hold") % left
	if sweeper.jammed():
		if String(m.chase_kind) == "flood":
			if sweeper.front_y < LevelBuild.BESOS_JAM_Y - 200.0:
				return I18n.t("chase_weir")
			return I18n.t("chase_apron")
		return _line(m, "jammed_banner", "chase_jammed")
	if m.chase_kind == "both":
		return I18n.t("chase_both")
	if m.chase_kind == "bolt":
		return I18n.t("chase_bolt")
	if m.chase_kind == "flood":
		return I18n.t("chase_flood_run")
	if sweeper.has_method("rocket_warning") and bool(sweeper.call("rocket_warning")):
		return _line(m, "rocket_banner", "chase_rocket")
	if sweeper.has_method("suitcase_warning") and bool(sweeper.call("suitcase_warning")):
		return _line(m, "suitcase_banner", "chase_suitcase")
	if sweeper.has_method("snowball_warning") and bool(sweeper.call("snowball_warning")):
		return _line(m, "snowball_banner", "chase_snowball")
	if sweeper.has_method("flop_warning") and bool(sweeper.call("flop_warning")):
		return _line(m, "flop_banner", "chase_flop")
	if sweeper.has_method("boulder_warning") and bool(sweeper.call("boulder_warning")):
		return _line(m, "boulder_banner", "chase_boulder")
	return _line(m, "run_banner", "chase_run")


# One of the threat's banners in the player's language: its profile's own
# words, or the shared default (an I18n key) when it has none.
static func _line(m: Node2D, field: String, fallback: String) -> String:
	var b: Dictionary = _behavior(m, held_profile(m))
	return I18n.of_english(String(b[field])) if b.has(field) else I18n.t(fallback)


# The end card's retry is "continue": the walk was lost on the home leg, to
# anything, with a checkpoint held. A loss on the way out has none.
static func can_continue(m: Node2D) -> bool:
	return not (m.chase_checkpoint as Dictionary).is_empty() and String(m.phase) == "home" \
		and m.started and m.frozen and not m.finished and not m.paused and m.msg_label.visible


# Back to the latest checkpoint, in place: its values replace the walk's,
# the card goes, and the destination repeats its warning and head start
# while the midpoint holds the machine at its jam for a countdown.
static func continue_run(m: Node2D) -> void:
	var snap: Dictionary = m.chase_checkpoint
	ChaseCheckpoint.restore(m, snap)
	clear_catch_pose(m)
	var sweeper: Node2D = m.chase_sweeper
	if sweeper != null and "squad" in sweeper:
		# a line on foot goes back to its places with the machine's numbers
		sweeper.squad.reseat(m, Vector2(sweeper.cx + sweeper.sway, sweeper.front_y))
		if sweeper.has_method("continued"):
			sweeper.continued()
	m.msg_label.visible = false
	m.dim.visible = false
	m.feed.clear()
	m.frozen = false
	Engine.time_scale = 1.0
	if String(snap.get("id", "")) == "midpoint":
		m.chase_phase = "hold"
		m.chase_phase_t = HOLD_SECS
		m.shake_t = 0.0
	else:
		_warn(m, _behavior(m, held_profile(m)))
	m.cam.position = (m.dog.global_position + m.human.global_position) * 0.5 \
		+ Vector2(0.0, CAMERA_PAIR_OFFSET_Y - float(m.chase_lean))
	m.cam.reset_smoothing()
	m._update_hud()


# Every physics frame of the home leg.
static func tick(m: Node2D, delta: float) -> void:
	if not m.wrecked.is_empty():
		ChaseWrecks.tick(m, delta)
	var sweeper: Node2D = m.chase_sweeper
	if sweeper == null:
		return
	if m.chase_catch_t > 0.0:
		tick_catch(m, delta)
		return
	if String(m.chase_phase) != "chase" and m.chase_catch_t <= 0.0:
		_hold(m, sweeper, delta)
		return
	var rear: float = minf(sweeper.gap_to(m.dog.global_position), sweeper.gap_to(m.human.global_position))
	var pull := loom_pull(sweeper, rear, float(m.get_viewport_rect().size.y), float(m.cam.zoom.y))
	var sq = sweeper.get("squad")
	if sq != null:
		sq.pull_speed = pull
	sweeper.advance(delta, rear, m.dog.global_position.x - m.walk_cx)
	if sq != null:
		sq.pull_speed = 0.0
	sweeper.front_y += pull * delta
	sweeper.global_position = Vector2(m.walk_cx, sweeper.front_y)
	sweeper.queue_redraw()
	if sweeper.jammed_now:
		m.shake_t = maxf(m.shake_t, 0.6)
		if String(m.chase_kind) == "flood":
			Sfx.play("splash", 0.85, -8.0)
			m.float_text(Vector2(m.walk_cx, sweeper.front_y), I18n.t("w_hold"), Color(0.75, 0.9, 1.0))
			m.feed.say(I18n.t("w_it_s_holding"), EventFeed.Tone.GOOD)
		else:
			var jb := _behavior(m, held_profile(m))
			Sfx.play(String(jb.get("jammed_sfx", "crash")), 0.9, -4.0)
			m.float_text(Vector2(m.walk_cx + sweeper.jam_side * (m.walk_half - 40.0), sweeper.front_y),
				String(jb.get("jammed", "CLONK")), Color(1.0, 0.85, 0.5))
			m.feed.say(String(jb.get("jammed_shout", I18n.t("w_its_jammed"))), EventFeed.Tone.GOOD)
	elif sweeper.freed_now:
		_say_freed(m, sweeper)
	if sweeper.sweep_junk(m.get_tree().get_nodes_in_group("cones")) > 0:
		Sfx.play("clatter", 0.9, -8.0)
	if sweeper.has_method("touch"):
		# soak only. The flood already shoved, before the leash.
		sweeper.touch(m, delta, false)
	# a low rumble the closer it gets to the dog
	var gap: float = sweeper.gap_to(m.dog.global_position)
	if gap < 260.0:
		m.shake_t = maxf(m.shake_t, 0.25)
	rear = minf(gap, sweeper.gap_to(m.human.global_position))
	# held at its jam: the midpoint checkpoint, if this is its jam, and only
	# with both of them clear of the leading edge and no catch already
	# rolling. For the sweeper that edge is the brushes; for the flood it is
	# the shallow water, or standing safely on the dry maintenance apron.
	var dog_clear: bool = m.dog.global_position.y > threat_boundary(sweeper) \
		or (sweeper.has_method("_on_apron") and bool(sweeper.call("_on_apron", m.dog.global_position)))
	var human_clear: bool = m.human.global_position.y > threat_boundary(sweeper) \
		or (sweeper.has_method("_on_apron") and bool(sweeper.call("_on_apron", m.human.global_position)))
	var clear: bool = dog_clear and human_clear
	if sweeper.jammed_now and m.chase_catch_t <= 0.0 and clear \
			and _checkpoint_jam(m, sweeper.jam_at):
		ChaseCheckpoint.store(m, "midpoint")
	m.chase_min_gap = minf(m.chase_min_gap, rear)
	_lean(m, sweeper, delta)
	if m.auto_walk:
		return  # the attract/CI bot carries an unsweepable dog
	if rear > 0.0 and rear < CLOSE_SHAVE_GAP:
		m.chase_shave_armed = true
	elif m.chase_shave_armed and rear > CLOSE_SHAVE_CLEAR:
		m.chase_shave_armed = false
		m.bones += CLOSE_SHAVE_BONES
		m.combo.add("CLOSE SHAVE", 6)
		Sfx.play("save", 1.3)
		m.float_text(m.dog.global_position, I18n.t("w_close_shave") % CLOSE_SHAVE_BONES, Color(0.75, 0.9, 1.0))
		m._slowmo()
	if sweeper.caught(m.human.global_position):
		_catch(m, I18n.of_english(String(_behavior(m, held_profile(m)).get("caught_human", ""))), "human")
	elif sweeper.caught(m.dog.global_position):
		_catch(m, I18n.of_english(String(_behavior(m, held_profile(m)).get("caught_dog", ""))), "dog")


# How far the camera leans back up the street this frame: just enough to bring
# the threat's authored boundary LEAN_SHOW into the top of the screen, eased.
# The rubber band's reach: how far above the rearmost of you the threat may
# fall before it is pulled in, a share of the screen's height in world px.
static func loom_band(view_h: float, zoom_y: float) -> float:
	return view_h / maxf(zoom_y, 0.01) * LOOM_SHARE


# How much faster than its own speed the threat is pulled down the walk this
# frame (px/s): none within the band or while it is jammed, ramping with how
# far behind it has fallen beyond it.
static func loom_pull(threat: Node2D, rear: float, view_h: float, zoom_y: float) -> float:
	var jt = threat.get("jam_t")
	if jt != null and float(jt) > 0.0:
		return 0.0
	var beyond := rear - loom_band(view_h, zoom_y)
	if beyond <= 0.0:
		return 0.0
	return minf(LOOM_PULL, beyond * LOOM_GAIN)


static func _lean(m: Node2D, sweeper: Node2D, delta: float) -> void:
	var want := camera_target(threat_boundary(sweeper),
		float(m.dog.global_position.y), float(m.human.global_position.y),
		float(m.get_viewport_rect().size.y), float(m.cam.zoom.y))
	var eased := lerpf(float(m.chase_lean), want, 1.0 - exp(-LEAN_RATE * delta))
	# Easing may never carry an old, larger lean past this frame's safety cap
	# when the leash opens and the southernmost body moves down-screen.
	var cap := camera_runway_cap(float(m.dog.global_position.y),
		float(m.human.global_position.y), float(m.get_viewport_rect().size.y),
		float(m.cam.zoom.y), maxf(float(m.dog.velocity.y), float(m.human.velocity.y)),
		float(m.cam.position_smoothing_speed))
	m.chase_lean = minf(eased, cap)


# Caught: gameplay is decided now. The remaining beat moves only draw
# transforms; body positions, the rope solver and the walk clock stay frozen.
static func _catch(m: Node2D, msg: String, first: String) -> void:
	var sweeper: Node2D = m.chase_sweeper
	clear_catch_pose(m)
	sweeper.z_index = 8
	# frozen stops every self-running entity (bikes too) and the walk's input
	m.frozen = true
	m.chase_catch_t = CATCH_BEAT
	m.chase_catch_msg = msg
	m.chase_catch_first = first
	m.dog.velocity = Vector2.ZERO
	m.human.velocity = Vector2.ZERO
	m.shake_t = 1.0
	var shout := I18n.t("w_swept_away") if String(m.chase_kind) == "flood" \
		else String(_behavior(m, held_profile(m)).get("caught_shout", I18n.t("w_swept")))
	m.feed.say(shout, EventFeed.Tone.BAD)


static func tick_catch(m: Node2D, delta: float) -> void:
	m.chase_catch_elapsed = minf(float(m.chase_catch_elapsed) + delta, CATCH_BEAT)
	m.chase_catch_t = maxf(CATCH_BEAT - float(m.chase_catch_elapsed), 0.0)
	m.shake_t = maxf(m.shake_t, 0.4)
	_apply_catch_pose(m, float(m.chase_catch_elapsed) / CATCH_BEAT)
	if m.chase_catch_t <= 0.0:
		m._death(m.chase_catch_msg, "chase")


static func clear_catch_pose(m: Node2D) -> void:
	m.chase_catch_t = 0.0
	m.chase_catch_msg = ""
	m.chase_catch_first = ""
	m.chase_catch_elapsed = 0.0
	if m.dog != null:
		m.dog.presentation_offset = Vector2.ZERO
		m.dog.presentation_rotation = 0.0
		m.dog.queue_redraw()
	if m.human != null:
		m.human.presentation_offset = Vector2.ZERO
		m.human.presentation_rotation = 0.0
		m.human.queue_redraw()
	if m.leash != null:
		m.leash.presentation_dog_offset = Vector2.ZERO
		m.leash.presentation_human_offset = Vector2.ZERO
		m.leash.queue_redraw()
	if m.chase_sweeper != null:
		m.chase_sweeper.z_index = THREAT_Z


static func _apply_catch_pose(m: Node2D, amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	var first_p := smoothstep(0.0, 0.68, amount)
	var other_p := smoothstep(0.14, 1.0, amount)
	var side := -1.0 if String(m.chase_catch_first) == "dog" else 1.0
	var first_world := Vector2(side * sin(first_p * PI) * 28.0,
		-first_p * 82.0 - sin(first_p * PI) * 14.0)
	var other_world := Vector2(-side * sin(other_p * PI) * 34.0,
		-other_p * 58.0 - sin(other_p * PI) * 8.0)
	var dog_world := first_world if String(m.chase_catch_first) == "dog" else other_world
	var human_world := first_world if String(m.chase_catch_first) == "human" else other_world
	m.dog.presentation_offset = dog_world.rotated(-float(m.dog.global_rotation))
	m.human.presentation_offset = human_world.rotated(-float(m.human.global_rotation))
	m.dog.presentation_rotation = side * 1.45 * first_p \
		if String(m.chase_catch_first) == "dog" else -side * 1.05 * other_p
	m.human.presentation_rotation = side * 1.25 * first_p \
		if String(m.chase_catch_first) == "human" else -side * 0.95 * other_p
	# each end turns with its body about the body's centre, so the handle stays
	# in the tossed fist and the clip on the tumbling collar
	var leash: Node2D = m.leash
	var pts: Array[Vector2] = leash.pts
	var dog_arm: Vector2 = (pts[0] if not pts.is_empty() else m.dog.global_position) - m.dog.global_position
	var hand_arm: Vector2 = leash._hand_pos() - m.human.global_position
	leash.presentation_dog_offset = dog_world \
		+ dog_arm.rotated(float(m.dog.presentation_rotation)) - dog_arm
	leash.presentation_human_offset = human_world \
		+ hand_arm.rotated(float(m.human.presentation_rotation)) - hand_arm
	m.dog.queue_redraw()
	m.human.queue_redraw()
	m.leash.queue_redraw()
