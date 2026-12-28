class_name RoadBed
extends Node3D
## The road's surface: ribbons laid once, all along it, seen and solid. Where the road is rough the ribbon is finer and has
## the roughness in it; its grip is the friction of the body a piece belongs to. It leaves a gap at the ravine, with a plain
## deck over it where the real bridge will be.

const T: WorldTuning = preload("res://world/world_tuning.tres")
const PIECE := 120                        ## samples in one ribbon
const FINE := 4                           ## rows to a sample where the road is rough: half a metre apart

var land: Land
var _pieces: Array[Vector3i] = []         ## from, to, rows to a sample
var _surfaces: Array[Array] = []


func build() -> void:
	var road := land.road
	var gap := road.slot(&"ravine")
	var cuts: Dictionary[int, bool] = {}
	for trouble: RoadTrouble in road.troubles():
		cuts[roundi(trouble.from / Road.STEP)] = true
		cuts[roundi(trouble.to / Road.STEP)] = true
	var from := 0
	for i in range(1, road.points.size()):
		if i <= from:
			continue
		var gap_begins := i == ceili(gap.from / Road.STEP)
		var fine := FINE if road.trouble_at((from + 0.5) * Road.STEP) != null else 1
		if i - from == PIECE / fine or i == road.points.size() - 1 or road.paved[i] != road.paved[from] or gap_begins or cuts.has(i):
			_pieces.append(Vector3i(from, i, fine))
			from = floori(gap.to / Road.STEP) if gap_begins else i
	_surfaces.resize(_pieces.size())
	var job := WorkerThreadPool.add_group_task(_make, _pieces.size(), -1, true, "road")
	WorkerThreadPool.wait_for_group_task_completion(job)
	var bodies: Dictionary[float, StaticBody3D] = {}
	for i in _pieces.size():
		var origin := road.points[_pieces[i].x]
		var is_paved := road.paved[_pieces[i].x] == 1
		var node := MeshInstance3D.new()
		node.mesh = LandMesh.mesh_of(_surfaces[i], WorldMaterials.PAVED if is_paved else WorldMaterials.DIRT)
		node.position = origin
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		var trouble := road.trouble_at((_pieces[i].x + 0.5) * Road.STEP)
		var grip := T.grip_tar if is_paved else T.grip_dirt
		if trouble != null and trouble.kind == &"loose_climb":
			grip = T.grip_loose
		elif trouble != null and trouble.kind == &"sand":
			grip = T.grip_sand
		if not bodies.has(grip):
			bodies[grip] = _body("Solid%d" % bodies.size(), grip)
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(LandMesh.faces_of(_surfaces[i]))
		var solid := CollisionShape3D.new()
		solid.shape = shape
		solid.position = origin
		bodies[grip].add_child(solid)
	_surfaces.clear()
	for trouble: RoadTrouble in road.troubles():
		if not trouble.rocks.is_empty():
			_lay_rocks(trouble, _body("Rocks", T.grip_tar))


func _make(index: int) -> void:
	_surfaces[index] = LandMesh.ribbon(land, _pieces[index].x, _pieces[index].y, _pieces[index].z)


func _body(called: String, grip: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = called
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = grip
	add_child(body)
	return body


# --- Rocks fallen on the road: chunky, crooked, solid ---

const CORNERS: Array[Vector3] = [Vector3(0, 1, 1.618), Vector3(0, -1, 1.618), Vector3(0, 1, -1.618), Vector3(0, -1, -1.618),
		Vector3(1, 1.618, 0), Vector3(-1, 1.618, 0), Vector3(1, -1.618, 0), Vector3(-1, -1.618, 0),
		Vector3(1.618, 0, 1), Vector3(-1.618, 0, 1), Vector3(1.618, 0, -1), Vector3(-1.618, 0, -1)]
const FACES: Array[int] = [0, 1, 8, 0, 8, 4, 0, 4, 5, 0, 5, 9, 0, 9, 1, 1, 6, 8, 8, 6, 10, 8, 10, 4, 4, 10, 2, 4, 2, 5, 5, 2, 11, 5, 11, 9,
		9, 11, 7, 9, 7, 1, 1, 7, 6, 3, 6, 7, 3, 10, 6, 3, 2, 10, 3, 11, 2, 3, 7, 11]

func _lay_rocks(trouble: RoadTrouble, body: StaticBody3D) -> void:
	var road := land.road
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([road.seed_, "rocks", trouble.from])
	var origin := road.at(trouble.from).origin
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for rock: Vector3 in trouble.rocks:
		var on := road.at(rock.y)
		var middle := on * Vector3(rock.x, rock.z * 0.22, 0.0)
		var turn := Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, dice.randf_range(-0.3, 0.3))
		var corners := PackedVector3Array()
		for corner: Vector3 in CORNERS:
			corners.append(turn * (corner / 1.902 * rock.z * Vector3(dice.randf_range(0.8, 1.25), dice.randf_range(0.6, 0.95), dice.randf_range(0.8, 1.25))))
		var shade := land.rock_colour(middle.x, middle.y + dice.randf_range(0.0, 15.0), middle.z).lerp(Palette.ROCK_RED, 0.45)
		for face in range(0, FACES.size(), 3):
			var a := corners[FACES[face]]
			var b := corners[FACES[face + 1]]
			var c := corners[FACES[face + 2]]
			var normal := (c - a).cross(b - a).normalized()
			if normal.dot(a + b + c) < 0.0:
				normal = -normal
				var swap := b
				b = c
				c = swap
			for corner: Vector3 in [a, b, c]:
				vertices.append(middle + corner - origin)
				normals.append(normal)
				colours.append(shade)
		var hull := ConvexPolygonShape3D.new()
		hull.points = corners
		var solid := CollisionShape3D.new()
		solid.shape = hull
		solid.position = middle
		body.add_child(solid)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = vertices
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_COLOR] = colours
	var node := MeshInstance3D.new()
	node.mesh = LandMesh.mesh_of(surface, WorldMaterials.ROCK)
	node.position = origin
	add_child(node)
