class_name ThingsFilmStage
extends Node3D
## The stage of the films of hands and things (ThingsFilm): him and a friend in the lab, buttons pressed for them, and the
## camera, from beside or through his eyes. The films themselves are in things_film.gd.

var _view := _option("view", "carry")
var _mine := _option("eyes", "") == "me"
var _wants := PlayerIntent.new()
var _his := PlayerIntent.new()
var _camera := Camera3D.new()
var _look := Vector2(0.0, -0.45)        ## yaw, pitch he turns to
var _from := Vector3(3.2, 1.7, -1.2)
var _at := Vector3(0.0, 0.8, -0.6)
var _follows := true
var _middle := Vector3(6.0, 0.0, 20.0)  ## what the camera stands by when it doesn't follow him

var me: Player
var friend: Player
var hands: Hands

@onready var lab: ThingsLab = $Lab


static func _option(called: String, otherwise: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return otherwise


func _enter_tree() -> void:
	($Lab as ThingsLab).lays_out = false


## Him in the lab, the camera on him. The film calls it first.
func _set_up() -> void:
	me = lab.track.players.me()
	hands = Hands.of(me)
	me.local.input.script_intent = _wants
	_stand(me, Vector3(6.0, 0.03, 20.0), 0.0)
	add_child(_camera)
	_camera.fov = 50.0
	if not _mine or _view == "brake":
		hands.motion.from_outside = true
		(me.look as PlayerFigure).figure.set_own(false)
		_camera.make_current()


func _stand(player: Player, at: Vector3, yaw: float) -> void:
	player.put_at(Transform3D(Basis.IDENTITY, at))
	player.yaw = yaw


func _friend(at: Vector3) -> Player:
	friend = Player.create(1)
	friend.name = "Friend"
	add_child(friend)
	ThingsLab.dress(friend)
	(friend.look as PlayerFigure).figure.set_own(false)
	Hands.give(friend).motion.from_outside = true
	friend.local.input.script_intent = _his
	friend.local.view.current = false
	_stand(friend, at, PI)
	if _mine:
		me.local.view.make_current()
	else:
		_camera.make_current()
	return friend


func _wait(time: float) -> void:
	for i in roundi(time * 120.0):
		await get_tree().physics_frame


func _put(kind: StringName, ahead: float, high := 0.05) -> Thing:
	return lab.things.put_out(kind, Transform3D(Basis.IDENTITY, me.global_position + Vector3(0, high, -ahead)))


func _press(button: String, time: float, whose := hands) -> void:
	whose.player.local.input.script_intent.punch_held = button == "punch"
	whose.player.local.input.script_intent.throw_held = button == "throw"
	await _wait(time)
	whose.player.local.input.script_intent.punch_held = false
	whose.player.local.input.script_intent.throw_held = false


# --- The camera -----------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	me.yaw = lerp_angle(me.yaw, _look.x, 1.0 - exp(-7.0 * delta))
	me.pitch = lerpf(me.pitch, _look.y, 1.0 - exp(-7.0 * delta))


func _process(_delta: float) -> void:
	if not _camera.current:
		return
	if _view == "brake":
		var frame := lab.track.truck.shown_transform()
		_camera.look_at_from_position(frame * Vector3(4.6, 3.0, -4.2), frame * Vector3(0, 1.3, -0.9))
		return
	var middle := me.shown_transform().origin if _follows else _middle
	_camera.look_at_from_position(middle + _from, middle + _at)
