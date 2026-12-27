# look: rules for Claude
The light, sky, haze, materials and colours of the whole game. What it should look like: `docs/ART.md`. How it works: `docs/ARCHITECTURE.md` (The look).
- **One look.** No system makes its own material, sky, sun or environment. If the library lacks something, add or change it here.
- `soft.gdshader` draws every thing, `sand`/`road`/`rock` the land, `sky` the sky. A new surface is a `.tres` with other numbers, not a new shader.
- Light colours are in `midday.tres` and `golden.tres` only. Change both, and look half way too (`--evening=0.5`).
- The picture goes through a filmic tone mapper: 1.0 comes out as light grey. What must look white is brighter than 1 (sky, clouds, `glow`).
- The sky holds still. A `TIME` in its shader would redraw the fill light every frame.
- Vertex colours are sRGB; alpha 1 is plain, 0 worn (things, rock) or gritty (sand). Blender's own `.glb` colours are linear: `dress.gd` handles it.
- `palette.gd` and `tools/kit/palette.py` hold the same numbers; a test compares them.
- `textures/` come from `tools/look/make_textures.py`, the lab's stand-ins from `tools/look/lab_models.py`. `lab_models/real_*.glb` are copies from `art/`: copy again, never edit.
- After a change: pictures of the lab at midday and golden hour, from near and far, on Low and Medium; a film with `--drive` (nothing may shimmer); `--costs`.
