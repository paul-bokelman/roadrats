# finds: rules for Claude
The small places beside the road: wrecks, shacks and camps. Details: `docs/ARCHITECTURE.md` (Finds).
- A find is a model, a scene and a def, all three written by `tools/kit/finds*.py` (`@find(kind, title)`); `tools/make_kit.sh finds`. Never edit `places/*.tscn` or `kit/finds/`: change the script. A def (`defs/<id>.tres`) is written once and is yours after that.
- Tools shared by all three files live in `finds.py` (`post`, `tin_sheet`, `patch`, `crate`, `drum`, `tyre`, `scaled`, `solid_here`, `round_here`) beside `look.py`'s (`m.crooked`, `m.planks`, `m.tone`): use them, add to them, never write a second one in a finds file.
- It has no logic and nothing that runs. What lies there is laid on its `FindSpot`s by the run (`flow`), from the things' list; a find never names a thing.
- Each one is a joke or a story read at a glance, with a silhouette seen from the road at 60 m: one tall or odd shape, one strong colour. Crooked, leaning, patched. Before adding a prop, take one away.
- Inside 13 x 13 m (the ground is 14 x 14; what is stuck in the sand may go 1.5 m under it), +Z towards its track, the way in from +Z. Doorways 1.2 m or more, so a person carrying something gets through.
- Four to eight spots, at least one `high` where it is cheap (a roof, a tank, a wing); `heavy` only on the ground. A spot is the foot of the thing: put it on a surface that is solid. A spot for `two_hands` or `heavy` must have room for a plank (3 m) along its x: the script turns the mark, moves it on the sand, or makes it `small` and says so when it builds. The lantern is only a model: nothing solid.
- Cost: 9,000 triangles a piece and 14,000 a find, at most three pieces; small pieces are not drawn past 150 m and cast no shadow.
- Look at it: `tools/shot.sh /abs/out.png res://finds/stage.tscn --find=<id> --eye=x,y,z --look=x,y,z [--day=0.6] [--crew] [--lit]`; from the track at 60 m (`--eye=0,1.8,60 --fov=40`), on foot, inside; on the real land: `--desert=3 --place=0`.
