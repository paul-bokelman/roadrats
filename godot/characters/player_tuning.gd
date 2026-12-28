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
@export var step_height := 0.46             ## the truck's treads are 0.38 and 0.36 high, and narrow: he stands on their edges
@export var catches_up := 14.0              ## how fast he is seen to follow his body up a step
@export var tiptoe := 0.27                  ## to look over a wall in front of him
@export var mantle_height := 2.2             ## the highest edge he jumps at and pulls himself over, from the ground: the truck's walls, not its roof
@export var mantle_air := 1.9               ## and in the air, over his feet: what his arms reach
@export var mantle_reach := 0.8
@export var mantle_seconds := 0.36          ## for each metre up
@export var vault_drop := 2.0               ## over a wall or a rail, he goes down to a floor this far below its top
@export var mantle_over_deck := 0.95        ## from the ground beside a truck: no higher than this over its floor (its walls, not its roof)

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
@export var tumbles_from := 9.5             ## metres a second over the ground when he lands: running off a truck that rolls is nothing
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

@export_group("Strength")                   ## 1 fresh, 0 spent: his hands open. Each "tires" is what it takes a second
@export var holds_calm := 1.2               ## holding on, the truck may throw him about this much for nothing (metres per second per second)
@export var holding_tires := 0.012         ## for each one above that
@export var hanging_tires := 0.13           ## by one arm, with nothing under him
@export var held_through := 0.008            ## a bump that throws whoever holds nothing: for each metre a second of it
@export var carries_free := 2.0             ## kilos in his hands that cost nothing
@export var carrying_tires := 0.0004        ## for each kilo above that, standing
@export var carried_far_tires := 0.00075    ## and more for each metre he takes it
@export var drags_usual := 60.0             ## kilos: dragging that alone takes dragging_tires
@export var dragging_tires := 0.029         ## for each metre
@export var dragging_still := 0.004         ## and only holding it
@export var hauling_tires := 0.03           ## a friend in his arms
@export var pushing_tires := 0.02           ## the truck
@export var blow_tires := 0.004             ## at once, for each kilo times metre a second of a blow
@export var blow_tires_most := 0.4
@export var rests_standing := 0.012         ## what comes back a second, on his feet
@export var rests_running := 0.004
@export var rests_seated := 0.04            ## in the cab
@export var grabs_again := 0.33             ## spent, his hands hold nothing big until he has this much back
@export var tires_from := 0.72              ## his body begins to show it here
@export var tires_fully := 0.08             ## and shows all of it here
@export var thrown_tumbles := 2.4           ## metres a second: a bump that throws him up this fast takes his feet away
@export var thrown_out := 0.9               ## metres a second it throws him towards the nearer side as well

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
	mantle_air = usual.mantle_air * size
	vault_drop = usual.vault_drop * size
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
