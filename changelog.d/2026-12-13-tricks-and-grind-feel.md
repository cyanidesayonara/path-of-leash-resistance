## 2026-12-13 - Count every grindable rail as a combo trick and sharpen grind counter-steer

- Added the 5 missing rail trick names (`LEDGE GRIND`, `BARRIER RUN`, `SCAFFOLD RUN`, `BALUSTRADE RUN`, `PARAPET RUN`) to `Combo.TRICKS` so grinding Els Àngels' ledges, Dia de Partit's barriers, Les Obres' scaffold, Horta's balustrade and Les Aigües' parapets all count toward dares and push chains past `BUSINESS_CAP`. Held in sync with `systems/rails.gd` by `tests/test_combo.gd`.
- Increased grind counter-steer authority (`Grind.CORRECT` `5.4 -> 6.6`) so recovering from a deep lean feels responsive and fair while the time ramp still keeps every ride finite.
