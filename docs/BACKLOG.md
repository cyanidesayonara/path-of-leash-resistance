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

1. **Rubber band (branch `chase/rubber-band`, committed, not pushed).** A
   threat left behind is pulled back to loom at the top of the screen
   (`HomeChase.loom_pull`, `LOOM_SHARE` 0.42 of the view, `LOOM_GAIN`,
   `LOOM_PULL` 400 px/s). Left: `test_home_chase.gd`'s "does not lean for a
   machine far out of reach" now fails because the band pulls the machine in
   (it measures the camera lean with the machine far off); give that check's
   threat a `jam_t` so the band leaves it where it is, or move the check
   before the threat is advanced. Then the picks, a playtest of two chases
   with `turbo+down` steps for feel (is the pull-in at the chase start too
   abrupt?), and the PR. The branch also carries the engine decision in
   `docs/polr2.md` and this file's refresh.
   Checks: `test_chase_loom.gd`, `test_home_chase.gd`. Feel: on any chase,
   zoomies away and the threat is back at the top of the screen within a few
   seconds; stuck on a jam it stays stuck.
2. **Every solid thing on the threats' list.** `tools/threat_ghosts.gd`
   reports UNLISTED: each walk's `wrap_rects()` furniture and its trees are
   solid to the leash but missing from `bypasser_blockers` (built before
   `_build_entities` adds them). Append them after entities; small rects as a
   light kind the machines bonk, big ones heavy.
   Checks: the audit shows 0 UNLISTED on all ten chase walks; passers-by
   tests stay green.
3. **Wrecks for the plowing threats.** The sweeper, the Dimoni, the snowcat
   and the flood run things over (the audit: 7, 26, 21 STANDING) and the
   thing stays drawn standing. On impact it tips or breaks with debris, stops
   being solid, and lies fallen until it scrolls off the top (a threat never
   comes back, so nothing has to persist off screen). Trees, walls and
   buildings still stop them (the jam). The flood plows everything light.
   Checks: the audit shows 0 STANDING and 0 GHOST for these four. Feel: the
   sweeper's path is a trail of knocked bins and bent posts.
4. **The goats leap.** Montserrat's herd walks through 33 things. Goats
   hop over or onto anything low and go round anything tall.
   Checks: 0 GHOST on montserrat. Feel: the herd bounding over benches.
5. **The five stray ghosts** (boars_3, aeroport_solid_2, cremada_solid_2,
   one on atraccions, Els Senglars'), then **the bosses through the same
   audit**: extend `threat_ghosts.gd` to boss fights.
6. **Boss passes, in campaign order:** Els Lleons (El Port), La Lleona
   (Girona), El Gat (Rambla del Raval). Use the `boss-pass` skill. El Mamut
   and El Drac are done (PRs 742, 743).
7. **Chase passes where the audit or play finds more:** Les Atraccions'
   mascots were looked at and left; revisit with the rubber band in.
8. **Every goal on every walk is achievable and makes sense.** A tool that
   lists each walk's goals and whether the autowalk or a scripted playtest
   can meet them; fix the ones nobody can.

## Next: finish and ship

9. **v1.79 release notes** once the items above land (Store "What's new",
   itch notes; `release-notes-before-tag` in memory). Tag only on Santtu's
   word, after a manual full CI run on main.
10. **Solid objects pass:** bollards solid, queue ropes topple; audit every
    object a dog or human can walk through.
11. **Text polish pass:** every subtitle, dare, goal and marketing line, in
    the voice of AGENTS.md (no serial commas).
12. **Website:** Santtu wants more work on the site; ask what first.
13. **1.8 finishing pass:** city-map walk select, postcards, credits, the
    Store accessibility declaration after a real pass, stars and bones
    balanced over 55 walks.
14. **2.0 product:** Steam groundwork (name check, page, GIF-first trailer),
    the music pass, browser portals. No ads, no in-app purchases.
15. **Google Play:** on hold until a developer account exists.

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
