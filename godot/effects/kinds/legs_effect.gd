class_name LegsEffect
extends Effect
## His legs won't stop running. He can steer them, jump, and hold on to the truck until it passes; crouching and standing
## still are over. At the wheel, the foot stays on the gas: only the handbrake is left.


var _beat := -1


func steer(intent: PlayerIntent, _delta: float) -> void:
	if not _runs():
		return
	if player.seat != null:
		if player.seat.drives:
			intent.move.y = -TUNING.legs_gas
		return
	intent.crouch = false
	intent.run = true
	intent.move = Vector2.ZERO if player.holds_on else Vector2(intent.move.x * TUNING.legs_aside, -1.0)


## At first they only twitch; at the end they do so again.
func _runs() -> bool:
	if wanted <= 0.0:
		return strength > 0.4 and fmod(age, 0.5) < 0.25
	if age > TUNING.legs_warm_up:
		return true
	return fmod(age, 0.62) < 0.18 + 0.3 * age / TUNING.legs_warm_up


## Against a wall, or held back, they run on the spot.
func show(body: Bends.Body) -> void:
	if not _runs() or player.down:
		return
	body.treads = player.tuning.run_speed
	if player.seat != null:
		_drum()


## His feet drum on the floor of the cab: one beat for each, heard by everybody.
func _drum() -> void:
	var beat := floori(effects.now() * TUNING.legs_beat / PI)
	if beat != _beat:
		_beat = beat
		Audio.knock(&"wood", player.global_position, TUNING.legs_thump)


func see(view: Bends.View, _delta: float) -> void:
	if player.seat != null and _runs():
		var turn := effects.now() * TUNING.legs_beat
		view.turn.x += sin(turn * 2.0) * TUNING.legs_drum
		view.turn.z += sin(turn) * TUNING.legs_drum
		view.up += absf(sin(turn)) * TUNING.legs_bobs * (TUNING.steady_sway if Settings.steady_screen else 1.0)
