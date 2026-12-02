## 2026-12-02 - The pair-route test reads main.route_blockers

- `tests/test_pair_pond_avoidance.gd` checked main's source for pairs
  routing on `bypasser_blockers`; since they route on `route_blockers()`
  (built from it, without the chase threats' extra trees and furniture), it
  checks for that. Found by the second full CI run before 1.79.
