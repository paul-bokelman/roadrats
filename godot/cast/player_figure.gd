class_name PlayerFigure
extends PlayerLook
## A player seen as the guy: what Player.LOOK names. It tells his Figure what the player does. wear() changes how he looks.

const CUSHION := 0.42               ## metres over the floor of a seat in the cab

const WHEEL := 0.2                  ## metres from the middle of the steering wheel to its rim

var figure: Figure


func setup(player: Player) -> void:
	super(player)
	figure = Figure.create(Outfit.for_slot(player.slot))      # (until he chooses)
	add_child(figure)


func wear(outfit: Outfit) -> void:
	figure.wear(outfit)


func hide_from_owner() -> void:
	figure.set_own(true)


func pose(at: Transform3D, delta: float) -> void:
	global_transform = at
	var ride := _player.ride
	var frame := Transform3D.IDENTITY if ride == null else ride.shown_transform()
	figure.stand_on(frame, Transform3D.IDENTITY if ride == null else Transform3D(Basis.IDENTITY, Deck.origin_of(ride)))
	figure.on_floor = _player.on_floor or _player.seat != null
	figure.crouching = _player.crouching
	figure.look_pitch = _player.pitch
	figure.wind = ride.velocity.length() if ride != null and _player.seat == null else 0.0
	if _player.seat != null:
		figure.sit(CUSHION, _player.tuning.seat_eyes)
		var cab := ride.look as TruckLook if ride != null else null
		if _player.seat.drives and cab != null and cab.steering_wheel != null:
			figure.drive(cab.steering_wheel.global_transform, WHEEL)
	else:
		figure.stand()
	if _player.down != figure.is_limp():
		if _player.down:
			figure.fall(_player.velocity)
		else:
			figure.get_up()
	var velocity := Vector3.ZERO if _player.seat != null else _player.velocity
	figure.pose(frame.affine_inverse() * at.origin, _player.yaw, velocity, delta)
