# cast: rules for Claude
The six guys a player can be, and the `Figure` that moves them. Details: `docs/ARCHITECTURE.md` (The cast).
- **Their look is approved.** Shape, face, colour and clothes come from `art/characters/concepts`; never change them here. The models are made: change `art/characters/cast`, run `tools/make_cast.sh`, never edit a `.glb`.
- **`Figure` is the only door.** Other systems call what is in `figure.gd`; the rest (`FigureGait`, `FigureArms`, `FigureFace`, `FigureFlop`) is its own business.
- He moves by code, not by clips. A foot on the ground goes back exactly as fast as he goes: never move it by a clock.
- Everything is seen from what he stands on, so a moving truck needs nothing special.
- The face stays blank. What is funny is the body, and the one odd thing about each of them.
- One body: his own eyes see the same arms as everybody else. No second model for first person.
- Numbers: `figure_tuning.gd` (its values are the defaults; `figure_tuning.tres` holds only what differs). What differs per guy: `defs/<id>.tres`.
- After a change: `tools/film.sh /abs/x.mp4 res://cast/viewer.tscn --do=walk --view=side` (and `run`, `fall`, `sit`, `hands`...; `--guy=pete` for one), look at it, then `tools/test.sh --only=cast`. Cost: `--do=cost`.
