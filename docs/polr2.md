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

## Asset pipeline (for someone who does not do 3D)

- **Blender, driven by scripts.** `blender --background --python script.py`
  builds models from Python and exports glTF, which Godot imports directly -
  the same "art from code" approach as this game. Scripts can also render
  preview images, so models can be checked and iterated like screenshots.
  Good for props, buildings, street furniture, the sweeper.
- **The owner:** Mixamo (free, Adobe account) auto-rigs a humanoid and has a
  large animation library - walking while looking at a phone, stumbling,
  being yanked.
- **The dog:** CC0 animated animal packs (Quaternius has dogs with run, idle
  and jump cycles); Kenney has matching props and city kits.
- **Style:** low-poly, toon-shaded. Achievable, and closer to the Crash and
  Tony Hawk look than realism would be.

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

### Milestones

0. **Groundwork inside PoLR 1, now.** The world registry and the sim/draw
   separation, as behaviour-preserving refactors proven by the behaviour
   snapshot. This also fixes PoLR 1's threats-through-solids class of bug at
   its root, so it is worth doing for this game alone.
1. **Camera prototype** (a few days): the pair and the rope on one street in
   3D, three cameras, answering whether a wound leash still reads.
2. **Vertical slice** (a few weeks): one street with a chase, finished art
   quality, scenario tests and audits in place, on Windows.
3. **Decide** with the slice in hand: go, rescope, or a 2D sequel instead.
4. **Production** in seasons of levels, each shipped like a PoLR 1 release.

### Decisions for Santtu

- Is it still the 3D corridor game above, or has the idea moved (a 2D
  sequel with new mechanics; co-op first)?
- Scope: how many walks, and which carry over from PoLR 1?
- Co-op: local couch co-op only, or online too (online is a large extra)?
- Platforms and price: Windows and Store first, Steam; web optional?
- When: after PoLR 1's 1.8 and 2.0, or the camera prototype alongside?
