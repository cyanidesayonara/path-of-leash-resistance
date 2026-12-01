## 2026-12-01 - Chases: zero stray ghosts across all ten chases, plus boss audit

- Fixed `ChaseSquad._resolve` to resolve away from corridor edges instead of
  being clamped back into edge-adjacent blockers, clearing the remaining stray
  ghosts on `vet`, `aeroport` and `atraccions` (all ten chases now audit at
  `0 ghost, 0 standing, 0 unlisted`).
- Extended `tools/threat_ghosts.gd` to audit all five boss fights (`ciutadella`,
  `port`, `guell`, `girona`, `raval`) and to use true circle-vs-circle checks
  for circular blockers.
- Recorded the `TownMapV2` schema alignment notes from `portfolio-site` in
  `docs/polr2.md`.
