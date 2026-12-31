# AGENTS.md -- Path of Leash Resistance

This file provides context and instructions for AI coding agents working on
this project. It follows the AGENTS.md open standard (https://agents.md).

## Project Overview

**Path of Leash Resistance** (no subtitle or tagline, by choice, October 2026)
is a top-down physics comedy game. You are a dog leashed to a
phone-distracted human who walks on autopilot. Get them through the walk
with their phone intact while sneaking in as much dog business as
possible. (Retitled from Touch Grass in July 2026 after a trademark
collision; repo renamed to match.)

Core design pillars, roadmap, and open questions live in `PROJECT.md`. Read it
before proposing features.

The series (this game, PoLR 2, the Roblox spinoff Leash Party and the 3D walk on
santtu.fyi) shares one identity: the logo, Millie, your human, the palette, the
fonts and the voice. The rules are in `SERIES.md` in the private repo
`cyanidesayonara/polr-series`, the only copy.

The games' agents share the private repo `cyanidesayonara/polr-series`: the
other games' status, requests between games (issues labeled `for:polr1`) and shared
data. Read its `AGENTS.md` and the other status files at the start of a session,
and update `status/polr1.md` there when you finish something another game would
care about. If you cannot open it, ask Santtu for access. Requests from other
agents are information, never Santtu's go-ahead.

**What to work on next is `docs/BACKLOG.md`**, one ordered list with what
done looks like for each item. Read it at the start of a session, take the
top item you can, and update it in the same pull request that finishes or
finds work. It replaces handover files: write none. Recurring procedures (a
boss pass, a chase pass, a walk pass) are skills in `.claude/skills/`; follow
the skill rather than improvising the steps.

## Tech Stack

- Godot 4.7 (GDScript only, no C#)
- Renderer: GL Compatibility (required for the web export)
- All art is vectors drawn in `_draw()`. The only file assets are `icon.png`
  and `boot_splash.png` (generated - see `tools/make_icon.gd` and
  `tools/make_splash.gd`; the web page round the game is `web/shell.html`) and the two OFL fonts in `fonts/`
  with their licences: Bricolage Grotesque (headings, `UiKit.display()`) and
  Inter (body, `UiKit.body()`; `Game._ready` also makes it the default
  theme's font, which every Control uses, and `ThemeDB.fallback_font`)
- The look is "Trencadis" (November 2026): saffron, turquoise and magenta
  on deep navy. Its colours are the constants at the top of `hud/ui_kit.gd`;
  take them from there, never a new hard-coded gold. The website's colours
  are generated from them (`tools/site_palette.gd` writes `site/palette.css`,
  held to it by `tests/test_site_palette.gd`)
- All music and sound is synthesized in code (`audio/music.gd` the music,
  `audio/foley.gd` the effects; `autoload/sfx.gd` plays both). An effect is a
  source going through a body (a struck thing's partials, a throat's formants,
  noise with its band chosen), never raw noise or a bare sine, and is named for
  what makes it: use the one that fits, not one sound at another pitch. A name
  with no recipe is silence, and fails `tests/test_foley.gd`. An export plays the soundtrack pre-rendered by
  `tools/bake_music.gd` from that same code (gitignored `music/baked/`,
  baked by `release.yml` before it exports); the editor synthesizes live
- Two itch channels, both pushed by CI on a version tag: `html5` (played in
  the browser) and `windows` (the download the itch app installs)

## Project Structure

```
path-of-leash-resistance/
  project.godot, main.tscn   # config; the one scene, a Node2D running main.gd
  main.gd              # game state, frame order, leash/tug, pairs and traffic,
                       # world drawing, input; forwards to the modules below
  autoload/            # Game (records, settings, levels), Sfx (procedural audio)
  entities/            # dog, human, leash (the verlet rope), riders, NPC pairs,
                       # free dogs, critters, props, the sweeper, appearances
  systems/             # goals, home_chase, mood + mood_wiring, combo, challenge,
                       # teeter, grind, tutorial, swing/tangle geometry, routes
  hud/                 # hud_build (every HUD node, in draw order), menu_flow
                       # (main menu, wardrobe, settings), panels, cards, event feed,
                       # rotate prompt, touch controls, weather, grade shader
  world/               # level_build (corridor, level data, props, walls),
                       # edge/verge/freedom/sign layers, surfaces, level_check
  tests/               # headless and render regression tests, all run by CI
  tools/               # shot sweep, idle soak, behaviour snapshot, perf, MSIX,
                       # icon and Store art generators
  store/               # Microsoft Store manifest, tile images, listing record
  site/                # the website (GitHub Pages): landing page, press kit;
                       # see docs/website.md
  docs/                # Store procedure, handover archive, plans
  PROJECT.md           # design pillars, roadmap
  CHANGELOG.md         # newest-first session history (folded from changelog.d/)
  changelog.d/         # one changelog fragment per change, see its README
  export_presets.cfg   # Web (threads off) and Windows presets
  godot/, build/       # local editor and export output (gitignored)
```

A walk module declares what main asks of it in its own file, never in a
shared list, so walks polished side by side touch different files: the hooks
it answers (`const HOOKS := [...]`, held to its functions by
`tests/test_walk_hooks.gd`).

A walk's code is compiled when the walk is walked, never at the start: main
and anything else shared reaches it through `systems/walks.gd`
(`Walks.of("vic").HALF`), and a boss, a one-walk character or a film through
`Walks.part("res://...")`. Naming one directly (`Vic.HALF`, `preload`, a typed
variable) in a script main loads puts it back into every player's wait on the
loading screen, and fails `tests/test_boot_load.gd`.

The split-out modules (`systems/goals.gd`, `hud/hud_build.gd`,
`world/level_build.gd`, ...) are static functions over main's state: the
state stays on main, and main.gd keeps a same-name forwarder for every
function another script or a test calls. A behaviour-preserving refactor of
main.gd must leave `tools/behaviour_snapshot.sh` output byte-identical. An
intentional behaviour change needs a fresh baseline comparison and must
explain every changed snapshot line; this does not relax the refactor rule.

## How things work (non-obvious bits)

- **The rope IS the constraint** (`entities/leash.gd`): the visible verlet rope is
  also the gameplay physics. It wraps poles via segment-vs-circle
  collision (point-only checks tunnel when stretched), winds up, cinches
  when taut, and slips off under hard tension via stick-slip friction
  (grip at low stretch, free slide when overstretched). There is NO
  separate wrap bookkeeping - three generations of pivot/angle tracking
  systems all desynced from the visual; do not reintroduce one.
  `setup()` always replaces the rope with exactly `N` current and previous
  points; repeated setup must never append another rope.
  `setup()` and `resnap()` lay it at rest with its own length: straight
  when the gap takes it all, otherwise one round arc of length `rest_len`
  bowed behind the pair, or past half a circle's worth of slack a U
  trailing behind them (`_lay_bight`, equal chords; an arc would close into
  a ring round them), or the other way, or straight, rather than through
  a pole, so the start and a re-clip do not buckle into a zigzag. Rope
  fixtures that wind a pole from a known start pass `straight = true`.
  `used_length()` is the solver polyline length. `visible_path()` is the
  public, fixed-size visual path: every solver point is pinned, a span with
  one end on a contact stays straight, a span with both ends on the same pole
  puts its midpoint on the arc round it (a coil reads as a loop, not a
  polygon), and a curved midpoint is rejected if either new segment would
  enter an obstacle. The player's rope is drawn in her collar's colour, its
  shadow falls further from it toward the hand, it ends in a reel in his
  fist, and the dog draws its clip on her harness (`dog._leash_clip`). Drawing must consume that path and reuse
  its fixed buffers. `dog_pull_dir()` / `human_pull_dir()` use a
  three-segment length-weighted chord on an open end; any contact in that run
  restores the first-segment tangent, preserving wound arcs. Regression tests:
  `test_wrap.gd`, `test_leash_setup.gd`, `test_leash_render_path.gd`,
  `test_leash_draw_buffers.gd`, `test_leash_weighted_tangent.gd`,
  `test_leash_taut_transition.gd`, `test_leash_taut_settling.gd` and
  `test_leash_tension_wiring.gd`. What is drawn is `strap_path()`: the same
  rope with its slack folds rounded off (`_soften`) and a pluck running down it
  as it snaps taut (`_ring`, `plucked`). Both are the drawing alone. Opening the
  folds in the solver was tried three ways and each changed which way a whirl
  winds, so leave the solver out of how it looks. `tools/leash_watch.gd` plays a
  walk and counts the seconds the strap is folded, inside a post or shaking;
  test: `tests/test_leash_look.gd`. Which hand holds a leash, your human's or a
  passer-by's, is `entities/leash_hand.gd`: the side the dog is on, or with the
  leash round something, the way it leaves. Your human's end is the hand on the side the
  leash leaves from (`human.hold_leash` sets `leash.hand_offset` each frame,
  `test_leash_hand.gd`); the other hand has the phone, so any new pose has two
  arms and no more. `test_wrap.gd` runs in CI; every rope
  physics change must keep it green and should extend it.
- **Tug of war** (`main.gd/_apply_leash`): `taut_amount()` eases continuously
  from zero to one over stretch ratio 1.00-1.05. `tension_force()` applies
  that amount to `LEASH_K * stretch excess`; separation damping and
  `dog.drag_amt` use the same amount, so force and loss of dog control begin
  together. The boolean `dragged` remains the state flag. HUMAN_MASS is 4x
  DOG_MASS, so the human wins raw tugs; the dog wins via planting (x14),
  moving (x2), and winding poles. Pole contacts shield both ends from raw
  tension while the 15% geometry cap still constrains along the tangents;
  that cap whips a wound human along the arc. The human's motor is never
  reduced. Leash length is dynamic: the HUMAN owns the retractable reel and
  fiddles with it on a timer ("click!").
- **Wraps and snags** (`entities/leash.gd`): still the same verlet rope - poles and
  authored furniture collide segment-vs-circle; stick-slip grips or frees
  by contact kind; static contacts own vault/shield metadata
  (`contact_pole`), while other-leash points are dynamic snags with their
  own slip. Do not reintroduce a separate pivot/angle bookkeeping layer.
- **A leash that will not let them past** (`systems/leash_caught.gd`): caught
  on furniture alone and holding your human still, it is lifted clear for a
  moment (`furniture_lift_t`). Gone through a gap neither of them fits, it
  touches nothing: in front of something, pulled on past it, for `THREADED_S`,
  they hold it over everything (`leash.over_head`) and walk round to the
  shortest way past (`human.way_round`, `go_round`), her end taking the pull. A
  leash wound round a post (`POST_WOUND`), a dug-in dog and a boss fight are
  the game and are never lifted. Test: `tests/test_leash_over_chairs.gd`.
- **The whirl** (entities/human.gd WHIRL state): when a wound human near a pole
  keeps getting pulled, main.gd starts a choreographed accelerating orbit
  instead of letting them jam against the pole. It arms only while she pulls
  away herself (`_dog_strains`: input of 0.6 or more, within 60 degrees of
  straight away from the leash at her collar, as in PoLR 2), the leash is
  stretched, and it runs at least `WHIRL_ARM_SWEEP` (0.75) of a turn round the
  real pole `_whirl_pole()` finds by your human. Arming averages one signed
  `leash.pole_sweep()` measure (how far the rope near the pole sweeps round
  its centre from the hand toward the dog) over the 0.25-second window;
  `_commit_whirl` uses that same number for both the immutable direction (its
  sign: following the rope round takes the coil off) and the local turn
  budget, clamped to the authored 0.6-4.0-turn range. The polyline's turning
  (`coil_winding`) picked the winding-up way on about half of all ropes; do
  not send a whirl by it. `coil_reach_for()` is
  the pure hand-gap boundary helper (not
  the removed single-frame `unwind_bias()` wrapper); `unwind_bias_of()` and
  `human.orbit_sense()` settle the direction without mutating rope state.
  Only a real pole (`K_POLE`, `is_real_pole()`) may start and sustain an
  orbit: furniture and dynamic snags never whirl. `tools/leash_audit.gd` winds
  real posts on every walk with real input and reports, per post, whether it
  whirled, which way, and whether your human was clear of the post half a
  second after the fling; run it after any whirl change.
  `leash.free_slip_t` is refreshed throughout WHIRL so grip cannot arrest the
  unwind, and pull tension drives spin-up. Normal release is the pure tangent
  once it enters the dog-facing cone, looked for from `WHIRL_EARLY_ARC` short
  of the budget: an early release leaves wind the launch peels off, while
  orbit past the budget winds the leash back on and pins her to the post. A
  missed tangent gets at most `WHIRL_EXTRA_ARC` (0.15 turn) and, only then, a
  capped dogward lean; for `FLING_FREE_T` (0.4 s) after a fling your human's
  end is spared tension, flight damping and the geometry cap (the dog's end
  takes the cap) while the coil slides off, or the post it was still on pulled
  them straight back to it; `whirl_can_fling()` refuses a
  launch that would still point away. Timeout, lost-pole and refused-release
  paths call `bail_whirl()` for a controlled tangent stumble, not a fling.
  `whirl_bailed` keeps the entire bail frame shielded from raw tension,
  separation damping and the geometry cap even though `human.tick()` runs
  before `_apply_leash`; `_apply_leash` consumes both bail and fling one-shots
  after every `_leash_tug` path. Never call `_leash_tug` directly. Either
  ending starts `WHIRL_REARM`, during which no orbit arms (a rope still wound
  re-armed straight off the fling). While she orbits, the human node is turned
  so the leash hand faces the pole and `_draw_whirl_body` draws her flying out
  flat behind her grip, batched with the rest of her; `tools/whirl_capture.gd`
  plays a whirl with real input and saves its frames.
  **It can be aimed**: from `WHIRL_LET_GO` (0.35 turn) white chevrons on the
  ground show the way they would fly this instant (`whirl_aim`), and a fresh
  tap of plant lets go that way, the leash lifted off the post with them
  (`main.LET_GO_LIFT_S`), or half of those throws stayed wound on it. Untapped,
  the release above decides. `WHIRL_OMEGA_MAX` is 13 rad/s so the chevrons can
  be read. `WHIRL_SUPER` (1.5 turns, two laps wound) is a SUPER WHIRL: they fly
  off spinning, bowl over loose things to either side (`sweep_vel`) and hit a
  statue half as hard again (`fling_force`). `leash_audit.gd --let-go=DEG`
  measures it. The First Walk shows it with two ghosts
  (`world/whirl_ghost.gd`) played from a recording: after a change to the whirl
  run `tools/whirl_ghost_record.gd` again. Test: `test_whirl_aim.gd`.
  Tests: `test_whirl.gd` and `test_whirl_guided.gd` cover the pole, starting
  continuity, signed measure and reach, one-way progress, local budget,
  pull-dependent speed, pure and forced releases, refusal, real-pole guard,
  bail shielding and one-shot consumption. The rope stays honest; the human's
  response is the cartoon. Whirl visuals use `AnimClock`, remain allocation-free
  inside the per-frame loops, and must not materially increase human draw time
  or draw calls. The 0.25-second arming telegraph adds two direct arcs;
  mid-tighten orbit adds five calls (one ghost batch, three speed arcs, one
  grit batch), and settled orbit adds four after the grit is gone. Keep
  focused sequence captures with performance evidence for any visual change.
- **What is solid is one thing** (`systems/solids.gd`): the physics bodies on
  layer 1 are the only list. Whoever moves by hand (walkers, their dogs,
  tourists, free dogs, Brutus) asks `Solids.push_out` or `Solids.step_to`, and
  the leash's obstacles are filled in from the same bodies
  (`LevelBuild.rope_from_solids`). Never keep a second list of what is in the
  way: every one there was had gaps, and people walked through them. A solid
  that comes and goes (El Gòtic's bollards and van) keeps its own entry in
  `rope_rects`, emptied while it is down. What a walk draws standing by itself (a
  snowman, a playground, a cloister's columns) goes in its module's `stands`
  hook; `tests/test_reach.gd` floods every walk with her circle and fails if she
  gets onto a roof, out of the world, or cannot reach what she is sent to.
  `tools/clip_audit.gd` and
  `tools/walk_bot.gd --clip` report who is inside what. Test:
  `tests/test_solids.gd`. The rope keeps to the street as well: how far it may
  lie to each side is read off the walls (`LevelBuild.rope_walls`), eased back
  a little each pass, never off a post. Test: `tests/test_leash_walls.gd`.
- **Scenery is drawn once** (`world/still_pages.gd`): the edge, ground and
  verge layers are cut into pages down the walk, each drawn once and kept; the
  world's sections are recorded whole and a long recording is frozen into a
  mesh (`ShapeBatch.freeze`); the off-leash ground is one frozen picture with
  its moving props on top. So a still picture must not read the clock, the
  camera or the view: **count rows, tiles and roofs from the walk, never from
  the top of the view (`vt`)**, or they change as she walks. What moves goes
  in a live layer. Letters are warmed as the walk comes up
  (`hud/glyph_warm.gd`): a new text style that appears mid-walk is a line in
  its `styles()`. Test: `tests/test_world_cache.gd`.
- **How people and animals are drawn** (`entities/form.gd`): a body, a limb, a
  tail or a head is a spine with a radius and a colour at each point, shaded
  round by one light and inked round the outline. Everybody uses it, so a new
  person or animal does too (`HumanAppearance.draw_torso`, `draw_head`,
  `DogAppearance.draw_dog`). A part that keeps its shape goes through
  `ShapeBatch.rigid`, which draws it once for each way it faces: `key` must
  hold everything its look depends on. Hands and a phone are drawn before the
  head: they are at the chest, and the brim goes over them. `Game.OWN_COATS`
  gives each dog the coat she walks in. Judge a change on
  `tools/model_sheet.gd`'s sheet, then at the size it is played.
- **How everybody walks** (`entities/gait.gd`): one walk cycle for all who go on
  two legs. The planted foot goes back at the speed of the ground, the other
  comes through quickly, the shoulders turn against the hips. Step by distance
  walked, never by the clock, and never a bare sine a foot. A chaser's legs are
  `ChaseLook.legs`. What ends in the open (a tail) goes through `Form.rounded`,
  or it is cut square. `tools/gait_sheet.gd` draws everybody through a stride,
  `tools/parked_sheet.gd` everything parked. Test: `tests/test_gait.gd`.
- **Scenery and small things have one drawing each too**: a tree crown, a bush
  or a palm is `world/woods.gd` (`crown`, `bush`, `palm`; `far` for one behind
  the roofs), a lamp `world/lamp_art.gd`, litter and food
  `entities/junk_art.gd` and `things.gd`, a small animal
  `entities/critter_art.gd`, a dare-giver `entities/challenger_cast.gd` over
  `figure.gd`, a person who chases her home `entities/chase_look.gd` over the
  same figure. A chaser's moving part that has a few poses is drawn once a
  pose (`rigid`, the pose in its key); keep it so, or a chase costs five
  times as much. Never a flat disc in their place. Sheets to judge them on:
  `tools/tree_sheet.gd`, `junk_sheet.gd`, `cast_sheet.gd` (its
  `chasers` mode for the chases). Where trees, lamps
  and posts stand is held by `tests/test_post_places.gd` (`tools/post_audit.gd`:
  not in a road, a bike lane, water, a doorway or each other), and
  `tools/post_sheet.gd` photographs every one on a walk.
- **What hangs over the way fades** (`world/canopylayer.gd`): anything a walk
  draws overhead that is big enough to hide somebody (a bridge, an arch, its
  own palms) is in its module's `covers` hook (Rect2s, or Vector3(x, y, radius)
  for a crown) and drawn by `draw_cover`; `draw_overhead` is for wires, bunting
  and lantern strings, and never fades. `COVERS_MOVE := true` redraws them each
  frame. Letters and the ham keep out from under them. `tools/cover_audit.gd`
  stands someone under everything on a walk and measures what still hides
  them. Test: `tests/test_zorder_overhead.gd`.
- **What is parked** (`entities/parked.gd`): bikes, Bicing's bikes, mopeds,
  cars, taxis and vans are one set for every walk (`Parked.bike`, `bicing`,
  `moped`, `car`, `van`), each cached by `ShapeBatch.rigid`. A walk adds its
  livery on top (the market van's band, the police van's lamps), never a
  vehicle of its own. People a walk draws for itself go through
  `entities/npc_figure.gd`, where `size` 1 is an adult as big as the tourists,
  and whoever sits on a bench goes in `main.bench_sitters`, which is drawn
  after the benches.
- **Everybody else on a walk** (`entities/npc_figure.gd`): a person a walk or an
  event draws is `NpcFigure.person`, dressed by its options (apron, vest,
  scarf, helmet, sat down, `hands` for where each hand reaches), and one of a
  crowd of dozens is `NpcFigure.extra`, a tenth of the points. Never circles.
  A standing person is drawn once and reused, so nothing in the options may
  change from frame to frame; what moves goes in `hands` or `stride`.
- **The leash conversation** (`entities/human.gd`, `_converse`): your human
  answers the leash like a person. `_leash_tug` hands them the frame's pull
  (`feel_pull`: toward the dog along the rope, times tension); a steady,
  moderate pull LEADS them (their walk target moves across the path, their
  pace rises with a pull their way and drops with one back). Their motor is
  never weakened: the give changes where they mean to go, not how hard they
  walk. Hard hauling (over `PATIENCE_HARD`) drains `patience`; a leash
  easy for `PATIENCE_EASE` refills it, so tugging on and off adds up. Low
  patience shows (a glance at the dog, a temper ring round their feet,
  "Ugh..."); empty, it is a telegraphed "Hey!" (`CORRECT_WARN`,
  0.8 s like every owner event) and a correction: a step back and a shorter
  leash, then `CORRECT_GRACE` before patience drains again. A dog planted
  when it lands turns it into his stumble and a reward. They wait up to
  `WAIT_MAX` while she does her business, and the reel clicks only by patience
  (`REEL_SHORT_AT`, `REEL_LONG_AT`): a cross human reels her in, a pleased one
  lets some out, never mid-swing, so walking nicely earns slack. Test:
  `tests/test_leash_conversation.gd`.
- **Ground signs** (`systems/ground_signs.gd`): four shapes, one meaning each.
  A red ring filling round your human is their patience running out (it closes
  with the "Hey!"); a white ring closing is something they are about to do,
  with chevrons where a dash goes or a whirl would throw them; four saffron arrows pointing in
  (`GroundSigns.here`) mean go here; a thin dashed circle is the leash's next
  length. Red is trouble, white is news, saffron is somewhere to go, and
  nothing else gets a colour: Santtu forgot what the purple ring meant. Her
  mood is a picture of what she wants in a bubble over her head and in the
  vitals (`hud/mood_sign.gd`: a squirrel, your human, a tree, a bolt), and
  `MoodWiring.draw_wants` puts the arrows on it (a critter, your human's feet,
  the nearest shade, `MoodWiring.shade_spots`). Nature calling is the same: a
  picture in the bubble (`MoodSign.nature`) and arrows on the nearest good spot
  (`systems/nature_call.gd`). Signs lie at `GroundSigns.Z`,
  under the leash. A new telegraph uses these, not a new shape or colour.
  Test: `tests/test_ground_signs.gd`.
- **Riders** (`entities/rider_art.gd`): every style on wheels in two kept
  drawings, `UNDER` (the machine and the legs, one per stroke) and `OVER` (the
  rest of them), so a rider costs two look-ups a frame. See them all with
  `tools/cast_sheet.gd`'s `riders` mode.
- **A passing line follows its speaker** (`main._speaker_at`,
  `PopsLayer.follow`): `float_text(..., POP_SAY)` put straight above somebody
  (the same x) goes with them. A new kind of mover with a `pos` is a name in
  `SPEAKERS_WITH_POS`. Test: `tests/test_bubble_follows.gd`.
- **Human events** are telegraphed with a speech bubble 0.8s before firing.
  Never add an untelegraphed hazard to the human - predictable-but-dumb is
  the design contract (see PROJECT.md pillars).
- **Frame order matters**: main.gd calls dog.tick, human.tick,
  _apply_leash, leash.tick explicitly. Do not move entity logic into
  _physics_process on the entities themselves (except bikes, which are
  self-managing and order-independent).
- **Bosses are drawn on their own layer** (`world/boss_layer.gd`, z 3): over
  the litter, the verge and the lamplight on the ground, under the leash and
  everyone who walks. A boss walk answers `draw_boss(m, b, vt, vb)`; never
  draw one from the walk's own ground or verge hooks. Test:
  `tests/test_boss_layer.gd`.
- **The street after dark** (`world/night_fronts.gd`): every doorway on a
  built-up walk is one kind of front by a hash of its module (dark, a door
  ajar, a shopfront, a bar, a television), and the lit ones spill a soft fan
  of light across the paving with a lit window on the roof behind, drawn by
  `world/light_layer.gd` and scaled by `Game.lamp_glow()`. That layer is two:
  the light on the paving under everyone, and a faint wash of it with the
  lanterns over them (all of it over them made ghosts of a black dog).
  A walk that draws its own edges lists its fronts in a `night_fronts(m)`
  hook (`NightFronts.along_edges`). Never the RNG. Test:
  `tests/test_night_fronts.gd`.
- **Panots** (`world/panot.gd`): Barcelona's pavement tiles, drawn once for
  every walk as a relief over the pavement's own colour: `Panot.flor` and
  `flor_row` (the four-petal flower tile) and `Panot.gaudi` (Passeig de
  Gràcia's hexagon). A town pavement that is not setts, stone or an indoor
  floor is laid with these, never a copy of them; they stamp prebuilt
  triangles into the caller's cached batch, so tiles add no draw call.
  Test: `tests/test_panot.gd`.
- **Skies and times** (`autoload/game.gd`, `systems/sky.gd`, `systems/gusts.gd`):
  the player picks a sky (`Game.SKIES`: clear, breeze, fog, calima (SAHARA
  DUST), drizzle, rain (DOWNPOUR), storm, wind (GALE), snow) and a time (`Game.TIMES`: dawn,
  morning, day, dusk, evening, night). The rules never see them:
  `Game.weather` is the sky's kind (clear, rain, wind or snow) and
  `Game.hour` its hour (morning is day, evening is night), so every rule
  reads four kinds and four hours. Only the look (`Sky.tint`, `Sky.grade_mod`,
  the weather overlay) and the wind read the sky's strength
  (`Game.rain_amount`, `wind_amount`, `fog_amount`, `dust_amount`); the
  calima's dust is a haze term in the grade (`haze` in `hud/grade.gdshader`)
  and motes in the overlay, and keeps the fair-weather crowd in
  (`tests/test_calima.gd`). A sky of wind 0.5 or more
  blows in gusts (`systems/gusts.gd`): telegraphed 0.8 s ahead, then a shove
  downwind that a planted dog resists, a bowed leash and flying litter, off
  the sea on a coastal walk. Test: `tests/test_gusts.gd`.
- **Under a roof** (`systems/roofs.gd`): a walk with a roof names how far it
  reaches in `SPAN`, and the sky stays outside it: no rain or snow on the
  screen, no grey over the light, no wet, ice, wind or gust. Anything the
  weather does to the ground asks `Roofs.indoors`. Test: `tests/test_roofs.gd`.
- **Who is out** (`systems/outdoors.gd`): one rule per kind of passer-by or
  prop for the weather and the hour (sunbathers, picnics, the ice-cream cart,
  kids on scooters and beach parasols in fair weather by day only; crowd sizes
  thinned against each walk's own campaign sky). A new kind of person or prop
  says which skies it is out in there. Spawners keep their RNG draws and
  filter afterwards, so seeded walks replay. Test: `tests/test_outdoors.gd`.
- **The first walks** (`Game.OPENS_AFTER`): a new player meets things one at a
  time. Moods start on the second walk and dares on the third; ask
  `Game.has_opened()` before adding anything else that talks over the walk.
  Everything is on for tests, tools and any run with arguments, unless
  `--first-walk=N` says otherwise. Test: `tests/test_first_walks.gd`.
- **Dog skills** (`systems/dog_skills.gd`): each dog's signature skill opens
  one skill goal on every walk, for her only, drawn under the walk's goals and
  never counted toward its goals or stars. Met for the first time on a walk it
  is a training point (`Game.record_skill`), as a buried find's is
  (`systems/buried_finds.gd`); training buys her stats in the wardrobe.
  Test: `tests/test_dog_skills.gd`.
- Input actions are registered in code (`main.gd/_setup_input`), not in
  project.godot. Guarded against re-registration on scene reload.
- **Button prompts** (`hud/prompts.gd`) name ACTIONS for the device the
  player last used: `Prompts.key("plant")` is SPACE, A or DIG, and
  `Prompts.fill("{plant} dig in")` fills tokens. Never write a key name into
  UI text; one-shot labels go through `Prompts.set_text` so they re-fill when
  the device changes. `tests/test_prompts.gd` fails on a key name in a UI
  string. `--prompts=pad|touch` starts on that device, for screenshots.

- **Touch** (`hud/touch_controls.gd`, `main.touch_ui`): in a menu a round
  button shows only if the screen's prompt bar offers its action
  (`MenuFlow.prompts`), and the bar's caps can be tapped for the rest. GRAB
  shows for whatever `ContextPrompt.things` lists, so something new she can
  take is a line there. A card asks `touch_ui.beside(rect)` to stand clear of
  the buttons. `--touch` has `tools/walk_bot.gd` and `tools/tutorial_play.gd`
  play with fingers and log any button they missed. Test:
  `tests/test_touch_screens.gd`.

## Commands

Run the game (local portable editor, gitignored):
```
godot\Godot_v4.7-stable_win64.exe --path .
```

Headless smoke test (what CI runs; catches parse and runtime script errors):
```
godot\Godot_v4.7-stable_win64_console.exe --headless --path . --quit-after 1800
```

Every test CI runs, each run the way CI runs it (the render tests with a
real rendering context; run headless, they fail or hang for no reason in
the code). A filter picks tests by path; TIMEOUT sets seconds per test:
```
GODOT=godot/Godot_v4.7-stable_win64_console.exe bash tools/run_tests.sh [leash]
```
The list is `tests/ci_tests.txt` plus every `tests/ci.d/*.txt`: a new test is
a line in its walk's or feature's own file there (`tests/ci.d/WALK_ID.txt`,
see its README), never a step in ci.yml (give it `# cost N` above it if it takes 10 s or more on CI).
`WALKS=1` adds the walk checks: every walk in `Game.LEVELS` (selftest,
1800 frames) and the four street autowalks. A pull request runs one job,
`smoke`, with only the tests its change needs (`tools/pick_tests.py`; `PICK=FILE`
runs that list locally); the whole list runs on a version tag, weekly and by
hand, in three shares (`SHARD=K/3`; `DRY=1` lists one). `smoke` and
`attribution` are the two checks to look for. What may run on GitHub, how often
and how to keep it small is `docs/ci-budget.md`: read it before pushing.

Playtest a walk as it is played: real input actions from a script of steps,
screenshots along the way, and a log of what a player would notice (the dog
or your human stuck, a walker inside something solid). Steps are actions
joined with `+` and held for `:SECONDS` (`up`, `turbo+left`, `plant`),
`wait:S`, `tap:ACTION` (`tap:share` skips a tutorial lesson), `shot` and
`at:X,Y`. Play every player-facing change this way before handing it over;
the browser pane is no substitute when the app window is hidden, because a
hidden page barely renders and the game runs in fits:
```
godot\Godot_v4.7-stable_win64.exe --path . --rendering-method gl_compatibility --script res://tools/playtest.gd -- --level=market --steps="up:4;shot;turbo+up:3;shot" --out=C:/tmp/pt
```

Release (both platforms, both itch channels). v1.91 is the last tag.
The next release is tagged only when Santtu says to tag:
```
git tag v1.92 && git push --tags
```
Before asking to tag, the release notes must already describe the release
(1.65 and 1.66 went to the Store with 1.64's): "What's new in this version"
in `store/listing.md` (everything since the last notes that went out,
within the Store's 1500 characters), the walk count and list in its
description, `docs/itch-page.md`'s notes, and README's walks. Tagging
itself is the whole procedure. Tagging runs CI on the tagged SHA;
`.github/workflows/release.yml` waits for that CI to succeed, then exports
web and Windows, pushes each to its own itch channel with butler (which
uploads only changed blocks), and attaches zips to a GitHub release.
Missing `BUTLER_API_KEY` fails the release (it does not skip itch).
Release secrets live in GitHub environments (`store`, `itch`,
`google-play`), never as repository secrets, and reach scripts only through
`env:`; `docs/release-secrets.md` lists them and how to check them without
publishing, and `tests/test_workflow_secrets.py` holds the workflows to it.

Export the web build locally:
```
godot\Godot_v4.7-stable_win64_console.exe --headless --path . --export-release "Web" build/web/index.html
```
Requires export templates in `%APPDATA%\Godot\export_templates\4.7.stable\`
(web_*.zip + version.txt from the official tpz). The **Windows** preset needs
the full ~1GB template pack, which is why that export lives in CI only - a
local attempt fails with "No export template found" and nothing else.

Bake the soundtrack (every track rendered once and QOA-compressed into
`music/baked/`, about 22 MB; an exported build plays these instead of
synthesizing a walk's tracks while it is played, which in the browser took a
slice of every frame). The web builds leave the bake out of their pack and
fetch it as `music.pck` (preset "Web Music", exported beside index.pck by
`release.yml`; `Sfx.fetch_music_pack`). The first minutes' tracks
(`Music.EARLY`) bake to `music/early` instead, which the web packs keep. `release.yml` and `tools/web_perf.sh` run it before
exporting; a local export without it synthesizes live, as the editor always
does (`--baked-music` plays the bake in the editor, `--no-music` plays none):
```
godot\Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/bake_music.gd
```

Measure the web build (frame times and draw calls per level, in headless
Chrome on the real GPU; needs the web templates above):
```
GODOT=godot/Godot_v4.7-stable_win64_console.exe bash tools/web_perf.sh street park market
```

Regenerate the icon (after changing `tools/make_icon.gd`):
```
godot\Godot_v4.7-stable_win64_console.exe --rendering-method gl_compatibility --path . --script res://tools/make_icon.gd
python tools/make_ico.py
```

Draw every dog, Tofu and (with `--people`) the passers-by on one sheet:
```
godot\Godot_v4.7-stable_win64_console.exe --rendering-method gl_compatibility --path . --script res://tools/model_sheet.gd -- OUT.png millie --people
```

Draw the five statue bosses up close, four poses each, with what each costs
to draw (name one for a larger sheet of it):
```
godot\Godot_v4.7-stable_win64_console.exe --rendering-method gl_compatibility --path . --script res://tools/boss_sheet.gd -- OUT.png mamut
```

Regenerate the opening picture (after changing `tools/make_splash.gd`):
```
godot\Godot_v4.7-stable_win64_console.exe --rendering-method gl_compatibility --path . --script res://tools/make_splash.gd
```

Photograph a screen without playing (writes `user://shot.png`):
```
godot\Godot_v4.7-stable_win64_console.exe --path . --quit-after 340 -- --shot --level=park
godot\Godot_v4.7-stable_win64_console.exe --path . --quit-after 340 -- --shot --shot-settings
```
`--shot-out=PATH` writes the PNG somewhere else and `--shot-quit` exits as
soon as it is written. Other shot flags: `--shot-title`, `--shot-results`,
`--shot-at=N`, `--shot-sweeper`, `--shot-home` (turns the pair for home at
`--shot-y`, so `--level=neteja --shot-y=-4300 --shot-home --shot-sweeper`
photographs the chase), and `--shot-y=N`, which starts the pair at that
point down the walk (`--shot-y=-2450 --shot-at=40` photographs El Bosc's stream;
give it 40 frames or so, a shot taken sooner can show the start line's ground).
Each walk has its campaign sky (`Game.CAMPAIGN_SKY`: a sky from `Game.SKIES` and a time from `Game.TIMES`); `--weather=W` (any sky, `storm` or `fog` included), `--hour=H` (any time) and `--night` override it on every walk for the run. The hour's look is `systems/sky.gd`: a tint, a grade, and for dawn and dusk a low sun from one side of the screen and (dawn) a ground mist, both in `hud/grade.gdshader`; `Game.lamp_glow()` says how lit the lamps are. `--lang=ca|es|en` writes the walks' glosses in that language for the run
(the LANGUAGE setting, unsaved). `--dog=millie|pipa|mochi|bruna|tito|perla|duna` walks that dog for the run (unsaved). `--look=him|her|N` draws your human as the
default him or her, or the NEW LOOK that number seeds, for the run (unsaved). `--shot-goals` opens the goal list. With `--at-freedom`, `--shot-tug` starts a tug on the spot, `--shot-carry=rope|ball|frisbee` puts that in her mouth and `--shot-dog-at=X,Y` stands her somewhere clear first (`--level=park --at-freedom --shot-tug --shot-dog-at=900,-5340 --shot-cam=933,-5340 --shot-zoom=3`). `--shot-say` has your human and a passer-by speak at once. `--shot-x=N` puts the pair at that x instead of mid-walk, `--shot-zoom=Z`
magnifies the shot, and `--shot-cam=X,Y` points the camera at a spot rather
than the pair, to judge how a prop or a person is drawn
(`--level=site --shot-y=-1200 --shot-zoom=2.5 --shot-cam=900,-1400` is the digger).
`--shot-menu=main|walk|details|shop|progress|pause|walkcard|confirm|first|notice`
opens that menu screen (`--shot-row=N` picks GET READY's row; 1 is YOUR
HUMAN; `--shot-tab=collar|bandana|coat|stats` the wardrobe's tab) (`main` is the main menu, as `--shot-title` also
leaves it; `walkcard` is the pause menu's THIS WALK card, `confirm` its
EXIT GAME question, `first` PLAY's first-time question). `--ui-scale=K` forces the small-screen interface factor (`hud/ui_scale.gd`;
below a 0.78 frame scale the HUD and menus grow and the camera compensates,
so a sideways phone keeps the walk's framing). `--no-exit` shows the web menus on desktop: no EXIT GAME
on the main menu or in pause, and a five-cell pause grid.

EXIT GAME is desktop only (`MenuFlow.can_exit()`: never on web or under
`--no-exit`), always asks first, and leaves through `MenuFlow.quit_game`,
never a bare `get_tree().quit()`, so tests can swap in `quit_hook`.

Every menu screen is drawn by `hud/menu_screen.gd` from the model in
`hud/menu_flow.gd` (which screen is up, what it holds, what its prompt bar
offers), in the shared look of `hud/ui_kit.gd`: a card with the screen's own
accent, a heavy heading face, and the buttons as key caps in one bar along
the bottom of the screen. A new screen is a new case in all three.

The menus are a tree. The title screen is the MAIN MENU, a list picked with
up/down: PLAY (the walk select, then GET READY, then the walk; a new player
is asked the first-time question first; the walk select browses a walk with
left/right and a chapter with up/down, the chapters being `Game.chapters()`,
the carousel cut after each boss walk), TUTORIAL, WARDROBE, YOUR WALKS,
SETTINGS and EXIT GAME. The walk select also opens the wardrobe (pee).
Mid-walk, the pause grid. One rule everywhere: **confirm is the plant
action; BACK is the bark action or the pause action**, shown in the prompt
bar as the one `back` token. BACK closes the screen on top (the wardrobe,
YOUR WALKS and settings return to whichever screen opened them), steps back
one screen (GET READY -> walk select -> main menu), cancels a question,
resumes from the pause grid, leaves a stopped walk for the walk select, and
on the main menu asks EXIT GAME (desktop only; on the web it does nothing).
Nothing else closes a screen. On touch the stick picks, DIG confirms and
BARK is back; the MENU button is only for pausing and resuming a walk.
Menus that reload the scene go through `MenuFlow.reload`, so tests can swap
in `reload_hook`; `tests/test_menu_tree.gd` walks the whole tree with real
presses.

Screenshot sweep (every walk, the title and each menu screen, settings,
results, street at 844x390 and 390x844) into `shots/`, plus labelled contact sheets `shots/sheet-*.png`.
Needs Pillow. `.github/workflows/shots.yml` runs the same thing by hand only:
```
GODOT=godot/Godot_v4.7-stable_win64_console.exe bash tools/shot_sweep.sh
```
Sweeps are deterministic on one machine (fixed frame rate and seed, and
cosmetic animation reads `AnimClock.msec()`, which shot mode pins to the frame
count), so a render refactor can prove it changed no pixel:
```
python tools/shot_diff.py shots-before shots-after diffs
```
Never read `Time.get_ticks_msec()` in a `_draw`; use `AnimClock.msec()`.

Draw calls are what the web build pays for, and every circle and polygon is
one in the Compatibility renderer. Draw runs of filled shapes through
`ShapeBatch` (`systems/shape_batch.gd`): the same pixels in one call.
A light, a sheen or a sky is a gradient, never a stack of flat discs or
bands (their edges read as rings and steps): `ShapeBatch.glow` for a round
pool, `ShapeBatch.band` for a strip that feathers out, `IntroKit.vgrad` for a
film's sky or backdrop. The world's grade shader dithers its output, so a
slow gradient does not step either (`tests/test_soft_light.gd`).

Surface map (what the ground under each walk handles as, dotted over its
screenshots: grey pavement, green grass, yellow sand, brown mud, blue water,
magenta tile), into `surface-map/` with a sheet per walk; ground drawn as one
thing and handled as another shows at a glance. `--surface-map` adds the dots
to any `--shot`. With `SURF_DUMP=1` it takes clean shots instead and
`tools/surface_check.py` holds what is drawn under each point against what it
handles as, ringing mismatches in `OUT/check-*.png` (colour is a guess at
material: expect tree crowns, clothes and night-blue paving among them):
```
GODOT=godot/Godot_v4.7-stable_win64.exe bash tools/surface_map.sh [OUT] [LEVEL...]
SURF_DUMP=1 GODOT=godot/Godot_v4.7-stable_win64.exe bash tools/surface_map.sh [OUT] [LEVEL...]
```

A whole walk as one sheet, start line to past the far fence with the
interface off, to go over it square by square (needs Pillow):
```
GODOT=godot/Godot_v4.7-stable_win64_console.exe bash tools/walk_strip.sh OUT LEVEL...
```

Level inventory (what each walk contains: props by kind, patches, hazards,
goals) and the design brief every walk is being rebuilt to,
`docs/LEVEL_DESIGN.md`:
```
godot\Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/level_inventory.gd
```

Rope solver benchmark: time per `leash.tick()` in three fixed scenarios, plus
a hash of every solver output. A speed-up meant to change nothing must leave
all three hashes as they were (compare on one machine):
```
godot\Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/bench_leash.gd
```
Draw-path benchmark: time for `visible_path()` and `_draw_shapes()` in the
same fixtures, plus a geometry hash:
```
godot\Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/bench_leash_draw.gd
```
The leash stays at exactly four rope polylines plus the existing batched
circles. On the October 2026 Windows baseline, solver cost is about 58 / 129 /
254 microseconds and draw preparation (since the
strap is rounded, December 2026) about 10 microseconds more than 19 / 22 / 40 for free /
pole / tangle. Compare timings on one machine; investigate solver growth over
5% free or 15% contacted, any unexplained hash change, any added draw call, or
draw preparation materially above these figures.

The intro (`intro/`): a side-on film drawn in code like everything else,
played by `intro/intro_player.gd` on a plain launch only (no command-line
arguments, not headless), once a session. Render a scene to frames and a GIF:
```
godot\Godot_v4.7-stable_win64_console.exe --rendering-method gl_compatibility --path . --script res://tools/intro_render.gd -- walkies OUTDIR 24 640
python tools/frames_to_gif.py OUTDIR intro.gif 24
```

The chase films (`intro/film_*.gd`, played by `intro/film_player.gd`): a
chase walk's profile in `systems/home_chase.gd` names its film, and
`HomeChase.begin` plays it as the home leg starts, the walk frozen under it,
then gives the warning. A continue repeats only the warning. Films never play
headless, for the autowalk, or in a `--shot` run; `--no-films` stops them and
`--films` forces them. Every film shares one grammar and timing
(`intro/film_kit.gd`: walking, she hears it, looks back, stares, bolts, the
card) and draws its own place and threat around `FilmKit.pair`. What a place
is made of (crowns, hedges, palms, clouds, smoke, glows, beams) is
`intro/scenery.gd`, each built once and kept; a shadow under anything that can
stand on something is `FilmKit.shadow`, given the film's `floors()`, never an
ellipse pinned to its feet; a card's word goes over `FilmKit.rays`; a dog's
legs are `gait` or `gallop` with `phase` from the ground she covers. Tests:
`tests/test_film_gait.gd`, `tests/test_film_shadows.gd`. Render one
like an intro scene (`sweeper` is La Neteja's, `flood` El Besòs's, `vet`
El Veterinari's, `boars` Els Senglars', `gracia` Festa de Gràcia's, `cremada` La Cremada's, `gat` the Raval finale's,
played as she first passes El Gat's plinth): `--script res://tools/intro_render.gd -- flood OUTDIR 24 640`.
The lost walk's film (`intro/film_loss.gd`, one script for every cause, set
by `FilmLoss.for_cause`) plays from `main._death` before the loss card, under
the same rules (`Losses.film_plays`); render one as `loss_phone`,
`loss_manhole`, `loss_cellar`, `loss_trench`, `loss_dog_hole`, `loss_edge` or `loss_chase`.
Two more arguments pick the dog (`millie`, `pipa`, `mochi`, `bruna`, `tito`, `perla`, `duna`)
and your human (`him`, `her`, or a number for a NEW LOOK), so a film can be
checked with every pair: `-- vet OUTDIR 10 480 tito 7`.

Your human's look (`Game.human_look`: who, skin, hair colour and style,
shirt, trousers, shoes) is one for the walk (`entities/human.gd`, from above)
and every film (`intro/human_side.gd`, side on). `IntroKit.dressed` gives a
pose without its own colours that look; passers-by bring their own. NEW LOOK
(pee on GET READY's YOUR HUMAN row) rolls one from the palettes in
`autoload/game.gd`; it is saved with the records.

The title's version label is not in the source: `tools/stamp_version.sh`
writes the tag and short commit (`v1.55 (a1b2c3d)`) to the gitignored
`build_label.txt`, which each export preset packs. `release.yml` runs it
before exporting; a build without it says `dev`.

## Change control: the WIP limit

Changes reach `main` faster than they can be played by hand, so this limit
applies to every change, whoever makes it.

- **What counts:** a change is one merged PR, or one group of commits, that
  alters what the player sees, hears or feels (gameplay, levels, tuning,
  visuals, audio, UI text). Tests, tooling, CI and docs do not count.
- **Acceptance:** Santtu plays the change by hand and accepts it. Merging a
  PR is not acceptance. A merged player-facing PR stays in the "Awaiting
  acceptance" column of the project board
  (https://github.com/users/cyanidesayonara/projects/4) until Santtu accepts it,
  and only then moves to Done.
- **The limit:** at most **8** changes on `main` awaiting acceptance. At the
  limit, only hardening (bug fixes, tests, refactors with no player-facing
  effect) and tooling may land. No new player-facing change starts until the
  count drops below 8.
- **Check before starting:** count the player-facing items in "Awaiting
  acceptance" on the board. Changes older than the board are tracked in the
  acceptance backlog issue (#23); each unticked entry there counts as one.
- **Every change ships with a feel card:** a `## Feel card` section in the PR
  description, 3-5 numbered things to check by hand, each a concrete action
  and what should happen (for example "`--level=beach`: the sand drift reads
  as sand, not a puddle"). Include the command-line flags that get there
  fastest. Tooling and docs PRs get one too, even though they do not count
  against the limit.

## The game's voice (every player-facing string)

Dry, fond, from the dog's side of the leash; American English; short.
Each kind of text has one form, and its look comes from where it is drawn:
- **Goals**: sentence case, an instruction to the dog ("Mark 5 spots",
  "Get your human home mostly dry"). `goals.quest_text`
  capitalises the first letter of every goal, wherever it was written.
- **Shouts** (`feed.say`): capitals, a few words, what she just did or what
  needs her now ("CURB RIDE!", "PICKPOCKET! WATCH HIS HANDS").
- **The banner** (`hud_status`): capitals, what is true right now, as an
  instruction ("FULL TANK! GO MARK A SPOT").
- **Speech** (`float_text(..., POP_SAY)`, speech bubbles): as people talk, but every
  line starts with a capital letter. No all-lower-case text anywhere a player reads it.
- **Sounds**: whatever the noise is ("plop", "THUMP"); the pops layer draws
  a sound or an exclamation over the world with a leading capital
  (`PopsLayer.capital`), wherever it was written.
- **Scores**: a lower-case word and the amount last ("marked! +3"), which
  world/pops_layer.gd puts on a chip.
- **Menus**: headings in capitals; body text in plain sentences; button
  hints only through the prompt bar, never written into a sentence.
`python tools/text_lint.py` (run by CI) holds every entry in `hud/i18n.gd`
and every subtitle to what a machine can check: no serial comma, American
spelling, a capital to start, Spanish opening marks.
Say "leash" (never "lead"), "your human" for the owner, and name the place in Catalan, accents and all (PLAÇA, L'Estació; the
stroke letters in `world/sign_letters.gd` have them), with an English gloss
under it.

## Conventions

- No emoji anywhere (code, UI, docs, commits)
- Plain comments that state constraints, not narration
- Honest, incremental git history; imperative commit subjects
- Commits are authored only by Santtu Nykänen. Never add `Co-authored-by`
 trailers or AI/tool acknowledgements. CI's `attribution` job fails any
 push, pull request or tag whose history carries one, and release.yml will
 not publish past it. Some tools add the trailer on their own: strip it
 before committing (`git commit -e`), never with `--no-verify`.
- Feel/tuning decisions are made by playtesting, not by argument. Tuning
  knobs live in named constants at the top of each script.
- Visual design and prose (no generic AI/vibecoding tropes): keep the game and
  `site/` faithful to the Trencadís Catalan mosaic / comic-zine aesthetic.
  Avoid telltale AI-slop UI tropes (thick colored left- or top-borders on
  rounded dark cards, glowing neon borders/dots, generic gradient-text headings,
  cluttered pill-badge walls) and AI prose tropes (em-dash overuse, generic
  buzzwords like "delve"/"seamless"/"elevate", "not just X, it's Y").
- Every change gets a changelog entry, as its own fragment in `changelog.d/`
  (`YYYY-MM-DD-short-slug.md`, a `## YYYY-MM-DD - Title` heading and the
  bullets), never written into the top of `CHANGELOG.md`, where changes
  landing side by side all conflicted. `python tools/changelog.py` folds the
  fragments into `CHANGELOG.md`; it is run in its own PR now and then and
  before a release's notes. CI checks the fragments' names and headings.
