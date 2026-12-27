class_name TrailerTuning
extends RideNumbers
## How the trailer follows, and how it is hitched: trailer_tuning.tres. The rest is in RideNumbers.

@export_group("Rolling")
@export var drag := 0.25                    ## what slows it behind the truck
@export var brakes_with := 0.85             ## of the truck's braking, by its own wheels: less pushes the truck, and folds up sooner
@export var drag_alone := 1.8               ## uncoupled it rolls on and stops
@export var parked_brake := 6.0             ## and then stays

@export_group("Hitch")
@export var couples_within := 1.3           ## metres between the two halves
@export var couples_below := 2.0            ## metres a second between them
@export var couples_in := 0.7               ## seconds to pull them together
