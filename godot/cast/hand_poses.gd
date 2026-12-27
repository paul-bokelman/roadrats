class_name HandPoses
extends Resource
## The shapes a hand of the guy can take: hand_poses.tres, written by tools/make_cast.sh from art/characters/cast/hand.py.

enum Pose { OPEN, RELAXED, POINT, PINCH, JAR, BOTTLE, RAIL, FLAT, FIST, THUMB_UP }

const LINKS := 8                    ## in a hand: index, middle, last finger and thumb, two each

@export var turns: Array[PackedFloat32Array] = []       ## for each pose: every link against the one before, in the right hand's directions


func link(pose: Pose, which: int) -> Quaternion:
	var all := turns[pose]
	return Quaternion(all[which * 4], all[which * 4 + 1], all[which * 4 + 2], all[which * 4 + 3])
