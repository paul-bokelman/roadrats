# cast: rules for Claude
The one guy everybody plays, what he can wear, and the `Figure` that moves him. Details: `docs/ARCHITECTURE.md` (The cast).
- **His look is the owner's decision.** One body: no second one, no other guys. Players differ by a colour, a hat, a top and at most one extra, nothing more; the keepers at the stops too, in clothes of their own (`Outfit.KEEPERS`). The model is made: change `art/characters/cast`, run `tools/make_cast.sh`, never edit `guy.glb`.
- **`Figure` is the only door.** Other systems call what is in `figure.gd`; the rest (`FigureGait`, `FigureArms`, `FigureFingers`, `FigureFace`, `FigureFlop`, `FigureVeil`...) is its own business.
- He moves by code, not by clips. A foot on the ground goes back exactly as fast as he goes: never move it by a clock.
- Everything is seen from what he stands on, so a moving truck needs nothing special.
- `figure.tired` (0 to 1) is the only meter of a player's strength anybody gets: he pants (chest, shoulders, his whole height), hangs forward, his head hangs, his arms hang before him and shake, his hands shake on what they hold. It has to read from 10 m (`player_film.tscn --do=spent`). `breath(amount)` comes with every breath in, for the sound.
- The eyes stay small, blank and unimpressed. What is funny is the body and the mouth.
- His own eyes see the same arms as everybody else, only of finer mesh (`.._near`, made by the same script). No second model for first person.
- **His hands are on screen all game.** Change them in `art/characters/cast/hand.py`; look at the hand alone first (`blender -b -P look_hands.py -- /abs/out.png`), then in the game (`--do=poses`). A new pose: a line in `POSES`, its name in `GAME` and in `HandPoses.Pose`.
- Something new to wear: a mesh in `shapes.py` (named `Hat_x`, `Top_x`, `Extra_x`; an extra that lies over a top: `Extra_x_on_<top>` for each) and `wear/<id>.tres`. Under 12,000 triangles with everything on. Look at it with `--do=carry`, `bend` and `fall`: that is where cloth tears.
- Numbers: `figure_tuning.gd` (its values are the defaults; `figure_tuning.tres` holds only what differs).
- After a change: `tools/film.sh /abs/x.mp4 res://cast/viewer.tscn --do=walk --view=side` (and `run`, `fall`, `sit`, `hands`...; `--wear=red,polo,bum_bag` for one, `--row=top` for every top), look at it, then `tools/test.sh --only=cast`. Cost: `--do=cost`. Four on the moving truck: `cast/ride_film.tscn`.
- `figure.holds_on`: his hand is on a rail where he stands (HandsMotion sets it): he stands wide and low, as when what he rides on throws him about.
