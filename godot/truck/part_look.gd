class_name PartLook
extends Node3D
## The look of a part of the truck that lies about as a Thing: the model's own node, taken out of a copy of the model. It
## stands on this node's origin, under its middle, as every thing's piece does.

@export var model: PackedScene
@export var part := &""


func _ready() -> void:
	var whole := model.instantiate()
	var node := whole.find_child(part, true, false) as Node3D
	if node != null:
		node.get_parent().remove_child(node)
		node.owner = null
		for inside: Node in node.find_children("*", "", true, false):
			inside.owner = null
		add_child(node)
		node.transform = Transform3D.IDENTITY
		node.show()
		node.position = -foot_of(node)
	whole.free()


## Under the middle of all that is drawn of it, seen from itself.
static func foot_of(node: Node3D) -> Vector3:
	var box := box_of(node)
	return Vector3(box.get_center().x, box.position.y, box.get_center().z)


## The box round all that is drawn of it, seen from itself.
static func box_of(node: Node3D) -> AABB:
	var box := AABB()
	var any := false
	var into := node.global_transform.affine_inverse()
	var drawn: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		drawn.append(node)
	for one: MeshInstance3D in drawn:
		var its := (into * one.global_transform) * one.get_aabb()
		box = box.merge(its) if any else its
		any = true
	return box
