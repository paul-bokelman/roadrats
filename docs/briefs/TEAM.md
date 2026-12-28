# Working in this repository alongside other agents

Several agents build different systems here at the same time, in the same checkout. Read `CLAUDE.md`, `docs/CHARTER.md` and `docs/ARCHITECTURE.md` first.

- **Your folders are yours; everything else is somebody else's.** Don't edit another system's files. If you need something from one, use what it offers; if it's missing, say so in your report (or add the smallest possible thing and say exactly what).
- Shared files you may touch, a few lines only: `docs/ARCHITECTURE.md` (your own section and folder line), `godot/tests/test_boundaries.gd` and `test_conventions.gd` (your own lines), `godot/core/content/content.gd` (`KINDS`). Never `godot/project.godot`: tell the lead what you need in it.
- **Commit only your own paths**, often, locally: `git add <your paths>` then `git commit -m "..." -- <your paths>`. Never `git add -A`, never stash, reset, checkout or clean: you would destroy another agent's work. If git says the index is locked, wait a few seconds and retry. End messages with `Co-Authored-By: Claude Fable 5.2 <noreply@anthropic.com>`. Never push.
- **Godot only through `tools/godot.sh`** (and the tools built on it). It allows nine at once for everybody on this Mac (three of them drawing pictures: films and shots), stops a run that hangs for three minutes (exit 124), and you run only your own tests (the lead runs the whole suite), so don't hold one open and don't start several of your own at once.
- `tools/check.sh` and `tools/test.sh` see everybody's code. An error in a folder that isn't yours is not yours to fix: run your own part (`tools/test.sh --only=<folder>`), and mention the other error in your report. Before you finish, the whole `tools/test.sh` should pass or fail only for reasons that aren't yours.
- Godot 4.8 is newer than your training: check the docs (Context7 `/websites/godotengine_en_stable`) before an API you're unsure of. 120 physics steps a second: per-step constants use `delta`. Physics layers by name: `Layers` (`core/layers.gd`).
- **Look at what you make.** Anything visible is checked in pictures (`tools/shot.sh`) AND short films (`tools/film.sh`), looked at by you, and redone until it is good. The references are on the Loon board: `loon show "road rats refs: PEAK, RV There Yet? and friends"` (open the `file:` paths; pull frames from clips with ffmpeg). The art's gold standard is the game Dear Passengers; nothing is copied from any game.
- **Less is more** (charter). Build what your brief asks, well. No extra features, options or decoration.
- Sizes everybody shares (metres): a person is about 1.6 tall; the truck is 8.0 long with the tailgate down and 2.6 wide, its wooden bed 2.36 x 4.6 with its top 1.1 above the ground and low rails 0.75 above the floor with two stepped openings a side (3.18 wide at the steps), the tailgate down as the way across to the trailer; the trailer's deck is 2.3 x 3.7 with its top at 1.0, and the whole rig is 12.7 long (all of it in `art/truck/README.md`; no code knows a size); the cage 2.0 x 1.1 x 1.2; the tiger's body about 1.8 long. The truck's top speed is about 25 m/s. The whole world stays within 4,000 m of the origin, so nothing needs double precision.
- The owner's name and email stay out of every file. Never share anything outside this Mac.
- Your report: short and plain. What works and how you checked it (with numbers), what you could not check, what is missing or weak, what the next agent needs to know.

## The repository is public (since 2026-12-27)
Everything committed here can be read by anyone. Never commit: pictures, films, sound or text taken from other games or works (reference material stays in a folder named `refs/`, which git ignores, or outside the checkout); anyone's name, email or other personal details; keys or passwords; recordings whose licence does not allow sharing (every sound and track is listed in `audio/CREDITS.md`). Pushing is the lead's job, and only when the owner asks.

## Keep the tree compiling (everybody's tests run on your half-saved work)
One checkout means a class you reference before it exists on disk and is imported breaks every other agent's run until you finish. So: write the new class file FIRST, run `tools/check.sh --import`, and only then reference it elsewhere; when renaming or splitting a class, do it in one go and run `tools/check.sh` straight after; never walk away (a long film, a long test) from a tree that doesn't compile. If your run fails with "Could not find type", "Nonexistent function ... in base 'GDScript'" or "Failed to compile depended scripts" in a folder that isn't yours, it is somebody's edit in flight: wait a minute and run again before reporting it.

## Two-copy checks (`tools/net_smoke.sh`)
The copies one run starts count as the same build whatever anybody saves or commits meanwhile, a run whose copy is refused or that goes far over its time is stopped, and at most four such runs go at once (each needs a slot per copy). A private clone is no longer needed for them.

## Test what you changed, once
Every Godot run is logged, and the lead's health check shows what was run how often. A slot is shared by twelve agents: a run that proves nothing new takes it from someone who needs it. This is not less testing: every change is still proved; it is no run twice and no run wider than the change.
- **Your own tests only, and the narrowest that covers the change:** `tools/test.sh --only=<your folder>` (or one file: `--only=truck/test_trailer.gd`). While you iterate on one thing, run that file; run your folder once before you commit.
- **The whole suite (`tools/test.sh` with no `--only`) is the lead's**, run once at a milestone. Don't run it, and don't run other folders' tests "to be sure": their owners do.
- **Nothing twice without a change.** A check that passed is passed until you change what it covers. Don't rerun it before a report, and don't run the same thing on three seeds or three times in parallel unless the seeds are the point (and then once, at the end of a round).
- **Two-copy checks (`tools/net_smoke.sh <case>`)** only for your own case and only after a change to what two players share; once per round, not after every edit.
- **Whole drives (`game/trip/playthrough`)** are `flow`'s. If your part must be seen in a whole drive, run ONE seed once after joining it; `flow` runs the three seeds.
- **A flaky check** (passes sometimes) is written down with what you saw and parked for the end of your round; never looped on.
- **Films and pictures** only when what they show has changed, as short as shows it (under 20 seconds), at 1280x720 unless the size is the point.
- **`tools/check.sh`** (seconds) before every commit; `--import` only after adding or renaming a class or an asset.

## Files everybody edits
`docs/ARCHITECTURE.md`, `godot/tests/test_boundaries.gd`, `godot/tests/test_conventions.gd`, `tools/net_smoke.sh`, `godot/game/trip/trip_joins.gd`: several agents add lines to these. So that nobody's lines sit there uncommitted and get swept into somebody else's commit (or tempt anyone to `git reset`, which stays forbidden):
- Edit such a file and commit it **in the same minute**: `git commit <that file> -m "..."`. Never leave it changed while you work on something else.
- Only write lines there that are true and finished now (they compile, the thing they name exists and is committed).
- If the file already has someone else's uncommitted lines when you commit, commit them along: by this rule they are finished. Say so in one line to the lead.
- **The scripts in `tools/`** are read whole before they run (their body sits in `{ ... }`), so editing one no longer breaks runs under way. Keep that brace block when you add a line (a smoke case, a flag), and still commit the file in the same minute.
