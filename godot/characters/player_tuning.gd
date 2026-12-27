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
@export var catches_up := 14.0              ## how fast he is seen to follow his body up a step
@export var tiptoe := 0.27                  ## to look over a wall in front of him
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
@export var down_most := 8.0                ## (Hits says how long a blow lasts)
@export var swung_up := 0.8                 ## metres a friend who throws him gets him up at most, over an edge
@export var swung_ahead := 0.55             ## that is this near
@export var swung_speed := 3.6              ## metres a second he then has at most
@export var tumble_drag := 7.0              ## how fast rolling slows him
@export var up_seconds := 0.45              ## to get up again
@export var landing_weight := 5.0           ## kilos: coming down hard is a blow of so much for each metre a second

@export_group("Another size")
@export var smallest := 0.3
@export var biggest := 1.5
@export var carried_under := 0.75           ## smaller, and one friend carries him like a thing
@export var cushion := 0.42                 ## metres over a seat's floor: he sits on that, however small

@export_group("Floating")
@export var lift_pull := 3.0                ## metres a second, per second: weak, so that a friend can hold him
@export var lift_drag := 0.55               ## of his speed over the ground the air takes, each second
@export var lift_shelter := 1.5             ## metres over the planks: from there he is all in the wind
@export var lift_steers := 2.5              ## metres a second, per second
@export var lift_swims := 1.0               ## metres a second he gets by himself
@export var lift_bumps := 0.6               ## of his speed, down again from a roof
@export var lift_holds := 12.0              ## how fast he stops when he gets hold of the truck

@export_group("A ghost")
@export var ghost_at := Vector3(0, 3.4, -5.5)          ## from the truck: his feet
@export var ghost_apart := 1.1              ## metres between two of them
@export var ghost_least := Vector3(-7, 1.6, -11)
@export var ghost_most := Vector3(7, 7, 9)
@export var ghost_speed := 4.0

@export_group("Hands")
@export var look_distance := 2.6
@export var reach_slack := 1.5              ## the host allows this much more: he may have moved

@export_group("View")
@export var mouse_speed := 0.0022
@export var stick_speed := 3.0
@export var fov_run := 6.0
@export var level := 0.35                   ## how much of the truck's tilt his head makes up for
@export var bob := 0.022


## Makes these the numbers of somebody this big; usual: of size 1. He covers ground and jumps as a body of that size does.
func fit(usual: PlayerTuning, size: float) -> void:
	height = usual.height * size
	radius = usual.radius * size
	eye_height = usual.eye_height * size
	crouch_height = usual.crouch_height * size
	crouch_eyes = usual.crouch_eyes * size
	seat_eyes = usual.cushion + (usual.seat_eyes - usual.cushion) * size
	step_height = usual.step_height * size
	tiptoe = usual.tiptoe * size
	mantle_height = usual.mantle_height * size
	mantle_reach = usual.mantle_reach * size
	look_distance = usual.look_distance * lerpf(1.0, size, 0.5)
	shoves_walk = usual.shoves_walk * size
	shoves_run = usual.shoves_run * size
	bob = usual.bob * size
	var pace := sqrt(size)
	walk_speed = usual.walk_speed * pace
	run_speed = usual.run_speed * pace
	crouch_speed = usual.crouch_speed * pace
	jump_speed = usual.jump_speed * pace
