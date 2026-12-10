# The second grand review (backlog item 9)

December 10, 2026. Item 8 is in: the text budget, tangles that pay only
when she caused them, early losses, the combo, the portal's first launch,
size and keys, the small mechanics and the single walks. This pass plays
the game again the same way as the first (`docs/grand-review.md`), looking
for issues still hidden and bugs the fixes brought.

Every finding is ranked by how much it hurts play and gets a
recommendation: **keep**, **fix** or **cut**. Once agreed, the fixes are
worked through one pull request each, as item 8's were.

## How it was played

- **`tools/walk_bot.gd`** over all 55 walks on main after PR 839, headless,
  in three batches. The bot plays like a beginner: it walks up the path,
  marks the posts it passes, hops what blocks it, spends ten seconds off the
  leash and walks home. It never steers round a hazard, fights a boss or
  chases goals.
- La Rambla replayed nine more times (six headless, three rendered),
  because its first result was a loss in 23 seconds.
- Rendered runs, with a shot every 15 seconds, of the walks that stalled
  or were lost: La Rambla, Els Encants, El Poble, El Gòtic, Les Atraccions
  and El Mercat (El Mercat after PR 840).
- Shots at CrazyGames' smallest iframe size, 821x462: La Rambla, El Mercat
  and El Barri mid-walk, the main menu, the walk select and the first-time
  question.

## The numbers (50 walks, without the five boss walks)

| | |
|---|---|
| Finished by a beginner who never steers | 40 of 50 (35 in the second pass) |
| Lost | 5: La Rambla and Les Obres (a second manhole), El Besòs, Els Senglars, La Molina (chases) |
| Stalled | 5: El Poble, Els Encants and El Gòtic (on the way home), Les Atraccions and El Mercat (on the way out; El Mercat is fixed by PR 840) |
| Median finished walk, out and home | 86 s (87 s before) |
| Share of a walk with 4 or more texts on screen | median 16% (18%); the most is 25%, at La Ferralla (Montserrat had 32%) |
| Texts on screen on average | 2.2 (2.4) |
| Shouts per minute | median 3.7 (5.7) |
| Pops per minute | median 23 (25); La Cremada 47 |
| "YOU TANGLED THEM!" | 13 (183) |
| Walks where the combo went past x1 | 42 (1) |

Item 8 did what it set out to do. The screen is quieter, tangles pay only
when she causes them, and the combo now shows up on almost every walk. What
is left are a few walks that still hold a beginner for minutes, and one walk
early in the campaign that still loses a beginner more often than it lets
them finish.

## Ranked findings

### 1. La Rambla, walk 2, loses more often than it finishes (fix)

La Rambla has seven open manholes and three cellar hatches. Item 8 made a
walk forgive one hole: the first trips your human, and the next ends the
walk. On La Rambla a beginner finds a second hole most of the time. Over
ten runs a beginner finished only three times:

- four were lost:
  - your human down a second manhole, twice, once 18 seconds in;
  - the dog down a manhole after her brink;
  - the phone smashed by three bike falls on the way home;
- three stalled for a minute on the way home, around y -3650, with the dog
  hopping in place. The cause is not pinned yet. The cat event ("GET THE
  CAT HOME! FOLLOW HER") was up each time.

Les Obres, walk 12, lost the same way: a second manhole.

Recommendation:
- In the first ten walks, every hole only trips your human; none ends the
  walk. This is what item 8 asked for.
- Thin La Rambla's holes to two or three. It is the second walk a new
  player sees.
- Find the home stall at y -3650 and fix it.

### 2. A bench still holds your human for minutes (fix)

In every pass so far, El Poble's walk home has stopped at the same bench,
at (455, -2860): the leash wraps it and holds your human on its far side
for over two minutes ("Forget it."). This is the El Barri bench from the
first review, where the question was whether furniture should hold that
hard. The answer from play is no: not for minutes, with nothing on screen
saying what to do.

Recommendation: a furniture snag that has held your human still for a few
seconds lets go, slipping free as it does under hard pull. A pole wrap
keeps its grip, for the vault and the whirl. "LEASH CAUGHT! GO BACK AROUND
IT" stays the hint.

### 3. Two rows called ZOOMIES on the vitals card (fix)

The ZOOMIES mood ("ZOOMIES! HARD TO STEER") adds its own row to the vitals
card, under the ZOOMIES meter (the turbo charge). On the walk home on La
Rambla both were on screen at once: two rows with one name, meaning two
different things.

Recommendation: rename the mood, for example to WILD ("WILD! HARD TO
STEER"). The meter keeps ZOOMIES, which is what the button is called.

### 4. A shout drawn over the end card (fix)

When the mascots' group hug ended Les Atraccions, the "GROUP HUG!" shout
was drawn on top of the loss card, across its line about goals.

Recommendation: clear the shout when an end card opens, and draw the card
above the feed.

### 5. The dare is still said twice (fix)

At 821x462 on El Mercat, the dare card ("DARE 1 OF 3: 4 TRICKS IN 20
SECONDS") and the kid's speech bubble ("4 tricks in 20 seconds? I'll
believe it when I see it! Bark if you're in!") say the same thing, a third
of the screen apart.

Recommendation: the bubble only taunts ("I'll believe it when I see
it!"). The card carries the terms and the key.

### 6. Walks that still stall a beginner on the way home (fix, after a look)

- **Els Encants:** one run in three held your human for 78 seconds by the
  auction ring (y -2830). The other two runs got home in 63 seconds.
- **El Gòtic:** one run in two held them at y -2635. The rendered run got
  home in 46 seconds.
- **Les Atraccions:** one run in two stood at y -1930 on the way out, with
  your human signaling. The other lost to the group hug, which is the chase
  doing its job.

These hit some runs, not all. Each wants a rendered look at the spot, then
a fix like finding 2's or a moved prop.

### 7. Two signs written over each other at Els Encants (fix)

The off-leash square's ground letters, OFF LEASH, are written over PLAÇA
DELS ENCANTS. Check the other walks whose square has its own name.

### 8. Noise that is left (fix, small)

- **The crunch:** La Cremada's "CRUNCH" (19 a walk) and La Molina's (18) are
  a sound on nearly every step. La Molina's pops per minute doubled to 40
  with the snow. Recommendation: draw a crunch at most every few seconds,
  or play the sound with no text.
- **Barking:** "WOOF!" is the most common pop in the game (216 across the
  pass), mostly from other dogs. Recommendation: keep it, since it is the
  world talking, but halve it, as the passers-by's lines were halved.

### 9. "COULDN'T WAIT..." on most walks (keep)

A beginner who never presses poop sees "COULDN'T WAIT..." on 38 of 55
walks. It costs nothing but the bonus, and the poop bar warns well ahead.
Recommendation: keep.

### 10. Losses in chases (keep)

The bot lost El Besòs, Els Senglars, La Molina and, once, Les Atraccions
to their chase threats, which it never runs from. Each loss card says what
to do, and a continue repeats only the warning. Recommendation: keep.

## What got better

- Tangles that pay for nothing are gone: 183 down to 13, and each of those
  13 was earned.
- The combo shows up: it went past x1 on 42 of 50 walks, against one
  before.
- Shouts per minute are down by a third.
- Five more walks finish. L'Estació, Els Búnquers, Horta, Tarragona and
  Eixample no longer stall, and El Diluvi and Ronda are no longer lost.
- The first launch, the main menu, the walk select and the first-time
  question all read cleanly at 821x462.

## Proposed order

1. La Rambla and early holes (finding 1).
2. Furniture lets your human go (finding 2), then the stalls (finding 6).
3. The small fixes, one PR each: the mood's name (3), the shout over the end
   card (4), the dare's bubble (5), the signs (7) and the noise (8).

Then the bot pass once more, to confirm. After that, Santtu calls the game
ready.
