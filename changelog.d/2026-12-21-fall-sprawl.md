## 2026-12-21 - Your human falls flat

- A fall now reads from above: your human lies sprawled on the ground, legs out behind, arms flung wide, the phone skidded out of reach past their hands, and a ring of dust kicked up as they land, where they used to be the standing pose turned on its side (`_draw_fallen_body`, `FALL_TIME`, `FALL_SETTLE`, `FALL_DUST_T` in `entities/human.gd`). Same batch, no draw call added.
- `tools/pair_capture.gd`: a `fall:S` step knocks your human down where they stand, to judge the fall up close.
- `tools/entity_lineup.gd` runs again (the dare giver's setup had changed under it).
