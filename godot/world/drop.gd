class_name Drop
extends Area3D
## Deep down in the ravine or the gorge: whoever comes in here has fallen to their death. It only marks the place; who minds
## it listens to `body_entered`. All of them: Drop.GROUP.

const GROUP := &"drops"
const UNDER := 16.0                       ## metres below the rim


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
