## 2026-12-13 - Hop input buffer and surface-tinted takeoff/landing puffs

- Added a 0.12 s input buffer (`Hop.BUFFER_S`) to `systems/hop.gd` so tapping hop just before landing or cooldown ends fires cleanly on the next frame instead of being dropped.
- Added batched surface-tinted paw dust puffs (`dog.hop_puff_t`) on hop takeoff and landing (zero extra draw calls) and a softer bump sound when a small dog hops into a bollard too tall for her.
