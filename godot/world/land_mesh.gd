class_name LandMesh
## Turns numbers into surfaces: squares of ground with a skirt that hides the seams, and the road as a ribbon.
## Everything here runs on worker threads.

const CELLS := 32                         ## a square of ground is this many cells each way
const FAR_CELLS := 16                     ## and the biggest, far off, this many

static var _indices := _make_indices(CELLS)
static var _far_indices := _make_indices(FAR_CELLS)


static func ground(land: Land, from: Vector2, size: float, cells := CELLS) -> Array:
	var cell := size / cells
	var patch := land.patch(from - Vector2.ONE * cell, cell, cells + 3)
	var side := cells + 1
	var wide := patch.side
	var heights := patch.heights
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	vertices.resize(side * side + side * 4)
	normals.resize(vertices.size())
	colours.resize(vertices.size())
	for row in side:
		for column in side:
			var i := (row + 1) * wide + column + 1
			var normal := Vector3(heights[i - 1] - heights[i + 1], 2.0 * cell, heights[i - wide] - heights[i + wide]).normalized()
			var at := row * side + column
			vertices[at] = Vector3(column * cell, heights[i], row * cell)
			normals[at] = normal
			colours[at] = land.colour(patch.from.x + (column + 1) * cell, patch.from.y + (row + 1) * cell, normal.y, patch.away[i])
	var skirt := side * side
	for edge in 4:
		for k in side:
			var top: int = [k, side * (side - 1) + k, k * side, k * side + side - 1][edge]
			vertices[skirt] = vertices[top] - Vector3(0.0, cell * 1.5 + 0.5, 0.0)
			normals[skirt] = normals[top]
			colours[skirt] = colours[top]
			skirt += 1
	return _surface(vertices, normals, colours, PackedVector2Array(), _indices if cells == CELLS else _far_indices)


## The ground's heights for a HeightMapShape3D: the same corners as the finest square.
static func solid_heights(patch: Land.Patch, scale: float) -> PackedFloat32Array:
	var side := CELLS + 1
	var out := PackedFloat32Array()
	out.resize(side * side)
	for row in side:
		for column in side:
			out[row * side + column] = patch.heights[(row + 1) * patch.side + column + 1] / scale
	return out


## The road from one sample to another, in the space of its first sample.
static func ribbon(land: Land, first: int, last: int) -> Array:
	var road := land.road
	var origin := road.points[first]
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var is_paved := road.paved[first] == 1
	var shape := RoadShape.paved if is_paved else RoadShape.dirt
	var width := shape.out.size()
	for i in range(first, last + 1):
		var point := road.points[i]
		var heading := road.headings[i]
		var right := Vector3(cos(heading), 0.0, -sin(heading))
		var up := (right.cross(road.points[mini(i + 1, road.points.size() - 1)] - road.points[maxi(i - 1, 0)])).normalized()
		# (a ribbon ends on the first sample of the next one, which may be the other kind)
		var rutted := 0.0 if is_paved or road.paved[i] == 1 else RoadShape.rutted(road, i)
		for k in width:
			var out := shape.out[k]
			var place := point + right * out + Vector3.UP * shape.height(k, rutted)
			vertices.append(place - origin)
			normals.append((up - right * shape.slope[k] * rutted).normalized())
			colours.append(land.colour(place.x, place.z, 1.0, absf(out)))
			uvs.append(Vector2(lerpf(out, shape.known_as[k], rutted), i * Road.STEP))
		if i < last:
			var at := (i - first) * width
			for k in width - 1:
				indices.append_array([at + k, at + width + k, at + k + 1, at + k + 1, at + width + k, at + width + k + 1])
	return _surface(vertices, normals, colours, uvs, indices)


static func mesh_of(surface: Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, material)
	return mesh


## The triangles of a surface, for a ConcavePolygonShape3D.
static func faces_of(surface: Array) -> PackedVector3Array:
	var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
	var out := PackedVector3Array()
	for i: int in surface[Mesh.ARRAY_INDEX] as PackedInt32Array:
		out.append(vertices[i])
	return out


static func _surface(vertices: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray, uvs: PackedVector2Array,
		indices: PackedInt32Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = vertices
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colours
	if not uvs.is_empty():
		out[Mesh.ARRAY_TEX_UV] = uvs
	out[Mesh.ARRAY_INDEX] = indices
	return out


static func _make_indices(cells: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var side := cells + 1
	for row in cells:
		for column in cells:
			var a := row * side + column
			out.append_array([a, a + 1, a + side, a + 1, a + side + 1, a + side])
	var skirt := side * side
	for edge in 4:
		for k in cells:
			var step: int = [1, 1, side, side][edge]
			var a: int = [0, side * (side - 1), 0, side - 1][edge] + k * step
			var b := a + step
			var c := skirt + edge * side + k
			if edge == 0 or edge == 3:
				out.append_array([a, c, b, b, c, c + 1])
			else:
				out.append_array([a, b, c, b, c + 1, c])
	return out
