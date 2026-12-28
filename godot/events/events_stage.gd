class_name EventsStage
extends Node3D
## A run's desert with the rig, somebody to play and the road events, without rules, stops or menus: for the tests, the net
## test and the films. The rig stands on the road before one of the events; go() lets it drive itself.

const AIR := "res://look/desert_air.tscn"

var event := &"stampede"
var before := 100.0                          ## metres that the rig stands before the event's middle
var with_seed := 1
var is_seen := false                         ## with light and sky

var desert := Desert.new()
var truck: Truck
var trailer: Trailer
var cargo: LooseThing
var players := Players.new()
var things := Things.new()
var events := RoadEvents.new()
var driver: RoadDriver = null
var me: Player:
	get: return players.me()


static func make(of: StringName, metres_before: float, seen := false, a_seed := 1) -> EventsStage:
	var out := EventsStage.new()
	out.name = "Stage"
	out.event = of
	out.before = metres_before
	out.is_seen = seen
	out.with_seed = a_seed
	return out


func _ready() -> void:
	if is_seen:
		add_child((load(AIR) as PackedScene).instantiate())
	desert.name = "Desert"
	add_child(desert)
	desert.build(with_seed)
	truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	cargo = (load("res://truck/heavy_box.tscn") as PackedScene).instantiate() as LooseThing
	add_child(truck)
	add_child(trailer)
	add_child(cargo)
	things.name = "Things"
	add_child(things)
	players.name = "Players"
	var mark := Marker3D.new()
	players.add_child(mark)
	add_child(players)
	Hands.give_all(players)
	for thing: Node3D in [truck, trailer, cargo, me]:
		if thing != null:
			desert.follow(thing)
	place(before)
	cargo.put_on(trailer, Transform3D(Basis.IDENTITY, Vector3(0.0, trailer.deck_height + 0.02, 0.0)))
	if me != null:
		me.local.input.script_intent = PlayerIntent.new()
		me.local.view.far = Desert.SIGHT
		stand(me, before - 8.0, 2.5)
	events.name = "Events"
	add_child(events)
	events.setup(desert, truck, trailer)


func _spot(metres_before: float) -> Transform3D:
	return desert.road.at(desert.road.slot(event).metres - metres_before)


## The rig on the road there, standing.
func place(metres_before: float) -> void:
	var there := _spot(metres_before)
	desert.prepare(there.origin)
	truck.put_at(Transform3D(Basis.looking_at(Vector3(there.basis.z.x, 0.0, there.basis.z.z)), there.origin + Vector3.UP * 0.15))
	trailer.put_behind(truck)


## Somebody on the ground there, so many metres right of the road's middle.
func stand(player: Player, metres_before: float, right: float) -> void:
	var there := _spot(metres_before)
	var at := there.origin + there.basis.x * right
	desert.prepare_solid(at)
	at.y = desert.height(at.x, at.z) + 0.1
	player.put_at(Transform3D(Basis.IDENTITY, at))
	player.yaw = there.basis.get_euler().y


func ride(player: Player, left: float, front: float, on: Ride) -> void:
	player.put_on(on, Transform3D(Basis.IDENTITY, Vector3(left, on.deck_height + 0.02, front)))
	player.yaw = PI


## It drives off by itself, this fast at most.
func go(top: float) -> void:
	if driver == null:
		driver = RoadDriver.new()
		add_child(driver)
		var from := desert.road.nearest(truck.global_position)
		driver.setup(truck, trailer, desert.road, from)
	driver.top = top


## Somebody else on this machine, who does what his intent says.
func person(slot := 1) -> Player:
	var made := Player.create(slot, slot + 1)
	add_child(made)
	made.local.input.script_intent = PlayerIntent.new()
	desert.follow(made)
	return made
