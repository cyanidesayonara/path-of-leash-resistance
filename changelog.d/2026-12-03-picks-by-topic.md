## 2026-12-03 - Picked tests follow what a diff touches

- `tools/pick_tests.py` reads the diff's own lines as well as its file
  names: a change touching the walkers' blocker lists or route code
  (`bypasser_blockers`, `route_blockers`, `configure_route` and the like)
  picks every pair, rider and route test. Both failures the full CI caught
  before 1.79 would have been picked on their pull requests.
- 1.79 is live on the Store; its What's new is in Past What's new.
