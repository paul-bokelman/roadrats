# ui: rules for Claude
The UI kit, the theme, the screens and the HUD. The rules are in `docs/UI.md`: read it before touching anything here.
- No screen makes its own controls or sets its own colours, fonts or sizes. If the kit lacks a part, add the part to `kit/`, then use it. `test_drift.gd` fails otherwise.
- The look is the sign painter (the owner's choice, December 2026): `docs/UI.md` says what that means. It changes in one place: `theme/sign_painter.tres` (`UiLook.STYLE`) and `theme/ui_look.gd`, then `tools/godot.sh --headless --path godot --script res://ui/theme/save_theme.gd`. Never a second look beside it.
- Neon was tried and rejected: it felt stuck on. No glow, no shine, no paper behind menus, no wear behind words.
- Movement stays subtle and clean: the owner found large camera moves and swinging boards too much.
- Every screen works with mouse, keyboard and controller. The tests walk every screen with the keys.
- The HUD knows no game rules: `game/` tells it what to show. It redraws on change, never per frame; only the prompt beside a thing follows it. `hud/hud_sample.tscn` shows all of it at once, only for pictures.
- Interface shown in the world (boards, the van's display) is a `WorldBoard` with `BoardButton`s, in `world/`. Never a second way. Its look is a finish of the kit, chalk or paper (`WorldBoard.finish`, `UiLook.CHALK` and `PAPER`), never set by the board's own code.
- Words are never trusted to be short: a screen keeps its width, titles and messages wrap, names end in dots, long lists scroll. A new question, message or screen gets its longest case in `test_fit.gd`, and is looked at with it.
- Only the `ui_` actions are read here. The game's own buttons belong to the player (`characters/`).
- Text a player reads is `UiButton.words` or a label's `text`: the style may show it in capitals, so tests never compare a button's `text`.
- Check: `tools/test.sh --only=ui`, and look at it: `tools/ui_lab.sh`, or a picture of a piece of it (`docs/UI.md`).
