class_name SolidGround
extends StaticBody3D
## The ground people and trucks stand on: squares of it, only round whatever is followed. It is the same ground as the
## finest that is seen.

const SIZE := LandMesh.CELLS * CELL
const CELL := 2.0
const KEEP := 1.6                         ## a square goes when nothing is within this many times the reach

var land: Land
var reach := 96.0
var _squares: Dictionary[Vector2i, CollisionShape3D] = {}
var _coming: Dictionary[Vector2i, int] = {}
var _made: Dictionary[Vector2i, HeightMapShape3D] = {}
var _lock := Mutex.new()


func _init() -> void:
	collision_layer = Layers.WORLD
	collision_mask = 0


func _exit_tree() -> void:
	for job: int in _coming.values():
		WorkerThreadPool.wait_for_task_completion(job)
	_coming.clear()


## Makes the ground round these places solid, and lets go of what is far from all of them. Directly under each it is solid
## when this returns; the rest follows.
func surround(places: PackedVector3Array) -> void:
	for square: Vector2i in _coming.keys():
		if WorkerThreadPool.is_task_completed(_coming[square]):
			_take(square)
	for place: Vector3 in places:
		var here := _square_at(place)
		var out := ceili(reach / SIZE)
		for x in range(-out, out + 1):
			for y in range(-out, out + 1):
				var square := here + Vector2i(x, y)
				if not _squares.has(square) and not _coming.has(square) and _away(square, place) < reach:
					_coming[square] = WorkerThreadPool.add_task(_make.bind(square), false, "solid ground")
		for x in range(-1, 2):
			for y in range(-1, 2):
				var square := here + Vector2i(x, y)
				if _coming.has(square) and _away(square, place) < 12.0:
					_take(square)
	for square: Vector2i in _squares.keys():
		var wanted := false
		for place: Vector3 in places:
			wanted = wanted or _away(square, place) < reach * KEEP
		if not wanted:
			_squares[square].queue_free()
			_squares.erase(square)


func squares() -> int:
	return _squares.size()


func _square_at(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / SIZE), floori(place.z / SIZE))


func _away(square: Vector2i, place: Vector3) -> float:
	var low := Vector2(square) * SIZE
	return Vector2(maxf(maxf(low.x - place.x, place.x - low.x - SIZE), 0.0), maxf(maxf(low.y - place.z, place.z - low.y - SIZE), 0.0)).length()


func _make(square: Vector2i) -> void:
	var shape := HeightMapShape3D.new()
	shape.map_width = LandMesh.CELLS + 1
	shape.map_depth = LandMesh.CELLS + 1
	shape.map_data = LandMesh.solid_heights(land.patch(Vector2(square) * SIZE - Vector2.ONE * CELL, CELL, LandMesh.CELLS + 3), CELL)
	_lock.lock()
	_made[square] = shape
	_lock.unlock()


func _take(square: Vector2i) -> void:
	WorkerThreadPool.wait_for_task_completion(_coming[square])
	_coming.erase(square)
	_lock.lock()
	var shape := _made[square]
	_made.erase(square)
	_lock.unlock()
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.scale = Vector3.ONE * CELL          # (its numbers are one metre apart, ours two)
	solid.position = Vector3((square.x + 0.5) * SIZE, 0.0, (square.y + 0.5) * SIZE)
	add_child(solid)
	_squares[square] = solid
