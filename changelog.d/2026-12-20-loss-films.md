## 2026-12-20 - A short film when a walk is lost

- A lost walk plays a short side-on film before its card, telling the card's joke (`intro/film_loss.gd`): the phone flying out of your human's hand and cracking three times, your human down a manhole with the phone finding its bars down there, down a cellar onto the delivery, her down a hole and pleased about it, both of them over the sea wall and bobbing up, or the chase's shadow falling over them. An iris closes on her and the card comes up. Like every film it is skipped by any key and never plays headless, for the autowalk, in a shot run or with `--no-films`.
- A walk is lost once: a second loss under its film or its card is ignored; a chase continue takes the card down, so the walk can be lost again.
- `tools/intro_render.gd` renders each as `loss_phone`, `loss_manhole`, `loss_cellar`, `loss_dog_hole`, `loss_edge` and `loss_chase`. Test: `test_loss_film.gd`.
