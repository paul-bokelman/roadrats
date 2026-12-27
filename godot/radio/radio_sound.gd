class_name RadioSound
extends Node3D
## What comes out of the truck's radio: a station, the static between two of them and over a bad one, and the knobs.

var reception := 1.0                   ## 0 to 1, as it should be; it gets there slowly
var source: MusicSource

var _tuning: RadioTuning
var _clock: MusicClock
var _stations: Array[Station] = []
var _knob := Audio.tracks(&"switch")[0]
var _dial := Audio.tracks(&"tune")
var _on := false
var _wanted := 0                       ## the station
var _playing := 0                      ## the one still heard while the next is looked for
var _search := 0.0                     ## seconds of static alone left
var _tune := 0.0                       ## 0 to 1: how much of the station is there
var _alone := 0.0                      ## 0 to 1: how much static there is because nothing else is
var _reception := 1.0


func setup(tuning: RadioTuning, clock: MusicClock, stations: Array[Station]) -> void:
	_tuning = tuning
	_clock = clock
	_stations = stations
	source = MusicSource.create(tuning.cab, Audio.tracks(&"static")[0])
	add_child(source)


func is_on() -> bool:
	return _on


## The knob: on, or off at once. quietly: it was like that already (somebody came late).
func switch_on(on: bool, quietly := false) -> void:
	if not quietly:
		source.click(_knob)
	if on and not _on:
		_look_for(_wanted, 0.0 if quietly else _tuning.warms_up)
		_tune = 0.0
		_playing = _wanted
	_on = on


## The dial. turns: how often it has been turned, the same on every machine.
func retune(station: int, turns: int, quietly := false) -> void:
	if not quietly:
		source.click(_dial[turns % _dial.size()])
	var dice := RandomNumberGenerator.new()
	dice.seed = turns
	_look_for(station, 0.0 if quietly else dice.randf_range(_tuning.searches.x, _tuning.searches.y))
	if quietly:
		_playing = station


func _look_for(station: int, seconds: float) -> void:
	_wanted = station
	_search = seconds


func _process(delta: float) -> void:
	_reception = move_toward(_reception, reception, _tuning.follows * delta)
	if not _on:
		source.noise_level = MusicSource.SILENT
		source.follow(null)
		return
	_search -= delta
	if _playing != _wanted or _search > 0.0:
		_tune = move_toward(_tune, 0.0, delta / _tuning.old_goes)
		_alone = move_toward(_alone, 1.0, delta / _tuning.old_goes)
		if _tune == 0.0:
			_playing = _wanted
	else:
		_tune = move_toward(_tune, 1.0, delta / _tuning.new_comes)
		_alone = move_toward(_alone, 0.0, delta / _tuning.new_comes)
	var station := _stations[_playing] if _playing < _stations.size() else null       # (null: only the host has it)
	var there := _tune if station != null else 0.0
	source.tune_level = _own_level(station) + linear_to_db(maxf(there, 0.0001)) - _tuning.music_falls * (1.0 - _reception)
	var hiss := lerpf(_tuning.static_at_worst, _tuning.static_at_best, _reception)
	source.noise_level = lerpf(hiss, _tuning.static_alone, _alone if station != null else 1.0)
	source.follow(station.programme.at(_clock.seconds) if station != null and there > 0.0 else null)


## The owner's tracks, unless own.py has made them like the rest.
func _own_level(station: Station) -> float:
	if station == null or station.group != &"own":
		return 0.0
	var now := station.programme.at(_clock.seconds)
	return 0.0 if now == null or now.stream.resource_name.ends_with("_radio") else _tuning.own_level
