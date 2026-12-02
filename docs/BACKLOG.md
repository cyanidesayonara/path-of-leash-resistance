# Backlog

The one list of what is next, in order. It replaces handover files: an agent
reads this first, works the top item it can, and updates this file in the
same pull request that finishes or finds work. Design pillars live in
`PROJECT.md`, release history in `docs/ROADMAP.md` and `CHANGELOG.md`, the
board (https://github.com/users/cyanidesayonara/projects/4) tracks what
awaits acceptance.

Each item says what done looks like. "Checks" are machine checks that must
pass; "Feel" is what Santtu plays to accept it.

Last updated 2026-12-01 (evening).

## Now: chases and bosses that live in their world

Santtu, 2026-12-01: polish gameplay and mechanics now the campaign is done;
chases and bosses challenging but beatable with a bit of skill, and no threat
passing through solid things as if they were not there.

1. **Boss passes, in campaign order:** Done. El Mamut, El Drac, Els Lleons,
   La Lleona and El Gat are all done (PRs 742, 743, 752, 753 and
   `polish/gat-boss`; `port` 6 -> 0 ghost, `girona` 2 -> 0 ghost, `raval`
   6 -> 0 ghost; 0 standing, 0 unlisted across all five bosses).
2. **Chase passes where the audit or play finds more:** Done. Les Atraccions'
   mascots revisited with the rubber band in (`chase/mascots-rubber-band`):
   `ChaseSquad` now sprints smoothly with `HomeChase.loom_pull` and resolves
   compact queue-post mazes (`atraccions`: `0 ghost, 0 standing, 0 unlisted`).
3. **Every goal on every walk is achievable and makes sense.** A tool that
   lists each walk's goals and whether the autowalk or a scripted playtest
   can meet them; fix the ones nobody can.

## Next: finish and ship

4. **v1.79 release notes** once the items above land (Store "What's new",
   itch notes; `release-notes-before-tag` in memory). Tag only on Santtu's
   word, after a manual full CI run on main.
5. **Solid objects pass:** bollards solid, queue ropes topple; audit every
   object a dog or human can walk through.
6. **Text polish pass:** every subtitle, dare, goal and marketing line, in
   the voice of AGENTS.md (no serial commas).
7. **Website:** Santtu wants more work on the site; ask what first.
8. **1.8 finishing pass:** city-map walk select, postcards, credits, the
   Store accessibility declaration after a real pass, stars and bones
   balanced over 55 walks.
9. **2.0 product:** Steam groundwork (name check, page, GIF-first trailer),
   the music pass, browser portals. No ads, no in-app purchases.
10. **Google Play:** on hold until a developer account exists.

## Housekeeping

- 29 old worktrees hold commits that never reached main (or uncommitted
  changes): `git worktree list` from the main checkout. Santtu decides
  whether any of them is worth anything before they go. Never remove one
  without first checking it for junctions (memory: no-godot-junctions).
- Loose `handover-*.md`, `agent-prompts-*.md` and before/after PNGs in the
  checkout root are untracked; this file replaces them.

## PoLR 2

Planning: `docs/polr2.md`. Decided: Godot 4. Still Santtu's: the shape of
the game (3D corridors or a connected town), the tone, scope, co-op, when.
Milestone 0 (the world registry and the sim/draw split) can start inside
this game, and items 2 and 3 above are its first real use.
