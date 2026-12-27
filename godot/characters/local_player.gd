class_name LocalPlayer
extends Node
## This machine's own player: reads the controls and decides what he does. Puppets have none of this.

var input := PlayerInput.new()
var intent := PlayerIntent.new()    ## what he wants this step, for whatever else he does (his hands)
var movement: PlayerMovement
var reach: PlayerReach
var view := PlayerView.new()

var _player: Player


func setup(player: Player) -> void:
	_player = player
	name = "Local"
	movement = PlayerMovement.new(player)
	reach = PlayerReach.new(player)
	add_child(input)
	add_child(view)
	view.setup(player)
	view.make_current()
	player.look.hide_from_owner()


func step(delta: float) -> void:
	intent = input.read()
	turn(intent.look)
	if _player.seat != null:
		_work_the_cab()
	else:
		movement.step(delta, intent)
		if _player.can_act():
			reach.step()
			_player.holds_on = intent.reach_held and _player.ride != null and reach.touches(_player.ride)
			if intent.use and reach.usable() != null:
				Net.ask_host(_player, &"ask_use", [reach.usable()])


## by: radians to the right and down.
func turn(by: Vector2) -> void:
	_player.yaw = wrapf(_player.yaw - by.x, -PI, PI)
	_player.pitch = clampf(_player.pitch - by.y, -1.45, 1.45)


func _process(delta: float) -> void:
	turn(input.take_look(_player.tuning, delta))


## In a seat: what he does with the truck's controls. The truck asks for them (TruckSeats.fill_in).
func _work_the_cab() -> void:
	var controls := _player.controls
	controls.handbrake = intent.jump_held
	controls.steer = intent.move.x
	controls.go = -intent.move.y if _player.seat.drives else 0.0
	controls.holds_wheel = intent.reach_held and not _player.seat.drives
	if intent.use:
		Net.ask_host(Truck.here(_player).seats, &"ask_get_out")
