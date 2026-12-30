extends Node2D

const SpeechBubble := preload("res://world/speech_bubble.gd")
const TutorialSteps := preload("res://systems/tutorial.gd")
const Cast := preload("res://entities/challenger_cast.gd")
const DareMarks := preload("res://entities/dare_marks.gd")

# The dare-giver (Combo Phase B): somebody on the walk who dares you into a
# bounded trick window as you pass. Who it is depends on the walk (WHO): a
# show-off kid on a bench by default, the bronze monkey on the Pont del
# Petroli's steps, a living statue on La Rambla, and so on. Pure flavour plus
# a proximity trigger - the challenge logic and reward live in challenge.gd
# and main.
#
# Whatever their voice, every one of them says the same three things plainly,
# because a walk is chaos and a dare has to read at a glance: how many tricks
# in how many seconds, that a bark takes it (the bubble and the card both say
# so), and what happens next. Nothing starts until she barks; walking off
# lapses the offer and it is made again when she comes back.
#
# Every giver has the same three dares, LADDER, and one rule for another go,
# which the giver says out loud and the result card repeats:
#   win   the next dare is harder; lose  the same dare again;
#   either way, stay close (RETRY_WAIT) or come back later (leave notice_r()
#   and return) and they offer it.
# After the last dare is won they have nothing left. Losing costs nothing and
# a dare can be tried as often as she likes. The autowalk bot takes the first
# dare by itself and gets no other, so its traversal stays deterministic.

const NOTICE_R := 240.0
# a follow-up: offered when she comes back within notice_r() after leaving,
# or after RETRY_WAIT while she is still within NEAR_R (on screen); an offer
# she has not taken lapses past NEAR_R
const NEAR_R := 420.0
const RETRY_WAIT := 5.0
# trick count and seconds, easiest first
# (measured with tools/dare_bot.gd: a bot that only swings round poles lands
# about one trick in four seconds; a player who mixes in flings and grinds,
# with the dare's free zoomies, does better)
const LADDER := [[4, 20.0], [6, 25.0], [8, 30.0]]

# who gives the dare on each walk; anywhere not listed (El Barri, the First
# Walk), the kid from your street. Most of the walks' own cast is drawn in
# entities/challenger_cast.gd.
const WHO := {"beach": "monkey", "street": "statue", "port": "fisher", "site": "builder", "besos": "skater",
	"oldtown": "busker", "market": "avia", "montjuic": "runner", "guell": "painter", "partit": "fan",
	"station": "commuter", "metro": "breaker",
	"park": "kite", "rain": "umbrella", "sarria": "baker", "trail": "picker", "spook": "castanyera",
	"scrap": "scrapper", "neteja": "nightowl", "reial": "flamenco", "vet": "catlady", "tibidabo": "balloons",
	"aigues": "hiker", "horta": "gardener", "llevant": "surfer", "boars": "ranger", "gracia": "drummer",
	"carmel": "photographer", "superilla": "chess", "forum": "drone", "espanya": "bubbles", "raval": "fortune",
	"eixample": "guide", "angels": "skateboarder", "poble": "potter", "ciutadella": "juggler", "cremada": "devil",
	"aeroport": "pilot", "montserrat": "monk", "diagonal": "rider", "blai": "cook", "sitges": "kitesurfer", "santpau": "sketcher", "molina": "instructor",
	"ronda": "snorkeler", "encants": "haggler", "tarragona": "gladiator", "vic": "farmer", "atraccions": "balloon", "girona": "florist",
	"poblenou": "horchatero", "xemeneies": "muralist", "llucia": "caroler", "santacoloma": "barber"}

# where they are on a walk whose spot main's rule (either side of the
# corridor 1600 px in) would put on something or under it: El Metro's
# escalator, a palm's crown on Plaça Reial, the solar pergola on El Fòrum
const AT := {"metro": Vector2(445.0, -1430.0), "reial": Vector2(800.0, -1850.0), "forum": Vector2(820.0, -1150.0), "santpau": Vector2(780.0, -1580.0),
	"sitges": Vector2(444.0, -1460.0),
	"ronda": Vector2(655.0, -2150.0),
	"encants": Vector2(520.0, -1650.0),
	"tarragona": Vector2(640.0, -2120.0),
	"vic": Vector2(780.0, -2380.0), "atraccions": Vector2(640.0, -780.0), "girona": Vector2(474.0, -2140.0),
	"poblenou": Vector2(760.0, -1480.0), "xemeneies": Vector2(690.0, -1620.0), "llucia": Vector2(730.0, -3080.0), "santacoloma": Vector2(730.0, -1960.0)}

# what each of them sits or stands on, solid and wrapping the leash; the
# monkey's marble block is the walk's own (LevelBuild.beach_block_stones)
const FOOTPRINT := {"kid": Vector2(28.0, 62.0), "statue": Vector2(30.0, 30.0), "fisher": Vector2(26.0, 26.0),
	"builder": Vector2(24.0, 24.0), "skater": Vector2(20.0, 20.0), "monkey": Vector2.ZERO,
	"busker": Vector2(24.0, 24.0), "avia": Vector2(22.0, 22.0), "runner": Vector2(18.0, 18.0),
	"painter": Vector2(26.0, 26.0), "fan": Vector2(20.0, 20.0), "commuter": Vector2(28.0, 22.0), "breaker": Vector2(24.0, 24.0),
	"kite": Vector2(20.0, 20.0), "umbrella": Vector2(22.0, 22.0), "baker": Vector2(22.0, 22.0),
	"picker": Vector2(24.0, 22.0), "castanyera": Vector2(28.0, 28.0), "scrapper": Vector2(26.0, 26.0),
	"nightowl": Vector2(18.0, 18.0), "flamenco": Vector2(24.0, 24.0), "catlady": Vector2(24.0, 22.0),
	"balloons": Vector2(20.0, 20.0), "hiker": Vector2(22.0, 22.0), "gardener": Vector2(20.0, 20.0),
	"surfer": Vector2(22.0, 22.0), "ranger": Vector2(20.0, 20.0), "drummer": Vector2(22.0, 22.0),
	"photographer": Vector2(22.0, 22.0), "chess": Vector2(30.0, 30.0), "drone": Vector2(20.0, 20.0),
	"bubbles": Vector2(20.0, 20.0), "fortune": Vector2(28.0, 28.0), "guide": Vector2(20.0, 20.0),
	"skateboarder": Vector2(20.0, 20.0), "potter": Vector2(28.0, 28.0), "juggler": Vector2(20.0, 20.0),
	"devil": Vector2(20.0, 20.0), "pilot": Vector2(24.0, 22.0), "monk": Vector2(22.0, 22.0),
	"rider": Vector2(24.0, 24.0), "cook": Vector2(20.0, 20.0), "kitesurfer": Vector2(24.0, 24.0), "sketcher": Vector2(24.0, 26.0), "instructor": Vector2(22.0, 22.0), "snorkeler": Vector2(24.0, 24.0), "haggler": Vector2(26.0, 24.0), "gladiator": Vector2(26.0, 26.0), "farmer": Vector2(24.0, 24.0), "balloon": Vector2(24.0, 28.0), "florist": Vector2(24.0, 24.0),
	"horchatero": Vector2(24.0, 24.0), "muralist": Vector2(24.0, 24.0), "caroler": Vector2(24.0, 24.0), "barber": Vector2(24.0, 24.0)}

# What each of them says, as people talk, each line starting with a capital.
# "idle" invites her, and is also all the bubble says while a dare is on offer:
# the card carries the terms and the key (second grand review, finding 5).
# "dare" names the numbers as "N tricks in N seconds"; it is not said aloud
# while the card is up. "won" says a harder one is coming and "lost" that she
# can try again, in so many words. AGAIN, COUNT and LAST are the same for
# everyone.
const AGAIN := "Another go? %d tricks in %d seconds!"
const COUNT := "%d more! Keep going!"
const LAST := "One more trick!"
const TAKE := "Bark if you're in!"
const GET_READY := "Get ready..."
const LINES := {
	"kid": {"idle": "Hey, dog! Want a dare?", "dare": "Bet you can't do %d tricks in %d seconds!",
		"won": "No way! Come back for a harder one!", "lost": "Nope! Come back and try again.",
		"done": "Okay, you're unreal."},
	"monkey": {"idle": "Hey, dog! Want a dare?", "dare": "%d tricks in %d seconds! Show me you've evolved!",
		"won": "A remarkable specimen! Come back for a harder one.", "lost": "Not yet! Come back and try again.",
		"done": "Survival of the fittest. That's you."},
	"statue": {"idle": "Psst... Want a dare?", "dare": "Psst! %d tricks in %d seconds, while I stand here!",
		"won": "Bravo! Come back for a harder one!", "lost": "Too slow! Come back and try again.",
		"done": "Even I almost moved."},
	"fisher": {"idle": "Nothing's biting. Want a dare?", "dare": "%d tricks in %d seconds, before I catch a fish!",
		"won": "What a catch! Come back for a harder one.", "lost": "Slipped the hook! Come back and try again.",
		"done": "Best catch all day."},
	"builder": {"idle": "On my break. Want a dare?", "dare": "%d tricks in %d seconds, before my break's over!",
		"won": "Solid work! Come back for a harder one.", "lost": "Not up to code! Come back and try again.",
		"done": "You can work on my crew any day."},
	"skater": {"idle": "Hey, dog! Want a dare?", "dare": "%d tricks in %d seconds! Can you keep up?",
		"won": "Sick! Come back for a harder one!", "lost": "Bailed! Come back and try again.",
		"done": "Teach me your ways."},
	"busker": {"idle": "Fancy a dare, while I play?", "dare": "%d tricks in %d seconds, in time with the music!",
		"won": "Encore! Come back for a harder one!", "lost": "Off the beat! Come back and try again.",
		"done": "I'm writing a song about you."},
	"avia": {"idle": "You, dog! Want a dare?", "dare": "%d tricks in %d seconds? I'll believe it when I see it!",
		"won": "Mare meva! Come back for a harder one.", "lost": "Too slow, maco! Come back and try again.",
		"done": "Wait till I tell the fishmonger."},
	"runner": {"idle": "Hey, dog! Want a dare?", "dare": "%d tricks in %d seconds! I'll time you!",
		"won": "New record! Come back for a harder one.", "lost": "Out of breath? Come back and try again.",
		"done": "You should run the marathon."},
	"painter": {"idle": "Will you sit for a portrait? ...No? A dare, then.", "dare": "%d tricks in %d seconds, while I paint!",
		"won": "A masterpiece! Come back for a harder one.", "lost": "Smudged it! Come back and try again.",
		"done": "I'm painting you next."},
	"fan": {"idle": "Hey, dog! Want a dare?", "dare": "%d tricks in %d seconds, before the match starts!",
		"won": "GOLAZO! Come back for a harder one!", "lost": "Offside! Come back and try again.",
		"done": "Somebody sign this dog!"},
	"commuter": {"idle": "Train's delayed again. Want a dare?", "dare": "%d tricks in %d seconds, before my train comes!",
		"won": "Right on time! Come back for a harder one.", "lost": "Missed it! Come back and try again.",
		"done": "Best part of my commute."},
	"breaker": {"idle": "Yo, dog! Want a dare?", "dare": "%d tricks in %d seconds! Show me your moves!",
		"won": "Fresh! Come back for a harder one!", "lost": "Lost the beat! Come back and try again.",
		"done": "You're in the crew now."},
	"kite": {"idle": "Hey, dog! Want a dare?", "dare": "%d tricks in %d seconds, before the wind drops!",
		"won": "Up and away! Come back for a harder one.", "lost": "Tangled! Come back and try again.",
		"done": "You fly higher than my kite."},
	"umbrella": {"idle": "Umbrella? No? A dare, then.", "dare": "%d tricks in %d seconds, before the rain stops!",
		"won": "Dry as a bone! Come back for a harder one.", "lost": "Soaked! Come back and try again.",
		"done": "Take an umbrella. On the house."},
	"baker": {"idle": "Morning, dog! Want a dare?", "dare": "%d tricks in %d seconds, before the bread's out!",
		"won": "Fresh out of the oven! Come back for a harder one.", "lost": "Half-baked! Come back and try again.",
		"done": "You've earned a crust."},
	"picker": {"idle": "Shh, mushrooms. Want a dare?", "dare": "%d tricks in %d seconds, while I fill my basket!",
		"won": "A real find! Come back for a harder one.", "lost": "Wrong mushroom! Come back and try again.",
		"done": "Best find of the season."},
	"castanyera": {"idle": "Hot chestnuts! Or a dare?", "dare": "%d tricks in %d seconds, before they burn!",
		"won": "Nicely roasted! Come back for a harder one.", "lost": "Gone cold! Come back and try again.",
		"done": "A cone on the house, dog."},
	"scrapper": {"idle": "Anything metal? No? A dare, then.", "dare": "%d tricks in %d seconds! Scrap or treasure?",
		"won": "Treasure! Come back for a harder one.", "lost": "Scrap! Come back and try again.",
		"done": "Worth your weight in copper."},
	"nightowl": {"idle": "Still up? Me too. Want a dare?", "dare": "%d tricks in %d seconds, before the sun's up!",
		"won": "What a night! Come back for a harder one.", "lost": "Lights out! Come back and try again.",
		"done": "Best part of my night."},
	"flamenco": {"idle": "Olé! Want a dare?", "dare": "%d tricks in %d seconds, in time with my heels!",
		"won": "Olé, olé! Come back for a harder one!", "lost": "Missed the beat! Come back and try again.",
		"done": "You've got duende, dog."},
	"catlady": {"idle": "Mittens says hi. Want a dare?", "dare": "%d tricks in %d seconds! Mittens is watching.",
		"won": "Even Mittens is impressed! Come back for a harder one.", "lost": "Mittens yawned. Come back and try again.",
		"done": "Mittens wants your autograph."},
	"balloons": {"idle": "Balloon, dog? Or a dare?", "dare": "%d tricks in %d seconds, before one floats off!",
		"won": "Pop! Come back for a harder one!", "lost": "Floated off! Come back and try again.",
		"done": "You get the big red one."},
	"hiker": {"idle": "Long way up. Want a dare?", "dare": "%d tricks in %d seconds, while I catch my breath!",
		"won": "Peak performance! Come back for a harder one.", "lost": "Uphill battle! Come back and try again.",
		"done": "You should lead the hike."},
	"gardener": {"idle": "Mind the hedges. Want a dare?", "dare": "%d tricks in %d seconds, while I trim!",
		"won": "Neat work! Come back for a harder one.", "lost": "Overgrown! Come back and try again.",
		"done": "Even the maze is impressed."},
	"surfer": {"idle": "No waves today. Want a dare?", "dare": "%d tricks in %d seconds! Ride it out!",
		"won": "Gnarly! Come back for a harder one!", "lost": "Wiped out! Come back and try again.",
		"done": "You're shredding, dog."},
	"ranger": {"idle": "Seen any boars? A dare, then.", "dare": "%d tricks in %d seconds, before the boars show up!",
		"won": "Wild! Come back for a harder one.", "lost": "Lost the trail! Come back and try again.",
		"done": "You're going in my report."},
	"drummer": {"idle": "It's the festa! Want a dare?", "dare": "%d tricks in %d seconds, to my drum!",
		"won": "Bang on! Come back for a harder one!", "lost": "Out of time! Come back and try again.",
		"done": "Lead the parade, dog."},
	"photographer": {"idle": "Golden hour! Want a dare?", "dare": "%d tricks in %d seconds! I'll shoot the lot.",
		"won": "Got the shot! Come back for a harder one.", "lost": "Blurry! Come back and try again.",
		"done": "Cover shot, right there."},
	"chess": {"idle": "Your move. Want a dare?", "dare": "%d tricks in %d seconds. Check?",
		"won": "Checkmate! Come back for a harder one.", "lost": "Stalemate! Come back and try again.",
		"done": "Grandmaster dog."},
	"drone": {"idle": "Look up! Want a dare?", "dare": "%d tricks in %d seconds! I'm filming.",
		"won": "Great footage! Come back for a harder one.", "lost": "Battery low! Come back and try again.",
		"done": "You're going viral."},
	"bubbles": {"idle": "Pop one! Or take a dare?", "dare": "%d tricks in %d seconds, before this one pops!",
		"won": "Magic! Come back for a harder one.", "lost": "Popped! Come back and try again.",
		"done": "The fountains are jealous."},
	"fortune": {"idle": "I see a dare in your future.", "dare": "%d tricks in %d seconds. The cards say so!",
		"won": "Foreseen! Come back for a harder one.", "lost": "Not in the cards! Come back and try again.",
		"done": "Your future is very bright, dog."},
	"guide": {"idle": "This way, everyone! You too. A dare?", "dare": "%d tricks in %d seconds, then the basilica!",
		"won": "Five stars! Come back for a harder one.", "lost": "Lost the group! Come back and try again.",
		"done": "Best stop on the tour."},
	"skateboarder": {"idle": "Sup, dog? Want a dare?", "dare": "%d tricks in %d seconds! Land them clean!",
		"won": "Clean! Come back for a harder one!", "lost": "Slam! Come back and try again.",
		"done": "You run this plaza."},
	"potter": {"idle": "Careful, wet clay. Want a dare?", "dare": "%d tricks in %d seconds, while the wheel spins!",
		"won": "Fired up! Come back for a harder one.", "lost": "Cracked! Come back and try again.",
		"done": "I'll make you a bowl."},
	"juggler": {"idle": "Catch! No? A dare, then.", "dare": "%d tricks in %d seconds! Don't drop any!",
		"won": "Not one dropped! Come back for a harder one.", "lost": "Dropped it! Come back and try again.",
		"done": "Join the circus, dog."},
	"devil": {"idle": "Dare to play with fire, pup?", "dare": "%d tricks in %d seconds, before my sparks run out!",
		"won": "Devilish! Come back for a harder one!", "lost": "Fizzled out! Come back and try again.",
		"done": "You're a little devil."},
	"pilot": {"idle": "Boarding soon. Want a dare?", "dare": "%d tricks in %d seconds, before takeoff!",
		"won": "Smooth landing! Come back for a harder one.", "lost": "Grounded! Come back and try again.",
		"done": "Cleared for takeoff, captain."},
	"monk": {"idle": "Peace, dog. A dare, perhaps?", "dare": "%d tricks in %d seconds. I'll pray for you.",
		"won": "A miracle! Come back for a harder one.", "lost": "Patience, my child. Come back and try again.",
		"done": "Bless you, dog."},
	"instructor": {"idle": "Hey, pup! Fancy a lesson? A dare, then.", "dare": "%d tricks in %d seconds! Knees bent!",
		"won": "Gold medal! Come back for a harder one.", "lost": "Wipeout! Come back and try again.",
		"done": "You've graduated, dog."},
	"rider": {"idle": "My order's late anyway. Want a dare?", "dare": "%d tricks in %d seconds, before the next order!",
		"won": "Delivered! Come back for a harder one.", "lost": "Wrong address! Come back and try again.",
		"done": "Five stars, dog."},
	"cook": {"idle": "Kitchen's hot. Want a dare?", "dare": "%d tricks in %d seconds, before the croquetas burn!",
		"won": "Chef's kiss! Come back for a harder one.", "lost": "Overcooked! Come back and try again.",
		"done": "Anything on the menu, dog. On me."},
	"sketcher": {"idle": "The light's just right on the domes. Want a dare?", "dare": "%d tricks in %d seconds, before the dusk light goes!",
		"won": "Lovely color! Come back for a harder one.", "lost": "Washed out! Come back and try again.",
		"done": "You're going straight into my sketchbook."},
	"kitesurfer": {"idle": "Wind's up! Want a dare?", "dare": "%d tricks in %d seconds, before I launch my kite!",
		"won": "Full send! Come back for a harder one!", "lost": "Lulls happen! Come back and try again.",
		"done": "You've got better wind sense than me."},
	"gladiator": {"idle": "Ave, dog! Fancy a dare before the show?", "dare": "%d tricks in %d seconds, while I hold the line!",
		"won": "Victoire! Come back for a harder one.", "lost": "Not this bout! Come back and try again.",
		"done": "The crowd would love you."},
	"snorkeler": {"idle": "Too choppy to swim. Want a dare?",
		"dare": "%d tricks in %d seconds, before the next big gust!",
		"won": "Sharp as a sea urchin! Want an even harder one?",
		"lost": "Swept right off the rock! Catch your breath and try again.",
		"done": "First cove's calmer anyway. Enjoy the shingle!"},
	"haggler": {"idle": "Forty for the crate? Fine, thirty. Want a dare while I think?",
		"dare": "%d tricks in %d seconds and I'll throw in a button!",
		"won": "Sold! You're sharper than these lamps. Come back for a harder one.",
		"lost": "No deal. Come back and try again.",
		"done": "Take the button. I've got more crates to sort."},
	"farmer": {"idle": "Fog's thick, cheese is fresh. Want a dare?",
		"dare": "%d tricks in %d seconds, before the fog lifts!",
		"won": "Good dog! Come back for a harder one.",
		"lost": "Lost in the mist? Come back and try again.",
		"done": "Take a wheel. You've earned it."},
	"balloon": {"idle": "Balloons for sale! Fancy a dare while they tug?",
		"dare": "%d tricks in %d seconds, before these balloons float off!",
		"won": "Up you go! Come back for a harder one!",
		"lost": "Popped! Come back and try again.",
		"done": "You've got more lift than my whole bunch."},
	"florist": {"idle": "Fresh rain, fresh blooms! Want a dare?",
		"dare": "%d tricks in %d seconds, before these petals soak!",
		"won": "In full bloom! Come back for a harder one.",
		"lost": "Wilted! Come back and try again.",
		"done": "Take a flower for your collar, dog."},
	"horchatero": {"idle": "Chilled horchata! Fancy a quick dare?",
		"dare": "%d tricks in %d seconds, before the ice melts!",
		"won": "Smooth as horchata! Come back for a harder one.",
		"lost": "Sloshed! Come back and try again.",
		"done": "Have a sweet farton for the road, pup."},
	"muralist": {"idle": "Fresh brick wall here. Want a dare?",
		"dare": "%d tricks in %d seconds, before this coat dries!",
		"won": "Clean lines! Ready for a harder one?",
		"lost": "Drip mark! Shake it off and try again.",
		"done": "You made the wall look good, pup."},
	"caroler": {"idle": "Tió's warming up! Care for a dare?",
		"dare": "%d tricks in %d seconds, before the carol ends!",
		"won": "Pure holiday cheer! Come back for a harder one.",
		"lost": "Dropped the tune! Come back and try again.",
		"done": "May the Tió drop you extra torró, dog."},
	"barber": {"idle": "Clean trim or a brisk street dare?",
		"dare": "%d tricks in %d seconds, quick as a clipper!",
		"won": "Sharp cut! Come back for a harder one.",
		"lost": "Slightly uneven! Come back and try again.",
		"done": "Finest coat on the avenue, pup."},
}

# who they are, for the result card
const NAMES := {"kid": "the kid", "monkey": "the monkey", "statue": "the statue", "fisher": "the fisherman",
	"builder": "the builder", "skater": "the skater", "busker": "the busker", "avia": "the àvia",
	"runner": "the runner", "painter": "the painter", "fan": "the fan", "commuter": "the commuter",
	"breaker": "the breakdancer", "kite": "the kite flyer", "umbrella": "the umbrella seller", "baker": "the baker",
	"picker": "the mushroom picker", "castanyera": "the chestnut seller", "scrapper": "the scrap dealer",
	"nightowl": "the night owl", "flamenco": "the flamenco dancer", "catlady": "the cat owner",
	"balloons": "the balloon seller", "hiker": "the hiker", "gardener": "the gardener", "surfer": "the surfer",
	"ranger": "the ranger", "drummer": "the drummer", "photographer": "the photographer",
	"chess": "the chess player", "drone": "the drone pilot", "bubbles": "the bubble maker",
	"fortune": "the fortune teller", "guide": "the tour guide", "skateboarder": "the skateboarder",
	"potter": "the potter", "juggler": "the juggler", "devil": "the devil", "pilot": "the pilot",
	"monk": "the monk", "rider": "the delivery rider", "cook": "the cook", "kitesurfer": "the kitesurfer",
	"instructor": "the ski instructor", "sketcher": "the watercolor painter", "snorkeler": "the snorkeler",
	"haggler": "the flea-market haggler", "gladiator": "the gladiator", "farmer": "the farmer", "balloon": "the balloon seller", "florist": "the florist",
	"horchatero": "the horchatero", "muralist": "the muralist", "caroler": "the caroler", "barber": "the barber"}

var main: Node2D
var my_dog: Node2D
var who := "kid"
var fired := false
var result := ""  # "", "win", "lose": how the last dare went
var rung := 0     # the dare on offer next: an index into LADDER
var seed_o := 0.0
# the time since the last dare ended, and whether she has left since it did
var since_end := 0.0
var left_since := false
var _said := ""
# whether the dare on offer is one she lost before (kept if the offer lapses)
var _was_again := false
# whether this giver's drawing moves (see _physics_process)
var _moves := false


func setup(m: Node2D, mine: Node2D, giver := "kid") -> void:
	add_to_group("challengers")
	main = m
	my_dog = mine
	who = giver if LINES.has(giver) else "kid"
	# everybody moves (the bronze monkey is the walk's own drawing)
	_moves = who != "monkey"
	# derived from position, never the global RNG - spawning this must not
	# desync the deterministic autowalk traversal
	seed_o = fmod(absf(position.x) * 0.017, TAU)
	# the trick spots near her, marked while this giver's dare is up
	var marks := Node2D.new()
	marks.set_script(DareMarks)
	add_child(marks)
	marks.setup(m)
	var size: Vector2 = FOOTPRINT[who]
	if size == Vector2.ZERO:
		return
	var centre := -_facing() * (10.0 if who == "kid" else 4.0)
	var body := StaticBody2D.new()
	body.position = centre
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	var ground := Rect2(global_position + centre - size * 0.5, size)
	main.add_rope_rect(ground)
	# riders and walkers plan their line round whoever is standing here
	main.bypasser_blockers.append({"id": "prop_giver", "rect": ground})


# Who gives the dare on this walk.
static func giver_for(lvl: String) -> String:
	return String(WHO.get(lvl, "kid"))


# The music cue for a giver's dare: every giver has a tune of their own
# (audio/music.gd DARES).
static func tune_of(giver: String) -> String:
	return "dare_" + giver


func tune() -> String:
	return tune_of(who)


# How close she has to come before they notice her. The monkey sits up on
# the pier's steps, off the promenade, so he calls to her from further off.
func notice_r() -> float:
	return 330.0 if who == "monkey" else NOTICE_R


func _physics_process(delta: float) -> void:
	if main.frozen:
		return
	# the bubble says what the dare is doing, so redraw when that changes
	var said := _line()
	if said != _said:
		_said = said
		Redraw.later(self)
	# a giver whose act moves (the breakdancer's routine, the juggler's clubs,
	# the devil's sparks) redraws while she is near enough to see it; the
	# rest hold their pose between lines
	if _moves and my_dog.global_position.distance_squared_to(global_position) < 640000.0:
		Redraw.later(self)
	# only offer while walking out - not mid off-leash romp or the way home
	if main.phase != "out":
		return
	# the First Walk's kid waits for the dare lesson
	# and a new player's first walks have none
	if not main.dares_open():
		return
	var d: float = my_dog.global_position.distance_to(global_position)
	# walked off without barking: the offer lapses, and is made again when
	# she comes back (never for the bot, which takes it by itself)
	var ch: Node = main.challenge
	if main.challenge_giver == self and String(ch.phase) == "offer" and bool(ch.waiting) and d > NEAR_R \
			and not bool(main.auto_walk):
		ch.lapse()
		result = "lapsed"
		since_end = 0.0
		left_since = true
		Redraw.later(self)
		return
	if not fired:
		# (not over the groomer's card: they would have used up their first)
		if d < notice_r() and not main.challenge.showing():
			_offer(false)
			fired = main.challenge.showing()
		return
	if not can_go_again():
		return
	since_end += delta
	if d > notice_r():
		left_since = true
	# back here, or still close by after a moment: the next dare
	if (left_since and d < notice_r()) or (since_end >= RETRY_WAIT and d < NEAR_R):
		_offer(true)


func _offer(follow_up: bool) -> void:
	var again := result == "lose" or (result == "lapsed" and _was_again)
	var dare: Array = ladder()[rung]
	main.start_challenge(self, int(dare[0]), float(dare[1]), follow_up, again)
	# main has the last word (a boss fight on): refused, it is still to come
	if not main.challenge.showing():
		return
	_was_again = again
	result = ""
	queue_redraw()


# Another dare is on offer once the last one is over: never once the ladder
# is climbed, and never for the autowalk bot.
func can_go_again() -> bool:
	return result != "" and has_another_go() and not main.challenge.showing()


# The dares on offer: the First Walk's are easier (systems/tutorial.gd).
func ladder() -> Array:
	return TutorialSteps.YARD_LADDER if main != null and bool(main.tutorial_mode) else LADDER


func has_another_go() -> bool:
	return rung < ladder().size() and main != null and not bool(main.auto_walk)


# Which dare is on offer, counting from 1, and how many there are.
func dare_number() -> int:
	return mini(rung, ladder().size() - 1) + 1


func dare_count() -> int:
	return ladder().size()


func display_name() -> String:
	return I18n.of_english(String(NAMES[who]))


func resolve(win: bool) -> void:
	result = "win" if win else "lose"
	if win:
		rung += 1
	since_end = 0.0
	left_since = false
	queue_redraw()


func _facing() -> Vector2:
	# they are at the side of the path watching it, so they face the middle
	# of the corridor rather than always east
	if main == null:
		return Vector2.RIGHT
	return Vector2.RIGHT if position.x < main.walk_cx else Vector2.LEFT


func _draw() -> void:
	if who == "monkey":
		return  # the statue is the walk's own drawing (systems/passeig.gd)
	var b := ShapeBatch.new(self)
	b.lod = true
	Cast.draw(b, self, who, _facing(), AnimClock.msec() / 1000.0, seed_o)
	b.flush()


# What they are saying, for the world's speech layer (world/pops_layer.gd),
# which draws it over everything in the world: the tail points at their head.
func speech() -> Dictionary:
	if main == null or main.pops == null:
		return {}
	# a boss fight or a chase home on: no dare on offer, so no patter about one
	if main.has_method("under_pressure") and main.under_pressure() and main.challenge_giver != self:
		return {}
	if not _may_talk():
		return {}
	var head :=Vector2(0.0, -28.0) if who == "monkey" else _facing() * 26.0 + Vector2(0.0, -22.0)
	return {"tip": main.pops.to_local(to_global(head)), "text": _line(), "split": I18n.of_english(TAKE),
		"paper": SpeechBubble.PAPER_WIN if result == "win" else SpeechBubble.PAPER}


# "Want a dare?" is a promise: they say it only where barking can take one. Not
# before dares are open to a new player, nor off the leash or on the way home,
# when none is offered. A dare under way, and the last word of a giver with
# nothing left, are said anywhere.
func _may_talk() -> bool:
	if main.challenge_giver == self and main.challenge.showing():
		return true
	if result != "" and result != "lapsed" and not has_another_go():
		return true
	return main.phase == "out" and main.dares_open()


# Their opening line, unless it speaks of a sky or an hour it is not: nobody
# calls it golden hour in a storm.
func _idle(said: Dictionary) -> String:
	var dry := Game.weather == "clear" or Game.weather == "wind"
	var low_sun := Game.hour == "dawn" or Game.hour == "dusk"
	var fits := true
	match who:
		"surfer":
			if Game.wind_amount() >= 0.5:
				return "Waves too big today. Want a dare?"
		"photographer": fits = Game.weather == "clear" and low_sun and Game.fog_amount() < 0.5
		"sketcher": fits = dry and Game.hour != "night" and Game.fog_amount() < 0.5
		"baker": fits = Game.hour == "dawn" or Game.hour == "day"
		"nightowl": fits = Game.hour == "dawn" or Game.hour == "night"
		"umbrella": fits = Game.weather == "rain" or Game.weather == "snow"
		"florist": fits = Game.weather == "rain"
		"farmer": fits = Game.fog_amount() >= 0.3
		"snorkeler", "kitesurfer": fits = Game.wind_amount() >= 0.3
	return String(said["idle"]) if fits else "Hey, dog! Want a dare?"


# What they are saying, as people talk: the dare spelled out while it is on
# offer (and that a bark takes it), a count while it runs, how it went and
# what comes next.
func _line() -> String:
	var said: Dictionary = LINES[who]
	var ch: Node = main.challenge if main != null else null
	var mine: bool = ch != null and main.challenge_giver == self
	if mine and String(ch.phase) == "offer":
		# the card carries the terms and the key; the bubble only taunts
		# (second grand review, finding 5)
		return I18n.of_english(_idle(said)) if bool(ch.waiting) else I18n.of_english(GET_READY)
	if mine and String(ch.phase) == "live":
		var left := int(ch.target) - int(ch.count)
		return I18n.of_english(COUNT) % left if left > 1 else I18n.of_english(LAST)
	if result == "win":
		return I18n.of_english(String(said["won" if has_another_go() else "done"]))
	if result == "lose":
		return I18n.of_english(String(said["lost"]))
	return I18n.of_english(_idle(said))
