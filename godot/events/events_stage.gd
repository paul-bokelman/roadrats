class_name EventsStage
extends Node3D
## A run's desert with the rig, its load roped to the trailer, somebody to play and the road events, without rules, stops
## or menus: for the tests, the net test and the films. The rig stands on the road before one of the events; go() lets it
## drive itself. load_state() says what is left of the load's ropes, parts_off() what the rig has lost.

const AIR := "res://look/desert_air.tscn"
const STATUE := "res://cargo/statue.tscn"
const CARGO := "res://cargo/cargo.gd"
const CRATE := "res://truck/heavy_box.tscn"

var event := &"stampede"
var before := 100.0                          ## metres that the rig stands before the event's middle
var with_seed := 1
var is_seen := false                         ## with light and sky
var day := 0.0                               ## 0 midday, 0.6 golden hour, 1 night: when it is seen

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
		var air := (load(AIR) as PackedScene).instantiate()
		add_child(air)
		if &"day" in air:
			air.set(&"day", day)
		else:
			air.set(&"evening", clampf(day / 0.6, 0.0, 1.0))
	desert.name = "Desert"
	add_child(desert)
	desert.build(with_seed)
	truck = (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	trailer = (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	var has_statue := ResourceLoader.exists(STATUE) and ResourceLoader.exists(CARGO)
	if has_statue:
		var made := (load(STATUE) as PackedScene).instantiate()
		cargo = made as LooseThing
		if cargo == null:                    # (its script doesn't compile just now: a crate stands in)
			made.free()
			has_statue = false
	if not has_statue:
		cargo = (load(CRATE) as PackedScene).instantiate() as LooseThing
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
	if has_statue:                           # (the statue, roped to the trailer as a run begins: Cargo, with nobody keeping count)
		var keeps := (load(CARGO) as GDScript).new() as Node
		keeps.name = "Cargo"
		add_child(keeps)
		keeps.call(&"setup", null, cargo, trailer)
		keeps.call(&"place_roped")
	else:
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


## What has come off the truck and the trailer: the parts' ids.
func parts_off() -> Array[StringName]:
	var out: Array[StringName] = []
	for ride: Ride in [truck, trailer]:
		var parts: Variant = ride.get(&"parts")
		if parts != null and (parts as Object).has_method(&"off"):
			out.append_array((parts as Object).call(&"off"))
	return out


## What holds the load: "2 ropes (0.0, 0.4)", "loose on the trailer", "off".
func load_state() -> String:
	var lashing := cargo.get_node_or_null(^"Lashing")
	if cargo.ride == null:
		return "off the rig"
	if lashing == null or lashing.call(&"count") == 0:
		return "loose on the %s" % ("trailer" if cargo.ride == trailer else "truck")
	var loose: Array[String] = []
	for rope: int in lashing.call(&"room"):
		if lashing.call(&"looseness", rope) >= 0.0:
			loose.append("%.1f" % lashing.call(&"looseness", rope))
	return "%d ropes (%s loose)" % [loose.size(), ", ".join(loose)]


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
