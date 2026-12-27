# The farm truck and its trailer

An old 1960s stake truck from "Little Hope Farm" and the farm trailer it tows. `out/` is what the game takes; the first, smaller truck is in `old/`.

| File | What |
|---|---|
| `truck.py`, `cab.py`, `trailer.py`, `things.py` | The models, by script (`kit.py`: the modelling tools) |
| `export.py` | `blender -b --factory-startup -P export.py -- [turquoise, blue or cream] [folder]` writes the two `.glb`; the game uses turquoise |
| `render.py`, `stage.py` | Pictures: `... -P render.py -- turquoise hero,hitch 1600 64` (or `all`) |
| `blockout.py` | The three box layouts it was chosen from |
| `canvas/make.py` | The pages of the Twombly canvas "Road Rats Rig" |

The pictures use the game's guy (`godot/cast/guy.glb`) and the cage and tiger from `art/tiger/out`.

All numbers below are as in Godot: metres, +X to the truck's left, +Y up, +Z ahead. Import with `look/dress.gd`: the materials are the library's own (`paint`, `wood`, `steel`...), white, the colour is in the vertices (sRGB, alpha 0 = worn edge), wood has its UVs in metres.

## Truck (`out/truck.glb`, 41,100 triangles, 65 surfaces). Origin: on the ground, 3.8 ahead of the hitch
| | |
|---|---|
| Length, width, height | 8.0 with the tailgate down (z 3.78 to -4.21), 2.6 (2.74 at the mirrors), cab roof 2.54, stack 2.92 |
| Bed floor | Top at y 1.10; 2.36 wide between the walls, 4.60 long: z 0.94 to -3.66 |
| Walls | 1.28 above the floor (top at 2.38), boards 0.19 with gaps of 0.07; one board missing on the left, one snapped on the right; nothing at the back |
| Tailgate down | On a level with the floor, on to z -4.21 |
| Cab | Floor 0.72, cushion 1.12, back window (no glass) x ±0.55, y 1.64 to 2.20 |
| Wheels | Radius 0.50. Front (±0.99, 0.50, 2.78), rear (±1.00, 0.50, -2.00), two tyres a side at the back |
| Hitch | (0, 0.55, -3.80) |
| Steps | Running boards 0.56; one stirrup a side at 0.58, z -0.94; one each side of the hitch at 0.53 |

| Part | Turns or moves |
|---|---|
| `wheel_FL FR RL RR` | About X; the front two steer about Y |
| `steering_wheel` | `rotation.z`, plus = left. Its own Y is up, Z is the column. Rim 0.25 from the middle |
| `door_L`, `door_R` | About Y: -70 and +70 (each carries its `mirror_L`, `mirror_R`) |
| `hood` | About X: -50 |
| `tailgate` | Modelled **down** (0). Shut: +90 about X |
| `chain_L`, `chain_R` | Modelled tight, for the tailgate down. Tailgate shut: point them straight down (about 25 degrees) |
| `handbrake` | About X: -35 is pulled |
| `radio_knob_L`, `radio_knob_R` | `rotation.z`, plus = left, any amount |
| `needle_gas`, `needle_heat` | Modelled at nought (empty, cold): `rotation_degrees.z = -120 * share`. The red marks are the first and the last quarter |
| `needle_speed` | Modelled at a stand: `rotation_degrees.z = -240 * share` |
| `visor_L`, `visor_R` | Folded up; about X, -110 brings them down over the glass |
| `dice`, `dash_hen` | Hang from and stand on their own origins: let them swing and nod, a few degrees about X and Z |
| `fuel_cap` | On the truck's **right**, 0.76 above the ground, 0.25 across, facing outwards. Off: move away and hide |
| `radiator_cap` | Off: move away and hide |
| `hitch_pin` | Up 0.25 to uncouple |
| `wall_L1 L2 L3 R1 R2 R3 F` | Each panel apart, 1 at the front: can be knocked off |
| `body` (with the bed and both wings), `bumper_front`, `windscreen` | Fixed; the bumper can come off |

**Places (empty nodes):** `seat_driver`, `seat_passenger` (on the cushion), `bed_floor`, `cab_roof`, `hitch`, `exhaust`, `steam`, `fuel_filler`. Where loose things start (they are not in this file): `spot_hay_1` to `spot_hay_5` (`2` lies on `1`), `spot_crate`, `spot_cooler`, `spot_gas_cans` (the middle of a pair, one behind the other), `spot_meat` (clear floor by the tailgate, nearest the tiger), `spot_spare`, `spot_rope`. `spot_pills`: in the tin lid on the dash, for a jar up to 0.12 across.

**Colour:** faded turquoise, chosen by the owner. The other two are still in `truck.py` (`PALETTES`) for pictures.

## Trailer (`out/trailer.glb`, 10,400 triangles, 21 surfaces). Origin: on the ground under the middle of the deck
| | |
|---|---|
| Hitched | Its origin is 7.00 behind the truck's; the whole rig is 12.7 long |
| Deck | Top at 1.00, 2.30 wide, 3.70 long (z ±1.85). Open in front and behind |
| Sides | Stakes to 1.43, one board from 1.22 to 1.40 |
| Wheels | Radius 0.42 at (±0.98, 0.42, 0.10) and (±0.98, 0.42, -0.80) |
| `nose_wheel` | Radius 0.15; its origin is its middle. Up (towed, as modelled): (0.57, 0.45, 2.13). Down (standing): (0.57, 0.15, 2.13). Rolls about X; it sits crooked on its hub, so it wobbles |
| `nose_leg` | What carries the wheel: same origin, goes up and down with it (0.30), never rolls |
| `eye` | (0, 0.55, 3.20): lies on the truck's `hitch` |
| `toolbox_lid` | The stepping stone: top at 0.92, 0.76 x 0.54, middle at z 2.38. Opens about X: -100 |
| `strap_LF LB RF RB` | Strap points at x ±0.86, y 1.05, z 0.30 (F) and -0.42 (B): behind the tiger's face; `cage` is where the cage's floor stands |
| `deck` (with the drawbar, toolbox, sides and rings), `safety_chain` | Fixed; `safety_chain` is for hitched and straight: hide it when uncoupled |

**The way across:** floor 1.10, tailgate 1.10, a gap of 0.14, the box 0.92, a gap of 0.26, deck 1.00. Every step is under the 0.36 he can walk up; the box is all there is to stand on, with the road beside it. Worked out on paper, not tried: the trailer can turn about 70 degrees before a drawbar bar gets near the steps.

## Loose things
The game's are in `art/props/out`. The ones here (`things.py`) are only for the pictures.
`hay_bale` (1.0 x 0.52 x 0.42), `crate` (0.58 x 0.46 x 0.40), `cooler` (0.68 x 0.46 x 0.42), `gas_can` (0.18 x 0.36 x 0.46), `spare_wheel` (radius 0.46), `rope_coil` (hangs from its origin). Each stands on its origin and has no parent. Five bales start on the truck: two stacked by the front wall on the right are the way up to the cab roof (floor 1.10, 1.52, 1.94, wall 2.38, roof 2.54).

## Solid shapes (boxes are enough)
Floor 2.42 x 0.15 x 4.60; each side wall 0.11 x 1.28 x 4.60 at x ±1.24 (or one per panel); front wall in three (below the window, two beside it) and its top board; tailgate 2.34 x 0.10 x 0.54; cab roof 1.80 x 0.12 x 1.20 at y 2.48; cab back, bonnet and front wings as on the first truck; trailer deck 2.30 x 0.10 x 3.70, box 0.76 x 0.27 x 0.54, side boards.
