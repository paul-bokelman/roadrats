class_name PlayerFigure
extends PlayerLook
## A player seen as one of the guys: what Player.LOOK names. It tells his Figure what the player does.

const CUSHION := 0.42               ## metres over the floor of a seat in the cab

var figure: Figure


func setup(player: Player) -> void:
	super(player)
	var guys := Content.all(&"guy")
	show_as(guys[player.slot % guys.size()] as GuyDef)      # (until somebody chooses)


func show_as(guy: GuyDef) -> void:
	if figure == null:
		figure = Figure.create(guy)
		add_child(figure)
	else:
		figure.become(guy)
	if _player.is_mine:
		hide_from_owner()


func hide_from_owner() -> void:
	figure.set_own(true, _player.tuning.eye_height)


func pose(at: Transform3D, delta: float) -> void:
	global_transform = at
	var truck := _player.truck
	var frame := Transform3D.IDENTITY if truck == null else truck.shown_transform()
	figure.stand_on(frame, Transform3D.IDENTITY if truck == null else Transform3D(Basis.IDENTITY, Deck.ORIGIN))
	figure.on_floor = _player.on_floor or _player.seat != null
	figure.crouching = _player.crouching
	figure.look_pitch = _player.pitch
	figure.wind = truck.velocity.length() if truck != null and _player.seat == null else 0.0
	if _player.seat != null:
		figure.sit(CUSHION)
	else:
		figure.stand()
	if _player.down != figure.is_limp():
		if _player.down:
			figure.fall(_player.velocity)
		else:
			figure.get_up()
	var velocity := Vector3.ZERO if _player.seat != null else _player.velocity
	figure.pose(frame.affine_inverse() * at.origin, _player.yaw, velocity, delta)
