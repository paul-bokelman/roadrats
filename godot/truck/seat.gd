class_name Seat
extends Marker3D
## A place in the cab. Its origin is where somebody's feet would be if he stood on the seat's floor; he looks along +Z.
## Whoever uses its door sits down in it.

@export var door: Interactable
@export var drives := false          ## the one behind the wheel
@export var way_out := Vector3.ZERO  ## where he stands when he gets out, seen from the truck

var sitter: Player = null
