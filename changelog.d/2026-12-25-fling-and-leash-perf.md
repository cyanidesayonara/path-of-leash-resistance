## 2026-12-25 - Fling keeps the dog in line, and the leash runs lighter among posts

- When your human was flung off a post with a big overrun on the leash, the
  hard cap hauled the dog by the whole overrun in one frame, throwing her past
  the post and bouncing her back and forth by hundreds of pixels on Tarragona,
  Sant Pau and the Camí de Ronda. Capping each frame's hard-cap step to one
  rope segment keeps her trailing in one clean line; ordinary tugging, whirls
  and flings are unchanged.
- The leash solver caches per-chunk obstacle lists across iterations, prefilters
  wall rects against the rope's bounds and gathers bend obstacles only when a
  joint actually bends: Vic, Tarragona and the Camí de Ronda spend less time in
  the leash solve, with bit-identical movement across 33,000 compared steps.
- Measured the mascots (`entities/mascot_threat.gd`) and El Gat's scenery
  (`systems/boss_gat.gd`) and crossed them off the backlog.
