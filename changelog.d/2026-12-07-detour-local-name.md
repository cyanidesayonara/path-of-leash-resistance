## 2026-12-07 - A canvas's center is not main

- El Colom's canvases named their center `m`, which `test_members_exist`
  reads as main, so 1.82's tag failed its full run on `main.x`. The center
  is `mid` now; nothing drawn changes.
