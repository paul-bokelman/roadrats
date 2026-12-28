class_name Deck
extends AnimatableBody3D
## A Ride as its riders stand on it: a still, level copy of its shapes, high above the world (not below: an endless ground
## plane fills everything under it). However it shakes, what walks or lies here has a floor that never moves. Every Ride has
## its own place up there; the other Rides are in it too, moving about beside it as they do in the world, so that one can
## step across. Only Traveller deals with it; everybody else asks the thing itself.

const HIGH := Vector3(0, 800, 0)
const APART := Vector3(80, 0, 0)        ## between the places of two Rides
const NEAR := 25.0                      ## metres: a copy of a Ride further off is not solid

var ride: Ride = null                   ## whose shapes these are
var among: Ride = null                  ## whose riders they are for: its own, or the other's
var beside: Array[Deck] = []            ## its own only: the copies of the others
var outline := AABB()                   ## all of the ride, seen from its origin

var _parts: Array[CollisionShape3D] = []
var _boxes: Array[AABB] = []


## Where the origin of a Ride is, up here.
static func origin_of(which: Ride) -> Vector3:
	return HIGH + APART * which.number


func setup(of: Ride, for_riders_of: Ride) -> void:
	ride = of
	among = for_riders_of
	top_level = true
	sync_to_physics = false
	process_physics_priority = 3        # (after every Ride, before whoever rides)
	collision_layer = Layers.DECK
	collision_mask = 0
	global_transform = Transform3D(Basis.IDENTITY, origin_of(among))
	set_physics_process(ride != among)
	for child: Node in ride.get_children():
		var part := child as CollisionShape3D
		if part == null:
			continue
		var copy := CollisionShape3D.new()
		copy.shape = part.shape
		copy.transform = part.transform
		add_child(copy)
		if part is RideDoor:
			(part as RideDoor).copies.append(copy)
		ride.copies.append([part, copy])
		_parts.append(copy)
		_boxes.append(part.shape.get_debug_mesh().get_aabb())
		var box := part.transform * _boxes[-1]
		outline = box if outline.size == Vector3.ZERO else outline.merge(box)


func _physics_process(_delta: float) -> void:
	var near := among.now.origin.distance_squared_to(ride.now.origin) < NEAR * NEAR
	collision_layer = Layers.DECK if near else 0
	if near:
		global_transform = Transform3D(Basis.IDENTITY, origin_of(among)) * (among.now.affine_inverse() * ride.now)


## Whether that place (seen from the origin of `among`) is over or under the ride's outline, or this far beside it.
func holds(at: Vector3, margin: float) -> bool:
	if collision_layer == 0:
		return false
	if ride != among:
		at = global_transform.affine_inverse() * (at + origin_of(among))
	return at.x > outline.position.x - margin and at.x < outline.end.x + margin \
			and at.z > outline.position.z - margin and at.z < outline.end.z + margin


## The nearest point of anything solid on it to somebody who stands there, this tall. All seen from the ride's origin.
func nearest_to(feet: Vector3, tall: float) -> Vector3:
	var best := Vector3.INF
	var how_far := INF
	for i in _parts.size():
		if _parts[i].disabled:
			continue
		var into := _parts[i].transform.affine_inverse()
		var middle := Vector3(feet.x, clampf(_parts[i].position.y, feet.y, feet.y + tall), feet.z)
		var point := _parts[i].transform * (into * middle).clamp(_boxes[i].position, _boxes[i].end)
		if point.distance_squared_to(middle) < how_far:
			how_far = point.distance_squared_to(middle)
			best = point
	return best
