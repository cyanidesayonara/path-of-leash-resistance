# Level design pass (2026-09-27)

Santtu: "we should go over each element of each level, to design them in a
way that is fun and makes sense. I guess the levels in Tony Hawk didn't always
make sense either, but at least they were designed to be 100% fun." Plus: the
sticky substances in real-world shapes and places, sand that takes footprints
and gets tracked onto the paving, and every walk restyled to look like a real
place (#65 did the cross-sections).

This is the plan for that pass: the rules every walk follows, what each walk
is and needs, and the order. Each walk is built in its own PR and played by
hand before the next (the WIP limit applies). Edit this file when a decision
changes; it is the brief, not a record.

## Where things stand

`tools/level_inventory.gd` prints every walk's contents. The September note
that five walks were still La Rambla, and three still El Mercat, is out of
date. Re-run on 2026-10-22:

- El Diluvi, L'Estacio, Les Obres, La Ferralla and the First Walk no longer
  carry La Rambla's café terrace. The station is a concourse with a moving
  walkway, the works has its cones and trench, the scrapyard has the wrecks,
  the cameras and the oil.
- El Gotic is the alley with the wall cats and the laundry, not El Mercat's
  stalls. La Castanyada keeps festival stalls on purpose. La Neteja is the
  narrow chase street.
- El Bosc and El Mosaic each have their own path and their own gate. El
  Mosaic still enters through the park scaffold, then drops the pond and
  places its own props. The off-leash spaces are a yard, a plaça, a
  clearing, a lot or the dog beach. One generator places them, with a
  flavour for each kind.
- El Besos is the seventeenth walk: the flood wall, the margin and the deep
  channel, open at 14 stars.

## The rules

1. **Every walk is its own place.** Nothing is inherited that the real place
   would not have. A base layout is scaffolding, not content: each walk
   authors its own props.
2. **Every walk has a signature line.** Like a Tony Hawk line: a route
   through the walk that chains the game's verbs - vault round a pole, grind
   a kerb or bench, fling the owner off a post, thread a tangle - laid out on
   purpose, with a landmark marking it. A player who finds it should feel the
   walk was built for it.
3. **Every prop earns its place,** as scenery that sells the place or as
   play (a pole to wrap, an edge to grind, a temptation, a hazard), ideally
   both. Props come in clusters that read as a thing (a café terrace, a bus
   stop, a works compound), not as scatter.
4. **Rhythm:** a calm opening, a busy stretch, a set piece, a breather
   before the gate. The way home re-reads the same street backwards, so the
   set pieces must work from both directions.
5. **Substances go where they would really be,** in the shape they really
   take:
   - wet cement: a poured rectangular section in its formwork, with cones
     and tape round it
   - wet paint: fresh road markings (a zebra crossing, a stop line, a
     painted kerb) with cones at the ends
   - mud: puddles of mixed sizes in the low spots - the edges of a dirt
     path, round a tree, at a stream bank - never a slab mid-pavement
   - fish: meltwater and ice chips round the fish counter
   - oil: stains under and behind vehicles and machinery
   - confetti: scattered pieces round the festivities, not a puddle
6. **Surfaces behave like themselves.** Sand takes footprints (hers and his)
   that fade slowly, and sandy paws track it onto the boardwalk and paving.
   The same for snow. Grass holds scent, tile is slick (surfaces.gd).
7. **The off-leash area belongs to its walk:** a dog park, a forest clearing,
   the dog beach, a plaça, a works yard, the scrapyard's back lot - not one
   yard with the same furniture everywhere.
8. **Readable at a glance, top-down.** Silhouettes and colour say what a
   thing is; the path and the hazards on it must read against the ground.

## The walks

Signature line = the intended fun route. Keep = what already works.
Cut = what is borrowed and wrong. Add = what the place needs.

### La Rambla (street) - the boulevard
The flagship walk; it has to be nailed. Santtu: "it should be busy, with all
kinds of stalls selling their wares, people selling stuff on the ground too,
with pickpockets and shenanigans happening around."
- Is: the promenade down the middle, trees either side, one lane of traffic
  and a pavement past the building fronts on each side. Crowded: tourists
  with maps and selfie sticks, groups following a guide's umbrella, locals
  cutting through.
- Stalls along the promenade: the newspaper and postcard kiosk, the flower
  stalls, souvenir stands (football shirts, fans, fridge magnets), an ice
  cream cart, a caricature artist with an easel. Each stall is furniture the
  leash can wrap and a place the crowd bunches up.
- On the ground: sellers with their wares on a blanket (bags, sunglasses,
  toys). A blanket is a soft obstacle, not a wall: the dog can run across it
  (the seller shouts), and when a whistle goes the sellers pull the blanket's
  cords and walk off with the whole bundle, a moving obstacle for a moment.
  They are part of the scene, never the villains.
- Shenanigans: the human statues (who move when you are not looking), a
  shell game on a cardboard box with a crowd round it, a mime, pigeons being
  fed. Pickpockets working the crowd (see Pickpockets below); La Rambla has
  the most.
- Signature line: vault round the plane trees, grind the planter kerbs,
  weave the stalls without wrapping the flower stall, trip a pickpocket
  running the other way with the leash, fling the owner off a lamppost past
  the statue.
- Keep: the tree slalom, the FUR-GONETA, the crossings, the drinking
  fountain.
- Cut: the lawn and picnics (they belong to El Parc). The café terrace
  stays in the middle of the promenade: that is where La Rambla's terraces
  really are.
- Add: the stalls, blankets, statues and crowd above; planter kerbs worth
  grinding; the Canaletes fountain as the drink stop.
- Polish pass (2026-10-22): sinusoidal dark-and-cream wave paving down the
  promenade, Miró's circular Pla de la Boqueria mosaic at y=-2480, ornate
  four-globed Font de Canaletes with crest plaque, copper-cupola Modernista
  kiosk, flower stalls with tiered buckets and misting cans, human statues
  with coin tins and living idle micro-animations, and blanket vendors with
  drawstring corner cords.

### El Parc (park) - the city park
- Is: open lawns, flowerbeds, the pond with its bridge and ducks, a
  bandstand, a playground.
- Signature line: grind the flowerbed edging, cross the bridge (the pond is
  the gap), loop the owner round the bandstand posts.
- Keep: pond, bridge, ducks, lawn verge, tree slalom.
- Add: low hedged flowerbeds (grind), a bandstand landmark, a playground
  corner (temptation), pigeons at the benches, and the Ciutadella mammoth
  statue as the landmark you can mark. The path opens out round the lake so
  it is an island with a shore either side (path shapes, stage 2).
- Off-leash: the dog park (as now).
- Polish pass (2026-10-22): Glorieta bandstand with music stands, decorative
  arch spandrels and iron railing; Cascada Monumental fountain steps, gilded
  wing-griffins, Venus shell niche and spout; lakeside boat dock with moored
  rowboats and life ring; ornamental parterre rose gardens; and the Ciutadella
  stone mammoth with trunk creases, ears and brass plaque.

- Lawn pass (2026-10-27): a slackline between two plane trees on the west
  lawn (`LevelBuild.PARK_SLACK_A/B`), trunks solid, the line a soft rope
  rect the leash catches on.

### El Bosc (trail) - the forest
- Is: woodland, not a park with a bent path: trees crowding the path, roots,
  fallen logs, a stream, leaf litter, no signal.
- Signature line: wind the leash round the trunks where the path pinches,
  hop the fallen log, cross the stream at the ford.
- Cut: the park's pond, benches and bins (one bench at a viewpoint at most),
  the lawn verge.
- Add: a stream across the path with a ford or stepping stones, mud round
  its banks and in the ruts; fallen logs; roots; trees right up to the edge;
  a waymarker post as landmark; forest floor instead of lawn beside the path.
- Off-leash: the clearing (as now), with a log pile and a stream pool.
- Audit fixes (2026-10-18, #162): at the pinch (-2000) trunks crowd both
  edges at once, about one every 80 px, so the trail narrows between them
  and there is a trunk to wind the leash round at every step
  (`LevelBuild.TRAIL_TREES`).
- Wild boar: Collserola's boars. A sow and her striped piglets root along
  the path edge and cross it at their own pace; they steal nothing, but
  get between one and her piglets and she bumps the dog (and the owner)
  flat. Telegraphed: grunting and the piglets crossing first. A walk
  where the owner, phone up, walks into a boar is the forest's big
  slapstick moment.
- Polish pass (2026-10-22): Collserola stone spring (Font de Budellera) with
  carved arch, mossy trough, ceramic tile and bronze lion spout; GR-92 red/white
  blazes on trunks and rocks; dry-stone agricultural retaining walls (marges de
  pedra seca), broom/rosemary scrub and stone trail steps; and wooden Collserola
  trailhead archway.

### Passeig Maritim (beach) - the seafront
- Is: largely right already.
- Add: footprints in the sand, sand tracked onto the boardwalk; a lifeguard
  tower and beach showers (rinse the paws); a chiringuito bar with its
  tables; a volleyball net on the sand.
- Built (2026-10-09, #151): palms in runs between landmarks
  (`LevelBuild.BEACH_PALMS_*`); two showers and a volleyball court on the
  sand, their columns and net posts solid poles; a lifeguard tower whose
  cabin is overhead; each chiringuito on a deck under a reed pergola with
  a solid bar hut; the blocks' roofs behind; one sea palette shared with
  the dog beach.
- Polish pass (2026-10-22): painted concrete seawall separating sand from
  promenade, striped rental loungers and parasols, wooden footbridges (passeres)
  over the hot sand, stacked kayaks/pedalos and anchored lane buoys, plus the
  two-way red painted coastal bike lane with bicycle stencils.

- Landmark pass (2026-10-28): this is Badalona's seafront, not the
  Barceloneta's. El Pont del Petroli: a walkable wedge of wooden steps from
  the boardwalk's edge (`LevelBuild.beach_on_pier`), rock-banked, narrowing
  to the walkable pier out over the sea (the sea rect is split round it);
  the bronze Anís del Mono monkey on his marble block at the wedge's south
  edge (`beach_block_stones`, solid, wraps the leash). Badalona landmarks
  only on this walk.
- Badalona rework (2026-10-30): starts at Estació de Badalona (`Arrival.place_for("beach") == "station"`)
  with a metropolitan bus stop (`BUS_STOP_RECT`) beside the exit; runs north
  past the first chiringuito (`BEACH_BARS[0]`), Club de Mar surf club and
  board rack (`SURF_CLUB_RECT`, `SURF_RACK_RECT`), seafront restaurant
  (`RESTAURANT_RECT`), gym and beach calisthenics bars (`GYM_RECT`,
  `CALISTHENICS_RECT`), second chiringuito (`BEACH_BARS[1]`), El Pont del
  Petroli (`BEACH_PIER_Y = -3420`) with the Anís del Mono works and chimney
  opposite (`WORKS_Y = -3780`), and ends at the Hotel L'Onada plaza
  (`PLAÇA DE L'HOTEL`, `Passeig.draw_freedom`) with the 3D `BADALONA` tourist
  letters sign (`HOTEL_SIGN_RECT`) and the white terraced hotel (`HOTEL_RECT`).
  Rollerbladers (`kind == "roller"` in `entities/bike.gd`) skate the bike lane.

### El Diluvi (rain) - the rainy shopping street
- Is: a narrow shopping street in a downpour, not La Rambla wet.
- Signature line: shop-awning to shop-awning in the dry, splash through the
  puddles for the zoomies, drag the owner under the arcade.
- Cut: café terrace (a terrace in a downpour is chairs stacked and chained),
  the lawn.
- Add: real puddles on the paving (splash, reflections), running gutters,
  shop awnings and an arcade as shelter, pedestrians with umbrellas.
- Audit fixes (2026-10-17, #152): the storm drains are fenced with works
  boards and two cones (four in a ring read as a cafe table); the terrace is
  stacked and chained to a lamp standard by the east kerb; wet pantile roofs,
  terrats with water tanks and running gutters either side; umbrellas are
  filled canopies with ribs; EL PORXO is a porch yard round a wet court.
- Polish pass (2026-10-22): warm golden shopfront window reflections stretched
  across wet stones, overflowing zinc downspouts gushing white foam into the
  gutters, sodden flattened cardboard boxes and wind-flipped broken umbrellas,
  plus vaulted groin-ribbing and pendant lanterns inside the dry stone arcades.

- Panot pass (2026-10-27): the street is paved in panots de flor laid
  square (`Diluvi.draw_over_walkway`), the slabs on the same 80 px grid.

### El Mercat (market) - the market hall
- Is: inside a covered market: stall rows as aisles, iron columns, the fish
  counter, fruit crates, sawdust.
- Signature line: weave the aisles, wrap the leash on the hall's columns,
  snatch from the crates.
- Add: iron columns (wrap), fish counter with meltwater and ice, crate
  stacks, an entrance arch as landmark.
- Built (2026-09-30, `LevelBuild.mercat`): in off the street under an iron
  and stained-glass arch (MERCAT) into a hall 800 wide; four stall blocks
  down the middle, solid, the owner keeping to alternate aisles round them,
  a green iron column at each corner; wall stalls (fruit, juice, jamon,
  fish on ice, olives, sweets) with meltwater and scales in front of the fish
  and sawdust by the fish and ham; orange-crate stacks to mark; a terrazzo
  floor under a glazed roof on red trusses; out through the far door (PLACA).
  No van indoors.
- Audit fixes (2026-10-09, #153, `world/mercat.gd`): the wall stalls stand
  against the walls; the fish counter is steel, ice, whole fish, red mullet,
  prawns, mussels, price cards and a scale; the street manhole is a floor
  drain (harmless, with its wet-floor signs); crate stacks, parked shopping
  trolleys, a porter's sack truck and chatting shoppers along both walls,
  all solid; the approach street has shop awnings, the greengrocer's
  delivery van at the kerb and crate stacks by the doors.
- Polish pass (2026-10-22): Modernista stained-glass rose lunettes at both ends
  of the hall casting colored light pools onto the terrazzo, hanging stall
  number plaques and chalkboard banners, espresso bar stools and tapas displays,
  overhead cured legs of jamón ibérico with fat-drip cones, and dry-goods burlap
  spice sacks.

### El Gotic (oldtown) - the medieval alleys
- Is: alleys with walls at the paving (done in #76), laundry overhead,
  cats on the ledges, a small plaça with a fountain.
- Signature line: cats on the ledges, pinch points between the walls where
  a fling off a post is the only way through quickly.
- Cut: the market's stalls.
- Add: an overhead bridge between buildings (a landmark you pass under),
  steps, doorway flowerpots, parked scooters.
- Polish pass (2026-10-22): Neo-Gothic Pont del Bisbe overhead gallery bridge
  with quatrefoil tracery and skull-and-dagger relief, Plaça de Sant Felip Neri
  octagonal fountain and civil-war pockmarked stone masonry, carved stone coats
  of arms and wrought-iron street-corner shrines, medieval timber double doors,
  and ceramic carrer tile plaques.

### L'Estacio (station) - the concourse
- Is: inside a station: departures board, ticket barriers, pillars, bench
  rows, the moving walkway, luggage trolleys.
- Signature line: ride the walkway, wrap round the pillars, squeeze the
  owner through the ticket barriers.
- Cut: café terrace, bike crossings, manholes, lawn - it is indoors.
- Add: pillars (wrap), barriers (a gap), bench rows, trolleys, the board as
  landmark.
- Audit fixes (2026-10-18, #155): terrazzo floor with brass strips, no
  drains; gate cabinets with readers and paddles; columns on plinths; a steel
  travelator and a train that reads as a train; PIPICÀ is the old goods yard
  with a siding and the running lines past its wall.
- Polish pass (2026-10-22): the moving walkway's glass balustrades now have
  grindable handrails on both sides (HANDRAIL); the train platform has concrete
  coping slabs and yellow tactile blister warning bands along the drop; the
  track bed pit between platforms shows dark ballast depth and running rails
  under the train; and colourful rolling suitcases sit across the concourse.

### El Besos (besos) - the floodable river park
- Is: a public park inside a river channel. Concrete flood wall, a paved
  path, grass, a shallow margin you can wade, and a deep channel you cannot
  enter. Calm and warm on the way out. The way home is the flood.
- Signature line: use the shallow water, do not let the deep front catch
  either of you, and get your human home less than half soaked.
- Opens at 14 stars, between L'Estacio and Les Obres. No Tofu: the way home
  belongs to the river. The beach stays an ordinary walk; this is the water
  chase.
- Built (2026-10-21): the asymmetric corridor, the margin and the solid
  channel, the raised apron, and the flood on the shared chase (push, soak,
  swell, one checkpoint). The warning is the lamps, the siren and your human
  deciding it is not their problem, inside the same 1.2 seconds as every
  other chase.
- Polish pass (2026-10-23): Parc Fluvial west flood wall with upper embankment
  promenade, galvanized safety railing and recessed yellow-railed emergency exit
  stairs (suppressing city roofs under the river); two-way painted cycle lane;
  riprap boulder embankment (escullera), cobble shoreline and swaying reed beds;
  ribbed inflatable rubber weir (assut inflable), Pont de Can Peixauet cable-stay
  shadows, SAHBE LED matrix entrance sign, metric flood staff gauges, and wooden
  Parc Fluvial waymarker totems replacing street hydrants.

### Les Obres (site) - the roadworks
- Is: a works detour: cement pours in formwork with cones and tape, fresh
  road markings, a trench with a plank bridge, Heras fencing, a parked
  digger.
- Signature line: thread the cones, cross the trench on the plank, keep the
  owner out of the wet cement.
- Cut: café terrace, the organic cement blobs, the pink paint blob.
- Add: cement slabs with formwork and cones, a freshly painted zebra
  crossing with cones, the trench and plank, fencing, the digger as
  landmark.
- Polish pass (2026-10-22): stacked orange PVC conduit pipes, wooden cable drums
  and rebar mesh bundles; blue portable chemical toilet cabin and corrugated site
  foreman office container with blueprint table; flashing amber battery hazard
  lamps along the Heras blocks; and red/blue utility pipes plus wooden shoring
  struts inside the open trench.

### La Castanyada (spook) - the chestnut festival at night
- Is: a plaça festival: the chestnut roaster's stall, lantern strings,
  sweets on the ground (the dog must not eat the chocolate), confetti,
  a small stage.
- Keep: candy, the stalls (festival stalls belong here), performers.
- Add: confetti as scattered pieces, lanterns, the roaster as landmark.
- Built (2026-09-30, `LevelBuild.castanyada`): an old-town street opening
  into a plaça; the chestnut roaster in its middle (solid, the owner walks
  round its east side), drum glowing and smoking, its light on the setts; a
  stage on the west side with the band; plane trees; festival stalls
  (chestnuts, panellets, roast sweet potatoes, sweets); paper-lantern strings
  over the street, lit; confetti thrown from the stage and chestnut shells
  underfoot; chocolate to steer past; hessian sacks of chestnuts to mark.
- Polish pass (2026-10-22): newspaper cones (paperines) of hot chestnuts on warm
  charcoal-brazier tables, wood-fired brick oven glowing behind the sweet potato
  stall, tiered trays of pine-nut/almond/coconut panellets and porró wine jugs
  for the Moscatell toast, plus cobla brass instruments, music stands and
  Catalan senyera stage skirting.

### La Ferralla (scrap) - the scrapyard
- Is: stacked wrecks, a crane, oil, the guard dog, cameras and lasers.
- Signature line: sneak between the wreck stacks out of the cameras' view.
- Cut: café terrace, benches, the hydrant grid, road crossings.
- Add: wreck stacks as the walls and poles of the route, oil stains behind
  them, the crane as landmark, the guard dog's kennel.
- Polish pass (2026-10-22): corrugated steel truck weighbridge (bàscula) with
  digital readout pillar at the yard entrance, hydraulic car-baler press with
  cubed metal bales, rainbow-iridescent oil slicks, scattered alternator/radiator
  and exhaust parts, and a corrugated guard-dog kennel with bone and bowl.

### El Mosaic (guell) - the terraces
Santtu: "doesn't actually look much like it really should, it just seems
like a POC at this point. The mosaic texture looks nice but how to decorate
the level with it still needs a few rounds of polish." The goal is a walk
that reads as Park Guell from one screenshot. The mosaic is the finish on
the landmarks, never wallpaper: most of the ground is sandy gravel and
rubble stone, and the colour comes in where Gaudi put it.
- Is, walked uphill from the gate:
  1. **The entrance:** the two gingerbread gatehouses either side of the
     start (wavy roofs, mosaic caps, one with the mushroom-and-cross
     spire), the gravel forecourt between them.
  2. **The dragon stair:** the double staircase splitting round the middle,
     the mosaic salamander on its landing (the drink stop and the
     landmark), the dripping-stone grotto walls either side.
  3. **The hypostyle hall:** a grid of fat Doric columns under the plaza,
     the best pole forest in the game. Wind, whirl and tangle here.
  4. **The plaza and the serpentine bench:** the open sandy terrace on top,
     edged the whole way by the wavy mosaic bench. The bench is the grind
     line; its bays are where tourists sit.
  5. **The viaducts:** the leaning rubble-stone colonnades along the hill,
     columns like palm trunks, a covered walk with the pillars on one side
     and the slope on the other; then the path climbs to the calvary cross
     as the finish.
- Signature line: vault the salamander, wind the owner through the
  hypostyle columns and fling them out onto the plaza, grind the whole
  serpentine bench, carve the viaduct's lean.
- Life: tourists photographing the salamander and queueing at the gate, a
  guitarist in the viaduct, a seller of fans, parakeets in the palms,
  pickpockets in the queue.
- Cut: the park pond carry-over, city frontage, flat mosaic floor as the
  default ground.
- Add: the five pieces above in order; rubble-stone terrace walls as the
  frontage, palms and agaves along them; gravel and sand underfoot (takes
  footprints), mosaic only on the bench, salamander, gatehouse roofs and
  column medallions.
- Rounds: expect several. First the layout and the pieces as shapes, then
  the mosaic finish, then the life.
- Round 1 built (2026-09-30, `LevelBuild.mosaic`): the five pieces in
  order on sandy gravel between rubble-stone terrace walls with palms and
  agaves - the gatehouses either side of the start (gingerbread walls, iced
  wavy roofs, mosaic caps, the red mushroom spire with its cross); the dragon
  stair with steps at foot and head, grotto stone along its sides, and the
  trencadis salamander on its landing (solid, walked round, the drink at its
  mouth); the hypostyle hall's 4x5 columns with mosaic medallions and a lane
  through the middle, in the shade under the plaza; the plaza, its edges
  waving as the serpentine bench, finished in trencadis, and the bench
  grinds end to end ("BENCH GRIND!"); the viaduct with leaning rubble
  columns and the slope beside it; the calvary's three crosses at the top.
  Still to come: the life (tourists at the salamander, the queue at the gate,
  the fan seller, parakeets, pickpockets in the queue) and a second finish
  pass.
- Round 2 built (2026-09-30, `main._tick_mosaic_groups`): the life - the
  gate queue up the forecourt's west side, tourists posing round the
  salamander (west and south, off the owner's way round) who photograph a
  dog who comes close, La Rambla's crowd and pickpockets with the first
  pickpocket stepping out of the queue, monk parakeets under the palms who
  go up over their wall, the fan seller on the plaza and the guitarist in
  the viaduct.
- Round 3 built (2026-10-22, `_draw_mosaic_column`, `LevelBuild.MOSAIC_JUJOL_MEDALLIONS`): the
  finish - Doric fluted stone columns throughout the Hypostyle Hall, 20 flutes
  catching light and shade with concentric stone moldings, no mosaic wallpaper
  on the column shafts; Jujol's celebrated trencadis ceiling medallions in the
  vaulted bays between columns under the plaza terrace; and deeper covered shade.
- Round 4 built (2026-10-27): the garden past the terrace walls (pines,
  carobs, agaves on dry ground) in place of the city-block slate; the hall's
  shade deep enough to read as covered; two palms in rubble collars on the
  bare climb from the plaza to the viaduct.

### La Neteja (neteja) - the back street at dawn
- Is: a narrow street at street-cleaning time: dumpsters, parked scooters,
  shutters down, delivery crates, wet streaks where the water truck went.
- Add: wet streaks and puddles, dumpsters, scooters, shutters, dawn light.
- Built (2026-09-30, `LevelBuild.neteja`): still the narrowest walk and
  still runnable for the sweeper chase; dumpsters out at alternate kerbs
  (solid, their corners catch the rope) with crates stacked by them, scooters
  parked up, the lamppost slalom, washing overhead, the water truck's wet
  streaks and puddles on grey setts, the shops' shutters down and tagged, and
  a low pink-gold dawn light. No market left in it.
- Audit fixes (2026-10-18, #161): the dumpsters are steel bins on castors,
  with lids, ribs and handles; the roofs vary the way the old town's do, and
  the shutters are slatted, tagged and padlocked, one bakery half open; the
  wet streaks feather out; the mid-street posts are the lamppost slalom;
  delivery crates stand by the dumpsters, and the market's open manholes
  are gone.
- Polish pass (2026-10-22): cast-iron BCASA water-hydrant standpipes with brass
  valves and snaking yellow flushing hoses, coiled green pressure-wash hoses,
  swirling white soap-suds foam trails, municipal lime-green BCN NETA cleaning
  handcarts with brooms and shovels, and tied black bin bags with flattened
  cardboard by the containers.

### Dia de Partit (partit) - match day
- Is: the walk to the stadium in Les Corts. Fans in blue and claret halves
  stream the same way, with a side street, a supporters' bar and mounted
  police. Kick-off empties the avenue. Colors, invented banners, and the
  stadium signed L'ESTADI.
- Signature line: thread the crowd, lead your human clear of the away march,
  and on the way home beat the outflow to the door.
- Built (2026-10-19): the avenue and its corners, the crowd river, the
  kick-off clock, La Marxa, El Gol and El Xiulet Final. Twelve goals.
- Off-leash: PLAÇA DEL GOL, with the rope tug and frisbee (the agility course is El Barri only, since October 2026).
- Polish pass (2026-10-22): match-day scarf and flag vendor carts with hanging
  blaugrana/senyera scarves and air-horns, mobile frankfurter & xurros grill
  carts with sizzling sausages and condiment bottles, Guàrdia Urbana crowd-control
  steel barriers with match-day parking signs, and monumental stadium floodlight
  pylons, entry turnstiles and red-glowing digital scoreboards at the north gate.

### El Barri - the neighborhood park (the first walk)
Santtu: "la rambla shouldn't be the primary walk... that should be just a
generic walk in the park, without anything distinctly barcelonian", and "the
park could be just a neighborhood park in bcn."
- Is: the little park at the end of your street. A gravel square under plane
  trees, benches, a drinking fountain, a fenced dog area (the pipicà), a
  playground, a ping-pong table, old men playing petanca. Nothing a tourist
  would photograph; the walk you do every day.
- Where: open from the start and first in the list; La Rambla moves back and
  needs a couple of stars.
- Signature line: nothing fancy. Wind the owner round a plane tree, mark
  every bench leg, sneak through the petanca game.
- Built from El Parc's green layout (not the boulevard), kept small and
  calm: a short walk, few hazards, the off-leash area is the pipicà.
- Audit fixes (2026-10-17, #160): everything authored in level space
  (`LevelBuild.BARRI_*`), not fitted. Two rows of plane trees that do not
  mirror, set in far enough that their shadows stay on the gravel; the
  petanca pitch on the gravel with its players on it (thrower in his circle,
  the next man waiting, one bent over the jack); the playground out on the
  lawn, its swings seen from above; a green cast-iron drinking fountain with
  a grate and a dog's bowl; people and shrubs on the lawns. The pipicà is
  sauló inside a green steel mesh fence (the run along the walk's end
  included, on its collider), an iron gate the path's width, plane trees,
  sniff posts, planters and a bag dispenser, no fallen logs.
- Polish pass (2026-10-22): 9-tile Eixample flor de Barcelona panot pavement on
  the approach, wooden pergola over the dominoes/cards table, hopscotch (xarranca)
  chalk grid and wooden sandbox with bucket and spade, petanca scoreboard and
  bench rack, and municipal green Ajuntament noticeboard at the entrance.
- Neighbourhood pass (2026-10-27): the lawns end at the park's cast-iron
  railing (solid, `Barri.solids`), with gates and worn desire paths; past it
  the panot pavement, street trees, parked motorbikes, a Bicing dock and the
  rooftop terraces. Not in the First Walk.

### La Carretera de les Aigües (aigues) - the hillside track
- Is: the old water main's service road along Collserola, a level track of
  packed sauló at about 400 m that follows the contour, so it bends into
  every gully and out round every spur. Uphill, east: a rock cut and a
  dry-stone retaining wall, pines, holm oaks and yellow broom. Downhill,
  west: a timber post-and-rail fence over the scrub, and the whole city to
  the sea. Late afternoon. Runners and mountain bikes both ways, ringing.
- Rhythm: a calm spur from the trailhead; the busy stretch of bikes; the
  gully, where the track pinches over a stone culvert with low parapets
  and the mud lies in the low spot; the mirador, a bulge on the drop side
  with benches; the water main's stone inspection hut; then into the wood
  to the Font de la Budellera, the off-leash clearing.
- Signature line: on the zoomies, grind the culvert's parapet (PARAPET RUN),
  vault round the pine at the gully's mouth, and fling your human along the
  fence posts.
- Goals: the staples, a drink, three dogs, three bikes squeaking past your
  human without a spill, and getting your human to look up at the view at
  the mirador. Prize: the trail runner's banana on the mirador bench.
- Opens at 37 stars, after El Tibidabo. The door is a trailhead. Built in
  `systems/aigues.gd`, drawn by its hooks; no new walk branches in main.gd.

### El Laberint d'Horta (horta) - the cypress maze
- Is: the oldest garden in the city, at the foot of Collserola in Horta:
  an 18th-century neoclassical garden with a romantic one beside it, and
  the clipped cypress maze between them with Eros at its heart. Raked
  sauló paths, box edging, mown lawns, cypresses, sandstone.
- Rhythm: the avenue past the Desvalls palace; the romantic garden's
  bends along the canal under the big trees; the maze, dead straight
  between its walls, where the path splits round one hedge block after
  another and your human keeps to one side and then the other; the
  clearing at its heart with Eros on his plinth and the gardener clipping
  the wall; up the terraces' steps between the balustrades, the pavilion
  on one side and the nymph's pool on the other; out at the back gate.
- Signature line: on the zoomies, slingshot your human round a hedge end,
  lap Eros (a real pole as fat as his plinth) and tetherball them round
  him, then grind the middle terrace's balustrade (BALUSTRADE RUN).
- Goals: the staples, a drink, three dogs, a fling, and leading your human
  once round Eros. Prize: the gardener's bocadillo off his wheelbarrow.
- Opens at 39 stars, after La Carretera. Arrives by metro. Built in
  `systems/horta.gd`, drawn by its hooks; the hedges are islands like El
  Mercat's stall blocks, solid with the leash going round them.

### Platja de Llevant (llevant) - the dog beach at the far end of the coast
- Is: the easternmost beach of Barcelona by the Fòrum, home to the city's
  fenced dog beach (`PLATJA DELS GOSSOS`). Stone coastal groins (`GROIN_YS`)
  jutting into the surf, the giant angled Fòrum photovoltaic solar pergola
  (`PERGOLA_RECT`), a dedicated dog rinse shower (`DOG_SHOWER_RECT`), timber
  boardwalk, and rollerbladers along the coastal bike lane.
- Off-leash: `PLATJA DELS GOSSOS` (`freedom_kind == "beach"`), moved here from
  Passeig Marítim so Badalona's walk ends at the Hotel L'Onada plaza.
- Opens at 41 stars, after El Laberint d'Horta. Arrives by metro (`"metro"`).
  Built in `systems/llevant.gd`.

### L'Eixample (eixample) - the grid of cut corners round the basilica
- Is: one street of Cerdà's grid, walked block by block to the basilica. One
  of the green axes: paved wall to wall, panot flower tiles along the
  facades, a granite middle where the road was, plane trees down both sides,
  planted islands with benches. Built in `systems/eixample.gd`.
- Shape: straight blocks that open into an octagon at each of the four
  crossings (`XINGS`), because every corner of the grid is cut at 45 degrees
  (`edge_nodes`, `half_at`). The cross streets run out either side; their
  mouths are closed by the recycling containers. Bikes ride two of them
  (`BIKE_XINGS`, main's bike lanes).
- Signature line: a lamp on every chamfer (16, `chamfer_spots`) to wrap as
  the street opens, the islands to thread, the octagons to cut across on the
  diagonal. The corner goal marks the chamfer lamps.
- Set pieces: the café terrace on a chamfer with the croissant prize, a
  delivery van in a loading bay, Plaça de Gaudí's pond (water) with the
  towers reflected in it, the basilica's facade, bell towers and crane
  along the last block.
- Live event: the tour group following its guide's umbrella across the last
  crossing (`systems/eixample_tour.gd`). Warned 0.8 s ahead ("Stay with the
  umbrella!"); walking into the line costs your human a little patience;
  steering them clear is a save; a bark gets her photographed; the last
  tourist drops a pastry.
- Off-leash: INTERIOR D'ILLA, the garden inside the next block: lawns either
  side of a sauló path, the block's rear galleries and washing all round,
  the old brick water tower.
- After Platja de Llevant in the campaign (the planner's order), 16 stars,
  past El Besòs. Sign material: plane-tree seed balls.

### Carrer de Blai (blai) - the pintxos street
- Is: Poble-sec's pedestrian pintxos street at the foot of Montjuïc, at
  night: sixteen bars down both walls, terraces along them, groups standing
  out with a drink, strings of bulbs overhead. Built in `systems/blai.gd`.
- Shape: narrow (facade to facade 420), two cross streets closed by
  pilones, and half way up a placeta opening on the left (`edge_nodes`),
  with two plane trees and the biggest terrace (an island your human keeps
  to the far side of).
- Signature line: thread the terraces and the standing groups without
  touching the floor food, wrap the pilones at the cross streets, get under
  a waiter's tray.
- Temptation: dropped pintxos all the way up. Heading for one gets "Leave
  it!"; leaving it pays once per pintxo and gives patience back, eating it
  while told costs a third of their patience. A pintxo from a hand (sit
  pretty by a diner) or caught in the air is fine.
- Live event: the waiter's tray. Bump or bark at a waiter with a full tray:
  it rocks for 0.8 s ("Whoa, whoa!"), then six pintxos fly. The placeta's
  goes on its own once.
- Skies: terraces full at night, fewer by day, empty in the rain (people
  in the doorways instead); shutters and deliveries by day
  (`systems/outdoors.gd`).
- Off-leash: Plaça del Sortidor, a plaça with its fountain and pigeons.
- After La Diagonal in the campaign, 39 stars, Els Senglars' tier. Sign
  material: pintxos.

### First Walk (tutorial) - learn each trick in peace
Santtu: "we should really upgrade the tutorial too, so that the user can
learn each trick & mechanic individually and in peace, without all the
distractions of normal levels."
- Is: El Barri, emptied out and laid out as a row of **stations**, one per
  lesson, far enough apart that only one is on screen. Each station holds
  exactly what its lesson needs (one hydrant, one kerb, one lamppost, one
  patch of turned earth) and nothing else: no crowd, no traffic, no riders,
  no critters except the one the lesson is about.
- **The owner waits.** At each station the owner stops (on a bench, on the
  phone) until the lesson is done or skipped, so nothing is ever rushed.
  Then they get up and walk on to the next station.
- **One card per lesson**: the title, one line of what to do with the
  button for the device in use, and a ghost of the move where it helps (a
  dotted arc round the lamppost for the vault). A tick and a chime when it
  lands; the skip button always works.
- **The lessons** (rebuilt 2026-11-08 to cover what the game has grown
  into), in order from "you already know this" to "nobody would guess this":
  THE BASICS: 1. Walk. 2. The leash is rope (walk until it goes tight).
  3. Lead the way (steer your human through a chalk ring). 4. Dig in.
  5. Easy does it (haul until the temper cloud shows, then ease off).
  6. Mark. 7. Sniff. 8. Follow your nose. 9. Bark. 10. The zoomies.
  11. Nature calls (poop on the grass, your human bags it). Then THAT'S THE
  BASICS: the first real walk, or the tricks. THE TRICKS: 12. Swing round
  the lamppost. 13. Tetherball. 14. Ride the ledge. 15. The brink. 16. Chain
  them (a combo). 17. Take a dare. FREE PRACTICE: the practice yard (two
  lampposts, a hydrant, a ledge, the kid's easier dares), then the dog park
  off the leash. Nothing there ends by itself: the prompt bar's finish does.
- Discovered later, on the walks: live events, goals and stars, bones and
  the wardrobe, the phone's cracks beyond the one rule the halfway card
  states, Brutus, the chase walks.
- A lesson a player has done on a real walk can still be practised; the
  tutorial is replayable from the menu.
- Audit fixes (2026-10-18, #162): the quiet lessons ("bench" in
  `systems/tutorial.gd`) have a park bench mid-path where the owner waits,
  sat on it on the phone; the dog cannot walk through it. The brink pond
  grows no grass. Moving on is offered in a prompt bar under the card, not
  written into the lesson. The grind station's stone ledge is the kerb
  lesson 10 asks for.

## Writing on the ground (each walk's name, in its own stuff)

The walk's name is not a label over the level; it lies on the ground at the
start, made of whatever that place has to hand, as loose pieces
(`world/world_sign.gd`, letters as strokes in `world/sign_letters.gd`):

| Walk | Material | How it behaves |
|---|---|---|
| El Barri | fallen plane leaves | scatter, spin, stay scattered |
| La Rambla | cut carnations from the stalls | scatter |
| El Parc | a planted flowerbed | shoved plants spring back |
| Passeig Maritim | heaped sand in a dug trench | heaps scuff flat under a paw |
| El Diluvi | puddles | do not move; ring when run through |
| El Mercat | oranges, lemons, apples | roll a long way |
| El Bosc | sticks | knocked aside and turned |
| Les Obres | traffic cones | go over when hit at a run |
| La Castanyada | chestnuts | roll |
| La Ferralla | torch-cut rusty plate | heavy; shift and turn a little |
| El Mosaic | trencadis | set in; stays |
| La Neteja | soap suds | pop |
| Dia de Partit | sunflower seed shells | scatter, spin |
| any walk in snow | her own paw prints | pressed in; stay |

The dog, the human and the rope all move pieces (the rope only brushes);
nothing pushes back, so gameplay is unchanged. HOME at the start line is
written the same way, so you come home past whatever you did to the name on
the way out. The walks without a material (El Gotic's tile plaque, the
station board, the chalked First Walk) keep their drawn signs.

More writing on the path, sparingly, where a real place would have it: a
message worth sending is one the place would carry anyway (HOME, an OFF
LEASH board at the gate), never a tutorial line painted on the pavement.

## Path shapes (each walk its own)

Santtu: "the shape the path takes should vary a bit more level by level
too. right now only the windy path on mosaic is any different from the
straight path... each level should have its own idiosyncratic shape." And
the Escher walk (PROJECT.md, the art-walks list): "you would walk down one
pathway, across a bridge and then appear out of a door somewhere else."

**What the engine can do today.** The path is one corridor that runs up
the screen: `walk_edges(y)` gives one left and one right edge for each
height, shaped by `edge_nodes` (centre and half-width at points down the
walk, slope capped at 0.85 so it can be run). That buys bends, pinches and
bulges, and nothing else: no fork, no right-angle turn, no crossing, no
door. The vocabulary grows in stages, each one a PR with its own test:

1. **Bends, pinches and bulges, used properly (no engine work).** Today
   only El Mosaic and El Bosc use them. Every walk gets its own rhythm:
   where it narrows to single file, where it opens into a plaça, where it
   doglegs.
2. **Islands (small engine work).** The path splits round something and
   rejoins: a pond, a kiosk block, a fountain, a row of stalls. Built as a
   wide stretch with a solid island in it, so `walk_edges` stays one pair;
   `surface_at`, props and the self-test learn that the island is not path.
   The leash makes it a game: dog one side, owner the other, and the
   island is the biggest pole on the walk.
3. **Crossings and level changes (medium).** Stairs as bands you climb, a
   ramp, a bridge over a cross-street or a stream, an underpass you walk
   through in shadow. The path stays one corridor; what changes is what
   lies across it and what it looks like.
4. **A path that is not bound to "up the screen" (large).** A centreline
   polyline with widths instead of one edge pair per height, so an alley
   can turn a right angle, run sideways, double back. `walk_edges(y)`
   becomes a query over it; everything that asks it keeps working. This
   is what El Gotic's alleys really need.
5. **Doors between places (see Detours).** A door that leads into a
   different room is a scene change, which the engine can already do: the
   dog and the owner go through together, so the leash never has to span
   two places. A door inside one place that the rope runs through while
   the dog and the owner are on different sides is the hard version, and
   is not planned.

**Each walk's shape:**

| Walk | Shape |
|---|---|
| La Rambla | Dead straight, as the real one is: the straightness is the joke under the crowd. It bulges at the Pla de la Boqueria (Miro's pavement mosaic set in the middle, a free landmark) and pinches at the kiosks and stalls. |
| El Parc | Splits round the pond and rejoins (stage 2); a looping side path round the bandstand. |
| El Bosc | The winding trail it is now, with harder pinches between trunks, the ford as a narrow crossing (stage 3). |
| Passeig Maritim | Long and straight along the sea, with the boardwalk splitting off across the sand and back (stage 2). |
| El Diluvi | Arcades: a covered side walk behind pillars that runs alongside the open street and rejoins it, dry against wet (stage 2). |
| El Mercat | The hall's aisles: two or three parallel aisles between stall rows, cross-aisles between them (stage 2, then 4). |
| El Gotic | Narrow alleys with doglegs now (stage 1), tight plaça bulges, then real right-angle turns and an arch you pass under (stage 4). |
| L'Estacio | Opens from the street into the wide concourse, then narrows to the platforms: pick one of two, the train between them (stage 2). |
| El Besos | Straight, on purpose: flood wall, path, grass, river. The apron is the one wide step in it. |
| Les Obres | The path diverted by the works: a chicane through barriers, a plank bridge over the trench (stages 1 and 3). |
| La Castanyada | Round the square: the path circles the chestnut roaster's bonfire (stage 2). |
| La Ferralla | A lane between scrap piles that shifts left and right, a crane's reach overhead. |
| El Mosaic | The serpentine as now, the dragon stair splitting round the salamander (stage 2), the hypostyle grid, the viaduct's lean (see El Mosaic). |
| La Neteja | Straight and narrow: the chase needs a straight. |
| Dia de Partit | A quiet side street opens onto the closed avenue, wide and straight, then pinches through the stadium approach to the square. |

## Detours (art rooms off the main walks)

Santtu: "easter egg-like detours from the main walks, like you enter through
a secret door... say there's an entrance to a museum on the side of some
level, and when you enter, it's a little secret level in the style of Dali,
Picasso, Miro, maybe Joan Cornella... the levels don't have to be so secret,
just more of a detour, like you walk past a Gaudi house and there's a big
advertisement saying come in." Chosen over a separate art walk: the art
walks list in PROJECT.md becomes these rooms.

- **The door.** A doorway on the side of a walk with a banner over it
  ("EXPOSICIO - ENTRADA LLIURE"), and a queue or a greeter. Walk the dog
  in and the owner follows without looking up. Missing it costs nothing.
- **The room.** A short scene, well under a minute, with its own rules and
  its own look, then a door out onto the walk just past where you went in.
  It gives dog business and one goal of its own; the walk's timer and
  goals wait outside.
- **One per walk at most**, placed where the real city would have it: the
  modernist house on a La Rambla-like street, the gallery in El Gotic, the
  museum on the hill above El Mosaic.
- **Rooms, each an idea rather than a copy:**
  - Melting (after Dali): lampposts that droop when you lean the leash on
    them, long raking shadows that hide things, elephants on stilt legs on
    the horizon.
  - Primary shapes (after Miro): flat colours, heavy outlines, stars and
    eyes and ladders as the things to collect, so the level and the goal
    speak the same language.
  - Many sides (after Picasso): kept to the walls and faces around a plain
    floor, since a cubist floor would read as broken, not as art.
  - Impossible stairs (after Escher): greyscale pencil, stairs that tile,
    a loop that brings you back to the start one floor up, the owner
    dragged round it.
  - Deadpan (after Cornella): flat bright colours, blank smiles, one dark
    joke that plays out whatever the dog does.
  - Gaudi's house: curved walls, the mosaic, a chimney-pot roof garden as
    the exit.
- **Homage, not imitation.** The rooms borrow a way of seeing, never a
  specific work or a character. The artists' names stay out of the game:
  estates guard them (Picasso and Dali both as trademarks), and this game
  has already been renamed once over a trademark. Banners name the show
  ("EL SOMNI", "LA LINIA"), not the artist. Cornella is alive and working;
  his style is the most distinctive and the easiest to cross the line
  with, so that room waits until the others show how close is too close.
- **Order.** One room first as a proven prototype of the door, the pocket room transition, and the seamless return to the walk: **«EL SOMNI»** on Carrer del Gòtic (Walk 7: El Gòtic) implemented 2026-10-23 (`systems/detour.gd` & `world/detour_layer.gd`), featuring melting lampposts with leash droop elasticity, long dream shadows, the Golden Dream Bone, and stilt-silhouette horizon.

## Pickpockets (a system for most walks)

Santtu: "pickpockets would really suit many levels, if not all of them, and
stopping pickpocket should be a big goal too. there could be many ways to
stop one, like tangling, bumping (wallet lost if falling into a manhole tho),
slipping, all pretty slapstick of course, nothing too violent."

- **The tell.** A pickpocket is readable before he strikes (the design
  contract: predictable, never a surprise): cap pulled low, sidling up behind
  a mark, a tiptoe walk, a glance over the shoulder. The lift gets a beat:
  the hand goes in, a small "!" over the mark.
- **The mark.** Anyone in the crowd, and the owner above all: a human who
  never looks up from the phone is the perfect mark. He takes wallets, never
  the phone (the phone is the walk's fail state and stays the owner's
  problem).
- **The getaway.** With the wallet he runs, weaving the crowd toward a side
  street. The wallet is drawn in his hand so the player can follow it.
- **Stopping him.** Every stop is slapstick; he falls over, drops the
  wallet, sits up dazed and slinks off. Nobody gets hurt.
  - Tangle: the leash across his path wraps his legs; he hops and falls.
  - Bump: the dog charging at run speed bowls him over.
  - Slip: fish meltwater, oil, wet paint, a dropped ice cream, a banana
    skin from the fruit stall.
  - Trip: a seller's blanket pulled at the right moment, a chair, a kerb.
  - The owner: flung by the whirl into him, phone still up.
  - The manhole: knocked over next to an open manhole, the wallet drops in.
    He is stopped, but the wallet is gone ("...plop"): a stop that earns
    nothing.
- **The return.** The wallet pops into the air and lands; its owner picks it
  up, and a crowd near by applauds the dog. Returning the owner's own
  wallet is worth the most.
- **The goal.** A big goal on the walks that have pickpockets ("Stop a
  pickpocket", "Stop 3", "Stop one without the leash touching him", "Save
  your human's wallet"). If a pickpocket gets away with the owner's wallet,
  the results card says so.
- **Where.** Every crowded walk: La Rambla the most, then El Mercat, El
  Gotic, L'Estacio, La Castanyada and the beach. On walks with no crowd, a
  local stand-in with the same verbs: a squirrel lifting a picnic sandwich
  in El Parc, a magpie taking something shiny in El Bosc, a seagull taking
  a chip at the beach.

## Order

Done by the 2026-10-23 roster & visual polish pass:

1. Footprints and tracked sand/snow.
2. El Bosc and El Parc are two places. El Bosc has its own trail.
3. Pickpockets: the thief, the tell, the stops and the goal, on the crowded
   walks.
4. El Diluvi, L'Estacio, Les Obres and La Ferralla have their own furniture.
   The borrowed café terrace is gone.
5. El Gotic, La Castanyada and El Mercat have their own furniture. La
   Castanyada and La Neteja still enter through the market scaffold, then
   replace it.
6. El Mosaic's decoration (Doric fluted columns, Jujol ceiling medallions,
   serpentine bench, dragon stair and life), plus the 17-walk visual polish
   pass across every walk in the roster (including El Besos's riprap
   embankment, inflatable weir, flood wall stairs and waymarker totems). La
   Neteja's chase and the beach's own shore are in.
7. Each off-leash space has its kind, and its own hand-authored prop list
   (`LevelBuild.FREEDOM_PROPS`) and walk-specific furniture rendering rather
   than a single seeded generator.
8. El Barri is the first walk. The tutorial is stations on it.

Path shapes: bends are in use. El Parc's lake is in, and Les Obres has its
trench and plank. Stages 4 and 5 are still their own projects. El Gotic's
right-angle turns come first.

Detours come after the walks: one room to prove the door, then the rest.

## The campaign roadmap (planned at v1.63)

The plan as written at v1.63, a chase every fifth walk and a boss to end on. What 1.67 built differs: 27 walks in `Game.LEVELS` order, with Festa de Gràcia (the correfoc) as walk 26 after Els Senglars (wild boars, walk 25), no Passeig de Gràcia or Búnquers walk yet, and the finale as described under Walk 26 below.

### The Roster and Chases
- **Walks 1–4**: *El Barri*, *La Rambla*, *El Parc*, *Passeig Marítim*.
- **Walk 5: La Neteja (Chase 1 — The Street Sweeper)**: Narrow dawn alleyway, street sweeper devourer. Oblivious owner dawdles, Millie drags them south.
- **Walks 6–9**: *El Diluvi*, *El Mercat*, *El Gòtic*, *El Bosc*.
- **Walk 10: El Besòs (Chase 2 — The Flash Flood)**: River corridor flood surge with dual respites (upstream inflatable rubber weir at `y = -3112.0` and raised concrete maintenance apron at `y = -2050.0`).
- **Walks 11–14**: *L'Estació*, *Les Obres*, *La Castanyada*, *La Ferralla*.
- **Walk 15: Festa de Gràcia (Chase 3 — The Festival Monsters)**: Return leg through dense decorated paper-mâché streets where multiple festive monsters and runaway *gegants* / fire-dragons come to life and pursue in sequence, with street-turn respites between decorated blocks.
- **Walks 16–17**: *El Mosaic*, *Montjuïc*, *Dia de Partit*.
- **Walk 18: El Port (Port Vell / Barceloneta Wharf)**: Working fishing wharf along Moll dels Pescadors and Moll de la Fusta with timber boardwalk decking, quayside bollards, fish market crates, flapping seagulls, and Plaça del Far lighthouse.
- **Walk 19: Plaça Reial (The Arcaded Royal Square)**: Grand 19th-century neoclassical plaza in the Gothic Quarter framed by continuous portico colonnades, towering royal palms, Antoni Gaudí's 6-armed dragon-helmet lampposts (*Fanals de Gaudí*), Font de les Tres Gràcies central fountain, outdoor tapas terraces, and Spanish guitar busker.
- **Walk 20: El Veterinari (Chase 4 — The Clinic Escape)**: Millie reluctantly enters the vet clinic (an indoor waiting room off-leash area with other nervous pets on benches). Once she gets near the examination door and smells rubbing alcohol and rubber gloves, she panics and bolts out! Veterinary assistants with giant cones of shame and butterfly nets give chase. Her owner tries to drag her back toward the clinic ("Millie heel! It's just a checkup!"), adding leash resistance that Millie must overcome using zoomies, corner weaves, and obstacle slingshots.
- **Walks 21–24**: *Tibidabo / Funicular* (funicular slopes, amusement park overlook), *Passeig de Gràcia* (Modernist facades, luxury pavement), *Carretera de les Aigües* (panoramic dirt trail above the city; built as walk 22, `aigues`), *Parc del Laberint d'Horta* (cypress hedge maze walk).
- **Walk 25: Els Búnquers del Carmel**: High atmospheric sunset overlook over the entire city, setting the emotional and scenic stage for the finale.
- **Walk 26 as planned, built as walk 27: Rambla del Raval (the finale, El Gat)** (`systems/boss_gat.gd`):
  - **Arena**: the wide palm-lined promenade of the Rambla del Raval, terraces down both sides, and the cat's empty plinth at the foot of it. The plaça at the top, with his second plinth, is where your human will not go until he is dealt with (`HOLD_Y`).
  - **The prowl**: he climbs down as she sets off and keeps ahead of your human. Every swat is telegraphed by a dust ring where the paw will land (`SWAT_WARN`, 0.85 s); a near miss staggers him.
  - **Below half**: he charges her down a red lane. A taut leash across his path trips him (clothesline), a palm or a terrace in the way stuns him (smash), and your human flung into him knocks him silly (pummel). Dazed, a bark on his nose is a boop.
  - **The tangle**: out of fight he walks back to the plinth in the plaça and sits. The leash resting on three of his four legs within 1.5 s ties him up; he topples, and a bark on his snout settles him. Your human walks on into the plaça.
  - **Victory scene on the plinth**: side-on cinematic ("La Reina del Raval", `intro/film_plinth.gd`) where the cat purrs contentedly on the plinth, the dog leaps up triumphantly, your human snaps a victory photo with their phone flash, and the plaça erupts in confetti and fireworks before handing the walk back to reach the fountain.

### Artsy Detours (Hidden in plain sight)
- Museum and gallery side-rooms ("EXPOSICIÓ - ENTRADA LLIURE") off major walks:
  - Dalí: melting clocks, drooping lampposts, long raking shadows.
  - Miró: primary shapes, starry ladders, bold black outlines.
  - Picasso: cubist wall art and angled perspectives.
  - Gaudí: trencadís mosaic curves and chimney-pot roof garden exit.
- Designed to be easily found: clear, inviting entrance doorways on the walk edges that players can pop into for a short, delightfully distinct minigame room before returning smoothly to the walk.

### Free Play / Demo Mode
- A toggle in Settings (`FREE PLAY (DEMO)`) that allows unconstrained exploration of all walks without career progression barriers or star gates.
- While active, all career persistence (goals, stars, bone records, style records, wallet additions) is bypassed so practice runs never pollute legitimate campaign saves.
