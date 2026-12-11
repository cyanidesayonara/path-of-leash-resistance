# Path of Leash Resistance — development plan

Tagline: none. "You are the dog. Go touch grass." was dropped in October 2026;
the title stands alone (Santtu: tired of it, and it was not needed).
Retitled July 2026 after the trademark check found "Touch Grass" taken
on Steam (LionsHead Development, trademark claimed). "Path of Leash
Resistance" searched clear; verify at EUIPO/USPTO before the store page.

## The game

You are a dog. Your human is glued to their phone and walking on autopilot.
The leash connects you. Get them through the world in one piece while
sneaking in as much dog business as possible.

## Design pillars

Every feature must serve at least one. If it serves none, cut it.

1. **The comedy is the mechanic.** Physics and situations produce the jokes;
   nothing is funny by cutscene decree.
2. **Temptation vs duty.** Score and joy live on one side, safety on the
   other. Every level is a negotiation between them.
3. **The human is a payload, not an AI.** Dumb, heavy, predictable,
   telegraphed. Never unfair, never smart.
4. **Soft failure.** Slapstick consequences, dense checkpoints, instant
   retry. The phone breaks, nobody dies.
5. **The leash is an honest rope, exaggerated.** Winding, cinching,
   tetherballing and flinging the human in an arc are core verbs -
   realistic enough to be predictable, cartoonish enough to be funny.
   Doing it idly should be fun and give slightly different results every
   time; harder puzzles may REQUIRE a good fling.

## Release plan (living document, one theme per release)

- **v1.0 - shipped 2026-07-13.** Four walks (Boulevard, Park, Passeig
  Maritim, El Mercat), day/night, rope leash with tetherball whirl,
  rotating quests, chore chain, two owners, Millie and Tofu cameos,
  touch controls, itch web release.
- **v1.1 - shipped.** Presentation and persistence: onboarding menu,
  title marquee (later removed), local records + lifetime bones wallet,
  HUD overlay makeover, swimming, art mock 2.0.
- **v1.2 - shipped.** Progression and weather: star-gated walk unlocks
  (Tony Hawk style), selectable weather (clear/rain/wind), bigger menu
  type. Discoverable + timed quests still to come (next).
- **v1.3 - shipped.** The Walk Home: out -> off-leash freedom romp ->
  walk home round-trip structure. Turbo/zoomies energy meter. First
  discoverable timed quest (the fetch challenge). Attract/CI autowalk bot.
- **v1.4 - shipped.** The Dog Park: NPC dog-walker pairs on the path,
  leash-vs-leash TANGLING (emergent from rope-vs-rope collision), free
  dogs to romp with and greet in the off-leash area, tangle + say-hi
  quests.
- **v1.5 - shipped.** The Daily Walk (seeded, shared, daily best) and
  the cosmetics shop (collars + bandanas, spent from the bones wallet).
- **post-v1.5 hardening (shipped, on main).** NPC dog-park lifecycle
  (pairs persist into the park, reserve slots, recall home), shared
  bypasser routing, bridge steering, distinct tangle events, traffic-
  free freedom, mixed walker directions, visible bandanas + wardrobe
  preview, reusable NPC dog/owner appearance variety.
- **v1.6 - shipped.** Real fetch retrieve loop (owner throws, dog brings
  it back to the owner) and the off-leash area dressed as a proper dog
  park (fence, benches, gate, play patch).
- **v1.7 - shipped.** Tony Hawk-style per-level goal lists (~10,
  persistent, goal-milestone stars), the unique hazardous prize per
  level, and bring-Tofu-home.
- **v1.7.1 - shipped.** Playtest fixes: Tofu redesigned to be herded
  home along a chain of hiding spots on the walk back (not a mat in the
  off-leash area, where she'd never wander); quest panel auto-sizes;
  the owner no longer wedges on a parked van during the poop-bag toss.
- **v1.8 - shipped.** Combo / multiplier meter (Tony Hawk Phase A):
  scored actions chain into a multiplier that banks style points + bonus
  bones; a hit bails the chain. See Future systems for Phase B (the
  triggered combo challenge).
- **v1.9 - shipped.** Outrun the street sweeper: a short chase that can
  strike on the walk home (slow devourer, oblivious owner, drag the dead
  weight to safety). The first cut of the chase mechanic; dedicated
  chase levels and feel tuning still to come (see Future systems).
- **v1.10 - shipped.** Rainy Day (El Aguacero: forced downpour, storm
  drains, umbrella crowd), other owners throw (intercept a neighbour's
  ball for "shared! +4"), and a shareable daily results card. Follow-ups
  noted in Future systems (bespoke rain geometry; NPC dogs fetching
  their own thrown ball).
- **v1.11 - shipped.** Combo challenge (Tony Hawk Phase B): a bystander
  dares you into a bounded trick window on the walk out; hit the target
  for bones + slow-mo, no penalty for missing. Combo system now complete
  (Phase A meter + Phase B challenge).
- **v1.12 - shipped.** The bolt chase: the fast, owner-panics threat
  variant (owner sprints for home dragging you; the leash flips from tool
  to tow-rope). Second cell of the threat grid proven. Home-leg chases
  now coin-flip sweeper/bolt.
- **v1.13 - shipped.** El Gotic (old town alley): tight pinched channel,
  laundry lines, lanterns, and the wall-cat signature (perched, smug,
  shooed with a bark - a temptation you can never actually catch).
  Reuses the market layout for now; bespoke geometry + stairs a later
  pass.
- **v1.14 - shipped.** Snow: a fourth weather with ice-slide physics
  (dog and owner both skate), selectable on any walk. Added a --weather=
  test hook. Winter as a cross-cutting mechanic rather than a one-off
  level; snow piles / salt patches / sledding kids remain level material.
- **v1.15 - shipped.** Carry / delivery missions: pick an item up in
  your mouth and tote it to a marked drop-off (boulevard newspaper, El
  Mercat oranges). A calm objective type to offset the chases. Follow-up:
  drop-on-hit tension, more levels, fragile items.
- **v1.16 - shipped.** "No signal" owner event: the phone addict loses
  their bars and stops to hold the phone aloft, rooting themselves - the
  owner's obsession as a gameplay beat. A cross-cutting rare event.
- **v1.17 - shipped.** Web-perf pass #1: decoupled the world redraw from
  the frame rate (world is drawn in world space, so camera scroll needs
  no redraw). World now redraws ~30fps for its animations; ~70% less draw
  CPU. Next: gate per-entity redraws, trim leash solver.
- **v1.18 - shipped.** The rescue chase (fast + scares both): a fire
  engine emergency where you and the owner sprint home together. Completes
  the chase threat grid (sweeper / bolt / rescue).
- **v1.19 - shipped.** Web-perf pass #2: gated entity redraws (freedogs,
  pairs, critters, Tofu) and NPC-pair leashes to ~30fps, keeping movement
  smooth via the transform and the player leash full-rate. Halves entity
  draw calls. Next perf: trim the leash solver; measure in-browser.
- **v1.20 - shipped.** El Bosc (forest trail): a no-signal woodland walk
  where the owner keeps stopping to hunt for bars, with mud, a stream and
  squirrels. Reuses the park layout for now.
- **v1.21 - shipped.** Web-perf pass #3: leash solver trim - skip the
  collision scan on open stretches, and 14->11 solver iterations (wrap +
  tangle tests still pass). Draw and physics hot paths all now trimmed;
  remaining perf work is in-browser measurement on the actual web build.
- **v1.22 - shipped.** L'Estacio (station concourse): a moving walkway
  that carries you toward the platforms (boost out, shove home) - the
  first "the ground moves you" mechanic. Reuses the boulevard layout.
- **v1.23 - shipped.** Pause menu (ESC/Back): resume, restart, or quit to
  the walk-select menu mid-walk. A basic shippable-QoL gap closed.
- **v1.24 - shipped.** Combo quest ("land a x5 trick combo" on every
  walk - the combo meter now feeds stars, not just bones) + more
  cosmetics (Teal/Violet collars, Crimson/Plum bandanas).
- **v1.25 - shipped.** Records / progress screen: a career overview from
  the walk-select (Q/X) - all walks' stars, goals and best runs, totals,
  locked gates. Makes the 8-walk progression legible.
- **v1.26 - shipped.** Sound: fully procedural SFX (synthesised at
  startup, no assets) for barks, pickups, fetch, flings, phone cracks,
  splashes, combos, stars, saves, wall-cat hisses, tangles and UI.
  Autoloaded `Sfx`, 10-voice pool, local-RNG synthesis. Music and a
  proper mix are the next audio step (v2.0 sound pass).
- **v1.27 - shipped.** Music: a gentle procedural ambient loop (pentatonic
  over I-vi-IV-V, synthesised at startup, no files), low in the mix,
  toggle with M. Audio is now SFX + music, both fully procedural.
- **v1.28 - shipped.** Les Obres (roadworks detour): wet cement that
  slows you and leaves a paw-print trail that follows you down the walk.
  Reuses the boulevard layout for now.
- **v1.29 - shipped.** La Castanyada (festival night): forbidden candy you
  must steer past (chocolate is poison to dogs) - the temptation you can't
  give in to. Forced night, trick-or-treaters. Reuses the market layout.
- **v1.30 - shipped.** El Desguas (scrapyard stealth): sleeping guard dogs
  (wake to noise), sweeping cameras, laser tripwires - and the owner's
  ringing phone as your worst stealth liability. Slow-is-silent, soft-fail.
  A whole new verb. Reuses the boulevard layout.
- **v1.31 - polish + tuning.** Playtest feedback pass: chase/combo feel,
  level difficulty, audio mix/variety, and bespoke geometry for the
  reused-base walks.
- **v1.32–v1.52 - shipped.** Continued content and systems (see CHANGELOG):
  further walks, chase variants, goals/stars, cosmetics, fetch, park
  lifecycle, procedural audio, web-perf passes, and the FUR-GONETA.
- **v1.53 - hardening, shipped.** Progression boundary fixes; furniture /
  wrap recovery under the geometry cap; NPC-leash tangle contacts with mercy
  release. Release workflow gated on green CI for the tagged SHA.
- **v1.54 - shipped.** Mobile Web canvas scaling fix: stretch aspect "keep"
  (hard letterbox on any non-16:9 window) replaced with "expand"; every HUD
  overlay that anchored against the 1280x720 reference frame instead of the
  actual viewport (touch controls, goals card, results/settings modals, the
  pause dim) now follows the real viewport size. Verified locally at several
  phone window shapes; not yet confirmed on a real device.
- **post-v1.57 leash tuning - completed.** Open spans draw smoothly without
  moving solver or contact points; obstacle checks reject unsafe curve
  samples. Open-end pull uses a three-segment weighted tangent, while contacts
  keep the first-segment direction. Spring force, separation damping and lost
  dog control ease in together over the first 5% of stretch. The rope still
  draws as four polylines plus batched circles.
- **post-v1.57 guided whirl overhaul - shipped.** Arming
  reads one signed mean of the local human-end coil, then commits its direction
  and exact turn budget for the whole orbit. Pull still controls spin-up.
  Ordinary launches are pure tangents; a missed tangent gets one bounded
  dogward attempt or a controlled stumble, while lost poles and furniture
  cannot produce a false fling. Anticipation, orbit and release now read from
  outside. Remaining feel questions are explicit: whether short-reel coils
  collapsing to the 0.6-turn minimum feel too samey, whether an actively
  tightening coil looks under-read by the arming-window mean, whether losing
  the old FLING reward on a safe refusal feels fair, and how much dogward lean
  the forced release wants. Assess all four only on the final overhaul commit.
- **v1.61 - shipped.** Dia de Partit, tagged 2026-10-20.
- **v1.62 - shipped 2026-10-22.** El Besòs, visual polish across all 17
  walks, arrivals at each walk's own door, weather and lamplight, no Daily
  Walk.
- **v1.63 - shipped 2026-10-24.** El Port and Plaça Reial, Free Play, El
  Somni.
- **v1.64 - shipped 2026-10-24.** El Veterinari and El Tibidabo, a real
  way home at the end of every walk.
- **v1.65 - shipped 2026-10-27.** La Carretera de les Aigües (walk 22),
  every walk's name in its own stuff, the LANGUAGE setting, El Mosaic's
  garden, La Rambla's waves, every walk drawn from its own module.
- **v1.66 - shipped 2026-10-28.** El Laberint d'Horta (walk 23), Passeig
  Marítim moved to Badalona (the Pont del Petroli and its monkey), a
  dare-giver on every walk taken with a bark, the text review's subtitles
  and speech, the full goal list, one speech bubble for everyone. 1.65 and
  1.66 went to the Store with 1.64's notes; the Store's notes for 1.67 cover
  everything since.
- **v1.67 - shipped 2026-10-31.** Controls overhaul, five dogs, Badalona's
  Passeig Marítim, Tony Hawk quests, stars and bones for the campaign.
- **v1.68 and v1.69 - shipped.** Story films on the chase walks, Els Búnquers,
  El Gat's finale, a signature live event on every walk, true near-miss saves.
  1.69 tagged 2026-11-03.
- **v1.70 - shipped 2026-11-07.** Hardening and light: dawn and dusk, campaign skies,
  squared streets with walkable yards, edge smoothing, four new walks
  (Superilla, Fòrum, Espanya, Carmel), three detour galleries.
- **v1.71 - shipped 2026-11-09.** L'Eixample, Els Àngels, El Poble Espanyol,
  atmospheric grade shaders and softer night lighting.
- **v1.72 - shipped 2026-11-11.** La Ciutadella & El Mamut (first statue boss, wake
  and victory films), La Cremada & El Dimoni float chase, El Carretó de Xurros
  live event, Castellers de Gràcia & Castellers de Barcelona, the
  Fur-goneta facelift across four walks, and city-wide illuminated night fronts.
- **v1.73 to v1.77 - shipped 2026-11-15 to 2026-11-24.** L'Aeroport,
  Montserrat and the rest of the campaign, walk by walk, to 51 walks in five
  chapters with a chase every fifth walk and a statue boss ending each
  chapter; progress started over for the finished campaign.
- **v1.78 - shipped 2026-11-27.** Four more walks to balance the chapters,
  55 in all.
- **v1.79 to v1.82 - shipped 2026-12-02 to 2026-12-07.** Finishing: the
  city-map walk select, postcards, credits, the accessibility pass, solid
  props, the menu refresh, things to carry, the walk's ending through the
  front door and the four art rooms rebuilt.
- **v1.83 - in progress.** The plan since the campaign was finished: the
  older core mechanics brought up to the standard of the rest (saves, your
  human's temper, moods, the tutorial, the tricks), the hop, the two grand
  reviews' fixes, then the release on CrazyGames as a portal build
  (`docs/BACKLOG.md`).
- **v2.0 - The Product.** The sound and music pass, trademark
  verification, the Steam page and a Next Fest demo. The art stays as it
  is: the Trencadís look drawn in code (`AGENTS.md`). The watercolor art
  once planned for this release is no longer the plan.
- Every release also ships: mechanics tuning from playtests, at least
  one new rare event, and a CHANGELOG entry. Tags on every release.

## Roadmap

The finish line, release by release, is in `docs/ROADMAP.md`.

### Phase 1 — Find the fun (now, 2-6 weeks of evenings)

Iterate the 2D prototype until the core loop is fun for 10 minutes.

- [x] git init, first commit of the prototype
- [x] Pole wrapping as a real constraint (the verlet rope wraps via
      segment-vs-circle collision — no separate pivot bookkeeping) — this
      is where the puzzle design opens up
- [x] Leash weight tuning round 2 — completed by the post-v1.57 smooth-path,
      weighted-tangent and continuous-onset pass
- [x] 2-3 more human event types (sits on bench, walks backwards filming,
      stops for selfie in the worst spot)
- [x] 1-2 more hazard types (open cellar door, cafe terrace)
- [x] Basic juice: slow-mo flash on a last-moment save, save streak counter
- [x] Web export, itch.io page (html5 + windows channels on version tags)

**Exit criteria:** a friend plays unprompted, laughs at least once, and
retries after failing. If that doesn't happen, change mechanics, not art.

### Phase 2 — Vertical slice (2-3 months)

One level at shippable quality. Proves the production pipeline.

- [x] 2D vs 3D decision: this game stays 2D; 3D is a sequel's question,
      parked in `docs/polr2.md`
- [x] Character and environment art: settled as the Trencadís look, every
      person, dog and place drawn in code (November 2026), in place of the
      hand-drawn character sheets first planned
- [x] Sound pass: barks, yanks, phone noises and music, all synthesized in
      code
- [x] One complete walk: intro, three setpieces, finish, star rating (55
      walks now)
- [x] Main menu / walk-select screen

**Exit criteria:** a 3-minute level someone would screenshot voluntarily.

### Phase 3 — Market test

- [ ] 1.83 on CrazyGames, after the hop and the polish: the portal build
      (`docs/BACKLOG.md` item 10) and the first players from outside
- [ ] Real name locked (Steam search + USPTO/EUIPO + domain check)
- [ ] Steam page with GIF-first trailer ($100)
- [ ] Devlog clips / short-form video of the funniest physics moments
- [ ] Demo into Steam Next Fest

**Exit criteria:** wishlist numbers decide whether this goes to full
production or stays a beloved demo. Both outcomes are fine.

### Phase 4 — Production

15-25 levels, escalating settings (suburb, market, construction site,
festival, winter ice, night walk). The human's arc: gradually looks up from
the phone; final level the battery is dead and the walk is just a walk.

### Agreed next (October 2026, in order)

All six shipped: items 1-5 in 1.67 (2026-10-31), the chase films (item 6)
in 1.68 and 1.69. What is next now lives in `docs/BACKLOG.md`.

1. The controls overhaul: poop on its own button apart from dig in, a
   pick-up button, comfortable on keyboard and controller, rebinding in
   Settings.
2. The dog selector: five dogs, Millie the default, each changing one trait
   at one cost. Pipa the galgo (fast, weak plant), Mochi the French bulldog
   (plants hard, slow), Bruna the gos d'atura (herds the human, collects
   muck), Tito the chihuahua (slips through gaps, easily reeled in). Picked
   on the walk select, unlocked by stars, coats carry over. Start with Pipa
   end to end.
3. The Badalona rework of Passeig Marítim (see New walks).
4. Tony Hawk quests: spell a word of at least five letters tied to the
   place (G-O-O-O-L on match day), a hidden item per walk, an optional
   beat-the-clock. No walk timer: the walk has its own clock already. Goal
   lists may grow to 15 for these.
5. Bones and stars for a 26-walk campaign: stars for mastery and unlocks,
   bones as the currency.
6. Story films on the chase walks, played just before the threat strikes,
   as the telegraph to run: the sweeper, the flood, the vets, each of
   Festa de Gràcia's two or three monsters after each respite, and the fat
   cat boss. Full length every time, always skippable, the game frozen
   under it and handed straight back.

## Open questions

- 2D top-down forever, or low-poly 3D with rail camera (Phase 2 spike decides)
- Leash upgrades: retractable shipped as a HUMAN-owned hazard (random length
  changes); bungee and chain variants remain progression-phase material
- Dog breeds as difficulty/playstyle — production-phase question
- Difficulty identity: current build is easy. Leaning: casual to *finish*,
  hard to *master* (see Meta below) rather than picking one audience.

## Meta / retention (Phase 2+ leanings, not commitments)

- Casual vs puzzle: don't choose. Base walks stay forgiving (soft fail,
  dense checkpoints); challenge lives in optional layers — star ratings,
  par times, save streaks, "perfect walk" (phone untouched). Bespoke
  puzzle-heavy "trial walks" as a separate late-game track if wanted.
- Daily Walk: tried, and removed in 1.62. It added nothing the walks with
  their own weather and time do not, and its fixed sky leaked into the walk
  select. A shared daily seed is not the plan. If it ever comes back, it
  stays positive: the dog is never sad because the player was away.
- Progression: mostly horizontal, not power. Bones buy cosmetics (collars,
  bandanas), new breeds (playstyle variants: pull strength / speed / size),
  leash types (retractable, bungee, chain), and a home/park hub that fills
  with trophies. A photo album of best saves doubles as share bait.

## The shape of a walk (design direction, July 2026 playtesting)

A dog walk is never A to B - you always come home. The eventual level
template, replacing the finish line:

1. **The walk out** - the corridor: hazards, temptations, quests.
2. **The destination as the reward** - dog park, dog beach, meadow at
   the corridor's end. Off-leash, let loose, run and bark with other
   dogs; soft minigames (smell every dog, ball catch, fetch).
3. **The walk home** - the same corridor southbound with fresh spawns,
   tired-dog pacing, end-of-walk light.

## Settings catalog

Twenty settings, each with a signature feature that only it has, drawing
from a shared obstruction library (bikes, scooters, crowds, tables,
poles, water, dropped food). Production picks the best ~15; new ideas
get appended, not squeezed in. Multiple settings imply a main menu /
walk-select screen (Phase 2 item).

Content tiers per setting (the walk-variety pattern): COMMONS every run
(traffic, bins, hydrants, squirrels), RARES some runs (the cat, pigeon
flocks, setting-appropriate visitors), and ONE UNIQUE signature per
setting. Every level should be packed; rarity is what makes runs
memorable.

1. **Quiet suburb** (tutorial) — sprinklers, garbage bins, one lone cyclist
2. **Busy city sidewalk** — crowds of fellow phone zombies, deliveries, cafe terraces
3. **Bike-lane boulevard** — marked bike lane running PARALLEL to the
   sidewalk (continuous hazard, not a crossing); fast commuters plus
   wobbly kids on slow scooters with erratic trajectories
4. **Beach boulevard** — sand side (slow going, digging bonus, sunbathers,
   sandcastles) vs restaurant side (tables, chairs, A-frames); seagulls
   steal unattended food
5. **City park** — pond (phone hazard supreme), bridge, a line of
   ducklings crossing (moving no-go zone), squirrels (maximum temptation),
   off-leash meadow where the rules invert
6. **Farmers market** — stalls, crates, dropped produce heaven, fishmonger
7. **Construction detour** — planks, cones, wet cement (paw print
   evidence), swinging crane loads, workers on kebab break
8. **Rainy day** — puddles, umbrella forest blocking sightlines, storm drains
9. **Winter ice** — sliding physics for both ends of the leash, snow
   piles, salt patches the dog refuses to walk on, sledding kids
10. **Night walk** — visibility limited to the phone's light cone,
    raccoons, weaving drunks (adult kid-scooters)
11. **Dog park social** — other dog+owner pairs = leash-tangle chaos,
    fetch crossfire, a rival retractable-leash owner
12. **Street festival** — parade, balloon vendors, stage cables, food stalls
13. **Old town alleys** — narrow, stairs, wall cats, laundry lines,
    scooters squeezing through
14. **Harbor marina** — piers, cleats and ropes (winding heaven), fish
    crates, gulls, gangplanks over water
15. **Schoolyard at recess** — kids everywhere on scooters and skates,
    balls bouncing through, crossing guard
16. **Shopping street on sale day** — shopping bags, sandwich boards,
    automatic doors, carried mannequins
17. **Forest trail** — roots, mud, streams, rabbits; the owner has NO
    SIGNAL and keeps stopping to hold the phone up for bars (setting-
    specific event)
18. **Halloween night** — trick-or-treaters, scary costumes, candy
    everywhere the dog must NOT eat (chocolate: the anti-snack)
19. **Station concourse** — rolling suitcases as moving tripwires,
    luggage carts, a moving walkway (conveyor physics), announcements
    stop the owner dead
20. **Christmas market** — mulled-wine crowds, ice patches, sausage
    stands, the tree lot (a forest of windable poles), fairy-light cables

## Future systems (noted, not scheduled)

- Other dog+owner pairs sharing the walk: two leash ropes that can
  TANGLE with each other (SHIPPED as rope-vs-rope; v1.53 hardens segment
  contacts, static-vs-dynamic snag semantics, and mercy release). Follow-up
  is playtest feel and presentation, not a second bookkeeping system.
- Carry missions (SHIPPED v1.15): Millie holds an item in her mouth and
  totes it to a drop-off (newspaper on the boulevard, oranges at the
  market). Follow-ups: drop-on-hit tension, fragile items, a ball-catch
  minigame, more levels.
- Level editor: data-driven levels FIRST (due at setting four), which
  makes an internal editor nearly free and player-facing editing a
  realistic post-launch option. Not before.
  October 2026 check: still true, and further off than it was. The rebuilt
  walks (El Mercat, La Castanyada, La Neteja, El Mosaic) are code, not
  data: per-walk constants and builders in level_build.gd and their own
  drawing in main.gd. So the order stays: walks as data files read by one
  builder (the big, risky part), then the editor (the small part), with
  the one-off set pieces (salamander, arches, train) as placeable pieces
  rather than editable ones. Santtu's idea of it as a paid add-on only
  matters once there are players.
- New walks (October 2026). Montjuïc has shipped. Dia de Partit shipped in
  1.61: the avenue, the crowd, the three set pieces, the corners and the
  twelve goals. El Besòs is in for 1.62, not tagged yet: the river park
  between L'Estació and Les Obres, calm on the way out and a flood on the
  way home. Santtu's direction still holds: the
  less famous but good-looking parts of Barcelona and round it, and every
  new walk ships with an upgrade to an existing one so the standard keeps
  rising. Still pitched: El Veterinari (the walk in reverse: your human is
  dragging you to the vet, and you win by stalling), El Port (the swing
  bridge and fishermen's lines, a second rope to tangle), Els Búnquers del
  Carmel at sunset, Les Escales Mecàniques (outdoor escalators). Santtu's
  own, still open: Plaça Catalunya, Plaça d'Espanya,
  Poble Espanyol, and neighbourhoods from Sarrià to Santa Coloma. Others:
  Poblenou's superilla, the Laberint d'Horta hedge maze, the Fòrum.
  La Carretera de les Aigües is in as walk 22 (October 2026), with El
  Mosaic's garden and La Rambla's waves as its upgrades. El Laberint
  d'Horta is walk 23 (1.66), with El Barri's neighborhood, El Diluvi's
  panots and El Parc's slackline as its upgrades. Passeig Marítim is
  Santtu's own Badalona seafront, not Barceloneta: its landmarks come from
  there (the Pont del Petroli and the Anís del Mono monkey), and a fuller
  Badalona rework is queued (station at the bottom, restaurants and surf
  clubs, the hotel plaza with the BADALONA sign as the off-leash area, the
  dog beach moved to a Platja de Llevant walk, rollerbladers). Plenty is left over for a sequel.
  The campaign as built for 1.67 is 27 walks:
  - Five chases: La Neteja (the sweeper), El Besòs (the flood), El Veterinari (the clinic escape), Els Senglars (wild boars, walk 25) and Festa de Gràcia (the correfoc, walk 26). From El Besòs on, each chase walk gates the walks after it (`Game.CHASE_GATE`); a save from before the gates keeps every walk it had open.
  - Walk 27, the finale: Rambla del Raval. El Gat prowls ahead and your human will not pass him into the plaça: dodge his telegraphed paw, then below half trip his charges with a taut leash, lure him into a palm or fling your human into him; out of fight he sits on his plinth and the rope round three of his legs topples him (systems/boss_gat.gd).
  - Still on the list: Els Búnquers del Carmel (sunset overlook), and the victory scene on the plinth.
  - Free Play / Demo mode toggle in Settings unlocks all walks for practice with career persistence paused.
- Character creator: two preset owners exist (HIM/HER); creator later.
  October 2026: the facelift moved every person onto one renderer
  (human_appearance.gd: head, hair styles, headwear, torso, weather
  outfits), so a creator is now picking values for that, not new drawing.
- Dog roster (shipped for 1.67): Millie, Pipa, Mochi, Bruna and Tito, each
  with their own handling and a knack, the others opened by stars, and
  bones to train any of them (`Game.DOGS`, the wardrobe's dog card).
- "Bring Tofu home" quest (shipped v1.7, redesigned v1.7.1): an inside
  joke - the real Tofu is an escape artist. She turns up loose on the
  walk home and you herd her south from hiding spot to hiding spot (she
  keeps her respectful distance and relocates; you press, you do not
  grab) until she reaches home. A repeating goal on every level.
- Combo / multiplier system (Tony Hawk lineage). Phase A SHIPPED v1.8:
  scored actions chain into a multiplier that banks style points + a
  bones bonus; taking a hit bails the chain. Phase B SHIPPED v1.11: a
  bystander dares you into a bounded trick window on the walk out; hit
  the target for bones + slow-mo, miss for nothing. 1.66: a dare-giver of its own on
  every walk (the monkey, a living statue, a fisherman, a builder, a
  skater, a busker, an àvia, a runner, a painter, a fan, a commuter; the
  kid elsewhere), offered in plain words with the numbers, taken with a
  bark, a ladder of three dares, a lost one offered again at full pay. 1.67:
  a tune per giver, a count-in, a hurry in the last five seconds, 20-second
  dares of 6, 8 and 10 tricks, and a level check that every giver has
  somewhere to trick. Next: more givers (a lifeguard, a castanyera, a
  scrap dealer, a vet nurse, a fairground barker), and a third dare with
  the giver's own twist (curb rides for the skater, tricks on the beat for
  the busker).
- Chase / outrun mechanic (homage to Crash Bandicoot's boulder runs and
  Indiana Jones): something CONSUMES the path behind you and you have to
  keep ahead of it. First cut SHIPPED v1.9 as a short home-leg chase
  (the street sweeper). Two tiers going forward:
    - DEDICATED chase levels designed around it, with their own quests
      (survive, save the owner, grab X while fleeing, beat a ghost).
    - SHORT in-level chases (shipped form) triggered by an in-world
      cause - for now a seeded chance; better would be a real trigger
      (you knock over a barrier, a siren starts, the tide turns).
  The threat is a 2-axis grid - SPEED (slow/fast) x WHO IT SCARES (you /
  the owner / both) - and mixing those gives distinct feels from one
  mechanic:
    - slow + scares only you (the sweeper, shipped): owner dawdles
      oblivious, you drag the dead weight south. Owner-is-payload turned
      lethal.
    - fast + scares the owner (SHIPPED v1.12 as the "bolt": a red truck):
      the owner bolts and drags YOU - the leash flips from tool to
      problem, you're water-skiing behind a panicking human.
    - both (SHIPPED v1.12... v1.18 as the "rescue": a fire engine): a
      brief cooperative sprint, the one time you and the owner want the
      same thing. The threat grid is now complete.
  In-fiction devourers by setting: street sweeper (city, La Neteja), the
  river flood (El Besos, the authored water chase; the beach stays an
  ordinary walk), snowplough (winter), runaway parade float (festival). Own
  failure mode (caught = eaten, soft slapstick), not the usual soft-fail.
- Co-op (Santtu, November 2026): POLR 2, not this game. Two players on
  one walk is clearly fun, but this game assumes one pair everywhere:
  about 1,900 references to main's one dog, human and leash, and 60 direct
  input reads. Retrofitting it would be a redesign, so it waits for the
  sequel. The flavours worth trying then: two dogs on one human (idea 7
  under the trick list, a split leash), two pairs on one walk tangling on
  purpose (the rope-vs-rope tangle already works for NPC pairs), and an
  asymmetric pair (one player the dog, one your human glancing up from the
  phone). Keeping the door open costs little, and only applies to new code:
  - New entity and system code takes the dog, human or leash it acts on as
    an argument where that is no extra work, rather than reaching for
    `m.dog`. Never rewrite existing code just for this.
  - New input reads go through the named actions (and `Prompts` for text),
    never a raw key or device, so actions can later be split per player.
  - Walks stay seeded and deterministic, and the rope stays one solver
    that handles any number of ropes and their snags: that is what both
    co-op and online play would stand on.
  - Saved records stay versioned (`Game.SAVE_VERSION`), so a second
    player's profile can be added without breaking old saves.
- Swimming (shipped v1.1 in the park pond, expandable): Millie loves
  water and paddles happily; the owner is dragged in to wade reluctantly
  with the phone held high; Tofu will not go near it. Beach sea and any
  future water get the same treatment.
- 3D version (the "GTA: Chickenbone V online" north star): a rebuild,
  not a port. Staying in Godot keeps the engine, GDScript, and - most
  importantly - the design and systems (walk loop, quest/goal framework,
  Game save/economy, tuning knowledge) transferable. Almost nothing else
  is: the _draw() vector art, the 2D verlet rope, and the 2D physics all
  get rewritten, and the rope's wrap/tangle bookkeeping is genuinely
  harder in 3D. It also needs actual 3D models. So it is a sequel-scale effort that only begins AFTER the 2D
  game is a finished, shipped product - not a near-term milestone. The
  Phase 2 one-week 3D spike (capsules, rail camera, ragdoll human) is
  the cheap experiment that tells us whether the leash even reads in 3D
  before any of that is committed.
- Rainy Day follow-ups (shipped v1.10 on the boulevard layout): give
  El Aguacero its own bespoke geometry (a plaza / arcade that reads as
  distinct from The Boulevard), make the storm drains a signature
  interaction beyond "lethal hole" (a current that drags the ball/prize
  toward them, puddles the dog wants to splash), and let the umbrella
  crowd actually shuffle and jostle rather than stand still.
- Other-owners-throw follow-up (shipped v1.10, main-side): the NPC's own
  dog should visibly fetch its owner's ball when the player does not, so
  interception feels like stealing the fetch rather than the only fetch.
  Deferred to avoid coupling the delicate parked-pair lifecycle.
- Performance / engine ceiling (profiled July 2026): natively the game
  holds ~100fps with no drops even at peak entity counts, and the leash
  verlet costs ~0.1ms/frame - the physics and algorithms are NOT the
  bottleneck. The choppiness seen in play is the WASM web build (itch),
  which runs GDScript and Godot's renderer 2-5x slower than native.
  Godot 2D itself can take this game far; the practical ceiling is the
  web export's CPU budget. Levers when we invest in a web-perf pass
  (measure in-browser first): cut per-frame GDScript work in _draw and
  the entity draws, coarser leash sampling / fewer solver iterations,
  pooling, and possibly enabling web thread_support (needs COOP/COEP
  headers on the host). Native/Steam has ample headroom; a desktop build
  sidesteps the ceiling entirely. Renderer is already gl_compatibility.
  October 2026 leash measurements on Windows: the fixed 24-point solver uses
  58 / 129 / 254 microseconds per tick in free / pole / tangle fixtures.
  `visible_path()` inserts one checked midpoint per segment into a reused
  47-point buffer; complete draw preparation costs 19 / 22 / 40 microseconds.
  That is four rope polylines plus the existing circle batch, unchanged in
  draw-call count. Browser cost remains unmeasured until the Godot 4.7
  no-thread Web templates are installed.
- UI/UX + art to "professional": the biggest lift-per-effort is a real
  art + HUD pass - consistent type scale and spacing, a cohesive palette,
  eased transitions and juice (screen shake, hit-stop, particles are
  partly there). Done in November 2026 as the Trencadís look: one palette
  (`hud/ui_kit.gd`), the shared menu card and the two fonts, with the art
  still drawn in code. The watercolor characters and backgrounds once
  planned to replace it are no longer the plan.
- Fun-mechanic backlog (agreed July 2026, all wanted). The game is
  deliberately a mishmash of minigames, so the rule is: every mechanic has
  to be fun on keyboard AND pad AND touch, easy to start, hard to master,
  harder to perfect - Crash Bandicoot and Tony Hawk as the role models -
  and the game must keep throwing new things at you so it never becomes
  repetitive slop.
    1. KERB GRIND - SHIPPED (teeter.gd / _tick_teeter). Hold the teeter
       along a kerb or low wall at speed for style points.
    2. LEASH-VAULT - SHIPPED (v1.45, swing.gd / _tick_vault). Wind the
       leash on a pole and use the tension to slingshot around it.
    3. SCENT TRAIL - SHIPPED (v1.46, _scent_sources / _draw_scents). A
       drifting smell you can follow to a buried thing.
    4. RIVAL DOG - SHIPPED (v1.48, rival.gd - Brutus). A recurring
       antagonist who steals fetched balls and dug-up bones.
    5. THE PHONE CALL - SHIPPED (call_active / human.gd). The owner rooted
       for ~20s while you exploit maximum slack.
    6. MUD STACKING - SHIPPED (v1.49, SUBSTANCES / substance_zones - eight
       substances, not just mud). Get muddy and everything you touch gets
       marked (owner's trousers, cafe chairs, a white cat).
    7. TWO DOGS, ONE OWNER - a second leash you also control. Chaos
       multiplier and a natural co-op hook. Not yet built.
    8. WEATHER TURNING MID-WALK - rain starting changes the route home,
       not just the look. Not yet built.
    9. DOG MOODS (Santtu, July 2026) - FIRST PASS SHIPPED (mood.gd, Aug
       2026). The scent trail proved that "see the world as a dog does" is a
       rich seam; mood is that seam gone deeper. Four moods, all arriving
       from events and fading on their own: SCARED, BARKY, ZOOMIES, FLAT.
       The open design question is answered - moods are WEATHER, NOT A MENU
       (Santtu, Aug 2026). No key picks one and no key cancels one; the
       player's influence is what they DO, and doing what a mood wants feeds
       it. The safety rules that choice depends on, which are design and not
       tuning: never touch the camera or the zoom, limit perception only
       (nothing may become unfindable), a fifth of speed either way at most,
       and the HUD names the mood with a draining bar the whole time so its
       ending is always visible. tests/test_mood.gd guards all of it.
       Next, in preference order, both realistic and both changing what the
       LEASH means, which is where this game's moods pay best:
         - ON A SCENT: nose-down tracking. Scent reach way up, everything
           else muted, and she pulls toward the source. Deepens the system
           that is already the best thing about being the dog.
         - CLINGY: after a fright, or when the human goes out of sight. She
           wants to be NEAR him, which inverts the game's usual tension -
           slack becomes something you want, so it plays unlike anything
           else here.
       Still open, and wanting playtesting rather than more design: how a
       mood should read on a pad or a phone, where there is no room for a
       sentence; and whether SCARED during the sweeper chase is one mood too
       many at the tensest moment of the walk.
    10. CHASE LEVELS (Santtu, Aug 2026) - PART BUILT on La Neteja (Oct
       2026): the narrow street, a careening sweeper that guns it back into
       shot when it drops behind, junk flung at you, two respites where a
       broom jams on a dumpster (data: NETEJA_JAMS), and CLOSE SHAVE. Still
       to come: the calm opening and trigger point (it is still the home
       leg of a normal walk), food to keep your strength up, and the other
       three foes. The
       sweeper stops being an optional modifier on a normal walk and gets
       levels of its own, the way the boulder runs are their own levels in
       Crash Bandicoot. The brief, verbatim in intent:
         - a street and sidewalk in a NARROWER corridor, just wide enough to
           take a careening sweeper. The narrowness is the level design.
         - mostly about moving south quickly while dodging things, eating to
           keep your strength up, and still finding goals and combos - it is
           a chase, not a corridor with one input.
         - you have to be TACTICAL about when and where to pee and poop,
           which is the joke and the risk in one: the two things the game
           makes you stop for are the two things that cost you ground.
         - it opens CALM. Just an arrow telling you to go south. Then a
           trigger point, and the sweeper is behind you.
         - the closer it gets, the more fear you feel. (The proximity ramp
           for this shipped early - see _mood_ambient - so the existing
           chase legs already dread harder as the gap closes.)
         - chase levels should feel notably DIFFERENT from normal ones, and
           sit one per every three or four of them in the run order.
           El Besos (14 stars, between L'Estacio and Les Obres) is the second:
           Les Obres, La Castanyada, La Ferralla and El Mosaic sit between it
           and La Neteja. The older pitch of a tide on the beach is retired.
       Explicitly a take-our-time feature, not a sprint. Build order that
       keeps the tree green throughout: corridor width per level -> the
       calm/trigger/chase phase machine -> level content (dodges, food,
       goals) -> its own look -> unlock placement in the run order. Each
       step needs level_check and the autowalk bot taught about it, or CI
       goes red on a half-built level.

       REFINEMENT (Santtu, Aug 2026):

       A CANYON, NOT A CORRIDOR. A narrow street with a narrow Spanish
       sidewalk, buildings hard against both sides. This is the structural
       difference from a normal walk, and it is not just a smaller number:
       normal levels put their walls at the LEVEL edge (x=40/1240) and let
       the dog roam grass and shoulders, held to the path only by the
       owner's nagging (_offpath). A chase level closes both sides for
       real - wall_sides both - so there is nowhere to go but south. Open
       walk = a place to wander; chase = a place to be funnelled.

       RESPITE BANDS, the Crash structure. The chase is not one continuous
       squeeze but a rhythm: cross a trigger and it is on you, reach a
       respite and it stalls (the brushes jam, the machine snags a skip),
       and you get a breather - then the next trigger sets it going again.
       Data, not code: an array of {trigger_y, respite_y} bands per level.
       This is also what makes the tactical pee/poop real. Squatting costs
       you ground, so you either spend a respite on it or gamble mid-run,
       and the goals get somewhere to live that is not "while sprinting".

       THE FOES, one per level, each earning its place by making a
       DIFFERENT existing system the star rather than being a reskin:
         1. SWEEPER - the narrow old-town street. The grinder, shipped art.
         2. INCOMING TIDE - Passeig Maritim. The kill line is water, which
            is already exactly what a chase needs (full width, no vehicle
            art at all) and puts swimming and the shoreline centre stage.
         3. RUNAWAY PARADE FLOAT - a festival street. Comedy and confetti,
            and the substance system already has confetti in it.
         4. SNOWPLOUGH - winter. Puts the ice physics (dog.ice) at the
            centre, where they have never really been the point.
       All four were already proposed as in-fiction devourers by setting
       (see the threat grid above); this pins them to levels.

       THE VILLAIN DOG IS A BOSS, NOT A CHASE. Considered as a fifth
       pursuer and rejected on mechanics: a full-width kill line cannot be
       juked, so its counterplay is pure pace, while a steering pursuer's
       counterplay is CORNERING. rival.gd already states that contract -
       "faster in a straight line but turns like a bus, so a dog who cuts
       corners beats him" (_move_toward, TURN_RATE) - and it is a good,
       realistic base for a hostile dog. But putting a juke-able pursuer in
       a funnel with no room to cut, or a kill line in an arena, spoils
       both. So: a hostile dog wants a BOUNDED ARENA boss level, reusing
       rival.gd's turn-rate movement, and it is a separate backlog item
       from the north-south runs.
    11. THE CATALOGUE (Santtu, Aug 2026) - the unified-look pass, and the
       thing a level editor would need first. Not one registry but THREE,
       because the complaint "everything looks blocky and the sides of the
       path are dead" is three separate gaps:

       a. PROPS - what you bump into. One entry per kind declaring its
          draw, radius, height (for the one light), leash role, markable,
          shade. Object knowledge is currently spread across placement
          arrays, per-level if/elif chains and draw code inside main.gd's
          6000+ lines, with nothing declaring what "correct" is - which is
          exactly why objects drifted apart. Three failure modes found by
          hand so far, all mechanically checkable once declared: drawn in
          the wrong projection (the challenge kid was side-on in a
          top-down game), no shadow so no height, and flat fills with no
          seams so it reads as a decal.

       b. SURFACES - what it feels like underfoot. Today this is four
          ad-hoc bools on dog.gd (sand_slow, swimming, slick, ice) read by
          one speed expression, set from unrelated places: weather sets
          slick/ice, a bare x threshold sets beach sand, Rect2 lists set
          mud and water. There is no surface type, so "grass should feel
          different from pavement" has nowhere to live. A surface registry
          (drag, grip, sound, paw marks, whether the leash drags) is what
          makes the sides of the path worth walking on, and it is the same
          table the tide and snowplough chase levels would read.

       c. EDGES - where the corridor is, and what is beyond it. Two jobs.
          First, WALKABLE SIDES: grass verges with picnickers and
          obstacles on the Boulevard, a beach and a slice of sea on the
          Passeig, all of it distinct from a building frontage, which must
          read as a wall and not as more walkable strip. Second, SHAPE.

       THE BLOCKER, and it is real: corridor edges are plain floats
       (sw_l/sw_r) with no y term, so every path in the game is a pair of
       straight vertical lines and every building is an axis-aligned rect.
       There is exactly one edge in the whole game that varies with y -
       beach_shore_x(y) - and it is a straight diagonal that gameplay
       approximates with a stack of 36px horizontal water strips
       PRECISELY BECAUSE the collision model cannot express a slanted
       edge. So "weavy, curvy paths and rounded buildings" is not a
       drawing job; it needs the edge to become a function of y that both
       the renderer and the collision builder read. That is a catalogue
       change (c), not a per-level one, and it is the single highest-value
       item here because it unblocks the whole "everything is blocky"
       complaint at once.

       Order: (b) surfaces first - smallest, and it makes the sides worth
       having before they have anything on them. Then (c) edges, which is
       the blocker and the big win. Then (a) props, the long tail. An
       editor comes after all three, and is small by then.
    12. HUD REDESIGN (Santtu, Aug 2026) - PART DONE, the rest deferred.
       Done: the announcement system. One channel (event_feed.gd) instead of
       the same moment shouting from three places, big blocky outlined
       capitals in the Crash / Tony Hawk manner rather than subtitle text,
       and a copy pass so every line says what happened AND what it means -
       the bar being that a child should understand it. "EVERYTHING IS
       HEAVY" became "TIRED! EAT, REST OR FIND SHADE"; "VAULT!" became
       "POLE SWING!", because vault and grind are words borrowed from
       another game while a swing round a post is a thing anybody can
       picture. Rules worth keeping: point-of-impact numbers stay in the
       world at the thing they refer to, announcements go in the channel,
       and nothing announces itself twice.
       Still to do, and PLANNED FOR LATER rather than half-done now
       (Santtu, Aug 2026). The goal is stated as: the view of the LEVEL
       itself as uncluttered as possible, and never two announcements
       competing. Getting one channel was necessary but not sufficient -
       a channel that shows two lines at once is still two things to read.
       The rules to build to:
         a. ONE transient on screen at a time, not two. A second arriving
            waits, and waits behind a minimum gap so they cannot machine-gun.
         b. PRIORITY, and a low-priority line that arrives late is DROPPED
            rather than queued. Stale news is clutter: "SO CLOSE! 3 OF 5"
            arriving after the chase has started is worse than silence.
         c. Never announce what the player can already see. The leash
            visibly detaching does not also need OFF THE LEASH.
         d. Numbers are not announcements. "+10" belongs on the thing or in
            the bones readout, never as a line of its own.
         e. STATE IS NOT AN EVENT, and this is the big one. Several banner
            strings are conditions rather than news - FULL!, THIRSTY! -
            and they belong on the vitals card as a meter or an icon that
            is simply true while it is true. Moving them off the banner is
            most of the decluttering on its own.
         f. Audit the ~55 remaining float_text calls against rule (d): how
            many are genuinely point-of-impact and how many are noise.
       And the CARDS: vitals and goals are small, thin, cornered and
       typographically nothing like the announcements now sitting over them.
       The same treatment (weight, outline, blocky caps) wants carrying
       across so the interface reads as one thing, and the pee/energy tubes
       and mark dots want re-drawing - they are tiny for what they tell you.
    13. LEVEL-BY-LEVEL PASS (Santtu, Aug 2026) - not started, and it is the
       one that decides whether this game is any good. The tooling work
       (surfaces, curved edges, patches, the verge, the catalogue) is only
       there to make this possible: go over each of the twelve walks with a
       fine tooth comb and design it to be as FUN and as REALISTIC to play
       as possible. Level design will make or break each one, so every
       object wants a purpose that makes sense and feels like something -
       and all of it has to stay optimised, because a walk that stutters is
       not fun however well it is composed. Measure with --drawcost, keep
       static scenery on the cached canvases (edgelayer, freedomlayer,
       vergelayer) and out of the per-frame draw.
    14. ARTIST-LED LEVELS (Santtu, Aug 2026) - a big part of the plan from
       here, and the most promising idea in this document after moods.
       Barcelona is the setting, so this is not pastiche: the city's own
       artists ARE its scenery.

       THE TEST EVERY ONE MUST PASS: an artist level has to earn a
       MECHANIC, not just a palette. A style with no gameplay consequence is
       a skin, and a skin on a physics comedy is decoration. Each entry
       below is listed with what it changes about PLAYING, and any that
       cannot answer that should not be built.

       a. GAUDI - do this one first, and it is not close. Native to the
          setting rather than borrowed, and the tooling built in Aug 2026
          happens to be exactly what it needs.
            * No straight lines: edge_path.gd already makes the corridor a
              curve. A Park Guell serpentine is literally a strong weave.
            * MECHANIC: the undulating bench is the best kerb-grind in the
              world (grind.gd), and it is the reason to build this level.
              Trencadis is glazed tile, so it wants a SURFACE entry - fast
              and slick, low grip - which turns the mosaic into handling
              rather than wallpaper.
            * Trencadis itself: broken-tile mosaic, irregular shards. The
              patch primitive already draws organic shards; a mosaic fill on
              a cached canvas would be striking and cost nothing per frame.
            * Catenary arches read top-down as repeating shadow bands you
              pass under - the one-light system does that already. Casa
              Mila's chimneys are perfect top-down silhouettes.
            * Palette: warm sandstone, sea-glass green and blue, ceramic
              white.

       b. MIRO - the cheapest to execute and the most immediately legible,
          because the world is already drawn from primitives. Flat primary
          shapes, heavy black outline, biomorphic forms.
            * MECHANIC: his visual vocabulary (star, eye, bird, ladder) 
              becomes the level's collectibles, so what you are looking for
              and what the level is made of are the same language.

       c. ESCHER - greyscale pencil, incongruous paths and stairs. Honest
          engineering note: true impossible geometry needs non-Euclidean
          tricks a top-down rope game cannot fake cheaply, so aim at
          LEGIBLE strangeness rather than real paradox - the corridor
          splitting and rejoining, paths crossing over and under via
          shadow and occlusion, stairs as tessellating bands.
            * Nearly free already: the grade shader has saturation and tint,
              so greyscale plus a paper tint plus a hatching pass IS the
              pencil look.
            * MECHANIC: a path that loops back on itself, so the dog can
              drag the owner into a loop. That is an Escher joke that is
              also a puzzle, and the leash makes it funny.

       d. DALI - a FREEDOM SPACE rather than a whole walk: you come off the
          leash and the world goes strange, which is the right dose. Emporda
          is Catalan, so it belongs. Sagging lampposts (objects are drawn
          procedurally, so a droop is a deformation), elephants on stilt
          legs as distant silhouettes.
            * MECHANIC: Dali is defined by long raking shadows, and shadow
              length here is one constant per object height - so a Dali
              space can genuinely change what you can see and what is
              hidden.

       e. PICASSO - the one to be careful with. Cubism shows several
          viewpoints at once, which fights a top-down game's readability;
          done to a walkable path it would read as broken rather than as
          cubist. Restrain it to FACADES via the frontage system, where
          readability matters least. Not a whole level.
    15. LA RAMBLA, PACKED (Santtu, Aug 2026) - not built. The boulevard walk
       is now named for the most iconic promenade in the city, and it should
       play like it: authentically hard to weave through. Tourists dragging
       wheeled luggage, hawkers with tables, living statues, and pickpockets.
         * MECHANIC: catch a running pickpocket. That is the goal that makes
           the crowd matter rather than merely obstruct - a target that
           threads the crowd faster than you can, so the density becomes the
           difficulty instead of the decoration. rival.gd's turn-rate pursuit
           (fast in a line, turns like a bus) is the model to steal from,
           inverted: he flees, you cut corners.
         * Luggage is the good obstacle: it TRAILS behind its owner on a
           handle, so it is a moving two-body obstacle - which is exactly
           what this game's rope already knows how to tangle with. Sharing
           otherpair.gd's tangle logic would make a suitcase a hazard with
           no new physics at all.
         * THE HARD CONSTRAINT is performance, and the owner has said so
           twice: it must not get choppy. Crowds are the one thing most
           likely to break the frame. Rules: static stalls and tables go on
           the CACHED canvases (edgelayer / vergelayer), moving pedestrians
           are pooled and culled to the visible band, and the count is
           measured with --drawcost before it is raised. Prove the budget
           first with a stress case, then dress it.
    16. WHEELS (Santtu, Aug 2026) - not built. The bikes and scooter kids
       already exist (bike.gd, the bike lanes) but they travel in straight
       obedient lines, which is not how anybody rides in this city. They
       should WEAVE - picking lines around pedestrians and each other at
       speed, and cutting close enough to be genuinely alarming. And the
       roster is missing the most ubiquitous wheels of all: rollerbladers
       and skaters.
         * The turn-rate movement in rival.gd is the right base again - a
           rider who commits to a line and cannot correct instantly is both
           more realistic and more readable as a threat than one who tracks
           you perfectly.
         * MECHANIC hook: a weaving rider is a moving gap that opens and
           closes, which makes the bike lane a thing to TIME rather than a
           thing to avoid. Pairs naturally with the kerb grind and with La
           Rambla's crowd (item 15) - same problem, same solution.
         * Skaters should read differently from bikes in silhouette AND in
           behaviour: slower top speed, tighter turns, and they carve rather
           than steer, so they belong on the smooth surfaces (see the TILE
           entry in surfaces.gd - glazed mosaic is the fastest footing in
           the game and a skater would go looking for it).
  (Working title joke, recorded for posterity and not adopted: "Tony Dawg".)
- Uniqueness rule (from playtesting): shared asset library for
  efficiency, but every setting must earn its own look AND at least one
  interaction that exists nowhere else - it gets dull otherwise.
- Onboarding (from a real non-gamer playtest): step-by-step menu
  screens, one instruction each (Tony Hawk style), shipped v1.1. Levels
  intentionally open calm before the chaos - keep that.

## Process

Evenings/weekends project alongside job hunt. One mechanic or task per
session, every session ends with a runnable build. Claude implements,
Santtu directs, tunes, and playtests. Feel decisions are made by hands on
the controller, not in chat.
