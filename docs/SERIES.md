# The Path of Leash Resistance series

One file, copied word for word into each game's repo as `docs/SERIES.md`:
Path of Leash Resistance (PoLR 1, 2D, Godot, shipped), Path of Leash
Resistance 2 (PoLR 2, polished 3D, Godot) and the Roblox spinoff
(polr-roblox, blocky 3D). It says what makes the three one series. Each
game's own art direction (PoLR 2's `docs/ART_DIRECTION.md`, the spinoff's
`docs/PLAN.md` and `docs/kickoff.md`) decides how it looks within this.

Agreed with Santtu on 2026-12-16. The master copy lives in PoLR 1's repo;
change it there first, then copy it into the other two in the same day, so
the three never disagree. A rule here outranks a game's own docs: where one
contradicts this file, fix that doc or bring the conflict to Santtu.

## What is shared and what is not

**Shared, in all three:** the name and the logo's lettering and colours,
Millie, your human's look and part, the Trencadis palette and how it is
used, the fonts, the voice, the leash as the hero, and a real,
specific Barcelona.

**Each game's own:** how it is rendered (PoLR 1 flat vectors, PoLR 2 a
toy-town diorama, the spinoff Roblox parts), the camera, the places, the
rest of the cast, and everything about play. The sequel and the spinoff
should read as the same characters and the same brand made in a new
medium, the way a 2D cartoon and its toy line do: same silhouettes, same
colours, same markings, new material.

## The name and the logo

- The names: "Path of Leash Resistance", "Path of Leash Resistance 2" and
  the spinoff "Leash Party", always with the line "A Path of Leash
  Resistance game" near it on its pages and title.
- The logo is PoLR 1's box-art wordmark (`tools/make_store_art.gd` draws
  it; see the Store box art and poster): three stacked lines fitted to one
  measure, PATH OF small, LEASH the biggest word, RESISTANCE under it, in a
  heavy grotesque, tilted slightly upward toward the leash's pull.
- Its colours: LEASH in the leash's terracotta red `#bd4733`, the other
  lines in dark brown ink `#452617`, every letter outlined in cream
  `#fff7e0` with a drop in warm brown `#734024`.
- The 3D upgrade keeps all of that: the same words, stacking, proportions,
  tilt and colours, extruded into chunky letters with the cream outline as
  a bevelled rim and the brown drop as the depth. PoLR 2 adds a big "2"
  beside or under RESISTANCE in the LEASH red. Leash Party sets its own
  two words the same way: LEASH the big word in the same red, PARTY under it
  in the ink, "A Path of Leash Resistance game" small above or below in the
  ink. Its version may be built from parts, as long as it still reads as
  the same lettering.
- Never: a different typeface for the title, the words restacked, a new
  colour for LEASH, or the logo over a photo.

## Millie, the series' dog

The real Millie, Santtu's dog. Anyone who played one game must know her in
the others at a glance, from above and from behind.

- A black mutt, medium-small, long-legged, deep in the chest and thin in the
  waist. Fur near black `#242124`, a darker underside `#141417`; silver hairs
  where the light catches her thighs and shoulders.
- **Her head is clearly paler than her body**: grizzled grey-brown, an old
  face on a young dog. Crown and cheeks near `#6b6764`, muzzle `#9e9994`, and
  a wiry tan beard `#997a5e` along the jaw.
- The crown never lies flat: a tuft of pale wisps going their own way. The
  outline of her head is scruffy; the outline of her body is smooth.
- Ears black, set high, **never doing the same thing**: one flies out
  sideways, the other folds over with its tip forward.
- A white blaze on the chest; dark feet with white toes. A long black tail
  that feathers out toward the end and is carried in a curve.
- Over the collar, on a walk, a red and black harness with a grey reflective
  stripe and a steel ring.
- **Her red collar `#b82924` with a yellow tag.** The collar is her
  signature in every game, art and logo. PoLR 1's icon, box art and poster
  (`tools/make_icon.gd`) show her with it and are the face for all three.
- Big round eyes, a white, an amber-brown iris `#6b3d1a`, a large pupil and a
  catchlight, in a dark surround under pale wiry brows; in cartoon moments (films,
  key art) the big googly eyes of PoLR 1's films.
- Scrappy, curious, a bit of a menace with a good heart. She never talks.
- In the spinoff she is built from parts with no commissioned art, but she
  is still Millie: black body, the folded high ears, the grey muzzle and
  grizzle, the white blaze and toes, the red collar and its yellow tag.

## Tofu, the cat of the house

The real Tofu, Santtu's cat. In the games she gets out, sits where the dog
can see her, and is home first.

- A small dilute calico, **mostly white**: face, chest, legs and belly
  `#f2ede6`. Never a brown tabby.
- Ginger over her back `#cc8f5c`, with smoky grey patches `#6e6969` along the
  spine, no two the same shape.
- A smoky grey cap split up the middle by a peach blaze `#e6b88c`, ginger
  creeping in on her left; a white muzzle, a pink nose, long white whiskers.
  Ears lined with pink, one grey and one ginger.
- Yellow-green eyes `#bdd157`, a slit pupil that goes wide when she is off.
- A thick ginger tail ringed in grey, paler at the tip.
- Outdoors, a **hot pink harness `#ed3385`** bound in black: pink is Tofu's
  colour as red is Millie's.
- Unbothered. She watches; she never hurries unless it is funnier.

## How people and animals are drawn from above

One light, from the upper left; a thin ink line round the outline; the form
shaded round, never in flat bands; legs and paws that show; the same bright
eyes on everybody (`entities/form.gd` in PoLR 1, `tools/model_sheet.gd` for a
sheet of all of them). A 3D game keeps the proportions, colours and markings
above and lets its own light do the rest.

The other dogs (PoLR 1's Pipa the galgo, Mochi the French bulldog, Bruna
the gos d'atura, Tito the chihuahua, Perla the ratonero and Duna the
podenco) may appear in any game. Where one does, she keeps her breed, her
coat and her name; the sequel's and spinoff's own new dogs share Millie's
family look (proportions, eyes, outline) rather than a new style.

## Your human

Always "your human", never named. An adult on autopilot, eyes on the phone:
dumb but likeable, never mean, the deadpan straight man while chaos happens
around them. Reads at any distance as head, phone and a scrolling posture.
Holds a retractable leash reel in one hand and the phone in the other.

The default look is PoLR 1's "him": short brown hair `#6b4026`, a blue
shirt `#3d73c7`, dark slate trousers `#40455c`, off-white sneakers
`#f2ede0`. PoLR 1 also has "her" (ponytail, a rose shirt) and random new
looks; a game may let players change the look, but its first screen, its
key art and its store pages show the default him with Millie.

## The palette

Trencadis, Gaudi's broken-tile mosaic, as in PoLR 1's `hud/ui_kit.gd`:

| Name | Hex | What it means |
|---|---|---|
| Navy | `#14203d` (deep `#0b1430`, raised `#1d2c52`) | UI ground, shadow tint, night |
| Cream | `#f4f1ea` | text, lit stone |
| Saffron | `#ffb020` | the primary accent: goals, highlights, what to do next |
| Turquoise | `#1fc9b7` | interactables, water, mosaic |
| Magenta | `#e5487a` | danger, telegraphs, festa |
| Leaf | `#8bcb3c` | good, done, met |
| Coral | `#ff6b5a` | bad, lost, failed |

Accents are rare and mean something; the world is warm stone, terracotta,
cream and faded green with navy shadows. Shadows are tinted navy, never
grey. Accents never decorate a character (at most a touch on a bag).

## The leash

The rope is the hero of every game and the most saturated thing on screen.
Each game picks its own default leash colour (Santtu, 2026-12-16): PoLR 1
draws it in her collar's colour, so red for Millie; PoLR 2's default is
saffron; Leash Party chooses its own. Where players are told apart by
colour, a player's leash and their dog's collar share it, so a pair reads
as one.

## Type and voice

- Fonts: Bricolage Grotesque for headings and the display face, Inter for
  body text (both OFL, in PoLR 1's `fonts/`).
- The voice, from PoLR 1's AGENTS.md: dry, fond, from the dog's side of the
  leash; American English; short. Say "leash", never "lead", and "your
  human" for the owner. Shouts and banners in capitals; every sentence a
  player reads starts with a capital. No serial comma. No emoji anywhere.
- Places named in Catalan, accents and all, with an English gloss.

## Barcelona and the bosses

- A real Barcelona, specific rather than generic: panots on the pavements,
  trencadis, modernista ironwork, persianes, laundry on balconies, pilones
  and paperera bins. No real brands, clubs or transit logos; no flags.
- PoLR 1's statue animals (El Mamut, El Drac, Els Lleons, La Lleona, El Gat)
  are the series' bosses: cartoonishly menacing to a dog (a brow, a glare,
  red eyes when furious), never gory. Where one returns, it keeps its
  statue's silhouette and its name.

## Not shared

- No game reuses another's assets raw: each builds its own in its medium.
- None of this asks the spinoff for commissioned art (its decision 6 still
  holds for meshes and art); it asks for the same character, colours and
  logo, built from what Roblox allows.
