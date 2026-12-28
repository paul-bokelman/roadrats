class_name TrackRough
extends StaticBody3D
## Rough ground beside the test track, to try the truck on: a straight strip of 300 m that begins at this node and goes
## along its +Z. In this order: washboard, ruts, a field of rocks, a washout, a jump. The same every time. Washboard, ruts and
## washout have the shapes and sizes of the real road's at their worst (world/road.gd): change them when those change. `soft` (metres
## along it) is where its sand is soft: TestTrack hands softness() to the wheels.

const LONG := 300.0
const HALF := 6.0                    ## metres from its middle to its edge
const ALONG := 0.3                   ## metres between two rows of its ground
const ACROSS := 0.5
const UP := 0.5                      ## what it lies on, so that it can have dips
const WASHBOARD := Vector2(20, 70)
const RUTS := Vector2(85, 135)
const ROCKS := Vector2(150, 210)
const WASHOUT := Vector2(225, 231)
const JUMP := Vector2(250, 258)
const SOFT := Vector2(264, 284)
const GAP := 1.8                     ## how wide its washout is: the road's are 1.2 to 2.5

@export var paint: Material


func _ready() -> void:
	collision_layer = Layers.WORLD
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.7
	var rows := int(LONG / ALONG) + 1
	var columns := int(HALF * 2.0 / ACROSS) + 1
	var points := PackedVector3Array()
	for row in rows:
		for column in columns:
			var x := -HALF + column * ACROSS
			points.append(Vector3(x, height(x, row * ALONG), row * ALONG))
	var faces := PackedVector3Array()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in rows - 1:
		for column in columns - 1:
			var a := points[row * columns + column]
			var b := points[row * columns + column + 1]
			var c := points[(row + 1) * columns + column]
			var d := points[(row + 1) * columns + column + 1]
			for corner: Vector3 in [a, b, c, b, d, c]:
				faces.append(corner)
				tool.set_color(Color(0.52, 0.36, 0.22).lerp(Color(0.3, 0.2, 0.14), clampf((UP - corner.y) * 3.0 + 0.3, 0.0, 1.0)))
				tool.add_vertex(corner)
	tool.generate_normals()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	add_child(solid)
	var seen := MeshInstance3D.new()
	seen.mesh = tool.commit()
	var sand := StandardMaterial3D.new()
	sand.vertex_color_use_as_albedo = true
	sand.roughness = 1.0
	seen.material_override = sand
	add_child(seen)


## The middle of it, so far along, in the world.
func spot(along: float, up := 0.02) -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, height(0.0, along) + up, along))


## 0 firm to 1 axle-deep, at a place in the world.
func softness(at: Vector3) -> float:
	var here := global_transform.affine_inverse() * at
	if absf(here.x) > HALF or here.z < SOFT.x or here.z > SOFT.y:
		return 0.0
	return smoothstep(SOFT.x, SOFT.x + 6.0, here.z) * (1.0 - smoothstep(SOFT.y - 4.0, SOFT.y, here.z))


static func height(x: float, z: float) -> float:
	var up := UP * smoothstep(0.0, 15.0, z) * (1.0 - smoothstep(LONG - 15.0, LONG, z))
	if z > WASHBOARD.x and z < WASHBOARD.y:           # (the road's own, at its worst: world/road.gd)
		up += 0.075 * sin(TAU * (z - WASHBOARD.x) / 1.9 + 0.5 * sin(x * 0.9)) * _in(WASHBOARD, z, 6.0)
	if z > RUTS.x and z < RUTS.y:                     # (the road's own, at their worst: two grooves that wander, holes in them)
		var u := z - RUTS.x
		var wander := 0.35 * sin(u * TAU / 23.0)
		for rut: float in [-1.0, 1.0]:
			var off := (x - rut - wander) / 0.45
			var along := fposmod(u + rut * 2.0, 9.0 + 2.5 * rut)
			var hole := smoothstep(0.0, 0.5, along) * (1.0 - smoothstep(1.3, 1.6, along))
			up -= (0.2 + 0.15 * hole) * exp(-off * off) * _in(RUTS, z, 6.0)
	if z > ROCKS.x and z < ROCKS.y:
		up += _rocks(x, z) * _in(ROCKS, z, 3.0)
	if z > WASHOUT.x and z < WASHOUT.y:
		up -= 0.75 * (1.0 - smoothstep(GAP * 0.5 - 0.3, GAP * 0.5 + 0.2, absf(z - (WASHOUT.x + WASHOUT.y) * 0.5)))     # (the road's own ditch)
	if z > JUMP.x and z < JUMP.y:
		up += 0.7 * pow((z - JUMP.x) / (JUMP.y - JUMP.x), 1.5)
	return up


static func _in(part: Vector2, z: float, edge: float) -> float:
	return smoothstep(part.x, part.x + edge, z) * (1.0 - smoothstep(part.y - edge, part.y, z))


## A rock in most squares of a grid, each where and as big as its square's number says.
static func _rocks(x: float, z: float) -> float:
	var up := 0.0
	var cell := Vector2i(floori(x / 2.2), floori(z / 2.2))
	for i in range(-1, 2):
		for j in range(-1, 2):
			var which := cell + Vector2i(i, j)
			var seed := hash(which)
			if seed % 100 < 35:
				continue
			var at := (Vector2(which) + Vector2(0.2 + 0.6 * ((seed >> 8) % 100) / 100.0, 0.2 + 0.6 * ((seed >> 16) % 100) / 100.0)) * 2.2
			var tall := 0.1 + 0.26 * ((seed >> 4) % 100) / 100.0
			var wide := 0.4 + 0.4 * ((seed >> 12) % 100) / 100.0
			up = maxf(up, tall * exp(-Vector2(x, z).distance_squared_to(at) / (wide * wide)))
	return up
