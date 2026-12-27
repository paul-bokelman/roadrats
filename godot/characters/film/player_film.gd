class_name PlayerFilm
extends Node3D
## What is done to a player, as a friend on the truck sees it: tools/film.sh /abs/out.mp4 res://characters/film/player_film.tscn
##   --do=body    the guy walks about the deck, changes his clothes, is shoved          (--seconds=7)
##   --do=ghost   he dies and is gone; from 3 s on, what he sees himself; back at 7 s   (--seconds=9)
##   --do=small   half his size and back                                               (--seconds=8)
##   --do=lift    he floats off the back, and the truck drives on                       (--seconds=9)

const ALONG := 940.0

var _do := "body"
var _time := 0.0
var _done: Dictionary[float, bool] = {}
var _wants := PlayerIntent.new()
var _friend_wants := PlayerIntent.new()
var _me: Player
var _friend: Player

@onready var _track: TestTrack = $Track


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--do="):
			_do = arg.get_slice("=", 1)
	process_physics_priority = -1
	_track.place(ALONG, 14.0)
	_track.drive(ALONG)
	_track.box.hide()
	_track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-20, 0.1, -20)))
	_me = _track.players.me()
	_me.local.input.script_intent = _wants
	_track.ride(_me, 0.0, -2.3, 0.0)
	_friend = Player.create(1, 2)
	add_child(_friend)
	_friend.local.input.script_intent = _friend_wants
	_track.ride(_friend, 0.0, 0.1, 0.0)
	_seen_by(_friend)


func _seen_by(who: Player) -> void:
	who.local.view.make_current()
	for each: Player in [_me, _friend] as Array[Player]:
		(each.look as PlayerFigure).figure.set_own(each == who)


## True once, when the film gets there.
func _at(time: float) -> bool:
	if _time < time or _done.has(time):
		return false
	_done[time] = true
	return true


func _physics_process(delta: float) -> void:
	_time += delta
	_wants.move = Vector2.ZERO
	if not _me.ghost:
		_watch()
	match _do:
		"body":
			_body()
		"ghost":
			if _at(1.5):
				_me.become_ghost()
			if _at(3.0):
				_seen_by(_me)
			if _time > 3.0 and _me.ghost:
				_wants.move = Vector2(1.0 if _time < 5.0 else -1.0, 0.0)
			if _at(7.0):
				_seen_by(_friend)
				_me.come_back(_track.truck, Vector3(0.0, _track.truck.deck_height + 0.05, -2.2), PI)
		"small":
			if _at(1.0):
				_me.set_size(0.5)
			if _time > 2.6 and _time < 4.6:
				_me.yaw = PI * 0.5 if _time < 3.6 else -PI * 0.5
				_wants.move = Vector2(0, -0.5)
			if _at(5.0):
				_me.yaw = PI
				_me.set_size(1.0)
		"lift":
			if _at(1.0):
				_me.lift(0.9, 6.0)


func _watch() -> void:
	var to := _friend.frame().affine_inverse() * (_me.place().origin + Vector3.UP * _me.eye_height() * 0.7) - _friend.frame().affine_inverse() * _friend.eyes()
	_friend.yaw = lerp_angle(_friend.yaw, atan2(-to.x, -to.z), 0.1)
	_friend.pitch = lerpf(_friend.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 0.1)


func _body() -> void:
	if _time < 1.6:
		_me.yaw = PI * 0.5
		_wants.move = Vector2(0, -0.35 if _time < 0.8 else 0.0)
	elif _time < 3.0:
		_me.yaw = -PI * 0.5
		_wants.move = Vector2(0, -0.35 if _time < 2.6 else 0.0)
	else:
		_me.yaw = PI
	if _at(3.5):
		_me.wear(Outfit.for_slot(3))
	_friend_wants.move = Vector2(0, -1) if _time > 4.8 and _time < 6.0 else Vector2.ZERO
