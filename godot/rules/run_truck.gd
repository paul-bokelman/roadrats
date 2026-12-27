class_name RunTruck
## The truck's gas, heat and damage. Read it freely; only Run changes it.

var metres := 0.0        ## along the route
var gas: float           ## litres
var heat := 0.0          ## share: 1 boils
var boiled := false      ## the engine has cut out and must cool first
var damage := 0.0        ## share: 1 is a wreck

var _tuning: RunTuning


func _init(tuning: RunTuning) -> void:
	_tuning = tuning
	gas = tuning.tank


## Whether the pedal does anything. If not, it rolls to a stop and can be pushed.
func engine_runs() -> bool:
	return gas > 0.0 and not boiled and not is_wreck()


func is_empty() -> bool:
	return gas <= 0.0


func is_steaming() -> bool:
	return boiled or heat >= _tuning.steams_at


func is_wreck() -> bool:
	return damage >= 1.0


## The parts that have fallen off. A repair puts them back.
func lost_parts() -> Array[StringName]:
	return _tuning.parts.slice(0, floori(damage * (_tuning.parts.size() + 1) + 0.0001))


# --- Called by Run ---

## day: how far the day has got towards its hottest, from 0 to 1. Pushed or rolling with a dead engine, it burns nothing.
func step(delta: float, throttle: float, to: float, day: float) -> void:
	var driven := absf(to - metres)
	metres = to
	var pedal := clampf(throttle, 0.0, 1.0) if engine_runs() else 0.0
	if engine_runs() and pedal > 0.0:
		gas = maxf(gas - driven * _tuning.gas_per_metre - pedal * pedal * _tuning.gas_per_second * delta, 0.0)
	var warms := pedal * pedal * _tuning.heat_per_second * lerpf(1.0, _tuning.day_heat, day)
	var cools := _tuning.cool_driving if pedal > 0.0 else _tuning.cool_resting
	heat = clampf(heat + (warms - cools) * delta, 0.0, 1.0)
	_judge_heat()


func fill(litres: float) -> bool:
	if gas >= _tuning.tank or litres <= 0.0:
		return false
	gas = minf(gas + litres, _tuning.tank)
	return true


func pour_water(share: float) -> bool:
	if heat <= 0.0 or share <= 0.0:
		return false
	heat = maxf(heat - _tuning.water_cools * share, 0.0)
	_judge_heat()
	return true


## speed: how many metres a second the blow took off it, or it fell with.
func hit(speed: float) -> bool:
	if speed <= _tuning.hit_free:
		return false
	damage = minf(damage + (speed - _tuning.hit_free) * _tuning.hit_damage, 1.0)
	return true


func repair() -> bool:
	if damage <= 0.0:
		return false
	damage = maxf(damage - _tuning.repair_share, 0.0)
	return true


func _judge_heat() -> void:
	if heat >= 1.0:
		boiled = true
	elif heat <= _tuning.restarts_at:
		boiled = false


func to_data() -> Dictionary:
	return {"metres": metres, "gas": gas, "heat": heat, "boiled": boiled, "damage": damage}


## null if the data is no good.
static func from_data(data: Variant, tuning: RunTuning) -> RunTruck:
	var reader := PlainReader.new(data)
	var truck := RunTruck.new(tuning)
	truck.metres = reader.number("metres")
	truck.gas = reader.number("gas", 0.0, tuning.tank)
	truck.heat = reader.number("heat", 0.0, 1.0)
	truck.boiled = reader.flag("boiled")
	truck.damage = reader.number("damage", 0.0, 1.0)
	return truck if reader.ok else null
