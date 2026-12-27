class_name Scenery
extends Node3D
## Shows what stands beside the road, a square of land at a time and each woven into one mesh, and makes it solid round
## whatever is followed.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const CELL := SceneryPlan.CELL
const WIRE_PARTS := 8
const SAG := 1.3

var plan: SceneryPlan
var _shown: Dictionary[Vector2i, Node3D] = {}              ## rocks
var _shown_things: Dictionary[Vector2i, Node3D] = {}
var _solid: Dictionary[Vector2i, StaticBody3D] = {}
var _jobs: Dictionary[Vector3i, int] = {}                  ## by (cell x, cell y, 0 rocks or 1 things)
var _made: Dictionary[Vector3i, Array] = {}                ## surfaces: only the main thread may make meshes of them
var _lock := Mutex.new()


func _exit_tree() -> void:
	for job: int in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()


## The buttes and mesas: always there, few enough.
func build_giants() -> void:
	var body := _body()
	body.name = "Giants"
	add_child(body)
	for kind: StringName in SceneryPlan.GIANTS:
		var places: Array[Transform3D] = []
		for thing: SceneryPlan.Thing in plan.giants:
			if thing.kind == kind:
				places.append(thing.place)
				_add_shapes(body, thing)
		if places.is_empty():
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = SceneryModels.of(kind).mesh
		many.instance_count = places.size()
		for i in places.size():
			many.set_instance_transform(i, places[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = WorldMaterials.ROCK
		add_child(node)


func look_from(eye: Vector3, at_once := false) -> void:
	var cells := plan.cells.keys()
	for cell: Vector2i in cells:
		var away := _away(cell, eye)
		_want(cell, 0, _shown, away, T.rocks_sight)
		_want(cell, 1, _shown_things, away, T.things_sight)
	if at_once:
		for job: Vector3i in _jobs.keys():
			_take(job)


## Shows one square that is ready: one a frame, so that no frame is long.
func show_next() -> void:
	for job: Vector3i in _jobs:
		if WorkerThreadPool.is_task_completed(_jobs[job]):
			_take(job)
			return


func surround(places: PackedVector3Array, reach: float) -> void:
	for cell: Vector2i in plan.cells:
		var near := false
		var kept := false
		for place: Vector3 in places:
			var away := _away(cell, place)
			near = near or away < reach
			kept = kept or away < reach * 1.6
		if near and not _solid.has(cell):
			var body := _body()
			for thing: SceneryPlan.Thing in plan.cells[cell]:
				_add_shapes(body, thing)
			add_child(body)
			_solid[cell] = body
		elif not kept and _solid.has(cell):
			_solid[cell].queue_free()
			_solid.erase(cell)


func squares() -> int:
	return _shown.size() + _shown_things.size()


func _want(cell: Vector2i, what: int, shown: Dictionary[Vector2i, Node3D], away: float, sight: float) -> void:
	var job := Vector3i(cell.x, cell.y, what)
	if away < sight and not shown.has(cell) and not _jobs.has(job):
		_jobs[job] = WorkerThreadPool.add_task(_make.bind(job), false, "scenery")
	elif away > sight * 1.15 and shown.has(cell):
		if shown[cell] != null:
			shown[cell].queue_free()
		shown.erase(cell)


func _take(job: Vector3i) -> void:
	WorkerThreadPool.wait_for_task_completion(_jobs[job])
	_jobs.erase(job)
	_lock.lock()
	var surfaces: Array = _made[job]
	_made.erase(job)
	_lock.unlock()
	var node: MeshInstance3D = null
	if surfaces[0] != null or surfaces[1] != null:
		var mesh := ArrayMesh.new()
		var materials: Array[Material] = [WorldMaterials.ROCK if job.z == 0 else WorldMaterials.THINGS, WorldMaterials.WIRE]
		for k in 2:
			if surfaces[k] != null:
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[k])
				mesh.surface_set_material(mesh.get_surface_count() - 1, materials[k])
		node = MeshInstance3D.new()
		node.mesh = mesh
		node.position = _corner(job)
		add_child(node)
	(_shown if job.z == 0 else _shown_things)[Vector2i(job.x, job.y)] = node


func _make(job: Vector3i) -> void:
	var origin := Transform3D(Basis.IDENTITY, -_corner(job))
	var cell := Vector2i(job.x, job.y)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	for thing: SceneryPlan.Thing in plan.cells.get(cell, []):
		var model := SceneryModels.of(thing.kind)
		if model.is_rock == (job.z == 0):
			vertices.append_array(origin * thing.place * model.vertices)
			normals.append_array(Transform3D(thing.place.basis.orthonormalized(), Vector3.ZERO) * model.normals)
			colours.append_array(model.colours)
			uvs.append_array(model.uvs)
	var surfaces: Array = [null, null]
	if not vertices.is_empty():
		surfaces[0] = SceneryModels.surface_of(vertices, normals, colours, uvs)
	if job.z == 1 and plan.wires.has(cell):
		surfaces[1] = _wires(plan.wires[cell], _corner(job))
	_lock.lock()
	_made[job] = surfaces
	_lock.unlock()


## Three-sided strings that hang between their ends. The material gives them their width, along the normals.
static func _wires(spans: Array, corner: Vector3) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for span: PackedVector3Array in spans:
		var side := (span[1] - span[0]).cross(Vector3.UP).normalized()
		var around: Array[Vector3] = [Vector3.UP, (side * 0.87 - Vector3.UP * 0.5), (-side * 0.87 - Vector3.UP * 0.5)]
		var sag := SAG * pow(span[0].distance_to(span[1]) / SceneryPlan.POLES_APART, 2.0)
		for part in WIRE_PARTS + 1:
			var share := float(part) / WIRE_PARTS
			var place := span[0].lerp(span[1], share) - Vector3.UP * sag * 4.0 * share * (1.0 - share) - corner
			for k in 3:
				vertices.append(place)
				normals.append(around[k])
			if part < WIRE_PARTS:
				var at := vertices.size() - 3
				for k in 3:
					var next := (k + 1) % 3
					indices.append_array([at + k, at + 3 + k, at + next, at + next, at + 3 + k, at + 3 + next])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vertices
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_INDEX] = indices
	return out


func _corner(job: Vector3i) -> Vector3:
	return Vector3(job.x * CELL, 0.0, job.y * CELL)


static func _away(cell: Vector2i, place: Vector3) -> float:
	var low := Vector2(cell) * CELL
	return Vector2(maxf(maxf(low.x - place.x, place.x - low.x - CELL), 0.0), maxf(maxf(low.y - place.z, place.z - low.y - CELL), 0.0)).length()


static func _body() -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	return body


static func _add_shapes(body: StaticBody3D, thing: SceneryPlan.Thing) -> void:
	var model := SceneryModels.of(thing.kind)
	for i in model.shapes.size():
		var solid := CollisionShape3D.new()
		solid.shape = model.shapes[i]
		solid.transform = thing.place * model.places[i]
		body.add_child(solid)
