class_name SceneryModels
## The kit's desert pieces, taken apart: the surface of each to weave into bigger meshes, and its solid shapes.

const FOLDER := "res://kit/desert/%s.tscn"
## Rock: seen from far (WorldTuning.rocks_sight).
const ROCKS: Array[StringName] = [&"wall_a", &"wall_b", &"wall_c", &"wall_d", &"stack_a", &"stack_b", &"stack_c", &"boulder_a", &"boulder_b",
	&"boulder_c", &"boulder_d", &"slab_a", &"slab_b", &"talus_a", &"talus_b", &"spire_a", &"spire_b", &"spire_c", &"hoodoo_a", &"hoodoo_b",
	&"hoodoo_c", &"arch_a", &"balanced_a"]
## What grows tall and what people left: seen for WorldTuning.things_sight.
const THINGS: Array[StringName] = [&"saguaro_a", &"saguaro_b", &"saguaro_c", &"joshua_a", &"joshua_b", &"ocotillo", &"dead_tree", &"pole",
	&"pole_b", &"sign_left", &"sign_right", &"sign_bumps", &"sign_ruts", &"sign_rocks", &"sign_steep", &"sign_sand", &"sign_washout", &"sign_shot",
	&"mile_post", &"edge_post", &"fence_run", &"fence_broken", &"windmill", &"water_tower", &"billboard_a", &"billboard_b", &"oil_drums", &"tyres",
	&"wreck", &"cattle_guard"]
## The small things of the road's edge: seen for SceneryTuning.small_sight, and they cast no shadow.
const SMALL: Array[StringName] = [&"saguaro_young", &"yucca_a", &"yucca_b", &"prickly_a", &"prickly_b", &"barrel_cactus", &"sage_a", &"sage_b",
	&"sage_c", &"grass_a", &"grass_b", &"tumbleweed", &"skull", &"ribs", &"cairn", &"tyre", &"oil_drum"]
## Always seen, each drawn by itself: the buttes and mesas, and the landmarks.
const GIANTS: Array[StringName] = [&"butte_a", &"butte_b", &"butte_c", &"mesa_a", &"mesa_b", &"mesa_c", &"mark_arch", &"mark_twins",
	&"mark_needle", &"mark_balanced", &"mark_skull", &"mark_mushroom", &"mark_choir", &"mark_saguaro", &"mark_tower", &"mark_rat", &"mark_tail",
	&"mark_crane", &"mark_bus", &"mark_screen", &"mark_ribs", &"mark_pumpjack", &"mark_derrick"]
## What a truck and a person go through.
const NOT_SOLID: Array[StringName] = [&"saguaro_young", &"yucca_a", &"yucca_b", &"prickly_a", &"prickly_b", &"barrel_cactus", &"sage_a",
	&"sage_b", &"sage_c", &"grass_a", &"grass_b", &"tumbleweed", &"skull", &"ribs", &"fence_run", &"fence_broken", &"ocotillo"]
const TIERS := 3

const STAND_IN := &"boulder_b"

static var _models: Dictionary[StringName, Model] = {}
static var _missing: Dictionary[StringName, bool] = {}
static var _nothing := Model.new()
static var _lock := Mutex.new()


## What of a model one material draws.
class Part:
	var material: Material
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()


	func add(part: Part, place: Transform3D, tint := Color.WHITE) -> void:
		var first := vertices.size()
		var at := indices.size()
		indices.resize(at + part.indices.size())
		for index: int in part.indices:
			indices[at] = first + index
			at += 1
		vertices.append_array(place * part.vertices)
		normals.append_array(Transform3D(place.basis.orthonormalized(), Vector3.ZERO) * part.normals)
		if tint == Color.WHITE:
			colours.append_array(part.colours)
		else:
			at = colours.size()
			colours.resize(at + part.colours.size())
			for colour: Color in part.colours:
				colours[at] = Color(colour.r * tint.r, colour.g * tint.g, colour.b * tint.b, colour.a)
				at += 1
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
	var tier: int                                          ## 0 rock, 1 things, 2 small
	var is_rock: bool
	var shapes: Array[Shape3D] = []
	var places: Array[Transform3D] = []


## Never null: a name the kit does not have gets a stone to stand in for it (said once), so that a piece missing on disk
## can never stop the world from being built.
static func of(kind: StringName) -> Model:
	var model: Model = _models.get(kind)
	if model != null:
		return model
	_lock.lock()
	if not _missing.has(kind):
		_missing[kind] = true
		push_warning("no desert piece is called %s: a stone stands in for it" % kind)
	_lock.unlock()
	return _models.get(STAND_IN, _nothing)


## Before any thread asks for one.
static func load_all() -> void:
	if not _models.is_empty():
		return
	for kind: StringName in ROCKS + THINGS + SMALL + GIANTS:
		if not ResourceLoader.exists(FOLDER % kind):
			continue                               # (`of` says so when somebody asks for it)
		var piece := (load(FOLDER % kind) as PackedScene).instantiate() as Node3D
		var model := Model.new()
		model.is_rock = kind in ROCKS
		model.tier = 0 if kind in ROCKS or kind in GIANTS else (2 if kind in SMALL else 1)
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
