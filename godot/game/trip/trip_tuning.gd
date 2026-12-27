class_name TripTuning
extends Resource
## The numbers that join a run's rules to the world: trip_tuning.tres. The rules' own are in rules/run_tuning.tres.

@export_group("Telling the rules")
@export var tick := 0.1                     ## seconds between two reports of the truck and the crew
@export var load_step := 0.1                ## the driver's machine tells of the engine's load when it changes this much
@export var load_every := 0.2               ## and no more often than this
@export var delivers_below := 1.0           ## metres a second: slower than this at the buyer, it is delivered

@export_group("Crashes")
@export var crash_window := 0.1             ## seconds in which a blow takes its speed off the truck
@export var crash_from := 2.5               ## metres a second lost in that time, more than any brake can
@export var crash_wait := 0.6               ## seconds until the next blow counts

@export_group("Parking")
@export var nose := 3.3                     ## metres from the truck's origin to its bumper

@export_group("Pushing it")
@export var push_speed := 0.9               ## metres a second one person gets it to
@export var push_speed_more := 0.35         ## and every further one adds
@export var push_pull := 0.9                ## metres per second per second each one pushes it on with
@export var push_near := 0.25               ## metres from it that count as hands on it

@export_group("People")
@export var down_told := 1.0                ## seconds the rules hear he lies there, said again as long as he does
@export var ghost_at := Vector3(0.0, 3.2, -4.5)   ## where the dead float, seen from the truck
@export var ghost_apart := 0.8              ## metres between two of them
@export var beside := Vector3(2.1, 0.4, 1.0)      ## where somebody turns up, from the truck; each slot further back
@export var moving := 2.0                   ## metres a second: faster than this he turns up on the truck instead
@export var at_stop := Vector3(-3.0, 0.1, 9.5)    ## or here in a stop he turns up at; each slot further along
@export var apart := 1.2

@export_group("Meat")
@export var throws_from := 0.6              ## metres before his eyes that meat leaves his hand
@export var throws_at := 7.0                ## metres a second
@export var hand_reach := 1.0               ## the host allows this much more than an arm to a big thing's middle


static func standard() -> TripTuning:
	return load("res://game/trip/trip_tuning.tres") as TripTuning
