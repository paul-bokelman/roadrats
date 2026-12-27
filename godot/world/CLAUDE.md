# world: rules for Claude
The desert for one run: the road, the land round it, what stands on it. Details: `docs/ARCHITECTURE.md` (The road and the desert).
- **The seed decides everything.** Every machine builds the same road and land by itself; nothing here goes over the network. Random numbers come from the seed only, never from time, loading order or a thread.
- `test_road.gd` holds seed 1's fingerprint. If it changes, the road changed for everybody: mean it, then write the new one down.
- Numbers are in `world_tuning.tres`. A layout that breaks one is thrown away and laid again (`RoadBuilder`).
- **Threads make arrays, the main thread makes meshes.** A mesh made or read in a thread locks the game up. Jobs are low priority: the physics uses the same threads.
- `Land.height()` is for one thread. Others ask `Desert.height()`, or `Land.patch()` for a square.
- New ground takes the old one's place in one go, never before it is ready. One scenery mesh is shown a frame.
- Materials: `world_materials.gd` only, and they belong to `look/`. Models: `tools/kit/desert.py` (`tools/make_kit.sh desert`).
- Empty desert is the look. Before adding a thing, take one away. Rock stands in long cliffs along the contours, not in dots.
- No scenery above the road within 4.6 m of the centre line; a test holds it.
- Rock stands with its front at the foot of its slope, never half way up it, and no higher than the land behind it: otherwise it seems to hover (`_standing_wall`).
- What is seen near and what is solid are the same ground. After changing how it meets the road, run the tests on the solid ground: it once had a ditch nobody saw.
- Look at it: `tools/film.sh /abs/out.mp4 res://world/world_view.tscn --seed=3 --kind=canyon --seconds=20` (options at the top of `world_view.gd`; `--tour=/abs/folder` for every stretch), for several seeds, from the seat and from above. `world_drive.tscn` has the real truck and trailer drive it; run its `--check --careless` after changing slopes, bends or rock.
