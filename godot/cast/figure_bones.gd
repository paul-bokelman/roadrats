class_name FigureBones
extends RefCounted
## The skeleton as the rest of the figure sees it: every bone unturned at rest, seen in the figure's own space. The parts turn
## `turn` and move `shift`; write() hands the result to the engine once a picture.

enum {
	PELVIS, SPINE, CHEST, NECK, HEAD,
	UPPER_L, FORE_L, HAND_L, INDEX_L, INDEX_TIP_L, MIDDLE_L, MIDDLE_TIP_L, LAST_L, LAST_TIP_L, THUMB_L, THUMB_TIP_L, PALM_L,
	UPPER_R, FORE_R, HAND_R, INDEX_R, INDEX_TIP_R, MIDDLE_R, MIDDLE_TIP_R, LAST_R, LAST_TIP_R, THUMB_R, THUMB_TIP_R, PALM_R,
	THIGH_L, SHIN_L, FOOT_L, THIGH_R, SHIN_R, FOOT_R, EXTRA,
}
const NAMES: Array[StringName] = [
	&"pelvis", &"spine", &"chest", &"neck", &"head",
	&"upper_L", &"fore_L", &"hand_L", &"index_L", &"index_tip_L", &"middle_L", &"middle_tip_L", &"last_L", &"last_tip_L", &"thumb_L", &"thumb_tip_L", &"palm_L",
	&"upper_R", &"fore_R", &"hand_R", &"index_R", &"index_tip_R", &"middle_R", &"middle_tip_R", &"last_R", &"last_tip_R", &"thumb_R", &"thumb_tip_R", &"palm_R",
	&"thigh_L", &"shin_L", &"foot_L", &"thigh_R", &"shin_R", &"foot_R",
]                                   ## in the order above; what only some of them have comes after
const ARM := UPPER_R - UPPER_L      ## from a bone of the left arm to the same of the right
const LEG := THIGH_R - THIGH_L

var skeleton: Skeleton3D
var rest: PackedVector3Array = []       ## where each is at rest
var offset: PackedVector3Array = []     ## from its parent, at rest
var turn: Array[Quaternion] = []        ## against its parent
var shift: PackedVector3Array = []      ## where it is, from its parent
var parent: PackedInt32Array = []

var _bone: PackedInt32Array = []         ## its number in the skeleton
var _turned: Array[Quaternion] = []     ## as the engine has them
var _shifted: PackedVector3Array = []


func _init(of: Skeleton3D) -> void:
	skeleton = of
	for named: StringName in NAMES:
		_bone.append(of.find_bone(named))
	for bone: int in of.get_bone_count():
		if not _bone.has(bone):
			_bone.append(bone)
	for bone: int in _bone:
		var up := _bone.find(of.get_bone_parent(bone))
		var from_parent := of.get_bone_rest(bone).origin
		parent.append(up)
		offset.append(from_parent)
		rest.append(of.get_bone_global_rest(bone).origin)
		turn.append(Quaternion.IDENTITY)
		_turned.append(Quaternion.IDENTITY)
	shift = offset.duplicate()
	_shifted = offset.duplicate()


## A bone only some of them have, or -1.
func find(bone: StringName) -> int:
	return _bone.find(skeleton.find_bone(bone)) if skeleton.find_bone(bone) >= 0 else -1


## Where it is in the figure's space.
func pose_of(bone: int) -> Transform3D:
	var out := Transform3D(Basis(turn[bone]), shift[bone])
	var up := parent[bone]
	while up >= 0:
		out = Transform3D(Basis(turn[up]), shift[up]) * out
		up = parent[up]
	return out


func write() -> void:
	for bone: int in turn.size():
		if turn[bone] != _turned[bone]:
			_turned[bone] = turn[bone]
			skeleton.set_bone_pose_rotation(_bone[bone], turn[bone])
		if shift[bone] != _shifted[bone]:
			_shifted[bone] = shift[bone]
			skeleton.set_bone_pose_position(_bone[bone], shift[bone])


func size(bone: int, by: Vector3) -> void:
	skeleton.set_bone_pose_scale(_bone[bone], by)
