# Road Rats: the look

**Perfectly imperfect, hand-painted.** Chunky, crooked, hand-built shapes; on them plain colour and paint that the shader lays on. (The rest of this page is being rewritten today; where it disagrees with this first section, this section wins.)

## Crooked on purpose: the rule for every model
The tools are in `tools/kit/look.py` (its top lists them); scripts with their own modelling tools do the same by hand. Worked examples, each straight piece beside the same piece made crooked: `tools/look/wonk_examples.py`, standing in the lab (`godot/look/lab.tscn`).
1. **Nothing is square, straight, level or the same twice.** Every part gets at least one of: a lean, a taper, a bend, a sag, a twist. `m.box(size, at, color, wonk=1.0)` picks them by the model's seed; `lean=(4, -2), taper=0.8, bend=(0.05, 0), twist=6, sag=0.1` say them exactly.
2. **Lean as one thing.** Build a whole shack, stall or fence inside `with m.crooked((w, h, d), lean=(5, -3), sag=0.1, twist=4):` so that its parts lean together and nothing comes apart. Walls and posts 3 to 6 degrees, small things up to 10; collision boxes stay straight, so no more than 6 on what people walk into.
3. **Fat foot, thin top.** Posts, legs, poles and walls taper by 10 to 30% (`taper=0.7` to `0.9`). Thicker than real: posts 16 cm and up, planks 6 cm and up.
4. **Level lines sag.** Roofs, rails, beams, shelves, awnings and wires hang in the middle: `sag` of 3 to 6% of the length.
5. **Planks, not panels.** Anything of wood is `m.planks((w, h, thick), at, WOOD)`: each board has its own width, length, tilt and tone, gaps between, tops that don't line up, now and then one missing (`skip=0.1`). Never one box for a wooden wall.
6. **Hung, not mounted.** A sign hangs from one nail, turned 10 to 20 degrees; a shutter from one hinge; a lamp off centre. Put the nail at the origin of a `m.moved(...)` and turn that.
7. **Mended and knocked.** One or two `m.patch(w, h, at, color)` in another colour on a big surface; one `with m.dented(at, radius, deep):` on tin, drums and car bodies. Few and big, where eyes go.
8. **Sets are uneven.** Rows of posts, bottles, steps, fence rails: `m.uneven(height, 0.1)`, `m.stray(0.05)` for each one's height, gap and turn. No two the same; none on a grid.
9. **Colour strays a little, part by part:** it does by itself (5%); `m.tone(color, 0.09)` for more between boards and sheets. One main colour a thing, one second, one accent.
10. **Edges stay round and the silhouette stays simple.** Crooked is in the big shape, seen from 30 m; it is never made of small noise, and never broken: a thing still looks as if it does its job.

## Shapes
- **Big shape first.** It reads as a silhouette from 30 m, by its outline and one or two colours.
- **Chunky:** thicker than real. Nothing thinner than 2 cm; bars and pipes 3 cm and up.
- **Every edge is round:** 1 to 3 cm on things in the hand, 2 to 6 cm on furniture and buildings, up to a quarter of a layer's height on rock. Three segments up close, one far off. The rounded edge is what catches the light: a sharp edge looks unfinished.
- **Smooth surfaces**, detail made as shape (bolts, planks, folds, a dent), in few places, where eyes go: a face, a handle, a grille. Leave the rest plain.
- Slightly wonky, never broken. Real desert things, simplified.

## Colour
- From `tools/kit/palette.py` (in the game: `Palette`). One main colour a thing, one second, one small accent.
- The land is calm: sand-coloured, with soft patches and faint ripples; the rock is a muted orange. The sky is a soft blue. Things are the strongest colours on screen: red, mint, teal, yellow, cream.
- Golden hour is amber light, long violet-blue shadows and a sky from pale gold at the horizon to soft blue above. Never pink.
- Orange with dark stripes belongs to the tiger. Blue, red, green and yellow all over belong to the players.
- **Nothing is black or grey.** The darkest is plum; white is cream; metal leans violet.

## Surfaces
Materials by name, in `godot/look/materials/`. No other material, no photo textures.

| Name | For |
|---|---|
| `toy` | Skin, the tiger, plastic, anything smooth. Takes the player's colour |
| `cloth`, `rubber` | Clothes, straps, rope, seats; tyres, hoses |
| `paint` | Painted metal: bleached on top, a few worn edges |
| `steel`, `chrome` | Bare or dark iron; bumpers, trim |
| `wood`, `plaster` | Planks; walls and concrete |
| `eye` | Eyes and lamps that are off: the only really glossy thing |
| `glass`, `glow`, `wire` | Windows; lit things; mesh |
| `sand`, `rock`, `asphalt`, `dirt` | The land |

## Light
- One sun, a little warm. Shade is filled with sky blue from above and warm sand from below, so it is violet and never black.
- Far things go pale and lilac. A mesa on the horizon needs only its outline.
- A place adds no light of its own by day.

## Never
Outlines. Noise or dirt all over. Sharp edges. Mirror shine. Grey. Text too small to read from where you stand. Small stones and litter to fill a gap: empty desert is the look.

**Judge it in the lab** (`godot/look/lab.tscn`), next to the truck and people, at midday and at golden hour, never on its own on a grey background.
