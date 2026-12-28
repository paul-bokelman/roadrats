class_name PlayerFigure
extends PlayerLook
## A player seen as the guy: what Player.LOOK names. It tells his Figure what the player does. wear() changes how he looks.

const RIM := 0.025                  ## half as thick as the rim of a steering wheel
const CRATE := 0.2                  ## metres of the beer crate under him that his belly hangs over: on top of it his cap would be out of the roof
const DUCKS := 0.2                  ## metres, in the cab: its rear wall is close behind the seats
const THROWN := 3.0                 ## metres a second he gets all at once: then his limp body is thrown again
const TOUCHES := 0.7                ## seconds his hand is on a knob, the way there with it
const LEVER := 0.035                ## metres across the handbrake's grip

var figure: Figure

var _cab: TruckLook = null          ## of the truck he sits in
var _wheel := 0.0                   ## metres from the middle of its steering wheel to where it is held
var _lever: Node3D = null           ## its handbrake, if that can be seen
var _lever_top := Vector3.ZERO
var _pulls := false
var _went := Vector3.ZERO           ## his velocity in the last picture
var _touched: Node3D = null         ## in the cab: what his free hand goes to
var _middle := Vector3.ZERO         ## of what can be seen of it, seen from it: a knob's own place is where it is stuck on
var _touches := 0.0                 ## for so many seconds more
var _thick := 0.0
var _brace: FigureBrace


func setup(player: Player) -> void:
	super(player)
	figure = Figure.create(Outfit.for_slot(player.slot))      # (until he chooses)
	add_child(figure)
	_brace = FigureBrace.new(figure)
	figure.breath.connect(func(amount: float) -> void: _player.breath.emit(amount))


func wear(outfit: Outfit) -> void:
	figure.wear(outfit)


func hide_from_owner() -> void:
	figure.set_own(true)


func resize(factor: float) -> void:
	figure.size = factor


## In the cab: his free hand goes to a knob, or round something this wide (the pill jar), and back.
func touch(what: Node3D, thickness := 0.0) -> void:
	_touched = what
	_thick = thickness
	_touches = TOUCHES
	_middle = _middle_of(what)


func pose(at: Transform3D, delta: float) -> void:
	global_transform = at
	var ride := _player.ride
	var frame := Transform3D.IDENTITY if ride == null else ride.shown_transform()
	figure.stand_on(frame, Transform3D.IDENTITY if ride == null else Transform3D(Basis.IDENTITY, Deck.origin_of(ride)))
	figure.on_floor = _player.on_floor or _player.seat != null
	figure.crouching = _player.crouching
	figure.look_pitch = _player.pitch
	figure.floating = _player.floating
	figure.tired = _player.tired()
	figure.held = false
	for other: Player in (Player.everyone if _player.down else ([] as Array[Player])):
		if _player.is_held_by(other):
			var eyes := other.shown_transform()
			figure.held = true
			figure.held_from = frame.affine_inverse() * (eyes.origin + eyes.basis.y.normalized() * other.eye_height())
	figure.pushed = ride.felt if ride != null else Vector3.ZERO
	figure.wind = ride.velocity.length() if ride != null and _player.seat == null else 0.0
	if _player.seat != null:
		figure.sit(_player.tuning.cushion - CRATE, _player.tuning.seat_eyes)
		figure.ducks = DUCKS * figure.size
		_use_cab(ride.look as TruckLook if ride != null else null)
		_touch(delta)
	else:
		figure.stand()
		_pull(false)
		_touches = minf(_touches, delta)
		_touch(delta)
	var limp := _player.down and not _player.ghost      # (a ghost leaves no loose body behind)
	if limp != figure.is_limp():
		if limp:
			figure.fall(_player.velocity)
		else:
			figure.get_up()
	elif limp and _player.velocity.length() > THROWN and _player.velocity.distance_to(_went) > THROWN:
		figure.fall(_player.velocity)       # (hit again as he lies there, or thrown by a friend)
	_went = _player.velocity
	var sits_free := _player.seat != null and not _player.seat.drives and not _player.controls.holds_wheel and _touches <= 0.0
	if ride == null and _player.on_floor and not limp and not _player.ghost and _player.seat == null:
		_brace.push(_player.velocity, delta)
	else:
		_brace.step(ride != null and not limp and not _player.ghost and (sits_free or _player.seat == null and _player.on_floor), delta)
	var velocity := Vector3.ZERO if _player.seat != null else _player.velocity
	figure.pose(frame.affine_inverse() * at.origin, _player.yaw, velocity, delta)


## His hands on the steering wheel and the handbrake: both the driver's, one the passenger's while he meddles.
func _use_cab(cab: TruckLook) -> void:
	if cab != _cab:
		_look_at_cab(cab)
	if cab == null or cab.steering_wheel == null:
		return
	if _player.seat.drives:
		figure.drive(cab.steering_wheel.global_transform, _wheel)
	elif _player.controls.holds_wheel:
		figure.grab_wheel(cab.steering_wheel.global_transform, _wheel)
	else:
		figure.leave_wheel()
	_pull(_player.controls.handbrake and _lever != null)


func _look_at_cab(cab: TruckLook) -> void:
	_cab = cab
	_lever = cab.find_child("handbrake", true, false) as Node3D if cab != null else null
	if _lever is MeshInstance3D:
		var box := (_lever as MeshInstance3D).get_aabb()
		_lever_top = Vector3(box.get_center().x, box.end.y - 0.07, box.get_center().z)
	if cab == null or cab.steering_wheel == null:
		return
	var parts := cab.steering_wheel.find_children("*", "MeshInstance3D", true, false)
	parts.append(cab.steering_wheel)
	_wheel = 0.0
	for part: Node in parts:
		if part is MeshInstance3D:
			_wheel = maxf(_wheel, (part as MeshInstance3D).get_aabb().size.x * 0.5 - RIM)


func _touch(delta: float) -> void:
	if _touches <= 0.0:
		return
	_touches -= delta
	if _touches <= 0.0 or not is_instance_valid(_touched):
		_touches = 0.0
		figure.let_go(_inner_hand())
	elif not _pulls:
		figure.touch(_inner_hand(), _touched.global_transform * _middle, _thick)


func _middle_of(what: Node3D) -> Vector3:
	var parts := what.find_children("*", "MeshInstance3D", true, false)
	parts.append(what)
	var all := AABB()
	for part: Node in parts:
		var mesh := part as MeshInstance3D
		if mesh != null and mesh.mesh != null:
			var box := what.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			all = box if not all.has_surface() else all.merge(box)
	return all.get_center()


## The hand between the seats: the driver's right, the passenger's left.
func _inner_hand() -> Figure.Hand:
	return Figure.Hand.RIGHT if _player.seat == null or _player.seat.drives else Figure.Hand.LEFT


func _pull(on: bool) -> void:
	if not on and not _pulls:
		return
	var hand := _inner_hand()
	_pulls = on
	if not on:
		figure.let_go()
		return
	var out := 1.0 if hand == Figure.Hand.RIGHT else -1.0
	var up := _lever.global_basis.y.normalized()
	var ahead := -figure.global_basis.z
	var back := figure.global_basis.x * out
	figure.reach(hand, Transform3D(Basis.looking_at(ahead, back + up * 0.2), _lever.global_transform * _lever_top + back * LEVER * 0.5))
	figure.grip(hand, LEVER)
