## 2026-12-11 - Cleanups from the project review

- No change to the game: the behaviour snapshot is byte-identical.
- `main.gd` loses 24 functions nothing called: 19 forwarders left behind by
  the module splits, the old one-tree drawers for broadleaves and the
  forest (the woods layer draws them now), `_nearest_pole_to` and
  `_update_goal_card`.
- `test_churro_cart.gd`, never run by CI since it was written, joins the
  list in `tests/ci.d/cremada.txt`.
- `AGENTS.md` names v1.82 as the last tag. `HANDOVER.md`, a sitrep from
  1.67, is gone; `docs/BACKLOG.md` is the one list of what is next.
- `PROJECT.md` records the releases since 1.73, 1.83 as the hop and the
  polish and then CrazyGames, the art staying the Trencadís look drawn in
  code in place of the watercolor plan, and Phase 2 as done.
- A `LICENSE` says what was always meant: all rights reserved, the fonts
  under the SIL Open Font License and the Godot Engine under MIT.
