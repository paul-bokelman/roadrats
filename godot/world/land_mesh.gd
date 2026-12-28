class_name LandMesh
## Turns numbers into surfaces: squares of ground with a skirt that hides the seams, and the road as a ribbon.
## Everything here runs on worker threads.

const CELLS := 32                         ## a square of ground is this many cells each way
const FAR_CELLS := 16                     ## and the biggest, far off, this many

const STEEP := 1.0                       ## metres up per metre: steeper ground than this is bare rock
const FACE_UP := 0.42                     ## a cliff's face never looks up more than this (look's rock lays dust on what does)

static var _skirt := _make_skirt(CELLS)
static var _far_skirt := _make_skirt(FAR_CELLS)


## Two surfaces: the ground, and (or null) the faces of it too steep for sand, which are bare rock.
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
			colours[at] = land.colour(patch.from.x + (column + 1) * cell, patch.from.y + (row + 1) * cell, normal.y, patch.away[i], patch.out[i], patch.track[i], patch.dune[i], patch.wash[i])
	var skirt := side * side
	for edge in 4:
		for k in side:
			var top: int = [k, side * (side - 1) + k, k * side, k * side + side - 1][edge]
			vertices[skirt] = vertices[top] - Vector3(0.0, cell * 1.5 + 0.5, 0.0)
			normals[skirt] = normals[top]
			colours[skirt] = colours[top]
			skirt += 1
	# which faces are cliff: any that rise more than they are wide
	var sand := PackedInt32Array()
	var rock := PackedInt32Array()
	var steep := STEEP * cell
	var on_cliff := PackedByteArray()
	on_cliff.resize(side * side)
	for row in cells:
		for column in cells:
			var a := row * side + column
			var h00 := vertices[a].y
			var h10 := vertices[a + 1].y
			var h01 := vertices[a + side].y
			var h11 := vertices[a + side + 1].y
			if maxf(h00, maxf(h10, h01)) - minf(h00, minf(h10, h01)) > steep:
				on_cliff[a] = 1
				on_cliff[a + 1] = 1
				on_cliff[a + side] = 1
			if maxf(h11, maxf(h10, h01)) - minf(h11, minf(h10, h01)) > steep:
				on_cliff[a + 1] = 1
				on_cliff[a + side + 1] = 1
				on_cliff[a + side] = 1
	for row in cells:
		for column in cells:
			var a := row * side + column
			var h00 := vertices[a].y
			var h10 := vertices[a + 1].y
			var h01 := vertices[a + side].y
			var h11 := vertices[a + side + 1].y
			if maxf(h00, maxf(h10, h01)) - minf(h00, minf(h10, h01)) > steep:
				rock.append_array([a, a + 1, a + side])
			else:
				sand.append_array([a, a + 1, a + side])
			if maxf(h11, maxf(h10, h01)) - minf(h11, minf(h10, h01)) > steep:
				rock.append_array([a + 1, a + side + 1, a + side])
			else:
				sand.append_array([a + 1, a + side + 1, a + side])
	# the sand that touches a face has the rock's colour at that corner: it runs out into the sand as scree does, and the
	# foot of a cliff is no saw's edge
	for at in side * side:
		if on_cliff[at] == 1:
			var stone := land.rock_colour(from.x + vertices[at].x, vertices[at].y, from.y + vertices[at].z)
			colours[at] = Color(stone.r, stone.g, stone.b, colours[at].a)
	sand.append_array(_skirt if cells == CELLS else _far_skirt)
	if rock.is_empty():
		return [_surface(vertices, normals, colours, PackedVector2Array(), sand), null]
	# the rock has corners of its own: a face is lit as a face from its foot to its lip and wears no dust. With corners
	# shared with the flat ground the dust's edge ran in teeth across every triangle.
	var rock_vertices := PackedVector3Array()
	var rock_normals := PackedVector3Array()
	var rock_colours := PackedColorArray()
	var rock_indices := PackedInt32Array()
	var known := PackedColorArray()
	known.resize(side * side)
	known.fill(Color(0.0, 0.0, 0.0, 0.0))
	for first in range(0, rock.size(), 3):
		var a := vertices[rock[first]]
		var b := vertices[rock[first + 1]]
		var c := vertices[rock[first + 2]]
		var is_face := maxf(a.y, maxf(b.y, c.y)) - minf(a.y, minf(b.y, c.y)) > steep
		var flat := (b - a).cross(c - a).normalized()
		if flat.y < 0.0:
			flat = -flat
		for k in 3:
			var at := rock[first + k]
			var normal := normals[at]
			if is_face:
				if normal.y > FACE_UP:
					var out := Vector2(normal.x, normal.z)
					out = out.normalized() if out.length() > 0.08 else Vector2(flat.x, flat.z).normalized()
					normal = Vector3(out.x * sqrt(1.0 - FACE_UP * FACE_UP), FACE_UP, out.y * sqrt(1.0 - FACE_UP * FACE_UP))
			if known[at].a == 0.0:
				known[at] = land.rock_colour(from.x + vertices[at].x, vertices[at].y, from.y + vertices[at].z)
			rock_indices.append(rock_vertices.size())
			rock_vertices.append(vertices[at])
			rock_normals.append(normal)
			rock_colours.append(known[at])
	return [_surface(vertices, normals, colours, PackedVector2Array(), sand), _surface(rock_vertices, rock_normals, rock_colours, PackedVector2Array(), rock_indices)]


## The ground's heights for a HeightMapShape3D: the same corners as the finest square.
static func solid_heights(patch: Land.Patch, scale: float) -> PackedFloat32Array:
	var side := CELLS + 1
	var out := PackedFloat32Array()
	out.resize(side * side)
	for row in side:
		for column in side:
			out[row * side + column] = patch.heights[(row + 1) * patch.side + column + 1] / scale
	return out


## The road from one sample to another, in the space of its first sample. fine: rows this many to a sample, where the
## road is rough.
static func ribbon(land: Land, first: int, last: int, fine := 1) -> Array:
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
	var rows := (last - first) * fine + 1
	var most := road.points.size() - 1
	for row in rows:
		var i := first + row / fine
		var share := float(row % fine) / fine
		var next := mini(i + 1, most)
		var point := road.points[i].lerp(road.points[next], share)
		var heading := lerp_angle(road.headings[i], road.headings[next], share)
		var metres := (i + share) * Road.STEP
		var right := Vector3(cos(heading), 0.0, -sin(heading))
		var up := (right.cross(road.points[mini(i + 1, most)] - road.points[maxi(i - 1, 0)])).normalized()
		# (a ribbon ends on the first sample of the next one, which may be the other kind)
		var rutted := 0.0 if is_paved or road.paved[i] == 1 else lerpf(RoadShape.rutted(road, i), RoadShape.rutted(road, next), share)
		for k in width:
			var out := shape.out[k]
			var rough := road.rough(metres, out) if fine > 1 else 0.0
			var place := point + right * out + Vector3.UP * (shape.height(k, rutted) + rough)
			vertices.append(place - origin)
			normals.append((up - right * shape.slope[k] * rutted).normalized())
			# (what is low lies in shadow and holds the dust: bad road is seen before it is felt)
			var colour := land.colour(place.x, place.z, 1.0, absf(out))
			var shade := clampf(-rough * 5.0, -0.22, 0.6) if absf(out) < 5.3 else 0.0
			colours.append(Color(colour.r * (1.0 - shade), colour.g * (1.0 - shade * 1.1), colour.b * (1.0 - shade * 1.2), colour.a))
			# (under sand the road is not to be seen)
			var buried := road.soft(metres, out) if fine > 1 else 0.0
			uvs.append(Vector2(lerpf(lerpf(out, shape.known_as[k], rutted), 7.0 * signf(out + 0.001), smoothstep(0.1, 0.45, buried)), metres))
		if row < rows - 1:
			var at := row * width
			for k in width - 1:
				indices.append_array([at + k, at + width + k, at + k + 1, at + k + 1, at + width + k, at + width + k + 1])
	if fine > 1:
		# rough road is lit by its own bumps
		for row in range(1, rows - 1):
			for k in range(2, width - 2):
				var at := row * width + k
				normals[at] = (vertices[at + width] - vertices[at - width]).cross(vertices[at + 1] - vertices[at - 1]).normalized()
				if normals[at].y < 0.0:
					normals[at] = -normals[at]
	return _surface(vertices, normals, colours, uvs, indices)


static func mesh_of(surface: Array, material: Material, second: Variant = null, second_material: Material = null) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, material)
	if second != null:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, second as Array)
		mesh.surface_set_material(1, second_material)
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


static func _make_skirt(cells: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var side := cells + 1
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
