class_name EffectInput
extends PlayerInput
## The controls of this machine's player with whatever ails him in between: it takes the place of LocalPlayer.input.

var affected: Affected

var _by_script := Vector2.ZERO      ## what a script turned him, until the next picture


static func put_in(for_whom: Affected) -> void:
	var local := for_whom.player.local
	var old := local.input
	var made := EffectInput.new()
	made.affected = for_whom
	made.script_intent = old.script_intent
	local.input = made
	local.add_child(made)
	old.queue_free()


func read() -> PlayerIntent:
	var intent := super()
	if not affected.effects.is_empty():
		_by_script += intent.look
		intent.look = Vector2.ZERO
		for effect: Effect in affected.effects:
			effect.steer(intent, get_physics_process_delta_time())
	return intent


func take_look(tuning: PlayerTuning, delta: float) -> Vector2:
	var turned := super(tuning, delta) + _by_script
	_by_script = Vector2.ZERO
	for effect: Effect in affected.effects:
		turned = effect.aim(turned, delta)
	return turned
