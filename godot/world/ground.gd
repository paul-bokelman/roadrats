class_name Ground
extends Node3D
## The ground as it is seen: squares that are finer near the camera. A new set is worked out on other threads and swapped
## in whole, so there is never a hole.

const TOP := 1024.0                       ## the biggest squares
const FINEST := 64.0
const SPLIT := 1.15                       ## a square nearer than this many times its size is cut in four
const MOVED := 20.0                       ## the camera moves this far before anything is thought about

var land: Land
var _shown: Dictionary[Vector3, MeshInstance3D] = {}     ## by (corner x, size, corner z)
var _made: Dictionary[Vector3, Array] = {}                ## surfaces (sand, rock): only the main thread may make meshes of them
var _wanted: Array[Vector3] = []
var _job := -1
var _looked_from := Vector3.INF
var _lock := Mutex.new()


func _exit_tree() -> void:
	_finish_job()


## Called as the camera moves. at_once: waits until it is all there (when a place loads).
func look_from(eye: Vector3, at_once := false) -> void:
	if _job >= 0 and (at_once or WorkerThreadPool.is_group_task_completed(_job)):
		_finish_job()
		_swap()
	if _job >= 0 or (eye.distance_squared_to(_looked_from) < MOVED * MOVED and not at_once):
		return
	_looked_from = eye
	var all: Array[Vector3] = []
	for x in range(-6, 6):
		for z in range(-6, 6):
			_split(Vector3(x * TOP, TOP, z * TOP), eye, all)
	_wanted = []
	for square: Vector3 in all:
		if not _shown.has(square):
			_wanted.append(square)
	for square: Vector3 in _shown.keys():
		if square not in all:
			_wanted.append(square * Vector3(1.0, -1.0, 1.0))   # (a size below zero: it goes)
	var fresh := _wanted.filter(func(square: Vector3) -> bool: return square.y > 0.0)
	if fresh.is_empty():
		return
	# (the physics uses the same threads: while playing, most of them stay free for it)
	_job = WorkerThreadPool.add_group_task(_make.bind(fresh), fresh.size(), -1 if at_once else 2, at_once, "ground")
	if at_once:
		_finish_job()
		_swap()


func squares() -> int:
	return _shown.size()


func _split(square: Vector3, eye: Vector3, out: Array[Vector3]) -> void:
	var size := square.y
	var away := Vector2(maxf(maxf(square.x - eye.x, eye.x - square.x - size), 0.0), maxf(maxf(square.z - eye.z, eye.z - square.z - size), 0.0)).length()
	if size > FINEST and away < size * SPLIT:
		var half := size * 0.5
		for corner: Vector3 in [Vector3(0, 0, 0), Vector3(half, 0, 0), Vector3(0, 0, half), Vector3(half, 0, half)]:
			_split(Vector3(square.x, half, square.z) + corner, eye, out)
	else:
		out.append(square)


func _make(index: int, squares_to_make: Array) -> void:
	var square: Vector3 = squares_to_make[index]
	var surface := LandMesh.ground(land, Vector2(square.x, square.z), square.y, LandMesh.FAR_CELLS if square.y == TOP else LandMesh.CELLS)
	_lock.lock()
	_made[square] = surface
	_lock.unlock()


func _finish_job() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_job)
		_job = -1


func _swap() -> void:
	for square: Vector3 in _wanted:
		if square.y < 0.0:
			var gone := square * Vector3(1.0, -1.0, 1.0)
			_shown[gone].queue_free()
			_shown.erase(gone)
			continue
		var node := MeshInstance3D.new()
		node.mesh = LandMesh.mesh_of(_made[square][0], WorldMaterials.GROUND, _made[square][1], WorldMaterials.ROCK)
		node.position = Vector3(square.x, 0.0, square.z)
		if square.y > 256.0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_shown[square] = node
	_made.clear()
	_wanted.clear()
