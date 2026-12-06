## 2026-12-06 - City-map walk select

- Added `systems/city_map.gd`, a stylized Trencadís map of Barcelona and Catalonia with geographic pins for all 56 walks, Mediterranean coastline, Collserola ridge, Besòs river, active-chapter route trail, boss/chase/mastery markers and directional navigation.
- Wired the City Map view into `hud/menu_flow.gd`, `hud/menu_screen.gd`, `main.gd` (including `--shot-menu=city_map`) and `hud/i18n.gd` (`en`/`ca`/`es`), toggled from walk select via the `goals` action.
- Added `tests/test_city_map.gd` (1,665 checks, registered in `tests/ci.d/city-map.txt`).
