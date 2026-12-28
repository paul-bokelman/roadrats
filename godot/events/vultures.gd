class_name Vultures
extends MultiMeshInstance3D
## A few vultures that circle high over a place: something lies down there. Seen from far off, they say where the ravine is
## long before the bridge does. All their flying is in their shader (vultures.gdshader): no script runs, nothing is sent,
## and every machine has its own. Only where there is a screen.

const SHADER: Shader = preload("res://events/vultures.gdshader")
const BIRD: PackedScene = preload("res://events/look/vulture.glb")      ## from below, flat, 5.2 m across: larger than life, or it is a speck at 300 m (art/events/export_vulture.py)
const SEEN := 1400.0                        ## metres

static var _bird: Mesh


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


static func _mesh() -> Mesh:
	if _bird == null:
		var made := BIRD.instantiate()
		_bird = (made.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		made.free()
	return _bird
