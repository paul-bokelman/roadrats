class_name PlayerTuning
extends Resource
## How everybody moves: player_tuning.tres. Metres, seconds, kilos.

@export_group("Body")
@export var height := 1.6
@export var radius := 0.27
@export var eye_height := 1.42
@export var crouch_height := 0.95
@export var crouch_eyes := 0.8
@export var seat_eyes := 1.12               ## above the seat's floor

@export_group("On foot")
@export var walk_speed := 2.9
@export var run_speed := 5.4
@export var crouch_speed := 1.4
@export var acceleration := 32.0
@export var air_acceleration := 12.0
@export var jump_speed := 5.0
@export var gravity := 14.0
@export var most_fall := 40.0
@export var coyote_seconds := 0.12          ## he can still jump this long after the edge
@export var jump_early_seconds := 0.14      ## and a jump pressed this early counts
@export var step_height := 0.36
@export var mantle_height := 1.75           ## the highest edge he pulls himself over: the deck's rails, from the ground
@export var mantle_reach := 0.8
@export var mantle_seconds := 0.36          ## for each metre up

@export_group("On what moves")
@export var stands_firm := 6.5              ## braking and bends he doesn't notice (metres per second per second)
@export var stagger := 0.32                 ## metres a second he is moved, for each above that
@export var stagger_most := 1.3
@export var braces_in := 1.2                ## seconds until he has caught himself
@export var eases_in := 0.6                 ## seconds of calm until he can be caught out again
@export var truck_hits_from := 3.5          ## the truck floors whoever stands in its way at this speed

@export_group("Into each other")
@export var shoves_walk := 0.12             ## metres he gets into somebody he walks at
@export var shoves_run := 0.2
@export var springs_apart := 15.0           ## metres a second for every metre they are in each other
@export var shoved_most := 3.5

@export_group("Falling down")
@export var tumbles_from := 7.5             ## metres a second over the ground when he lands
@export var falls_from := 10.5              ## or down
@export var down_least := 0.7               ## seconds
@export var down_each := 0.13               ## and more for each metre a second
@export var down_most := 3.8
@export var tumble_drag := 7.0              ## how fast rolling slows him
@export var up_seconds := 0.45              ## to get up again

@export_group("Hands")
@export var look_distance := 2.6
@export var reach_slack := 1.5              ## the host allows this much more: he may have moved

@export_group("View")
@export var mouse_speed := 0.0022
@export var stick_speed := 3.0
@export var fov_run := 6.0
@export var level := 0.35                   ## how much of the truck's tilt his head makes up for
@export var bob := 0.022
