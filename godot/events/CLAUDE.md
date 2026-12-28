# events: rules for Claude
What happens on the way of one run: the stampede, the dust devil, the bridge. Details: `docs/ARCHITECTURE.md` (Road events).
- **An event has no rules of its own.** It pushes the rig for real and tells the ride of each blow (`RoadEvent._knock`, host: `ride.knock(speed, at)` with `at` in the world). Parts coming off, ropes working loose and riders thrown are the truck's, the cargo's and the people's. Never count damage here.
- **A careful crew gets through with nothing lost, a careless one pays.** The herd never hits a rig at 3.5 m/s or less; the dust devil costs a standing rig little. After touching either: `events/drive.tscn -- --seeds=1` plain, `--careful=crawl` and `--careful=wait`, and read the knocks.
- **Over the network:** the host begins an event, says where the dust devil is every 2 s, who is lifted, which planks broke and who met the beam. Nothing else. Where the cattle are follows from a seed and the seconds since, on every machine by itself.
- **Whoever moves the rig pushes it** (`ride.synced.is_mine()`): never apply a force to a ride on another machine. People are hit by the host (`Hits.strike`), lifted by their own machine (`Player.pull`).
- Cattle are no bodies. Don't give them any: 54 of them are cheap because they are a sum.
- An event that isn't running has no nodes and no `_process`; a test holds it. The bridge sleeps unless somebody is near.
- A new material or model in an event: add it to `EventsRehearsal`, or it is prepared, and felt, in the middle of the drive.
- What is solid of the bridge (`BridgeDeck`) and what is seen (`BridgeLook`) lean by the same angle and lie as the plan's planks lie (`BridgePlan`): the roughness is drawn in `art/events/bridge.py`, never added in code. A wheel feels with one ray, so the rows touch, and neighbours differ by 4 cm at most.
- Slow and straight, the bridge holds: that is the promise. After touching its numbers or its plan: `events/drive.tscn -- --seeds=1 --events=ravine --over=4` (then 6, 8, 10, 13): none, a few, a dozen, most of the deck and the statue with it, the rig falls.
- **The little life** (`Grazers`, `Vultures`, `Tumbleweeds`, `FarPlume`) is to be seen and nothing more: no rules, nothing sent, nothing that runs while nothing moves. What is solid of it (the grazing cattle) comes from the seed, so every machine has it; the rest only where there is a screen.
- Numbers: `events_tuning.tres`. Models and the bridge's plan: `tools/make_events.sh`, from `art/events/out`.
- Look at it: `tools/film.sh /abs/out.mp4 res://events/events_film.tscn --seconds=12 --event=ravine --view=seat --day=0.6` (options at the top of `events_film.gd`).
- Judge a view from `--view=seat` and `--view=bed` first: they are the players' own eyes, and the bonnet hides most of the road. What must be seen from far off has to be tall. Judge it at midday and at golden hour.
