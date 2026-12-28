class_name PoleWreck
extends Node3D
## The wreck on the scrapyard's sign pole, as something that can come down: the truck or its trailer hitting the pole faster
## than a walk shakes it off, once. It falls beside the pole, on the side the truck is not, floors whoever stands under it,
## and lies there, solid, for the rest of the run. It finds what it is about beside it in the stop, by name: PoleCar (the
## kit piece) and SignScrap (the pole). The host decides; every machine shows it, and a late joiner finds it lying. Up
## there it runs nothing: its Touch area wakes it while a truck is right at the pole.

const TUNING: StopsTuning = preload("res://stops/stops_tuning.tres")
## Where it comes to lie, from the pole's foot, in the stop's metres, and which way it is turned (degrees): before the pole, behind it.
const LANDS: Array[Vector3] = [Vector3(-0.5, 0.0, 4.4), Vector3(0.2, 0.0, -2.6)]
const TURNED: Array[float] = [105.0, 172.0]
const TILT := Vector3(0.09, 0.0, 0.12)        ## radians: it never lands level

var fallen := false

var _stop: Stop
var _car: Node3D
var _spot := 0
var _near: Array[Ride] = []

@onready var _touch := $Touch as Area3D


func _ready() -> void:
	_stop = get_parent() as Stop
	_car = _stop.get_node_or_null(^"PoleCar") as Node3D
	var pole := _stop.get_node_or_null(^"SignScrap") as Node3D
	if pole != null:
		position = pole.position
	set_physics_process(false)
	_touch.body_entered.connect(_on_near.bind(true))
	_touch.body_exited.connect(_on_near.bind(false))
	Net.player_ready.connect(_tell_newcomer)


func _on_near(body: Node3D, is_near: bool) -> void:
	var ride := body as Ride
	if ride == null or fallen:
		return
	if is_near and ride not in _near:
		_near.append(ride)
	elif not is_near:
		_near.erase(ride)
	set_physics_process(Net.is_host() and not _near.is_empty())
	if is_near:
		_physics_process(0.0)


## Only while a truck is right at the pole.
func _physics_process(_delta: float) -> void:
	for ride: Ride in _near:
		if is_instance_valid(ride) and ride.velocity_at(global_position).length() >= TUNING.wreck_falls_from:
			knock_off(ride)
			return


## Host: it comes down now, on the side this ride is not (nobody: before the pole).
func knock_off(by: Ride = null) -> void:
	if fallen or _car == null or not Net.is_host():
		return
	var spot := 0
	if by != null and _lands(1).distance_to(by.global_position) > _lands(0).distance_to(by.global_position):
		spot = 1
	Net.tell_all(self, &"drop", [spot])


## Where it comes to lie, in the world.
func _lands(spot: int) -> Vector3:
	return _stop.global_transform * (position + LANDS[spot])


func _lying(spot: int) -> Transform3D:
	return Transform3D(Basis.from_euler(TILT + Vector3(0.0, deg_to_rad(TURNED[spot]), 0.0)), position + LANDS[spot])


# --- On every machine ---------------------------------------------------------------------------------------------------

func drop(spot: int) -> void:
	if fallen or _car == null:
		return
	_begin(spot)
	_solid(false)                         # (nothing is shoved about by it on its way down)
	var from := _car.transform
	var to := _lying(spot)
	var fall := create_tween()
	fall.tween_method(func(share: float) -> void: _car.transform = _between(from, to, share), 0.0, 1.0, TUNING.wreck_falls_for)
	fall.tween_callback(_landed)


## It lies there, without the fall: also what a late joiner is told.
func lies(spot: int) -> void:
	if fallen or _car == null:
		return
	_begin(spot)
	_car.transform = _lying(spot)


func _begin(spot: int) -> void:
	fallen = true
	_spot = spot
	_near.clear()
	set_physics_process(false)
	_touch.set_deferred(&"monitoring", false)


## It hangs a moment, tips, and then comes down faster and faster.
func _between(from: Transform3D, to: Transform3D, share: float) -> Transform3D:
	var down := share * share * share
	var along := smoothstep(0.0, 1.0, share)
	var at := Vector3(lerpf(from.origin.x, to.origin.x, along), lerpf(from.origin.y, to.origin.y, down), lerpf(from.origin.z, to.origin.z, along))
	return Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), along)), at)


func _landed() -> void:
	_solid(true)
	var at := _lands(_spot)
	if Net.is_host():
		for player: Player in Player.everyone:
			var from_it := (player.place().origin - at) * Vector3(1.0, 0.0, 1.0)
			if from_it.length() < TUNING.wreck_reach and absf(player.place().origin.y - at.y) < 2.5:
				var away := (from_it.normalized() if from_it.length() > 0.05 else Vector3.BACK) + Vector3.UP * 0.3
				var down := Hits.strike(player, away.normalized() * TUNING.wreck_blow)
				if down > 0.0:
					player.knock_down(down, away.normalized() * TUNING.wreck_shoves)
	if DisplayServer.get_name() != "headless":
		ThingBurst.at(self, at + Vector3.UP * 0.5, ThingDef.Stuff.METAL, 1.0)
		ThingBurst.at(self, at + Vector3.UP * 0.5, ThingDef.Stuff.GLASS, 1.0)
	_stop.wreck_fell.emit(at)


func _solid(on: bool) -> void:
	for shape: CollisionShape3D in _car.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred(&"disabled", not on)


func _tell_newcomer(id: int) -> void:
	if fallen and Net.is_host():
		Net.tell(id, self, &"lies", [_spot])
