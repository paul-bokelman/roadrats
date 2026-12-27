class_name TruckTuning
extends Resource
## How the truck drives and what its riders feel: truck_tuning.tres. Metres, seconds, kilos; forces as metres per second
## per second, so they don't depend on its weight.

@export_group("Engine and brakes")
@export var top_speed := 25.0
@export var top_reverse := 7.0
@export var pull := 4.6                     ## how hard it speeds up from standing
@export var brake := 8.5
@export var handbrake := 6.0
@export var engine_brake := 0.9             ## with no foot on anything
@export var hold_speed := 0.6               ## slower than this, brakes hold it on a slope

@export_group("Steering")
@export var steer_degrees := 34.0           ## of the front wheels, most, when slow
@export var steer_sideways := 8.5           ## when fast: no more than what pulls sideways this hard
@export var steer_in := 2.6                 ## of the whole way, a second
@export var steer_back := 4.5

@export_group("Springs")
@export var droop := 0.16                   ## how far a wheel hangs down when nothing carries it
@export var bump := 0.16                    ## and how far up it goes
@export var damping := 0.38                 ## 1: no bounce at all
@export var stop_stiffness := 5.0           ## at the end of the way up, so many times as stiff

@export_group("Grip")
@export var grip := 1.05                    ## of a wheel's load, on ground with friction 1
@export var grip_sliding := 0.8             ## of that, once it slides
@export var slides_from := 2.5              ## sideways
@export var grip_handbrake := 0.5           ## of the rear wheels, sideways
@export var grip_answer := 0.35             ## how much of its sideways speed a wheel kills in one step
@export var roll_height := 0.35             ## how far up to its middle the ground pushes: 1 never leans

@export_group("Riders")
@export var felt_seconds := 0.1             ## evens out what is felt on the deck
@export var felt_most := 16.0
@export var thrown_off_degrees := 60.0      ## tipped over this far, nobody and nothing stays on
