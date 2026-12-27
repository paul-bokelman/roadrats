class_name MusicSource
extends Node3D
## Music that comes from a thing in the world: the truck's radio, a jukebox. Whoever makes one puts it where the thing is,
## says what plays now (follow) and how freely it is heard (open). It has a bus of its own under Music, for the walls.

const SILENT := -80.0
const LOST := 1.5                       ## seconds off the clock from which it jumps back onto it
const SPREAD := 0.6                     ## how far it goes to one ear
const EASE := 0.25                      ## seconds in which walls come and go

var reach: MusicReach
var open := 1.0                         ## 0: behind walls, 1: nothing in between
var level := 0.0                        ## dB, of all of it
var tune_level := 0.0                   ## dB
var noise_level := SILENT

var _static: AudioStream
var _open := -1.0
var _heard := false
var _bus := &""
var _low := AudioEffectHighPassFilter.new()
var _high := AudioEffectLowPassFilter.new()
var _tune: AudioStreamPlayer3D
var _noise: AudioStreamPlayer3D   ## a radio's static
var _click: AudioStreamPlayer3D   ## its knobs


static func create(the_reach: MusicReach, static_noise: AudioStream = null) -> MusicSource:
	var source := MusicSource.new()
	source.reach = the_reach
	source._static = static_noise
	return source


func _ready() -> void:
	_bus = StringName("Music from %d" % get_instance_id())
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, _bus)
	AudioServer.set_bus_send(bus, &"Music")
	for filter: AudioEffectFilter in [_low, _high] as Array[AudioEffectFilter]:
		filter.resonance = 0.5
		filter.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(bus, filter)
	_tune = _player()
	_noise = _player()
	_click = _player()
	_noise.stream = _static


func _player() -> AudioStreamPlayer3D:
	var player := Audio.source(self, _bus) as AudioStreamPlayer3D
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED      # (reach says it better)
	player.attenuation_filter_db = 0.0
	player.panning_strength = SPREAD
	return player


func _exit_tree() -> void:
	AudioServer.remove_bus(AudioServer.get_bus_index(_bus))


## Near enough to be worth playing.
func is_heard() -> bool:
	return _heard


func is_playing() -> bool:
	return _heard and _tune.playing


## What plays now, called again and again: it starts in the middle, or goes on. null: nothing.
func follow(now: Programme.Slot) -> void:
	if now == null or not _heard:
		_tune.stop()
		return
	if _tune.stream != now.stream or not _tune.playing or absf(_tune.get_playback_position() - now.from) > LOST:
		_tune.stream = now.stream
		_tune.play(now.from)


func click(sound: AudioStream) -> void:
	if _heard:
		_click.stream = sound
		_click.play()


func _process(delta: float) -> void:
	var ears := get_viewport().get_camera_3d()
	var lost := SILENT if ears == null else reach.loss(ears.global_position.distance_to(global_position))
	_heard = lost > SILENT
	_open = open if _open < 0.0 else move_toward(_open, open, delta / EASE)
	_low.cutoff_hz = _between(reach.shut_low, reach.open_low)
	_high.cutoff_hz = _between(reach.shut_high, reach.open_high)
	var all := lost + reach.level + level + lerpf(reach.shut_level, 0.0, _open)
	_tune.volume_db = maxf(all + tune_level, SILENT)
	_noise.volume_db = maxf(all + noise_level, SILENT)
	_click.volume_db = maxf(all, SILENT)
	var hisses := _heard and noise_level > SILENT and _noise.stream != null
	if hisses != _noise.playing:
		if hisses:
			_noise.play()
		else:
			_noise.stop()


func _between(shut: float, freely: float) -> float:
	return shut * pow(freely / shut, _open)
