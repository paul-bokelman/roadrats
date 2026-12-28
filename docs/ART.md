# Road Rats: the look

**Perfectly imperfect, hand-painted.** Chunky, crooked, hand-built shapes in plain strong colours; on them paint that the shader lays on: brush strokes, soft gradients, dry-brushed edges, chips. The land is the calm, beautiful part; the things people use are the loudest. The light tells the time. Nothing is copied from another game.

![Midday](pictures/look/day_midday.jpg)
![Golden hour](pictures/look/day_golden.jpg)
![Sunset](pictures/look/day_sunset.jpg)
![Dusk](pictures/look/day_dusk.jpg)
![Night](pictures/look/day_night.jpg)

## 1. Crooked on purpose: the rule for every model
The tools are in `tools/kit/look.py` (its top lists them); scripts with their own modelling tools do the same by hand. Worked examples, each straight piece beside the same piece made crooked (and a shack made too timidly, between them): `tools/look/wonk_examples.py`, standing in the lab.
1. **Nothing is square, straight, level or the same twice, and it shows from across the road.** Every part gets at least one of: a lean, a taper, a bend, a sag, a twist. `m.box(size, at, color, wonk=1.0)` picks them by the model's seed; `lean=(7, -3), taper=0.7, bend=(0.08, 0), twist=6, sag=0.3` say them exactly. If you have to look for it, it is too little: double it.
2. **Lean as one thing.** Build a whole shack, stall or fence inside `with m.crooked((w, h, d), wonk=1.0):` (or `lean=(6, -3), twist=6, taper=1.18, along="y"`) so that its parts lean together and nothing comes apart. Huts and walls 3 to 6 degrees, posts and towers 4 to 8, small things up to 12; a part on its own (`m.box(..., wonk=1.0)`) gets half that lean, so it stays on its neighbours. Collision boxes stay straight: where people walk against something that leans more than 6 degrees, fit its solid to the leaning shape.
3. **Fat foot, thin top; buildings the other way.** Posts, legs and poles are a fifth to two fifths thinner at the top (`taper=0.6` to `0.8`). Huts, stalls and walls are a tenth to a fifth **wider at the top** than at the foot (`taper=1.1` to `1.2, along="y"`): top-heavy, like a drawing. Thicker than real: posts 20 cm and up, planks 8 cm and up, nothing thinner than 2 cm.
4. **Level lines sag, and roofs have a real swayback.** Rails, beams, shelves, awnings and wires hang in the middle by a twentieth of their length; a roof by a tenth (`sag=0.4` on a 4 m roof), built inside one `crooked` so its sheets sag together. Upright things belly: `bow=`, `swell=`.
5. **Planks, not panels.** Anything of wood is `m.planks((w, h, thick), at, WOOD)`: each board has its own width (from half to one and a half of the mean), length, tilt, taper and tone, uneven gaps, tops that don't line up (`uneven=0.12` and more), now and then one missing (`skip=0.1`). Never one box for a wooden wall.
6. **Hung, not mounted.** A sign hangs from one nail, turned 15 to 25 degrees, bigger than it should be and lopsided; a shutter from one hinge; a lamp off centre. Put the nail at the origin of a `m.moved(...)` and turn that.
7. **Mended and knocked.** One or two big `m.patch(w, h, at, color)` in another colour on a big surface (a third of its width); one deep `with m.dented(at, radius, deep):` on tin, drums and car bodies. Few and big, where eyes go.
8. **Sets are uneven.** Rows of posts, bottles, steps, fence rails: `m.uneven(height, 0.1)`, `m.stray(0.05)` for each one's height, gap and turn. No two the same; none on a grid.
9. **Colour strays a little, part by part:** it does by itself (5%); `m.tone(color, 0.09)` for more between boards and sheets.
10. **Edges stay round and the silhouette stays simple.** Every edge is bevelled (1 to 3 cm in the hand, 2 to 6 cm on furniture and buildings, up to a quarter of a layer on rock). Crooked is in the big shape, read from 30 m; it is never made of small noise, and never broken: a thing still looks as if it does its job. Proportions are pushed: fat bases, big heads, thick edges.

![A box, too little, and this much](pictures/look/wonk_shack.jpg)

**This much, not this little.** Left: a box for a shed, wrong. Middle: crooked by numbers too small to see (2 degrees of lean, even planks, a flat roof): it reads as a box slightly out of true, and is just as wrong. Right: the style. The lean, the flare, the swayback and the fat posts all read from the road.

![Straight and crooked: drums, posts, signs](pictures/look/wonk_things.jpg)

In each pair the left one is wrong (a true cylinder, an upright post, a sign bolted on square) and the right one is the style.

## 2. Painted: what the shader does, and what a model must give it
A model carries **shape and plain colour only**. The paint is laid on by the one shared shader (`look/shaders/soft.gdshaderinc`), on every model, with no UVs and no textures of your own:

| The shader paints | From what | So the modeller |
|---|---|---|
| **Brush strokes** that follow the surface, each a little lighter or darker, the light ones warmer | The model's own space, from three sides | Leaves big faces plain. Don't model scratches |
| **A soft gradient:** paler and warmer towards the top | Height above the model's origin, from knee height up | Puts the origin at the foot |
| **Dry-brushed, chipped edges** | Vertex alpha 0 on bevels (`look.py` writes it; by hand: paint the bevel's alpha 0) | Bevels every edge. `m.worn = False` keeps a part's edges clean |
| **Chips and paler patches** on faces | The material (`paint`, `plaster`, `steel`) | Picks the material by what the thing is made of |
| **A painted highlight:** a flat patch of lighter paint, not a shine | The sun | Nothing |

- Colour is in the vertices (sRGB), face by face; vary it panel by panel with `m.tone`. A second colour is a second part, not a texture.
- All of it fades to the plain colour by 55 m, so far things are flat shapes.
- What bends (skin, clothes on a body) takes no strokes: `toy` and `cloth` stay clean. Players and the statue are the cleanest shapes on screen.
- **Never:** photo textures, noise all over, modelled dirt, outlines, mirror shine.

**Materials**, by name, in `godot/look/materials/`. No other material.

| Name | For | Paint on it |
|---|---|---|
| `toy` | Skin, plastic, anything smooth. Takes the player's colour | Gradient only |
| `cloth`, `rubber` | Clothes, straps, rope, seats; tyres, hoses | Gradient; faint strokes on rubber |
| `paint` | Painted metal and painted wood: the truck, signs, pumps, drums | Strong strokes, bleached top, worn edges, chips to rust |
| `steel`, `chrome` | Bare or dark iron, tin; bumpers, trim | Strokes, worn edges; chrome shows the sky |
| `wood` | Planks, posts (UVs in metres along the grain: `look.py` writes them) | Grain, strokes, pale worn edges |
| `plaster` | Walls, concrete, adobe | Strong strokes, patches, chips to the clay under it |
| `marble` | The statue | Faint strokes, lilac folds, a clear highlight |
| `eye` | Eyes and lamps that are off: the only really glossy thing | None |
| `glass`, `glow`, `wire` | Windows; lit things; mesh | None |
| `sand`, `rock`, `asphalt`, `dirt` | The land (below) | |

## 3. The land
- **Rock** (`rock`): strata in four flat tones whose edges a dry brush has dragged, lying level through the whole valley; a cap of gold sand on whatever lies flat, with a ragged edge, tinted by the rock under it; a few dabs of redder and bluer rock up close. Give it the rock's colour in the vertices and alpha 0 on edges. Big simple forms: a few dozen faces, each plane one value of light.
- **Sand** (`sand`): long sweeps of the brush with the wind, two tones with a dragged edge between them, dabs of a redder and a paler sand, fields of ripples near, and at the feet of whoever walks hard-edged dabs and dry strokes a hand wide. Vertex colour is the ground's colour there; alpha 0 is gravel.
- **Road** (`asphalt`, `dirt`): rolled on along the road; its edge crumbles into the sand.
- Far off only the big tones are left. Nothing shows as a weave.
- **Dense where it matters** (the road's edge, stops, finds, landmarks), wide open between. Landmarks are read from a kilometre: one strong silhouette each.

## 4. Colour
From `tools/kit/palette.py` (in the game: `Palette`). Warm, strong, few.
- **A thing:** one main colour, one second, one small accent. Things people use are the strongest colours on screen.
- **The land is calm and changes along the valley.** The rock stays in one family the whole way, orange to rust to wine; what changes is the second colour. Five stretches, each a sand, a rock and a darker rock for its strata (`STRETCHES`); at most three band colours in one stretch:

| Stretch | Sand | Rock | Strata | Palest |
|---|---|---|---|---|
| Flats (the start) | `SAND_PALE`, `SAND_RED` | `ROCK_PALE` | `ROCK` | `ROCK_CREAM` |
| Wash and dunes | `SAND_OCHRE`, `SAND_WHITE` | `ROCK` | `ROCK_RUST` | `ROCK_PALE` |
| Striped hills (the one lilac stretch) | `SAND_PALE`, `SAND` | `ROCK_BONE` | `ROCK_VIOLET`, one band of `ROCK_RUST` | `ROCK_MAUVE` |
| Canyon, ravine, the climb | `SAND_RED`, `SAND` | `ROCK_RUST` | `ROCK_CRIMSON` | `ROCK` |
| High mesa (the buyer) | `SAND_WHITE`, `SAND_ROSE` | `ROCK_PALE` | `ROCK_RED` | `ROCK_CREAM` |

- **What grows is dusty:** `CACTUS`, `OLIVE`, `SAGE`, `BRUSH`, `STRAW`. Water is one thin line of `WATER` at the bottom of a drop.
- **What sings against it:** the cool colours: `TEAL`, `TURQUOISE`, `MINT`, `AQUA`; then `RED`, `YELLOW`, `PINK` as accents. Whitewash is `WHITE`, tin is `TIN`, rust is `RUST`.
- **The statue is `MARBLE`**, the palest thing in the valley, with `MARBLE_SHADE` in its folds: it must read from the far end of the truck at night.
- Blue, red, green and yellow all over belong to the players.
- **Nothing is black or grey.** The darkest is `PLUM`; white is cream; metal leans violet. Shade is a dusky brown of the sand's own family by day and at golden hour, a few tones under the lit sand and never purple (squint: an orange and gold desert with cool shadows); wine-brown at sunset, lilac at dusk, blue at night. Tarmac in shade is grey-violet.

## 5. Light: the day
`DesertAir.day` runs with the run's clock. The moods are `look/*.tres`; the air blends from each to the next.

| `day` | Mood | Sun | Shade | Sky and air |
|---|---|---|---|---|
| 0 | **Midday** | High, white | Short, brick | Soft blue, white clouds, cream haze |
| 0.6 | **Golden hour** | Low, amber | Long: dusky brown on sand, grey-violet on tarmac | Pale gold at the horizon, dust in the light, the haze glows toward the sun |
| 0.7 | *(late, on the way)* | Lower, orange | Longer | Peach all over: it keeps the sky from passing through mauve |
| 0.8 | **Sunset** | On the horizon, huge, red-orange | Very long, wine | On fire: gold below, orange, deep red above; burning clouds. No pink, no violet |
| 0.85 | *(afterglow, on the way)* | Just gone: the last red on the walls | Violet | An orange horizon under a dusky blue: it keeps the sky from passing through pink |
| 0.9 | **Dusk** | Gone; a peach afterglow where it set | None: even lilac light | Deep blue above, lilac, one muted rose band on the horizon; the first stars, the moon |
| 1 | **Night** | The moon: a little cold light from the other side | Soft, blue | Stars, a crescent, an ember on the horizon, dark blue haze. A lamp or the truck's headlight is what you see by |

- **The haze is thick and warm** (decided 27 December 2026 while the owner was away, from the references; before that the air was "clean"). It is what gives the valley its depth: a wall 100 m off has lost a fifth of its colour, at 300 m nearly half, past a kilometre only its outline is left. Near, it is cream by day, gold at golden hour, dusty orange at sunset; farther off it turns lilac (dusty red at sunset), so layers of distance are layers of colour. Lilac at dusk, blue at night; toward a low sun it glows. So: a far thing needs only a strong outline, and near things must be stronger in colour than you think.
- **Pink:** one muted rose band on the horizon at dusk, and nowhere else in the sky (decided the same day; before that "never pink"). Sunset is gold, orange and red.
- Shade is filled from above and by warm sand from below: never black, at any hour.
- A place adds no light of its own by day; at dusk and at night its lamps and signs are what draws you to it. The minutes when the sky still has colour and the lamps are already on are the best of the day: do not spend them at noon.

## 6. Judge it in the lab
`godot/look/lab.tscn`: a stretch of road with the game's own truck, crew, gas station and rocks. Never judge a model alone on a grey background.
- One picture: `tools/shot.sh /abs/out.png res://look/lab.tscn --time=0.8 --from=x,y,z --at=x,y,z` (`--graphics=0` for Low).
- The truck's headlight comes on in the lab after dusk (`lamp` is the view along its beam): night is judged with it on.
- Every view at every time of day in one run: `tools/godot.sh --path godot --audio-driver Dummy --resolution 1280x720 res://look/lab.tscn -- --tour=/abs/folder [--views=road,truck] [--times=midday,night]`.
- Any other scene at any time of day: add `--air-day=0.9` after the `--` (it holds that scene's air there, whatever its own script asks for). Look at your work at dusk and at night, not only at noon.
- A film of the whole day: `tools/film.sh /abs/out.mp4 res://look/lab.tscn --day --seconds=7`.
