## 2026-12-14 - A stats page for how the games are doing

- Tooling: `tools/stats.py` gathers each game's numbers (GitHub release
  downloads and traffic, itch.io views, downloads and earnings, the Store's
  rating, CrazyGames' by hand) into a history kept outside the repo and draws
  them as one page with the week's change and a line over time
  (`docs/stats.md`). Sequels and spinoffs are one more entry in
  `tools/stats_games.json`.
