extends ThingsSuite
## Goods on a shelf: real things that stand on something that never moves, and what a thrown rock does to them.

const SHELF := Vector3(5.0, 1.0, 10.0)          ## the middle of its top


func test_a_rock_thrown_into_a_shelf_of_bottles_breaks_them_and_it_was_him() -> void:
	_shelf(SHELF)
	var row := _row(&"beer", SHELF, 5, 0.13)
	await seconds(1.5)
	for bottle: Thing in row:
		check(bottle.is_resting() and not bottle.is_physics_processing(), "%s stands asleep and costs nothing" % bottle.name)
	var broke: Array = []
	lab.things.broke.connect(func(thing: Thing, by: Player) -> void: broke.append(by))
	put(&"rock", SHELF + Vector3(0.0, 0.3, 4.0), Vector3(0.0, 2.3, -11.0)).thrown_by = me         # (a throw from 4 m)
	await seconds(1.5)
	check(broke.size() >= 1, "at least one breaks: %d of 5" % broke.size())
	check(broke.all(func(by: Player) -> bool: return by == me), "and every one was his doing: %s" % [broke])
	check(not get_tree().root.find_children("*", "ThingRemains", true, false).is_empty(), "shards lie there")
	var fell := 0
	for bottle: Thing in row:
		if is_instance_valid(bottle) and bottle.global_position.y < SHELF.y - 0.3:
			fell += 1
	print("    shelf: a rock at 11 m/s into five bottles: %d broke, %d fell off whole, %d stand" % [broke.size(), fell, 5 - broke.size() - fell])


func test_a_boot_lobbed_at_them_knocks_them_over_and_breaks_none_on_the_shelf() -> void:
	_shelf(SHELF + Vector3(4, 0, 0))
	var row := _row(&"beer", SHELF + Vector3(4, 0, 0), 3, 0.13)
	await seconds(1.5)
	var stood: Array[Vector3] = []
	for bottle: Thing in row:
		stood.append(bottle.global_position)
	var broke: Array = []
	lab.things.broke.connect(func(thing: Thing, _by: Player) -> void: broke.append(thing.global_position.y - SHELF.y))
	put(&"boot", SHELF + Vector3(4.0, 0.3, 2.0), Vector3(0.0, 3.2, -4.0)).thrown_by = me            # (a lob from 2 m; thrown as hard as the rock, a boot breaks glass too)
	await seconds(1.5)
	var moved := 0
	for i in row.size():
		var bottle := row[i]
		if not is_instance_valid(bottle) or bottle.solid.global_basis.y.y < 0.8 or bottle.global_position.distance_to(stood[i]) > 0.05:
			moved += 1
	check(broke.all(func(high: float) -> bool: return high < -0.5), "none breaks on the shelf (one that falls to the floor may): %s" % [broke])
	check(moved >= 1, "but %d of 3 are knocked over or shoved along" % moved)


func _shelf(top: Vector3) -> void:
	var shelf := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 0.06, 0.4)
	shape.shape = box
	shelf.add_child(shape)
	shelf.collision_layer = Layers.WORLD
	shelf.position = top + Vector3.DOWN * 0.03
	lab.add_child(shelf)


func _row(kind: StringName, top: Vector3, many: int, apart: float) -> Array[Thing]:
	var row: Array[Thing] = []
	for i in many:
		row.append(put(kind, top + Vector3((i - (many - 1) * 0.5) * apart, 0.01, 0.0)))
	return row
