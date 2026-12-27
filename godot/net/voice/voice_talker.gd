class_name VoiceTalker
extends Node
## One other player's voice, coming out of their character, or flat when they have none (loading, spectating).

var last_heard := -INF             ## seconds, by our clock
var jitter: VoiceJitter
var level := 0.0                   ## how loud what is coming out now is, 0 to 1
var played := 0                    ## packets, for tests

var _tuning: VoiceTuning
var _flat := AudioStreamPlayer.new()
var _placed: AudioStreamPlayer3D
var _speaker: Node3D
var _due := 0.0                    ## samples the speaker is waiting for


func setup(tuning: VoiceTuning, bus: StringName) -> VoiceTalker:
	_tuning = tuning
	jitter = VoiceJitter.new(tuning.sample_rate * tuning.frame_ms / 1000,
		ceili(float(tuning.wait_ms) / tuning.frame_ms), ceili(float(tuning.longest_wait_ms) / tuning.frame_ms))
	_flat.stream = _new_stream()
	_flat.bus = bus
	add_child(_flat)
	return self


## Where the voice comes from: usually the character's head.
func speak_from(place: Node3D) -> void:
	if place == _speaker and is_instance_valid(_placed):
		return
	if is_instance_valid(_placed):
		_placed.queue_free()
	_placed = null
	_speaker = place
	if place == null:
		return
	_placed = AudioStreamPlayer3D.new()
	_placed.name = "Voice"
	_placed.stream = _new_stream()
	_placed.bus = _flat.bus
	_placed.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	_placed.unit_size = _tuning.full_distance
	_placed.max_distance = _tuning.max_distance
	place.add_child(_placed)


## Through which audio bus: for a voice that has been bent.
func sound_through(bus: StringName) -> void:
	_flat.bus = bus
	if is_instance_valid(_placed):
		_placed.bus = bus


func hear(packet: PackedByteArray, now: float) -> void:
	last_heard = now
	jitter.put(VoiceCodec.number_of(packet), VoiceCodec.decode(packet))


func _process(delta: float) -> void:
	var length := _tuning.sample_rate * _tuning.frame_ms / 1000
	if not jitter.has_enough():
		_due = 0.0
		level = 0.0
		return
	if not jitter.playing:
		_due = length * 2.0        # two at once to begin with, so the speaker never runs dry
	_due += delta * _tuning.sample_rate
	while _due >= length:
		_due -= length
		var samples := jitter.take()
		if samples.is_empty():
			_due = 0.0
			return
		_play(samples)


func _play(samples: PackedFloat32Array) -> void:
	played += 1
	level = VoiceCodec.loudness(samples)
	var playback := _playback()
	if playback == null or playback.get_frames_available() < samples.size():
		return                     # the sound card fell behind: lose this one rather than lag
	var both := PackedVector2Array()
	both.resize(samples.size())
	for i in samples.size():
		both[i] = Vector2(samples[i], samples[i])
	playback.push_buffer(both)


func _playback() -> AudioStreamGeneratorPlayback:
	if is_instance_valid(_placed) and _placed.is_inside_tree():
		if not _placed.playing:
			_placed.play()
		return _placed.get_stream_playback() as AudioStreamGeneratorPlayback
	if not _flat.playing:
		_flat.play()
	return _flat.get_stream_playback() as AudioStreamGeneratorPlayback


func _new_stream() -> AudioStreamGenerator:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = _tuning.sample_rate
	stream.buffer_length = _tuning.buffer_seconds
	return stream


func _exit_tree() -> void:
	if is_instance_valid(_placed):
		_placed.queue_free()
