class_name TrailerLook
extends RideLook
## The trailer's look: a RideLook whose safety chain is on while it is hitched.

@export var safety_chain: Node3D


func show_parts(ride: Ride, delta: float) -> void:
	super(ride, delta)
	safety_chain.visible = (ride as Trailer).truck != null
