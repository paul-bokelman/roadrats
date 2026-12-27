class_name GuyDef
extends Def
## One of the guys a player can be: cast/defs/<id>.tres. His model comes from art/characters/cast.

enum Oddity { MOUSTACHE, MOUTH, EYELID, HAIR, EARS, TAG }

@export var colour: Color           ## of his skin
@export var model: PackedScene
@export var oddity: Oddity          ## the thing about him that moves by itself
@export var eye_height := 1.42      ## metres over the floor, standing
@export var girth := Vector3.ONE    ## how thick he is (radius) at the hips, the chest and the head
@export var belly := 0.3            ## metres his front sticks out: carried things stay clear of it
@export var arms_out := 30.0        ## degrees his upper arms hang away from straight down, to clear his sides
