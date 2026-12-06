# CrazyGames Portal Build

A separate, ad-supported WebGL export preset (`Web (CrazyGames)`) for publishing
**Path of Leash Resistance** on CrazyGames while keeping itch.io, the Microsoft
Store and desktop builds 100% ad-free with zero network calls.

## How it works

- `export_presets.cfg` defines `[preset.3]` (`Web (CrazyGames)`) with the custom
  Godot feature tag `crazygames`.
- That preset's `html/head_include` loads the CrazyGames SDK v3 script and a
  small `window.__polrCG` helper that wraps `gameplayStart`, `gameplayStop`,
  `happytime` and `requestMidgameAd`.
- `systems/portal_sdk.gd` (`PortalSdk`) checks `OS.has_feature("web") and
  OS.has_feature("crazygames")`. On every other build it is a pure no-op.
- Lifecycle hooks:
  - `gameplay_start()` when a walk begins or resumes from pause.
  - `gameplay_stop()` when pausing, finishing or leaving a walk.
  - `happytime()` when finishing a walk with a new star or a perfect run.
  - `midgame_ad()` between finished or failed walks (never on the tutorial,
    never mid-walk, at most once every 3 minutes), muting audio during the ad
    and always resuming on `adFinished` or `adError`.

## Exporting locally

1. Bake the soundtrack first so web frame times stay smooth:
   ```
   godot\Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tools/bake_music.gd
   ```
2. Export the CrazyGames preset:
   ```
   godot\Godot_v4.7-stable_win64_console.exe --headless --path . --export-release "Web (CrazyGames)" build/crazygames/index.html
   ```
3. Zip the contents of `build/crazygames/` (with `index.html` at the root of the
   zip) and test it in the CrazyGames QA Tool before submitting in the
   CrazyGames Developer Portal.

## Storefront assets CrazyGames asks for

- 16:9 landscape cover (1920x1080)
- 4:3 cover (1200x900)
- 1:1 square icon (800x800)
- Short 10-second gameplay video (MP4) showing the leash physics, a whirl fling
  and a chase
