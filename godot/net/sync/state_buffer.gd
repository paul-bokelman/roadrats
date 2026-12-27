class_name StateBuffer
extends RefCounted
## The last states that arrived of one thing, with the time each was sent, and what it looked like in between.
## Packets may come late, twice or never: one that isn't newer than the newest is ignored.

const KEEP := 16

var snap_distance := 3.0       ## positions further apart than this jump
var longest_gap := 0.08        ## after a rest, the first move takes this long, not as long as the rest did

var _times := PackedFloat64Array()
var _states: Array[Array] = []


## Returns false when it was too old to use.
func push(time: float, state: Array) -> bool:
	if not _times.is_empty() and time <= _times[-1]:
		return false
	_times.append(time)
	_states.append(state)
	if _times.size() > KEEP:
		_times.remove_at(0)
		_states.pop_front()
	return true


func clear() -> void:
	_times.clear()
	_states.clear()


func is_empty() -> bool:
	return _times.is_empty()


## Whether nothing changes any more after this time.
func is_settled(time: float) -> bool:
	return _times.is_empty() or time >= _times[-1]


## What it looked like at this time. Before the first state: the first; after the last: the last.
func at(time: float) -> Array:
	var next := 0
	while next < _times.size() and _times[next] <= time:
		next += 1
	if next == _times.size():
		return _states[-1]
	if next == 0:
		return _states[0]
	var from_time := maxf(_times[next - 1], _times[next] - longest_gap)
	return blend(_states[next - 1], _states[next], clampf((time - from_time) / (_times[next] - from_time), 0.0, 1.0))


func blend(a: Array, b: Array, amount: float) -> Array:
	if a.size() != b.size():
		return b
	var out: Array = []
	for i in a.size():
		out.append(_blend_one(a[i], b[i], amount))
	return out


func _blend_one(a: Variant, b: Variant, amount: float) -> Variant:
	if typeof(a) != typeof(b):
		return b
	match typeof(a):
		TYPE_FLOAT:
			return lerpf(a, b, amount)
		TYPE_VECTOR2:
			return (a as Vector2).lerp(b, amount)
		TYPE_VECTOR3:
			var from: Vector3 = a
			return b if from.distance_to(b) > snap_distance else from.lerp(b, amount)
		TYPE_QUATERNION:
			return (a as Quaternion).slerp(b, amount)
	return a if amount < 1.0 else b
