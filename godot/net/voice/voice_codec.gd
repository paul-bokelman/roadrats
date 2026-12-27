class_name VoiceCodec
## Turns 20 ms of voice into a small packet and back: 4 bits a sample (IMA ADPCM). Every packet can be read on its
## own, so a lost one only loses its own 20 ms.
## Packet: number (2 bytes), the encoder's level (2) and step (1), then two samples per byte.

const HEADER := 5
const LOUDEST := 32767
const LAST_STEP := 88
const STEPS: PackedInt32Array = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60,
	66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449,
	494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499,
	2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487,
	12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
const STEP_CHANGE: PackedInt32Array = [-1, -1, -1, -1, 2, 4, 6, 8]


## Where the encoder (or decoder) is: it carries over from packet to packet while someone talks.
class Track:
	var level := 0
	var step := 0

	func follow(code: int) -> void:
		var size := STEPS[step]
		var move := size >> 3
		if code & 4:
			move += size
		if code & 2:
			move += size >> 1
		if code & 1:
			move += size >> 2
		level = clampi(level - move if code & 8 else level + move, -LOUDEST - 1, LOUDEST)
		step = clampi(step + STEP_CHANGE[code & 7], 0, LAST_STEP)


## samples: an even count, each -1 to 1. number: 0 to 65535, one more for every packet.
static func encode(track: Track, samples: PackedFloat32Array, number: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(HEADER + samples.size() / 2)
	out.encode_u16(0, number)
	out.encode_s16(2, track.level)
	out.encode_u8(4, track.step)
	for i in samples.size():
		var difference := clampi(int(samples[i] * LOUDEST), -LOUDEST - 1, LOUDEST) - track.level
		var size := STEPS[track.step]
		var code := 0
		if difference < 0:
			code = 8
			difference = -difference
		if difference >= size:
			code |= 4
			difference -= size
		if difference >= size >> 1:
			code |= 2
			difference -= size >> 1
		if difference >= size >> 2:
			code |= 1
		track.follow(code)
		out[HEADER + i / 2] |= code if i % 2 == 0 else code << 4
	return out


static func number_of(packet: PackedByteArray) -> int:
	return packet.decode_u16(0)


static func samples_in(packet: PackedByteArray) -> int:
	return maxi(packet.size() - HEADER, 0) * 2


static func decode(packet: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(samples_in(packet))
	if out.is_empty():
		return out
	var track := Track.new()
	track.level = packet.decode_s16(2)
	track.step = clampi(packet.decode_u8(4), 0, LAST_STEP)
	for i in out.size():
		var both := packet[HEADER + i / 2]
		track.follow(both & 0x0F if i % 2 == 0 else both >> 4)
		out[i] = float(track.level) / LOUDEST
	return out


## How far number b is after a; negative when before. Numbers start again after 65535.
static func ahead(a: int, b: int) -> int:
	return ((b - a + 0x8000) & 0xFFFF) - 0x8000


static func loudness(samples: PackedFloat32Array) -> float:
	var sum := 0.0
	for sample: float in samples:
		sum += sample * sample
	return sqrt(sum / samples.size()) if not samples.is_empty() else 0.0
