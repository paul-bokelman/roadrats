class_name MusicPlayer
extends Node
## Plays one track at a time and crossfades to the next. A track with <id>_sus.ogg and <id>_chase.ogg beside it has
## those as layers: they play in sync with it and are faded in by the tension.

const LAYERS: Array[String] = ["", "_sus", "_chase"]

var track: StringName = &""

var _library: SoundLibrary
var _tuning: AudioTuning
var _players: Array[AudioStreamPlayer] = []   ## the one playing now, then the one fading out
var _layers: AudioStreamSynchronized          ## the current track, if it has layers
var _mix := Vector3.ZERO
var _tension := 0
var _fade: Tween
var _mix_fade: Tween


func _init(library: SoundLibrary, tuning: AudioTuning) -> void:
	_library = library
	_tuning = tuning
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		add_child(player)
		_players.append(player)


## An empty id fades to silence.
func change(id: StringName) -> void:
	if id == track:
		return
	track = id
	_tension = 0
	_layers = null
	if _mix_fade:
		_mix_fade.kill()
	_players.reverse()
	var incoming := _players[0]
	var outgoing := _players[1]
	incoming.stop()
	incoming.stream = _stream(id) if id != &"" else null
	incoming.volume_linear = 0.0
	if incoming.stream:
		incoming.play()
	if _fade:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(incoming, ^"volume_linear", 1.0, _tuning.crossfade)
	_fade.tween_property(outgoing, ^"volume_linear", 0.0, _tuning.crossfade)
	_fade.chain().tween_callback(outgoing.stop)


## 0 calm, 1 tense, 2 all out.
func set_tension(level: int) -> void:
	level = clampi(level, 0, _tuning.tension_mix.size() - 1)
	if level == _tension or _layers == null:
		return
	_tension = level
	if _mix_fade:
		_mix_fade.kill()
	_mix_fade = create_tween()
	_mix_fade.tween_method(_apply_mix, _mix, _tuning.tension_mix[level], _tuning.tension_fade)


func _stream(id: StringName) -> AudioStream:
	if not _library.has(StringName(id + LAYERS[1])):
		return _looping(id)
	_layers = AudioStreamSynchronized.new()
	_layers.stream_count = LAYERS.size()
	for i in LAYERS.size():
		_layers.set_sync_stream(i, _looping(StringName(id + LAYERS[i])))
	_apply_mix(_tuning.tension_mix[0])
	return _layers


func _looping(id: StringName) -> AudioStream:
	var stream := _library.pick(id) as AudioStreamOggVorbis
	stream.loop = true
	return stream


func _apply_mix(mix: Vector3) -> void:
	_mix = mix
	for i in LAYERS.size():
		_layers.set_sync_stream_volume(i, linear_to_db(mix[i]))
