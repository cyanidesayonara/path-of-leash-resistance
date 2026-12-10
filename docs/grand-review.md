# The grand review (1.83, backlog item 7)

December 2026. A critical look at the whole game before the final round of
fixes (item 8) and the CrazyGames build (item 9). Santtu's brief: the game
looks really nice, but playing it can feel like a chaotic mess, sometimes
fun, sometimes frustrating; anything that does not work can change or go.

Every finding is ranked by how much it hurts play, and each gets a
recommendation: **keep**, **fix** or **cut**. Once agreed, the list becomes
item 8, worked through in this order, one pull request per change.

## How it was played

- **`tools/walk_bot.gd`** plays every walk with real input, as a beginner
  would. It walks up the path, marks the posts it passes, hops what blocks
  it, spends ten seconds off the leash, then walks home to the door. It does
  not chase goals, trick or fight bosses. For each walk it writes down how
  long each leg took, how long she or your human was stuck while wanting to
  go, how much text was on screen at once, every shout and pop, phone
  cracks, falls, and how the walk ended. Two full passes were run over all
  55 walks: one before the soft-lock fix and one after.
- Rendered runs of the same bot, with a shot every 15 seconds, to judge the
  screen by eye.
- Shots at CrazyGames' smallest iframe size (821x462).
- The trick inventory (`tools/trick_inventory.gd`, `docs/trick-review.md`)
  and the tutorial bot (`tools/tutorial_play.gd`) from items 4 to 6.
- Reading: the CrazyGames requirements (technical, gameplay and quality
  pages), reviews of the games named in the brief, and the closest
  leash-physics game on Steam.

Not covered here: long sessions by hand, for feel. They are Santtu's part
of this review, and the findings below say what to look at in them.

### The numbers (first pass, 50 walks without the five boss walks)

| | |
|---|---|
| Finished by a beginner who never steers | 34 of 50 |
| Never finished: your human stuck fetching a poop (fixed, PR 819) | 8 |
| Lost: manholes (3), Besòs flood, the boars, Ronda's gusts, the mascots' group hug | 7 |
| Other stalls: Tarragona's gate plinth, L'Estació's walkway | 2 |
| Median whole walk, out and home | 88 s (par timers say 2:45 to 3:10) |
| Share of the walk with 4 or more texts on screen | median 17%, Sarrià 38% |
| Texts on screen on average, at every moment | 2.3 |
| Pops per minute | median 22, La Cremada 48 |
| "YOU TANGLED THEM! +3" | 187 times, about 4 a walk, without trying |
| "Oh, sorry!" (a passer-by bumped) | 177 times |
| Walks where the combo went past x1 | 0 |

## Ranked findings

### 1. Your human could get stuck fetching a poop forever (fix: done)

When the poop landed where your human could not reach it (by the door past
the finish line, inside a stall, behind the leash), they walked at it
forever, and the walk could not be finished. It hit 8 of 50 walks in the
first pass. PR 819 has them give up after 2.5 seconds without getting
closer: "Forget it.", and the poop stays where it lies.

### 2. Too much text, most of it noise (fix)

This is the biggest cause of the "chaotic mess." There is text on screen at
every moment of every walk, and for a sixth of it four or more compete at
once. The most common texts over 50 walks are all ambient: "Oh, sorry!"
177, "sniff! hi" 119, "WOOF!" 87, "good sniff +2" 84, "yipe!" 51, "grrr"
50. None of them asks the player for anything, and they bury the few texts
that do (a telegraph, an urge, a goal met).

Untitled Goose Game is the yardstick here: almost no UI, and every reaction
is the punchline of something the player did.

Recommendation, a text budget:
- **One shout at a time.** Shouts already have one lane; the banner,
  toasts, speech and pops do not take turns with it.
- **Passers-by speak only when it is about the player or a warning.** Their
  ambient lines are cut by at least half, and a bump makes a sound, not a
  speech bubble.
- **Small scores merge into one chip.** "good sniff +2" and "snack +1" add
  up on one chip by the dog instead of each getting its own.
- **The budget is enforced in code.** The pops layer keeps a cap (for
  example three at once), with priority order telegraph > goal >
  your-human speech > score > ambient.

Measure it with the bot: on-screen texts on average under 1.5, and "busy"
(4 or more) under 5% of the walk.

### 3. Rewards for things the player did not do (fix)

"YOU TANGLED THEM! +3" fired about four times a walk for a bot walking a
straight line, and passer-by bumps are constant. Tangling another pair is a
good gag when you set it up. When it happens by itself it is noise that
pays out, which teaches nothing and devalues the shouts that matter.

Recommendation:
- Pay and shout only when her own path made the tangle: she circled the
  other pair, or the tangle came from a swing or a dodge.
- Otherwise it is a silent physical gag, with a sound and no score.
- Thin the crowds on the narrowest pavements, so bumping is an event rather
  than the texture of every walk.

### 4. Losses a new player cannot see coming (fix)

The soft-failure pillar says the phone breaks and nobody dies. In practice
a player who just walks loses whole walks early and fast:
- Manholes took three walks (La Rambla, Sant Andreu, El Solar); on Sant
  Andreu it took the dog herself.
- Ronda's Tramuntana shoved your human to the rail three times in 44
  seconds, a phone crack each time, and the walk was over.
- The Besòs flood, the boars and the mascots' group hug are chases and
  bosses, where losing is expected.

Recommendation:
- **Manholes.** The first one on a walk trips your human (a crack, a
  stumble, a laugh) rather than ending it; only a second, or one walked
  into while already cracked, ends the walk. The telegraph is checked at
  821x462: can you see the open manhole a second before it matters?
- **Gusts.** One crack per gust, at most one gust-crack every 10 seconds,
  and none in a walk's first 20 seconds. Ronda keeps its wind, as a hazard
  you plant against, not a timer.
- **The first ten campaign walks lose only to the phone running out**, not
  to a single event.

### 5. Fifteen goals on every walk (keep)

All 55 walks have exactly 15 goals, 765 across the campaign. Claude's draft
proposed cutting them to five on El Barri rising to ten. Santtu, 2026-12-09:
keep them. A walk is not meant to be cleared in one go: half to three
quarters of its list in about three runs is enough to move on, and the rest
is there for a completionist.

Kept as a small fix (item 10): no urge in a walk's first 15 seconds
("BURSTING! GO MARK A SPOT" at 0:01 on El Barri, before anything else has
happened).

### 6. The combo is invisible to most players (fix, or cut from the HUD)

Over 50 walks the beginner's combo never went past x1. That is not
surprising: tricks start chains, and most walks have one or two trick spots
(ledges on only 12 walks, holes on 3). The combo meter is HUD space and a
system the majority of players never see work.

Recommendation, one of the two:
- **Fix:** business (marking, sniffing) can start a small chain as well as
  extend one, so an ordinary walk reaches x2 or x3 on its own, and tricks
  are what push it high.
- **Cut from the HUD:** it appears only once a chain is going, and walks
  with no trick spots never show it.

Claude's pick is the first. A Tony Hawk-like chain is the game's best
"one more go" hook, and it should be felt on every walk.

### 7. Seven play buttons (look again after play)

Plant, hop, bark, pee, poop, pick up and turbo, plus share, goals, restart
and pause. A dare is taken with a bark, so it needs no button of its own.
On a pad that is every face button and both bumpers; on touch, five
buttons round the stick.

Claude's draft merged pee and poop and took a dare by walking into it.
Santtu, 2026-12-09: one button meaning two things is confusing too, and a
dare must not start too easily, so pee and poop stay apart and the dare
stays on a bark. What is left to look at, after the other fixes and only if
play asks for it:
- **Pick up.** It could happen by walking over the thing, or by bark when
  something is in reach, freeing a button.
- **Turbo.** Whether a held run is a button or a double tap of a direction.
- **The controls card.** The First Walk and the pause menu show the seven
  in one picture, so a new player never has to guess.

### 8. Getting into the game (fix, for CrazyGames)

A new web player today sees the intro film, the main menu, PLAY, the
first-time question, then a 20-lesson First Walk. CrazyGames' full launch
asks that new players land in gameplay with at most one click, with a short,
skippable onboarding in play.

Recommendation, on the portal build:
- **First launch goes straight into the First Walk.** No film and no menus;
  the film stays on the title for anyone who opens it.
- **The First Walk cut to the essentials**: move, plant, the swing, mark,
  hop, about eight lessons. The rest is taught on the walks where it first
  matters, by their own cards.
- **Then straight on to El Barri** (this already happens).

### 9. CrazyGames technical fit (fix)

- **Size:** the v1.80 web build is 70 MB unpacked: the engine (wasm) is
  39.5 MB and the pack 30.1 MB, most of it the baked soundtrack. CrazyGames
  allows 50 MB before the first gameplay start, and 20 MB to appear on the
  mobile homepage. Recommendation: the baked music is fetched after gameplay
  starts (only the menu and first walk's tracks are in the initial pack),
  and the wasm is the size-optimized build. Measure the result against
  20 MB.
- **Escape** pauses; CrazyGames asks games to avoid it because it leaves
  fullscreen. Recommendation: on the web, P pauses and Escape does
  nothing in play.
- **Keyboard layouts:** keys are bound by physical position, so AZERTY
  plays correctly, but the prompts name the QWERTY letters. Recommendation:
  prompts show the label of the key at that position
  (`DisplayServer.keyboard_get_label_from_physical`).
- **Small iframes:** at 821x462 Mercat's dare card covers a third of the
  screen, and the kid's speech bubble repeats it. Recommendation: the dare
  card becomes a one-line banner with the reward; the speech is the only
  place its pitch is said.
- **Fullscreen:** already hidden on the web. Keep.

Done (December 10): in a browser P pauses and Escape is left to the
browser in play (menus still take it as BACK); the prompts name each key by
its label on the player's layout (`tests/test_key_layout.gd`).

Size, December 10: the web packs leave out the bake (and the tests and
tools) and fetch it as `music.pck` (export preset "Web Music"), on CrazyGames
once the first walk begins. Measured on a local export: index.pck 30.3 MB to
6.4 MB, so 46.2 MB raw before play (wasm 39.5, pack 6.4, js 0.3) and 16.4 MB
gzipped; music.pck is 22.0 MB. Checked in headless Chrome: the pack mounts
and every track of a walk loads from it, none synthesized; a returning
CrazyGames player on the title fetches nothing. The wasm is still the stock
build: a size-optimized engine would be a custom export template, not done. The
first minutes' tracks (intro, title, menu, El Barri, its dog park, the
stings) stay in the first download from `music/early` (1.5 MB): 47.8 MB raw
and 17.9 MB gzipped before play, and with music.pck missing altogether El
Barri still plays its music.

The dare offer is its title and one row (the bark key, "to take the dare",
the reward) since December 10: at 821x462 it is about 60 px tall where it
was about 150, and the kid's bubble shows under it.

### 10. Smaller mechanics left from item 6 (fix, small)

- **Moods are rare outside chases.** Either give each walk one mood trigger
  of its own, or let moods go and keep zoomies.
- **The reel's random "Click!"** is a hazard you can do nothing about. Tie
  it to patience only (it already scales with patience), and never fire it
  mid-swing.
- **Leading your human** works but few walks ask for it. One goal per
  chapter that needs it.
- **The bench jam** (El Barri: rope jammed on a bench with your human wound
  on the same bench, both held for seconds). Recommendation: furniture
  grips less than posts, slipping at a lower tension, so a bench catches
  the rope but never holds a pair still. The rope stays honest. The "LEASH
  CAUGHT" shout already names the case.

Done December 10: the reel clicks only by patience and never mid-swing;
furniture slips from 0.55 (was 0.35), which on El Barri's benches cut the
time a wrapped pair is held still from 20 s to 12 s over eight runs; and
no urge in a walk's first 15 seconds.

Leading goals, December 10: "Lead your human for 10 seconds" on one
walk a chapter (El Barri, L'Eixample, La Superilla, Sant Pau, Les Obres),
counted by `human.led_s`: a pull across the path of at least 0.4 of a full
give and below the patience threshold. Over 40 s with real input, walking
straight earned 1-2 s and cost patience; weaving earned 5-8 s and kept it.
Played: met on El Barri at 43 s of weaving, on L'Eixample (at 15) at 89 s.

Moods, December 10: Santtu chose a trigger per walk. `systems/walk_moods.gd`
gives the 39 walks without a chase or a boss one moment each (scared 15,
barky 11, zoomies 7, tired 6; Sarrià keeps its bells), once, part way out,
after 20 seconds and never over a mood already on. Santtu dropped the
floating sound words: the toast names the cause instead. Played with real input
on El Barri, the downpour, Montjuïc and Llevant: each fired at about 20 s
and set its mood.

### 11. Single walks (fix, small)

- **L'Estació:** the home leg ("GET THE CAT HOME! FOLLOW HER") runs down
  the moving walkway, and a player who stays on it is held in place. Make
  the walkway's pull read (chevrons on the belt, her paws slipping) or
  start the leg beside it.
- **Tarragona:** the monument's plinth sits just under the off-leash
  space's gate, so walking straight down the middle to leave stops you a
  few pixels short of the line. Move the line or the plinth.
- **Horta (the maze):** about 100 seconds a leg for a beginner, against 36
  on a typical walk. Keep the maze, but give it a visible way through.
- **Santa Llúcia:** a 122-second home leg in the fair's crowd, with your
  human held 40 seconds. Thin the crowd on the way home.
- **Els Encants:** 84 and 66 seconds, stalls blocking. Check the lane.

L'Estació, December 10: it was your human, not her. They walk at 92 against
a belt of 118, so at its top end they stood about 12 seconds, then rode
against it for 14. Going home the walkway is an owner keep-out
(`_enter_home`), so they walk beside it: past it in 19 s instead of 31,
under a second on the belt.
Santtu then saw your human walk through the walkway's railing: only
L'Aeroport's and El Metro's balustrades had bodies. L'Estació, Montjuïc,
Els Búnquers and Plaça d'Espanya have them now (`LevelBuild.add_balustrades`,
open at the ends; `test_walkway_rails`), and Els Búnquers' bin moved off its
escalator's steps.

Tarragona, December 10 (#838): the line home is GATE_Y + 40, and Augustus's
podium started at GATE_Y + 20, so walking down the middle she stood at -4994
against a line at -4960. The podium moved 80 px south: home in 0.8 s.

Horta, December 10 (#839): holding straight up, the dog went round the
first hedge block's west side while your human kept to its east, and both
stood 19 s. Horta's blocks are "follow" islands now: once she is past one
on a side, your human goes her way. Out 54 s to 33 s. The walk bot still
pins its dog against the blocks' ends (it only holds one direction and
hops); a player steers round.

Santa Llúcia, December 10: no change needed. On main the walk bot's home
leg is 44 s with your human held 1 s (it was 122 s and 40 s in the second
pass), and a straight walk home is 27 s. The text and early-loss fixes
since then took the crowd's stops away.

Els Encants, December 10: no change needed. The lane is clear, nothing
solid stands in it; the walk home (70 s straight, the bot 65 s) is slow
because your human stops for the market's events, about 10 s in all.

El Mercat, found on the way: walking straight home from the gate, the dog
presses into the top of the last stall block (x 562, y -4214) with a corner
post just out of reach, and your human is held on the other side for
minutes; the walk out stalls likewise. "Follow" islands helped one way and
hurt the other, and a general corner-rounding nudge for the dog did not
free it, so neither shipped. Its own pass (#840) stood the stall columns
flush in the block corners: 35 s out and 38 s home, both over 200 s before.

### 12. What to keep

- **The rope.** The honest verlet leash, the swing and the whirl are the
  game. Nothing else in the genre has them. Ruffed Up, the closest game on
  Steam (co-op dogs leashed to a passed-out walker), makes the leash the
  whole game too, but as a co-op drag. Here it is a single-player
  instrument you learn.
- **The look and the place.** Trencadis colors, panots, Catalan names in
  three languages. No mischief game is rooted this specifically, and it
  reads in every screenshot.
- **Your human as payload:** telegraphed, dumb and predictable. The
  conversation (leading, patience, "Hey!") is the best-designed system in
  the game. It needs fewer other things talking over it.
- **The films, the chases and the statue bosses.** They give the campaign
  a shape that goose and cat games do not have.
- **Soft failure and instant retry**, once losses are rarer early (item 4).

## Comparison

- **Untitled Goose Game.** One theme held throughout, almost no UI, a
  to-do list per area, and every interaction a punchline. Criticized for
  being short. This game has far more content and far more text; it should
  borrow the restraint, not the length.
- **Little Kitty, Big City.** Loved for its charm, faulted for "flailing"
  controls and a repetitive loop. The warning for us is the controls: the
  dog must never feel like it is fighting the player. Items 2 and 3 are
  that warning applied.
- **Human: Fall Flat and Goat Simulator.** Chaos is fun when stakes are low
  and the goal is readable; frustration comes from controls and unclear
  goals. That matches the "fun mess / frustrating mess" split exactly:
  chaos you caused is fun (the whirl, a fling), and chaos that happens to
  you is frustration (a manhole you did not see, a gust, a screen full of
  speech).
- **Tony Hawk.** Short runs, a goal list, and a combo you feel in every
  run. Here the runs are long, the lists longer, and the combo invisible
  (item 6).
- **What sells on CrazyGames.** Quick to start, one clear verb, sessions of
  a few minutes, and playable in a small iframe. A walk is the right length
  (1.5 to 3 minutes). The first thirty seconds (item 8), the size (item 9)
  and the noise (item 2) are what stand between this and that.

## Release fit, store by store

- **CrazyGames:** items 2, 8 and 9 above, then the SDK work in item 10 of
  the backlog. PEGI 12 fits; there is no chat and no login.
- **Steam:** a complete pad scheme (it has one), legible at 1280x800 for
  Steam Deck (check after item 2), a trailer built from the films, and a
  price set against a campaign of about three hours. A walk is played more
  than once, so length is not the worry; the noise is. The genre's Steam
  audience expects co-op (Ruffed Up), which is PoLR 2's.
- **itch and Microsoft Store:** fit today. The Store notes ship with each
  release.

## Item 8, agreed

Santtu, 2026-12-09: the goals stay (item 5) and the buttons are only looked
at again if play asks (item 7); the rest as proposed, then a second grand
review once these fixes are in, for issues still hidden and bugs they
bring.

1. The poop chore soft-lock (done, PR 819).
2. The text budget (item 2).
3. Tangles and bumps that pay for nothing (item 3).
4. Early losses: manholes and gusts (item 4).
5. The combo felt on every walk (item 6).
6. The portal's first launch and a shorter First Walk (item 8).
7. Size, Escape, key labels, dare card (item 9).
8. The small mechanics (item 10, with no urge in a walk's first 15
   seconds), then the single walks (item 11).
9. If play asks: pick up and turbo (item 7).

Each is played with real input before and after; the walk bot's numbers are
the before and after for items 2 to 4.

### After the poop fix (second bot pass)

Of the 50 walks without a boss: 35 finished, 8 timed out, 7 lost (the first
pass: 34, 10, 6). No walk ended with your human stuck going for a poop. Every
timeout left your human walking normally: the bot losing its way (Carmel,
Market out; Eixample, Horta, Oldtown, Poble, Station home; Tarragona's
plinth in the freedom area). Walks do not replay exactly, so a single walk
can flip either way between passes.

### The text budget

One shout at a time (a warning holds its line against a reward), one
passer-by line at a time, close scores on one chip, and at most four pops
over the world. Over every walk without a boss the median went from 2.4
texts on screen to 2.2, and the share of time with four or more from 18% to
13%. The bot now splits the count by kind, which shows the 1.5 target was
set against the wrong thing: the banner (up all walk, the standing
instruction) and your human's bubble (up about half of it, the call or the
text that tells the player what state they are in) are about 1.5 on their
own and stay. The passing text the cap is about, shouts, pops and toasts,
is now about 0.6 on screen on average; passer-by lines fell the most (0.3
to under 0.1 on El Barri).

### Tangles

A tangle pays only when she wove it: crossed the other pair's leash line,
between owner and dog, in the last three seconds. One that just happens to
her as pairs pass is a sound, with no score, shout or apology. On eight walks
the bot (walking straight) went from 34 paid tangles to two, both where a
detour to a hydrant took it between owner and dog; a probe that
steers her through a passing pair with real input was paid on all three
walks it tried (El Barri, Poblenou, the street). The crowds were not
thinned: with the bumps silent they stopped being noise.

### Early losses

A walk forgives your human one open manhole or cellar hatch: the first trips
them (a crack, a fall back out, the hole shut after); the next ends the walk.
Les Obres' trench keeps its plank and its rule. On Ronda the first gust to
reach your human only staggers them, and a gust cracks the phone at most once
every 30 seconds after. The bot, which lost El Diluvi, Les Obres and Ronda on
both earlier passes, finished all three: one trip on El Diluvi, six gusts
and two cracks on Ronda. The dog's own brink at a hole is unchanged: a skill
moment she can scramble out of. The other one-shot losses left are chases and
bosses, and Les Obres' trench, from walk 12 on; the first ten walks now lose
only to the phone, unless your human finds a second hole.

### The combo

Business starts a chain and adds a link, each kind once a chain and up to
x3 (`Combo.BUSINESS_CAP`); tricks add a link every time and push past it.
On the first ten walks the bot's best chain went from x1 or nothing to x2 or
x3 on nine of them (the tenth, the street, never chained business in time).
The HUD still shows a chain only from x2, so a lone sniff adds nothing to it.

### Getting into the game

On the CrazyGames build a new player's first launch is the First Walk, under
way on the first frame: no film, no menus (`Game.portal_first_launch`,
remembered as `portal_landed`). Played in a local export of the CrazyGames
preset in a fresh browser: "Walk time." on screen at load; a reload played
the film as usual.

The First Walk's basics are eight lessons (walk, lead, plant, hold, pee,
sniff, zoomies, poop), with the rope, patience and the nose folded into
lead, hold and sniff, and the pigeons left to the walks' own shout. Played
through with real input (`tools/tutorial_play.gd`) every one lands, in 57
seconds all told; the poop lesson is about half of that.
