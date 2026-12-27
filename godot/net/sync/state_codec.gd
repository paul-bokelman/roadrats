class_name StateCodec
## Packs a net_state() array into few bytes: a position takes 13, a rotation 7, a number 2 to 9, a yes/no 1.
## A state is one byte for its length, then a tag and the value for each entry.

enum Tag { FALSE, TRUE, SMALL_INT, INT, FLOAT, VECTOR2, VECTOR3, QUATERNION, OTHER }

const QUAT_BITS := 15
const QUAT_MAX := (1 << QUAT_BITS) - 1


static func encode(state: Array) -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u8(state.size())
	for value: Variant in state:
		match typeof(value):
			TYPE_BOOL:
				out.put_u8(Tag.TRUE if value else Tag.FALSE)
			TYPE_INT:
				var whole: int = value
				if whole >= -128 and whole <= 127:
					out.put_u8(Tag.SMALL_INT)
					out.put_8(whole)
				else:
					out.put_u8(Tag.INT)
					out.put_64(whole)
			TYPE_FLOAT:
				out.put_u8(Tag.FLOAT)
				out.put_float(value)
			TYPE_VECTOR2:
				var flat: Vector2 = value
				out.put_u8(Tag.VECTOR2)
				out.put_float(flat.x)
				out.put_float(flat.y)
			TYPE_VECTOR3:
				var point: Vector3 = value
				out.put_u8(Tag.VECTOR3)
				out.put_float(point.x)
				out.put_float(point.y)
				out.put_float(point.z)
			TYPE_QUATERNION:
				out.put_u8(Tag.QUATERNION)
				_put_quaternion(out, value)
			_:
				var bytes := var_to_bytes(value)
				out.put_u8(Tag.OTHER)
				out.put_u16(bytes.size())
				out.put_data(bytes)
	return out.data_array


static func decode(bytes: PackedByteArray) -> Array:
	var from := StreamPeerBuffer.new()
	from.data_array = bytes
	var state: Array = []
	if bytes.is_empty():
		return state
	for i in from.get_u8():
		if from.get_available_bytes() < 1:
			break
		match from.get_u8():
			Tag.FALSE:
				state.append(false)
			Tag.TRUE:
				state.append(true)
			Tag.SMALL_INT:
				state.append(from.get_8())
			Tag.INT:
				state.append(from.get_64())
			Tag.FLOAT:
				state.append(from.get_float())
			Tag.VECTOR2:
				state.append(Vector2(from.get_float(), from.get_float()))
			Tag.VECTOR3:
				state.append(Vector3(from.get_float(), from.get_float(), from.get_float()))
			Tag.QUATERNION:
				state.append(_get_quaternion(from))
			_:
				var size := mini(from.get_u16(), from.get_available_bytes())
				state.append(bytes_to_var(from.get_data(size)[1]))
	return state


## A rotation's four numbers have length 1 together, so the largest is left out and worked out again: 6 bytes.
static func _put_quaternion(out: StreamPeerBuffer, value: Quaternion) -> void:
	var turn := value.normalized() if value.length_squared() > 0.0 else Quaternion.IDENTITY
	var q := Vector4(turn.x, turn.y, turn.z, turn.w)
	var largest := 0
	for i in 4:
		if absf(q[i]) > absf(q[largest]):
			largest = i
	var packed := largest
	for i in 4:
		if i != largest:
			var part := q[i] * signf(q[largest]) * sqrt(0.5) + 0.5      # 0 to 1
			packed = (packed << QUAT_BITS) | clampi(roundi(part * QUAT_MAX), 0, QUAT_MAX)
	out.put_u16(packed >> 32)
	out.put_u32(packed & 0xFFFFFFFF)


static func _get_quaternion(from: StreamPeerBuffer) -> Quaternion:
	var packed := from.get_u16() << 32
	packed |= from.get_u32()
	var largest := (packed >> (QUAT_BITS * 3)) & 3
	var q := Vector4.ZERO
	var left := 1.0
	for i: int in [3, 2, 1, 0]:
		if i != largest:
			q[i] = (float(packed & QUAT_MAX) / QUAT_MAX - 0.5) / sqrt(0.5)
			left -= q[i] * q[i]
			packed >>= QUAT_BITS
	q[largest] = sqrt(maxf(left, 0.0))
	return Quaternion(q.x, q.y, q.z, q.w).normalized()
