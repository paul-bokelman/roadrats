class_name RoadEvents
extends Node3D
## What happens on the way of one run: the stampede, the dust devil, the bridge. One node in the place, on every machine.
##   var events := RoadEvents.new(); events.name = "Events"; add_child(events); events.setup(desert, truck, trailer)
## The host begins each one when the truck comes near its slot on the road.

const T: EventsTuning = preload("res://events/events_tuning.tres")
const LOOKS_EVERY := 0.2                    ## seconds
const PAST := 30.0                          ## metres behind its middle that an event still begins

var stampede := Stampede.new()
var devil := DustDevil.new()
var bridge := Bridge.new()

var _desert: Desert
var _truck: Truck
var _wait := 0.0


func setup(desert: Desert, truck: Truck, trailer: Trailer) -> void:
	_desert = desert
	_truck = truck
	stampede.name = "Stampede"
	devil.name = "DustDevil"
	bridge.name = "Bridge"
	for plain: Node in get_tree().get_nodes_in_group(RavineDeck.GROUP):
		plain.queue_free()
	add_child(stampede)
	add_child(devil)
	add_child(bridge)
	stampede.setup(desert, truck, trailer, desert.road.slot(&"stampede").metres)
	devil.setup(desert, truck, trailer, desert.road.slot(&"dust_devil").metres)
	bridge.setup(desert, truck, trailer)
	var grazers := Grazers.new()
	add_child(grazers)
	grazers.setup(desert, stampede.metres)
	if DisplayServer.get_name() != "headless":
		_bring_life(desert, truck)
	EventsRehearsal.hold(self)


## A little life, only to be seen: vultures over the ravine and over something far off the road, tumbleweeds in gusts,
## the dust of somebody who drives on the far side of the valley.
## (The cattle that graze before the herd's stretch are solid, so they stand on every machine.)
func _bring_life(desert: Desert, truck: Truck) -> void:
	var road := desert.road
	var ravine := road.slot(&"ravine").place
	add_child(Vultures.over(ravine.origin + ravine.basis.x * 26.0, 5, 38.0, 40.0, road.seed_))        # (low: from the seat the sky ends 15 degrees up)
	var far := road.at(clampf(devil.metres - 320.0, 0.0, road.length))
	var carcass := far.origin - far.basis.x * 120.0
	carcass.y = desert.height(carcass.x, carcass.z)
	add_child(Vultures.over(carcass, 3, 34.0, 30.0, road.seed_ + 1))
	var weeds := Tumbleweeds.new()
	add_child(weeds)
	weeds.setup(desert, truck)
	var plume := FarPlume.new()
	add_child(plume)
	plume.setup(desert, truck)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _truck == null:
		return
	_wait = LOOKS_EVERY
	bridge.set_awake(_is_near(bridge.global_position, T.wakes_at))
	if not Net.is_host() or (stampede.seconds >= 0.0 and devil.seconds >= 0.0):
		return
	var along := _desert.road.nearest(_truck.global_position)
	_look(stampede, along, T.stampede_from)
	_look(devil, along, T.devil_from)


func _look(event: RoadEvent, along: float, from: float) -> void:
	if along > event.metres - from and along < event.metres + PAST:
		event.begin()


func _is_near(place: Vector3, metres: float) -> bool:
	for ride: Ride in Ride.all:
		if ride.global_position.distance_squared_to(place) < metres * metres:
			return true
	for player: Player in Player.everyone:
		if player.global_position.distance_squared_to(place) < metres * metres:
			return true
	return false
