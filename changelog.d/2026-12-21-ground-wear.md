## 2026-12-21 - Ground that is more than one colour

- The plain corridors wear the marks a walked path collects, laid down the line people walk (`world/ground_wear.gd`): Les Aigües' gravel has the cyclists' tyre tracks and pebbles kicked to its edges, El Mosaic's sand has footprints and scuffs, Llevant's concrete has hairline cracks and sand blown up off the beach, El Parc's dirt has fallen leaves and a bike's track, La Ferralla's yard has oil stains and the forklift's ruts, Les Obres has the trucks' muddy ruts and standing water, and Montjuïc's path has prints, pebbles and leaves.
- Every mark is drawn into the walk's cached ground, so the walks pay no new draw call, and it lands only on the path's own ground: never on water, a patch, a boardwalk or a lawn.
