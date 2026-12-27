# Road Rats: notes for Claude

First-person co-op game for 1 to 4 players online, in Godot (PC/Steam): an old open-back truck, a desert, a caged tiger to deliver. The name is a working title; the characters are generic people.

## Read first: `docs/`
- `CHARTER.md`: what the game is. It wins over everything else.
- `ARCHITECTURE.md`: how the code is organised, the conventions, the shared systems, the tools. **Follow it; when you change how a system works, update its section.**
- Each fact lives in one document. Keep them short. Don't change a decision in them without asking.

## Where the foundation came from
Copied in December 2026 from another game of the same owner (`~/code/ratz`, **read-only from here**) and trimmed. Read it for how a thing was solved; never bring over its characters, places, names or look.

## How to work
1. **Before changing a system**, read its section in `ARCHITECTURE.md` and the `CLAUDE.md` in its folder.
2. **Use what exists.** If a shared system can't do what you need, improve it; never build a second one beside it.
3. **Put things where they belong:** numbers in a `*_tuning.tres`, content in a `Def` file, models in the kit, UI from the UI kit, sound through `Audio`, messages through `Net`.
4. **Online and fast from the start:** the host decides and clients ask; nothing runs every frame that can run on an event.
5. **Done means:** `tools/check.sh` is clean; the tests of what you touched pass, then the whole `tools/test.sh`; anything two players share passes `tools/net_smoke.sh 2`; **anything that can be seen was looked at, in pictures (`tools/shot.sh`) and on film (`tools/film.sh`)**; the docs you made untrue are fixed. Say plainly what you could not check (feel, Steam, another computer).
6. `godot/tests/test_conventions.gd` and `test_boundaries.gd` fail when code drifts from these rules. Fix the code, not the test; when a new rule can be checked by a machine, add it there. Three lists in them name what waits for the player and the game flow (`UNREAD`, `UNLISTENED`, `UNPLAYED_SOUNDS`): take entries off as they are used.

## Rules
- Original content only. Don't reuse another game's names, content or look.
- The owner's name and email stay out of every file.

## Godot (`godot/`)
- Godot 4.8, GDScript, Jolt physics, 120 physics steps a second: write per-step constants with `delta`. 4.8 is newer than Claude's training: check the docs before using an API you're unsure of.
- **Always start Godot through `tools/godot.sh`**, never `godot` itself: it runs in the background without taking the keyboard, at most seven at once (three of them drawing pictures) **together with the other game on this Mac** (the Mac crashed at 8-10). Only the game for a person to play is started with `godot`.
- Player files (`user://`): tests, checks and pictures never touch them.
- Commit locally as you reach working states (a net test needs a commit). Never push or add a remote unless asked.
