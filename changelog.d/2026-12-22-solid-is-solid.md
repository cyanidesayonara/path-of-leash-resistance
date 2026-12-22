## 2026-12-22 - What is solid is solid to everybody

- Walkers, their dogs, tourists, the park's dogs and Brutus no longer walk
  through benches, lampposts, stalls and building corners. They were each kept
  to a hand-written list of what was in the way; now they read the same solid
  bodies you and your human bump into, and go round them (`systems/solids.gd`).
- The leash catches on what it looks like it should catch on. Its obstacles
  are now taken from the solid bodies too, so El Gòtic's fountain holds the
  strap at its rim, and nothing unseen beside it does. Every walk gets it.
- The van that uses El Gòtic's sinking bollards is solid. It stops and honks
  if you stand in its way, and the leash catches on it and on a raised bollard.
- Carmel's gun pits are on the walkers' routes.
- The phone sits under the brim of your human's sunhat, not on top of it.
- `tools/clip_audit.gd` and `tools/walk_bot.gd --clip` find who walks through
  what without anybody playing: 55 walks played by the bot, and nobody left
  inside anything. `tests/test_solids.gd` holds it.
