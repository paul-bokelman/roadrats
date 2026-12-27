# events: rules for Claude
What happens on the way of one run: the stampede, the dust devil, the bridge. Details: `docs/ARCHITECTURE.md` (Road events).
- **The host begins an event, nothing else goes over the network** but who is lifted, which planks broke and who met the beam. Where cattle and dust are follows from a seed and the seconds since (`RoadEvent`), on every machine by itself.
- **Whoever moves the rig pushes it** (`ride.synced.is_mine()`): never apply a force to a ride on another machine. People are hit by the host (`Hits.strike`), lifted by their own machine (`Player.pull`).
- Cattle are no bodies. Don't give them any: 32 of them are cheap because they are a sum.
- An event that isn't running has no nodes and no `_process`; a test holds it. The bridge sleeps unless somebody is near.
- A new material or model in an event: add it to `EventsRehearsal`, or it is prepared, and felt, in the middle of the drive.
- What is solid of the bridge (`BridgeDeck`) and what is seen (`BridgeLook`) lean by the same angle and lie on the same curve (`BridgePlan`). A wheel feels with one ray, so the rows of planks touch.
- Slow and straight, the bridge holds: that is the promise. Test at 4, 6, 8, 10 and 13 m/s after touching its numbers: none, a few, a dozen, stuck or nearly, gone.
- Numbers: `events_tuning.tres`. Models and the bridge's plan: `tools/make_events.sh`, from `art/events/out`.
- Look at it: `tools/film.sh /abs/out.mp4 res://events/events_film.tscn --seconds=12 --event=ravine --view=seat` (options at the top of `events_film.gd`).
- Judge a view from `--view=seat` and `--view=bed` first: they are the players' own eyes, and the bonnet hides most of the road. What must be seen from far off has to be tall.
- After touching the herd or the bridge: `events/drive.tscn` on seeds 1, 3 and 7. The rig gets through all of them.
