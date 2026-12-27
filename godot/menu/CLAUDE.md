# menu: rules for Claude
The start menu as a place: the crew sits on the parked rig at Scenic View while the run waits (`StartMenu`), what everybody wears, and the group photo at the end. Details: `docs/ARCHITECTURE.md` (The menu, the outfit and the photo).
- It is part of the run's place (`game/trip/`), never a scene of its own: Play loads nothing.
- The people in it are `Figure`s, one for each player who is here. Their `Player`s stand ready, unseen. Nobody is made up to fill a place.
- On his own screen everybody has the nearest place, beside the cage; where he gets up to goes by slot and is the same for all.
- The words are screens of the UI kit (`ui/screens/`); this folder only has the place, the camera and what the host decides.
- Numbers: `menu_tuning.tres`, seen from the truck. After another truck: look at all four places.
- Look at it: `menu_film.gd` (its options are at the top). Check: `tools/test.sh --only=menu`.
