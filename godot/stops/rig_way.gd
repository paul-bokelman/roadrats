class_name RigWay
extends RefCounted
## The way of truck and trailer through a stop: off the road, onto the parking mark, back onto the road, never backwards.
## It is the same bend everywhere, laid from the mark; the tests hold it free, so a stop's things stay out of it.
## Everything is in the stop's own metres. For tests, trials and films: nothing in the game is bound to it.

const ROAD := 22.5                   ## the middle of the road, in front of the stop's middle
const BEND := 14.0                   ## radius of its bends
const TIGHT := 7.6                   ## metres: the rear axle's circle with the wheel held over
const TURN := 0.96                   ## radians it turns away from the road (55 degrees)
const STEP := 0.25                   ## metres between two of its points
const STRAIGHT_BEFORE := 12.0        ## the rear axle runs straight from here to the mark, so that the trailer comes in line
const STRAIGHT_AFTER := 2.0          ## and starts to turn away here: both measured back from the nose's mark
const ON_ROAD := 20.0                ## metres of road before and after

# The rig at its largest: metres from the truck's rear axle to the front, or from the hitch to the back. A test compares
# them with the truck and the trailer.
const NOSE := 5.8
const TAIL := 2.25
const HITCH := 1.8
const DRAWBAR := 3.55                ## hitch to the middle of the trailer's axles
const TRAILER_FROM := 1.3
const TRAILER_TO := 5.1
const WIDE := 2.74                   ## at the mirrors
const LOW := 0.1
const HIGH := 3.4


## Where the truck's rear axle goes.
static func through(stop: Stop) -> PackedVector2Array:
	var mark := stop.transform.affine_inverse() * stop.spot(StopSpot.PARKING).global_transform.origin if stop.is_inside_tree() \
			else stop.spot(StopSpot.PARKING).position
	var out := PackedVector2Array()
	var leaves := _bend(ROAD - mark.z)
	for i: int in range(leaves.size() - 1, -1, -1):
		out.append(Vector2(mark.x + STRAIGHT_BEFORE + leaves[i].x, mark.z + leaves[i].y))
	for point: Vector2 in leaves:
		out.append(Vector2(mark.x + STRAIGHT_AFTER - point.x, mark.z + point.y))
	return _even(out)


## Round to the right in front of the stop, from the middle of the road at x, and back to where it came from.
static func turn_round(x: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(x + 25.0, ROAD), Vector2(x, ROAD)])
	for i in range(1, 25):
		out.append(Vector2(x - TIGHT * sin(PI * i / 24.0), ROAD - TIGHT + TIGHT * cos(PI * i / 24.0)))
	for point: Vector2 in _bend(TIGHT * 2.0):
		out.append(Vector2(x + 2.0 + point.x, ROAD - TIGHT * 2.0 + point.y))
	return _even(out)


## From the lane at 0 to the road so far across: a bend, a straight, a bend back, and some road.
static func _bend(across: float) -> PackedVector2Array:
	var out: PackedVector2Array = []
	var straight := maxf(0.0, (across - 2.0 * BEND * (1.0 - cos(TURN))) / sin(TURN))
	var at := Vector2.ZERO
	var heading := 0.0
	for part: Vector2 in [Vector2(BEND * TURN, 1.0), Vector2(straight, 0.0), Vector2(BEND * TURN, -1.0), Vector2(ON_ROAD, 0.0)]:
		var steps := ceili(part.x / STEP)
		for i in steps:
			out.append(at)
			var long := part.x / steps
			heading += part.y * long / BEND * 0.5
			at += Vector2(cos(heading), sin(heading)) * long
			heading += part.y * long / BEND * 0.5
	return out


static func _even(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([points[0]])
	for i in range(1, points.size()):
		while out[-1].distance_to(points[i]) >= STEP:
			out.append(out[-1].move_toward(points[i], STEP))
	return out


## The places of truck and trailer all along the way, as boxes at their largest: [truck, trailer, truck, ...]. The trailer
## follows as anything with fixed wheels does: its axle goes where its drawbar points.
static func rig_along(way: PackedVector2Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var axle := way[0] - (way[1] - way[0]).normalized() * (HITCH + DRAWBAR)
	for i in way.size() - 1:
		var ahead := (way[mini(i + 2, way.size() - 1)] - way[maxi(i - 1, 0)]).normalized()
		var hitch := way[i] - ahead * HITCH
		axle = hitch + (axle - hitch).normalized() * DRAWBAR
		out.append(_box(way[i], ahead, (NOSE - TAIL) * 0.5))
		out.append(_box(hitch, (hitch - axle).normalized(), -(TRAILER_FROM + TRAILER_TO) * 0.5))
	return out


static func _box(at: Vector2, ahead: Vector2, middle: float) -> Transform3D:
	var place := at + ahead * middle
	return Transform3D(Basis.looking_at(Vector3(ahead.x, 0.0, ahead.y)), Vector3(place.x, (LOW + HIGH) * 0.5, place.y))


## From the truck's origin to its front, by what is solid of it: for Stop.parked.
static func nose_of(truck: Node3D) -> float:
	var most := 0.0
	for part: Node in truck.get_children():
		if part is CollisionShape3D and (part as CollisionShape3D).shape is BoxShape3D:
			most = maxf(most, (part as CollisionShape3D).position.z + ((part as CollisionShape3D).shape as BoxShape3D).size.z * 0.5)
	return most


static func size_of(trailer: bool) -> Vector3:
	return Vector3(WIDE, HIGH - LOW, TRAILER_TO - TRAILER_FROM if trailer else NOSE + TAIL)


## How much room is left beside such a box at a place in the world, up to `most`: to anything solid of the stop. -1: it
## touches. `what` gets the name of the nearest thing.
static func room(stop: Stop, place: Transform3D, size: Vector3, most: float, what: Array[String]) -> float:
	var touched := _touches(stop, place, size, most)
	if touched.is_empty():
		return most
	if not _touches(stop, place, size, 0.0).is_empty():
		what.assign([_touches(stop, place, size, 0.0)])
		return -1.0
	var free := 0.0
	var not_free := most
	while not_free - free > 0.03:
		var half := (free + not_free) * 0.5
		var hit := _touches(stop, place, size, half)
		if hit.is_empty():
			free = half
		else:
			not_free = half
			touched = hit
	what.assign([touched])
	return free


static func _touches(stop: Stop, place: Transform3D, size: Vector3, more: float) -> String:
	var box := BoxShape3D.new()
	box.size = size + Vector3(more, 0.0, more) * 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = place
	query.collision_mask = Layers.WORLD
	for hit: Dictionary in stop.get_world_3d().direct_space_state.intersect_shape(query, 8):
		var thing := hit["collider"] as Node
		if stop.is_ancestor_of(thing):
			while thing.get_parent() != stop:
				thing = thing.get_parent()
			return String(thing.name)
	return ""
