class_name Deck
extends StaticBody3D
## The truck as its riders stand on it: a still, level copy of its shapes, high above the world (not below: an endless
## ground plane fills everything under it). However the truck shakes, what walks or lies here has a floor that never moves. Only Traveller deals with it; everybody else asks the thing itself.

const ORIGIN := Vector3(0, 800, 0)      ## the truck's own origin, up here

var outline := AABB()                   ## all of the truck, seen from its origin


func setup(truck: Truck) -> void:
	top_level = true
	collision_layer = Layers.DECK
	collision_mask = 0
	global_transform = Transform3D(Basis.IDENTITY, ORIGIN)
	for child: Node in truck.get_children():
		var part := child as CollisionShape3D
		if part == null:
			continue
		var copy := CollisionShape3D.new()
		copy.shape = part.shape
		copy.transform = part.transform
		add_child(copy)
		var box := part.transform * part.shape.get_debug_mesh().get_aabb()
		outline = box if outline.size == Vector3.ZERO else outline.merge(box)
