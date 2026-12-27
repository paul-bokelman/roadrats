class_name FigureTuning
extends Resource
## How the guy moves: figure_tuning.tres. Metres, seconds, radians.

@export_group("His body")
@export var eye_height := 1.135         ## over the floor, standing
@export var girth := Vector3(0.37, 0.32, 0.25)     ## how thick he is (radius) at the hips, the chest and the head
@export var belly := 0.4                ## his front sticks out: carried things stay clear of it
@export var arms_out := 40.0            ## degrees his upper arms hang away from straight down, to clear his sides

@export_group("Steps")
@export var run_speed := 5.4            ## where everything about the steps is at its biggest
@export var step_slow := 0.46           ## metres from one foot to the next, at a stroll
@export var step_fast := 1.02           ## and running
@export var reach := 0.95               ## how far a foot goes ahead of and behind the hip, in leg lengths
@export var foot_lift := 0.46           ## how high a foot goes, in leg lengths, at a stroll
@export var foot_lift_fast := 0.9
@export var sink := 0.16                 ## his hips come down this much of a leg to step out
@export var least_lean := 0.05
@export var lean := 0.24                ## forward, running
@export var lean_change := 0.022        ## more for each metre a second per second he speeds up
@export var bounce := 0.03
@export var bounce_fast := 0.075
@export var waddle := 0.095             ## from side to side
@export var twist := 0.3                ## of the hips, and the chest the other way
@export var shuffle := 0.17             ## seconds for a step on the spot

@export_group("Body")
@export var turn_rate := 9.0
@export var turns_from := 0.9           ## how far his head goes before his feet follow
@export var head_most := 1.15
@export var wobble := 95.0              ## spring of the trunk
@export var wobble_drag := 8.0
@export var crouch := 0.55              ## how far his legs fold, of their length

@export_group("Arms")
@export var swing := 0.5
@export var swing_fast := 1.25
@export var elbow := 0.22
@export var elbow_fast := 1.15
@export var arm_spring := 150.0
@export var arm_drag := 9.0
@export var arm_stretch := 1.7          ## the longest an arm gets to reach something
@export var arm_hangs := 3.2            ## and with all of him hanging from it
@export var hand_seconds := 0.16        ## to reach out, or let the arm drop again
@export var carry_clear := 0.16         ## metres between his belly and the middle of what he carries

@export_group("Face")
@export var blink_every := Vector2(1.6, 5.5)
@export var blink_seconds := 0.13
@export var eyes_turn := 0.34
@export var jaw_travel := 0.145          ## metres from hanging open to shut

@export_group("Knocked down")
@export var limb_mass := Vector3(12.0, 1.6, 2.4)   ## each part of the trunk, of an arm, of a leg
@export var limp_drag := 1.1
@export var topple := 0.65              ## his head is thrown this much faster than his feet
@export var tether := 0.45              ## metres he may lie from where the player is
@export var held_pull := 14.0           ## metres a second his chest makes up for each metre, while a friend has hold of him
@export var held_most := 14.0
@export var held_clear := 0.24          ## metres he keeps from the eyes of whoever holds him
@export var held_push := 8.0           ## metres a second for each metre too near
@export var tether_pull := 38.0
@export var up_seconds := 0.55
@export var up_hop := 0.16
