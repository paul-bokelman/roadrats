extends TestSuite
## SetKit draws: shapes, marks, lights and letters end up in a few meshes, with what is solid beside them.


func test_shapes_become_a_few_meshes() -> void:
	var kit := SetKit.new(3)
	for i in 5:
		kit.at(Vector3(i, 0.0, 0.0)).box(Vector3.ONE, Vector3.ZERO, "7d3f33")
	kit.mark(SetKit.STAIN, Vector3(0.0, 0.51, 0.0), Vector3.UP, Vector2(0.4, 0.4), "4a2b22", 0.7)
	kit.solid(Vector3.ONE, Vector3.ZERO)
	var place := Node3D.new()
	add_child(place)
	var shown := SetKit.show(place, kit.bake())
	eq(shown.size(), 2, "one mesh for what is solid, one for the marks")
	for mesh: MeshInstance3D in shown.values():
		check(mesh.mesh.get_surface_count() > 0, "%s has something in it" % mesh.name)
	eq(kit.solids.size(), 1, "things to bump into")
