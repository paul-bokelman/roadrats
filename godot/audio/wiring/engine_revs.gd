class_name EngineRevs
extends RefCounted
## What the truck's engine would be doing at this speed: it has gears that only the ears know. Nothing here is synced: every
## machine works it out from the truck's speed and load.

var hz := 0.0                              ## firings a second
var pull := 0.0                            ## the load that is heard, 0 to 1
var gear := 0
var changed := false                       ## it changed gear in this step
var up := false

var _tuning: WiringTuning
var _off := 0.0                            ## seconds the foot is still off


func _init(tuning: WiringTuning) -> void:
	_tuning = tuning
	hz = tuning.idle_hz


## speed: metres a second. load: Truck.load. pedal: a foot is on it. top: its top speed.
func step(delta: float, speed: float, load: float, pedal: bool, top: float) -> void:
	var fast := absf(speed)
	_change_gear(delta, fast, load)
	var to_pull := maxf(load, _tuning.holds_speed * fast / top) if pedal and _off <= 0.0 else 0.0
	pull = lerpf(pull, to_pull, 1.0 - exp(-_tuning.load_follow * delta))
	var to := maxf(fast * _tuning.gears[gear], _tuning.idle_hz * (1.0 + 0.7 * pull))
	hz = lerpf(hz, to, 1.0 - exp(-_tuning.revs_follow * delta))


func _change_gear(delta: float, fast: float, load: float) -> void:
	changed = false
	_off -= delta
	if _off > 0.0:
		return
	var now := fast * _tuning.gears[gear]
	var to := gear
	if now > lerpf(_tuning.gear_up_hz.x, _tuning.gear_up_hz.y, load) and gear < _tuning.gears.size() - 1:
		to += 1
	elif now < _tuning.gear_down_hz and gear > 0:
		to -= 1
	if to != gear:
		up = to > gear
		gear = to
		changed = true
		_off = _tuning.gear_seconds
