# kit: rules for Claude
Shared models and ready-made pieces. Details: `docs/ARCHITECTURE.md` (Models and the kit).
- Everything here except pieces that do something is GENERATED. Never edit a generated `.glb` or `.tscn`: change `tools/kit/<group>.py` and run `tools/make_kit.sh <name>`.
- Game code never builds a mesh. If something needs a shape, it is a kit piece. Exceptions are listed in `tests/test_boundaries.gd`.
- Colour comes from `tools/kit/palette.py` and the materials in `look/materials/`. No new material for one piece. How things look: `docs/ART.md`.
- A kit model is one mesh without a skeleton. What has parts that move is a scene made by hand from several models.
- What eyes go through and hands don't (glass, wire) is a body in the group `see_through` (`Kit.SEE_THROUGH`; `@piece(..., see_through=True)`).
- Sizes: metres, origin bottom centre, +Z front.
- The budget in `kit_budget.tres` is held by the tests. Raising a number needs a reason in your report.
- The desert's pieces (`tools/kit/desert.py`): rock is `Crag` bands, `lump`s and `sweep`s, leaning and stepping in and out; cacti are `ribbed`; brush is round with twigs standing out of it (or it is taken for a stone); only plants are green; landmarks are `mark_*`. Its `piece` fits every solid shape inside its model by itself. See them beside a truck-sized box: `tools/shot.sh /abs/out.png res://kit/desert_show.tscn --only=mark_`. A new name goes into a list in `world/scenery_models.gd` before the plan may use it.
- Check: `tools/check.sh --import`, `tools/test.sh --only=kit`, and look at it: `tools/shot.sh /abs/out.png res://kit/catalogue.tscn` (every piece).
