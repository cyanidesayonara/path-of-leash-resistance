## 2026-12-06 - CrazyGames portal export preset and SDK bridge

- Added `systems/portal_sdk.gd` (`PortalSdk`), a CrazyGames SDK v3 bridge gated by `OS.has_feature("web") and OS.has_feature("crazygames")` so desktop, Microsoft Store, itch.io and Android builds remain 100% ad-free no-ops.
- Wired `gameplay_start`, `gameplay_stop`, `happytime` and 3-minute-cooldown between-walk `midgame_ad` hooks into `hud/menu_flow.gd` and `systems/goals.gd`.
- Added the separate `Web (CrazyGames)` export preset (`[preset.3]`) to `export_presets.cfg`, documented export and submission in `docs/crazygames.md` and added `tests/test_portal_sdk.gd` (registered in `tests/ci.d/portal-sdk.txt`).
