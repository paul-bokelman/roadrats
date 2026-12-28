class_name Scenery
extends Node3D
## Shows what stands beside the road, a square of land at a time and each woven into one mesh, and makes it solid round
## whatever is followed.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const S: SceneryTuning = preload("res://world/scenery_tuning.tres")
const CELL := SceneryPlan.CELL
const WIRE_PARTS := 8
const SAG := 1.3

var plan: SceneryPlan
var _shown: Array[Dictionary] = [{}, {}, {}]               ## by tier (rock, things, small): the mesh of each square, or null
var _solid: Dictionary[Vector2i, StaticBody3D] = {}
var _jobs: Dictionary[Vector3i, int] = {}                  ## by (cell x, cell y, tier)
var _made: Dictionary[Vector3i, Dictionary] = {}           ## surface by material: only the main thread may make meshes of them
var _lock := Mutex.new()


func _exit_tree() -> void:
	for job: int in _jobs.values():
		WorkerThreadPool.wait_for_task_completion(job)
	_jobs.clear()


## The buttes, the mesas and the landmarks: always there, few enough.
func build_giants() -> void:
	var body := _body()
	body.name = "Giants"
	add_child(body)
	for kind: StringName in SceneryModels.GIANTS:
		var places: Array[Transform3D] = []
		for thing: SceneryPlan.Placed in plan.giants:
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
		add_child(node)


func look_from(eye: Vector3, at_once := false) -> void:
	var cells := plan.cells.keys()
	for cell: Vector2i in cells:
		var away := _away(cell, eye)
		_want(cell, 0, away, T.rocks_sight)
		_want(cell, 1, away, T.things_sight)
		_want(cell, 2, away, S.small_sight)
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
			for thing: SceneryPlan.Placed in plan.cells[cell]:
				_add_shapes(body, thing)
			add_child(body)
			_solid[cell] = body
		elif not kept and _solid.has(cell):
			_solid[cell].queue_free()
			_solid.erase(cell)


func squares() -> int:
	return _shown[0].size() + _shown[1].size() + _shown[2].size()


func _want(cell: Vector2i, what: int, away: float, sight: float) -> void:
	var job := Vector3i(cell.x, cell.y, what)
	var shown := _shown[what]
	if away < sight and not shown.has(cell) and not _jobs.has(job):
		_jobs[job] = WorkerThreadPool.add_task(_make.bind(job), false, "scenery")
	elif away > sight * 1.15 and shown.has(cell):
		if shown[cell] != null:
			(shown[cell] as Node3D).queue_free()
		shown.erase(cell)


func _take(job: Vector3i) -> void:
	WorkerThreadPool.wait_for_task_completion(_jobs[job])
	_jobs.erase(job)
	_lock.lock()
	var surfaces: Dictionary = _made[job]
	_made.erase(job)
	_lock.unlock()
	var node: MeshInstance3D = null
	if not surfaces.is_empty():
		var mesh := ArrayMesh.new()
		for material: Material in surfaces:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surfaces[material])
			mesh.surface_set_material(mesh.get_surface_count() - 1, material)
		node = MeshInstance3D.new()
		node.mesh = mesh
		node.position = _corner(job)
		if job.z == 2:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_shown[job.z][Vector2i(job.x, job.y)] = node


func _make(job: Vector3i) -> void:
	var origin := Transform3D(Basis.IDENTITY, -_corner(job))
	var cell := Vector2i(job.x, job.y)
	var woven: Dictionary[Material, SceneryModels.Part] = {}
	for thing: SceneryPlan.Placed in plan.cells.get(cell, []):
		var model := SceneryModels.of(thing.kind)
		if model != null and model.tier == job.z:
			for part: SceneryModels.Part in model.parts:
				if not woven.has(part.material):
					woven[part.material] = SceneryModels.Part.new()
				woven[part.material].add(part, origin * _on_ground(thing.place), thing.tint)
	var surfaces: Dictionary[Material, Array] = {}
	for material: Material in woven:
		surfaces[material] = woven[material].surface()
	if job.z == 1 and plan.wires.has(cell):
		surfaces[WorldMaterials.WIRE] = _wires(plan.wires[cell], _corner(job))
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
		var sag := SAG * span[0].distance_to(span[1]) / S.poles_apart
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


## Small soft things come without a height (the plan would take seconds to ask for them all): here, in a thread.
func _on_ground(place: Transform3D) -> Transform3D:
	if is_nan(place.origin.y):
		place.origin.y = plan.land.patch(Vector2(place.origin.x, place.origin.z), 0.5, 2).heights[0] - SceneryPlan.ON_GROUND * place.basis.y.length()
	return place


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


static func _add_shapes(body: StaticBody3D, thing: SceneryPlan.Placed) -> void:
	var model := SceneryModels.of(thing.kind)
	for i in model.shapes.size():
		var solid := CollisionShape3D.new()
		solid.shape = model.shapes[i]
		solid.transform = thing.place * model.places[i]
		body.add_child(solid)
