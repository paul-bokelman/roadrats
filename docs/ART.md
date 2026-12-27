# Road Rats: the look

Toys left out in the desert sun. Strong plain colours, big soft shapes, warm light, violet shade, clean air.

![The crew, the cage and the buyer's hangar at midday](pictures/stops/buyer_1.jpg)
![The truck at the gas station at midday](pictures/stops/gas_station_1.jpg)
![Golden hour at the diner](pictures/look/12_golden_diner.jpg)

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
