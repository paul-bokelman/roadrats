class_name RideRail
extends StaticBody3D
## A rail of a Ride that people hold on to (HandRail): a body under the Ride with a box for the rail. It stops nothing but
## hands. A model that has rail_* nodes gets one round each of them, and the scene's own stand-ins go (Ride).


func _ready() -> void:
	collision_layer = Layers.PEOPLE_ONLY
	collision_mask = 0
	add_to_group(HandRail.GROUP)


## One round what is drawn of that node of a Ride's look.
static func around(node: Node3D, ride: Ride) -> RideRail:
	var box := PartLook.box_of(node).grow(0.02)
	var rail := RideRail.new()
	rail.name = "Rail_" + String(node.name)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = box.size
	shape.position = box.get_center()
	rail.add_child(shape)
	ride.add_child(rail)
	rail.transform = ride.look.global_transform.affine_inverse() * node.global_transform
	return rail
