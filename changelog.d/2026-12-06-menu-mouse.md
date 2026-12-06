## 2026-12-06 - The mouse works in every menu

- Every menu takes the mouse (`hud/menu_pointer.gd`): hovering a row picks it, a click picks and confirms, a right click is BACK, the wheel steps a list, and the prompt bar's key caps press their actions. Clicking a walk's token on the walk select brings it up; clicking the one in view starts it. Settings step toward a click on a slider or choice. The pointer turns to a hand over anything it can press. A touch screen's emulated mouse is ignored, so a tap on DIG never also clicks the row under it.
- Fixed: clicking another walk's pin on the city map failed (the menu screen called the script's own `reload()` instead of the menu's).
- GET READY's portrait card no longer covers the start of the walk's subtitle.
- The prompt bar's backing is darker, so a lit window or a car under it no longer reads as part of it.
- On touch, the prompt bar names DIG for confirm rather than a TAP button that does not exist.
