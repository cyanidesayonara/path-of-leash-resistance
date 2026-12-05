## 2026-12-05 - Atmosphere, lighting and surface shader polish

- Added warm night/dusk/dawn halation bloom, golden-hour light shafts, layered water caustics, stone micro-bevel relief, animated wet-puddle ripples and storm sheet-lightning lift (gated by `Game.flashes`) to `hud/grade.gdshader` and `systems/sky.gd`.
- Added inner lamp-pool cores, hazy fog/calima coronas and soft wet-paving reflection columns to `world/light_layer.gd`.
- Added `tests/test_atmosphere_polish.gd` (registered in `tests/ci.d/atmosphere-polish.txt`).
