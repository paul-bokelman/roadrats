extends Node3D
## Only the tiger's body, going through its paces on flat ground, for pictures and films:
##   tools/film.sh /abs/out.mp4 res://tiger/yard/body_viewer.tscn --do=walk [--view=side|front|three|back|top] [--seconds=4] [--far=1.2]
## --do=stand, look, walk, creep, trot, bound, round (a walk in a circle), turn (on the spot), lie, or an act: yawn, paw, lunge,
## ram, roar, swipe, crouch, leap, land, maul, eat, flinch. --temper=0.5.

const VIEWS := {"side": Vector3(3.0, 0.9, 0.0), "front": Vector3(0.3, 0.8, 3.0), "three": Vector3(1.9, 1.0, 2.3), "back": Vector3(-1.2, 1.1, -2.6), "top": Vector3(0.6, 3.2, 0.3)}
const SPEEDS := {"walk": 0.95, "creep": 0.45, "trot": 2.2, "bound": 5.2, "round": 0.95}

var _do := "walk"
var _view := VIEWS["side"] as Vector3
var _far := 1.0
var _time := 0.0
var _at := Transform3D.IDENTITY
var _hips := 0.0
var _speed := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _body := TigerBody.new()


func _ready() -> void:
	add_child(_body)
	_body.set_deferred(&"top_level", true)
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--do": _do = value
			"--view": _view = VIEWS.get(value, _view)
			"--far": _far = value.to_float()
			"--temper": _body.temper = value.to_float()
			"--evening": ($Air as DesertAir).evening = value.to_float()
	_at.basis = Basis(Vector3.UP, 0.6)
	_hips = 0.6


func _process(delta: float) -> void:
	_time += delta
	var yaw := _at.basis.get_euler().y
	var turning := 0.0
	_speed = move_toward(_speed, SPEEDS.get(_do, 0.0), delta * 9.0)
	match _do:
		"round": turning = 1.0
		"turn": turning = 1.6 if fmod(_time, 4.0) < 2.0 else 0.0
		"creep": _body.low = 1.0
	yaw += turning * delta
	var ahead := Vector3(sin(yaw), 0.0, cos(yaw))
	_at = Transform3D(Basis(Vector3.UP, yaw), _at.origin + ahead * _speed * delta)
	var off := wrapf(yaw - _hips, -PI, PI)
	_hips += off * (1.0 - exp(-_speed * delta / 0.5))
	if _speed < 0.1 and (turning == 0.0 and absf(off) > 0.25 or absf(off) > 1.9):
		_hips += signf(off) * 2.6 * delta
	_body.lies = _do == "lie" and fmod(_time, 6.0) < 4.0 or _do == "eat"
	var look := Vector3(0.0, 0.8, 5.0)
	if _do in ["look", "lie"]:
		look = Vector3(sin(_time * 0.8) * 5.0, 1.2, 2.5)
	_body.watches = _at * look
	var act := Tiger.Act.get(_do.to_upper(), Tiger.Act.NONE) as Tiger.Act
	var acted := fmod(_time, Tiger.length_of(act) + 0.3) if act != Tiger.Act.EAT else _time
	if acted > Tiger.length_of(act):
		act = Tiger.Act.NONE
	_body.in_air = act == Tiger.Act.LEAP
	_body.pose(_at, ahead * _speed, turning, wrapf(_hips - yaw, -PI, PI), act, acted, 1.0, delta)
	var heading := Basis(Vector3.UP, 0.6 if _do in ["round", "turn"] else yaw)
	_camera.look_at_from_position(_at.origin + heading * (_view * _far), _at.origin + heading * Vector3(0.0, 0.5, -0.1))
