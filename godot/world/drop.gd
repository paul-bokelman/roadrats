class_name Drop
extends Area3D
## Where nobody comes but by falling: deep down in the ravine or the gorge, and in the air before the cliffs between two legs
## of the climb. It only marks the place; who minds it listens to `body_entered`. All of them: Drop.GROUP.

const GROUP := &"drops"
const UNDER := 16.0                       ## metres below the rim
const OVER_HEADS := 6.2                   ## above the lower road: more than somebody jumping on the truck's roof
const UNDER_RIM := 3.0
const BEFORE := 6.0                       ## metres out from the foot of the cliff


func _init() -> void:
	collision_layer = 0
	collision_mask = Layers.PEOPLE | Layers.TRUCK | Layers.THINGS | Layers.ANIMALS
	monitorable = false
	add_to_group(GROUP)


## Boxes all along a cut, level with its rim.
static func along(gash: Gash, land: Land) -> Drop:
	var out := Drop.new()
	for i in range(0, gash.points.size() - 4, 4):
		var from := gash.points[i]
		var to := gash.points[i + 4]
		var half := maxf(gash.halves[i], gash.halves[i + 4])
		if half < 6.0:
			continue
		var middle := (from + to) * 0.5
		var out_there := (to - from).normalized().orthogonal() * (half + 14.0)
		var rim := minf(land.height(middle.x + out_there.x, middle.y + out_there.y), land.height(middle.x - out_there.x, middle.y - out_there.y))
		var box := BoxShape3D.new()
		var tall := gash.depth + 10.0 - UNDER
		box.size = Vector3(half * 2.0 + 4.0, tall, from.distance_to(to) + 2.0)
		var solid := CollisionShape3D.new()
		solid.shape = box
		solid.transform = Transform3D(Basis.looking_at(Vector3(to.x - from.x, 0.0, to.y - from.y)), Vector3(middle.x, rim - UNDER - tall * 0.5, middle.y))
		out.add_child(solid)
	return out


## Where the valley's side is a drop: boxes all along it, from a little way out, well under its edge. Never where another
## part of the road passes below.
static func along_rims(road: Road) -> Drop:
	const WIDE := 56.0
	const LONG := 26.0
	var out := Drop.new()
	var tall := Road.T.valley_drop - UNDER + 14.0
	for side: float in [-1.0, 1.0]:
		var rims := road.rim_right if side > 0.0 else road.rim_left
		var rooms := road.room_right if side > 0.0 else road.room_left
		for i in range(0, road.points.size() - 4, 4):
			if rims[i] >= 0.0 or rims[i + 4] >= 0.0:
				continue
			var on := road.at((i + 2) * Road.STEP)
			var away := Vector3(on.basis.x.x, 0.0, on.basis.x.z).normalized() * side
			var middle := on.origin + away * (maxf(rooms[i + 2], 9.0) + 9.0 + WIDE * 0.5)
			var top := on.origin.y - UNDER
			var is_free := true
			for k in range(0, road.points.size(), 5):
				var other := road.points[k]
				if absi(k - i) > 30 and other.y < top + 4.0 and Vector2(other.x - middle.x, other.z - middle.z).length() < WIDE * 0.5 + 16.0:
					is_free = false
					break
			if not is_free:
				continue
			var box := BoxShape3D.new()
			box.size = Vector3(WIDE, tall, LONG)
			var solid := CollisionShape3D.new()
			solid.shape = box
			solid.transform = Transform3D(Basis.looking_at(-Vector3(on.basis.z.x, 0.0, on.basis.z.z)), Vector3(middle.x, top - tall * 0.5, middle.z))
			out.add_child(solid)
	return out


## The cliffs between the legs of the climb: a band half way down, all along them. Whoever is on the lower road is under it.
static func between_legs(falls: Array[SceneryPlan.Fall]) -> Drop:
	var out := Drop.new()
	for fall: SceneryPlan.Fall in falls:
		var from := fall.foot.y + OVER_HEADS
		var to := fall.top.y - UNDER_RIM
		if to - from < 1.5:
			continue
		var near := maxf(fall.foot.x - BEFORE, 4.0)
		var box := BoxShape3D.new()
		box.size = Vector3(fall.top.x - near, to - from, 3.0 * Road.STEP + 1.5)
		var solid := CollisionShape3D.new()
		solid.shape = box
		var way := fall.beside.basis.z
		var right := Vector3(fall.beside.basis.x.x, 0.0, fall.beside.basis.x.z).normalized()
		solid.transform = Transform3D(Basis.looking_at(-Vector3(way.x, 0.0, way.z)), Vector3(fall.beside.origin.x, (from + to) * 0.5, fall.beside.origin.z)
				+ right * fall.side * (near + fall.top.x) * 0.5)
		out.add_child(solid)
	return out
