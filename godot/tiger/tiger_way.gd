class_name TigerWay
extends RefCounted
## The tiger's way to somewhere on the rig, on the host: over the spots of TigerGround, and one leap at a time where they part.

var _tiger: Tiger
var _tuning: TigerTuning
var _spots: PackedVector3Array = []         ## still to walk, seen from what it is on
var _leap := Vector2i(-1, -1)               ## then
var _gathers := 0.0                         ## how long it has crouched before that leap


func _init(tiger: Tiger) -> void:
	_tiger = tiger
	_tuning = Tiger.TUNING


func clear() -> void:
	_spots = PackedVector3Array()
	_leap = Vector2i(-1, -1)
	_gathers = 0.0


func is_none() -> bool:
	return _spots.is_empty()


## Crouched to leap: then it doesn't think again.
func is_gathering() -> bool:
	return _gathers > 0.0


## To anywhere it can walk to from here.
func wander() -> void:
	var ground := _tiger.ground
	if ground.places.is_empty():
		return
	var here := ground.nearest(_tiger.ride, _tiger.moves.at(), 0.9)
	var to := randi() % ground.places.size()
	if here >= 0 and ground.parts[to] == ground.parts[here]:
		_leap = Vector2i(-1, -1)
		_spots = ground.way(here, to)


## The spot to stand on for something in the world, on whichever Ride that is; -1: none.
func spot_near(at: Vector3, within: float) -> int:
	var best := -1
	var least := within
	for ride: Ride in Ride.all:
		var there := ride.global_transform.affine_inverse() * at
		var spot := _tiger.ground.nearest(ride, there, within)
		if spot >= 0 and _tiger.ground.places[spot].distance_to(there) < least:
			least = _tiger.ground.places[spot].distance_to(there)
			best = spot
	return best


## Plans the way to a place in the world, over leaps if need be. Returns false if there is none.
func plan(to: Vector3, within: float) -> bool:
	var ground := _tiger.ground
	var here := ground.nearest(_tiger.ride, _tiger.moves.at(), 0.9)
	var there := spot_near(to, within)
	_leap = Vector2i(-1, -1)
	_spots = PackedVector3Array()
	if here < 0 or there < 0:
		return false
	if ground.parts[here] != ground.parts[there]:
		_leap = ground.leap(ground.parts[here], ground.parts[there])
		if _leap.x < 0:
			return false
		there = _leap.x
	_spots = ground.way(here, there)
	return true


## Along the way. Returns true at its end (after the leap, if there was one, a new plan is needed).
func follow(fast: float, delta: float, ends_at := 0.12) -> bool:
	while _spots.size() > 1 and flat_to(_spots[0]) < 0.45:
		_spots.remove_at(0)
	if _spots.is_empty():
		_tiger.moves.stand(delta)
		return true
	if _leap.x >= 0 and _spots.size() == 1 and flat_to(_spots[0]) < 0.3:
		_gather(delta)
		return false
	if _spots.size() == 1 and flat_to(_spots[0]) < ends_at:
		_tiger.moves.stand(delta)
		return true
	_tiger.moves.go(_spots[0], fast, delta)
	return false


## Before a leap: it looks where it goes, and sinks. The other side may have moved, or be out of reach by now.
func _gather(delta: float) -> void:
	var ground := _tiger.ground
	var onto := ground.rides[_leap.y]
	var to := _tiger.frame().affine_inverse() * ground.in_world(_leap.y)
	_tiger.moves.stand(delta, to, 2.0)
	_tiger.low = move_toward(_tiger.low, 1.0, delta * 5.0)
	if absf(_tiger.moves.off_from(to)) > 0.35:
		return
	_gathers += delta
	if _gathers < _tuning.gathers_seconds:
		return
	_gathers = 0.0
	if Vector2(to.x, to.z).distance_to(Vector2(_tiger.moves.at().x, _tiger.moves.at().z)) < _tuning.leap_far + 0.5 and not onto.is_tipped():
		_tiger.moves.leap(onto, ground.places[_leap.y])
	_spots = PackedVector3Array()
	_leap = Vector2i(-1, -1)


func flat_to(to: Vector3) -> float:
	return Vector2(to.x - _tiger.moves.at().x, to.z - _tiger.moves.at().z).length()
