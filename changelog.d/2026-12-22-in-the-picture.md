## 2026-12-22 - Nobody cut off by the side of the screen

- At the side of a walk half of the dog, or of your human, was off the screen.
  The view now leans a little to keep them both in it (`main.walk_cam_x`), and
  stands still everywhere else as before. Test: `tests/test_cam_sides.gd`.
- A score or a sound no longer prints over a speech bubble: it goes up above it
  (`PopsLayer._clear_of_speech`).
