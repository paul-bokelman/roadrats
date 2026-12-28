class_name TrackFilm
extends Node3D
## Views of the truck, the trailer and their riders for tools/film.sh and tools/shot.sh (res://truck/track/track_film.tscn):
##   --view=ride     what somebody on the deck sees, walking about      --view=drive   what the driver sees
##   --view=beside   the truck, two riders and the box from beside it   --view=brake   the box sliding when it brakes
##   --view=cross    over the hitch to the trailer and back, as he sees it
##   --view=bed      from the bed, back over the tailgate at the trailer swinging behind (--truck=box: out of the room)
##   --view=push     the engine is off: two push the rig, from beside
##   --view=nose     the trailer is undone, stands down on its nose wheel, and is pushed along by hand, from beside
##   --view=bumps    the trailer over bumps, from beside
##   --view=fold     backwards, until it folds up
##   --view=beside_him  from the seat beside the driver. Both: --seat=0.1,0.05,-4 (metres higher, further on, degrees up)
##   --view=horn     the driver through his window, and he sounds it
##   --view=cargo    bales and crates on the bed, from above, as the truck brakes and swerves
##   --view=friend   a friend as another copy of the game saw him: --seen=<folder kept by KEEP=... tools/net_smoke.sh truck>
##   --view=crash    into a wall at --speed=18, from beside: what comes off
##   --view=roughseat  the rough ground from the driver's seat (--along=, --speed= as for rough)
##   --view=cough    nearly dry: the engine stumbles, from the driver's seat
##   --view=three    the front left wheel comes off at speed, from ahead      --view=refit   a wheel is dragged back to its hub
##   --view=rough    over the rough strip at --speed=12 from --along=20, from beside; --view=roughbed: from the bed, with a load
##   --view=bog      into the soft sand at the end of the rough strip
## `--truck=box`, `--alone`: see TestTrack.
## --along=<metres along the track>.

var _view := _option("view", "ride")
var _camera := Camera3D.new()
var _wants := PlayerIntent.new()
var _time := 0.0
var _level := INF
var _steps: Array = []
var _step := 0
var _friend: Player
var _controls := TruckControls.new()
var _speed := 12.0
var _spot := Vector3.INF            ## what a camera that stands still looks at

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
	if _view in ["crash", "three", "refit", "rough", "roughbed", "roughseat", "bog", "cough"]:
		_parts_views(me)
		return
	if _view == "fold":
		from = 100.0
	track.place(from, 0.0 if _view in ["fold", "push", "nose", "horn"] else 18.0)
	if track.trailer == null:
		track.load_box(track.truck, -0.3, -2.3 if _view == "brake" else -0.3)
	else:
		track.load_box(track.trailer, -0.45, -0.9)
	if _view in ["fold", "bed", "push", "nose", "horn", "cargo"]:
		track.truck.script_controls = _controls
	else:
		track.drive(from)
	if _view in ["cross", "bed"]:
		for door: RideDoor in track.truck.doors:
			door.set_open.call_deferred(true)
		track.ride(me, 0.25, -1.4, 0.0)
	elif _view == "push":
		_push(me, 0.8)
	elif _view == "nose":
		me.put_at(Transform3D(Basis.IDENTITY, track.trailer.global_transform * Vector3(0.3, 0.05, -2.6)))
		me.yaw = track.trailer.global_rotation.y + PI
	elif _view in ["bumps", "fold"]:
		track.ride(me, 0.5, 1.2, PI, track.trailer)
	elif _view == "horn":
		track.truck.seats.sit(0, me)
		(me.look as PlayerFigure).figure.set_own(false)      # (as his friends see him: his own body sits further back)
		var sounds := TruckSounds.new()
		add_child(sounds)
		sounds.setup(track.truck)
	elif _view == "cargo":
		me.put_at(Transform3D(Basis.IDENTITY, Vector3(-60, 0.1, -60)))
		_load_up()
	elif _view in ["drive", "beside_him"]:
		var which := 0 if _view == "drive" else 1
		var more := _option("seat", "0,0,0").split_floats(",")
		(track.truck.seats.get_child(which) as Node3D).position += Vector3(0.0, more[0], more[1])
		track.truck.seats.sit(which, me)
		me.pitch += deg_to_rad(more[2])
	else:
		track.ride(me, 0.6, -2.0)
	if _view in ["beside", "brake", "bumps", "fold", "push", "nose", "horn", "cargo"]:
		me.look.find_children("*", "VisualInstance3D", true, false).map(func(part: VisualInstance3D) -> void: part.layers = 1)
		_camera.make_current()


## The views of what comes off the truck and of rough ground.
func _parts_views(me: Player) -> void:
	var things := Things.new()
	things.name = "Things"
	track.add_child(things)
	track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-60, 0.1, -80)))
	track.truck.script_controls = _controls
	_speed = _option("speed", "12").to_float()
	me.look.find_children("*", "VisualInstance3D", true, false).map(func(part: VisualInstance3D) -> void: part.layers = 1)
	_camera.make_current()
	match _view:
		"crash":
			track.place(40.0, _option("speed", "18").to_float())
			var wall := StaticBody3D.new()
			wall.collision_layer = Layers.WORLD
			var shape := CollisionShape3D.new()
			shape.shape = BoxShape3D.new()
			(shape.shape as BoxShape3D).size = Vector3(9.0, 3.0, 1.2)
			var seen := MeshInstance3D.new()
			seen.mesh = BoxMesh.new()
			(seen.mesh as BoxMesh).size = Vector3(9.0, 3.0, 1.2)
			wall.add_child(shape)
			wall.add_child(seen)
			add_child(wall)
			wall.global_transform = track.truck.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 34.0))
			_spot = wall.global_position + Vector3(0.0, -0.4, -4.0)
			track.ride(me, 0.4, -1.6)
		"three":
			track.place(60.0, 13.0)
			me.put_at(Transform3D(Basis.IDENTITY, Vector3(-60, 0.1, -60)))
		"cough":
			track.place(30.0, 12.0)
			track.drive(30.0)
			track.truck.seats.sit.call_deferred(0, me)
			(track.truck.look as TruckLook).gas = 0.04
			track.truck.set_coughs.call_deferred(true)
			_camera.current = false
		"refit":
			track.place(40.0)
			_controls.handbrake = true
			track.truck.parts.lose.call_deferred(&"wheel_rl", track.truck.global_basis.x * 2.2 + Vector3.UP)
			if Hands.of(me) == null:
				Hands.give(me)
			me.put_at(Transform3D(Basis.IDENTITY, track.truck.global_transform * Vector3(5.6, 0.05, -2.0)))
			me.yaw = track.truck.global_rotation.y + PI * 0.5
		_:
			track.place_rough(_option("along", "20").to_float() if _view != "bog" else 236.0, _speed)
			if _view == "roughbed":
				_load_up_on(things)
				track.ride(me, 0.25, -0.6, 0.0)
				_camera.current = false
			elif _view == "roughseat":
				_load_up_on(things)
				track.truck.seats.sit.call_deferred(0, me)
				_camera.current = false
			else:
				track.ride(me, 0.5, -2.2)
				_load_up_on(things)


func _load_up_on(things: Things) -> void:
	var kinds: Array[StringName] = [&"hay_bale", &"crate", &"cooler", &"gas_can"]
	for i in kinds.size():
		var at := Vector3(-0.55 + (i % 2) * 1.1, track.truck.deck_height + 0.03, -3.0 + floorf(i / 2.0) * 0.8)
		things.put_out(kinds[i], Transform3D(Basis.IDENTITY, at), Vector3.ZERO, track.truck)


func _load_up() -> void:
	var things := Things.new()
	things.name = "Things"
	track.add_child(things)
	var kinds: Array[StringName] = [&"hay_bale", &"hay_bale", &"crate", &"cooler", &"egg_crate", &"gas_can"]
	for i in kinds.size():
		var at := Vector3(-0.55 + (i % 2) * 1.1, track.truck.deck_height + 0.03, -2.6 + floorf(i / 2.0) * 0.8)
		things.put_out(kinds[i], Transform3D(Basis.IDENTITY, at), Vector3.ZERO, track.truck)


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
			ride.net_apply([at.origin, at.basis.get_rotation_quaternion(), one[6 if is_truck else 14], Vector3.ZERO, Vector3.ZERO, 0.0, 0.0, 0].slice(0, 8 if is_truck else 6))
		var moves := ((one[4] as Vector3) - (before[4] as Vector3)) * 120.0
		_friend.net_apply([one[3], one[4], moves.limit_length(6.0), Quaternion(Vector3.UP, one[11] as float), Player.Flag.DOWN if one[12] else 0, 0.0])
		return
	match _view:
		"crash":
			_controls.go = 1.0 if _time < 1.4 else 0.0
		"three":
			_controls.go = 1.0
			_controls.steer = clampf(track.truck.global_position.x * 0.1 + track.truck.global_basis.z.x * 1.5, -1.0, 1.0)
			if _time > 1.5 and _step == 0:
				_step = 1
				track.truck.parts.lose(&"wheel_fl", track.truck.velocity + track.truck.global_basis.x * 3.0 + Vector3.UP * 2.0)
		"refit":
			var me := track.players.me()
			var wheels := Thing.all.filter(func(thing: Thing) -> bool: return thing.kind == &"part_wheel")
			if _time > 3.0 and _step == 0 and not wheels.is_empty():     # (it lies beside its hub; he takes hold of it)
				_step = 1
				var hub := track.truck.parts.find(&"wheel_rl").global_position
				var wheel := wheels[0] as Thing
				wheel.put_at(Transform3D(Basis(Vector3.BACK, PI * 0.5), hub + track.truck.global_basis.x * 2.4 - Vector3.UP * 0.2))
				me.put_at(Transform3D(Basis.IDENTITY, hub + track.truck.global_basis.x * 3.6 - Vector3.UP * 0.45))
				me.yaw = track.truck.global_rotation.y + PI * 0.5
				me.pitch = -0.5
				Net.tell_all(Hands.of(me), &"has_heavy", [wheel])
			_wants.reach_held = _step == 1 and not wheels.is_empty()
			_wants.move = Vector2(0.0, -1.0) if _time > 4.5 and not wheels.is_empty() else Vector2.ZERO
		"rough", "roughbed", "roughseat", "bog":
			track.along_rough(_controls, _speed)
			if _view == "roughbed":
				track.players.me().yaw = sin(_time * 0.5) * 0.2
				track.players.me().pitch = -0.2
		"cross":
			_cross_over()
		"bed":
			_look_out()
			_controls.go = 0.6
			_controls.steer = cos((_time - 1.5) * 2.4) * 0.45 if _time > 1.5 else 0.0      # (weaving, so that it swings)
		"horn":
			_wants.punch_held = _time > 1.0 and _time < 1.15 or _time > 1.6 and _time < 1.75 or _time > 2.6 and _time < 4.2
			_controls.handbrake = true
			_controls.horn = _wants.punch_held
		"cargo":
			_controls.go = 0.6 if _time < 2.0 or _time > 4.0 and _time < 8.0 else -1.0
			_controls.steer = sin((_time - 4.5) * 2.2) * 0.9 if _time > 4.5 and _time < 8.0 else 0.0
		"nose":
			_controls.handbrake = _time < 2.5 or _time > 7.0
			_controls.go = 0.6 if _time > 2.5 and _time < 7.0 else 0.0
			_wants.move = Vector2(0.0, -1.0) if _time > 3.5 else Vector2.ZERO
			if _time > 1.5 and _step == 0:
				_step = 1
				track.trailer.uncouple()
		"fold":
			_controls.go = 0.4 if _time < 1.5 else (-0.6 if _time < 8.0 else 0.7)
			_controls.steer = 0.0 if _time < 3.0 or _time > 8.0 else 0.3
	if _view == "ride" and track.players.me().ride == track.truck:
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


## Engine off, and both of them walk against the trailer's end.
func _push(me: Player, left: float) -> void:
	track.truck.set_engine(false)
	var other := Player.create(1, 2)
	add_child(other)
	other.local.input.script_intent = _wants
	for who: Player in [me, other] as Array[Player]:
		var side := left if who == me else -left
		who.put_at(Transform3D(Basis.IDENTITY, track.trailer.global_transform * Vector3(side, 0.05, -2.6)))
		who.yaw = track.trailer.global_rotation.y + PI
	_wants.move = Vector2(0.0, -1.0)


## Walks over the tailgate and the toolbox to the trailer, looks about, and comes back.
func _cross_over() -> void:
	var me := track.players.me()
	var out := _time < 5.5
	me.pitch = lerpf(me.pitch, -0.45 if _time > 0.8 else -0.1, 0.02)
	me.yaw = lerp_angle(me.yaw, 0.0 if out else PI, 0.035)
	var at := me.in_frame().origin
	var there := me.ride == track.trailer and at.z < 1.0 if out else me.ride == track.truck and at.z > -2.0
	_wants.move = Vector2.ZERO
	if not there and _time > 0.8 and (out or _time > 6.6):
		_wants.move = Vector2(clampf(-at.x if out else at.x, -0.5, 0.5), -0.8)


func _look_out() -> void:
	var me := track.players.me()
	me.yaw = sin(_time * 0.5) * 0.12
	me.pitch = -0.16


func _process(_delta: float) -> void:
	if not _camera.current:
		return
	var seen: Ride = track.trailer if _view in ["bumps", "fold", "nose"] else track.truck
	var frame := seen.shown_transform()
	var heading := Basis(Vector3.UP, frame.basis.get_euler().y)
	if _view == "bumps":
		_level = lerpf(_level if _level != INF else frame.origin.y, frame.origin.y, 0.01)
		frame.origin.y = _level              # (the camera doesn't bounce with it)
	var from := Vector3(5.5, 2.6, -5.5)
	var at := Vector3(0.0, 1.3, -1.2)
	match _view:
		"crash":
			_camera.look_at_from_position(_spot + Vector3(7.5, 2.4, -7.0), _spot + Vector3(0.0, 0.8, 0.0))
			return
		"three":
			from = Vector3(4.6, 1.5, 7.5)
			at = Vector3(0.6, 0.7, 2.0)
		"refit":
			from = Vector3(5.5, 2.3, -6.5)
			at = Vector3(1.4, 0.6, -2.0)
		"rough", "bog":
			heading = Basis.IDENTITY
			_level = lerpf(_level if _level != INF else frame.origin.y, frame.origin.y, 0.02)
			frame.origin.y = _level
			from = Vector3(7.0, 2.0, -4.5)
			at = Vector3(0.0, 1.2, 0.0)
		"friend":
			from = Vector3(3.4, 2.7, -5.6)
		"bumps":
			from = Vector3(6.5, 1.7, 0.5)
			at = Vector3(0.0, 1.1, 0.8)
		"horn":
			from = Vector3(2.6, 2.1, 2.5)
			at = Vector3(0.42, 1.6, 1.45)
		"cargo":
			from = Vector3(0.0, 5.0, -5.6)
			at = Vector3(0.0, 1.2, -1.2)
		"nose":
			if _level == INF:
				_level = frame.origin.z
			frame.origin.z = _level          # (it is seen to roll)
			from = Vector3(5.5, 1.6, 3.6)
			at = Vector3(0.0, 0.7, 0.3)
		"push":
			from = Vector3(7.5, 2.4, -9.5)
			at = Vector3(0.0, 0.9, -4.5)
		"fold":
			heading = Basis.IDENTITY
			from = Vector3(7.0, 6.5, -3.5)
			at = Vector3(0.0, 0.8, 2.5)
	_camera.look_at_from_position(frame.origin + heading * from, frame.origin + heading * at)
