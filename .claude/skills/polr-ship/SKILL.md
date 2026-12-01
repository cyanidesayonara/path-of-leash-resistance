---
name: polr-ship
description: Path of Leash Resistance's way to land a finished change - changelog fragment, uid files, picked tests, a real-input playtest, a pull request with a feel card, auto-merge, the board, and the backlog. Use at the end of any boss, chase or walk pass, or any player-facing change in this repo.
---

# Ship a change (Path of Leash Resistance)

The tail every pass ends with. Rules behind it: `AGENTS.md` (change control,
voice, conventions) and `docs/ci-budget.md` (what may run on GitHub).

## 1. Before committing

- A changelog fragment: `changelog.d/YYYY-MM-DD-short-slug.md`, heading
  `## YYYY-MM-DD - Title`, bullets in the game's voice, player-facing first.
- A new `.gd` file needs its `.gd.uid`: run
  `godot/Godot_v4.7-stable_win64_console.exe --headless --path . --import`
  and add the uid with the script, or CI smoke fails.
- A new test is a line in `tests/ci_tests.txt` or its walk's
  `tests/ci.d/WALK.txt`, never a step in ci.yml.
- Player-facing text in all three languages (`hud/i18n.gd`), American
  English, no key names in UI strings, no serial commas.
- Commit as Santtu, imperative subject, no attribution trailers.

## 2. Checks, locally, before any push

```
python tools/pick_tests.py > $TEMP/picks.txt
PICK=$TEMP/picks.txt WALKS=1 GODOT=godot/Godot_v4.7-stable_win64_console.exe bash tools/run_tests.sh
python tools/changelog.py --check
```

Run the picks in the background (they take 5 to 30 minutes) and do the
playtest meanwhile. If code changes after the run started, rerun the tests
that touch that code on the final commit. Site or store text: also
`python tools/site_walks.py --check` and
`python tools/store_listing.py --check store/listing.md`.

## 3. Play it

Real input, screenshots and a log of what a player would notice:

```
godot/Godot_v4.7-stable_win64.exe --path . --rendering-method gl_compatibility --script res://tools/playtest.gd -- --level=LEVEL --steps="at:X,Y;up:2;shot;wait:3;shot" --out=$SCRATCH/pt
```

Look at the shots. A "DOG STUCK" while a film plays is the walk frozen under
it, not a bug.

## 4. Before/after

A sheet of the same beats before and after, saved to the checkout root as
`NAME-before-after.png` (untracked: no pictures in branches) and sent to
Santtu with SendUserFile.

## 5. Pull request

- Push the branch once. At most 8 PRs a day and 2 open.
- Body: what changed and why, what was verified (counts), and a
  `## Feel card`: 3 to 5 numbered checks, each a concrete action with the
  flags that get there fastest and what should happen.
- `gh pr merge N --auto --merge`, then bind it in the app (`ccd_pr`). Do not
  poll CI.

## 6. After it merges

- Delete the branch locally (the remote one goes on merge).
- Board: add the PR to project 4 and set Status. Player-facing goes to
  Awaiting acceptance (option `4e56e73b`), tooling and docs to Done
  (`77ba3fae`). Project id `PVT_kwHOAbzYws4BkbBT`.
- Update `docs/BACKLOG.md`: tick or remove the item, add what you found.
