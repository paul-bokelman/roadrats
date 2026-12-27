class_name TrackFilm
extends Node3D
## Views of the truck and its riders for tools/film.sh and tools/shot.sh (res://truck/track/track_film.tscn):
##   --view=ride     what somebody on the deck sees, walking about      --view=drive   what the driver sees
##   --view=beside   the truck, two riders and the box from beside it   --view=brake   the box sliding when it brakes
##   --view=friend   a friend as another copy of the game saw him: --seen=<folder kept by KEEP=... tools/net_smoke.sh truck>
## --along=<metres along the track>.

var _view := _option("view", "ride")
var _camera := Camera3D.new()
var _wants := PlayerIntent.new()
var _time := 0.0
var _steps: Array = []
var _step := 0
var _friend: Player

@onready var track: TestTrack = $Track


static func _option(called: String, otherwise: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return otherwise


func _ready() -> void:
	var from := _option("along", "940").to_float()
	var me := track.players.me()
	me.local.input.script_intent = _wants
	process_physics_priority = -1
	add_child(_camera)
	_camera.fov = 60.0
	if _view == "friend":
		_replay()
		return
	track.truck.put_at(track.road.spot(from, 0.02))
	track.truck.linear_velocity = track.road.way(from) * 18.0
	track.box.put_on(track.truck, Transform3D(Basis.IDENTITY, Vector3(-0.3, track.truck.deck_height + 0.01, -2.3 if _view == "brake" else -0.3)))
	track.drive(from)
	if _view == "drive":
		track.truck.seats.sit(0, me)
	else:
		track.ride(me, 0.6, -2.0)
	if _view in ["beside", "brake"]:
		me.look.find_children("*", "VisualInstance3D", true, false).map(func(part: VisualInstance3D) -> void: part.layers = 1)
		_camera.make_current()


## (the states go in where the network would put them, so it is drawn by the same code as in that copy)
func _replay() -> void:
	var seen := str_to_var(FileAccess.get_file_as_string(_option("seen", "").path_join("host.txt"))) as Dictionary
	_steps = seen[_option("part", "walk")]
	_step = _option("skip", "1200").to_int()
	track.truck.synced.hand_over(99)
	_friend = Player.create(1, 98, false)
	add_child(_friend)
	track.box.hide()
	track.players.me().put_at(Transform3D(Basis.IDENTITY, Vector3(-60, 0.1, -60)))
	_camera.make_current()


func _physics_process(delta: float) -> void:
	_time += delta
	if not _steps.is_empty():
		var one: Array = _steps[mini(_step, _steps.size() - 1)]
		var before: Array = _steps[clampi(_step - 1, 0, _steps.size() - 1)]
		_step += 1
		for ride: Ride in [track.truck, track.trailer] as Array[Ride]:
			var is_truck := ride == track.truck
			var at := one[5 if is_truck else 13] as Transform3D
			ride.net_apply([at.origin, at.basis.get_rotation_quaternion(), one[6 if is_truck else 14], Vector3.ZERO, Vector3.ZERO, 0.0])
		var moves := ((one[4] as Vector3) - (before[4] as Vector3)) * 120.0
		_friend.net_apply([one[3], one[4], moves.limit_length(6.0), Quaternion(Vector3.UP, one[11] as float), Player.Flag.DOWN if one[12] else 0, 0.0])
		return
	if _view == "ride" and track.players.me().truck == track.truck:
		_walk_about()
	if _view == "brake" and _time > 2.0:
		track.driver.stop_at = 0.0


func _walk_about() -> void:
	var me := track.players.me()
	var part := fmod(_time, 9.0)
	var looks := PI - 0.5 + sin(_time * 0.7) * 0.5
	_wants.move = Vector2.ZERO
	if part > 2.0 and part < 3.0:
		_wants.move = Vector2(-0.4, -0.05)
	elif part > 5.0 and part < 6.0:
		_wants.move = Vector2(0.4, 0.05)
	elif part > 7.0 and part < 7.02:
		_wants.jump = true
	me.yaw = looks
	me.pitch = -0.12


func _process(_delta: float) -> void:
	if not _camera.current:
		return
	var frame := track.truck.shown_transform()
	var heading := Basis(Vector3.UP, frame.basis.get_euler().y)
	var from := Vector3(5.5, 2.6, -5.5) if _view != "friend" else Vector3(3.4, 2.7, -5.6)
	_camera.look_at_from_position(frame.origin + heading * from, frame.origin + heading * Vector3(0.0, 1.3, -1.2))
