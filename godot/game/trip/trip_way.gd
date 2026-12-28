class_name TripWay
extends RefCounted
## The road as the rules count it: metres from the middle of the start, where theirs begin at 0. Which stop stands in which
## slot is decided here.

## What stands at the two ends, and what may stand between: the gas station always, the others by the seed (StopDef ids).
const ENDS: Dictionary[StringName, StringName] = {&"start": &"pit_stop", &"buyer": &"buyer"}
const ALWAYS := &"gas_station"
const OTHERS: Array[StringName] = [&"scrapyard", &"diner", &"stall"]
const BETWEEN := 3                        ## stops a run, between the start and the buyer
const EVENTS: Dictionary[StringName, String] = {
	&"stampede": "The cattle", &"dust_devil": "The dust devil", &"ravine": "The bridge",
}
const JUMPS := 60.0                       ## metres: a nearest point this far from the last may be another leg of the road
const STAYS := 30.0                       ## and isn't believed while the truck is this near to where it was

var road: Road
var slots: Array[RoadSlot] = []           ## the road's places for stops that this run uses, as the rules count them
var _stands: Dictionary[StringName, StringName] = {}      ## by slot: the StopDef that stands there
var _start := 0.0
var _last := 0.0


func _init(the_road: Road, the_seed := 0) -> void:
	road = the_road
	_start = road.slot(&"start").metres
	var between := chosen(the_seed)
	for slot: RoadSlot in road.stops:
		if ENDS.has(slot.id):
			_stands[slot.id] = ENDS[slot.id]
		elif not between.is_empty():
			_stands[slot.id] = between.pop_front()
		else:
			continue                          # (a place the road still keeps, and this run leaves empty)
		slots.append(slot)


## The stops between the start and the buyer, in order: two of the three others, and the gas station first or second, so
## that a tank and the spare can always reach it.
static func chosen(the_seed: int) -> Array[StringName]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([the_seed, &"stops"])
	var out := OTHERS.duplicate()
	out.remove_at(dice.randi_range(0, out.size() - 1))
	if dice.randf() < 0.5:
		out.reverse()
	out.insert(dice.randi_range(0, 1), ALWAYS)
	return out.slice(0, BETWEEN)


func def_of(slot: RoadSlot) -> StopDef:
	return Content.find(&"stop", _stands[slot.id]) as StopDef


## The number of the stop of that kind (StopDef id), as the rules count them, or -1: this run has none.
func stop_of(def: StringName) -> int:
	for i in slots.size():
		if _stands[slots[i].id] == def:
			return i
	return -1


func route() -> RunRoute:
	var places: Array[RunRoute.Place] = []
	for slot: RoadSlot in slots:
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
