# cargo: rules for Claude
The marble statue, the ropes that hold it, and what joins them to a run. Details: `docs/ARCHITECTURE.md` (The statue and its ropes).
- `Statue` is a `Thing` (`things/defs/statue_body.tres`, heavy): riding, sliding, falling off, being dragged and carried are the shared systems'. Here is only what is its own: top-heavy, pieces that snap off, being heaved back up.
- `Lashing` holds any `LooseThing` on any `Ride` and knows nothing of statues. What is true of every roped load goes there.
- The host decides: what breaks, what a rope does, where the statue is. The others are told (`Net.tell_all`) and a newcomer hears it as it is.
- Rules don't live here: `Cargo` tells `Run` what happened.
- Numbers: `statue_tuning.tres`, `lashing_tuning.tres`. Models: `art/cargo` by script (`art/cargo/bring.sh`); never edit `models/`.
- Check: `tools/test.sh --only=cargo`, `tools/net_smoke.sh cargo` after any change to what two players share, films: `cargo/yard/statue_film.tscn` (views in its first lines), the ropes on the real road: `cargo/yard/road_trial.tscn`.
