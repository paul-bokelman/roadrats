class_name TruckTuning
extends RideNumbers
## How the truck drives: truck_tuning.tres. The rest is in RideNumbers.

@export_group("Engine and brakes")
@export var top_speed := 25.0
@export var top_reverse := 7.0
@export var pull := 4.6                     ## how hard it speeds up from standing
@export var pulls_trailer := 0.6            ## how much of a trailer's weight the engine makes up for: 0 feels all of it
@export var brake := 8.5
@export var handbrake := 6.0
@export var engine_brake := 0.9             ## with no foot on anything

@export_group("Nearly out of gas")
@export var cough_every := Vector2(0.7, 2.4)    ## seconds between two stumbles, least and most
@export var cough_lasts := 0.28                 ## seconds the engine gives nothing

@export_group("Without its parts")
@export var bare_engine := 1.6              ## how loud the engine is with no hood over it: 1 is as ever
@export var falls_out_from := 6.0           ## sideways (metres per second per second) that takes whoever sits by a missing door
@export var falls_out_after := 0.35         ## seconds of it
@export var bogged_from := 0.25             ## this deep in soft ground (0 to 1) people can push it with the engine on

@export_group("Steering")
@export var steer_degrees := 34.0           ## of the front wheels, most, when slow
@export var steer_sideways := 8.5           ## when fast: no more than what pulls sideways this hard
@export var steer_in := 2.6                 ## of the whole way, a second
@export var steer_back := 4.5
