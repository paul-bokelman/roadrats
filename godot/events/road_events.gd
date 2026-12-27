class_name RoadEvents
extends Node3D
## What happens on the way of one run: the stampede, the dust devil, the bridge. One node in the place, on every machine.
##   var events := RoadEvents.new(); events.name = "Events"; add_child(events); events.setup(desert, truck, trailer)
## The host begins each one when the truck comes near its slot on the road.

signal cargo_battered(speed: float)         ## host: something ran into the trailer, metres a second. For the straps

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
	stampede.trailer_hit.connect(cargo_battered.emit)
	devil.trailer_hit.connect(cargo_battered.emit)
	EventsRehearsal.hold(self)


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
