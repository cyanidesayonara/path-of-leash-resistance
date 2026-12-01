---
name: boss-pass
description: Polish one Path of Leash Resistance statue boss (El Mamut, El Drac, Els Lleons, La Lleona, El Gat) in its walk and both films - capture every beat, judge it against the checklist, fix, prove, ship. Use when asked for a boss pass or when docs/BACKLOG.md's next item is one.
---

# Boss pass

One boss per pull request. Bosses: `systems/boss_mamut.gd` (ciutadella),
`boss_drac.gd` (guell), `boss_lleons.gd` (port), `boss_lleona.gd` (girona),
`boss_gat.gd` (raval). Design intent: `docs/BOSSES.md`. Mamut and Drac were
done on 2026-12-01 (PRs 742, 743): read those PRs for the shape of a pass.

## 1. Branch and read

`git fetch && git checkout -b polish/BOSS-boss origin/main`. Read the boss
script's header comment (the fight in prose) and its `State` enum,
`transition_to`, `status()` and draw functions. Do not read all of `main.gd`:
grep it for the boss's variable.

## 2. Capture every beat

`tools/boss_shots_mamut.gd`, `boss_shots_drac.gd` and `boss_shots.gd`
(El Gat) put the pair where a beat happens, force the boss's state and
photograph it. For another boss, copy the closest one and change the level,
the states and the places (keep it in `tools/`; it ships with the pass).

```
godot/Godot_v4.7-stable_win64_console.exe --path . --rendering-method gl_compatibility --script res://tools/boss_shots_BOSS.gd -- --out=$SCRATCH/before
```

Make a contact sheet (Pillow) and zoom crops of the boss in three or four
beats. Render both films at 4 fps and sheet them:
`--script res://tools/intro_render.gd -- BOSS OUTDIR 4 640` and `BOSS_win`.

Known capture artefact: the title card stays up for its CARD_TIME, so beats
forced right after the wake show the card over the boss. Real play has
cleared it by then.

## 3. Judge it, critically

- **Reads as the statue from above.** Silhouette first: would a player name
  the animal from the top-down sprite alone? (El Mamut read as a pinecone
  until his back became a dome with hanging locks.)
- **Menacing, cartoonishly** (memory: threat-look): a brow, a glare, red
  eyes when enraged; the same character in the walk and the films.
- **In his world.** Never drawn through a solid (columns, trees, plinths,
  the lake's surface: he wades). If he moves, he goes round or breaks what
  is in his way.
- **Telegraphed.** Every attack warns for about 0.8 s and the warning shape
  shows where it lands.
- **The banner always speaks for the fight** (`status()`): a line for every
  state, a fallback between attacks; never "BURSTING" or other chores.
- **Nothing else piles on:** `under_pressure()` in main.gd covers him (no
  chores, no dare patter, no pickpockets).
- **Daze and defeat readable:** stars, crossed eyes, the sit or slide.
- **Camera** keeps him and the pair in frame.

## 4. Fix

- Drawing stays in his one ShapeBatch (no new draw calls), animation reads
  `AnimClock`, gradients via `ShapeBatch.glow`/`band`, never stacked discs.
- A rule change (movement, timing, collision) gets a check in his test
  (`tests/test_ciutadella.gd`, `test_drac.gd`, `test_lleons.gd`,
  `test_girona.gd`, `test_boss_gat.gd`).
- New player-facing lines in all three languages.

## 5. Prove and ship

Re-capture to `$SCRATCH/after`, compare sheets, make the before/after, then
follow the `polr-ship` skill. Feel card: the wake, his worst attack, the
part-two change, the defeat, each with `--level=` and what should happen.
