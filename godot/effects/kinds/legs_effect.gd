class_name LegsEffect
extends Effect
## His legs won't stop running. He can steer them, jump, and hold on to the truck until it passes; crouching and standing
## still are over. At the wheel, the foot stays on the gas: only the handbrake is left.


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
		body.taller += absf(sin(effects.now() * 13.0)) * 0.05


## His feet drum on the floor of the cab.
func see(view: Bends.View, _delta: float) -> void:
	if player.seat != null and _runs():
		view.turn.x += sin(effects.now() * 13.0) * TUNING.legs_drum
