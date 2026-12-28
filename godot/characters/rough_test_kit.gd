class_name RoughPatch
extends StaticBody3D
## Forty metres of bad ground to run over, for a test and a film: bumps like a rock field, and stones lying about. Solid, and
## drawn plainly. Never part of the game.

const HALF := 20.0


func _init() -> void:
	collision_layer = Layers.WORLD
	var faces := PackedVector3Array()
	for x in range(-40, 40):
		for z in range(-40, 40):
			var a := _at(x, z)
			var b := _at(x + 1, z)
			var c := _at(x, z + 1)
			var d := _at(x + 1, z + 1)
			faces.append_array([a, b, c, b, d, c])
	var land := ConcavePolygonShape3D.new()
	land.set_faces(faces)
	land.backface_collision = true
	var shape := CollisionShape3D.new()
	shape.shape = land
	add_child(shape)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for point: Vector3 in faces:
		tool.add_vertex(point)
	tool.generate_normals()
	_show(tool.commit(), Transform3D.IDENTITY, Color(0.72, 0.56, 0.38))
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in 60:
		var stone := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(random.randf_range(0.15, 0.7), random.randf_range(0.1, 0.5), random.randf_range(0.15, 0.7))
		stone.shape = box
		stone.position = Vector3(random.randf_range(-18, 18), 0.1, random.randf_range(-18, 18))
		stone.rotation = Vector3(random.randf_range(-0.4, 0.4), random.randf_range(0, 3), random.randf_range(-0.4, 0.4))
		add_child(stone)
		var mesh := BoxMesh.new()
		mesh.size = box.size
		_show(mesh, stone.transform, Color(0.5, 0.42, 0.36))


static func _at(x: int, z: int) -> Vector3:
	return Vector3(x * 0.5, 0.16 * sin(x * 0.9) * cos(z * 1.3) + 0.1 * sin(x * 2.3 + z * 1.7) + 0.01 * z, z * 0.5)


func _show(mesh: Mesh, at: Transform3D, colour: Color) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	part.material_override = paint
	add_child(part)
