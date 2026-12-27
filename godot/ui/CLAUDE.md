# ui: rules for Claude
The UI kit, the theme, the screens and the HUD. The rules are in `docs/ARCHITECTURE.md` (UI): read them before touching anything here.
- No screen makes its own controls or sets its own colours, fonts or sizes. If the kit lacks a part, add the part to `kit/`, then use it. `test_drift.gd` fails otherwise.
- The look changes in one place: `theme/sign_painter.tres` (`UiLook.STYLE`) and `theme/ui_look.gd`, then `tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd`. Never a second look beside it.
- Every screen works with mouse, keyboard and controller. The tests walk every screen with the keys.
- The HUD knows no game rules: `game/` tells it what to show. It redraws on change, never per frame; only the prompt beside a thing follows it. `hud/hud_sample.tscn` shows all of it at once, only for pictures.
- Words are never trusted to be short: a screen keeps its width, titles and messages wrap, names end in dots, long lists scroll. A new question, message or screen gets its longest case in `test_fit.gd`.
- Only the `ui_` actions are read here. The game's own buttons belong to the player.
- Text a player reads is `UiButton.words` or a label's `text`: the style may show it in capitals, so tests never compare a button's `text`.
- `paper_theme` is for the group photo; `chalk_theme`, for a board in the world, is used by nothing yet.
- Check: `tools/test.sh --only=ui`, and look at it with `tools/shot.sh`.
