## 2026-12-13 - Quicker leash heave over furniture and reel-aligned drag arm

- Leash & furniture (`systems/leash_caught.gd`): tightened the furniture snag heave from 3.0 s to 1.2 s (`LET_GO_S`) with a 0.65 s lift window (`LIFT_S`), so straining against a cafe chair, table, or bench frees the rope promptly while lampposts keep their full grip for vaults and whirls.
- Human visuals (`entities/human.gd`): connected the dragged human's outstretched leash arm directly to the retractable reel position (`WHIRL_HAND`) so arm, fist, and reel always meet cleanly.
