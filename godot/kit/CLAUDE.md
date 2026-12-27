# kit: rules for Claude
Shared models, materials and ready-made pieces. Details: `docs/ARCHITECTURE.md` (Models and the kit).
- Everything here except doors, lamps, windows and switches is GENERATED. Never edit a generated `.glb` or `.tscn`: change `tools/kit/<group>.py` and run `tools/make_kit.sh <name>`.
- Game code never builds a mesh. If something needs a shape, it is a kit piece. The exceptions: an NPC's cone and a board's page (listed in `tests/test_boundaries.gd`), and what is drawn with `SetKit`: the sets, the van, the hideout's boards and loose things.
- Colour comes from `tools/kit/palette.py` and the materials in `materials/`. No new material for one piece; no textures from photos; nothing black; no shine. Restyling the game happens in `materials/` only.
- What guards should see through (glass, wire) is a body in the group `see_through` (`Kit.SEE_THROUGH`; `@piece(..., see_through=True)`), apart from what they shouldn't: a window's glass is its own body.
- Effects that aren't pieces (glass flying) are scenes in `effects/`.
- Sizes: metres, origin bottom centre, +Z front, walls 2 x 3 x 0.2 m, floors in 2 m tiles.
- The budget in `kit_budget.tres` is held by the tests. Raising a number needs a reason in your report.
- Check: `tools/check.sh --import`, `tools/test.sh --only=kit`, and look at it: `tools/shot.sh /abs/out.png res://kit/catalogue.tscn` (every piece) or `catalogue_loot.tscn` (the loot); both are only for pictures.
