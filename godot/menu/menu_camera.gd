class_name MenuCamera
extends Camera3D
## The start menu's eye: the whole rig and its crew, slowly breathing; close to whoever dresses; and down into his own eyes
## when the run begins. Everything is seen from the truck, as it is drawn.

signal arrived                        ## in his own eyes

const WIDE := 16.0 / 9.0

enum View { ALL, ONE, EYES }

var view := View.ALL

var _truck: Truck
var _tuning: MenuTuning
var _one: Transform3D                 ## the feet of the one who dresses, seen from the truck
var _eyes: Camera3D = null
var _from: Transform3D                ## where it was when it began to move, seen from the truck
var _from_fov := 0.0
var _gone := 1.0                      ## 0 to 1: how far it has moved
var _time := 0.0


func setup(truck: Truck, tuning: MenuTuning) -> void:
	_truck = truck
	_tuning = tuning
	far = Desert.SIGHT
	near = 0.05
	_show(0.0)
	make_current()


func show_all() -> void:
	_begin(View.ALL)


## feet: his place, seen from the truck. cushion: how high he sits over it.
func show_one(feet: Transform3D, cushion: float) -> void:
	_one = feet.translated_local(Vector3.UP * maxf(cushion, 0.0) * _tuning.near_seat)
	_begin(View.ONE)


func into(eyes: Camera3D) -> void:
	_eyes = eyes
	_begin(View.EYES)


func _begin(next: View) -> void:
	_from = _truck.shown_transform().affine_inverse() * global_transform
	_from_fov = fov
	_gone = 0.0
	view = next


func _process(delta: float) -> void:
	_time += delta
	if _gone < 1.0:
		_gone = minf(1.0, _gone + delta / (_tuning.swings if view == View.EYES else _tuning.moves))
		_show(delta)
		if _gone == 1.0 and view == View.EYES:
			arrived.emit()
	else:
		_show(delta)


func _show(_delta: float) -> void:
	var frame := _truck.shown_transform()
	var to := _wanted(frame)
	var wide := _wanted_fov()
	if _gone < 1.0:
		var share := smoothstep(0.0, 1.0, _gone)
		var turned := smoothstep(0.25, 1.0, _gone) if view == View.EYES else share
		to = Transform3D(Basis(_from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), turned)), _from.origin.lerp(to.origin, share))
		wide = lerpf(_from_fov, wide, share)
	global_transform = frame * to
	fov = wide


func _wanted(frame: Transform3D) -> Transform3D:
	match view:
		View.ONE:
			return _looking(_one * _tuning.near, _one * _tuning.near_at)
		View.EYES:
			return frame.affine_inverse() * _eyes.global_transform
	var turn := TAU * _time / _tuning.breath
	var breath := Vector3(sin(turn), sin(turn * 0.7), sin(turn * 0.43)) * _tuning.breathes
	return _looking(_tuning.from + breath, _tuning.at)


func _wanted_fov() -> float:
	if view == View.EYES:
		return _eyes.fov
	var at_wide := _tuning.near_fov if view == View.ONE else _tuning.fov
	var window := get_viewport().get_visible_rect().size
	var narrower := maxf(WIDE * window.y / maxf(window.x, 1.0), 1.0)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(at_wide) * 0.5) * narrower))


static func _looking(from: Vector3, at: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(at - from), from)
