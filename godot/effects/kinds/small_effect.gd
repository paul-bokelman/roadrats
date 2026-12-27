class_name SmallEffect
extends Effect
## He is half his size: everybody sees it, the dashboard is a wall, his steps are short, and he squeaks. To him, everybody else
## has the voice of a giant.

var _told := 1.0


func _init() -> void:
	comes = TUNING.small_seconds
	goes = TUNING.small_seconds


## The host says how big he is: Player does the rest, on every machine.
func begin(since: float) -> void:
	super(since)
	_grow_to(TUNING.small_size)


func step(delta: float) -> void:
	super(delta)
	if wanted <= 0.0:
		_grow_to(1.0)


func end() -> void:
	_grow_to(1.0)


func _grow_to(size: float) -> void:
	if size == _told or not Net.is_host() or not is_instance_valid(player):
		return
	_told = size
	player.set_size(size, TUNING.small_seconds)


func steer(intent: PlayerIntent, _delta: float) -> void:
	if player.seat == null:
		intent.move *= lerpf(1.0, TUNING.small_speed, strength)


func see(view: Bends.View, _delta: float) -> void:
	if player.seat != null:
		view.up += TUNING.small_stretch * strength


func speak(voice: Bends.Voice) -> void:
	voice.pitch *= lerpf(1.0, TUNING.small_pitch, strength)
	voice.others *= lerpf(1.0, TUNING.giants_pitch, strength)
