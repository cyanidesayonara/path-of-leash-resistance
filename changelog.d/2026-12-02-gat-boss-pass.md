## 2026-12-02 - Boss pass: El Gat

- El Gat (`systems/boss_gat.gd`) now lands clear of his start plinth after
  waking and pushes clear of benches, terraces, palms, the kiosk and his
  plinths while prowling, skidding, chasing yarn and retreating (`0 ghost,
  0 standing, 0 unlisted` in `tools/threat_ghosts.gd`).
- Polished `entities/bronze_cat.gd` to match the real Gat de Botero: warm
  burnished bronze shading, elongated barrel and chest, smaller stub ears,
  fuller cheek pillows and chin, stiff cast-bronze whisker rods and a
  rubbed-gold nose.
- The boss banner now stays on the fight across prowling, skidding and
  leg-wrapping in all three languages instead of falling back to dog chores.
- Updated `tools/boss_shots.gd` to skip intro/victory films and added solids
  and banner regression checks in `tests/test_boss_gat.gd`.
