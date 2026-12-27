# The guys as game models
`tools/make_cast.sh [ABCDEF]` turns the approved shapes (`../concepts/guys.py`) into `godot/cast/models/<id>.glb`. A gary, B doug, C neil, D keith, E pete, F kevin.
- `rig.py`: arms held out, where the joints are, and which bone moves what.
- `build.py`: each part meshed finely, thinned out, put back onto its exact shape. `SKIN` and `COUNT` are the triangle budgets (8,000 to 12,000 a guy). Skin under clothes is left out.
- `glb.py`: writes the file. All bones are unturned at rest.

Three meshes: `Head` (with the skin of his trunk; hidden from his own eyes), `Body`, and `Lap`, the trunk as he sees it himself, looking down. `.cache/` can be deleted.
