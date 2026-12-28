# Road Rats: Architecture

How the code is organised and how things get added. The [charter](CHARTER.md) says what the game is; this says how it is built. Only what exists is described: whoever adds a system adds its section, and keeps it true and short.

## Principles
1. **One system per job.** Everything shares it. Extend the shared system; never build a second one beside it.
2. **Content is data.** One file per thing. No balance number lives in code.
3. **Multiplayer first.** Every system works for 1 to 4 players, with the host deciding.
4. **Performance is a requirement**, on a basic laptop.
5. **Delete what isn't used.** Git remembers it.

## Folders (`godot/`)
| Folder | Holds |
|---|---|
| `core/` | `App`, settings, saves, content registry, building blocks |
| `game/` | Joins the systems into the game: the session, going from place to place, and a whole run (`trip/`) |
| `rules/` | A run's rules: the way, the crew, the truck, the statue, the day, money, what the buyer pays. No scenes |
| `net/` | Who is connected and how messages travel; voice. `addons/godotsteam/` is the Steam plug-in |
| `kit/` | Models and ready-made pieces |
| `look/` | The look: light, sky, haze, materials, palette, and the lab to judge them in |
| `world/` | The road and the desert of a run |
| `events/` | What happens on the way: the stampede, the dust devil, the bridge |
| `stops/` | The places along the road: the start, four stops, the buyer |
| `finds/` | The small places beside the road: wrecks, shacks and camps, and where loot lies in them |
| `truck/` | The truck, the trailer, whatever rides on them, and a test track |
| `cargo/` | The marble statue, the ropes that hold it down, and what joins them to a run |
| `characters/` | The players |
| `things/` | Every loose object: what it is like (a `ThingDef`), what happens to it, sockets it fits into, the lab to try them in |
| `hands/` | What a player does with his hands, and blows: who is hit, how hard, how long he is out |
| `effects/` | What beer and mystery pills do to a player |
| `cast/` | The one guy everybody plays, what he can wear, and how he moves |
| `keepers/` | The people at the stops: who stands there, and what he does when he is paid or robbed |
| `ui/` | The UI kit, the theme, screens and HUD |
| `menu/` | The start menu on the parked truck, what everybody wears, the end of a run and its group photo |
| `radio/` | All music in a run: the truck's radio, the music of the stops, the rare pieces |
| `audio/` | Sound and music, and their files (`sounds/`, `music/`) |
| `tests/` | The test runner, pictures, films and the performance run (tests themselves sit next to the code they test) |

Outside the game: `tools/` (scripts), `art/` (sources of models), `docs/`.

**A new folder** in `godot/` needs a `CLAUDE.md` with its rules (a test asks for it) and a line above. The tests then check its code by themselves; what it alone may do gets a line in `tests/test_boundaries.gd`:
- reads the player's buttons: `READS_INPUT`
- builds meshes in code: `BUILDS_MESHES`, with the reason
- owns a group: a line in `test_groups_belong_to_one_class`

## Conventions
- **Names:** `snake_case` files and folders, `PascalCase` classes and nodes. A scene and its script share a name and a folder.
- **Types:** every variable, parameter and return value is typed.
- **Size:** a script over about 400 lines is doing two jobs. Split it.
- **Wiring:** children emit signals, parents call down. Nothing reaches across the tree by path.
- **Autoloads:** only `Settings`, `Audio`, `Net`, `App`, in that order. Shared helpers are static functions on a named class.
- **Comments:** say what a thing is for, briefly. No history.

## Physics layers
`Layers` (`core/layers.gd`) names them: `WORLD`, `PEOPLE`, `THINGS`, `TRUCK`, `DECK`, `ANIMALS`, `PEOPLE_ONLY`. Use the names, never a bare number.

## Content
Every piece of content is a `Def`: one `.tres` file named after its id, in its kind's `defs/` folder. `Content.all(&"stop")` and `Content.find(&"stop", &"gas_station")` find them by folder; there is nothing to register per piece. **A new kind** is one line in `Content.KINDS` and a class `<Kind>Def` extending `Def` in its own system's folder.

**Numbers** that aren't content (speeds, costs, timings) live in a typed `*_tuning.tres` next to the feature that uses them.

## Building blocks (`core/components/`)
Small nodes added as children of the thing they describe. `Component.of(hit, Interactable)` finds one from wherever a ray landed; `Component.distance(from, block)` is how far the nearest part of the thing is.

| Block | Means |
|---|---|
| `Interactable` | A player can use it (door, switch, wheel) |
| `Punchable` | A player with empty hands can hit it |
| `Synced` | Its parent's state is sent to the other machines (`net/`) |

They only describe: `characters/` and `hands/` do the looking, using and hitting. What can be carried is a `Thing` (`things/`).

## Game flow
- `App` holds where the game is (`App.place`) and passes requests on (`play_solo`, `join`, `to_menu`); `Game` (`game/game.gd`) does the work. Boot and tests call `App.begin()`. A scene started on its own has no `Game`, and then the `App` calls do nothing.
- `Game.PLACES` lists the places by id. The host calls `Game.go(id)`; every machine builds the same scene, named `Place`, and says it is ready.
- Boot opens the start menu (`App.to_menu()`): the place `trip` (`Game.FIRST`), alone, with the run waiting (`Game.opens_menu`, sent with the place). `play_solo()`, `drive_again()` and a command line that hosts go straight into a run. `empty_place` is for trying things out and for tests.
- The host picks the seed and sends it with the place; `--seed=7` or `Game.next_seed` forces one. `App.run` is the run being played, or null. `App.drive_again()` (host): everybody back to the start, with another road.
- Opening his game to friends (`Net.host()`) keeps whoever is somewhere already where he is; friends are brought to him.

## A run, joined up (`game/trip/`)
`TripPlace` is one run as a place: every machine builds the desert, the three stops, the finds (`place.finds`), the rig, the statue on it (`place.cargo`) and the crew from the seed; what has happened since comes from the host, also to somebody who joins late. One small script for each rule stands between `Run` and the world; they know each other only through the place.

| Script | Does |
|---|---|
| `TripWay` | The road's slots as the rules' route; `metres(position)`. The rules count from the start stop, the road from its own beginning. **Three stops a run, by the seed:** two of scrapyard, diner and stall, and the gas station first or second (`chosen(seed)`); `slots`, `def_of(slot)`, `stop_of(def id)` |
| `TripLink` | The host's `Run` and its copies. Ten times a second `advance()` from the real truck, sent on when it changed. At the buyer it counts once the truck stands |
| `TripJoins` | Where other systems join a run: called once at the end, on every machine. Their owners add their lines there, and nowhere else in `game/` |
| `TripStart` | What rides along when it sets off, at the marks of the truck's look: the spare can, two planks, a water jug, food, the cooler, the spare wheel, the fun pills. A mark or a thing that isn't there is left out |
| `TripEngine` | With an empty tank the engine stops; near empty the truck coughs (`truck.set_coughs`); a part off or on (`ride.parts`) goes to the rules |
| `TripDay` | The sun is the clock: `air.day = run.day()` on every machine as the run changes, the truck's light from `lights_from`, a word at golden hour and towards dusk; at `night_fell` the buyer's plane leaves (`Stop.plane_leaves`) |
| `TripLoot` | The host lays a find's loot on its `FindSpot`s when the truck or somebody first comes within `loot_within` (the ground is solid only round them), by the seed, from `Things.LOOT`; `lay(number)`; found cash goes to the wad (`Things.cash_found` -> `run.found_cash`) |
| `TripHood` | The filler as a `Socket`: part of a can poured is part of a can to the rules |
| `TripUses` | `offer(under, thing, does)`: something to use, checked by the host; with a hand out it means the other thing (steal) |
| `TripShops` | Goods, prices, theft and what is gone from the shelves; what is bought is a `Thing` in his hand (food is a sandwich). Beer, pills, food and water reach the rules when they are used up (`Things.used_up`); the strength they give back is the player's own. A jug beside each water barrel |
| `TripPeople` | `knock_down(player, seconds, push)`, `kill(player)`: the doors for whatever hurts people. Ghosts, being left behind, turning up |
| `TripCargo` | The statue in a run: `rig` is cargo's `Cargo` (set up with the run, the statue and the trailer, roped as the rules say), which tells the rules of ropes, falling off, being heaved back, pieces and the ravine; here only what the crew is told |
| `TripEnding` | The end: hands over to `RunEnd` (`menu/`); another go |
| `TripHud`, `TripPrompt`, `TripHeld` | Tells the HUD all of it; what he looks at, in words; what the buttons do with what he holds, for a moment, and at his seat only the first two times he sits down. The few big moments are lettered across the sky (`hud.title(words, under)`): the start, a stop reached, delivered, night, the statue gone |

- **The rig** is the scenes named at the top of `trip_place.gd`: another truck is one line. It parks by its own nose (`RigWay.nose_of`).
- **A whole run by script**, without a window: `tools/godot.sh --headless --path godot --fixed-fps 120 res://game/trip/playthrough/playthrough.tscn -- --seed=3 [--top=25] [--floor] [--until=1500] [--no-find] [--fail=night --day=240] [--fail=ledge] [--from=2900 --clock=0.78]` (the last: only the end of a run, from so many metres at that time of day). It drives as a crew would: slows for the dust devil, walks to the first find and takes its can and cash, pours the spare can, stops to tie a rope that came off, goes back for the statue and heaves it up, refits parts. It prints the bad ground it met (`road.troubles()`), what came off, litres, the day, the buyer's lines and the receipt as the screen shows it, and counts where the script had to lift the rig on (`stuck`). Every blow of 3 m/s or more is a `BLOW` line: which ride, the road metre, what it touched in the half second before (node path, class, groups), and the bad ground, event or stop there: whose it is can be read off. With `tools/film.sh` in place of `tools/godot.sh --headless` it is a film from the driver's eyes, with sound.
- **What it comes to** (2026-12-27, seed 3, top 25 m/s, a minute at each stop, one find walked to): delivered after 11:56 on the road at day 0.66 (golden hour) for $812, the head left in the desert; 51, 42, 33 and 22 litres on the four legs, one fill at the pump and the spare can; five ropes tied, the statue fetched twice, six parts refitted, the rig lifted on once (a washout). The dust devil at 9 m/s takes both ropes; a washout of hard 0.9 taken by `RoadDriver` costs 14.5 m/s, four parts and the statue's head. Failed on purpose, by night and by the statue in the ravine's drop, the receipt says NO SALE. `tools/net_smoke.sh game`: 179 checks pass on two copies.
- **Its stations as a film:** `playthrough/trip_film.tscn`. **Two copies over a bad line:** `tools/net_smoke.sh game`; `FRIENDS=3` before it makes them four (one grabs the wheel, one is left behind).
- **The edges of a shared run:** `tools/net_smoke.sh edges` (three copies): Invite from the pause menu in the middle of a drive, friends leaving at the wheel, with a beer, knocked out and as a ghost and coming back, the cargo loose or on the ground meanwhile, everybody dead, two failed endings, driving again.
- **Who comes in late** stands far behind until his own machine has heard where he belongs: `TripPeople` gives him `arrives_seconds` before he counts as left behind.
- **Until a copy hears where the cargo is** it shows it in its place on the trailer (`TripPlace.load_cargo`). Once (2026-12-27) a copy had it at the world's origin about 3 s after joining: a state of something at rest is sent once, reliably, and on a bad line that can take seconds. That this was the cause is likely, not proven.
- **A rope holds the statue where it is**, wherever a script puts it: `place.untie_cargo()` first, `place.load_cargo()` to stand it back.

## Run rules (`rules/`)
`Run` holds one delivery and decides everything the charter states. It knows no scene, no physics and no network. `game/trip/` joins it to the world.
- **Start:** `Run.start(route, ids, seed, RunTuning.standard())`. The road makes the `RunRoute`: a list of `RunRoute.Place.stop(kind, title, metres)` and `.event(...)`, in order, from the start stop at 0 to the buyer.
- **Only the host changes it**, by its calls. One the rules don't allow returns false and changes nothing. On `changed` the host sends `to_data()`; the others `apply_data()` it. Every signal comes on both: listen there, never compare states yourself.
- **Read** `stage`, `cash`, `last_stop`, `day()` (0 at midday, when the truck sets off, to 1 at nightfall), `run.truck` (`gas`, `engine_runs()`, `coughs()`, `parts_off`), `run.statue` (`roped`, `aboard`, `at`, `pieces_off`, `pieces_along`, `lost`), `run.person(id)` (`state`, `is_left`, `toughness()`, `drunk()`, `pill`) on any machine. Never change them.
- **Report**, about ten times a second: `advance(delta, throttle, metres, on_foot)`. `metres` is where the truck is along the route; `on_foot` is {id: metres} for everybody not on the truck. From this come gas, the day, the stops, who is left behind, the delivery and nightfall.

| What happened | Call |
|---|---|
| Somebody is floored, dies | `knock_down(id, seconds)`, `die(id)` |
| Somebody comes, goes | `join(id)`, `leave(id)`. The record belongs to the id: the dead come back dead |
| A part comes off the truck, is put back | `part_lost(id)`, `part_fitted(id)`: the ids are `RunTuning.parts` |
| Gas is poured in; the truck falls | `pour_can(share)`, `truck_in_ravine()` |
| The statue's ropes | `statue_roped(count)`: how many hold it now |
| It falls off, is dragged, is loaded | `statue_fell(metres)` (left out: where the truck is; again while it is off: it lies there now), `statue_loaded()` |
| A piece snaps off; loose pieces ride along | `statue_broke(piece)`, `statue_carries(pieces)`: which of them are on the rig now |
| It is gone for good | `statue_lost()` |
| Shopping, finding | `buy(stop, item)`, `steal(stop, item)`: `gas` goes into the truck at once, the rest is a thing to hand over; `found_cash(amount)` |
| A keeper saw a theft, was hit, thrown at, had his things broken | `anger(stop)`: he is angry for the rest of the run. Stealing alone is only counted (`stolen`): whether he saw it is the keepers' to say |
| The gas pump of a stop blew up | `pump_gone(stop)`: no gas is sold or stolen there any more (`sells(stop, &"gas")` is false); the rest as before |
| Something is used up | `drink_beer(id)`, `drink_water(id)`, `swallow_pill(id)`, `eat(id)` |

- **Signals:** `changed`, `stage_changed`, `stop_reached`, `truck_changed` (empty, coughing, a part off or on), `statue_changed`, `cash_changed`, `keeper_angered`, `person_changed`, `turned_up`, `night_fell` (then `ended`), `ended`.
- **Lost** only by `statue_lost()`, `truck_in_ravine()` or nightfall (`RunEnding.Loss`). A statue left behind loses nothing: it is delivered once it is aboard, or lies within reach of the buyer, and the truck stands there.
- **Not kept here:** the things people carry. Whoever hands them out makes them, and takes one away when its call returns true.
- `turned_up(id)`: put his body beside the truck, before the next `advance`. It comes for somebody new, at the next stop, and when the whole crew was dead.
- `ended(ending)`: `RunEnding` has the `lines` (label, value, dollars), `total` and `rank`: the buyer pays for the statue's body, each piece still on, half for one brought along, the daylight left, and the wad counts with it. After a failed run `loss` and lines without dollars.
- `keeper_angered(stop)` and `is_angry(stop)`: what the keeper does about it is his own system's work. The same goes for what a pill looks like.
- Numbers: `rules/run_tuning.tres`. The day lasts `day_seconds` (1080) from setting off to nightfall. Gas: `gas_per_metre` for every metre under power and `gas_per_second` times the pedal squared, so a tank lasts about 3 km driven gently and 2 km with the foot down, and nothing while it rolls; `coughs_below` 8% of a tank; a can is 40 litres. The buyer: `pay_body`, `pay_piece` each, `pay_daylight` for a whole day left; `cash` 60 at the start.

## The road and the desert (`world/`)
One seed makes one road, about 4.5 km, and the valley it runs through, the same on every machine: only the seed is sent. `Desert` is the node, `Road` the route (data only, no scene needed).

| To know or do | Use |
|---|---|
| Build a run's desert (behind a loading screen) | `desert.build(seed)`, then `desert.road` |
| Only the route, for rules and tests | `Road.make(seed)` |
| The road at a distance from the start (-Z ahead) | `road.at(metres)`, `road.length` |
| How far along something is, and how far off the road | `road.nearest(position)`, `road.distance(position)` |
| What kind of road it is | `road.kind_at(metres)`, `road.stretch_at(metres)` (`RoadStretch`: kind, `paved`, `event`, `slot`) |
| Where a stop goes | `road.slot(&"start")`, `&"stop_1"` to `&"stop_3"`, `&"buyer"`: `place` is the middle of 48 x 34 m of flat ground, exactly at its height (within 1 cm over 40 x 30 m), +Z towards the road. Always on the right, so the rig comes in at its +X end and leaves forwards |
| Where an event happens | `road.slot(&"stampede")`, `&"dust_devil"`, `&"ravine"`: `from`, `to`, `place` (-Z ahead) |
| The next stop | `road.next_stop(metres)` |
| Where the road is bad | `road.troubles()`, `road.trouble_at(metres)`: `RoadTrouble` with `kind` (`washboard`, `ruts`, `rocks`, `loose_climb`, `sand`, `washout`), `from`, `to`, `hard` (0 to 1, more towards the buyer), `speed()` (what it can be taken at), a washout's `gap` and `at`, `way_at(metres)` (how far off the middle the way round runs) |
| Things to find off the road | `road.finds()`: 5 to 7 `RoadSlot`s with `kind` (`wreck`, `shack`, `camp`), `metres`, `place` in the middle of 14 x 14 m of flat ground 20 to 120 m off, +Z towards the road; `junction` is where its track leaves the road (on the verge 6.5 m from the centre line on its `side`, -Z ahead: a sign stands here), `junction_metres` how far along, `track` its wheel track (off the road, over its ground, and back onto the road after it) |
| Wheel tracks off the road, on the map | `road.tracks`: to each find, in their order, then round each washout that lies right across the road. They show in the ground and nothing stands on them |
| Where the rock comes to the road | `road.squeezes`: x metres, y the side (0 both: a gate; -1 left; 1 right), z how far the fin's nose is from the centre line |
| How wide the valley is at a place | `road.room_left[i]`, `room_right[i]` (metres of floor from the centre line, per 2 m sample), `rim_left[i]`, `rim_right[i]` (the wall's height; below 0 the side is a drop) |
| How far outside the valley's floor a place is | `land.valley.read(x, z)`: `x` metres past the foot of the side (negative on the floor), `y` the wall's height there, `w` 1 where the side is a drop |
| Height of the ground or road | `desert.height(x, z)` |
| What the wheels or feet are on | `desert.surface(position)` (`&"tar"`, `&"dirt"`, `&"sand"`, `&"soft_sand"`, `&"rock"`), `desert.softness(position)` (0 firm to 1 axle-deep) |
| Keep the ground solid round something that moves | `desert.follow(node)`: every player and the truck |
| Put somebody down far from everyone | `desert.prepare_solid(place)` first (solid within 12 m at once), then `follow`; `prepare(place)` if the camera goes too |
| Has it fallen to its death: into the ravine, or off the edge of the valley | `Drop`, an `Area3D` in group `drops` |
| The world without what stands in it (tests, pictures of the land alone) | `desert.bare = true` before `build` |

- **A valley, not a plain.** `RoadValley` gives every 2 m of road its room to each side and what ends it: a mesa wall 42 to 78 m high, or a drop of 75 m to low land (the ledge of the climb, and one side of the dirt hills). `Valley` turns that into a field over the map (16 m cells: metres outside the floor, the wall's height, how much of a drop), and `Land` raises the walls from it: scree, a cliff, a bench, a second cliff, the cap; crooked, with promontories, and buttes alone on the floor. Between two passes of the road at least 80 m of rock stays. Nothing can be driven or walked out: `test_nobody_leaves_the_valley` floods the ground from the road over every slope a person can climb.
- **The order** of stretches differs by seed: two of flats (120 to 240 m of room), two of hills (one of them dirt, with a drop on one side), a canyon (17 m of room), the climb (two hairpins, then a ledge with the wall on one side and the drop on the other), the ravine, with quiet road past stops and through events. Stops and events never share a stretch. Nothing is straight for more than 270 m.
- **Bad road is in the ground itself**, where a wheel finds it: `road.rough(metres, across)` is the fine shape (washboard waves, ruts, the ditch of a washout), laid into the ribbon every 0.5 m; `road.swell()` the broad one, which the land beside takes too (a dune over the road, a washout's gully); `road.soft()` how deep sand is. Rocks are bodies of their own. One about every 250 to 400 m, never at a stop; an event's stretch gets washboard at most. Sizes are made for the truck's springs: washboard (waves 1.9 m long, 5.6 to 7.5 cm) and the holes in ruts jolt a wheel above `trouble.speed()` and not below it. The solid ribbon has its grip by what it is: tar 1.0, dirt 0.85, sand 0.75, a loose climb 0.5 (`PhysicsMaterial.friction`).
- **The floor** rises and falls: dune fields, terraces of sand, dry washes, drifts of sand against the walls; where each lies changes by stretch. Sand and rock take their colours from look's five stretches (`Land._paint_moods`, `docs/ART.md`). Faces of the ground that rise more than they are wide are a second surface in look's `rock` material, which draws the strata. That surface has corners of its own (`LandMesh.ground`): a face is lit as a face from foot to lip (`FACE_UP`), or the material's dust runs in teeth across every triangle; and the sand that touches a face has the rock's colour at that corner, so the rock runs out into the sand as scree does. Nothing on the floor may be steeper than 45 degrees unless it is meant to be rock: it would be drawn as rock, in squares.
- **Fins:** about every 350 m a blade of rock 14 to 20 m thick runs out from the valley's wall to 12 to 15 m from the road's middle, from one side or from both (a gate), so that the rock is beside the truck for a moment (`RoadValley._squeeze`, `Land._fin`). Not at stops, events, the canyon or the climb, nor from a side that is a drop; no find lies behind one.
- **A washout** takes part of the road, and the way past it is on the road; right across the road it lies only on flats and hills with 36 m of open floor beside it, and the way round is a worn track.
- **Nobody scrambles out:** the noise that makes a wall crooked can lay it back into a ramp, so 30 m behind where the foot would be without it stands a cap of 18 m that is steep everywhere (`valley_cap`).
- **The ravine's deck** (`RavineDeck`, group `ravine_decks`) is a plain one for looking at the world alone: in a run `RoadEvents` takes it away and puts the bridge there. The gap in the road is exactly 32 m (`ravine_gap`), from rim to rim 30.8 m.
- **Off the edge:** `Drop.along_rims` puts a band under every drop side, 16 m under the road, left out where another part of the road passes below.
- **The dirt road's shape** (`RoadShape`): two ruts 6 cm deep, a pale strip between them, berms 10 cm high. The `dirt` material is untouched: the ribbon hands it a UV.x that says how driven a place is (0 in a rut, sand on the strip) instead of its metres from the middle.
- **Truck and trailer:** the road is 3.5 m to each side and drivable to 5.3 m; no ditch beside it; the foot of a cliff is never nearer than 9 m to its middle, the lip of a drop 9.5 m. The stops' lanes (`RigWay`) are held free and level by `test_lanes.gd`.
- **Loading:** the ground is squares that get coarser with distance, seen to the horizon; it follows the camera. What is solid follows whatever is `follow`ed, 96 m round each. Everything is made in threads and shown when ready. The camera's `far` must be `Desert.SIGHT`.
- **Budget** (tests hold the first two): built in 6 s at most (2.3 to 4.3 s beside five other runs), 330 squares of ground at most (270 in the canyon); with what stands in it, 264 to 276 draw calls and 480 thousand triangles in the canyon.
- **It drives:** `world_drive.tscn --check` takes the real truck and trailer down the whole road by itself, slowing to `trouble.speed()` and steering by `way_at`; it fails when the rig is stuck or on its side. Seeds 1, 3 and 7 arrive in about 300 s, careless too.
- **Look at it from above:** `tools/godot.sh --headless --path godot --script res://world/world_map.gd -- --seed=1,3,7 --out=/abs/map` draws a map of each (`--list` only says what is where, `--flood` tints what can be reached on foot, `--probe=1300` the land across the road there).

### What stands in the land (`world/scenery*.gd`, `kit/desert/`)
`SceneryPlan` decides from the road's own dice what stands where (three files: `scenery_plan_room.gd` what it knows, where there is room and the one way to put a thing down; `scenery_plan_rock.gd` rock, buttes and the valley's sides; `scenery_plan.gd` the order, landmarks, the road's edge and what people put up); `Scenery` shows it and makes it solid. Nothing here goes over the network. Its numbers are in `scenery_tuning.tres`.

| What | Where | How it is drawn |
|---|---|---|
| **Landmarks** (`mark_*`, 17 kinds, 7 or 8 a run, never one twice) | One about every 560 m, where the road looks before a bend (`ScenerySights.ahead`, `seen_for`): ahead of the driver for a while, then sliding past; facing whoever comes; plants and fallen rock round its foot. `plan.marks`, in the order the road meets them | Always, each kind one multimesh; always solid |
| Buttes and mesas | Small ones before the valley's wall where it is wide; big ones beyond its sides, for the horizon | The same |
| The road's edge | Drifts of plants 40 to 130 m long with bare sand between, each side its own: clumps of three to seven, a thinner row behind, single plants strewn to 34 m. What grows changes every 620 m (`Flora`: saguaro, joshua, ocotillo, bare stone) | Woven into one mesh a square of 128 m and a tier: rock to 1,500 m, tall things to 520 m, small things to 180 m without shadows |
| Bends | One strong shape straight ahead of the road before each bend (rock, a tall cactus, a dead tree, a billboard); a warning before a sharp one | |
| The open middle | Now and then one thing worth walking to (hoodoos, a spire, an arch, a grove, a windmill), nothing round it | |
| The valley's sides | In a canyon and between the legs of a climb, outcrops of two or three pieces in three sizes, one the tallest, bare cliff between them; fallen rock and the biggest plants at the foot of a wall; a fence along the edge of a drop | |
| Stops, finds, troubles | A stop: plants and tall things all round its ground, a billboard up the road. A find: plants round it, a tall thing over it, a cairn where its track leaves the road. A trouble: a warning sign that has already met what it warns of (`SIGNS`) | |

- **Room:** `_is_free` keeps everything off the road (solid things 7.4 m from its middle, soft ones 5.4; `is_by_road` asks the whole road, because a climb folds back on itself; `test_scenery` asks every solid shape on ten roads and wants 5.5 m), the stops' ground and turning room, the finds' ground, the side tracks, the cuts, and where the herd crosses; `_stand` is the one way to put a thing down (turned, sized, tinted and leaning its own way).
- **Solid:** rock, poles, cacti, signs. Soft (`SceneryModels.NOT_SOLID`): sage, grass, yucca, prickly pear, ocotillo, bones, fences.
- **Small soft things have no height in the plan** (asking the land for 10,000 of them took seconds): `Scenery` finds the ground under each when it weaves their square, in a thread.
- **A piece the kit doesn't have** gets a stone as a stand-in and one warning: it can never stop the world from being built. Add pieces first, switch the plan to them, remove old ones last.
- **Cost** (seeds 1 and 2, 500 to 950 m, 1280x720): the whole world 190 to 290 draw calls and 360 to 700 thousand triangles, a frame in 8.3 ms; about 6,400 things a run; the plan is made in about 1.1 s beside other runs.
- **Look at it:** `tools/shot.sh /abs/out.png res://kit/desert_show.tscn --only=mark_,sign_` (pieces beside a truck-sized box and a person-high post); the world with `world_view.tscn`.

## Road events (`events/`)
`RoadEvents.new()`, `setup(desert, truck, trailer)`: one in the place, on every machine. The host begins each event when the truck comes near its slot; it happens once. **An event has no rules of its own:** it pushes the rig for real and tells the ride of each blow (`RoadEvent._knock` calls `ride.knock(speed, at)`, host), and what comes off, what the ropes do and who is thrown are the truck's, the cargo's and the people's rules.

| Event | What it does | For others |
|---|---|---|
| `Stampede` | 54 cattle, 13 m wide (wider than what can be driven on), on the road for 150 m, and the whole herd comes over up to 14 m to a rig that leaves the road. A rig that stands or goes 3.5 m/s or less is run round and never hit; from 9 m/s none gets out of the way, and each hit is a push of up to 4.5 m/s and a knock where it struck. Whoever is on the ground is run over | `started`, `knocked(ride, speed, at)`, `centre`, `pace`, `drift` |
| `DustDevil` | 38 s. It begins on the road ahead, runs at the rig, swoops over cab and load and comes round again; it goes along with a rig up to 9 m/s. Shoves and twists the trailer, knocks at it with each gust (as hard as the wind and the rig's own speed together) and at the truck in the thick of it, takes up to 7 loose things, lifts whoever holds on to nothing 6 m up and drops him; inside, sight ends after a few metres. Stop and hold on | `started`, `knocked`, `centre`, `strength`, `where(seconds)`, `wind(at)`, `caught(body)` |
| `Bridge` | Narrow, rough and sagging: its rows lie as the planks are drawn (lifts of -2 to +3 cm, a few degrees of tilt), so its bumps are real ground. At 4 m/s it holds, at 6 a few planks go, at 8 a dozen, at 10 most of the deck and the statue goes down with it (the truck scrapes over), at 13 the rig falls (`Drop`). A bay that has lost half its planks carries nothing on its logs either. Hard braking and a trailer that stands across count too, and so does somebody running over a weak plank. The gate's beam clears the rig and sweeps the cab's roof. Its hand ropes can be held (`HandRail`) | `plank_broke(at)`, `groaned(amount)`, `gate_hit(body)`, `broken`, `angle` |

- **What a drive costs** (`events/drive.tscn`, seed 1): into the herd at 15 or 22 m/s, 12 to 14 knocks of 2 to 6 m/s, the hood and the bumper off, the statue's ropes at 0.2 to 0.8; at a crawl or waiting, nothing. The dust devil on a rig that stands: 12 knocks of 1.8 m/s at most; driven through at 12 m/s: 22 knocks of 2 to 6, the trailer folded to 60 degrees.
- **Over the network** go: that it begins (a seed, and how long ago for whoever joins late), where the dust devil is (the host, every 2 s; between, each machine steers it at the rig as it sees it), who is lifted, which planks broke. Each machine works out the rest. The rig is pushed by whoever moves it.
- **Cattle are no bodies:** `Herd` says where each one runs, and it steps aside from the rig as this machine sees it. They share seven skeletons; five coats by the animal's number, five pairs of horns by its skeleton (`StampedeLook`).
- **The bridge:** `BridgePlan` (which part goes where and how each plank lies, from `art/events` by `tools/make_events.sh`), `BridgeDeck` (solid: a box for each of 96 rows, laid as its plank, one body a bay; the low logs at the edges are solid only 6 cm high), `BridgeLook` (a multimesh for each kind of part), `BridgeStrain` (the host: what gives). A plank becomes something of its own only when it breaks.
- **Dust:** `DustPuff.burst(from, at, strength)` and `.trail(...)`.
- **Made ready while loading:** the first time a surface is drawn the graphics card prepares it, which is felt as a jerk. `EventsRehearsal` draws the events' dust, funnel and haze, and a see-through friend, once behind the loading cover, too small to see. A new surface that first shows in the middle of a drive goes in there.
- `EventsStage` is the desert with the rig and the roped statue before one event, for tests, `tools/net_smoke.sh events` and films (`events_film.tscn`: `--view=seat|bed|side`, `--day=0.6`, `--wait=`, `--race`). `events/drive.tscn -- --seeds=1,3,7 [--careful=crawl|wait] [--over=10: the bridge at that speed]` drives the rig through all three and says what each cost: knocks, parts off, ropes.
- **Cost:** the herd of 54 about 200 draws and 0.45 million triangles at its worst, under 2 ms of GPU and of a physics step (read on a busy Mac: not exact); the dust devil about 0.5 ms and 30 draws. `events_film.tscn --measure` prints it.
- **A little life** (`RoadEvents` puts it out; none of it is sent, none of it has rules): `Grazers`, nine cattle in small groups 12 to 30 m beside the road before the herd's stretch, by the seed, on sand only; one held pose each, and solid as a rock (so they stand on every machine). `Vultures.over(place, many, high, radius, seed)`: birds that circle: many of one flat model (`art/events/export_vulture.py`, 19 triangles), all their flying in a shader; over the ravine and over something far off the road. `Tumbleweeds`: every 22 to 50 s a gust rolls a few of the kit's across the road ahead of the rig; one that meets the rig is gone in a puff; between gusts nothing runs. `FarPlume`: every minute or two the dust of somebody driving the other way, 70 to 125 m beside the road where the valley has room for him. Vultures, tumbleweeds and the plume only where there is a screen. `events_film.tscn --gust` and `--plume` bring one at once.

## Stops (`stops/`)
Six places, each a `StopDef` (`Content.find(&"stop", id)`: `title`, `kind`, `scene`). `kind` is what `RunRoute` and `RunTuning.sells` call it. Each is crooked, patched and bigger than it needs to be, with a tall sign read from 150 m both ways and one thing nobody forgets.

| id | Name | What it is | Nobody forgets |
|---|---|---|---|
| `pit_stop` | Scenic View | The start and the menu: a sagging picnic shelter, a phone box | A 13 m water tower on four legs that disagree |
| `gas_station` | Last Drop | Two pumps under a sagging canopy, one works; a shop | A gas can as big as a car on the roof, a drop at its spout |
| `scrapyard` | Mostly Fixed | A patched tin roof to drive through, a workshop, wrecks in a pile | A 10 m tower of tyres that leans; a wreck on a pole |
| `diner` | Not Bad | A leaning red and white box: counter, stools, booths | A frying pan with an egg, 4.6 m across, on the roof |
| `stall` | Totally Legal | A bowed table under an awning, a van that is NOT ICE CREAM | A rocket as tall as a house; a cone bigger than the van |
| `buyer` | Nothing To See Here | A patched hangar, a control tower on stilts, a plane | The plane, which leaves |

- **Placing one:** its root is a `Stop`; give it `road.slot(id).place`. 40 x 30 m, +Z to the road, y 0 is the ground. Its tall sign faces both ways along the road.
- **Marks:** `stop.spot(role)`, `stop.spots(role)`; -Z is where they look. `StopSpot.PARKING` (where the parked truck's nose stops; `stop.parked(RigWay.nose_of(truck))` gives the place for the `Truck` itself), `TRAILER` (the middle of its trailer then), `KEEPER`, `HOSE` (at the pump that works), `CREW` (4, the start), `PHOTO` (4, the buyer), `JUKEBOX` (the diner), `RADIO` (the stall: a free place on the table for a pocket radio), `CAMERA` (the menu's view at the start, the photo's at the buyer).
- **Drive-through:** the rig comes in at the +x end, parks with its nose to -x and leaves at the -x end, never backwards. `RigWay` is that way, the same bends everywhere, with the rig at its largest (12.7 m long, 2.74 m wide at the mirrors); a test wants 0.8 m free beside it. Its numbers are the real rig's (a test compares them). Nothing solid stands nearer to the road than 3.6 m in front of the stop's middle, so the rig can also turn round there; the sign stands beside the building.
- **To drive it with the real truck:** `tools/godot.sh --headless --path godot --fixed-fps 120 res://stops/rig_trial.tscn -- --check --seeds=3` (`--turns`: turning round too; one seed at a time, a run may last three minutes); films: see `rig_trial.gd`.
- **Goods:** `stop.goods()` gives `GoodsSpot`s: `item` as in `RunTuning.prices` (or `GoodsSpot.WATER`, free) and `price()`. What is seen there is the mark's child: hide it when it is taken. `gas` is the nozzle in its holder (`pump_nozzle`); the hanging hose is the node `PumpHose`: hide that too and draw your own from `HOSE`. `repair` is the hammer.
- **Loose things:** 30 to 40 real `Thing`s lie about every stop (the scene's `Loose` node: `things/thing.tscn` with a `kind`), on shelves and bars too, to knock over, break, throw and carry off; the keeper minds what happens to them. The desert is solid only round whoever is followed, so a `Stop` has a floor of its own 2 cm under the ground (`Floor`) on which they rest until somebody comes. A place that shows a stop needs a `Things` node.
- **Compounds:** each stop is a main building with two or three more (an outhouse, a tank, an office on a container, a kiosk, a kitchen shed), an inside with a back door, a yard of junk along the way in, and roofs and decks to climb to with loot on them. **To climb:** the bodies under a stop's `Rails` node (on `Layers.PEOPLE_ONLY`) are `HandRail`s, as a find's. **Windows** are cut out of the walls' solids and filled with a pane of its own (`see_through`): the keeper sees through, nothing walks through.
- **The bell** (`StopBell`, `bell.tscn`, node `Bell` on the gas shop's and the diner's counter and the stall's table): a punch rings it, `stop.bell_rang(at)` on every machine, and a keeper turned to his work comes round (`KeeperMind.hears()`).
- **The wreck on the pole** (`PoleWreck`, `scrapyard/pole_wreck.gd`): the truck or its trailer hitting the scrapyard's sign pole at 3 m/s or more shakes the wreck off, once: it falls beside the pole on the side the truck is not (1.2 s), floors whoever stands within 2.6 m, lies there solid, and the keeper minds. `stop.wreck_fell(at)` on every machine; `pole_wreck.knock_off()` forces it (host).
- **The pump blows up** (`Pump`, `gas_station/pump.gd`; numbers in `stops_tuning.tres`): on the host, the truck or its trailer touching the working pump at 4 m/s or more sets it off, once. A fireball and 20 s of fire and smoke (`pump_fire.tscn`, with the only light a stop has); everybody within 9 m is floored through `Hits.strike` (170 right at it, less with distance) and flung at up to 11 m/s, loose things fly, the truck is knocked and shoved (`ride.knock`, which sheds the parts that face it). After it the pump is `gas_pump_burnt`, the hose, the nozzle and its `GoodsSpot` are gone on every machine and `stop.gas_gone` is true. **`stop.pump_blew(at)`** on every machine, for sound and the keeper. `pump.set_off()` forces it (host).
- **The buyer's plane leaves** (`PlaneLeaves`, `buyer/plane_leaves.gd`): **`stop.plane_leaves()`** on the host (`flow` calls it on `run.night_fell`; twice does nothing) turns the node `Plane`, rolls it to the strip in front of the stop and takes it off towards +x, back up the valley over the road the crew came by (onward it met the land on one seed in three; this way it clears it by 16 m on seeds 1 to 3: a test samples the way, `PlaneLeaves.way_from`). Out of sight in about 10 s. `stop.plane_is_gone()`; `stop.plane_leaving(plane)` and `stop.plane_left` on every machine.
- **By night** a stop is seen from far: `glow` on its sign's bulbs, a few window panes and a lamp string. It adds no light of its own (the burning pump apart).
- **Indoors** a `ReflectionProbe` (drawn once) gives the room its own pale fill instead of the sky's; there are no lamps.
- **Models:** one file a place, `tools/kit/stops_gas.py`, `stops_start.py`, `stops_yard.py`, `stops_stall.py`, `stops_diner.py`, `stops_buyer.py`; what several share in `stops.py` and `stops_things.py`; the tools in `stops_parts.py`: `@crooked(lean, sag, drop, twist, swell, wave)` bends a finished piece as one soft thing (what is solid stays, so under 5 degrees on what people touch), `post` (tapers and leans), `patch` (a plate nailed on askew), walls with openings, tin, planks, raised lettering.
- **Budget**, held by the tests: 80,000 triangles and 104 surfaces a stop; a piece of the group at most 11,000 triangles.
- **To judge one:** `tools/shot.sh /abs/out.png res://stops/stage.tscn --stop=diner --eye=x,y,z --look=x,y,z [--crew] [--day=0.9] [--desert=3]`; `--walk` for a film (see `stage.gd`); `res://stops/stops_film.tscn` films the pump going up, the plane leaving and the wreck coming down. `--desert` puts it on the real road. Two copies: `tools/net_smoke.sh stops`.
- **Not proven:** the plane's way out on the real road (it flies a straight line and may pass through a mesa); how the blast feels to whoever drives.

## Finds (`finds/`)
The small places off the road that are worth stopping for: wrecks, shacks and camps, each a `FindDef` (`Content.all(&"find")`: `title`, `kind`, `scene`, `sign`) on 14 x 14 m of flat ground, +Z towards its track. A find runs nothing; what lies there is the run's business.

| To | Use |
|---|---|
| Put a run's finds out | A `Finds` node in the place, on every machine: `finds.setup(road, seed)`, one find on each of `road.finds()` (the middle of its ground), of the kind asked for there (`&"wreck"`, `&"shack"`, `&"camp"`: `Find.KINDS`). Without a road: `finds.put_out(places, kinds, seed)` |
| Go through them | `finds.all()`: `Find`s, each with its `id` and `kind` |
| Know where loot may lie | `find.spots()`: four to eight `FindSpot`s. Put a thing down with its foot on the mark, turned as the mark is. `suits` is the biggest thing that fits (`FindSpot.SMALL`, `TWO_HANDS`, `HEAVY`): where it is not `SMALL` a plank has room to lie along the mark's x, and every find has such a place on the sand; `high`: it takes a climb or a friend's boost, so the better loot goes there |
| Light them at dusk | `finds.lights(dark)`: from dusk every find shows its lantern, so each is seen from the road; by day only the one or two whose lamp was left on (chosen by `Finds`). `find.lit` says whether it burns |
| Know where its board is | `finds.signs()`: `setup` stands each find's board (`FindDef.sign`, a kit piece) on the verge a few metres before its track leaves the road (`RoadSlot.junction`), its arrow away from the road |
| Hold on | A find's ladders and ropes are `HandRail`s (the bodies under its `Rails`). A rail is only held, never climbed: the way up is beside it (crates, a ledge he pulls himself onto: `PlayerTuning.mantle_height`) |

- **The seed decides:** `Finds.choose(kinds, seed)` gives the same finds on every machine, of the kind each place asks for, and none twice while there are others; `Finds.lit(count, seed)` says whose lamp is on. Nothing is sent.
- **To add one:** a function in `tools/kit/finds_wrecks.py`, `finds_shacks.py` or `finds_camps.py`, built with the tools in `finds.py`:
```python
@find("camp", "Gone Prospecting")
def prospector(m, site):
    post(m, 0.16, 2.4, (-1.5, 0, 0), WOOD, lean=(4, -3))    # the model, as any kit piece
    m.solid((3.2, 2.0, 0.2))
    site.spot("small", (-0.6, 0.52, 1.2))                   # loot may lie here; high=True: up on something
    site.rail((0.5, 2.6, 0.1), (1.8, 0, 0.3))               # a ladder to hold on to
    site.lamp((0, 0, 2.0))                                  # where the lantern stands if this one is lit
    site.also("prospector_bits")                            # another piece of the group `finds` (`@bits()`)

@sign()
def prospector_sign(m):                                     # its board at the road: without one it does not build
    top = arrow_board(m, ["BACK SOON", "DIGGING"], YELLOW)  # two lines, one or two short words; on the post's top, the find's own mark
```
  Then `tools/make_kit.sh prospector` writes the model and piece (`kit/finds/`), the place (`finds/places/prospector.tscn`: a `Find` with `Spots`, `Rails` and `Lamp`) and the def (`finds/defs/prospector.tres`); `tools/check.sh --import`, `tools/test.sh --only=finds/`. Never edit what it wrote.
- **Budget**, held by the tests: 9,000 triangles a kit piece, 14,000 and three pieces a find, inside its 14 x 14 m of ground; its only light is the lantern's (no shadows), and only while it burns. Small pieces (`@bits()`) cast no shadow and are not drawn past 150 m, the find itself not past 900 m: seven of them far off cost nothing. Nothing in a find runs.
- **A person gets everywhere,** held by `finds/test_finds_walk.gd`: from the track a body of a player's size floods each find (stepping up, pulling himself onto edges), every spot is within reach of where he stands, the rooms are entered by their doorways, and a scripted `Player` walks three of those ways.
- **To judge one:** `tools/shot.sh /abs/out.png res://finds/stage.tscn --find=prospector --eye=x,y,z --look=x,y,z [--crew] [--day=0.6] [--lit] [--fov=55]` (flat desert, the truck on the track and two people for size; `--all=wreck` or `--all=` for a row of them; `--walk` for a film: see `stage.gd`). From the road: `--eye=0,1.8,60 --fov=40`. On the real land of a seed, with all its finds: `--desert=3 --place=0`; from the driver's seat 60 m before that find's board: `--road=60`.

## Settings and saves
- `Settings` holds typed values that apply when they change. To add one: a variable with a setter, its name in `KEYS`, how it applies in `_apply`, and a row in the settings screen whose `key` is that name.
- `Save` writes versioned JSON; when the data changes, bump the version and add an upgrade. Tests use their own files, never the player's.
- What Low, Medium and High set: `core/graphics_tuning.tres` (a place's sun and air too: `apply_air`). The renderer is Forward+; a new player with integrated graphics that aren't Apple's starts in Godot's Mobile renderer ("Basic") after one restart, and anyone can switch (`core/renderer_choice.gd`). Basic lights a mesh with at most 8 spots and 8 omnis.

## Riding: the world, the truck and the trailer
At 25 m/s nobody can stand on a moving floor, so nobody does. A **`Ride`** (the `Truck`, the `Trailer`) is a rigid body that is ridden; what rides on it collides with its `Deck`, a still, level copy of all its shapes 800 m above the world, and is shown on the Ride. Floor, walls, roof and doors are one Ride. The other Rides move about beside it up there too, so one can walk, jump or be blocked from one to the next. **No other system needs to know.** Everything that can be on a Ride or off it is a `Traveller` (`Player`, `LooseThing`), and its node is where the thing really is:

| To know or do | Use |
|---|---|
| Where it is, how fast it goes, in the world | `thing.global_position`, `thing.true_velocity()`; within a physics step, against a Ride or another Traveller: `thing.place()` |
| What it rides on, and where on that | `thing.ride` (null: the world), `thing.in_frame()` |
| Put it on a Ride, or in the world (its own machine only) | `thing.put_on(ride, at)`, `thing.put_at(at, velocity)` |
| Draw something with it (every picture) | `thing.shown_transform()`; with a Ride: `ride.shown_transform()` |
| The Rides | `Truck.here(node)`, `Trailer.here()`, `Ride.all`, `Ride.of(body)` |
| How fast a point of one goes, whether it lies on its side | `ride.velocity_at(place)`, `ride.is_tipped()` |
| What a player looks at, riding or not | `player.local.reach` (`hit`, `point`, `usable()`) |

- **On a Ride** a place is measured from its origin: on the ground, in the middle, +Z ahead, +X to the left, planks at `ride.deck_height`.
- **From one to the next, on and off** is one step, `change_to()`, and happens by itself: a thing is measured from what it stands on; it is in the world once nothing of any Ride is near it. Place and speed don't change. Over the gap it still rides; under it, it is on the road, and the trailer comes.
- **What the deck doesn't show** (braking, bends, slopes, bumps) is `ride.felt`; up and down it is what the back of the deck does. Loose things get it as a force; players stand firm up to `stands_firm`, then stumble a step until they have caught themselves (not at all with `player.holds_on`), and in the air it takes them along. A big bump is `ride.tossed(speed)`, and so is a crash or a knock from `crash_tosses_from` on: whoever holds nothing is thrown up that fast, and from `thrown_tumbles` on off his feet, towards the nearer side and over a low wall; whoever holds on stays and pays strength; a seat in the cab is safe. A thing at rest ignores little pushes, so it sleeps and costs nothing. When a bump or a landing kicks the deck up harder than `tosses_from`, `ride.tossed(speed)` comes on every machine: metres a second upwards (2.5 to 5) for whoever rides and holds nothing. Loose things get most of it by themselves, and go over the low walls.
- **What is driven under or past** (a low sign, a rock wall) knocks off riders and loose things: they look for it in the world where they really are. `ride.open_air(delta)` is one look for everything loose on it; a thing looks for itself only when something is near.
- Tipped over 60 degrees, a Ride throws everything off. Whoever stands beside it can push it up (`Righting`): one alone slowly, several faster.
- **Riders and loads weigh nothing** for the Ride's springs.
- **A new loose thing:** a scene like `truck/heavy_box.tscn` (a `RigidBody3D` "Body", a "Look") with `LooseThing`. The host moves it.
- States begin with the number of the Ride they are measured from (`ride.number`; 0: the world). Where a friend changes, `Slip` hides the difference.

## The truck and the trailer (`truck/`)
- Both roll on `RideWheels`: a spring ray at each wheel, and tyres of their own; a ground's `PhysicsMaterial` friction is their grip (road 1, dirt about 0.65).
- **Who moves them:** the machine of whoever sits at the wheel, so steering is instant; otherwise the host. `TruckSeats` decides (host); `truck.hand_to(id)` hands over the truck and what is hitched to it. An uncoupled trailer is the host's. `velocity`, `turning`, `felt`, `forward_speed()` are true on every machine; `linear_velocity` isn't.
- **The hitch:** the truck's `Hitch` and the trailer's `Eye` are held together by Jolt's pin joint, and no other (its soft limits aren't supported). `trailer.truck` and `truck.trailer` say whether they are. Looking at the head of the drawbar offers "Uncouple", also at speed, or "Couple" when the truck is near; the host decides. A place puts the trailer there with `trailer.put_behind(truck)`, on level ground, on every machine. On the machines that follow, the trailer is always drawn at the hitch.
- **Seats:** a `Seat` with a door (an `Interactable` under one of the truck's shapes). `truck.seats.driver()`, `passenger()`. He sits on an upturned beer crate, or he would hardly see the road; `looks_down` is where he looks when he sits down. `leans` is how far his own eyes are ahead of his seat, towards the glass (his friends see him sit back). Check its picture after moving a seat (`track_film.tscn --view=drive`, `--view=beside_him`): horizon above the middle of the glass, all three gauges free. The passenger steers while holding `reach`, and `jump` is the handbrake for both.
- `truck.script_controls` lets a script drive. `truck.handbrake_on`: left pulled when somebody got out of it standing with the engine on (off, it is left loose, so that it can be pushed). `truck.handbrake_is_pulled`: by anybody in the cab, or left so. Standing with it on, the trailer holds itself too, so the rig stays put on any slope of the road. A braked wheel that stands holds on to its spot on the ground (`RideWheels`, `stands_*`): grip alone only slows a drift.
- **Heard on every machine, only when it really changes:** `truck.engine_turned(on)`, `truck.handbrake_pulled(on)`, `truck.horn(on)`, `trailer.coupled(on)`, a door's `swung(open)`. `trailer.swung(amount)` comes at the end of each swing on the hitch, up to 1. The horn is the driver's punch button, held, with empty hands (`horn_is_on`).
- **The engine:** the host calls `truck.set_engine(false)` and the pedal does nothing (steering and brakes still work). `truck.load`, 0 to 1, is how hard it works, true on every machine whoever drives.
- **Pushing:** with the engine off, whoever walks against either end of the rig pushes it, 0.9 m/s alone and faster with more; it stops when they do. Not with a handbrake on, and on a slope it rolls back when they let go. `truck.push.strength` says how many. A trailer that stands alone is pushed the same way (`trailer.push`), back to the truck for instance. All of it by itself (`RidePush`; `Ride.pushed_as` says what moves).
- **Crashes:** `truck.crashed(speed)` and `trailer.crashed(speed)` on every machine: metres a second lost at once to a wall or a fall. Braking, bumps and being put somewhere are none. The world of whoever drives is what stops it; a blow counts once, also when he gets out in the same moment. He also says where it struck (where its body was touched, else the side it went towards). **A blow from outside** (a steer, the whirlwind, a pump going up) is `ride.knock(speed, at)` on the host: it counts like a crash at that place and moves nothing.
- **Parts** (`ride.parts`, a `RideParts`; the "Parts" node of the scene holds a `RidePart` for each, named as it is called): `wheel_fl`, `wheel_fr`, `wheel_rl`, `wheel_rr`, `door_l`, `door_r`, `hood`, `tailgate`, `bumper`; on the trailer `trailer_wheel_l`, `trailer_wheel_r` (both wheels of that side). `is_on(id)`, `off()`; on the host `lose(id, velocity)`, `fit(id)`, `blow(speed, at)`, `jolt(wheel, amount)`; on every machine `lost(id)`, `fitted(id)` and `rattles(id, amount)` (0 tight to 1 about to go, in tenths). A blow takes off what is within `part_reach` of it, by how hard it was and how well the part `holds`; a weaker one loosens it. Every jolt of a wheel (its spring pushes more than `jolt_from` times what it carries: a rock, a landing; the driver's machine tells the host) loosens that wheel and, less, what is near it. A loose part is seen (a wheel sits crooked and wobbles as it turns, a door or the hood shakes) and goes at 1. A late joiner is told what is off and what is loose.
- **Off, a part is a `Thing`** (`things/defs/part_wheel`, `part_door_l`, `part_door_r`, `part_hood`, `part_tailgate`, `part_bumper`) lying where it fell: its piece's model is a `PartLook`, the model's own node. It goes back on through the `Socket` at its place (use, or a throw), or, dragged or carried, when it comes within `part_fits_within` of there. Any wheel fits any corner, and so does `spare_tyre`; either door fits either side.
- **Rattle:** what is drawn of a Ride (never its body) is shaken when its wheels go up and down faster than the springs let the body follow, a washboard at speed or rocks, and when the truck's engine stumbles (`RideLook.rattled`; `rattles_from`, `rattles_full`, `rattle_lifts`, `rattle_turns`). A wheel is jolted when its spring pushes `jolt_from` times what it carries standing: the road's worst washboard does that from 9 m/s, its ruts and rocks at any speed worth driving; each jolt loosens the parts near that wheel a little (`jolt_loosens`), so a careless driver sheds a part every few kilometres and a careful one hardly ever. `parts.tighten()` (host) makes every part sit tight again; nothing in the game calls it yet.
- **What a missing part does:** a wheel: that corner stands on its hub (`hub` of the radius), which ploughs the faster the more and holds little sideways, so the truck leans, pulls to that side and is slow (one gone about 9 m/s flat out, two under 3). The tailgate (it lies down, level with the floor, and is the way across to the trailer's toolbox): a gap of 0.7 m to jump, and what slides to the back falls sooner. A door: a hard bend throws whoever sits beside it out of the cab (`TruckSeats`; the door's shape stays, so the seat can still be taken). The hood: `truck.engine_loud()` is `bare_engine` instead of 1. The bumper: nothing.
- **Soft ground:** `RideWheels.softness` (a `Callable(position)`, 0 firm to 1 axle-deep; the run joins `desert.softness`) is looked at a few times a second under each wheel: it sinks in, drags and loses pull, and from about 0.45 the rig bogs to a stop. Whoever pushes takes most of that away (also with the engine on, once it is bogged), and by hand with the engine off it always goes. A body in the group `RideWheels.GROUND` (a laid plank) is ground to a wheel: firm, and each wheel on one helps the whole rig like one who pushes (`wheels.planked`; the trailer counts the truck's too), so two planks or two people get it out (`truck/test_soft.gd`).
- **The light:** `truck.lights(on)`, on each machine: one headlight that works (a spot light at the model's `headlight`). **Nearly dry:** `truck.set_coughs(on)` (host): the engine gives nothing for a moment every second or two, `truck.coughed` each time. **The gas needle:** `TruckLook.gas`, 0 to 1; the run gives it `gas_from`.
- **Getting on:** by two treads under each of the four openings in the walls, or over the tailgate at the open back. The way to the trailer is walked: tailgate, toolbox, deck. The rails along the top of the walls are bodies in `HandRail.GROUP` (`RideRail`; a model with `rail_*` nodes gets one round each instead). The cab is hollow, with an open window to the bed, so things pass through it.
- Numbers: `truck_tuning.tres`, `trailer_tuning.tres` (what they share: `RideNumbers`: springs, grip, parts, a missing wheel, soft ground, what riders feel), `loose_tuning.tres`. Rough ground to try them on: `TrackRough` beside the test track (washboard, ruts, rocks, a washout, a jump, soft sand); `truck/test_parts.gd` prints what each does at 9, 14 and 20 m/s.

**Another shape of truck or trailer** is another scene; no code knows a size. `truck.tscn` and `trailer.tscn` are the game's, from `art/truck` (sizes in its README; `tools/make_truck.sh` brings a new export in); `box_truck.tscn`, a stand-in with a room and back doors, keeps the rest honest in the tests. In such a scene:
1. The root has the script `truck.gd` or `trailer.gd`, a mass, centre of mass and inertia, and `wheel_middles`, `wheel_radius`, `deck_height`.
2. The `CollisionShape3D`s right under it are what is solid: boxes and convex shapes. A door is one with `ride_door.gd` and an `Interactable`: `hinge`, `opens`, `pair`.
3. A truck has `Seats` and a `Hitch`; a trailer an `Eye`, `coupling`, the `Interactable` on its drawbar, and a `NoseWheel` (its middle, let down), which carries the front while it stands alone and is up while towed; its model's wheel comes last in the look's `wheels`, on its `nose_leg`. Keep the drawbar's shape clear of the truck: the two bodies collide, and that is what stops it folding up any further.
4. `Look` is an instance of the model's scene, with `TruckLook`, `TrailerLook` or `RideLook`: its wheels, doors (in the order of the shapes), steering wheel (its own Z towards the driver), needle, handbrake, hitch pin, what dangles. The film of `track_film.tscn` shows whether look and shapes agree.
- **Not proven:** how rough ground feels to a person at the wheel; a part put back by hand over a slow connection.

## The statue and its ropes (`cargo/`)
- **`Statue`** (`cargo/statue.tscn`) is a `Thing` of the kind `statue_body` (heavy, stone, 260 kg): riding, sliding, falling off, one dragging it and two carrying it are the shared systems'. Its own: its weight sits high (`mass_middle`), so on a deck a bend rocks it and a hard one tips it over the side; `stands()`, `mount` (what it belongs on), `place_on(ride)`.
- **Pieces:** `Statue.PIECES` (`statue_arm_point`, `statue_arm_hip`, `statue_head`) are nodes of its model (`ArmPoint`, `ArmHip`, `Head`) and shapes of its body (`SolidArmPoint`...). A blow (its speed changes at once by `breaks_from`), a fall off a moving rig or `Hits.strike` from `struck_breaks` snaps off the piece nearest the blow, the pointing arm first when unsure; much harder, two. The piece lies there as a `Thing` of that kind (two hands). `pieces_off`, `cracked(strength)` and `broke(piece)` are true on every machine; a newcomer is told. The body goes for good only by `fall_for_good()` (a `Drop`: `drop.body_entered.connect(cargo.fell_in)`), then `lost`.
- **Heaved back up:** looked at from beside it within `heave_within` of its place ("Heave it up"), the host moves it in an arc onto its mount and stands it up: 6 s alone, 2.5 s with two, 1.8 s with three (`heave_seconds`, by how many stand within 3 m while it rises; they put their hands to it), and each pays the less the more they are (`tires_heaving`). Two carry it four times as fast as one drags it. It leaves a deck once its weight is past the edge. A fall counts by all its blows together: a step of half a metre cracks it, a ledge of two takes a piece, toppling off the standing trailer only cracks it, off the moving rig takes a piece.
- **`Lashing`** holds any `LooseThing` on any `Ride`: `Lashing.give(load, mount, ropes, lies_over)` on every machine, `Lashing.of(load)`. A rope spans a pair of the Ride's anchors (nodes `anchor_*` or `strap_*` of its look, else the deck's edges). While one holds, the load's body is frozen where it stood (the host places it); with fewer than `holds_fully` tight it shifts and leans in the slack and knocks (`knocked`). Jolts (`ride.felt` less its own mean of the last half second, so bends, braking and slopes do nothing) over `works_from` and counted up to `works_most`, `ride.crashed` over `crash_from`, and `jolt(amount)` work each rope looser at its own rate; one very hard jolt (`jolts_from`) slips a rope a quarter at once (`worked(rope, looseness)`, in five steps); at 1 it lets go (`let_go(rope, by)`) and lies on the deck as a `rope` thing. Using a rope tightens a loose one and undoes a tight one; a `rope` thing in hand, used on or thrown at a load that stands still on its mount, ties it (`can_tie()`, a `Socket`). `count()`, `looseness(rope)`, `changed`. A roped thing can't be dragged off. `LashingRope` draws one from spans of `rope_span.glb`; where it lies on the load is the load's to say (`statue.lash_points`).
- **`Cargo`** joins them to a run, on every machine: `cargo.setup(run, statue, trailer, way.metres)`, `cargo.place_roped(ropes)`; `cargo.statue`, `cargo.pieces_on_rig()` (the loose pieces lying on a Ride now). On the host it tells `Run`: `statue_roped`, `statue_fell`, `statue_loaded`, `statue_broke`, `statue_carries`, `statue_lost`.
- Models: `art/cargo/statue.py` (Blender), brought in by `art/cargo/bring.sh`; sizes and node names in its README. Numbers: `statue_tuning.tres`, `lashing_tuning.tres`.
- **Tuned on the real road** (`cargo/yard/road_trial.tscn --runs=ruts:0,ruts:14,washout:20 --seed=`; a speed of 0 is the trouble's own `speed()`; seeds 1, 3 and 5 as the road was on the evening of 2026-12-27): at each trouble's own speed a rope gets under 0.1 looser in a minute of it (washboard and a washout taken slowly: nothing); ruts at 14 m/s cost the weaker rope in 55 to 90 s; rocks at 14 in about 25 s; a washout straight through at 20 (a jerk of 20 m/s2) takes both at once. A knock under `crash_from` (4.5 m/s) costs nothing; over it, 0.12 for each metre a second: the dust devil's strongest gust met at 9 m/s (4.75) costs 0.03, met at 14 m/s 0.24.
- Try it: `cargo/yard/statue_film.tscn` (`--show=roped|tip|snap|heave|rerope|drag|carry|ledge|stand`, `--view=beside|bed|yard`, `--friends=`), `tools/test.sh --only=cargo`, `tools/net_smoke.sh cargo` (two copies over a bad line: a late joiner finds ropes, looseness and a missing head as they are; a rope works loose and lets go; the client tightens, undoes, heaves it up and ties it; everything lies within a centimetre of the same place).
- **Not proven:** a client at the wheel while the ropes work loose; a friend leaving and coming back in the middle; washboard, which never jolts over 3.1 m/s2 and so loosens nothing; how the two loose arms sit in the hands, seen from beside.

## The player (`characters/`)
- `Players`, a node in a place, gives everybody a `Player` on every machine, late joiners too; `Marker3D`s under it are where they start. `players.me()`, `players.of_id[id]`; `Player.everyone` is who has a body (no ghosts).
- `Player` has a `LocalPlayer` (controls, `PlayerMovement`, `PlayerLedge`, `PlayerLift`, `PlayerSize`, `PlayerGhost`, `PlayerView`, `PlayerReach`, `PlayerStrength`) or a `PuppetPlayer` (which also writes the state it reads: `PuppetPlayer.news_of`). The view and the look are placed for every picture from the same truck and trailer that are drawn.
- His look is the cast's guy (`Player.LOOK`). His eyes are at 1.135 m; close to a wall he looks at, he stretches to see over it (up to `tiptoe` higher).
- Players are soft to each other: whoever walks into one shoves him along. Every machine moves only its own.
- Coming down faster than `falls_from` is a blow: his machine tells the host, which calls `Hits.strike`.
- **What puts him on his back** is a blow, a fall, a landing faster than `tumbles_from` over the ground, a bump on a deck, a beam the truck drives under, or a truck that drives into him (running into its side is nothing). `player.local.movement.fell_by` says which. Rough ground, steps and stones never do (`test_player_ground.gd`).
- **Getting up on something** (`PlayerLedge.grab`): going at something and pressing jump, he pulls himself up on the highest floor he can reach there (`mantle_height`), steps in front of it included; from the ground beside a truck that is its walls and never its roof (`mantle_over_deck`), which he reaches from its bed; in the air after his own jump he catches any edge his arms reach (`mantle_air`) by himself, so a jump too early or too late still gets him there. Over a wall or rail with a floor behind it (within `vault_drop`) he goes on down to that floor; what is too thin to stand on and has nothing behind it is no edge. Steps up to `step_height` (0.46 m: the treads at the truck's sides) he walks up. The rails and posts of a truck (`HandRail` bodies under a Ride) are for hands and stop nobody. Whoever grabs a Ride is on it from that moment, so it may roll. Both his hands are on the edge while he goes up, in his own eyes (which nod down at them) and his friends' (`hands.ledge`, with his hands' state).
- **Strength** (`PlayerStrength`, on his own machine; `player.strength` 1 to 0 and `player.spent` are true on every machine, with his state). It goes by holding on while the truck throws him about (`ride.felt` over `holds_calm`, up and down whole, bends and brakes half: nothing on a smooth road, two to three minutes of washboard or ruts, twenty seconds of rocks; `test_player_strength.gd` drives the rough strip and prints it), hanging by an arm, carrying (kilos over `carries_free`, and the metres), dragging, a friend in his arms, pushing the truck, a bump held through, and blows. It comes back while he does none of that: slowly on his feet, three times as fast on a seat in the cab, and at once from food and water (`ThingDef.food`). At 0 he is **spent**: his hands open, and until he has `grabs_again` (a third) back he holds no rail, nothing heavy, no friend and nothing that takes two hands. **Nothing on the screen shows it:** `player.tired()` (0 fresh to 1) drives his body (`Figure.tired`), his hands (`HandsMotion.slips()`) and his breath (`player.breath(amount)` with every breath in, for the sound). Numbers: the "Strength" group of `player_tuning.gd`.
- Up a step (`PlayerLedge.step_up`) his body is there at once; he is seen, by himself and by friends, to follow (`PlayerLag`): draw him at `shown_transform()`.
- `player.tuning` is his own copy of the numbers, as big as he is; `Player.TUNING` is everybody's.

**What the host does to a player:**

| To | Use |
|---|---|
| Knock him over | `knock_down(seconds, push)`; for a blow `Hits.strike` |
| Take strength from him at once, or give it back | `tire(amount)`, `refresh(amount)` (0 to 1); hear `spent_changed(on)` on every machine |
| Make him a ghost; give him his body back, there | `become_ghost()`, `come_back(ride, at, heading)`; ask `ghost`. No body, no use, no hands; he hangs about the truck, drifts with the move keys, jump and crouch, and still has his voice |
| Put him somewhere at once (`null`: the world) | `move_to(ride, at, heading, speed)`: all seen from that; another's are his `ride`, `in_frame().origin`, `yaw`, `velocity`. He leaves his seat and whoever has hold of him; small things he carries come along. If he has no room to stand (in the cab, too: for that, `truck.seats`): the nearest free spot |
| Shrink him, and back | `set_size(0.5, seconds)`; ask `size`. Everything of his goes with it, but not his climbing a truck. He grows only where he fits, or beside it |
| Make him float up | `lift(speed, seconds)`; `lift(0, 0)` ends it; ask `floating`. The wind takes him once he is over the walls; holding on keeps him there |

One friend can carry him like a thing while `can_be_carried()`: he is out, or small.

**On his own machine:**

| To | Use |
|---|---|
| Change his clothes, for everybody | `wear(outfit)`; late joiners are told. It lasts the whole session: `Players` keeps it in `NetPlayer.outfit` and every new place puts it on him |
| Pull at him, every step (a friend's hands) | `pull(change)`: a change of speed in the world |
| Bend his controls and sight for a while | a `PlayerModifier`: `steer(intent, delta)`, `aim(turned, delta)`, `see(sight, delta)`; `player.local.add_modifier(it)`, `remove_modifier(it)`. `intent.pace` slows him |
| Know what he wants | `player.local.intent` (`punch`, `throw`: the step they are pressed; `punch_held`, `throw_held`); `reach.usable()` for what he could use |
| Have use work a knob in the cab instead of getting out | `player.local.at_hand`: set on every step to what he looks at, or null |
| Pause | `intent.pause` |
| **Take it without paying** | reach held and use pressed: `intent.steal` (`use` is true too). Whatever is used hears it on the host: `by.steals` while `used` is emitted |

## Things (`things/`)
Any loose object is a **`Thing`**: a `LooseThing` (it rides, slides, falls off, is synced) that is as its **`ThingDef`** says (`things/defs/<id>.tres`: mass, size, what it is made of, friction, bounce, rolling, breaking, contents, food, money, worth, lying as ground, how it is held). No thing has code of its own.

| To | Use |
|---|---|
| Add one | A model from `art/props` (`tools/make_props.sh`), a piece round it (`things/pieces/`: its shapes become the body), a def. Then `tools/film.sh /abs/out.mp4 res://things/things_film.tscn --view=all --eyes=me --kind=<id> --seconds=2` |
| Have things in a place | A `Things` node there, on every machine |
| Put one out, take one away (host) | `Things.here(self).put_out(id, at, velocity, ride)`, `.take_away(thing)`. In a scene: `things/thing.tscn` with a `kind` |
| Hear a bite or a gulp; money picked up; something broken | `Things`: `used_up(thing, by)` (once a bite: `thing.def.food` is the strength it gives), `cash_found(amount, by)`, `broke(thing, by)` (by: who threw it, or threw what broke it), on the host |
| Lay out a find | `Things.LOOT.fill(hints, rng) -> ids` (`things/loot.tres`, a `LootTable`): a spot's hint is `small`, `two_hands` or `heavy`, `&""` means nothing lies there; never an empty find, one cash roll at most |
| Hear every knock, for sound | `thing.impact(strength 0..1, stuff)`, on every machine |
| Know what is left in it | `thing.contents.left`; null: nothing goes in it |
| Have small things come out of it, one at a time (pills, beers, eggs) | The def's `gives` and `amount`; `fills` names the parts of the model that show how full it is. Using it takes one, `Hands.take_one(box)`; open and on its side it spills; broken, all of them fly |
| Have it look another way, or be called something else, once it is empty; leave shards or a splat; rattle | The def's `empty_look`, `empty_title` (ask `thing.title()`), `remains` (`ThingRemains`: only to look at, gone after 40 s), `rattles` |
| Let something fit somewhere | A **`Socket`** on whatever it belongs to: `takes` (ids) and `filled(thing, by)`; `keeps`: it stays there; `drinks` ("gas") and `poured(litres, by)`. Used by looking at it, or by throwing the thing there |

- **The files:** `thing.gd` is what can happen to one; how it is put together is `ThingBuild`, whom it hits and when it breaks `ThingHits`, what is in it `ThingContents`, the parts of its model `ThingParts`, lying as ground `ThingGround`.
- **Size:** `ONE_HAND` (people walk through it and kick it), `TWO_HANDS`, `HEAVY` (one drags it, two lift it).
- **Food and water:** a def with `work` EAT or DRINK, an `amount`, a `gulp` (how much of it one bite takes; 0: all in one go) and a `food`. Held and worked, `Things.consume(thing, by)` takes one bite: `beans` 3, `sandwich` 2, `melon` 4 (two hands; thrown, it splats), `water_jug` 6 gulps, `beer` one go. Food is gone with the last bite; a bottle or jug stays in his hand, empty. Every bite is told to every machine (`Things.bite`): the food is smaller in a friend's copy too, crumbs or drops fly from his mouth, a gulp is heard.
- **Money:** a def with `money` (the `cash` roll, 50, as painted on it) is gone the moment somebody takes it, and `cash_found` says so. `worth` is only what a keeper asks.
- **The plank** (`lays`, `ThingGround`): lying still in the world it is a body that never moves on `Layers.WORLD`, in the wheels' group `RideWheels.GROUND`, on every machine: to a wheel it is firm ground with a grip of 1, whatever the sand under it is like; wheels' rays, feet and other things stand on it; its own body is out of physics meanwhile (`thing.is_laid()`, and ask `thing.is_resting()`, not `solid.sleeping`). Put down (a tap), it is laid flat ahead of him where he faces, so from the edge of a ditch it lands on both banks; against a ledge it is a ramp. Anything that moves it (hands, a knock, a throw) makes it loose again; `Thing.of_node()` finds it either way. Over a gap, a wheel that crosses it faster than the def's `snaps_over` (6 m/s) breaks it into two `plank_half`; the look-out for that runs only while a Ride is over it. Laid on other things (across two crates, on another plank), it comes down when one of them is taken, goes or shifts under it. Bogged in deep sand, the rig comes out over a plank laid before each front wheel: a wheel on one doesn't sink and helps like somebody pushing (`RideWheels`).
- **Used where it lies** (`ThingUse`): a lid opens and shuts, a jar gives one; also from a seat in the cab, where he also takes whatever small thing he looks straight at. Those with a lid or a jar's he picks up with the reach button. `lid`, `cap`, `spout` and `mouth` in a model work by their names (`ThingParts`).
- **The jar of fun pills** is `fun_pills`, a pill `pills`: which of the eight looks it has follows from its name and says nothing.
- **Asleep in the world it has no step at all**, on any machine. Whoever moves one by hand uses `fly`, `knock` or `stir`, which wake it. On a Ride it only goes along.
- It finds the people it hits by itself, in the world, so a rock thrown from the truck hits somebody on the ground. Things hit each other by physics: what is struck hard enough breaks by its own jolt (`breaks_at`), and `broke` names who threw what did it, also for what that sends flying. So goods that stand on a shelf as things (asleep, they cost nothing) can be broken with a rock, and the keeper is told: the gas station's side shelf has four such beers (`stops/gas_station`); a boot lobbed at them only knocks them over, and one that falls to the floor may break there.
- **Junk** that is only funny (`boot`, `hubcap`, `flamingo`, `trophy`, `radio`, `skull`, `traffic_cone`) is a def like any other, light and good to throw.
- **Cost** (`things/measure.tscn`, M5, before the rebuild): 60 asleep 0; 20 tumbling 0.03 ms of script a step; 20 at rest on the truck 0.02 ms. A whole physics step with 40 tumbling takes 0.16 ms more than with 40 asleep, 0.12 of it scripts. A laid plank costs nothing.
- What is round would roll on at 0.12 m/s for ever: on the ground, a second slower than `creeps` is lying still.
- **Try it:** `res://things/lab.tscn` (`-- --ditch`: a 2 m ditch, two planks and the truck before it; `--sand`: see `lab.gd`); films: `things_film.tscn` (`--view=plank`, `snap`, `sand`, `shelf`, `eat`, `all`), a rock into a real shop's shelf: `things/shop_film.tscn`; every thing beside the truck under the game's air: `things/lineup.tscn` (`--time=0.6`, `--small`: the small ones from 6 m).
- **Not proven:** how laying a plank feels to a person; the real washouts and sand of the road (the sand was the test track's); goods as things on the other shops' shelves.

## Hands (`hands/`)
`Hands.give(player)` on every machine gives him hands; `Hands.of(player)` finds them. His own machine asks (`HandsActs` -> `ask`), the host checks and does it (`perform`), and everybody is told who holds what. States carry only how far he has wound up, a hand held out, what he works, and where he holds on.

| Button | Empty hands | With something |
|---|---|---|
| Use (E) | Takes it, one in each hand if they are small | Into a socket, or to the friend he looks at |
| Reach (RMB), held | Grabs something heavy, a friend, or a rail: until he lets go | The same with a free hand |
| Punch (LMB) | A click shoves; held, a punch | Winds up a throw; or works it: swings, drinks, eats, pours; with a jar, takes a pill into the other hand, and then swallows that |
| Throw (Q) | | A tap puts it down; held, throws it whatever it is |

- **`HandsHold`:** what one holds alone is fixed to his view, out of physics. Where his palms go comes from the shape of the thing (`HoldGrip`); a def's `hold_*` corrects it.
- **`HandsHeavy`:** physics moves it, by the host; two pull each other along, and throw it only together. **`HandsHaul`:** only the friend's own machine moves the friend.
- **`HandsMotion`** says where his palms are and the `Figure` does the arms, so his own eyes and his friends see the same.
- **Whatever happens to him:** put somewhere (`move_to`), his own things come along and he lets go of what is heavy, of a friend, and is let go of. Smaller than `too_small`, he keeps only what fits in one hand. One who floats is held by the legs and towed; floating himself, he hangs over whoever he has hold of. All pulling goes through `player.pull`.
- **Spent** (`player.spent`), his hands open: the host drops everything, and until he has a third of his strength back he gets no rail, nothing heavy, no friend and nothing for two hands (what fits in one he still takes, so he can drink). Before that his fingers slip, clearly: what he holds sinks, tips and shakes in his own eyes, and his hand creeps open on the rail and catches it again, more often the less he has left (`HandsMotion.slips()`).
- What he carries slows him (`hands.pace()`). What he drags keeps up with him however it rubs on the ground. On a rail he has the hand of that side (`HandsMotion._rail_hand`), so he can turn round to his friends while he holds on. In the cab he has only what fits in one hand, and use gives it to who sits beside him or stands at the window behind (`HandReceive`).
- **Something to hold on to in the world** is any body on `Layers.PEOPLE_ONLY` or `WORLD` in the group `HandRail.GROUP`: `body.add_to_group(HandRail.GROUP)`. It may move, and he goes along; of a box he holds the upper edge; with no floor under him he hangs from it by one long arm (`rail_hangs`). Name the body: its path is the same on every machine.
- One who is out, or awake but small (`player.can_be_carried()`), is picked up off his feet; any other friend only comes along. He comes round when his time is up, held or not. He is held lower where he doesn't fit: so he goes in at the cage's door. Thrown from right before a deck, he is swung up over its edge and lands on it (`PlayerMovement.swing_over`).
- **Not proven:** how grips, throws and carrying feel to a person, and over a slow connection.

## Blows and knockouts (`hands/hits.gd`)
- **`Hits.strike(target, impulse, by)`**, on the host, is the one call for anything that hits a player, a thing or a `Punchable`. A blow is kilos times metres a second, in the world: a full punch 62, a rock thrown hard about 50, a tiger 150.
- From `hit_floors` (26) on he is out, and the harder the longer (`Hits.seconds(blow)`: 1 to 8 s, as far as `PlayerTuning.down_most` lets it). Below, he staggers. He drops what he holds. `hands.floored(seconds, by)` tells the rules; whether he dies is theirs. Every blow that at least staggers him takes strength (`blow_tires` for each kilo times metre a second, at most `blow_tires_most`).
- One who is out can be grabbed, dragged, held up and thrown (reach held, then punch): wound up, he is thrown whichever button is let go first.

## The cast (`cast/`)
A `Figure` is the body of the one guy everybody plays. Whoever drives it says plain things; how he moves is worked out from them. **No clips, no second model for first person.**

```gdscript
var figure := Figure.create(Outfit.for_slot(slot))
figure.stand_on(ride.shown_transform(), Transform3D(Basis.IDENTITY, Deck.origin_of(ride)))    # every picture while he rides; stand_on() for the world
figure.pose(at, yaw, velocity, delta)                                   # every picture, seen from what he stands on
```

**What he wears** is an `Outfit`: one `WearDef` (`Content.all(&"wear")`, `cast/wear/*.tres`) for each place: colour, hat, top, extra.

| To | Use |
|---|---|
| List what there is, in order | `Outfit.choices(WearDef.Place.HAT)` |
| Change one thing, and show it | `outfit.with(&"polo")`, `figure.wear(outfit)` (or `PlayerFigure.wear`) |
| Send it, and take what came | `outfit.packed()` (four short names), `Outfit.unpacked(anything, slot)`: what isn't known is ignored |

| To say | Use |
|---|---|
| In the air, crouched, where he looks, how loud he talks (his mouth flaps), the wind | `on_floor`, `crouching`, `look_pitch`, `loudness` (0 to 1), `wind` |
| He sits, on a cushion this high over his feet's place (his legs dangle if the ground is far below) | `sit(height, eyes_at)`, `stand()` |
| His hands on a steering wheel, every picture: both the driver's, or the near one of whoever sits beside him, who leans over to it | `drive(wheel, radius)`, `grab_wheel(wheel, radius)`, `leave_wheel()`. A hand told something else (`reach`: the handbrake) does that, then goes back |
| He hangs about: sits, swings his legs, leans, lies with his hat over his face, poses for a photo; looks round, scratches himself and yawns meanwhile. A flash | `lounge(FigureLounge.Pose, seat, friend's side, metres to the wall behind him)` every picture, until `NONE`; `flinch()` once |
| In a bend or a hard stop he puts his hands on the wall or the dashboard he is pushed against, if they are free; on a seat he sways along. What he pushes along he has his palms on | by itself, from `Ride.felt` and what is before him (`FigureBrace`) |
| Where his ankle is drawn, for a friend who catches him by it | `ankle(side)` |
| A pill or a bottle to his mouth, every picture; his head goes back | `to_mouth(hand, thickness)`, `drinks` (0 to 1) |
| A broom in both hands: he sweeps, holds it up, strikes (it says where the broom is); wiping a counter | `hold_broom(ready, swing)` with `twist`, `wipe(height)` |
| His fingertips on a knob, or his hand round a jar, every picture | `touch(hand, at, thickness)`. In the cab, once: `PlayerFigure.touch(node, thickness)`, there and back with his free hand |
| What he stands on pushes him about: he braces himself, knees and all | `pushed` (`Ride.felt`) |
| His hand is on a rail where he stands: he stands wide and low | `holds_on` (HandsMotion sets it) |
| How spent he is, 0 to 1: he pants with his whole trunk, hangs forward, his head hangs, his arms hang before him and shake, his hands shake on what they hold. Read from 10 m | `tired`; `breath(amount)` comes with every breath in |
| He floats helplessly, legs dangling, arms flailing; he hiccups | `floating`, `hiccup(much)` |
| Smaller or bigger; leaning (radians to his right, forward) with his feet planted; legs that run faster than he goes | `size`, `lean`, `treads` |
| Knocked down (a loose body of 11 parts), and up again; dead: never call the second | `fall(velocity)`, `get_up()`, `is_limp()`. A friend has hold of him: `held`, and he hangs by his chest from where the player is. His own eyes see nothing of him while he is down. Whoever's camera he comes over sees through him (`FigureVeil`), nobody else |
| Both hands under something; one hand held out | `carry(width, height)`, `hold_out(hand)` |
| A hand exactly there, in the world as drawn (-Z the fingers, +Y the back of the hand) | `reach(hand, palm)` every picture |
| The shape of that hand: a pose, or part of the way to it (`OPEN RELAXED POINT PINCH JAR BOTTLE RAIL FLAT FIST THUMB_UP`) | `shape_hand(hand, HandPoses.Pose.PINCH, amount)` |
| His fingers round something this many metres across, his palm on its skin | `grip(hand, thickness)` |
| Just shut: 0 open, 0.35 loose, 0.7 round a rail, 1 a fist; the arm drops again | `close_hand(hand, amount)`, `let_go(hand)` |
| Where to put what he holds; where his eyes are, also while he tumbles | `palm(hand)`, `eyes()` |
| This machine's player looks out of him | `set_own(true)` |

- **His hands** are `art/characters/cast/hand.py`, shapes and poses both: every finger is two round links that share a ball, each with its own bone, so no pose can crease. His own eyes see a finer mesh of the same arms, hands and shirt (`.._near`), nobody else does.
- **He plays his own footsteps**, when a foot lands.
- `PlayerFigure` (`player_figure.tscn`) is a `PlayerLook` that does all this for a `Player`: it goes in `Player.LOOK`.
- A tumble is this machine's own: only where the player is comes over the network, and the body stays near it.
- His feet find the ground under them, one ray each while it moves: slopes and steps up to 0.4 m. Four of them walking cost 0.2 ms of script a frame, 0.4 on a Mac busy with other work.
- The six first guys rest in `art/characters/cast/six`, outside the game, in case the owner wants them back.
- The model: `art/characters/cast`, `tools/make_cast.sh`. Look at him: `res://cast/viewer.tscn`.
- **His skeleton is even, his flesh is not.** Every joint lies by a turned shape that never changes; on it sit his lumps (a gut to his right, a hump on his left shoulder, a chin, mismatched ears), and what he wears is cut to those. What is painted on him is in the vertices (`art/characters/cast/paint.py`): his skin in greys under white, which the player's colour multiplies, so a painted shade is that colour darker, lighter or redder. The model's `README.md` lists what the code counts on.
- **Tired, he has other parts.** The model brings copies that nothing shows until asked: `Head_1..3` (red in blotches, then dark, drops on his brow), `Top_.._1..3` (wet patches growing), `Face_2`, `Face_3` (his tongue out), and `Sweat_1..3` (drops on forearms and hands, which add up and which his own eyes see). A copy is shown in place of its part, from `tired` 0.3, 0.6 and 0.9, on every machine (`Figure.wear`, called again only as he passes one of the three; `figure.shows(part)` tells a test); the `Head` copies take the tint. Made in `art/characters/cast/tired.py`.
- **The keepers at the stops** are the same guy: `Outfit.for_keeper(&"gas_station")` (also `scrapyard`, `diner`, `stall`, `buyer`). What only they wear has `keepers = true` in its def, so no player can choose it or send it, and lies in `keepers.glb` (`art/characters/cast/keepers.py`), loaded with the first of them. Picture: `docs/pictures/cast/keepers.jpg`.
- **Known:** the edge of a friend's shirt is jagged from very close.

## The keepers at the stops (`keepers/`)
One `Keeper` stands at every stop with a `KEEPER` mark, the buyer among them. `Keepers` makes them when a run is joined up, and the host tells them what happened.

- **Calm** he watches whoever is near for 3.5 to 5.5 s, then turns away to his work, head down, for 3 to 4.5 s (wipes his counter, sweeps), and so on: a rhythm players can time. When the cash falls and somebody is close by, he points at what was bought (waves, if it is paid at the pump) and nods.
- **What he sees** (`KeeperEyes`): a cone of 62 degrees either side of where he looks, 16 m long, checked with one ray when something happens (glass and wire don't block it). Nothing looks every frame.
- **Angry** is one state, whatever made him so: a theft he saw; a thing of his lot in a thief's hands, when he sees it later, or carried more than 8 m from where it lay; a punch (a shove is only a shove); anything thrown at him; the truck running him down; one of his things broken on his lot, seen or not; the pump blown up (`stop.pump_blew`: furious for as long as they stay). **He shouts first**: leans in and points for a second, then comes with the broom, on his own lot only. A hit is a knock-down through `Hits.strike`, and he lets who is down get up and run. It ends after about 20 seconds, sooner for every hit, or when the truck is no longer at the stop. He sells nothing for the rest of the run: `refused(stop, by)` shakes his head and shouts.
- **Stolen behind his back** nothing happens, until he sees it: he goes on selling.
- **Calls** (`Keepers`, on the host): `anger(stop, by)`, `sells(stop) -> bool`, `saw(stop, who) -> bool`, `buyer_looks_at(place)`.
- **The buyer** walks to the cargo when it is delivered (`buyer_looks_at`, with where it stands), looks it over, nods (`Keepers.buyer_content`, on every machine, about 8 s after the delivery) and goes to stand beside the crew's photo.
- `KeeperMind` thinks, on the host; `KeeperEyes` is what he sees; `KeeperMap` is the lot as squares, for the way out from behind a counter; `KeeperShow` is what is seen, on every machine.
- **For sound:** `Keepers.mumbled(keeper, angry)`, `keeper.kind`, `keeper.mouth()`.
- Two copies: `tools/net_smoke.sh keepers`. Films: `res://keepers/film/keepers_film.tscn`.
- **The rules know through one call:** `Keepers.anger` calls `run.anger(stop)`, and `keepers.sells(stop)` is `not run.is_angry(stop)`. A theft he never saw costs the thief nothing.

## Beer and pills (`effects/`)
The rules say who has drunk or swallowed what, and until when (`RunPerson`); `Effects` shows it on every machine: his sight and controls on his own, his body and voice on all.

```gdscript
var effects := Effects.create()
add_child(effects)
effects.setup(run, players)
effects.says = hud.say                              # his words when a pill starts
effects.loudness = Net.voice.loudness_of            # for his mouth
effects.voices.place = Net.voice.speak_from         # whose mouth
effects.voices.route = Net.voice.sound_through      # how high he sounds
effects.voices.tiger_mouth = tiger                  # the real one: also for swapping places
```

| What | He | His friends |
|---|---|---|
| Beer | Two of everything, the horizon rolls; feet, wheel and eyes answer late and go too far; stumbles, hiccups. At the wheel every bottle is worse than the last. Four bottles: he passes out, walks on and wakes up elsewhere; at the wheel he nods off | He leans, hiccups, falls; his voice is lower and wobbles |
| `swapped` | Nothing, until somebody laughs | His voice comes out of a friend, the friend's out of him |
| `small` | Half his size, looks through the wheel; everybody else rumbles | He is tiny and squeaks |
| `float` | Goes up slowly for half a minute, then falls; the wind takes him once he is over the walls | He hangs askew, running on air, over a round shadow that shrinks as he rises; somebody has to hold on to him |
| `strange` | Wrong colours in flat tones, one set after another; everything he hears is low, bends and echoes; worst in the middle | They sound wrong to him, and hear him ask |
| `places` | He swells, and he and a friend nearby, or the tiger, are in each other's place, seat and all; a white blink, and half a step to find his feet | A pop of dust at both places, and a friend at the wheel who wasn't. Or the tiger is out, and he is in its cage |
| `legs` | They run; at the wheel the foot stays on the gas for as long as the pill lasts, only the handbrake helps | He runs, on the spot if he must; in the cab his feet drum on the floor |

- **An effect** is an `Effect` in `kinds/`: `steer()` and `aim()` change his controls, `see()`, `show()` and `speak()` add to `Bends.View`, `Body`, `Voice`. `Affected` adds them up and applies them. A pill also has a `PillDef` in `defs/`, named as in `RunTuning.pills`.
- **The same everywhere:** moments come from `effects.now()`, `last()` and `chance()`, never `randf()`. Only his own machine moves him; where the host has to (size, `lift()`, `move_to()`, `Run.move_tiger()`), its copy of the effect asks.
- `EffectControls` is his `PlayerModifier`; his size is `Player.set_size()`, asked for by the host.
- `Settings.steady_screen` ("Reduce screen wobble"): about a tenth of the camera's motion is left; the trouble with his hands stays.
- A bent voice has a bus of its own under Voice, with a pitch shift, while it lasts. `strange` warps Master.
- **For the sounds:** `hiccuped`, `effect_started`, `effect_ended`, `changed_places`, on every machine. Nothing here plays a sound.
- The screen effect costs the graphics card 0.7 to 1.2 ms at 2880 x 1620 in the Basic renderer, up to 2.4 in Forward+ (`--costs`, a busy M5).
- Numbers: `effects_tuning.gd`; how long each lasts, and which need a friend: `RunTuning`. Try and film it: `effects/lab.tscn` (its script says how).
- Two copies over a bad line, every pill and a late joiner: `tools/net_smoke.sh effects`.

## Network
The host decides; clients ask. Solo is a host with nobody else. Gameplay code never mentions ENet or Steam.
- `Net.ask_host(self, &"ask_open")` runs on the host; the host answers with `Net.tell_all(self, &"open")`. `Net.asking` is who asked. Arguments are plain values, nodes, and arrays of these. Node paths must match on every machine: name whatever is created while playing.
- Things that move carry a `Synced` child (`Synced.make(player_id)`; without an id the host owns it); the parent has `net_state()` and `net_apply(state)`. Its owner sends changes 60 times a second; the others show them 0.07 s behind, gliding by an even clock: don't ease them again. (Only a Ride does, after a gap in the news: `Slip`.)
- What doesn't glide in a straight line adds `net_between()` and `net_after()` beside `net_state()` (see `Synced`). `synced.hand_over(id)`, said on every machine, gives a thing to another machine.
- States are stamped with the sender's even clock (`Net.sync.clock()`), not the wall's: at 25 m/s a few milliseconds are 20 cm.
- `Net.go_to(place, data, joinable)` → each machine builds the place and calls `Net.place_ready()` → `place_started`. On `player_ready(id)`, tell a late joiner what has changed.
- Whoever leaves goes on saying so on the old line until it is answered, 2 seconds at most (`OldLine`): one lost packet left him standing there, or driving, for half a minute.
- A different build is refused before play: the commit and the uncommitted changes must match.
- Slots count from 0. `NetPlayer.key` says who somebody is each time they play (Steam id, or name).
- Voice: `Net.voice.speak_from(id, head)`. Its volume is the Voice bus. M switches your own microphone off and on (`muted`); the HUD says so for as long as it is off.
- Lobbies are marked with `steam_key` (`net/net_tuning.gd`), this game's own.
- Test: `tools/net_smoke.sh [clients]`; `tools/net_smoke.sh truck` rides the truck and trailer over a bad line (100 ms, jitter, 5% lost; `IDLE=300` stands still for five minutes). With a friend: [Playing together](PLAYING_TOGETHER.md).
- **Not proven:** the mute key with a real microphone or a second player. It has no button on a pad.

## Audio
Everything audible except voice goes through `Audio`. What there is and when it sounds: `docs/SOUND.md`.
- A sound is a file found by its id: `audio/sounds/<group>/<id>.ogg`, or `<id>_1.ogg`, `<id>_2.ogg`... for takes (never the same one twice running). Files carry their own level: volume 1 is right.
- `Audio.play(&"land", position)` once; without a position flat. `Audio.knock(&"metal", position, strength)` for something hit, by what it is made of; `Audio.break_up(&"glass", position)`. `Audio.hero(&"hero_arrive")` for the few big moments: rationed, never two at once, and `hero_started` tells the music.
- `Audio.loop(&"horn", truck)` returns a `SoundLoop`, silent until `to(level, seconds)`; it follows its parent and ends with it, or with `end(seconds)`. `Audio.blend({&"engine_idle": 33.0, ...}, truck)` makes one sound of several loops by a value. A loop heard on both sides at once (tyres, rattles) is put further to its side with `spread(times)`; one sound from two places (engine and exhaust) is two loops that are each other's `twin`, so they start at the same spot of the file; `near(metres)` keeps one of them to those close by. How far to the side anything goes: `AudioTuning.panning` (times the project's 0.5).
- For the music: `tracks(group)`, `source(parent, bus)`, `hero_started`.
- How far, how important, how many of each, how much its pitch varies: `audio/audio_tuning.tres`, by id, or by group, or for all.
- Buses: `World` is what happens outside (dull and quieter in the cab, echoes in a canyon), `Bed` (the truck's own noise: tyres, rattles, the coasting engine) and `Ambience` go on and on and give way to voices, as `Music` does and `World` a little (`ducks`). `SoundRoom` moves them; the player's sliders lie underneath.
- **`audio/wiring/` joins the sounds to a run**: `SoundWiring` holds one `SoundPart` for each system (truck, road, parts, cargo, people, hands, world, run, events, menu, the finds, and one for each stop), which listens to its signals and never changes anything. Numbers: `wiring_tuning.tres`. A system plays a sound itself only where nobody else could know (a step, a knock).
- **What has no bar on the screen is heard:** `PartsSounds` gives every loose part its rattle by `ride.parts`' `rattles(id, amount)`, and the tearing off and going back on; `CargoSounds` the ropes working loose and the marble knocking, cracking and breaking; `PeopleSounds` everybody's breath by `player.strength`; `WorldSounds` the air of the hour by `DesertAir.day`. `RoadSounds` takes its bumps from what the wheels really hit and its tyres from `desert.surface`. Where another system's signal isn't there yet the part asks first (`has_signal`) and stays silent.
- Only this machine hears a call: play it where the event reaches every machine.
- **To add a sound:** a recipe in `audio/tools/build.py` or one of the `sounds_*.py` beside it (what they share is in `recipe.py`; `wide=True` saves a bed that is played flat in stereo), `check.py` and a look at its picture on the sheet, `tools/check.sh --import`, a line in `docs/SOUND.md` and in `audio_tuning.tres`.
- **To hear the mix in the game:** `tools/film.sh /abs/out.mp4 res://audio/wiring/sound_film.tscn --seconds=28 --moment=drive|rough|stop --loops`: a calm drive, rough ground with parts working loose and the statue knocking, coming in at a stop; `--moment=warn_rope|warn_wheel|warn_cough|warn_breath --marks=/abs/marks.txt` for one warning before its disaster, heard from `--ears=10` metres beside the rolling truck; `--moment=place --what=<a stop's number or a find's id> --ears=80 [--deaf]` for a place from far; `--day=0.95` for the night, `--music` for the radio too. Then measure and draw the film's sound (level over time, spectrogram, how much lies in the voices' band). That voices make the rest give way, between two copies: `tools/net_smoke.sh sound`.
- **Not proven:** nobody has listened to the game: every sound and the mix are judged by measurements and pictures of the sound. A voice against the herd, which is about as loud as a voice for 4 s, was not recorded.

## Music (`radio/`, `audio/music/`)
What plays when, and why: [MUSIC.md](MUSIC.md). `TripMusic` (`game/trip/`) joins it to the run: `place.music.radio`, `.rare`, `.places`, `.clock`.
- **One clock:** `MusicClock` counts seconds since the place began, the host's on every machine. A `Programme` (a station, a jukebox) works out from it and the run's seed what plays at which second. So only the radio's knobs travel, and whoever tunes in, walks up or joins late hears the same bar (about 100 ms apart over a bad line).
- **`TruckRadio`:** its state is `power`, `station`, `turns`. Whoever turns a knob is seen to reach for it (`PlayerFigure.touch`). The knobs are `Interactable`s; `LocalPlayer.at_hand` is the one looked at from a seat, and then use turns it instead of getting out. It takes `radio_knob_L` and `_R` from the truck's look, or adds a stand-in. `play_quietly()` (host) is for the menu. `RadioSound` mixes station and static; `Reception.at()` says how good it is.
- **`MusicSource`** is music that comes from a thing: how far it carries and what walls take away is a `MusicReach`. It has a bus of its own under Music. `MusicAir` is music from nowhere.
- **`PlaceMusic`** is the diner's jukebox and the stall's pocket radio: a `Programme` and a `MusicSource` at the thing. Nobody works it. The run's seed decides whether it is on at all this run (`silent`); `stand_in(room, door)` gives it walls, so the jukebox is dull until one is near the door.
- **`RarePieces`:** the host waits for the moment and tells everybody: one ordinary piece in a run at most, and the one kept for the sunset (`sunset_piece`, `sunset_day` in `radio_tuning.tres`) when the day that `TripMusic` tells it (`moment.day`) gets there; `make_way()` when a hero sound starts.
- **The owner's tracks** (`audio/music/own/`): Godot ignores the folder, so no build has them; `OwnMusic` reads them from the disk. Friends hear static there.
- **To add music:** `audio/music/tracks.py` makes `<group>_<n>.ogg`; the credit goes into `audio/CREDITS.md`. For a stop: a line in `TripMusic`.

## The menu, the outfit and the photo (`menu/`)
Parts of the run's place, not places of their own, so nothing loads between them and the run.
- **`StartMenu`**: `TripJoins` opens it on every machine when the place comes with the menu. `MenuCrew` shows a `Figure` lounging on the parked rig for everybody who is here; on his own screen everybody has the place beside the cage, nearest to the camera; their `Player`s stand ready unseen. The host's Play (`ask_begin`) puts the players where their slots get up to and tells everybody `begin()`: `MenuCamera` swings into his own eyes. The name and the choices are painted on a `UiWorldSign` that stands on the ground beside the rig (`menu_tuning.tres`: `sign_at`, `sign_turned`); `StartScreen.paint_on(sign)` lays its buttons over the lines, unseen, and the highlighter follows the one he is on. The sign stays there when the run begins. (Opened by itself, with no world, the screen shows the same choices on a piece of cardboard.) The trailer stands bent to the truck, so that cab and cage are both seen. The light on it is the same whatever the road (`sun_turned`); the run's own comes while the view swings. `begun` says Play was pressed. Invite, here and in the pause menu, opens the game to friends there and then (`App.open_to_friends()`). Joining by address is in Settings, opened from here. Numbers, seen from the truck: `menu_tuning.tres`.
- **`Wardrobe`** is in every run: `choose(id)` dresses this machine's player and saves it (`outfit.json` beside the settings; tests save nothing). The host gives a colour that is taken to nobody else: the later one gets the next free one, until he changes something and his own is free again. Dress players through it, not with `player.wear()`.
- **`RunEnd`** (from `TripEnding`, under it; after a delivery once the buyer has looked at the tiger, 10 seconds at most): `begin(place, ending)` on every machine shows `ResultsScreen`, the buyer's receipt: what he paid for each thing comes line by line (`line_came(last)`), then the sum and the rank, then PAID (or NO SALE) stamped on its corner; the rank is also what the photo says; and a `GroupPhoto` on the buyer's lot: the crew stand to both sides of the cage as they are (out cold, a ghost; whoever was left behind is missing). The host parks what is left of the rig behind them; after a failed run the tiger or the truck is missing. A `Snapshot` of it falls onto the screen (`photo_landed`).
- **The credits** name every CC BY track in `audio/CREDITS.md`; a test compares them.
- **To look at them:** `res://menu/menu_film.tscn` (`--day=0.6` at any time of day, `--hud` with everything the HUD shows over the place, `--screen=pause_menu` any screen over the place, `--play --teach` the three things the run teaches), `res://menu/end_film.tscn` (options at the top of the scripts). The menu has its own light (`menu_tuning.evening`) and keeps it until Play, whatever the run's clock says. **Two copies:** `tools/net_smoke.sh menu`.

## The look (`look/`)
What things should look like is in [ART.md](ART.md); this is how it works.
- **The air:** put one `look/desert_air.tscn` in a place: sun, sky, haze, dust, tone mapping. `DesertAir.day` is the run's clock (`Run.day()`): 0 midday, 0.6 golden hour, 0.8 sunset, 0.9 dusk, 1 night, and may change while playing. The five moods are `midday.tres`, `golden.tres`, `sunset.tres`, `dusk.tres`, `night.tres` (`AirMood`); the air blends from each to the next (`DesertAir.mood_at(time)`), by way of two waypoints, `late.tres` (0.7) and `afterglow.tres` (0.85), without which the sky passes through mauve before sunset and pink after it. `evening` (0 midday, 1 golden hour) is the old name and still works. `-- --air-day=0.9` on the command line holds the air of any scene at that time, for pictures. Never add another sun or `WorldEnvironment`.
- **One light.** The sun's light turns and sinks with the day but never comes from lower than 9 degrees; at dusk it is out, and from then the same light is the moon's, from the other side. The sky draws the sun where it really is (also under the horizon), the moon and the stars by itself.
- **Fill light** comes from the sky's shader: what it gives off (sky colour above, warm sand below) is not what is seen. It is redrawn only when `day` moves by a 400th.
- **Haze** is thick (about a fifth at 100 m, half at 300 m) and has two colours: each mood has `haze` (near), `haze_far` and the metres by which it has turned (`haze_turn`), begin, end, curve, and `haze_sun`, which lets it light up toward the sun. The look's shaders draw it (`haze()` in `air.gdshaderinc`, written to `FOG`) from five shader globals, `haze_*`, declared in `project.godot` and set by `DesertAir` when the light changes; the engine's depth fog, in the near colour, covers whatever else is drawn. (`haze_glow.a` says how far into the night it is: `marble` alone reads it, for the statue's faint light of its own, `moonlit`.)
- **Dust in the light** (`dust.gdshader`): 420 specks that stay where they are in the world and are folded into a box round the camera by the shader: no script runs for them.
- **Things** use `toy`, `cloth`, `rubber`, `paint`, `steel`, `chrome`, `wood`, `plaster`, `marble`, `eye`, `glass`, `glow`, `wire` in `look/materials/`: one shader (`soft.gdshaderinc`, as `soft.gdshader` and, see-through, `ghost.gdshader`, since `GeometryInstance3D.transparency` does nothing in the Basic renderer), colour from the vertices. **It paints every model by hand**, from the model's own space (no UVs): brush strokes, patches, a gradient towards the top (by the height above the model's origin), dry-brushed and chipped edges where vertex alpha is 0, and a highlight that is a flat patch of lighter paint. One fetch of `textures/paint.png` from three sides pays for all of it; it fades out by 55 m. How much of each is the material's numbers (`brush`, `gradient`, `mottle`, `wear`, `chips`, `fade`). What bends (`toy`, `cloth`) has no strokes: they would swim. `toy` also takes a colour per instance: `mesh.set_instance_shader_parameter(&"tint", Palette.PLAYERS[slot])`. `wood` needs UVs in metres, u along the grain; nothing else needs any.
- **Models from `art/`:** import with `import_script/path="res://look/dress.gd"`. A Blender material named `paint_door` gets `paint` with its own colour and picture.
- **The lab:** `tools/shot.sh /abs/out.png res://look/lab.tscn --from=.. --at=..`, with `--time=0.8` (`DesertAir.day`), `--graphics=0`; `--day` and `--drive` for films; `--costs` for the graphics card's time; `-- --tour=/abs/folder [--views=..] [--times=..]` (through `tools/godot.sh`) for every view at every time of day in one run. Beside its road stand the worked examples of the crooked style (`tools/look/wonk_examples.py`).

**Land materials.** Vertex colours are plain sRGB (`Palette.SAND` as it is), normals smooth, sizes in metres. All are painted in world space: pieces join without a seam, and they are never for things that move.

| Material | Vertex colour | Alpha | UV |
|---|---|---|---|
| `sand` | The ground's colour there: `SAND`, `SAND_PALE`, `SAND_RED`, blended freely | 1 plain, 0 gritty | none |
| `rock` | The rock's colour: a stretch's rock and strata colours (`Palette`, ART.md) | 1 plain, 0 a paler worn edge | none. Strata in four flat tones lie level, flat tops get a ragged cap of gold sand, tinted by the rock's own colour, by themselves |
| `asphalt` | **What the sand beside it has**, alpha too | as `sand` | x: metres from the centre line (minus = left); y: metres along, running on from piece to piece |
| `dirt` | the same | the same | the same; the road's ruts bend x (see `RoadShape`) |

A road is one ribbon, 6 m to each side of its centre: 3.5 m of tarmac (`half_width`), a crumbling edge, then a shoulder that has turned into the sand by 5.3 m. So its outer edge is the terrain, if colour, height and normal agree there. `dirt` is hard for 2.6 m.
`dirt` is clearly darker than the sand (`top`), so the way is seen from the driver's seat at midday and at golden hour.
`rock` loses its brush strokes and dabs between 60 and 260 m (far off they would show as a regular weave); its strata and cap stay. `sand` and the roads lose theirs between 25 and 90 m.

**What it costs** (graphics card, the lab at 1920x1080 with the game's own truck, crew, gas station and desert kit standing in it and every surface painted, Apple M5, read on 2026-12-27 while other runs shared the machine, so these are upper bounds; a basic laptop is several times slower and starts on Low):

| | Low | Medium | High |
|---|---|---|---|
| Forward+ | 1.6 ms | 3.6 ms | 6.3 ms |
| Mobile ("Basic") | 1.3 ms | 2.3 ms | 2.7 ms |

Of Medium in Forward+: the sun's shadow 1.15, contact shade 0.4, bloom 0.4. The paint costs nothing over the old finish: one fetch from three sides replaced up to three.

Low drops contact shade (SSAO), bloom, all but one piece of shadow, shadows past 45 m, and draws at 720 lines. The sun's shadow, the colours, sky and haze are the same everywhere.
- **Not proven:** that nothing pops into view on other roads: only one seed was watched for it.

## Performance
`tools/perf.sh [seed] [--basic]` measures the game at its heaviest: at the diner, then 65 s of road through the stampede, with four on the rig, the tiger out, twenty loose things and the radio on; and what each part costs. Judged at the 99th percentile. Run it alone: other runs double the numbers. `--pictures=/abs/dir` shows what is measured.

| Measure | Budget | Forward+, Medium | Basic, Low |
|---|---|---|---|
| Graphics card, and the whole picture | 16.6 ms | 7.4 and 7.6 | 2.4 and 3.2 |
| Processor, at 60 pictures a second | 8 ms | 4.4 | 3.2 |
| A physics step (two a picture) | 1.5 ms | **1.60, over** (1.08 on average) | **1.54, over** (0.88 on average) |
| Scripts of a picture | 3 ms | 1.8 | 1.2 |
| Draw calls | 1,000 | 774 | 517 |
| Triangles | 2.5 million | 1.40 | 1.14 |
| Memory, and the graphics card's | not set | 256 and 925 MB | 253 and 601 MB |

(The road, seed 1, 1920x1080, Apple M5, 2026-12-27, read alone on a quiet Mac after the last polish; the stop is cheaper and inside every line: a step 1.47 and 1.09. Low draws 720 lines and enlarges them. No pause over 33 ms in either renderer.)

- **Not known:** a basic laptop. Its card and processor are several times slower than an M5's, so measure on a real one before promising anything.
- **The physics step:** it was 1.8 before the herd and the loose things were made cheaper and is 1.60 now (1.54 on Basic): still a tenth of a millisecond over the 1.5 through the stampede, inside it everywhere else. Most of a step is Jolt, the loose things and the players; the herd is about a tenth. A step has 8.3 ms before the game slows, so this line is the budget's own caution, not a stutter.
- **What costs most** (the card, at the stop, Forward+): the ground, the road and the scenery 1.9 ms, the sun's shadows 0.9, contact shading 0.45 (the stops and bloom are close behind). On the processor three friends are the dearest: 0.25 ms of scripts a picture. All four players are this machine's own there; a friend over the network was not measured.
- The pause of about 80 ms on Basic as the herd set off was its dust: the only thing the graphics card had to prepare at that moment. It is now drawn once while the place loads (`EventsRehearsal`), and nothing is compiled any more when the herd or the dust devil begins, in either renderer. Read again after: no pause over 33 ms on the whole road, the worst picture 9 ms on Basic and 18 on Forward+.
- The budget is the first one, taken from what a similar game on this machine holds; its numbers are the constants in `tests/perf_run.gd`: keep the two the same.

## Models and the kit
Every model is a file made by a script, never drawn by game code. (The exceptions, each with its reason: `BUILDS_MESHES` in `tests/test_boundaries.gd`.)
- **Source:** `tools/kit/<group>.py`, one `@piece("group")` function per model, built with `look.py` (shapes, bevels) and `palette.py` (colours); `m.solid(...)` adds collision. Blender writes the `.glb` and its piece `kit/<group>/<name>.tscn`, which is overwritten on every build: change the script. A piece that does something is declared with `scene=None` and its scene made by hand.
- **Look:** colour is in the vertices (alpha 1 plain, 0 on bevels, where edges wear); the materials are `look/materials/`, by name. **Nothing is straight:** any part takes `wonk=1.0` or `lean`, `taper`, `bend`, `twist`, `sag`; a whole piece leans as one inside `with m.crooked(size, ...)`; `m.planks`, `m.patch`, `m.dented`, `m.tone`, `m.stray`, `m.uneven` (the top of `look.py` lists them; all seeded by the model's name, so a build is the same every time). What to make: [ART.md](ART.md).
- **Sizes:** metres, origin at the bottom centre, +Z is the front.
- **Budget:** `kit/kit_budget.tres`, held by the tests: triangles per group, at most 4 materials and 12 simple collision shapes, no shadows on small things, nothing per frame.

**To add a piece**, for example a barrel in `tools/kit/things.py`:
```python
from look import piece
from palette import ORANGE

@piece("things")
def barrel(m):
    m.cyl(0.3, 0.9, (0, 0, 0), ORANGE)
    m.solid_round(0.3, 0.9)
```
Then `tools/make_kit.sh barrel`, `tools/check.sh --import`, `tools/test.sh --only=kit`, and look: `tools/shot.sh /abs/out.png res://kit/things/barrel.tscn` (all of them: `res://kit/catalogue.tscn`). A new group is a new file there, a name in `Kit.GROUPS` and a line in the budget. A find (group `finds`) is built by `@find` instead of `@piece`: see Finds.

## UI (`ui/`)
1. **One kit.** Every screen is built from the kit's parts. No screen makes its own buttons, lists, sliders or panels.
2. **One theme.** Colours, fonts, sizes and spacing come from the theme, by name (`theme_type_variation`).
3. **Every input.** Every screen works fully with mouse, keyboard and controller, and shows the hints for the one in use.
4. **Almost nothing in play.** No gas, heat, strength or distance is drawn: the truck and the bodies show those. The HUD shows a verb for what he looks at, what the buttons do with what he holds, a message now and then, the cash when it changes, who is talking.
5. **Readable** at 1280×720, over the darkest and the brightest place there is.

**The look: the glove box.** Everything on the screen is something the crew had in the truck.
- **Paper:** a screen is the back of a folded road map, taped up a little askew; a message is a strip of masking tape; the end of a run is the buyer's till receipt and a photo with a white edge; a key is a scrap cut out by hand.
- **Pens:** a fat marker for names and choices (Caveat Brush), a pen for the rest (Patrick Hand), a yellow highlighter over the one you are on, a red grease pencil for arrows, sliders and stamps. Tabs are strips of tape, the open one yellow; a slider is a line of grease pencil with a knob drawn by hand; behind a screen the world is dimmed towards the look's plum. Both fonts are OFL, their licences beside them in `ui/theme/fonts/`.
- **In the picture, not on it:** in play there is no paper at all, only marker with one plum edge (a warning is rust with a pale edge, so it reads on sand and at night), a verb at a time; the start menu's name and choices are painted on a sign that stands in the world (`UiWorldSign`).
- **Nothing is square or evenly spaced, and it moves like paper:** sheets are slapped on and settle, the choice you land on lifts and leans, a rank is banged on with a rubber stamp.

It is kept in `ui/theme/`: `glove_box.tres` (`UiStyle`: colours, lettering, shapes, movement), `ui_look.gd` (measures, timings), `paint_box.gd` (the shapes: sheet, tape, scrap, receipt, swipe, rule), `ui_theme_maker.gd` (makes the two themes from them: `ui_theme` is ink on paper, `hud_theme` marker on the world). After a change run `tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd`.

| Part (`ui/kit/`) | For |
|---|---|
| `UiScreen` | The base of every screen: title, `content`, key hints, `push(scene)`, `say(message)`, `close()`, `closed` |
| `UiConfirm` | `UiConfirm.ask(screen, question, yes_text, yes, more)`. Starts on Cancel |
| `UiMenu`, `UiButton` | A list of choices: `items` is {id: text}, `chosen(id)`; one button |
| `UiSlider`, `UiToggle`, `UiChoice`, `UiKeyRow` | Rows of a settings list: `text`, `value`, `changed(value)` |
| `UiSwatches` | Such a row for a colour: all of them seen at once, the `taken` ones crossed out |
| `UiTextField`, `UiPanel`, `UiTabs` | A line to type in; the sheet content sits on (`crooked`); pages of a long list |
| `UiHints`, `UiKey`, `UiKeyList` | What the buttons do, drawn for the device in use |
| `UiNotice`, `UiFade`, `UiLively`, `UiText` | A message on a strip of tape, showing for a moment, how parts move (`slap`, `askew`, `stamp`, `arrive`), how values are written |
| `UiWorldSign` | A sign standing in the world, put together from three kit models without scenes (`tools/kit/menu_sign.py`: `start_sign_posts`, `start_sign_name`, whose origin is the nail it swings on, `start_sign_play`, `start_sign_scrap`): a name on its board, the one big thing to do on an arrow of its own that points at the truck, the small choices on a scrap each, `lit`, `rect_of(line, camera)` for the unseen buttons a screen lays over them. Only the highlighter over a line is cut here |
| `UiRoute` | The run drawn on the back of the map, for the loading cover: the truck bounces along it, two of the crew hop on its bed, one runs after it. It moves only while it is shown. With `story` off it is the pause's map: `marks` (the stops along the road, by name) and `here`, a cross where the truck is |

Names for `theme_type_variation`: labels `CountText`, `TitleText`, `HeadingText`, `QuietText`, `SmallText`, `KeyText`, `GoodText`, `WarningText`, `BadText`, and those that are the same wherever they stand: `TapeText`, `StampText`, `CashText`, `NameText`, `LogoText`, `SkyText`; panels `Shade`, `Cover`, `ScreenPanel` (the map sheet), `Card` (cardboard), `Receipt`, `Photo`, `Tape`, `HudPanel` (nothing), `Row`, `RowLit`, `KeyCap`, `Dot`; buttons `BigButton`, `Tab`, `Unseen`; spacing `TightColumn`, `WideColumn`, `WideLine`, `ScreenEdge`.

- `UiScreen.any_open()` says when the player's movement and looking should wait.
- **Screens there are:** start, outfit, pause, settings, credits, join, invite, results.
- **Adding a screen:** a scene in `ui/screens/` that inherits `ui/kit/ui_screen.tscn`, with a script that extends `UiScreen`; kit parts under `Content`; always a way back for the mouse. `tools/test.sh --only=ui` opens it, walks it with the keys and tries every control; its longest words get a line in `ui/test_fit.gd`.
- **The HUD** (`ui/hud/`) knows no game rules; the game calls it: `show_prompt`, `hide_prompt`, `name_thing`, `show_held`, `show_carried`, `hide_carried`, `set_power`, `show_countdown`, `hide_countdown`, `show_trip`, `show_title`, `set_aim`, `say`, `teach`, `set_member`, `remove_member`, `set_talking`. A prompt is three lines at most, its thing's name among them (`HudPrompt.MOST`); a wind-up is one stroke of marker beside the crosshair, there only while he winds up. The crosshair says what it can by its shape and not in words: a dot; a ring by itself whenever there is a prompt; `set_aim(UiCrosshair.Aim.HAND)` an open hand (a rail or a friend in reach), `GRIP` a fist (he holds on). `teach(id, words, key)` is how the game teaches: a tape with that key's cap, at the moment it matters; the HUD says each id once since the game was started and three at most. The run teaches three (`TripHud`): getting in, near the truck once the greeting is lettered; the ropes, when one has worked half loose (`Lashing.worked`); the gas, when the engine coughs (`Truck.coughed`). `show_title(words, under)` is the one big moment of a run, lettered across the sky a letter at a time while the game goes on. Of `show_trip` only the cash is shown, for a few seconds when it has changed; a member is listed only while he talks or something is wrong with him. See it all in `hud_sample.tscn` (`--ground=sand|sky|night`). `LoadingCover` hides the game while a place loads.
- **Sounds** are played by id through `Audio`: `ui_move`, `ui_select`, `ui_tick`, `ui_back`, `ui_open`, `ui_close`.
- What a button does is one verb, a line each (`UiKeyLine.make("Drop", &"throw")`), always under each other.

## Tests and tools
- `tools/godot.sh <args>`: **always** start Godot through this. No window, never takes the keyboard, never more than nine at once (three of them drawing pictures; a run that hangs is stopped after three minutes and exits with 124), counted together with the other game on this Mac (`~/.cache/ratz/godot_slots`).
- `tools/check.sh [--import] [scene]`: prints script errors. Use `--import` after adding a class, a model or any asset. The very first import of a fresh copy complains about files it is about to make: run it twice.
- `tools/test.sh [--only=part,part]`: runs the tests. `--only` matches file paths.
- `tools/net_smoke.sh [1-3 clients]`, or `<case>`: real copies of the game play together over ENet. The cases (`truck`, `game`, `edges`, `player`, `things`, `radio`, `effects`, `events`, `sound`, `menu`, `keepers`, `cargo`, over a bad line; `crowd`: four copies) are explained at its top.
- `tools/shot.sh /abs/out.png <scene>`: a picture of a scene. One without a camera is framed and lit; `--from=x,y,z --at=x,y,z` places the camera.
- `tools/film.sh /abs/out.mp4 <scene> [--seconds=4]`: the same as a film, 60 pictures a second of game time, with sound; beside it `/abs/out.png` shows eight moments of it, in order. For a closer look: `ffmpeg -ss 1.5 -i out.mp4 -frames:v 1 frame.png`.
- `tools/perf.sh [seed] [--basic]`: the game at its heaviest against the budget (Performance).
- Models: `tools/make_kit.sh`, and from `art/` `tools/make_cast.sh`, `make_truck.sh`, `make_props.sh`, `make_events.sh`. Sounds: `audio/tools/build.py`, `audio/music/tracks.py`.
- `tools/heartbeat.sh`: what every Godot run on this Mac is doing, for whoever watches over several agents.
- `tools/play_host.sh`, `tools/play_join.sh`: for a person, with a window: see [Playing together](PLAYING_TOGETHER.md).
- A test is `test_<name>.gd` next to the code it tests and extends `TestSuite` (`check`, `eq`, `near`, `steps`, `seconds`, `until`). Every test starts clean (`CleanSlate`: put back there whatever new global state you add) and with the same random numbers. Wait in steps, never in real time.
- **Never tried, by any of this:** a second person playing, a real pad, Steam, Windows, a basic laptop.
