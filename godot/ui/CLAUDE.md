# ui: rules for Claude
The UI kit, the theme, the screens and the HUD. The rules are in `docs/ARCHITECTURE.md` (UI): read them before touching anything here.
- **The look is the glove box:** map paper, masking tape, a marker, a pen, a highlighter, a red grease pencil. Nothing square, nothing evenly spaced, and it moves like paper. A new part is another thing that could lie in a truck, never a box of chrome. The owner's taste: the Loon board `ratz ui refs: PEAK and friends` (what he kept and wrote); nothing of another game's is copied.
- No screen makes its own controls or sets its own colours, fonts or sizes. If the kit lacks a part, add the part to `kit/`, then use it. `test_drift.gd` fails otherwise.
- The look changes in one place: `theme/glove_box.tres` (`UiLook.STYLE`), `theme/ui_look.gd` and the shapes in `theme/paint_box.gd`, then `tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd`. Never a second look beside it.
- Fonts are OFL only (the repository is public), in `theme/fonts/` with their licence beside them and a line in the credits screen.
- Every screen works with mouse, keyboard and controller. The tests walk every screen with the keys.
- **The HUD shows almost nothing** and never a meter: gas is on the dash, strength is in the body. It knows no game rules: `game/` tells it what to show. It redraws on change, never per frame; only the prompt beside a thing follows it. `hud/hud_sample.tscn` shows all of it at once, only for pictures (`--ground=sand|sky|night`: look at it over both).
- Words are never trusted to be short: a screen keeps its width, titles and messages wrap, names end in dots, long lists scroll. A new question, message or screen gets its longest case in `test_fit.gd`.
- Only the `ui_` actions are read here. The game's own buttons belong to the player.
- Text a player reads is `UiButton.words` or a label's `text`: the style may show it in capitals, so tests never compare a button's `text`.
- Sounds by id through `Audio`: `ui_move`, `ui_select`, `ui_tick`, `ui_back`, `ui_open`, `ui_close`.
- The crosshair says what it can by its shape (dot, ring, open hand, fist: `Hud.set_aim`); a word is for what a shape cannot say.
- Check: `tools/test.sh --only=ui`, and look at it. Every screen, the HUD on sand and at night, the loading cover and the sign, in one run of Godot: `tools/shot.sh /abs/folder/none.png res://ui/ui_sheet.tscn --to=/abs/folder --frames=100000` (a PNG each in the folder).
