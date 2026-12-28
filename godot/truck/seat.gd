class_name Seat
extends Marker3D
## A place in the cab. Its origin is where somebody's feet would be if he stood on the seat's floor; he looks along +Z.
## Whoever uses its door sits down in it.

@export var door: Interactable
@export var drives := false          ## the one behind the wheel
@export var looks_down := 0.0        ## degrees, when he sits down: the road and the dashboard are both in sight then
@export var leans := 0.0             ## metres his eyes are ahead of his place: he leans to the windscreen, or he would see more of the cab than of the road
@export var way_out := Vector3.ZERO  ## where he stands when he gets out, seen from the truck

@export var beside := &""            ## the part that keeps him in: with that door gone a hard bend throws him out

var sitter: Player = null
var slides := 0.0                    ## seconds he has been sliding out
