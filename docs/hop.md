# The hop

Backlog 1.83 item 5. Santtu, 2026-12-09: "you should hop onto a ledge, and
being able to hop a short distance would help you leap over some objects;
the human would still have to go around or barrel through; different dogs
would have somewhat different abilities."

This note says what the hop is, how it meets everything it touches, and what
the prototype on one walk will prove. Numbers are starting points to tune by
play, not argument.

## What it is

One button: she hops a short way in the direction she is moving (or facing,
standing still). A hop is a tap, never held, and always the same shape for
the same dog, so it can be learned.

- **Short and quick:** about 0.35 s in the air and 55 to 95 px along the
  ground, depending on the dog. Modest on purpose: most dogs are not big
  leapers (Santtu, 2026-12-09). She cannot steer in the air; she lands where
  she meant to.
- **Over low things:** while she is up, she passes over what a dog can clear
  (below). She lands on her feet and runs on.
- **Onto ledges:** a hop that lands on a grindable (`systems/rails.gd`) puts
  her up on it and starts the ride. This replaces today's mount (running
  along it with the zoomies on), which nothing on screen explains and which
  the First Walk had to teach as a card.
- **Free, with a short rest:** no meter, a 0.25 s cooldown after landing,
  so it cannot be mashed into flight.

## What she can clear, and what she cannot

The game already has the reverse rule: `LOW_LAYER` (collision bit 8) holds
things the owner steps over and only she goes round (El Bosc's fallen
trunks, the First Walk's benches). The hop adds its mirror, a `HOP_LAYER`:
things that stop both of them on foot, which she alone can hop. While she is
in the air her collision mask drops `HOP_LAYER` (and `LOW_LAYER`); everything
on layer 1 stays solid to her always.

Hoppable, by height, so a dog's size decides (Santtu, 2026-12-09: about
knee to waist height at most, and the small dogs not even that):

| Class  | Things                                                         | Who clears it |
|--------|----------------------------------------------------------------|---------------|
| low    | kerbs and path edges, puddles and mud patches, fallen trunks   | every dog     |
| medium | bollards and hydrants, planter rims, low walls, the agility course's jumps | medium and large dogs |

Never hoppable: benches, chairs and anything else higher than a bollard,
buildings and walls, stalls and vans, trees and lampposts
(the rope's own poles: hopping them would make swings and tetherball
pointless), fences, water wider than a puddle, people and animals, bikes and
traffic. A hop into one of these is cut short against it, as a run is: a
bump, not a pass.

A hop may not end inside anything solid. If the landing spot is blocked she
stops short at the last clear point along the hop.

Puddles and mud: a hop over one does not wet or muddy her (the surface under
her is read only on the ground). That gives "get your human home dry" goals a
skill, and costs them nothing.

## The rope stays honest

The leash is the game's physics and it is not lifted by a hop
(`entities/leash.gd`: segment against circle, every frame). She clears a
bollard; the rope from her to your human still meets the bollard and wraps
it, exactly as if she had walked round it. That is the point Santtu made:
your human has to go round, or is hauled into it. It also makes the hop a
way to snag the leash on purpose.

At the end of a tight leash the rope wins: a hop away from your human on a
taut leash is pulled up short (`taut_amount` above 0.5 cuts the hop's
length in proportion), with a small yelp. A hop toward them is never cut.

## Your human

Never hops. They go round what she cleared, or are hauled into it by the
rope and stumble over it, as on any walk. Things that already give way
(Les Atraccions' stanchions) still topple. No new rule for them.

## How it meets the other verbs

- **Zoomies:** a hop with the zoomies on goes 1.3 times as far, never
  higher: a small dog still clears only low things.
- **Dig in:** planted, she does not hop. A hop is the opposite of planting.
- **Tumbling, a brink, a squat, a carry:** no hop while tumbling, teetering,
  squatting or with something big in her mouth (the tug rope).
- **The swing and tetherball:** untouched. Poles are never hoppable, so the
  rope's tricks keep their posts.
- **The grind:** a hop onto a rail mounts it from any angle; her speed
  along the rail is what she rides with, at least the ride's minimum. Can
  the old run-along mount stay as a second way on? This note says no: one
  way on, the deliberate one (see the open questions).
- **Saves:** a hop is not a save and does not count toward one.
- **Free areas:** the agility course's jumps (`systems/freedom_games.gd`)
  today hop her automatically as she crosses them ("Hup!"); with the
  button they become her jump to make, and a missed one is a fault.

## Each dog

Reach is her size, and a little of her agility stat (`Game.STAT_NAMES`):
each agility level adds about 5 px of length, never height. Starting points:

| Dog    | Breed              | Size   | Length | Clears          |
|--------|--------------------|--------|--------|-----------------|
| Tito   | Chihuahua          | small  | 55 px  | low             |
| Mochi  | French bulldog     | small  | 55 px  | low             |
| Perla  | Ratonero bodeguero | small  | 65 px  | low             |
| Millie | Mongrel            | medium | 75 px  | low and medium  |
| Bruna  | Gos d'atura        | medium | 80 px  | low and medium  |
| Pipa   | Galgo              | large  | 95 px  | low and medium  |
| Duna   | Podenco            | large  | 95 px  | low and medium  |

The wardrobe's stats card shows the hop's reach beside agility.

## How it reads

- The agility course already draws a hop (`dog.hop`, `HOP_S` 0.36 s and
  `HOP_H` 15 px in `systems/freedom_games.gd`): her body lifts off its
  shadow and stretches, then lands. The button reuses it, its height scaled
  by the dog.
- A puff of dust on take-off and landing, and a short sound for each, pitched
  by size.
- Nothing on the HUD: no meter, no new sign. A hoppable thing is known by its
  height on screen; whether it needs a tint or an outline for the first few
  walks is a question for the prototype.

## Controls

- **Pad:** right shoulder (RB). LB is grab, so the two shoulders become the
  pair of "body" moves.
- **Keyboard:** V, under the thumb's reach from SPACE.
- **Touch:** a HOP button beside DIG, shown when walking.

Rebindable like every action (`Game.REBIND_ACTIONS`), and named in text only
as the `{hop}` token (`hud/prompts.gd`).

## The prototype

**El Parc** (`park`): its flowerbeds' clipped hedges are already grindable on
both long sides, it has 4 benches and 6 bollards, puddles when it rains
(`--weather=rain`), and it is early in the campaign. Done when, played with real input:

1. a hop onto each hedge starts a ride, from the side and from the end;
2. she hops a bollard and the rope wraps it, your human going round or
   hauled into it;
3. a puddle is cleared dry, and a hop into a bench's back is cut short;
4. the hop at the end of a tight leash is pulled up short;
5. Tito clears a puddle but not a bollard; Duna clears both.

Tests: a headless `test_hop.gd` for the layer rule, the landing rule, the
rope, the taut-leash cut and each dog's reach. Then the First Walk gets a hop
lesson (on its ledge, replacing the zoomies mount) and every other walk's
hoppables are their own backlog items, one walk at a time.

## Decided (Santtu, 2026-12-09)

1. The button: RB on a pad, V on the keyboard, a HOP button on touch.
2. The old grind mount goes: the hop is the one way onto a ledge.
3. No dog hops a bench: knee to waist height at most, small dogs less.
4. Traffic stays solid; a hop is never a dodge.
5. Duna's bench leap (`systems/dog_skills.gd`) stays: it is her skill, the
   one exception to the rule above.
