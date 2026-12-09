# The tricks, reviewed

Backlog 1.83 item 6. Santtu, 2026-12-09: make the tricks fun and a little
challenging but doable, and cut any we no longer need. This note looks at
each one with numbers from the game as it is, says keep, change or cut, and
lists the changes in the order they land, one pull request each. Santtu's
play settles every one: a change that does not feel better goes back.

The numbers come from `tools/trick_inventory.gd` (every walk built headless:
its ledges, the swingable posts on its path, its water edges, open holes and
bollards) and from the code's own thresholds.

## What the walks offer

| What                | Walks that have it | Notes                                  |
|---------------------|--------------------|----------------------------------------|
| Posts to swing on   | 55 of 55           | at least 3 on every path, often dozens |
| Bollards to hop     | 54 of 55           | 4 to 18; Els Àngels' are flat skateboards |
| Ledges to grind     | 12 of 55           | Montjuïc has 32, most have none        |
| Water edges         | 25 of 55           | the sea walks have about 20 each       |
| Open holes          | 3 of 55            | El Carrer 10, El Solar 4, El Diluvi 3  |

The rope's tricks (the swing, the whirl, the slingshot, threading the
needle) are possible on every walk. The grind is on fewer than a quarter of
them. That decides most of what follows.

## The brink (`systems/teeter.gd`): change

A brink starts whenever she reaches water or a hole at over 210 px/s. Her
ordinary trot is 330, so **every** run into the sea or a pond wobbles her
first, wanted or not, on 25 walks. Surviving it scores BALANCE, a combo
trick; failing costs the combo and drops her in, which she loves. At the
water it is a toll on something the game otherwise celebrates (Millie loves
water, El Diluvi pays for splashes). At a hole it is the right thing: a fair
last chance before the walk ends.

- **Water: cut.** She runs straight in, as a dog does: a splash, paws wet,
  your human dragged to the edge. The pond and the sea stay the leash's
  trouble, not a balance test.
- **Holes: keep**, unchanged: the wobble before a manhole or a cellar is the
  telegraph the design contract asks for (nothing hurts without warning).
- **BALANCE leaves the combo's tricks.** Not falling down a manhole is not a
  trick; it is not dying. It still scores as business (keeps a chain alive).
- **The First Walk's "The brink" lesson: cut.** It taught a wobble at a pond
  that no longer wobbles, for a hazard 3 walks have. The first real brink
  explains itself once, as a tip (`Game.tips_seen`), as the ledge does.

## The ledge (`systems/grind.gd`): keep, now with the hop

The balance is real skill: a fixed wobble you learn, counter-steered. The
mount was the problem, and the hop (PR 813) fixed it. What is left is
supply: 43 walks have no ledge. Not a trick change; the walk passes in item
8 add ledges where a walk has something built to be ridden (a kerb-height
wall, a planter, a long bench back), never painted on.

## The swing and the whirl (the rope's tricks): keep, one fix

These are the game's own: the real rope round a real post, the human flung
off the far side. They work on every walk. The snag found in the tutorial
pass: a swing leaves the leash wrapped round the post (your human about
260 px off it), so she has a short rope until she backs round it, and a
player who does not know why just feels held. The tutorial alone explains it
("LEASH CAUGHT! BACK AROUND THE POST").

- **Change:** the same hint on every walk, once a walk. Played with real
  input, the catch that holds her is as often a bench as a post, and the
  snag moves from frame to frame as the rope wraps, so the rule is what the
  player feels: the rope caught on something solid, the leash taut, and her
  pulling but getting nowhere (her headway over half a second, since held by
  the rope she jitters) for two seconds, no swing or whirl going. Then the
  shout says "LEASH CAUGHT! GO BACK AROUND IT". No ghost arrow: the shout was
  enough in the First Walk. The rope is never faked; the player is told what
  it is doing (`systems/leash_caught.gd`).

## Saves, braced, close shaves: keep

The save (pulling your human out of a bike's way) is the leash game at its
best and is on most walks. No change.

## The combo (`systems/combo.gd`): change

A chain starts only with a trick and only tricks multiply it. On the 43
walks without a ledge, the tricks within reach are the swing, the whirl and
the save. Meanwhile the walks' own skill moments, the dodges (DODGE alone is scored in 32
places, besides BALCONY DODGE, SUITCASE DODGE, SUPERILLA DODGE, WAVE
DODGED and the flume's), are business:
they keep a chain alive but cannot start one. A dodge is the most common
skill the walks ask for, and it is the one the combo ignores.

- **Change:** every DODGE (and WAVE DODGED, the flume) becomes a trick: it
  starts and multiplies a chain. Business (sniff, mark, hello) stays
  business. The combo then grows on every walk from what that walk already
  asks of her, without new spots.
- The WINDOW (4 s) stays: with dodges counted, it is enough to chain.

## Moods, leading, the reel: no trick change

- **Moods** (item 3): rare outside chases. The grand review (item 7) looks
  at them with everything else; nothing here.
- **Leading your human:** works, and the First Walk teaches it. Few walks
  ask for it; that is a goals question for the walk passes, not a mechanic
  change.
- **The reel's "Click!":** no longer purely random. Its clicks are scaled by
  your human's patience (the leash conversation), so walking nicely earns
  slack. Kept; the grand review checks whether players notice.

## The order

1. The brink: water cut, holes kept, BALANCE out of the tricks, the lesson
   cut and a first-brink tip.
2. Every dodge a trick.
3. The leash-caught hint on every walk.

Each one ships with its own feel card and is played before the next starts.
