# The guy as a game model
`tools/make_cast.sh` turns his shapes into `godot/cast/guy.glb`. He is variant B of `../concepts`, with the mouth taken round his face.
- `shapes.py`: his body and everything he can wear. The clothes are the other concepts', cut to him. **He is made by hand: nothing on him is the same on both sides.** `body` is the turned shape his skeleton was fitted to and never changes (every joint lies by it); `flesh` is that with his lumps on it (a gut that hangs to his right, a hump on his left shoulder, a chin, two rolls on his neck, ears that don't match), and everything he wears is cut to the flesh. A new lump: a line in `_lumps`; keep off his sides between knee and shoulder, where his arms hang, and off his face round the eyes, which slide over it.
- `paint.py`: what is painted into the vertices over each part's main colour: stubble, lips, cheeks, knuckles, nails, sweat, stains, a faded cap. His skin is painted in greys that lean warm or cool, because the game multiplies it with the player's colour. The brush strokes are the shader's. A change here meshes nothing again (half a minute); a change to a shape meshes everything (eight minutes). A painted mark smaller than the triangles under it needs a line in `fine`.
- `keepers.py`: what only the keepers at the stops wear; it becomes `keepers.glb` (`tools/make_cast.sh keepers`: only that).
- `hand.py`: his hand, its bones, its nails (little plates of their own, so they read from his own eyes) and every pose it takes (it also writes `godot/cast/hand_poses.tres`). `look_hands.py` draws it alone, large.
- `wrists.py`: a sweatband on his right wrist and a cheap watch on his left, so that from his own eyes a hand parts from its arm. Made ring by ring on his skin, in cloth, so they keep their own colours whatever colour he is.
- `look_guy.py`: the built model from four sides in three seconds, without the game (`blender -b -P look_guy.py -- /abs/out.png wear=Hat_bucket,Top_polo tint=#E4472F`; the keepers: `file=keepers`). For shape and paint while Godot is busy; the light and the finish are judged in the viewer.
- `rig.py`: where the joints are, and which bone moves what.
- `build.py`: each part meshed finely, thinned out, put back onto its exact shape. `COUNT` is the triangle budget (under 12,000 with everything on). Skin that every top hides is left out.
- `glb.py`: writes the file. All bones are unturned at rest.

Meshes: `Head` (with the skin of his trunk) and `Face`, hidden from his own eyes; `Body`; `Bare`, his upper arms, only without sleeves; `Lap`, his trunk as he sees it himself; one for each thing to wear; and `.._near`, the finer ones for his own eyes. `six/` is the six first guys, resting in case they come back: what made them, and in `game/` their models and defs as they were in `godot/cast`. What moved their moustache, ears and so on is in the history (`git show d7f8ef1:godot/cast/figure_face.gd`).

Skin is painted in greys under white: the game gives it the player's colour. `.cache/` can be deleted.

**What the game's code counts on, and so never moves:** every bone's place and name, the mesh names, his eyes at 1.135 m, where his palm touches things (`PALM_AT`), the length of every finger link and the size of its end (the poses touch things with them).
