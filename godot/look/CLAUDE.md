# look: rules for Claude
The light, sky, haze, materials and colours of the whole game. What it should look like: `docs/ART.md`. How it works: `docs/ARCHITECTURE.md` (The look).
- **One look.** No system makes its own material, sky, sun or environment. If the library lacks something, add or change it here.
- `soft.gdshaderinc` draws and paints every thing, `sand`/`road`/`rock` the land, `sky` the sky, `dust` the specks in the light. A new surface is a `.tres` with other numbers, not a new shader.
- **The paint is the shader's.** Strokes, gradient, worn edges, chips and the painted highlight come from `textures/paint.png` and the material's numbers; a model brings shape and plain colour only. Whatever is added must fade out with distance and cost no more fetches: nothing may shimmer in a drive.
- Light colours are in the five moods only (`midday`, `golden`, `sunset`, `dusk`, `night`) and two waypoints, `late` (0.7, a peach sky) and `afterglow` (0.85): a straight blend from blue to orange or from orange to blue goes through mauve and pink, so bend the way with a mood, never in code. **Shade is judged by squinting:** the picture must read as an orange and gold desert with cool shadows, never a purple one; shade on sand is a dusky brown a few tones under the lit sand. Change one, then look at it and at the times half way to its neighbours (`--time=0.7`).
- A fill colour (`fill_above`) is what shade looks like on sand, and in the valley whole floors lie in shade: one with little green turns them pink. After changing one, look at the real road too (`res://world/world_view.tscn -- --tour=/abs/folder --at=300,1500 --evening=1`), not only the lab.
- The haze is the engine's depth fog: thick on purpose (ART.md). The rock and the sand must not depend on which way a face looks for anything but light, or walls are cut into tiles.
- The picture goes through a filmic tone mapper: 1.0 comes out as light grey. What must look white is brighter than 1 (sky, clouds, `glow`).
- The sky holds still. A `TIME` in its shader would redraw the fill light every frame. (The dust may use it: it lights nothing.)
- Night must stay light enough to walk by and dark enough that a lamp matters: judge it with the truck's headlight on.
- Vertex colours are sRGB; alpha 1 is plain, 0 an edge (things, rock) or gravel (sand). Blender's own `.glb` colours are linear: `dress.gd` handles it.
- `palette.gd` and `tools/kit/palette.py` hold the same numbers; a test compares them.
- `textures/` come from `tools/look/make_textures.py`, the lab's ground and road from `tools/look/lab_models.py`, its crooked examples from `tools/look/wonk_examples.py`. What else stands in the lab is the game's own models: never copies.
- After a change: the lab's tour (`-- --tour=/abs/folder`: every view at five times of day), once more with `--rendering-method mobile` and `--graphics=0`; a film with `--drive` (nothing may shimmer); `--costs`.
