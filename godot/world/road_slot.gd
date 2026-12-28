class_name RoadSlot
extends RefCounted
## A marked place on the road: flat ground beside it for a stop, or a length of road for an event.

var id: StringName               ## stops: &"start", &"stop_1" to &"stop_3", &"buyer". Events: &"stampede", &"dust_devil", &"ravine". Finds: &"find_1"..
var kind := &""                  ## a find: &"wreck", &"shack" or &"camp"
var metres: float                ## along the road, its middle
var from: float                  ## a length of road: where it begins
var to: float                    ## and ends
var place: Transform3D           ## a stop: the middle of the flat ground, +Z towards the road. An event: the road at its middle, -Z ahead
var size: Vector2                ## a stop or a find: along the road, away from it. The ravine: the bridge's width and length
