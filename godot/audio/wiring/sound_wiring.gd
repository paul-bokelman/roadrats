class_name SoundWiring
extends Node
## Everything a run sounds like, joined to its place: one part for each system. The place adds it last:
##   add_child(SoundWiring.create(self))
## The parts only listen and look. None of them changes anything in the game.


var truck := TruckSounds.new()
var road := RoadSounds.new()
var parts := PartsSounds.new()
var cargo := CargoSounds.new()
var people := PeopleSounds.new()
var hands := HandSounds.new()
var world := WorldSounds.new()
var run := RunSounds.new()
var events := EventSounds.new()
var menu := MenuSounds.new()
var stops: Array[StopSounds] = []
var finds := FindSounds.new()

const TYRES: Dictionary[StringName, StringName] = {         ## Desert.surface -> what the tyres do on it
	&"tar": &"tyres_road", &"dirt": &"tyres_dirt", &"sand": &"tyres_sand", &"soft_sand": &"tyres_soft", &"rock": &"tyres_rock",
}
const TROUBLES: Dictionary[StringName, StringName] = {      ## RoadTrouble.kind -> the same, where the ground alone doesn't say it
	&"washboard": &"tyres_washboard", &"rocks": &"tyres_rock", &"sand": &"tyres_soft",
}
const BOGGED := 0.35                       ## RideWheels.bogged from which the tyres dig, whatever the ground is called

var _place: TripPlace


static func create(place: TripPlace) -> SoundWiring:
	var out := SoundWiring.new()
	out.name = "Sounds"
	out._place = place
	return out


func _ready() -> void:
	for part: SoundPart in [truck, road, parts, cargo, people, hands, world, run, events, menu, finds] as Array[SoundPart]:
		part.name = (part.get_script() as Script).get_global_name()
		add_child(part)
	var way := _place.way
	truck.setup(_place.truck)
	road.setup(_place.truck, _place.trailer, _under)
	parts.setup([_place.truck, _place.trailer])
	cargo.setup(_place)
	people.setup(_place.run, _place.player_of, _place.desert.surface)
	hands.setup(_place.truck)
	world.setup(way.road, _place.truck, _place.get_node_or_null("Air") as DesertAir, _is_no_time_for_birds, _place.run.day)
	for i in _place.stops.size():
		var part := StopSounds.new()
		part.name = "Stop%d" % i
		add_child(part)
		part.setup(_place.stops[i], way.def_of(way.slots[i]).id)
		stops.append(part)
	finds.setup(_place.finds.all())
	menu.setup(truck, _place.ending, stops[0])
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
	elif what is StartMenu:
		menu.follow(what as StartMenu)
	elif what is Keepers:
		(what as Keepers).mumbled.connect(people.keeper_speaks)


## What the truck's wheels roll on: the bridge's planks; where they sink, soft sand; a trouble of the road that has a voice
## of its own (washboard, rocks); else what the ground is.
func _under() -> StringName:
	var on := _place.truck.global_position
	var way := _place.way.road
	var metres := way.nearest(on)
	if way.is_over_ravine(metres):
		return &"tyres_planks"
	if _place.truck.wheels.bogged > BOGGED:
		return &"tyres_soft"
	var trouble := way.trouble_at(metres)
	if trouble != null and TROUBLES.has(trouble.kind) and way.distance(on) < Road.HALF_WIDTH + 1.5:
		return TROUBLES[trouble.kind]
	return TYRES.get(_place.desert.surface(on), &"tyres_dirt")


func _is_no_time_for_birds() -> bool:
	return _place.run.is_over()
