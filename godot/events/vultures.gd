class_name Vultures
extends MultiMeshInstance3D
## A few vultures that circle high over a place: something lies down there. Seen from far off, they say where the ravine is
## long before the bridge does. All their flying is in their shader (vultures.gdshader): no script runs, nothing is sent,
## and every machine has its own. Only where there is a screen.

const SHADER: Shader = preload("res://events/vultures.gdshader")
const SEEN := 1400.0                        ## metres
const SPAN := 5.2                           ## of the wings: larger than life, or it is a speck at 300 m

static var _bird: ArrayMesh


## So many over that place, so high over it, in circles of about that radius.
static func over(place: Vector3, many: int, high: float, radius: float, with_seed: int) -> Vultures:
	var out := Vultures.new()
	out.name = "Vultures"
	var dice := RandomNumberGenerator.new()
	dice.seed = with_seed
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.mesh = _mesh()
	flock.instance_count = many
	for i in many:
		var size := dice.randf_range(0.85, 1.2)
		var up := dice.randf_range(-0.2, 0.2) * high + i * 3.0
		flock.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(dice.randf_range(-0.3, 0.3) * radius, up, dice.randf_range(-0.3, 0.3) * radius)))
		var turns := dice.randf_range(0.028, 0.045) * (1.0 if i % 3 != 2 else -1.0)
		flock.set_instance_custom_data(i, Color(radius * dice.randf_range(0.55, 1.1) / size, dice.randf(), turns, dice.randf_range(2.0, 6.0)))
	out.multimesh = flock
	var material := ShaderMaterial.new()
	material.shader = SHADER
	out.material_override = material
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3(-radius * 1.6, -high * 0.3 - 8.0, -radius * 1.6), Vector3(radius * 3.2, high * 0.6 + many * 3.0 + 16.0, radius * 3.2))
	out.visibility_range_end = SEEN
	out.position = place + Vector3.UP * high
	return out


## A bird from below: broad wings held in a shallow V, fingers at their tips, a short tail, a small head. It flies to +Z.
static func _mesh() -> ArrayMesh:
	if _bird != null:
		return _bird
	var half := SPAN * 0.5
	var points := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		var root_front := Vector3(side * 0.16, 0.0, 0.34)
		var root_back := Vector3(side * 0.16, 0.0, -0.30)
		var elbow_front := Vector3(side * half * 0.55, 0.16, 0.42)
		var elbow_back := Vector3(side * half * 0.55, 0.16, -0.36)
		var tip_front := Vector3(side * half, 0.34, 0.30)
		var tip_back := Vector3(side * half * 0.97, 0.34, -0.22)
		for corner: Vector3 in [root_front, elbow_front, root_back, root_back, elbow_front, elbow_back, elbow_front, tip_front, elbow_back, elbow_back, tip_front, tip_back]:
			points.append(corner)
		for finger in 3:                         # (the spread feathers that make it a vulture)
			var at := lerpf(0.26, -0.18, finger / 2.0)
			for corner: Vector3 in [Vector3(side * half * 0.97, 0.34, at + 0.07), Vector3(side * half * 1.14, 0.40, at - 0.02), Vector3(side * half * 0.97, 0.34, at - 0.08)]:
				points.append(corner)
	for corner: Vector3 in [Vector3(-0.17, 0.0, 0.36), Vector3(0.0, 0.0, 0.66), Vector3(0.17, 0.0, 0.36),          # the head
			Vector3(-0.17, 0.0, 0.36), Vector3(0.17, 0.0, 0.36), Vector3(0.17, 0.0, -0.32), Vector3(-0.17, 0.0, 0.36), Vector3(0.17, 0.0, -0.32), Vector3(-0.17, 0.0, -0.32),
			Vector3(-0.17, 0.0, -0.30), Vector3(0.17, 0.0, -0.30), Vector3(0.30, 0.0, -0.74), Vector3(-0.17, 0.0, -0.30), Vector3(0.30, 0.0, -0.74), Vector3(-0.30, 0.0, -0.74)]:      # the tail
		points.append(corner)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	_bird = ArrayMesh.new()
	_bird.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _bird
