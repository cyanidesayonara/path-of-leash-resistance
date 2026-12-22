## 2026-12-22 - Trees, lamps, litter and the people with dares

- Every person with a dare is redrawn in the outline and shading the dogs
  have, with the thing they do in their hands: the baker's tray, the potter's
  wheel, the juggler's clubs (`entities/challenger_cast.gd`).
- So are the squirrels, rats, cats, pigeons, gulls, parakeets, ducks and
  tourists (`entities/critter_art.gd`).
- Litter and food read as what they are. The white cubes on the path were
  takeaway boxes; now they look like it, and so do the cans, bottles, bags,
  peels and everything there is to eat (`entities/junk_art.gd`).
- Every tree, bush, palm and street lamp is redrawn, each kind of tree with its
  own leaves and shape (`world/woods.gd`, `world/lamp_art.gd`).
- No lamp or tree stands in a bike lane, a road, water, a doorway or another
  tree. La Rambla, Montjuïc, Vic, Santa Llúcia, El Diluvi, La Ronda, Tarragona
  and Sitges had some that did, and gate piers and masts on two walks had
  leaves on them. The hole to dig at Els Àngels is out of the fountain.
- `tools/post_audit.gd` finds a misplaced one on any walk, and
  `tests/test_post_places.gd` keeps them out.
