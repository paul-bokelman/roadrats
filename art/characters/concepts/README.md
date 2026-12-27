# Character concepts
Six variants of one guy, as Python shapes in Blender. The game's guy is variant B; the others' clothes are what he can wear.
**`../cast` reads `guys.py` and `sdf.py`:** changing them changes the game's model at the next `tools/make_cast.sh`.
- `guys.py`: the six designs, their poses and colours. `sdf.py`: the modeller. `stage.py`: materials, light, camera. `build.py`: the jobs.
- `blender -b -P build.py -- hero|turn|colours|poses ACF` or `-- lineup`; add `--draft` for a quick look. `sheet.sh hero` puts the drafts side by side.
- Pictures go to `renders/`, which is not in the repository.
