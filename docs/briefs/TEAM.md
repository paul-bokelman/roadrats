# Working in this repository alongside other agents

Several agents build different systems here at the same time, in the same checkout. Read `CLAUDE.md`, `docs/CHARTER.md` and `docs/ARCHITECTURE.md` first.

- **Your folders are yours; everything else is somebody else's.** Don't edit another system's files. If you need something from one, use what it offers; if it's missing, say so in your report (or add the smallest possible thing and say exactly what).
- Shared files you may touch, a few lines only: `docs/ARCHITECTURE.md` (your own section and folder line), `godot/tests/test_boundaries.gd` and `test_conventions.gd` (your own lines), `godot/core/content/content.gd` (`KINDS`). Never `godot/project.godot`: tell the lead what you need in it.
- **Commit only your own paths**, often, locally: `git add <your paths>` then `git commit -m "..." -- <your paths>`. Never `git add -A`, never stash, reset, checkout or clean: you would destroy another agent's work. If git says the index is locked, wait a few seconds and retry. End messages with `Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>`. Never push.
- **Godot only through `tools/godot.sh`** (and the tools built on it). It allows four at once for everybody on this Mac, so don't hold one open and don't start several of your own at once.
- `tools/check.sh` and `tools/test.sh` see everybody's code. An error in a folder that isn't yours is not yours to fix: run your own part (`tools/test.sh --only=<folder>`), and mention the other error in your report. Before you finish, the whole `tools/test.sh` should pass or fail only for reasons that aren't yours.
- Godot 4.8 is newer than your training: check the docs (Context7 `/websites/godotengine_en_stable`) before an API you're unsure of. 120 physics steps a second: per-step constants use `delta`. Physics layers by name: `Layers` (`core/layers.gd`).
- **Look at what you make.** Anything visible is checked in pictures (`tools/shot.sh`) AND short films (`tools/film.sh`), looked at by you, and redone until it is good. The references are on the Loon board: `loon show "road rats refs: PEAK, RV There Yet? and friends"` (open the `file:` paths; pull frames from clips with ffmpeg). The art's gold standard is the game Dear Passengers; nothing is copied from any game.
- **Less is more** (charter). Build what your brief asks, well. No extra features, options or decoration.
- Sizes everybody shares (metres): a person is about 1.6 tall; the truck about 6.5 long and 2.4 wide, its wooden deck 2.3 x 3.8 with its top 1.1 above the ground and low rails 0.5 high; the cage 2.0 x 1.1 x 1.2; the tiger's body about 1.8 long. The truck's top speed is about 25 m/s. The whole world stays within 4,000 m of the origin, so nothing needs double precision.
- The owner's name and email stay out of every file. Never share anything outside this Mac.
- Your report: short and plain. What works and how you checked it (with numbers), what you could not check, what is missing or weak, what the next agent needs to know.

## The repository is public (since 2026-12-27)
Everything committed here can be read by anyone. Never commit: pictures, films, sound or text taken from other games or works (reference material stays in a folder named `refs/`, which git ignores, or outside the checkout); anyone's name, email or other personal details; keys or passwords; recordings whose licence does not allow sharing (every sound and track is listed in `audio/CREDITS.md`). Pushing is the lead's job, and only when the owner asks.
