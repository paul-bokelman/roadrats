class_name PlayerFilm
extends Node3D
## What is done to a player, as a friend on the truck sees it: tools/film.sh /abs/out.mp4 res://characters/film/player_film.tscn
##   --do=body    the guy walks about the deck, changes his clothes, is shoved          (--seconds=7)
##   --do=ghost   he dies and is gone; from 3 s on, what he sees himself; back at 7 s   (--seconds=9)
##   --do=small   half his size and back                                               (--seconds=8)
##   --do=steps   he walks from the truck to the trailer and back; then again, as he sees it himself   (--seconds=9)
##   --do=side    the truck stands: up its side step and over the wall, as he sees it, then as a friend beside it does (--seconds=9)
##   --do=lift    he floats off the back, and the truck drives on                       (--seconds=9)
##   --do=tired   he holds the wall as his strength goes, his fingers slip and open: as he sees it, from 8 s as a friend does (--seconds=16)
##   --do=spent   on the ground: he tires until he is spent, seen from 10 m, then from 3   (--seconds=12)
##   --do=carry   a crate in his hands as his strength goes: it sinks, shakes and drops; as he sees it (--seconds=9)
##   --do=board   the rig stands: he runs at the truck's side, the trailer's side and its back, jumps and is up; as he sees it,
##                `--eyes=friend`: as a friend beside it does; `--rolls`: while it rolls at 2.5 m/s   (--seconds=12)
##   --do=rough   he runs about bad ground for 12 s, seen by a friend in the middle of it (--seconds=12)
##   --do=rocks   the real thing: over the field of rocks at 9 m/s he holds the wall, his friend holds nothing; as he sees it,
##                `--eyes=friend`: as the friend does   (--seconds=10)
##   --do=thrown  on the trailer a big bump throws him, who holds nothing; his friend holds the stake and stays (--seconds=7)

const ALONG := 940.0

var _do := "body"
var _time := 0.0
var _done: Dictionary[float, bool] = {}
var _wants := PlayerIntent.new()
var _friend_wants := PlayerIntent.new()
var _me: Player
var _friend: Player
var _controls := TruckControls.new()

@onready var _track: TestTrack = $Track


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--do="):
			_do = arg.get_slice("=", 1)
	process_physics_priority = -1
	if _do in ["side", "spent", "carry", "rough"] or _do == "board" and "--rolls" not in OS.get_cmdline_user_args():
		_track.place(ALONG)
		_track.truck.handbrake_on = true
	elif _do == "board":
		_track.place(ALONG, 2.5)
		_track.drive(ALONG).top = 2.5
	elif _do == "rocks":
		_track.place_rough(TrackRough.ROCKS.x - 16.0, ROCKS_AT)
		_track.truck.script_controls = _controls
	else:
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
	Hands.give(_me)
	Hands.give(_friend)
	_seen_by(_friend)
	if _do == "rough":
		var patch := RoughPatch.new()
		patch.position = _track.truck.global_position + Vector3(0, 300.0, 0)
		add_child(patch)
		_me.put_at(Transform3D(Basis.IDENTITY, patch.position + Vector3(6, 1, 6)))
		_friend.put_at(Transform3D(Basis.IDENTITY, patch.position + Vector3(0, 1, 0)))


func _seen_by(who: Player) -> void:
	who.local.view.make_current()
	for each: Player in [_me, _friend] as Array[Player]:
		(each.look as PlayerFigure).figure.set_own(each == who)
		if Hands.of(each) != null:          # (the other one's hands are where his friends see them)
			Hands.of(each).motion.from_outside = each != who


## True once, when the film gets there.
func _at(time: float) -> bool:
	if _time < time or _done.has(time):
		return false
	_done[time] = true
	return true


func _physics_process(delta: float) -> void:
	_time += delta
	_wants.move = Vector2.ZERO
	_wants.reach_held = false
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
		"steps":
			if _at(0.0):
				_track.ride(_friend, 0.75, -2.9, 0.0)
				_track.ride(_me, -0.3, -2.4, 0.0)
			if _at(4.6):
				_seen_by(_me)
			_across(fmod(_time, 4.6))
		"side":
			if _at(0.0):
				_seen_by(_me)
			if _at(4.5):
				_seen_by(_friend)
			if _at(0.1) or _at(4.6):
				_me.put_at(Transform3D(Basis.IDENTITY, _track.truck.global_transform * Vector3(2.4, 0.05, -0.94)))
				_me.yaw = _track.truck.global_basis.get_euler().y + PI * 0.5
				_friend.put_at(Transform3D(Basis.IDENTITY, _track.truck.global_transform * Vector3(4.2, 0.05, 0.6)))
			_up_the_side(fmod(_time, 4.5))
		"lift":
			if _at(1.0):
				_me.lift(0.9, 6.0)
		"tired":
			if _at(0.0) or _at(8.0):
				_seen_by(_me if _time < 8.0 else _friend)
				_me.refresh(1.0)
				_track.ride(_me, 0.7, -2.0, -PI * 0.5)
				_track.ride(_friend, -0.6, -3.4, 0.0)
			_me.pitch = -0.62
			_wants.reach_held = true
			if fmod(_time, 8.0) > 1.0:
				_me.local.strength.change(delta * 0.17)
		"spent":
			if _at(0.0) or _at(7.0):
				_me.refresh(1.0)
				var out := 10.0 if _time < 7.0 else 3.0
				_me.put_at(Transform3D(Basis.IDENTITY, _track.truck.global_transform * Vector3(5.0, 0.05, 0.0)))
				_friend.put_at(Transform3D(Basis.IDENTITY, _track.truck.global_transform * Vector3(5.0 + out * 0.5, 0.05, -out * 0.87)))
				_me.yaw = _track.truck.global_basis.get_euler().y + PI + 0.5
			if fmod(_time, 7.0) > 0.7:
				_me.local.strength.change(delta * 0.2)
		"carry":
			if _at(0.0):
				_seen_by(_me)
				_me.put_at(Transform3D(Basis.IDENTITY, _track.truck.global_transform * Vector3(5.0, 0.05, 0.0)))
				_me.pitch = -0.25
				var things := Things.new()
				add_child(things)
				var crate := things.put_out(&"crate", Transform3D(Basis.IDENTITY, _me.global_position + Vector3.UP))
				Net.tell_all(Hands.of(_me), &"took", [crate, Hands.RIGHT])
			_wants.move = Vector2(0, -0.6) if _time > 1.0 and _time < 5.0 else Vector2.ZERO
			if _time > 1.0:
				_me.local.strength.change(delta * 0.16)
		"board":
			_board(delta)
		"rough":
			var at := _me.global_position - _friend.global_position
			if Vector2(at.x, at.z).length() > 13.0:
				_me.yaw = atan2(at.x, at.z) + 0.5
			_wants.run = true
			_wants.move = Vector2(0, -1)
			_wants.jump = int(_time * 120.0) % 200 == 0
			if _me.down and _at(snappedf(_time, 0.01)):
				print("he fell, by ", _me.local.movement.fell_by)
		"rocks":
			_track.along_rough(_controls, ROCKS_AT)
			if _at(0.0):
				_seen_by(_friend if "--eyes=friend" in OS.get_cmdline_user_args() else _me)
				_track.ride(_me, 0.7, -2.0, -PI * 0.5)
				_track.ride(_friend, -0.3, -0.4 if "--eyes=friend" not in OS.get_cmdline_user_args() else -3.3, PI * 0.5)
			_wants.reach_held = true
			if _time < 1.0:
				_me.pitch = -0.62
			else:                               # (his hand stays on the rail; he looks round at his friend)
				var to := _me.frame().affine_inverse() * (_friend.place().origin + Vector3.UP * 0.6) - _me.frame().affine_inverse() * _me.eyes()
				if "--eyes=friend" in OS.get_cmdline_user_args():       # (he looks ahead, and the friend sees his side)
					to = Vector3(-1.0, -0.2, 1.6)
				_me.yaw = lerp_angle(_me.yaw, atan2(-to.x, -to.z), 0.05)
				_me.pitch = lerpf(_me.pitch, atan2(to.y, Vector2(to.x, to.z).length()), 0.05)
			_watch()
		"thrown":
			if _at(0.0):
				_track.ride(_me, 0.5, -0.6, PI, _track.trailer)
				_track.ride(_friend, -0.95, 0.6, -PI * 0.5 - 0.6, _track.trailer)
				_friend.pitch = 0.1
			_friend_wants.reach_held = true
			if _at(2.0):
				_track.trailer.tossed.emit(3.4)


## One after the other: [which ride, from where (seen from it), heading, where the friend stands].
const BOARDS: Array[Array] = [
	[0, Vector3(3.8, 0.05, -1.6), PI * 0.5, Vector3(6.5, 0.05, -6.0)],
	[1, Vector3(3.6, 0.05, 0.0), PI * 0.5, Vector3(6.0, 0.05, -4.5)],
	[1, Vector3(0.3, 0.05, -5.2), PI, Vector3(4.5, 0.05, -6.5)],
	[0, Vector3(-3.8, 0.05, -2.6), -PI * 0.5, Vector3(-6.5, 0.05, -6.5)],
]
const ROCKS_AT := 9.0               ## metres a second over the rocks
const EACH := 3.0                   ## seconds for one

func _board(_delta: float) -> void:
	var which := int(_time / EACH) % BOARDS.size()
	var time := fmod(_time, EACH)
	var how := BOARDS[which]
	var ride: Ride = _track.truck if how[0] == 0 else _track.trailer
	var eyes_friend := "--eyes=friend" in OS.get_cmdline_user_args()
	if _at(which * EACH):
		_seen_by(_friend if eyes_friend else _me)
		var from := how[1] as Vector3
		from.z += ride.forward_speed() * 0.9 if how[2] != PI else 0.0
		_me.put_at(Transform3D(Basis.IDENTITY, ride.global_transform * from))
		_me.yaw = ride.global_basis.get_euler().y + (how[2] as float)
		_me.pitch = 0.0
		_friend.put_at(Transform3D(Basis.IDENTITY, ride.global_transform * (how[3] as Vector3)), ride.velocity)
	if eyes_friend and _friend.ride == null:        # (he walks along with it)
		_friend.velocity = Vector3(ride.velocity.x, _friend.velocity.y, ride.velocity.z)
	var far := (ride.global_transform.affine_inverse() * _me.global_position).distance_to(how[1] as Vector3)
	_wants.run = true
	_wants.move = Vector2(0, -1) if time > 0.3 and time < 2.2 and not (_me.ride == ride and _me.on_floor and time > 1.2) else Vector2.ZERO
	_wants.jump = _me.ride == null and far > 1.3 and _me.on_floor and time > 0.3


func _across(time: float) -> void:
	_me.yaw = lerp_angle(_me.yaw, 0.0 if time < 2.2 else PI, 0.06)
	_wants.move = Vector2(0, -1) if time > 0.3 and time < 1.7 or time > 2.7 and time < 4.1 else Vector2.ZERO
	_me.pitch = -0.45


func _up_the_side(time: float) -> void:
	_me.pitch = lerpf(_me.pitch, -0.3 if time < 1.4 else 0.15, 0.05)
	_wants.move = Vector2(0, -1) if time > 0.4 and time < 1.1 or time > 2.3 and time < 3.4 else Vector2.ZERO
	_wants.jump = absf(time - 0.55) < 0.005 or absf(time - 2.35) < 0.005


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
