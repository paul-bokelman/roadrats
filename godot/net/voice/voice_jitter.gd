class_name VoiceJitter
extends RefCounted
## One person's voice packets arrive late, early, twice or never; the speaker wants one every 20 ms.
##  - A sentence starts once a few packets are waiting, and plays in order.
##  - A missing packet is covered by a fading copy of the one before, then silence.
##  - Too many waiting: the oldest are skipped, so nobody falls behind.
##  - Nothing left: the sentence is over; take() gives nothing until the next one has gathered.

const COVERED := 2                 ## missing packets in a row that get a copy; after that, silence

var playing := false
var covered := 0                   ## counts, for tests
var late := 0

var _length: int
var _gather: int
var _most: int
var _waiting: Dictionary[int, PackedFloat32Array] = {}
var _next := 0
var _last := PackedFloat32Array()
var _missing := 0


func _init(samples_per_packet: int, gather: int, most: int) -> void:
	_length = samples_per_packet
	_gather = maxi(gather, 1)
	_most = maxi(most, _gather + 1)


func waiting() -> int:
	return _waiting.size()


func has_enough() -> bool:
	return playing or _waiting.size() >= _gather


func put(number: int, samples: PackedFloat32Array) -> void:
	if playing and VoiceCodec.ahead(_next, number) < 0:
		late += 1
		return
	if not playing and (_waiting.is_empty() or VoiceCodec.ahead(_next, number) < 0):
		_next = number
	_waiting[number] = samples


## The next 20 ms, or nothing while silent.
func take() -> PackedFloat32Array:
	if not has_enough():
		return PackedFloat32Array()
	playing = true
	if _waiting.size() > _most:
		_skip()
	if _waiting.is_empty():
		playing = false
		_missing = 0
		_last = PackedFloat32Array()
		return PackedFloat32Array()
	var number := _next
	_next = (_next + 1) & 0xFFFF
	if _waiting.has(number):
		_last = _waiting[number]
		_waiting.erase(number)
		_missing = 0
		return _last
	return _cover()


func _cover() -> PackedFloat32Array:
	_missing += 1
	covered += 1
	var out := PackedFloat32Array()
	out.resize(_length)
	if _missing <= COVERED and _last.size() == _length:
		for i in _length:
			out[i] = _last[i] * (0.5 / _missing) * (1.0 - 0.5 * i / _length)
	return out


func _skip() -> void:
	var numbers := _waiting.keys()
	numbers.sort_custom(func(a: int, b: int) -> bool: return VoiceCodec.ahead(a, b) > 0)
	while numbers.size() > _gather:
		_waiting.erase(numbers.pop_front())
	_next = numbers[0]
