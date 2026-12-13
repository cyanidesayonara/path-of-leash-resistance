## 2026-12-14 - Brink balance, close calls and Duna bench leaps count as tricks + dare progress chime

- Tricks & combos (`systems/combo.gd`, `systems/dog_skills.gd`, `hud/i18n.gd`): added `BALANCE` (brink saves), `CLOSE` (close-call dodges), and `BENCH LEAP` (Duna's standing bench leap) to `Combo.TRICKS` so they extend combo chains, refill zoomies, and count toward dares; added takeoff/landing paw dust puffs to Duna's bench leap.
- Dares (`main.gd`): added a subtle ascending chime on each trick landed during a live dare so progress toward the target reads by ear as well as on the card.
