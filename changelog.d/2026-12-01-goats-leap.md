## 2026-12-01 - Chases: Montserrat's goats leap

- Montserrat's wild goat herd (`entities/goat_threat.gd`) now runs through
  `ChaseSquad` with `leap_low = true`: each goat bounds in a parabolic hop
  over low obstacles (benches, bollards, small props) and steers round tall
  ones (posts, trees, rocks).
- `THREAT GHOSTS` audit on `montserrat` now reports `0 ghost, 0 standing, 0 unlisted`.
