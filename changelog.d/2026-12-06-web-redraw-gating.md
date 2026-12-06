## 2026-12-06 - HUD and weather redraw gating

- Performance: throttle steady-state HUD, goals card, event feed and screen-space weather overlay redraws (30 Hz / 15 Hz) while keeping state changes and shot mode immediate, cutting per-frame ShapeBatch rebuilds on WebGL.
