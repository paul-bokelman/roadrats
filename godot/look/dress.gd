@tool
class_name LookDress
extends EditorScenePostImport
## Import script for models from outside the kit (art/): puts the library's materials on them by name.
## A Blender material `paint`, or `paint.mint` (`paint_mint`), becomes look/materials/paint.tres with the Blender one's colour
## and picture on it. OTHER_NAMES are understood too; any other becomes `toy`.

const LIBRARY := "res://look/materials/%s.tres"
const OTHER_NAMES: Dictionary[String, String] = {
	"rope": "cloth", "strap": "cloth", "seat": "cloth", "tape": "cloth", "rust": "cloth", "primer": "cloth",
	"gum": "rubber", "tyre": "rubber", "frame": "steel", "engine": "steel", "lamp": "eye", "amber": "eye",
}


func _post_import(scene: Node) -> Object:
	for model: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for surface: int in model.mesh.get_surface_count():
			model.mesh.surface_set_material(surface, material_for(model.mesh.surface_get_material(surface)))
	return scene


static func material_for(given: Material) -> Material:
	var title := given.resource_name if given != null else "toy"
	var known := title.get_slice(".", 0).get_slice("_", 0)
	known = OTHER_NAMES.get(known, known)
	var library := load(LIBRARY % (known if ResourceLoader.exists(LIBRARY % known) else "toy")) as Material
	var plain := given as BaseMaterial3D
	if plain == null or library is not ShaderMaterial or (plain.albedo_color.is_equal_approx(Color.WHITE) and plain.albedo_texture == null):
		return library
	var out := library.duplicate() as ShaderMaterial
	out.resource_name = title
	out.set_shader_parameter(&"base", plain.albedo_color)
	out.set_shader_parameter(&"linear_vertex", true)
	if plain.albedo_texture != null:
		out.set_shader_parameter(&"picture", plain.albedo_texture)
	return out
