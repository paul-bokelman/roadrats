# game: rules for Claude
Joins the systems into the game. Details: `docs/ARCHITECTURE.md` (Game flow; A run, joined up).
- `game.gd` decides what is next: the session, and going from place to place together. A run is `trip/`: one small script for each rule, set up by `TripPlace`.
- Only the host decides, through `Run`. Every machine builds the same place from the seed, with the same names; clients ask (`ask_...`), and the host checks who, whether he may and how near he is.
- A system never knows the game: the game listens to it and calls it. Never put a rule here: it goes into `rules/`. Never copy a system's work: when an interface is missing, ask for it there, and mark the bridge "(A bridge: ...)" in the script's head until it comes.
- What the rules say is shown on their signals, on every machine, never by comparing states each frame.
- **`trip/trip_joins.gd` is where other systems join a run**, and the one file here that their owners edit: own lines only, under the owner's name. What the place offers is in its header.
- Whatever hurts people goes through `TripPeople`; whatever can be used through `TripUses`.
- The statue is cargo's (`place.cargo`, `place.load_.rig`), the finds are finds' (`place.finds`), the day is the rules' (`run.day()`, shown by `TripDay`). Which stops a run has is `TripWay.chosen(seed)`: never count on a kind standing at a number, ask `place.way.stop_of(id)`.
- A thing far from the truck and the crew falls through ground that isn't solid yet: lay it out when somebody comes near (`TripLoot`).
- Numbers: `trip/trip_tuning.tres`. The rules' own: `rules/run_tuning.tres`.
- `empty_place.tscn` is for trying things out and for the tests; it isn't a level.
- Check: `tools/test.sh --only=trip,test_game`, then `tools/net_smoke.sh game`; after a change of numbers, or of what the road or the truck does, a whole run by script (`trip/playthrough`: it fetches the statue, ties ropes, refits parts, and counts where it hung); after a change you can see, the film.
