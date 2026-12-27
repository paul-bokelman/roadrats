class_name SoundRoom
extends RefCounted
## Where this machine's ears are, for the buses: in the cab (what is outside is dull and quieter), in a canyon (it echoes),
## beside somebody who talks (the beds and the music make way). It eases there; Audio steps it.

const OPEN := 20500.0                     ## hertz: a filter that takes nothing away
const FILTER := 0                         ## the effects on the World bus, in this order
const ECHO := 1

var cab := 0.0                            ## as heard now, 0 outside to 1 inside
var ducked := 0.0

var _tuning: AudioTuning
var _cab_to := 0.0
var _talks := false
var _echo := Vector4.ZERO                 ## as in the tuning
var _echo_to := Vector4.ZERO
var _full_db: Dictionary[StringName, float] = {}       ## each bus as in bus_layout.tres
var _slider_db: Dictionary[StringName, float] = {}     ## what the player's setting takes off
var _done := false


func _init(tuning: AudioTuning) -> void:
	_tuning = tuning
	for i in AudioServer.bus_count:
		_full_db[StringName(AudioServer.get_bus_name(i))] = AudioServer.get_bus_volume_db(i)


## 0: outside; 1: in the cab with the doors shut.
func in_cab(amount: float) -> void:
	_cab_to = clampf(amount, 0.0, 1.0)
	_done = false


## A name from AudioTuning.echoes; any other: none.
func echo(place: StringName) -> void:
	_echo_to = _tuning.echoes.get(place, Vector4(_echo.x, _echo.y, 0.0, _echo.w))
	_done = false


func voice_near(talks: bool) -> void:
	_talks = talks
	_done = false


## The player's setting. 0 silences the bus for good, whatever else is asked of it.
func set_slider(bus: StringName, value: float) -> void:
	# Squared, so that the steps of a slider sound even.
	_slider_db[bus] = linear_to_db(pow(clampf(value, 0.0, 1.0), 2.0))
	_set_level(bus)


func step(delta: float) -> void:
	if _done:
		return
	cab = move_toward(cab, _cab_to, delta / _tuning.cab_seconds)
	ducked = move_toward(ducked, 1.0 if _talks else 0.0, delta / (_tuning.duck_in if _talks else _tuning.duck_out))
	_echo = _echo.lerp(_echo_to, 1.0 - exp(-delta / _tuning.echo_seconds))
	if _echo.distance_to(_echo_to) < 0.01:
		_echo = _echo_to
	_done = cab == _cab_to and ducked == (1.0 if _talks else 0.0) and _echo == _echo_to
	_apply()


func _apply() -> void:
	for bus: StringName in [&"World", &"Ambience", &"Bed", &"Music"] as Array[StringName]:
		_set_level(bus)
	var top := exp(lerpf(log(OPEN), log(_tuning.cab_cutoff), cab))
	for bus: StringName in [&"World", &"Ambience"] as Array[StringName]:
		var index := AudioServer.get_bus_index(bus)
		(AudioServer.get_bus_effect(index, FILTER) as AudioEffectLowPassFilter).cutoff_hz = top
		AudioServer.set_bus_effect_enabled(index, FILTER, cab > 0.0)
	var world := AudioServer.get_bus_index(&"World")
	var reverb := AudioServer.get_bus_effect(world, ECHO) as AudioEffectReverb
	reverb.room_size = _echo.x
	reverb.damping = _echo.y
	reverb.wet = _echo.z
	reverb.predelay_msec = maxf(_echo.w, 20.0)
	AudioServer.set_bus_effect_enabled(world, ECHO, _echo.z > 0.001)


func _set_level(bus: StringName) -> void:
	var db: float = _full_db[bus] + _slider_db.get(bus, 0.0) + _tuning.ducks.get(bus, 0.0) * smoothstep(0.0, 1.0, ducked)
	if bus in [&"World", &"Ambience"]:
		db += _tuning.cab_db * cab
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), maxf(db, Audio.SILENT_DB))


func has_bus(bus: StringName) -> bool:
	return _full_db.has(bus)
