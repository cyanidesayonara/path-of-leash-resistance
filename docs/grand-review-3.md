# The third review: 1.86, polish only

December 15-16, 2026. After 1.85, while CrazyGames reviewed the game, Santtu
asked for one more release with no new features: "real solid and glitch
free", tested over several rounds before the tag. This is what the rounds
played, what they found and what is left. The first two reviews are
`docs/grand-review.md` and `docs/grand-review-2.md`.

## How it was played

- **`tools/walk_bot.gd`** over every walk, twice. The beginner's route as
  before, plus seven odd routes added for this review (`--route=`): `back`
  (the wrong way from the start line), `turn` (for home a third of the way
  out, then thinks better of it), `retrace` (out of the off-leash space at
  once, then back in), `idle` (standing still at the start and on the way
  home), `pause` (pausing mid-walk and off the leash), `mash` (random
  buttons, seeded by the walk) and `overshoot` (back up the path from the
  door). Round one 440 walks on main after PR 884, round two 440 on main
  after PR 886. When the bot's human gets nowhere for 20 s it saves a shot
  and what the leash was wound on.
- **`tools/boss_bot.gd`**, new: it fights each of the five bosses with real
  input (up the path until he wakes, round him, out of each warned attack,
  to his face to bark when he is dazed, round his legs in the last stand)
  and reports her or your human inside him, him inside a solid or off
  screen, a fight stuck in one state, and any banner that is not the
  fight's. About 70 fights over the two rounds.
- Every boss's beats captured and judged by eye (`tools/boss_shots*.gd`).
- Santtu's reports: she runs off screen in the First Walk, and she stood on
  El Mamut's snout and tusks.
- The web build at CrazyGames' smallest frame, 821x462, with the web menus
  (`--no-exit`): the main menu, the walk select, GET READY, a walk, the goal
  list, a boss walk, pause and results. All fit.
- `tools/crook_audit.gd`, new: narrow gaps between solids, where a body could
  wedge. 240 pockets, most harmless: a list to look at, not acted on.

## What was fixed

| | Found by | PR |
|---|---|---|
| She could run off screen at the sides of most walks, far out on the seaside walks: the side walls now stand at the view's edges | Santtu | 885 |
| Your human wedged by the cannon at Els Búnquers (a mark spot made a post there) | walk bot | 885 |
| Your human wedged behind a pilona in La Diagonal's gutter | walk bot | 885 |
| Your human sidesteps from every body touching them, not the first one | walk bot | 885 |
| She stood on El Mamut's snout and tusks: his head was not solid, and the shove out of him ran before the leash pulled her back in | Santtu, boss bot | 886 |
| El Mamut prowled through his own plinth | boss bot | 886 |
| El Gat wedged between the bollards round his plinth on the way home, for minutes | boss bot | 886 |
| Els Lleons' pincer at a spot no lion could reach never ended | boss bot | 886 |
| Chore banners between a boss's lines; the urge started mid-fight | boss bot | 886 |
| El Mamut's and El Drac's wobbles had no line or the wrong one | boss shots | 886 |
| El Drac prowled onto your human waiting on the landing and stood there | boss bot | 887 |
| El Gat and La Lleona shoved the pair out before the leash solve | boss bot | 887 |
| Your human's phone news took the banner from a boss's warnings | boss shots | 887 |
| A chore line from just before a boss woke sat over his first warnings | boss bot | 887 |

## The numbers (round two, the beginner's route, 50 walks without the boss walks)

| | |
|---|---|
| Finished | 48 of 50 (46 in 1.85's review); lost: Festa de Gràcia and La Molina, both chases |
| Median finished walk, out and home | 85 s (86 s) |
| Share of a walk with 4 or more texts on screen | median 12% (16%); the most 25%, Carrer de Blai |
| Texts on screen on average | 2.2 |
| Shouts per minute | median 3.7 |
| Pops per minute | median 22; the most 36, La Neteja |
| Combo past x1 | 44 of 50 |
| Odd routes, 385 walks without the boss walks | 302 finished, 44 lost (chases after doubling back, the phone in the rain while idling, the manhole walked into backwards), 4 timeouts that did not come back on replay |

No script error in any of the 880 bot walks or 70 boss fights.

## Round three, before the tag

Every route again on main after PR 887, each with a dog and a sky the first
two rounds never used (Pipa in rain, Mochi in snow, Bruna in a storm, Tito in
a gale, Perla in fog, Duna in drizzle, Millie in calima, Pipa in clear), and
the boss bot fighting all five bosses three times as Tito in the rain. 440
walks and 15 fights, no script error. More walks lost in rain and storm (the
bot does not dodge a chase or keep the phone dry), none of it a bug. Two
stalls replayed alone: Poble Sec's is the bot pulling straight into the
stage, La Eixample's did not come back. El Gat's 15.7 s off screen came back
as 0.1 s alone (his wake card). Nothing to fix.

## What the bots get wrong (not bugs)

- On every boss walk the walk bot never fights, so your human waits at the
  boss for the rest of the walk.
- A bot run with eight others on one machine sometimes reports your human
  or the dog held up for a minute or more early in a walk; replayed alone,
  the same walks finish with a second or two of it (Les Encants, La Ronda,
  Horta). Replay before believing a long stall.
- Les Atraccions, Plaça Reial and Tarragona: the bot winds the leash round
  posts and never unwinds it.
- The boss bot cannot win Els Lleons' last stand (it circles one lion; both
  plinths need a loop) and only sometimes La Lleona's. El Drac's nose boop
  in his slide works by hand (a probe boops him from 27 to 67 px), but the
  bot's leash often keeps it short.

## Left

- A hand check of Els Lleons' last stand and of El Drac with your human on
  the landing (feel card of PR 887).
- A chore line comes back the frame a boss is settled: the urge held through
  the fight is due once he is beaten. Kept.
- The crook audit's list, if a future round finds a new trap.
