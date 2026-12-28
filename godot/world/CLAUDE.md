# world: rules for Claude
The desert for one run: the road, the valley it runs through, what stands in it. Details: `docs/ARCHITECTURE.md` (The road and the desert).
- **The seed decides everything.** Every machine builds the same road and land by itself; nothing here goes over the network. Random numbers come from the seed only, never from time, loading order or a thread.
- `test_road.gd` holds seed 1's fingerprint. If it changes, the road changed for everybody: mean it, then write the new one down.
- Numbers are in `world_tuning.tres`. A layout that breaks one is thrown away and laid again (`RoadBuilder`).
- **It is a valley: nobody gets out of it, and it never looks like a border.** The road says how much room it has to each side and what ends it, a wall or a drop (`RoadValley`); `Valley` makes a field of that and `Land` the rock. After changing rooms, walls or the noise that makes them crooked, run `test_nobody_leaves_the_valley` and look at a map with `--flood` (`world_map.gd`).
- **Bad road is shape, not a flag.** A trouble (`RoadTrouble`, made by `RoadExtras`) is in the ribbon and in the solid ground alike (`road.rough`, `road.swell`); the truck feels it because its wheels do. Whoever needs to know asks `road.troubles()`. Past a stop the road is straight and level for 54 m each way: the stops' lanes join it there.
- A new landform goes into `Land.patch()` and stays off the road (`away`), the pads and the tracks; say in `soft()` and `Desert.surface()` what it is to drive on.
- **Threads make arrays, the main thread makes meshes.** A mesh made or read in a thread locks the game up. Jobs are low priority: the physics uses the same threads.
- `Land.height()` is for one thread. Others ask `Desert.height()`, or `Land.patch()` for a square.
- New ground takes the old one's place in one go, never before it is ready. One scenery mesh is shown a frame.
- Materials: `world_materials.gd` only, and they belong to `look/`. Models: `tools/kit/desert.py` (`tools/make_kit.sh desert`).
- **Scenery (`scenery*.gd`): dense where a person is, open between.** The road's edge, bends, stops, finds and landmarks are thick with things; the middle distance stays open so the big shapes read. Put a thing down only through `SceneryPlan._stand` (it keeps the road, the pads, the tracks and the herd's way clear); numbers in `scenery_tuning.tres`.
- **Kit and plan must agree on disk at every moment:** add a piece first (build, import, commit), switch the plan to it, remove old pieces last. Every name the plan uses is checked by `test_scenery.gd`.
- Small soft things (grass, sage) get no height in the plan: `Scenery` finds their ground in a thread. Ask the land for a height only for what is solid or tall.
- No scenery above the road within 4.6 m of the centre line; a test holds it.
- Rock stands with its front at the foot of its slope, never half way up it, and no higher than the land behind it: otherwise it seems to hover (`_standing_wall`).
- What is seen near and what is solid are the same ground. After changing how it meets the road, run the tests on the solid ground: it once had a ditch nobody saw, and once a cliff's foot on the verge.
- Pictures and tests of the land alone: `desert.bare = true` (`--bare`), so they don't wait for what stands in it.
- Look at it: `tools/film.sh /abs/out.mp4 res://world/world_view.tscn --seed=3 --kind=canyon --seconds=20` (options at the top of `world_view.gd`; `--tour=/abs/folder` for every stretch, `--at=164,474` for places of your own), for several seeds, from the seat and from above; a map of the whole valley with `world_map.gd` (headless, seconds). `world_drive.tscn` has the real truck and trailer drive it; run its `--check --careless` after changing slopes, bends, troubles or rock.
