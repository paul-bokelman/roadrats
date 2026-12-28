extends Node3D
## The statue on the real rig, on the truck's test track, for tools/film.sh and tools/shot.sh (res://cargo/yard/statue_film.tscn):
##   --show=roped    driving, both ropes on, and they work loose      --show=tip     no ropes, into the bends: it rocks, tips, falls off
##   --show=snap     standing still, struck hard: a piece comes off, and it goes over the side
##   --show=heave    it lies beside the trailer and one heaves it back up (--friends=1..3: with help)
##   --show=rerope   it stands on the deck and two ropes are tied over it, then one undone
##   --show=drag     one drags it over the ground                    --show=stand   only standing there, roped: to look at it
##   --show=carry    two lift it, carry it to the trailer, set it down and heave it up together
##   --show=ledge    it goes over a ledge of 2 m (--high=0.5: a step), lands, and is heaved back up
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
var _friend: Player

@onready var track: TestTrack = $Track
@onready var ledge: StaticBody3D = $Ledge


static func _option(called: String, otherwise: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % called):
			return arg.get_slice("=", 1)
	return otherwise


func _ready() -> void:
	process_physics_priority = -1
	var drives := _show in ["roped", "tip"]
	var from := _option("along", "640" if _show == "tip" else "1330").to_float()
	track.place(from, _option("speed", "21" if _show == "tip" else "16").to_float() if drives else 0.0)
	track.box.put_at(Transform3D(Basis.IDENTITY, Vector3(-60, 0.1, -60)))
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
			Hands.give(me)
			for i in _option("friends", "0").to_int():
				_add_friend(i + 1, Vector3(3.3 + 0.3 * i, 0.05, 0.5 - 1.6 * i), -1.9 + 0.9 * i)
		"drag":
			_stand_beside()
			Hands.give(me)
		"carry":
			statue.put_at((track.trailer.global_transform * Transform3D(Basis.IDENTITY, Vector3(3.2, 0.05, -6.5))).orthonormalized())
			Hands.give(me)
			_stand(me, Vector3(3.2, 0.05, -5.4), 0.0)
			_friend = _add_friend(1, Vector3(3.2, 0.05, -7.6), PI)
		"ledge":
			var high := _option("high", "2").to_float()
			ledge.global_position = track.trailer.global_transform * Vector3(6.6, high - 1.0, -1.0)      # (2 m of it; what is too much is in the ground)
			ledge.global_rotation.y = track.trailer.global_rotation.y
			statue.put_at((track.trailer.global_transform * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(5.95, high + 0.02, -1.0))).orthonormalized())
			Hands.give(me)
			_stand(me, Vector3(3.0, 0.05, 1.2), -2.0)
	add_child(_camera)
	_camera.fov = 55.0
	_camera.make_current()


func _add_friend(slot: int, from: Vector3, yaw: float) -> Player:
	var friend := Player.create(slot, slot + 1)
	friend.name = "Friend%d" % slot
	track.add_child(friend)
	friend.local.input.script_intent = PlayerIntent.new()
	Hands.give(friend)
	_stand(friend, from, yaw)
	return friend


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
		"carry":
			_carry(me)
		"ledge":
			if _time > 0.8 and _done == 0:
				_done = 1
				statue.fly(track.trailer.global_basis * Vector3(-1.3, 0.0, 0.0), track.trailer.global_basis * Vector3(0.0, 0.0, 1.2), null)      # (a shove from behind: over it goes)
			elif _time > 4.0 and _done == 1:
				_done = 2
				statue.heave(me)
		"drag":
			if _time > 0.8 and _done == 0:
				_done = 1
				_stand(me, Vector3(3.4, 0.05, -0.5), 0.0)
				Net.tell_all(Hands.of(me), &"has_heavy", [statue])
				_wants.reach_held = true
			elif _time > 1.5:
				_wants.move = Vector2(0.0, 1.0)


## Both take hold, lift, walk it to beside the trailer, set it down, and heave together.
func _carry(me: Player) -> void:
	var his := _friend.local.input.script_intent
	if _time > 0.6 and _done == 0:
		_done = 1
		Net.tell_all(Hands.of(me), &"has_heavy", [statue])
		Net.tell_all(Hands.of(_friend), &"has_heavy", [statue])
		_wants.reach_held = true
		his.reach_held = true
	elif _time > 1.6 and _done == 1:
		_done = 2
		_wants.move = Vector2(0.0, 1.0)             # (he walks backwards, his friend after him)
		his.move = Vector2(0.0, -1.0)
	elif _done == 2 and (track.trailer.global_transform.affine_inverse() * statue.global_position).z > -1.6:
		_done = 3
		_wants.move = Vector2.ZERO
		his.move = Vector2.ZERO
		_wants.reach_held = false
		his.reach_held = false
		_time = 10.0
	elif _time > 11.0 and _done == 3:
		_done = 4
		statue.heave(me)


func _process(_delta: float) -> void:
	var frame := track.trailer.shown_transform()
	var heading := Basis(Vector3.UP, frame.basis.get_euler().y)
	_level = lerpf(_level if _level != INF else frame.origin.y, frame.origin.y, 0.12)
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
