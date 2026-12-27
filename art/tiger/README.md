# The tiger and its cage

Built in Blender by script. `blender -b -P final.py -- main` writes `out/tiger.glb`, `out/cage.glb` and the pictures in `renders/final/`; `bring.sh` copies the models into the game.
`CAGE` in `cage.py` picks the cage: **`'A'`, third-hand (chosen)**, `'B'` home-made, `'old'` the red wagon. Quick look: `./lookab.sh A quick hero eye lock`.

## Cage A in `out/cage.glb`
Metres, in the game's axes: X the cage's left (seen from inside, facing the door), Y up, +Z the door end. Origin: middle of the underside. 8,630 triangles, one material, one 2048 texture.
Body about 1.1 x 1.2 x 2.0. It leans to +X, so its top edge reaches X = +0.61 to +0.73 on that side and only -0.45 to -0.51 on the other; the broom stands up to 1.39. Floor top 0.115.

| Part | Parent | Pivot (in the cage) | Size X, Y, Z | Moves |
|---|---|---|---|---|
| `Cage` | | 0, 0, 0 | 1.34, 1.39, 2.12 | Everything that stays still |
| `Door` | `Cage` | 0.588, 0.005, 1.026: hinge side | 1.04, 0.99, 0.11 | Turn +Y: 0 shut, 100° open (pictures); 5° looks forced but still held; ±1 to 2° as an idle rattle |
| `Bolt` | `Door` | 0.098, 0.601, 1.085 | 0.34, 0.14, 0.11 | Slide +X 0.085 to 0.10 to draw it. Its handle has the red grip |
| `Lock` | `Cage` | -0.468, 0.543, 1.092: on the post | 0.16, 0.25, 0.11 | Chain and tiny padlock, one part. Turn Z -62° when undone: it hangs from the post, clear of the door. Do this before the door moves |
| `Hatch` | `Cage` | 0.096, 1.212, 0.228: its back edge | 0.51, 0.09, 0.46 | Turn X -108° to -112° open |
| `Bar1` | `Cage` | 0.626, 1.140, 0.678: top end | 0.09, 0.93, 0.12 | Loose bar, +X side. Rattle X and Z up to 7° |
| `Bar2` | `Cage` | -0.448, 1.145, -0.355: top end | 0.12, 0.96, 0.06 | Loose bar, -X side. Same, the other way |
| `Strap1` to `Strap4` | `Cage` | ±0.60, 0.107, +0.62 and -0.52 | empty | Middle of the four iron eyes for the straps. 1 and 3 are on +X, 2 and 4 on -X; 1 and 2 are nearest the door |

- **`Rack`**, a shape key on every part with a mesh: 0 at rest, 1 leans the top 0.15 further to +X. Set it to the same value on all of them. Going below 0 straightens the cage. Pivots don't move with it, so keep the door shut or nearly shut while it is high.
- The hole pushed in the door's bars is there so both eyes show from a player's eye height (1.135) in front of the door. Keep the tiger's face near X = 0.
- `Cage B` has the same names; its `Bolt` is the bicycle lock (hangs from the post) and its `Lock` the bungee.
