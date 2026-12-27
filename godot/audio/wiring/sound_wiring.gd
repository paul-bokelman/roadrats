class_name SoundWiring
extends Node
## Everything a run sounds like, joined to its place: one part for each system. The place adds it last:
##   add_child(SoundWiring.create(self))
## The parts only listen and look. None of them changes anything in the game.

static var waiting: Array[String] = []     ## signals that aren't there yet: their sounds are missing

var truck := TruckSounds.new()
var road := RoadSounds.new()
var tiger := TigerSounds.new()
var people := PeopleSounds.new()
var world := WorldSounds.new()
var run := RunSounds.new()
var events := EventSounds.new()
var stops: Array[StopSounds] = []

var _place: TripPlace


static func create(place: TripPlace) -> SoundWiring:
	var out := SoundWiring.new()
	out.name = "Sounds"
	out._place = place
	return out


## Listens to a signal that its owner may not have made yet. Whether it is there.
static func hear(who: Object, what: StringName, then: Callable) -> bool:
	if who.has_signal(what):
		who.connect(what, then)
	elif String(what) not in waiting:
		waiting.append(String(what))
	return who.has_signal(what)


func _ready() -> void:
	for part: SoundPart in [truck, road, tiger, people, world, run, events] as Array[SoundPart]:
		part.name = (part.get_script() as Script).get_global_name()
		add_child(part)
	var way := _place.way
	truck.setup(_place.truck)
	road.setup(_place.truck, _place.trailer, _under)
	tiger.setup(_place.tiger, _place.cargo, _place.run)
	people.setup(_place.run, _place.player_of)
	world.setup(way.road, _place.truck, _place.get_node_or_null("Air") as DesertAir, _is_no_time_for_birds)
	for i in _place.stops.size():
		var part := StopSounds.new()
		part.name = "Stop%d" % i
		add_child(part)
		part.setup(_place.stops[i], TripWay.def_of(way.road.stops[i]).id)
		stops.append(part)
	_place.child_entered_tree.connect(_on_joined)
	for child: Node in _place.get_children():
		_on_joined(child)
	run.setup(_place.run, _place.truck, _place.trailer, truck, stops, str(Net.me().slot))


## Some systems join the place after the sounds do.
func _on_joined(what: Node) -> void:
	if what is RoadEvents:
		events.setup.call_deferred(what as RoadEvents)
	elif what is Effects:
		people.follow(what as Effects)


## What the truck's wheels roll on.
func _under() -> StringName:
	var on := _place.truck.global_position
	var way := _place.way.road
	var metres := way.nearest(on)
	if way.is_over_ravine(metres):
		return &"tyres_planks"
	if way.distance(on) > Road.HALF_WIDTH + 0.5:
		return &"tyres_sand" if way.kind_at(metres) != RoadStretch.Kind.SLOT else &"tyres_dirt"
	return &"tyres_road" if way.paved[clampi(roundi(metres / Road.STEP), 0, way.paved.size() - 1)] == 1 else &"tyres_dirt"


func _is_no_time_for_birds() -> bool:
	return _place.run.tiger.mood() >= RunTiger.Mood.ANGRY
