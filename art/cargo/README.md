# The statue

The cargo: the game's guy in marble, larger than life and very pleased with himself, built in Blender by script. `out/` is what the game takes.

| File | What |
|---|---|
| `statue.py` | Everything: his shapes, the carving, the marble, the export. `blender -b --factory-startup -P statue.py -- [look] [rough]` writes `out/*.glb`; `look` also draws `renders/`; `rough` is coarse and quick. It needs no other folder |
| `bring.sh` | `out/*.glb` into `godot/cargo/models/`, imported with `look/dress.gd` |

**Conventions** (as in Godot: metres, +Y up, the front faces +Z, his left is +X). Colour is in the corners (sRGB; alpha 0 on the sharp ridges and the plinth's edges, where the game dry-brushes a worn edge, else 1); the materials are the library's by name: `marble` for the marble and the gilding on the wreath (cream as `MARBLE` in `tools/kit/palette.py`, veins a little deeper than `MARBLE_SHADE`), `plaster` for the dark eyes and the pigeon's mark, `chrome` for the brass plaque, `cloth` for the rope. No part is skinned or animated.

**How he is made:** smooth shapes joined (`head`, `body`, `arm_point`, `arm_hip`, `plinth`), meshed, cut down to a few triangles, and whatever is nearly flat made one flat (`carve`): the marks of a chisel. Nothing is mirrored: the plinth's two blocks are turned against each other, one corner is knocked off, one brow is raised, the plaque hangs askew. He leans back from the belly up (`LEAN`): chin up. Where a piece breaks off, both sides are cut by the same plane 3 mm apart (`HEAD_CUT`, `ARM_POINT_CUT`, `ARM_HIP_CUT`) and the faces on it are raw, darker stone.

## `statue.glb` (7,150 triangles), origin on the ground under the middle of the plinth
Whole: 1.66 x 2.08 x 1.35, from (-0.86, 0, -0.44) to (0.80, 2.07, 0.91).

| Node | Origin (the middle of its break) | Box, as it sits on him | What |
|---|---|---|---|
| `Body` | 0, 0, 0 | (-0.47, 0, -0.44) to (0.47, 1.39, 0.42) | Plinth (0.84 x 0.36 x 0.74: a foot 0.15 high, a block 0.75 x 0.66 on it), feet, legs, belly (radius 0.44 at y 0.93) and trunk in his undershirt up to the neck at y 1.275, the stumps of both shoulders, the plaque on the front |
| `Head` | 0, 1.275, -0.008 | (-0.33, 1.25, -0.43) to (0.34, 2.03, 0.35) | From below the grin up: mouth, tongue, eyes, brows, dad cap with its peak, the laurel wreath (gilded) |
| `ArmPoint` | -0.384, 1.319, 0.107 | (-0.86, 1.24, 0.04) to (-0.30, 2.07, 0.91) | His right arm, pointing ahead, up and out to his side, so that from the front it is an arm that points and not one finger held up; the fingertip is as high as his cap and the foremost point |
| `ArmHip` | 0.425, 1.178, -0.024 | (0.34, 0.73, -0.19) to (0.80, 1.26, 0.23) | His left arm: elbow out, fist on his hip |

Hide a node and the break shows on `Body`. Put the loose piece where the node was and let it fall.

**Where it breaks** (`broke`): no clean plane; the stone steps in and out by one to two centimetres, the same on both sides, so the pieces fit and a thin jagged seam shows while he is whole. What lies inside the shape as it was before it broke is painted dark raw stone (0.42, 0.40, 0.47): a missing arm or head is a dark patch from 20 m.

**Chips** (`CHIPS`): the corner of the cap's peak, a flat flake off his belly, a bite out of the plinth's front edge and one out of its back corner, painted a paler raw. **The pigeon's mark** (`stain`): on the front of his cap to his left, white with a dull rim, a dark middle and two runs towards the peak; thin shells 4 to 12 mm off the marble, part of `Head`, so they go with it.

## The loose pieces, each lying at rest, origin on the ground under its middle
| File | Size x, y, z | Triangles | How it lies |
|---|---|---|---|
| `statue_arm_point.glb` | 1.19 x 0.21 x 0.22 | 1,000 | Along x, the finger at one end, the break at the other |
| `statue_arm_hip.glb` | 0.56 x 0.27 x 0.44 | 840 | Flat, bent like an L |
| `statue_head.glb` | 0.80 x 0.78 x 0.68 | 2,400 | On the back of its head, grinning at the sky; the break faces -x, the cap +x |

## The rope
| File | Size | Triangles | What |
|---|---|---|---|
| `rope_span.glb` | 0.05 x 0.05 x 1.00 | 128 | One metre of rope from the origin along +Z, twisted, in two shades of hemp: scale it along Z between two points |
| `rope_knot.glb` | 0.13 x 0.09 x 0.13 | 180 | A knot, origin in its middle |

**The form is painted** (`shade_of`): the game's sun makes none on white. Rays from every corner to what is near and to the midday sky: the look's `MARBLE_SHADE` under the belly, the arms, the chin and the peak and between the legs, deeper where it is deepest, `MARBLE` on what faces up. **The arms are round** (finer, smooth except at real edges); the hand lies along the forearm: a fist with three knuckles, the thumb over them, a finger of two joints. Judge him under the real air with `godot/cargo/yard/statue_light.tscn` (`--day=`, `--view=bed|cab|near|hand|face`).

**By night:** his front keeps less of the painted shade and what faces up is paler than `MARBLE`, so by moonlight he is the palest thing on the trailer (measured from the bed at night: he 42, the trailer's planks 16, of 255); the truck's own planks before the camera are still paler (53). More than that is the material's.

**Weak:** At night he is darker than the sand (the material's, asked of `look`). The veins are only as fine as the triangles. The chips on the peak and the plinth are small: seen from a metre, not from the truck. He was not compared again with the guy as reshaped on 27 December: beside the player in the film scene he is still plainly the same man. The plaque's writing is dashes.
