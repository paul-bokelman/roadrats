class_name PlayerStrength
extends RefCounted
## What a player has left in his arms: Player.strength, 1 fresh to 0 spent. His own machine reckons it every step from what
## he does with them, and everybody hears it with his state. Holding on while the truck throws him about, hanging, carrying,
## dragging, pushing and blows take it; doing none of that gives it back, slowly on his feet, faster on a seat in the cab.
## Nothing on the screen shows it: his body does (Player.tired(), Figure.tired).

var _player: Player
var _tuning: PlayerTuning


func _init(player: Player) -> void:
	_player = player
	_tuning = player.tuning


func step(delta: float) -> void:
	if _player.ghost:
		_have(1.0)
		return
	var hands := Hands.of(_player)
	var costs := _pushing()
	if hands != null and _player.seat == null:
		costs += _holding_on(hands) + _carrying(hands)
	if costs > 0.0:
		_have(_player.strength - costs * delta)
	elif _player.seat != null:
		_have(_player.strength + _tuning.rests_seated * delta)
	else:
		_have(_player.strength + (_tuning.rests_running if _player.running else _tuning.rests_standing) * delta)


## Something took it out of him at once (a blow, a bump he held on through), or gave it back (food, water): less than 0.
func change(by: float) -> void:
	_have(_player.strength - by)


## Holding on costs what the truck under him throws him about, above what anybody stands: nothing on a smooth road, little
## in its bends, a lot on rocks (test_player_strength.gd drives the rough strip and prints it). Hanging by an arm costs a lot.
func _holding_on(hands: Hands) -> float:
	if not is_instance_valid(hands.rail):
		return 0.0
	var ride := _player.ride
	var rough := 0.0
	if ride != null and _player.holds_on:        # (what shakes him up and down counts whole, a bend or the brakes half)
		rough = maxf(0.0, absf(ride.felt.y) + Vector2(ride.felt.x, ride.felt.z).length() * 0.5 - _tuning.holds_calm) * _tuning.holding_tires
	return rough + (_tuning.hanging_tires if not _player.on_floor and not _player.floating else 0.0)


## What he carries, by its weight and how far he takes it; what he drags or lifts with a friend; a friend in his arms.
func _carrying(hands: Hands) -> float:
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length() if _player.on_floor else 0.0
	var costs := 0.0
	for hold: HandsHold in hands.holds:
		if hold.thing != null:
			var kilos := maxf(0.0, hold.thing.def.mass - _tuning.carries_free)
			costs += kilos * (_tuning.carrying_tires + _tuning.carried_far_tires * speed)
	if hands.heavy.thing != null:
		var share := clampf(hands.heavy.thing.def.mass / _tuning.drags_usual, 0.5, 2.0) / maxi(1, hands.heavy.thing.holders.size())
		costs += share * (_tuning.dragging_tires * speed + _tuning.dragging_still)
	if hands.haul.friend != null:
		costs += _tuning.hauling_tires if hands.haul.friend.can_be_carried() else _tuning.hauling_tires * 0.3
	return costs


## Against the end of a truck that doesn't run, while it is pushed.
func _pushing() -> float:
	if _player.ride != null or _player.seat != null or _player.down or _player.local.intent.move.length() < 0.5:
		return 0.0
	for ride: Ride in Ride.all:
		if ride.push.strength == 0:
			continue
		for part: Ride in ride.pushed_as():
			if part.deck.holds(part.global_transform.affine_inverse() * _player.global_position, _tuning.radius + 0.35):
				return _tuning.pushing_tires
	return 0.0


func _have(to: float) -> void:
	_player.hear_strength(clampf(to, 0.0, 1.0), to <= 0.0 or _player.spent and to < _tuning.grabs_again)
