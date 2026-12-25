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

## Saves and sound (Full launch requirements)

- **Saves go through the Data module.** `Game.save_records` writes the
  records (a ConfigFile's text, a few KB; the Data module takes 1 MB) to
  `SDK.data` under `records` as well as to the browser's own file, and
  `Game.load_records` reads the Data module first. The browser's file is only
  read when the Data module has nothing yet. If the SDK comes up after the
  title has read the file, the Data module's records are taken on arrival,
  unless this session has already saved. Turn on **Progress Save** when
  submitting, or every Data call throws `dataModuleDisabled`.
- **CrazyGames' mute wins.** The helper reads `SDK.game.settings.muteAudio`
  on init and follows `addSettingsChangeListener`; `PortalSdk.apply_mute`
  mutes the bus when it, an ad on screen or the game's own zero volume says
  so. Locally, `?muteAudio=true` sets it.
- **An ad mutes only once it starts** (`adStarted`), and the sound comes back
  on `adFinished` or `adError`. Ads are off in Basic launch whatever the build
  does; whether the Full launch carries them is Santtu's.
- **`SDK.init()` waits for the page body.** Called from the head it threw
  (`appendChild` of null) and the SDK never started, so no gameplay event
  reached CrazyGames before 1.84.

## Submitting a release (Game ID 227168)

CrazyGames has no public upload API, so the final step is a drag-and-drop of
unpacked files into the Developer Portal (`Game ID: 227168`, `Submit new version`).
`release.yml` builds and attaches `leash-resistance-crazygames.zip` on every
version tag; to download, unpack, verify size and SDK hooks and open the
folder in one command:

```
python tools/stage_crazygames.py v1.83
```

Then `Ctrl+A` the files in `build/crazygames-release/files/` and drop them
into the portal upload zone (with **Progress Save** on, **Mobile orientation**
set to **Landscape**, and **Mute audio through SDK** checked).

The form's **Update Notes** are read by CrazyGames' admins only, never by
players: say plainly what changed since the last build uploaded there, and
whether the SDK integration or the ads did.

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

From docs.crazygames.com/requirements/game-covers (checked 2026-12-12):

- Covers: landscape 16:9 at 1920x1080, portrait 2:3 at 800x1200 and square
  1:1 at 800x800. No borders, no text but the game's title, no icons or store
  logos. The portal puts its badges ("New", "Hot", "Updated") over each
  cover's top-left corner, and the dashboard marks that zone on an upload:
  the title stays out of it, and the script fails if it does not (its
  `BADGE_*` constants). Generated into `build/crazygames-covers/` by:
  ```
  godot\Godot_v4.7-stable_win64_console.exe --rendering-method gl_compatibility --path . --script res://tools/make_crazygames_covers.gd
  ```
- Preview videos: 1080p landscape (16:9) and 1080p portrait (2:3), 15 to 20
  seconds, at most 50 MB, silent, starting on the static cover, no black
  bars, logo cards, promo text or default mouse cursor.
- Size: at most 50 MB loaded before the first `gameplayStart` (20 MB for the
  mobile homepage), 250 MB and 1500 files in all.
