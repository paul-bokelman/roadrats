class_name Grazers
extends Node3D
## A few cattle that graze far from the road, before the stretch where the herd comes. The seed puts them there, on every
## machine by itself; each is one pose that is held, so nothing here runs. They are only to be seen: nothing touches them.

const FAR: PackedScene = preload("res://events/look/cow_far.glb")
const MANY := 9
const TRIES := 48
const ALONG := Vector2(-330.0, -120.0)      ## metres along the road from the herd's place
const BESIDE := Vector2(15.0, 48.0)         ## metres from the road's middle: nearer than the scenery's far plants, or they are specks
const LEVEL := 0.5                          ## metres that the ground may differ 3 m away: none stands on a cliff
const CLEAR := 55.0                         ## metres from a stop's or a find's middle
const APART := 6.0                          ## and from each other
const POSES: Array[StringName] = [&"graze", &"graze", &"stand", &"graze", &"alarm"]


func setup(desert: Desert, metres: float) -> void:
	name = "Grazers"
	var road := desert.road
	var dice := RandomNumberGenerator.new()
	dice.seed = road.seed_ * 31 + 7
	var taken: Array[Vector3] = []
	for id: StringName in [&"start", &"stop_1", &"stop_2", &"stop_3", &"buyer"]:
		var slot := road.slot(id)
		if slot != null:
			taken.append(slot.place.origin)
	for find: RoadSlot in road.finds():
		taken.append(find.place.origin)
	var stand: Array[Vector3] = []
	var put := 0
	for i in TRIES:
		var along := clampf(metres + dice.randf_range(ALONG.x, ALONG.y), 0.0, road.length)
		var out := dice.randf_range(BESIDE.x, BESIDE.y) * (1.0 if dice.randf() < 0.5 else -1.0)
		var turn := dice.randf_range(0.0, TAU)
		var size := dice.randf_range(0.94, 1.08)
		if put >= MANY:
			break
		var there := road.at(along)
		var at := there.origin + there.basis.x * out
		at.y = desert.height(at.x, at.z)
		if _is_fit(desert, at, taken, stand):
			stand.append(at)
			_stand(at, turn, size, put)
			put += 1


## Level ground, off the road, clear of every place and of the others.
func _is_fit(desert: Desert, at: Vector3, taken: Array[Vector3], others: Array[Vector3]) -> bool:
	if desert.road.distance(at) < BESIDE.x - 3.0:
		return false
	for step: Vector2 in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
		if absf(desert.height(at.x + step.x, at.z + step.y) - at.y) > LEVEL:
			return false
	for place: Vector3 in taken:
		if place.distance_squared_to(at) < CLEAR * CLEAR:
			return false
	for other: Vector3 in others:
		if other.distance_squared_to(at) < APART * APART:
			return false
	return true


func _stand(at: Vector3, turn: float, size: float, number: int) -> void:
	var cow := FAR.instantiate() as Node3D
	add_child(cow)
	cow.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	var player := cow.get_node("AnimationPlayer") as AnimationPlayer
	player.play(POSES[number % POSES.size()])
	player.advance(0.0)
	player.pause()
	for mesh: MeshInstance3D in cow.find_children("*", "MeshInstance3D"):
		mesh.visibility_range_end = StampedeLook.SEEN
		mesh.custom_aabb = StampedeLook.BOX
		StampedeLook.wear(mesh, number * 3 + 1)
