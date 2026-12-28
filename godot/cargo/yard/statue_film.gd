extends Node3D
## The statue on the real rig, on the truck's test track, for tools/film.sh and tools/shot.sh (res://cargo/yard/statue_film.tscn):
##   --show=roped    driving, both ropes on, and they work loose      --show=tip     no ropes, into the bends: it rocks, tips, falls off
##   --show=snap     standing still, struck hard: a piece comes off, and it goes over the side
##   --show=heave    it lies beside the trailer and one heaves it back up (--friends=1..3: with help)
##   --show=rerope   it stands on the deck and two ropes are tied over it, then one undone
##   --show=drag     one drags it over the ground                    --show=stand   only standing there, roped: to look at it
##   --view=beside   from beside the trailer        --view=bed    from the truck's bed, back at it        --view=yard   from further off
## --along=<metres along the track>, --speed=<metres a second>.

var statue: Statue
var cargo: Cargo

var _show := _option("show", "roped")
var _view := _option("view", "beside")
var _camera := Camera3D.new()
var _controls := TruckControls.new()
var _wants := PlayerIntent.new()
var _time := 0.0
var _done := 0                      ## how far its script has come
var _level := INF

@onready var track: TestTrack = $Track


static func _option(called: String, otherwise: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return otherwise


func _ready() -> void:
	process_physics_priority = -1
	var drives := _show in ["roped", "tip"]
	var from := _option("along", "980" if _show == "tip" else "1330").to_float()
	track.place(from, _option("speed", "16").to_float() if drives else 0.0)
	track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-60, 0.1, -60)))
	var things := Things.new()
	things.name = "Things"
	track.add_child(things)
	statue = (load("res://cargo/statue.tscn") as PackedScene).instantiate() as Statue
	statue.name = "Statue"
	track.add_child(statue)
	cargo = Cargo.new()
	cargo.name = "Cargo"
	track.add_child(cargo)
	cargo.setup(null, statue, track.trailer)
	cargo.place_roped(2 if _show in ["roped", "stand", "snap"] else 0)
	var me := track.players.me()
	me.local.input.script_intent = _wants
	if drives:
		track.drive(from)
		track.truck.seats.sit(1, me)
	else:
		_controls.handbrake = true
		track.truck.script_controls = _controls
		_stand(me, Vector3(2.2, 0.05, -1.6), -0.5)
	match _show:
		"heave":
			_lay_beside()
			for i in _option("friends", "0").to_int():
				var friend := Player.create(i + 1, i + 2)
				track.add_child(friend)
				friend.local.input.script_intent = PlayerIntent.new()
				_stand(friend, Vector3(2.9 + 0.5 * i, 0.05, 0.4 - 0.9 * i), -1.2)
		"drag":
			_stand_beside()
			Hands.give(me)
	add_child(_camera)
	_camera.fov = 55.0
	_camera.make_current()


## from: seen from the trailer.
func _stand(who: Player, from: Vector3, yaw: float) -> void:
	who.put_at(Transform3D(Basis.IDENTITY, track.trailer.global_transform * from))
	who.yaw = track.trailer.global_rotation.y + yaw


func _lay_beside() -> void:
	var lies := track.trailer.global_transform * Transform3D(Basis(Vector3.BACK, -PI * 0.5).rotated(Vector3.UP, 0.4), Vector3(2.4, 0.45, -0.6))
	statue.put_at(lies.orthonormalized())


func _stand_beside() -> void:
	statue.put_at((track.trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(3.4, 0.05, -1.6))).orthonormalized())


func _physics_process(delta: float) -> void:
	_time += delta
	var me := track.players.me()
	var lashing := Lashing.of(statue)
	match _show:
		"roped":
			if _time > 1.5 + _done * 0.8:
				_done += 1
				lashing.jolt(0.14)
		"snap":
			if _time > 1.0 and _done == 0:
				_done = 1
				Hits.strike(statue, track.trailer.global_basis * Vector3(-260.0, 30.0, 0.0), me)
			elif _time > 2.6 and _done == 1:
				_done = 2
				lashing.undo(0, me)
				lashing.undo(1, me)
			elif _time > 3.4 and _done == 2:
				_done = 3
				Hits.strike(statue, track.trailer.global_basis * Vector3(-640.0, 0.0, 60.0), me)
		"heave":
			if _time > 1.2 and _done == 0:
				_done = 1
				statue.heave(me)
		"rerope":
			if _time > 1.0 + _done * 1.4 and _done < 2:
				_done += 1
				lashing.tie(me)
			elif _time > 5.5 and _done == 2:
				_done = 3
				lashing.undo(0, me)
		"drag":
			if _time > 0.8 and _done == 0:
				_done = 1
				_stand(me, Vector3(3.4, 0.05, -0.5), PI)
				Net.tell_all(Hands.of(me), &"has_heavy", [statue])
				_wants.reach_held = true
			elif _time > 1.5:
				_wants.move = Vector2(0.0, 1.0)


func _process(_delta: float) -> void:
	var frame := track.trailer.shown_transform()
	var heading := Basis(Vector3.UP, frame.basis.get_euler().y)
	_level = lerpf(_level if _level != INF else frame.origin.y, frame.origin.y, 0.02)
	frame.origin.y = _level                 # (the camera doesn't bounce with it)
	var from := Vector3(5.2, 2.3, -0.9)
	var at := Vector3(0.0, 1.9, -0.2)
	match _view:
		"bed":
			var truck := track.truck.shown_transform()
			_camera.look_at_from_position(truck * Vector3(0.35, 2.75, -1.2), statue.shown_transform() * Vector3(0.0, 1.3, 0.0))
			return
		"yard":
			from = Vector3(7.5, 3.4, -6.5)
			at = Vector3(1.0, 1.3, -0.5)
		"close":
			from = Vector3(2.6, 2.2, 2.4)
			at = Vector3(0.0, 2.0, -0.1)
	_camera.look_at_from_position(frame.origin + heading * from, frame.origin + heading * at)
