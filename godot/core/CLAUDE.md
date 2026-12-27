# core: rules for Claude
The few things everything else stands on. Details: `docs/ARCHITECTURE.md` (Content, Building blocks, Settings and saves, Game flow).
- `App` (autoload) is a contract, not a place for work: it says where the game is and passes requests to `game/`. Keep it small.
- Only four autoloads exist: `App`, `Net`, `Audio`, `Settings`. Never add one; write a static function on a named class.
- A building block (`components/`) is added only when two systems need it. One job each, no knowledge of who uses it.
- A new kind of content is one line in `Content.KINDS` and a `Def` subclass in its own system's folder.
- `Save` writes versioned JSON. Changing saved data means a new version and an upgrade step, with a test.
- Check: `tools/test.sh --only=core,tests/`.
