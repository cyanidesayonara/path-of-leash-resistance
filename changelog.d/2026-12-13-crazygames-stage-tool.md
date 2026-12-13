## 2026-12-13 - CrazyGames one-command release staging helper

- Added `tools/stage_crazygames.py` to download a tagged release's `leash-resistance-crazygames.zip`, unpack clean files into `build/crazygames-release/files/`, verify initial-load size (< 50 MB) and SDK v3 hooks, and open the folder for portal drag-and-drop.
- Stripped stray `build/crazygames/*.import` files in `.github/workflows/release.yml` before zipping.
- Recorded CrazyGames `Game ID: 227168` and the staging command in `docs/crazygames.md`.
