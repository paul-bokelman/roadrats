# tiger

The tiger, its cage and the straps. How it works: "The tiger and its cage" in `docs/ARCHITECTURE.md`. Rules that keep it whole:

- **The rules decide what is true** (`RunTiger`: hunger, door, latch, straps, in or out). `Cargo` carries it both ways; nothing else here talks to `Run`. Which of the straps is undone is the cage's (`choose`); the rules only count.
- **The host decides, everybody animates.** What is sent is small: where it is on what, how it goes, what it watches, which act and for how long. Legs, head, tail and face are worked out on each machine (`TigerBody`), so never send or decide a pose.
- **No clips.** An act is a function of time in `TigerActs` that starts and ends at rest. It only adds to the pose (`TigerPose`); paws stand where they stand (`TigerGait`) unless an act holds them.
- **Always warn first:** ears and growl before a lunge, blows on the door before it breaks out, a crouch before a pounce. Whoever watches it can always get away.
- **It never leaves the rig by itself.** It finds where it can stand by feeling the still copies (`TigerGround`), so a new truck or trailer needs nothing from here. It moves only through `TigerMoves`.
- **In the cage it stays behind the bars:** `TigerBody.room` presses head, chest and hips inside. Standing paws stay in too (`TigerGait.room`); only a paw that reaches out and the tail go through.
- The models come from `art/tiger` by `art/tiger/bring.sh`; parts are found by name (its README has the list). Numbers: `tiger_tuning`, `cage_tuning`.
- Look at it after every change: `viewer.tscn` (all of it), `yard/body_viewer.tscn` (one movement on flat ground), with `tools/film.sh`. Online: `tools/net_smoke.sh tiger`.
- **Meat is a `Thing`** of the kind `meat`, a blow goes through `Hits`, a sound is played by `audio/` from `Tiger.acts` and the run: nothing of these is made here. Only the cage's own knocks are heard from here (`Audio.knock`, on every machine).
- **Sliding off is slow on purpose:** friends must see the loose cage creep in time to shout. After a change to `cage_tuning` or to the trailer, try `yard/road_trial.tscn` (`--at=climb|wash|flat --straps=0 --view=bed`): 5 to 10 seconds until it is off.
- **Nobody is safe by standing somewhere** (`test_reach.gd`), and nobody sees the tiger from the inside (`TigerSight`).
