"""Worked examples of the perfectly imperfect style (docs/ART.md), built with the kit's own tools and shown in the look lab:
  blender -b --factory-startup -P tools/look/wonk_examples.py
Each `straight_*` is how a piece was made before; the one after it is the same piece made crooked. Copy the pattern."""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/kit"))
sys.dont_write_bytecode = True
import bpy  # noqa: E402

from look import Model  # noqa: E402
from palette import *  # noqa: E402, F403

OUT = ROOT / "godot/look/lab_models"
IMPORT = '[remap]\n\nimporter="scene"\nimporter_version=1\ntype="PackedScene"\n\n[deps]\n\nsource_file="res://look/lab_models/{name}.glb"\n\n[params]\n\nmeshes/ensure_tangents=false\nmeshes/generate_lods=false\nanimation/import=false\nimport_script/path="res://kit/models/import_model.gd"\n'
RUST = (0.68, 0.36, 0.24)
TIN = (0.66, 0.70, 0.72)


def straight_post(m):
    m.box((0.22, 0.95, 0.20), (0, 0, 0), WOOD, "wood", bevel=0.025)
    m.box((0.23, 0.34, 0.21), (0, 0.95, 0), CREAM, "paint", bevel=0.03)


def post(m):
    """The same post: fat at the foot, leaning, bent, its painted head slipped a little. One `crooked` holds both parts together."""
    with m.crooked((0.3, 1.3, 0.3), lean=(5, -3), bend=(0.04, 0.02), taper=0.72, twist=8):
        m.box((0.30, 0.95, 0.27), (0, 0, 0), WOOD, "wood", bevel=0.03)
        m.box((0.32, 0.36, 0.29), (0.01, 0.93, 0), CREAM, "paint", bevel=0.035, rot=(0, 0, 3))


def straight_sign(m):
    m.box((0.09, 2.3, 0.07), (0, 0, 0), STEEL)
    m.extrude([(0, 1.25), (0.6, 1.85), (0, 2.45), (-0.6, 1.85)], 0.04, (0, 0, 0.06), YELLOW, bevel=0.012)


def sign(m):
    """A thick wooden post that leans and bends; the diamond hangs off one nail, turned and tipped; a patch where it was hit."""
    m.box((0.16, 2.4, 0.14), (0, 0, 0), WOOD_DARK, "wood", bevel=0.025, lean=(-4, 2), bend=(0.07, 0), taper=0.7)
    with m.moved((-0.10, 1.95, 0.12), (4, 0, -17)):          # (the nail is the origin: everything hangs from it)
        with m.dented((0.25, -0.3, 0), 0.4, 0.06):
            m.extrude([(0, -0.72), (0.68, 0), (0, 0.66), (-0.62, -0.04)], 0.05, (0, 0, 0), YELLOW, bevel=0.016)
        m.cyl(0.035, 0.03, (0, 0.42, 0.04), CAGE, "steel", sides=6, lie="z", bevel=0.008)
        m.patch(0.3, 0.2, (-0.2, -0.22, 0.03), TIN)


def straight_shack(m):
    m.box((2.6, 2.2, 0.12), (0, 0, 1.0), WOOD, "wood")
    for x in (-1.3, 1.3):
        m.box((0.12, 2.2, 2.0), (x, 0, 0), WOOD, "wood")
    m.box((3.0, 0.08, 2.5), (0, 2.2, 0), TIN, "steel")


def shack(m):
    """Plank walls with uneven tops and a board missing, mends in two colours, a tin roof that sags: and the whole of it leans as
    one thing, because everything is built inside one `crooked`."""
    with m.crooked((2.8, 2.5, 2.2), lean=(6, -3), twist=4, taper=0.93):
        m.planks((2.7, 2.2, 0.08), (0, 0, 1.0), WOOD, run="y", skip=0.1, uneven=0.09)
        m.planks((2.0, 2.15, 0.08), (-1.32, 0, 0), WOOD_DARK, rot=(0, -90, 0), run="x", count=7)
        m.planks((2.0, 2.2, 0.08), (1.32, 0, 0), WOOD, rot=(0, 90, 0), run="y", uneven=0.09)
        for x, z in ((-1.32, 1.0), (1.32, 1.0), (-1.32, -1.0), (1.32, -1.0)):
            m.box((0.2, m.uneven(2.35, 0.07), 0.2), (x, 0, z), WOOD_DARK, "wood", wonk=1.0)
        m.patch(0.8, 0.55, (0.5, 1.25, 1.07), TIN, "steel")
        m.patch(0.5, 0.65, (-0.75, 0.6, 1.07), MINT)
        with m.moved((0, 2.22, 0), (7, 0, -4)):
            for k, x in enumerate((-1.3, -0.45, 0.45, 1.3)):      # (sheets of tin, each a little off, sagging between the walls)
                m.box((0.95, 0.06, m.uneven(3.0, 0.06)), (x, 0.04 * (k % 2), m.stray(0.1)), m.tone(RUST if k == 2 else TIN, 0.06), "steel", rot=(0, m.stray(3), 0), sag=0.16, bevel=0.015)


def straight_drum(m):
    m.cyl(0.3, 0.9, (0, 0, 0), ORANGE)


def drum(m):
    """Fatter in the middle, knocked in on one side, patched on the other, standing a little off level."""
    with m.dented((0.1, 0.5, 0.32), 0.3, 0.07):
        m.lathe([(0.27, 0), (0.31, 0.04), (0.33, 0.45), (0.31, 0.86), (0.27, 0.9)], (0, 0, 0), ORANGE, sides=14, bevel=0.02, lean=(3, 2))
    for y in (0.3, 0.62):
        m.lathe([(0.335, 0), (0.345, 0.02), (0.335, 0.04)], (0.016 * y / 0.3, y, 0.01 * y / 0.3), m.tone(ORANGE, 0.1), sides=14, rot=(2, 0, 2))
    m.patch(0.22, 0.18, (-0.335, 0.5, 0), CREAM, rot=(0, -90, 0))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for build in (straight_post, post, straight_sign, sign, straight_shack, shack, straight_drum, drum):
        m = Model(f"wonk_{build.__name__}")
        build(m)
        count = m.triangles()
        m.save(OUT / f"{m.name}.glb")
        if not (OUT / f"{m.name}.glb.import").exists():
            (OUT / f"{m.name}.glb.import").write_text(IMPORT.format(name=m.name))
        print(f"WONK {m.name}: {count} triangles")


main()
