## 2026-12-13 - CrazyGames cloud-save timing and game-over gameplayStop

- CrazyGames: a returning player opening the game on a fresh browser no longer has their cloud save blocked by `portal_first_launch` saving before `SDK.init()` finishes; `portal_landed` now persists once the Data module is ready if no cloud save exists.
- CrazyGames: losing a walk (`_death`) and leaving the tutorial for the first walk (`to_first_walk`) now call `PortalSdk.gameplay_stop()` immediately.
- Fixed a duplicate word ("snow snowcat") in `README.md`.
