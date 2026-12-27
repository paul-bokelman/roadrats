class_name TruckLook
extends RideLook
## The truck's look: a RideLook with a steering wheel.

const WHEEL_TURNS := 2.6                    ## radians of the steering wheel, all the way to one side

@export var steering_wheel: Node3D


func show_parts(ride: Ride, delta: float) -> void:
	super(ride, delta)
	if steering_wheel != null:
		steering_wheel.rotation.z = ride.wheels.steer * WHEEL_TURNS
