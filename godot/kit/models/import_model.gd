@tool
extends EditorScenePostImport
## Runs when a kit model is imported: hands it the materials of the library by name, and keeps only its one mesh.

const MATERIALS := "res://look/materials/%s.tres"


func _post_import(scene: Node) -> Object:
	var found := scene.find_children("*", "MeshInstance3D", true, false)
	if found.size() != 1:
		push_error("%s: a kit model is one mesh, this has %d" % [get_source_file(), found.size()])
		return scene
	var model := found[0] as MeshInstance3D
	for surface: int in model.mesh.get_surface_count():
		var material_name := model.mesh.surface_get_material(surface).resource_name
		var path := MATERIALS % material_name
		if ResourceLoader.exists(path):
			model.mesh.surface_set_material(surface, load(path) as Material)
		else:
			push_error("%s: no material %s in the library" % [get_source_file(), material_name])
	model.owner = null
	model.get_parent().remove_child(model)
	return model
