extends Node3D
## The guy doing what he does, for pictures and films:
##   tools/film.sh /abs/out.mp4 res://cast/viewer.tscn --do=walk [--wear=red,polo,bum_bag/blue | --row=colour|hat|top|extra|mixed|keepers] [--view=front|side|back|three|own] [--evening=1]
## Without --wear or --row: four, as players start. --do=parade (one is knocked over), slope, drive, drunk, treads, stand, look, hand (one hand from all round), walk, run, strafe, jump, sit, carry, give, talk, crouch, wind, fall, hands (his own eyes), poses (the same, every shape his hands take, one a second), cab (two in the real truck: the handbrake, then the passenger at the wheel; --view=own: the driver's eyes), broom, wipe, drink, dangle, float, brace, hiccup, all, bend;
## --close=1: his hands shut. --small=0.5: half as big (every second one). --do=cost prints what they take of a frame.

const APART := 1.15
const SUN_ASIDE := 0.75             ## they face the sun, turned this far from it
const TRUCK := "res://truck/look/truck.glb"
const FLOOR := 0.40                 ## metres a seat's cushion is over the cab's floor
const VIEWS := {"front": 0.0, "three": 0.65, "side": PI / 2.0, "back": PI}
const BENDS: Dictionary[int, Vector3] = {
	FigureBones.UPPER_L: Vector3(1.2, 0, 0.5), FigureBones.FORE_L: Vector3(1.2, 0, 0), FigureBones.UPPER_R: Vector3(0, 0, 1.7),
	FigureBones.THIGH_L: Vector3(1.4, 0, 0), FigureBones.SHIN_L: Vector3(-1.2, 0, 0), FigureBones.THIGH_R: Vector3(-0.6, 0, 0),
	FigureBones.SHIN_R: Vector3(-0.9, 0, 0), FigureBones.SPINE: Vector3(-0.2, 0, 0.2), FigureBones.NECK: Vector3(0, 0.45, 0),
	FigureBones.HEAD: Vector3(0, 0.45, 0),
}
## [shape, the palm before his eyes, where the fingers point, the back of the hand, metres across what it holds]: the right hand's
const POSES: Array[Array] = [
	[HandPoses.Pose.RELAXED, Vector3(0.22, -0.20, -0.46), Vector3(-0.25, 0.25, -1.0), Vector3(0.3, 1.0, 0.2), 0.0],
	[HandPoses.Pose.OPEN, Vector3(0.22, -0.17, -0.46), Vector3(-0.2, 0.45, -1.0), Vector3(0.3, 1.0, 0.4), 0.0],
	[HandPoses.Pose.POINT, Vector3(0.18, -0.17, -0.46), Vector3(-0.1, 0.2, -1.0), Vector3(0.5, 1.0, 0.2), 0.0],
	[HandPoses.Pose.PINCH, Vector3(0.18, -0.17, -0.42), Vector3(-0.5, 0.45, -1.0), Vector3(1.0, 0.5, 0.1), 0.03],
	[HandPoses.Pose.JAR, Vector3(0.26, -0.19, -0.48), Vector3(-0.36, 0.06, -0.93), Vector3(0.93, 0.1, 0.34), 0.13],
	[HandPoses.Pose.BOTTLE, Vector3(0.23, -0.19, -0.48), Vector3(-0.36, 0.06, -0.93), Vector3(0.93, 0.1, 0.34), 0.07],
	[HandPoses.Pose.RAIL, Vector3(0.2, -0.2, -0.46), Vector3(-0.1, 0.05, -1.0), Vector3(0.1, 1.0, 0.2), 0.042],
	[HandPoses.Pose.FLAT, Vector3(0.18, -0.13, -0.5), Vector3(-0.15, 1.0, -0.25), Vector3(0.1, 0.2, 1.0), 0.0],
	[HandPoses.Pose.FIST, Vector3(0.17, -0.18, -0.44), Vector3(-0.2, 0.25, -1.0), Vector3(0.75, 0.8, 0.1), 0.0],
	[HandPoses.Pose.FIST, Vector3(0.27, -0.1, -0.28), Vector3(-0.3, 0.2, -1.0), Vector3(0.9, 0.35, 0.2), 0.0],
]

@onready var _camera := $Camera as Camera3D
@onready var _wheel := $Wheel as Node3D
@onready var _things: Array[Node3D] = [$Box as Node3D, $Seat as Node3D, $Can as Node3D]

var _figures: Array[Figure] = []
var _at: Array[Vector3] = []
var _up: Array[float] = []
var _speed: Array[Vector3] = []
var _yaw := 0.0
var _do := "stand"
var _truck: Node3D = null
var _own_view := false
var _view := 0.0
var _far := 1.0
var _close := -1.0                  ## --close: how far his hands stay shut
var _time := 0.0
var _spent: Array[int] = []
var _steps: Array[float] = []
var _awake: Array[int] = []


func _ready() -> void:
	var row: Array[Outfit] = []
	var small := 1.0
	for slot in 4:
		row.append(Outfit.for_slot(slot))
	var ground := ($Ground/Mesh as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	ground.set_shader_parameter(&"base", Palette.SAND)
	for thing: Node3D in _things:
		var own := (thing as MeshInstance3D).mesh.surface_get_material(0).duplicate() as ShaderMaterial
		own.set_shader_parameter(&"base", Color(0.78, 0.55, 0.33) if thing != _things[2] else Palette.PLAYERS[1])
		(thing as MeshInstance3D).material_override = own
	for arg: String in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--do": _do = value
			"--wear":
				row.clear()
				for each: String in value.split("/"):
					row.append(_dressed(each.split(",")))
			"--row": row = _row(value)
			"--close": _close = value.to_float()
			"--small": small = value.to_float()
			"--view":
				_view = VIEWS.get(value, 0.0)
				_own_view = value == "own"
			"--far": _far = value.to_float()
			"--evening": ($Air as DesertAir).evening = value.to_float()
	for outfit: Outfit in row:
		var figure := Figure.create(outfit)
		figure.size = small if _figures.size() % 2 == 0 else 1.0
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
	if _do == "cab":
		_get_in()
	if _do in ["hands", "poses"] or _own_view:
		_figures[0].set_own(true)
	if _do == "slope":
		($Uneven as Node3D).global_transform = Transform3D(Basis(Vector3.UP, _yaw), _middle())
		for part: Node in $Uneven.find_children("Mesh"):
			(part as MeshInstance3D).material_override = (_things[0] as MeshInstance3D).material_override
	else:
		$Uneven.free()
	_place_camera()


func _dressed(ids: PackedStringArray) -> Outfit:
	var out := Outfit.for_slot(0)
	for id: String in ids:
		out.with(StringName(id))
	return out


## Everything there is for one place, side by side; mixed: eight players who chose; keepers: the five at the stops, after a player.
func _row(what: String) -> Array[Outfit]:
	var out: Array[Outfit] = []
	if what == "mixed":
		for each: String in ["blue", "red,polo,bucket_hat", "green,cowboy_hat,bum_bag", "yellow,leather_jacket,no_hat,sunglasses", "pink,leather_jacket,cowboy_hat",
				"purple,polo,no_hat,bum_bag", "teal,bucket_hat,sunglasses", "navy,polo,cowboy_hat,sunglasses"]:
			out.append(_dressed(each.split(",")))
		return out
	if what == "keepers":
		out.append(Outfit.for_slot(0))
		for who: StringName in Outfit.KEEPERS:
			out.append(Outfit.for_keeper(who))
		return out
	for def: WearDef in Outfit.choices(WearDef.Place.keys().find(what.to_upper()) as WearDef.Place):
		out.append(_dressed([def.id]))
	return out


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
		"float":
			figure.on_floor = false
			figure.floating = true
			_at[i].y = 0.35 + minf(_time, 4.0) * 0.12 + 0.05 * sin(_time * 1.3 + i)
		"brace":
			figure.pushed = Vector3(sin(_time * 1.7) * 7.0, 0.0, cos(_time * 0.9) * 5.0).rotated(Vector3.UP, _yaw)
		"hiccup":
			if fmod(_time + i * 0.3, 1.4) < delta:
				figure.hiccup()
		"treads":
			figure.treads = 5.4
		"drunk":
			figure.lean = Vector2(sin(_time * 1.6), cos(_time * 1.1)) * 0.4
		"parade":
			wanted = Vector3(0, 0, -2.9) if not figure.is_limp() else Vector3.ZERO
		"walk", "cost", "slope":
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
	if not figure.on_floor and not figure.floating:
		_up[i] -= 14.0 * delta
		_at[i].y += _up[i] * delta
		if _at[i].y <= 0.0:
			_at[i].y = 0.0
			_up[i] = 0.0
			figure.on_floor = true
	var fell := figure.is_limp()
	if what == "parade" and i == 1 and _time > 2.5 and _time < 2.6 and not fell:
		_speed[i] = Vector3(1.0, 0.0, -5.0).rotated(Vector3.UP, _yaw)
		_up[i] = 3.0
		figure.on_floor = false
		figure.fall(_speed[i] + Vector3.UP * _up[i])
	if what == "fall":
		var beat := fmod(_time + (0.0 if _do == "fall" else 1.0), 4.0)
		if beat > 0.6 and beat < 0.7 and not fell:
			_speed[i] = Vector3(sin(i * 2.0) * 1.5, 0.0, 1.8 if i % 2 == 0 else -3.4).rotated(Vector3.UP, _yaw)
			_up[i] = 3.4
			figure.on_floor = false
			figure.fall(_speed[i] + Vector3.UP * _up[i])
		elif beat > 3.0 and fell:
			figure.get_up()
	if what == "carry":
		figure.carry(0.42, Figure.TUNING.eye_height * 0.52)
	elif what == "give":
		figure.hold_out(Figure.Hand.RIGHT)
	elif what in ["sit", "drive"]:
		figure.sit(0.45)
	elif what == "dangle":
		_at[i].y = 0.0
		figure.sit(0.95)
	elif what == "cab":
		_work(figure, i)
	elif what in ["broom", "wipe", "drink"]:
		_serve(figure, what)
	elif what in ["grip", "hand"]:
		figure.hold_out(Figure.Hand.RIGHT)
		figure.hold_out(Figure.Hand.LEFT)
		for side: Figure.Hand in Figure.Hand.values():
			figure.close_hand(side, _close if _close >= 0.0 else 0.5 - 0.5 * cos(_time * TAU))
	elif what not in ["hands", "poses"]:
		figure.let_go()
	if figure.is_limp():
		_speed[i] = _speed[i].move_toward(Vector3.ZERO, (7.0 if figure.on_floor else 0.0) * delta)
	else:
		_speed[i] = _speed[i].move_toward(wanted.rotated(Vector3.UP, _yaw), 32.0 * delta)
	_at[i] += _speed[i] * delta
	if what == "slope":
		_at[i].y = move_toward(_at[i].y, _ground_at(_at[i]), delta * 3.0)
	if _own_view and what != "cab":         # up to the sky and down to his feet
		pitch = -1.35 * sin(_time * 1.57)
		look = 0.0
	figure.look_pitch = pitch
	if what == "hands":
		_own(figure)
	elif what == "poses":
		_poses(figure)
	figure.pose(_at[i], _yaw + look, _speed[i] + Vector3(0, _up[i], 0), delta)
	if what == "bend":
		for bone: int in BENDS:
			figure.bones.turn[bone] = Quaternion.from_euler(BENDS[bone])
		figure.bones.write()
	if what != "broom":
		_show_things(figure, i, what)


## broom: he sweeps, holds it up from 1.5 s on and strikes every second; drink: a bottle, then a pill.
func _serve(figure: Figure, what: String) -> void:
	figure.twist = 0.0
	if what == "wipe":
		figure.wipe(0.72)
	elif what == "drink":
		var beat := fmod(_time, 3.0)
		figure.drinks = move_toward(figure.drinks, 1.0 if beat > 0.4 and beat < 1.2 or beat > 1.9 and beat < 2.6 else 0.0, 0.08)
		if figure.drinks > 0.0:
			figure.to_mouth(Figure.Hand.RIGHT, 0.07 if beat < 1.5 else 0.0)
		else:
			figure.hold_out(Figure.Hand.RIGHT)
	else:
		var beat := fmod(maxf(_time - 1.5, 0.0), 1.0)
		var swing := -smoothstep(0.0, 0.45, beat) + 2.0 * smoothstep(0.5, 0.68, beat) - smoothstep(0.8, 1.0, beat)
		figure.twist = swing * 0.6
		var broom := figure.hold_broom(smoothstep(1.2, 1.6, _time), swing)
		_things[2].visible = true
		_things[2].global_transform = broom * Transform3D(Basis.from_scale(Vector3(0.5, 8.5, 0.5)), Vector3(0.0, -0.2, 0.0))
		_things[0].visible = true
		_things[0].global_transform = broom * Transform3D(Basis.from_scale(Vector3(0.6, 0.6, 0.25)), Vector3(0.0, -0.75, 0.0))


## Two of them, in the cab of the real truck.
func _get_in() -> void:
	_truck = (load(TRUCK) as PackedScene).instantiate() as Node3D
	add_child(_truck)
	_truck.rotation.y = _yaw + PI
	for i in mini(_figures.size(), 2):
		_at[i] = (_truck.find_child("seat_driver" if i == 0 else "seat_passenger", true, false) as Node3D).global_position + Vector3.DOWN * FLOOR


func _work(figure: Figure, i: int) -> void:
	var wheel := _truck.find_child("steering*", true, false) as Node3D
	var lever := _truck.find_child("handbrake", true, false) as Node3D
	wheel.rotation.z = sin(_time * 1.8) * 1.3
	lever.rotation.x = deg_to_rad(-35.0) if i == 0 and _time > 2.0 and _time < 3.5 else 0.0
	figure.sit(FLOOR, 1.12 if _own_view and i == 0 else -1.0)
	if i == 0:
		figure.drive(wheel.global_transform, 0.25)
		figure.let_go()
		if _time > 2.0 and _time < 3.5:
			figure.reach(Figure.Hand.RIGHT, Transform3D(Basis.looking_at(-figure.global_basis.z, figure.global_basis.x), lever.global_transform * Vector3(0.0, 0.57, 0.0) + figure.global_basis.x * 0.018))
			figure.grip(Figure.Hand.RIGHT, 0.035)
	elif _time > 4.0 and _time < 6.5:
		figure.grab_wheel(wheel.global_transform, 0.25)
	else:
		figure.leave_wheel()
		figure.let_go()
		if _time > 1.0 and _time < 2.0:
			figure.touch(Figure.Hand.LEFT, (_truck.find_child("radio_knob_R", true, false) as Node3D).global_position)
		elif _time > 2.6 and _time < 3.6:
			figure.touch(Figure.Hand.LEFT, (_truck.find_child("spot_pills", true, false) as Node3D).global_position + Vector3.UP * 0.06, 0.1)


## What he does to his own hands, before his own eyes.
func _own(figure: Figure) -> void:
	if _time > 5.0:
		figure.let_go(Figure.Hand.LEFT)
		figure.hold_out(Figure.Hand.RIGHT)
		return
	var eyes := _camera.global_transform
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var at := Transform3D(Basis.looking_at(Vector3(-out * 0.2, 0.3, -1.0), Vector3(out * 0.3, 1.0, 0.2)), Vector3(out * 0.21, -0.17, -0.5))
		if _time > 1.5:
			at = Transform3D(Basis.looking_at(Vector3(-out * 0.3, 0.35, -1.0), Vector3(out, 0.45, 0.1)), Vector3(out * 0.19, -0.17, -0.48))
		figure.reach(side as Figure.Hand, eyes * at)
		figure.close_hand(side as Figure.Hand, 0.05 if _time < 1.5 else 0.5 - 0.5 * cos((_time - 1.5) * 4.0))


## Every shape a hand takes, in the order of POSES, before his own eyes: both hands do the same.
func _poses(figure: Figure) -> void:
	var now: Array = POSES[int(_time) % POSES.size()]
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var over := Vector3(out, 1.0, 1.0)
		var at := Transform3D(Basis.looking_at((now[2] as Vector3) * over, (now[3] as Vector3) * over), (now[1] as Vector3) * over)
		figure.reach(side as Figure.Hand, _camera.global_transform * at)
		if (now[4] as float) > 0.03:
			figure.grip(side as Figure.Hand, now[4] as float)
		else:
			figure.shape_hand(side as Figure.Hand, now[0] as HandPoses.Pose)


func _show_things(figure: Figure, i: int, what: String) -> void:
	if i > 0:
		return
	_things[0].visible = what == "carry"
	_things[1].visible = what in ["sit", "dangle"]
	_things[2].visible = what == "give"
	if what == "poses":
		_hold_can(figure)
		return
	_wheel.visible = what in ["drive", "wheel"]
	if what in ["drive", "wheel"]:
		var turned := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, sin(_time * 1.5) * 1.4)
		_wheel.global_transform = Transform3D(turned, _at[0] + Vector3(0, 0.82, -0.66).rotated(Vector3.UP, _yaw))
		figure.drive(_wheel.global_transform, 0.2)
	var left := figure.palm(Figure.Hand.LEFT).origin
	var right := figure.palm(Figure.Hand.RIGHT)
	_things[0].global_position = (left + right.origin) * 0.5 + Vector3.UP * 0.17
	_things[0].rotation.y = _yaw
	_things[1].rotation.y = _yaw
	_things[1].global_position = _middle() + Vector3(0, 0.725 if what == "dangle" else 0.225, 0.08).rotated(Vector3.UP, _yaw)
	_things[2].global_transform = Transform3D(Basis.IDENTITY, right.origin + right.basis * Vector3(0, -0.035, 0))


## What the pose is for: a pill, a jar, a bottle or a rail (the can, made to fit).
func _hold_can(figure: Figure) -> void:
	var now: Array = POSES[int(_time) % POSES.size()]
	var across := now[4] as float
	_things[2].visible = across > 0.0
	if across <= 0.0:
		return
	var pill := now[0] as HandPoses.Pose == HandPoses.Pose.PINCH
	var palm := figure.palm(Figure.Hand.RIGHT)
	var long: float = 0.012 if pill else (0.5 if across < 0.06 else 0.2)
	var middle := Vector3(-0.04, -0.03, -0.046) if pill else Vector3(0.0, -across * 0.5, 0.0)
	_things[2].global_transform = palm * Transform3D((Basis(Vector3.RIGHT, 1.3) if pill else Basis(Vector3.BACK, PI / 2.0)) * Basis.from_scale(Vector3(across / 0.07, long / 0.13, across / 0.07)), middle)


func _ground_at(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 3, at.z), Vector3(at.x, -1, at.z)))
	return (hit.position as Vector3).y if not hit.is_empty() else 0.0


func _place_camera() -> void:
	if _do in ["hands", "poses"]:
		var from := _at[0] + Vector3.UP * Figure.TUNING.eye_height
		_camera.fov = 75.0
		_camera.global_transform = Transform3D(Basis.from_euler(Vector3(-0.12 if _time < 3.5 or _do == "poses" else (-1.0 if _time < 5.0 else -0.3), _yaw, 0)), from)
		return
	if _do == "cab" and _own_view:
		_camera.fov = 75.0
		_camera.global_transform = Transform3D(Basis.from_euler(Vector3(-0.35, _yaw, 0)), _at[0] + Vector3.UP * 1.12)
		return
	if _own_view:
		var figure := _figures[0]
		_camera.fov = 75.0
		_camera.global_transform = Transform3D(Basis.from_euler(Vector3(figure.look_pitch, _yaw, 0)), _at[0] + Vector3.UP * (0.867 if figure.crouching else Figure.TUNING.eye_height) * figure.size)
		return
	if _do == "cab":                        # from the dash
		var seats := (_at[0] + _at[1]) * 0.5 + Vector3.UP * 0.95
		var from := Vector3(0.0, 0.36, -0.60)
		_camera.fov = 88.0
		_camera.look_at_from_position(seats + from.rotated(Vector3.UP, _yaw), seats)
		return
	if _do == "hand":                       # one of his hands from all round, once a second
		var hand := _figures[0].palm(Figure.Hand.RIGHT)
		var way: Vector3 = [Vector3(0, 1, 0.4), Vector3(0, -1, 0.4), Vector3(-1, 0.3, 0.3), Vector3(0.1, 0.3, -1)][int(_time) % 4]
		_camera.fov = 28.0
		_camera.look_at_from_position(hand * (way.normalized() * 0.75), hand.origin, hand.basis * (Vector3.FORWARD if absf(way.y) > 0.9 else Vector3.UP))
		return
	var middle := _middle() + Vector3(0, 0.82, 0)
	if _do == "grip":
		middle.y = Figure.TUNING.eye_height * 0.72
	var width := maxf(_figures.size() * APART * absf(cos(_view)), 1.9) + 0.5
	_camera.fov = 28.0
	var from := middle + Vector3(-sin(_view), 0.14, -cos(_view)).normalized().rotated(Vector3.UP, _yaw) * (width / 1.77 / 0.499 + 1.2) * _far
	_camera.look_at_from_position(from, middle)


func _middle() -> Vector3:
	var out := Vector3.ZERO
	for at: Vector3 in _at:
		out += Vector3(at.x, 0.0, at.z) / _at.size()
	return out


func _count(spent: int) -> void:
	_spent.append(spent)
	_steps.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	var awake := 0
	for figure: Figure in _figures:
		awake += figure.flop.awake() if figure.flop != null else 0
	_awake.append(awake)
	if _spent.size() == 200:
		for i in _figures.size():
			_figures[i].fall(Vector3(1.0, 2.0, 3.0))
	if _spent.size() < 700:
		return
	var walking := _spent.slice(40, 199)
	var lying := _spent.slice(210, 300)
	var most: int = _awake.slice(200).max()
	walking.sort()
	lying.sort()
	print("COST script, four walking: %.3f ms a frame (middle), %.3f (one in ten is worse); tumbling: %.3f" % [
		walking[walking.size() / 2] / 1000.0, walking[walking.size() * 9 / 10] / 1000.0, lying[lying.size() / 2] / 1000.0])
	print("COST physics step: walking %.3f ms, tumbling %.3f, at rest %.3f; awake bodies at most %d, at the end %d; bodies in one: %d" % [
		_middle_of(_steps.slice(100, 199)), _middle_of(_steps.slice(210, 300)), _middle_of(_steps.slice(600)), most, _awake[-1], FigureFlop.LIMP.size()])
	get_tree().quit()


func _middle_of(all: Array[float]) -> float:
	all.sort()
	return all[all.size() / 2]
