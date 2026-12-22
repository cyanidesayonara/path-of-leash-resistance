## 2026-12-22 - The sound effects, made again

- Every sound effect is new (`audio/foley.gd`). A bark is a throat: a short
  growl, the mouth opening on the loud part, and a puff of air after it. Each
  of the seven dogs has her own size of head, and three takes, so barking twice
  is not the same bark twice. It was two falling tones.
- Thirteen effects were the same burst of white noise, played at up to twice
  its speed for some sixty different things. A shoulder, a suitcase, a
  volleyball, a trolley, a glass, a petanca ball, a jackhammer and a statue
  breaking its plinth each have their own sound now, and none has much in the
  range that hurts.
- Six sounds the game played did not exist, so nothing was heard: bumping into
  someone (22 places), the creak, the pop, the prize, a thump at Els Encants
  and the dogs' hello.
- What borrowed the wrong sound has its own: people cheer where a police siren
  went, thunder and wind are not a stadium, a statue about to fall strains, and
  your human says "whoa" going down a manhole.
- Exports play the effects from `music/fx`, baked with the soundtrack
  (`tools/bake_music.gd`), so a launch makes none of them. The editor makes
  them on a thread.
- `tests/test_foley.gd`: every sound named anywhere in the game exists and is
  played, and none is harsh, clipped or clicks.
