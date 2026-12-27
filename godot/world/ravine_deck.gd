class_name RavineDeck
extends StaticBody3D
## A plain deck over the ravine, three metres wide, until the real bridge stands there. It goes from the end of one road to
## the beginning of the other: take it out (it is in the group RavineDeck.GROUP) and use road.slot(&"ravine").

const GROUP := &"ravine_decks"
const THICK := 0.3


func _init(road: Road) -> void:
	name = "RavineDeck"
	collision_layer = Layers.WORLD
	collision_mask = 0
	add_to_group(GROUP)
	var slot := road.slot(&"ravine")
	var from := road.at(floorf(slot.from / Road.STEP) * Road.STEP).origin
	var to := road.at(ceilf(slot.to / Road.STEP) * Road.STEP).origin
	var box := BoxMesh.new()
	box.size = Vector3(slot.size.x, THICK, from.distance_to(to) + 1.0)
	box.material = preload("res://look/materials/wood.tres")
	var model := MeshInstance3D.new()
	model.mesh = box
	add_child(model)
	var shape := BoxShape3D.new()
	shape.size = box.size
	var solid := CollisionShape3D.new()
	solid.shape = shape
	add_child(solid)
	transform = Transform3D(Basis.looking_at(to - from), (from + to) * 0.5 + Vector3.DOWN * (THICK * 0.5 - 0.04))
