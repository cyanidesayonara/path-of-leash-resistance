## 2026-12-06 - Character, NPC and world life polish

- Tilted rain umbrellas into wind gusts with subtle gust wobble (`main.gd/_brolly_canopy`).
- Added night phone-screen glow and face illumination to NPC owners (`entities/human_appearance.gd`).
- Added cold-weather breath puffs in snow for both dog and human (`entities/dog.gd`, `entities/human.gd`).
- Added speed- and wind-reactive bandana flutter while keeping `preview_mode` static (`entities/dog.gd/_bandana_points`).
- Added `tests/test_character_life.gd` (registered in `tests/ci.d/character-life.txt`).
