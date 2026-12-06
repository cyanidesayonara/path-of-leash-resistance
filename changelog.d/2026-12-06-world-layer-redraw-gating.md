## 2026-12-06 - World layer and idle menu redraw gating

- Performance: throttle steady-state redraws in floating pops, detour gallery and cable-car layers to 30 Hz, skip daytime lamp-layer checks when lamps are off, and throttle settled idle menus to 20 Hz with instant input redraws.
