class_name TrackRoad
extends Node3D
## The test track's ground: a loop of about 2 km made from a few numbers, so every run is the same. In this order: a flat
## straight, a wide bend, a hill with bends, a straight with bumps, then braking for a tight corner.

const STEP := 1.0                   ## metres between two points of the loop
const ROAD := 4.5                   ## metres from the middle to the edge
const DIRT := 30.0
## [metres, how far it turns (radians, to the left)]
const PARTS: Array[Array] = [
	[700.0, 0.0], [314.16, PI], [75.0, 0.5], [150.0, -1.0], [75.0, 0.5], [0.0, 0.0], [62.83, PI * 0.5], [120.0, 0.0], [62.83, PI * 0.5],
]
const FILLS := 5                    ## the part that is as long as it takes to come round
const HILL := Vector3(1040.0, 1330.0, 12.0)     ## from, to, how high
const BUMPS := Vector3(1360.0, 1450.0, 0.07)
const BUMP_LENGTH := 5.0

@export var road_paint: Material
@export var dirt_paint: Material
@export var line_paint: Material
@export var post: Mesh

var points := PackedVector3Array()      ## the middle of the road, every STEP metres
var ways := PackedVector3Array()        ## and where it goes there
var length := 0.0


func _ready() -> void:
	_lay()
	add_child(_strip("Road", [-ROAD, ROAD], 1.0, road_paint))
	add_child(_strip("DirtLeft", [ROAD, DIRT], 0.65, dirt_paint))
	add_child(_strip("DirtRight", [-DIRT, -ROAD], 0.65, dirt_paint))
	_dashes()
	_posts()


func at(along: float) -> Vector3:
	var place := fposmod(along, length) / STEP
	var i := int(place)
	return points[i % points.size()].lerp(points[(i + 1) % points.size()], place - i)


func way(along: float) -> Vector3:
	return ways[int(fposmod(along, length) / STEP) % ways.size()]


## 1 / the radius of the bend there.
func bend(along: float) -> float:
	return absf(way(along - 4.0).signed_angle_to(way(along + 4.0), Vector3.UP)) / 8.0


## A transform on the road, looking along it (+Z ahead) and as steep as it is there.
func spot(along: float, up := 0.0) -> Transform3D:
	var ahead := (at(along + 3.0) - at(along - 3.0)).normalized()
	var left := Vector3.UP.cross(ahead).normalized()
	return Transform3D(Basis(left, ahead.cross(left), ahead), at(along) + Vector3.UP * up)


func _lay() -> void:
	var fills := -_walk(0.0).z
	_walk(fills)


## Goes round once. Returns where it ends.
func _walk(filling: float) -> Vector3:
	points.clear()
	ways.clear()
	var place := Vector3.ZERO
	var heading := 0.0
	var gone := 0.0
	for i in PARTS.size():
		var metres: float = PARTS[i][0] if i != FILLS else filling
		var steps := roundi(metres / STEP)
		for step in steps:
			var turn: float = PARTS[i][1] / steps
			heading += turn * 0.5
			var ahead := Vector3(sin(heading), 0.0, cos(heading))
			points.append(place + Vector3.UP * _height(gone))
			ways.append(ahead)
			place += ahead * STEP * (metres / steps)
			heading += turn * 0.5
			gone += STEP
	length = points.size() * STEP
	return Vector3(place.x, 0.0, -place.z) if filling == 0.0 else place


static func _height(along: float) -> float:
	var up := 0.0
	if along > HILL.x and along < HILL.y:
		up += HILL.z * 0.5 * (1.0 - cos((along - HILL.x) / (HILL.y - HILL.x) * TAU))
	if along > BUMPS.x and along < BUMPS.y:
		up += BUMPS.z * 0.5 * (1.0 - cos((along - BUMPS.x) / BUMP_LENGTH * TAU))
	return up


func _strip(called: String, across: Array[float], friction: float, paint: Material) -> StaticBody3D:
	var faces := PackedVector3Array()
	for i in points.size():
		var next := (i + 1) % points.size()
		var side := Vector3.UP.cross(ways[i]).normalized()
		var side_next := Vector3.UP.cross(ways[next]).normalized()
		var a := points[i] + side * across[0]
		var b := points[i] + side * across[1]
		var c := points[next] + side_next * across[0]
		var d := points[next] + side_next * across[1]
		faces.append_array([a, b, c, b, d, c])
	var body := StaticBody3D.new()
	body.name = called
	body.collision_layer = Layers.WORLD
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = friction
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	body.add_child(solid)
	body.add_child(_seen(faces, paint))
	return body


func _dashes() -> void:
	var faces := PackedVector3Array()
	for i in points.size() - 2:
		if i % 9 < 3:
			var side := Vector3.UP.cross(ways[i]).normalized() * 0.08
			var up := Vector3.UP * 0.012
			faces.append_array([points[i] - side + up, points[i] + side + up, points[i + 1] - side + up,
					points[i] + side + up, points[i + 1] + side + up, points[i + 1] - side + up])
	add_child(_seen(faces, line_paint))


func _seen(faces: PackedVector3Array, paint: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in faces:
		tool.set_normal(Vector3.UP)
		tool.add_vertex(corner)
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	mesh.material_override = paint
	return mesh


## Something beside the road, so that one sees how fast it goes past.
func _posts() -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = post
	many.instance_count = points.size() / 10
	for i in many.instance_count:
		var side := Vector3.UP.cross(ways[i * 10]).normalized() * (6.5 if i % 2 == 0 else -6.5)
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, points[i * 10] + side))
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	add_child(shown)
