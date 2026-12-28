# The small things

Everything people carry, throw, eat or fall over, built in Blender by script. `out/` is what the game takes.

| File | What |
|---|---|
| `jar.py` | The jar of fun pills, its eight pills, the heaps inside it |
| `off_truck.py` | The truck's own loose things, taken over from `art/truck/things.py`: `hay_bale`, `egg_crate` (his `crate`), `cooler`, `gas_can`, `rope_coil`; `spare_wheel` is the truck's own front wheel. Added: straw, lids, cap, spout, eggs and ice apart, grips. Also `egg`, `egg_broken` |
| `everyday.py` | All the rest, one function each |
| `finds.py` | What is new with "Keep it together": the crew's food (`bean_can`, `sandwich`, `melon`, `melon_splat`), `plank_half`, and junk that is only funny (`boot`, `hubcap`, `flamingo`, `trophy`, `radio`). Its tools and colours are its own |
| `base.py` | Colours, handwriting, labels, joining, export. Uses the tools in `art/truck/kit.py` and `lib.py` (sculpted shapes). **The wonk** is here: `crooked` (a board sawn by eye), `stack` (a body of rings with a belly and a lean), `dent`, `daub`, `patch` (sewn or riveted), `on_skin` (a rib on a surface), `jit` (a tint of its own), and `wonk`, which pushes a finished prop out of true with all its parts and grips (the table `WONK` says how far each one goes) |
| `build.py` | `blender -b --factory-startup -P build.py -- [start of a name...]` writes `out/<prop>.glb` |
| `peek.py` | `... -P peek.py -- <out.png> <name,name> [width] [gap] [--turn=25] [--gold]`: a quick row of finished props with only their shapes and corner colours, to judge the silhouette in seconds |
| `look.py` | `... -P look.py -- <view,view or all> [width] [samples]` writes `renders/`, from `out/`, with the game's materials imitated |
| `canvas.py` | The pages of the Twombly canvas "Road Rats Props" |

**The style** (docs/ART.md): perfectly imperfect. Nothing square, straight, level or the same twice; fat feet, thick edges, big features; one main colour, one second, one accent; every plank and panel its own tint. The jar and the pills are as the owner approved them.

**Conventions** (as in Godot: metres, +Y up, the front faces +Z). Import with `look/dress.gd`: materials are the library's own, white, the colour is in the vertices (sRGB, alpha under 1 = worn edge). The origin is on the ground under the middle, as the thing stands or lies at rest. Lids, caps and the like are separate named parts, modelled shut, each with its origin where it turns or screws. No part of a prop is skinned or animated.

**Grips** are empty nodes: the middle of the fist, their +Y the way that is up in the fist. `grip_r`, `grip_l`: one hand. `grip_two_a` is on +X, `grip_two_b` on -X: where the two palms go.

**Use these in the game, not `art/truck/out/things.glb`**: they stand on the truck's `spot_*` nodes the same way, but `egg_crate` goes on `spot_crate`, the rope coil here lies flat (his hangs), and the wheel is the size of the ones on the road (1.0 across, his loose one is 0.92).

## The jar
**Approved by the owner as it is: don't change how the jar or the pills look.** As shown, full with its lid on, it is under 5,000 triangles.

`jar_fun_pills.glb`, 0.12 x 0.16 (built at 0.09 x 0.12 and made 1.3 times bigger as a whole, so it is seen on the ground: nothing else about it changed), 0.4 kg, glass. Collider: cylinder, radius 0.057, height 0.159.

| Part | What |
|---|---|
| `jar` | Foot, shoulder, neck, tape and writing, painted light. Always shown |
| `glass` | The see-through wall. Always shown |
| `lid` | Lift it 0.03 and take it away for the jar with its lid off. Origin at its foot, y 0.102 |
| `pills_full`, `pills_half`, `pills_low` | **Show one, hide the other two** (none when empty). 46, 24 and 8 pills. They are simple ones, with the faces nobody can see taken out and a dark middle: never take a pill out of a heap, use `pill_1` to `pill_8` |

`pill_1` to `pill_8`: capsule, star, face, button, glowing one, egg, stripes, bitten heart. 3 to 5.5 cm (1.3 times as built, like the jar), 430 to 830 triangles each, 0.005 kg. Collider: a ball of radius 0.0156. They stand upright on their origin; spilled, turn 2, 3, 4 and 8 by 90 degrees about X so that they lie flat. Nothing about a pill says what it does: pick its effect without looking at its number.

## Everything else
Sizes are x, y, z. Triangles are with all parts.

| Prop | Size | Triangles | Parts | Grips | Kilos | Stuff | Collider |
|---|---|---|---|---|---|---|---|
| `hay_bale` | 1.15 x 0.41 x 0.58, straws included; twisted, sagging, fat teal twine | 2,300 | | two | 18 | straw | box 1.0 x 0.42 x 0.52 |
| `crate` (SOCKS) | 0.69 x 0.49 x 0.59, hollow, wider at the foot; boards of different lengths and paints, one askew, one post and a brace behind stick up, a corner knocked in; the middle boards painted teal right round, SOCKS in cream | 2,000 | `lid` lifts off | two (rope handles) | 7 | wood | box 0.58 x 0.42 x 0.50; open: floor and four walls 0.03 thick, 0.39 high |
| `egg_crate` | 0.69 x 0.46 x 0.58, open, wider at the top; posts of different heights; the middle boards painted cream right round | 1,700 | `egg_1` to `egg_4`, on straw: hide one when it falls out or breaks, and put an `egg` or `egg_broken` in the world | two (its ends) | 5 | wood | floor at 0.26 and four walls 0.03 thick, 0.40 high |
| `egg` | 0.11 x 0.09 x 0.09, on its side | 96 | | one | 0.06 | egg | ball, radius 0.043 |
| `egg_broken` | 0.22 x 0.09 x 0.20 | 400 | the splat and two bits of shell | | | | none |
| `cooler` | 0.82 x 0.43 x 0.50, hollow; a fat foot, the lid askew and taped | 2,800 | `lid` turns about X at its back edge, -95 is open; `inside`: ice and four beers, hide it when empty | two (handles) | 8 full, 3 empty | plastic | box 0.68 x 0.42 x 0.45; open: floor and four walls 0.035 thick, 0.34 high |
| `gas_can` | 0.30 x 0.49 x 0.43; a fat belly, dents, a riveted cream patch | 1,600 | `cap`; `spout` (crooked), carried on its side. To pour: hide `cap`, put `spout` on `mouth` | one (the handle) | 10 full, 2 empty | metal | box 0.21 x 0.40 x 0.37, box 0.12 x 0.07 x 0.17 on top |
| `water_jug` | 0.32 x 0.43 x 0.34; fat foot, big orange cap | 1,700 | `cap` | one (handle) or two | 12 full, 1 empty | plastic | cylinder, radius 0.15, height 0.35 |
| `beer_bottle` | 0.12 x 0.28 (a third bigger than life); stubby, a short thick neck, leaning; a pale band right round and a teal cap, so it shows on warm ground | 1,300 | `cap` | one | 0.6 | glass | cylinder, radius 0.052, height 0.27 |
| `beer_bottle_empty` | 0.12 x 0.28 | 970 | | one | 0.3 | glass | the same |
| `beer_broken_neck` | 0.10 x 0.20; keeps its cap and a strip of the label | 630 | what stays in the hand | one | 0.15 | glass | cylinder, radius 0.046, height 0.195 |
| `beer_broken_base`, `beer_shard_1` to `3` | 0.11, 0.07, 0.05, 0.04 | 310, 16 each | | | 0.1, 0.02 | glass | cylinder; none |
| `spare_wheel` | 1.02 x 0.35 x 1.00, lies flat, hubcap (dented) up; three sewn patches | 2,300 | | two | 22 | rubber | cylinder, radius 0.50, height 0.32 |
| `rope_coil` | 0.54 x 0.21 x 0.41, lies flat: three fat loops of orange hemp, a loose end with a red whipping | 980 | | one | 3 | cloth | box 0.46 x 0.19 x 0.34 |
| `plank` | 3.06 x 0.07 x 0.47 (0.13 at its bent nail): the long one that bridges a washout; warped, split at one end, a chipped red stripe | 1,170 | | two (`grip_two_a`, `_b` near its -X end) | 9 | wood | box 3.0 x 0.07 x 0.45 |
| `shovel` | 1.21 x 0.09 x 0.31, along x, blade at +x; a bent handle | 930 | | two | 2.5 | metal | box 0.90 x 0.05 x 0.05, box 0.34 x 0.06 x 0.30 at x 0.48 |
| `rock_small` | 0.25 x 0.18 x 0.17; three beds shoved out of line, a dark band, a pale top | 550 | | one | 3 | stone | box 0.22 x 0.16 x 0.17 |
| `rock_big` | 0.50 x 0.39 x 0.38; five beds, two dark bands, a pale top | 1,400 | | two | 35 | stone | convex |
| `traffic_cone` | 0.49 x 0.46 x 0.49; squashed, its tip bent over, two fat cream stripes | 840 | | one (near the top) | 2 | rubber | box 0.44 x 0.04 x 0.44 and a cone |
| `cattle_skull` | 0.73 x 0.50 x 0.48; big eye holes, one horn long and curling, one broken short, a crack, a tooth missing | 2,000 | | two (the horns) | 4 | bone (stone) | box 0.22 x 0.22 x 0.42, box 0.66 x 0.10 x 0.08 at y 0.24 |
| `cash_roll` | 0.22 x 0.14 x 0.14; fat and lopsided, a pale note with $50 on it over the top, a thick red band off the middle, one corner come loose, the inner notes sticking out at one end | 2,800 | | one | 0.2 | paper | cylinder along x, radius 0.066, length 0.19 |
| `cash_note` | 0.20 x 0.02 x 0.09 | 540 | printed on both sides | one | 0.001 | paper | box |
| `lantern` | 0.24 x 0.35 x 0.17; leans, a big head | 1,700 | `glass`; `flame`: hide it when out; `handle` swings about X | one (the handle) | 1.5 | metal | cylinder, radius 0.085, height 0.28 |
| `bean_can` (BEANS) | 0.20 x 0.30 x 0.19 (a third bigger than life), lid peeled back, its label pale right round | 1,100 | | one | 0.5 | metal | cylinder, radius 0.082, height 0.2 |
| `sandwich` | 0.28 x 0.20 x 0.26 with its pick | 900 | | one | 0.4 | | box 0.22 x 0.11 x 0.17 |
| `melon` | 0.41 x 0.30 x 0.30 | 700 | | two (its ends) | 5 | | capsule along x, radius 0.145, length 0.37 |
| `melon_splat` | 0.70 x 0.16 x 0.58: three pieces, bits, a wet place | 860 | | | | | none (remains) |
| `plank_half` | 1.45 x 0.07 x 0.46, splintered at +x; a bent nail stands 0.06 out of it | 280 | | two | 4 | wood | box 1.36 x 0.07 x 0.45 at x -0.05 |
| `boot` | 0.21 x 0.35 x 0.43, toe forward, tongue out | 1,600 | | one (the leg) | 1.2 | cloth | box 0.15 x 0.10 x 0.34, box 0.15 x 0.24 x 0.16 behind |
| `hubcap` | 0.40 x 0.12 x 0.38, domed, a wide teal ring and a red middle, lies good side up, one edge bent | 650 | | one (the rim) | 1.0 | metal | cylinder, radius 0.19, height 0.1 |
| `flamingo` | 0.96 x 0.21 x 0.66, lying on its side: wire leg at -x, head at +x, beak forward | 1,500 | | one (the leg: a club) | 0.9 | plastic | three boxes: body, neck and head, leg |
| `trophy` (LAST) | 0.33 x 0.42 x 0.18 | 1,300 | | one (the stem) | 1.5 | metal | box 0.15 x 0.056 x 0.12, cylinder radius 0.08, height 0.32 |
| `radio` | 0.38 x 0.49 x 0.14 with its aerial | 1,100 | | one (the handle: it hangs) | 1.8 | plastic | box 0.30 x 0.185 x 0.10 |

The brand (Old Dust), the notes and the handwriting are our own; the letters are drawn stroke by stroke, no font.

**Left out:** a frosted, solid jar was tried and dropped: the pills no longer showed.
**In the game** these are `godot/things/models/` (`tools/make_props.sh`); what each weighs and how it is held there is its `ThingDef`, which wins over the table above.
