class_name ScenerySights
## Where a road's views point, and how much there is to look at along it.

const PLAIN: Array[StringName] = [&"pole", &"pole_b", &"edge_post", &"mile_post", &"fence_run", &"fence_broken"]
const CLOSE := 130.0
const IN_VIEW := 0.3                      ## radians to either side of straight ahead


## Where somebody driving past sample `i` is looking, so many metres on: straight ahead of the truck, wherever the road goes.
static func ahead(road: Road, i: int, metres: float) -> Vector3:
	i = clampi(i, 0, road.points.size() - 1)
	return road.points[i] + Vector3(-sin(road.headings[i]), 0.0, -cos(road.headings[i])) * metres


## For how long (in tenths of the 200 m before sample `i`) a place is straight ahead of the driver: 0 never, 10 all the way.
static func seen_for(road: Road, i: int, place: Vector3) -> int:
	var count := 0
	for k in 10:
		var from := clampi(i - k * 10, 0, road.points.size() - 1)
		var way := place - road.points[from]
		var front := Vector2(-sin(road.headings[from]), -cos(road.headings[from]))
		if absf(front.angle_to(Vector2(way.x, way.z))) < IN_VIEW:
			count += 1
	return count


## How far along the road something worth a look stands close by: a landmark, rock, a tall plant, a find, a stop; its two
## ends too. In order.
static func along(plan: SceneryPlan) -> PackedFloat32Array:
	var road := plan.road
	var out := PackedFloat32Array([0.0, road.length])
	for stop: RoadSlot in road.stops:
		out.append(stop.metres)
	for mark: SceneryPlan.Placed in plan.marks:
		out.append(road.nearest(mark.place.origin))
	for list: Array in plan.cells.values():
		for one: SceneryPlan.Placed in list:
			if one.kind in PLAIN or one.kind in SceneryModels.SMALL or one.place.basis.x.length() < 0.5:      # (or only a stone)
				continue
			var metres := road.nearest(one.place.origin)
			if road.at(metres).origin.distance_to(one.place.origin) < CLOSE:
				out.append(metres)
	out.sort()
	return out
