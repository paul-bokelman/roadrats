class_name TrailerLook
extends RideLook
## The trailer's look: a RideLook whose safety chain is on while it is hitched, and whose nose wheel (the last of the
## wheels) goes up and down on its leg.

@export var safety_chain: Node3D
@export var nose_leg: Node3D


func show_parts(ride: Ride, delta: float) -> void:
	super(ride, delta)
	safety_chain.visible = (ride as Trailer).truck != null
	nose_leg.position.y = wheels[-1].position.y
