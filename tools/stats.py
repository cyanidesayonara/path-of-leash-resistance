#!/usr/bin/env python3
"""How the games are doing: one snapshot a run, kept as history, drawn as a page.

Reads the games from tools/stats_games.json (a sequel or spinoff is one more
entry there) and asks each place they are out for its numbers:

  GitHub      every release asset's download count and the repo's traffic
              (views and unique visitors over the last 14 days), via `gh api`
  itch.io     views, downloads, purchases and earnings, via its server-side
              API; needs ITCH_API_KEY in the environment (itch.io/user/settings/
              api-keys). Without it itch is skipped, nothing else is.
  MS Store    average rating, number of ratings and the listing's last update,
              from the public product feed (no sign-in)
  by hand     anything with no API, for example CrazyGames' plays from its
              developer portal: --add polr.crazygames.plays=1200

Nothing here runs on GitHub Actions (docs/ci-budget.md): run it on your own
machine, weekly or whenever. The history and the page live outside the repo,
in POLR_STATS_DIR (default ~/.polr-stats): history.jsonl, one line a run, and
dashboard.html, the latest numbers with the change since a week before and a
line of each number over time.

  python tools/stats.py                       fetch, record, draw
  python tools/stats.py --add polr.crazygames.plays=1200 --add polr.crazygames.rating=8.9
  python tools/stats.py --no-fetch            redraw from the history only
  python tools/stats.py --dir=PATH            keep the history somewhere else
"""
from __future__ import annotations

import datetime as dt
import html
import json
import os
import pathlib
import subprocess
import sys
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAMES_FILE = ROOT / "tools" / "stats_games.json"
STORE_FEED = ("https://storeedgefd.dsx.mp.microsoft.com/v9.0/products/{id}"
              "?market=US&locale=en-us&deviceFamily=Windows.Desktop")
ITCH_API = "https://itch.io/api/1/{key}/my-games"
UA = "polr-stats/1.0"
# a change is measured against the newest snapshot at least this old
WEEK = dt.timedelta(days=6, hours=12)

# how each metric is labelled and shown, in the order the page lists them
METRICS = [
    ("github.downloads", "GitHub release downloads", "count"),
    ("github.latest_downloads", "Latest release downloads", "count"),
    ("github.views14", "Repo views, last 14 days", "count"),
    ("github.uniques14", "Repo visitors, last 14 days", "count"),
    ("itch.views", "itch.io page views", "count"),
    ("itch.downloads", "itch.io downloads", "count"),
    ("itch.purchases", "itch.io purchases", "count"),
    ("itch.earnings", "itch.io earnings", "money"),
    ("store.ratings", "Store ratings", "count"),
    ("store.rating", "Store average rating", "rating"),
    ("crazygames.plays", "CrazyGames plays", "count"),
    ("crazygames.rating", "CrazyGames rating", "rating"),
]


def _get_json(url: str, timeout: int = 20) -> dict | list:
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def _gh(path: str) -> dict | list:
    out = subprocess.run(["gh", "api", "--paginate", "--slurp", path],
                         check=True, capture_output=True, text=True, encoding="utf-8")
    pages = json.loads(out.stdout)
    if pages and isinstance(pages[0], list):
        return [x for page in pages for x in page]
    return pages[0] if pages else {}


def fetch_github(repo: str) -> tuple[dict, dict]:
    releases = _gh(f"repos/{repo}/releases")
    total = 0
    by_tag = {}
    for rel in releases:
        n = sum(int(a.get("download_count", 0)) for a in rel.get("assets", []))
        by_tag[rel["tag_name"]] = n
        total += n
    m = {"github.downloads": total}
    if releases:
        newest = max(releases, key=lambda r: r.get("published_at") or "")
        m["github.latest_downloads"] = by_tag[newest["tag_name"]]
        m["github.latest_tag"] = newest["tag_name"]
    try:
        views = _gh(f"repos/{repo}/traffic/views")
        m["github.views14"] = int(views.get("count", 0))
        m["github.uniques14"] = int(views.get("uniques", 0))
    except subprocess.CalledProcessError:
        pass  # traffic needs push access to the repo
    return m, {"github.by_tag": by_tag}


def fetch_itch(url: str, key: str) -> dict:
    data = _get_json(ITCH_API.format(key=key))
    want = url.rstrip("/").lower()
    for g in data.get("games", []):
        if str(g.get("url", "")).rstrip("/").lower() == want:
            m = {
                "itch.views": int(g.get("views_count", 0)),
                "itch.downloads": int(g.get("downloads_count", 0)),
                "itch.purchases": int(g.get("purchases_count", 0)),
            }
            cents = sum(int(e.get("amount", 0)) for e in g.get("earnings") or [])
            m["itch.earnings"] = cents / 100.0
            return m
    raise LookupError(f"no game at {url} among your itch games")


def fetch_store(product: str) -> dict:
    p = _get_json(STORE_FEED.format(id=product)).get("Payload", {})
    return {
        "store.rating": float(p.get("AverageRating") or 0.0),
        "store.ratings": int(p.get("RatingCount") or 0),
        "store.updated": str(p.get("LastUpdateDateUtc") or ""),
    }


def snapshot(games: list[dict], adds: dict[str, dict]) -> dict:
    key = os.environ.get("ITCH_API_KEY", "").strip()
    snap = {"date": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"), "games": {}}
    for g in games:
        gid = g["id"]
        m: dict = {}
        notes: list[str] = []
        steps = []
        if g.get("github"):
            steps.append(("GitHub", lambda g=g: _merge(m, fetch_github(g["github"]))))
        if g.get("itch"):
            if key:
                steps.append(("itch.io", lambda g=g: m.update(fetch_itch(g["itch"], key))))
            else:
                notes.append("itch.io skipped: no ITCH_API_KEY")
        if g.get("store"):
            steps.append(("Store", lambda g=g: m.update(fetch_store(g["store"]))))
        for name, step in steps:
            try:
                step()
            except (OSError, urllib.error.URLError, subprocess.CalledProcessError,
                    LookupError, ValueError, KeyError) as e:
                notes.append(f"{name} failed: {e}")
        m.update(adds.get(gid, {}))
        if notes:
            m["notes"] = notes
        snap["games"][gid] = m
    return snap


def _merge(m: dict, pair: tuple[dict, dict]) -> None:
    m.update(pair[0])
    m.update(pair[1])


def parse_add(s: str) -> tuple[str, str, float]:
    if "=" not in s or s.count(".") < 2:
        raise SystemExit(f"--add wants GAME.SOURCE.METRIC=NUMBER, got {s!r}")
    name, val = s.split("=", 1)
    gid, metric = name.split(".", 1)
    try:
        return gid, metric, float(val)
    except ValueError:
        raise SystemExit(f"--add {s!r}: {val!r} is not a number")


def load_history(path: pathlib.Path) -> list[dict]:
    if not path.is_file():
        return []
    return [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


# ---- the page ----------------------------------------------------------------

def _fmt(v: float, kind: str) -> str:
    if kind == "money":
        return f"${v:,.2f}"
    if kind == "rating":
        return f"{v:.1f}"
    return f"{int(round(v)):,}"


def _delta(cur: float, old: float | None, kind: str) -> str:
    if old is None:
        return '<span class="flat">no week yet</span>'
    d = cur - old
    if abs(d) < 1e-9:
        return '<span class="flat">no change</span>'
    cls = "up" if d > 0 else "down"
    sign = "+" if d > 0 else "-"
    return f'<span class="{cls}">{sign}{_fmt(abs(d), kind)} this week</span>'


def _spark(points: list[tuple[dt.datetime, float]]) -> str:
    if len(points) < 2:
        return '<svg class="spark" viewBox="0 0 120 28" aria-hidden="true"></svg>'
    t0 = points[0][0].timestamp()
    t1 = points[-1][0].timestamp()
    vs = [v for _, v in points]
    lo, hi = min(vs), max(vs)
    span_t = max(t1 - t0, 1.0)
    span_v = hi - lo or 1.0
    xy = [(2 + 116 * (t.timestamp() - t0) / span_t, 25 - 22 * (v - lo) / span_v) for t, v in points]
    path = " ".join(f"{x:.1f},{y:.1f}" for x, y in xy)
    lx, ly = xy[-1]
    return (f'<svg class="spark" viewBox="0 0 120 28" aria-hidden="true">'
            f'<polyline points="{path}"/><circle cx="{lx:.1f}" cy="{ly:.1f}" r="2.2"/></svg>')


def _when(iso: str) -> dt.datetime:
    return dt.datetime.fromisoformat(iso)


def render(games: list[dict], history: list[dict]) -> str:
    latest = history[-1] if history else {"date": "", "games": {}}
    now = _when(latest["date"]) if latest["date"] else dt.datetime.now(dt.timezone.utc)
    cards = []
    for g in games:
        gid = g["id"]
        cur = latest["games"].get(gid, {})
        week_ago = None
        for snap in reversed(history[:-1]):
            if now - _when(snap["date"]) >= WEEK and gid in snap["games"]:
                week_ago = snap["games"][gid]
                break
        rows = []
        for key, label, kind in METRICS:
            if not isinstance(cur.get(key), (int, float)):
                continue
            pts = [(_when(s["date"]), float(s["games"][gid][key])) for s in history
                   if isinstance(s["games"].get(gid, {}).get(key), (int, float))]
            old = week_ago.get(key) if week_ago else None
            old = float(old) if isinstance(old, (int, float)) else None
            rows.append(
                f'<tr><th scope="row">{html.escape(label)}</th>'
                f'<td class="num">{_fmt(float(cur[key]), kind)}</td>'
                f'<td class="delta">{_delta(float(cur[key]), old, kind)}</td>'
                f'<td>{_spark(pts)}</td></tr>'
            )
        extra = []
        if cur.get("github.latest_tag"):
            extra.append(f'Latest release {html.escape(cur["github.latest_tag"])}')
        if cur.get("store.updated"):
            extra.append(f'Store listing updated {html.escape(cur["store.updated"][:10])}')
        links = []
        if g.get("itch"):
            links.append(f'<a href="{html.escape(g["itch"])}">itch.io</a>')
        if g.get("store"):
            links.append(f'<a href="https://apps.microsoft.com/detail/{html.escape(g["store"].lower())}">Store</a>')
        if g.get("crazygames"):
            links.append('<a href="https://developer.crazygames.com/">CrazyGames portal</a>')
        if g.get("github"):
            links.append(f'<a href="https://github.com/{html.escape(g["github"])}/releases">Releases</a>')
        notes = "".join(f'<li>{html.escape(n)}</li>' for n in cur.get("notes", []))
        tags = cur.get("github.by_tag") or {}
        tag_rows = "".join(
            f'<tr><th scope="row">{html.escape(t)}</th><td class="num">{n:,}</td></tr>'
            for t, n in list(tags.items())[:8]
        )
        cards.append(
            f'<section class="game">\n'
            f'<h2>{html.escape(g["name"])}</h2>\n'
            f'<p class="meta">{" &middot; ".join(extra + links)}</p>\n'
            + (f'<table class="metrics"><tbody>{"".join(rows)}</tbody></table>\n' if rows
               else '<p class="meta">No numbers yet.</p>\n')
            + (f'<details><summary>Downloads by release</summary>'
               f'<table class="tags"><tbody>{tag_rows}</tbody></table></details>\n' if tag_rows else "")
            + (f'<ul class="notes">{notes}</ul>\n' if notes else "")
            + '</section>'
        )
    stamp = html.escape(latest["date"][:16].replace("T", " ") + " UTC") if latest["date"] else "never"
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Game stats</title>
<style>
:root {{
  --navy-deep: #0b1430; --navy: #14203d; --navy-raised: #1d2c52;
  --ink: #f4f1ea; --ink-soft: #c9cfdf; --ink-faint: #8590ad;
  --saffron: #ffb020; --turquoise: #1fc9b7; --magenta: #e5487a; --bad: #ff6b5a;
}}
* {{ box-sizing: border-box; }}
body {{ margin: 0; background: var(--navy-deep); color: var(--ink);
  font: 16px/1.45 system-ui, -apple-system, "Segoe UI", sans-serif; }}
main {{ max-width: 880px; margin: 0 auto; padding: 32px 20px 56px; }}
h1 {{ font-size: 1.7rem; margin: 0 0 4px; color: var(--saffron); letter-spacing: 0.01em; }}
.stamp {{ color: var(--ink-faint); margin: 0 0 28px; }}
.game {{ background: var(--navy); border: 1px solid var(--navy-raised); border-radius: 10px;
  padding: 20px 22px; margin: 0 0 22px; }}
h2 {{ font-size: 1.2rem; margin: 0 0 4px; }}
.meta {{ color: var(--ink-faint); margin: 0 0 14px; font-size: 0.9rem; }}
.meta a {{ color: var(--ink-soft); }}
table {{ width: 100%; border-collapse: collapse; }}
.metrics th, .metrics td {{ padding: 9px 6px; border-top: 1px solid var(--navy-raised); text-align: left; }}
.metrics tr:first-child th, .metrics tr:first-child td {{ border-top: 0; }}
th {{ font-weight: 500; color: var(--ink-soft); }}
.num {{ font-variant-numeric: tabular-nums; font-weight: 700; font-size: 1.1rem; text-align: right; }}
.delta {{ font-size: 0.88rem; white-space: nowrap; }}
.up {{ color: var(--turquoise); }} .down {{ color: var(--bad); }} .flat {{ color: var(--ink-faint); }}
.spark {{ width: 120px; height: 28px; display: block; }}
.spark polyline {{ fill: none; stroke: var(--saffron); stroke-width: 1.6; stroke-linejoin: round; }}
.spark circle {{ fill: var(--saffron); }}
details {{ margin-top: 12px; color: var(--ink-soft); font-size: 0.9rem; }}
.tags td, .tags th {{ padding: 4px 6px; }}
.notes {{ color: var(--ink-faint); font-size: 0.85rem; margin: 12px 0 0; padding-left: 18px; }}
@media (max-width: 560px) {{ .metrics td:last-child {{ display: none; }} }}
</style>
</head>
<body>
<main>
<h1>Game stats</h1>
<p class="stamp">Last run {stamp} &middot; {len(history)} run{"s" if len(history) != 1 else ""} recorded</p>
{chr(10).join(cards)}
</main>
</body>
</html>
"""


def main(argv: list[str]) -> int:
    fetch = True
    out_dir = pathlib.Path(os.environ.get("POLR_STATS_DIR") or pathlib.Path.home() / ".polr-stats")
    adds: dict[str, dict] = {}
    for a in argv:
        if a == "--no-fetch":
            fetch = False
        elif a.startswith("--dir="):
            out_dir = pathlib.Path(a.split("=", 1)[1])
        elif a.startswith("--add="):
            gid, metric, val = parse_add(a.split("=", 1)[1])
            adds.setdefault(gid, {})[metric] = val
        elif a == "--add":
            raise SystemExit("write --add=GAME.SOURCE.METRIC=NUMBER")
        else:
            raise SystemExit(f"unknown argument: {a}\n{__doc__}")
    games = json.loads(GAMES_FILE.read_text(encoding="utf-8"))["games"]
    out_dir.mkdir(parents=True, exist_ok=True)
    hist_path = out_dir / "history.jsonl"
    history = load_history(hist_path)
    if fetch or adds:
        if fetch:
            snap = snapshot(games, adds)
        else:
            # hand-entered numbers on top of the last run's, so the page keeps the rest
            base = json.loads(json.dumps(history[-1]["games"])) if history else {}
            for m in base.values():
                m.pop("notes", None)
            for gid, m in adds.items():
                base.setdefault(gid, {}).update(m)
            snap = {"date": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"), "games": base}
        with hist_path.open("a", encoding="utf-8", newline="") as f:
            f.write(json.dumps(snap, ensure_ascii=False) + "\n")
        history.append(snap)
        for gid, m in snap["games"].items():
            shown = {k: v for k, v in m.items() if not isinstance(v, (dict, list))}
            print(gid, json.dumps(shown, ensure_ascii=False))
            for n in m.get("notes", []):
                print("  note:", n)
    page = out_dir / "dashboard.html"
    page.write_text(render(games, history), encoding="utf-8", newline="")
    print(f"wrote {page}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
