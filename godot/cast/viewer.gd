extends Node3D
## The six guys doing what they do, for pictures and films:
##   tools/film.sh /abs/out.mp4 res://cast/viewer.tscn --do=walk [--guy=gary] [--view=front|side|back|three] [--evening=1]
## --do=stand, look, walk, run, strafe, jump, sit, carry, give, talk, crouch, wind, fall, hands (his own eyes), all, bend;
## --do=cost prints what they take of a frame.

const APART := 1.15
const SUN_ASIDE := 0.75             ## they face the sun, turned this far from it
const VIEWS := {"front": 0.0, "three": 0.65, "side": PI / 2.0, "back": PI}
const BENDS: Dictionary[int, Vector3] = {
	FigureBones.UPPER_L: Vector3(1.2, 0, 0.5), FigureBones.FORE_L: Vector3(1.2, 0, 0), FigureBones.UPPER_R: Vector3(0, 0, 1.7),
	FigureBones.THIGH_L: Vector3(1.4, 0, 0), FigureBones.SHIN_L: Vector3(-1.2, 0, 0), FigureBones.THIGH_R: Vector3(-0.6, 0, 0),
	FigureBones.SHIN_R: Vector3(-0.9, 0, 0), FigureBones.SPINE: Vector3(-0.2, 0, 0.2), FigureBones.NECK: Vector3(0, 0.45, 0),
	FigureBones.HEAD: Vector3(0, 0.45, 0), FigureBones.FINGERS_R: Vector3(-0.9, 0, 0),
}

@onready var _camera := $Camera as Camera3D
@onready var _things: Array[Node3D] = [$Box as Node3D, $Seat as Node3D, $Can as Node3D]

var _figures: Array[Figure] = []
var _at: Array[Vector3] = []
var _up: Array[float] = []
var _speed: Array[Vector3] = []
var _yaw := 0.0
var _do := "stand"
var _view := 0.0
var _far := 1.0
var _time := 0.0
var _spent: Array[int] = []


func _ready() -> void:
	var only := ""
	var ground := ($Ground/Mesh as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	ground.set_shader_parameter(&"base", Palette.SAND)
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--do": _do = value
			"--guy": only = value
			"--view": _view = VIEWS.get(value, 0.0)
			"--far": _far = value.to_float()
			"--evening": ($Air as DesertAir).evening = value.to_float()
	var ids: Array[StringName] = [&"gary", &"doug", &"neil", &"keith", &"pete", &"kevin"]
	if _do == "cost":
		ids.resize(4)
	for i in ids.size():
		if only != "" and String(ids[i]) != only:
			continue
		var figure := Figure.create(Content.find(&"guy", ids[i]) as GuyDef)
		add_child(figure)
		_figures.append(figure)
		_up.append(0.0)
		_speed.append(Vector3.ZERO)
	for i in _figures.size():
		_at.append(Vector3((i - (_figures.size() - 1) * 0.5) * -APART, 0.0, 0.0))
	var sun := ($Air as DesertAir).sun.global_basis.z
	_yaw = atan2(-sun.x, -sun.z) + SUN_ASIDE
	for i in _at.size():
		_at[i] = _at[i].rotated(Vector3.UP, _yaw)
	for thing: Node3D in _things:
		thing.visible = false
	if _do == "hands":
		_figures[0].set_own(true)
	_place_camera()


func _process(delta: float) -> void:
	_time += delta
	var begin := Time.get_ticks_usec()
	for i in _figures.size():
		_act(i, _part(), delta)
	if _do == "cost":
		_count(Time.get_ticks_usec() - begin)
	_place_camera()


func _part() -> String:
	if _do != "all":
		return _do
	for entry: Array in [["stand", 1.0], ["look", 3.0], ["walk", 5.0], ["run", 7.5], ["stand", 8.5], ["jump", 10.0], ["talk", 12.0], ["give", 13.0], ["carry", 15.0], ["fall", 19.0]]:
		if _time < (entry[1] as float):
			return entry[0]
	return "stand"


func _act(i: int, what: String, delta: float) -> void:
	var figure := _figures[i]
	var wanted := Vector3.ZERO
	var look := 0.0
	var pitch := 0.0
	figure.loudness = 0.0
	figure.crouching = what == "crouch"
	figure.wind = 0.0
	match what:
		"look":
			look = sin(_time * 1.7) * 1.4
			pitch = sin(_time * 1.1) * 0.5
		"walk", "cost":
			wanted = Vector3(0, 0, -2.9)
		"run":
			wanted = Vector3(0, 0, -5.4)
		"carry":
			wanted = Vector3(0, 0, -2.2) if fmod(_time, 4.0) > 1.0 else Vector3.ZERO
		"strafe":
			wanted = Vector3(sin(_time * 1.5) * 4.0, 0, -1.2)
		"crouch":
			wanted = Vector3(0, 0, -1.4) if _time > 1.0 else Vector3.ZERO
		"wind":
			figure.wind = clampf(_time * 7.0 - 3.0, 0.0, 24.0)
		"talk":
			figure.loudness = clampf(sin(_time * 21.0 + i) * 0.5 + sin(_time * 7.3 + i * 2) * 0.6 + 0.1, 0.0, 1.0)
			look = sin(_time * 0.8 + i) * 0.3
		"jump":
			if figure.on_floor and fmod(_time + i * 0.1, 1.1) < 0.05:
				_up[i] = 5.0
				figure.on_floor = false
	if not figure.on_floor:
		_up[i] -= 14.0 * delta
		_at[i].y += _up[i] * delta
		if _at[i].y <= 0.0:
			_at[i].y = 0.0
			_up[i] = 0.0
			figure.on_floor = true
	var fell := figure.is_limp()
	if what == "fall":
		var beat := fmod(_time + (0.0 if _do == "fall" else 1.0), 4.0)
		if beat > 0.6 and beat < 0.7 and not fell:
			figure.fall(Vector3(sin(i * 2.0) * 1.5, 2.6, 4.5 if i % 2 == 0 else -4.0).rotated(Vector3.UP, _yaw))
		elif beat > 3.0 and fell:
			_at[i] = _lies(figure, i)
			figure.get_up()
	if what == "carry":
		figure.carry(0.42, figure.guy.eye_height * 0.52)
	elif what == "give":
		figure.hold_out(Figure.Hand.RIGHT)
	elif what == "sit":
		figure.sit(0.45)
	elif what != "hands":
		figure.let_go()
	_speed[i] = _speed[i].move_toward(wanted.rotated(Vector3.UP, _yaw), 32.0 * delta)
	_at[i] += _speed[i] * delta
	figure.look_pitch = pitch
	if what == "hands":
		_own(figure)
	figure.pose(_at[i], _yaw + look, _speed[i] + Vector3(0, _up[i], 0), delta)
	if what == "bend":
		for bone: int in BENDS:
			figure.bones.turn[bone] = Quaternion.from_euler(BENDS[bone])
		figure.bones.write()
	_show_things(figure, i, what)


## (In the game the player rolls along under him; here he gets up where he lies.)
func _lies(figure: Figure, i: int) -> Vector3:
	var hips := figure.bones.skeleton.global_transform * figure.bones.pose_of(FigureBones.PELVIS).origin
	return Vector3(hips.x, 0.0, hips.z) if hips.distance_to(_at[i]) < 6.0 else _at[i]


## What he does to his own hands, before his own eyes.
func _own(figure: Figure) -> void:
	var eyes := _camera.global_transform
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var at := Transform3D(Basis.looking_at(Vector3(-out * 0.35, 0.25, -1.0), Vector3(out * 0.5, 1.0, 0.0)), Vector3(out * 0.2, -0.2, -0.46))
		if _time > 1.5:
			at = Transform3D(Basis.looking_at(Vector3(-out * 0.3, 0.3, -1.0), Vector3(out, 0.2, 0.0)), Vector3(out * 0.17, -0.18, -0.44))
		figure.reach(side as Figure.Hand, eyes * at)
		figure.close_hand(side as Figure.Hand, 0.05 if _time < 1.5 else 0.5 - 0.5 * cos((_time - 1.5) * 4.0))


func _show_things(figure: Figure, i: int, what: String) -> void:
	if i > 0:
		return
	_things[0].visible = what == "carry"
	_things[1].visible = what == "sit"
	_things[2].visible = what == "give"
	var left := figure.palm(Figure.Hand.LEFT).origin
	var right := figure.palm(Figure.Hand.RIGHT)
	_things[0].global_position = (left + right.origin) * 0.5 + Vector3.UP * 0.17
	_things[0].rotation.y = _yaw
	_things[1].rotation.y = _yaw
	_things[1].global_position = _at[i] + Vector3(0, 0.225, 0.08).rotated(Vector3.UP, _yaw)
	_things[2].global_transform = Transform3D(Basis.IDENTITY, right.origin + right.basis * Vector3(0, -0.035, 0))


func _place_camera() -> void:
	if _do == "hands":
		var from := _at[0] + Vector3.UP * _figures[0].guy.eye_height
		_camera.fov = 75.0
		_camera.global_transform = Transform3D(Basis.from_euler(Vector3(-0.12 if _time < 3.5 else -1.0, _yaw, 0)), from)
		return
	var middle := Vector3(0, 0.82, 0)
	for at: Vector3 in _at:
		middle += Vector3(at.x, 0.0, at.z) / _at.size()
	var width := maxf(_figures.size() * APART * absf(cos(_view)), 1.9) + 0.5
	_camera.fov = 28.0
	var from := middle + Vector3(-sin(_view), 0.14, -cos(_view)).normalized().rotated(Vector3.UP, _yaw) * (width / 1.77 / 0.499 + 1.2) * _far
	_camera.look_at_from_position(from, middle)


func _count(spent: int) -> void:
	_spent.append(spent)
	if _spent.size() == 200:
		for i in _figures.size():
			_figures[i].fall(Vector3(1.0, 2.0, 3.0))
	if _spent.size() < 400:
		return
	var walking := _spent.slice(40, 199)
	var lying := _spent.slice(210, 400)
	walking.sort()
	lying.sort()
	print("COST four walking: %.3f ms a frame (middle), %.3f ms (one in ten is worse). Four knocked down: %.3f ms, and %d bodies" % [
		walking[walking.size() / 2] / 1000.0, walking[walking.size() * 9 / 10] / 1000.0, lying[lying.size() / 2] / 1000.0,
		Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)])
	print("COST physics step: %.3f ms" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0))
	get_tree().quit()
