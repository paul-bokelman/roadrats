"""The small places beside the road (godot/finds): what every find is built with. The finds themselves are in
finds_wrecks.py, finds_shacks.py and finds_camps.py.

    @find("wreck", "Nose Dive")
    def nose_dive(m, site):
        m.box(...)                                  # the model, as any kit piece: +z is towards the track, 13 x 13 m at most
        site.spot("small", (0.4, 0.9, 1.2))         # loot may lie here
        site.also("nose_dive_bits")                 # another piece of the kit that stands here too

writes the model and piece (kit/finds/nose_dive), the place (finds/places/nose_dive.tscn: a Find with its marks) and its
def (finds/defs/nose_dive.tres). Its board at the road is a piece named nose_dive_sign (`@sign()`, `arrow_board`).
A find is crooked on purpose: lean, sag and patch with the tools below.
"""
import contextlib
import math
from pathlib import Path

from mathutils import Matrix, Vector

from look import PIECES, Model, _place, piece
from palette import *  # noqa: F403
from stops_parts import words

GODOT = Path(__file__).resolve().parent.parent.parent / "godot"
KINDS = ("wreck", "shack", "camp")
SUITS = ("small", "two_hands", "heavy")
PAD = 6.0                # metres from the middle: a find stays inside this
FAR = 150.0              # metres after which small pieces are no longer drawn
SEEN = 900.0             # and the find itself: further off it is a dot in the haze
RUST = (0.66, 0.36, 0.24)
RUST_DARK = (0.48, 0.26, 0.20)
WHITE = (0.96, 0.93, 0.86)
BONE = (0.93, 0.88, 0.76)
CANVAS = (0.82, 0.74, 0.58)
TIN = (0.70, 0.70, 0.72)
PINK = (0.95, 0.52, 0.60)


class Site:
    """What a find is besides its model: where loot lies, what can be held and climbed, where its lamp hangs."""

    def __init__(self, m, kind, title):
        self.m, self.kind, self.title = m, kind, title
        self.spots, self.rails, self.others, self.lantern = [], [], [], None

    def _here(self, at):
        return tuple(self.m.stack[-1] @ Vector(at))

    def spot(self, suits, at, turn=0.0, high=False):
        """Loot may lie here: `at` is where its foot goes, on something solid. high: it takes a climb or a boost."""
        if suits not in SUITS:
            raise ValueError(f"{self.m.name}: a spot suits one of {SUITS}, not {suits}")
        self.spots.append((suits, self._here(at), turn, high))

    def rail(self, size, at, rot=(0, 0, 0)):
        """A box people can hold on to and hang from, standing on `at`: a ladder, a rope. Keep it clear of the solids."""
        here = self._here(at)
        self.rails.append((tuple(size), (here[0], here[1] + size[1] / 2, here[2]), tuple(rot)))

    def lamp(self, at):
        """Where the lantern stands or hangs (its foot) when this find is the one with a light left on."""
        self.lantern = self._here(at)

    def also(self, name, at=(0, 0, 0), rot=(0, 0, 0)):
        """Another piece of the kit's group `finds` that stands here."""
        self.others.append((name, self._here(at), tuple(rot)))

    def write(self):
        name = self.m.name
        if not 4 <= len(self.spots) <= 8:
            raise ValueError(f"{name}: {len(self.spots)} spots, a find has four to eight")
        if self.lantern is None:
            raise ValueError(f"{name}: no place for its lamp")
        self._make_room()
        (GODOT / "finds/places").mkdir(parents=True, exist_ok=True)
        (GODOT / "finds/places" / f"{name}.tscn").write_text(self._scene())
        if f"{name}_sign" not in PIECES:
            raise ValueError(f"{name}: no board for the road: a piece {name}_sign built with arrow_board")
        (GODOT / "finds/defs").mkdir(parents=True, exist_ok=True)
        (GODOT / "finds/defs" / f"{name}.tres").write_text(DEF.format(name=name, title=self.title, kind=self.kind))

    def _make_room(self):
        """A spot for two hands or more has room for the longest such thing, a plank lying along the mark's x. Where it has
        not, the mark is turned; on the ground it is also moved a little; up on something it becomes a spot for small things."""
        blocks = [(kind, size, _place(centre, rot).inverted()) for kind, size, centre, rot in self.m.solids]
        for other, at, rot in self.others:
            model = Model(other)
            PIECES[other]["build"](model)
            blocks += [(kind, size, (_place(at, rot) @ _place(centre, turn)).inverted()) for kind, size, centre, turn in model.solids]
            model.bm.free()
        blocks.append(("cylinder", (0.12, 0.44), _place((self.lantern[0], self.lantern[1] + 0.22, self.lantern[2]), (0, 0, 0)).inverted()))
        turns = [0] + [side * step for step in range(15, 91, 15) for side in (1, -1)]
        moves = [(0.0, 0.0)] + [(math.cos(a) * far, math.sin(a) * far) for far in (0.4, 0.8, 1.2, 1.6, 2.0) for a in (k * math.tau / 8 for k in range(8))]
        for i, (suits, at, turn, high) in enumerate(self.spots):
            if suits == "small":
                continue
            tries = [(x, z, by) for x, z in (moves if at[1] < 0.05 else moves[:1]) for by in turns]
            room = next(((x, z, by) for x, z, by in tries if _room(blocks, (at[0] + x, at[1], at[2] + z), turn + by)), None)
            if room is None:
                print(f"KIT finds/{self.m.name}: spot {i + 1} has no room for a plank" + ("" if at[1] < 0.05 else ": it is for small things now"))
                self.spots[i] = ("small" if at[1] >= 0.05 else suits, at, turn, high)
            else:
                self.spots[i] = (suits, (at[0] + room[0], at[1], at[2] + room[1]), turn + room[2], high)

    def _scene(self):
        name = self.m.name
        pieces = [name] + sorted({other[0] for other in self.others})
        head = ['[ext_resource type="Script" path="res://finds/find.gd" id="find"]', '[ext_resource type="Script" path="res://finds/find_spot.gd" id="spot"]']
        head += [f'[ext_resource type="PackedScene" path="res://kit/finds/{p}.tscn" id="{p}"]' for p in pieces]
        head.append('[ext_resource type="PackedScene" path="res://kit/models/finds/find_lantern.glb" id="find_lantern"]')
        shapes = []
        nodes = [f'[node name="{_title(name)}" type="Node3D"]\nscript = ExtResource("find")\nkind = &"{self.kind}"']
        nodes.append(f'[node name="Model" parent="." instance=ExtResource("{name}")]')
        for i, (other, at, rot) in enumerate(self.others, 1):
            nodes.append(f'[node name="{_title(other)}{i}" parent="." instance=ExtResource("{other}")]\nposition = Vector3({_v(at)})' + _turned(rot))
        nodes.append('[node name="Spots" type="Node3D" parent="."]')
        for i, (suits, at, turn, high) in enumerate(self.spots, 1):
            nodes.append(f'[node name="Spot{i}" type="Marker3D" parent="Spots"]\nposition = Vector3({_v(at)})' + _turned((0, turn, 0))
                + f'\nscript = ExtResource("spot")\nsuits = &"{suits}"' + ("\nhigh = true" if high else ""))
        nodes.append('[node name="Rails" type="Node3D" parent="."]')
        for i, (size, at, rot) in enumerate(self.rails, 1):
            shapes.append(f'[sub_resource type="BoxShape3D" id="rail{i}"]\nsize = Vector3({_v(size)})')
            nodes.append(f'[node name="Rail{i}" type="StaticBody3D" parent="Rails"]\nposition = Vector3({_v(at)})' + _turned(rot) + "\ncollision_layer = 64\ncollision_mask = 0")
            nodes.append(f'[node name="Shape" type="CollisionShape3D" parent="Rails/Rail{i}"]\nshape = SubResource("rail{i}")')
        nodes.append(f'[node name="Lamp" type="Node3D" parent="."]\nposition = Vector3({_v(self.lantern)})\nvisible = false')
        nodes.append('[node name="Lantern" parent="Lamp" instance=ExtResource("find_lantern")]\ntransform = Transform3D(1.8, 0, 0, 0, 1.8, 0, 0, 0, 1.8, 0, 0, 0)\ncast_shadow = 0')     # (only its model: nothing solid stands where no lamp is seen)
        nodes.append('[node name="Light" type="OmniLight3D" parent="Lamp"]\nposition = Vector3(0, 0.35, 0)\nlight_color = Color(1, 0.78, 0.46, 1)\nlight_energy = 4.0\nomni_range = 13.0\nomni_attenuation = 1.2')
        return "\n\n".join(["[gd_scene format=3]", "\n".join(head)] + shapes + nodes) + "\n"


DEF = """[gd_resource type="Resource" script_class="FindDef" format=3]

[ext_resource type="Script" path="res://finds/find_def.gd" id="1"]
[ext_resource type="PackedScene" path="res://finds/places/{name}.tscn" id="2"]
[ext_resource type="PackedScene" path="res://kit/finds/{name}_sign.tscn" id="3"]

[resource]
script = ExtResource("1")
id = &"{name}"
title = "{title}"
kind = &"{kind}"
scene = ExtResource("2")
sign = ExtResource("3")
"""


def _room(blocks, at, turn, long=1.75, wide=0.36, near=0.1):
    """Whether a plank lying on `at` along the x of a mark turned by `turn` degrees touches none of the solids, inside the pad."""
    place = _place(at, (0, turn, 0))
    for i in range(-16, 17):
        for z in (-wide, -wide / 2, 0.0, wide / 2, wide):
            for y in (0.06, 0.2, 0.34):
                point = place @ Vector((i * long / 16, y, z))
                if max(abs(point.x), abs(point.z)) > PAD + 0.3:
                    return False
                for kind, size, inside in blocks:
                    p = inside @ point
                    if abs(p.y) <= size[1] / 2 + near and (
                            math.hypot(p.x, p.z) <= size[0] + near if kind == "cylinder" else abs(p.x) <= size[0] / 2 + near and abs(p.z) <= size[2] / 2 + near):
                        return False
    return True


def find(kind, title, **options):
    """Registers a find: a kit piece of the group `finds` built by `build(m, site)`, and the place made from it."""
    if kind not in KINDS:
        raise ValueError(f"a find is one of {KINDS}, not {kind}")

    def register(build):
        def whole(m):
            site = Site(m, kind, title)
            build(m, site)
            site.write()
        whole.__name__ = build.__name__
        piece("finds", **{"sight": SEEN, **options})(whole)
        return build
    return register


BOARD_GROWN = 1.35      # a board is drawn at a size easy to think in and stood this much bigger: read from 60 m at 15 m/s


def sign(**options):
    """The board at the road for a find: a piece named <find>_sign, built with `arrow_board`. Seen from as far as the find."""
    def grown(build):
        def bigger(m):
            with scaled(m, BOARD_GROWN):
                build(m)
        bigger.__name__, bigger.__doc__ = build.__name__, build.__doc__
        return piece("finds", **{"sight": SEEN, **options})(bigger)
    return grown


def bits(**options):
    """A small piece that stands in a find (`site.also`): no shadow, not drawn from far off."""
    return piece("finds", **{"shadow": False, "sight": FAR, **options})


def _v(numbers):
    return ", ".join(f"{n:.4g}" for n in numbers)


def _turned(rot):
    return "\nrotation = Vector3(" + ", ".join(f"{math.radians(a):.5g}" for a in rot) + ")" if any(rot) else ""


def _title(name):
    return "".join(word.capitalize() for word in name.split("_"))


# --- Placing ---------------------------------------------------------------------------------------

@contextlib.contextmanager
def scaled(m, by):
    """`with m.moved(at, rot), scaled(m, 1.4):` what is built inside is that much bigger: its spots and `solid_here`s with it."""
    m.stack.append(m.stack[-1] @ Matrix.Scale(by, 4))
    try:
        yield
    finally:
        m.stack.pop()


def solid_here(m, size, at=(0, 0, 0), rot=(0, 0, 0), middle=False):
    """A collision box placed, turned and grown as the parts being built now are (inside `m.moved` and `scaled`, where
    `m.solid` would not follow): standing on `at`, or with its middle there."""
    place = m.stack[-1]
    grown = place.to_scale().x
    turn = place.to_3x3().normalized() @ _place((0, 0, 0), rot).to_3x3()
    degrees = tuple(math.degrees(a) for a in turn.to_euler("ZXY"))
    off = _place((0, 0, 0), degrees).to_3x3() - turn
    if max(abs(v) for row in off for v in row) > 0.001:
        raise ValueError(f"{m.name}: a solid's turn does not match its place")
    centre = place @ Vector((at[0], at[1] + (0 if middle else size[1] / 2), at[2]))
    m.solids.append(("box", tuple(v * grown for v in size), tuple(centre), tuple(0.0 if abs(a) < 1e-4 else a for a in degrees)))


def round_here(m, r, h, at=(0, 0, 0)):
    """A collision cylinder standing on `at`, placed and grown as the parts being built now are. It stays upright."""
    here = m.stack[-1] @ Vector(at)
    grown = m.stack[-1].to_scale().x
    m.solids.append(("cylinder", (r * grown, h * grown), (here.x, here.y + h * grown / 2, here.z), (0, 0, 0)))


# --- Crooked on purpose ----------------------------------------------------------------------------

def post(m, thick, h, at, color, lean=(0, 0), mat="wood", taper=0.8, turn=0.0):
    """A fat post that tapers and leans: lean is degrees towards (+x, +z)."""
    m.box((thick, h, thick), at, m.tone(color), mat, (lean[1], turn, -lean[0]), bevel=thick * 0.14, taper=taper, wob=thick * 0.08)


def tin_sheet(m, w, h, at, color, rot=(0, 0, 0), wave=0.28, deep=0.04, mat="paint"):
    """A corrugated sheet standing on `at`, its waves running up it: a roof when laid over (rot x near -90)."""
    n = max(2, round(w / wave)) * 2
    line = [(-w / 2 + w * i / n, deep if i % 2 else -deep) for i in range(n + 1)]
    k = n + 1
    verts = [(x, 0, z) for x, z in line] + [(x, h, z) for x, z in line] + [(x, 0, z - 0.03) for x, z in line] + [(x, h, z - 0.03) for x, z in line]
    faces = [(i, i + 1, i + 1 + k, i + k) for i in range(n)] + [(i + 1 + 2 * k, i + 2 * k, i + 3 * k, i + 1 + 3 * k) for i in range(n)]
    faces += [(i + k, i + 1 + k, i + 1 + 3 * k, i + 3 * k) for i in range(n)] + [(i + 1, i, i + 2 * k, i + 1 + 2 * k) for i in range(n)]
    faces += [(0, k, 3 * k, 2 * k), (n + k, n, n + 2 * k, n + 3 * k)]
    m._part(verts, faces, at, m.tone(color), mat, rot, 0.0, sharp=math.radians(80))


def patch(m, w, h, at, color, rot=(0, 0, 0), mat="paint"):
    """A panel nailed on crooked, facing +z, its middle on `at`."""
    with m.moved(at, (rot[0], rot[1], rot[2] + m.rnd.uniform(-9, 9))):
        m.box((w, h, 0.03), (0, -h / 2, 0), m.tone(color), mat, bevel=0.01, wob=min(w, h) * 0.06)


def ball(m, r, at, color, mat="toy", sides=12, rings=6, squash=1.0, rot=(0, 0, 0)):
    """A ball standing on `at`; squash < 1 flattens it."""
    profile = [(max(0.004, r * math.sin(math.pi * j / rings)), r * squash * (1 - math.cos(math.pi * j / rings))) for j in range(rings + 1)]
    m.lathe(profile, at, color, mat, rot, sides)


def tyre(m, at, rot=(0, 0, 0), r=0.40, wide=0.24, hub=None, sides=14):
    """A tyre lying flat, `at` the middle of its foot; stand it up with rot (0, 0, 90). hub: the colour of a wheel in it."""
    with m.moved(at, rot):
        m.lathe([(r * 0.58, wide * 0.5), (r * 0.66, 0.0), (r * 0.92, 0.0), (r, wide * 0.25), (r, wide * 0.75), (r * 0.92, wide), (r * 0.66, wide), (r * 0.58, wide * 0.5)],
                (0, 0, 0), PLUM, "rubber", sides=sides)
        if hub:
            m.lathe([(r * 0.60, wide * 0.3), (r * 0.60, wide * 0.7), (r * 0.3, wide * 0.8), (0.02, wide * 0.82)], (0, 0, 0), hub, "paint", sides=sides)


def rope(m, path, r=0.02, color=CANVAS):
    m.tube(path, r, color, "cloth", sides=5)


def bone(m, length, at, rot=(0, 0, 0), r=0.035):
    """A bone lying along x, its middle on `at` (on the ground: y is its foot)."""
    with m.moved((at[0], at[1] + r * 1.4, at[2]), rot):
        m.cyl(r, length, (0, 0, 0), BONE, "toy", sides=6, lie="x", bevel=0.0)
        for x in (-length / 2, length / 2):
            ball(m, r * 1.7, (x, -r * 1.7, 0), BONE, sides=6, rings=4)


TRODDEN = (0.70, 0.50, 0.36)       # sand that feet and wheels have packed down


def trail(m, points, wide, mat="sand", color=TRODDEN):
    """Feet or wheels wore this into the ground: a string of worn patches through the points [(x, z), ...], no two the
    same (a strip would read as a plank). Nothing solid."""
    for (x0, z0), (x1, z1) in zip(points, points[1:]):
        long = math.hypot(x1 - x0, z1 - z0)
        count = max(2, round(long / (wide * 0.62)))
        for k in range(count):
            t = (k + m.rnd.uniform(0.2, 0.8)) / count
            x, z = x0 + (x1 - x0) * t + m.stray(wide * 0.12), z0 + (z1 - z0) * t
            r = min(wide * m.rnd.uniform(0.42, 0.62), 6.9 - abs(x), 6.9 - abs(z))            # (a find's ground is 14 m square)
            if r > 0.1:
                m.lathe([(r, 0.0), (r * 0.82, 0.022)], (x, -0.002, z), m.tone(color, 0.04), mat, (0, m.rnd.uniform(0, 60), 0), sides=7)


def ruts(m, way, apart=1.6, wide=0.4, color=TRODDEN, mat="sand"):
    """Wheel ruts along the points [(x, z), ...]: two trails, a truck's width apart."""
    for side in (-0.5, 0.5):
        line = []
        for i, (x, z) in enumerate(way):
            a, b = way[max(i - 1, 0)], way[min(i + 1, len(way) - 1)]
            dx, dz = b[0] - a[0], b[1] - a[1]
            long = math.hypot(dx, dz) or 1.0
            line.append((x - dz / long * apart * side, z + dx / long * apart * side))
        trail(m, line, wide, mat, color)


def stones(m, places, color=ROCK, mat="rock"):
    """Stones half in the sand: [(x, z, r), ...]. Nothing solid."""
    for x, z, r in places:
        ball(m, r, (x, -r * 0.3, z), m.tone(color, 0.12), mat, sides=6, rings=3, squash=m.rnd.uniform(0.5, 0.85),
             rot=(m.rnd.uniform(-14, 14), m.rnd.uniform(0, 180), m.rnd.uniform(-14, 14)))


def crate(m, size, at, color=WOOD_PALE, rot=(0, 0, 0)):
    """A wooden box with slats; stands on `at`."""
    w, h, d = size
    with m.moved(at, rot):
        m.box((w, h, d), (0, 0, 0), m.tone(color), "wood", bevel=0.02, wob=0.012)
        for y in (0.06, h - 0.14):
            m.box((w + 0.04, 0.08, d + 0.04), (0, y, 0), m.tone(WOOD), "wood", bevel=0.012)


def drum(m, at, color, rot=(0, 0, 0), r=0.30, h=0.88):
    """An oil drum standing on `at`."""
    m.lathe([(r * 0.96, 0), (r, 0.02), (r, h * 0.31), (r * 1.05, h * 0.33), (r, h * 0.35), (r, h * 0.65), (r * 1.05, h * 0.67), (r, h * 0.69), (r, h - 0.03), (r * 1.04, h), (r * 0.93, h), (r * 0.92, h - 0.06), (0.01, h - 0.06)],
            at, m.tone(color), "paint", rot, sides=14)


def arrow_board(m, lines, color, ink=CREAM, second=None, tall=0.7, low=3.0):
    """The board at the road for a find (`@sign()`): a fat crooked post and an arrow plank for each line of words, pointing
    to +x, where the find is; the words are on both faces, for whoever comes the other way. Two lines of one or two short
    words, read from 60 m. Its foot is 1.2 m in the ground; the post's top is the place for the find's own mark.
    Returns the height of the post's top."""
    high = low + len(lines) * (tall + 0.42) + 0.5
    post(m, 0.30, high + 1.2, (0, -1.2, 0), WOOD_DARK, lean=(m.stray(2.5), m.stray(2.5)), taper=0.7)
    y = high - 0.55
    for k, text in enumerate(lines):
        h = tall + 0.34
        w = min(5.4, max(2.6, len(text) * tall * 0.66 + 1.2))
        tint = m.tone(color if k % 2 == 0 or second is None else second, 0.1)
        y -= h
        x = w / 2 + 0.08 + m.stray(0.06)                      # (nailed to the post by its tail: the post hides no letter)
        with m.moved((0, y + h / 2, m.stray(0.04)), (0, 0, m.stray(6.0))), m.moved((x, 0, 0)):
            outline = [(-w / 2, -h / 2), (w / 2 - h * 0.55, -h / 2), (w / 2, 0), (w / 2 - h * 0.55, h / 2), (-w / 2, h / 2), (-w / 2 + 0.12, 0)]
            m.extrude(outline, 0.08, (0, 0, 0), tint, "wood", bevel=0.02)
            middle = -h * 0.22 + 0.1
            for z, turn in ((0.04, 0), (-0.04, 180)):
                words(m, text, tall, (middle if turn == 0 else middle, 0, z), ink, (0, turn, 0), thick=0.03, wide=w - h * 0.55 - 0.6, crooked=5.0)
            for nail in (-0.25, 0.25):
                m.cyl(0.04, 0.12, (-w / 2 + 0.2, nail * h, 0), PLUM, "paint", sides=6, lie="z", bevel=0.0)
        y -= 0.08
    round_here(m, 0.16, high, (0, 0, 0))
    return high


# --- What every find shares ------------------------------------------------------------------------

@piece("finds", scene=None)
def find_lantern(m):
    """A storm lantern somebody left burning."""
    m.lathe([(0.085, 0), (0.095, 0.02), (0.095, 0.06), (0.05, 0.08)], (0, 0, 0), RED, "paint", sides=10)
    m.lathe([(0.05, 0.08), (0.075, 0.13), (0.075, 0.22), (0.05, 0.27)], (0, 0, 0), WARM, "glow", sides=10)
    m.lathe([(0.06, 0.27), (0.07, 0.29), (0.03, 0.33), (0.03, 0.36)], (0, 0, 0), RED, "paint", sides=10)
    m.tube([(-0.085, 0.10, 0), (-0.10, 0.30, 0), (0, 0.42, 0), (0.10, 0.30, 0), (0.085, 0.10, 0)], 0.008, CAGE, "paint", sides=4)


@piece("finds", scene=None)
def finds_land(m):
    """Flat desert for finds/stage.tscn only: a side track across the front of the find's ground, the road 60 m off."""
    m.sheet(1600, 1600, (0, 0, 800), SAND, "sand", (-90, 0, 0))
    m.sheet(3.4, 1600, (-800, 0.02, 10.7), DIRT, "sand", (-90, -90, 0))
    m.sheet(8, 1600, (-800, 0.02, 64), SAND, "asphalt", (-90, -90, 0))
