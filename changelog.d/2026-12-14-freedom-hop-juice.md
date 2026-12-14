## 2026-12-14 - Fix off-leash hop jump arc and add agility jump/tunnel feedback

- Off-leash spaces (`systems/freedom_games.gd`): fixed `FreedomGames.tick` overwriting `dog.hop` to `0.0` while the dog is mid-hop, so tapping hop in dog parks, beaches, and plaças now shows its full jump arc; added paw dust puffs and whoop audio to agility jumps and tunnel exits.
