## 2026-12-03 - Text polish: every line in the game's voice

- Sounds and exclamations over the world start with a capital ("Treed!",
  "Quack!", "¡Al árbol!"), in every language; scores keep their lower-case
  word on the chip ("marked! +3").
- New subtitles for five walks, a line about the place rather than a list:
  Girona ("Painted houses along the Onyar"), Rambla del Poblenou ("Horchata
  under the plane trees"), Les Tres Xemeneies ("Skate ramps under the
  chimneys"), Santa Coloma ("A steep market and a domino game") and Els
  Encants ("Flea market under a mirror roof"), in Catalan and Spanish too.
  El Laberint d'Horta's Spanish subtitle was half Catalan.
- Goals: "Kiss the lioness's behind" (it read as a preposition) and "Sniff
  3 houses along the Onyar". The snorkeler's dare offer is short again.
- The two off-leash signs whose gloss started in lower case, the walk
  card's hints and the results card's Phone label start with a capital;
  three Spanish lines gain their opening marks; the combo lesson loses a
  serial comma, as does 1.79's What's new.
- `tools/text_lint.py` checks every entry and subtitle for serial commas,
  British spelling, lower-case starts, Spanish opening marks and stray
  space, on every push (CI's attribution job). The website follows the new
  subtitles and goals.
