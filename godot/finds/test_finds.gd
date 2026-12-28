extends TestSuite
## Every find is whole, on its ground, inside its budget and marked for loot; a run's finds follow from its seed alone.

const MOST_TRIANGLES := 14000        ## in one find, the lantern apart
const MOST_PIECES := 3               ## kit pieces in one find, the lantern apart
const ROOM := 7.0                    ## metres from the middle: nothing of a find is further out
const PLANK := Vector3(3.1, 0.25, 0.5)  ## what a spot for two hands has room for, along its x
const APART := 0.35                   ## metres between two spots, at least
const PLACES: Array[StringName] = [&"wreck", &"shack", &"camp", &"wreck", &"shack", &"camp", &"shack"]


func test_there_are_enough_of_each_kind() -> void:
	var defs := Content.all(&"find")
	check(defs.size() >= 9, "%d finds, a run wants nine to choose from" % defs.size())
	for kind: StringName in Find.KINDS:
		var count := defs.filter(func(def: FindDef) -> bool: return def.kind == kind).size()
		check(count >= 3, "%d finds of the kind %s, three or more are wanted" % [count, kind])
	for def: FindDef in defs:
		check(def.kind in Find.KINDS, "%s: no such kind as %s" % [def.id, def.kind])


func test_every_find_is_a_find_of_its_kind() -> void:
	for def: FindDef in Content.all(&"find"):
		check(def.scene != null, "%s has no scene" % def.id)
		var find := def.scene.instantiate() as Find
		check(find != null, "%s: its root is not a Find" % def.id)
		if find != null:
			eq(find.kind, def.kind, "%s: the kind of its scene" % def.id)
			find.free()


func test_spots_are_where_loot_can_lie() -> void:
	for def: FindDef in Content.all(&"find"):
		var find := def.scene.instantiate() as Find
		var spots := find.spots()
		check(spots.size() >= 4 and spots.size() <= 8, "%s: %d spots, a find has four to eight" % [def.id, spots.size()])
		for spot: FindSpot in spots:
			var at := Kit.place_in(find, spot).origin
			check(spot.suits in FindSpot.SUITS, "%s: %s suits '%s'" % [def.id, spot.name, spot.suits])
			check(absf(at.x) <= Find.PAD.x * 0.5 and absf(at.z) <= Find.PAD.y * 0.5, "%s: %s is off its ground" % [def.id, spot.name])
			check(at.y >= -0.01, "%s: %s is under the ground" % [def.id, spot.name])
			if spot.suits == FindSpot.HEAVY:
				check(at.y < 0.3 and not spot.high, "%s: %s is heavy and not on the ground" % [def.id, spot.name])
			for other: FindSpot in spots:
				check(other == spot or at.distance_to(Kit.place_in(find, other).origin) > APART, "%s: %s and %s are one place" % [def.id, spot.name, other.name])
		check(spots.any(func(spot: FindSpot) -> bool: return spot.suits != FindSpot.SMALL and not spot.high), "%s: nowhere easy for a gas can or a plank" % def.id)
		find.free()


func test_finds_fit_their_ground_and_their_budget() -> void:
	for def: FindDef in Content.all(&"find"):
		var find := def.scene.instantiate() as Find
		var box := Kit.bounds(find)
		var room := AABB(Vector3(-ROOM, -1.5, -ROOM), Vector3(ROOM * 2.0, 30.0, ROOM * 2.0))
		check(room.encloses(box), "%s: %s sticks out of its ground" % [def.id, box])
		var lamp := find.get_node(^"Lamp")
		var triangles := 0
		for model: MeshInstance3D in find.find_children("*", "MeshInstance3D", true, false):
			if not lamp.is_ancestor_of(model):
				for i: int in model.mesh.get_surface_count():
					triangles += (model.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		check(triangles <= MOST_TRIANGLES, "%s: %d triangles" % [def.id, triangles])
		var pieces := find.get_children().filter(func(node: Node) -> bool: return node is PhysicsBody3D)
		check(not pieces.is_empty() and pieces.size() <= MOST_PIECES, "%s: %d kit pieces" % [def.id, pieces.size()])
		find.free()


func test_finds_are_solid_and_their_rails_can_be_held() -> void:
	for def: FindDef in Content.all(&"find"):
		var find := def.scene.instantiate() as Find
		add_child(find)
		for body: StaticBody3D in find.find_children("*", "StaticBody3D", true, false):
			if body.get_parent() == find.get_node(^"Rails"):
				eq(body.collision_layer, Layers.PEOPLE_ONLY, "%s: layer of %s" % [def.id, body.name])
				check(body.is_in_group(HandRail.GROUP), "%s: %s can't be held" % [def.id, body.name])
			else:
				eq(body.collision_layer, Layers.WORLD, "%s: layer of %s" % [def.id, body.name])
				check(not body.is_in_group(HandRail.GROUP), "%s: %s is held like a rail" % [def.id, body.name])
		for node: Node in find.find_children("*", "", true, false) + [find]:
			check(not node.is_processing() and not node.is_physics_processing(), "%s: %s runs every frame" % [def.id, node.name])
		find.free()


## Loot is put down on a mark: something solid is under it (the ground, a seat, a shelf, a roof), nothing solid is in it,
## and where it suits two hands or more a plank has room to lie along it.
func test_every_spot_has_something_under_it() -> void:
	var ground := StaticBody3D.new()
	var flat := CollisionShape3D.new()
	flat.shape = WorldBoundaryShape3D.new()
	ground.add_child(flat)
	add_child(ground)
	var apart := 0.0
	var finds: Array[Find] = []
	for def: FindDef in Content.all(&"find"):
		var find := def.scene.instantiate() as Find
		find.id = def.id
		add_child(find)
		find.position.x = apart
		apart += 40.0
		finds.append(find)
	await steps(3)
	var space := get_viewport().find_world_3d().direct_space_state
	var long := PhysicsShapeQueryParameters3D.new()         # (the longest thing of two hands: a plank, lying along the mark's x)
	long.shape = BoxShape3D.new()
	(long.shape as BoxShape3D).size = PLANK
	long.collision_mask = Layers.WORLD
	for find: Find in finds:
		for spot: FindSpot in find.spots():
			var at := spot.global_position
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.3, Layers.WORLD))
			check(not under.is_empty(), "%s: nothing is under %s (%s)" % [find.id, spot.name, spot.position])
			if not under.is_empty():
				var gap := at.y - (under["position"] as Vector3).y
				check(gap > -0.2, "%s: %s is %.2f m inside something solid" % [find.id, spot.name, -gap])
			if spot.suits != FindSpot.SMALL:
				long.transform = spot.global_transform.translated_local(Vector3.UP * 0.2)
				check(space.intersect_shape(long, 1).is_empty(), "%s: no room for a plank at %s (%s)" % [find.id, spot.name, spot.position])
		find.queue_free()
	ground.queue_free()


func test_the_lamp_is_dark_until_it_is_lit() -> void:
	for def: FindDef in Content.all(&"find"):
		var find := def.scene.instantiate() as Find
		var lamp := find.get_node_or_null(^"Lamp") as Node3D
		check(lamp != null, "%s has no lamp" % def.id)
		if lamp != null:
			check(not lamp.visible, "%s: its lamp is on before anybody lit it" % def.id)
			find.lit = true
			check(lamp.visible, "%s: its lamp stays dark" % def.id)
			eq(find.find_children("*", "Light3D", true, false).size(), 1, "%s: lights" % def.id)
			check(not (find.find_children("*", "Light3D", true, false)[0] as Light3D).shadow_enabled, "%s: its lamp casts shadows" % def.id)
		find.free()


func test_the_seed_chooses_the_finds() -> void:
	var chosen := Finds.choose(PLACES, 3)
	eq(chosen.size(), PLACES.size(), "a find for every place")
	if Content.all(&"find").size() < 9:
		return     # (test_there_are_enough_of_each_kind says so)
	var ids: Dictionary[StringName, bool] = {}
	for i: int in chosen.size():
		eq(chosen[i].kind, PLACES[i], "the kind of place %d" % i)
		check(not ids.has(chosen[i].id), "%s lies twice in one run" % chosen[i].id)
		ids[chosen[i].id] = true
	eq(_ids(Finds.choose(PLACES, 3)), _ids(chosen), "the same seed")
	var others := 0
	for seed_to_use: int in range(4, 10):
		others += int(_ids(Finds.choose(PLACES, seed_to_use)) != _ids(chosen))
	check(others >= 4, "six other seeds gave the same finds as seed 3 %d times" % (6 - others))


## More places of one kind than there are finds of it: another kind fills in, and still none lies twice.
func test_a_kind_that_runs_out_borrows() -> void:
	var defs := Content.all(&"find")
	var kinds: Array[StringName] = []
	kinds.resize(defs.size())
	kinds.fill(&"wreck")
	var ids: Dictionary[StringName, bool] = {}
	for def: FindDef in Finds.choose(kinds, 5):
		ids[def.id] = true
	eq(ids.size(), defs.size(), "every find once before any lies twice")


func test_finds_are_put_out_where_they_are_asked_for() -> void:
	var finds := Finds.new()
	add_child(finds)
	var places: Array[Transform3D] = []
	for i: int in PLACES.size():
		places.append(Transform3D(Basis(Vector3.UP, 0.7 * i), Vector3(120.0 * i, 3.0 + i, -400.0 * i)))
	finds.put_out(places, PLACES, 11)
	eq(finds.all().size(), PLACES.size(), "finds put out")
	var lit := 0
	for i: int in finds.all().size():
		var find := finds.all()[i]
		check(find.global_transform.is_equal_approx(places[i]), "%s is not where it was asked for" % find.name)
		eq(find.id, Finds.choose(PLACES, 11)[i].id, "which find lies on place %d" % i)
		lit += int(find.lit)
	check(lit >= 1 and lit <= Finds.LIT, "%d finds have their lamp on" % lit)
	eq(Finds.lit(PLACES.size(), 11), Finds.lit(PLACES.size(), 11), "the same lamps for the same seed")
	finds.lights(true)
	check(finds.all().all(func(find: Find) -> bool: return find.lit), "from dusk every find shows its lamp")
	finds.lights(false)
	eq(finds.all().filter(func(find: Find) -> bool: return find.lit).size(), lit, "by day only the lamps left on")
	finds.put_out(places.slice(0, 5), PLACES.slice(0, 5), 12)
	await steps(2)
	eq(finds.get_child_count(), 5, "the finds of the run before are gone")


func test_finds_lie_on_the_places_of_the_road() -> void:
	var road := Road.make(3)
	var finds := Finds.new()
	add_child(finds)
	finds.setup(road, 3)
	var slots := road.finds()
	print("finds: the road of seed 3 has %d places for them" % slots.size())
	eq(finds.all().size(), slots.size(), "a find on each of the road's places")
	for i: int in finds.all().size():
		check(finds.all()[i].global_transform.is_equal_approx(slots[i].place), "%s is not on its place" % finds.all()[i].name)
		check(slots[i].kind in Find.KINDS, "place %d asks for the kind '%s'" % [i, slots[i].kind])


func test_every_find_has_a_tall_board_with_a_solid_post() -> void:
	for def: FindDef in Content.all(&"find"):
		check(def.sign != null, "%s has no sign" % def.id)
		if def.sign == null:
			continue
		var board := def.sign.instantiate() as Node3D
		add_child(board)
		var top := 0.0
		for mesh: MeshInstance3D in board.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (mesh.global_transform * mesh.get_aabb()).end.y)
		check(top >= 4.0, "%s: its board is %.2f m tall, 4 m is wanted" % [def.id, top])
		check(not board.find_children("*", "CollisionShape3D", true, false).is_empty(), "%s: its board's post is not solid" % def.id)
		board.free()


func test_a_board_stands_at_the_road_before_each_find() -> void:
	var road := Road.make(3)
	var finds := Finds.new()
	add_child(finds)
	finds.setup(road, 3)
	eq(finds.signs().size(), finds.all().size(), "a board for each find")
	for i: int in mini(finds.signs().size(), finds.all().size()):
		var board := finds.signs()[i]
		var find := finds.all()[i]
		var off := road.distance(board.global_position)
		check(off >= 6.0 and off <= 11.0, "%s: its board is %.1f m from the middle of the road" % [find.name, off])
		check(road.nearest(board.global_position) < road.nearest(find.global_position), "%s: its board comes after it (%.0f m, the find at %.0f m)" % [
				find.name, road.nearest(board.global_position), road.nearest(find.global_position)])
		var arrow := board.global_basis.x
		check(road.distance(board.global_position + arrow * 2.0) > off + 1.0, "%s: its board's arrow does not point away from the road" % find.name)
		check(arrow.dot(find.global_position - board.global_position) > 0.0, "%s: its board's arrow points away from it" % find.name)


func _ids(defs: Array[FindDef]) -> Array[StringName]:
	var out: Array[StringName] = []
	for def: FindDef in defs:
		out.append(def.id)
	return out
