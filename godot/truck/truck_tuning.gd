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

@export_group("Pushed by hand, with the engine off")
@export var push_speed := 0.9               ## metres a second one person gets it to
@export var push_speed_more := 0.35         ## and every further one adds
@export var push_pull := 0.9                ## metres per second per second that each one adds
@export var push_near := 0.25               ## metres from it that count as hands on it

@export_group("Steering")
@export var steer_degrees := 34.0           ## of the front wheels, most, when slow
@export var steer_sideways := 8.5           ## when fast: no more than what pulls sideways this hard
@export var steer_in := 2.6                 ## of the whole way, a second
@export var steer_back := 4.5
