class_name CageTuning
extends LooseTuning
## How the cage rides and rocks: cage_tuning.tres. What it shares with every loose thing is in LooseTuning.

@export_group("On the trailer")
@export var stands_at := Vector3(0.0, 0.0, -0.82)       ## the middle of its floor, seen from the middle of the planks; its door is to the front
@export var straps_at: PackedFloat32Array = [-0.52, 0.75]      ## along it, in the order the rules count them
@export var straps_within := 0.45           ## metres from its place that a strap still reaches it
@export var pulled_seconds := 0.6           ## the first strap done up pulls it into its place
@export var heave_within := 6.5             ## metres from its place on the trailer: from there it can be heaved back up
@export var heave_seconds := 1.3
@export var heave_high := 0.9
@export_group("Loose on the planks")
@export var grips_planks := 0.03            ## friction. What holds it back is creeps:
@export var grips_ground := 0.5
@export var creeps := 0.14                  ## metres a second under a push of 1 (metres per second per second); four times the push only makes it 1.4 times that
@export var creeps_most := Vector2(5.0, 2.5)  ## and no harder than this: backwards, any other way (a hard stop throws it)
@export_group("On one strap")
@export var slack := Vector2(0.07, 0.12)    ## metres it can shift: to the sides, along
@export var slack_grips := 1.3              ## metres per second per second: gentler than this it stays
@export var slack_turns := 0.6              ## radians for each metre to the side
@export_group("Knocks")
@export var blow_from := 0.3                ## metres a second lost in one step: a blow, or still the same one
@export var blow_steps := 6                 ## at most
@export var knock_from := 1.2               ## a change of speed in one step that counts as a knock (metres a second)
@export var knock_every := 0.4              ## seconds
@export var bursts_from := 3.0              ## loose and thrown against something that fast, its door flies open
@export var vaults_from := 15.5             ## metres a second that the truck still does as it slams into its tailgate: then it lands on the bed (a stop from 23 or more)
@export var vaults := Vector2(2.4, 2.5)     ## metres a second: up, on
@export var bangs_from := 0.25              ## a change of speed that is heard
@export var bangs_most := 4.0               ## and as loud as it gets
@export var strike := 260.0                 ## loose, the tiger's weight against the bars pushes it (newton seconds)
@export_group("Rocking")
@export var tips := 0.055                   ## radians, when the tiger hits the side
@export var racks := 0.55                   ## and how far out of true it bends: of the model's Rack
@export var rattles := 0.05                 ## its loose bars, for each metre a second squared the trailer jerks
@export var stiff := 420.0
@export var drag := 9.0
@export_group("Door and hatch")
@export var door_open := 1.75               ## radians
@export var door_seconds := 0.55
@export var burst_seconds := 0.16           ## when the tiger opens it
@export var bolt_slides := 0.09              ## metres
@export var hatch_open := 1.92
@export var lock_hangs := 1.08              ## radians, undone
