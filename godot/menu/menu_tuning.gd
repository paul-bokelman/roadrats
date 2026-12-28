class_name MenuTuning
extends Resource
## The numbers of the start menu: menu_tuning.tres. Places are seen from the truck: metres, +X its left, +Z ahead.

@export_group("Where they lounge, by place")
## Place 0 is the nearest to the camera: on his own screen that is everybody himself.
@export var feet: PackedVector3Array = []           ## what is under his feet; for who sits, under his dangling feet
@export var turned: PackedFloat32Array = []         ## degrees; 0 looks to the back, -90 to the truck's left
@export var cushion: PackedFloat32Array = []        ## how high he sits over his feet's place; -1: he stands
@export var poses: Array[FigureLounge.Pose] = []

@export_group("Where they get up to, by slot")
@export var stands: PackedVector3Array = []         ## his feet once he has got up. At 0 high he is on the ground
@export var looks: PackedFloat32Array = []          ## degrees, as turned: where he looks then
@export var looks_down := 0.12                      ## radians
@export var gets_up := 0.6                          ## seconds
@export var hops := 0.7                             ## metres up, on his way there

@export_group("The first view")
@export var from := Vector3.ZERO
@export var at := Vector3.ZERO
@export var fov := 50.0                             ## at 16:9; a narrower window sees as much to the sides
@export var breathes := Vector3.ZERO                ## metres to each side
@export var breath := 11.0                          ## seconds
@export var trailer_turned := 0.0                   ## degrees the trailer stands bent to the truck: minus brings the cargo to the camera
@export var evening := 0.0                          ## DesertAir.evening: warm early light, until Play
@export var sun_turned := 0.0                       ## degrees, seen from the truck: the same light on it on every road
@export var day_comes := 2.2                        ## seconds, from Play, until the run's own light

@export_group("The sign")
@export var sign_at := Vector3.ZERO                 ## its foot; it stands on the ground there, whatever this says of its height
@export var sign_turned := 0.0                      ## degrees away from facing the first view squarely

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


func place(which: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turned[which])), feet[which])
