class_name SceneryModels
## The kit's desert pieces, taken apart: the surface of each to weave into bigger meshes, and its solid shapes.

const FOLDER := "res://kit/desert/%s.tscn"
const ROCKS: Array[StringName] = [&"wall_a", &"wall_b", &"wall_c", &"wall_d", &"stack_a", &"stack_b", &"stack_c", &"boulder_a", &"boulder_b",
	&"boulder_c", &"butte_a", &"butte_b", &"mesa_a", &"mesa_b"]
const THINGS: Array[StringName] = [&"cactus_a", &"cactus_b", &"bush_a", &"bush_b", &"pole", &"sign_left", &"sign_right", &"wreck", &"skull"]
const NOT_SOLID: Array[StringName] = [&"bush_a", &"bush_b"]

static var _models: Dictionary[StringName, Model] = {}


class Model:
	var mesh: ArrayMesh
	var vertices: PackedVector3Array         ## three to a triangle, so that weaving is only copying
	var normals: PackedVector3Array
	var colours: PackedColorArray
	var uvs: PackedVector2Array
	var is_rock: bool
	var shapes: Array[Shape3D] = []
	var places: Array[Transform3D] = []


static func of(kind: StringName) -> Model:
	return _models[kind]


## Before any thread asks for one.
static func load_all() -> void:
	if not _models.is_empty():
		return
	for kind: StringName in ROCKS + THINGS:
		var piece := (load(FOLDER % kind) as PackedScene).instantiate() as Node3D
		var model := Model.new()
		model.is_rock = kind in ROCKS
		for part: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			_take_apart(model, part.mesh)
		if kind not in NOT_SOLID:
			for solid: CollisionShape3D in piece.find_children("*", "CollisionShape3D", true, false):
				model.shapes.append(solid.shape)
				model.places.append(solid.transform)
		piece.free()
		_models[kind] = model


## Only what the materials read. (The kit marks an edge with alpha 1, the rock's material with 0.)
static func _take_apart(model: Model, mesh: Mesh) -> void:
	var from := mesh.surface_get_arrays(0)
	for i: int in from[Mesh.ARRAY_INDEX] as PackedInt32Array:
		var colour: Color = from[Mesh.ARRAY_COLOR][i]
		model.vertices.append(from[Mesh.ARRAY_VERTEX][i])
		model.normals.append(from[Mesh.ARRAY_NORMAL][i])
		model.colours.append(Color(colour, 1.0 - colour.a) if model.is_rock else colour)
		model.uvs.append(from[Mesh.ARRAY_TEX_UV][i])
	model.mesh = ArrayMesh.new()
	model.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_of(model.vertices, model.normals, model.colours, model.uvs))


static func surface_of(vertices: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray, uvs: PackedVector2Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vertices
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colours
	out[Mesh.ARRAY_TEX_UV] = uvs
	return out
