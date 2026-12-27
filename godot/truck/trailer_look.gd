class_name TrailerLook
extends RideLook
## The trailer's look: a RideLook whose safety chain is on while it is hitched, and whose nose wheel (the last) while it isn't.

@export var safety_chain: Node3D


func show_parts(ride: Ride, delta: float) -> void:
	super(ride, delta)
	var hitched := (ride as Trailer).truck != null
	safety_chain.visible = hitched
	wheels[-1].visible = not hitched
