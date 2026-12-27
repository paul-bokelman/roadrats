class_name RunRoute
## The road as far as the rules need it: what lies along it and how far from the start, in metres driven. Made by the
## road, given to Run.start(). It never changes during a run.
##   RunRoute.new([Place.stop(&"pit_stop", "Pit stop", 0), Place.event(&"bridge", "Rickety bridge", 5200), ...])
## The first place is the stop where the run starts, at 0; the last is the buyer. Stops are counted from 0, events apart.
## What a kind of stop sells is RunTuning.sells.


class Place:
	var kind: StringName
	var title: String       ## what players read
	var metres: float
	var is_stop: bool

	static func stop(the_kind: StringName, the_title: String, at: float) -> Place:
		return _make(the_kind, the_title, at, true)

	static func event(the_kind: StringName, the_title: String, at: float) -> Place:
		return _make(the_kind, the_title, at, false)

	static func _make(the_kind: StringName, the_title: String, at: float, stops: bool) -> Place:
		var place := Place.new()
		place.kind = the_kind
		place.title = the_title
		place.metres = at
		place.is_stop = stops
		return place


var places: Array[Place] = []
var stops: Array[Place] = []       ## only the stops
var events: Array[Place] = []      ## only the events


func _init(all: Array[Place]) -> void:
	places = all
	for place: Place in all:
		(stops if place.is_stop else events).append(place)


## Starts at 0 and ends at a stop, in order.
func is_sound() -> bool:
	if stops.size() < 2 or places[0] != stops[0] or places[-1] != stops[-1] or places[0].metres != 0.0:
		return false
	for i in range(1, places.size()):
		if places[i].metres < places[i - 1].metres:
			return false
	return stops[-1].metres > 0.0


func buyer() -> Place:
	return stops[-1]


## The number of the stop whose surroundings this is in, or -1.
func stop_at(metres: float, reach: float) -> int:
	for i in stops.size():
		if absf(stops[i].metres - metres) <= reach:
			return i
	return -1


## Where that is, for people: "Rickety bridge" or "320 m before Diner".
func describe(metres: float, near: float) -> String:
	for place: Place in places:
		if absf(place.metres - metres) <= near:
			return place.title
	for stop: Place in stops:
		if stop.metres > metres:
			return "%d m before %s" % [roundi(stop.metres - metres), stop.title]
	return "%d m past %s" % [roundi(metres - buyer().metres), buyer().title]


func to_data() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for place: Place in places:
		out.append({"kind": String(place.kind), "title": place.title, "metres": place.metres, "stop": place.is_stop})
	return out


## null if the data is no good.
static func from_data(data: Array) -> RunRoute:
	var all: Array[Place] = []
	for each: Variant in data:
		var reader := PlainReader.new(each)
		all.append(Place._make(StringName(reader.text("kind")), reader.text("title"), reader.number("metres"), reader.flag("stop")))
		if not reader.ok:
			return null
	var route := RunRoute.new(all)
	return route if route.is_sound() else null
