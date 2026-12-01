---
name: walk-pass
description: Polish one Path of Leash Resistance walk square by square - its whole strip, solids never drawn, ground that handles unlike it looks, its goals, its events - then fix, prove and ship. Use when asked for a walk pass or polish of a level, or when docs/BACKLOG.md's next item is one.
---

# Walk pass

One walk per pull request (or one shared system across walks). Walk ids are
`Game.LEVELS`; each walk's module is `systems/WALK.gd` or `world/*.gd`,
level data in `world/level_build.gd`. Brief: `docs/LEVEL_DESIGN.md`.
Standard: memory studio-quality, local-over-generic (Barcelona's own
objects and paving: panots, pilones, papereres).

## 1. See all of it

```
GODOT=godot/Godot_v4.7-stable_win64_console.exe bash tools/walk_strip.sh $SCRATCH/strip LEVEL
godot/Godot_v4.7-stable_win64_console.exe --path . --rendering-method gl_compatibility --fixed-fps 60 --script res://tools/ghost_check.gd -- --level=LEVEL --out=$SCRATCH/ghost
SURF_DUMP=1 GODOT=godot/Godot_v4.7-stable_win64.exe bash tools/surface_map.sh $SCRATCH/surf LEVEL
godot/Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/level_inventory.gd
```

The strip is the whole walk start line to past the far fence; go over it
square by square. Also its campaign sky and one other (`--weather=`,
`--hour=`), and at 844x390 for phones.

## 2. Judge it

- Every object recognisable and there for a reason; no repeated clones in
  view; nothing generic where Barcelona has its own.
- Nothing solid undrawn (ghost check), nothing drawn solid that is not
  (walk through it in a playtest), ground handling as it looks (surface map).
- Seams: sides of the walk filled to the edge of the screen, no voids.
- Goals: each one makes sense on this walk and can be met; the dare-givers'
  dares can be done there.
- Its signature live event is telegraphed and reads.
- The leash behaves with every prop (wraps posts, snags furniture).
- Night and rain: lamps, lit fronts and puddles still read.

## 3. Fix

Batched drawing (`ShapeBatch`, `Panot`), no new draw calls without reason
(`tools/web_perf.sh` if in doubt), `AnimClock` never `Time` in `_draw`.
Rules or layout changes get checks in `tests/test_WALK.gd`.

## 4. Prove and ship

Strip before and after, the playtest log, then the `polr-ship` skill.
