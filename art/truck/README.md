# The farm truck and its trailer

An old 1960s stake truck from "Little Hope Farm" and the flat trailer it tows, falling apart. **Its face:** a gap-toothed grin for a grille (one gold tooth), a steer's horns on the hood (the right one snapped), the right headlight hanging out of its socket by the wire, a red door off an ice lorry, a fender in primer, a rolled mattress, a shovel and a bucket roped to the left half of the roof (the right half is for riding), its number on the hood painted out twice, stickers on the cab's back, road dust up to the knees, a bicycle hooter by the driver's window, a dream-catcher on the passenger's visor (part of `visor_R`), inside the cab a stained cream headliner, bare worn metal round the windows, teal below them and a small cracked mirror hung crooked, one brow raised over the good eye, a fat leaning stack; the cab sags 2 degrees to the driver's side. `out/` is what the game takes; the first, smaller truck is in `old/`.

| File | What |
|---|---|
| `truck.py`, `cab.py`, `trailer.py`, `things.py` | The models, by script (`kit.py`: the modelling tools) |
| `export.py` | `blender -b --factory-startup -P export.py -- [turquoise, blue or cream] [folder]` writes the two `.glb`; the game uses turquoise |
| `render.py`, `stage.py` | Pictures: `... -P render.py -- turquoise hero,hitch 1600 64` (or `all`) |
| `blockout.py` | The three box layouts it was chosen from |
| `canvas/make.py` | The pages of the Twombly canvas "Road Rats Rig" |

The pictures use the game's guy (`godot/cast/guy.glb`) and the statue from `art/cargo/out`, when it is there.

All numbers below are as in Godot: metres, +X to the truck's left, +Y up, +Z ahead. Import with `look/dress.gd`: the materials are the library's own (`paint`, `wood`, `steel`...), white, the colour is in the vertices (sRGB, alpha 0 = worn edge), wood has its UVs in metres.

## Truck (`out/truck.glb`, 47,400 triangles, 70 surfaces). Origin: on the ground, 3.8 ahead of the hitch
| | |
|---|---|
| Length, width, height | 8.0 with the tailgate down (z 3.78 to -4.21), 2.6 (2.74 at the mirrors, 3.18 at the side steps), cab roof 2.54, the mattress on it and the stack 2.92 |
| Bed floor | Top at y 1.10; 2.36 wide between the walls, 4.60 long: z 0.94 to -3.66 |
| Walls | Waist-high: three boards and a fat yellow rail, its top **0.75 above the floor (y 1.85)**. They are part of `body`. The front wall: x ±1.18 at z 0.91. Each side wall is two pieces at x ±1.21: z 0.94 to -0.50 and z -1.30 to -2.86. Nothing at the back |
| Openings | Two a side, 0.80 between the posts: z -0.50 to -1.30 (behind the cab) and z -2.86 to -3.66 (the back corner) |
| To hold (yellow) | `rail_F`, `rail_L1`, `rail_L2`, `rail_R1`, `rail_R2`: the walls' rails, 0.08 thick, top at y 1.85. `rail_cab`: a hoop behind the cab at z 0.90: up at x +0.97, its bar across at y 2.30 to 2.38 as far as x -0.30, then down on to the front rail at x -0.45; **right of that it is open: the way up to the roof**. `rail_roof`: along the right edge of the cab roof, x -0.76, z 1.11 to 1.90, top y 2.73. `rail_post_L1` to `L4`, `rail_post_R1` to `R4`: a tall post with a knob each side of every opening, x ±1.26, z -0.46, -1.34, -2.82, -3.62, top at y 2.27 (origin at the floor). The chains hang from the last ones |
| Tailgate down | On a level with the floor, on to z -4.21 |
| Cab | Floor 0.72, cushion 1.12, back window (no glass) x ±0.55, y 1.64 to 2.20 |
| Wheels | Radius 0.50. Front (±0.99, 0.50, 2.78), rear (±1.00, 0.50, -2.00), two tyres a side at the back |
| Hitch | (0, 0.55, -3.80) |
| Steps | Under each opening two wooden treads 0.70 long with a yellow edge: tops at 0.38 (x ±1.30 to ±1.58) and 0.74 (x ±1.22 to ±1.44). Running boards 0.52 and 0.60 (the cab sags); one each side of the hitch at 0.53. **To the roof:** two bales (1.52, 1.94), then a wooden step on the cab's back above them, 0.54 x 0.27, top at y 2.24 at (-0.81, 2.24, 0.875), then the roof 2.54 |

| Part | Turns or moves |
|---|---|
| `wheel_FL FR RL RR` | About X; the front two steer about Y |
| `steering_wheel` | `rotation.z`, plus = left. Its own Y is up, Z is the column. Rim 0.25 from the middle |
| `door_L`, `door_R` | About Y: -70 and +70 (the mirror is part of it). Gone: two hinge pins and their bent leaves stay |
| `hood` | About X: -50, its origin (0, 1.54, 2.42); the horns are on its nose. **It slopes from y 1.54 at the cowl to 1.32 at the nose, so the driver sees the road over it** (from 8 m ahead, eye at (0.42, 1.80, 1.36)). Gone: the engine shows |
| `headlight_glow`, `taillight_glow` (the trailer has a `taillight_glow` too) | Lit lenses in the `glow` material: **show every `*_glow` node only while the lamp is on** |
| `headlight_L`, `headlight_R` | **The left one (the driver's) works.** The right one is dead and hangs from its origin (the wire's top, in the empty socket): let it swing |
| `tailgate` | Modelled **down** (0). Shut: +90 about X (0.54 high, lower than the walls); its outside then says "IF YOU CAN READ THIS I LOST MY TRAILER" |
| `chain_L`, `chain_R` | Modelled tight, for the tailgate down. Tailgate shut: point them straight down (about 25 degrees) |
| `handbrake` | About X: -35 is pulled |
| `radio_knob_L`, `radio_knob_R` | `rotation.z`, plus = left, any amount |
| `needle_gas` | In a red pod that stands **on top of the dash above the radio**, at (-0.33, 1.69, 2.19), out of the driver's road and turned to his eyes: 0.19 across, a painted E and F. Modelled at nought (empty): `rotation_degrees.z = -120 * share`. Red: the first third |
| `needle_heat` | Under the tape of a small dead dial; nothing to show. Goes when nothing names it |
| `needle_speed` | Modelled at a stand: `rotation_degrees.z = -240 * share` |
| `visor_L`, `visor_R` | Folded up; about X, -110 brings them down over the glass |
| `dice`, `dash_hen` | The dice in the far right top corner of the windscreen, the hen at the far right of the dash. Hang from and stand on their own origins: let them swing and nod, a few degrees about X and Z |
| `fuel_cap` | On the truck's **right**, 0.76 above the ground, 0.25 across, facing outwards. Off: move away and hide |
| `hitch_pin` | Up 0.25 to uncouple |
| `wheel_*`, `bumper_front` | Come off: a bare hub with its studs and a scraped bright face, two brackets stay. The bumper's origin is its rope-tied right end (-0.80, 0.50, 3.69): loose, it droops from there |
| `hooter` | A bicycle hooter outside the driver's window, (1.05, 1.62, 2.20); its origin is the rubber bulb: squeeze it (scale) when the horn sounds |
| `body` (with the bed, its walls and steps, and both wings), `windscreen` | Fixed. The windscreen is two panes, each 0.74 wide and 0.82 tall (y 1.50 to 2.32), a post 0.07 thick between them |

**Places (empty nodes):** `seat_driver`, `seat_passenger` (on the cushion), `bed_floor`, `cab_roof`, `hitch`, `exhaust`, `steam`, `fuel_filler`, `dash_light` (0.28 in front of the gas dial and a little above: a small light there makes it readable at night; nearer, it bleaches the letters), `headlight` (on the glass of the lamp that works, the left one, (0.88, 0.97, 3.63), +Z ahead: the spot light goes here). Where loose things start (they are not in this file; moved so that no opening is blocked): `spot_hay_1` to `spot_hay_5` (`2` lies on `1`; `1`, `3`, `4` and the cooler stand along the front wall, `5` and the spare by the left wall between the openings), `spot_crate`, `spot_cooler`, `spot_gas_cans` (the middle of a pair, one behind the other), `spot_meat` (clear floor by the tailgate), `spot_spare`, `spot_rope` (under the right rail). `spot_pills`: in the tin lid on the dash, for a jar up to 0.12 across.

**Colour:** faded turquoise (chosen by the owner) with cream; red for the odd door and what is turned; **yellow is what hands hold**. The other two are still in `truck.py` (`PALETTES`) for pictures.

## Trailer (`out/trailer.glb`, 11,700 triangles, 21 surfaces). Origin: on the ground under the middle of the deck
| | |
|---|---|
| Hitched | Its origin is 7.00 behind the truck's; the whole rig is 12.7 long |
| Deck | Top at 1.00, 2.30 wide, 3.70 long (z ±1.85). Open in front and behind |
| Sides | None: empty stake pockets along the edge (to x ±1.24), two broken stubs to 1.27. The painted beam on the left is bent out and down behind the wheels (to x 1.27 at the back corner, 0.04 lower), the one on the right sags 0.03 in the middle, where an iron strap mends it; the planks are of 17 widths and lengths, their tops within 0.01 of 1.00 |
| `anchor_1` to `anchor_4` | An iron ring at each corner for the ropes, (±0.95, 1.06, ±1.55): 1 front-left, 2 front-right, 3 back-left, 4 back-right |
| Wheels | Radius 0.42 at (±0.98, 0.42, 0.10) and (±0.98, 0.42, -0.80) |
| `nose_wheel` | Radius 0.15; its origin is its middle. Up (towed, as modelled): (0.57, 0.45, 2.13). Down (standing): (0.57, 0.15, 2.13). Rolls about X; it sits crooked on its hub, so it wobbles |
| `nose_leg` | What carries the wheel: same origin, goes up and down with it (0.30), never rolls |
| `eye` | (0, 0.55, 3.20): lies on the truck's `hitch` |
| `toolbox_lid` | The stepping stone: top at 0.92, 0.76 x 0.54, middle at z 2.38. Opens about X: -100 |
| `cage` | Where the cargo stands: the middle of the deck. `strap_LF LB RF RB` (x ±0.86, y 1.05, z 0.30 and -0.42) are the old strap points, without rings now; they go when nothing names them |
| `wheel_FL FR RL RR` | Come off: a bare hub stays |
| `deck` (with the drawbar, toolbox and rings), `safety_chain` | Fixed; `safety_chain` is for hitched and straight: hide it when uncoupled |

**The way across:** floor 1.10, tailgate 1.10, a gap of 0.14, the box 0.92, a gap of 0.26, deck 1.00. Every step is under the 0.36 he can walk up; the box is all there is to stand on, with the road beside it. Worked out on paper, not tried: the trailer can turn about 70 degrees before a drawbar bar gets near the steps.

## Loose things
The game's are in `art/props/out`. The ones here (`things.py`) are only for the pictures.
`hay_bale` (1.0 x 0.52 x 0.42), `crate` (0.58 x 0.46 x 0.40), `cooler` (0.68 x 0.46 x 0.42), `gas_can` (0.18 x 0.36 x 0.46), `spare_wheel` (radius 0.46), `rope_coil` (hangs from its origin). Each stands on its origin and has no parent. Five bales start on the truck: two stacked by the front wall on the right (`spot_hay_1`, `2`: x -0.83, z 0.40) are the way up to the cab roof.

## Solid shapes (boxes are enough)
Floor 2.42 x 0.15 x 4.60; each side wall in two pieces 0.11 x 0.75 at x ±1.24 (z 0.94 to -0.50 and -1.30 to -2.86); front wall 2.42 x 0.75; tailgate 2.34 x 0.10 x 0.54; side steps 0.28 x 0.06 x 0.70 at y 0.35 and 0.22 x 0.06 x 0.70 at y 0.71; cab roof 1.80 x 0.12 x 1.20 at y 2.48, clear on its right half; the mattress on its left half 0.30 x 0.30 x 0.88 at (0.36, 2.72, 1.50); the step to the roof 0.54 x 0.06 x 0.27 at (-0.81, 2.21, 0.875); cab back, bonnet and front wings as on the first truck; trailer deck 2.30 x 0.10 x 3.70, box 0.76 x 0.27 x 0.54.
