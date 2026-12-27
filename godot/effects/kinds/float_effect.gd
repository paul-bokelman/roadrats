class_name FloatEffect
extends Effect
## His feet leave the ground and he goes up, slowly, for half a minute; then he comes down all at once. In the shelter of the
## walls the truck takes him along, above them the wind does not: somebody has to hold on to him. Player.lift does the work.

var _lifted := false


## Nothing but the host's word lifts him, and it does so once.
func step(delta: float) -> void:
	super(delta)
	if not Net.is_host():
		return
	if wanted <= 0.0:
		_let_down()
	elif not _lifted and age > TUNING.float_first and age < TUNING.float_first + TUNING.float_seconds:
		_lifted = true
		player.lift(TUNING.float_speed, TUNING.float_first + TUNING.float_seconds - age)


func end() -> void:
	_let_down()


func _let_down() -> void:
	if _lifted and Net.is_host() and is_instance_valid(player) and player.floating:
		player.lift(0.0, 0.0)
	_lifted = false


func see(view: Bends.View, _delta: float) -> void:
	if player.floating:
		view.turn.z += sin(effects.now() * 0.9) * TUNING.float_rolls
		view.turn.x += sin(effects.now() * 0.7 + 1.0) * TUNING.float_rolls * 0.5


## He runs on air, and hangs askew.
func show(body: Bends.Body) -> void:
	if player.floating:
		body.treads = TUNING.float_treads
		body.lean += Vector2(sin(effects.now() * 0.9), cos(effects.now() * 0.7)) * TUNING.float_leans
