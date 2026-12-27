class_name TigerPose
extends RefCounted
## What the tiger's body is told to do in this picture, over and above walking: every part starts at rest, acts add to it
## (TigerActs), and the body carries it out. Metres and radians. Pitch: + is nose down. Yaw: + is to its left. Roll: + leans right.

enum Leg { FORE_L, FORE_R, HIND_L, HIND_R }

var move := Vector3.ZERO            ## of the whole trunk
var pitch := 0.0                    ## of the whole trunk
var roll := 0.0
var hunch := 0.0                    ## + back round, hips tucked in; - stretched out
var chest_yaw := 0.0
var chest_pitch := 0.0
var chest_roll := 0.0
var hips_yaw := 0.0
var hips_roll := 0.0
var neck := 0.0                     ## + lowers the head
var head := Vector3.ZERO            ## pitch, yaw, roll on top of where it looks
var gaze := 1.0                     ## how much it looks at what it watches; 0: straight ahead
var jaw := 0.0                      ## 1: wide open
var snarl := 0.0
var lids := 0.0                     ## 1: shut
var ears := 0.0                     ## 1: flat back
var tail_up := 0.0
var tail_side := 0.0                ## + curls round to its left
var free: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]      ## by Leg. 1: this paw is not walked on but held at paw
var paw: PackedVector3Array = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]      ## the ball of it, in the tiger's space
var toes: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]      ## its pitch then


func clear() -> void:
	move = Vector3.ZERO
	pitch = 0.0
	roll = 0.0
	hunch = 0.0
	chest_yaw = 0.0
	chest_pitch = 0.0
	chest_roll = 0.0
	hips_yaw = 0.0
	hips_roll = 0.0
	neck = 0.0
	head = Vector3.ZERO
	gaze = 1.0
	jaw = 0.0
	snarl = 0.0
	lids = 0.0
	ears = 0.0
	tail_up = 0.0
	tail_side = 0.0
	for leg in 4:
		free[leg] = 0.0


## Holds a paw there, as far as amount goes (0 to 1).
func hold(leg: int, where: Vector3, amount: float, pitched := 0.0) -> void:
	free[leg] = maxf(free[leg], amount)
	paw[leg] = where
	toes[leg] = pitched
