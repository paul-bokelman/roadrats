# tests: rules for Claude
What runs the tests, and the tests that watch over the whole project. Details: `docs/ARCHITECTURE.md` (Tests and tools).
- A feature's tests sit next to its code. Here are only the runner, the rules (`test_conventions.gd`, `test_boundaries.gd`), and what takes pictures and films (`shot.gd`).
- A failing rule means the code drifted: fix the code. An exception needs its reason beside it.
- `UNREAD`, `UNLISTENED` and `UNPLAYED_SOUNDS` list what waits for the player and the game flow. They only get shorter.
- Helpers many tests need (a player, a truck) go in `test_suite.gd`; new global state is put back in `clean_slate.gd`.
