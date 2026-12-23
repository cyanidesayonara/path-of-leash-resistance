## 2026-12-23 - Dog walkers get through

- Other people walking their dogs no longer stop for good where there is no
  room for two abreast. Every pair leaving Montjuïc's off-leash space stood
  at the top of the escalators; the same happened on 28 walks, at benches,
  kiosks, L'Estació's ticket barrier and the park pond. After a moment they
  now find the nearest way through and go in single file, the dog behind,
  and pass an escalator or moving walkway on the steps beside it.
- At the bottom of the walk they go in at the door. They used to shuffle up
  and down along the wall there.
- `tools/pair_audit.gd` sends pairs both ways down every walk and reports
  any that stops; `tests/test_pair_threads.gd` holds Montjuïc's escalators
  and the door.
