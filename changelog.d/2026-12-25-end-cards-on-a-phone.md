## 2026-12-25 - The lost walk's card keeps to itself

- Losing a walk with a full tank left "BURSTING! GO MARK A SPOT" across the
  card. The banner now goes with the walk it was about.
- On a phone with large text the lost walk's card ran off the top, over the
  prompt bar and under BARK. It now stands between the buttons and above the
  bar, a little smaller when it has a lot to say.
- A sentence that takes two lines on that card is split evenly, so "back."
  no longer gets a line of its own.
- `tests/test_end_cards.gd` holds every way to lose a walk to it, in three
  languages and both text sizes, and taps R and BARK.
- A long shout on a phone no longer swells over HOP as it lands. The test for
  it had been failing on `main` since the off-leash games went in, because no
  pull request picked it: a change to what is drawn over the walk now picks
  the touch tests.
