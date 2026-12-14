# Game stats

How the games are doing, in one page: `python tools/stats.py`.

Run it on your own machine weekly, or whenever you want a look (never on
GitHub Actions; see `docs/ci-budget.md`). Each run asks every place a game is
out for its numbers, appends one line to `history.jsonl` and redraws
`dashboard.html`: the latest numbers, the change since a week before and a
line of each over time. Both live outside the repo in `POLR_STATS_DIR`
(default `~/.polr-stats`), so nothing private is committed.

| Source | Numbers | Needs |
|---|---|---|
| GitHub | downloads of every release asset, repo views and visitors (14 days) | `gh` signed in |
| itch.io | page views, downloads, purchases, earnings | `ITCH_API_KEY` in your environment (itch.io, Settings, API keys) |
| Microsoft Store | average rating, number of ratings, listing's last update | nothing (the public product feed) |
| By hand | anything without an API, such as CrazyGames' plays and rating from its developer portal | `--add=polr.crazygames.plays=1200` |

```
python tools/stats.py
python tools/stats.py --no-fetch --add=polr.crazygames.plays=1200 --add=polr.crazygames.rating=8.9
```

`--no-fetch` without `--add` only redraws the page. A source that fails is
noted on the page and the rest still record.

A sequel or spinoff is one more entry in `tools/stats_games.json` (its id,
name, GitHub repo, itch URL, Store product id). A new number is a line in
`METRICS` at the top of `tools/stats.py` and a fetch that sets it.

No telemetry goes in the game itself: the privacy page promises none, and the
stores already count what matters.
