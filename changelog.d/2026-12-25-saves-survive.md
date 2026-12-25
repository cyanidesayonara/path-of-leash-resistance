## 2026-12-25 - A save outlives a flat battery

- The save is written beside the old one and then put in its place, and the
  one before it is kept (`Game._write_records_file`). It used to be written
  straight over: a game stopped halfway left half a file, which read as a new
  player, and the next save made that permanent.
- One value of the wrong kind in a save costs itself. It used to stop the load
  there, so everything after it was lost with it.
- Test: `tests/test_save_whole.gd`, a save cut short in fourteen places.
