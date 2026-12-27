# sets: rules for Claude
A set is a place or a thing drawn by hand in code: geometry, paint, light and what moves. No game rules. There are none yet, only what they are drawn with.
- **`kit/`**: `SetKit` (shapes and marks), its shaders, its lettering. The code conventions don't apply to `sets/` (`tests/source_files.gd` skips it); its style does: chunky, soft-edged, a bit wonky; flat tones, worn edges; nothing painted black (darks are plum), nothing shiny.
- Vertex colour alpha carries material and wear, UV and UV2 carry metres: build with `SetKit`, never by hand.
- `SetKit`'s dice are thrown in order: a shape added in the middle of a part shifts the wobble of everything after it. Add at the end of a part, or make a new part.
- `solid_to` sends a part's shapes to a bucket of its own, and `use()` says what that bucket is drawn with. `block()` is a cheap box for far things.
- The Basic renderer lights a mesh with eight lamps of a kind at most: keep their reach short, and set `cell` so a big set is several meshes.
- `gfx.gd` turns a set's glow, ambient shadow and lamp shadows on and off with the graphics level.
- A set plays no sound: it says what happens (a signal) and the game plays it.
- Check: `tools/test.sh --only=set_kit`, and look at it: `tools/shot.sh`, `tools/film.sh`.
