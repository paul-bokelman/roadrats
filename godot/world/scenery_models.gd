class_name SceneryModels
## The kit's desert pieces, taken apart: the surface of each to weave into bigger meshes, and its solid shapes.

const FOLDER := "res://kit/desert/%s.tscn"
const ROCKS: Array[StringName] = [&"wall_a", &"wall_b", &"wall_c", &"wall_d", &"stack_a", &"stack_b", &"stack_c", &"boulder_a", &"boulder_b",
	&"boulder_c", &"butte_a", &"butte_b", &"mesa_a", &"mesa_b"]
const THINGS: Array[StringName] = [&"cactus_a", &"cactus_b", &"bush_a", &"bush_b", &"pole", &"sign_left", &"sign_right", &"wreck", &"skull",
	&"edge_post"]
const NOT_SOLID: Array[StringName] = [&"bush_a", &"bush_b"]

static var _models: Dictionary[StringName, Model] = {}


## What of a model one material draws.
class Part:
	var material: Material
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()


	func add(part: Part, place: Transform3D) -> void:
		var first := vertices.size()
		var at := indices.size()
		indices.resize(at + part.indices.size())
		for index: int in part.indices:
			indices[at] = first + index
			at += 1
		vertices.append_array(place * part.vertices)
		normals.append_array(Transform3D(place.basis.orthonormalized(), Vector3.ZERO) * part.normals)
		colours.append_array(part.colours)
		uvs.append_array(part.uvs)


	func surface() -> Array:
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = vertices
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_COLOR] = colours
		out[Mesh.ARRAY_TEX_UV] = uvs
		out[Mesh.ARRAY_INDEX] = indices
		return out


class Model:
	var mesh: Mesh
	var parts: Array[Part] = []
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
			model.mesh = part.mesh
			for surface in part.mesh.get_surface_count():
				model.parts.append(_taken_apart(part.mesh, surface))
		if kind not in NOT_SOLID:
			for solid: CollisionShape3D in piece.find_children("*", "CollisionShape3D", true, false):
				model.shapes.append(solid.shape)
				model.places.append(solid.transform)
		piece.free()
		_models[kind] = model


static func _taken_apart(mesh: Mesh, surface: int) -> Part:
	var from := mesh.surface_get_arrays(surface)
	var part := Part.new()
	part.material = mesh.surface_get_material(surface)
	part.vertices = from[Mesh.ARRAY_VERTEX]
	part.normals = from[Mesh.ARRAY_NORMAL]
	part.colours = from[Mesh.ARRAY_COLOR]
	part.uvs = from[Mesh.ARRAY_TEX_UV]
	part.indices = from[Mesh.ARRAY_INDEX]
	return part
