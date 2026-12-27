# stops: rules for Claude
The places along the road. Details: `docs/ARCHITECTURE.md` (Stops).
- A stop is a scene of kit pieces (group `stops`) and marks. It has no logic, no lights and nothing that runs; selling, stealing, keepers and the hose are other systems' work, which finds the marks through `Stop`.
- Models: `tools/kit/stops.py` (buildings, signs), `stops_things.py` (what stands in them), `stops_parts.py` (walls with openings, roofs, lettering). `tools/make_kit.sh stops`. A sign's words are changed there.
- One idea and one trim colour for each place: gas yellow, mechanic orange tin, diner red, stall pink and hand-painted, buyer plum, start teal. Names are plain and funny, never a real brand. Before adding a prop, take one away.
- What lies there to buy is exactly what `RunTuning.sells` says (a test holds it). Prices are never written on a model.
- Truck and trailer drive through every stop forwards (`RigWay`). Nothing solid within 0.8 m of that way: the test names what is too near. Move the thing, never the truck. In front (z over 3.6) stands nothing at all: that is where they turn round.
- Doorways 1.5 m, 0.7 m or more between things: the test walks a person to everything.
- Look at it: `tools/shot.sh /abs/out.png res://stops/stage.tscn --stop=diner --eye=.. --look=.. [--crew] [--evening=1]`; from the road at 80 m, the pull-off, inside, above.
