## 2026-12-23 - The website shows 1.87

- Every walk's screenshots, the chase films, the three gameplay clips and the
  dogs' portraits on the website are drawn again from the game as it is now.
  The deploy after 1.87 should have done it, and published the old pictures
  instead: `tools/site_media.sh` gave each shot two minutes, a shot on
  GitHub's machine went past that, and one lost shot throws away the lot.
- A shot now has seven minutes (`SHOT_TIMEOUT`), and `STAGE=DIR` keeps what is
  finished, so a run that fails picks up where it stopped. The deploy may take
  100 minutes, 75 of them drawing.
- The save clip starts nearer the bike lane. With 1.87's leash she caught her
  human before he was in the bike's way, which is not a save.
- El Gat's second picture stands the pair clear of him, at dusk, as the
  Store's does.
