class_name Interactable
extends Node
## Something a player can use by looking at it and pressing the use button: a door, a switch, a steering wheel.
## The thing listens to `used`; the player calls `use`. The HUD shows `prompt`.

signal used(by: Node)

@export var prompt := ""            ## what using it does, in two or three words ("Open", "Drive"); after a colon a small remark ("Locked: ask the driver")
@export var enabled := true
@export var reach := 2.2            ## metres
@export var seen_at: Node3D         ## where it is, if its shapes are somewhere else: on the still copy of what it rides on (Traveller)


func can_use(_by: Node) -> bool:
	return enabled


## Host only: the network layer carries a client's press to the host, which calls this.
func use(by: Node) -> void:
	if can_use(by):
		used.emit(by)
