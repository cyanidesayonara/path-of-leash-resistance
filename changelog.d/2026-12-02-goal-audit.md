## 2026-12-02 - Goal audit

- El Veterinari's "Escape the vet without getting bumped" was the same goal
  as "Get yourself home without a bump" on the same walk. It is now the
  vet's chase goal, as every chase walk has one: "Stay a leash length ahead
  of the vet staff" (in Catalan and Spanish too). Anyone who already had it
  keeps it.
- The autowalk bot now passes Els Lleons as it passes the other statue
  bosses, so El Port is played to the end by the walk checks.
- `tools/goal_audit.gd`: whether every goal on every walk can be met. A
  static pass (every walk has its own list, every goal is defined, every
  counter a goal reads is raised somewhere, no walk asks for one goal twice),
  a probe that stands the dog at each thing a counted goal counts and does
  the goal's action (stalls, trees, poles, coves, lavender beds, hydrants,
  dropped snacks), and a played pass with the autowalk bot. The static pass
  runs in CI (`tests/test_goal_audit.gd`).
