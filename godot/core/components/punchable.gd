class_name Punchable
extends Node
## Something a player can hit with bare hands: he looks at it with nothing in them and presses punch.
## The thing listens to `punched`.

signal punched(by: Node, way: Vector3)

@export var reach := 1.5            ## metres
@export var enabled := true


## Host only: the network layer carries a client's punch to the host, which calls this. way: where the fist goes; 1 long for
## a jab, up to 2 for all he has.
func punch(by: Node, way: Vector3) -> void:
	punched.emit(by, way)
