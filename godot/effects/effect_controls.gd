class_name EffectControls
extends PlayerModifier
## Whatever ails this machine's player, between his controls and his feet, and between his camera and his eyes.

var _affected: Affected


func _init(affected: Affected) -> void:
	_affected = affected


func steer(intent: PlayerIntent, delta: float) -> void:
	for effect: Effect in _affected.effects:
		effect.steer(intent, delta)
	if _affected.staggers() > 0.66 and _affected.player.seat == null:       # (half a step)
		intent.move = Vector2(Effect.TUNING.places_step, 0.3)


func aim(turned: Vector2, delta: float) -> Vector2:
	for effect: Effect in _affected.effects:
		turned = effect.aim(turned, delta)
	return turned


func see(sight: Sight, delta: float) -> void:
	var view := _affected.view
	view.clear()
	for effect: Effect in _affected.effects:
		effect.see(view, delta)
	view.turn.z += sin(_affected.staggers() * 7.0) * _affected.staggers() * 0.09
	view.lids = maxf(view.lids, _affected.all.blinks())
	var much := Effect.TUNING.steady_sway if Settings.steady_screen else 1.0
	sight.turn += view.turn * much
	sight.offset += Vector3(view.aside * much, view.up, 0.0)


func let_go() -> void:
	_affected = null
