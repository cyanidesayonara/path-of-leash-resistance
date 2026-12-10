## 2026-12-10 - The web build's soundtrack downloads after the game starts

- The baked soundtrack (22 MB) is no longer in the web builds' first
  download. It is its own `music.pck`, fetched beside the game: at launch
  on itch and the website, and on CrazyGames once the first walk begins,
  since the portal counts what loads before play. The tests and tools are
  left out of the web pack too.
- The first download goes from about 70 MB to 46 MB (about 16 MB
  compressed), within CrazyGames' 50 MB and 20 MB marks.
- While the pack is on its way no track is synthesized, so a slow
  connection starts in silence rather than in stutter. If it fails, the
  tracks are synthesized as before.
