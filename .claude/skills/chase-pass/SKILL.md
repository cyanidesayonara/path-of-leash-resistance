---
name: chase-pass
description: Polish one Path of Leash Resistance chase (the home leg's threat on a chase walk) and its film - audit how the threat meets the world, capture it, judge it, fix, prove, ship. Use when asked for a chase pass, when a threat passes through things, or when docs/BACKLOG.md's next item is one.
---

# Chase pass

The ten chases: neteja (sweeper), besos (flood), vet, boars, gracia
(correfoc), cremada (Dimoni), aeroport (security), molina (snowcat),
atraccions (mascots), montserrat (goats). Profiles in
`systems/home_chase.gd profile_for`; threats in `entities/*_threat.gd`,
`sweeper.gd`, `flood.gd`. Groups on foot share `systems/chase_squad.gd`
(steers round blockers); machines share `systems/chase_vehicle.gd` (swerve,
bonk, slam).

## 1. Audit the threat against the world

```
godot/Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/threat_ghosts.gd -- --level=LEVEL --secs=150
```

GHOST: its body sat on a blocker and nothing happened. STANDING: a machine
ran it over and it is still drawn standing. UNLISTED: drawn solid but not in
`bypasser_blockers`, so no threat can know it is there. The 2026-12-01 run
of all ten is summarised in `docs/BACKLOG.md`. Target: 0 of each.

## 2. See it

- The chase: `--shot --level=LEVEL --shot-y=Y --shot-home --shot-sweeper
  --shot-at=170` (starts it on your heels), several Y down the walk.
- The film: `--script res://tools/intro_render.gd -- FILM OUTDIR 4 640`
  (names in `tools/intro_render.gd`), sheet it.
- Play the home leg: `tools/playtest.gd` with `turbo+down` steps, to feel
  the rubber band (`HomeChase.loom_pull`) and the jams.

## 3. Judge it

- **Plows or dodges, never ghosts.** Machines and the flood plow: what they
  hit tips, breaks, stops being solid and lies fallen until it scrolls off;
  trees, walls and buildings stop them (a jam). Groups on foot and animals
  dodge (goats leap). Nothing passes through.
- **Looms.** Outrun it and it is back at the top of the screen in seconds;
  within the band it runs at its own speed, so a skilled run gains a little.
- **Fair.** Every hazard it throws is telegraphed about 0.8 s; the catch is
  its body and what it holds out, nothing invisible.
- **Scary** (memory: threat-look; natural threats like the flood scare by
  size and darkness, never a face). Same look in the walk and the film.
- **Beatable with skill:** play it twice, once well, once badly.

## 4. Fix, prove, ship

Rules changes get checks (`tests/test_home_chase.gd`, `test_chase_loom.gd`,
the walk's own test). Re-run the audit and say the before and after counts
in the PR. Then the `polr-ship` skill.
