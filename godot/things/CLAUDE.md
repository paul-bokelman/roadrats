# things: rules for Claude
Every loose object, what happens to it, what lies at a find, and the lab. Details: `docs/ARCHITECTURE.md` (Things).
- A new object is a `ThingDef` file and a piece (`pieces/`: a model from `art/props` and its shapes), never a script. Models come in through `tools/make_props.sh`; never edit `models/`. If a property is missing, add it to `ThingDef` for all of them. `defs/part_*` are the truck's, `defs/statue_*` the cargo's.
- `Thing` extends `LooseThing` (`truck/`): riding, sliding, falling off and syncing are there. Never ask its *body* where it is or whether it sleeps: `place()`, `in_frame()`, `middle()`, `is_resting()`.
- Asleep in the world a thing has no step on any machine. Whatever moves one by hand goes through `fly`, `knock` or `stir`: setting `solid.sleeping` alone leaves the node behind its body (and a laid plank on the ground).
- Only the host puts out, breaks, spills, feeds, pockets and takes away (`Things`). Names are given by the host, so every machine has the same.
- In somebody's hands a thing is out of physics (`enter_hand`, `leave_hand`); its place comes from him on every machine. States that arrive meanwhile are ignored.
- Rules don't live here: `used_up` (a bite or a gulp; `def.food`), `cash_found`, `broke`, `Socket.filled` and `Socket.poured` say what happened.
- A thing that `lays` (the plank) is ground while it lies still (`ThingGround`, in the wheels' group `RideWheels.GROUND`): don't give it a step, don't move it but through `Thing`.
- What lies at finds is `loot.tres` (ids and how often); a thing's size decides which spots it fits. A new thing that should be found gets a line there.
- Numbers that all share: `things_tuning.tres`. How hard something is for people: `hands/hands_tuning.tres`.
- The look: chunky, crooked, few strong colours, colour in the vertices (`art/props/README.md`, `docs/ART.md`). The jar and the pills are approved as they are.
- Try it: `godot --path godot res://things/lab.tscn` (`-- --ditch`). Check: `tools/test.sh --only=things,hands`, `tools/net_smoke.sh things`, films: `things_film.tscn` (views in its first lines), cost: `measure.tscn`.
