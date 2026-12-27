class_name CageTuning
extends LooseTuning
## How the cage rides and rocks: cage_tuning.tres. What it shares with every loose thing is in LooseTuning.

@export_group("On the trailer")
@export var stands_at := Vector3(0.0, 0.0, -0.95)       ## the middle of its floor, seen from the middle of the planks; its door is to the front
@export var straps_at: PackedFloat32Array = [-0.74, 0.74, -0.3, 0.05]      ## along it, in the order the rules count them
@export var straps_within := 0.45           ## metres from its place that a strap still reaches it
@export var pulled_seconds := 0.6           ## the first strap done up pulls it into its place
@export_group("Knocks")
@export var knock_from := 1.2               ## a change of speed in one step that counts as a knock (metres a second)
@export var knock_every := 0.4              ## seconds
@export var strike := 260.0                 ## loose, the tiger's weight against the bars pushes it (newton seconds)
@export_group("Rocking")
@export var tips := 0.055                   ## radians, when the tiger hits the side
@export var racks := 0.05                   ## and how far out of true it bends
@export var stiff := 420.0
@export var drag := 9.0
@export_group("Door and hatch")
@export var door_open := 2.13               ## radians
@export var door_seconds := 0.55
@export var burst_seconds := 0.16           ## when the tiger opens it
@export var bolt_slides := 0.1              ## metres
@export var hatch_open := 1.95
