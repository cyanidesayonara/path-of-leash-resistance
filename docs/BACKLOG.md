# Backlog

The one list of what is next, in order. It replaces handover files: an agent
reads this first, works the top item it can, and updates this file in the
same pull request that finishes or finds work. Design pillars live in
`PROJECT.md`, release history in `docs/ROADMAP.md` and `CHANGELOG.md`, the
board (https://github.com/users/cyanidesayonara/projects/4) tracks what
awaits acceptance.

Each item says what done looks like. "Checks" are machine checks that must
pass; "Feel" is what Santtu plays to accept it.

Last updated 2026-12-31.

## Now: the look, to the next level (while CrazyGames reviews)

Santtu, 2026-12-20: while the CrazyGames review waits (their holiday pause
runs 21 Dec to 10 Jan; games already in review keep being processed), work
on how the game looks rather than more bug hunting: walks, characters,
passers-by, chasers, bosses, the films and the animation, polished as far as
they go, and new films where the game cuts without one. One change per pull
request, each with renders or a strip as its before and after, under the WIP
limit like every player-facing change.

0. **Glitches found without playtesting:** Done (22 December 2026): the bot
   plays all 55 walks with a watcher (`tools/walk_bot.gd --clip`) and nobody
   is left inside anything solid; the leash's and the walkers' obstacles come
   from the solid bodies (`systems/solids.gd`). Run it again after any change
   to a walk's solids. The leash catches only on what is drawn, too
   (`tests/test_reach.gd` `_posts`, 24 December). The off-leash spaces were
   photographed whole on all 55 walks with their solids outlined and put right
   (`tests/test_yard_fence.gd`, 24 December). Every walk was
   then photographed on a clear night and in snow, and the lights with nothing
   to hang on, the bare roofs and the ragged edges put right
   (`tests/test_edge_lamps.gd`, 24 December). Then in a storm at
   dusk and in fog at dawn: bare ground behind the houses filled, sliced trees
   made whole, and people who speak of a sky that is not there given another
   line (`tests/test_outdoors.gd`, 24 December). Then every walk was played
   with real input and photographed nine times over its first stretch, and
   walkers, letters and marks kept off one another
   (`tests/test_walkers_make_room.gd`, 24 December). Then the same
   over each walk's second half and home leg, and a replay of every place she
   was held for seconds (24 December): riders steer round
   (`tests/test_riders_get_through.gd`), finds lie in the open
   (`tests/test_finds_show.gd`), and what a walk lays over the way fades over
   the pair (its `covers` hook; `tools/cover_audit.gd` measures every walk).
   What still holds her is boss fights and the flat ends of stall blocks. The
   same with real input in all 55 off-leash yards (24 December): tourists
   turn back at the gate, and what lies past each far fence is a place. The
   four galleries and every way home under a sky not its own (25 December): a
   pot out of El Somni's door, signs that fit, the weather kept out of roofed
   walks (`systems/roofs.gd`), speech clear of the cards. The
   menus and the walk's cards at a phone's size, normal and large text, in
   Catalan and Spanish (`tests/test_phone_layout.gd`). The First Walk and
   the first three walks on a touch screen's own stick and buttons, and every
   menu by finger (`tools/walk_bot.gd --touch`, `tests/test_touch_screens.gd`,
   25 December). Then Vic, the ten chases and the five bosses, grabbing
   whatever was there to grab (`--touch --route=grab --beat-boss`, 25
   December). Then the dares and the four galleries at a phone's
   size (25 December). Then the off-leash games by
   touch (`tests/test_freedom_by_touch.gd`, 25 December). Then the
   results and the lost-walk cards (`tests/test_end_cards.gd`, 25
   December). Then a new player's first minute on a phone in the portal
   build (`tests/test_first_minute.gd`, `tests/test_boot_load.gd`, 25
   December): from the end of the download to the first lesson took 22 s
   in a browser slowed to a phone's speed, now 15. What is left of the wait
   is the engine itself: 10 of the 19 MB a new player downloads, and three
   of the 15 s. An export template built without what the game never uses
   (3D, physics 3D, navigation) would cut it, but means building Godot in
   CI: Santtu's to decide. Next: the same first minute on real phones.
   From Santtu's play on 30 December: **pairs that stop or vanish** once she is
   past them. Done (31 December 2026): two pairs meeting head-on in one lane
   stood there for good, a dog called back could fail to return, and a walker
   could stay in a dead end (`tests/test_pair_jams.gd`,
   `tools/pair_audit.gd --meet` and `--park`). None was seen to vanish on
   screen; pairs are freed 1200 px from the camera, so one she walks back to
   can be gone.
1. **A film when a walk is lost:** Done (PR for 2026-12-20,
   `intro/film_loss.gd`, `test_loss_film.gd`). Every loss cause plays a
   3.9 s side-on sting telling its card's joke before the card, an iris
   closing on her. Feel: lose a walk each way (`--films` forces films in an
   editor run): the phone, a manhole (`--level=street`), a cellar, her hole,
   the sea wall, a chase; any key skips; a chase continue still works.
2. **Films to the standard of the chase films:** the intro, the hallway and
   the boss films rendered side by side (`tools/intro_render.gd`) and judged
   against one checklist: every beat readable at a glance, no pose held
   stiff, the leash always honest, backdrops with depth (a far plane, a near
   plane, light from one side). Done for the backdrops (December 2026): one
   shared street front (`intro/film_street.gd`, day, dawn and night) under
   the loss, sweeper, El Gat and La Reina films, the flood riverside, El
   Mamut's Ciutadella, the intro's dawn façade and the title gag's mosaic
   floor; every film checked with all seven dogs. The boss films' poses judged
   beat by beat (December 2026): every film squares her up to the statue
   before the spring, and drac, lleons and lleona read at every beat. Item 2
   done.
3. **Ground that is more than one colour:** on the sweep, a third of the walks
   open on a wide corridor of plain sand, gravel or paving (Les Aigües, El
   Mosaic, Llevant, El Parc, El Port, La Ferralla, Les Obres, Montjuïc).
   Wear, stains, cracks, leaves and tracks along the line people walk, from
   the walk's own cached batch so no draw call is added. Done for those
   seven walks (December 2026, `world/ground_wear.gd`); El Port's boards
   already had their grain. A walk added to `GroundWear.STYLE` gets it too.
4. **The pair from above, up close:** your human's and every dog's walk
   cycle, tug, plant, whirl and fall judged in sequence captures
   (`tools/whirl_capture.gd`, playtest shots); secondary motion where
   it is missing (ears, tail, the leash hand, the phone's glow).
   30 December 2026, a pass over everybody and everything on the model sheets:
   one walk cycle for all on two legs (`entities/gait.gd`), the leash drawn
   without its folds and held on the dog's side (`strap_path`,
   `entities/leash_hand.gd`), legs under the chasers, round tails. The riders,
   dare-givers, bosses, parked vehicles, trees and litter were looked over and
   left as they were, but for shadows with corners. Measured over eight walks
   with `tools/leash_watch.gd`: 0.2 s of folded strap, nothing else. Feel: the
   leash slack beside your human, a tight whirl, a tourist walking past.
   Started December 2026 (`tools/pair_capture.gd`): your human's stride,
   shoulder roll and head sway. The dogs' trot, ears, tail, brace and dash
   already read. The start-of-walk and re-clip zigzag is fixed (the rope
   is laid as an arc of its own length, `Leash._lay`), and slack she
   doubles back over lies in round loops, not square kinks (`BEND_MIN`
   1.9, kept off every point near a pole). The whirl judged with Millie
   and Tito (reads: the wind, "Wheee!", the fling). The fall drawn as a
   sprawl (legs out, arms wide, the phone skidded off, dust) where it was
   the standing pose on its side, ending in a get-up (legs drawn in, the
   phone grabbed); a stumble flails (arms wheeling, the phone juggled, a
   lurch the way they were thrown). Item 4 done.
5. **Passers-by, chasers and bosses:** each kind's look and animation at
   play scale, the chase threats in their films and on their walks side by
   side, so the two read as the same thing. Chases done (December 2026):
   all ten set side by side with their films; the sweeper, flood, boars,
   correfoc, Dimoni, security, snowcat, mascots and goats already match in
   colour, shape and size; the vets wore white coats on the walk and teal
   scrubs in the film, now scrubs on both. Bosses checked the same way
   (`tools/boss_shots*.gd` beside their films): El Mamut, El Drac, Els
   Lleons, La Lleona and El Gat match (El Gat's pale enrage shot is the
   capture's hit flash, gone in 0.2 s in play). Passers-by judged in
   `tools/entity_lineup.gd`: everyone reads, and the size steps are on
   purpose (crowds like the tourists and market browsers smallest, the
   people who deal with her larger, your human largest). Item 5 done.
6. **New films, if play asks:** a chapter's opening (the city map turning
   to the next district), a new dog's arrival, a first perfect walk.

7. **What players said of the live build:** Santtu, 2026-12-22, after playing
   it on CrazyGames. Done in 1.87: solids and the van, the stutter at the
   start, every sound effect (`audio/foley.gd`), the dogs, Tofu and people
   redrawn, mood signs (`systems/ground_signs.gd`), the first walks one thing
   at a time (`Game.OPENS_AFTER`), and every dare-giver, small animal, piece
   of litter, tree and lamp redrawn and stood where it belongs, the eight
   chasers, the parked vehicles, the match crowd and its police horses, and
   everybody in a walk's events, crowds and boss arenas
   (`NpcFigure.person`, `NpcFigure.extra`), and the five statue bosses
   (`tools/boss_sheet.gd`). Next, in this order:
   - **Measure on real devices:** frame times of the web build on a mid-range
     phone and a cheap laptop. Everything so far is measured without a GPU.
   - **Where players stop:** the game does not count which walk they lose or
     leave on. Decide what may be counted and how it is told to the player,
     then count it.
   - **Drawing still heavy on the CPU:** done (25 December): the crowd on La
     Rambla, the dog's torso, tail and ears, the hill at Montjuïc, El Parc's
     lake, Les Atraccions' tracks, everybody's arms, the names on the ground,
     the first passer-by's hitch and the leash among posts (Vic, Tarragona
     and Camí de Ronda). The mascots (`mascot_threat.gd`, already rigid-cached)
     and El Gat's scenery (`systems/boss_gat.gd`, under 1 ms) were measured and
     needed no change.
   - **Bug hunting by bot:** done on 25 December: random buttons through the
     menus and the walks, saves cut short halfway and memory from walk to
     walk. Not tried: the same on a real phone.
   - **Single long frames:** done on 25 December: the start of a chase, the
     bosses' films, the results, the opening film's first frame and its cut
     to the title, the Ronda's pines and El Encants' canopy. Left, all under
     50 ms natively: the first frame of the way home and of the results.
   - **The new covers up on CrazyGames, itch and the Store:** the icon is
     the simple Millie (Santtu's choice, 2026-12-22: no tufts, no grey head); `tools/make_crazygames_covers.gd` and
     `make_store_art.gd` write the art, and a person has to upload it.

## Now: the core mechanics to the standard of the rest (1.83, 1.84)

Santtu, 2026-12-08: the game is finished enough to release as a full game;
bring the older core mechanics up to the same standard first, then the
CrazyGames portal build.

1. **Leash and saves:** the dug-in snap and saves read against the rider's
   line (PR for 2026-12-08, `test_saves.gd`). Done is a save you can make on
   purpose: "Ooh!", dig in, "Whoa there!", nice save, the bike past. Next in
   this vein, if play asks for it: whether a wound pole should snap him back
   too (today only her dig-in does, and the hard cap as before).
2. **Your human's annoyance, telegraphed:** Done (PR for 2026-12-08,
   `test_annoyance_tint.gd`). A ring round their feet fills as patience
   runs down, saffron turning red, and through the 0.8 s "Hey!" a red ring
   closes in on them, the yank landing as it closes, so it can be seen coming
   and planted against. The drain was retuned the same day so red comes
   in play: it counts from 760 tension (leading is full at 520), a haul back
   brings the "Hey!" in about three seconds, and patience only builds back
   after 1.2 s of easy leash, so tugging on and off adds up.
3. **Dog moods:** Done (PR for 2026-12-08, `test_ground_signs.gd`). Each
   mood shows on the ground what answers or feeds it and gives the player
   something to do about it: barky rings every critter in reach and a chase
   scores double; scared rings your human's feet, and hiding there calms her;
   tired outlines the nearest shade (every tree on a walk throws it now, not
   only the freedom area's) with chevrons pointing there. Zoomies keeps its
   speed and wobble. Next, if play asks: moods are rare outside chases
   (barky needs a critter, and critters are few on most walks).
4. **The tutorial, to the standard of the walks:** Done (PR for
   2026-12-09, `tools/tutorial_play.gd`, `test_tutorial_flow.gd`). Played
   through by a beginner bot with real input, every lesson landing: a new
   "Hold them back" lesson (dig in against a staged "Ooh!"), tricks asked
   for twice and counted on the card, each lesson counting only what is done
   under its card, and the poop lesson made doable at its station. Next, if
   play asks: the swing asks only once, because a second swing first needs
   the leash unwound from the post (the yard and "Chain them" practice it
   again); the path itself is still plain sand between flowerbeds.
5. **A hop:** Santtu, 2026-12-09: a hop button. She hops up onto a ledge
   rather than mounting it by running along it with the zoomies (the least
   discoverable move in the First Walk), and hops a short distance over low
   things: a kerb, a puddle, a bench's end, a bollard. Your human still goes
   round or barrels through, so the rope catches on what she cleared, which
   is the leash game working for it. How far and how high comes from each
   dog (her agility stat and her size: a podenco clears a bench, a
   chihuahua a kerb). First a short design note in `docs/` (which things
   are hoppable and how a walk says so, the rope while she is in the air,
   how a hop meets dig in and the zoomies, the key, pad and touch button),
   then a prototype on one walk with a ledge and low furniture, played with
   real input before it spreads. Done is the note agreed, and the prototype walk
   played and accepted; every other walk's hoppables are their own items.
   Note agreed (`docs/hop.md`, modest: knee high at most). Prototype in a PR
   for 2026-12-09 (`systems/hop.gd`, `test_hop.gd`): V, X on a pad (pee to Y,
   poop to RB), HOP on touch; bollards hoppable on every walk by the medium
   and large dogs; the hop is the only way onto a ledge. Awaiting Santtu's
   play on El Parc. Next, if play asks: kerbs, planter rims and low walls
   marked per walk; the agility course's jumps made the player's own hop.
   Duna's bench leap stays: it is her skill, the one exception to "no dog
   hops a bench" (Santtu, 2026-12-09).
6. **The tricks, reviewed:** Santtu, 2026-12-09: the brink, the grind and
   the other tricks fun and a little challenging but doable, and any we no
   longer need cut. Claude's critique to start from, settled by play:
   - The brink (`systems/teeter.gd`) began as a fair warning before falling
     into a hole; as a trick it is one press away from the water and mostly
     happens by accident. Proposed: keep the save as hazard feedback, take
     it out of the combo list and the First Walk's lessons.
   - The ledge run (`systems/grind.gd`) keeps its balance, which is real
     skill (a fixed wobble you learn), and gets the hop as its way on.
   - The swing and tetherball are the rope's own tricks and the best of
     them; their snag is the wrap a swing leaves on the post, which leaves
     her a short rope until she backs round it. Make that quicker or
     clearer, never fake the rope.
   - Combos reward chains, but most walks have one or two trick spots, so a
     combo rarely matters outside a dare: either more spots on the walks
     that suit them or less weight on the combo.
   - Beyond tricks, the same look at moods (rare outside chases, item 3),
     leading your human (works, but few walks ask for it) and the reel's
     "Click!" (random, and nothing to do about it).
   Done is a playtest note per mechanic (kept, changed or cut, and why),
   the changes landed one per PR, and the First Walk's lessons updated to
   match.
   Review written (`docs/trick-review.md`, `tools/trick_inventory.gd`):
   posts on all 55 walks, ledges on 12, water on 25, holes on 3. Changes in
   PRs for 2026-12-09, awaiting Santtu's play: the brink cut at water (kept
   at holes, out of the tricks, its First Walk lesson gone), every dodge a
   combo trick, and "LEASH CAUGHT! GO BACK AROUND IT" on every walk.
7. **The grand review:** Santtu, 2026-12-09: the game looks really nice,
   but playing it can feel like a chaotic mess, sometimes fun, sometimes
   frustrating. Anything that does not work, or has been a problem through
   development, can still change or go. A deep, critical review of every
   aspect of the game, after items 5 and 6:
   - every mechanic and system: the leash and tug, your human's events and
     temper, saves, the tricks (as item 6 left them), moods, goals, dares,
     chases, bosses, the freedom areas and their games, the wardrobe, stats
     and skills, the campaign's progression and its 51 walks;
   - readability: how much is on screen at once, what competes for the eye,
     which signals say the same thing two ways or contradict, the HUD,
     shouts, pops and banners;
   - difficulty and pacing across the campaign, and what happens to a new
     player in the first five minutes after the First Walk;
   - controls on keyboard, pad and touch, small screens, the browser's
     frame rate, audio, the text and its voice;
   - fit for release on CrazyGames, Steam, itch and the Microsoft Store:
     what each asks for (session length, the first thirty seconds, mobile,
     store pages, length and price against expectations, Steam Deck) and
     what is missing;
   - comparison with games that could be called similar (mischief and
     physics comedy such as Untitled Goose Game, Goat Simulator, Human: Fall
     Flat and Little Kitty Big City, the Tony Hawk trick-and-combo model the
     tricks borrow, and what does well in the same niche on CrazyGames):
     what they do that this does not, and what this does that they do not.
   Found on the way, for this review: on El Barri a zoomies swing past the
   benches jammed the rope on a bench with your human wound on the same
   bench, both held still for seconds (the leash-caught shout now names it;
   whether furniture should hold that hard is this review's question).
   Played, not read: every walk with real input (the bots for coverage,
   long sessions by hand for feel), strips and recordings as evidence.
   Done is a written report in `docs/`, also published as a page for
   Santtu, every finding ranked by how much it hurts play and given a
   recommendation (keep, fix or cut), agreed with Santtu and turned into
   item 8's list.
   Report written (`docs/grand-review.md`, published as a page for
   Santtu; numbers from `tools/walk_bot.gd`, which plays every walk with
   real input as a beginner would). Its first finding, your human stuck
   fetching an unreachable poop (8 of 50 walks never finished), is fixed in
   PR 819. Agreed with Santtu 2026-12-09: the 15 goals a walk stay (half to
   three quarters in about three runs is enough to move on, the rest is
   for completionists), pee and poop stay two buttons and a dare stays on a
   bark; the rest as proposed.
8. **The final round:** item 7's list, worked through in its order, one
   change per pull request, each played with real input before and after,
   the walk bot's numbers the before and after where they measure it.
   Cutting is as welcome as fixing. The order (`docs/grand-review.md`,
   "Item 8, agreed"): the text budget (one shout at a time, ambient
   passer-by lines halved, small scores on one chip, a cap on pops); tangles
   and bumps pay only when she caused them; early losses (the first manhole
   a stumble, gusts spaced, no single-event loss in the first ten walks);
   the combo started by business; the portal's first launch and a shorter
   First Walk; size, Escape, key labels and the dare card; the small
   mechanics (no urge in a walk's first 15 seconds among them) and the
   single walks; pick up and turbo only if play asks.
   Single walks so far: L'Estació, Tarragona and Horta (#836-#839), El
   Mercat's stall-block columns flush with the blocks (a dog held straight
   in no longer stalls; `tools/mercat_probe.gd` times it).
9. **A second grand review:** Santtu, 2026-12-09: once item 8 is in, the
   same review again (the walk bot over every walk, the shots, the page),
   for issues still hidden and bugs the fixes brought. Its findings are
   worked through the same way; then Santtu calls the game ready, the
   release notes are written, and a tag (only when he says).
   Report written 2026-12-10 (`docs/grand-review-2.md`, published as a
   page for Santtu): 40 of 50 walks finish for a beginner (35 before),
   shouts down a third, tangles 183 to 13, the combo past x1 on 42 walks.
   Ten findings; the fixes, once agreed: La Rambla and early holes, furniture
   that lets your human go, the stalls left, then five small fixes.
   Fixed 2026-12-12 (agreed by Santtu): PRs 844 (holes on walks 1-12 only
   trip your human; La Rambla down to three), 845 (furniture lets a held
   human go after 3 s; it also cured the Encants, Gòtic and Atraccions
   stalls: 3/3, 3/3 and 14/15 runs clean), 846 (WILD mood, no shout over the
   end card, the dare said once, OFF LEASH clear of the square's name, fewer
   CRUNCH and WOOF! pops, and La Rambla's gallery moved onto the promenade),
   and the PR that brought this note (El Carmel's cannons, and early holes
   spare the phone). The confirming bot pass over all 55 walks: 43 finished
   (40 before); the rest are the five boss walks the bot cannot fight, four
   chase losses (keep, finding 10), El Diluvi lost to falls and to the dog's
   brink at a manhole, Diagonal once to falls, and El Carmel's summit stall,
   now fixed. Next: Santtu calls the game ready, then the release notes,
   then a tag only when he says.
   v1.83 was tagged on 2026-12-12 but its full CI failed (a test, fixed in
   PRs 849 and 851) and nothing was published. Then Santtu, 2026-12-12:
   "get the leash fully functional for this release; hold off on tagging and
   submitting before it's in good shape". Since: PR 852 (the whirl goes the
   way the leash runs round the post, arms on her own pull, and releases
   before the leash winds back on) and the PR that brought this note (a
   flung human flies free of the leash for 0.4 s, and a post can be whirled
   from 120 px when the leash runs straight to it). `tools/leash_audit.gd`
   over all 55 walks: 142 whirls, all the right way and flung, 141 clear of
   the post half a second later, none left pinned (29 of 150 were clear
   before). Left on the leash, if play asks: POLR 2's hand that follows the
   leash round the body, and a quicker heave over furniture. When Santtu
   accepted the leash on 2026-12-13, a third review pass landed PR 854 (Vic's
   two snag pockets widened, 46 of 50 non-boss walks now finish with 0 stalls;
   singular `BUSY DOG! 1 THING`; 1.83 whirl notes) and PR 855 (CrazyGames
   cloud-save timing and game-over `gameplay_stop`). Full CI on `0819b2f1`
   passed across all three shards; `v1.83` was moved to `0819b2f1` on
   2026-12-13, published to itch (`html5` + `windows`) and GitHub Releases
   (with `leash-resistance-crazygames.zip` and `1.83.0.0` MSIX), deployed to
   the website (PRs 857 and 858: feature/news cards and re-filmed whirl clip),
   and submitted to the Microsoft Store (`store-submit.yml` `update_draft` +
   `submit`).
   v1.84 (2026-12-14, `96d5e2e1`), the 1.83 feel feedback: solid grindable
   ledges with clean step-offs and a quicker-cooling human (PR 861), the
   five missing rail trick names and firmer grind steering (863), a hop
   input buffer with paw dust and a bump on too-tall bollards (864), the
   First Walk's "Take a hop." lesson (865), a quicker heave over terrace
   furniture and the dragged arm on the reel (866), BALANCE, CLOSE and
   BENCH LEAP as combo tricks with a dare chime (867), and the hop's lift
   kept in the off-leash areas (868). Full CI green on all three shards;
   published to itch, GitHub Releases and the Store (submitted for
   certification). Next on the leash, if play asks: café chairs and signs
   that topple, and the strongest dog's shove ("Solid objects pass" below).
10. **CrazyGames portal build:** a separate export with their Godot SDK
   (gameplay start/stop, the Data module for saves, their mute setting), the
   first download under 50 MB (20 MB for their mobile homepage), covers at
   1920x1080, 800x1200 and 800x800, silent 15-20 s previews in 1080p
   landscape and portrait (`tools/site_clips.gd` can film them). Basic
   launch first; whether the Full launch carries their ads is Santtu's.
   Done in repo: SDK init/Data/mute (PR 850), cloud-save timing and game-over
   `gameplay_stop` (PR 855), `leash-resistance-crazygames.zip` attached to
   `v1.83`, cover generator `tools/make_crazygames_covers.gd` (PR 856), and
   covers + silent 17.6 s landscape/portrait previews rendered in `build/`.
   v1.84 staged with `python tools/stage_crazygames.py v1.84` (PR 862), every
   Basic launch and SDK check green in the QA Tool, and submitted for
   CrazyGames review 2026-12-14 (Game ID 227168). Turned down 2026-12-31 after
   Basic Launch; see "Next: finish and ship", item 0. Left then: their review's
   feedback, then whether the Full launch carries ads (Santtu's call).

## Now: chases and bosses that live in their world

Santtu, 2026-12-01: polish gameplay and mechanics now the campaign is done;
chases and bosses challenging but beatable with a bit of skill, and no threat
passing through solid things as if they were not there.

1. **Boss passes, in campaign order:** Done. El Mamut, El Drac, Els Lleons,
   La Lleona and El Gat are all done (PRs 742, 743, 752, 753 and
   754; `port` 6 -> 0 ghost, `girona` 2 -> 0 ghost, `raval`
   6 -> 0 ghost; 0 standing, 0 unlisted across all five bosses).
2. **Chase passes where the audit or play finds more:** Done. Les Atraccions'
   mascots revisited with the rubber band in (PR 756):
   `ChaseSquad` now sprints smoothly with `HomeChase.loom_pull` and resolves
   compact queue-post mazes (`atraccions`: `0 ghost, 0 standing, 0 unlisted`).
3. **Every goal on every walk is achievable and makes sense:** Done.
   `tools/goal_audit.gd` (`--static`, `--probe [--staples]`, `--autowalk`).
   Static: 163 goals, every counter raised, 0 problems once El Veterinari's
   duplicate bump goal became its chase goal (CI: `test_goal_audit.gd`).
   Probe: all 16 counted walk goals and sniff and snack on every walk have
   more working things than their target. Played: the bot finishes all 55
   walks (El Port once it passes Els Lleons). The one-off goals (wraps,
   flings, detours, live events) are proven by their walks' own tests; two
   have none yet, El Besòs' shallows and Sarrià's bread, and read fine in
   code. A goal added later should get a `PROBES` line or a test.

## Now: the art rooms and v1.82

Santtu, 2026-12-06: the art rooms are a side show but deserve the same
standard as the rest of the game.

- **Art rooms, one at a time:** El Drac done (La Rambla; Gaudí hexagon floor,
  trencadís walls and bench, chimneys, the salamander solid on its stair).
  Every room now draws under the leash (`layer.z_index = 4`, the leash is 5)
  and La Rambla's crowd stays out. El Somni done (El Gòtic; the room is a
  painting in a gilt frame with Figueres' eggs and bread, a twilight
  Cap de Creus horizon, long shadows from a low sun, a free-standing door
  out, the plinth and sky solid). El Colom done (Plaça Reial; a Gothic
  courtyard made over to cubism, canvases under lamps, Plaça Reial's
  pigeons, the pedestal solid). Every room is lit indoors (the walk's night
  and weather stay outside, `Detour.light_indoors`) and its whole doorway is
  the way out (`Detour.at_exit`). L'Estel done (Montjuïc; white walls with a
  hand-drawn line, the night beyond, a painted doorway, the cube solid).
  Every room's SORTIDA is a plaque clear of its doorway. The art rooms are
  finished; next from the v1.82 punch list below. Done is a room that reads as its place in a `--level` shot
  and a playtest, solids where drawn, and its `test_detour_*.gd` extended.
- **v1.82 punch list** (from the audit of v1.81, 2026-12-06):
  - Grab (F) things to carry: done (PR 793). Every walk lays three finds
    on the walk out (`systems/grab_finds.gd`); given to your human they are
    a gift worth bones.
  - Web frame times: done. La Rambla was fixed earlier (18 ms, #482);
    El Barri's streets are drawn once in bands (31 to 17 ms in the
    browser); Rambla del Raval measures 12.7 ms on a quiet machine (its
    51 ms was a busy one).
  - The walk's ending: done (PR for 2026-12-07): the curve in through the
    door, the iris into the hallway film, Tofu's homecoming.
  - A `.gitattributes` for line endings: done (2026-12-07), every text file
    LF; the eight CRLF files renormalized.
  - The wardrobe's dog: done (PR for 2026-12-07), drawn 3.2 times the
    menu's scale (`SHOP_DOG_SCALE`).
  - The results card's prompt bar: done (2026-12-07), it fades in with the
    card over the hallway film (`MenuScreen.bar_alpha`).
  - Faint gate names: done (2026-12-07). The beach's sand and Platja dels
    Gossos' shells on a board, El Carmel's rubble on slate, El Mirador in
    pinecones (`GATE_SIGN_BACKINGS`, `GATE_SIGN_MATS`). The v1.82 punch list
    is finished.
- **v1.82:** Tagged 2026-12-07 on `de899a2b` and released to itch (both
  channels) with a GitHub release and the 1.82.0.0 MSIX. The first tag, on
  `86f3fae0`, failed its full run (`test_members_exist` read a local `m` in
  El Colom's canvases as main; fixed in PR 800) and published nothing; the
  tag was moved after a hand-run full CI came back green. Submitted to the
  Store 2026-12-07 and live by 2026-12-08.

## Next: finish and ship

0. **A super stable build for a second try at CrazyGames, in January 2027**
   (Santtu, 2026-12-31). Basic Launch ended with 1.88 and 1.89 at 11 of 20 on
   desktop and 9 on mobile, and 14 were needed (`docs/crazygames.md`, What the
   first Basic Launch said). It goes back as a new game when their holiday
   pause is over. Nothing new until then unless Santtu says so: bugs, weight,
   looks, animation. In order:
   1. *The first minute.* Of 606 who started, 427 were there after one minute.
      Done: they wait for her first step, a phone shows a button when its
      lesson comes up, the leash starts on the pavement. Next: play it from
      the released files as a stranger, on a phone and with keys, up to the
      end of the first real walk.
   2. *Weight.* Done: junk and chalked names (`tests/test_kick_weight.gd`).
      Next: what else gets knocked (chairs, A-stands, scooters, the wrecks of
      a chase), looked at in motion.
   3. *Every walk by the bots*, as every dog, keys and touch, with the walk
      bot, `tools/pair_audit.gd`, `tools/leash_watch.gd` and
      `tools/clip_audit.gd`, until a round finds nothing.
   4. *Motion, looked at side by side:* her gait, your human's falls and
      whirls, riders, chasers.
   5. *The first loading screen* on a slow phone.
   6. *The films* (Santtu, 2026-12-31: "as if a real animator made them").
      Done: every film's walking, shadows, places and cards
      (`changelog.d/2026-12-31-films-redrawn.md`). Left: watch each one at
      full speed and note what still looks cheap.
   7. *A fling that ends still wound*, seen twice in 94 (`tools/leash_audit.gd`,
      El Port's post at 536,-4210 and L'Aeroport's at 440,-2400, let go at 90
      degrees) and not when those walks were run again: look if it is seen in
      play.
   Then notes, a tag when Santtu says so, and the new submission.
   *Borrowed from PoLR 2* (Santtu, 2026-12-31: "yes, do both"), to be judged by
   playing: the whirl is the third lesson, shown first by two ghosts, and the
   whirl can be aimed (tap to let go, two laps for a super whirl). Its soft
   magnetism toward a boss was left out. If the slower orbit or the aim feels
   wrong, the aim is its own commit and comes out on its own.
1. **v1.91 (2026-12-31):** Tagged on `b362bade`; the full run passed first
   time. The aimed whirl, the first minute, weight and the redrawn films
   (PR 954). On itch (both channels), GitHub Releases and the website
   (`/play`), and submitted to the Store the same day (it goes live when
   certified). Not on CrazyGames. Santtu plays it from the Store and itch;
   what they find goes here.
1. **v1.90 (2026-12-31):** Tagged on `37b80564`; the full run passed first
   time. On itch (both channels), GitHub Releases and the website (`/play`).
   Submitted to the Store and live there the same day. Not on CrazyGames.
1. **v1.89 (2026-12-25):** Tagged on `5701687`; the full run passed first
   time. Published to itch (both channels), GitHub Releases and the website
   (`/play`), live on the Microsoft Store (1.89.0.0 MSIX + updated chase
   screenshots and listing in en-US, ca-ES and es-ES) and uploaded to
   CrazyGames by Santtu (47.17 MB initial load, all SDK v3 checks green).
   Out everywhere; next is what the reviews say.
2. **The Store's two chase pictures show no chaser:** Done 2026-12-25
   (`store/screenshots.txt` points the camera between the pair and the
   chaser). Submitted with v1.89.
3. **v1.88 (2026-12-24):** Tagged on `3b08a9e5`; the full run passed first
   time. On itch (both channels), and on the Store by 2026-12-25, a few hours
   after it was submitted. On CrazyGames, 1.89 has taken its place.
2. **v1.87 (2026-12-22):** Tagged on `7f9fc95e`; the full run passed first
   time. On itch (both channels), submitted to the Store the same day (in
   certification, publishes on pass), CrazyGames files handed to Santtu with
   the three covers. The CrazyGames build's first load is 47.8 MiB (50.1 MB
   in thousands) against their 50 MB: the next thing added there has to make
   room first.
3. **v1.86, polish only (2026-12-15/16):** the third review,
   `docs/grand-review-3.md`. Two rounds of the walk bot on every walk with
   seven odd routes (`--route=`), and the new boss bot (`tools/boss_bot.gd`)
   fighting each boss with real input. Fixed: off screen at the sides of most
   walks (PR 885), traps at Els Búnquers and La Diagonal (885), her on El
   Mamut's snout and El Drac on your human (886, 887), El Gat wedged on the
   way home, Els Lleons' endless pincer (886), chores and phone news over a
   boss's warnings (886, 887). The 1.86 notes are written (Store in three
   languages, itch). A third round (every route with a different dog and
   sky, and the boss bot as Tito in the rain) found nothing to fix. Tagged
   2026-12-16 (the first tag's CI failed on a stale test, PR 890, and was
   moved); itch published, Store submitted the same day (certification,
   publishes on pass; live 2026-12-16), CrazyGames files staged for
   Santtu's upload. The CrazyGames covers
   were redrawn clear of the badge corner (PR 883) and are uploaded.
   1.85 (tagged 2026-12-14): Done.
4. **v1.79:** Done. Tagged 2026-12-03 on `e9e19c22` after the third hand-run
   full CI came back green, released to itch and committed to the Store
   (live on the Store 2026-12-03). The first two
   full runs each caught a failure the PRs' picked tests had not run:
   `test_pair_park_traffic` (broken by #748, fixed in #759) and
   `test_pair_pond_avoidance` (a source check #759 changed, fixed in #760).
   `tools/pick_tests.py` now picks every pair, rider and route test when a
   diff touches the walkers' blocker lists or route code.
5. **Solid objects pass:** Done. `tools/solid_audit.gd` lists, per walk,
   each kind of upright thing and how many bodies walk through it. Hydrants
   (drawn as bollards on many walks: 265 of 351 walked through), off-leash
   posts, rocks and troughs are solid; bins are solid where drawn (two on
   L'Estació were not); Les Atraccions' queue belts and stanchions topple.
   Left walkable on purpose: digs, shrubs, Els Àngels' skateboards
   (`FLAT_HYDRANTS`), El Parc's slackline and pond rim, Camí de Ronda's
   cliff rail points at the wall. Tests: `test_solid_props.gd`,
   `test_queue_topple.gd`. Terrace chairs give way since 2026-12-14
   (`systems/chair_topple.gd`, `test_chair_topple.gd`): run into, hauled
   into, or hauled on by a leash bent round them, they go over and let the
   rope go; seated chairs stay. Sandwich boards already toppled
   (`entities/astand.gd`). The strongest dog's shove since 2026-12-14:
   chairs take a turbo run to knock over, scaled by her heft
   (`Game.dog_barge_mult`), and Mochi barges them over at her plain run.
   Next, if play asks: what else she might barge (sandwich boards already
   go at a touch; passers-by are people and stay solid).
6. **Text polish pass:** Done. `tools/text_lint.py` (in CI) checks all 2,400
   entries and 165 subtitles: serial commas, British spelling, lower-case
   starts, Spanish opening marks. Fixed what it found; sounds over the world
   take their capital where drawn. New subtitles for Girona, Poblenou, Les
   Tres Xemeneies, Santa Coloma and Els Encants (and the Spanish maze);
   goals and dares read through, three lines rewritten. Marketing: the one
   serial comma left (in 1.79's notes) gone; the rest are clause commas.
7. **Website:** Santtu wants more work on the site. First, chosen
   2026-12-08: gameplay at the top of the landing page. The three beat cards
   open on clips played with real input (`tools/site_clips.gd`: a mark, a
   whirl and fling, a tug-of-war won; the bike save replaced the tug in
   1.83's leash fix). The press kit is built around them since 2026-12-14
   (`tools/site_press.py`: one template for all three languages, the
   gameplay clips first, a zip of everything built at deploy, the press
   contact on it). The walk pages checked on a phone 2026-12-14: all 56
   fit 375 px with no sideways scroll or broken image, and their small links
   now take a 44 px tap. The walk pages in Catalan and Spanish since
   2026-12-14 (`site/ca/walks/`, `site/es/walks/`, a language switch on every
   walk page; the ca and es landing cards open them). Next on this track: a
   domain (Santtu's to buy).
8. **1.8 finishing pass (v1.80 live 2026-12-06):** Done. City-map walk select
   (`systems/city_map.gd`, PR 768), collectible postcards (`systems/postcards.gd`,
   opened from YOUR WALKS), Credits screen, Store accessibility pass recorded in
   `store/listing.md` (remappable controls, text size, screen shake and flash
   toggles, visual telegraphs for muted play) and 55-walk star/bone progression
   verified (`STAR_GATE` 0 to 53 stars across 5 chapters). Tagged `v1.80`,
   released to itch and live on the Microsoft Store 2026-12-06.
9. **2.0 product:** Steam groundwork (name check, page, GIF-first trailer),
   the music pass, browser portals (CrazyGames/Poki as an optional separate
   ad-supported portal build; itch, Store and Steam stay ad-free with no IAP).
10. **Google Play:** on hold until a developer account exists.

## Housekeeping

- How the games are doing: `python tools/stats.py` (`docs/stats.md`), run
  weekly on Santtu's machine; history in `~/.polr-stats`, first run
  2026-12-14 (400 release downloads, 19 repo visitors in 14 days, no Store
  ratings yet). Santtu, 2026-12-14: no money into the project until it earns
  something; after 1.85, development halts until reviews come in.

- All 34 old worktrees and 208 stale local branches were pruned on 2026-12-13.
- Loose `handover-*.md`, `agent-prompts-*.md` and before/after PNGs in the
  checkout root are untracked; this file replaces them.

## PoLR 2

Planning: `docs/polr2.md`. Decided: Godot 4. Still Santtu's: the shape of
the game (3D corridors or a connected town), the tone, scope, co-op, when.
Milestone 0 (the world registry and the sim/draw split) can start inside
this game, and items 2 and 3 above are its first real use.
