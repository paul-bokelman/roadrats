class_name SoundBlend
extends RefCounted
## One sound made of several loops recorded at different values of something (an engine's revs): between two of them both are
## heard, each bent to the right pitch. Audio.blend(truck, {&"engine_idle": 33.0, &"engine_low": 70.0}).to(50.0, 1.0)

var loops: Array[SoundLoop] = []

var _at: Array[float] = []                ## the value each was made at, rising


func _init(made_of: Array[SoundLoop], made_at: Array[float]) -> void:
	loops = made_of
	_at = made_at


## value: in what the loops are measured in. level: 1 is as recorded.
func to(value: float, level: float, seconds := 0.06) -> void:
	for i in loops.size():
		loops[i].pitch = value / _at[i]
		loops[i].to(level * sqrt(share(i, value)), seconds)


## How much of what is heard is this loop's, 0 to 1.
func share(i: int, value: float) -> float:
	var here := log(maxf(value, 0.001))
	if i > 0 and value < _at[i]:
		return clampf(inverse_lerp(log(_at[i - 1]), log(_at[i]), here), 0.0, 1.0)
	if i < _at.size() - 1 and value > _at[i]:
		return clampf(inverse_lerp(log(_at[i + 1]), log(_at[i]), here), 0.0, 1.0)
	return 1.0
