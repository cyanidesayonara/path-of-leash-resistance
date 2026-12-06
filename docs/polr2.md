# PoLR 2 - notes for a 3D follow-up

Parked on 2026-09-26: polish this game first. This file keeps the idea and
what was worked out about it, so it does not have to be rediscovered.

## The idea

The same game - you are the dog, the owner walks on autopilot, the leash is
real rope - with a 3D corridor presentation in the spirit of Crash Bandicoot
and Tony Hawk. Same mechanics, some levels reused, a complete visual
overhaul. Working title "PoLR 2" (or a subtitle, if the 3D version feels like
its own game rather than a sequel).

## What carries over

The game is mostly simulation on a flat plane: the verlet rope that wraps
poles (`entities/leash.gd`), the tug of war and whirl (`main.gd`), the route
planner (`systems/bypasser_route.gd`), goals, moods, surfaces, level data
(`world/level_build.gd`). A corridor game in 3D still plays on the ground
plane, so all of that can move across nearly unchanged, laid on XZ. So can
the verification habits: behaviour snapshots, CI, pixel tests, the WIP limit.

**Groundwork worth doing in this game whenever it is quiet:** keep
separating the simulation from the drawing, so nothing in the rope, tug,
route or goal logic depends on a CanvasItem. It is a refactor (the behaviour
snapshot proves nothing changed) and it is exactly the part PoLR 2 reuses.

## The hard parts

- **Characters and animation.** Props and buildings are easy; a dog and a
  human that move convincingly (running, digging in, being dragged, the
  owner staggering) are what separates a polished game from a demo.
- **The camera changes the game.** Top-down shows exactly how the leash is
  wound round a pole; a chase camera behind the dog hides it. Settle this
  with a playable prototype before anything else: a high three-quarter view,
  a camera that pulls back when the rope goes taut, a highlighted rope.
- **The browser.** 3D in WebGL is far heavier than this game's 2D. Plan on
  Windows and the Microsoft Store first; treat a web build as optional.

## Asset pipeline and visual target (2026-12-06)

- **Renderer: Godot 4 Forward+** (Windows, Microsoft Store and Steam first),
  unlocking real-time directional shadows, SSAO, SDFGI/VoxelGI bounced light,
  volumetric fog, glow/bloom and PBR materials. That lighting and material
  stack is most of what makes a 3D world read as rich and near-photorealistic.
- **Blender, driven by scripts + PBR materials.**
  `blender --background --python script.py` builds architecture, street
  furniture, bollards, benches, kiosks and vehicles with real bevels and UV
  maps, exporting `.glb` directly into Godot - the same "art from code"
  approach as this game. Scripts also render preview contact sheets for visual
  review. Materials use PBR maps (albedo, normal, roughness/metallic) from CC0
  libraries (AmbientCG, Poly Haven) or procedurally baked in Blender
  (Barcelona panots, wet asphalt, stucco, terracotta and sea water).
- **Characters:** do not generate rigged organic characters purely from code.
  Use a sculpted, rigged humanoid base mesh with **Mixamo** animations (walking
  while looking at a phone, stumbling, yanked, sprinting), and a high-quality
  rigged dog mesh (or CC0 Quaternius base refined in Blender) with procedural
  secondary motion for tail, ears and collar.
- **Performance discipline (from `portfolio-site`):** keep static district
  geometry merged or instanced (`MultiMeshInstance3D` for trees, lamps, panots
  and litter), stream districts with LODs and enforce automated per-district
  draw-call and frame-time budget tests from day one.

## Suggested order

1. Finish and polish this game (the current plan).
2. The simulation/drawing separation above, as refactors with snapshot proof.
3. A vertical slice: one street, the dog, the human and the rope in 3D, and
   three camera options - a few weeks, to answer "is it fun in 3D?" before
   committing to the rest.

## How to build it (planning, 2026-12-01)

PoLR 1 is about 219,000 lines of GDScript, 13,700 of them in `main.gd`. It
works and it is tested, but it was grown by trial and error: things the game
draws as solid live in a dozen separate lists that drift apart (the chase
threats passed through 91 things the 2026-12-01 audit found), the single pair
is assumed in about 1,900 places, and every agent session spends much of its
budget finding its way round one huge file. PoLR 2 should be built so that
"done" is a machine check, not a hunch, and so a session can read a map
rather than the code.

### Architecture rules, from the first commit

- **Simulation apart from presentation.** `sim/` is plain data and fixed-step
  rules with no Node2D, Node3D or CanvasItem in it: the rope, the pair, the
  threats, goals, moods, surfaces. `view/` reads the sim and draws it. The
  same sim runs headless in tests, in replays, and under a 2D debug view.
- **One world registry.** Every object in a level is one record: shape,
  material, what it does to the rope (wrap, snag, slip), to bodies (solid,
  low, walk-through), and to threats (plowable, breakable, stops). Physics,
  rope, routing, threats, audits and drawing all read the same record, so a
  new kind of thing cannot be solid to one system and air to another.
- **Deterministic.** A seeded RNG per system, input as named actions only,
  a fixed step. A recorded input file replays a walk exactly: that is how
  bugs are reported, reproduced and turned into tests.
- **N pairs, not one** (co-op is PoLR 2's, memory: coop-is-polr-2): the dog,
  the human and the rope are always passed in, a multi-rope solver from day
  one, versioned saves.
- **Levels as data.** A level is a resource (layout, objects, events, goals,
  sky) plus at most a small script for its one signature event. No per-level
  branches in shared code.
- **Small files.** Nothing over about 800 lines; a generated `docs/MAP.md`
  (module, what it owns, its public functions) that agents read first.

### What "done" means

Every mechanic ships with:
1. a short spec in `docs/specs/` (what it does, the numbers, how it fails),
2. scenario tests: a scripted input in, assertions out, headless,
3. its audit where it has one (the shape of `tools/threat_ghosts.gd`:
   nothing passes through solids, every goal reachable, every hazard
   telegraphed, a draw-call and frame-time budget per level),
4. a feel card, for what only a person can judge.

Santtu plays for feel and fun, never to find bugs: if he finds one, the first
fix is the missing check.

### How the work is run

- `docs/BACKLOG.md` from day one, each item with acceptance criteria; no
  handover files.
- Skills for every recurring job (a level pass, a threat pass, a release, an
  art pass), so a request is one line and the steps are always the same.
- One session per backlog item; research and audits in subagents; two
  writers never on the same files.
- CI stays small (`docs/ci-budget.md`): picks on a PR, everything on a tag.
- Art from code where it can be: Blender driven by Python, preview renders
  reviewed as contact sheets like the shots here.

### Lessons from the 3D walk on the portfolio site

`cyanidesayonara/portfolio-site`, `/walk` (`src/scripts/walk/`, handover
`docs/3d-walk-handover.md`, specs in `docs/superpowers/specs/`): a 3D
walkable miniature of Badalona in Three.js and TypeScript, built 2026-11-21
to 2026-12-01. About 27,000 lines in 87 modules, 18 test files, a dozen
districts streamed in and out, quests, chases and bosses. It is, in effect,
PoLR 2's first prototype, and it already answers several of the hard parts
above. Read it before building anything.

**Proven, keep it:**
- **The rope works in 3D.** `leash.ts` ports this game's verlet rope to
  metres on the ground plane (68 px = 1 m, a 5 m leash, 120 Hz), and its
  tests were ported from this repo's. Two fixes made it feel right: each
  segment remembers which side of a thin pole it was on, so a sprint cannot
  pull the rope through it, and that lock relaxes above 1.35x stretch and
  during a whirl, so coils still slip off. The visible rope is one
  preallocated tube rewritten in place (`ropeTube.ts`): one draw call.
- **A camera that shows the leash.** `camera.ts` is pure, tested rules: it
  recentres behind the dog only while she runs away from it, never in a
  whirl, and the controls keep their yaw while a key is held. Circling a pole
  used to spin the view 794 degrees in 8 s; now 39. Anything between camera
  and dog dithers away (`fade.ts`), except the pair and the rope.
- **Layout as data.** `data/seafront.json` (zones, streets, blocks with
  heights and facade styles, landmarks, points of interest) drives geometry,
  colliders, the minimap and distant stand-ins from one source: the "one
  world registry" rule above, already working. Real positions come from
  OpenStreetMap, projected onto the game's axes and squeezed to about a
  quarter scale.
- **Draw calls held flat.** Static geometry goes straight into merged,
  vertex-coloured chunk buffers (`meshbuilder.ts DirectBuilder`), districts
  stream in within 80 m and out past 170 m under a 4 ms per-frame budget
  (`world.ts Streamer`), with plain stand-ins beyond; about 600 to 700 draw
  calls on desktop against a budget of 770.
- **Logic apart from looks, per feature.** Each chase, boss and set piece is
  a `*Logic.ts` state machine with its own test, beside a `*.ts` that draws
  it: the sim/presentation split, done feature by feature.
- **A test API on the live game.** `?walktest` adds a frame-time and
  draw-call readout and `window.__walk` (`key()`, `tick(frames)`,
  `teleport()`), so the game can be driven and asserted on headlessly, plus
  a CDP smoke check in CI.
- **Recorded CC0 sound effects** with credits and positional panning, beside
  the synthesized music (`public/audio/sfx/CREDITS.md`).

**What hurt, avoid it:**
- **Giant orchestrators again.** `game3d.ts` is 3,233 lines and `level.ts`
  2,103: the same shape as this game's `main.gd`. Start with the split, not
  after the pain.
- **Placement spread over constants.** Districts each had a local frame and
  an offset (`HILL_DX`, `MARINA_DX`, `RONDA_DZ`), and seams, clamps, minimap
  markers and pickups lived in different files, so moving the map to match
  the real town needed a prep step just to find every place a position was
  written, then five migration PRs. Plan the whole map from real data first,
  and keep every position in the layout data.
- **The rope has no height.** It lies in loops for a moment after a teleport,
  and a real fix needs simulated rope height. In 3D the rope should be 3D
  from the start (over a bench, round a raised kerb).
- **Budgets checked by hand.** Some wide views go over 770 draw calls; it
  was found by looking. Make the budget a test over a set of camera
  positions per district.
- **Throwaway harnesses.** The stress test (random input from many spots,
  checking for NaNs and leaving the bounds) was never saved. Save every
  harness as a tool.
- **Scenery that looks walkable but is not** (streets between new blocks,
  the C-31): a player reads it as a bug. Everything that looks walkable is,
  or is fenced.
- **Never tested on a phone.**

**Direction it suggests** (to confirm with Santtu, not decided):
- **A connected town, not a row of corridors.** The walk is one place made
  of districts with their own quests, a pipicà each, metro and train links,
  and goals grouped by area. PoLR 2 could be a few such towns or
  neighbourhoods rather than 55 separate walks.
- **Grounded set pieces.** In the walk Santtu turned bosses into everyday
  events: the Roman guardian into a school trip, the boat wake into a
  Llevant swell, the boars into a sow and her young you give a wide berth,
  the lane chases into a delivery rush, storm runoff, a trolley train and
  delivery riders. A different tone from this game's statue bosses.
- **Engine.** The walk shows that the web can carry it at about 700 draw
  calls; its handover says the plan is to move to Godot if the town
  outgrows the web. Deciding this early decides what carries over: GDScript
  sim from this game, or TypeScript from the walk.
- **Real places, made-up businesses** (the walk's rule): public places and
  landmarks where they really are, shops and brands with parody names, and
  nothing that identifies Santtu's home.

### `TownMapV2` schema alignment (`portfolio-site`, 2026-12-01)

`portfolio-site` locked in a Godot-portable JSON map schema (`TownMapV2` in
`docs/superpowers/specs/2026-12-01-walk-v2-map-rework.md` and
`src/scripts/walk/v2/schema.ts`), so PoLR 2 in Godot 4 can consume the same
town data or mirror it 1:1:

- **Coordinate frame and scale (~1.6x over v1, ~960 m x 740 m):** metres,
  `+Y` up, sea toward `-Z`, inland toward `+Z`, southwest (Barcelona) `+X`,
  northeast (Montgat) `-X`. Single world coordinate system across all
  districts (no per-district `DX`/`DZ` offsets).
- **Free city-wide walking:** no corridor clamps; walkers move freely across
  streets, sidewalks, plazas, parks and beaches, bounded only by building and
  furniture colliders, explicit linear `barriers` (`rail_fence`, `guardrail`,
  `canal_wall`, `retaining_wall`, `perimeter`) and water depth. Urban
  `parcels` with `walkAround: true` keep at least 1.5 m clearance on all four
  sides so the dog and human can circle any building.
- **Cross-section and street widths:** two-lane `roads` have a 6.5 m
  carriageway, 2.5 to 3.0 m sidewalks on both sides and a 0.14 m curb
  step-up, generated from road polylines (`carriagewayWidth`, `sidewalkLeft`,
  `sidewalkRight`, `curbHeight`, `crosswalks`). Streets and sidewalks run on
  both sides of the fenced R1 railway, linked by `crossings` (`underpass`,
  `footbridge`, `bridge`, `stairs`, `ramp`) with `waypoints` for human-AI
  routing.
- **Schema primitives:** `MapManifestV2` (`version: 2`, `units: "meters"`,
  `worldBounds`, `seaLevel`, `groundY`, `tracks`, `districtRefs`) and
  `DistrictV2` (`id`, `label`, `bounds`, `resident?`, `surfaces`, `roads`,
  `parcels`, `barriers`, `crossings`, `anchors`, `heightfield?`). Gameplay
  and UI hooks bind to named `anchors` (`poi`, `pipica`, `metro`, `station`,
  `booth`, `quest`, `spawn`, `fountain`, `home`) rather than hard-coded
  coordinates.
- **Naming and privacy:** public places and landmarks use real names; shops,
  restaurants, hotels and brands use parody names only; the hilltop Home is a
  generic door with no identifying street or house details.

### Milestones

0. **Groundwork inside PoLR 1, now.** The world registry and the sim/draw
   separation, as behaviour-preserving refactors proven by the behaviour
   snapshot. This also fixes PoLR 1's threats-through-solids class of bug at
   its root, so it is worth doing for this game alone.
1. **Learn from the walk** (a day or two): play `/walk` with PoLR 2 in mind,
   list what is fun and what is not, and settle the engine. The 3D rope and
   the follow camera are already answered there, so the camera prototype
   this plan first called for is mostly done.
2. **Vertical slice** (a few weeks): one district with a chase, finished art
   quality, scenario tests, audits and budgets in place, built to the
   architecture rules above.
3. **Decide** with the slice in hand: go, rescope, or a 2D sequel instead.
4. **Production** in seasons of levels, each shipped like a PoLR 1 release.

### Decisions for Santtu

- Is it still the 3D corridor game above, or the connected town the
  portfolio walk became, or something else (a 2D sequel; co-op first)?
- **Engine: decided, Godot 4** (Santtu, 2026-12-01). Windows and the Store
  first, heavier 3D than the walk, and this game's sim, tools, tests and
  release pipeline carry over. The walk's lessons and layout data carry
  over; its TypeScript is rewritten, not reused. A web build is optional.
- Tone: this game's cartoon statue bosses, the walk's everyday events, or a
  mix?
- Scope: how many walks, and which carry over from PoLR 1?
- Co-op: local couch co-op only, or online too (online is a large extra)?
- Platforms and price: Windows and Store first, Steam; web optional?
- Distribution and monetization options:
  - **Paid, ad-free:** Microsoft Store (already live for PoLR 1) and Steam
    (Next Fest demo and GIF-first trailer). Fits the current "no ads, no
    in-app purchases" rule directly.
  - **HTML5 portals (CrazyGames, Poki):** high player volume and revenue share
    for PoLR 1's WebGL build, but both require integrating their JS SDK
    (`gameplayStart`/`gameplayStop` and midroll/rewarded ad breaks) - only
    viable if we ship an ad-supported portal-only build while keeping itch,
    Store and Steam ad-free.
  - **Roblox:** strong earning potential for a 3D physics-comedy multiplayer
    dog-walking game (Robux gamepasses, cosmetics and engagement payouts),
    but requires building natively in Roblox Studio and Luau rather than
    porting Godot/GDScript - a separate 3D spin-off or PoLR 2 track.
- When: after PoLR 1's 1.8 and 2.0, or the camera prototype alongside?
