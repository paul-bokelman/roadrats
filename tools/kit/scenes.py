"""Writes the ready-made piece (.tscn) of a model from the collision boxes and occluders its script gave it, and the
import settings of the model. Scenes made here are written over on every build: change the script, not the scene.
Pieces that do something (a door, a lamp) are declared with scene=None and their .tscn is made by hand."""

import math

# (No automatic LODs: these models are light already, and simplifying them would pop.)
IMPORT = """[remap]

importer="scene"
importer_version=1
type="PackedScene"

[deps]

source_file="res://kit/models/{group}/{name}.glb"

[params]

nodes/root_type=""
nodes/root_name=""
meshes/ensure_tangents=false
meshes/generate_lods=false
meshes/create_shadow_meshes=true
meshes/light_baking=0
animation/import=false
import_script/path="res://kit/models/import_model.gd"
"""


def import_settings(path, group, name):
    if not path.exists():  # (Godot adds its own lines, such as the uid, which must not change)
        path.write_text(IMPORT.format(group=group, name=name))


def _v(numbers):
    return ", ".join(f"{n:.4g}" for n in numbers)


def _title(name):
    return "".join(word.capitalize() for word in name.split("_"))


def piece_scene(model, options):
    head = [f'[ext_resource type="PackedScene" path="res://kit/models/{options["group"]}/{model.name}.glb" id="model"]']
    shapes, nodes = [], []
    names = ([] if options["walkable"] else ["not_walkable"]) + (["see_through"] if options["see_through"] else [])
    groups = f' groups=[{", ".join(f'"{name}"' for name in names)}]' if names else ""
    nodes.append(f'[node name="{_title(model.name)}" type="StaticBody3D"{groups}]')
    look = '[node name="Model" parent="." instance=ExtResource("model")]'
    if not options["shadow"]:
        look += "\ncast_shadow = 0"
    if options["sight"]:
        look += f'\nvisibility_range_end = {options["sight"]:.1f}'
    nodes.append(look)
    for i, (kind, size, at, rot) in enumerate(model.solids, 1):
        if kind == "box":
            shapes.append(f'[sub_resource type="BoxShape3D" id="solid{i}"]\nsize = Vector3({_v(size)})')
        else:
            shapes.append(f'[sub_resource type="CylinderShape3D" id="solid{i}"]\nradius = {size[0]:.4g}\nheight = {size[1]:.4g}')
        node = f'[node name="Solid{i}" type="CollisionShape3D" parent="."]\nposition = Vector3({_v(at)})'
        if any(rot):
            node += "\nrotation = Vector3(" + ", ".join(f"{math.radians(a):.6g}" for a in rot) + ")"
        nodes.append(node + f'\nshape = SubResource("solid{i}")')
    for i, (size, at) in enumerate(model.occluders, 1):
        shapes.append(f'[sub_resource type="BoxOccluder3D" id="hides{i}"]\nsize = Vector3({_v(size)})')
        nodes.append(f'[node name="Hides{i}" type="OccluderInstance3D" parent="."]\nposition = Vector3({_v(at)})\noccluder = SubResource("hides{i}")')
    return "\n\n".join(["[gd_scene format=3]", "\n".join(head)] + shapes + nodes) + "\n"
