## 2026-12-02 - ChaseSquad rubber-band pull and mascots

- `HomeChase.loom_pull` (`systems/home_chase.gd`) now passes `pull_speed` into
  `ChaseSquad` (`systems/chase_squad.gd`) during `advance()`, and still moves
  `front_y` after it, so jams and fear read as before, so foot-squad
  chasers (Les Atraccions' mascots, Els Porcs, the vet, the goats) sprint
  smoothly with the rubber band instead of lagging behind `front_y` and
  teleporting.
- Guarded `ChaseSquad.SNAP` against teleporting a flopping/slipped member and
  gave `ChaseSquad._resolve()` six passes with early-out so compact queue-post
  mazes converge cleanly (`atraccions`: `0 ghost, 0 standing, 0 unlisted`).
- Added a live rubber-band squad test in `tests/test_mascots.gd`.
