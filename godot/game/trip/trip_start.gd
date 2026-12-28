class_name TripStart
## What rides along when a run begins (the spare can, two planks, water, food, the spare wheel, the fun pills; the two ropes
## are the statue's own, TripCargo): the marks "spot_..." of its look say where. The host puts it out.

## The mark: what lies there. What a truck has no mark for, or no thing for yet, stays behind.
const THINGS: Dictionary[String, StringName] = {
	"spot_gas_cans": &"gas_can", "spot_hay_3": &"plank", "spot_hay_4": &"plank", "spot_crate": &"water_jug",
	"spot_cooler": &"cooler", "spot_hay_1": &"sandwich", "spot_hay_5": &"beans", "spot_spare": &"part_wheel",
	"spot_pills": &"fun_pills",
}


static func load_up(truck: Truck, things: Things) -> void:
	for mark: String in THINGS:
		var at := mark_of(truck, mark)
		if mark == "spot_pills":                       # (the label to the driver)
			at = at.rotated_local(Vector3.UP, PI)
		if at.is_finite() and Content.find(&"thing", THINGS[mark]) != null:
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
