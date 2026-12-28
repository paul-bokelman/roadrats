# menu: rules for Claude
The start menu as a place: the crew sits on the parked rig while the run waits (`StartMenu`), what everybody wears, and the end of a run: the buyer's receipt and the group photo. Details: `docs/ARCHITECTURE.md` (The menu, the outfit and the photo).
- It is part of the run's place (`game/trip/`), never a scene of its own: Play loads nothing.
- **The words are in the picture, not on it:** the name and the choices are painted on a sign that stands beside the rig (`UiWorldSign`, placed by `menu_tuning.tres`); the screen's buttons lie over its lines, unseen. The sign stays when the run begins.
- The people in it are `Figure`s, one for each player who is here. Their `Player`s stand ready, unseen. Nobody is made up to fill a place.
- On his own screen everybody has the nearest place; where he gets up to goes by slot and is the same for all.
- The screens are the UI kit's (`ui/screens/`); this folder only has the place, the camera and what the host decides.
- Numbers: `menu_tuning.tres`, seen from the truck. After another truck or another place to park: look at all four places and at where the sign stands.
- The sign is three kit models (`tools/kit/menu_sign.py`, then `tools/make_kit.sh start_sign_posts start_sign_name start_sign_card`); `UiWorldSign`'s numbers say where the nail, the board's paint and the cardboard are.
- Look at it: `menu_film.gd` (`--day=`, `--hud`, `--screen=`, `--play --teach`), `end_film.gd` (their options are at the top). Check: `tools/test.sh --only=menu`.
