class_name LocalPlayer
extends Node
## This machine's own player: reads the controls and decides what he does. Puppets have none of this.

var input := PlayerInput.new()
var intent := PlayerIntent.new()    ## what he wants this step, for whatever else he does (his hands)
var movement: PlayerMovement
var reach: PlayerReach
var view := PlayerView.new()
var sizing: PlayerSize
var haunt: PlayerGhost
var strength: PlayerStrength
var modifiers: Array[PlayerModifier] = []
var at_hand: Interactable = null    ## in the cab: a knob he looks at. Use turns that; otherwise he gets out

var _player: Player
var _turned := Vector2.ZERO        ## what a script turned him, on its way through the modifiers


func setup(player: Player) -> void:
	_player = player
	name = "Local"
	movement = PlayerMovement.new(player)
	reach = PlayerReach.new(player)
	sizing = PlayerSize.new(player)
	haunt = PlayerGhost.new(player)
	strength = PlayerStrength.new(player)
	add_child(input)
	add_child(view)
	view.setup(player)
	view.make_current()
	player.look.hide_from_owner()


## The host put him there (Player.move_to).
func go_there(on: Ride, at: Vector3, heading: float, speed: Vector3) -> void:
	movement.leave_off()
	var was := _player.ride
	if on != null:
		_player.put_on(on, Transform3D(Basis.IDENTITY, at))
		_player.velocity = speed
	else:
		_player.put_at(Transform3D(Basis.IDENTITY, at), speed)
	_player.on_floor = false
	if is_finite(heading):
		_player.yaw = wrapf(heading, -PI, PI)
	sizing.put(on != null and on != was)


## He died, or has a body again.
func be_ghost(on: bool) -> void:
	movement.forget()
	_player.on_floor = false
	if on:
		haunt.begin()


func step(delta: float) -> void:
	intent = input.read()
	for modifier: PlayerModifier in modifiers:
		modifier.steer(intent, delta)
	if modifiers.is_empty():
		turn(intent.look)
	else:
		_turned += intent.look
	sizing.step(delta)
	strength.step(delta)
	if _player.ghost:
		reach.forget()
		haunt.step(delta, intent)
	elif _player.seat != null:
		_work_the_cab()
	else:
		movement.step(delta, intent)
		if _player.can_act():
			reach.step()
			_player.holds_on = intent.reach_held and _player.ride != null and reach.touches(_player.ride)
			if intent.use and reach.usable() != null:
				Net.ask_host(_player, &"ask_use", [reach.usable(), intent.steal])
		else:
			reach.forget()
			_player.holds_on = false


func add_modifier(modifier: PlayerModifier) -> void:
	if modifier not in modifiers:
		modifiers.append(modifier)


func remove_modifier(modifier: PlayerModifier) -> void:
	modifiers.erase(modifier)


## by: radians to the right and down.
func turn(by: Vector2) -> void:
	_player.yaw = wrapf(_player.yaw - by.x, -PI, PI)
	_player.pitch = clampf(_player.pitch - by.y, -1.45, 1.45)


func _process(delta: float) -> void:
	var turned := input.take_look(_player.tuning, delta) + _turned
	_turned = Vector2.ZERO
	for modifier: PlayerModifier in modifiers:
		turned = modifier.aim(turned, delta)
	turn(turned)


## In a seat: what he does with the truck's controls. The truck asks for them (TruckSeats.fill_in).
func _work_the_cab() -> void:
	var controls := _player.controls
	controls.handbrake = intent.jump_held
	controls.steer = intent.move.x
	controls.go = -intent.move.y if _player.seat.drives else 0.0
	controls.holds_wheel = intent.reach_held and not _player.seat.drives
	if intent.use and at_hand != null:
		Net.ask_host(_player, &"ask_use", [at_hand])
	elif intent.use:
		Net.ask_host(Truck.here(_player).seats, &"ask_get_out")
