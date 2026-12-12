## 2026-12-12 - The walkers' catalog test counts the walk's own solids

- `tests/test_bypasser_route.gd` built a bare main on its default walk, La
  Rambla, whose gallery pavilion is now a solid the walkers route round, and
  expected exactly the fixture's eleven blockers. It counts the walk's own
  solids too, and finds the pond by its id rather than by its place in the
  list. This failed v1.83's full run.
