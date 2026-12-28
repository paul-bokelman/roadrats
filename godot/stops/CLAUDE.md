# stops: rules for Claude
The places along the road. Details: `docs/ARCHITECTURE.md` (Stops).
- A stop is a scene of kit pieces (group `stops`), marks, and loose `Thing`s under `Loose`. Selling, stealing, keepers and the hose are other systems' work, which finds the marks through `Stop`. Two things a stop does itself: the pump blows up (`Pump`) and the buyer's plane leaves (`PlaneLeaves`); the host decides both, and nothing runs while nothing happens.
- **Crooked on purpose, never tidy:** every building leans, sags or swells (`@crooked`), posts taper and disagree, panels and planks differ in length and colour, something is patched, something hangs by one bolt. Each place has a tall sign read from 150 m both ways and one huge thing nobody forgets. A lean stays under 5 degrees on what people touch: what is solid is not bent.
- Models: one file a place, `tools/kit/stops_<place>.py`; shared ones in `stops.py`, `stops_things.py`; tools in `stops_parts.py`. Build named pieces: `tools/make_kit.sh gas_can_giant sign_gas`. A sign's words are changed there.
- One idea and one trim colour for each place: gas yellow, mechanic orange tin, diner red, stall pink and hand-painted, buyer plum, start teal. Names are plain and funny, never a real brand.
- What lies there to buy is exactly what `RunTuning.sells` says (a test holds it). Prices are never written on a model. What can be taken lies plainly in sight.
- Loose things: `things/thing.tscn` with a `kind`, a little above what they stand on, none in the rig's way. They rest on the stop's own `Floor`.
- Truck and trailer drive through every stop forwards (`RigWay`). Nothing solid within 0.8 m of that way: the test names what is too near. Move the thing, never the truck. In front (z over 3.6) stands nothing at all: that is where they turn round, and where the plane takes off.
- Doorways 1.5 m, 0.7 m or more between things: the test walks a person to everything.
- Seen at night by `glow` (bulbs, a few panes); no light but the burning pump's.
- **A compound, never one hut:** a main building, two or three more, an inside with a back door, junk along the way in, a roof or deck to climb to with something on it. A ladder is its picture in a piece plus a `StaticBody3D` under the scene's `Rails` (layer 64, a box where the ladder is). A window is cut out of the wall's solids and filled with a `see_through` pane of its own.
- What does something is a small script of its own with a signal on `Stop` (`pump_blew`, `plane_leaving`, `bell_rang`, `wreck_fell`); the host decides.
- Other systems find nodes by name (`sound` by the start of the name: `Sign*`, `GasCanopy`, `TinShed`, `Hangar`, ...; `Pump`, `PlaneLeaves`, `Plane`, `Bell`, `PoleWreck`, `PoleCar`, `SignScrap`, `Loose`, `Rails`): don't rename them.
- Numbers: `stops_tuning.tres`.
- Look at it: `tools/shot.sh /abs/out.png res://stops/stage.tscn --stop=diner --eye=.. --look=.. [--crew] [--day=0.9]`; from the road at 60 m, the pull-off, on foot, at night.
