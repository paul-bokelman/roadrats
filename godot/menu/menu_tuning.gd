class_name MenuTuning
extends Resource
## The numbers of the start menu: menu_tuning.tres. Places are seen from the truck: metres, +X its left, +Z ahead.

@export_group("Where they sit, by slot")
@export var feet: PackedVector3Array = []           ## what is under his feet; for who sits, under his dangling feet
@export var turned: PackedFloat32Array = []         ## degrees; 0 looks to the back, -90 to the truck's left
@export var cushion: PackedFloat32Array = []        ## how high he sits over his feet's place; -1: he stands
@export var leans: PackedFloat32Array = []          ## radians forward; minus is back against something

@export var stands: PackedVector3Array = []         ## his feet once he has got up. At 0 high he is on the ground
@export var looks: PackedFloat32Array = []          ## degrees, as turned: where he looks then
@export var looks_down := 0.12                      ## radians
@export var gets_up := 0.45                         ## seconds

@export_group("The first view")
@export var from := Vector3.ZERO
@export var at := Vector3.ZERO
@export var fov := 50.0                             ## at 16:9; a narrower window sees as much to the sides
@export var breathes := Vector3.ZERO                ## metres to each side
@export var breath := 11.0                          ## seconds
@export var evening := 0.0                          ## DesertAir.evening: warm early light. The day comes on while they drive
@export var day_comes := 40.0                       ## seconds

@export_group("The outfit")
@export var near := Vector3.ZERO                    ## the camera, seen from the one who dresses: his -Z is ahead
@export var near_at := Vector3.ZERO
@export var near_seat := 0.7                        ## both this much of his cushion's height further up
@export var near_fov := 32.0

@export_group("Movement")
@export var moves := 1.1                            ## seconds between the two views
@export var swings := 2.2                           ## seconds down into his own eyes


static func standard() -> MenuTuning:
	return load("res://menu/menu_tuning.tres") as MenuTuning


func place(slot: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turned[slot])), feet[slot])
