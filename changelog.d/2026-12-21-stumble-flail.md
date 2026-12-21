## 2026-12-21 - Your human stumbles like it

- A stumble now shows from above: your human's arms fling out and wheel, the phone is juggled in their hands and the body lurches the way they were thrown, easing back to the walk as they find their feet (`STUMBLE_FLAIL`, `STUMBLE_LURCH`, `STUMBLE_FADE` in `entities/human.gd`). They used to stagger in the plain walking pose. Same batch, no draw call added; the stumble itself plays as before.
- `tools/pair_capture.gd`: a `stumble:S` step shoves your human sideways, to judge it up close.
