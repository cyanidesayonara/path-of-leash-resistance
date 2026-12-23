## 2026-12-23 - The fair's turnstiles let your human through

- The turnstiles on Atraccions, solid since the last change, had lanes 30 px
  wide and your human is 30 px round: they jammed there. There is now one
  cabinet between each lane and the next, and each lane is 66 px.
- `tests/test_reach.gd` checks that your human has a way to every gate, and
  that no two things a walk stands on the path leave a gap too tight for them.
