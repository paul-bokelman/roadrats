extends TestSuite
## Every piece is sound and inside kit_budget.tres. A new piece is checked without adding anything here.

const BUDGET: KitBudget = preload("res://kit/kit_budget.tres")
const MATERIALS := "res://kit/materials/"


func test_every_group_is_known() -> void:
	for folder: String in DirAccess.get_directories_at(Kit.ROOT):
		if folder not in ["materials", "models", "effects"]:
			check(StringName(folder) in Kit.GROUPS, "kit/%s is not in Kit.GROUPS: nobody finds or checks its pieces" % folder)
	for group: StringName in Kit.GROUPS:
		check(BUDGET.triangles.has(group), "%s has no budget in kit_budget.tres" % group)


func test_every_piece_is_inside_its_budget() -> void:
	for path: String in Kit.pieces():
		var group := StringName(path.get_base_dir().get_file())
		var piece := _make(path)
		var triangles := 0
		for model: MeshInstance3D in _of(piece, "MeshInstance3D"):
			triangles += _triangles(model.mesh)
			check(model.mesh.get_surface_count() <= BUDGET.materials, "%s: %d materials" % [path, model.mesh.get_surface_count()])
		check(triangles > 0, "%s has no model" % path)
		check(triangles <= BUDGET.triangles[group], "%s: %d triangles, %s may have %d" % [path, triangles, group, BUDGET.triangles[group]])
		piece.free()


func test_every_model_is_painted() -> void:
	for path: String in Kit.pieces():
		var piece := _make(path)
		for model: MeshInstance3D in _of(piece, "MeshInstance3D"):
			var tones: Dictionary[Color, bool] = {}
			for surface: int in model.mesh.get_surface_count():
				var colors: Variant = model.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
				if colors != null:
					for color: Color in (colors as PackedColorArray):
						tones[Color(color, 1.0)] = true
			tones.erase(Color.WHITE)
			check(not tones.is_empty(), "%s: no colour in its vertices" % path)
		piece.free()


func test_only_library_materials() -> void:
	for path: String in Kit.pieces():
		var piece := _make(path)
		for model: MeshInstance3D in _of(piece, "MeshInstance3D"):
			for surface: int in model.mesh.get_surface_count():
				var material := model.mesh.surface_get_material(surface)
				check(material != null and material.resource_path.begins_with(MATERIALS), "%s, surface %d: not a library material" % [path, surface])
		piece.free()


func test_simple_collision_that_fits_the_model() -> void:
	for path: String in Kit.pieces():
		var piece := _make(path)
		check(piece is PhysicsBody3D, "%s: its root is not a body" % path)
		var shapes := _of(piece, "CollisionShape3D").filter(func(node: Node) -> bool: return node.get_parent() is PhysicsBody3D)
		check(not shapes.is_empty(), "%s has no collision" % path)
		check(shapes.size() <= BUDGET.solids, "%s: %d collision shapes" % [path, shapes.size()])
		var room := Kit.bounds(piece).grow(BUDGET.overhang)
		for solid: CollisionShape3D in shapes:
			var shape := solid.shape
			var simple := shape is BoxShape3D or shape is CylinderShape3D or shape is SphereShape3D or shape is CapsuleShape3D
			check(simple, "%s: %s is not a primitive shape" % [path, solid.name])
			if simple:
				var place := Kit.place_in(piece, solid)
				check(room.encloses(place * shape.get_debug_mesh().get_aabb()), "%s: %s sticks out of the model" % [path, solid.name])
		piece.free()


func test_small_things_cast_no_shadow_and_nothing_runs_every_frame() -> void:
	for path: String in Kit.pieces():
		var piece := _make(path)
		add_child(piece)
		var size := Kit.bounds(piece).size
		for model: MeshInstance3D in _of(piece, "MeshInstance3D"):
			if size[size.max_axis_index()] < BUDGET.small:
				eq(model.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: shadow of a small thing" % path)
		for node: Node in piece.find_children("*", "", true, false) + [piece]:
			check(not node.is_processing() and not node.is_physics_processing(), "%s: %s runs every frame" % [path, node.name])
		piece.free()


func test_copies_share_their_mesh() -> void:
	for path: String in Kit.pieces():
		var one := _make(path)
		var two := _make(path)
		eq((_of(one, "MeshInstance3D")[0] as MeshInstance3D).mesh, (_of(two, "MeshInstance3D")[0] as MeshInstance3D).mesh, "%s: mesh" % path)
		one.free()
		two.free()


func _make(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate() as Node3D


func _of(piece: Node, type: String) -> Array[Node]:
	return piece.find_children("*", type, true, false)


func _triangles(mesh: Mesh) -> int:
	var count := 0
	for surface: int in mesh.get_surface_count():
		count += (mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return count
