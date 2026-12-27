class_name BridgePlan
extends Resource
## Which part of the bridge goes where: made from art/events by tools/make_events.sh. Its middle is the origin, the road at
## height 0, the bridge along Z; whoever comes, comes from -Z. Its planks lie in ROWS; some rows have none.

const SPAN := 32.6
const DIP := 0.055 * SPAN
const ROWS := 96
const FIRST := -16.13                                ## the middle of the first row
const PITCH := -2.0 * FIRST / (ROWS - 1)
const THICK := 0.1                                   ## a plank

@export var parts := PackedStringArray()
@export var bays := PackedInt32Array()               ## -1: belongs to none
@export var places := PackedFloat32Array()           ## three rows of four for each


func size() -> int:
	return parts.size()


func place(i: int) -> Transform3D:
	var p := i * 12
	return Transform3D(Vector3(places[p], places[p + 4], places[p + 8]), Vector3(places[p + 1], places[p + 5], places[p + 9]),
			Vector3(places[p + 2], places[p + 6], places[p + 10]), Vector3(places[p + 3], places[p + 7], places[p + 11]))


## 1 in the middle of it, 0 at its ends: how much a place there hangs.
static func hang(z: float) -> float:
	return clampf(1.0 - pow(2.0 * z / SPAN, 2.0), 0.0, 1.0)


## The underside of the planks there.
static func height(z: float) -> float:
	return -DIP * hang(z)


static func row_z(row: int) -> float:
	return FIRST + row * PITCH


static func row_at(z: float) -> int:
	return roundi((z - FIRST) / PITCH)


## For each row the parts that lie in it. (the door covers three)
func rows() -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	out.resize(ROWS)
	for i in size():
		if parts[i].begins_with("plank"):
			var row := clampi(row_at(place(i).origin.z), 0, ROWS - 1)
			for one: int in ([row - 1, row, row + 1] if parts[i] == "plank_door" else [row]):
				out[one].append(i)
	return out
