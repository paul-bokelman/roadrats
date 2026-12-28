class_name Grazers
extends Node3D
## A few cattle that graze far from the road, before the stretch where the herd comes. The seed puts them there, on every
## machine by itself, in two or three small groups; each is one pose that is held, so nothing here runs. One is as solid as
## a rock: whoever drives into it has crashed, by the truck's own rules.

const FAR: PackedScene = preload("res://events/look/cow_far.glb")
const MANY := 9
const GROUPS := 3
const TRIES := 60
const ALONG := Vector2(-330.0, -120.0)      ## metres along the road from the herd's place
const BESIDE := Vector2(12.0, 30.0)         ## metres from the road's middle: farther off they are specks from the seat
const SPREAD := 8.0                         ## metres round its group's middle
const LEVEL := 0.5                          ## metres that the ground may differ 3 m away: none stands on a cliff
const CLEAR := 55.0                         ## metres from a stop's or a find's middle
const APART := 3.2                          ## and from each other
const SOLID := Vector3(0.9, 1.4, 2.3)       ## what is solid of one: it stands like a rock, and whoever drives into it has crashed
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
	var middles: Array[Vector3] = []
	for group in GROUPS:
		var there := road.at(clampf(metres + lerpf(ALONG.x, ALONG.y, (group + dice.randf()) / GROUPS), 0.0, road.length))
		middles.append(there.origin + there.basis.x * dice.randf_range(BESIDE.x + SPREAD * 0.5, BESIDE.y - SPREAD * 0.5) * (1.0 if dice.randf() < 0.5 else -1.0))
	var stand: Array[Vector3] = []
	var put := 0
	for i in TRIES:
		var at := middles[i % GROUPS] + Vector3(dice.randf_range(-SPREAD, SPREAD), 0.0, dice.randf_range(-SPREAD, SPREAD))
		var turn := dice.randf_range(0.0, TAU)
		var size := dice.randf_range(0.94, 1.08)
		if put >= MANY:
			break
		at.y = desert.height(at.x, at.z)
		if _is_fit(desert, at, taken, stand):
			stand.append(at)
			_stand(at, turn, size, put)
			put += 1


## Level ground, off the road, clear of every place and of the others.
func _is_fit(desert: Desert, at: Vector3, taken: Array[Vector3], others: Array[Vector3]) -> bool:
	if desert.road.distance(at) < BESIDE.x - 3.0 or desert.surface(at) != &"sand":       # (never on a track)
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
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = SOLID
	shape.shape = box
	shape.position = Vector3.UP * SOLID.y * 0.5
	body.add_child(shape)
	cow.add_child(body)
