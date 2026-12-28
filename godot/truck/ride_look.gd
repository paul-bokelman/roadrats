class_name RideLook
extends Node3D
## What is seen of a Ride: a scene with this script (the truck: TruckLook), the Look node in its scene, the one place to
## change it for the real model. The Ride puts it where it is drawn; this only moves its wheels and doors.

const DOOR_SECONDS := 0.35

@export var wheels: Array[Node3D] = []      ## in the order of Ride.wheel_middles; their origin is their middle
@export var doors: Array[Node3D] = []       ## in the order of the Ride's RideDoors; where they are when shut, origin in the shape's middle

var _open := PackedFloat32Array()
var _heights := PackedFloat32Array()
var _rattle := 0.0                          ## 0 to 1: how hard all of it shakes now
var _rattling := 0.0                        ## seconds of it


## Its lamps are on or off: every node of the model whose name ends in _glow is a lit lens, shown only then.
func light(on: bool) -> void:
	for glow: Node3D in find_children("*_glow", "Node3D", true, false):
		glow.visible = on


func show_parts(ride: Ride, delta: float) -> void:
	for i in wheels.size():
		var wheel := ride.wheels.wheels[i]
		var middle := wheel.at + Vector3.UP * wheel.height
		wheels[i].position = Vector3(middle.x, lerpf(wheels[i].position.y, middle.y, 1.0 - exp(-40.0 * delta)), middle.z)
		wheels[i].basis = Basis(Vector3.UP, -ride.wheels.angle() if wheel.front else 0.0) * Basis(Vector3.RIGHT, wheel.spin) * Basis(Vector3.BACK, wheel.wobble)
	_open.resize(doors.size())
	for i in doors.size():
		var to := 1.0 if ride.doors[i].is_open else 0.0
		_open[i] = move_toward(_open[i], to, delta / DOOR_SECONDS)
		doors[i].transform = ride.doors[i].turned(smoothstep(0.0, 1.0, _open[i]))


## How all of it is shaken in this picture, seen from where it is drawn: its wheels hammer up and down under it faster than
## its springs let the body follow (a washboard, rocks), and that is seen as a rattle of everything, never felt by who rides.
func rattled(ride: Ride, delta: float) -> Transform3D:
	var numbers := ride.numbers
	var speed := 0.0
	_heights.resize(ride.wheels.wheels.size())
	for i in _heights.size():
		var wheel := ride.wheels.wheels[i]
		if wheel.on_ground and delta > 0.0:
			speed += absf(wheel.height - _heights[i]) / delta
		_heights[i] = wheel.height
	var to := clampf(inverse_lerp(numbers.rattles_from, numbers.rattles_full, speed / maxf(_heights.size(), 1.0)), 0.0, 1.0)
	_rattle = lerpf(_rattle, to, 1.0 - exp(-(14.0 if to > _rattle else 5.0) * delta))
	if _rattle < 0.02:
		return Transform3D.IDENTITY
	_rattling += delta
	var turn := Vector3(sin(_rattling * 83.0 + 2.0), 0.0, sin(_rattling * 59.0 + 1.0)) * deg_to_rad(numbers.rattle_turns) * _rattle
	var up := (sin(_rattling * 71.0) * 0.6 + sin(_rattling * 113.0) * 0.4) * numbers.rattle_lifts * _rattle
	return Transform3D(Basis.from_euler(turn), Vector3.UP * up)
