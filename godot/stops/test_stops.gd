extends TestSuite
## Every stop is whole, on its ground, inside its budget, and marked with what the others need.

const MOST_TRIANGLES := 80000        ## in one stop, all of it (55,000 before the places were rebuilt crooked and full)
const MOST_SURFACES := 104          ## pieces times materials: the draw calls if everything is in sight, shadows apart (90 before the places were filled; 100 before each counter got a bell)
const REACH := 1.7                   ## metres: a person's arm from where he stands


## What lies loose in a stop comes to rest on the stop's floor, and a thing that lands asks its place who threw it.
func _ready() -> void:
	var things := Things.new()
	things.name = "Things"
	add_child(things)


func test_every_kind_of_stop_exists() -> void:
	var kinds: Array[StringName] = [&"pit_stop", &"buyer"]
	kinds.append_array(RunTuning.standard().sells.keys())
	for kind: StringName in kinds:
		check(Content.all(&"stop").any(func(def: Def) -> bool: return (def as StopDef).kind == kind), "no stop of the kind %s" % kind)


func test_stops_fit_their_ground() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		var box := Kit.bounds(stop)
		var pad := AABB(Vector3(-Stop.PAD.x * 0.5, -1.0, -Stop.PAD.y * 0.5), Vector3(Stop.PAD.x, 30.0, Stop.PAD.y))
		check(pad.encloses(box), "%s: %s sticks out of its ground" % [def.id, box])
		stop.free()


func test_stops_are_inside_their_budget() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		var triangles := 0
		var surfaces := 0
		for model: MeshInstance3D in stop.find_children("*", "MeshInstance3D", true, false):
			surfaces += model.mesh.get_surface_count()
			for i: int in model.mesh.get_surface_count():
				triangles += (model.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		check(triangles <= MOST_TRIANGLES, "%s: %d triangles" % [def.id, triangles])
		check(surfaces <= MOST_SURFACES, "%s: %d surfaces" % [def.id, surfaces])
		check(stop.find_children("*", "Light3D", true, false).is_empty(), "%s has a light of its own" % def.id)
		stop.free()


func test_stops_are_solid_for_the_world() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		var bodies := stop.find_children("*", "StaticBody3D", true, false)
		check(not bodies.is_empty(), "%s is not solid" % def.id)
		for body: StaticBody3D in bodies:
			var rail := body.get_parent().name == &"Rails"           # (a ladder to climb by: it stops people only, as a find's)
			eq(body.collision_layer, Layers.PEOPLE_ONLY if rail else Layers.WORLD, "%s: layer of %s" % [def.id, body.name])
		stop.free()


func test_marks_are_there() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		check(stop.spot(StopSpot.PARKING) != null, "%s: nowhere for the truck" % def.id)
		check(stop.spot(StopSpot.TRAILER) != null, "%s: nowhere for the trailer" % def.id)
		if def.kind == &"pit_stop":
			eq(stop.spots(StopSpot.CREW).size(), 4, "places for the crew")
			check(stop.spot(StopSpot.CAMERA) != null, "no view for the menu")
		else:
			check(stop.spot(StopSpot.KEEPER) != null, "%s: nowhere for its keeper" % def.id)
		if def.kind == &"buyer":
			eq(stop.spots(StopSpot.PHOTO).size(), 4, "places for the photo")
			check(stop.spot(StopSpot.CAMERA) != null, "no view for the photo")
		if def.kind == &"gas_station":
			check(stop.spot(StopSpot.HOSE) != null, "the hose comes from nowhere")
		if def.kind == &"diner":
			check(stop.spot(StopSpot.JUKEBOX) != null, "no place for the jukebox's music")
		if def.kind == &"stall":
			check(stop.spot(StopSpot.RADIO) != null, "no place for the radio")
		stop.free()


## What the rules say a stop sells lies there, and nothing else.
func test_goods_are_what_the_rules_sell() -> void:
	var tuning := RunTuning.standard()
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		var there: Dictionary[StringName, bool] = {}
		for goods: GoodsSpot in stop.goods():
			if goods.item != GoodsSpot.WATER:
				there[goods.item] = true
				eq(goods.price(), tuning.prices.get(goods.item, -1), "%s: price of %s" % [def.id, goods.item])
				check(goods.get_child_count() == 1, "%s: nothing to see where %s is" % [def.id, goods.name])
		var sold: PackedStringArray = tuning.sells.get(def.kind, PackedStringArray())
		for item: String in sold:
			check(there.has(StringName(item)), "%s sells %s, but has none" % [def.id, item])
		for item: StringName in there:
			check(String(item) in sold, "%s has %s, which it doesn't sell" % [def.id, item])
		stop.free()


## A person fits where the marks are, and through the way in to them.
func test_people_can_get_there() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		add_child(stop)
		await steps(2)
		for mark: StopSpot in stop.spots(StopSpot.KEEPER) + stop.spots(StopSpot.CREW) + stop.spots(StopSpot.PHOTO):
			check(_free(stop, mark.global_position), "%s: %s stands in something" % [def.id, mark.name])
		var reached := _walk(stop)
		for goods: GoodsSpot in stop.goods():
			var near := reached.keys().any(func(cell: Vector2i) -> bool: return _at(cell).distance_to(Vector2(goods.global_position.x, goods.global_position.z)) < REACH)
			check(near, "%s: nobody can get to %s" % [def.id, goods.name])
		stop.free()


const ROOM := 0.8                    ## metres beside truck and trailer, all the way through


## The whole rig, at its largest, drives in, parks and leaves forwards, with room to spare for whoever drives badly.
func test_the_rig_drives_through() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		add_child(stop)
		await steps(2)
		var boxes := RigWay.rig_along(RigWay.through(stop))
		var least: Array[float] = [2.0, 2.0]
		var nearest: Array[String] = ["", ""]
		for i: int in boxes.size():
			var what: Array[String] = []
			var free := RigWay.room(stop, stop.global_transform * boxes[i], RigWay.size_of(i % 2 == 1), least[i % 2], what)
			if free < least[i % 2]:
				least[i % 2] = free
				nearest[i % 2] = what[0]
		print("%s: room beside the truck %.2f m (%s), the trailer %.2f m (%s)" % [def.id, least[0], nearest[0], least[1], nearest[1]])
		check(least.min() >= ROOM, "%s: too tight for the truck and its trailer" % def.id)
		stop.free()


## Whoever turns round in front of a stop has the ground before it to himself, as high as the rig is.
func test_the_ground_in_front_is_free() -> void:
	for def: StopDef in Content.all(&"stop"):
		var stop := def.scene.instantiate() as Stop
		add_child(stop)
		await steps(2)
		var what: Array[String] = [""]
		var free := RigWay.room(stop, stop.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, (RigWay.LOW + RigWay.HIGH) * 0.5, 9.25 + FRONT * 0.5)),
				Vector3(40.0, RigWay.HIGH - RigWay.LOW, 18.5 - FRONT), 0.05, what)
		check(free >= 0.0, "%s: %s stands where the rig turns round" % [def.id, what[0]])
		stop.free()


func test_the_way_is_laid_for_the_real_rig() -> void:
	var truck := (load("res://truck/truck.tscn") as PackedScene).instantiate() as Truck
	var trailer := (load("res://truck/trailer.tscn") as PackedScene).instantiate() as Trailer
	var axle := truck.wheel_middles[-1].z
	var eye := (trailer.get_node("Eye") as Node3D).position.z
	var deck := trailer.get_node("Deck") as CollisionShape3D
	near(RigWay.nose_of(truck) - axle, RigWay.NOSE, "the truck's front", 0.06)
	near(axle - (truck.get_node("Hitch") as Node3D).position.z, RigWay.HITCH, "the hitch", 0.06)
	near(eye - (trailer.wheel_middles[0].z + trailer.wheel_middles[-1].z) * 0.5, RigWay.DRAWBAR, "the trailer's axles", 0.06)
	near(eye - deck.position.z + (deck.shape as BoxShape3D).size.z * 0.5, RigWay.TRAILER_TO, "the trailer's back", 0.1)
	truck.free()
	trailer.free()


## At nightfall the buyer's plane rolls out, takes off and is gone.
func test_the_buyers_plane_leaves() -> void:
	var stop := (Content.find(&"stop", &"buyer") as StopDef).scene.instantiate() as Stop
	add_child(stop)
	await steps(2)
	var plane := stop.get_node(^"Plane") as Node3D
	var stood := plane.position
	var heard: Array[String] = []
	stop.plane_leaving.connect(func(_which: Node3D) -> void: heard.append("leaving"))
	stop.plane_left.connect(func() -> void: heard.append("left"))
	check(not stop.plane_is_gone(), "it stands there")
	stop.plane_leaves()
	stop.plane_leaves()
	check(stop.plane_is_gone(), "it is going")
	await seconds(2.0)
	check(plane.visible and plane.position.distance_to(stood) > 1.5 and absf(plane.position.y - stood.y) < 0.1, "it rolls: %s" % plane.position)
	var highest: Array[float] = [0.0]
	check(await until(func() -> bool:
		highest[0] = maxf(highest[0], plane.position.y)
		return not plane.visible, 30.0), "it is out of sight")
	check(highest[0] > 60.0 and plane.position.x > 200.0, "up and away back along the road: %.0f m high, at %s" % [highest[0], plane.position])
	eq(heard, ["leaving", "left"], "everybody heard it go, once")
	stop.free()
	var other := (Content.find(&"stop", &"diner") as StopDef).scene.instantiate() as Stop
	add_child(other)
	other.plane_leaves()
	check(other.plane_is_gone(), "where there is no plane nothing happens")
	other.free()


const FRONT := 3.6                   ## metres from the stop's middle towards the road: from here on nothing solid
const CELL := 0.25


## Every square a person can walk to from the road.
func _walk(stop: Stop) -> Dictionary[Vector2i, bool]:
	var start := Vector2i(0, roundi(14.0 / CELL))
	var out: Dictionary[Vector2i, bool] = {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var cell: Vector2i = open.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + way
			var at := _at(next)
			if out.has(next) or absf(at.x) > 12.0 or absf(at.y) > 14.5 or not _free(stop, Vector3(at.x, 0.0, at.y)):
				continue
			out[next] = true
			open.append(next)
	return out


func _at(cell: Vector2i) -> Vector2:
	return Vector2(cell) * CELL


## Room for a person with something in his arms. What is lower than a step doesn't count.
func _free(stop: Stop, at: Vector3) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = 0.36
	body.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = Layers.WORLD
	query.transform = Transform3D(Basis.IDENTITY, at + Vector3.UP * (0.25 + 0.75))
	return stop.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## On three real roads the plane climbs out over ground and rock, never through them. (What stands on the land, the buttes
## and arches, is not asked: only the land itself and the valley's walls.)
func test_the_planes_way_out_clears_the_land() -> void:
	var def := Content.find(&"stop", &"buyer") as StopDef
	var stop := def.scene.instantiate() as Stop
	var plane := stop.get_node(^"Plane") as Node3D
	var way := PlaneLeaves.way_from(plane.position, plane.basis.z.normalized())
	var lifts := way.get_closest_offset(way.get_point_position(2))
	for seed_of: int in [1, 2, 3]:
		var land := Land.new(Road.make(seed_of))
		var place := land.road.slot(&"buyer").place
		var least := INF
		var along := lifts + 40.0             # (before that it is only just off the ground, over the stop's own flat)
		while along < way.get_baked_length():
			var at := place * way.sample_baked(along)
			least = minf(least, at.y - land.height(at.x, at.z))
			along += 4.0
		print("    seed %d: the plane's least room over the land, from 40 m out, is %.0f m" % [seed_of, least])
		check(least > 8.0, "seed %d: the plane flies into the land (%.1f m)" % [seed_of, least])
	stop.free()


## The wreck on the scrapyard's pole comes down once, lands beside the pole and lies there, solid.
func test_the_wreck_comes_down_off_its_pole() -> void:
	var stop := (Content.find(&"stop", &"scrapyard") as StopDef).scene.instantiate() as Stop
	add_child(stop)
	await steps(2)
	var wreck := stop.get_node(^"PoleWreck") as PoleWreck
	var car := stop.get_node(^"PoleCar") as Node3D
	var fell: Array[Vector3] = []
	stop.wreck_fell.connect(func(at: Vector3) -> void: fell.append(at))
	check(car.position.y > 8.0 and not wreck.fallen, "it is up on its pole")
	wreck.knock_off()
	await seconds(Pump.TUNING.wreck_falls_for + 0.4)
	check(wreck.fallen and car.position.y < 0.5 and fell.size() == 1, "it came down: %s, heard %d" % [car.position, fell.size()])
	check(car.position.distance_to(wreck.position) > 2.0 and absf(car.position.x) < Stop.PAD.x * 0.5, "beside the pole, on the stop's ground")
	var solid := car.find_children("*", "CollisionShape3D", true, false)
	check(not solid.is_empty() and solid.all(func(shape: CollisionShape3D) -> bool: return not shape.disabled), "and is solid where it lies")
	wreck.knock_off()
	await seconds(0.3)
	eq(fell.size(), 1, "only once")
	stop.free()


## The bell on a counter rings for the whole stop, and not twice in one breath.
func test_a_struck_bell_rings() -> void:
	var stop := Stop.new()
	add_child(stop)
	var bell := (load("res://stops/bell.tscn") as PackedScene).instantiate() as StopBell
	stop.add_child(bell)
	var rang: Array[Vector3] = []
	stop.bell_rang.connect(func(at: Vector3) -> void: rang.append(at))
	Hits.strike(bell, Vector3.FORWARD * 40.0)
	bell.strike()
	await steps(2)
	eq(rang.size(), 1, "one ring for a fist, and none for the echo")
	await seconds(0.4)
	bell.strike()
	await steps(2)
	eq(rang.size(), 2, "and again a moment later")
	stop.free()

