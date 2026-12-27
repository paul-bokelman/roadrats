class_name TigerSight
extends PlayerModifier
## What the tiger does to the sight of this machine's own player: whoever it jumps at sees its face, teeth and paws, and nobody
## ever sees it from the inside.

const FROM := Vector3(0.0, 0.66, -0.75)     ## its trunk, seen from it: from here
const TO := Vector3(0.0, 0.66, 0.4)
const ROUND := 0.4                          ## metres, with room for the eyes

var _tiger: Tiger
var _tuning: TigerTuning
var _who: Player = null
var _much := 0.0                            ## 1: nothing but its face
var _out := Vector3.ZERO                    ## seen from it: how far his eyes are held out of it


func _init(tiger: Tiger) -> void:
	_tiger = tiger
	_tuning = Tiger.TUNING


## Every picture: goes to whoever plays here.
func find() -> void:
	if is_instance_valid(_who):
		return
	for one: Player in Player.everyone:
		if one.local != null:
			_who = one
			one.local.add_modifier(self)
			return


func leave() -> void:
	if is_instance_valid(_who) and _who.local != null:
		_who.local.remove_modifier(self)
	_who = null


func see(sight: Sight, delta: float) -> void:
	var its := _tiger.shown_transform()
	var view := _who.local.view
	var eyes := its.affine_inverse() * view.global_position
	var caught := not _who.ghost and not _tiger.inside and _is_caught(eyes)
	_much = move_toward(_much, 1.0 if caught else 0.0, delta / (_tuning.sees_in if caught else _tuning.sees_out))
	_out = _out.lerp(_held_out(eyes) if not _who.ghost else Vector3.ZERO, 1.0 - exp(-20.0 * delta))
	if _much <= 0.0 and _out.length_squared() < 0.0001:
		return
	var part := smoothstep(0.0, 1.0, _much)
	var bones := _tiger.look.bones
	var face := bones.at[TigerBones.HEAD] + bones.face[TigerBones.HEAD] * _tuning.sees_at
	var from := Vector3(face.x, 0.0, face.z) + _tuning.sees_from
	from.y = maxf(face.y + _tuning.sees_from.y, 0.14)
	var at := its * (eyes + _out).lerp(from, part)
	var turned := Basis(view.global_basis.get_rotation_quaternion().slerp(
			(its.basis * Basis.looking_at(face - from)).get_rotation_quaternion(), part))
	sight.turn += (view.global_basis.inverse() * turned).get_euler()
	sight.offset += turned.inverse() * (at - view.global_position)


## He lies there, and it is in the air towards him, or over him.
func _is_caught(eyes: Vector3) -> bool:
	if not _who.down:
		return false
	if _tiger.act == Tiger.Act.LEAP and eyes.z > 0.0 and absf(eyes.x) < 0.8 and eyes.z < _tuning.sees_within:
		return true
	return eyes.distance_to(Geometry3D.get_closest_point_to_segment(eyes, FROM, TO + Vector3.BACK * 0.5)) < (_tuning.sees_over.x if _much <= 0.0 else _tuning.sees_over.y)


func _held_out(eyes: Vector3) -> Vector3:
	if _tiger.inside:
		return Vector3.ZERO
	var out := eyes - Geometry3D.get_closest_point_to_segment(eyes, FROM, TO)
	var far := out.length()
	return out / maxf(far, 0.01) * (ROUND - far) if far < ROUND else Vector3.ZERO
