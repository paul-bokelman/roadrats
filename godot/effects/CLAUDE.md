# effects: rules for Claude
What beer and the pills do to a player. Details: `docs/ARCHITECTURE.md` (Beer and pills).
- **The test of an effect:** funny for him, funny and readable for his friends, and it changes how the run goes. A filter over the screen is none. The six pills are the charter's: a new one is its owner's decision.
- The rules (`rules/`) decide who has what and until when. Here nothing is decided that another machine has to know: what happens when follows from `effects.now()`, `last()` and `chance()`, the same everywhere. Never `randf()`.
- Only `steer()` may move him or knock him down, and only through `Player.fall` and the intent: his own machine does that. What only the host may do (`set_size`, `lift`, `move_to`, the tiger) an effect asks for in `step()`, behind `Net.is_host()`, once.
- A new effect: a file in `kinds/`, a `PillDef` in `defs/`, its id in `RunTuning.pills`. It adds to `Bends`; it never touches the camera, the body or a bus itself.
- Numbers: `effects_tuning.gd` (its values are the defaults; the `.tres` holds only what differs).
- Comfort: nothing flickers. What moves the camera goes through `Bends.View`, so "less wobble" can take it out; the trouble with his hands stays.
- The screen effect stays crisp: two pictures, no blur (`docs/ART.md`).
- After a change: film it from both sides, `tools/film.sh /abs/x.mp4 res://effects/lab.tscn --do=beer --since=20 --where=deck --seen=friend` (see `lab.gd`), look at it, then `tools/test.sh --only=effects` and `tools/net_smoke.sh effects`.
- Voices in films and samples (`docs/pictures/effects/`) come from the public-domain LibriVox readings in `audio/CREDITS.md`, passed with `--speech=`. Never the Mac's own voice: the repository is public.
- A pill in a real run, through a friend's eyes on the moving truck: `effects/run_film.tscn` (`--do=small|float|places`). The lab's friend is a copy that never sits, so for the cab it shows the driver himself.
- Dust is `DustPuff` (`events/`), a thump is `Audio.knock`, poses are `cast`'s: ask, don't make a second.
