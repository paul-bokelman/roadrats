"""How every kit model is built: chunky, crooked parts with round, soft edges and plain strong colours. Runs inside Blender.

Coordinates are Godot's: metres, x right, y up, z to the front. A box or cylinder stands on `at` (the middle of its foot).
Colour goes in the vertex colours (sRGB); their alpha is 1, and 0 on bevels, where the shader wears the edge.
UVs are in metres, u along the part's longest side, shifted at random so no two parts show the same brush marks.

PERFECTLY IMPERFECT (docs/ART.md): nothing is square, straight or level, it shows from across the road, and it is the same on
every build.
  One part:       m.box(size, at, color, wonk=1.0)            its own lean, taper, bend, twist or sag, by the model's seed
                  m.box(..., lean=(7, -3), taper=0.75, bend=(0.08, 0), twist=6, sag=0.15)      or said exactly
  Parts together: with m.crooked((w, h, d), wonk=1.0):  ...     a whole shack leans and flares as one thing; or lean=, sag=, ...
  Planks:         m.planks((w, h, thick), at, WOOD, run="y")    uneven lengths, widths, gaps, tilts and tones
  Mends, knocks:  m.patch(w, h, at, color)     with m.dented(at, radius, deep):  ...
  By hand:        m.tone(color), m.stray(by), m.uneven(value)   seeded numbers for your own loops
wonk=1.0 is the house style. On a group (`crooked`): a tower leans 3 to 8 degrees, a hut 3 to 6 and is a tenth wider at the top.
On one part: half that lean, so it stays on its neighbours; a post is a fifth fatter at the foot and bends; a beam or roof
sags by a twentieth of its length. 0.5 for what is kept in good repair.
lean: degrees the top strays to +x and +z (the foot stays). taper: the far end's width against the near end's (over 1: top-heavy).
bend: metres the top strays (upright parts: (x, z)) or the middle bows sideways (lying parts). twist: degrees, end to end.
bow: metres the middle of an upright part bellies out (x, z), or one number for z. swell: how much fatter its middle is (0.1 = a tenth).
sag: metres the middle drops (lying parts, roofs, rails): a real swayback is a tenth of the span.
Collision boxes stay straight: where people walk against a thing that leans more than 6 degrees, fit its solid to the leaning shape.
"""
import math
import random
import zlib

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

from palette import CAGE

MATERIALS = ("toy", "paint", "steel", "chrome", "wood", "cloth", "rubber", "plaster", "eye", "glow", "glass", "wire", "rock", "sand", "asphalt", "marble")   # godot/look/materials/
SHARP = math.radians(40)
TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
PIECES = {}


def piece(group, **options):
    """Registers a function that builds one model. Options:
    scene: "static" (a solid thing), None (model only, or its scene is made by hand);
    shadow, sight (metres after which it is no longer drawn, 0 = always);
    walkable: False keeps it out of navigation (group not_walkable);
    see_through: True lets eyes through it (wire; group see_through)."""
    def register(build):
        name = build.__name__.removeprefix("_")
        if name in PIECES:
            raise ValueError(f"two pieces are called {name}")
        PIECES[name] = {"group": group, "scene": "static", "shadow": True, "sight": 0.0, "walkable": True, "see_through": False, **options, "build": build}
        return build
    return register


class Model:
    """One model being built, plus the simple shapes players collide with."""

    def __init__(self, name):
        self.name = name
        self.rnd = random.Random(zlib.crc32(name.encode()))
        self.bm = bmesh.new()
        self.normal = self.bm.loops.layers.float_vector.new("n")
        self.color = self.bm.loops.layers.float_color.new("Color")
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.solids = []      # (kind, size, centre, degrees)
        self.occluders = []   # (size, centre)
        self.stack = [Matrix.Identity(4)]
        self.rounds = 1       # strips of polygons in a rounded edge: 2 or 3 for what is seen close up or against the sky
        self.worn = True      # False: the edges of the parts that follow keep their colour
        self.vary = 0.05      # how far each part's colour strays from the one given (0: exactly it)
        self.crooks = []      # what bends everything being built now (crooked, dented)

    # --- Parts ---------------------------------------------------------------------------------

    def box(self, size, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), bevel=None, wob=None, taper=1.0, **crook):
        """taper: how wide the top is compared with the foot. wob: how far corners stray (metres).
        crook: wonk=1.0, or lean, taper, bend, bow, swell, twist, sag (see the top of this file)."""
        w, h, d = size
        wob = min(size) * 0.03 if wob is None else wob
        verts = []
        for y in (0, 1):
            t = taper if y else 1.0
            for x, z in ((-0.5, 0.5), (0.5, 0.5), (0.5, -0.5), (-0.5, -0.5)):
                stray = [self.rnd.uniform(-wob, wob) for _ in range(3)]
                verts.append((x * w * t + stray[0], y * h + (stray[1] if y else 0), z * d * t + stray[2]))
        faces = [(3, 2, 1, 0), (4, 5, 6, 7)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)]
        self._part(verts, faces, at, color, mat, rot, self._bevel(bevel, size), crook=crook)

    def cyl(self, r, h, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), sides=12, top=None, bevel=None, lie=None, **crook):
        """top: radius at the top. lie "x"/"z": on its side along that axis, with `at` its middle."""
        self.lathe([(r, 0), (r if top is None else top, h)], at, color, mat, rot, sides, self._bevel(bevel, (r * 2, h, r * 2)), lie, **crook)

    def lathe(self, profile, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), sides=12, bevel=0.0, lie=None, **crook):
        """A round shape from [(radius, height), ...], foot first."""
        verts, faces = [], []
        for r, y in profile:
            verts += [(math.cos(k * math.tau / sides) * r, y, -math.sin(k * math.tau / sides) * r) for k in range(sides)]
        for j in range(len(profile) - 1):
            a, b = j * sides, (j + 1) * sides
            faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
        faces.append(tuple(reversed(range(sides))))
        faces.append(tuple(range(len(verts) - sides, len(verts))))
        if lie:
            low, high = profile[0][1], profile[-1][1]
            verts = [(x, y - (low + high) / 2, z) for x, y, z in verts]
            verts = [(y, -x, z) if lie == "x" else (x, -z, y) for x, y, z in verts]
        self._part(verts, faces, at, color, mat, rot, bevel, crook=crook)

    def extrude(self, outline, depth, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), bevel=0.0, along="z", **crook):
        """An outline [(x, y), ...] given depth: centred along z, or [(x, z), ...] standing up from the floor (along "y")."""
        n = len(outline)
        if along == "y":
            outline = [(x, -z) for x, z in outline]
        if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(outline, outline[1:] + outline[:1])) < 0:
            outline = outline[::-1]
        if along == "z":
            verts = [(x, y, depth / 2) for x, y in outline] + [(x, y, -depth / 2) for x, y in outline]
        else:
            verts = [(x, depth, -z) for x, z in outline] + [(x, 0, -z) for x, z in outline]
        faces = [tuple(range(n)), tuple(reversed(range(n, 2 * n)))]
        faces += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
        self._part(verts, faces, at, color, mat, rot, bevel, crook=crook)

    def tube(self, path, r, color=(1, 1, 1), mat="paint", sides=6):
        """A bent pipe through the points."""
        points = [Vector(p) for p in path]
        verts, faces = [], []
        side = None
        for i, p in enumerate(points):
            before = (p - points[i - 1]).normalized() if i else (points[1] - p).normalized()
            after = (points[i + 1] - p).normalized() if i < len(points) - 1 else before
            way = (before + after).normalized()
            if side is None:
                side = way.cross(Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0))).normalized()
            side = (side - way * side.dot(way)).normalized()
            up = way.cross(side)
            fat = r / max(0.5, way.dot(after))
            verts += [tuple(p + (side * math.cos(k * math.tau / sides) + up * math.sin(k * math.tau / sides)) * fat) for k in range(sides)]
        for j in range(len(points) - 1):
            a, b = j * sides, (j + 1) * sides
            faces += [(a + k, a + (k + 1) % sides, b + (k + 1) % sides, b + k) for k in range(sides)]
        faces += [tuple(reversed(range(sides))), tuple(range(len(verts) - sides, len(verts)))]
        self._part(verts, faces, (0, 0, 0), color, mat, (0, 0, 0), 0.0, sharp=math.radians(61))

    def sheet(self, w, h, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0)):
        """One flat quad facing +z, standing on `at`: glass, wire, print on a box."""
        self._part([(-w / 2, 0, 0), (w / 2, 0, 0), (w / 2, h, 0), (-w / 2, h, 0)], [(0, 1, 2, 3)], at, color, mat, rot, 0.0, flat=True)

    def label(self, w, h, at, ink, paper=(0.80, 0.76, 0.68), rot=(0, 0, 0)):
        """A plain faded product label: paper, a band of colour, two bars where the print is. No words."""
        with self.moved(at, rot):
            self.sheet(w, h, (0, 0, 0), paper)
            self.sheet(w * 0.9, h * 0.34, (0, h * 0.60, 0.003), ink)
            self.sheet(w * 0.62, h * 0.10, (-w * 0.13, h * 0.38, 0.003), ink)
            self.sheet(w * 0.42, h * 0.10, (-w * 0.23, h * 0.16, 0.003), ink)

    # --- Perfectly imperfect -------------------------------------------------------------------

    def planks(self, size, at=(0, 0, 0), color=(1, 1, 1), mat="wood", rot=(0, 0, 0), run="y", count=None, gap=0.012, uneven=0.12, wonk=1.0, skip=0.0):
        """A panel of planks (w, h, thick) facing +z, standing on `at`: a wall, a fence, a door, a sign, a deck (rot=(-90, 0, 0)).
        run "y": they stand, and their tops stray; "x": they lie, and both ends stray (by `uneven` of the length).
        Each has its own width (from half to one and a half of the mean), tilt, depth, taper and tone, and the gaps differ.
        skip: the chance that one is missing. wonk: 1 is the house style; 0.5 for a thing kept in good repair."""
        w, h, thick = size
        across, length = (w, h) if run == "y" else (h, w)
        count = count or max(2, round(across / 0.26))
        shares = [self.rnd.uniform(0.55, 1.55) for _ in range(count)]
        gaps = [gap * self.rnd.uniform(0.4, 2.6) for _ in range(count)]
        scale = (across - sum(gaps[:-1])) / sum(shares)
        bevel = min(0.014, thick * 0.3)
        with self.moved(at, rot):
            edge = -across / 2 if run == "y" else 0.0
            for share, space in zip(shares, gaps):
                wide = share * scale
                near, far = self.stray(uneven * length) * (run == "x"), self.rnd.uniform(-uneven, uneven * 0.5) * length
                tilt, deep, tone = self.stray(2.8 * wonk), self.stray(thick * 0.35 * wonk), self.tone(color, 0.11)
                middle = edge + wide / 2
                edge += wide + space
                if self.rnd.random() < skip:
                    continue
                how = {"twist": self.stray(4.0 * wonk), "taper": 1.0 - self.rnd.uniform(0.0, 0.18) * wonk}      # (neither needs a cut)
                if run == "y":
                    self.box((wide, length + far, thick), (middle, 0, deep), tone, mat, (0, 0, tilt), bevel, 0.005, **how)
                else:
                    self.box((length + far - near, wide, thick), ((near + far) / 2, middle - wide / 2, deep), tone, mat, (0, 0, tilt), bevel, 0.005, **how)

    def patch(self, w, h, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), nails=CAGE, nails_mat="steel"):
        """A mend nailed on, facing +z with `at` its middle: a thin plate a little askew, a fat nail in each corner.
        `nails_mat=None`: the nails take the patch's own material (a piece that may not grow another surface)."""
        with self.moved(at, (rot[0], rot[1], rot[2] + self.stray(12))):
            self.box((w, h, 0.022), (0, -h / 2, 0), color, mat, bevel=0.008, wob=min(w, h) * 0.07)
            inset = min(w, h) * 0.16
            for x in (-w / 2 + inset, w / 2 - inset):
                for y in (-h / 2 + inset, h / 2 - inset):
                    self.cyl(0.02, 0.016, (x + self.stray(0.01), y + self.stray(0.01), 0.018), nails, nails_mat or mat, sides=6, lie="z", bevel=0.005)

    def crooked(self, size, at=(0, 0, 0), **crook):
        """`with m.crooked((w, h, d), lean=(3, -2), sag=0.1):` everything built inside leans, sags, tapers and twists together,
        as if it were one box of that size standing on `at`. Nothing comes apart. wonk=1.0 picks the numbers by the seed."""
        return _Crooked(self, _Crook(self.stack[-1] @ Matrix.Translation(at), size, self._crook(size, crook, whole=True)))

    def dented(self, at, radius, deep=0.05, way=(0, 0, -1)):
        """`with m.dented((x, y, z), 0.3):` what is built inside is knocked in by `deep` metres round that point, towards `way`."""
        return _Crooked(self, _Dent(self.stack[-1], at, radius, deep, way))

    def tone(self, color, by=0.07):
        """The colour a little lighter or darker, warmer or cooler: plank by plank, panel by panel."""
        light, warm = 1.0 + self.stray(by), self.stray(by * 0.5)
        return tuple(min(1.0, c * light * k) for c, k in zip(color, (1 + warm, 1.0, 1 - warm)))

    def stray(self, by):
        """A seeded number between -by and by."""
        return self.rnd.uniform(-by, by)

    def uneven(self, value, by=0.1):
        """The value, up to `by` of it more or less: no two posts the same height."""
        return value * (1.0 + self.rnd.uniform(-by, by))

    def _crook(self, size, crook, whole=False):
        """What a part or a group (`whole`) was asked for, with `wonk` turned into numbers by the seed. wonk=1 is the house
        style and it is meant to be seen from across the road. A group leans far, since everything in it leans together; a
        single part leans less, so it stays on its neighbours, and is crooked by its taper, bend and sag instead."""
        crook = dict(crook)
        amount = crook.pop("wonk", 0.0)
        unknown = set(crook) - {"lean", "taper", "bend", "twist", "sag", "bow", "swell", "along"}
        if unknown:
            raise TypeError(f"{self.name}: unknown {', '.join(sorted(unknown))}")
        if not amount:
            return crook
        w, h, d = size
        r, long = self.rnd.uniform, max(size)
        far = lambda low, high: r(low, high) * self.rnd.choice((-1, 1))     # (never nearly straight)
        much = 1.0 if whole else 0.5
        picked = {"twist": far(2, 6) * amount}
        if h >= max(w, d):      # (a post, a pole, a leg; a tower)
            picked.update(lean=(far(3, 8) * much * amount, r(-5, 5) * much * amount), taper=1 - r(0.14, 0.28) * amount, bend=(far(0.02, 0.06) * h * amount, r(-0.03, 0.03) * h * amount))
        elif h <= min(w, d):    # (a beam, a shelf, a roof; a deck)
            picked.update(lean=(r(-3, 3) * much * amount, r(-3, 3) * much * amount), sag=r(0.035, 0.07) * long * amount, bend=r(-0.02, 0.02) * long * amount)
        else:                   # (a wall, a panel; a hut)
            picked.update(lean=(far(3, 6) * much * amount, r(-4, 4) * much * amount), taper=1 + r(0.06, 0.14) * much * amount, along="y")
        return {**picked, **crook}

    # --- Placing -------------------------------------------------------------------------------

    def moved(self, at=(0, 0, 0), rot=(0, 0, 0)):
        """`with m.moved(at, rot):` everything built inside is placed there."""
        return _Moved(self, _place(at, rot))

    def solid(self, size, at=(0, 0, 0), rot=(0, 0, 0)):
        """A collision box standing on `at`."""
        self.solids.append(("box", tuple(size), (at[0], at[1] + size[1] / 2, at[2]), tuple(rot)))

    def solid_round(self, r, h, at=(0, 0, 0)):
        self.solids.append(("cylinder", (r, h), (at[0], at[1] + h / 2, at[2]), (0, 0, 0)))

    def hides(self, size, at=(0, 0, 0)):
        """An occluder: the engine doesn't draw what is behind it. Only for big, closed things."""
        self.occluders.append((tuple(size), (at[0], at[1] + size[1] / 2, at[2])))

    # --- Inside --------------------------------------------------------------------------------

    @staticmethod
    def _bevel(bevel, size):
        return min(0.03, min(size) * 0.16) if bevel is None else bevel

    def _part(self, verts, faces, at, color, mat, rot, bevel, flat=False, sharp=SHARP, crook=None):
        part = bmesh.new()
        made = [part.verts.new(v) for v in verts]
        for f in faces:
            part.faces.new([made[i] for i in f])
        place = self.stack[-1] @ _place(at, rot)
        low = [min(v[i] for v in verts) for i in range(3)]
        size = [max(v[i] for v in verts) - low[i] for i in range(3)]
        crooks = list(reversed(self.crooks))      # (its own first, then the groups it is in, from the inside out)
        own = self._crook(size, crook or {})
        if own:
            crooks.insert(0, _Crook(place @ Matrix.Translation((low[0] + size[0] / 2, low[1], low[2] + size[2] / 2)), size, own))
        for one in crooks:      # (what bends needs something to bend at)
            for way, step in one.cuts():
                way = place.to_3x3().normalized().inverted() @ way
                axis = max(range(3), key=lambda i: abs(way[i]))
                pieces = min(8, math.ceil(size[axis] / step - 0.2))
                for k in range(1, pieces if abs(way[axis]) > 0.6 else 0):
                    normal, point = Vector((0, 0, 0)), Vector((0, 0, 0))
                    normal[axis], point[axis] = 1.0, low[axis] + size[axis] * k / pieces
                    bmesh.ops.bisect_plane(part, geom=part.verts[:] + part.edges[:] + part.faces[:], dist=1e-5, plane_co=point, plane_no=normal)
        part.faces.ensure_lookup_table()
        part.normal_update()
        rims = set()
        if bevel > 0.0:
            edges = [e for e in part.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > sharp]
            rims = set(bmesh.ops.bevel(part, geom=edges, offset=bevel, segments=self.rounds, profile=0.5, affect="EDGES", clamp_overlap=True)["faces"])
            part.normal_update()
        spans = [max(v.co[i] for v in part.verts) - min(v.co[i] for v in part.verts) for i in range(3)]
        shift = (self.rnd.uniform(0, 2), self.rnd.uniform(0, 2))
        color = self.tone(color, self.vary)
        turn = place.to_3x3().normalized()

        def bent(point, normal=None):
            for one in crooks:
                point, normal = one.bent(point, normal)
            return point if normal is None else normal

        copies = {v: self.bm.verts.new(TO_BLENDER @ bent(place @ v.co)) for v in part.verts}
        for face in part.faces:
            new = self.bm.faces.new([copies[v] for v in face.verts])
            new.material_index = MATERIALS.index(mat)
            new.smooth = True
            n = face.normal
            axes = [i for i in range(3) if i != max(range(3), key=lambda i: abs(n[i]))]
            axes.sort(key=lambda i: -spans[i])
            if flat:
                axes = [0, 1]
            for old, loop in zip(face.loops, new.loops):
                normal = turn @ _soft_normal(face, old.vert, rims, sharp)
                loop[self.normal] = TO_BLENDER @ (bent(place @ old.vert.co, normal) if crooks else normal)
                loop[self.color] = tuple(color) + (0.0 if face in rims and self.worn else 1.0,)
                co = old.vert.co
                loop[self.uv].uv = (co[axes[0]] + shift[0], co[axes[1]] + shift[1]) if not flat else (co[0], co[1])
        part.free()

    def triangles(self):
        return sum(len(f.verts) - 2 for f in self.bm.faces)

    def save(self, path):
        mesh = bpy.data.meshes.new(self.name)
        normals = [tuple(loop[self.normal]) for f in self.bm.faces for loop in f.loops]
        self.bm.to_mesh(mesh)
        for mat in MATERIALS:
            mesh.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
        mesh.normals_split_custom_set(normals)
        mesh.color_attributes.active_color = mesh.color_attributes["Color"]
        mesh.color_attributes.render_color_index = mesh.color_attributes.active_color_index
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        bpy.ops.object.select_all(action="DESELECT")
        thing.select_set(True)
        bpy.context.view_layer.objects.active = thing
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=True, export_yup=True, export_animations=False,
            export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_tangents=False)
        bpy.data.objects.remove(thing)
        self.bm.free()


class _Moved:
    def __init__(self, model, place):
        self.model, self.place = model, place

    def __enter__(self):
        self.model.stack.append(self.model.stack[-1] @ self.place)

    def __exit__(self, *_):
        self.model.stack.pop()


class _Crooked:
    def __init__(self, model, crook):
        self.model, self.crook = model, crook

    def __enter__(self):
        self.model.crooks.append(self.crook)

    def __exit__(self, *_):
        self.model.crooks.pop()


class _Bender:
    """Something that moves points about, in a frame of its own."""

    def __init__(self, frame):
        self.frame, self.back = frame, frame.inverted()
        self.turn, self.turn_back = frame.to_3x3(), frame.inverted().to_3x3()

    def bent(self, point, normal):
        """Where a point of the model goes, and which way its surface faces then."""
        here = self.back @ Vector(point)
        there = self.warp(here)
        if normal is None:
            return self.frame @ there, None
        n = (self.turn_back @ normal).normalized()
        a = n.cross(Vector((0, 1, 0)) if abs(n.y) < 0.9 else Vector((1, 0, 0))).normalized()
        b = n.cross(a)
        faces = (self.warp(here + a * 0.01) - there).cross(self.warp(here + b * 0.01) - there)
        return self.frame @ there, (self.turn @ faces).normalized() if faces.length > 0 else normal

    def cuts(self):
        """[(direction in the model, longest piece in metres)]: where parts must be cut so that they can bend."""
        return [(self.turn @ way, step) for way, step in self.steps()]


class _Crook(_Bender):
    """Lean, taper, bend, twist and sag of a box of `size` standing on the frame's origin."""

    def __init__(self, frame, size, how):
        super().__init__(frame)
        self.size = [max(s, 1e-6) for s in size]
        self.lean = [math.tan(math.radians(a)) for a in how.get("lean", (0, 0))]
        self.taper, self.twist, self.sag = how.get("taper", 1.0), math.radians(how.get("twist", 0.0)), how.get("sag", 0.0)
        w, h, d = self.size
        self.along = "xyz".index(how["along"]) if "along" in how else (1 if h >= max(w, d) else 0 if w >= d else 2)
        self.across = 0 if w >= d else 2      # (what a sag runs along)
        bend = how.get("bend", 0.0)
        self.bend = tuple(bend) if isinstance(bend, (tuple, list)) else (bend, 0.0)
        bow = how.get("bow", 0.0)
        self.bow = tuple(bow) if isinstance(bow, (tuple, list)) else (0.0, bow)
        self.swell = how.get("swell", 0.0)

    def warp(self, p):
        p = Vector(p)
        w, h, d = self.size
        if self.along == 1:
            t = p.y / h
            belly = 4 * t * (1 - t)
            wide = (1 + (self.taper - 1) * t) * (1 + self.swell * belly)
            turn = self.twist * t
            x, z = p.x * wide, p.z * wide
            p.x = x * math.cos(turn) + z * math.sin(turn) + self.bend[0] * t * t + self.bow[0] * belly
            p.z = z * math.cos(turn) - x * math.sin(turn) + self.bend[1] * t * t + self.bow[1] * belly
        else:
            side = 2 - self.along
            t = p[self.along] / self.size[self.along] + 0.5
            wide = 1 + (self.taper - 1) * t
            turn = self.twist * (t - 0.5)
            a, b = p[side] * wide, (p.y - h / 2) * wide
            p[side] = a * math.cos(turn) - b * math.sin(turn) + self.bend[0] * (1 - (2 * t - 1) ** 2)
            p.y = h / 2 + b * math.cos(turn) + a * math.sin(turn)
        if self.sag:
            p.y -= self.sag * (1 - (2 * p[self.across] / self.size[self.across]) ** 2)
        p.x += self.lean[0] * p.y
        p.z += self.lean[1] * p.y
        return p

    def steps(self):
        out = []
        way = Vector((0, 0, 0))
        way[self.along] = 1.0
        if any(self.bend) or any(self.bow) or self.swell:
            out.append((way, self.size[self.along] / 4))
        elif abs(self.twist) > math.radians(2.5):
            out.append((way, self.size[self.along] / 3))
        if self.sag:
            way = Vector((0, 0, 0))
            way[self.across] = 1.0
            out.append((way, self.size[self.across] / 4))
        return out


class _Dent(_Bender):
    """A knock: points within `radius` of `at` go `deep` metres towards `way`, most in the middle."""

    def __init__(self, frame, at, radius, deep, way):
        super().__init__(frame)
        self.at, self.radius, self.push = Vector(at), radius, Vector(way).normalized() * deep

    def warp(self, p):
        near = 1 - min(1.0, ((Vector(p) - self.at).length / self.radius) ** 2)
        return Vector(p) + self.push * near * near

    def steps(self):
        way = self.push.normalized()
        a = way.cross(Vector((0, 1, 0)) if abs(way.y) < 0.9 else Vector((1, 0, 0))).normalized()
        return [(a, self.radius / 2), (way.cross(a), self.radius / 2)]


def _place(at, rot):
    # (Godot's rotation_degrees: y, then x, then z)
    x, y, z = (math.radians(a) for a in rot)
    return Matrix.Translation(at) @ Matrix.Rotation(y, 4, "Y") @ Matrix.Rotation(x, 4, "X") @ Matrix.Rotation(z, 4, "Z")


def _soft_normal(face, vert, rims, sharp):
    """Big faces stay flat; a bevel bends from one big face to the next, so an edge looks round for one strip of polygons."""
    around = [f for f in vert.link_faces if f not in rims]
    if not around:  # (inside an edge of several strips)
        middle = sum((f.normal for f in vert.link_faces), Vector())
        return middle.normalized() if middle.length > 0 else face.normal
    if face in rims:
        near = max(around, key=lambda f: f.normal.dot(face.normal))
    else:
        near = face
    total = Vector()
    for f in around:
        if f.normal.angle(near.normal, 0.0) < sharp:
            total += f.normal * f.calc_area()
    return total.normalized() if total.length > 0 else face.normal
