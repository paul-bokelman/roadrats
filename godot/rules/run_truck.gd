class_name RunTruck
## The truck's gas and the parts it has lost. Read it freely; only Run changes it.

var metres := 0.0                         ## along the route
var gas: float                            ## litres
var parts_off: Array[StringName] = []     ## off it, in the order they went

var _tuning: RunTuning


func _init(tuning: RunTuning) -> void:
	_tuning = tuning
	gas = tuning.tank


## Whether the pedal does anything. If not, it rolls to a stop and can be pushed.
func engine_runs() -> bool:
	return gas > 0.0


func is_empty() -> bool:
	return gas <= 0.0


## Nearly dry: the engine stutters, as a warning.
func coughs() -> bool:
	return gas > 0.0 and gas <= _tuning.tank * _tuning.coughs_below


# --- Called by Run ---

## Pushed or rolling with a dead engine, it burns nothing.
func step(delta: float, throttle: float, to: float) -> void:
	var driven := absf(to - metres)
	metres = to
	var pedal := clampf(throttle, 0.0, 1.0)
	if engine_runs() and pedal > 0.0:
		gas = maxf(gas - driven * _tuning.gas_per_metre - pedal * pedal * _tuning.gas_per_second * delta, 0.0)


func fill(litres: float) -> bool:
	if gas >= _tuning.tank or litres <= 0.0:
		return false
	gas = minf(gas + litres, _tuning.tank)
	return true


func lose(part: StringName) -> bool:
	if part not in _tuning.parts or part in parts_off:
		return false
	parts_off.append(part)
	return true


func fit(part: StringName) -> bool:
	if part not in parts_off:
		return false
	parts_off.erase(part)
	return true


func to_data() -> Dictionary:
	return {"metres": metres, "gas": gas, "parts_off": parts_off.map(func(part: StringName) -> String: return String(part))}


## null if the data is no good.
static func from_data(data: Variant, tuning: RunTuning) -> RunTruck:
	var reader := PlainReader.new(data)
	var truck := RunTruck.new(tuning)
	truck.metres = reader.number("metres")
	truck.gas = reader.number("gas", 0.0, tuning.tank)
	for part: StringName in reader.ids("parts_off"):
		reader.ok = reader.ok and truck.lose(part)
	return truck if reader.ok else null
