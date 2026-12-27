class_name MusicAir
extends Node
## Music from nowhere, in both ears: the rare pieces. It creeps in, and leaves before anybody notices.

const SILENT := -60.0                   ## where a fade begins and ends

var _player: AudioStreamPlayer
var _level := 0.0
var _seconds_in := 1.0
var _seconds_out := 1.0
var _time := 0.0
var _leaves := INF                      ## when, of its own time, the fade out begins


func _ready() -> void:
	_player = Audio.source(self) as AudioStreamPlayer


func is_playing() -> bool:
	return _player.playing


## from: somebody who comes late hears it from there.
func play(stream: AudioStream, level: float, seconds_in: float, seconds_out: float, from := 0.0) -> void:
	_player.stream = stream
	_level = level
	_seconds_in = seconds_in
	_seconds_out = seconds_out
	_time = from
	_leaves = stream.get_length() - seconds_out
	_show()
	_player.play(from)


func leave(seconds: float) -> void:
	if _player.playing and _time + seconds < _leaves + _seconds_out:
		_seconds_out = seconds
		_leaves = _time


func _process(delta: float) -> void:
	if _player.playing:
		_time += delta
		_show()
		if _time >= _leaves + _seconds_out:
			_player.stop()


func _show() -> void:
	var there := clampf(_time / _seconds_in, 0.0, 1.0) * clampf(1.0 - (_time - _leaves) / _seconds_out, 0.0, 1.0)
	_player.volume_db = lerpf(SILENT, _level, sqrt(there))
