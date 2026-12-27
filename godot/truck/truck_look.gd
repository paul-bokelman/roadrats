class_name TruckLook
extends Node3D
## What is seen of the truck: a scene with this script, named by the Look node in truck.tscn (the one place to change it for
## the real model). The truck puts it where it is drawn; this only moves its wheels.

@export var wheels: Array[Node3D] = []      ## in the order of Truck.wheel_middles; their origin is their middle
@export var steering_wheel: Node3D

const WHEEL_TURNS := 2.6                    ## radians of the steering wheel, all the way to one side


func show_wheels(drive: TruckDrive, delta: float) -> void:
	for i in wheels.size():
		var wheel := drive.wheels[i]
		var middle := wheel.at + Vector3.UP * wheel.height
		wheels[i].position = Vector3(middle.x, lerpf(wheels[i].position.y, middle.y, 1.0 - exp(-40.0 * delta)), middle.z)
		wheels[i].basis = Basis(Vector3.UP, -drive.angle() if wheel.front else 0.0) * Basis(Vector3.RIGHT, wheel.spin)
	if steering_wheel != null:
		steering_wheel.rotation.z = drive.steer * WHEEL_TURNS
