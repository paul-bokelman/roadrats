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
@export_group("Knocks")
@export var knock_from := 1.2               ## a change of speed in one step that counts as a knock (metres a second)
@export var knock_every := 0.4              ## seconds
@export var bursts_from := 3.0              ## loose and thrown against something that fast, its door flies open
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
