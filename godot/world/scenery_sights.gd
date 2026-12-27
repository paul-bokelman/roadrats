class_name ScenerySights
## How much there is to look at along a road.

const PLAIN: Array[StringName] = [&"bush_a", &"bush_b", &"cactus_a", &"cactus_b", &"pole", &"edge_post"]
const CLOSE := 130.0


## How far along the road something worth a look stands close by: rock, a find, a stop; its two ends too. In order.
static func along(plan: SceneryPlan) -> PackedFloat32Array:
	var road := plan.road
	var out := PackedFloat32Array([0.0, road.length])
	for stop: RoadSlot in road.stops:
		out.append(stop.metres)
	for list: Array in plan.cells.values():
		for one: SceneryPlan.Placed in list:
			if one.kind in PLAIN or one.place.basis.x.length() < 0.5:      # (or only a stone)
				continue
			var metres := road.nearest(one.place.origin)
			if road.at(metres).origin.distance_to(one.place.origin) < CLOSE:
				out.append(metres)
	out.sort()
	return out
