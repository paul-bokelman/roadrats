class_name TripStart
## What lies in the truck when a run begins: the marks "spot_..." of its look say where. The host puts it out.

const THINGS: Dictionary[String, StringName] = {
	"spot_hay_1": &"hay_bale", "spot_hay_2": &"hay_bale", "spot_hay_3": &"hay_bale", "spot_hay_4": &"hay_bale", "spot_hay_5": &"hay_bale",
	"spot_crate": &"crate", "spot_cooler": &"cooler", "spot_spare": &"spare_tyre", "spot_rope": &"rope",
	"spot_pills": &"fun_pills",
}


static func load_up(truck: Truck, things: Things) -> void:
	for mark: String in THINGS:
		var at := mark_of(truck, mark)
		if mark == "spot_pills":                       # (the label to the driver)
			at = at.rotated_local(Vector3.UP, PI)
		if at.is_finite():
			things.put_out(THINGS[mark], at.translated(Vector3.UP * 0.02), Vector3.ZERO, truck)


## An empty of the truck's look, seen from the truck. Not finite if it has none of that name. (The look itself is placed only
## when it is drawn, so its own place says nothing.)
static func mark_of(truck: Truck, mark: String) -> Transform3D:
	var look := truck.get_node("Look") as Node3D
	var node := look.find_child(mark, true, false) as Node3D
	if node == null:
		return Transform3D(Basis.IDENTITY, Vector3.INF)
	var out := Transform3D.IDENTITY
	while node != look:
		out = node.transform * out
		node = node.get_parent() as Node3D
	return out.orthonormalized()
