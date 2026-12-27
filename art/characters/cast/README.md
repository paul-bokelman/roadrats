# The guy as a game model
`tools/make_cast.sh` turns his shapes into `godot/cast/guy.glb`. He is variant B of `../concepts`, with the mouth taken round his face.
- `shapes.py`: his body and everything he can wear. The clothes are the other concepts', cut to him.
- `rig.py`: where the joints are, and which bone moves what.
- `build.py`: each part meshed finely, thinned out, put back onto its exact shape. `COUNT` is the triangle budget (under 12,000 with everything on). Skin that every top hides is left out.
- `glb.py`: writes the file. All bones are unturned at rest.

Meshes: `Head` (with the skin of his trunk) and `Face`, hidden from his own eyes; `Body`; `Bare`, his upper arms, only without sleeves; `Lap`, his trunk as he sees it himself; and one for each thing to wear. `six/` is the six first guys, resting in case they come back: what made them, and in `game/` their models and defs as they were in `godot/cast`. What moved their moustache, ears and so on is in the history (`git show d7f8ef1:godot/cast/figure_face.gd`).

Skin is white: the game gives it the player's colour. `.cache/` can be deleted.
