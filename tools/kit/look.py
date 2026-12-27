"""How every kit model is built: chunky parts with round, soft edges, slightly uneven, plain strong colours. Runs inside Blender.

Coordinates are Godot's: metres, x right, y up, z to the front. A box or cylinder stands on `at` (the middle of its foot).
Colour goes in the vertex colours (sRGB); their alpha is 1, and 0 on bevels, where the shader wears the edge.
UVs are in metres, u along the part's longest side, shifted at random so no two parts show the same brush marks.
"""
import math
import random
import zlib

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

MATERIALS = ("toy", "paint", "steel", "chrome", "wood", "cloth", "rubber", "plaster", "eye", "glow", "glass", "wire", "rock", "sand", "asphalt")   # godot/look/materials/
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

    # --- Parts ---------------------------------------------------------------------------------

    def box(self, size, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), bevel=None, wob=None, taper=1.0):
        """taper: how wide the top is compared with the foot. wob: how far corners stray (metres)."""
        w, h, d = size
        wob = min(size) * 0.03 if wob is None else wob
        verts = []
        for y in (0, 1):
            t = taper if y else 1.0
            for x, z in ((-0.5, 0.5), (0.5, 0.5), (0.5, -0.5), (-0.5, -0.5)):
                stray = [self.rnd.uniform(-wob, wob) for _ in range(3)]
                verts.append((x * w * t + stray[0], y * h + (stray[1] if y else 0), z * d * t + stray[2]))
        faces = [(3, 2, 1, 0), (4, 5, 6, 7)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)]
        self._part(verts, faces, at, color, mat, rot, self._bevel(bevel, size))

    def cyl(self, r, h, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), sides=12, top=None, bevel=None, lie=None):
        """top: radius at the top. lie "x"/"z": on its side along that axis, with `at` its middle."""
        self.lathe([(r, 0), (r if top is None else top, h)], at, color, mat, rot, sides, self._bevel(bevel, (r * 2, h, r * 2)), lie)

    def lathe(self, profile, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), sides=12, bevel=0.0, lie=None):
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
        self._part(verts, faces, at, color, mat, rot, bevel)

    def extrude(self, outline, depth, at=(0, 0, 0), color=(1, 1, 1), mat="paint", rot=(0, 0, 0), bevel=0.0, along="z"):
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
        self._part(verts, faces, at, color, mat, rot, bevel)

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

    def _part(self, verts, faces, at, color, mat, rot, bevel, flat=False, sharp=SHARP):
        part = bmesh.new()
        made = [part.verts.new(v) for v in verts]
        for f in faces:
            part.faces.new([made[i] for i in f])
        part.faces.ensure_lookup_table()
        part.normal_update()
        rims = set()
        if bevel > 0.0:
            edges = [e for e in part.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > sharp]
            rims = set(bmesh.ops.bevel(part, geom=edges, offset=bevel, segments=self.rounds, profile=0.5, affect="EDGES", clamp_overlap=True)["faces"])
            part.normal_update()
        spans = [max(v.co[i] for v in part.verts) - min(v.co[i] for v in part.verts) for i in range(3)]
        shift = (self.rnd.uniform(0, 2), self.rnd.uniform(0, 2))
        shade = 1.0 + self.rnd.uniform(-0.035, 0.035)
        place = self.stack[-1] @ _place(at, rot)
        turn = place.to_3x3().normalized()
        copies = {v: self.bm.verts.new(TO_BLENDER @ (place @ v.co)) for v in part.verts}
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
                loop[self.normal] = TO_BLENDER @ (turn @ _soft_normal(face, old.vert, rims, sharp))
                loop[self.color] = tuple(min(1.0, c * shade) for c in color) + (0.0 if face in rims and self.worn else 1.0,)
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
