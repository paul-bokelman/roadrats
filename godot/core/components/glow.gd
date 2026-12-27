class_name Glow
## A warm sheen on whatever this machine's player could pick up: Glow.on(thing), Glow.off(thing). Only he sees it.

const SHADER := "shader_type spatial;
render_mode blend_add, unshaded, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.95, 0.70, 0.30);
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = tint * (0.025 + edge * 0.6) * (0.88 + 0.12 * sin(TIME * 5.0));
}"

static var _material: ShaderMaterial


static func on(thing: Node) -> void:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = Shader.new()
		_material.shader.code = SHADER
	_put(thing, _material)


static func off(thing: Node) -> void:
	_put(thing, null)


static func _put(thing: Node, material: Material) -> void:
	if not is_instance_valid(thing):
		return
	for part: Node in thing.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_overlay = material
