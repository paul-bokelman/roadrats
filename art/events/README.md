# The three road events

Made in Blender by script. The sculpting tools are `lib.py`, the part builder and colours from `tools/kit`, the desert, people and truck in the pictures from `art/truck`: imported, not copied.

| File | What |
|---|---|
| `cow.py`, `export_cow.py` | The cow, near and far, its coats, skeleton and poses |
| `dust.py` | The dust devil: meshes, painted pictures, how it moves (`SPIN`, `sway`, `orbit`) |
| `bridge.py` | The bridge's parts and `layout(span)`: where each one goes |
| `loose.py` | Tumbleweed, hat, newspaper, the wreck |
| `export.py` | Writes everything but the cows. `check.py` reads the `.glb` files back |
| `final.py` | The review pictures: `blender -b --factory-startup -P final.py -- cow` (`herd`, `dust`, `bridge`, `gallop`, `twister`) |
| `look*.sh`, `look_*.py` | Quick looks while working. `block.py`: the two bridges in boxes |

All numbers are in the game's axes: metres, Y up, the cow faces +Z.

## Cow: `out/cow.glb` (7,035 triangles), `out/cow_far.glb` (1,171)
Perfectly imperfect: a head too big for it (`HK` in `cow.py`), a barrel of a body on thick legs, a heavy brow, a muzzle that sits off to its left, a back that sways, a right ear that has given up. Its left horn sweeps up; the right one broke long ago and hangs. 1.5 at the shoulder, 1.94 to the tip of the horn, 3.1 long with the tail, 2.0 across the horns. Origin: on the ground under the middle. From about 25 m away draw the far one instead: same skeleton, same animations.

- **Two surfaces:** `toy` (skin, horns, hair) and `eye` (eyes and the wet nose). Both use one picture. Change the coat by changing that picture: `tex/cow_rust.png` (the one in the `.glb`), `cow_cream.png`, `cow_plum.png`, `cow_sand.png`, `cow_belt.png` (1024), and the same with `_far` (256) for the far one; the two sets do not fit each other's mesh.
- **The coats** are painted, not textured: one main colour and one second colour in a few big shapes, bleached along the back and deeper below in steps that follow broad brush strokes, the road's dust dabbed on the legs. Nothing is the same on both sides: rust has a blaze that runs off to one side, odd socks and white dabs on its right flank; cream has rust patches and one over its left eye and ear; plum a cream patch over its right eye and three socks of three heights; sand a plum patch over its left eye and on its shoulder; the belted one a cream band that slants, and a star.
- **29 bones:** `root spine hips chest neck head jaw`, `tail1..4`, and `.L .R` of `uparm fore hoof`, `thigh shin foot`, `ear`, `lid`, `horn`. The hump, hips and belly are painted and sculpted, not boned.
- **Animations:** `gallop` loops in 0.667 s. It is in place: at speed 1 it wants about 8 m/s over the ground. `stand graze alarm toss gallop_stretch gallop_gather` are single poses to blend to. They hold turns, and the root's place; no scales, **and nothing for the horns**: the game turns and scales `horn.L` / `horn.R` itself, one way for each skeleton it runs (`StampedeLook.HORNS`), so a herd on five skeletons has five pairs of horns.
- **Eyes:** turning `lid.L` / `lid.R` opens and shuts them. Wide open is what makes it alarmed; under the brow it looks put upon.
- **Herd:** give each one its own start in the gallop, a size of 0.94 to 1.08 and one coat of eight in the order rust, cream, sand, plum, belted, rust, cream, plum.
- **Calf:** no model of its own. Whole animal x 0.56, `head` x 1.34, `horn` x 0.16, `hoof` x 1.15: nearly all head. Don't let it graze: the head goes into the ground.
- **Look at it:** `./look.sh look_cow.py views rust` (or `coats`, `poses`, `gallop`, `calf`): `renders/sheet.jpg`.

## Dust devil: `out/dust_devil.glb` (2,912 triangles, 11 parts), pictures in `tex/dust_*.png`
13 high, 1.6 wide at the waist, 9.4 at the top, the skirt 11 across. Every part's origin is on the axis at its own foot (rings carry a small offset). UVs: u goes round, v goes up; the pictures repeat both ways.

**It has a material of its own** in the game (`godot/events/dust_devil.gdshader`): see-through, both sides drawn, no depth written, hardly shaded (about 0.4 of its colour glows). Colour = picture; alpha = picture's alpha x vertex alpha. The vertex alpha already fades the ends of each ring and the top. `core` also fades towards its outline (alpha x how much the surface faces you). Imported by `look/dress.gd` as it is, it would come out as solid `toy`.

| Part | Foot | Turns a second | Also |
|---|---|---|---|
| `core` | 0 | 0.80 | The dark plum middle: what makes it read against sand and against sky. Draw it first |
| `ring_1` .. `ring_6` | 0, 1.9, 4.0, 6.1, 8.1, 9.9 | 0.62, 0.52, 0.43, 0.35, 0.28, 0.22 | Slide v down 0.10 a second, so the marks climb |
| `ribbon_1`, `ribbon_2` | 0 | 0.46, 0.38 | The strokes the eye follows |
| `skirt_1`, `skirt_2` | 0 | 0.34, 0.20 | Stays flat on the ground: no sway |

- **All turn the same way,** faster low down. Equal speeds look like a solid cone.
- **Sway:** a point at height y stands off the foot by k = (y / 13)^1.5: x = 1.3 k sin(1.1 t + 0.35 y) + 1.1 k, z = 0.95 k cos(0.8 t + 0.30 y). Move each ring by its value at foot + 1.5; bend `core` and the ribbons in the vertex shader. While it wanders, lean it by its speed so the top trails behind.
- **Starting and stopping:** scale width from 0.2 and fade from the ground up; to end it, fade the skirt first and lift the rest.
- **What it carries** (`out/debris.glb`: `hat`, `newspaper`, `plank`; `out/tumbleweed.glb`; people): circles 2.4 to 4 from the axis, 1 to 8 up, 0.40 turns a second low down to 0.24 high up. Nine things are plenty.
- **Close up** the rings cross each other in plain sight: when the camera is inside, fade the ring it is in.

**Tumbleweed** (1,378 triangles, `cloth`): 0.95 across, origin in the middle: roll it as a ball of radius 0.46.

## Bridge: `out/bridge_kit.glb` (23 parts; 32.6 m comes to 459 parts and 66,000 triangles before anything is dropped at a distance)
A hanging bridge of planks and rope that looks as if it should not hold. Both kinds were tried in boxes (`block.py`): from the driver's seat a trestle is only a flat strip, while this has a gate to aim at and a dip to drive down into; from the trailer there is nothing under the planks; and it does not care how deep the ravine is.

**Perfectly imperfect:** nothing in it is straight, level or of one length. The gate is two trunks that never grew straight, one a head taller (6.6 m and 4.7 m), with a rag on a pole at 8.7 m, a tyre over the short one, a warning off one nail, a bell and a bucket on a beam that sags and sticks out. Planks are 3.3 to 4.15 m long, of four woods, with a barn board, a road-works barrier and strips of roof tin among them, their ends sticking out as they like; ropes are fat, droop between their ties, and are knotted where they broke; the right cable hangs lower than the left. The colours are darker and warmer than the palette's wood and rope, because the game's shader pales what is round and thin and what faces the sun.

`bridge.layout(span)` is the plan the game copies; `out/bridge_32m.json` is its result for 32.6 m (part, bay, 3 x 4 transform). Middle of the bridge = origin, the road at height 0, the bridge along Z, traffic from -Z sees the sign on its right. Only the bridge: `blender -b --factory-startup -P export.py -- bridge`, then `tools/make_events.sh`.
- **Dip:** 0.055 x span in the middle, a parabola: y = -dip (1 - (2z / span)^2). The steepest is 12.4 degrees, at the ends.
- **Roughness is in the plan** (`ROUGH`): each plank lies -0.02 to +0.05 m off the curve where the wheels run (x ±1.2), neighbours within 4 cm of each other there, with a roll of up to 1.8 degrees, a nod of up to 2.5 and a yaw of up to 9 (to look at only). The solid deck follows these transforms, so this is what a wheel feels. A plank's x axis is stretched (0.92 to 1.16) and it lies up to 0.24 off the middle: every one still covers both wheel tracks.
- **Bay:** 4 planks, 1.36 long, fitted to the span. A bay has 4 planks (or what is left of them), 2 stringers, 2 guards, 2 lengths of cable, 4 of hand rope, and a bearer with its 2 hangers and their knots.
- **Span:** make it about 1 m **less** than the gap between the rims, so the piled-rock abutments stand out in the ravine. The rims must be solid 1.9 back from the ends.
- **Room:** 3.2 between the guards, 3.4 between the gate's trunks at their fattest, 3.65 under its beam where it sags most. The truck (2.74 x 2.92) clears it; **somebody standing on the cab roof (about 4.1) does not**. That is on purpose. What is solid of the gate (the game's boxes: posts 0.4 square at x ±2.12, the beam's underside at 3.62) lies inside the timber; the top of the tall trunk, the pole, the tyre, the bucket and the beam's long end are only seen.

| Part | Origin | Size X, Y, Z | Use |
|---|---|---|---|
| `plank_a`, `_b`, `_c`, `_d` | middle, underside | 3.3 to 3.7, 0.09 to 0.11, 0.27 to 0.32 | Sound ones, every 0.34: wood, bleached, greyed, a dark sleeper with a mend |
| `plank_red`, `plank_sign`, `plank_tin` | the same | 3.5 to 3.6 | A barn board, a road-works barrier, a strip of corrugated roof: the colour on the deck, two or three of each |
| `plank_cracked` | the same | 3.46, 0.25, 0.29 | Sags in the middle: the next to go |
| `plank_half_l`, `plank_half_r` | the whole plank's | 1.8, 0.10, 0.29 | What is left of one; also the two halves when one breaks |
| `plank_door` | the middle of three planks | 2.1, 0.19, 1.07 | Somebody's front door, over a hole three planks wide |
| `bearer` | middle | 4.2 along X | Crooked crossbeam under each bay's end, 0.25 under the deck |
| `stringer` | middle, top | 0.18, 0.18, 1.55 | A log under the wheels, x ±1.0 |
| `guard` | middle, underside | 0.27, 0.28, 1.5 | Low log at x ±1.675 |
| `cable`, `rope` | middle | 1.0 along Z | Stretch Z to length. Cable: gate to gate. Rope: hangers and hand rope |
| `knot`, `rope_end` | where it ties | | Hanger on cable, a mended hand rope; a snapped end, hanging down |
| `gate`, `gate_beam` | ground; the beam's middle | 6.1 x 9.3; 6.5 long | 0.45 back from the edge. The beam comes off |
| `anchor`, `abutment`, `sign` | ground; deck height at the edge; ground | | Where the cables end; the piled rock; LIMIT 5, no, 2 TONS, probably, off its last nail |

- **A name that begins with `plank`** is a plank to the game (it lies in a row and can break); nothing else may be called so.
- **Breaking:** one plank: swap it for the two halves and let them fall. A bay: drop everything with its number, put a `rope_end` on each side. All of it: let go of one gate's cables; the deck swings down and hits the far wall.
- **Speed:** draw the planks, ropes and knots as multimeshes; those still whole need no body of their own.

## Wreck: `out/wreck.glb` (1,708 triangles)
A red truck like theirs on its back, a wheel off, planks around it. 6.7 x 2.3 x 9.6, origin on the ground. For the bottom of the ravine, a little to one side of the bridge. Made to be seen from 50 m up.
