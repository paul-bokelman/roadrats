class_name TripWay
extends RefCounted
## The road as the rules count it: metres from the middle of the start, where theirs begin at 0. Which stop stands in which
## slot is decided here.

## The stops by their slot on the road, in order (StopDef ids).
const STOPS: Dictionary[StringName, StringName] = {
	&"start": &"pit_stop", &"stop_1": &"gas_station", &"stop_2": &"scrapyard", &"stop_3": &"diner", &"stop_4": &"stall", &"buyer": &"buyer",
}
const EVENTS: Dictionary[StringName, String] = {
	&"stampede": "The cattle", &"dust_devil": "The dust devil", &"ravine": "The bridge",
}
const JUMPS := 60.0                       ## metres: a nearest point this far from the last may be another leg of the road
const STAYS := 30.0                       ## and isn't believed while the truck is this near to where it was

var road: Road
var _start := 0.0
var _last := 0.0


func _init(the_road: Road) -> void:
	road = the_road
	_start = road.slot(&"start").metres


static func def_of(slot: RoadSlot) -> StopDef:
	return Content.find(&"stop", STOPS[slot.id]) as StopDef


func route() -> RunRoute:
	var places: Array[RunRoute.Place] = []
	for slot: RoadSlot in road.stops:
		var def := def_of(slot)
		places.append(RunRoute.Place.stop(def.kind, def.title, slot.metres - _start))
	for slot: RoadSlot in road.events:
		places.append(RunRoute.Place.event(slot.id, EVENTS[slot.id], slot.metres - _start))
	places.sort_custom(func(a: RunRoute.Place, b: RunRoute.Place) -> bool: return a.metres < b.metres)
	return RunRoute.new(places)


## Where something is along the route.
func metres(position: Vector3) -> float:
	return road.nearest(position) - _start


## The same for the truck, which never leaps from one leg of a switchback to the next.
func truck_metres(position: Vector3) -> float:
	var now := metres(position)
	if absf(now - _last) > JUMPS and spot(_last).origin.distance_to(position) < STAYS:
		return _last
	_last = now
	return now


## The road there: the route's metres again.
func spot(along: float) -> Transform3D:
	return road.at(along + _start)
