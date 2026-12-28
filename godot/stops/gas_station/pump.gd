class_name Pump
extends Node3D
## The gas pump that works, as something that can go up: the truck or its trailer touching it faster than a walk sets it off,
## once. A fireball, everybody near is floored, loose things fly, the truck is knocked as in a crash, and there is no more
## gas at this stop. It finds what it is about beside it in the stop, by name: GasPump (the kit piece), PumpHose, Goods/Gas.
## The host decides; every machine shows it, and a late joiner finds it burnt out. Whole, it runs nothing: its Touch area
## wakes it while a truck is right at it.

const TUNING: StopsTuning = preload("res://stops/stops_tuning.tres")
const FIRE: PackedScene = preload("res://stops/gas_station/pump_fire.tscn")
const BURNT := "res://kit/stops/gas_pump_burnt.tscn"
const HIGH := 1.0                    ## metres above its foot: where the blast comes from
const OVERHANG := 1.0                ## metres a ride reaches beyond its wheels

var blown := false

var _stop: Stop
var _near: Array[Ride] = []

@onready var _touch := $Touch as Area3D


func _ready() -> void:
	_stop = get_parent() as Stop
	var pump := _stop.get_node_or_null(^"GasPump") as Node3D
	if pump != null:
		global_transform = pump.global_transform
	(($Touch/Shape as CollisionShape3D).shape as BoxShape3D).size += Vector3.ONE * TUNING.pump_touch * 2.0
	set_physics_process(false)
	_touch.body_entered.connect(_on_near.bind(true))
	_touch.body_exited.connect(_on_near.bind(false))
	Net.player_ready.connect(_tell_newcomer)


func _on_near(body: Node3D, is_near: bool) -> void:
	var ride := body as Ride
	if ride == null or blown:
		return
	if is_near and ride not in _near:
		_near.append(ride)
	elif not is_near:
		_near.erase(ride)
	set_physics_process(Net.is_host() and not _near.is_empty())
	if is_near:
		_physics_process(0.0)


## Only while a truck is within a hand of it.
func _physics_process(_delta: float) -> void:
	for ride: Ride in _near:
		if is_instance_valid(ride) and ride.velocity_at(global_position).length() >= TUNING.pump_blows_from:
			set_off()
			return


## Host: it goes up now, whatever touched it.
func set_off() -> void:
	if blown or not Net.is_host():
		return
	Net.tell_all(self, &"blow", [])
	var from := global_position + Vector3.UP * HIGH
	var ball := SphereShape3D.new()
	ball.radius = TUNING.blast_reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, from)
	query.collision_mask = Layers.PEOPLE | Layers.THINGS
	var struck: Dictionary[Node, bool] = {}
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 64):
		var body := hit[&"collider"] as Node3D
		var whom: Node = Player.of(body)
		if whom == null:
			whom = Thing.of_node(body)
		if whom == null or struck.has(whom):
			continue
		struck[whom] = true
		var thing := whom as Thing
		var weighs := TUNING.blast_blow if thing == null else thing.def.mass * TUNING.blast_throws
		Hits.strike(whom, _away(from, body.global_position + Vector3.UP * 0.4, 0.5) * weighs)
	for ride: Ride in Ride.all:
		var much := _left(from.distance_to(_nearest_of(ride, from)))
		if much > 0.0:
			ride.knock(TUNING.blast_knock * much, from)


## Which way the blast throws what is there, and how much of it is left at that distance (1 at the pump, 0 out of reach).
func _away(from: Vector3, to: Vector3, lift: float) -> Vector3:
	var way := (to - from) * Vector3(1.0, 0.0, 1.0)
	way = way.normalized() if way.length() > 0.05 else Vector3.BACK
	return (way + Vector3.UP * lift).normalized() * _left(from.distance_to(to))


func _left(metres: float) -> float:
	return clampf(1.0 - metres / TUNING.blast_reach, 0.0, 1.0)


## The point of a ride that is nearest to a place: of the box round its wheels, with what hangs over them.
func _nearest_of(ride: Ride, to: Vector3) -> Vector3:
	if ride.wheel_middles.is_empty():
		return ride.global_position
	var box := AABB(ride.wheel_middles[0], Vector3.ZERO)
	for middle: Vector3 in ride.wheel_middles:
		box = box.expand(middle)
	box = box.grow(OVERHANG)
	return ride.global_transform * (ride.global_transform.affine_inverse() * to).clamp(box.position, box.end)


# --- On every machine ---------------------------------------------------------------------------------------------------

func blow() -> void:
	if blown:
		return
	burnt_out()
	var from := global_position + Vector3.UP * HIGH
	for ride: Ride in Ride.all:           # (whoever moves a ride is the one who may push it)
		var hit := _nearest_of(ride, from)
		var push := _away(from, ride.global_position, 0.2).normalized() * _left(from.distance_to(hit))
		if ride.synced != null and ride.synced.is_mine() and not push.is_zero_approx():
			ride.apply_impulse(push * ride.mass * TUNING.blast_push, (hit - ride.global_position) * 0.5)
	if DisplayServer.get_name() != "headless":
		var fire := FIRE.instantiate() as PumpFire
		add_child(fire)
		fire.burn(TUNING.burns)
		ThingBurst.at(self, from, ThingDef.Stuff.METAL, 1.0)
		ThingBurst.at(self, from, ThingDef.Stuff.GLASS, 1.0)
	_stop.pump_blew.emit(global_position)


## What is left of it, without the bang: also what a late joiner is told.
func burnt_out() -> void:
	if blown:
		return
	blown = true
	_near.clear()
	set_physics_process(false)
	_touch.set_deferred(&"monitoring", false)
	_stop.gas_gone = true
	var pump := _stop.get_node_or_null(^"GasPump") as Node3D
	if pump != null and ResourceLoader.exists(BURNT):
		var stump := (load(BURNT) as PackedScene).instantiate() as Node3D
		stump.name = "GasPumpBurnt"
		stump.transform = pump.transform
		_stop.add_child(stump)
		pump.queue_free()
	elif pump != null:
		pump.visible = false          # (what is left of it still stands in the way)
	var hose := _stop.get_node_or_null(^"PumpHose")
	if hose != null:
		hose.queue_free()
	var gas := _stop.get_node_or_null(^"Goods/Gas")      # (the nozzle, and with it whatever offered gas there)
	if gas != null:
		for child: Node in gas.get_children():
			child.queue_free()


func _tell_newcomer(id: int) -> void:
	if blown and Net.is_host():
		Net.tell(id, self, &"burnt_out")
