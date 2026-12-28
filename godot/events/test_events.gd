extends TestSuite
## The road events: each begins when the rig comes near, does what it is there for, ends, and leaves nothing behind.

var stage: EventsStage


func _stage(event: StringName, before: float) -> void:
	stage = EventsStage.make(event, before)
	add_child(stage)
	await steps(30)


func _is_idle(node: Node) -> bool:
	return not node.is_physics_processing() and not node.is_processing()


# --- All of them -------------------------------------------------------------------------------------------------------------

func test_far_off_they_cost_nothing() -> void:
	await _stage(&"stampede", 600.0)
	await seconds(1.0)
	var events := stage.events
	check(_is_idle(events.stampede) and _is_idle(events.devil), "neither the herd nor the whirl does anything")
	check(not events.bridge.is_awake(), "the bridge hangs still")
	eq(events.stampede.get_child_count() + events.devil.get_child_count(), 0, "nothing of them is there")
	check(get_tree().get_nodes_in_group(RavineDeck.GROUP).is_empty(), "the plain deck has made way for the bridge")


func test_the_grazing_cattle_stand_clear_of_the_road() -> void:
	await _stage(&"stampede", 200.0)
	var road := stage.desert.road
	var grazers := stage.events.get_node(^"Grazers")
	check(grazers.get_child_count() >= 3, "%d of them stand there" % grazers.get_child_count())
	for cow: Node3D in grazers.get_children():
		var out := road.distance(cow.global_position)
		check(out > 8.5 and stage.desert.surface(cow.global_position) == &"sand", "one stands %.1f m from the road's middle, on %s" % [out, stage.desert.surface(cow.global_position)])


# --- The stampede --------------------------------------------------------------------------------------------------------------------

func test_the_herd_comes_and_goes_and_never_touches_a_waiting_rig() -> void:
	await _stage(&"stampede", 60.0)
	var herd := stage.events.stampede
	var knocks := _knocks(herd)
	stage.truck.handbrake_on = true
	check(await until(herd.is_running, 2.0), "it begins as the rig comes near")
	var from := stage.truck.global_position
	var first := -1.0
	var last := 0.0
	var widest := 0.0
	while herd.is_running() and herd.seconds < 80.0:
		await steps(6)
		if herd.herd == null:
			break
		var on_it := Vector2.ZERO
		for cow: Herd.Cow in herd.herd.cattle:
			var beside := stage.desert.road.distance(cow.at)
			if beside < 3.5:
				first = herd.seconds if first < 0.0 else first
				last = herd.seconds
			if beside < 9.0 and cow.at.distance_to(from) > 25.0:
				var across := (stage.desert.road.at(stage.desert.road.nearest(cow.at)).affine_inverse() * cow.at).x
				on_it = Vector2(minf(on_it.x, across), maxf(on_it.y, across))
		widest = maxf(widest, on_it.y - on_it.x)
	check(first > 1.0 and first < 9.0, "the first is on the road after %.1f s" % first)
	check(last - first > 22.0 and last - first < 45.0, "they are on it for %.1f s" % (last - first))
	check(widest > 10.6, "they fill it and more: %.1f m from side to side (it can be driven on for 10.6)" % widest)
	check(herd.is_over and _is_idle(herd) and herd.get_child_count() == 0, "it is over and gone")
	check(not stage.truck.is_tipped() and not stage.trailer.is_tipped(), "the rig stands")
	check(stage.truck.global_position.distance_to(from) < 0.5, "pushed %.1f m" % stage.truck.global_position.distance_to(from))
	eq(knocks.size(), 0, "nothing hit it: %s" % [knocks])


func test_at_a_crawl_the_herd_runs_round_the_rig() -> void:
	await _stage(&"stampede", 150.0)
	var herd := stage.events.stampede
	var knocks := _knocks(herd)
	herd.goes_on(5, 0.0)
	stage.go(3.0)
	var among := 0
	for i in 200:
		await steps(24)
		for cow: Herd.Cow in herd.herd.cattle if herd.herd != null else []:
			among += 1 if cow.at.distance_to(stage.truck.global_position) < 6.0 else 0
		if herd.is_over:
			break
	check(among > 40, "it was in the middle of them (%d sightings within 6 m)" % among)
	eq(knocks.size(), 0, "and none touched it: %s" % [knocks])


func test_the_herd_comes_over_to_a_rig_beside_the_road() -> void:
	await _stage(&"stampede", 40.0)
	var herd := stage.events.stampede
	var knocks := _knocks(herd)
	var there := stage.desert.road.at(stage.desert.road.slot(&"stampede").metres - 40.0)
	var at := there.origin + there.basis.x * 13.0
	stage.desert.prepare(at)
	at.y = stage.desert.height(at.x, at.z) + 0.3
	stage.truck.put_at(Transform3D(Basis.looking_at(Vector3(there.basis.z.x, 0.0, there.basis.z.z)), at))
	stage.trailer.put_behind(stage.truck)
	stage.truck.handbrake_on = true
	herd.goes_on(5, 8.0)
	var beside := 0
	var farthest := 0.0
	for i in 150:
		await steps(24)
		if herd.herd == null:
			break
		farthest = maxf(farthest, absf(herd.drift))
		for cow: Herd.Cow in herd.herd.cattle:
			beside += 1 if cow.at.distance_to(stage.truck.global_position) < 5.0 else 0
	check(farthest > 9.0, "it came %.1f m off its way" % farthest)
	check(beside > 20, "13 m beside the road he has them all round him (%d sightings within 5 m)" % beside)
	eq(knocks.size(), 0, "he stands: none touched him")


func test_racing_into_the_herd_costs() -> void:
	await _stage(&"stampede", 225.0)
	var herd := stage.events.stampede
	var knocks := _knocks(herd)
	herd.goes_on(5, 0.0)
	var slowest := 99.0
	var scattered := false
	stage.go(24.0)
	stage.truck.set_off(stage.truck.global_basis.z * 20.0)
	stage.trailer.set_off(stage.truck.velocity)
	for i in 120:
		await steps(12)
		slowest = minf(slowest, stage.truck.forward_speed())
		scattered = scattered or herd.herd.cattle.any(func(cow: Herd.Cow) -> bool: return cow.tumbles > 0.0 or cow.aside.length() > 0.5)
	check(slowest < 12.0, "it is slowed to %.1f m/s" % slowest)
	check(knocks.size() >= 1, "it is knocked %d times: %s; it lost %s" % [knocks.size(), knocks, stage.parts_off()])       # (how often is the truck's business: what comes off may stop it)
	var in_front := knocks.filter(func(knock: Vector4) -> bool: return knock.w > 0.0 and knock.z > stage.truck.deck.outline.end.z - 1.0)
	check(not in_front.is_empty(), "on the truck's nose first of all")
	check(knocks.all(func(knock: Vector4) -> bool: return absf(knock.x) < 1.5 and knock.y > 0.5 and knock.y < 1.5), "each where it landed, on the outside of the rig")
	check(scattered, "they are out of order")


## What strikes a ride during it: where on the ride (its own frame), and w: the speed, negative for the trailer.
func _knocks(event: RoadEvent) -> Array[Vector4]:
	var out: Array[Vector4] = []
	event.knocked.connect(func(ride: Ride, speed: float, at: Vector3) -> void:
		var on_it := ride.global_transform.affine_inverse() * at
		out.append(Vector4(on_it.x, on_it.y, on_it.z, speed if ride is Truck else -speed)))
	return out


func test_whoever_is_on_the_ground_is_run_over() -> void:
	await _stage(&"stampede", 60.0)
	var safe := stage.person()
	stage.ride(safe, 0.0, 0.0, stage.truck)
	stage.stand(stage.me, 10.0, 0.0)
	var was_down := [false, false]
	for i in 220:
		await steps(12)
		was_down[0] = was_down[0] or stage.me.down
		was_down[1] = was_down[1] or safe.down
	check(was_down[0], "he is run over")
	check(not was_down[1], "whoever is on the truck is safe")


func test_every_machine_has_the_same_herd() -> void:
	await _stage(&"stampede", 600.0)
	var road := stage.desert.road
	var one := Herd.new(77, road, 3000.0, RoadEvent.T)
	var two := Herd.new(77, road, 3000.0, RoadEvent.T)
	for i in one.cattle.size():
		check(one.place(one.cattle[i], 150.0) == two.place(two.cattle[i], 150.0), "number %d" % i)
	var late := stage.events.stampede
	late.goes_on(77, 12.0)
	near(late.seconds, 12.0, "somebody who joins later sees it as far on as it is")
	check(late.is_running(), "and it goes on there")


# --- The dust devil -------------------------------------------------------------------------------------------------------------------

func test_the_devil_lifts_people_and_drops_them() -> void:
	await _stage(&"dust_devil", 170.0)
	var devil := stage.events.devil
	check(await until(devil.is_running, 2.0), "it begins")
	await seconds(9.0)
	var from := devil.where(devil.seconds + 0.5)
	stage.desert.prepare_solid(from)
	from.y = stage.desert.height(from.x, from.z) + 0.05
	stage.me.put_at(Transform3D(Basis.IDENTITY, from))
	var highest := 0.0
	var fell := false
	for i in 300:
		await steps(4)
		highest = maxf(highest, stage.me.global_position.y - from.y)
		fell = fell or stage.me.down
	check(highest > 3.5 and highest < 9.0, "he was %.1f m up" % highest)
	check(fell, "and it hurt")


func test_the_devil_comes_for_a_rig_that_stands_and_costs_it_little() -> void:
	await _stage(&"dust_devil", 185.0)
	var devil := stage.events.devil
	stage.truck.handbrake_on = true
	for i in 4:
		stage.things.put_out(&"beer", Transform3D(Basis.IDENTITY, Vector3(-0.6 + i * 0.4, stage.truck.deck_height + 0.1, -1.0)), Vector3.ZERO, stage.truck)
	var seen := [0, 0.0, 0]              # (things taken, the hardest knock, knocks)
	devil.caught.connect(func(body: Node3D) -> void: seen[0] += 1 if body is Thing else 0)
	devil.knocked.connect(func(_ride: Ride, speed: float, _at: Vector3) -> void:
		seen[1] = maxf(seen[1], speed)
		seen[2] += 1)
	var from := stage.trailer.global_position
	var over := 0.0
	var leans := 0.0
	while not devil.is_over and devil.seconds < 50.0:
		await steps(6)
		over += 0.05 if devil.wind(stage.trailer.global_position) > 0.4 else 0.0
		leans = maxf(leans, rad_to_deg(stage.trailer.global_basis.y.angle_to(Vector3.UP)))
	check(over > 3.0, "it found the rig 185 m away, and was over it for %.1f s" % over)
	check(seen[0] > 0, "it took %d things that lay loose" % seen[0])
	check(seen[2] > 3 and seen[1] < 2.5, "it knocked at the rig %d times, never harder than %.1f m/s" % [seen[2], seen[1]])
	check(leans > 1.5 and leans < 25.0, "the trailer leans %.1f degrees" % leans)
	check(stage.trailer.global_position.distance_to(from) < 2.0, "and is shoved %.1f m" % stage.trailer.global_position.distance_to(from))
	check(not stage.truck.is_tipped() and not stage.trailer.is_tipped(), "a rig that stands still is not thrown over")
	check(devil.is_over and _is_idle(devil) and devil.get_child_count() == 0, "and nothing is left of it")


func test_a_rig_that_drives_on_through_the_devil_is_knocked_hard() -> void:
	await _stage(&"dust_devil", 185.0)
	var devil := stage.events.devil
	var hard := [0, 0.0]
	devil.knocked.connect(func(_ride: Ride, speed: float, _at: Vector3) -> void:
		hard[0] += 1 if speed > 3.5 else 0
		hard[1] = maxf(hard[1], speed))
	stage.go(12.0)
	stage.truck.set_off(stage.truck.global_basis.z * 12.0)
	stage.trailer.set_off(stage.truck.velocity)
	var folds := 0.0
	while not devil.is_over and devil.seconds < 50.0:
		await steps(6)
		folds = maxf(folds, rad_to_deg(stage.truck.global_basis.z.angle_to(stage.trailer.global_basis.z)))
	check(hard[0] >= 5, "%d blows of over 3.5 m/s, the hardest %.1f" % hard)
	check(folds > 12.0, "the trailer is twisted %.0f degrees out of line" % folds)


# --- The bridge -----------------------------------------------------------------------------------------------------------------------

func _cross(top: float) -> int:
	await _stage(&"ravine", 45.0)
	stage.go(top)
	var road := stage.desert.road
	var to := road.slot(&"ravine").metres + 30.0
	await until(func() -> bool: return road.nearest(stage.truck.global_position) > to or stage.truck.global_position.y < road.at(to).origin.y - 14.0, 60.0)
	return stage.events.bridge.broken.size()


func test_slowly_the_bridge_holds() -> void:
	var broken := await _cross(3.8)
	eq(broken, 0, "planks that broke")
	var road := stage.desert.road
	check(road.nearest(stage.truck.global_position) > road.slot(&"ravine").metres + 28.0, "the rig is over")
	check(stage.driver.touched.is_empty(), "and touched nothing: %s" % stage.driver.touched)
	check(not stage.driver.tipped, "it stayed upright")
	check(absf(stage.events.bridge.angle) < EventsTuning.new().sway_most, "it sways: %.3f" % stage.events.bridge.angle)


func test_racing_over_it_costs_planks() -> void:
	await _stage(&"ravine", 45.0)
	var heard := [0]
	stage.events.bridge.plank_broke.connect(func(_at: Vector3) -> void: heard[0] += 1)
	var bridge := stage.events.bridge
	stage.truck.set_off(stage.truck.global_basis.z * 11.0)
	stage.trailer.set_off(stage.truck.velocity)
	stage.truck.script_controls = TruckControls.new()
	stage.truck.script_controls.go = 0.6
	await seconds(9.0)
	check(bridge.broken.size() > 5, "%d planks" % bridge.broken.size())      # (nobody steers: on the rough deck the rig is off its side before it is over, with eight or so gone)
	check(heard[0] > 5, "and it is heard: %d" % heard[0])


func test_walking_over_it_is_safe_and_running_is_not() -> void:
	await _stage(&"ravine", 60.0)
	var bridge := stage.events.bridge
	for runs: bool in [false, true]:
		stage.stand(stage.me, 19.0, 0.0)
		var wants := stage.me.local.input.script_intent
		wants.move = Vector2(0.0, -1.0)
		wants.run = runs
		await seconds(14.0 if not runs else 8.0)
		var along := stage.desert.road.nearest(stage.me.global_position) - stage.desert.road.slot(&"ravine").metres
		if not runs:
			eq(bridge.broken.size(), 0, "planks that broke under somebody walking")
			check(along > 17.0, "he is over: %.1f" % along)
		else:
			check(bridge.broken.size() > 0, "a weak one gives under somebody running (he is at %.1f)" % along)


func test_the_ropes_can_be_held_when_the_planks_go() -> void:
	await _stage(&"ravine", 60.0)
	stage.stand(stage.me, 0.0, 0.0)
	var bridge := stage.events.bridge
	var hands := Hands.of(stage.me)
	var on_deck := bridge.global_transform * Vector3(1.35, BridgePlan.height(0.5) + 0.2, 0.5)
	stage.me.put_at(Transform3D(Basis.IDENTITY, on_deck))
	var out := bridge.global_basis.x
	stage.me.yaw = atan2(-out.x, -out.z)
	stage.me.pitch = -0.75
	await seconds(0.5)
	stage.me.local.input.script_intent.reach_held = true
	check(await until(func() -> bool: return hands.rail != null, 2.0), "he has the rope")
	check(not "@" in str(bridge.get_path_to(hands.rail)), "which has the same path everywhere: %s" % bridge.get_path_to(hands.rail))
	var rows := range(BridgePlan.row_at(0.5) - 4, BridgePlan.row_at(0.5) + 5)
	bridge.give(rows)
	await seconds(2.0)
	check(stage.me.global_position.y > on_deck.y - 2.5, "he hangs from it, %.1f m lower" % (on_deck.y - stage.me.global_position.y))
	stage.me.local.input.script_intent.reach_held = false
	await seconds(2.0)
	check(stage.me.global_position.y < on_deck.y - 6.0, "and falls when he lets go")


func test_the_gate_clears_the_rig_and_not_who_stands_on_it() -> void:
	await _stage(&"ravine", 45.0)
	stage.ride(stage.me, 0.0, 0.0, stage.truck)
	stage.me.put_on(stage.truck, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.75, 1.2)))
	await steps(60)
	var hit := [null]
	stage.events.bridge.gate_hit.connect(func(body: Node) -> void: hit[0] = body)
	stage.go(4.0)
	check(await until(func() -> bool: return stage.me.down, 20.0), "the beam gets him")
	check(hit[0] == stage.me, "and it is told")
	var met := stage.driver.touched.keys().filter(func(what: Variant) -> bool: return not ("Figure" in str(what) or "Player" in str(what)))     # (him it may touch: he falls in front of it)
	check(met.is_empty(), "the rig goes under it: %s" % [met])


func test_whoever_comes_later_finds_it_broken() -> void:
	await _stage(&"ravine", 60.0)
	var bridge := stage.events.bridge
	bridge.had_broken([20, 21, 40])
	await steps(4)
	check(bridge.broken.has(20) and bridge.broken.has(40), "they are gone")
	check(bridge._deck.is_open(20) and not bridge._deck.is_open(30), "and nobody can stand there")
