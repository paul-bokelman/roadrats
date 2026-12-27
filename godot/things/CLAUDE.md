# things: rules for Claude
Every loose object, what happens to it, and the lab. Details: `docs/ARCHITECTURE.md` (Things).
- A new object is a `ThingDef` file and a piece (`pieces/`: a model from `art/props` and its shapes), never a script. Models come in through `tools/make_props.sh`; never edit `models/`. If a property is missing, add it to `ThingDef` for all of them.
- `Thing` extends `LooseThing` (`truck/`): riding, sliding, falling off and syncing are there. Never ask its *body* where it is: `place()`, `in_frame()`, `middle()`.
- Asleep in the world a thing has no step on any machine. Whatever moves one by hand goes through `fly`, `knock` or `stir`: setting `solid.sleeping` alone leaves the node behind its body.
- Only the host puts out, breaks, spills, blows away and takes away (`Things`). Names are given by the host, so every machine has the same.
- In somebody's hands a thing is out of physics (`enter_hand`, `leave_hand`); its place comes from him on every machine. States that arrive meanwhile are ignored.
- Rules don't live here: `used_up`, `broke`, `Socket.filled` and `Socket.poured` say what happened.
- Numbers that all share: `things_tuning.tres`. How hard something is for people: `hands/hands_tuning.tres`.
- Try it: `godot --path godot res://things/lab.tscn`. Check: `tools/test.sh --only=things,hands`, `tools/net_smoke.sh things`, films: `things_film.tscn` (views in its first lines), cost: `measure.tscn`.
