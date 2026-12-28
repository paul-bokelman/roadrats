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
    """The same post: much fatter at the foot, leaning, bent, its painted head too big and slipped. One `crooked` holds both
    parts together."""
    with m.crooked((0.34, 1.3, 0.32), lean=(9, -4), bend=(0.07, 0.03), taper=0.58, twist=12, swell=0.12):
        m.box((0.36, 0.95, 0.32), (0, 0, 0), WOOD, "wood", bevel=0.035)
        m.box((0.44, 0.38, 0.40), (0.02, 0.92, 0), CREAM, "paint", bevel=0.04, rot=(0, 0, 5))


def straight_sign(m):
    m.box((0.09, 2.3, 0.07), (0, 0, 0), STEEL)
    m.extrude([(0, 1.25), (0.6, 1.85), (0, 2.45), (-0.6, 1.85)], 0.04, (0, 0, 0.06), YELLOW, bevel=0.012)


def sign(m):
    """A thick wooden post that leans and bends; the diamond is bigger than it should be, lopsided, hangs off one nail, turned
    and tipped; a patch where it was hit."""
    m.box((0.2, 2.4, 0.17), (0, 0, 0), WOOD_DARK, "wood", bevel=0.03, lean=(-8, 3), bend=(0.14, 0.02), taper=0.6)
    with m.moved((-0.2, 1.95, 0.13), (6, 0, -24)):          # (the nail is the origin: everything hangs from it)
        with m.dented((0.3, -0.3, 0), 0.5, 0.1):
            m.extrude([(0.04, -0.86), (0.78, 0.06), (-0.04, 0.72), (-0.66, -0.1)], 0.06, (0, 0, 0), YELLOW, bevel=0.02)
        m.cyl(0.045, 0.03, (0, 0.44, 0.05), CAGE, "steel", sides=6, lie="z", bevel=0.01)
        m.patch(0.36, 0.24, (-0.2, -0.26, 0.035), TIN)


def straight_shack(m):
    m.box((2.6, 2.2, 0.12), (0, 0, 1.0), WOOD, "wood")
    for x in (-1.3, 1.3):
        m.box((0.12, 2.2, 2.0), (x, 0, 0), WOOD, "wood")
    m.box((3.0, 0.08, 2.5), (0, 2.2, 0), TIN, "steel")


def timid_shack(m):
    """NOT THIS LITTLE. Crooked by numbers too small to see from the road: it reads as a box that is slightly out of true."""
    with m.crooked((2.8, 2.5, 2.2), lean=(2.5, -1.5), twist=2, taper=0.97):
        m.planks((2.7, 2.2, 0.08), (0, 0, 1.0), WOOD, run="y", uneven=0.04, wonk=0.4)
        m.planks((2.0, 2.15, 0.08), (-1.32, 0, 0), WOOD_DARK, rot=(0, -90, 0), run="x", count=7, uneven=0.03, wonk=0.4)
        m.planks((2.0, 2.2, 0.08), (1.32, 0, 0), WOOD, rot=(0, 90, 0), run="y", uneven=0.04, wonk=0.4)
        for x, z in ((-1.32, 1.0), (1.32, 1.0), (-1.32, -1.0), (1.32, -1.0)):
            m.box((0.2, m.uneven(2.35, 0.04), 0.2), (x, 0, z), WOOD_DARK, "wood")
        m.patch(0.6, 0.45, (0.5, 1.25, 1.07), TIN, "steel")
        with m.moved((0, 2.22, 0), (5, 0, -2)):
            for k, x in enumerate((-1.3, -0.45, 0.45, 1.3)):
                m.box((0.95, 0.06, 3.0), (x, 0.04 * (k % 2), 0), m.tone(TIN, 0.04), "steel", sag=0.05, bevel=0.015)


def shack(m):
    """Plank walls with ragged tops and a board missing, mends in two colours, corner posts as fat as a leg, a tin roof with a
    real swayback that overhangs too far: and the whole of it leans, twists and is wider at the top than at the foot, because
    everything is built inside one `crooked`."""
    with m.crooked((2.8, 2.5, 2.2), lean=(6, -3), twist=6, taper=1.18, along="y"):
        m.planks((2.7, 2.2, 0.09), (0, 0, 1.0), WOOD, run="y", skip=0.07, uneven=0.14, gap=0.008)
        m.planks((2.0, 2.15, 0.09), (-1.32, 0, 0), WOOD_DARK, rot=(0, -90, 0), run="x", count=6, uneven=0.08, gap=0.008)
        m.planks((2.0, 2.2, 0.09), (1.32, 0, 0), WOOD, rot=(0, 90, 0), run="y", uneven=0.14, gap=0.008)
        for x, z in ((-1.34, 1.02), (1.34, 1.02), (-1.34, -1.0), (1.34, -1.0)):
            m.box((0.3, m.uneven(2.45, 0.08), 0.3), (x, 0, z), WOOD_DARK, "wood", bevel=0.05, taper=0.68, lean=(m.stray(2), m.stray(2)))
        m.patch(0.95, 0.7, (0.45, 1.3, 1.09), TIN, "steel")
        m.patch(0.6, 0.8, (-0.75, 0.6, 1.09), MINT)
        with m.moved((0.05, 2.48, 0.15), (9, 0, -3)):
            with m.crooked((3.9, 0.1, 3.4), sag=0.42):            # (the roof sags as one thing: a swayback from end to end)
                for k, x in enumerate((-1.42, -0.48, 0.48, 1.42)):    # (sheets of tin, each a little off, lapping the next)
                    m.box((m.uneven(1.08, 0.1), 0.08, m.uneven(3.3, 0.08)), (x, 0.06 * (k % 2), m.stray(0.15)), m.tone(RUST if k == 2 else TIN, 0.08), "steel", rot=(0, m.stray(4), 0), bevel=0.025)


def straight_drum(m):
    m.cyl(0.3, 0.9, (0, 0, 0), ORANGE)


def drum(m):
    """A fat belly, knocked in deep on one side, patched on the other, standing well off level, its hoops slipped."""
    with m.dented((0.1, 0.5, 0.34), 0.38, 0.13):
        m.lathe([(0.25, 0), (0.31, 0.05), (0.37, 0.42), (0.33, 0.84), (0.26, 0.9)], (0, 0, 0), ORANGE, sides=14, bevel=0.025, lean=(7, 4))
    for y in (0.28, 0.64):
        m.lathe([(0.365, 0), (0.38, 0.025), (0.365, 0.05)], (0.037 * y / 0.3, y, 0.02 * y / 0.3), m.tone(ORANGE, 0.12), sides=14, rot=(5, 0, 6 - 20 * (y - 0.28)))
    m.patch(0.28, 0.22, (-0.36, 0.52, 0), CREAM, rot=(0, -90, 0))


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for build in (straight_post, post, straight_sign, sign, straight_shack, timid_shack, shack, straight_drum, drum):
        m = Model(f"wonk_{build.__name__}")
        build(m)
        count = m.triangles()
        m.save(OUT / f"{m.name}.glb")
        if not (OUT / f"{m.name}.glb.import").exists():
            (OUT / f"{m.name}.glb.import").write_text(IMPORT.format(name=m.name))
        print(f"WONK {m.name}: {count} triangles")


main()
