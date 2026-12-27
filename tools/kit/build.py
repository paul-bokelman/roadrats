"""Builds the kit's models and their scenes: run by tools/make_kit.sh inside Blender. Names or groups may follow `--`."""
import importlib
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True

import bpy  # noqa: E402

import scenes  # noqa: E402
from look import PIECES, Model  # noqa: E402

# (every other .py file here is a group of pieces: tools/kit/<group>.py)
for file in sorted(HERE.glob("*.py")):
    if file.stem not in ("build", "brush", "look", "palette", "scenes"):
        importlib.import_module(file.stem)

GODOT = HERE.parent.parent / "godot"


def scene_path(name, options):
    return GODOT / "kit" / options["group"] / f"{name}.tscn"


def main():
    wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    unknown = [w for w in wanted if w not in PIECES and all(w != o["group"] for o in PIECES.values())]
    if unknown:
        sys.exit(f"no such piece or group: {', '.join(unknown)}")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, options in PIECES.items():
        if wanted and name not in wanted and options["group"] not in wanted:
            continue
        model = Model(name)
        options["build"](model)
        count = model.triangles()
        folder = GODOT / "kit/models" / options["group"]
        folder.mkdir(parents=True, exist_ok=True)
        model.save(folder / f"{name}.glb")
        scenes.import_settings(folder / f"{name}.glb.import", options["group"], name)
        if options["scene"]:
            path = scene_path(name, options)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(scenes.piece_scene(model, options))
        print(f"KIT {options['group']}/{name}: {count} triangles")


main()
