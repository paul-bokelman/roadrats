class_name Kit
## The list of ready-made pieces: every scene in a group's folder is one. Nothing to register.
##   Kit.pieces()  ->  ["res://kit/props/barrel.tscn", ...]

const ROOT := "res://kit"
const SEE_THROUGH := &"see_through"  ## group of the solid things eyes go through and hands don't: glass, wire
const GROUPS: Array[StringName] = [&"structure", &"props", &"desert", &"stops", &"things"]


static func pieces(group: StringName = &"") -> PackedStringArray:
	var out := PackedStringArray()
	for one: StringName in GROUPS:
		if group.is_empty() or one == group:
			out.append_array(scenes_in(ROOT.path_join(one)))
	return out


static func scenes_in(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file: String in ResourceLoader.list_directory(folder):
		if file.ends_with(".tscn"):
			out.append(folder.path_join(file))
	out.sort()
	return out


## The box round everything visible in a piece, in the piece's own space (it need not be in the tree).
static func bounds(piece: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for model: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		var part := place_in(piece, model) * model.get_aabb()
		out = part if first else out.merge(part)
		first = false
	return out


## Where a node is in the space of the piece it belongs to.
static func place_in(piece: Node3D, node: Node3D) -> Transform3D:
	var place := Transform3D.IDENTITY
	while node != piece:
		place = node.transform * place
		node = node.get_parent() as Node3D
	return place
