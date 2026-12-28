# The rebuild: "Keep it together" (27 December 2026)

The owner played the first version and found it bland: smooth straight driving, an empty world, nothing went wrong, crashes did nothing, running dry was a dead end, the tiger was a chore. The game is rebuilt on the new `docs/CHARTER.md` (read it first; it wins). This file is the team's contract while that happens, and is deleted when it is done. `docs/briefs/TEAM.md` still holds for how to work in one checkout.

**The owner is away and comes back to a running game at about 23:00.** Nobody can ask him anything: use your judgement.

## How we work today
- **The clock.** First pass committed and reported by **20:45**. Then the lead sends each owner what to polish. Everything stops at **22:15**; the lead integrates and starts the game. Check `date` now and then.
- **Build, look, fix.** Most of your time goes into building, looking at what you built (pictures and short films, compared with the references), and improving it. Not into waiting, and not into tests that prove nothing new: the narrowest test that covers your change, once.
- **Never blocked.** If you need something another owner has not built yet, build against the contract below with a stand-in of your own and move on. If a Godot slot is slow to come, write code meanwhile. If something outside your folders is broken for more than five minutes, tell the lead in one line (SendMessage to the session that started you) and carry on.
- **Keep the tree compiling and the game starting.** `tools/check.sh` before every commit. Commit small and often, only your own paths. A half-built feature is switched off, not left broken.
- **Old tests:** when you change what a test in your folders describes, rewrite or delete that test in the same commit. Tests for things that no longer exist go.
- **Priority when time runs short: what is seen (world, art, truck) comes first**, then the rules holding together, then extras.
- Commit messages end with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>` (this replaces the line in TEAM.md).
- Pictures and films may use up to four drawing slots at once now; keep each short and 1280x720.

## References (look at them before and while you build)
- Research notes, written as they come in: `/private/tmp/claude-501/s/617002873912/scratchpad/research/` (`peak.md`: PEAK's fundamentals, world, art, sound, interactions, UI; `coop.md`: RV There Yet? and the other co-op vehicle games; `world_art.md`: the art direction for the land, with a palette and landmark ideas). Read the one for your part when it exists; don't wait for it.
- Loon boards (`loon show "<title>"`, then open the `file:` paths; never change the boards, never copy a reference into the repository): `road rats world refs: desert, terrain and light` (being filled now), `road rats refs: PEAK, RV There Yet? and friends`, `ratz ui refs: PEAK and friends`, `ratz hands refs: PEAK and friends`. What the owner marked kept or wrote notes on is his taste.

## The art direction (until `look` has rewritten `docs/ART.md`, this is it)
**Perfectly imperfect, hand-painted.** The owner's words: "Fortnite's objects and structures met PEAK", a unique style of our own.
- **Shape:** chunky and crooked on purpose. Nothing is quite square, straight, level or symmetrical: walls lean a few degrees, roofs sag, posts taper and bend, planks are different lengths, signs hang off one nail. Proportions are pushed (fat bases, big heads, thick edges). Every edge is still rounded. The silhouette reads from 30 m.
- **Surface:** simple hand-painted finish that the shared shader lays on (broad brush strokes, soft top-to-bottom gradients, painted wear on edges, chips and patches). Colour stays in the vertices; models can vary a face's colour a little, plank by plank and panel by panel. No photo textures, no noise all over.
- **Colour:** warm, strong, few. Each thing: one main colour, one second, one accent. The land is the calm part; things people use are the strongest colours.
- **The world is dense where it matters** (the road's edge, stops, finds, landmarks) and wide open between. The old rule "empty desert is the look" is gone.
- **Light tells the time:** midday, golden hour, sunset, dusk, night.
- Tools for the wonk live in `tools/kit/look.py` (`look` adds them in its first half hour); scripts with their own modelling tools (`art/truck`, `art/props`, `art/characters`, `art/events`) do the same by hand.

## The contract between systems
Names may be added to; don't change these without telling the lead.

### The road and the land (`terrain`)
- One road of about **4,500 m** (in `world_tuning.tres`), inside a valley closed by mesa walls and drops; nothing can be driven or walked out of it.
- `road.slot(&"start")`, `&"stop_1"` to `&"stop_3"`, `&"buyer"`, and the events' `&"stampede"`, `&"dust_devil"`, `&"ravine"`: as today (a stop's pad is 48 x 34 m, flat, on the right). **Three stops, not four.**
- `road.finds() -> Array[RoadSlot]`: five to seven a run. Each has `place` (the middle of 14 x 14 m of flat ground 20 to 120 m off the road, reached by a side track or lying beside a shortcut) and `kind`: `&"wreck"`, `&"shack"` or `&"camp"`.
- `road.troubles() -> Array[RoadTrouble]`: what the ground does to the truck, in order: `kind` (`&"washboard"`, `&"ruts"`, `&"rocks"`, `&"loose_climb"`, `&"sand"`, `&"washout"`), `from`, `to` (metres), and whatever a script driver needs to get past (a washout's `gap`, the way round).
- `desert.surface(position) -> StringName`: `&"tar"`, `&"dirt"`, `&"sand"`, `&"soft_sand"`, `&"rock"`. `desert.softness(position) -> float`: 0 firm to 1 axle-deep.
- **Roughness is real ground**: bumps, rocks and dips are in the solid ground, so the truck is really thrown about. A ground's `PhysicsMaterial` friction is still its grip.

### The rules (`flow`)
`Run` holds: `stage`, `cash`, `day()` (0 midday to 1 nightfall), `truck` (`gas`, `engine_runs()`, `parts_off`), `statue` (`roped`, `aboard`, `pieces_off`, `lost`), `person(id)`. No heat, no hunger, no tiger. Calls from the world (host): `part_lost(id)`, `part_fitted(id)`, `statue_roped(count)`, `statue_fell()`, `statue_loaded()`, `statue_broke(piece)`, `statue_lost()`, `pour_can()`, `buy`, `steal`, `found_cash(amount)`, and the people's calls as today. Signals as today plus `night_fell`. The ending is money: what the buyer pays for the statue as it arrives (pieces on it, pieces brought along loose, daylight left), less nothing; a rank by the sum.

### The truck (`truck`, with `truck-art`)
- Parts are things. Ids: `wheel_fl`, `wheel_fr`, `wheel_rl`, `wheel_rr`, `door_l`, `door_r`, `hood`, `tailgate`, `bumper`, and the trailer's `trailer_wheel_l`, `trailer_wheel_r`. `ride.parts` (`RideParts`): `is_on(id)`, `lose(id, velocity)` and `fit(id)` on the host, `lost(id)` and `fitted(id)` on every machine. A part that is off is a `Thing` (`things/defs/part_<kind>.tres`, owned by `truck`) and goes back through a `Socket` where it belongs.
- `truck.lights(on)`; the gas needle is `TruckLook`'s (0 to 1); `truck.coughs` when the tank is nearly dry (`flow` tells it).
- The model keeps every node name and size in `art/truck/README.md`, and each part above is a node of its own that can be hidden.
- People ride the bed by holding its rails (`HandRail.GROUP`); a hard bump throws whoever holds nothing.

### People (`people`)
`player.strength` (0 to 1, true on every machine), `player.spent` (he can hold nothing until he has some back), `player.tire(amount)`, `player.refresh(amount)`, signal `spent_changed(on)`. `figure.tired` (0 to 1) shows it: panting, shaking arms, slipping fingers, a hanging head. Food and water give strength back when used up (`Things.used_up`).

### The statue (`cargo`)
`godot/cargo/`: `Statue` (a heavy `Thing`-like body; pieces `statue_arm_point`, `statue_arm_hip`, `statue_head` that snap off and are `Thing`s), `Lashing` (a `rope` thing tied over anything heavy on a Ride at its anchors; jolts work it loose; anybody can undo it), and `Cargo`, which joins them to `Run` as the tiger's `Cargo` did: `cargo.setup(run, ...)`, `cargo.statue`, `cargo.pieces_on_rig()`.

### The day (`look`)
`DesertAir.day` from 0 (midday) through 0.6 (golden hour), 0.8 (sunset) and 0.9 (dusk) to 1 (night with stars); `flow` sets it from `run.day()`. `evening` goes.

### Screen (`ui`)
The HUD keeps the calls it has (it may add): `flow` stops calling the meters. Nothing on the screen shows gas, heat or strength.

### Names added since the start (newest last; look here again when you join something up)
- **`truck`, 19:35:**
  - For `people`: `ride.tossed(speed)` fires on every machine when the deck drops away under riders (a bump, a landing): whoever rides it and holds nothing gets `speed` m/s upwards (2 to 5) and loses his footing. `ride.felt.y` is the middle of the deck and can exceed gravity. Rails: bodies `RailLeft`, `RailRight`, `RailFront` under the truck, in `HandRail.GROUP`.
  - For `terrain`: wheels read `RideWheels.softness`, a `Callable(position) -> 0..1` (joined to `desert.softness` when it exists); from about 0.45 the rig bogs to a stop. To make the truck buck, the ground needs real size: washboard 4 to 5 cm at 1.2 m, ruts 20 cm deep, rocks 15 to 35 cm, a washout 0.5 m deep.
  - For `things`: a laid plank's body goes in the group `RideWheels.GROUND` (`&"wheel_ground"`): then it is ground to a wheel.
  - For `flow`: `ride.parts.lost(id)` and `fitted(id)` on every machine (`truck` adds the two lines in `trip_joins` that tell the run), `truck.set_coughs(on)` (host), `truck.lights(on)` (each machine), `(truck.look as TruckLook).gas = 0..1` for the needle.
  - For `events` and `stops`: `ride.knock(speed, at_world)`.
  - For `sound`: `ride.parts.rattles(id, 0..1)`, `truck.coughed`, `truck.engine_loud()` (1, or 1.6 with the hood off), `ride.tossed`.
  - The tailgate is now shut (a 0.54 m board at the back), so that losing it lets the load out.

## Who builds what
Each owner: read the charter, TEAM.md, this file, your sections of `docs/ARCHITECTURE.md` and the `CLAUDE.md` in your folders; rewrite your architecture section and your folder's `CLAUDE.md` when you change how it works.

| Owner | Folders | Builds, in this order |
|---|---|---|
| `flow` | `godot/rules`, `godot/game`, `godot/tiger` (to delete) | **First half hour: take the tiger, heat and hunger out of the whole tree in one go** (rules, glue, and the lines in other folders that name them: effects, sound wiring, keepers, menu, events, smoke cases; then delete `godot/tiger`, `art/tiger`), keeping it compiling at every commit, with a plain heavy crate standing in for the cargo. Then: three stops chosen by seed (gas station always), the sun as the clock, gas that is fair (a tank lasts about 2 km of hard driving; it coughs first; a spare can aboard), money as the ending, finds put out at `road.finds()`, the other owners' systems joined as they land, the scripted playthrough made to drive the new road |
| `cargo` | `godot/cargo` (new), `art/cargo` (new) | The statue (model in the new style, about 2.3 m tall on its plinth, the same guy in marble), its physics (top-heavy, tips, drags, is lifted by more), pieces that snap off, rope lashings, loading it back on, what the buyer gets |
| `terrain` | `godot/world` except `scenery*` | The new road and valley as in the contract: shorter, bounded, rough, with troubles, side tracks, shortcuts, finds' pads; ground colours and forms that are beautiful by themselves (strata, washes, dunes against rock) |
| `scenery` | `godot/world/scenery*`, `tools/kit/desert.py`, `godot/kit/desert` | What stands in the land: mesas, buttes, arches, hoodoos, balanced rocks, boulders, plants in clumps, poles, signs, fences, bones; 15 or more landmarks seen from far off that the road steers by; dense edges, open middles |
| `look` | `godot/look`, `tools/kit/look.py`, `tools/kit/palette.py`, `docs/ART.md` | The wonk tools (first), the hand-painted shader for things and for land, the palette, the day from midday to starry night, the air (haze, dust, god rays if cheap), `docs/ART.md` rewritten with pictures |
| `stops` | `godot/stops`, `godot/keepers`, `tools/kit/stops*.py`, `godot/kit/stops*` | The six places rebuilt in the new style, richer and crooked, with things to knock over; the pump that blows up when driven into; keepers who mind being hit and thrown at |
| `finds` | `godot/finds` (new), `tools/kit/finds.py` (new) | Wrecks, shacks and camps for `road.finds()`: 8 or more distinct little places in the new style, each with spots where loot lies (`flow` and `things` say what) |
| `truck-art` | `art/truck` | The truck and trailer redrawn: a memorable face and character, crooked and patched, in the new style, with rails to hold, one good headlight, the parts as separate nodes, a dash whose gas gauge is easy to read |
| `truck` | `godot/truck`, part defs in `godot/things/defs/part_*` | Rough-ground driving that feels good and never sticks for no reason, crashes that show (parts fly off by where it was hit), parts on and off, a missing wheel, riders thrown, lights, the cough, softness drag |
| `people` | `godot/characters`, `godot/hands`, `godot/cast` | Strength with no bar, holding on, falling off; getting onto the truck made easy; the stumbling while running fixed; then small interactions (throw anything at anything with consequence) |
| `cast-art` | `art/characters` | The guy repainted and reshaped a little in the new style, hands included; the keepers with him |
| `things` | `godot/things` (not `part_*`, `statue_*`), `art/props` | The plank that bridges and goes under a wheel, food and water that are eaten by hand, the gas can, what lies at finds; every prop redrawn in the new style |
| `ui` | `godot/ui`, `godot/menu` | Everything on the screen redone to match the new art, with PEAK's screens as the reference (the owner's board has his picks): HUD, prompts, start menu, pause, settings, outfit, results and photo, loading |
| `sound` | `audio`, `godot/audio`, `godot/radio`, `docs/SOUND.md`, `docs/MUSIC.md` | The sound redone: the truck on every surface, rattles and creaks that tell how loose things are, parts and marble breaking, strength heard in the breath, the land's air by time of day, the night |
| `events` | `godot/events`, `art/events` | The stampede, dust devil and bridge on the new road, in the new style, and with consequences through the new rules (they shake parts and the statue loose) |
