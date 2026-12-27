class_name RoadBed
extends Node3D
## The road's surface: ribbons laid once, all along it, seen and solid. It leaves a gap at the ravine, with a plain deck over
## it where the real bridge will be.

const PIECE := 120                        ## samples in one ribbon

var land: Land
var _pieces: Array[Vector2i] = []
var _surfaces: Array[Array] = []


func build() -> void:
	var road := land.road
	var gap := road.slot(&"ravine")
	var from := 0
	for i in range(1, road.points.size()):
		if i <= from:
			continue
		var gap_begins := i == ceili(gap.from / Road.STEP)
		if i - from == PIECE or i == road.points.size() - 1 or road.paved[i] != road.paved[from] or gap_begins:
			_pieces.append(Vector2i(from, i))
			from = floori(gap.to / Road.STEP) if gap_begins else i
	_surfaces.resize(_pieces.size())
	var job := WorkerThreadPool.add_group_task(_make, _pieces.size(), -1, true, "road")
	WorkerThreadPool.wait_for_group_task_completion(job)
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	add_child(body)
	for i in _pieces.size():
		var origin := road.points[_pieces[i].x]
		var node := MeshInstance3D.new()
		node.mesh = LandMesh.mesh_of(_surfaces[i], WorldMaterials.PAVED if road.paved[_pieces[i].x] == 1 else WorldMaterials.DIRT)
		node.position = origin
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(LandMesh.faces_of(_surfaces[i]))
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.position = origin
		body.add_child(solid)
	_surfaces.clear()


func _make(index: int) -> void:
	_surfaces[index] = LandMesh.ribbon(land, _pieces[index].x, _pieces[index].y)
