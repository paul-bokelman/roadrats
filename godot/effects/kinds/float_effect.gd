class_name FloatEffect
extends Effect
## His feet leave the ground and he goes up, slowly, for as long as the pill lasts; then he comes down all at once. In the
## shelter of the walls the truck takes him along, above them the wind does not: somebody has to hold on to him.
## Player.lift does the work, on the host's word.

var _lifted := false
var _shadow: FloatShadow = null


func step(delta: float) -> void:
	super(delta)
	if wanted <= 0.0:
		_let_down()
	elif not _lifted and Net.is_host() and lasts - age > 0.5:
		_lifted = true
		player.lift(TUNING.float_speed, lasts - age)


func end() -> void:
	_let_down()
	if is_instance_valid(_shadow):
		_shadow.queue_free()


func _let_down() -> void:
	if _lifted and is_instance_valid(player) and player.floating:
		player.lift(0.0, 0.0)
	_lifted = false


func see(view: Bends.View, _delta: float) -> void:
	if player.floating:
		view.turn.z += sin(effects.now() * 0.9) * TUNING.float_rolls
		view.turn.x += sin(effects.now() * 0.7 + 1.0) * TUNING.float_rolls * 0.5


## He hangs askew, over a round shadow.
func show(body: Bends.Body) -> void:
	if _shadow == null:
		_shadow = FloatShadow.under(player, effects)
	_shadow.follow()
	if player.floating:
		body.lean += Vector2(sin(effects.now() * 0.9), cos(effects.now() * 0.7)) * TUNING.float_leans
