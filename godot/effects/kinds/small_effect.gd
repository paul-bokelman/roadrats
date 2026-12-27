class_name SmallEffect
extends Effect
## He is half his size: everybody sees it, the dashboard is a wall, his steps are short, and he squeaks. To him, everybody else
## has the voice of a giant.


func _init() -> void:
	comes = TUNING.small_seconds
	goes = TUNING.small_seconds


## In three jerks, so that nobody misses it.
func _shrunk() -> float:
	var part := strength * 3.0
	return (floorf(part) + smoothstep(0.45, 1.0, part - floorf(part))) / 3.0


func steer(intent: PlayerIntent, _delta: float) -> void:
	if player.seat == null:
		intent.move *= lerpf(1.0, TUNING.small_speed, strength)


func show(body: Bends.Body) -> void:
	body.size *= lerpf(1.0, TUNING.small_size, _shrunk())
	body.seated *= lerpf(1.0, TUNING.small_seat, _shrunk())


func speak(voice: Bends.Voice) -> void:
	voice.pitch *= lerpf(1.0, TUNING.small_pitch, _shrunk())
	voice.others *= lerpf(1.0, TUNING.giants_pitch, _shrunk())
