class_name HoldPose
## The shape of a thing as hands feel it, and where his palms go on something big. How a thing for one sits in his hands is
## HoldGrip's. Worked out from the shape of the thing, so nothing has to say it. The same on every machine.

const APART: Array[float] = [0.24, 0.17, 0.10]   ## his hands on something big, from the middle: less if it is narrow
const OVER := 0.05                  ## metres in from the edge his palms lie on
const CHEST := 1.0                  ## metres over his feet: no higher do his hands go
const CHEST_LIFTED := 0.85          ## and on what he carries with a friend
const BELLY := 0.85                 ## up to here he puts them over the edge of it
const FARTHEST := 1.4
const HIGHER := 0.15                ## metres one hand may be above the other
const FARTHER := 0.26               ## or farther away


## One of his palms: where it presses, which way the fingers go, and which way the back of the hand faces.
class Palm:
	var at: Vector3
	var fingers: Vector3
	var back: Vector3
	var wraps := false              ## round a handle, in the crook of his fingers. Else flat against it

	func _init(at_: Vector3, fingers_: Vector3, back_: Vector3, wraps_ := false) -> void:
		wraps = wraps_
		at = at_
		fingers = fingers_.normalized()
		back = back_.normalized()

	func seen_from(on: Transform3D) -> Palm:
		return Palm.new(on * at, on.basis * fingers, on.basis * back, wraps)

	## As a Figure takes it: -Z the fingers, +Y the back of the hand, which stands this far off what it touches.
	func pose(off := 0.0) -> Transform3D:
		return Transform3D(Basis.looking_at(fingers, back), at + back * off)


## Its shape as a box, seen from the body itself.
static func box(body: RigidBody3D) -> AABB:
	if not body.has_meta(&"hold_box"):
		_measure(body)
	return body.get_meta(&"hold_box") as AABB


## Once for every thing: each part of it ([where, box, surface, the way back from where, shape]), and one round them all.
static func _measure(body: RigidBody3D) -> void:
	var all := AABB()
	var parts := []
	for found: Node in body.find_children("*", "CollisionShape3D", true, false):
		var part := found as CollisionShape3D
		if part.shape != null:
			var on := body.global_transform.affine_inverse() * part.global_transform
			var mesh := part.shape.get_debug_mesh()
			var own := mesh.get_aabb()
			parts.append([on, own, mesh.generate_triangle_mesh(), on.affine_inverse(), part.shape])
			all = on * own if all.size == Vector3.ZERO else all.merge(on * own)
	body.set_meta(&"hold_box", all if all.size != Vector3.ZERO else AABB(Vector3.ONE * -0.1, Vector3.ONE * 0.2))
	body.set_meta(&"hold_parts", parts)


## The point of it nearest to this one, both in the world: the pole of a lamp, not the box round its foot and its shade.
static func skin(body: RigidBody3D, on: Transform3D, at: Vector3) -> Vector3:
	box(body)
	var best := at
	var nearest := INF
	for part: Array in body.get_meta(&"hold_parts"):
		var place_ := on * (part[0] as Transform3D)
		var own := part[1] as AABB
		var there := place_.affine_inverse() * at
		var inside := there.clamp(own.position, own.end)
		if part[4] is CylinderShape3D:                       # (round, not the box round it)
			var out := Vector2(there.x, there.z).limit_length(own.size.x * 0.5)
			inside = Vector3(out.x, inside.y, out.y)
		elif part[4] is SphereShape3D:
			inside = there.limit_length(own.size.x * 0.5)
		var point := place_ * inside
		if point.distance_to(at) < nearest:
			nearest = point.distance_to(at)
			best = point
	return best


## How far a point (seen from the body) is from the thing; below zero inside of it.
static func gap(body: RigidBody3D, at: Vector3) -> float:
	box(body)
	var best := INF
	for part: Array in body.get_meta(&"hold_parts"):
		var own := (part[3] as Transform3D) * at
		var half := (part[1] as AABB).size * 0.5
		own -= (part[1] as AABB).get_center()
		var out := Vector3.ZERO
		if part[4] is SphereShape3D:
			best = minf(best, own.length() - half.x)
			continue
		if part[4] is CylinderShape3D:
			out = Vector3(Vector2(own.x, own.z).length() - half.x, absf(own.y) - half.y, -INF)
		else:
			out = own.abs() - half
		best = minf(best, out.max(Vector3.ZERO).length() + minf(maxf(out.x, maxf(out.y, out.z)), 0.0))
	return best


## Where both his palms go on something big, left and right, each on its own spot, seen from the thing: there they stay while
## he has hold of it. Over its edge if it is low enough, flat against it if it is tall. Empty: there is nothing of it before him.
## there: where the thing is. feet, facing: his. All in one space.
static func palms_on_big(body: RigidBody3D, there: Transform3D, feet: Vector3, facing: Vector3, lifted: bool) -> Array[Palm]:
	var to := there * box(body).get_center() - feet
	var best: Array[Palm] = []          # (one hand on the handle and one on the floor of it: if there is nothing better)
	var least := INF
	for ahead: Vector3 in [facing, Vector3(to.x, 0.0, to.z).normalized()]:
		for apart: float in APART:
			var both: Array[Palm] = []
			for side: float in [-1.0, 1.0]:
				var palm := _find(body, there, feet, ahead, side, apart, CHEST_LIFTED if lifted else CHEST)
				if palm != null:
					both.append(palm)
			if both.size() < 2:
				continue
			var gap := there.basis * (both[0].at - both[1].at)
			var uneven := maxf(absf(gap.y) / HIGHER, absf(gap.dot(ahead)) / FARTHER)
			if uneven < 1.0:
				return both
			if uneven < least:
				least = uneven
				best = both
	return best


static func _find(body: RigidBody3D, there: Transform3D, feet: Vector3, ahead: Vector3, side: float, apart: float, highest: float) -> Palm:
	var right := ahead.cross(Vector3.UP)
	var from := feet + right * side * apart
	# The highest spot of what is nearest to him: the edge of a table, not its foot, nor the far end of a cart.
	var hits: Array[Dictionary] = []
	var nearest := INF
	var height := highest
	while height > 0.03:
		var hit := _hit(body, there, from + Vector3.UP * height, ahead)
		if not hit.is_empty():
			hits.append(hit)
			nearest = minf(nearest, (hit["at"] as Vector3 - from).dot(ahead))
		height -= 0.05
	for hit: Dictionary in hits:
		var at := hit["at"] as Vector3
		if (at - from).dot(ahead) > minf(nearest + 0.15, FARTHEST):
			continue
		var out := hit["normal"] as Vector3
		var palm := Palm.new(at, Vector3.UP * 0.9 - out * 0.3, out + right * side * 0.15)
		var above := at + ahead * OVER
		above.y = feet.y + 3.0
		var top := _hit(body, there, above, Vector3.DOWN)
		var high := (top["at"] as Vector3).y if not top.is_empty() else INF
		if high < feet.y + BELLY and high > at.y - 0.05:
			palm = Palm.new(top["at"] as Vector3, ahead + Vector3.DOWN * 0.14, top["normal"] as Vector3 + right * side * 0.12)
		return palm.seen_from(there.affine_inverse())
	return null


## From its middle to its edge, that way (flat; seen from where `there` puts it).
static func reach_to(body: RigidBody3D, there: Basis, way: Vector3) -> float:
	var own := there.inverse() * Vector3(way.x, 0.0, way.z).normalized()
	var half := box(body).size * 0.5
	return minf(minf(half.x / maxf(absf(own.x), 0.001), half.y / maxf(absf(own.y), 0.001)), half.z / maxf(absf(own.z), 0.001))


## Where a line meets it: {at, normal}, or empty.
static func _hit(body: RigidBody3D, there: Transform3D, from: Vector3, way: Vector3) -> Dictionary:
	box(body)
	var best := {}
	var nearest := INF
	for part: Array in body.get_meta(&"hold_parts"):
		var place_ := there * (part[0] as Transform3D)
		var own := place_.affine_inverse()
		var hit := (part[2] as TriangleMesh).intersect_ray(own * from, (own.basis * way).normalized())
		if hit.is_empty():
			continue
		var at := place_ * (hit["position"] as Vector3)
		if at.distance_to(from) < nearest:
			nearest = at.distance_to(from)
			var normal := (place_.basis * (hit["normal"] as Vector3)).normalized()
			best = {"at": at, "normal": normal if normal.dot(way) < 0.0 else -normal}
	return best
