class_name RideLook
extends Node3D
## What is seen of a Ride: a scene with this script (the truck: TruckLook), the Look node in its scene, the one place to
## change it for the real model. The Ride puts it where it is drawn; this only moves its wheels and doors.

const DOOR_SECONDS := 0.35

@export var wheels: Array[Node3D] = []      ## in the order of Ride.wheel_middles; their origin is their middle
@export var doors: Array[Node3D] = []       ## in the order of the Ride's RideDoors; where they are when shut, origin in the shape's middle

var _open := PackedFloat32Array()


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
