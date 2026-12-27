class_name TigerBones
extends RefCounted
## The tiger's skeleton as the rest of its body sees it: every bone unturned at rest, seen in the tiger's own space (its origin on
## the floor under its chest, +Z ahead, +X to its left). turn and shift are against the parent; face and at say how a bone is
## turned and where it is in the tiger's space, once place() has been called for it (parents first).

enum {
	ROOT, HIPS, SPINE, CHEST, NECK, HEAD, JAW, EAR_L, EAR_R, EYE_L, EYE_R, LID_UP_L, LID_UP_R, LID_LOW_L, LID_LOW_R,
	UPARM_L, FORE_L, PAW_L, UPARM_R, FORE_R, PAW_R, THIGH_L, SHIN_L, FOOT_L, HPAW_L, THIGH_R, SHIN_R, FOOT_R, HPAW_R,
	TAIL,
}
const TAILS := 6                        ## bones in the tail, from TAIL on
const NAMES: Array[StringName] = [
	&"root", &"hips", &"spine", &"chest", &"neck", &"head", &"jaw", &"ear.L", &"ear.R", &"eye.L", &"eye.R",
	&"lid_up.L", &"lid_up.R", &"lid_low.L", &"lid_low.R",
	&"uparm.L", &"fore.L", &"paw.L", &"uparm.R", &"fore.R", &"paw.R",
	&"thigh.L", &"shin.L", &"foot.L", &"hpaw.L", &"thigh.R", &"shin.R", &"foot.R", &"hpaw.R",
	&"tail1", &"tail2", &"tail3", &"tail4", &"tail5", &"tail6",
]                                       ## in the order above

var skeleton: Skeleton3D
var rest: PackedVector3Array = []       ## where each is at rest
var offset: PackedVector3Array = []     ## from its parent, at rest
var axes: Array[Basis] = []             ## how the model has it turned at rest
var turn: Array[Quaternion] = []
var shift: PackedVector3Array = []
var face: Array[Quaternion] = []
var at: PackedVector3Array = []

var _parent: PackedInt32Array = []
var _bone: PackedInt32Array = []        ## its number in the skeleton
var _into: Array[Quaternion] = []       ## from the tiger's space to the parent's as the model has it
var _own: Array[Quaternion] = []
var _written: Array[Quaternion] = []
var _moved: PackedVector3Array = []


func _init(of: Skeleton3D) -> void:
	skeleton = of
	for named: StringName in NAMES:
		var bone := of.find_bone(named)
		assert(bone >= 0, "the tiger's model has no bone %s" % named)
		_bone.append(bone)
	for i in _bone.size():
		var whole := of.get_bone_global_rest(_bone[i])
		var up := _bone.find(of.get_bone_parent(_bone[i]))
		_parent.append(up)
		rest.append(whole.origin)
		offset.append(whole.origin - (rest[up] if up >= 0 else Vector3.ZERO))
		axes.append(whole.basis.orthonormalized())
		_own.append(axes[i].get_rotation_quaternion())
		_into.append(_own[up].inverse() if up >= 0 else Quaternion.IDENTITY)
		turn.append(Quaternion.IDENTITY)
		face.append(Quaternion.IDENTITY)
		_written.append(Quaternion(0.0, 0.0, 0.0, 0.0))
	shift = offset.duplicate()
	at = rest.duplicate()
	_moved.resize(_bone.size())


## Where it is now, from its parent's.
func place(bone: int) -> void:
	var up := _parent[bone]
	if up < 0:
		face[bone] = turn[bone]
		at[bone] = shift[bone]
		return
	face[bone] = (face[up] * turn[bone]).normalized()
	at[bone] = at[up] + face[up] * shift[bone]


## Turned like this in the tiger's space, whatever its parent does.
func face_to(bone: int, whole: Quaternion) -> void:
	var up := _parent[bone]
	turn[bone] = (face[up].inverse() * whole).normalized()
	face[bone] = whole
	at[bone] = at[up] + face[up] * shift[bone]


## A limb's two long bones bent so that the third begins at `to`. bends: which way the joint between them goes. most: how
## much longer than it is it may get.
func bend(upper: int, to: Vector3, bends: Vector3, most: float) -> void:
	var up := _parent[upper]
	var from := at[up] + face[up] * shift[upper]
	var first := offset[upper + 1]
	var second := offset[upper + 2]
	var way := to - from
	var far := maxf(way.length(), 0.02)
	way /= far
	var a := first.length()
	var b := second.length()
	var stretch := clampf(far / ((a + b) * 0.995), 1.0, most)
	a *= stretch
	b *= stretch
	far = clampf(far, absf(a - b) + 0.002, (a + b) * 0.9999)
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var off := bends - way * bends.dot(way)
	off = off.normalized() if off.length_squared() > 0.0001 else Vector3.UP
	var joint := way * along + off * sqrt(maxf(a * a - along * along, 0.0))
	face[upper] = Quaternion((face[up] * first).normalized(), joint.normalized()) * face[up]
	turn[upper] = face[up].inverse() * face[upper]
	at[upper] = from
	face[upper + 1] = Quaternion((face[upper] * second).normalized(), (way * far - joint).normalized()) * face[upper]
	turn[upper + 1] = face[upper].inverse() * face[upper + 1]
	at[upper + 1] = from + joint
	shift[upper + 1] = first * stretch
	shift[upper + 2] = second * stretch
	at[upper + 2] = from + way * far


func write() -> void:
	for i in _bone.size():
		if not turn[i].is_equal_approx(_written[i]):
			_written[i] = turn[i]
			skeleton.set_bone_pose_rotation(_bone[i], (_into[i] * turn[i] * _own[i]).normalized())
		if shift[i] != _moved[i]:
			_moved[i] = shift[i]
			skeleton.set_bone_pose_position(_bone[i], _into[i] * shift[i])
