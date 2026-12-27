# game: rules for Claude
Joins the systems into the game. Details: `docs/ARCHITECTURE.md` (Game flow).
- Only the bare flow is here: the session, and going from place to place together. The real flow grows in this folder, a file per job; `game.gd` stays the one that decides what is next.
- Only the host decides. Every machine builds the same place from what the host sent, with the same names.
- A system never knows the game: the game listens to it and calls it.
- `empty_place.tscn` is for trying things out and for the tests; it isn't a level.
- Check: `tools/test.sh --only=game`, then `tools/net_smoke.sh 2`.
