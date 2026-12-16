## 2026-12-16 - The terrain test samples inside the side walls

- `test_terrain` samples natural ground between the view's edges, where the side walls have stood since PR 885; it sampled from x 100, inside the walls, and failed v1.86's tag CI on four walks.
