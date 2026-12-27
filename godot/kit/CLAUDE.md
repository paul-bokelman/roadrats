# kit: rules for Claude
Shared models, materials and ready-made pieces. Details: `docs/ARCHITECTURE.md` (Models and the kit).
- Everything here except pieces that do something is GENERATED. Never edit a generated `.glb` or `.tscn`: change `tools/kit/<group>.py` and run `tools/make_kit.sh <name>`.
- Game code never builds a mesh. If something needs a shape, it is a kit piece. Exceptions are listed in `tests/test_boundaries.gd`; what is in `sets/` is drawn with `SetKit`.
- Colour comes from `tools/kit/palette.py` and the materials in `materials/`. No new material for one piece; no textures from photos; nothing black; no shine. Restyling the game happens in `materials/` only.
- A kit model is one mesh without a skeleton. What has parts that move is a scene made by hand from several models.
- What eyes go through and hands don't (glass, wire) is a body in the group `see_through` (`Kit.SEE_THROUGH`; `@piece(..., see_through=True)`).
- Sizes: metres, origin bottom centre, +Z front.
- The budget in `kit_budget.tres` is held by the tests. Raising a number needs a reason in your report.
- Check: `tools/check.sh --import`, `tools/test.sh --only=kit`, and look at it: `tools/shot.sh /abs/out.png res://kit/catalogue.tscn` (every piece).
