class_name VoiceMic
extends RefCounted
## The microphone, as packets' worth of samples at the voice sample rate. Also evens out the microphone's own rate.

enum Status { OFF, LIVE, SILENT, NONE }        ## SILENT: open but no sound at all (usually no permission). NONE: no microphone

const SMOOTHING := 0.42                         ## of the new rate: what is above it would turn into noise

const GLANCE := 16                              ## a quick look at how loud it is takes one frame in so many

var status := Status.OFF
var loudness := 0.0                             ## of what came in last, at a glance

var _rate: int
var _ratio := 1.0
var _smooth := 1.0
var _level := 0.0
var _before := 0.0
var _position := 0.0
var _pending := PackedFloat32Array()
var _heard := false
var _quiet_for := 0.0


func _init(sample_rate: int) -> void:
	_rate = sample_rate


func is_open() -> bool:
	return status != Status.OFF


func open() -> void:
	_start_over()
	_heard = false
	_quiet_for = 0.0
	if DisplayServer.get_name() == "headless" or AudioServer.set_input_device_active(true) != OK:
		status = Status.NONE
		return
	status = Status.LIVE
	set_input_rate(AudioServer.get_input_mix_rate())


func close() -> void:
	if status == Status.LIVE or status == Status.SILENT:
		AudioServer.set_input_device_active(false)
	status = Status.OFF


func set_input_rate(input_rate: float) -> void:
	_ratio = input_rate / _rate
	_smooth = 1.0 - exp(-TAU * _rate * SMOOTHING / input_rate) if _ratio > 1.0 else 1.0
	_start_over()


func _start_over() -> void:
	_pending.clear()
	_level = 0.0
	_before = 0.0
	_position = 0.0


## Reads what came in since last time. quieter_than: such sound is thrown away after a glance.
func listen(delta: float, silent_after: float, quieter_than := 0.0) -> void:
	if status != Status.LIVE and status != Status.SILENT:
		return
	var available := AudioServer.get_input_frames_available()
	if available > 0:
		hear(AudioServer.get_input_frames(available), quieter_than)
	_quiet_for += delta
	if _heard:
		status = Status.LIVE
	elif _quiet_for > silent_after:
		status = Status.SILENT


func hear(frames: PackedVector2Array, quieter_than: float) -> void:
	var sum := 0.0
	for i in range(0, frames.size(), GLANCE):
		sum += frames[i].x * frames[i].x
	loudness = sqrt(sum * GLANCE / frames.size())
	_heard = _heard or sum > 0.0
	if loudness < quieter_than:
		_start_over()
		return
	var mono := PackedFloat32Array()
	mono.resize(frames.size())
	for i in frames.size():
		mono[i] = (frames[i].x + frames[i].y) * 0.5
	feed(mono)


func feed(input: PackedFloat32Array) -> void:
	if input.is_empty():
		return
	var smoothed := PackedFloat32Array()
	smoothed.resize(input.size() + 1)
	smoothed[0] = _before                       # position 0 is the last sample of the time before
	for i in input.size():
		_level += (input[i] - _level) * _smooth
		smoothed[i + 1] = _level
	while _position < input.size():
		var whole := int(_position)
		_pending.append(lerpf(smoothed[whole], smoothed[whole + 1], _position - whole))
		_position += _ratio
	_position -= input.size()
	_before = _level


## One packet's worth, or nothing when there isn't enough yet.
func take(samples: int) -> PackedFloat32Array:
	if _pending.size() < samples:
		return PackedFloat32Array()
	var out := _pending.slice(0, samples)
	_pending = _pending.slice(samples)
	return out
